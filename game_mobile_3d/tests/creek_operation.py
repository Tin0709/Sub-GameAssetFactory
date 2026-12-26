"""CP10.6 offline working-side & swing probes, metres. Run with a survey world.json.
A service envelope is a design target. These are not building-code or movement tests.
"""
import argparse
from pathlib import Path
import json
import csv
import numpy as np

# face plane allowance for handles, simulated travel, desired standing/work zone
USE = dict(chest=(.038,.34,.8), files=(.05,.42,.86), wardrobe=(.08,.55,.8),
           locker=(.045,.4,.8), fridge=(.09,.78,.9), laundry=(.035,.43,.78),
           cooler=(.09,.54,.9), kitchen=(.1,.39,.9), vanity=(.035,.32,.75),
           wc=(0.,0.,.6), bed=(0.,0.,.6), aisle=(0.,0.,1.2),
           checkout=(.06,0.,.9), counter=(0.,0.,.9), desk=(.025,.3,.8),
           shelf=(0.,0.,.75), pew=(0.,0.,.68), chair=(0.,.24,.4))
LEAVES = {(.107,2.315),(.074,2.312),(.093,2.37),(.104,2.232),(.112,2.244),(.115,2.318),(.124,2.378)}


def obb(row):
    a=np.array(row).reshape(4,3)
    # upright footprints. Projection includes any tilt of the short axis.
    m=a[1:][:,[0,2]]
    z=m[2]/max(np.linalg.norm(m[2]),1.e-9)
    basis=np.array([[z[1],-z[0]],z])
    h=abs(a[1:,1]).sum()*.5
    return a[0,[0,2]],basis,abs(m@basis.T).sum(0)*.5,a[0,1]-h,a[0,1]+h


def obstacles(shapes,exclude,low,high):
    rows=[(i,*ob[:3]) for i,ob in shapes.items() if i not in exclude and ob[4]>low and ob[3]<high]
    if not rows:return lambda *_:-1
    ids,c,b,h=[np.asarray(x) for x in zip(*rows)]
    def test(p,axes,half):
        # Four 2D SAT axes, actual oriented collider projection on each
        dots=abs(b@axes.T)
        delta=c-p
        match=(abs(delta@axes.T)<np.einsum('ij,ijk->ik',h,dots)+half-.002).all(1)
        match&=(abs(np.einsum('ijk,ik->ij',b,delta))<h+dots@half-.002).all(1)
        return int(ids[np.argmax(match)]) if match.any() else -1
    return test


def run(world,radius):
    for site,d in world['sites'].items():
        if site in ['street','valley','gear']:continue
        shapes={i:obb(a[1]) for i,a in enumerate(d['hits0']) if not a[0] and len(a)==2}
        # asset frames are shared by groups, use the actual member collider
        owner={j:uid for uid,u in world['items'].items() if uid.startswith(site+'/') for j in range(u[6],u[7])}
        def tag(i):return '' if i==-1 else owner.get(i,'shell #'+str(i))
        for i,(p,b,h,lo,hi) in shapes.items():
            uid=owner.get(i,'')
            ident=uid.split('/')[1][6:] if uid else ''
            if ident in USE:
                handles,travel,target=USE[ident]
                ex=range(*world['items'][uid][6:8])
                test=obstacles(shapes,ex,lo+.18,min(hi-.03,lo+1.45))
                for sign in ([1,-1] if ident in ('bed','aisle','checkout') else [1]):
                    axes=b.copy()
                    if ident=='bed':axes=axes[::-1]
                    # Chairs and pews are authored with the backrest on +Z.
                    # For a chair test pull-out behind it, for the pew knee space in front.
                    axes[1]*=-sign if ident=='pew' else sign
                    w,r=h[::-1] if ident=='bed' else h
                    # For double rows the two faces are sampled, not a claim about SKU hinges.
                    for x in ([-.54,0.,.54] if w>.94 else [0.]):
                        start=p+x*w*axes[0]+axes[1]*(r+handles)
                        def sweep(ext):
                            return test(start+axes[1]*ext*.5,axes,np.array([min(.42 if travel else radius,.85*w),ext*.5]))
                        a=sweep(travel) if travel else -1
                        hit=sweep(target)
                        left,right=0.,target
                        if hit!=-1:
                            for _ in range(11):
                                mid=(left+right)*.5
                                if sweep(mid)==-1:left=mid
                                else:right=mid
                        else:left=target
                        yield [site,i,uid,ident,sign,x,travel,tag(a),target,round(left,3),tag(hit),*start.round(3)]
            elif not uid and (round(min(h)*2,3),round(hi-lo,3)) in LEAVES:
                # infer hinge from wall occupancy at both ends. Prefer the parked end
                # nearest the jamb, then the feasible side for closing the leaf.
                test=obstacles(shapes,[i],lo+.18,lo+1.82)
                along=b[h.argmax()]
                wide=b[h.argmin()]
                size=2*h.max()
                def near(s):
                    at=p+s*along*(size*.5+.11)
                    return test(at,b,np.array([.16,.16]))!=-1
                for sign in ([-1,1] if near(1)==near(-1) else ([1] if near(1) else [-1])):
                    start=p+sign*along*(size*.5)
                    for direction in (-1,1):
                        failed=-1
                        for angle in range(0,91,3):
                            rad=np.radians(angle)
                            v=-sign*along*np.cos(rad)+direction*wide*np.sin(rad)
                            failed=test(start+v*(size*.5),np.array([v,[v[1],-v[0]]]),np.array([size*.5-.085,h.min()]))
                            if failed!=-1:break
                        yield [site,i,'leaf #'+str(i),'arc',sign,direction,round(size,3),tag(failed),90,angle,tag(failed),*start.round(3)]


if __name__=='__main__':
    parser=argparse.ArgumentParser()
    parser.add_argument('file',type=Path)
    parser.add_argument('--radius',type=float,default=.30)
    args=parser.parse_args()
    with args.file.with_name('operation.csv').open('w',newline='',encoding='utf-8-sig') as out:
        wr=csv.writer(out)
        wr.writerow('site shape id kind side station travel contact target free obstacle x z'.split())
        wr.writerows(run(json.loads(args.file.read_text(encoding='utf8')),args.radius))

"""Screen every registered assembly. Box envelopes are candidates, never automatic deletions."""
from pathlib import Path
import csv, json, sys
import numpy as np
from collections import defaultdict

def inspect(row):
    a=row['pieces']
    lo,hi=(np.array([p[k] for p in a]) for k in (3,4))
    area=np.sort(hi-lo)
    tris=np.array([p[2][0] for p in a])
    tiny=(area[:,1]<=.081)|((area[:,0]<.026)&(area[:,2]<.52))
    bevel=sum(32 for p in a if p[0]==1)
    # Signed separation. Graph islands can be legitimate accessories.
    gap=np.maximum(lo[:,None]-hi,lo-hi[:,None])
    adjacent=gap.max(2)<.001
    left=set(range(len(a)))
    islands=0
    while left:
        todo=[left.pop()]
        islands+=1
        while todo:
            near=left.intersection(np.where(adjacent[todo.pop()])[0])
            left-=near
            todo.extend(near)
    close=((gap.max(2)>=.001)&(gap.max(2)<.022)).sum()//2
    overlap=(np.minimum(hi[:,None],hi)-np.maximum(lo[:,None],lo))>.002
    covers=(lo[:,None]>=lo-.0001)&(hi[:,None]<=hi+.0001)
    hidden=same=0
    for i in range(3):
        plane=[k for k in range(3) if k!=i]
        physical=np.array([p[0]!=4 or i!=1 for p in a])
        flat=overlap[:,:,plane].all(2)&physical[:,None]&physical[None,:]
        inside=covers[:,:,plane].all(2)&physical[:,None]&physical[None,:]
        for face,other in [(hi,lo),(lo,hi)]:
            same+=np.triu(flat&(abs(face[:,None,i]-face[:,i])<.0001),1).sum()
            hidden+=(inside&(abs(face[:,None,i]-other[:,i])<.0001)).any(1).sum()
    return [row['triangles'],row['vertices'],row['materials'],len(a),bevel,int(tris[tiny].sum()),hidden,same,close,islands-1]

fields=['tris','vertices','materials','parts','bevel_extra_tris','small_tris_proxy','covered_faces','coplanar_pairs','near_pairs','extra_islands']
def save(name,header,rows):
    with (path/(name+'.csv')).open('w',encoding='utf-8-sig',newline='') as f:
        w=csv.writer(f)
        w.writerow(header)
        w.writerows(rows)
path=Path(sys.argv[1])
reg=json.loads((path/'registry.json').read_text(encoding='utf8'))
group=defaultdict(list)
detail=[]
for r in reg['items']:
    result=inspect(r)
    detail.append([r['instance'],r['variant'],r['source'],*result])
    group[r['id']].append(result)
save('placements',['uid','variant','source']+fields,detail)
rank=[]
for key,lines in group.items():
    t=np.array(lines)
    rank.append([key,len(lines),min(t[:,0]),max(t[:,0]),*t.sum(0)])
rank.sort(key=lambda r:-r[4])
save('priority',['id','copies','min_tris','max_tris']+fields,rank)
print('defs, placements, totals',len(rank),len(detail),np.array([r[3:] for r in detail]).sum(0))
print('all touched batches',len(reg['batches']),sum(n*c[0] for n,c in reg['batches'].values()),reg['tex'],reg['mats'])
for row in rank[:8]:print(*row)

# Joint validation on the live LOD0 recipes, independent of order across batches.
def validate(items):
    tested=0
    for r in items:
        a=r['pieces']
        uid=r['instance']
        if r['id'] not in ('creek.bed','creek.computer','creek.wc','creek.chest'):continue
        if r['id']=='creek.chest' and r['dimensions_m'][0]>=1:continue
        tested+=1
        def close(x,y):
            assert abs(x-y)<.0001,(uid,x,y)
        close(min(p[3][1] for p in a),0)
        if r['id']=='creek.bed':
            slats=sorted([p for p in a if p[0]==4], key=lambda p:p[3][0])
            rails=sorted([p for p in a if p[4][2]<-.95 and p[4][0]-p[3][0]>.5],key=lambda p:p[3][1])
            assert len(rails)==2 and len(slats)==(6 if r['dimensions_m'][0]>1.5 else 4)
            gaps=np.diff([p[3][0] for p in slats])
            close(max(gaps),min(gaps))
            for p in slats:
                close(p[3][1],rails[0][4][1])
                close(p[4][1],rails[1][3][1])
                for rail in rails:
                    for axis in (0,2):
                        assert rail[3][axis]+rail[5]<=p[3][axis]<p[4][axis]<=rail[4][axis]-rail[5]
            deck=next(p for p in a if p[4][2]-p[3][2]>2.)
            sheet=next(p for p in a if p[6]==11)
            cover=next(p for p in a if p[6]==331)
            close(sheet[3][1],deck[4][1])
            close(cover[3][1],deck[4][1])
            close(cover[3][2],sheet[4][2])
            for p in a:
                if p[6]==395:close(p[3][1],sheet[4][1])
                if p[3][2]>.9:close(p[4][1],deck[3][1])
        elif r['id']=='creek.chest':
            body=next(p for p in a if p[6]==515)
            close(body[4][1],max(p[3][1] for p in a))
            for p in a:
                if p[1]:close(p[3][2],body[4][2])
                if p[3][1]<.001:close(p[4][1],body[3][1])
        elif r['id']=='creek.computer':
            # Nominal desk bounds minus actual exterior bevel.
            x0,x1,z0,z1={'house0':(-.558,.558,-.3135,.3135),'house2':(-1.845,.769,-.3885,.3885),
                         'house5':(-.95,1.35,-.526,.526),
                         'house6':(-2.53,2.01,-.52,.52) if uid.endswith("/service") else (-.95,1.35,-.526,.526),
                         'house7':(-1.35,.78,-.52,.52) if uid.endswith("/service") else (-.95,1.35,-.526,.526),
                         'house4':(-1.64,1.99,-.54,.54),'house3':(-1.031,1.385,-.532,.532),'alder':(-.841,1.751,-.401,.601)}[uid.split('/')[0]]
            for p in a:
                assert p[3][0]>=x0 and p[4][0]<=x1 and p[3][2]>=z0 and p[4][2]<=z1,uid
            close(next(p for p in a if p[6]==715)[4][1],next(p for p in a if p[6]==686)[3][1])
        else:
            assert sum(p[0]==3 for p in a)==1
            bridge,tank,lid=sorted([p for p in a if p[0]==0],key=lambda p:p[3][1])
            close(bridge[4][1],tank[3][1])
            close(tank[4][1],lid[3][1])
            close(bridge[4][2],next(p for p in a if p[0]==3)[3][2])
    print("Verified joints and support envelopes",tested)
if 'stitch' in reg['tex']:validate(reg['items'])

def validate_library(rows):
    # Proxies only. Glass is in another stream and wall mounted props can be separate.
    assert len({r['instance'] for r in rows}) == len(rows)
    n = 0
    for r in rows:
        a = r['pieces']
        uid = r['instance']
        assert a and r['id'] and uid, uid
        lo, hi = (np.array([p[k] for p in a]) for k in (3,4))
        assert np.isfinite(lo).all() and np.isfinite(hi).all() and (lo < hi).all(), uid
        assert len(set((tuple(p[3]),tuple(p[4])) for p in a)) == len(a), uid
        n += len(a)
        if r['id'] not in ('creek.coffee','creek.bakery'):
            continue
        # Prove a physical path from the header board to the worktop on both sides.
        # Eliminate lettering, crossing centreline spans and merely adjacent surfaces.
        width = hi[:,0]-lo[:,0]
        mid = (hi[:,1]+lo[:,1])/2
        header, = np.flatnonzero((width>2.7)&(mid>2)&(hi[:,2]-lo[:,2]>.1))
        deck, = np.flatnonzero((width>2.7)&(mid>1)&(mid<1.1)&(hi[:,2]-lo[:,2]>.8))
        contact = (np.minimum(hi[:,None],hi)-np.maximum(lo[:,None],lo)>.0001).all(2)
        for side in (-1,1):
            todo = [header]
            seen = {header}
            while todo:
                candidates = set(np.flatnonzero(contact[todo.pop()]))-seen
                for k in candidates:
                    if k==deck or ((lo[k,0]+hi[k,0])*side>0 and a[k][0]!=2):
                        todo.append(k)
                        seen.add(k)
            assert deck in seen, (uid,side)
    print('Envelope checks',len(rows),n,'parts')

if reg['tex'].get('stitch',0)>=512*512*4:
    validate_library(reg['items'])

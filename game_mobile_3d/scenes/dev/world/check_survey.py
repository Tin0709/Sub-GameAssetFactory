"""Read the same per-tile buffers as Godot. No visual claims from these checks."""
import struct, json, zlib
from pathlib import Path
import numpy as np
D=Path(__file__).parent

def audit(stem):
    info=json.loads((D/(stem[:-1]+'.json')).read_text())
    x0,z0,w,h=info['bounds']
    from cell_cache import latest
    f=latest(D/(stem+'.cells')).open('rb')
    def read():
        n,c=struct.unpack('<II',f.read(8))
        a=zlib.decompress(f.read(c))
        assert n==len(a)
        return a
    atlas=np.frombuffer(read(),np.uint8).reshape(h,w,3)
    surface=atlas[:,:,0]
    wheel=(surface==10)
    if wheel.any():
        assert np.mean(atlas[:,:,1][wheel]>0)>.95
        assert np.max(abs(atlas[:,:,2][wheel].astype(int)-128)[atlas[:,:,1][wheel]>0])<=32
        print(stem,'centrelines',np.count_nonzero(wheel),'with normals',np.count_nonzero(atlas[:,:,1][wheel]))
    heights=np.frombuffer(read(),'<f4').reshape(h,w)
    expected_sod=0
    if stem!='trialC':
        steep=np.isin(surface,[0,1,2,6,7,8,16,17,18,19])
        flags=atlas[:,:,1]
        normal=steep&(flags<243)
        tall=steep&~normal
        assert np.all((flags[tall]-243)==np.rint(heights[tall]*2)%8)
        assert np.all((flags//81==np.rint(heights*2)%3)[normal&(flags>0)])
        for bit,axis,delta in [(1,1,1),(3,1,-1),(9,0,1),(27,0,-1)]:
            neighbor=np.roll(heights,delta,axis)
            border=[slice(None),slice(None)]
            border[axis]=0 if delta>0 else -1
            neighbor[tuple(border)]=heights[tuple(border)]
            gap=neighbor-heights
            expected_sod+=np.count_nonzero((surface<=2)&(gap<-.31))
            trit=(flags//bit)%3
            assert np.all((trit==1)[normal]==(gap>.31)[normal])
            assert np.all((trit==2)[normal]==(gap<-.31)[normal])
            assert np.all(gap[normal]>=-1.5) and np.all(gap[tall]>=-4.)
        print(stem,'terrace masks',np.count_nonzero(normal&(flags>0)),'scarps',tall.sum())
    seams=0
    overview=np.full((h//5+1,w//5+1),np.nan,'f')
    water=np.full((h,w),-100.,'f')
    joins=set()
    rock_edges=0
    sod_edges=0
    counts=[]
    grid=np.full((h+1,w+1),np.nan,'f')
    for j in range(0,h,50):
        for i in range(0,w,50):
            far=np.frombuffer(read(),'<f4').reshape(-1,4,3)
            near=np.frombuffer(read(),'<f4').reshape(-1,4,3)
            assert len(far)==100 and np.isfinite(near).all()
            if stem=='forkB':
                for corner,(dz,dx) in enumerate([(0,0),(0,1),(1,1),(1,0)]):
                    coarse=overview[j//5+dz:j//5+dz+10,i//5+dx:i//5+dx+10]
                    slopes=far[:,corner,1].reshape(10,10)
                    assert np.all(np.isnan(coarse)|(coarse==slopes)),(j,i,corner)
                    coarse[:]=slopes
                region=surface[max(j-1,0):j+50,max(i-1,0):i+50]
                if np.any((region<=2)|(region==15)):
                    # Pairs 0/1 and 2/3 must still run along the positive
                    # and negative sides of the same edge. Test against
                    # survey heights, independently of which side rises.
                    faces=near[:-200]
                    side=faces[(faces[:,0,0]==faces[:,2,0])|(faces[:,0,2]==faces[:,2,2])]
                    r=side[:,0,2].astype(int)-z0
                    c=side[:,0,0].astype(int)-x0
                    along=side[:,0,2]==side[:,1,2]
                    rr=np.maximum(0,r-along.astype(int))
                    cc=np.maximum(0,c-(~along).astype(int))
                    hi=heights[r,c]>heights[rr,cc]
                    stone=np.where(hi,surface[r,c],surface[rr,cc])==15
                    pair=side[stone,:,1]
                    assert np.all(pair[:,0]==pair[:,1]) and np.all(pair[:,2]==pair[:,3])
                    assert np.all(pair[:,0]==heights[r,c][stone]) and np.all(pair[:,2]==heights[rr,cc][stone])
                    for f0 in [.025,.125,.54,.94]:
                        fraction=np.where(hi[stone],f0,1.-f0)
                        y=(1.-f0)*pair[:,0]+f0*pair[:,2]
                        rise=(pair.max(axis=1)-y)*(1.-fraction)/fraction
                        assert np.allclose(rise,y-pair.min(axis=1),atol=.001)
                    rock_edges+=len(pair)
                    # Meadow faces use the upper tile's wrapped phase, not a
                    # fixed 0.5 m gradient. Exclude duplicated water surfaces.
                    sod=(np.where(hi,surface[r,c],surface[rr,cc])<=2)
                    sod &= (side[:,0,1]==heights[r,c]) & (side[:,2,1]==heights[rr,cc])
                    sod &= np.abs(side[:,0,1]-side[:,2,1])>.31
                    pair=side[sod,:,1]
                    assert np.all(pair[:,0]==pair[:,1]) and np.all(pair[:,2]==pair[:,3])
                    tag=np.where(hi,flags[r,c],flags[rr,cc])[sod].astype(int)
                    assert np.all(tag>0)
                    phase=np.where(tag>=243,tag-243,tag//81)
                    for f0 in [.025,.125,.54,.94]:
                        t=np.where(hi[sod],f0,1.-f0)
                        y=(1.-f0)*pair[:,0]+f0*pair[:,2]
                        down=(.5*phase-y+.00002)%np.where(tag>=243,4.,1.5)
                        above=down*(1.-t)/t
                        assert np.allclose(above,y-pair.min(axis=1),atol=.0015)
                    sod_edges+=len(pair)
                wet=surface[j:j+50,i:i+50]==4
                if wet.any():
                    # The wet top has a second panel above the terrain bed.
                    flat=near[(near[:,2,0]>near[:,0,0])&(near[:,2,2]>near[:,0,2])]
                    r=flat[:,0,2].astype(int)-z0
                    c=flat[:,0,0].astype(int)-x0
                    top=(surface[r,c]==4)&(flat[:,0,1]>heights[r,c])
                    water[r[top],c[top]]=flat[top,0,1]
                    sides=near[(near[:,2,0]==near[:,0,0])|(near[:,2,2]==near[:,0,2])]
                    for a,b,low,_ in sides:
                        if a[1]==low[1]:continue
                        joins.add((int(a[2])-z0,int(a[0])-x0,int(a[0]==b[0]),min(a[1],low[1]),max(a[1],low[1])))
            counts.append(len(near)*2)
            hit=np.frombuffer(read(),'<f4').reshape(51,51)
            g=grid[j:j+51,i:i+51]
            assert np.all(np.isnan(g)|(g==hit))
            seams+=int(i>0)+int(j>0)
            g[:]=hit
    assert f.read()==b'' and np.isfinite(grid).all()
    if stem=='forkB':
        expected=sum(np.sum((surface==15)&(heights>np.roll(heights,off,axis))) for off in (-1,1) for axis in (0,1))
        assert rock_edges==expected and rock_edges>0,(rock_edges,expected)
        print("Verified stone supports",rock_edges)
        assert np.array_equal(water>-100,surface==4)
        from scipy.ndimage import label
        # The river is one channel with six connected levels. A stray
        # high pixel would otherwise be accepted as a tiny waterfall.
        still=(surface==4)&(atlas[:,:,1]==0)
        running=(surface==4)&~still
        ponds,n_ponds=label(still)
        assert n_ponds==6 and label(running)[1]==1
        pit=ponds[-280-z0,752-x0]
        assert pit and np.count_nonzero(ponds==pit)==info["quarry"]["pond"]
        assert np.allclose(water[ponds==pit],-1.5)
        high=ponds[-511-z0,-383-x0]
        assert high and 600<np.count_nonzero(ponds==high)<1100
        assert np.allclose(water[ponds==high],43.5)
        assert ponds[-502-z0,-362-x0]==high
        approach=np.array(info["glade_trail"])
        assert np.all(surface[tuple(np.floor(approach[:,::-1]-[z0,x0]).astype(int).T)]==9)
        wash=ponds[-213-z0,-619-x0]
        assert wash and np.allclose(water[ponds==wash],-1.5)
        assert np.count_nonzero(ponds==wash)>200
        inlet=np.s_[-260-z0:-201-z0,-656-x0:-565-x0]
        waterline=surface[inlet]
        assert np.count_nonzero(waterline==5)>100
        assert label(np.isin(waterline,[4,5]))[1]==1
        # No hanging ledges on either arm, including diagonal strides.
        grade=heights[inlet]
        for direction in (0,1):
            assert np.max(abs(np.diff(grade,axis=direction)))<=.5
        for flip in [grade,np.fliplr(grade)]:
            assert np.max(abs(flip[1:,1:]-flip[:-1,:-1]))<=.5
        levels=np.unique(water[running])
        assert len(levels)==6 and np.allclose(np.diff(levels),.5)
        for level in levels:assert label(running & (water==level))[1]==1
        assert np.all(atlas[:,:,2][running & (atlas[:,:,1]>=64)]<=226)
        steps=0
        for axis in (0,1):
            other=np.roll(water,1,axis)
            other[(0,slice(None)) if axis==0 else (slice(None),0)]=-100
            for a,b in ((water,other),(other,water)):
                bed=heights if a is water else np.roll(heights,1,axis)
                dry=(a==-100)&(b>-100)
                dry[(0,slice(None)) if axis==0 else (slice(None),0)]=False
                assert np.all(bed[dry]>=b[dry])
            for r,c in zip(*np.where((water>-100)&(other>-100)&(water!=other))):
                lo,hi=sorted([water[r,c],other[r,c]])
                assert (r,c,axis,lo,hi) in joins,(r,c,axis,lo,hi)
                assert abs(hi-lo-.5)<.001
                prior=(r-(axis==0),c-(axis==1))
                lip,base=((r,c),prior) if water[r,c]>other[r,c] else (prior,(r,c))
                assert atlas[lip][1]>>6==1 and atlas[base][1]>>6==2
                steps+=1
        print('Verified overview edges,',steps,'pool joins and',np.count_nonzero(water>-100),'water faces')
        lanes=info['lanes']
        assert len(lanes)==5
        for lane in lanes:
            xy=np.array(lane).reshape(-1,2)
            t=np.r_[0,np.cumsum(np.linalg.norm(np.diff(xy,axis=0),axis=1))]
            stations=np.arange(0,t[-1],.5)
            pts=np.column_stack([np.interp(stations,t,a) for a in xy.T])
            right=np.gradient(pts,axis=0)[:,::-1]*[1.,-1.]
            right/=np.linalg.norm(right,axis=1)[:,None]
            levels=[]
            for offset in [-1.23,0.,1.23]:
                ix,iz=np.floor(pts+right*offset-[x0,z0]).astype(int).T
                assert np.all(surface[iz,ix]!=4)
                profile=heights[iz,ix]
                assert max(abs(np.diff(profile)))<=.501
                assert max(abs(profile[20:]-profile[:-20]))<=1.51
                levels.append(profile)
            assert max(abs(levels[0]-levels[2]))<=.501
        print("Verified five dry collector lanes including both wheel paths")
        from parcels import FIELDS
        from scipy.interpolate import CubicSpline
        assert len(FIELDS)==len(info["fields"])
        maximum=0.
        for data,record in zip(FIELDS,info["fields"]):
            owner,kind,axis,ring,path=data
            assert record[4]==owner and record[3]>1000
            t=np.r_[0,np.cumsum(np.linalg.norm(np.diff(path,axis=0),axis=1))]
            curve=CubicSpline(t,path)(np.arange(0,t[-1],.5))
            x,z=np.floor(curve-[x0,z0]).astype(int).T
            ground=heights[z,x]
            assert np.isin(surface[z,x],[9,10,11,12]).all(),owner
            assert max(abs(np.diff(ground)))<=.501,owner
            grade=max(abs(ground[20:]-ground[:-20]))/10
            assert grade<=.16,owner
            maximum=max(maximum,grade)
            assert kind in surface[z[-1]-10:z[-1]+11,x[-1]-10:x[-1]+11],owner
        print("Verified",len(FIELDS),"farm drives, peak grade per 10 m of stationing",maximum)
        for bx,bz in [(-535,65),(-432,65),(234,297)]:
            cut=np.s_[bz-z0-5:bz-z0+5,bx-x0-6:bx-x0+6]
            assert (surface[cut]==13).all() and np.max(abs(heights[cut]))<.01
        # A JSON-only rebuild can leave a playable but obsolete meadow.
        for cx,cz in [(812,510),(857,469)]:
            box=surface[cz-z0-14:cz-z0+14,cx-x0-14:cx-x0+14]
            assert 13 not in box,"Camp lawns need a plot_contact page"
        assert (heights[502-z0:519-z0,806-x0:822-x0]==9.5).all()
        assert (heights[463-z0:476-z0,853-x0:862-x0]==6.).all()
        for col in range(821,837):
            assert (surface[507-z0:514-z0,col-x0]==9).sum()>=2,("Hickory path",col)
        for cx,cz,y,lo,hi,rows in [(857,452,4.5,843,855,3),(826,469,5.5,829,841,2)]:
            assert (heights[cz-z0-5:cz-z0+6,cx-x0-4:cx-x0+5]==y).all()
            lane=np.s_[cz-z0+2-rows:cz-z0+2,lo-x0:hi-x0]
            assert (surface[lane]==9).all() and (heights[lane]==y).all()
        assert (heights[485-z0:494-z0,844-x0:857-x0]==8.5).all()
        assert 13 not in surface[475-z0:503-z0,836-x0:864-x0]
        assert ((surface[488-z0:492-z0,829-x0:845-x0]==9).sum(axis=0)>=2).all()
        assert ((surface[493-z0:503-z0,848-x0:852-x0]==9).sum(axis=1)>=2).all()
        assert (heights[-513-z0:-494-z0,-584-x0:-573-x0]==55.5).all()
        drive=np.array(info["radio_track"])
        assert (heights[447-z0:473-z0,-832-x0:-800-x0]==47.).all()
        assert np.linalg.norm(drive-[-616.5,400.5],axis=1).min()>7.
        tangent=np.gradient(drive,axis=0)
        tangent/=np.linalg.norm(tangent,axis=1)[:,None]
        for lateral in [-1.7,-.9,0.,.9,1.7]:
            px,pz=np.floor(drive+tangent[:,::-1]*[lateral,-lateral]-[x0,z0]).astype(int).T
            assert abs(np.diff(heights[pz,px])).max()<=.5
            if abs(lateral)<1.:assert np.isin(surface[pz,px],[9,10]).all()
        print("Relay wheel tracks and shoulders",len(drive),"stations")
        path=np.array(info["lookout_trail"])
        px,pz=np.floor(path-[x0,z0]).astype(int).T
        assert np.all(surface[pz,px]==9) and np.max(abs(np.diff(heights[pz,px])))<=.5
        route=np.array(info["canoe_trail"])
        ux,uz=np.floor(route-[x0,z0]).astype(int).T
        assert (surface[uz,ux]==9).all()
        assert np.max(abs(np.diff(heights[uz,ux])))<=.5
        assert (heights[454-z0:457-z0,704-x0:706-x0]==-3.).all()
        assert (surface[456-z0:458-z0,698-x0:703-x0]==4).all()
        # The mooring follows the surface, not the uneven stream bed.
        mooring=np.s_[456-z0:458-z0,698-x0:703-x0]
        level=heights[mooring]+(atlas[mooring][:,:,2].astype(int)-128)/68.
        assert np.max(abs(level+4.05))<.016,level
        service=surface[499-z0:511-z0,804-x0:807-x0]
        assert ((service==9).sum(axis=1)>=2).all()
        assert (surface[509-z0:512-z0,820-x0:825-x0]==9).all()
        print("Hickory to creek",round(np.linalg.norm(np.diff(route,axis=0),axis=1).sum(),2),"m")
        # Follow the through lane at Price, including the old shed footprint.
        for ix in range(225,244):
            iz=round(311-.45*(ix-234))
            assert surface[iz-z0,ix-x0] in (9,10)
        assert len(set(r[0] for r in info['lots']))==28
        for tag,x,z,yaw,t in info['lots']:
            a=heights[z-z0-8:z-z0+8,x-x0-10:x-x0+10]
            assert np.max(np.abs(a))<.12,(tag,a.min(),a.max())
        # Mill Road crosses the old yard pad without a texture or height break.
        reach=np.s_[20-z0:28-z0,116-x0:223-x0]
        assert (surface[reach]==12).all() and np.allclose(heights[reach],-.015)
        assert np.all(np.abs(heights[surface==12])<.12)
        assert np.allclose(heights[(surface!=12)&(surface!=13)&(surface!=14)]*2,np.round(heights[(surface!=12)&(surface!=13)&(surface!=14)]*2))
    if stem=="forkB":
        assert sod_edges==expected_sod and sod_edges>0,(sod_edges,expected_sod)
        print(stem,"meadow risers",sod_edges)
    print(stem,len(counts),'cells',seams,'matched collider edges, near triangles median / p95 / peak',np.percentile(counts,[50,95,100]))

for version in ['trialA','trialB','trialC','forkB']:audit(version)

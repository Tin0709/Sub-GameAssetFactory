"""Build CP14 terrain for the shared Valley streamer from Plan 02, no external art.
Run py -3 bake_land.py next to layout.json (numpy, scipy, shapely>=2).
Coordinates in this file are plan metres (NW origin). The data file uses the
same 50 m tile records as ../tiles.py, then water, deck and crop-ID planes.
"""
import json
from pathlib import Path
import struct
import zlib
import numpy as np
from numpy import sin, cos, pi
from scipy import ndimage as ndi
from scipy.spatial import cKDTree
try:
    from shapely.geometry import shape, LineString
except ModuleNotFoundError:
    # Local Plan 02 tools are separate from system packages and the repository.
    import os, sys
    if 'LOCALAPPDATA' not in os.environ:
        raise
    sys.path.append(str(Path(os.environ['LOCALAPPDATA']) / 'GameAssetFactory' / 'cp14-python'))
    from shapely.geometry import shape, LineString
from shapely import contains_xy

ROOT = Path(__file__).resolve().parent
plan = json.loads((ROOT/'layout.json').read_text(encoding='utf8'))
W,D = plan['extent_m']
X0,Z0 = -W//2,-D//2
z,x = np.mgrid[:D,:W].astype('f')+.5
size = x.shape
TILE=50
wet = np.zeros(size,bool)
wet_surface = np.full(size,np.nan,'f')
deck = np.full(size,np.nan,'f')
crop_index = np.zeros(size,'u1')
material = np.zeros(size,'u1')
plot = np.zeros(size,bool)

def clip(a):
    a = np.clip(a,0.,1.)
    return a*a*(3.-2.*a)

def sub(g,r=1):
    a,b,c,d=g.bounds
    return np.s_[max(0,int(b-r)):min(D,int(d+r+1)),max(0,int(a-r)):min(W,int(c+r+1))]

def fill(a,g,q):
    s=sub(g)
    a[s][contains_xy(g,x[s],z[s])] = q

def oval(a,b,r,t):
    return ((x-a)/r)**2+((z-b)/t)**2

def box(a,b,r,t):
    return np.maximum(abs(x-a)-r,abs(z-b)-t)

def pad(mask,level,r):
    height[:]+= (level-height)*(1.-clip(mask/r))

def distance(a):
    return ndi.distance_transform_edt(~a).astype('f')

def samples(points):
    p=np.asarray(points,'f')
    s=np.r_[0,np.cumsum(np.linalg.norm(np.diff(p,axis=0),axis=1))]
    return np.column_stack([np.interp(np.arange(0,s[-1],.24),s,a) for a in p.T])

# Valley floor, folded uplands, southern pastures, Sugar Gap and the north fork.
# Overlapping ridges shape a large watershed before any local road cuts.
height=1.03*sin(.020*x+.62*sin(.044*z))*cos(.028*z)+.68*sin(.052*z+.014*x)+.25*cos(.066*x-.075*z)
for u,v,r,t,y in [
 (85,48,143,116,31),(241,52,142,94,21),(350,100,76,81,10),
 (421,42,87,124,17),(656,22,123,144,22),(785,101,111,108,19),
 (897,13,157,83,25),(1169,54,84,85,27),(11,228,91,167,14),
 (407,222,83,44,11),(574,268,93,48,5),(104,692,100,92,12),
 (53,819,93,123,17),(218,650,78,60,6),(426,857,97,80,15),
 (669,878,103,91,8),(875,890,78,70,9),(1144,639,108,65,10),
 (948,600,47,46,5),(876,277,49,48,9),(1137,349,105,74,4),
 (405,629,106,56,3),(646,649,92,65,3),(196,530,82,75,4),
 (501,720,112,82,4),(987,313,81,42,4),(948,724,183,113,-2.5)
]:
    height+=y*np.exp(-oval(u,v,r,t))
# Intermittent hard strata on the brows, clear of roads and inhabited plots.
fold=.5+.29*cos(x*.19+z*.09)+.21*sin(z*.38-x*.1)
for u,v,r,t,a in [(223,116,73,30,6),(355,114,42,35,5),(769,207,58,49,5),(69,757,54,21,4),(433,825,48,22,5),(923,641,34,34,3)]:
    # Broken escarpments with asymmetric noses and a soft uphill side.
    s=np.s_[max(0,v-2*t):v+2*t,max(0,u-2*r):u+2*r]
    dx=(x[s]-u)/r
    dz=(z[s]-v)/t
    crest=1-(dx+.29*dz)**2-(dz+.23*sin(4*dx)+.14*sin(9*dx))**2+.37*(fold[s]-.5)
    height[s]+=a*clip((crest+.1)*2.1)*clip((.74+dz+.21*dx)*1.4)
# Slate Run. Concentric benches eroded asymmetrically on the south rim.
quarry = next(g for g in shape(plan['water']).geoms if g.centroid.x>1000 and g.centroid.y<200)
quarry_water=np.zeros(size,bool)
fill(quarry_water,quarry,True)
pit_dist=distance(quarry_water)
q_amplitude=clip((234-z)/74)*clip((x-906)/85)
quarry_shelf=np.zeros_like(height)+1.0
for margin,rise in [(3,3.5),(12,4.5),(23,5.5),(38,5.)]:
    quarry_shelf+=rise*clip((pit_dist-margin+sin(.27*x+.11*z)+.7*cos(.32*z))/2.2)
pit_bed=quarry_shelf*(.49+.51*q_amplitude)
height+=(pit_bed-height)*(1.-clip((pit_dist-41)/41))

# Creek plan polygon is the authority for the shoreline. Stationing samples
# below describe the thalweg for local flow and downstream ledge heights.
channel=np.array([[401,-20],[415,38],[452,71],[461,101],[492,124],[544,139],[572,151],[599,199],[640,216],[692,221],[713,241],[697,273],[704,294],[747,327],[756,355],[750,388],[769,426],[767,450],[757,485],[772,531],[763,574],[786,608],[760,647],[790,680],[842,710],[899,739],[960,764],[1022,792],[1088,836],[1113,909]])
creek=LineString(channel)
cpath=samples(channel)
rivers=np.zeros(size,bool)
for g in shape(plan['water']).geoms:
    fill(wet,g,True)
    if g.bounds[1]<0:
        fill(rivers,g,True)
    else:
        p=g.centroid
        level=-2 if p.x>900 else (-1 if p.y>500 else 1)
        fill(wet_surface,g,level)
wc=np.nonzero(rivers)
i=cKDTree(cpath).query(np.stack([x[wc],z[wc]],axis=1))[1]
tan=cpath[(i+35).clip(0,len(cpath)-1)]-cpath[(i-35).clip(0,len(cpath)-1)]
bearing=np.zeros(size,'u1')
bearing[wc]=np.uint8(1+np.rint((np.arctan2(tan[:,1],tan[:,0])+pi)*62/(2*pi)))
# No fall through the lake, no submerged crest beneath a bridge.
bearing[rivers&(z>=732)&(z<856)]=0
def stage(u,v):
    return cKDTree(cpath).query([u,v])[1]
wet_surface[wc]=-4.
for uv,rise in [((417,42),3),((440,60),2),((458,92),2),((478,112),.5),((584,174),2),((599,199),2),((689,220),1),((703,293),.5),((736,319),.5),((755,380),1),((771,533),1),((775,592),.5),((770,662),.5)]:
    wet_surface[wc]+=rise*(i<stage(*uv))
# Avoid isolated crests at the channel bends.
shore,near=ndi.distance_transform_edt(~wet,return_indices=True)
shore=shore.astype('f')
surface=wet_surface[tuple(near)]
depth=distance(~wet)
pad(shore,surface+.5,19)
bed=surface-np.round(2*(.5+clip((depth-1)/6)+1.5*clip((depth-6)/16)))/2
bed[quarry_water]-=np.round(9*clip((depth[quarry_water]-7)/26))*.5

# Within each plan plot retain the larger valley grade but smooth the small
# waves. The 1-based ID is never randomized by streaming or stand density.
axis=np.zeros(size,'u1')
for j,(k,geometry) in enumerate(plan['fields'],1):
    shape2d=shape(geometry)
    fill(crop_index,shape2d,j)
    rows=plan['rowGuides'][j-1]
    dx,dz=np.ptp(max(rows,key=lambda a:LineString(a['coordinates']).length)['coordinates'],axis=0)
    axis[crop_index==j]=255 if dx>=dz else 0
dirt=crop_index!=0
d_field=distance(dirt)
height+=(ndi.gaussian_filter(height,11)-height)*(1.-clip(d_field/12))

# The two valley arteries and the compact service grid are graded separately.
# There is only one road level at intersections. The town road grid and the
# residential driveways take priority over individual natural slopes.
pad(box(467,450,241,144),0.,36)
pad(box(923,359,65,67),0.,27)
pad(box(151,259,90,95),3.,38)
pad(box(165,480,66,14),0.,28)
pad(box(1021,647,58,51),-2.,18)
pad(box(311,795,14,13),0.,15)
pad(box(705,466,27,25),0.,25)
pad(box(592,267,39,35),3.,28)
pad(box(1060,264,62,19),4.,24)
pad(abs(z-450)-11,0.,39)
pad(abs(x-544)-7,8.*clip((306-z)/149.)+5.*clip((90-z)/98.)+2.*clip((z-594)/110.),30)
pad(box(98,363,6,85),3.*clip((436-z)/99.),23)
pad(box(1104,356,7,95),4.*clip((427-z)/155.),23)
lane=np.zeros(size,'u1')
bridge_records=[]
bridge_levels=[4.,8.,0.,0.,-1.,0.,-2.]
# Water headroom, dock abutments and the two-segment timber crossing.
for b,y0 in zip(plan['roads']['bridge'],bridge_levels,strict=True):
    route=LineString(b['points'])
    fill(deck,route.buffer(b['width']/2+.00001,cap_style='flat'),y0)
    for a0,a1 in zip(b['points'],b['points'][1:]):
        bridge_records.append([a0[0]+X0,a0[1]+Z0,a1[0]+X0,a1[1]+Z0,b['width'],y0])
    for p in [b['points'][0],b['points'][-1]]:
        if not wet[int(p[1]),int(p[0])]:
            pad(box(*p,b['width']*.6+2,b['width']*.6+2),y0,11.)
# Track line normals, rut offsets, asphalt and pedestrian paths.
rut=np.zeros(size,'u1')
normal=np.zeros(size,'u1')
paths=[]
for category,code in [('trail',9),('gravel',9),('asphalt',12)]:
    for road in plan['roads'][category]:
        points=road['points']
        # The relocated Red Finch apron replaces the old service cut.
        if category=='trail' and points[0] in ([544,431],[300,378],[474,373]):
            continue
        # Approach Eastlake on the actual deck centerline (not a chord
        # through the south bank), keeping both wheel tracks on timber.
        if category=='gravel' and [843.,707.] in points:
            k=points.index([843.,707.])
            points=points[:k]+plan['roads']['bridge'][4]['points']+points[k+1:]
        width=road['width']
        section=LineString(points).buffer(width/2)
        fill(lane,section,code)
        if category=='gravel': paths.append(samples(points))
# Field access may cross the shoulder, never the painted carriageway.
asphalt=lane==12
for k in ['marginTracks','fieldEntrances','fieldPaths']:
    for part in plan[k]:
        fill(lane,shape(part).buffer(1.4 if k=='fieldEntrances' else .92),9)
lane[asphalt]=12
pts=np.vstack(paths)
directions=np.vstack([np.gradient(a,axis=0) for a in paths])
directions/=np.maximum(np.linalg.norm(directions,axis=1,keepdims=True),.0001)
q=np.nonzero(lane==9)
pos=np.stack([x[q],z[q]],axis=1)
sep,index=cKDTree(pts).query(pos)
cross=np.column_stack([-directions[index,1],directions[index,0]])
lat=np.sum((pos-pts[index])*cross,axis=1)
signed=(sep<2.96)&(sep*sep-lat*lat<.38)
normal[q]=np.where(signed,1+np.rint((np.arctan2(cross[:,1],cross[:,0])+pi)*254/(2*pi)),0)
rut[q]=np.where(signed,np.rint(128+lat*32),0)
lane[q]=np.where(signed&(np.abs(lat)<.52),10,9)
track=(lane>0)&(lane<11)
d_road=distance(lane>0)

# Ordered design profiles at route vertices. Ease in lateral earth cuts and
# interpolate longitudinally. The shared junctions at Pine Knob, Century
# Gap and the old railway yard have matching end grades in each direction.
def grade(category,idx,levels,shoulder=17):
    road=plan['roads'][category][idx]
    pp=np.array(road['points'])
    if len(pp)!=len(levels):
        raise ValueError('Recheck road design profile after layout edit')
    path=samples(pp)
    s=sub(LineString(pp),shoulder+5)
    r,point=cKDTree(path).query(np.stack((x[s],z[s]),axis=-1))
    d=np.r_[0,np.cumsum(np.linalg.norm(np.diff(pp,axis=0),axis=1))]
    ramp=np.interp(point*.24,d,levels)
    height[s]+=(ramp-height[s])*(1.-clip((r-road['width']/2-1)/shoulder))

grade('trail',0,[24,24,17,3],25)
grade('trail',1,[13,10,8,4,3])
grade('trail',2,[7.5,6,4,4,9,17,12,9],25)
grade('trail',7,[14,10,6,3])
grade('trail',8,[0,3,10,10,5])
grade('gravel',3,[.5,7,10,15,19,24],22)
grade('gravel',4,[7.5,8,10,13,15.5,19],22)
# Slate Run crosses a high saddle on its way down to the flooded basin.
grade('gravel',6,[4,4,4,4,4,4,6,9,10,10,9,6,3.5,2,1],11)
grade('gravel',12,[3,7,12,14,14,12,5,3,0,1,2,2,2,2,2,2])
height+=(ndi.gaussian_filter(height,4)-height)*(.7*(1.-clip(distance(track)/6)))

# Finished plot heights. 1996 building sources remain at their own pivots.
levels={20:3,**dict.fromkeys(range(59,64),3),64:24,65:13,66:3,67:3,68:4,69:4,
        76:1,77:3,78:2,79:3,80:2,82:1,83:3,84:2,85:1,86:14,**dict.fromkeys(range(88,93),-2)}
supports=np.full(size,np.nan,'f')
drive=np.zeros(size,bool)
for b,path in zip(plan['buildings'],plan['entries'],strict=True):
    u,v=b['x'],b['z']
    level=levels.get(b['num'],0)
    w=b['lotW']/2
    back,front=b['back'],b['frontReach']
    shift=(front-back)/2
    nx,nz={'N':(0,-1),'S':(0,1),'W':(-1,0),'E':(1,0)}[b['front']]
    a0,a1=(w,(front+back)/2) if nz else ((front+back)/2,w)
    n=int(max(a0,a1)+abs(shift)+30)
    s=np.s_[max(0,int(v)-n):int(v)+n,max(0,int(u)-n):int(u)+n]
    local=np.maximum(abs(x[s]-u-nx*shift)-a0,abs(z[s]-v-nz*shift)-a1)
    height[s]+=(level-height[s])*(1.-clip((local-2)/22.))
    plot[s]|=(local<=0.)
    base=(local<=.5)
    if b['num']==20:
        base&=z[s]<=286.
    supports[s][base]=level
    if len(path)>1 and path[0]!=path[-1]:
        fill(drive,LineString(path).buffer(1.),True)
plot|=box(592.5,414,27.5,32)<=0.
supports[plot&(box(592.5,414,27.5,32)<=0.)]=0.
pen=box(909,300.5,14,9)<0.
supports[pen]=0.
plot|=pen
pad(box(467,450,241,145),0.,13)
pad(box(587,294,32,15),3.*np.clip((305-z)/19.,0,1),17)
pad(abs(z-450)-7.,0.,16)
pad(abs(x-544)-5.,8.*clip((306-z)/149.)+5.*clip((90-z)/98.)+2.*clip((z-594)/110.),12)
pad(box(98,363,5,85),3.*clip((436-z)/99.),15)
pad(box(1104,356,5,97),4.*clip((427-z)/155.),13)
pad(box(732,474,5,28),0.,11)
# Match timber ends, even on the two north bank trails where their designs
# approach diagonally. The terminal deck on each of the two piers is over
# open water and must not raise an island beneath itself.
for b,y0 in zip(plan['roads']['bridge'],bridge_levels,strict=True):
    for u,v in [b['points'][0],b['points'][-1]]:
        if wet[int(v),int(u)]:
            continue
        r=b['width']*.5+2
        pad(box(u,v,r,r),y0,8.)
# Slate Run aggregate spur. A narrow gravel throat leads between stock bays,
# leaving a flat seat behind the spoil pile and a weathered pad at the gate.
quarry_floor=box(1016,233,23,11)
pad(quarry_floor,4.,9.)
pad(box(1106,297,7.5,4.5),3.5,9.)
# Grade the outside approach to the stock pen, not the paddock itself.
pad(box(910,287,23,5),0.,9.)
# Carry the shift-house terrace to the path, then terrace down the
# bank into Clinic Green. Previously a 3 m sheer cut bounded the lot.
pad(box(219,308,17,19),3.,19.)
# Keep the two wheels at equal height on the Church Hill return.
grade('gravel',5,[0.,0.,0.,1.5,3.,0.,0.],6)
# Ease back to the level datum before meeting the main road shoulder.
pad(box(617,313,68,6),0.,2.)
height=np.where(np.isfinite(supports),supports,height)
covered=np.isfinite(deck)
height=np.where(covered&~np.isfinite(supports),np.minimum(height,deck-.5),height)
# A half-step lip keeps the bank closed. The submerged bed remains available
# to water shading. The bridge is rendered and collides separately.
height=np.maximum(height,surface+.5-0.5*np.maximum(shore-1.,0.))
height=np.maximum(height,ndi.maximum_filter(np.where(wet,wet_surface+.5,-100.),3))
y=np.where(wet,bed,np.round(height*2)*.5).astype('f')

edge=14*sin(.071*x+.028*z)+8*cos(.09*z-.021*x)+3*sin(.31*x+.19*z)
woodland=(z<236+30*sin(.018*x)+edge)|(oval(41,779,209,222)+edge*.009<1)
woodland|=((x<91+32*cos(z*.034)+edge)&(z<456+edge))|(z>816+28*cos(x*.025)+edge)|(oval(1150,831,234,277)+edge*.007<1)
woodland|=(oval(748,258,118,113)<1)|(oval(405,191,110,82)<1)|(oval(923,591,93,75)<1)
material[woodland]=1
material[(~woodland)&(sin(.04*x)+cos(.048*z)>.85)]=2
material[(shore<4.6+2*fold)]=3
material[(shore<2+fold)&(sin(.18*x)+cos(.16*z)>.52)]=5
material[(pit_dist<56)&(z<232)]=5
steep=ndi.maximum_filter(y,3)-ndi.minimum_filter(y,3)
material[(steep>1.15)&(shore>1.6)&(height>3)]=15
material[(pit_dist<40)&(steep>.95)]=15
material[(d_field<=2.)&~dirt]=19
kinds={'corn':7,'straw':8,'hay':8,'apple':16,'pear':16,'berry':16,'fallow':17,'pasture':18,'clover':18,
       'soy':16,'sun':18,'violet':18,'red':18,'melon':17,'pumpkin':17,'veg':17}
for j,(k,geometry) in enumerate(plan['fields'],1):
    material[crop_index==j]=kinds.get(k,6)
material[(quarry_floor<=.2+fold*3.5)|(box(1015,244,5,8)<0.)]=5
# Keep a clear verge beneath wayfinding boards and the Slate Run gate.
# Grove treats gravel (5) as a river bar, including small riparian trees.
# Aggregate plant footings and the truck scale have different ground use.
material[(box(1012,227,11.5,4.5)<0.)|(box(1008,240,7.5,3.)<0.)]=14
material[box(1106,297,7.5,4.5)<=0]=11
for u,v in [(426,383),(536,175),(827,443),(979,574)]:
    material[oval(u,v,2.5,2.2)<1]=13
# Trim the common, the diamond and the church lawn. Outside town,
# soften the mown boundary with small scallops of meadow and clover.
garden=(box(485,449,196,145)<0.)|(oval(585,264,47,48)<1.)
material[(material==2)&garden]=0
material[plot]=13
material[box(365,344,34,26)<0.]=13
material[box(475,400,34,16)<0.]=13
# Continuous hardstand beneath the loading apron and diner parking bays.
material[box(479,434,55,14)<=0.]=13
# West Pond: a turn on gravel before approaching the jetty front-on.
fill(drive,LineString([(319,801),(311,802),(303,802)]).buffer(1.85),True)
pasture=((material==2)&(distance(plot)<(4.+sin(.36*x)+cos(z*.41)*2.)))
material[pasture]=0
for shape_pts in [[(995,404),(994,410),(987,412)],[(394,687),(399,696),(403,697)]]:
    fill(drive,LineString(shape_pts).buffer(2.1),True)

material[drive]=11
curb=distance(lane==12)
material[curb<=1.4]=11
material[(curb<=2.6)&(box(486,450,193,147)<=0.)]=13
material[lane>0]=lane[lane>0]
# Keep the shared turning yards and the measured concrete footprints clear.
# The industrial back lane becomes hardstanding between the two workshops.
for l,r,a,b in [(114,176,215,226),(114,121,225,259),(114,176,257,275),(143,147,210,218),
                (183,225,250,271),(186,195,232,251),(187,205,286,318),
                (102,131,307,351),(127,152,303,320)]:
    apron=(x>=l)&(x<r)&(z>=a)&(z<b)&~asphalt
    material[apron]=11
# Shift change: the north canopy faces the repair shop. The east
# exit leads down to the clinic footpath behind the canteen.
for line in [[(214,269),(214,286)],[(224,302),(228,302),(228,325)]]:
    fill(material,LineString(line).buffer(1.02,join_style=2),11)
# The service road ends at the shift-house path in a truck turnaround.
material[(box(184,330,12,5)<=0.)&~asphalt]=11
material[box(184,330,10,4)<=0.]=12
# Keep the clinic pedestrian loop, ambulance access and tree sight lines clear.
for l,r,a,b in [(235,292,382,387),(235,243,386,421),(285,292,386,421),
                (237,292,418,440),(237,245,439,446),(283,291,439,446)]:
    material[(x>=l)&(x<r)&(z>=a)&(z<b)&~asphalt]=11
# Public walks are 1.83 m outside the road edge, even west of the
# residential core. Reserve another half crown at the verge for clearance.
walk_zone=box(448,450,228,146)<0.
walk_zone&=~((z<307)|(z>593))
material[walk_zone&(curb<=3.1)&(material<=2)]=13
for l,r,a,b in [(518,535,355,374),(322,346,403,438),(430,459,364,374),
                (453,494,357,367),(492,520,361,366),(508,513,365,374),
                (235,294,381,385),(234,237,384,443),(290,294,384,443)]:
    reserve=(x>=l)&(x<r)&(z>=a)&(z<b)&~asphalt
    material[reserve&np.isin(material,[0,1,2,9,10])]=13
# Preserve walking room at the church steps, ranger station and lumber
# store. Soften the sterile rectangular edge with a scalloped meadow.
for u,v,rx,rz in [(106,702,7,6),(136,330,11,14),(587,263,18,15)]:
    rim=box(u,v,rx,rz)
    edge0=(material==13)&(rim>2.5+fold*1.6)&(rim<14.)
    if u==587:
        edge0 &= ((z<247)|(x<567)|(x>606)|((z>285)&(abs(x-587)>4.)))&(z<304)
    if u==136:edge0&=(x>149)&(z>305)&(z<353)
    if u==106:edge0&=(z<710)&(x<122)&(x>90)
    material[edge0]=0
# A grassy bank either side of the church walk and a ragged meadow
# margin behind the timber shed. Leave both the path and forecourt clear.
slope=(z>286)&(z<304)&(abs(x-587)>3.+fold*1.8)&(abs(x-587)<32)
timber=(x>103)&(x<177)&(z>305)&(z<364)&((z>348+fold*5+sin(x*.26)*2)|(x>151+fold*4))
material[(material==13)&(slope|timber)]=0
material[covered]=5
material[wet]=4
crop_index[~np.isin(material,[6,7,8,16,17,18])]=0

def corners(v):
    b=np.pad(v,1,mode='edge')
    return (b[:-1,:-1]+b[1:,:-1]+b[:-1,1:]+b[1:,1:])*.25

def carriageway(col):
    # Leave stepped land intact. Ease only the sloped N/S asphalt runs
    # and their one-metre shoulders between half-block surveyed levels.
    # Use one transverse profile so pavement, paint and physics agree.
    faces = [y.copy() for _ in range(4)]
    for u,lo,hi in [(98,278,450),(300,281,310),(544,0,D),(1104,261,450)]:
        profile=y[lo:hi,u].copy()
        overpass=deck[lo:hi,u]
        on_deck=np.isfinite(overpass)
        profile[on_deck]=overpass[on_deck]
        t=np.pad(profile,3,mode="edge")
        level=sum(t[k:k+len(profile)+1] for k in range(6))/6.
        graded=np.flatnonzero((abs(level[:-1]-profile)+abs(level[1:]-profile)>.0001)&~on_deck)
        for j in graded:
            z0=lo+j
            if material[z0,u]!=12:continue
            l,r=u,u+1
            while material[z0,l-1]==12:l-=1
            while material[z0,r]==12:r+=1
            if r-l>10:continue
            l-=1
            r+=1
            for side,h in enumerate((level[j],level[j],level[j+1],level[j+1])):
                faces[side][z0,l:r]=h
            col[z0:z0+2,l:r+1]=level[j:j+2,None]
    return faces


def encode():
    # Match the CP13 Valley atlas bit layout and 50m terrain records.
    mat,flow,water=material,bearing,wet_surface
    x0,z0,w,d=X0,Z0,W,material.shape[0]
    col=walk=corners(y)
    A,B,C,D=carriageway(col)
    wet_world=mat==4
    visible=np.maximum(col,np.pad(np.where(wet_world,water,-100.),((0,1),(0,1)),mode='edge'))
    def previous(field,side):
        # Clamp only at the county boundary. A tile edge is not a wrap.
        start=J if side==1 else I
        if start==0:
            return np.take(field[sl],np.maximum(np.arange(50)-1,0),axis=side-1)
        k,l=J-(side==1),I-(side==2)
        return field[k:k+50,l:l+50]
    shade=ndi.maximum_filter(y,3)-y
    # Albedo index, lee contact, wet edge, and physical planting height.
    atlas=np.stack((mat,np.clip(shade*156,0,255),np.clip(128+(surface-y)*68,0,255)),axis=-1).astype('uint8')
    # Flow byte, zero for still ponds. Low six bits hold the tangent,
    # high two bits identify the lip, tail pool and trailing aeration.
    # Keep blue untouched for physical bed and planting heights.
    rows,cols=np.where(wet_world & (flow!=0))
    up=np.zeros(len(rows),bool)
    down=up.copy()
    tail=up.copy()
    for dz,dx in ((-1,0),(1,0),(0,-1),(0,1),(-1,-1),(-1,1),(1,-1),(1,1)):
        for scale in (1,2):
            v=(rows+dz*scale).clip(0,len(y)-1)
            u=(cols+dx*scale).clip(0,y.shape[1]-1)
            adjacent=wet_world[v,u] & (flow[v,u]!=0)
            change=water[v,u]-water[rows,cols]
            if scale==1:
                up |= adjacent & (change<0)
                down |= adjacent & (change>0)
            else:
                tail |= adjacent & (change>0)
    slope=np.select([up,down,tail],[1,2,3],default=0)
    atlas[:,:,1][wet_world]=0
    atlas[rows,cols,1]=flow[rows,cols]+64*slope
    planted=(mat==6)|(mat==7)|(mat==8)
    atlas[:,:,2][planted]=axis[planted]
    atlas[:,:,2][mat==19]=np.where((d_road>4.5)&(sin(x*.064+z*.025)+cos(z*.073-x*.024)>.03),255,0)[mat==19]
    dirtroad=(mat==9)|(mat==10)
    atlas[:,:,1][dirtroad]=normal[dirtroad]
    atlas[:,:,2][dirtroad]=rut[dirtroad]
    atlas[:,:,2][mat<=2]=np.minimum(atlas[:,:,2][mat<=2],188)
    atlas[:,:,2][mat==13]=0
    # Keep the dry meadow pigment under the orchard sign. Suppress
    # only tall growth at its feet instead of painting a green square.
    atlas[:,:,2][(mat<=2)&(oval(357,770,2.5,2.2)<1)]=255
    edge_cells=(mat<=2)|planted|((mat>=16)&(mat<=19))
    flags=np.zeros_like(mat,dtype=np.uint8)
    for dim,bit in [(1,1),(0,9)]:
        left,right=(slice(None),slice(None,-1)),(slice(None),slice(1,None))
        if dim==0:left,right=left[::-1],right[::-1]
        diff=y[right]-y[left]
        up,down=diff>.31,diff<-.31
        flags[left]+=np.where(up,bit*3,np.where(down,bit*6,0)).astype(np.uint8)
        flags[right]+=np.where(down,bit,np.where(up,bit*2,0)).astype(np.uint8)
    phase=np.rint(y*2).astype(np.int16)
    flags+=np.where(flags!=0,(phase%3)*81,0).astype(np.uint8)
    scarp=y-ndi.minimum_filter(y,footprint=ndi.generate_binary_structure(2,1))>1.5
    flags[scarp]=243+(phase[scarp]%8)
    atlas[:,:,1][edge_cells]=flags[edge_cells]
    stream=bytearray()
    def write(b):
        c=zlib.compress(b,4)
        stream.extend(struct.pack('<II',len(b),len(c)))
        stream.extend(c)
    write(atlas.tobytes())
    write(y.astype('<f4').tobytes())
    # A different length run across the next row used to leave a T-junction.
    # Share the split positions on each long edge, including across tiles.
    # At exposed risers the cliff panels have a vertex at every metre.
    tilted=(A!=B)|(B!=C)|(C!=D)
    starts=tilted|np.roll(tilted,1,1)|(A!=np.roll(A,1,1))|(np.arange(w)%TILE==0)
    knots=np.ones((d+1,w),bool)
    wall=(A[1:]!=D[:-1])|(B[1:]!=C[:-1])
    knots[1:-1]=starts[1:]|starts[:-1]|wall|np.roll(wall,1,1)
    def panel(u,v,r,t,a,b,c,e,side=0):
        # u,v and r,t are opposite corners on the map. side 1 faces along z, side 2 faces along x.
        if side==1:verts=[u,a,v,r,b,v,r,c,v,u,e,v]
        elif side==2:verts=[u,a,v,u,b,t,u,c,t,u,e,v]
        else:verts=[u,a,v,r,b,v,r,c,t,u,e,t]
        return np.array(np.broadcast_arrays(*verts),dtype='<f4').T.reshape(-1,12)
    for J in range(0,d,50):
        for I in range(0,w,50):
            X,Z=I+x0,J+z0
            sl=np.s_[J:J+50,I:I+50]
            a,b,c,e=A[sl],B[sl],C[sl],D[sl]
            # Zip north and south spans into indexed quads. If just one
            # side needs a split, the last quad becomes a triangle.
            runs=starts[sl].ravel()
            j,i=np.where(starts[sl])
            pairs=[]
            for dz in [0,1]:
                ids=np.flatnonzero(knots[J+dz:J+dz+50,I:I+50])
                off=np.flatnonzero(runs[ids])
                lengths=np.diff(np.r_[off,len(ids)])
                pairs.append((ids,off,lengths))
            counts=np.maximum(pairs[0][2],pairs[1][2])
            row=np.repeat(np.arange(len(counts)),counts)
            rank=np.arange(len(row))-(np.cumsum(counts)-counts)[row]
            ends=[]
            for ids,off,lengths in pairs:
                k=off[row]+np.minimum(rank,lengths[row])
                line=np.r_[ids,2500]
                base=X-50*j[row]
                ends.extend((base+line[k],base+line[np.minimum(k+1,off[row]+lengths[row])]))
            left0,right0,left1,right1=ends
            jj,ii=j[row],i[row]
            v=Z+jj
            panels=[np.asarray([left0,a[jj,ii],v,right0,b[jj,ii],v,
                                right1,c[jj,ii],v+1,left1,e[jj,ii],v+1],dtype='<f4').T]
            for side,left,right,other,opposite in [(1,a,b,D,C),(2,a,e,B,C)]:
                m,o=previous(other,side),previous(opposite,side)
                j,i=np.where((abs(left-m)>.0001)|(abs(right-o)>.0001))
                panels.append(panel(X+i,Z+j,X+i+1,Z+j+1,left[j,i],right[j,i],o[j,i],m[j,i],side))
            # Water terraces are long, with vertical joins only at pool changes.
            wet=mat[sl]==4
            j,i=np.where(wet)
            if len(j):
                y0=water[sl][j,i]
                panels.append(panel(X+i,Z+j,X+i+1,Z+j+1,y0,y0,y0,y0))
                for side in (1,2):
                    adj=previous(water,side)
                    k,l=np.where(wet & previous(wet_world,side) & (water[sl]!=adj))
                    a0,a1=water[sl][k,l],adj[k,l]
                    panels.append(panel(X+l,Z+k,X+l+1,Z+k+1,a0,a0,a1,a1,side))
            # Overview tier, continuous boundary samples + skirts for mixed resolutions.
            grid=visible[J:J+51:5,I:I+51:5]
            j,i=np.mgrid[0:10,0:10].reshape(2,-1)
            far=[panel(X+i*5,Z+j*5,X+i*5+5,Z+j*5+5,grid[j,i],grid[j,i+1],grid[j+1,i+1],grid[j+1,i])]
            for side in (1,2):
                for t in (0,50):
                    k=np.arange(50)
                    u,v=(k,t) if side==1 else (t,k)
                    a0=col[J+v,I+u]
                    a1=col[J+v+(side==2),I+u+(side==1)]
                    b0=np.interp(np.arange(51),np.arange(0,51,5),grid[t//5,:] if side==1 else grid[:,t//5])
                    a2,a3=[f[sl][np.minimum(v,49),np.minimum(u,49)] for f in ((A,B) if side==1 and t==0 else (D,C) if side==1 else (A,D) if t==0 else (B,C))]
                    hi=np.maximum(a2,b0[:-1])
                    hj=np.maximum(a3,b0[1:])
                    panels.append(panel(X+u,Z+v,X+u+1,Z+v+1,hi,hj,np.minimum(a3,b0[1:])-.018,np.minimum(a2,b0[:-1])-.018,side))
            write(np.concatenate(far).tobytes())
            write(np.concatenate(panels).tobytes())
            write(walk[J:J+51,I:I+51].astype('<f4').tobytes())
    write(water.astype('<f4').tobytes())
    write(deck.astype('<f4').tobytes())
    write(crop_index.tobytes())
    return stream

if __name__=='__main__':
    data=encode()
    manifest={'bounds':[X0,Z0,W,D],'heights':[float(y.min()),float(y.max())],
              'coverage':np.bincount(material.ravel()).tolist(),'creek_m':round(creek.length,1),
              'lots':[],'roads':[],'fields':[],'bridges':bridge_records}
    print(manifest)
    print('Bytes',len(data),'wet',wet.sum(),'deck',covered.sum(),'conflicts',np.count_nonzero(np.isfinite(supports)&(y!=supports)))
    from tempfile import NamedTemporaryFile
    for name,blob in [('land.json',json.dumps(manifest,separators=(',',':')).encode()),('land.bin',data)]:
        with NamedTemporaryFile(dir=ROOT,prefix='land-',delete=False) as out:
            out.write(blob)
        Path(out.name).replace(ROOT/name)

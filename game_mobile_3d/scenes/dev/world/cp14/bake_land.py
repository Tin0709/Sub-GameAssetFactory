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
from shapely.geometry import shape, LineString, Polygon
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
 (85,48,143,116,35),(241,52,142,94,29),(350,100,76,81,13),
 (421,42,87,124,17),(656,22,123,144,22),(785,101,111,108,27),
 (897,13,157,83,25),(1169,54,84,85,27),(11,228,91,167,14),
 (407,222,83,44,11),(574,268,93,48,5),(104,692,100,92,19),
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
    height+=a*clip((1-oval(u,v,r,t)+.4*fold)*7.)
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
wet_surface[wc]=np.interp(i, np.arange(len(cpath)), np.zeros(len(cpath)))
def stage(u,v):
    return cKDTree(cpath).query([u,v])[1]
wet_surface[wc]=-4.
for uv,rise in [((417,42),3),((440,60),2),((458,92),2),((478,112),.5),((584,174),1),((599,199),1),((689,220),1),((703,293),.5),((736,319),.5),((755,380),1),((771,533),1),((775,592),.5),((770,662),.5)]:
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
pad(abs(x-544)-7,8.*clip((306-z)/183.)+5.*clip((90-z)/98.)+2.*clip((z-594)/110.),30)
pad(box(98,363,6,85),3.*clip((436-z)/99.),23)
pad(box(1104,356,7,95),4.*clip((427-z)/155.),23)
lane=np.zeros(size,'u1')
bridge_records=[]
bridge_levels=[4.,8.,0.,0.,-1.,0.,-2.]
# Water headroom, dock abutments and the two-segment timber crossing.
for b,y0 in zip(plan['roads']['bridge'],bridge_levels,strict=True):
    route=LineString(b['points'])
    fill(deck,route.buffer(b['width']/2,cap_style='flat'),y0)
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
        if category=='trail' and points[0]==[544,431]:continue
        width=road['width']
        section=LineString(points).buffer(width/2)
        fill(lane,section,code)
        if category=='gravel': paths.append(samples(points))
for k in ['marginTracks','fieldEntrances','fieldPaths']:
    for part in plan[k]:
        fill(lane,shape(part).buffer(1.4 if k=='fieldEntrances' else .92),9)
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
# Nominal mean gradient along the Slate Run haul route; spread the climb
# between the stock yard, saddle and floor instead of crossing the benches.
haul=samples(plan['roads']['gravel'][5]['points'])
sl=np.s_[56:293,875:1125]
r,point=cKDTree(haul).query(np.stack((x[sl],z[sl]),axis=-1))
progress=point/len(haul)
ramp=(4.+7.*clip((progress-.17)/.44)-10.*clip((progress-.62)/.37))
height[sl]+=(ramp-height[sl])*(1-clip((r-4.4)/10))
# Relative local relaxation on dirt lines leaves the neighbouring terrain intact.
height+=(ndi.gaussian_filter(height,5)-height)*(.88*(1.-clip(distance(track)/7)))


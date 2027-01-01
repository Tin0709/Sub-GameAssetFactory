"""The Creek – local survey compiler. Python, numpy, scipy and OpenCV. No external map data."""
from pathlib import Path
import numpy as np
import cv2, json, sys
from scipy import ndimage as nd
from scipy.interpolate import CubicSpline
out=Path(__file__).parent
trial='--trial' in sys.argv
x0,z0,w,d=(100,-200,300,350) if trial else (-900,-750,2000,1500)
z,x=np.mgrid[z0:z0+d,x0:x0+w].astype('f')+.5
sin,cos=np.sin,np.cos
def ease(t):
    a=np.clip(t,0,1)
    return a*a*(3-2*a)
def oval(X,Z,a,b):
    return ((x-X)/a)**2+((z-Z)/b)**2
def box(X,Z,a,b):
    return np.maximum(abs(x-X)-a,abs(z-Z)-b)
# Three folded ridges, an east knoll above the mill, and the high meadow.
h=2.3*sin(x*.021+sin(z*.01))*cos(z*.024)+1.25*sin(z*.055+x*.014)+.36*cos(x*.084+z*.097)
for X,Z,a,b,H in [(-620,-494,406,135,52),(-105,-540,270,189,32),(460,-582,292,124,48),(932,-310,144,263,55),(-815,435,185,325,46),(-240,696,190,124,31),(965,612,315,151,18),(280,-85,48,39,22),(225,121,49,40,10),(-403,-102,102,76,18),(-191,313,115,95,14),(457,464,176,169,8)]:
    h+=H*np.exp(-oval(X,Z,a,b))
h+=ease((1-oval(294,-78,26,28))*5)*3.5
town=box(-4,5,105,101)
yard=box(159,-2,59,60)
pad=np.minimum(town,yard)
h*=ease(pad/39)
h+=ease((1-oval(364,-98,84,51))*.93)*5
def level(dst,y,fade):
    h[:]=y+(h-y)*ease(dst/fade)
level(box(364,-98,12,12),6,23)
# Creek centreline indexed by downstream distance, including a wide pool and riffles.
keys=[[-946,-355],[-730,-262],[-602,-301],[-467,-199],[-295,-231],[-132,-177],[-46,-189],[53,-179],[133,-115],[220,-140],[299,-156],[374,-177],[488,-116],[613,-89],[654,24],[612,171],[705,284],[681,407],[776,545],[793,789]]
def spline(k):
    t=np.r_[0,np.cumsum(np.linalg.norm(np.diff(k,axis=0),axis=1))]
    return CubicSpline(t,k)(np.arange(0,t[-1],.4))
p=spline(keys)
s=np.cumsum(np.linalg.norm(np.diff(p,axis=0,prepend=p[:1]),axis=1))
idx=np.zeros(h.shape,'i')
for i,(u,v) in enumerate(p):
    if x0<=u<x0+w and z0<=v<z0+d:idx[int(v-z0),int(u-x0)]=i+1
dist,ij=nd.distance_transform_edt(idx==0,return_indices=True)
travel=s[idx[tuple(ij)]-1]
radius=5.65+1.24*sin(travel*.046)+1.14*sin(travel*.083)+4*np.exp(-oval(189,-125,33,18))
bank=dist-radius
# Five outcropping shelves cut across the active channel. Use continuous
# stream coordinates here instead of the nearest metre of centreline, so
# each streamline drops once without making a row of straight weirs.
station=travel.copy()
for number,lip in enumerate(np.arange(460.,s[-1],460.),1):
    j=np.searchsorted(s,lip)
    tangent=p[j+10]-p[j-10]
    tangent/=np.linalg.norm(tangent)
    patch=(np.abs(travel-lip)<12)&(bank<12)
    dx=x[patch]+.5-p[j,0]
    dz=z[patch]+.5-p[j,1]
    along=dx*tangent[0]+dz*tangent[1]
    cross=dz*tangent[0]-dx*tangent[1]
    offset=1.58*sin(.69*cross+number)+.61*cos(1.29*cross-number)+.23*cross
    # Keep the last shelf downstream of both wheel tracks at the ford.
    if number==5:offset+=4.4
    station[patch]=lip+along-offset*(1.-ease((bank[patch]-1.)/9.))
water=-1.55-np.floor(station/460)*.5
del station
# Encode downstream direction only under water. Zero denotes a still pool.
tangent=p[np.minimum(len(p)-1,np.arange(len(p))+23)]-p[np.maximum(0,np.arange(len(p))-23)]
bearing=(1+np.rint((np.arctan2(tangent[:,1],tangent[:,0])+np.pi)*254/(2*np.pi))).astype('uint8')
flow=bearing[idx[tuple(ij)]-1]
# Farm impoundment with two feeder coves, western crescent and southern oxbow.
for X,Z,a,b,bend,skew in [(285,90,22,14,.24,.31),(-486,335,32,23,-.49,-.45),(399,319,18,28,.68,.12)]:
    u,v=(x-X)/a,(z-Z)/b
    axis=u+bend*(v*v-.32)*1.8+skew*v
    pond=(np.hypot(axis,v)-1+.117*sin(5*v+u)+.061*cos(6*u-3*v))*b+sin(x*.43)*.48
    flow[pond<bank]=0
    water=np.where(pond<bank,-2.,water)
    bank=np.minimum(pond,bank)
level(bank+2,water-1.2,6)
level(np.maximum(bank,0),water-np.clip(.4-bank*.24,.45,1.65),3.3)
# Build lots and street reservations before sowing plants.
lots=[]
def lot(i,X,Z,rot,style):
    lots.append([i,X,Z,rot,style])
    level(box(X,Z,14,16),0,16)
for j,X in enumerate([-295,-258,-211,-168,-131]):
    lot('Mill-'+str(j),X if j<3 else -390-j*32,[-1,4,-5,2,-3][j],0,2*j+1)
    lot('Laurel-'+str(j),X,[107,110,106,112,108][j],180,5*j+2)
for j,X in enumerate([-257,-217,-180,-140,-102,-64,-20,22,67,103]):
    lot('Elm-'+str(j),X,174+j%3*4,180,j*5)
for j,(X,Z,R) in enumerate([(-572,54,180),(-720,-7,0),(512,55,180),(882,-12,0),(36,390,90),(38,582,90),(-47,-365,90),(-48,-571,90)]):
    # West side of the county highway, front towards +X.
    if j>=4:X=(37 if Z>0 else -46)-32
    lot('Ridge-'+str(j),X,Z,R,j+2)
clinic=box(-150,-16,37,36)
level(clinic,0,21)
roads=[(-900,24,1100,24,8),(-46,-750,-46,-92,7),(37,104,37,750,7),(-323,84,119,84,6),(-323,24,-323,143,6),(-323,143,119,143,6),(119,143,119,24,6),(-75,84,-75,143,6),(37,24,37,104,7),(-46,-92,-46,24,7)]
road=np.full_like(x,500)
for u,v,U,V,b in roads:
    road=np.minimum(road,box((u+U)/2,(v+V)/2,abs(U-u)/2,abs(V-v)/2)-b*.5)
# Wide cuts through passes, leave channel clear below decks.
cross=((abs(x+46)<16)&(abs(z+189)<14))|((abs(x-654)<14)&(abs(z-24)<16))
level(np.where(cross,120,road-3),0,25)
# County 6 sits in a broad saddle. Limit the cut around house plots and
# the highway together rather than digging three rectangular vertical pits.
if not trial:
    sl=np.s_[:475,640:1050]
    floor_cut=road[sl]<3
    for tag,bx,bz,_,_ in lots:
        if tag in ("Ridge-6","Ridge-7"):
            floor_cut|=(abs(x[sl]-bx)<=14)&(abs(z[sl]-bz)<=16)
    reach=nd.distance_transform_edt(~floor_cut)
    sx,sz=x[sl],z[sl]
    ledge=.5+.5*sin(sz*.045+sin(sx*.071))
    grade=.406+.097*ledge+.047*sin(sz*.084)
    ramp=np.maximum(0.,reach-2.)
    shelf=.91*sin(.32*ramp+.12*sin(.28*sz))*ease(ramp/7)
    cap=grade*ramp+shelf+.92*ledge*np.tanh((ramp-24.)*.56)
    h[sl]=np.minimum(h[sl],np.maximum(0.,cap))
# Sandstone ledges below the eastern lookout.
forest=(h*.076+.86*sin(.023*x+sin(z*.055))+.75*sin(z*.033)+.32*cos((x-z)*.087)+.17*cos(x*.19+z*.14))
edge=np.maximum.reduce([(-z-287+59*sin(x*.018)+44*cos(x*.028+z*.009)),(-x-702+75*sin(z*.013)),(x-871+85*cos(z*.028)),(z-655+57*sin(x*.023))])
forest+=2.1*ease((edge+85)/155)-.79
forest+=2.4*np.exp(-oval(331,-66,25,39))
forest-=2.5*np.exp(-oval(665,468,380,171))
mat=np.where(forest>.59,1,np.where(sin(x*.019+z*.011)>.33,2,0)).astype('uint8')
from parcels import FIELDS
fields=[]
level(box(264,-18,39,25),0,39)
level(box(397,-15,69,28),0,26)
# Plant the interior of each surveyed boundary. The first metres are
# kept clear for turning, and the steepest headwalls remain uncultivated.
parcel=np.zeros_like(mat)
axis_map=np.zeros_like(mat)
grade=np.hypot(*np.gradient(nd.gaussian_filter(h,4)))
for number,(owner,k,along,ring,access) in enumerate(FIELDS,1):
    line=np.zeros_like(mat)
    cv2.fillPoly(line,[np.int32(ring)-np.int32([x0,z0])],1)
    dist=cv2.distanceTransform(line,cv2.DIST_L2,5)
    mask=(dist>0)&(pad>2)&(bank>10)&(road>7)&(parcel==0)
    crop=mask&(dist>5+number%3)&(grade<(.17 if k in (6,7) else .34))
    mat[mask]=19
    mat[crop]=k
    parcel[mask]=number
    axis_map[mask]=along
    if not trial and k in (6,7,8):
        # Suppress small cross-slope ripples on worked land without
        # flattening the hill or touching the creek and road reservations.
        r,c=np.where(mask)
        sl=np.s_[r.min():r.max()+1,c.min():c.max()+1]
        yfield=h[sl]
        weight=ease(dist[sl]/14)*ease((bank[sl]-10)/10)*mask[sl]
        yfield+=weight*(nd.gaussian_filter(yfield,11)-yfield)
mat[(x<292)&(x>233)&(z< -48)&(z> -95)&(h>8)]=0
mat[(bank<4)]=3
mat[(bank<=0)]=4
mat[(bank>0)&(bank<1.8)&(cos(z*.3)>0)]=5
routes=[[[185,-32],[196,-64],[221,-75],[255,-59],[320,-41],[353,-65],[364,-88]],[[324,24],[320,-41]],[[153,24],[157,80],[189,97],[247,79],[298,65],[336,91],[340,200],[361,267],[369,276]],[[254,-55],[246,-86],[229,-103],[214,-132],[203,-184],[168,-285],[100,-480]],[[37,374],[150,353],[231,313],[311,291],[369,276],[405,283],[443,306],[480,374],[614,482],[738,565]], [[-323,143],[-375,168],[-456,291],[-586,319],[-610,420],[-700,706]], [[-255,24],[-282,-59],[-205,-148],[-146,-167]],[[1100,447],[937,438],[800,422],[678,390],[607,398]]]
# Keep existing footpaths distinct from machinery entrances.
routes.extend(f[-1] for f in FIELDS)
# Turning aprons off the existing field routes. Price hay loading is north
# of the through lane, not in the middle of its wheel tracks.
routes.extend([[(-519,67),(-522,66),(-525,65),(-532,65)],
               [(-440,24),(-439,36),(-433,47),(-432,62)],
               [(237,311),(235,309),(234,306),(234,300)]])
# One trail branching off the Bishop field drive; a west loop climbs
# across the contour rather than taking a straight line up the ridge.
bridle=[[-176,-314],[-184,-327],[-174,-342],[-183,-354],[-219,-370],
        [-243,-387],[-226,-402],[-211,-420],[-228,-433],[-262,-442],
        [-264,-457],[-243,-464],[-222,-479],[-233,-496],[-244,-512]]
trail_ids={3,6,7,len(routes)}
routes.append(bridle)
# Anglers leave Mill Road at Reed's. Meet the bank without paving the bar.
angler=[[674,38],[669,40],[666,44],[665,48],[661,51],[658,51],[655,50]]
trail_ids.add(len(routes))
routes.append(angler)
for j,path in enumerate(routes):
    line=np.zeros_like(mat)
    cv2.polylines(line,[(spline(path)-[x0,z0]).astype('int32')],False,1,1)
    delta=cv2.distanceTransform(1-line,cv2.DIST_L2,5)
    width=1.1 if path is bridle or path is angler else 1 if j in trail_ids else 2.45
    mark=(delta<width)&(bank>0)&(pad>0)
    if path is bridle:mark&=(mat!=10)
    mat[mark]=9
    if j not in trail_ids:mat[(delta<.52)&(bank>0)&(pad>0)]=10
mat[road<1.6]=11
mat[road<0]=12
mat[cross&(bank<3.5)]=3
# Protect the creek corridor against highway grading and raised fields.
h[cross&(road<1)&(bank>0)]=np.minimum(0,h[cross&(road<1)&(bank>0)])
h[bank<=0]=np.minimum(h[bank<=0],water[bank<=0]-.54)
mat[bank<=0]=4
wood=box(214,-138,3,14)
h[(wood<=0)&(bank>0)]=np.minimum(1.5,h[(wood<=0)&(bank>0)])
# Grade both abutments after the floodplain has been benched.
mat[(wood<2)&(bank>0)]=9
# Fourth crossing through a shallow riffle.
ford=box(682,390,11,3)
h[(ford<0)&(bank<=0)]=water[(ford<0)&(bank<=0)]-.21
mat[pad<=0]=13
mat[clinic<=0]=14
mat[(abs(x-119)<3)&(z>28)&(z<60)]=12
for i,X,Z,R,k in lots:
    mat[box(X,Z,14,16)<=0]=13
    if R==90:
        walk=box(X+17,Z,17,12)
    else:
        dest=143 if i.startswith('Elm') else 84 if i.startswith('Laurel') else 24
        walk=box(X,(Z+dest)*.5,12,abs(Z-dest)*.5)
    level(walk,0,8)
    mat[walk<=0]=13
    # The lot builder connects each actual parking bay to its road.

# The spur to the Holloway lane is paved continuously from Laurel.
mat[(z>80)&(z<88)&(x>=101)&(x<=119)]=11
mat[(road<=0)&(pad>0)&~cross]=12
mat[(road<=0)&cross&(bank>3.5)]=12
mat[(road<=0)&(clinic>0)&(pad>0)&~cross]=12
# Public water works at the north gateway. Keep the shoulder and lane clear.
utility=box(-68,-108,13,9)
level(utility,0,7)
mat[utility<0]=13
mat[(box(-68,-108,10,7)<0)|(box(-55,-108,5,2)<0)]=11
mat[box(364,-98,10,10)<0]=13
mat[~np.isin(mat,[9,10,13])&(h>7)&(np.hypot(*np.gradient(h))>.64)]=15
# Int16 cm elevations. Data is row major. Negative fringe for CP10's painted pavement.
h[pad<=0]=0
for i,X,Z,R,k in lots:
    h[box(X,Z,14,16)<=0]=0
h[clinic<=0]=0
h[box(364,-98,12,12)<=0]=6
mat[(h>=water)&(mat==4)]=3
for bx,bz,sx,sz in [(-535,65,8,0),(-432,65,0,-7),(234,297,0,7)]:
    level(box(bx+sx,bz+sz,10,8),0,15)
    level(box(bx,bz,7,7),0,14)
    mat[box(bx,bz,7,7)<0]=13
    mat[(box(bx+sx,bz+sz,6,5)<0)&(mat<3)]=13
# Keep the full pickup wheelbase on grade while turning west off the hay apron.
level(box(233,312,12,7),0,15)
# No stems or trunks in the bridge approaches and farm fence lines.
for bx,bz,L in [(310,18,29),(386,14,30),(332,45,41),(134,117,17),(-580,75,44),(-515,-2,38),(220,318,46),(872,81,32)]:
    strip=(abs(z-bz)<1)&(x>=bx-1)&(x<=bx+2.5*L)&(mat<3)
    mat[strip]=13
mat[cross&(road<1.25)&(mat!=4)]=11
mat[(wood<2)&(mat!=4)]=9
# Keep gangways on both sides of County Route 6 continuous.
mat[(abs(x-37)<3.5)&(z>=104)]=12
mat[(abs(x+46)<3.5)&(z<=-92)&~cross]=12
mat[(abs(z-24)<4)&((x< -114)|(x>=218))&~cross]=12
if not trial:
    # Carry the county surface over the former CP09 display pad. The stone
    # apron leaves a cut for the existing pair of tracks at the farmhouse.
    mill=(x>=116)&(x<218)
    mat[mill&(abs(z-24)<6)&~((z<24)&(abs(x-155)<3))&~((z>24)&(x<122))]=11
    mat[mill&(abs(z-24)<4)]=12
h[(mat==12)|(mat==11)&cross]=0
# Progressively bench the fording track, preserving a shallow bed.
shoal=(abs(z-390)<3)&(abs(x-682)<22)
ramp=np.abs(x[shoal]-683)*.29-5.64
h[shoal]=np.maximum(np.minimum(h[shoal],ramp),water[shoal]-.2)
mat[shoal&(h>water)]=9
mat[shoal&(h<=water)]=4
# Unequal benches at point bars and cut banks. Keep the approaches,
# existing foundations and the passable riffle independent of this grade.
riparian=(bank>0)&(bank<26)&(road>1)&(wood>2)&~shoal&~np.isin(mat,[11,12,13,14])
run=bank[riparian]
shelf=.24+.17*ease(.53+.42*sin(x[riparian]*.044)+.38*cos(z[riparian]*.065))
target=water[riparian]+.18+run*shelf
original=h[riparian]
h[riparian]=target+(original-target)*ease(run/23)
# Heightmaps sample cell centres on both sides of the deck end.
# Leave a full level landing for the capsule before starting the descent.
apron=np.minimum(box(214,-154,3,3),box(214,-122,3,3))
level(np.where((mat==4)|(bank<1.),99.,apron),1.5,10.)
# Ease machinery drives to the highway bench. Compute a bounded longitudinal
# grade along each actual curve and fade the cut into the neighbouring field.
# Build the collector trunk before its spurs. Preserving the collector
# elevation at each junction prevents a short drive digging across it.
collectors=[routes[i] for i in (0,1,4,5,2)]
graded=np.zeros_like(mat,dtype=bool)
for route_no,path in enumerate(collectors+[f[-1] for f in FIELDS]):
    track=spline(path)
    pts=np.floor(track-[x0,z0]).astype(int)
    pts=pts[(pts[:,0]>=0)&(pts[:,1]>=0)&(pts[:,0]<w)&(pts[:,1]<d)]
    if len(pts)<2:continue
    i,j=pts.T
    main_lane=route_no<len(collectors)
    slope=nd.gaussian_filter1d(h[j,i],29 if main_lane else 12)
    fixed=graded[j,i]|(road[j,i]<2)|(pad[j,i]<=0)|np.isin(mat[j,i],[11,12,13,14])
    slope[fixed]=h[j[fixed],i[fixed]]
    if road[j[0],i[0]]<1:slope[:19]=0
    for sequence in (slope,slope[::-1]):
        for ix in range(1,len(sequence)):
            sequence[ix]=min(sequence[ix],sequence[ix-1]+(.041 if main_lane else .052))
    # Reconcile both climbing and descending approaches at fixed pads.
    slope[fixed]=h[j[fixed],i[fixed]]
    for sequence in (slope,slope[::-1]):
        for ix in range(1,len(sequence)):
            sequence[ix]=max(sequence[ix],sequence[ix-1]-.048)
    x1,z1=np.maximum(pts.min(0)-19,0)
    sl=np.s_[z1:j.max()+20,x1:i.max()+20]
    src=np.zeros_like(h[sl],dtype='i')
    src[j-z1,i-x1]=np.arange(len(pts))+1
    gap,at=nd.distance_transform_edt(src==0,return_indices=True)
    strength=(1-ease((gap-2.6)/14))*ease(bank[sl]/7)*ease(road[sl]/4)
    strength[np.isin(mat[sl],[4,11,12,13,14])|graded[sl]]=0.
    h[sl]+=strength*(slope[src[tuple(at)]-1]-h[sl])
    graded[sl]|=gap<2.61
if not trial:
    # The Bishop drive skirts the level yard. Feather its fill against
    # the foundation as well as the highway after the track pass.
    sl=np.s_[:475,640:1050]
    yard_dist=np.maximum(abs(x[sl]+78)-14,abs(z[sl]+365)-16)
    h[sl]*=ease(yard_dist/6)
    # Bed the walking trail on a narrow bench. Preserve whole / half block steps.
    trail=spline(bridle)
    ix,iz=np.floor(trail-[x0,z0]).astype(int).T
    profile=nd.gaussian_filter1d(h[iz,ix],11)
    for way in [profile,profile[::-1]]:
        for n in range(1,len(way)):
            way[n]=min(way[n],way[n-1]+.091)
    xc,zc=ix.min()-12,iz.min()-12
    sl=np.s_[zc:iz.max()+13,xc:ix.max()+13]
    trace=np.zeros_like(h[sl],dtype='i')
    trace[iz-zc,ix-xc]=np.arange(len(ix))+1
    gap,indices=nd.distance_transform_edt(trace==0,return_indices=True)
    weight=(1-ease((gap-1.6)/8))*ease((-z[sl]-315)/11)
    h[sl]+=weight*(profile[trace[tuple(indices)]-1]-h[sl])
    # Two scalloped clearings and a meadow opening down the slope.
    xx,zz=x[sl],z[sl]
    opening=np.minimum(np.hypot(xx+244,zz+512)-8,
        np.hypot((xx+242-.23*(zz+461))*.73,(zz+438)*.45)-13)
    opening+=1.6*np.sin(xx*.38+zz*.44)
    mat[sl][(opening<0)&(mat[sl]==1)]=2
    level(box(-243,-464,4,4),round(float(h[750-464,900-243])*2)/2,9)
    # Pine Knob patrol cabin on the shoulder above the switchbacks.
    station=box(-244,-522,7,8)
    level(station,48.,13.)
    fringe=box(-244,-521,5.5,5.5)
    mat[(station<3)&(mat==1)]=2
    mat[fringe<.55+.46*cos(z*.93)+.27*sin(x*1.63)]=13
    mat[box(-244,-514,1,3)<0]=9
    # West Mill Road. A truck turns around behind the saw hall, avoiding
    # the Ridge driveway to the west and Hale's harvest lane to the east.
    yard=box(-666,-9,29.,22.)
    neck=np.minimum(box(-689,16,4.75,5),box(-643,16,4.75,5))
    industrial=np.minimum(yard,neck)
    level(industrial,0.,12.)
    mat[(industrial<.64*sin(.78*x)+.3*cos(z*1.61))&(road>0)]=13
    truck=np.minimum.reduce((box(-689,-.5,3.47,20.5),box(-643,-.5,3.47,20.5),
                             box(-666,-26.5,16.,3.78),
                             np.where((abs(x+666)>=16)&(z<=-19.5),np.abs(np.hypot(np.abs(x+666)-16,z+19.5)-7)-3.42,100.)))
    mat[(truck<0)&(road>0)&(mat==13)&((z<=-19.5)|(abs(x+666)>19.))]=9
    # Gravel around the log stacks, worn by forklifts at the rollway.
    # A narrow grass buffer remains on the road side of the front fence.
    milling=box(-666,-11.,19.7,22.5)+.66*sin(x*.855)+.45*cos(z*.73)
    mat[(milling<0)&(mat==13)]=11
    # Briar Run. Widen the two truck entrances, preserve room for the
    # pickup beside the weight office and break up hard shoulders with shale.
    brim=np.minimum(np.abs(x+689),np.abs(x+643))
    yard_wear=.46*np.sin(x*.84+z*.68)+.19*np.cos(x*2.-z*.38)
    turning=(z>=13)&(z<20)&(brim < 3.41+.052*(z-13.)**2+.37*yard_wear)
    mat[(mat==13)&(truck<1.14+yard_wear)&(industrial<0)]=11
    mat[(road>0)&turning]=9
    mat[(road>0)&(z>=13)&(z<20)&(brim<4.7+.051*(z-13.)**2)&~turning]=11
    stock=(abs(x+666)<19.15+yard_wear)&(z<=-1.)&(z>=-20.)
    mat[(mat==13)&stock]=11
    mat[(box(-673.6,14.4,.97,5.7)<0)&(road>0)]=9
    # West Pond: cut the bunkhouse into the upper bank. Keep the county
    # wet edge intact below the timber steps. Grade a gravel lay-by
    # through the bend, so a vehicle turning off does not straddle a lip.
    level(box(-475,298,5.,3.),1.5,6.)
    sill=box(-474,305.5,4.8,4.0)
    flare=np.minimum(box(-474,301,1.34,2.6),box(-480,302.7,2.3,2.1))
    taper=ease((z-299)/2.)*(1.-ease((z-309.5)/2.5))
    weight=(1.-ease(sill/5.))*taper
    h+=weight*(1.5-h)
    mat[(sill<.6)&(z>301)&(mat==2)]=13
    mat[(flare<.16*cos(x*1.9))&(mat==2)]=9
# Gravel forecourt and level cabin sill. Keep the river bank to the west.
if not trial:
    bait=box(674,47,6,5)
    # Flared gravel throat for both slips. Leave the power tap on turf.
    turn=np.maximum(abs(x-679.)-4.-np.maximum(31.-z,0.)*.45,abs(z-30.)-2.)
    pullout=np.minimum(box(676,37,7,5),turn)
    level(np.minimum(bait,pullout),0.,5.)
    mat[bait<=0]=13
    mat[pullout<=0]=11
    # Sandstone shoulders either side of the fishing reach. Colour the
    # existing steps only. The surveyed bar and wet margin remain open.
    ledge=np.s_[32-z0:82-z0,607-x0:672-x0]
    u,v=x[ledge],z[ledge]
    for i,j,s,t in [(634,42,4.6,4.3),(628,51,2.7,3.4),(618,69,3.8,2.2),
                    (662,36,1.9,2.8),(660,58,2.2,3.3),(656,67,3.8,5.8)]:
        band=((u-i+.46*(v-j))/s)**2+((v-j)/t)**2
        mat[ledge][(band<.88+.19*cos(u*1.8+v*.77))&(mat[ledge]<=2)]=15
    meta_path=np.vstack((spline(angler)[::3],angler[-1])).round(2)
    # Restore the flat turn after grading the Oxbow through-lane. Its
    # gradual climb starts beyond the last Price Shed parking stall.
    level(box(233,312,12,7),0,15)
    # Park Street school between the two existing walks. Keep the
    # sidewalk and adjoining road atlas untouched outside its yard.
    campus=box(78,112,33,24)
    level(campus,0.,4.)
    mat[(campus<=0)&(road>0)]=13
    # County recreation grounds on the low bench behind the clinic.
    # Home faces north. Preserve a riparian corridor and the west footpath.
    fx,fz=abs(x+159.),-z-77.
    ground=np.maximum.reduce((fx-fz-16.,np.hypot(fx,fz)-67.,-fz-10.,fx-49.))
    gate=box(-105,-105,21,17)
    drive=box(-75,-126,25,3)
    turn=box(-96,-122,4,7)
    aisle=box(-95,-109,9,12)
    path=np.zeros_like(mat)
    for segment in [[(-106,-119),(-106,-95),(-120,-95),(-140,-82),(-150,-79)],
                    [(-106,-110),(-112,-110)]]:
        cv2.polylines(path,[np.int32(segment)-[x0,z0]],False,1,1)
    walk=cv2.distanceTransform(1-path,cv2.DIST_L2,5)-1.12
    terrace=box(-159,-76,23,8)
    total=np.minimum.reduce((ground,gate,drive,turn,aisle,walk-2.,terrace))
    level(total,0.,12.)
    mat[(total<0)&(road>0)]=13
    mat[(np.minimum.reduce((drive,turn,aisle,walk))<0)&(road>0)&(pad>0)]=11
# Jointed sandstone crops out only on the existing rock cuts. The beds
# follow a gentle regional dip, but the eroded face retreats in uneven
# ribs. Fade back to the original survey beside paths, lots and summits.
cliff=mat==15
cz,cx=np.nonzero(cliff)
u,v=x[cliff],z[cliff]
height=h[cliff]
inset=nd.distance_transform_edt(cliff)[cz,cx]
dip=.052*u+.034*v+.32*sin(u*.21+v*.13)
rib=.78*sin(u*.37+v*.22)+.55*cos(v*.46-u*.17)+.31*sin(u*.98+v*.51)
bed=(height+rib-dip)/3.75
shelf=np.floor(bed)+ease(((bed%1)-.34)/.32)
face=dip+3.75*shelf
h[cliff]+=ease((inset-.6)/2.1)*(.77*(face-height)+.15*rib)
def fold_meadow():
    # Eastern Meadows: two low spurs running out above the old ford,
    # feathering down to the track. Keep the compacted verges and the bed
    # at their surveyed heights. Round once, in tiles.encode, never here.
    s=np.s_[330-z0:506-z0,530-x0:699-x0]
    u,v=x[s]-617.,z[s]-420.
    toe=nd.distance_transform_edt((mat[s]==0)|(mat[s]==2))
    fade=ease((toe-4.)/12.)*ease((1.-(u/78.)**2-(v/81.)**2)*3.)
    def roll(dx,dz,width,depth,tilt=0.):
        return np.exp(-((u-dx)/width)**2-((v-dz-tilt*(u-dx))/depth)**2)
    ridge=(.48*roll(-3.,4.,16.,6.,.43)-.37*roll(12.,-8.,19.,8.,.3)
           +.44*roll(-16.,-22.,20.,7.,-.27)-.34*roll(-8.,23.,25.,9.,-.48)
           +.62*roll(11.,37.,18.,7.,.55)-.43*roll(-34.,-39.,21.,6.,.23))
    # Two scales of short finger ridges above the swale.
    drift=.12*sin(.198*u-.063*v+.82*cos(v*.164))*cos(.235*v+.39*sin(.118*u))
    h[s]+=fade*(1.31*ridge+drift)
    # South of the cart track an old drainage hollow separates two noses.
    # Lower the crest on the river side rather than extending the bank.
    s=np.s_[435-z0:593-z0,540-x0:754-x0]
    u,v=x[s]-647.,z[s]-514.
    toe=nd.distance_transform_edt((mat[s]==0)|(mat[s]==2))
    fade=ease((toe-5.)/11.)*ease((1.-(u/105.)**2-(v/76.)**2)*3.6)
    cheek=u+.43*v+2.4*sin(v*.108)
    swell=1.09*np.exp(-((cheek-14.)/9.)**2-((v+7.)/25.)**2)
    gully=-1.24*np.exp(-((cheek-29.)/7.7)**2-(v/28.)**2)
    saddle=.84*roll(41.,-12.,16.,7.,-.61)-.8*roll(-13.,14.,18.,6.4,-.52)
    finger=1.03*roll(-36.,14.,8.,24.,.58)-.96*roll(-50.,21.,8.,25.,.44)
    h[s]+=fade*(swell+gully+saddle+finger+.16*cos(.24*u+.59*sin(.21*v))*sin(.174*v-.1*u))
def scallop_stream():
    # Below the high cut near the timber bridge, grade two noses around
    # a narrow swale. Keep the foot of the gravel bar and bridge landings.
    s=np.s_[-155-z0:-94-z0,219-x0:301-x0]
    a=x[s]-257.
    t=bank[s]-11.
    turf=np.isin(mat[s],[0,1,2])
    def lobe(at,width,tilt,mid,reach):
        edge=a-at-tilt*t-1.7*sin(t*.31+at*.08)
        return np.exp(-((edge/width)**2+((t-mid)/reach)**2))
    weight=ease((nd.distance_transform_edt(turf)-.75)/4.)
    weight*=ease((36.-abs(a))/9.)*ease((19.-abs(t-8.))/5.)*ease((-z[s]-97.)/6.)
    # Avoid terrace-height chatter across the steepest ledges.
    base=h[s]
    nose=1.56*lobe(-9.,6.3,-.48,.5,11.)+.92*lobe(9.,5.6,.16,.3,8.6)
    runnel=-1.86*lobe(.84,5.4,-.37,2.,12.4)-1.33*lobe(-21.,5.1,.39,1.,10.)
    spur=.78*lobe(-26.,5.,.36,3.,7.6)-.91*lobe(19.,4.5,-.16,3.,9.)
    banked=nose+runnel+spur
    # Two scalloped ledges above the high-water mark.
    bench=t+.086*a+1.7*sin(.21*a)
    over=.95*sin(.57*bench+.43)*np.exp(-.009*(t-2.)**2)
    wedge=1.34*lobe(-12.,9.,-.74,7.,11.)-1.56*lobe(-2.7,9.,-.33,4.,14.)
    # A shallow diagonal hollow running up towards the wooded divide.
    rib=a+.56*t-5.3-1.18*sin(.43*t)
    crown=ease((t-1.)/14.)*np.exp(-((t-16.)/13.)**2)
    finger=(-2.67*np.exp(-(rib/6.6)**2)+1.56*np.exp(-((rib+11.)/7.2)**2))
    relief=banked*.82+over*.87+wedge*.53+finger*crown+.18*cos(.54*a-.25*t)
    # Constrain new grades while holding the apron and bars fixed.
    fixed=weight<=0.
    prior=base.copy()
    target=prior+relief*weight
    # Adjacent faces alone leave 1.5 m diagonal corners that catch Jade.
    moore=nd.generate_binary_structure(2,2)
    for _ in range(28):
        low=nd.maximum_filter(target,footprint=moore)-.92
        high=nd.minimum_filter(target,footprint=moore)+.92
        target=np.where(fixed,prior,.5*(np.maximum(low,target)+np.minimum(high,target)))
    base[:]=target

if not trial:
    fold_meadow()
    scallop_stream()
    from alder_run import shelf, run_samples
    shelf(x,z,h,mat,x0,z0)
    # Bare earth left by a shallow seasonal wash, never a cart route.
    # Surface 9 far from tracks has no wheel coordinate. Maintain a grass
    # buffer against the living creek, including its shallow banks.
    patch=np.s_[-283-z0:-191-z0,-672-x0:-556-x0]
    u,v=x[patch],z[patch]
    dist,_,breadth=run_samples(u,v)
    bankline=.31*sin(u*.77+v*.28)+.24*cos(.64*v-.31*u)
    sod=np.isin(mat[patch],(0,2))
    # Inside bends keep scalloped fans of silt. Breaks of turf in the
    # straight reaches keep the wash distinct from a maintained path.
    def fan(cx,cz,r,d,tilt):
        return 1.-((u-cx)/r)**2-((v-cz-tilt*(u-cx))/d)**2
    bars=np.maximum.reduce([fan(-649,-242,7.,3.,.42),fan(-629,-234,5.5,2.7,.54),
        fan(-613,-224,8.8,3.7,.33),fan(-585,-251,4.1,7.,.64),
        fan(-592,-236,8.,3.8,-.52),fan(-617,-212,6.2,3.,-.37)])
    margin=.92*breadth-.86+bankline+.57*sin(.33*u-.36*v)
    tongue=((dist<margin)&(breadth>.9))|(bars+.27*bankline>.04)
    dry=nd.distance_transform_edt(sod)>5.
    mat[patch][tongue & dry]=9
    # Broken sandstone ribs on the high side of each fan. Surface 15
    # participates in the same scree, stone-foot and shadow checks as cliffs.
    ribs=np.maximum.reduce([fan(-643,-231,4.8,2.6,.46),fan(-638,-228,2.6,1.9,.37),
        fan(-605,-248,3.,4.2,-.44),fan(-599,-250,1.6,1.45,.31),
        fan(-574,-233,3.7,2.4,-.64),fan(-623,-218,2.,1.65,.14),
        fan(-664,-248,3.,2.1,.25)])
    mat[patch][dry & (ribs+.33*bankline>0.)]=15
    # Spring-fed pool in the closed hollow. Flood only the connected
    # depression below the -1.5 m contour, using the compiled bed heights.
    basins,_=nd.label(np.rint(h[patch]*2)<-3)
    seed=basins[-213+283,-619+672]
    assert seed
    pool=basins==seed
    assert np.all(dry[pool]) and np.all(mat[patch][pool]!=15)
    flow[patch][pool]=0
    water[patch][pool]=-1.5
    mat[patch][pool]=4
    # A gravel thread on the eastern arm runs into the head of the pool.
    # The western overflow is completely dry except at the confluence.
    thread=(dist<.84+.22*bankline)&(u>-612)&(v<-224)&(v> -259)
    lip=nd.distance_transform_edt(~pool)
    shingle=(lip<1.78+.64*bankline)&((v<-219)|(u< -623)|(v> -212))
    gravel=dry & ~pool & ((thread | shingle) & (mat[patch]!=15))
    mat[patch][gravel]=5
    from twin_ledges import narrow
    narrow(x,z,h,mat,water,x0,z0)
    from pine_glade import carve
    deerlick,shallow=carve(x,z,h,mat,water,flow,x0,z0,spline)
    from oxbow import wash
    wash(x,z,h,mat,water,flow,x0,z0)
    from hemlock import east_bank
    east_bank(x,z,h,mat,water,x0,z0,ease)
    from camp_track import grade as camp_grade, landing
    camp_trail=camp_grade(x,z,h,mat,x0,z0)
    canoe_trail=landing(x,z,h,mat,x0,z0)
    from lookout_track import grade as lookout_grade
    lookout=lookout_grade(x,z,h,mat,x0,z0)
    from ledge_track import grade as ledge_grade
    ledge=ledge_grade(x,z,h,mat,x0,z0)
    from west_pond import shore
    shore(x,z,h,mat,water,flow,x0,z0)
    from station_pad import terrace
    terrace(x,z,h,mat,x0,z0,ease)
    from slate_run import excavate, HAUL
    quarry=excavate(x,z,h,mat,water,flow,x0,z0,ease,spline)
    routes.append(HAUL)
    from radio_track import grade as relay_grade
    radio_track=relay_grade(x,z,h,mat,x0,z0)
    routes.append(radio_track)
# A dry voxel next to a pool must reach its surface even after quantisation.
wet=mat==4
rim=nd.maximum_filter(np.where(wet,water,-100.),footprint=nd.generate_binary_structure(2,1))
h[~wet]=np.maximum(h[~wet],np.ceil(rim[~wet]*2)*.5)
for number,(owner,k,along,ring,access) in enumerate(FIELDS,1):
    count=int(np.count_nonzero((parcel==number)&(mat==k)))
    fields.append([*access[-1],k,count,owner,along,access[0]])
clipped=p[(p[:,0]>=x0)&(p[:,0]<x0+w)&(p[:,1]>=z0)&(p[:,1]<z0+d)]
meta=dict(bounds=[x0,z0,w,d],lots=lots,fields=fields,roads=roads,creek_m=round(float(np.linalg.norm(np.diff(clipped,axis=0),axis=1).sum())),heights=[round(float(h.min()),2),round(float(h.max()),2)],coverage=np.bincount(mat.ravel()).tolist())
name='trial' if trial else 'fork'
if not trial:
    # Preserve surveyed stations so the map and the Jade replay trace the
    # same curves as the ruts. Do not draw a line across a pool by joining
    # the sparse design control points directly.
    meta["quarry"]=quarry
    meta["camp_trail"]=camp_trail
    meta["canoe_trail"]=canoe_trail
    meta["lookout_trail"]=lookout
    meta["ledge_trail"]=ledge
    meta["radio_track"]=radio_track
    meta["lanes"]=[]
    for path in collectors:
        points=np.vstack((spline(path)[::9],path[-1]))
        meta["lanes"].append(points.round(2).ravel().tolist())
    meta["reed_trail"]=meta_path.tolist()
    meta["glade_trail"]=deerlick
    meta["glade_ford"]=shallow
    meta["bishop_trail"]=np.vstack([trail[::8],bridle[-1]]).round(2).tolist()
    meta["bishop_m"]=round(float(np.linalg.norm(np.diff(trail,axis=0),axis=1).sum()))
(out/(name+'.json')).write_text(json.dumps(meta,indent=1)+'\n')
print(name,meta['heights'],meta['coverage'],meta['creek_m'])

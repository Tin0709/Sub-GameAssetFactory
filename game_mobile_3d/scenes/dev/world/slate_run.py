"""Slate Run Stone, a closed hillside cut on the west toe of East Bluff."""
import numpy as np
from scipy.spatial import cKDTree
from scipy import ndimage as nd

# From the north shoulder of Mill Road through the scale yard, around
# the west lip and down the old haul ramp. The last bend ends at the bar.
HAUL=[[741,19],[741,5],[738,-19],[726,-51],[719,-91],[703,-133],
      [697,-166],[697,-193],[682,-209],[660,-228],[655,-251],
      [661,-284],[670,-312],[683,-329],[698,-340],[712,-338]]

def weigh_office(X,Z,Y,K,ease):
    # Cell centres. The last metre of the pad overlaps the existing
    # gravel yard. Keep the west, north and south shoulders sodded.
    distance=np.hypot(np.maximum(abs(X-672.)-5.,0.),np.maximum(abs(Z+184.)-8.,0.))
    pad=distance==0.
    assert pad.sum()==160 and np.isin(K[pad],[0,1,2,11]).all()
    shoulder=(distance<6.)&(K<=2)
    Y[shoulder]+=(2.-Y[shoulder])*ease(1.-distance[shoulder]/6.)
    Y[pad]=2.
    K[pad]=11


def parts_store(X,Z,Y,K,ease):
    # North doors open directly onto the existing scale yard. Cut a longer
    # return through the 3 m rise behind the store than at the west office.
    distance=np.hypot(np.maximum(abs(X-711.5)-9.5,0.),np.maximum(abs(Z+164.)-6.,0.))
    pad=distance==0.
    assert pad.sum()==228 and np.isin(K[pad],[0,1,2,11]).all()
    shoulder=(distance<14.)&(K<=2)
    Y[shoulder]+=(2.-Y[shoulder])*ease(1.-distance[shoulder]/14.)
    Y[pad]=2.
    K[pad]=11


def excavate(x,z,h,mat,water,flow,x0,z0,ease,spline):
    area=np.s_[-418-z0:20-z0,603-x0:913-x0]
    X,Z,Y,K=x[area],z[area],h[area],mat[area]
    old=Y.copy()
    prev=K.copy()
    u=X-749
    v=Z+284
    # Quarry faces follow two joints in the stone. Broken benches step
    # back into the eastern hillside and pinch out on the low west side.
    a=u+.14*v
    b=v-.14*u
    cut=np.maximum.reduce([abs(a)*.98,abs(b)*1.11,.69*abs(a)+.72*abs(b),
                           .90*a-.55*b,.58*a+.85*b])
    chips=1.3*np.sin(.23*a+.41*b)+.75*np.cos(.84*a-.19*b)+.53*np.sin(.91*b)
    r=cut+chips*.66+np.sin(b*.113)*1.7+np.sin(a*.096)*2.
    rock=np.full_like(Y,-1.)
    for j,(radius,rise) in enumerate([(53,3),(62,5),(73,6),(82,6),(92,7),(99,6)]):
        line=r+1.8*np.sin(.12*a+.09*b+2.2*j)
        # Double cuts split the tallest face, leaving a narrow catch shelf.
        rock+=rise*.5*((line>radius).astype(float)+(line>radius+2.2).astype(float))
    basin=r<106
    Y[basin]=np.minimum(Y[basin],rock[basin])
    floor=basin&(r<53)
    Y[floor]=-1.
    K[basin&(old-Y>.6)]=15
    K[floor]=5
    # A few low benches reclaimed by grass, with rough gravel on the apron.
    recovered=(r>57)&(r<99)&(K==15)&(np.sin(.15*a)+np.cos(.21*b)>.87)
    K[recovered]=2
    # Two old drill faces run right into the pool, with a tongue of
    # unworked stone left between them. A single slipway survives on the NW.
    line_a=(a>28)&(b>-22)&(b<15)&(a<60)&(a+.31*b<57)
    line_b=(a>-13)&(a<27)&(b>20)&(b<51)&(b-.24*a<48)
    tooth=(a<67)&(a>21)&(b>8)&(a+.64*b>46)&(b<29)
    lake=((r+1.3*np.sin(.21*b)+.5*chips<45)|line_a|line_b)&~tooth
    K[floor&~lake&((u>0)|(v>6))]=15
    Y[tooth]=np.maximum(Y[tooth],np.minimum(old[tooth],2.+3*(a[tooth]>35)))
    K[tooth]=15
    # Restore the exposed rock colour above the sandstone waterline.
    K[(r<64)&(r>49)&(u>0)&~lake]=15
    K[lake]=4
    water[area][lake]=-1.5
    flow[area][lake]=0
    Y[lake]=-1.5-.5*np.clip(np.ceil(nd.distance_transform_edt(lake)[lake]/2),1,3)
    # Former truck scale and parts yard, level enough for later buildings.
    yard=np.maximum(abs(X-699)-23,abs(Z+184)-14)
    Y+=(2.-Y)*ease(1.-yard/10.)
    K[yard<=0]=11
    weigh_office(X,Z,Y,K,ease)
    line=spline(HAUL)
    metres=np.r_[0.,np.cumsum(np.linalg.norm(np.diff(line,axis=0),axis=1))]
    control=cKDTree(line).query(HAUL)[1]
    level=np.interp(metres,metres[control],[0,0,.5,1.,1.,1.5,2.,2.,2.,1.5,1.,.5,0.,-.5,-1.,-1.])
    dist,index=cKDTree(line).query(np.column_stack([X.ravel(),Z.ravel()]))
    dist=dist.reshape(X.shape)
    index=index.reshape(X.shape)
    lane=dist<3.2
    grade=ease((10.-dist)/6.)
    Y+=(level[index]-Y)*grade
    K[(dist<=4.2)&(yard>0)]=11
    K[lane]=9
    K[dist<.66]=10
    parts_store(X,Z,Y,K,ease)
    # The abandoned ramp cuts through the lip to a shallow landing.
    slip=cKDTree(spline([[712,-338],[719,-334],[726,-325],[733,-314]])).query(
        np.column_stack([X.ravel(),Z.ravel()]))[0].reshape(X.shape)
    apron=np.minimum(slip,np.hypot(X-713,Z+337)-6)
    dry=~lake
    blend=ease((9.-apron)/5.)*dry
    Y+=(-1.-Y)*blend
    K[(apron<5)&dry&~lane]=11
    K[(slip<3)&dry&~lane]=9
    Y[lake&(slip<4)]=-2.
    # Walk the old survey line down from the saddle. Follow the existing
    # half-block contours so the view only opens at the last few metres.
    path=spline([[849,-309],[858,-310],[866,-315],[876,-322],[883,-321],[891,-323],[898,-327]])
    trail=cKDTree(path).query(np.column_stack([X.ravel(),Z.ravel()]))[0].reshape(X.shape)
    K[(trail<.94+.18*np.cos(.54*X))&(K==1)]=9
    # All steep drops must expose rock; sod phase encoding ends at 4 m.
    face=Y-nd.minimum_filter(Y,footprint=nd.generate_binary_structure(2,1),mode="nearest")
    K[(face>1.5)&(r<113)&~lane]=15
    assert np.all(K[lake]==4) and not np.any(grade[lake])
    changed=(K!=prev)|(Y!=old)
    assert np.all((prev[changed]<=2)|(prev[changed]==11)), np.unique(prev[changed])
    return dict(name="Slate Run Stone",water=-1.5,area=int(basin.sum()),pond=int(lake.sum()),
                haul=np.vstack((line[::3],line[-1])).round(2).tolist())

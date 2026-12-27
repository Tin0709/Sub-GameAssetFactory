"""Deerlick Glade. A high seep on the saddle, west of the patrol cabin.
The feeder is a flooded swale, not another branch of the county river.
All heights are sampled here and quantized by the standard tile compiler.
"""
import numpy as np
from scipy import ndimage as nd
from scipy.spatial import cKDTree

# A narrow walking path along the southern, drier bank. The public map
# gets only this route. The ford is a survey replay, not a second road.
TRAIL=[[-244,-512],[-252,-510],[-261,-506],[-272,-509],[-283,-510],
       [-295,-506],[-303,-497],[-313,-490],[-329,-488],[-342,-484],
       [-352,-486],[-362,-492],[-374,-493]]
FORD=[[-362,-492],[-362.5,-497.5],[-362.5,-506.5],[-362,-515],[-363,-519]]
SPRING=[[-317,-504],[-322,-503],[-328,-500],[-333,-495],[-338,-495],
        [-343,-497],[-350,-494],[-356,-495],[-360,-501],[-366,-503],
        [-371,-502],[-381,-509]]
WATER=43.5


def carve(x,z,height,kind,water,flow,x0,z0,spline):
    window=np.s_[-556-z0:-449-z0,-454-x0:-238-x0]
    u,v=x[window],z[window]
    soil=kind[window]
    grade=height[window]
    points=np.column_stack((u.ravel(),v.ravel()))

    def smooth(t):
        t=np.clip(t,0.,1.)
        return t*t*(3.-2.*t)

    def swell(a,b,s,t,tilt=0.):
        return 1.-((u-a)/s)**2-((v-b-(u-a)*tilt)/t)**2

    def route(line):
        bends=np.vstack((spline(line),line[-1]))
        distance=cKDTree(bends).query(points)[0].reshape(u.shape)
        return distance,np.vstack((bends[:-1:7],line[-1])).round(2).tolist()

    path,guide=route(TRAIL)
    ford,_=route(FORD)
    stream,_=route(SPRING)
    # Stagger the two coves and keep a shoulder of rock pointing out
    # into the water. Only the small inlet has a safe shallow crossing.
    edge=.28*np.sin(.68*u-.46*v)+.24*np.sin(1.13*v+.31*u)
    wave=.72*np.cos(.16*u+.21*v)+.43*np.sin(.31*v-.08*u)
    lobe=np.maximum.reduce([swell(-388,-509,18.4,10.3,.27),
        swell(-396,-514,11,8.2,-.19),swell(-382,-514,7.7,5.4,.08)])
    cut=np.maximum(0.,swell(-391,-499,6.,6.,-.52))
    lip=-4.9*lobe+wave+.72*edge+3.3*cut
    reed=stream-1.14+.16*np.cos(u*.41+v*.27)+.32*edge
    bowl=np.minimum(lip,reed)
    wet=nd.binary_fill_holes(bowl<=0.)
    labels,count=nd.label(wet)
    assert count==1, np.bincount(labels.ravel())
    depth=nd.distance_transform_edt(wet)
    rim=nd.distance_transform_edt(~wet)
    grain=.17*wave+.08*edge
    # A winding divide on the downhill side, pockets of exposed shale
    # on the opposite slope, and gently falling shelves in the grass.
    ribs=np.maximum.reduce([swell(-408,-502,9,3,-.58),
        swell(-392,-498,3.6,4.,-.2),swell(-385,-527,9.,2.4,.26),
        swell(-344,-516,4.7,2.2,.5),swell(-339,-513,3.,1.4,.62),
        swell(-321,-477,6.7,2.4,-.54),swell(-305,-496,2.,1.6),
        swell(-313,-504,4.9,2.36,-.28),swell(-315,-502,2.3,1.48,.45)])
    fold=np.maximum(0.,ribs+.19*edge)
    rough=smooth((rim-1.)/7.)
    shelf=WATER+.08+.096*rim+grain+rough*(.36*np.sin(.16*u+.21*v)+.21*np.cos(.37*v-.06*u))
    weight=1.-smooth((rim-8.)/15.)
    out=grade+weight*(shelf-grade)
    out=np.maximum(out,WATER+.51*smooth(rim/6.))
    out+=1.14*fold
    out=np.where(wet,WATER-.5-.99*smooth((depth-1.)/4.),out)
    # Avoid digging into either face of the ridge outside the saddle.
    influence=1.-smooth((rim-14.)/12.)
    valid=(influence>0.)|(path<1.5)
    assert np.all(np.isin(soil[valid],[0,1,2,9]))
    grade[:]+=influence*(out-grade)
    assert np.all(grade[~wet & (rim<=2)]>=WATER)
    # Meadow fingers and shelter islands. The two stand types are the
    # same as the surrounding county, with their original half-cell seeds.
    clear=np.maximum.reduce([swell(-352,-498,60,30,.048),
        swell(-388,-505,29,21,.09),swell(-309,-493,22,14,-.58),
        swell(-337,-480,17.,12.,-.27)])
    stand=np.maximum.reduce([swell(-357,-527,12.,12.,-.21),
        swell(-320,-513,8.1,8.9,.43),swell(-371,-474,11.,14.,.06)])
    glade=(clear+.087*wave+.09*edge-.62*np.maximum(0.,stand)>0.)|(rim<5.)
    soil[glade]=np.where((wave+.64*np.sin(u*.14+v*.06)>-.67)[glade],0,2)
    rock=(ribs+.28*edge>0.) & (rim>1.)
    soil[rock]=15
    sand=(rim<1.75+.46*wave+.24*edge) & ~rock
    apron=np.maximum.reduce([swell(-352,-493,6.5,3.6,-.23),
        swell(-332,-500,5.6,2.78,-.52),swell(-383,-498,6.7,2.2,-.31),
        swell(-403,-520,5.,3.,.27),swell(-365,-505,6.,4.,.18)])
    soil[~rock & ((apron+.21*edge>0.)|sand)]=9
    soil[(sand & (np.sin(.21*u+.52*v)+wave>.24))|((ford<1.32+.23*edge)&(rim<3.7))]=5
    # Scour a narrow gravel toe into the bare earth. Keep a strip
    # of grass where tread and exposed mud nearly meet at the bend.
    soil[(soil==9) & (rim<=1.45) & (np.cos(u*.31+v*.37)+.37*edge>-.44)]=5
    soil[(soil==9) & (rim>2.) & (rim<8.) & (path<2.26)]=0
    soil[wet]=4
    flow[window][wet]=0
    water[window][wet]=WATER
    # The ranger keeps the last bends open. Taper to a softer trail at
    # the meadow lip and end it on a dry ledge looking across the pool.
    shoulder=(path<2.24)&(soil==1)
    soil[shoulder]=2
    tread=(path<.96+.13*np.sin(u*.51)+.12*wave)
    assert not np.any(tread & wet)
    soil[tread]=9
    return guide,FORD

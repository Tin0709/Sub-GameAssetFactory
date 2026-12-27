"""A dry feeder and two shoulders above the southwest point of Oxbow."""
import numpy as np
from scipy.ndimage import distance_transform_cdt, distance_transform_edt, maximum_filter, minimum_filter


def wash(x, z, h, mat, water, flow, x0, z0):
    west, north = 333, 326
    region = np.s_[north-z0:383-z0, west-x0:395-x0]
    u, v = x[region], z[region]
    y, kind = h[region], mat[region]
    # The lake elevation and the farmer's road stay on their original survey.
    dry = np.isin(kind, [0, 3, 5])
    edge = distance_transform_edt(kind != 4)
    # The old inland sag sat behind a plug of turf. Notch a lower channel
    # around the toe of the north spur, with a bench on the outside bend.
    stations = np.array([
        [351, 368, 2.5], [353, 365, 2.0], [358, 361, 1.5],
        [359, 358, .5], [362, 355, -.5], [363, 353, -1.],
        [367, 353, -1.], [370, 351, -1.5], [371, 349, -1.5],
        [374, 347, -1.5],
    ])
    bed = np.full_like(y, np.inf)
    dist = bed.copy()
    for (a,b,start),(c,d,end) in zip(stations,stations[1:]):
        t = np.clip(((u-a-.5)*(c-a)+(v-b-.5)*(d-b))/((c-a)**2+(d-b)**2), 0, 1)
        r = np.hypot(u-a-.5-t*(c-a), v-b-.5-t*(d-b))
        dist = np.minimum(dist, r)
        bed = np.minimum(bed, start+t*(end-start)+.42*np.maximum(r-1., 0.))
    ripple = .35*np.sin(u*.71+v*.31)+.26*np.cos(v*.85-u*.35)
    def lobe(a,b,l,w,skew):
        return np.hypot((u-a+(v-b)*skew)/l,(v-b)/w)
    shelf = np.minimum(lobe(355,343,14,7,.47),lobe(375,362,11,6,-.64))
    knob = np.clip((1.1-shelf+.075*ripple)*1.8,0,1)
    bank = y + (1.65+.57*ripple)*knob*np.clip((edge-3)*.25,0,1)
    grade = np.maximum(np.minimum(bank,bed),-1.5)
    work = dry & ((knob>0) | ((dist<9) & (bed<y)))
    q = np.round(y*2.)*.5
    q[work] = np.round(grade[work]*2.)*.5
    for _ in range(3):
        limit = minimum_filter(np.where(dry,q,100.),3)+1.
        q[work] = np.minimum(q[work],limit[work])
    y[work] = q[work]
    # Widen the gravel fan at the mouth. A narrow darker, scoured thread
    # winds between the buff deposits and disappears before the hay field.
    fan = lobe(372,349.5,4.6,2.7,.67)
    sand = (dist<1.5+ripple) | (fan<1.13+.12*ripple)
    kind[dry & sand & (v<366.5)] = 3
    kind[dry & ((dist<.80+.4*ripple) | ((fan<1) & (edge<1.6))) & (v<362)] = 5
    seams = np.minimum.reduce([lobe(357,349,3.1,1.9,-.8),lobe(376,356,3.3,1.8,-.68),
                               lobe(364,341,2.1,1.5,.75),lobe(381,365,2.45,1.5,-.4)])
    kind[(kind==0) & (seams<1.+.19*ripple)] = 15

    # Let the lake enter the low side of the gravel fan, at the existing
    # lake level. Retain the dry spit from (373,348) to (374,347).
    inlet = np.zeros_like(dry)
    for row, first, last in [(345,373,374), (346,372,374), (347,370,372),
                             (348,370,371), (349,370,370)]:
        inlet[row-north, first-west:last-west+1] = True
    assert dry[inlet].all()
    depth = distance_transform_cdt(~inlet, metric='chessboard')
    apron = dry & (depth <= 4)
    # One half block of water. Feather back into the grass in half steps.
    apron_limit = depth - 2.5
    q[apron] = np.minimum(q[apron],apron_limit[apron])
    q[apron & (u<371) & (v>348) & (depth==1)] = -2.
    for _ in range(2):
        q[apron] = np.minimum(q[apron],minimum_filter(np.where(dry,q,100.),3)[apron]+1.)
    # Give the foot crossing half steps on each axis. The one-block
    # bank toward open water retains its height above the shallow bed.
    cross = dry & ~inlet & (depth<=9) & (u<373) & (v<353)
    for _ in range(9):
        soil = np.where(dry & ~inlet,q,100.)
        limit = minimum_filter(soil, footprint=((0,1,0),(1,1,1),(0,1,0)))+.5
        q[cross] = np.minimum(q[cross],limit[cross])
    apron |= cross
    y[apron] = q[apron]
    kind[apron & (depth==1)] = 3
    kind[inlet] = 4
    water[region][inlet] = -2.
    flow[region][inlet] = 0
    assert q[347-north,374-west]==-1.5

    # Include diagonal steps, as a player can enter at a voxel corner.
    near = maximum_filter(np.where(dry,q,-100.),3)
    assert np.all((near-q)[dry & maximum_filter(work,3)]<=1.)
    profile = q[stations[:,1].astype(int)-north, stations[:,0].astype(int)-west]
    assert np.all(np.diff(profile)<=0) and profile[-1]==-1.5

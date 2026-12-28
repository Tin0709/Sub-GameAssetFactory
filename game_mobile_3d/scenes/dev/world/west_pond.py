"""West Pond: a shallow backwater below the fallow field and two stony spurs."""
import numpy as np
from scipy.ndimage import distance_transform_edt, label, minimum_filter


def shore(x, z, h, mat, water, flow, x0, z0):
    window = np.s_[296-z0:373-z0, -581-x0:-395-x0]
    u, v = x[window], z[window]
    y, kind = h[window], mat[window]
    dry = np.isin(kind, [0, 2, 3, 5])
    old = kind == 4
    grade = np.rint(2*y)*.5
    ripple = .41*np.cos(.74*u+.36*v)+.36*np.sin(.81*v-.38*u)

    def oval(a, b, w, d, lean=0.):
        return np.hypot((u-a+(v-b)*lean)/w, (v-b)/d)

    # Low water lies in the old meander. Retain a grass tongue at the
    # fork and a broad, half-metre-deep crossing below the shallow bar.
    def trace(points):
        gap = np.full_like(u, 100.)
        for (a,b,ra),(c,d,rb) in zip(points, points[1:]):
            t = np.clip(((u-a)*(c-a)+(v-b)*(d-b))/((c-a)**2+(d-b)**2), 0., 1.)
            gap = np.minimum(gap, np.hypot(u-a-t*(c-a), v-b-t*(d-b))-ra-t*(rb-ra))
        return gap

    low = trace([(-467,327,3.1),(-460,326,3.45),(-457,324,2.2),
                 (-455,320,1.34),(-450,319,1.12),(-446,321,1.39),
                 (-441,322,1.42),(-438,321,1.0),(-436,316,1.76),
                 (-430,314,1.1),(-427,310.5,1.12),(-423,309,1.56)])
    arm = trace([(-460,327,1.56),(-454,328,1.42),(-451,326,1.28),
                 (-447,325.5,1.21),(-442,322,1.28)])
    bed = np.minimum(low, arm)
    wet = (bed+.3*ripple < 0) & dry
    basins, count = label(wet | old)
    assert count == 1 and np.all(np.isin(kind[wet], [2, 3, 5, 0]))
    water[window][wet] = -2.
    flow[window][wet] = 0
    kind[wet] = 4
    grade[wet] = -2.5
    grade[wet & (low < -1.82) & (u < -457)] = -3.
    shore_dist = distance_transform_edt(~wet)
    land = dry & ~wet
    deposit = np.minimum(oval(-444,318,4.5,2.7,.52), oval(-457,330,6.7,2.35,-1.1))
    apron = land & (shore_dist < 9.)
    # Sand flats and alternating dark gravel, with grass at the inner bend.
    rise = np.clip((shore_dist-1.45)*.34+.058*ripple, 0., 3.)
    grade[apron] = np.minimum(grade[apron], -1.5+.5*np.rint(rise[apron]*2.))
    kind[apron & ((shore_dist < 1.25+ripple*.58) | (deposit < .92+.13*ripple))] = 3
    kind[apron & (shore_dist <= 1.) & ((low < .45) | (ripple>.42))] = 5
    kind[apron & (u > -457) & (u < -446) & (v > 321) & (v < 325) & (shore_dist>=1.4)] = 0

    # The west shoulder is partly wooded. Broad steps taper away towards
    # the club's dirt road and stop short of the southern hay headland.
    ridge = np.minimum.reduce([oval(-550,326,14.,8.,.74),oval(-536,347,10.,5.,-1.23),
                               oval(-511,356,9.,6.,-.92),oval(-569,357,9.,13.,.11)])
    reach = distance_transform_edt(~old)
    walk = trace([(-540.5,344.5,0.),(-537.5,334.5,0.),(-531.5,327.5,0.)])
    shelf = np.clip(1.92*(1.08-ridge+.073*ripple),0.,1.)
    shoulder = land & (shelf>0)
    height = shelf*(1.65+.37*ripple)*np.clip((reach-4.)*.22,0.,1.)*np.clip((walk-1.8)*.36,0.,1.)
    grade[shoulder] += .5*np.rint(2.*height[shoulder])
    seams = np.minimum.reduce([oval(-546,326,5.,2.8,1.),oval(-531,348,4.8,2.3,-1.14),
                               oval(-515,354,3.55,2.57,-.74),oval(-565,354,3.75,3.4,.87),
                               oval(-437,328,4.7,2.2,.54),oval(-427,317,3.5,2.4,-.9)])
    kind[land & (seams < 1.+.14*ripple)] = 15
    beach = oval(-498,355.8,8.8,3.8,-1.31) < 1.04+.14*ripple
    bench = land & beach
    grade[bench] = np.minimum(grade[bench], -2.+np.rint(reach[bench]*.74)*.5)
    kind[bench & (reach<5.+ripple)] = 5
    kind[bench & (reach<2.3+.32*ripple)] = 3
    # Keep masonry, access, cultivated ground and the original dock fixed.
    work = shoulder | bench | apron
    for _ in range(5):
        limit = minimum_filter(np.where(land | wet, grade, 100.),3) + np.where(apron,.5,1.)
        lower = land & (grade>limit) & (distance_transform_edt(~work)<=1.5)
        grade[lower] = limit[lower]
        work |= lower
    y[work | wet] = grade[work | wet]


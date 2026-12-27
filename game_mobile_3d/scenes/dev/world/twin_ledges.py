"""Twin Ledges. Hand-cut the two banks around station 460 m, upper fork.
World metres. Preserve the surveyed downstream flow and the single half-step.
"""
import numpy as np
from scipy import ndimage as nd


def narrow(x, z, heights, kinds, water, x0, z0):
    sl = np.s_[-336-z0:-260-z0, -622-x0:-530-x0]
    u, v = x[sl]+576.8, z[sl]+288.2
    a, t = .8*u+.6*v, .8*v-.6*u
    stone, base, pool = kinds[sl], heights[sl], water[sl]


    def fade(r):
        b = np.clip(r, 0., 1.)
        return b*b*(3.-2.*b)

    def shelf(where, offset, along, deep, rake):
        return np.exp(-((a-where)/along)**2-((t-offset-rake*(a-where))/deep)**2)

    # Asymmetric shoals and ledges. Keep a continuous thalweg through
    # the pinch. Open the south bank to the sun just below the drop.
    keys = [-37, -31, -26, -21, -15, -12, -8, -3, 0, 5, 9, 15, 20, 26, 33, 40]
    left = np.interp(a, keys, [1, -.6, -2, -3.7, -3.2, -4, -3.8, -1.5, -1.3, -3.9, -6.5, -6, -4, -2, -4, -4])
    right = np.interp(a, keys, [15, 13, 8, 5.4, 6, 3.6, 2.7, 4, 4, 7.3, 8.3, 6.4, 4.5, 6.3, 10, 12])
    left += .39*np.sin(.93*a)+.28*np.sin(1.67*a+.35*t)
    right += .45*np.cos(.89*a)+.24*np.sin(1.39*a+.51*t)
    lip = np.maximum(left-t, t-right)
    wet = stone == 4
    gap = nd.distance_transform_edt(~wet)-nd.distance_transform_edt(wet)
    influence = fade((37.-abs(a))/8.)*fade((-v+27.3)/6.)
    influence = np.where(influence>.09, influence, 0.)
    edge = gap+influence*(lip-gap)
    middle = (edge <= 0.) & (influence > 0.)
    # Diagonal corners near the change of water level can leave a
    # disconnected pixel of the downstream pool on the upper shelf.
    # Base connectivity on the whole wet slice, including the fixed rim.
    for y in (-1.55, -2.05):
        bodies, count = nd.label((edge <= 0.) & np.isclose(pool, y))
        if count > 1:
            size = np.bincount(bodies.ravel())
            stray = (bodies > 0) & (size[bodies] < 4)
            assert np.all(influence[stray] > 0.)
            middle[stray] = False
            edge[stray] = .45
    swath = influence*fade((10.-edge)/6.)
    assert np.all(np.isin(stone[swath > 0.], [0, 1, 2, 3, 4, 5, 15]))
    # Sandstone tongues descend from the dark north woods, ending
    # in smaller ribs which stand proud of the gravel at low water.
    spine = (1.28*shelf(-4., -6., 3.9, 6., .31)+.68*shelf(3., -6., 2.3, 3., -.63)
             +.93*shelf(-17., -6., 4.6, 3., .27)+shelf(19., -7., 6.6, 6.1, .17)
             +.94*shelf(-9., 6., 3.7, 4.5, -.39)+.76*shelf(21., 6.6, 2.9, 4., .16))
    grains = .23*np.sin(.92*t+.71*a)+.14*np.cos(1.27*t-.5*a)
    rock = spine+.18*grains > .32
    shoulder = np.maximum(edge, 0.)
    rise = np.where(t < left, .49, .29)
    surface = pool+.43+shoulder*rise+grains+1.52*spine-.47*shelf(8., 11., 6., 2.4, .1)
    target = base+swath*(surface-base)
    bed = pool-np.clip(.49-.235*edge-.23*spine+.23*shelf(8., 2., 6., 4., 0.), .46, 1.48)
    target[middle] = bed[middle]
    dry = (swath > 0.) & ~middle
    # Retire stone and mud codes only where the old channel has moved.
    stone[dry & np.isin(stone, [3, 4, 5])] = 1
    stone[dry & (edge < 2.7+grains)] = 3
    stone[dry & (edge < 1.15+grains+.62*np.sin(.36*a))] = 5
    stone[dry & rock & (swath > .32)] = 15
    stone[middle] = 4
    # Terrace the approach with a maximum stride of one block, while
    # keeping the wet cells and the surrounding meadow entirely fixed.
    target[dry] = np.maximum(target[dry], pool[dry]+.13)
    # A narrow joint cuts into the bluff. The clay bed steps around
    # one harder corner block before dropping into the pool.
    slot = (1.46*np.exp(-((u-4.49+.36*(v+3.1))/1.39)**2-((v+4.1)/2.83)**2)
            +.61*np.exp(-((u-6.4)/2.11)**2-((v+4.9)/1.51)**2))
    cut = dry & (slot > .1)
    target[cut] = np.minimum(target[cut], .76-slot[cut])
    toe = dry & (u > 1.1) & (u < 3.65) & (v > -3.) & (v < -.8)
    target[toe] = np.maximum(target[toe], -1.1)
    for _ in range(14):
        high = nd.minimum_filter(target, 3)+.96
        low = nd.maximum_filter(target, 3)-.96
        target[dry] = np.minimum(high[dry], np.maximum(target[dry], low[dry]))
    # Carry the joint to the waterline. These steps retain positive
    # freeboard at normal flow, with a one-metre maximum diagonal.
    for zrow, first, steps in [
        (-292, -573, [-.5, -.5, -.5, 0.]),
        (-291, -574, [-.5, -1., -1.5, -1., -.5]),
        (-290, -573, [-1.5, -2., -1.5]),
    ]:
        i, j = zrow+336, first+622
        span = np.s_[i, j:j+len(steps)]
        assert np.all(dry[span]) and np.all(steps > pool[span])
        target[span] = steps
    base[swath > 0.] = target[swath > 0.]

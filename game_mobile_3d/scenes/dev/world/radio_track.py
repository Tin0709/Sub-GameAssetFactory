"""Southwest county repeater. The access lane doubles back round the head of the draw."""
import numpy as np
from scipy.interpolate import CubicSpline, PchipInterpolator
from scipy.spatial import cKDTree

# Approach the bench from the east and leave a straight maintenance apron.
LINE = [
    (-611.5, 390.5), (-625., 390.5), (-638., 385.), (-648., 370.),
    (-662., 348.), (-676., 338.), (-691., 339.), (-700., 351.),
    (-710., 377.), (-715., 406.), (-725., 435.), (-749., 448.),
    (-769., 462.), (-787., 468.5), (-800., 468.5), (-816., 468.5),
]


def _arc(p):
    return np.r_[0., np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))]


def _fade(t):
    q = np.clip(t, 0., 1.)
    return q*q*(3.-2.*q)


def grade(x, z, h, mat, x0, z0):
    window = np.s_[310-z0:495-z0, -855-x0:-600-x0]
    u, v, y, soil = x[window], z[window], h[window], mat[window]
    t = _arc(LINE)
    tangent = (1, [-1., 0.])
    path = CubicSpline(t, LINE, bc_type=(tangent, tangent))(np.linspace(0., t[-1], 3201))
    arc = _arc(path)
    stations = np.linspace(0., arc[-1], round(arc[-1])+1)
    route = np.column_stack([np.interp(stations, arc, c) for c in path.T]).round(3)
    route[arc[-1]-stations < 23., 1] = 468.5
    gap, near = cKDTree(path).query(np.column_stack([u.ravel(), v.ravel()]))
    gap, near = gap.reshape(u.shape), near.reshape(u.shape)
    chain = arc[near]

    # Keep the collector crossfall. Ease from its 15 m landing to a 47 m summit
    # over 300 m of running grade. Match the natural hillside at each bend.
    grade_line = PchipInterpolator(
        [0., 3., 29., 73., 124., 175., 221., 268., 300., arc[-1]],
        [15., 15., 19., 22.8, 29., 33., 38.5, 44., 47., 47.])
    bench = np.hypot(np.maximum(abs(u+816.)-16., 0.), np.maximum(abs(v-460.)-13., 0.))
    # Do not regrade the windpump or its stock trough on Willow Lane.
    pump = (u > -621.) & (v >= 397.)
    terrain = (soil <= 2) & ~pump
    strength = _fade((17.-gap)/14.) * _fade((-612.-u)/4.)
    y[terrain] += ((grade_line(chain)-y)*strength)[terrain]
    assert terrain[bench <= 12.].all()
    y += (47.-y)*_fade((12.-bench)/12.)

    # Forest setback widens on the hairpin. Keep the rough shoulder out of
    # the existing pasture and leave grass at the edges of the station.
    rag = np.cos(.24*u+.11*v)+.55*np.sin(.31*v-.12*u)
    glade = (gap < 4.8+rag) | (bench < 4.+1.6*rag)
    soil[(soil == 1) & glade & ~pump] = 2
    tread = gap < 2.13+.12*rag+1.25*_fade((10.-chain)/7.)
    assert np.isin(soil[tread], [0, 1, 2, 9, 10]).all()
    soil[tread & terrain] = 9
    soil[(gap < .52) & terrain] = 10
    ix, iz = np.floor(route-[x0, z0]).astype(int).T
    assert np.isin(mat[iz, ix], [9, 10]).all()
    assert np.max(abs(np.diff(np.rint(h[iz, ix]*2)))) <= 1.
    assert np.min(np.linalg.norm(route-[-616.5,400.5],axis=1)) > 7.
    return route.tolist()

"""Pine Knob patrol path. Follow the south lip of Deerlick up to the fire watch."""
import numpy as np
from scipy.interpolate import PchipInterpolator
from scipy.spatial import cKDTree

# Metres on the county survey. Turn between the mapped bank trees at
# X -387 and -397, then traverse the ridge instead of climbing its face.
WALK = [
    (-374., -493.), (-381., -494.5), (-387., -493.6), (-391.5, -490.),
    (-394., -485.), (-401., -482.), (-415., -485.), (-429., -480.),
    (-442., -482.), (-457., -477.), (-467., -477.), (-477., -476.),
    (-487., -470.), (-499., -468.), (-513., -470.), (-526., -477.),
    (-535., -476.), (-551., -483.), (-562., -483.5), (-575., -488.5),
    (-579.5, -492.), (-579.5, -495.),
]


def grade(x, z, h, mat, x0, z0):
    window = np.s_[-530-z0:-456-z0, -600-x0:-370-x0]
    u, v, y, soil = x[window], z[window], h[window], mat[window]
    knots = np.array(WALK)

    def distances(path):
        return np.r_[0., np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))]

    t = distances(knots)
    path = PchipInterpolator(t, knots)(np.linspace(0., t[-1], 2201))
    arc = distances(path)
    stations = np.linspace(0., arc[-1], round(arc[-1])+1)
    route = np.column_stack([np.interp(stations, arc, col) for col in path.T]).round(3)
    gap = cKDTree(path).query(np.column_stack((u.ravel(), v.ravel())))[0].reshape(u.shape)
    tread = gap < 1.07 + .09*np.sin(.59*u+.17*v)
    assert np.all(np.isin(soil[tread], [0, 1, 2, 9]))

    # Protect the spring, boulder toe and original lower path. No grading
    # outside the summit. Quantization remains in the county compiler.
    apron = np.hypot(np.maximum(abs(u+578.5)-5., 0.), np.maximum(abs(v+503.5)-9., 0.))
    assert (soil[apron < 9.] <= 2).all()
    summit = apron < 9.
    rise = .21*apron[summit]
    y[summit] = np.clip(y[summit], 55.5-rise, 55.5+rise)

    # A short meadow at the turn and a ragged clearing around the watch.
    edge = np.sin(.32*u-.14*v) + .6*np.cos(.41*v+.22*u)
    patch = ((u+493.)/16.)**2 + ((v+469.)/7.)**2
    open_ground = (patch < 1.+.24*edge) | (apron < 5.+1.7*edge)
    soil[(soil == 1) & ((gap < 2.4+.34*edge) | open_ground)] = 2
    stair = (abs(u+579.5) <= 1.) & (v >= -497.5) & (v <= -494.5)
    soil[tread | stair] = 9
    ix, iz = np.floor(route-[x0, z0]).astype(int).T
    assert (mat[iz, ix] == 9).all()
    assert np.max(abs(np.diff(np.rint(h[iz, ix]*2)))) <= 1.
    return route.tolist()

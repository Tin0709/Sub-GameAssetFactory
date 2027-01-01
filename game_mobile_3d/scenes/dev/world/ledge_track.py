"""Twin Ledges footpath from the east bank up to Pine Knob."""
import numpy as np
from scipy.interpolate import PchipInterpolator
from scipy.spatial import cKDTree

# Skirt the sandstone rib, then make three long traverses under the watch.
# The final approach meets the patrol path at its last bend before the stairs.
WALK = [
    (-560.05, -291.2), (-562, -293.5), (-567, -300), (-571.5, -304),
    (-571.5, -314), (-563, -321), (-548, -326), (-537, -332),
    (-534, -339), (-538, -345), (-553, -351), (-572, -355),
    (-586, -363), (-602, -370), (-606, -377), (-603, -384),
    (-589, -391), (-566, -398), (-552, -406), (-539, -411),
    (-536, -420), (-541, -426), (-563, -433), (-578, -442),
    (-592, -451), (-594, -459), (-586, -470), (-578, -477),
    (-575, -488.5),
]


def grade(x, z, h, mat, x0, z0):
    window = np.s_[-495-z0:-285-z0, -612-x0:-528-x0]
    u, v, soil = x[window], z[window], mat[window]

    def distances(points):
        return np.r_[0., np.cumsum(np.linalg.norm(np.diff(points, axis=0), axis=1))]

    t = distances(WALK)
    path = PchipInterpolator(t, WALK)(np.linspace(0., t[-1], 3601))
    arc = distances(path)
    stations = np.linspace(0., arc[-1], round(arc[-1])+1)
    route = np.column_stack([np.interp(stations, arc, col) for col in path.T]).round(3)

    gap = cKDTree(path).query(np.column_stack((u.ravel(), v.ravel())))[0].reshape(u.shape)
    tread = gap < 1.07 + .09*np.sin(.59*u+.17*v)
    junction = np.hypot(u-WALK[-1][0], v-WALK[-1][1]) < 3.
    assert np.all((soil <= 2) | ~tread | ((soil == 9) & junction))
    ix, iz = np.floor(route-[x0, z0]).astype(int).T
    assert np.max(abs(np.diff(np.rint(h[iz, ix]*2)))) <= 1.

    # Leave the terraces intact and keep the forest close on both shoulders.
    edge = np.sin(.32*u-.14*v) + .6*np.cos(.41*v+.22*u)
    soil[(soil == 1) & (gap < 2.35+.32*edge)] = 2
    # Widen just the west bend into a worn resting shelf for the split log.
    shelf = ((u+607.9)/2.6)**2 + ((v+378.3)/1.48)**2 < 1.+edge*.15
    soil[shelf & (soil <= 2)] = 9
    soil[tread] = 9
    assert (mat[iz, ix] == 9).all()
    return route.tolist()

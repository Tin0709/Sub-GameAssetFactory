"""The seasonal wash inside the upper Sycamore bend. All distances in metres."""
import numpy as np
from scipy import ndimage as nd
from scipy.interpolate import CubicSpline, PchipInterpolator
from scipy.spatial import cKDTree


# X, Z, bed elevation, half width. Both feeders flatten into the same
# apron at the fork. The outlet peters out on the low meadow, short of
# the river. It belongs to the dry survey, never to the water network.
_RUNS = (
    [(-658,-258, 1.35, .6), (-655,-250, .34,1.1), (-647,-242,-.49,1.8),
     (-636,-240,-.72,1.1), (-629,-235,-.98,1.6), (-622,-227,-1.43,1.3),
     (-610,-225,-1.93,2.2)],
    [(-579,-269, 2.63, .6), (-588,-254,1.15,1.6), (-585,-245,-.12,1.3),
     (-593,-237,-.99,1.9), (-605,-233,-1.57,1.2), (-610,-225,-1.93,2.2)],
    [(-610,-225,-1.93,2.2), (-609,-220,-2.07,1.5), (-615,-214,-2.34,2.1),
     (-627,-211,-2.42,1.2), (-633,-205,-2.43,.6)],
)


def run_samples(x, z):
    curves = []
    for run in _RUNS:
        stations = np.asarray(run)
        points = stations[:, :2]
        length = np.linalg.norm(np.diff(points, axis=0), axis=1)
        t = np.r_[0., np.cumsum(length)]
        u = np.linspace(0., t[-1], int(np.ceil(t[-1] * 5)) + 1)
        path = CubicSpline(t, points, bc_type='natural')(u)
        profile = PchipInterpolator(t, stations[:, 2:])(u)
        curves.append(np.column_stack((path, profile)))
    curve = np.vstack(curves)
    dist, index = cKDTree(curve[:, :2]).query(np.stack((x, z), axis=-1))
    return dist, curve[index, 2], curve[index, 3]


def _fade(t):
    t = np.clip(t, 0., 1.)
    return t*t*(3. - 2.*t)


def shelf(x, z, h, mat, x0, z0):
    """Shape the two shoulders in place before the compiler rounds heights."""
    s = np.s_[-295-z0:-175-z0, -697-x0:-537-x0]
    u, v, base = x[s], z[s], h[s]
    # Keep forest roots, gravel and surveyed banks on their current ground.
    grass = np.isin(mat[s], (0, 2))
    clearance = nd.distance_transform_edt(np.pad(grass, 1))[1:-1, 1:-1]
    fade = _fade((clearance - 4.) / 9.)
    fade *= _fade((1. - ((u+617.)/76.)**2 - ((v+236.)/55.)**2) * 3.)

    # Broad overlapping noses make each step turn back into the next
    # hollow. The eastern shoulder divides the runoff from the main river.
    def nose(cx, cz, span, depth, tilt, arc):
        along = (u-cx)/span
        across = (v-cz - tilt*(u-cx) - arc*along**2)/depth
        return np.exp(-along**2 - across**2)

    relief = (1.55*nose(-642,-226,20.,9., .29,-4.)
              + .94*nose(-654,-260,14.,6., .25, 3.)
              +1.23*nose(-619,-242,15.,8., .46,-2.)
              + .69*nose(-602,-250,13.,6.,-.28, 3.)
              +1.68*nose(-576,-230,23.,9., .19,-6.)
              +1.05*nose(-592,-217,12.,7.,-.46,-2.)
              + .86*nose(-620,-219,11.,5.,-.35,-2.)
              + .66*nose(-610,-207,14.,5.,-.19, 2.)
              - .53*nose(-664,-238,13.,7.,-.52, 4.)
              - .65*nose(-567,-245,16.,5., .39, 2.))
    land = base + relief
    dist, bed, width = run_samples(u, v)
    # Keep a shallow trough even on a level bench. Round the shoulders
    # over several blocks so the grass above can still be crossed on foot.
    bottom = bed + .09*np.minimum(dist/width, 1.)**2
    cut = 1. - _fade((dist-width) / 6.)
    cut *= _fade((width-.6) / .55)
    target = land - cut*np.maximum(0., land-bottom)
    grade = base + fade*(target-base)
    # Trim high shoulders, including diagonal corners. The unrounded
    # limit keeps a single half-block rise after the final quantisation.
    for _ in range(8):
        ceiling = nd.minimum_filter(grade, size=3) + .48
        steep = (fade > 0.) & (grade > ceiling)
        if not steep.any():
            break
        grade[steep] = ceiling[steep]
    base[:] = grade

"""Wooded fingers above the High Meadow ford, east of Sycamore Creek."""
import numpy as np
from scipy.ndimage import distance_transform_edt, minimum_filter


def east_bank(x, z, h, mat, water, x0, z0, ease):
    # Lower the lip by the last wet tread and fill the one-cell scour.
    # Water surface and current stay exactly as surveyed.
    assert mat[390-z0,690-x0]==4 and np.all(mat[388-z0:391-z0,691-x0]==9)
    assert -4. < water[390-z0,690-x0] <= -3.5
    h[390-z0,690-x0] = -4.
    h[388-z0:391-z0,691-x0] = -3.5

    # The old six-wide apron met the narrow trail in a full block step.
    # Fan the eastern exit out over two rows on the outside of the turn.
    exit_bench = np.s_[387-z0:390-z0,700-x0:704-x0]
    assert np.all(mat[exit_bench]==9)
    h[exit_bench] = -.5
    h[393-z0,693-x0:704-x0] = [-2.,-2.,-1.5,-1.,-1.,-.5,-.5,0.,0.,0.,0.]
    h[394-z0,694-x0] = -1.5
    h[394-z0,698-x0] = -.5

    area = np.s_[278-z0:516-z0, 675-x0:864-x0]
    u, v = x[area], z[area]
    soil, y = mat[area], h[area]
    turf = np.isin(soil, [0,2])
    # Keep the ford, its two gravel bars and the entire footpath on grade.
    margin = distance_transform_edt(turf)
    falloff = ease((margin-6.)/12.)
    def finger(a,b,l,d,skew):
        bend = (u-a)+skew*(v-b) + 1.7*np.sin(.114*v+.032*u)
        return np.exp(-((bend/l)**2+((v-b)/d)**2))
    def rim(a,b,l,d,skew):
        return ease((finger(a,b,l,d,skew)-.075)/.925)
    north = (7.8*rim(746,348,34,39,.36) + 3.1*rim(724,368,16,20,.16)
             + 4.8*rim(784,327,30,27,.22) + 2.6*rim(772,372,22,14,-.35)
             - 1.15*rim(750,378,12,27,-.22))
    south = (5.2*rim(774,464,39,30,.72) + 2.8*rim(738,446,20,24,-.54)
             + 2.1*rim(809,451,26,17,-.46))
    band = np.maximum(north,south)
    tooth = .31*np.sin(.29*u+.18*v)+.16*np.cos(.47*v-.086*u)
    roll = np.maximum(0.,band+tooth*ease(band*.5))
    zone = (roll>0) & (margin>6.)
    y[zone] += (falloff*roll)[zone]
    # Follow seams of exposed stone above the outside bends. A broad
    # grass saddle in each arm is visible from the path along the creek.
    grit = np.maximum.reduce([
        finger(727,372,9,3.6,.52), finger(739,354,3,8,-.42),
        finger(756,364,4,4,.1), finger(749,442,8,3,-.55),
        finger(769,450,6,3,.81), finger(790,465,4,8,.41)])
    shelves = zone & (grit+.24*tooth>.48)
    soil[shelves] = 15
    # Asymmetric stands rather than solid walls of trees on both ridges.
    woods = np.maximum.reduce([
        finger(738,344,18,32,.5), finger(759,356,20,22,-.39),
        finger(715,348,10,22,-.18), finger(719,365,11,11,.4),
        finger(763,379,8,11,-.3), finger(803,345,10,22,.48),
        finger(726,381,9,10,-.15), finger(757,321,11,16,.47),
        finger(731,370,12,12,.34), finger(783,331,19,15,.53),
        finger(748,456,20,15,-.53), finger(780,467,26,19,.87),
        finger(799,450,16,12,-.11), finger(815,460,12,8,.49),
        finger(730,436,13,9,.45), finger(765,473,12,15,-.21)])
    crown = woods+.11*np.sin(.26*u+.31*v)+.09*np.cos(.65*v-.13*u)
    gap = .72*finger(743,368,10,23,.16)+.54*finger(760,449,13,12,-.42)
    soil[(roll>.02) & ~shelves & (crown-gap>.36) & (margin>9.)] = 1
    # Protect the playable slopes in all eight directions after snapping.
    top = np.round(y*2.)*.5
    # Walkable half-steps along both map axes, one block diagonally.
    # Clip only the lifted knolls, never an adjacent road or field.
    axes = ((0,1,0),(1,1,1),(0,1,0))
    for _ in range(24):
        cap = minimum_filter(top,footprint=axes)+.5
        steep = zone & (top>cap)
        if not steep.any():
            break
        top[steep] = cap[steep]
    y[zone] = top[zone]
    for dr, dc in [(0,1),(1,0),(1,1),(1,-1)]:
        assert np.max(abs(top-np.roll(top,(dr,dc),axis=(0,1)))[zone])<=1.

    # The GPU mixes sod into cells bounded by grass on both sides.
    # Let it eat into the shoulders, with a strip of exposed clay down
    # the centre. Taper at the ford and back into the open hay meadow.
    for col in range(704-x0,826-x0):
        rows = np.flatnonzero(mat[394-z0:435-z0,col]==9)+394-z0
        assert len(rows) in (1,2)
        if len(rows)==2:
            continue
        t = col+x0-704
        side = np.sin(.19*t)+.49*np.cos(.51*t)
        for step in (-1,1):
            if step*side<-.81 or (step<0 and t<3) or (step>0 and t>115):
                continue
            r = rows[0]+step
            if mat[r,col] in (0,2):
                mat[r,col]=9

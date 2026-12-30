"""Build local CP16 terrain proofs with CP14's own mesh and physics encoder.

Run with python -B tests/cp16_land_study.py DEST. No project files are replaced.
The proof archives only overlay heights for one test process at startup.
"""
from pathlib import Path
import argparse
import sys
import struct
import zipfile
import zlib

import numpy as np
from scipy import ndimage as ndi

sys.path.insert(0, str(Path(__file__).resolve().parents[1]/'scenes/dev/world/cp14'))
import bake_land as land


def read(raw, offset):
    size, length = struct.unpack_from('<II', raw, offset)
    data = zlib.decompress(raw[offset+8:offset+8+length])
    assert size == len(data)
    return data, offset+8+length


def _extrema(surface):
    """Find all closed shelves, including flat hollows larger than one cell."""
    # Place an open link between centres only when their elevations match.
    same = np.zeros((2*surface.shape[0]-1, 2*surface.shape[1]-1), bool)
    same[::2, ::2] = True
    same[::2, 1::2] = surface[:, 1:] == surface[:, :-1]
    same[1::2, ::2] = surface[1:] == surface[:-1]
    labels, count = ndi.label(same)
    group = labels[::2, ::2]
    cross = ndi.generate_binary_structure(2, 1)
    basin = np.ones(count+1, bool)
    peak = basin.copy()
    basin[group[ndi.minimum_filter(surface, footprint=cross) < surface]] = False
    peak[group[ndi.maximum_filter(surface, footprint=cross) > surface]] = False
    return basin[group], peak[group]


def _unsafe_steps(y, target, wall):
    """Each new full block has a short, two-way bypass of half steps."""
    bad = np.zeros_like(wall)
    for d in (0, 1):
        a, b = (slice(None, -1), slice(None)), (slice(1, None), slice(None))
        if d:
            a, b = a[::-1], b[::-1]
        first, last = target[a], target[b]
        rise = abs(first-last)
        old = abs(y[a]-y[b])
        # Never increase the height of a preexisting cliff.
        closed = (rise > .5) & (old <= .5)
        broken = (rise > np.maximum(old, 1.)) | (closed & ~(wall[a] & wall[b]))
        # A bypass is at most two metres to the left or right of the
        # rise. Its approach, crossing and return must all be walkable.
        # New walls lie at least three cells inside the map (no wrapping).
        bypass = rise <= .5
        for side in (-1, 1):
            open_path = rise <= .5
            for _ in range(2):
                walk = np.roll(open_path, side, 1-d)
                for plane in (first, last):
                    walk &= abs(np.roll(plane, side, 1-d)-plane) <= .5
                open_path = walk
                bypass |= walk
        broken |= closed & ~bypass
        # A surviving steep edge cannot be flipped by a cut and fill.
        flipped = (old > .5) & ((first-last)*(y[a]-y[b]) < 0.)
        bad[a] |= flipped | (broken & ((first-last)*(first-y[a]) > 0.))
        bad[b] |= flipped | (broken & ((last-first)*(last-y[b]) > 0.))

    # Conservative bound for both diagonal splits of every physical cell.
    c = land.corners(target)
    diff = abs(np.diff(c, axis=1))
    gx = np.maximum(diff[:-1], diff[1:])
    diff = abs(np.diff(c, axis=0))
    gz = np.maximum(diff[:, :-1], diff[:, 1:])
    rough = gx**2 + gz**2 >= 1.
    # Avoid a bare tile centre hanging too far above the actor's floor.
    rough |= abs((c[:-1,:-1]+c[1:,1:])*.5 - target) > .375
    rough |= abs((c[1:,:-1]+c[:-1,1:])*.5 - target) > .375
    bad |= ndi.maximum_filter(rough, 3)
    return bad & (target != y)


def _outcrop(y, natural, pit, clear):
    # Model folded rock with strong, widely spaced joints and lower scree.
    # Gentle soil can drift over the same bed but keeps its original summit.
    smooth = ndi.gaussian_filter(y, 1.3)
    grade = np.hypot(*np.gradient(smooth))
    mask = land.clip((grade-.091)/.068) * land.clip((.92-grade)/.28)
    # Dense bands of parallel contours allow the larger shifts. In
    # rolling clearings keep breathing room around the wider plateaus.
    d = np.zeros_like(y)
    for axis in (0, 1):
        runs = np.sign(np.diff(y, axis=axis, prepend=np.take(y, [0], axis=axis)))
        horizontal = abs(ndi.uniform_filter1d(runs, 7, axis=1-axis))
        d = np.maximum(d, horizontal)
    band = ndi.maximum_filter(d, 9)
    mask *= .45 + .55*land.clip((band-.40)/.39)
    face = ndi.maximum_filter(y, 3) - ndi.minimum_filter(y, 3)
    mask[(face == 0) & pit] = 0.
    weight = mask * land.clip(clear / np.where(pit, 3., 5.))
    rng = np.random.default_rng(161108)

    def layer(r):
        f = ndi.gaussian_filter(rng.standard_normal(y.shape, dtype='f'), r)
        return f / f.std()

    # Several broad ledges on a single tilted slab, with broken edges.
    seeds = rng.random(y.shape, dtype='f') < .04
    index = ndi.distance_transform_edt(~seeds, return_distances=False, return_indices=True)
    anchor = smooth[tuple(index)]
    tilt = .35*layer(3.5)
    joint = ndi.gaussian_filter(anchor-smooth, .65)
    displacement = np.tanh(.86*joint + tilt)
    stone = pit | (grade > .29)
    reach = np.where(stone, 1.5, 1.)
    base = .32*smooth + .68*land.height + displacement*reach
    target = y + weight*(base-y)
    target = .5*np.rint(2*target)
    target = ndi.median_filter(target, footprint=ndi.generate_binary_structure(2, 1))
    target = np.clip(target, ndi.minimum_filter(y, 9), ndi.maximum_filter(y, 9))
    target = np.where(weight > .12, np.clip(target, y-reach, y+reach), y).astype('f')

    # On an otherwise level quarry bench, move only the lip.
    bench = pit & (land.material == 5) & (face <= .5) & (clear > .5)
    strike = layer(.98)
    lip = np.where(strike > .45, ndi.maximum_filter(y, 3),
                   np.where(strike < -.25, ndi.minimum_filter(y, 3), y))
    target[bench] = lip[bench]

    low, high = _extrema(y)
    fringe = ndi.binary_dilation(low | high)
    target[fringe] = y[fringe]
    wall = (clear > 1.25) & (land.d_road > 8.) & (land.d_field > 8.) & (grade > .14)
    # Stagger the remaining straight shoulders in short groups.
    erodible = (weight > .35) & ~bench & ~fringe
    for axis in (0, 1):
        step = np.roll(target, 1, axis) - target
        aligned = np.abs(ndi.uniform_filter1d(np.sign(step), 5, axis=1-axis)) > .98
        strike = layer(.90)
        cut = (strike*step > .19) & aligned & (abs(step) == .5)
        attack = cut & erodible
        target[attack] += step[attack]
        cut = (strike*step < -.19) & aligned & (abs(step) == .5)
        attack = np.roll(cut, -1, axis) & erodible
        target[attack] -= np.roll(step, -1, axis)[attack]
    target = np.clip(target, y-reach, y+reach).astype('f')

    # Relax by half steps first and roll back any persistent conflicts.
    # Recheck level components after each pair of slope adjustments.
    for p in range(64):
        invalid = _unsafe_steps(y, target, wall)
        if p % 2 == 0 or not invalid.any():
            basin, peak = _extrema(target)
            closed = (basin & ~low) | (peak & ~high)
            if not closed.any() and not invalid.any():
                break
            invalid |= ndi.binary_dilation(closed) & (target != y)
        if p < 6:
            target[invalid] += .5*np.sign(y[invalid]-target[invalid])
        else:
            target[invalid] = y[invalid]
    else:
        raise AssertionError("Unresolved outcrop")

    locked = land.corners((~natural).astype('f')) > 0
    assert np.array_equal(land.corners(target)[locked], land.corners(y)[locked])
    assert (target[clear <= 0] == y[clear <= 0]).all()
    assert (abs(target-y) <= reach).all() and (2*target == np.rint(2*target)).all()
    return target


def _crag(y, bed, natural, clear):
    """Short ledges on exposed stone, one half step either side of outcrop."""
    stone = land.material == 15
    # Require a coherent band of rock. Stay off the isolated boulders,
    # the grassy approach, the gravel seats and the wet quarry rim.
    strip = ndi.uniform_filter(stone.astype('f'), 5) > .44
    grade = np.hypot(*np.gradient(ndi.gaussian_filter(y, 1.3)))
    wall = (clear > 1.25) & (land.d_road > 8.) & (land.d_field > 8.) & (grade > .14)
    low, high = _extrema(bed)
    rock = stone & strip & wall & (land.shore > 9.) & (grade > .27)
    rock &= ~ndi.binary_dilation(low | high)
    rng = np.random.default_rng(161225)
    cross = ndi.generate_binary_structure(2, 1)

    def isolated(h):
        alone = np.ones_like(stone)
        for axis in (0, 1):
            edge = h != np.roll(h, 1, axis)
            alone &= edge & np.roll(edge, -1, axis)
        return alone

    target = bed.copy()
    for phase in range(5):
        lo = ndi.minimum_filter(target, footprint=cross)
        hi = ndi.maximum_filter(target, footprint=cross)
        # Cut/fill several metres of a contour together. Alternate the
        # level so each ledge can pick up an existing landing above/below.
        field = ndi.gaussian_filter(rng.standard_normal(y.shape, dtype='f'), 1.65)
        shift = .5*np.sign(field)
        take = rock & (target == bed) & (abs(target+shift-y) <= 1.)
        take &= (target+shift <= hi) & (target+shift >= lo)
        take &= ((target-lo <= .5) | (shift < 0.)) & ((hi-target <= .5) | (shift > 0.))
        if phase < 4:
            take &= ((target*2+phase) % 2 == 0) & (abs(field) > .045)
            if phase >= 2:
                take &= rng.random(y.shape, dtype='f') > .12
        else:
            # Join the odd corner at a diagonal joint to its nearest slab.
            take &= isolated(target)
        candidate = np.where(take, target+shift, target)
        # A new cut may remove the bypass of an *older* ledge up to
        # two cells away. In that case undo just the nearby new cuts.
        for _ in range(24):
            changed = candidate != target
            failed = _unsafe_steps(bed, candidate, wall)
            if not failed.any():
                failed = _unsafe_steps(y, candidate, wall)
            if not failed.any():
                failed |= isolated(candidate) & changed
            if not failed.any():
                basin, peak = _extrema(candidate)
                failed |= ndi.binary_dilation((basin & ~low) | (peak & ~high))
            if not failed.any():
                target = candidate
                break
            if not np.any(failed & changed):
                failed = ndi.maximum_filter(failed, 7)
                if not (failed & changed).any():
                    break
            candidate[failed] = target[failed]
    assert not np.any((target != bed) & ~rock)
    assert (target[clear <= 0] == y[clear <= 0]).all()
    protected = land.corners((~natural).astype('f')) > 0.
    assert np.array_equal(land.corners(target)[protected], land.corners(y)[protected])
    assert (abs(target-bed) <= .5).all() and (2*target == np.rint(2*target)).all()
    assert not _unsafe_steps(y, target, wall).any()
    assert not _unsafe_steps(bed, target, wall).any()
    return target


def _hay_clearance(y):
    """Keep every possible windrow root, its supporting neighbours and bale seats."""
    # CP14 hay is a single lane with up to .076 m cross-row and .08 m
    # lengthwise jitter. Protect the entire continuous sweep of each guide
    # against the tile square (hypot(.076,.08) < .111 m), not the RNG draw.
    import shapely
    roots = np.zeros(y.shape, bool)
    hay = np.zeros_like(roots)
    rolls = np.zeros_like(roots)
    for number, (kind, _) in enumerate(land.plan['fields'], 1):
        if kind != 'hay':
            continue
        rows = land.plan['rowGuides'][number-1]
        if not rows:
            continue
        cells = np.nonzero(land.crop_index == number)
        x, z = land.x[cells], land.z[cells]
        tiles = shapely.box(x-.5, z-.5, x+.5, z+.5)
        path = shapely.MultiLineString([row['coordinates'] for row in rows])
        distance = shapely.distance(tiles, path)
        roots[cells] = distance <= .12
        # Bale checks use the unjittered guide snapped to tile centres.
        rolls[cells] = distance <= .01
        hay[cells] = True
    free = ndi.minimum_filter(hay, 3) & ~roots
    # Keep the eight neighbouring ledges that already support a windrow.
    for dz, dx in ((0, 1), (0, -1), (1, 0), (-1, 0), (1, 1), (-1, -1), (1, -1), (-1, 1)):
        other = np.roll(roots, (dz, dx), (0, 1))
        free &= ~(other & (np.roll(y, (dz, dx), (0, 1)) == y))
    return free, roots, hay, rolls


def _runs(h):
    """Marks on repeated straight or diagonal half-step contours."""
    repeated = np.zeros_like(h, dtype=bool)
    for axis in (0, 1):
        step = np.roll(h, 1, axis) - h
        middle = np.zeros_like(repeated)
        for along, across in [(0, 1), (1, 1), (-1, 1), (2, 1), (-2, 1), (1, 2), (-1, 2)]:
            shift = (along, across) if axis == 0 else (across, along)
            pair = (np.roll(step, shift, (0, 1)) == step) & (np.roll(h, shift, (0, 1)) == h)
            middle |= pair & np.roll(pair, tuple(-i for i in shift), (0, 1))
        rim = middle & (abs(step) == .5)
        repeated |= rim | np.roll(rim, -1, axis)
    return repeated


def _folds(y, bed, natural, pit, clear):
    """Interrupt regular successive lips in small groups, preserving benches."""
    cross = ndi.generate_binary_structure(2, 1)
    gaps, roots, hay, rolls = _hay_clearance(y)
    base_low, base_high = _extrema(bed)
    grade = np.hypot(*np.gradient(ndi.gaussian_filter(y, 1.3)))
    wall = (clear > 1.25) & (land.d_road > 8.) & (land.d_field > 8.) & (grade > .14)
    # A protected field has only one exception: empty seams in its hay.
    # Require the same clearances to roads, buildings and water there.
    interior = hay & ~land.plot & ~land.drive & ~land.garden & ~land.wet
    interior &= np.isnan(land.deck) & np.isnan(land.supports) & (land.lane == 0)
    gaps &= (land.distance(~interior) > 2.) & (land.shore > 9.)
    gaps &= (land.distance(land.plot) > 5.) & (land.quarry_floor > 4.)
    repeated = _runs(bed)
    safe = ((clear > 0.) & repeated) | gaps
    safe &= ~ndi.binary_dilation(base_low | base_high) & (grade > .080)
    no_walls = np.zeros_like(safe)
    reach = np.where(pit | (land.material == 15), 1.5, 1.)
    rng = np.random.default_rng(162131)
    target = bed.copy()
    seats = rolls & (ndi.minimum_filter(y, 3) == ndi.maximum_filter(y, 3))
    # Borrow from an adjacent landing, alternating the levels so the two
    # sides of a step do not simply trade places. Change a cell only once.
    for phase in range(2):
        f = ndi.gaussian_filter(rng.standard_normal(y.shape, dtype='f'), 1.23)
        lo = ndi.minimum_filter(target, footprint=cross)
        hi = ndi.maximum_filter(target, footprint=cross)
        attack = safe & (target == bed) & ((2*bed + phase) % 2 == 0)
        delta = np.where((hi > target) & ((lo == target) | (f > 0.)), .5, -.5).astype('f')
        new = target + delta
        attack &= (new <= hi) & (new >= lo) & (abs(new-y) <= reach)
        attack &= (abs(f) > .050) | hay
        attack &= (hi-lo < 1.5) | (delta*(lo+hi-2*target) > 0.)
        candidate = np.where(attack, new, target)

        for _ in range(32):
            changed = target != candidate
            failed = np.zeros_like(changed)
            for v in (-.5, .5):
                group, _ = ndi.label((candidate-target) == v, structure=np.ones((3,3)))
                failed |= (np.bincount(group.ravel())[group] < 2) & ~hay
            # Restoring just one support can veto a new 3x3 hay seat.
            # Keep the rest of the fold in the gap if still admissible.
            seated = rolls & (ndi.minimum_filter(candidate, 3) == ndi.maximum_filter(candidate, 3))
            for z, x in zip(*np.nonzero(seats != seated)):
                zone = np.s_[z-1:z+2, x-1:x+2]
                if not failed[zone].any():
                    bad = changed[zone]
                    if bad.any():
                        failed[zone].flat[np.argmax(bad)] = True

            # Remove isolated dots that join no neighbouring platform.
            alone = changed.copy()
            for axis in (0, 1):
                edge = candidate != np.roll(candidate, 1, axis)
                alone &= edge & np.roll(edge, -1, axis)
            failed |= alone
            failed |= _unsafe_steps(bed, candidate, no_walls)
            if not failed.any():
                failed = _unsafe_steps(y, candidate, wall)
            if not failed.any():
                basin, peak = _extrema(candidate)
                failed = ndi.maximum_filter((basin & ~base_low) | (peak & ~base_high), 3)
            if not failed.any():
                target = candidate
                break
            # A bypass of an earlier crag edge may cross this new cut.
            if not (failed & changed).any():
                failed = ndi.maximum_filter(failed, 7)
                if not (failed & changed).any():
                    break
            candidate[failed] = target[failed]

    changed = target != bed
    assert not (changed & ~safe).any()
    assert not ((target != y) & (clear <= 0.) & ~gaps).any()
    assert np.array_equal(target[roots], y[roots])
    assert np.array_equal(seats, rolls & (ndi.minimum_filter(target, 3) == ndi.maximum_filter(target, 3)))
    protected = land.corners((~natural & ~interior).astype('f')) > 0.
    assert np.array_equal(land.corners(target)[protected], land.corners(y)[protected])
    assert (abs(target-bed) <= .5).all() and (2*target == np.rint(2*target)).all()
    assert not _unsafe_steps(y, target, wall).any()
    assert not _unsafe_steps(bed, target, no_walls).any()
    runs = _runs(target)
    assert runs.sum() < repeated.sum()
    print('vs crag', changed.sum(), 'hay gaps', (changed & hay).sum(),
          'repeated contour cells', repeated.sum(), '->', runs.sum())
    return target


def _natural_shelves(y, trial):
    """Rework coherent hillside runs. Preserve every path, lot and wet bank."""
    k = land.material
    pit = (land.pit_dist < 56) & (land.z < 232) & np.isin(k, [5, 15])
    natural = np.isin(k, [0, 1, 2, 5, 15]) & ~land.plot & ~land.drive & ~land.garden
    natural &= np.isnan(land.deck) & np.isnan(land.supports) & (land.crop_index == 0)
    natural &= (land.lane == 0) & (land.quarry_floor > 4.) & ~land.wet
    natural[[0, -1], :] = natural[:, [0, -1]] = False
    # Keep 2 m around protected surfaces, 5 m around lots and 9 m around
    # water. In Slate Run, the dry cut starts above the 3 m littoral strip.
    dist = land.distance(~natural)
    clear = np.minimum(dist-2., land.shore - np.where(pit, 3., 9.))
    clear = np.minimum(clear, land.distance(land.plot) - 5.)
    if trial == 'ridge':
        # Compose two disjoint operations. The farm has its own validated
        # shoulder, so fade the rock pass out before reaching it.
        fields = _arable(y, 'till')
        affected = (fields != y)
        fade = np.minimum(clear, land.distance(affected)-4.)
        combined = _outcrop(fields, natural, pit, fade)
        assert np.array_equal(land.corners(fields)[land.corners(affected.astype('f'))>0],
                              land.corners(combined)[land.corners(affected.astype('f'))>0])
        assert np.array_equal(combined[affected], fields[affected])
        return combined
    if trial == 'outcrop':
        return _outcrop(y, natural, pit, clear)
    if trial == 'crag':
        return _crag(y, _outcrop(y, natural, pit, clear), natural, clear)
    if trial == 'folds':
        bed = _crag(y, _outcrop(y, natural, pit, clear), natural, clear)
        return _folds(y, bed, natural, pit, clear)
    # Work out the local fall line from the relief, not the tile axes.
    smooth = ndi.gaussian_filter(y, 1.5)
    gz, gx = np.gradient(smooth)
    grade = np.hypot(gz, gx)
    band = np.clip((grade-.10)/.060, 0., 1.)
    band *= np.where(pit, 1., np.clip((.43-grade)/.17, 0., 1.))
    weight = band * np.clip(clear / np.where(pit, 2.5, 4.), 0., 1.)

    rng = np.random.default_rng(161047)
    if trial == 'scarp':
        # Local facets take the height of a nearby mesa centre, with one
        # half-step of cut or fill at most. Do not repeat the tile grid.
        seeds = (rng.random(y.shape, dtype='f') < .045) & (clear > 0.)
        anchors = ndi.distance_transform_edt(~seeds, return_distances=False, return_indices=True)
        change = np.clip(.73*smooth[tuple(anchors)] + .27*smooth - y, -.55, .55)
    else:
        # Sample along the local fall line. Correlate a few metres of soil
        # downhill, forming blunt noses with short gullies between them.
        field = ndi.gaussian_filter(rng.standard_normal(y.shape, dtype='f'), 1.19)
        field /= field.std()
        dz, dx = gz / (grade+.001), gx / (grade+.001)
        rib = field.copy()
        for s in [-3., -1.5, 1.5, 3.]:
            q = [land.z-.5+s*dz, land.x-.5+s*dx]
            rib += ndi.map_coordinates(field, q, order=1, mode='nearest')
        change = np.clip(smooth-y, -.23, .23) + np.where(pit, .54, .36)*np.tanh(.37*rib)

    # Borrow only from existing elevations in the next two cells.
    target = y + .5*np.sign(change)*(abs(change)*weight > .25)
    cross = ndi.generate_binary_structure(2, 1)
    target = ndi.median_filter(target, footprint=cross)
    target = np.clip(target, ndi.minimum_filter(y, 5), ndi.maximum_filter(y, 5))
    target = np.where(weight > .35, np.clip(target, y-.5, y+.5), y).astype('f')

    # Never steepen an existing cliff. Only dry pit interiors can acquire
    # 1 m faces. Keep the old closed summits and basins with their rims.
    shelf = ndi.binary_erosion(pit & (clear > 0.))
    step = np.where(shelf, 1., .5)
    old_low, old_high = _extrema(y)
    fringe = ndi.binary_dilation(old_low | old_high)
    target[fringe] = y[fringe]
    # Reject one- and two-cell scraps left at the edges of the cuts.
    for change_mask in (target < y, target > y):
        group, _ = ndi.label(change_mask)
        small = np.bincount(group.ravel())[group] < 3
        target[small] = y[small]
    # Roll back only offending changes. Check complete level components
    # after enforcing grade, since a new retaining wall can trap a hollow.
    for _ in range(32):
        too_high = (target > y) & (target - ndi.minimum_filter(target, footprint=cross) > step)
        too_low = (target < y) & (ndi.maximum_filter(target, footprint=cross) - target > step)
        invalid = too_high | too_low
        if not invalid.any():
            low, high = _extrema(target)
            closed = (low & ~old_low) | (high & ~old_high)
            if not closed.any():
                break
            invalid = ndi.binary_dilation(closed)
        target[invalid] = y[invalid]
    else:
        raise AssertionError('Unresolved scarp connection')
    for axis in (0, 1):
        a, b = (pit[:-1], pit[1:]) if axis == 0 else (pit[:, :-1], pit[:, 1:])
        bound = np.maximum(np.where(a & b, 1., .5), np.abs(np.diff(y, axis=axis)))
        assert (abs(np.diff(target, axis=axis)) <= bound).all()
    assert (target[clear <= 0] == y[clear <= 0]).all()
    # Guard every corner used by the CP14 walk surface, including shoulders.
    locked = land.corners((~natural).astype('f')) > 0
    assert np.array_equal(land.corners(target)[locked], land.corners(y)[locked])
    assert np.max(abs(target-y)) <= .5 and (2*target == np.rint(2*target)).all()
    return target


def _arable(y, style):
    """Field-level cut and fill. Regrade the shoulder too, not just the crop.
    Roots are anchored to top[] on load. Exclude all occupied footprints,
    wet margins and hard infrastructure, including their corner samples.
    """
    grain = np.isin(land.crop_index, [i for i, (crop, _) in enumerate(land.plan['fields'], 1)
                                   if crop in ('straw', 'hay')])
    early = style in ('swale','arable')
    focus = style in ('till','crofts')
    if focus:
        # Skip shallow lots and harvest strips that already have adequate
        # headland. Their existing dressing is part of the composition.
        for j in np.unique(land.crop_index[grain]):
            bed = land.crop_index == j
            if land.plan['fields'][j-1][0] != 'hay' or np.ptp(y[bed]) < 3.5:
                grain[bed] = False
    road = land.d_road if early else land.distance(land.lane > 10)
    keep = (land.shore < 7.) | (road < 7.) | land.drive | land.plot | land.garden
    keep |= ~np.isin(land.material, [0, 1, 2, 8, 9, 10, 19])
    keep |= (land.crop_index != 0) & ~grain
    keep |= np.isfinite(land.deck) | np.isfinite(land.supports)
    d = land.distance(grain)
    pad = land.clip((land.distance(keep)-1.75)/(9. if early else 7.)) * land.clip(1.-d/(21. if focus else 14.))
    raw = np.zeros_like(y)
    weight = np.zeros_like(y)
    for j in np.unique(land.crop_index[grain]):
        strip = land.crop_index==j
        gap = land.distance(strip)
        avg = np.median(land.height[strip])
        if style in ('swale','chalk','till','crofts'):
            # Cut terraces back into the shoulder. Leave a shallow fall
            # for drainage where the strip reaches a stream.
            gz, gx = np.gradient(ndi.gaussian_filter(land.height, 5.))
            taper = .75*land.clip((np.hypot(gx,gz)-.025)/.06)+.19
            if focus:
                # Set the long shoulder down gradually into the orchard.
                # Lift the outer basin toward the median break in the slope.
                taper = land.clip((np.hypot(gx,gz)-.025)/.094)*.90
                if style == 'crofts':
                    taper = ndi.gaussian_filter(taper, 3.25)
                    avg = avg*.6 + .4*ndi.gaussian_filter(land.height, 15.)
                    taper = np.minimum(.96,taper*1.33)
            delta = (avg-land.height) * taper
        else:
            # Keep the downhill drainage direction on a longer farm.
            # One slowly turning crown in each field instead of a table.
            contour = ndi.gaussian_filter(land.height, 19.)
            lift = .20*np.sin(.098*land.x+.036*land.z+j)+.13*np.cos(.127*land.z-.042*land.x)
            delta = .48*(avg-land.height)+.23*(contour-land.height)+lift
        w = land.clip(1.-gap/(23. if focus else 16.))
        raw += delta*w
        weight += w
    offset = pad * np.clip(raw/np.maximum(weight,.001), -2.25, 2.25)
    # Taper into the apron without generating new steep edges.
    for _ in range(4):
        offset = np.where(pad>0.,ndi.gaussian_filter(offset,1.45),0.)
    goal = np.where(pad>0.,np.round((land.height+offset)*2)*.5,y).astype('f')
    wall = np.zeros_like(grain)
    low,high = _extrema(y)
    for _ in range(40):
        # Move a half step at a time when restoring a changed edge.
        bad = _unsafe_steps(y,goal,wall)
        if not bad.any():
            l,h = _extrema(goal)
            bad = (goal!=y) & ndi.maximum_filter((l & ~low) | (h & ~high), 3)
            if not bad.any(): break
        goal[bad] += np.sign(y[bad]-goal[bad])*.5
    assert not _unsafe_steps(y,goal,wall).any()
    l,h = _extrema(goal)
    assert not np.any((l & ~low) | (h & ~high))
    assert not np.any((goal != y) & keep)
    assert not np.any((land.corners(goal) != land.corners(y)) & (land.corners(keep.astype('f'))>0))
    print('field steps before/after', *[np.sum(_runs(h) & grain) for h in (y,goal)])
    return goal


def fracture(y, trial):
    if trial in ('arable','swale','chalk','vale','till','crofts'):
        return _arable(y,trial)
    """Turn parallel contours into short, connected benches with eroded notches."""
    if trial in ('scarp', 'spur', 'outcrop', 'crag', 'folds', 'ridge'):
        return _natural_shelves(y, trial)
    k = land.material
    terrain = np.isin(k, [0, 1, 2, 5, 15])
    terrain &= np.isnan(land.deck) & np.isnan(land.supports) & ~land.plot
    terrain &= land.shore > 3.6
    terrain[:2, :] = terrain[-2:, :] = False
    terrain[:, :2] = terrain[:, -2:] = False
    dist = ndi.distance_transform_edt(terrain)
    # No changes to playable foundations, paths, fields, ford or berm.
    edge = np.clip((dist-2.)/5., 0., 1.)
    smooth = ndi.gaussian_filter(y, 1.32)
    gradient = np.hypot(*np.gradient(smooth))
    influence = edge * np.clip((gradient-.055)/.15, 0., 1.)
    rng = np.random.default_rng(161023)
    def layer(z, x):
        f = rng.normal(0., 1., y.shape).astype('f')
        f = ndi.gaussian_filter(f, [z, x])
        return f/f.std()

    # A sedimentary formation has broad ribs, close joints within a rib
    # and a steeper face on one side. The features cross tile boundaries.
    broad, joint = layer(4.3, 6.7), layer(1.54, 2.31)
    stripe = np.tanh(.65*broad+.45*joint)
    rib = np.tanh(.78*layer(2.56, 1.22) + .38*joint)
    grade = np.clip(gradient, .0, .5)
    if trial == 'fold':
        h = land.height + influence * (.93*stripe + .22*rib)
    else:
        # Offset the contour laterally instead of raising it everywhere.
        # Leave a few ledges intact to carry a long silhouette.
        stone = np.isin(k,[5,15])
        strength = np.where(stone, 1.26, 1.)
        tooth = np.minimum(0., layer(1.95, 3.25)+.27)
        shift = (.78+grade)*stripe + .72*grade*rib + tooth*.24
        h = land.height + influence*strength*shift
        crest = ndi.maximum_filter(h, 3)
        notch = ndi.minimum_filter(h, 3)
        h += .22*influence*np.where(joint>.49, crest-h, np.where(joint<-.56, notch-h, 0.))
    rock_cut = trial in ('seam', 'ledge', 'benches')
    if rock_cut:
        # Stay near natural rock, far from the flood line, sills and paths.
        # A tight seam follows bedding; a ledge has wider shelves interrupted
        # by occasional 1 m faces. Neither changes a material identifier.
        domain = ndi.maximum_filter((k == 15) | ((k == 5) & (land.pit_dist < 53)), 13)
        weight = influence*domain
        polarity = np.tanh(1.34*layer(4.9,1.9) + .8*layer(1.64,3.2))
        axis = .11*land.x-.063*land.z+stripe*.59
        if trial == 'benches':
            # Preserve the forest floor next to water, the wet quarry
            # outcrops and the open pass at the edge of the woods.
            setback = ndi.distance_transform_edt(land.shore>9.)
            weight *= np.clip(setback/8., 0., 1.)
            weight *= np.clip((dist-2.0)/4., 0., 1.)
        if trial in ('ledge', 'benches'):
            stone = .43*polarity + .78*stripe + .28*rib
            cut = smooth + weight*stone
            # Group semiblocks into intermittent broad, stepped platforms.
            bench = np.rint(cut - axis*.12)+axis*.12
            if trial=='benches':
                # Drift fractures out of phase across the ridge so the
                # silhouettes break in groups instead of round notches.
                notch = np.tanh(1.7*np.sin(2.1*axis + .36*joint))
                seam = smooth+.37*polarity+.63*notch+.17*joint
                bench += (seam-bench)*np.clip(.28+.24*rib+.33*joint,.0,.77)
            h = y + weight*(.73*(bench-smooth) + .33*stone + smooth-y)
        else:
            faults = np.tanh(2.45*np.sin(2.1*axis + .36*joint))
            h = y + weight*(smooth-y+.37*polarity+.63*faults+.17*joint)
        influence = weight
    reach = .5 if trial == 'fold' else 1.
    target = np.clip(np.rint(h*2)*.5, y-reach, y+reach)
    target[influence == 0] = y[influence == 0]
    cross = ndi.generate_binary_structure(2,1)
    # Preserve all original cardinal crossings. Never add a >1 m step or
    # steepen an existing cliff. Avoid introducing new one-pixel pits.
    step = 1. if rock_cut else .5
    if trial=='benches':
        # Set aside 1 m faces for the blasted upper walls. Keep every
        # other walkable slope within half a metre of its neighbours.
        step = np.where((land.pit_dist<58.) & (land.z<232.) & (land.shore>16.),1.,.5)
    if rock_cut:
        # The small cross removes isolated spurs in both signs. Protect
        # every unchanged grid point when relaxing the surrounding heights.
        target = np.where(influence > 0, ndi.median_filter(target,footprint=cross), y)
        target = np.clip(target,y-reach,y+reach)
    for _ in range(64):
        before = target.copy()
        target = np.where((target>y) & (ndi.minimum_filter(target, footprint=cross)<target-step),target-.5,target)
        target = np.where((target<y) & (ndi.maximum_filter(target, footprint=cross)>target+step),target+.5,target)
        if np.array_equal(before,target): break
    for axis in [0,1]:
        allowed = step if np.ndim(step)==0 else np.maximum(np.take(step,np.arange(step.shape[axis]-1),axis=axis),np.take(step,np.arange(1,step.shape[axis]),axis=axis))
        assert (np.abs(np.diff(target, axis=axis))<=np.maximum(allowed,np.abs(np.diff(y, axis=axis)))).all()
    assert (target[dist<=2.]==y[dist<=2.]).all()
    assert (target*2==np.rint(target*2)).all()
    return target.astype('f')


def _pit_study(y, trial, out, baseline):
    """Re-cut only the dry pit on a verified Ridge proof. An export of
    Grove.outcrops and the active survey supply world-space keepouts.
    """
    import hashlib
    import json

    raw = (out/'ridge16.bin').read_bytes()
    assert raw[:32] == hashlib.sha256(baseline).digest()
    assert raw[32:64] == hashlib.sha256(raw[64:]).digest()
    _, offset = read(raw, 64)
    levels, _ = read(raw, offset)
    bed = np.frombuffer(levels, '<f4').reshape(y.shape)
    stone = np.isin(land.material, [5, 15])
    pit = stone & (land.pit_dist < 56.) & (land.z < 232.)
    dry = stone & ~land.plot & ~land.drive & ~land.garden & ~land.wet
    dry &= np.isnan(land.deck) & np.isnan(land.supports) & (land.crop_index == 0)
    dry &= (land.lane == 0) & (land.quarry_floor > 4.)
    dry[[0, -1], :] = dry[:, [0, -1]] = False
    free = pit & ndi.minimum_filter(dry, 5) & (land.shore > 3.)
    free &= land.distance(land.plot) > 5.
    if trial == 'cutbank':
        # The north and west quarry faces were blasted. The southern
        # apron and the partially wooded east rim weathered in place.
        # Keep the original broken shelves outside this worked seam.
        margin = 41. + 5.*np.sin(.069*land.x + .052*land.z)
        southern = 191. + 6.*np.cos(.113*land.x) + 4.*np.sin(.19*land.x)
        free &= (land.z < southern) & ((land.pit_dist < margin) | (land.x < 1096.))
        trial = 'landing'

    # Allow for the offset second stone foot and all four rotations.
    # Protect the walk mesh corners as well as the original planting level.
    locked = ~dry | (land.shore <= 2.)
    rocks = json.loads((out/'ridge_rocks.json').read_text(encoding='utf-8-sig'))
    assert rocks
    for x, z in rocks:
        j, i = int(z-land.Z0), int(x-land.X0)
        locked[max(0, j-1):j+2, max(0, i-1):i+2] = True
    for p in json.loads((out/'vantage20.json').read_text(encoding='utf-8-sig'))['cells']:
        locked[int(p['z']-land.Z0), int(p['x']-land.X0)] = True
    free &= ~ndi.maximum_filter(locked, 3)
    low, high = _extrema(bed)
    free &= ~ndi.binary_dilation(low | high)
    # One-block risers need dry rock on both sides and room for a bypass.
    wall = free & (land.shore > 4.) & (land.distance(land.lane != 0) > 3.5)
    rows, cols = np.where(free)
    roi = np.s_[rows.min()-5:rows.max()+6, cols.min()-5:cols.max()+6]
    result = bed.copy()
    result[roi] = _pit_benches(y[roi], bed[roi], free[roi], wall[roi], trial)

    assert not np.any((result != bed) & ~free)
    protected = land.corners(locked.astype('f')) > 0
    assert np.array_equal(land.corners(result)[protected], land.corners(bed)[protected])
    assert np.max(abs(result-bed)) <= .5 and np.max(abs(result-y)[pit]) <= 1.5
    assert (2*result == np.rint(2*result)).all()
    # Every new one-block edge must preserve a bypass. Check again against
    # CP14 in case a change removed the bypass of an earlier Ridge step.
    assert not _unsafe_steps(bed, result, wall).any()
    assert not _unsafe_steps(y, result, np.ones_like(wall)).any()
    basin, peak = _extrema(result)
    assert not np.any((basin & ~low) | (peak & ~high))
    assert not np.any(_lone_cells(result) & ~_lone_cells(bed))
    hits = [np.count_nonzero(_runs(h) & pit) for h in (bed, result)]
    assert hits[1] < hits[0]
    print(trial, 'vs ridge', np.count_nonzero(result != bed), 'repeat cells', *hits)
    return result


def _lone_cells(h):
    return np.logical_and.reduce([h != np.roll(h, d, axis) for axis in (0, 1) for d in (-1, 1)])


def _pit_benches(source, bed, free, wall, trial):
    """Join narrow treads into staggered slabs, then settle the perimeter."""
    target = bed.copy()
    low, high = _extrema(bed)
    isolated = _lone_cells(bed)
    cross = ndi.generate_binary_structure(2, 1)
    vicinity = ndi.maximum_filter(free, 7)
    rng = np.random.default_rng(161701)
    z, x = np.indices(bed.shape)

    def field(size):
        g = ndi.gaussian_filter(rng.standard_normal(bed.shape, dtype='f'), size)
        return g/g.std()

    # The broad trial favours shared levels on the high and low sides of a
    # fault. The fitted trial takes the height of each short bench instead.
    slab = np.tanh(.95*field((2.2, 4.8))+.80*field((4.4, 2.3)))
    goal = bed+.4*slab
    if trial == 'landing':
        goal = np.rint(.5*bed+.5*ndi.gaussian_filter(bed, 1.5)+.58*slab)

    def score(v, neighbours, corners):
        n, s, w, e = [v == h for h in neighbours]
        joined = n.astype('f')+s+w+e
        straight = (n & s).astype('f')+(w & e)
        blocks = sum((a & b & (v == c)).astype('f')
                     for a, b, c in zip((n, n, s, s), (w, e, w, e), corners))
        return .60*joined+.44*blocks+.36*straight-.72*(v-goal)**2

    # Start the broader trial by pairing the teeth of diagonal runs.
    # A one-cell tip can move only if two neighbours pick it up.
    serrated = _runs(bed) if trial == 'landing' else None
    for phase in range(-9 if trial == 'landing' else 0, 21):
        p = target.copy()
        if phase < 6 and trial == 'facing':
            # Choose disjoint two- and three-metre sections of a bench.
            # Change the grid origin and span on each pass.
            depth, width = [(3, 2), (2, 3), (2, 2)][phase % 3]
            starts = (z % (depth+1) == rng.integers(depth+1)) & (x % (width+1) == rng.integers(width+1))
            offsets = [(a, b) for a in range(depth) for b in range(width)]

            def patch(v):
                return np.stack([np.roll(v, (-a, -b), (0, 1)) for a, b in offsets])

            h = patch(target)
            level = .5*np.rint(h.mean(axis=0)*2+.27*slab)
            spread = np.ptp(h, axis=0)
            valid = patch(free) & (abs(patch(bed)-level) <= .5) & (abs(patch(source)-level) <= 1.5)
            cells = np.where(starts & (spread > 0.) & (spread <= 1.) & (valid | (h == level)).all(axis=0))
            for a, b in offsets:
                p[cells[0]+a, cells[1]+b] = level[cells]
        else:
            # Sparse proposals leave room at the ends of a new one-metre
            # face. Alternate the four tile parities to avoid a quilt.
            batch = rng.random(bed.shape) < (.29 if phase < 0 else .21 if phase < 12 else .40 if phase < 17 else .78)
            if phase < 0:
                batch &= serrated
            for parity in rng.permutation(4):
                sides = [np.roll(p, d, axis) for axis in (0, 1) for d in (1, -1)]
                corners = [np.roll(a, d, axis=1) for a in sides[:2] for d in (1, -1)]
                v = p.copy()
                current = score(v, sides, corners)
                active = batch & free & ((x % 2+2*(z % 2)) == parity)
                for shift in [.5, -.5]:
                    nxt = v+shift
                    gain = score(nxt, sides, corners)
                    if phase < 0:
                        take = active & (np.sum([v == a for a in sides], axis=0) == 1)
                        take &= np.sum([nxt == a for a in sides], axis=0) >= 2
                    elif phase < 6:
                        take = active & (abs(nxt-goal) < abs(v-goal))
                    else:
                        take = active & (gain > current+.02)
                    take &= (abs(nxt-bed) <= .5) & (abs(nxt-source) <= 1.5)
                    take &= np.logical_or.reduce([nxt == a for a in sides])
                    for a in sides:
                        take &= abs(nxt-a) <= np.maximum(abs(v-a), 1.)
                    p[take] = nxt[take]
                    current[take] = gain[take]

        for _ in range(28):
            changed = p != target
            fail = _unsafe_steps(bed, p, wall)
            if not fail.any():
                fail = _unsafe_steps(source, p, np.ones_like(wall)) & vicinity
            if not fail.any():
                fail = ndi.maximum_filter(_lone_cells(p) & ~isolated, footprint=cross)
            if not fail.any():
                basin, peak = _extrema(p)
                fail = ndi.maximum_filter((basin & ~low) | (peak & ~high), 3)
            if not fail.any():
                target = p
                break
            if not (fail & changed).any():
                # A previously valid seat lost its route. Undo just this
                # pass in the neighbourhood, or skip the pass entirely.
                fail = ndi.maximum_filter(fail, 7)
                if not (fail & changed).any():
                    break
            p[fail] = target[fail]
    return target


def main(out, trials):
    original = land.y
    baseline = (land.ROOT/'land.bin').read_bytes()
    mat, offset = read(baseline,0)
    levels,_ = read(baseline,offset)
    assert original.tobytes() == levels and mat[::3] == land.material.tobytes()
    assert land.ROOT.parents[3] not in [out,*out.parents]
    out.mkdir(parents=True,exist_ok=True)
    for trial in trials:
        if trial in ('facing', 'landing', 'cutbank'):
            land.y = candidate = _pit_study(original, trial, out, baseline)
        else:
            land.y = candidate = fracture(original,trial)
        data = land.encode()
        atlas, offset = read(data,0)
        pixels,_ = read(data,offset)
        assert atlas[::3] == mat[::3] and pixels == candidate.tobytes()
        if trial in ('folds', 'ridge', 'cutbank'):
            # Same F8 header as outcrop. Create only this new proof and
            # never replace a prior capture or open a temporary archive.
            import hashlib
            file = out/(trial+'16.bin')
            sig = hashlib.sha256(baseline).digest()+hashlib.sha256(data).digest()
            with file.open('xb') as stream:
                stream.write(sig+data)
            print(file.name,len(data),'modified',np.count_nonzero(candidate-original),'peak',float(np.abs(candidate-original).max()))
            continue
        if trial in ('benches','outcrop'):
            # Keep both immutable captures and Lab repros portable. Each
            # proof identifies the baked source and verifies its own bytes.
            import hashlib
            if trial=='benches':
                assert not np.any((candidate!=original) & (land.shore<=9.))
            file = out/('bench16.bin' if trial=='benches' else 'outcrop16.bin')
            sig=hashlib.sha256(baseline).digest()+hashlib.sha256(data).digest()
            tmp = file.with_suffix('.tmp')
            tmp.write_bytes(sig+data)
            tmp.replace(file)
            print(file.name,len(data),'modified',np.count_nonzero(candidate-original),'peak',float(np.abs(candidate-original).max()))
            continue
        file = out/('strata_'+trial+'.zip')
        with zipfile.ZipFile(file,'x' if trial in ('crag','arable','swale','chalk','vale','till','crofts','facing','landing') else 'w',compression=zipfile.ZIP_STORED) as z:
            z.writestr('scenes/dev/world/cp14/land.bin',data)
        print(file.name,len(data),'modified',np.count_nonzero(candidate-original),'peak',float(np.abs(candidate-original).max()))
    land.y=original


if __name__ == '__main__':
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('out',type=Path)
    p.add_argument('--trials',choices=['fold','shelf','seam','ledge','benches','scarp','spur','outcrop','crag','folds','arable','swale','chalk','vale','till','crofts','ridge','facing','landing','cutbank'],nargs='+',default=['fold','shelf'])
    args=p.parse_args()
    main(args.out.resolve(),args.trials)

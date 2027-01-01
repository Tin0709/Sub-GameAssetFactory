"""F01 orchard headland proof against the CP16 cutbank terrain.

python -B tests/cp16_orchard_study.py DEST [--check]
Uses the full terrain/track proof format. The crop sampler, plant transforms,
height increments, neighbouring fields, path profile and water are unchanged.
"""
import argparse
import json
from pathlib import Path

import numpy as np
from scipy import ndimage as ndi

import cp16_meadow_study as meadow
from cp16_land_study import land, _extrema, _lone_cells, _unsafe_steps

# bake_land also installs the private CP14 package path where needed.
import shapely


def _protected(out):
    number = land.plan['fieldsOrder'].index('F01')+1
    assert land.plan['fields'][number-1][0] == 'apple'
    field = (land.crop_index == number) & (land.material == 16)
    cells = np.nonzero(field)
    x, z = land.x[cells], land.z[cells]
    squares = shapely.box(x-.5, z-.5, x+.5, z+.5)
    rows = land.plan['rowGuides'][number-1]
    guides = shapely.MultiLineString([row['coordinates'] for row in rows])
    roots = np.zeros_like(field)
    # crops.gd snaps any candidate on a guide to the containing cell centre.
    # Cover the whole guide with a rounding margin, independent of RNG,
    # later rejection by plot checks, or the exact number of surviving trees.
    roots[cells] = shapely.distance(squares, guides) < .02
    assert roots.any()
    locked = ~field | ndi.maximum_filter(roots, 3)
    locked |= land.wet | land.plot | land.drive | land.garden | (land.lane != 0)
    locked |= np.isfinite(land.deck) | np.isfinite(land.supports) | (land.shore < 9.)
    survey = json.loads((out/'vantage20.json').read_text(encoding='utf-8-sig'))
    for p in survey['cells'] + survey['approaches']:
        locked[int(p['z']-land.Z0), int(p['x']-land.X0)] = True
    # Exclude any cell sharing a physics corner with a protected cell.
    # This also covers orchard_floor.gd's furthest possible 1.66 m spray
    # or 1.5 m windfall, even when the point lies two cells from a root.
    free = ~ndi.maximum_filter(locked, 3)
    assert not (free & ndi.maximum_filter(roots, 5)).any()
    return field, locked, free


def _headland(bed, field, free):
    # Along the southern cart lane, carry an existing level verge inwards
    # to a three-metre-deep turning strip. Stop at the first planted row or
    # second height change. Leave narrow margins and isolated tips alone.
    fill = np.zeros_like(field)
    for j, i in zip(*np.nonzero(field & (np.roll(land.lane, -1, axis=0) == 9))):
        strip = np.s_[j-2:j, i]
        level = bed[j, i]
        if level != bed[j+1, i] or not field[strip].all():
            continue
        low = (bed[strip] == level-.5) & free[strip]
        if (low | (bed[strip] == level)).all():
            fill[strip] = low
    group, _ = ndi.label(fill)
    # A landing must take a broad section together, not a few random
    # corner cells. The other smaller folds stay as originally planted.
    fill &= np.bincount(group.ravel())[group] >= 8
    result = bed.copy()
    result[fill] += .5
    assert fill.any() and not (fill & ~free).any()
    assert (2*result == np.rint(2*result)).all()
    assert not _unsafe_steps(bed, result, np.zeros_like(field)).any()
    assert not _unsafe_steps(land.y, result, np.ones_like(field)).any()
    assert not (_lone_cells(result) & ~_lone_cells(bed)).any()
    for old, new in zip(_extrema(bed), _extrema(result)):
        assert not (new & ~old).any()
    for j in np.flatnonzero(fill.any(axis=1)):
        print('F01 fill world z', j+land.Z0, 'x', (np.flatnonzero(fill[j])+land.X0).tolist())
    return result


def main(out, check):
    if not __debug__:
        raise RuntimeError('Run with Python assertions enabled.')
    assert land.ROOT.parents[3] not in (out, *out.parents)
    if not check:
        for name in ('orchard16.bin', 'orchardLane16.bin'):
            if (out/name).exists() or (out/name).is_symlink():
                raise FileExistsError(out/name)
    bed, ink, raw = meadow._load(out)
    field, locked, free = _protected(out)
    result = _headland(bed, field, free)
    bank = meadow._encode(result, ink, locked)
    meadow._verify_pages(raw, bank, locked)
    meadow._proof(out, 'orchard', result, ink, locked, raw, bank, check)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('out', type=Path)
    parser.add_argument('--check', action='store_true', help='validate without writing')
    args = parser.parse_args()
    main(args.out.resolve(), args.check)

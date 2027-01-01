"""Offline CP16 Slate Run coves. python -B tests/cp16_quarry_shore.py DEST [--check]

Start with the signed saddle terrain and track proofs. Write three new files
in DEST. The third is a flat list of little-endian int32 cell indices for the
original Grove sampler. Treat these as its old empty water cells so streaming
does not spend any new random draws on grit or ledges. Use default sedge=3.
"""
import argparse
import hashlib
import json
from pathlib import Path
import struct
import zlib

import numpy as np
from scipy import ndimage as ndi

import cp16_meadow_study as meadow
from cp16_land_study import land, read
from cp16_lane_study import _panels

FILES = ('cove16.bin', 'coveLane16.bin', 'coveFill16.bin')
CROSS = ndi.generate_binary_structure(2, 1)


def _digest(data):
    return hashlib.sha256(data).digest()


def _signed(path, source):
    raw = path.read_bytes()
    assert raw[:32] == source and raw[32:64] == _digest(raw[64:]), path
    return raw


def _protected(out, bed, atlas):
    def load(name):
        return json.loads((out/name).read_text(encoding='utf-8-sig'))

    # Nothing on dry land can be filled. Only the existing bare, level stone
    # rim may share a *corner* with the reclaimed cells. This also excludes
    # every possible sand-side stand, fern, reed and planted strip.
    mat = land.material
    guard = ~((mat == 4) | ((mat == 15) & (bed == -1.5)))
    guard |= land.reserve | land.plot | land.drive | land.garden | land.track
    guard |= land.walk_zone | land.dirt | (land.lane != 0) | (land.d_road <= 7.)
    guard |= np.isfinite(land.deck) | np.isfinite(land.supports)
    guard |= (land.crop_index != 0) | (land.quarry_floor <= 4.)

    # Grove.seed_strip's full shelter envelope before the hash lottery.
    # Calculate at integer world cells, not the plan's half-cell positions.
    j, i = np.nonzero(land.quarry_water & np.isin(atlas[:, :, 2], [158, 162, 192]))
    x, z = i+land.X0, j+land.Z0
    t = np.clip((np.sin(.24*x+.19*z)+np.cos(.35*z-.04*x)+1.31)/2.46, 0., 1.)
    shelter = t*t*(3.-2.*t)
    pocket = np.sin(.382*x-.184*z)+np.cos(.711*z+.179*x)
    guard[j, i] |= pocket >= -.79+1.79*(1.-shelter)-.0001

    survey, slabs, rocks = load('vantage20.json'), load('slabs177.json'), load('ridge_rocks.json')
    assert len(survey['cells']) == land.W*land.D//2500 and slabs and rocks
    for p in survey['cells']+survey['approaches']:
        guard[int(p['z']-land.Z0), int(p['x']-land.X0)] = True
    for _, ((x, z), u, v, (w, d), _) in slabs:
        rx, rz = abs(u[0])*w+abs(v[0])*d, abs(u[1])*w+abs(v[1])*d
        j, i = z-land.Z0, x-land.X0
        guard[max(0, int(j-rz)):int(j+rz)+1, max(0, int(i-rx)):int(i+rx)+1] = True
    for x, z in rocks:
        j, i = int(z-land.Z0), int(x-land.X0)
        guard[max(0, j-3):j+4, max(0, i-3):i+4] = True
    free = land.quarry_water & np.all(atlas == (4, 0, 162), axis=2)
    free &= (bed == -2.5) & (land.wet_surface == -2.) & ~ndi.maximum_filter(guard, 3)
    # Every remaining wet neighbour must be a half-metre wading shelf.
    free &= ndi.minimum_filter(bed, footprint=CROSS) >= -2.5
    return guard, free, survey['cells']


def _pockets(free):
    # A candidate starts at a water corner with two perpendicular banks
    # in reach. Fill only the monotone staircase inside that corner. Never
    # project a spur across a straight bank or close the mouth of an inlet.
    wet = land.wet
    pockets = set()
    for j, i in zip(*np.nonzero(free)):
        for a, b in ((1, 1), (1, -1), (-1, 1), (-1, -1)):
            w = next((u for u in range(1, 4) if not wet[j, i+u*a]), 0)
            h = next((v for v in range(1, 4) if not wet[j+v*b, i]), 0)
            if not w or not h:
                continue
            zone = j+np.arange(h+1)[:, None]*b, i+np.arange(w+1)[None, :]*a
            patch = wet[zone]
            if patch[-1].any() or patch[:, -1].any() or np.any(patch & ~free[zone]):
                continue
            if (patch[1:] > patch[:-1]).any() or (patch[:, 1:] > patch[:, :-1]).any():
                continue
            v, u = np.nonzero(patch)
            if len(v) <= 6:
                pockets.add(tuple(sorted(zip(v*b+j, u*a+i))))
    return sorted(pockets)


def _runs(wet):
    lengths = []
    for field in (wet, wet.T):
        edge = field[1:] != field[:-1]
        changes = np.diff(np.pad(edge, ((0, 0), (1, 1))).astype('i1'), axis=1)
        lengths.extend(np.where(changes == -1)[1]-np.where(changes == 1)[1])
    return np.bincount(lengths, minlength=5)


def _walk_ok(old, new):
    for axis in (0, 1):
        limit = np.maximum(.5, abs(np.diff(old, axis=axis)))
        if (abs(np.diff(new, axis=axis)) > limit).any():
            return False
    return True


def _shape(bed, free):
    # Work across the entire surveyed pit, before slicing into stream pages.
    # Prefer broad bays, then shorter returns that break up equal flights.
    wet = land.wet.copy()
    options = _pockets(free)
    accepted = []
    while options:
        best, score = None, 0.
        for pocket in options:
            j, i = pocket[0]
            if len(pocket) >= 3 and any(len(p) >= 3 and (p[0][0]-j)**2+(p[0][1]-i)**2 <= 36
                                        for p in accepted):
                continue
            zone = np.s_[j-8:j+9, i-8:i+9]
            old = wet[zone]
            new = old.copy()
            for z, x in pocket:
                new[z-j+8, x-i+8] = False
            a, b = _runs(old), _runs(new)
            if a.sum() <= b.sum() or not np.array_equal(a[5:], b[5:]):
                continue
            if np.dot(b-a, np.arange(len(a))) != 0:
                continue
            top = bed[zone]+(land.wet[zone] != old)
            if not _walk_ok(land.corners(top), land.corners(top+(new != old))):
                continue
            gain = np.dot((b-a)[1:5], [-1.26, .17, .77, .28]) + 1.21*(a.sum()-b.sum())-.4*len(pocket)
            if gain > score:
                score, best = gain, pocket
        if best is None:
            break
        accepted.append(best)
        for j, i in best:
            wet[j, i] = False
        options = [p for p in options if all(wet[z, x] for z, x in p)]
    fill = land.wet != wet
    assert fill.any() and not (fill & ~free).any()
    assert ndi.label(land.quarry_water & ~fill)[1] == 1
    assert ndi.label(~wet)[1] == ndi.label(~land.wet)[1]
    return fill


def _encode(bed, fill):
    original = land.y, land.material, land.wet, land.wet_surface, land.carriageway
    try:
        # Retain the nearest-water datum (-2 m) for the dry wetness gradient.
        # Remove actual water panels, wading and depth only on reclaimed cells.
        # Keep the bit pattern of signed zero in all unmodified pages.
        land.y = bed.copy()
        land.y[fill] = -1.5
        land.material = np.where(fill, np.uint8(15), land.material)
        land.wet = land.wet & ~fill
        land.wet_surface = land.wet_surface.copy()
        land.wet_surface[fill] = np.nan
        terrain = land.encode()
        land.carriageway = lambda col: _panels(col, original[-1], 'bank')
        bank = land.encode()
    finally:
        land.y, land.material, land.wet, land.wet_surface, land.carriageway = original
    pages = meadow._overlay_pages(terrain, bank)
    payload = bytearray(struct.pack('<I', len(pages)))
    for key, page in pages.items():
        packed = zlib.compress(page, 4)
        payload.extend(struct.pack('<iiII', *key, len(page), len(packed)))
        payload.extend(packed)
    signature = _digest(terrain)
    lane = signature + _digest(payload) + payload
    assert 72 <= len(terrain)+64 <= 32*1024*1024 and 68 <= len(lane) <= 16*1024*1024
    return signature+terrain, lane, pages


def _graded(page):
    # Preserve every inclined road/shoulder quad, even in a changed tile.
    v = np.frombuffer(page, '<f4').reshape(-1, 4, 3)
    return v[np.all(np.ptp(v, axis=1) != 0, axis=1)]


def _verify(raw, tested, bed, guard, fill, lanes, revised):
    def cells(buf, dtype):
        return np.frombuffer(buf, dtype).reshape(bed.shape)

    assert lanes.keys() == revised.keys()
    before, old = read(raw, 64)
    after, new = read(tested, 64)
    a, b = [np.frombuffer(buf, 'u1').reshape(*bed.shape, 3) for buf in (before, after)]
    assert np.array_equal(a[~fill], b[~fill])
    assert (a[fill] == (4, 0, 162)).all() and (b[fill] == (15, 0, 94)).all()
    _, old = read(raw, old)
    heights, new = read(tested, new)
    target = cells(heights, '<f4')
    assert np.array_equal(target, bed+fill) and (2*target == np.rint(2*target)).all()
    assert np.array_equal(target[~land.wet], bed[~land.wet])
    assert (target[fill] == -1.5).all()
    # Every changed edge is a dry-to-dry join or the original one-metre
    # drop to the bed, with just half a metre visible above the water.
    for axis in (0, 1):
        edges = np.diff(fill, axis=axis)
        assert np.isin(abs(np.diff(target, axis=axis))[edges], [0., 1.]).all()
    delta = land.corners(fill.astype('f'))
    assert not delta[land.corners(guard.astype('f')) > 0].any()
    assert _walk_ok(land.corners(bed), land.corners(target))
    affected = ndi.maximum_filter(fill, 3)
    visited = changed = 0
    for j in range(0, land.D, land.TILE):
        for i in range(0, land.W, land.TILE):
            key = i+land.X0, j+land.Z0
            zone = np.s_[j:j+land.TILE, i:i+land.TILE]
            local = affected[zone].any()
            visited += 1
            for part in range(3):
                prev, old = read(raw, old)
                page, new = read(tested, new)
                if not local:
                    assert page == prev, (key, part)
                if part == 1:
                    changed += int(prev != page)
                    if key in lanes:
                        assert np.array_equal(_graded(lanes[key]), _graded(revised[key]))
                        if not local:
                            assert lanes[key] == revised[key]
            # All 51x51 corner records include the neighbour's shared edge.
            offsets = delta[j:j+land.TILE+1, i:i+land.TILE+1].ravel()
            u, v = np.frombuffer(prev, '<f4'), np.frombuffer(page, '<f4')
            assert np.array_equal(u+offsets, v) and _walk_ok(u.reshape(51, 51), v.reshape(51, 51))
    prev, old = read(raw, old)
    page, new = read(tested, new)
    water = cells(page, '<f4')
    assert np.isnan(water[fill]).all()
    assert np.array_equal(water[~fill], cells(prev, '<f4')[~fill], equal_nan=True)
    for _ in range(2):
        u, old = read(raw, old)
        v, new = read(tested, new)
        assert u == v
    assert old == len(raw) and new == len(tested) and visited == 432
    print('verified', visited, 'pages, near changes', changed, 'lane pages', len(lanes),
          'rebuilt', sum(lanes[k] != revised[k] for k in lanes))


def main(out, check):
    if not __debug__:
        raise RuntimeError('Run with Python assertions enabled.')
    assert land.ROOT.parents[3] not in (out, *out.parents)
    paths = [out/name for name in FILES]
    for path in paths:
        if path.is_symlink() or (path.exists() and not check):
            raise FileExistsError(path)
    source = _digest((land.ROOT/'land.bin').read_bytes())
    raw = _signed(out/'saddle16.bin', source)
    trail = _signed(out/'saddleLane16.bin', raw[32:64])
    pixels, pos = read(raw, 64)
    atlas = np.frombuffer(pixels, 'u1').reshape(*land.y.shape, 3)
    assert np.array_equal(atlas[:, :, 0], land.material)
    bed = np.frombuffer(read(raw, pos)[0], '<f4').reshape(land.y.shape)
    # Fail if the local encoder, trail profile or base data have drifted.
    base, original, lanes = _encode(bed, np.zeros_like(land.wet))
    assert source+base == raw and original == trail
    guard, free, survey = _protected(out, bed, atlas)
    fill = _shape(bed, free)
    result, lane, revised = _encode(bed, fill)
    terrain = source+result
    _verify(raw, terrain, bed, guard, fill, lanes, revised)
    indices = np.flatnonzero(fill).astype('<i4').tobytes()
    assert np.array_equal(np.frombuffer(indices, '<i4'), np.flatnonzero(fill))
    print('reclaimed', fill.sum(), 'm2, 1m runs', _runs(land.quarry_water)[1],
          'to', _runs(land.quarry_water & ~fill)[1], 'index bytes', len(indices))
    for p in survey:
        if p['key'] in ('D22', 'D23', 'C22', 'D20'):
            i, j = int(p['x']-land.X0), int(p['z']-land.Z0)
            zone = np.s_[j-12:j+13, i-12:i+13]
            old, new = land.quarry_water[zone], (land.quarry_water & ~fill)[zone]
            print(p['key'], 'filled', fill[zone].sum(), '1m runs in 25m window', _runs(old)[1], _runs(new)[1])
    outputs = (terrain, lane, indices)
    if not check:
        for path, data in zip(paths, outputs, strict=True):
            with path.open('xb') as f:
                f.write(data)
    if any(p.exists() for p in paths):
        for path, data in zip(paths, outputs, strict=True):
            assert path.read_bytes() == data, path
            print(path.name, len(data), 'sha256', _digest(data).hex())


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('out', type=Path)
    parser.add_argument('--check', action='store_true', help='Rebuild in memory only and compare any existing output')
    args = parser.parse_args()
    main(args.out.resolve(), args.check)

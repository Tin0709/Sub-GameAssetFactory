"""Offline cutbank shelf trials. Run python -B tests/cp16_meadow_study.py DEST.

DEST holds cutbank16.bin and the CP16 survey, floor and stone footprints.
The default ZIP includes the current bank-profile road finish. Use --bin
for a terrain proof and a separate, signed trail overlay so the renderer
also sees an active trail finish and applies the shared track normals.
"""
import argparse
import hashlib
import json
from pathlib import Path
import struct
import zipfile

import numpy as np
from scipy import ndimage as ndi

from cp16_land_study import land, read, _extrema, _lone_cells, _runs, _unsafe_steps
from cp16_lane_study import _panels, save_panels

PROOFS = ('saddle', 'copse')
RECORD = 'scenes/dev/world/cp14/land.bin'


def _load(out):
    source = (land.ROOT/'land.bin').read_bytes()
    atlas, offset = read(source, 0)
    assert read(source, offset)[0] == land.y.tobytes()
    assert atlas[::3] == land.material.tobytes()
    raw = (out/'cutbank16.bin').read_bytes()
    assert raw[:32] == hashlib.sha256(source).digest()
    assert raw[32:64] == hashlib.sha256(raw[64:]).digest()
    ink, offset = read(raw, 64)
    assert ink[::3] == atlas[::3]
    levels, _ = read(raw, offset)
    return np.frombuffer(levels, '<f4').reshape(land.y.shape), ink, raw


def _reserve(out):
    def load(name):
        return json.loads((out/name).read_text(encoding='utf-8-sig'))

    # Only grass, forest, meadow and dry geological terraces. Protect all
    # planted fields (including hay gaps), built land and authored accesses.
    dry = np.isin(land.material, [0, 1, 2, 5, 15])
    dry &= ~(land.wet | land.plot | land.drive | land.garden | land.dirt)
    dry &= np.isnan(land.deck) & np.isnan(land.supports) & (land.crop_index == 0)
    dry &= (land.lane == 0) & (land.quarry_floor > 4.)
    dry[[0, -1], :] = dry[:, [0, -1]] = False
    pit = (land.pit_dist < 56.) & (land.z < 232.)
    locked = ~dry | (land.shore <= np.where(pit, 3., 9.))
    rocks, floors = load('ridge_rocks.json'), load('slabs177.json')
    survey = load('vantage20.json')
    assert rocks and floors and len(survey['cells']) == land.W*land.D//2500
    # Slabs are indexed by 8 m pages. Enclose both local axes, converting
    # the projected half extents to all overlapping terrain cells.
    for _, ((x, z), u, v, (w, d), _) in floors:
        rx, rz = abs(u[0])*w+abs(v[0])*d, abs(u[1])*w+abs(v[1])*d
        j, i = z-land.Z0, x-land.X0
        locked[max(0, int(j-rz)):int(j+rz)+1, max(0, int(i-rx)):int(i+rx)+1] = True
    for x, z in rocks:
        j, i = int(z-land.Z0), int(x-land.X0)
        locked[max(0, j-1):j+2, max(0, i-1):i+2] = True
    for p in survey['cells'] + survey['approaches']:
        locked[int(p['z']-land.Z0), int(p['x']-land.X0)] = True

    # Preserve all four physical corner samples of every locked tile.
    free = ~ndi.maximum_filter(locked, 3) & (land.distance(land.plot) > 5.)
    return free, locked


def _profile(h):
    """Measure fronts on batches of independent padded shelf proposals."""
    a, b, c, d = h[:, :-1, :-1], h[:, :-1, 1:], h[:, 1:, :-1], h[:, 1:, 1:]
    flat = (a == b) & (a == c) & (a == d)
    # A right-angled turn consumes one or more corners of a 2x2 footprint.
    turn = ((a != b) | (c != d)) & ((a != c) | (b != d))
    edges = (a != b).sum((1, 2)) + (a != c).sum((1, 2))
    repeats = 0
    for v in (h, h.transpose(0, 2, 1)):
        x = v[:, 1:, :]
        rise = x - v[:, :-1, :]
        # Count matching half-step edges along cardinal and diagonal spans.
        # Each neighbourhood contains a fixed border, also for central cuts.
        for dz, dx in ((0, 1), (-1, 1), (1, 1), (2, 1), (-2, 1)):
            l, r = max(0, dz), max(0, -dz)
            pair = (slice(None), slice(l, -r or None), slice(dx, None))
            other = (slice(None), slice(r, -l or None), slice(None, -dx))
            match = (rise[pair] == rise[other]) & (x[pair] == x[other]) & (abs(rise[pair]) == .5)
            repeats += (match[pair] & match[other]).sum((1, 2))
    mid = h[:, 1:-1, 1:-1]
    same = sum((mid == side).astype('u1') for side in
               (h[:, :-2, 1:-1], h[:, 2:, 1:-1], h[:, 1:-1, :-2], h[:, 1:-1, 2:]))
    tips = (same < 2).sum((1, 2))
    return flat.sum((1, 2)), turn.sum((1, 2)), edges, repeats, tips


def _extend(h, room, sign, reach, wall, base):
    """Borrow one existing landing. Never lift a second, parallel contour."""
    nz, nx = h.shape[1]//2, h.shape[2]//2
    at = h[:, nz:nz+1, nx:nx+1]
    shelf = at + sign*.5
    cross = ndi.generate_binary_structure(2, 1)[None, ...]
    first = ndi.maximum_filter(h == shelf, footprint=cross)
    patch = (h == at) & room & (abs(shelf-base) <= np.maximum(1.5, abs(h-base)))
    rim = ndi.maximum_filter(h == shelf, (1, 3, 3))
    if reach == 1:
        patch &= rim
    else:
        # Wind the deeper return into the centre of a broad landing. Its
        # outer ends borrow just one cell, so it tapers into the old edge.
        z, x = np.ogrid[-nz:nz+1, -nx:nx+1]
        inner = (abs(z) < nz-3) & (abs(x) < nx-3)
        patch &= rim | (inner & ndi.maximum_filter(first, footprint=cross))
    patch &= wall | (ndi.maximum_filter(-sign*h, footprint=cross) + sign*h <= 0.)
    # Restrict each proposal to the connected part that contains its seed.
    # Separate the windows with a row of immutable cells when labelling.
    ids, _ = ndi.label(patch.reshape(-1, h.shape[-1]))
    ids = ids.reshape(h.shape)
    patch &= ids == ids[:, nz:nz+1, nx:nx+1]
    # Accept only a contiguous extension of a nearby shelf. Do not raise
    # the outer lip of a steep cliff to make an apparent flat spot.
    v = np.where(patch, shelf, h)
    valid = first[:, nz, nx] & patch[:, nz, nx]
    return v, patch, valid


def _ribbons(bed, free, trial, wall):
    # Draw along already repeated contours, never across flat interiors.
    # Saddle trims serrations with short square-ended returns. Copse lets
    # one longer arm turn back into the slope and widen a neighbouring seat.
    broad = trial == 'copse'
    sizes = [(2, 4), (3, 3), (1, 3), (2, 2)] if broad else [(1, 2), (2, 2), (1, 3)]
    rng = np.random.default_rng(162057)
    repeated = _runs(bed)
    target = bed.copy()
    groups = np.zeros_like(bed, dtype=np.int32)
    number = 0
    for phase in range(22 if broad else 18):
        nz, nx = sizes[(phase//2) % len(sizes)]
        if phase % 2:
            nz, nx = nx, nz
        iz, ix = np.ogrid[-nz-3:nz+4, -nx-3:nx+4]
        # Choose an independent set of centres. A clear rim around each
        # rectangle permits exact local scoring, even across 50 m pages.
        allowed = free & ~ndi.maximum_filter(groups != 0, 3)
        active = repeated & allowed
        active[:nz+3] = active[-nz-3:] = False
        active[:, :nx+3] = active[:, -nx-3:] = False
        rank = rng.random(bed.shape, dtype='f')*active
        window = (4*nz+3, 4*nx+3)
        active &= rank == ndi.maximum_filter(rank, window)
        # Keep proposals disjoint even on an exact tie.
        active &= ndi.uniform_filter(active.astype('f'), window) < 1.5/np.prod(window)
        j, i = np.nonzero(active)
        if not len(j):
            break
        index = j[:, None, None]+iz, i[:, None, None]+ix
        h = target[index]
        room = allowed[index]
        room &= (abs(iz) <= nz) & (abs(ix) <= nx)
        if broad and nz >= 2 and nx >= 2:
            # Return the two ends on opposite shoulders of the contour.
            side = rng.choice([-1, 1], size=(len(j), 1, 1))
            room &= (abs(iz) < nz) | (abs(ix) < nx) | (iz*ix*side < 0)
        before, turns, edges, runs, tips = _profile(h)
        stone, base = wall[index], land.y[index]
        gain = np.zeros(len(j))
        chosen = h
        for sign in (1, -1) if phase % 2 else (-1, 1):
            v, patch, valid = _extend(h, room, sign, 2 if broad else 1, stone, base)
            area = patch.sum((1, 2))
            valid &= (area >= np.where(stone[:, nz+3, nx+3], 2, 3)) & (area <= (18 if broad else 10))
            blocks, bends, length, after, spurs = _profile(v)
            valid &= (length <= edges + 2) & (spurs <= tips) & (after <= runs + (0 if broad else 2))
            # Reward fewer teeth, wider landings and short, legible changes
            # of direction. Avoid replacing a regular zigzag with a trench.
            score = (blocks-before) + .8*(turns-bends) + .5*(edges-length)
            score += (1.9 if broad else 1.5)*(runs-after) + 2.0*(tips-spurs) + .1*area
            take = valid & (score > gain)
            gain[take] = score[take]
            chosen = np.where(take[:, None, None], v, chosen)
        changed = chosen != h
        p, a, b = np.nonzero(changed)
        where = index[0][p, a, 0], index[1][p, 0, b]
        target[where] = chosen[changed]
        groups[where] = number+p+1
        number += len(j)
    return target, groups


def _settle(bed, candidate, groups, low, high, walls):
    """Veto entire proposals when an unsafe join or a closed shelf appears."""
    def narrow(h):
        same = sum((h == np.roll(h, d, a)).astype('u1') for a in (0, 1) for d in (-1, 1))
        return (same < 2) & (land.d_road <= 7.)

    verge, lone = narrow(bed), _lone_cells(bed)
    for _ in range(32):
        invalid = _unsafe_steps(bed, candidate, walls)
        unsupported = (narrow(candidate) & ~verge) | (_lone_cells(candidate) & ~lone)
        invalid |= ndi.maximum_filter(unsupported, 3)
        if not invalid.any():
            # A former cut may use a crossing two tiles beyond the new lip.
            invalid = ndi.maximum_filter(_unsafe_steps(land.y, candidate, np.ones_like(walls)), 7)
        if not invalid.any():
            basin, peak = _extrema(candidate)
            invalid = ndi.maximum_filter((basin & ~low) | (peak & ~high), 3)
        if not invalid.any():
            return
        bad_ids = np.unique(groups[invalid & (candidate != bed)])
        assert len(bad_ids) and bad_ids[0] > 0
        undo = np.isin(groups, bad_ids)
        candidate[undo] = bed[undo]
    raise AssertionError('Unresolved shelf joins')


def study(bed, free, locked, trial):
    low, high = _extrema(bed)
    work = free & ~ndi.binary_dilation(low | high)
    stone = np.isin(land.material, [5, 15]) & (land.pit_dist < 56.) & (land.z < 232.)
    wall = stone & work & (land.shore > 4.) & (land.d_road > 3.5)
    result, groups = _ribbons(bed, work, trial, wall)
    # Saddle preserves every crossing. Only Copse can leave a one-metre
    # face in dry quarry rock, with a walkable bypass within two metres.
    if trial == 'saddle':
        wall = np.zeros_like(wall)
    _settle(bed, result, groups, low, high, wall)
    changed = result != bed
    assert not (changed & ~work).any()
    assert np.max(abs(result-bed)) <= .5 and (2*result == np.rint(2*result)).all()
    corners = land.corners(locked.astype('f')) > 0
    assert np.array_equal(land.corners(result)[corners], land.corners(bed)[corners])
    hits = [np.count_nonzero(_runs(h) & free) for h in (bed, result)]
    assert hits[1] < hits[0]
    faces = sum(np.count_nonzero((abs(np.diff(result, axis=a)) > .5) &
                                 (abs(np.diff(bed, axis=a)) <= .5)) for a in (0, 1))
    print(trial, 'changed', changed.sum(), 'shelves', np.unique(groups[changed]).size,
          'repeated', *hits, 'new full faces', faces, 'vs cutbank')
    return result


def _encode(result, ink, locked, *, bank=True):
    original, source = land.y, land.carriageway
    try:
        land.y = result
        if bank:
            land.carriageway = lambda col: _panels(col, source, 'bank')
        data = land.encode()
    finally:
        land.y, land.carriageway = original, source
    atlas, offset = read(data, 0)
    assert atlas[::3] == ink[::3] and read(data, offset)[0] == result.tobytes()

    def packed(buf):
        return np.frombuffer(buf, 'u1').reshape(*result.shape, 3)[locked]

    assert np.array_equal(packed(atlas), packed(ink))
    return data


def _verify_pages(raw, data, locked):
    """Check the actual stream, including the shared seams between pages."""
    def start(buf, offset):
        _, offset = read(buf, offset)
        return read(buf, offset)[1]

    old, new = start(raw, 64), start(data, 0)
    guard = land.corners(locked.astype('f')) > 0
    for j in range(0, land.D, land.TILE):
        for i in range(0, land.W, land.TILE):
            for _ in range(3):  # far, near, physical surface
                a, old = read(raw, old)
                b, new = read(data, new)
            mask = guard[j:j+land.TILE+1, i:i+land.TILE+1].ravel()
            assert np.array_equal(np.frombuffer(a, '<f4')[mask], np.frombuffer(b, '<f4')[mask])
    # Baked water, bridge decks and all crop IDs must still match.
    for _ in range(3):
        a, old = read(raw, old)
        b, new = read(data, new)
        assert a == b
    assert old == len(raw) and new == len(data)


def _overlay_pages(terrain, bank):
    """Independent decoder check. Only changed near pages belong in the overlay."""
    a = b = 0
    for _ in range(2):
        v, a = read(terrain, a)
        w, b = read(bank, b)
        assert v == w
    pages = {}
    for z in range(land.Z0, land.Z0+land.D, land.TILE):
        for x in range(land.X0, land.X0+land.W, land.TILE):
            for part in range(3):
                v, a = read(terrain, a)
                w, b = read(bank, b)
                if v == w:
                    continue
                assert part == 1 and len(w) % 48 == 0
                if not np.array_equal(np.frombuffer(v, '<f4'), np.frombuffer(w, '<f4')):
                    assert land.TILE*4*48 < len(w) <= 4*1024*1024
                    pages[x, z] = w
    assert terrain[a:] == bank[b:] and pages
    return pages


def _proof(out, trial, result, ink, locked, raw, bank, check):
    # The terrain body has stepped roads. The proof reader checks it
    # against CP14. The lane reader checks against this body, not CP14,
    # the 64-byte header, or the bank-profile mesh from the ZIP.
    path = out/(trial+'16.bin')
    lane = out/(trial+'Lane16.bin')
    terrain = _encode(result, ink, locked, bank=False)
    _verify_pages(raw, terrain, locked)
    pages = _overlay_pages(terrain, bank)
    digest = hashlib.sha256(terrain).digest()
    header = raw[:32] + digest
    assert 72 <= len(header)+len(terrain) <= 32*1024*1024
    if not check:
        save_panels(out, lane.name, terrain, bank)
        with path.open('xb') as f:
            f.write(header)
            f.write(terrain)
    if path.exists() or lane.exists():
        assert path.read_bytes() == header + terrain
        overlay = lane.read_bytes()
        assert 68 <= len(overlay) <= 16*1024*1024
        assert overlay[:32] == digest and overlay[32:64] == hashlib.sha256(overlay[64:]).digest()
        count, = struct.unpack_from('<I', overlay, 64)
        assert count == len(pages)
        pos = 68
        for _ in range(count):
            key = struct.unpack_from('<ii', overlay, pos)
            mesh, pos = read(overlay, pos+8)
            assert pages.pop(key) == mesh
        assert not pages and pos == len(overlay)
        print(path.name, digest.hex(), lane.name, overlay[32:64].hex(), count, 'pages verified')
    else:
        print(trial, len(pages), 'overlay pages checked in memory')


def main(out, trials, check, binary=False):
    if not __debug__:
        raise RuntimeError('Run with Python assertions enabled.')
    assert land.ROOT.parents[3] not in (out, *out.parents)
    if not check:
        targets = [name for trial in trials for name in
                   ([trial+'16.bin', trial+'Lane16.bin'] if binary else ['strata_'+trial+'.zip'])]
        if len(targets) != len(set(targets)):
            raise ValueError('Duplicate trial')
        for name in targets:
            if (out/name).exists() or (out/name).is_symlink():
                raise FileExistsError(out/name)
    bed, ink, raw = _load(out)
    free, locked = _reserve(out)
    for trial in trials:
        path = out/('strata_'+trial+'.zip')
        result = study(bed, free, locked, trial)
        data = _encode(result, ink, locked)
        _verify_pages(raw, data, locked)
        if not check and not binary:
            with zipfile.ZipFile(path, 'x') as pack:
                pack.writestr(zipfile.ZipInfo(RECORD), data)
        if path.exists():
            with zipfile.ZipFile(path) as pack:
                assert pack.namelist() == [RECORD] and pack.read(RECORD) == data
        if binary:
            _proof(out, trial, result, ink, locked, raw, data, check)
        else:
            print('checked' if check else 'wrote', path.name, len(data))


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('out', type=Path)
    parser.add_argument('--trials', choices=PROOFS, nargs='+', default=PROOFS)
    parser.add_argument('--check', action='store_true', help='validate in memory only')
    parser.add_argument('--bin', action='store_true', help='write terrain and trail proof pairs instead of ZIPs')
    args = parser.parse_args()
    main(args.out.resolve(), args.trials, args.check, args.bin)

"""Build default floor masks from the Evergreen EVG1 cells, without editing them.

python tools/evergreen_roofs.py <GodotLab> [--report path.json]
Requires numpy and scipy. A mask byte stores one plus the first hidden
height relative to the floor, with bit 7 set for indoor columns. Zero
leaves a column intact. Only accept the surveyed Oakwood slab families.
"""
import argparse
import json
from pathlib import Path
import struct
import zlib

import numpy as np
from scipy import ndimage as ndi


def volume(root, x, z, w, h, y, layers):
    result = np.zeros((layers, h, w), dtype='<u2')
    for i in range(x // 32, (x+w-1) // 32 + 1):
        for j in range(z // 32, (z+h-1) // 32 + 1):
            path = root / 'cells' / f'{i}_{j}.z'
            cells = np.frombuffer(zlib.decompress(path.read_bytes()), '<u2').reshape(-1, 32, 32)
            a, b = max(x, i*32), max(z, j*32)
            c, d = min(x+w, i*32+32), min(z+h, j*32+32)
            part = cells[y+16:y+16+layers, b-j*32:d-j*32, a-i*32:c-i*32]
            result[:len(part), b-z:d-z, a-x:c-x] = part
    return result


def components(mask):
    groups, _ = ndi.label(mask)
    for i, bounds in enumerate(ndi.find_objects(groups), 1):
        yield bounds, groups[bounds] == i


def biggest(mask):
    labels, count = ndi.label(mask)
    if not count:
        raise ValueError('Missing ceiling')
    return labels == 1 + np.argmax(np.bincount(labels.ravel())[1:])


# Projected areas, invariant under rotation. Check the actual ceilings and
# windows too, to avoid accepting a decorative slab patio or a parking lot.
FAMILIES = {917, 758, 817, 729, 770, 702, 594, 571, 755, 410, 567, 618, 508, 595, 545}
FULL = np.ones((3, 3), bool)


def floors(names, cells, size, roof):
    def match(fn):
        return np.array([fn(name) for name in names])[cells]

    planks = match(lambda b: b.endswith('_planks'))
    window = match(lambda b: 'window' in b)
    ceiling = match(lambda b: b in ('smooth_sandstone', 'smooth_quartz', 'coarse_dirt', 'smooth_stone'))
    stairs = match(lambda b: b.endswith('_stairs'))
    fixtures = match(lambda b: 'ceiling_' in b or b.endswith('_chandelier'))
    trim = match(lambda b: b.endswith(('_trapdoor', '_door', '_shelf', '_blinds', '_slab'))
                 or b in ('sphere_lantern', 'street_lantern', 'electricbox', 'wall_lamp_2'))
    attachments = match(lambda b: b.endswith(('_blinds', '_wall_clock', '_hanging_shelf'))
                        or b in ('wall_shelf', 'wall_lamp_2', 'coat_hanger'))
    posts = match(lambda b: b.endswith('_fence'))

    # Relative to the district survey bottom y=9.
    levels = [(1, 4)] if size == 758 else [(2, 7), (8, 12)] if size == 729 else [(2, 5)]
    for base, lid in levels:
        if window[base:lid].sum() < 6 and not (size == 729 and base == 8):
            raise ValueError('Missing window band')
        if size == 729 and base == 2:
            # The downstairs wings extend beyond the first-floor slab.
            # Its wall course at y=14 closes all windows and both bay doors.
            band = planks[4] | planks[5]
            inside = biggest(ndi.binary_fill_holes(band) & ~band)
            inside = ndi.binary_fill_holes(inside)
        else:
            cap = ceiling[lid]
            if size == 618 and cap.sum() < 130:
                cap = cap | match(lambda b: b == 'oak_planks')[lid]
            inside = ndi.binary_fill_holes(biggest(cap))
        if inside.sum() < 130 or inside.sum() > size * .87:
            raise ValueError(f'Unexpected footprint {size}, {inside.sum()}')
        inner_edge = inside & ~ndi.binary_erosion(inside)
        outer = ndi.binary_dilation(inside, FULL) & ~inside
        envelope = ndi.binary_dilation(inside | outer, FULL)
        eave = roof & ndi.binary_dilation(envelope, FULL, iterations=3)
        first = np.zeros(roof.shape, 'u1')
        first[eave | inside | outer] = lid - base + 1
        # Strip walls down to the floor but leave patios and their contents.
        walls = outer & (planks[base:lid+1].any(0) | window[base:lid+1].any(0))
        first[walls] = 1
        if size == 729 and base == 2:
            for k in (6, 5):
                first[match(lambda b: b.endswith('_slab'))[k] & eave & ~walls] = k - base + 1
            # Trim beneath the second storey projects across wider
            # rooms downstairs. Follow that fascia without touching
            # the stair block, inner partitions or oak support cores.
            fascia = match(lambda b: b == 'pale_oak_planks')[lid - 1] & inside
            first[fascia] = np.minimum(first[fascia], lid - base)
            # The garage shutter and porch soffit use mod shelves
            # and trapdoors attached to the facade, not floor furniture.
            shutter = inner_edge & match(lambda b: b == 'pale_oak_shelf')[base + 2]
            soffit = ~inside & eave & match(lambda b: b == 'iron_trapdoor')[base + 3]
            first[shutter] = np.minimum(first[shutter], 3)
            first[soffit] = np.minimum(first[soffit], 4)
            first[stairs[lid]] += 1
        # Include hanging fixtures and the exterior lintels they depend on.
        # Never lower the cut as far as a cupboard inside the floor plan.
        for k in range(lid - 1, base - 1, -1):
            remove = (outer & trim[k]) | (envelope & ~inside & eave & trim[k])
            if k >= base + 2:
                # Fan blades and chandelier arms extend outside their block.
                adjacent_air = ndi.binary_dilation(fixtures[k], FULL) & (cells[k] == 0)
                remove |= inside & (fixtures[k] | adjacent_air)
            if k > base:
                remove |= inner_edge & attachments[k]
            # House trim posts run all the way up to the projecting eave.
            remove |= envelope & ~inside & eave & posts[k] & posts[base + 2]
            first[remove & ((first == 0) | (first > k - base + 1))] = k - base + 1
        # Fill only empty air beyond the fascia. MSAA can otherwise leave
        # a row of bright samples where roof texels touch an empty cell.
        guard = ndi.binary_dilation(eave, FULL) & (first == 0) & ~(cells[lid:] != 0).any(0)
        first[guard] = lid - base + 1
        first[inside] |= 128
        yield base, lid, first


def build(root, report=None):
    names = [line.split()[0].split(':')[-1] for line in (root/'states.txt').read_text().splitlines()]
    x0, z0 = 1336, 0
    cells = volume(root, x0, z0, 624, 424, 9, 24)
    slab = np.array([b.endswith('_slab') for b in names])[cells[4:18]]
    records = bytearray()
    sites = []
    for (zs, xs), roof in components(slab.any(0)):
        size = int(roof.sum())
        if size not in FAMILIES:
            continue
        a = cells[:, zs, xs]
        x, z = xs.start+x0, zs.start+z0
        h, w = roof.shape
        high = int(np.where(slab[:, zs, xs] & roof)[0].max()) + 16
        for base, lid, mask in floors(names, a, size, roof):
            free = (mask > 127) & (a[base] == 0) & (a[base+1] == 0) & (a[base-1] != 0)
            if not free.any():
                raise ValueError(f'No clear floor in {x}, {z}')
            k, j = np.unravel_index(np.argmax(ndi.distance_transform_edt(np.pad(free, 1))[1:-1, 1:-1]), free.shape)
            sites.append(dict(family=size, origin=[x, z], size=[w, h], floor=base+9, ceiling=lid+9,
                              inside=int((mask > 127).sum()), spot=[x+int(j), base+9, z+int(k)]))
            records.extend(struct.pack('<hhBBBBB', x, z, w, h, base+9, lid+9, high))
            records.extend(mask.tobytes())
    if report:
        report.write_text(json.dumps(sites, indent=1))
    if not sites:
        raise ValueError('No matching floor plans')
    target = root/'roofs.evr'
    tmp = target.with_suffix('.evr.tmp')
    tmp.write_bytes(struct.pack('<4sII', b'EVR1', len(sites), len(records)) + zlib.compress(records, 9))
    tmp.replace(target)
    print(len(sites), 'floors,', len({tuple(s['origin']) for s in sites}), 'buildings,', target.stat().st_size, 'bytes')


if __name__ == '__main__':
    cli = argparse.ArgumentParser()
    cli.add_argument('root', type=Path)
    cli.add_argument('--report', type=Path)
    args = cli.parse_args()
    build(args.root, args.report)

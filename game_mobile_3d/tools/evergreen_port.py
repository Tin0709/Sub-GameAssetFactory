"""Bake surveyed port structures after the Evergreen cell import.

python tools/evergreen_port.py <GodotLab>
EVR4 prepends one building profile byte to each EVR3 floor record.
The profiles describe the opaque volume, not a physics or navigation mesh.
"""
import argparse
from pathlib import Path
import struct
import zlib

import numpy as np

from evergreen_estate import load_faces
from evergreen_halls import lining
from evergreen_roofs import components, volume
from evergreen_sections import close_faces


GABLE, FREIGHT, BOOTH, CANOPY, FREESTANDING = 1, 2, 3, 4, 5
# Envelopes include striped awnings, dock signs and their overhangs.
PIERS = [
    (676, 1518, 36, 21), (719, 1518, 36, 21), (759, 1518, 36, 21),
    (871, 1518, 33, 21), (910, 1518, 33, 21), (950, 1518, 33, 21),
    (677, 1558, 55, 32), (677, 1595, 55, 32), (980, 1558, 30, 29), (980, 1595, 30, 29),
    (1361, 1548, 39, 31), (1460, 1547, 24, 33),
]
DEPOTS = [(1121, 1546, 110, 41), (1241, 1546, 110, 41)]
CABINS = [(1425, 1509, 6, 7), (1442, 1509, 6, 7)]


def bake(site, kind, root, names, solid, models):
    x, z, w, d = site
    floor = 10
    cells = volume(root, x, z, w, d, 0, 32)
    top = int(np.nonzero(cells)[0].max()) + 1
    j, i = np.indices((d, w))
    # Keep the two staffed cabins independent of the canopy above the road.
    if kind == BOOTH:
        pad, front, top, lid = 0, d - 1, 15, 13
        if not (cells[14] != 0).all():
            raise ValueError(f'Cabin lid changed at {site}')
    else:
        pad = 1
        front = d - 5
        lid = 19 if kind == FREIGHT else 15
        if not (cells[11, 1, 1:-1] != 0).all() or not (cells[11, 1:front, [1, -2]] != 0).all():
            raise ValueError(f'Perimeter changed at {site}')
        if kind == FREIGHT and (cells[24] != 0).sum() < w * 36:
            raise ValueError(f'Depot lid changed at {site}')
    rec = (x, z, w, d, floor, lid, top)
    cols = (i > pad) & (i < w - pad - 1)
    inside = cols & (j > pad) & (j < front)
    # Test the actual openings. The two depots have different loading bays.
    passage = (cells[floor:floor+2] == 0).all(axis=0)
    threshold = cols & (j == front) & passage
    if int(threshold.sum()) not in {GABLE: (5,), FREIGHT: (42, 51), BOOTH: (2,)}[kind]:
        raise ValueError(f'Unexpected door count at {site}: {threshold.sum()}')
    inside |= threshold
    # Keep exterior cones, pallets, signs on the ground and stall displays.
    # Aisles stay readable with the first tier of stock and the support feet.
    first = np.full((d, w), floor, dtype=int)
    first[j > front] = 14
    first[inside] = 12
    if kind != FREIGHT:
        # Clocks, shelves and service signs follow the wall they hang on.
        # Keep a third block only on top of a grounded stack.
        attached = np.array(['wall_' in n or n in ('tool_board', 'set_2_hanging_shelf')
                             for n in names])
        first[inside & (cells[11] == 0) & attached[cells[12]]] = 11
        first[inside & (cells[11] != 0) & ~attached[cells[12]]] = 13
    if kind == FREIGHT:
        # Closed loading doors still block movement. Keep a low sill with
        # the same width as the original masonry, including narrow jambs.
        sill = (j == front) & cols & solid[cells[10]] & solid[cells[11]]
        first[sill] = 11
    elif kind == GABLE:
        poles = np.isin(np.array(names)[cells[10]], ['spruce_fence']) & (j > front)
        first[poles] = floor
    wall = np.zeros_like(inside)
    fields = np.stack([first - floor + 1 + 128 * inside, wall], axis=-1).astype('u1')
    faces = close_faces(rec, cells[:top], first, wall, solid, models,
                        names.index('white_concrete'), wall, ())
    # The flush inlay follows actual masonry only, so a player can tell
    # an open loading bay from the blocked one while looking down.
    rim = ((j == pad) | (j == front) | (i == pad) | (i == w - pad - 1))
    rim &= (j >= pad) & (j <= front) & (i >= pad) & (i < w - pad)
    rim &= (first == floor) & ~passage
    faces = lining(faces, rec, rim, models[names.index('polished_tuff')])
    print(site, kind, int(inside.sum()), 'inside', int(threshold.sum()), 'opening',
          struct.unpack_from('<I', faces)[0], 'vertices')
    return struct.pack('<BhhBBBBB', kind, *rec) + fields.tobytes() + faces


def checkpoint(root, names, solid, models):
    # Open-air lane. Leave the two independent cabins below it untouched.
    rec = (1410, 1501, 52, 20, 10, 20, 25)
    cells = volume(root, *rec[:4], 0, rec[-1])
    pillars = np.array(names)[cells[15]] == 'polished_basalt'
    if pillars.sum() != 12 or (cells[21] != 0).sum() != 988:
        raise ValueError('Gate canopy changed')
    first = np.where(pillars, 12, 15)
    empty = np.zeros_like(pillars)
    fields = np.stack([first - rec[4] + 1, empty], axis=-1).astype('u1')
    faces = close_faces(rec, cells, first, empty, solid, models,
                        names.index('polished_basalt'), empty, ())
    return struct.pack('<BhhBBBBB', CANOPY, *rec) + fields.tobytes() + faces


def cargo(root, names, solid, models):
    # Contiguous stacks have a one-block breathing space in the yard.
    # Check the actual footprint and the complete vertical run before
    # assigning it. Skipping a changed stack leaves that object intact.
    yard = volume(root, 1120, 1618, 289, 53, 0, 30)
    stacks = []
    for (j, i), area in components(yard[12] > 0):
        if area.shape != (6, 16) or not area.all():
            continue
        block = yard[10:, j, i] > 0
        top = int(np.nonzero(block)[0].max()) + 1
        if top in (6, 12, 18) and block[:top].all():
            stacks.append((1120+i.start, 1618+j.start, 16, 6))
    trucks = [(1150, 1589, 33, 6), (1305, 1590, 26, 6),
              (1362, 1601, 26, 6), (1395, 1687, 23, 6)]
    print(len(stacks), 'stacks and', len(trucks), 'vehicle envelopes')
    for site in stacks + trucks:
        x, z, w, d = site
        cells = volume(root, x, z, w, d, 0, 30)
        top = int(np.nonzero(cells)[0].max()) + 1
        if site in trucks and (top not in (16, 17) or
                               (cells[10] == names.index('chiseled_polished_blackstone')).sum() < 8):
            raise ValueError(f'Vehicle changed at {site}')
        rec = (x, z, w, d, 10, 12, top)
        first = np.full((d, w), 11)
        empty = np.zeros_like(first)
        fields = np.stack([first - 9, empty], axis=-1).astype('u1')
        faces = close_faces(rec, cells[:top], first, empty, solid, models,
                            names.index('stone'), empty, ())
        if site in trucks:
            # A continuous top over the axle groups keeps the truck shape
            # legible from above. Use only the projected body of the trailer.
            footprint = (cells[11:top] > 0).any(0)
            footprint[[0, -1]] = False
            faces = lining(faces, (x,z,w,d,11), footprint, models[names.index('polished_andesite')])
        else:
            # Keep the paint and corner marks of the bottom container. Only
            # a low lip should remain in a one-block passage.
            n, = struct.unpack_from('<I', faces)
            xyz = np.frombuffer(faces, '<f4', n*3, 4).copy().reshape(-1,3)
            if not (xyz[:, 1] == 11).all():
                raise ValueError(f'Non-planar cargo cap at {site}')
            xyz[:, 1] = 10.25
            faces = faces[:4] + xyz.tobytes() + faces[4+n*12:]
        yield struct.pack('<BhhBBBBB', FREESTANDING, *rec) + fields.tobytes() + faces


def build(root):
    states = (root / 'states.txt').read_text(encoding='utf8').splitlines()
    names = [line.split()[0].split(':')[-1] for line in states]
    solid, models = load_faces(root, states)
    records = [bake(site, kind, root, names, solid, models)
               for kind, group in ((GABLE, PIERS), (FREIGHT, DEPOTS), (BOOTH, CABINS))
               for site in group]
    records.append(checkpoint(root, names, solid, models))
    records.extend(cargo(root, names, solid, models))
    raw = b''.join(records)
    if len(raw) > 4194304:
        raise ValueError('Port plans exceed reader limit')
    dest = root / 'docks.evr'
    tmp = dest.with_suffix('.evr.tmp')
    tmp.write_bytes(struct.pack('<4sII', b'EVR4', len(records), len(raw)) + zlib.compress(raw, 9))
    tmp.replace(dest)
    print(len(raw), 'raw,', dest.stat().st_size, 'bytes')


if __name__ == '__main__':
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument('root', type=Path)
    build(cli.parse_args().root)

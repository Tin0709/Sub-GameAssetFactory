"""Bake the surveyed Tudor wings plus the faces exposed by a cutaway.

python tools/evergreen_estate.py PATH_TO_GODOTLAB
Requires the local source model pack used by Mesh.java. No world edits.
"""
import argparse
from pathlib import Path
import struct
import zipfile
import zlib

import numpy as np
from scipy import ndimage as ndi
from evergreen_roofs import volume

X, Z, W, D = 2021, 298, 44, 75
# Inclusive lines inside the window reveals. Different storeys have
# different footprints. In particular the entry court stays outside.
GROUND = [(302, 309, 2026, 2033), (305, 317, 2036, 2048),
          (317, 319, 2040, 2043), (317, 325, 2047, 2055),
          (320, 325, 2033, 2046), (326, 337, 2036, 2045),
          (327, 332, 2046, 2055), (334, 338, 2045, 2050),
          (339, 346, 2032, 2055), (338, 347, 2039, 2050),
          (348, 366, 2039, 2051), (358, 363, 2052, 2053)]
UPPER = [(305, 317, 2036, 2048), (318, 325, 2036, 2055),
         (322, 324, 2033, 2035), (326, 333, 2039, 2044),
         (334, 338, 2038, 2050), (339, 346, 2032, 2055),
         (347, 366, 2039, 2051), (358, 363, 2052, 2053)]


def plan(blocks, base, ranges):
    inside = np.zeros((D, W), bool)
    for z0, z1, x0, x1 in ranges:
        inside[z0-Z:z1-Z+1, x0-X:x1-X+1] = True
    # Follow the eaves, including chimneys and the ridge above the atrium.
    roof = np.isin(blocks[29:], ['deepslate_tile_stairs', 'deepslate_brick_stairs',
                 'cobbled_deepslate_stairs', 'bone_block', 'deepslate_tiles']).any(0)
    eaves = ndi.binary_dilation(roof, iterations=2) & ndi.binary_dilation(
        inside, np.ones((3, 3)), iterations=6)
    ring = ndi.binary_dilation(inside, np.ones((3, 3)), iterations=2)
    first = np.full(inside.shape, 64, dtype=int)
    first[eaves] = base+4
    first[ring] = base
    first[inside] = base+4
    # Ceiling cornices and inverted shelves float over an otherwise open
    # doorway when their supports disappear. Keep supported furniture.
    beam = np.isin(blocks[base+3], ['stripped_pale_oak_log', 'stripped_pale_oak_wood',
                                    'pale_oak_shelf', 'quartz_pillar'])
    hanging = (blocks[base+2] == 'air') & np.isin(blocks[base+3],
        ['bamboo_trapdoor', 'dark_oak_trapdoor', 'dark_oak_shelf', 'lantern',
         'white_stained_glass_pane', 'bamboo_button', 'pale_oak_trapdoor'])
    first[inside & (beam | hanging)] = base+3
    pendants = (blocks[base+2] == 'spruce_fence') & (blocks[base+1] == 'air')
    first[inside & pendants] = base+2
    # North bedrooms have raised floors. Keep their landing and the steps
    # climbing through the lower ceiling, including the stringers below.
    if base == 21:
        first[334-Z:338-Z, 2045-X:2051-X] = 27
        first[335-Z:338-Z, 2045-X:2047-X] = 28
        first[337-Z:339-Z, 2045-X:2047-X] = 27
    else:
        first[305-Z:318-Z, 2036-X:2049-X] = 32
    # Keep foliage at the base of the facade and in the courtyard. Clip
    # only the occupied house columns above it.
    garden = np.char.endswith(blocks[base], '_leaves') | np.isin(blocks[base],
        ['short_grass', 'tall_grass', 'grass_block', 'dirt', 'moss_block'])
    first[garden & ~inside & ring] = base + 3
    # The west threshold is one block in from the exterior leaf. Keep
    # both moving panels and the centre post, drop their overhead trim.
    if base == 21:
        inside[322-Z:325-Z, 2032-X] = True
        first[322-Z:325-Z, 2031-X:2033-X] = 23
        first[319-Z:328-Z, 2030-X] = 23
        first[321-Z, 2030-X] = 22
        first[319-Z, 2032-X:2034-X] = 22
    assert np.all(first[inside] >= base+2)
    mask = np.where(first == 64, 0, first-base+1).astype('u1')
    mask[inside] |= 128
    if base == 21:
        # Bit 6 marks attached vines, as distinct from garden trees.
        for x, z in [(2030,325), (2030,326), (2032,319), (2033,319),
                     (2032,327), (2031,327), (2031,328), (2032,328)]:
            if mask[z-Z,x-X]:
                mask[z-Z,x-X] |= 64
    return first, mask


def load_faces(root, states):
    # Match Mesh.java's solid test and cull directions. A cube collision
    # alone says nothing about whether a particular face was exported.
    uv = np.loadtxt(root/'uv.txt', skiprows=1, usecols=(0, 1, 2, 3)) / [4096, 2048, 4096, 2048]
    solid = np.zeros(len(states), bool)
    sides = np.zeros(len(states), np.uint8)
    models = [[] for _ in states]
    with zipfile.ZipFile(root/'model_inputs.zip') as archive:
        if archive.read('states.txt').decode().splitlines() != states:
            raise ValueError('Model pack and world state order differ')
        for line in archive.open('faces.txt'):
            fields = line.split()
            if fields[0] == b's':
                key = int(fields[1])
                block = states[key].split()[0]
                solid[key] = fields[2] == b'true' and not block.endswith(
                    ('_leaves', 'glass', 'glass_pane', ':ice'))
                continue
            side, normal, tile, color = map(int, fields[1:5])
            if side < 0:
                continue
            v = np.array(fields[5:], dtype='f').reshape(4, 5)
            if side == normal and np.all(np.minimum(abs(v[:, :3]), abs(v[:, :3]-1)) < .001):
                sides[key] |= 1 << side
            v[:, 3:] = uv[tile, :2] + uv[tile, 2:] * v[:, 3:].clip(0, 1)
            models[key].append((side, normal, color, v))
    return solid & (sides == 63), models


def caps(cells, first, solid, models):
    # Only restore a surviving face if it was culled by a now-hidden
    # solid neighbour. Crossed quads, windows and unculled trim stay as-is.
    hidden = np.arange(len(cells))[:, None, None] >= first
    faces, codes = [], []
    steps = [(1, 0, 0), (0, -1, 0), (0, 1, 0), (0, 0, -1), (0, 0, 1)]
    for side, (dy, dz, dx) in enumerate(steps, 1):
        neighbour = np.roll(hidden & solid[cells], (-dy, -dz, -dx), axis=(0, 1, 2))
        for y, z, x in np.argwhere(neighbour & ~hidden & (cells != 0)):
            if not (0 <= x+dx < W and 0 <= z+dz < D and y+dy < len(cells)):
                continue
            for cull, normal, color, quad in models[cells[y, z, x]]:
                if cull != side:
                    continue
                v = quad.copy()
                v[:, :3] += [X+x, y, Z+z]
                v[:, 4] *= -1  # as in EVG1, preserve indoor surfaces from grass remapping
                faces.append(v)
                codes.append(bytes([color >> 16 & 255, color >> 8 & 255, color & 255, normal])*4)
    verts = np.concatenate(faces).astype('<f4')
    return struct.pack('<I', len(verts)) + verts[:, :3].tobytes() + verts[:, 3:].tobytes() + b''.join(codes)


def build(root, target):
    states = (root/'states.txt').read_text(encoding='utf8').splitlines()
    cells = volume(root, X, Z, W, D, 0, 64)
    names = np.array([v.split()[0].split(':')[-1] for v in states])
    blocks = names[cells]
    if (blocks[20] == 'spruce_planks').sum() < 600 or blocks[26, 337-Z, 2045-X] != 'spruce_stairs':
        raise ValueError('Unexpected manor revision')
    solid, models = load_faces(root, states)
    buf = bytearray()
    for base, lid, ranges in [(21, 26, GROUND), (27, 31, UPPER)]:
        first, mask = plan(blocks, base, ranges)
        faces = caps(cells, first, solid, models)
        buf.extend(struct.pack('<hhBBBBB', X, Z, W, D, base, lid, 64))
        buf.extend(mask.tobytes())
        buf.extend(faces)
        print('floor', base, 'inside', (mask >= 128).sum(), 'caps', (len(faces)-4)//96)
    tmp = target.with_suffix('.tmp')
    tmp.write_bytes(struct.pack('<4sII', b'EVR2', 2, len(buf)) + zlib.compress(buf, 9))
    tmp.replace(target)
    print('bytes', target.stat().st_size)


if __name__ == '__main__':
    cli = argparse.ArgumentParser()
    cli.add_argument('root', type=Path)
    cli.add_argument('--output', type=Path)
    args = cli.parse_args()
    build(args.root, args.output or args.root/'estate.evr')

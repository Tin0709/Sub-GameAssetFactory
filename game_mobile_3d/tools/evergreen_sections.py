"""Bake a compact alternate cutaway for surveyed EVG1 floors.

python tools/evergreen_sections.py PATH_TO_GODOTLAB
Run after evergreen_roofs.py and evergreen_estate.py. Does not modify
either input, the Minecraft world, the meshes or the collision archive.
"""
import argparse
from pathlib import Path
import struct
import zlib

import numpy as np
from scipy import ndimage as ndi

from evergreen_roofs import volume
from evergreen_estate import load_faces


def plans(path):
    source = path.read_bytes()
    magic, count, length = struct.unpack_from('<4sII', source)
    if magic not in (b'EVR1', b'EVR2'):
        raise ValueError('Invalid plan format')
    data = zlib.decompress(source[12:])
    if len(data) != length:
        raise ValueError('Incomplete plans')
    pos = 0
    for _ in range(count):
        rec = struct.unpack_from('<hhBBBBB', data, pos)
        w, d = rec[2:4]
        pos += 9
        mask = np.frombuffer(data, 'u1', w*d, pos).reshape(d, w)
        pos += w*d
        if magic == b'EVR2':
            pos += 4 + struct.unpack_from('<I', data, pos)[0]*24
        yield rec, mask
    if pos != len(data):
        raise ValueError('Trailing data')


# Avoid mistaking full-height cabinets or staircase cores for walls.
PLASTER = ['white_terracotta', 'smooth_quartz', 'smooth_sandstone', 'white_concrete', 'calcite']
TIMBER = ['dark_oak_wood', 'stripped_dark_oak_wood', 'bone_block']
HANGING = ['mirror', 'wall_shade', 'wall_shelf', 'cuckoo_clock', 'dark_range_hood',
           'light_range_hood', 'wall_clock', 'oak_blinds', 'coat_hanger',
           'electricbox', 'firehydrant_2', 'wall_lamp_2']


def section(rec, mask, blocks, manor, below=None):
    x, z, w, d, base, lid, top = rec
    inside = mask >= 128
    codes = mask & 63
    first = np.where(codes == 0, top, base + codes.astype(int)-1)
    floor = np.full((d,w), base)
    apron = np.zeros((d,w), dtype="u1")
    if manor and base == 27:
        # One step up into the north bedrooms.
        floor[305-z:318-z, 2036-x:2049-x] += 1
    row, col = np.indices(inside.shape)
    lower = blocks[floor,row,col]
    upper = blocks[floor+1,row,col]
    wall = inside & np.isin(lower, PLASTER) & (upper == lower)
    if manor:
        # Keep furniture, balustrades, stepped floors and the entire stairwell.
        frame = inside & np.isin(lower, TIMBER) & np.isin(upper, TIMBER)
        extended = np.isin(blocks[floor+2,row,col], TIMBER + ['quartz_pillar','dark_oak_planks'])
        wall |= frame & (extended | (ndi.convolve(frame.astype(int), ndi.generate_binary_structure(2,1).astype(int), mode='constant') >= 3))
        wall[333-z:340-z, 2044-x:2052-x] = False
    else:
        # A repeated column just below an overhang can be several blocks
        # outside the occupied floor outline. Exclude unrelated yard posts.
        porch = ~inside & (codes >= 3) & (lower == 'pale_oak_planks') & (upper == lower)
        first[porch] = base
        # A smaller upper floor leaves the garage and side-wing roofs
        # protruding into the camera. Only extend over this building's own
        # ground-floor canopy, never lower than the upper walking plane.
        if below is not None:
            own = ~inside & ((below & 63) != 0)
            roof = blocks[base:lid+1]
            tile = own & (roof == 'polished_granite_slab').any(axis=0)
            # Leave low eaves below the playing plane alone. Only flatten
            # the gable that would otherwise rise through the cut.
            tall = own & (roof[1:] == 'polished_granite_slab').any(axis=0)
            tile = ndi.binary_propagation(tall, mask=tile)
            trim = own & ndi.binary_dilation(tile, structure=np.ones((1,3))) & ~tile
            trim &= (roof == 'pale_oak_slab').any(axis=0)
            # The eave of the upper floor shares a column with a low
            # gable below it. Keep the lower slab continuous at the join.
            first[own & (roof[0] == 'polished_granite_slab') & (first == base)] = base+1
            apron[tile] = 1
            apron[trim] = 2
            first[tile | trim] = base
    wall &= first > floor+1
    first[wall] = floor[wall]+1
    # Keep the moving door leaves, remove only the lintel above the opening.
    door = inside & np.char.endswith(lower,'_door') & (upper == lower)
    first[door] = np.minimum(first[door], floor[door]+2)
    for y in range(lid-1,base,-1):
        fixture = inside & (y >= floor+1) & np.isin(blocks[y], HANGING)
        if manor:
            fixture |= inside & (y >= floor+2) & np.isin(blocks[y],
                         ['brown_wall_banner','tripwire_hook','iron_chain','spruce_wall_sign'])
        first[fixture] = np.minimum(first[fixture], y)
    revised = np.where(first < top, first-base+1, 0).astype('u1') | (mask & 192)
    assert np.array_equal(revised >= 128, inside)
    assert not (inside & ((revised & 63) < 2)).any()
    # EVR3 pairs each height with a semantic tag. 1/2 are wall/door,
    # 3/4 their raised-floor counterparts. Never infer a door from height.
    tags = np.where(wall, 1, np.where(door, 2, 0))
    tags += (tags > 0) * (floor-base) * 2
    return first, np.stack([revised, tags], axis=-1).astype('u1'), wall, apron


def close_faces(rec, cells, first, wall, solid, models, finish, apron, materials):
    # Reconstruct only faces the EVG1 neighbour test culled. A single top
    # per cell closes corners, T-junctions and ends with identical coverage.
    x0, z0, w, d = rec[:4]
    hidden = np.arange(len(cells))[:, None, None] >= first
    faces, codes = [], []
    capped = 0
    steps = [(1,0,0), (0,-1,0), (0,1,0), (0,0,-1), (0,0,1)]
    for side, shift in enumerate(steps, 1):
        dy, dz, dx = shift
        neighbour = np.roll(hidden & solid[cells], (-dy,-dz,-dx), axis=(0,1,2))
        for y, z, x in np.argwhere(neighbour & ~hidden & (cells != 0)):
            if not (0 <= x+dx < w and 0 <= z+dz < d and y+dy < len(cells)):
                continue
            cap = side == 1 and wall[z,x] and y+1 == first[z,x]
            key = finish if cap else cells[y,z,x]
            for cull, normal, color, quad in models[key]:
                if cull != side:
                    continue
                if cap:
                    color = 0xe0c7ac
                    capped += 1
                v = quad.copy()
                v[:, :3] += (x0+x, y, z0+z)
                v[:, 4] *= -1
                faces.append(v)
                codes.append(bytes([color >> 16 & 255, color >> 8 & 255, color & 255, normal])*4)
    # Project the annex finish onto the section plane. No playable floor
    # or collision is added. The slight offset keeps the covered lid stable.
    for z,x in np.argwhere(apron > 0):
        for cull, normal, color, quad in models[materials[apron[z,x]-1]]:
            if cull == 1:
                v = quad.copy()
                v[:, :3] += (x0+x, rec[4]-1+.012, z0+z)
                v[:, 4] *= -1
                faces.append(v)
                codes.append(bytes([216, 212, 206, normal])*4)
    if capped != int(wall.sum()):
        raise ValueError(f'Unclosed section {rec}: {capped} vs {wall.sum()}')
    verts = np.concatenate(faces).astype('<f4')
    return struct.pack('<I', len(verts)) + verts[:, :3].tobytes() + verts[:, 3:].tobytes() + b''.join(codes)


def build(root, output):
    states = (root/'states.txt').read_text(encoding='utf8').splitlines()
    names = [v.split()[0].split(':')[-1] for v in states]
    solid, models = load_faces(root, states)
    finish = names.index('white_concrete')
    materials = [next(i for i,name in enumerate(names) if name == tile
                      and any(face[0] == 1 for face in models[i]))
                 for tile in ('polished_granite_slab','pale_oak_slab')]
    records = bytearray()
    count = walls = 0
    for filename in ('roofs.evr', 'estate.evr'):
        floors = list(plans(root/filename))
        for rec, mask in floors:
            x,z,w,d,base,lid,top = rec
            cells = volume(root, x,z,w,d,0,top)
            blocks = np.array(names)[cells[:lid+2]]
            below = next((m for prev,m in floors if prev[:4] == rec[:4]
                          and prev[5] == base-1 and prev[6] == top), None)
            first, new, wall, apron = section(rec, mask, blocks, filename == 'estate.evr', below)
            faces = close_faces(rec, cells, first, wall, solid, models, finish, apron, materials)
            records.extend(struct.pack('<hhBBBBB', *rec))
            records.extend(new.tobytes())
            records.extend(faces)
            count += 1
            walls += int(wall.sum())
    if not count or len(records) > 4194304:
        raise ValueError('Unexpected plan size')
    tmp = output.with_suffix('.evr.tmp')
    tmp.write_bytes(struct.pack('<4sII',b'EVR3',count,len(records)) + zlib.compress(records,9))
    tmp.replace(output)
    print(count, 'floors,', walls, 'partition tops,', len(records), 'raw,', output.stat().st_size, 'bytes')


if __name__ == '__main__':
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument('root', type=Path)
    cli.add_argument('--output', type=Path)
    args = cli.parse_args()
    build(args.root, args.output or args.root/'sections.evr')

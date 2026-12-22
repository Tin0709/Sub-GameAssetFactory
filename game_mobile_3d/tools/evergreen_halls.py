"""Survey broad, single-storey halls in the private Evergreen archive.

Run python tools/evergreen_halls.py <GodotLab> after the EVG1 import.
Output is a separate EVR3 overlay. No edits to terrain or physics.
"""
import argparse
from pathlib import Path
import struct
import zlib

import numpy as np
from scipy import ndimage as ndi

from evergreen_estate import load_faces
from evergreen_roofs import volume
from evergreen_sections import close_faces


def lining(packed, record, pad, finish):
    """A display-only floor over bare foundation revealed behind the sets."""
    count, = struct.unpack_from('<I', packed)
    j, i = np.nonzero(pad)
    _, normal, _, quad = next(face for face in finish if face[0] == 1)
    v = np.tile(quad, (len(j),1,1))
    v[:,:,0] += (i + record[0])[:,None]
    v[:,:,1] += record[4] - 1 + .016
    v[:,:,2] += (j + record[1])[:,None]
    v[:,:,4] *= -1
    v = v.reshape(-1,5).astype('<f4')
    uv, colors = 4+count*12, 4+count*20
    return (struct.pack('<I', count + len(v)) + packed[4:uv] + v[:,:3].tobytes()
            + packed[uv:colors] + v[:,3:].tobytes() + packed[colors:]
            + bytes([172,176,184,normal])*len(v))


def market(root, names, solid, models):
    # Include the raised sign above the pavement, the stepped fascia and
    # rear service wing. Only the enclosed side of the doors grants entry.
    record = (1227, 612, 90, 86, 10, 16, 31)
    x, z, w, d, base, lid, top = record
    cells = volume(root, x, z, w, d, 0, top)
    rows, cols = np.indices((d,w))
    xx, zz = cols + x, rows + z
    wall_names = np.array(names)[cells[base]]
    door = np.char.endswith(wall_names, '_door')
    slab = np.isin(np.array(names)[cells[20]], ['stone', 'andesite'])
    if not (slab.sum() >= 5200 and door[691-z,1270-x] and door[691-z,1273-x]):
        raise ValueError('Survey no longer matches the roof and lobby doors')
    inside = (xx >= 1230) & (xx <= 1313) & (zz >= 615) & (zz <= 690)
    inside |= (zz == 691) & (xx >= 1269) & (xx <= 1274)
    inside |= (zz == 691) & ((xx < 1239) | (xx > 1304)) & (xx >= 1230) & (xx <= 1313)
    # Cut above connected contents. Leave furniture including its attached
    # small items. Suspended ceiling panels and high trim disappear together.
    first = np.full((d,w), base, dtype=int)
    ground = np.isin(wall_names, ['leaf_litter','bush','short_grass','short_dry_grass',
                                   'glow_lichen','white_line','blue_line','flower_pot'])
    first[ground & ~inside] = base + 1
    stack = solid[cells[base:base+5]]
    structural = stack[:2].all(0) & (stack.sum(0) >= 4)
    wall = inside & structural
    # Include short pieces in a longer run, excluding free-standing counters.
    neighbours = ndi.convolve(structural.astype(int),
                              np.array([[0,1,0],[1,0,1],[0,1,0]]), mode='constant')
    wall |= inside & stack[:3].all(0) & (neighbours >= 2)
    first[inside] = base + 1
    connected = inside & ~wall & (cells[base] != 0)
    for h in range(base+1, base+4):
        connected &= cells[h] != 0
        first[connected] = h+1
    # The brick returns and the ladder are not full cubes. Cut these
    # with the jambs instead of leaving narrow strips up to the ceiling.
    slim = np.char.endswith(wall_names, '_wall') | np.isin(wall_names, ['iron_bars','ladder'])
    first[inside & slim] = base+1
    first[inside & (first == base+4) & ~wall] = base+2
    # The ground below the outer shell used to be hidden by masonry.
    # Keep the original road, threshold, yard and interior tiles intact.
    foundation = np.isin(np.array(names)[cells[base-1]], ['grass_block','dirt'])
    pad = foundation & (inside | ((xx >= 1229) & (xx <= 1314) & (zz >= 614) & (zz <= 692)))
    pad &= ~solid[cells[base]] | (first == base)
    # Full leaves are tagged separately for view-dependent fading.
    door &= inside
    first[door] = base+2
    # Surrounding planting stays. Only attached foliage on upper facades
    # belongs to the roof mask. The block below the player is never cut.
    leaves = np.array([name.endswith('_leaves') or name == 'vine' for name in names])
    vines = leaves[cells[base+2:]].any(0) & ~inside
    mask = (first-base+1) | (inside.astype(int) << 7) | (vines.astype(int) << 6)
    tags = np.where(wall, 1, np.where(door, 2, 0))
    fields = np.stack([mask,tags], axis=-1).astype('u1')
    faces = close_faces(record, cells, first, wall, solid, models,
                        names.index('white_concrete'), np.zeros_like(mask), ())
    faces = lining(faces, record, pad, models[names.index('gray_concrete')])
    print('Market', int(inside.sum()), 'interior cells,', int(wall.sum()), 'walls,',
          int(door.sum()), 'doors,', struct.unpack_from('<I', faces)[0], 'vertices')
    return struct.pack('<hhBBBBB', *record) + fields.tobytes() + faces


def build(root):
    states = (root/'states.txt').read_text(encoding='utf8').splitlines()
    names = [v.split()[0].split(':')[-1] for v in states]
    solid, models = load_faces(root, states)
    records = [market(root, names, solid, models)]
    raw = b''.join(records)
    if len(raw) > 4194304:
        raise ValueError('Hall data exceeds EVR3 limit')
    output = root/'halls.evr'
    tmp = output.with_suffix('.evr.tmp')
    tmp.write_bytes(struct.pack('<4sII',b'EVR3',len(records),len(raw)) + zlib.compress(raw,9))
    tmp.replace(output)
    print(len(raw), 'raw,', output.stat().st_size, 'bytes')


if __name__ == '__main__':
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument('root', type=Path)
    build(cli.parse_args().root)

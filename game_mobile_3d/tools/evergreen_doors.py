"""Index matching Evergreen wooden door pairs without editing the map.

python tools/evergreen_doors.py PATH_TO_GODOTLAB
The EVG1 checksum binds face offsets to the original tile. Runtime also
requires both of the expected EVC1 box shapes before unlocking a leaf.
"""
import argparse
from collections import Counter, defaultdict
from pathlib import Path
import struct
import zlib
import hashlib

import numpy as np


def catalog(root):
    uv = {}
    for line in (root/'uv.txt').read_text(encoding='utf8').splitlines()[1:]:
        x, y, w, h, key = line.split()[:5]
        if key.endswith(('_door_bottom', '_door_top')):
            uv[key] = np.array([x, y, w, h], float)
    states = (root/'states.txt').read_text(encoding='utf8').splitlines()
    lookup = {s: i for i, s in enumerate(states)}
    valid = np.zeros(len(states), bool)
    models = {}
    for i, s in enumerate(states):
        name = s.split()[0]
        if not name.startswith('minecraft:') or not name.endswith('_door') or 'half=lower' not in s or 'open=false' not in s:
            continue
        if name in ('minecraft:iron_door',) or 'copper' in name or 'powered=true' in s:
            continue
        upper = lookup.get(s.replace('half=lower', 'half=upper'))
        key = name.replace(':', ':block/')
        if upper is None or key+'_bottom' not in uv or key+'_top' not in uv:
            continue
        props = dict(p.split('=') for p in s.split()[1:])
        axis = ['west','north','east','south'].index(props['facing'])
        valid[i] = True
        models[i] = upper, axis, props['hinge'] == 'right', (uv[key+'_bottom'], uv[key+'_top'])
    return valid, models


def collect(root, key, cells, candidates, models, stats):
    tile = (root/'tiles'/(key+'.evg')).read_bytes()
    n = struct.unpack_from('<I', tile, 4)[0]
    raw = zlib.decompress(tile[12:])
    pos = np.frombuffer(raw, '<f4', count=n*3).reshape(-1, 4, 3)
    tex = np.frombuffer(raw, '<f4', count=n*2, offset=n*12).reshape(-1, 4, 2)
    uv = tex.mean(1)*[4096, 2048]
    corners = pos.min(1), pos.max(1)
    # Assign faces by their texture, extent and centre. Adjacent wooden
    # leaves may share a plane but have opposite outward normals.
    normals = np.frombuffer(raw, 'u1', count=n*4, offset=n*20)[3::16] & 7
    groups = defaultdict(list)
    centres = pos.mean(1)
    axes = np.array([1,1,2,2,0,0])[normals.clip(0,5)]
    centres[np.arange(len(centres)), axes] += np.where(normals % 2, -.02, .02)
    for i in np.flatnonzero((centres[:,1] >= candidates[:,0].min()-16) &
                            (centres[:,1] <= candidates[:,0].max()-14)):
        groups[tuple(np.floor(centres[i]).astype(int))].append(i)
    tx, tz = (int(t) for t in key.split('_'))
    for iy, z, x in candidates.tolist():
        upper, axis, right, boxes = models[cells[iy, z, x]]
        y = iy-16
        if iy+1 >= len(cells) or cells[iy+1,z,x] != upper:
            stats['unpaired'] += 1
            continue
        a = np.array([x, y, z], float)
        b = a+[1,2,1]
        if axis < 2:
            a[2*(axis%2)] += 13/16
        else:
            b[2*(axis%2)] -= 13/16
        quads = []
        fronts = 0
        for h in (0, 1):
            lo, hi = boxes[h][:2], boxes[h][:2]+boxes[h][2:]
            for i in groups[x, y+h, z]:
                if np.all(uv[i] >= lo) and np.all(uv[i] <= hi) and np.all(corners[0][i] >= a) and np.all(corners[1][i] <= b):
                    quads.append(i)
                    fronts += int(normals[i] in ((4, 5) if axis%2 == 0 else (2, 3)))
        if fronts != 4 or not 4 <= len(quads) <= 12:
            stats['other_mesh'] += 1
            continue
        stats['matched'] += 1
        yield struct.pack('<hhhBBI', x+tx*32, y, z+tz*32, axis+4*right, len(quads),
                          int.from_bytes(tile[-4:], 'little')) + np.array(quads, '<u4').tobytes()


def build(root):
    stats = Counter()
    valid, models = catalog(root)
    buf = bytearray()
    for file in sorted((root/'cells').glob('*.z')):
        cells = np.frombuffer(zlib.decompress(file.read_bytes()), '<u2').reshape(-1,32,32)
        where = np.argwhere(valid[cells])
        if len(where):
            for record in collect(root, file.stem, cells, where, models, stats):
                buf.extend(record)
    target = root/'doors.evd'
    tmp = target.with_suffix('.evd.tmp')
    tmp.write_bytes(struct.pack('<4sI', b'EVD1', stats['matched']) + hashlib.sha256(buf).digest() + buf)
    tmp.replace(target)
    print(stats, target.stat().st_size)


if __name__ == '__main__':
    cli = argparse.ArgumentParser()
    cli.add_argument('root', type=Path)
    build(cli.parse_args().root)

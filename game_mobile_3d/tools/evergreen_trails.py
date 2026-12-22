"""Optional sparse coplanar dirt/grass joins for Evergreen's EVG1 archive.

python tools/evergreen_trails.py <GodotLab>    (numpy, Pillow)
Uses rendered surfaces, including hand edits. Does not touch Minecraft or EVG1.
"""
from pathlib import Path
import argparse
import struct
import zlib

import numpy as np
from PIL import Image


def atlas_ids(root):
    with Image.open(root / 'atlas.png') as image:
        w, h = image.size
    lines = (root / 'uv.txt').read_text(encoding='utf8').splitlines()
    assert int(lines[0]) == w
    lookup = np.zeros((h + 1, w + 1), 'u1')
    names = {'grass_block_top': 1, 'coarse_dirt': 2, 'rooted_dirt': 2, 'dirt': 3, 'gravel': 4}
    for line in lines[1:]:
        a, b, c, d, name = line.split()
        if name.startswith('minecraft:block/') and name[16:] in names:
            x, y, dx, dy = map(int, (a, b, c, d))
            lookup[y:y+dy+1, x:x+dx+1] = names[name[16:]]
    assert lookup.max() == 4
    return lookup, np.array([w,h], 'f4')


def tops(path, lookup, size):
    blob = path.read_bytes()
    magic, n, glass = struct.unpack_from('<4sII', blob)
    assert magic == b'EVG1' and n % 4 == 0
    raw = zlib.decompress(blob[12:])
    assert len(raw) == (n + glass) * 24
    pos = np.frombuffer(raw, '<f4', n*3).reshape(-1,4,3)
    uv = np.frombuffer(raw, '<f4', n*2, n*12).reshape(-1,4,2)
    colors = np.frombuffer(raw, 'u1', n*4, n*20).reshape(-1,4,4)
    if np.any(uv[:,:,0] < 0):
        raise ValueError(f'Negative atlas U in {path}')
    u,v = np.rint(uv[:,0] * size).astype(int).T
    kind = lookup[v,u]
    q = np.flatnonzero((kind != 0) & (colors[:,0,3] == 1))
    p = pos[q]
    ok = (np.abs(p[:,0] - p[:,2]) == [1,0,1]).all(1)
    ok &= (p == np.rint(p)).all((1,2)) & (colors[q,:,3] == 1).all(1)
    q = q[ok]
    if not ((uv[q,:,0] > 0) & (uv[q,:,0] < 1)).all():
        raise ValueError("Surface U outside open atlas interval")
    x,y,z = pos[q].min(1).astype('i4').T
    if q.size and (max(x.max(), z.max()) >= 32 or min(x.min(), z.min()) < 0):
        raise ValueError(path)
    return q, kind[q], x, y, z, blob[-4:]


def joins(kinds, heights):
    # Same eight bits as WorldMap. A step, slab or farmland cannot supply
    # a neighbour, even when it shares XZ with a lower natural surface.
    core = np.s_[1:-1,1:-1]
    mask = np.zeros_like(kinds[core])
    d = [(-1,-1),(0,-1),(1,-1),(-1,0),(1,0),(-1,1),(0,1),(1,1)]
    for i,(dx,dz) in enumerate(d):
        other = np.s_[1+dz:kinds.shape[0]-1+dz,1+dx:kinds.shape[1]-1+dx]
        same = (heights[core] == heights[other]) & (kinds[other] > 0) & (kinds[core] > 0)
        mask |= (same & ((kinds[core] == 1) != (kinds[other] == 1))).astype('u1') << i
    return mask


def shoulders(kinds, levels):
    # Reserve gravel for isolated stones embedded in a trail, leaving
    # continuous paving, steps and ordinary gravel banks intact.
    k = np.pad(kinds, 1)
    h = np.pad(levels, 1)
    count = np.zeros_like(kinds)
    stones = np.zeros_like(kinds)
    for dx, dz in [(0,1),(0,-1),(1,0),(-1,0)]:
        other = np.s_[1+dz:k.shape[0]-1+dz,1+dx:k.shape[1]-1+dx]
        count += (k[other] == 2) & (h[other] == levels)
        stones += k[other] == 4
    flecks = (kinds == 4) & (count >= 2) & (stones == 0)
    k[1:-1,1:-1][(kinds == 4) & ~flecks] = 0
    masks = joins(k,h)
    use = (masks > 0) | (kinds == 2) | flecks | ((kinds == 3) & (count >= 1))
    return masks, use


def bake(root):
    keys = [line.split()[0] for line in (root/'tiles.tsv').read_text().splitlines()]
    grid = np.array([list(map(int,k.split('_'))) for k in keys])
    origins = (grid - grid.min(0))*32
    shape = tuple((origins.max(0)+32)[::-1])
    levels = np.full(shape, -32768, 'i2')
    kinds = np.zeros(shape, 'u1')
    quads = np.zeros(shape, 'u4')
    lookup, size = atlas_ids(root)
    tags = []
    for i,(key,(x,z)) in enumerate(zip(keys,origins)):
        q,k,xx,y,zz,tag = tops(root/'tiles'/(key+'.evg'),lookup,size)
        tags.append(tag)
        loc = (zz+z,xx+x)
        np.maximum.at(levels,loc,y)
        top = levels[loc] == y
        loc = (zz[top]+z,xx[top]+x)
        kinds[loc] = k[top]
        quads[loc] = q[top]
        if i % 1500 == 0:
            print(i,key,flush=True)
    masks, use = shoulders(kinds, levels)
    packed = bytearray()
    tiles = 0
    for key,(x,z),tag in zip(keys,origins,tags):
        r = np.s_[z:z+32,x:x+32]
        valid = use[r]
        if not valid.any():
            continue
        records = (quads[r][valid] << 8) | masks[r][valid]
        packed.extend(struct.pack('<hh4sH',*map(int,key.split('_')),tag,len(records)))
        packed.extend(np.sort(records).astype('<u4').tobytes())
        tiles += 1
    data = zlib.compress(packed,6)
    path = root/'trails.evt'
    temp = path.with_suffix('.evt.tmp')
    temp.write_bytes(struct.pack('<4sIII',b'EVT1',tiles,len(packed),len(data))+data)
    temp.replace(path)
    print('tiles',tiles,'types',np.bincount(kinds[use]),'edges',np.count_nonzero(masks),
          'bytes',len(data)+16, 'raw',len(packed))


if __name__ == '__main__':
    cli = argparse.ArgumentParser()
    cli.add_argument('root',type=Path)
    bake(cli.parse_args().root)

"""Identify actual trees in an EVG1 export, without modifying Minecraft or its mesh.

python tools/evergreen_trees.py PATH_TO_GODOTLAB [--output trees.evf]
The compressed index is optional. The tile zlib trailer ties it to the source
geometry. Requires numpy + scipy. Run offline, not during game startup.
"""
import argparse
from collections import Counter
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import struct
import time
import zlib

import numpy as np
from scipy import ndimage as ndi


def palette(name):
    if name.endswith(('_log', '_wood')):
        return 1
    if name.endswith('_leaves'):
        return 2
    if name in {'grass_block', 'dirt', 'rooted_dirt', 'coarse_dirt', 'moss_block',
                'podzol', 'mud', 'gravel', 'sand', 'snow_block', 'stone'}:
        return 3
    if name in {'nether_brick_wall', 'mud_brick_wall', 'mossy_cobblestone_wall',
                'mossy_cobblestone_slab', 'spruce_stairs', 'spruce_slab',
                'spruce_fence', 'spruce_fence_gate', 'spruce_trapdoor', 'spruce_wall_sign',
                'dark_oak_fence', 'dark_oak_fence_gate', 'dark_oak_trapdoor',
                'dark_oak_button', 'vine', 'hanging_roots', 'mangrove_roots'}:
        return 6 if name == 'dark_oak_trapdoor' else 4
    if name.endswith(('_planks', '_window', '_bricks', 'glass_pane', '_concrete')):
        return 5
    return 0


def read_cells(root):
    names = [line.split()[0].split(':')[-1] for line in (root/'states.txt').read_text().splitlines()]
    table = np.array(list(map(palette, names)), np.uint8)
    paths = sorted((root/'cells').glob('*.z'))
    keys = [tuple(map(int, p.stem.split('_'))) for p in paths]
    x0, z0 = np.min(keys, axis=0)
    w, d = np.max(keys, axis=0) + 1 - (x0, z0)
    # The halo keeps neighbours at map edges empty.
    grid = np.zeros((240, d*32+4, w*32+4), np.uint8)
    tiles = {}
    roots = []
    for (x, z), p in zip(keys, paths):
        a = np.frombuffer(zlib.decompress(p.read_bytes()), '<u2').reshape(-1, 32, 32)
        b = table[a]
        i, j = (x-x0)*32+2, (z-z0)*32+2
        grid[2:len(a)+2, j:j+32, i:i+32] = b
        tiles[x, z] = (i, j, len(a))
        wood = b == 1
        feet = (b[:-4] == 3) & wood[1:-3] & wood[2:-2] & wood[3:-1] & wood[4:]
        for y, v, u in np.argwhere(feet):
            roots.append((int(y+3), int(j+v), int(i+u)))
    return grid, tiles, roots


def trunks(grid, candidates):
    trees = []
    for y, z, x in candidates:
        # Exclude rafters, posts and planters. Require actual foliage on the
        # shaft, not just somewhere above a patch of dirt (e.g. Tudor roof).
        patch = grid[y:y+60, z-2:z+3, x-2:x+3]
        stem = patch[:, 2, 2]
        height = int(np.argmax((stem != 1) & (stem != 4)))
        if height < 4 or (patch[:height, 1:4, 1:4] == 5).sum() > 3:
            continue
        leaves = patch[:height+5] == 2
        if leaves.sum() < 12 or leaves[2:, 1:4, 1:4].sum() < 4:
            continue
        if (grid[y-2, z-1:z+2, x-1:x+2] == 5).sum() >= 3:
            continue
        trees.append((height, y, z, x))
    # A 2x2 bole or buttresses should be one object. Seed longest first.
    trees.sort(reverse=True)
    return trees


def assign(grid, trees):
    labels = np.zeros(grid.shape, '<u2')
    seeds = []
    for h, y, z, x in trees:
        group = int(labels[y:y+4, z-1:z+2, x-1:x+2].max())
        if not group:
            seeds.append((h, y, z, x))
            group = len(seeds)
        labels[y:y+h, z, x] = group

    # Synchronous face-connected growth keeps a boundary between crowns,
    # including trees whose branches cross sector boundaries. Don't grow
    # through ground cover or from a low stump into a neighbouring fence.
    flat, blocks = labels.ravel(), grid.ravel()
    row = grid.shape[2]
    step = row * grid.shape[1]
    bottom = np.array([0] + [s[1] for s in seeds], np.int32)
    top = np.array([0] + [s[1]+s[0] for s in seeds], np.int32)
    if not trees:
        return labels, seeds
    points = np.concatenate([np.arange(y, y+h, dtype=np.int32)*step + z*row+x
                             for h, y, z, x in trees])
    for radius in range(1, 17):
        if not len(points):
            break
        ids = flat[points]
        new = []
        for delta in (step, -step, row, -row, 1, -1):
            p = points + delta
            free = (flat[p] == 0) & ((blocks[p] == 1) | (blocks[p] == 2) | (blocks[p] == 4))
            p, owner = p[free], ids[free]
            height = p // step
            above = height - bottom[owner]
            ok = ((above >= 2) & (height < top[owner]+10)) | ((radius <= 1) & (blocks[p] != 2) & (above >= 0))
            if radius > 2:
                ok &= (blocks[p] != 4) | (blocks[p-delta] != 4) | (above >= 5)
            if radius > 1:
                ok &= (blocks[p] != 1) | (blocks[p-delta] == 1)
            flat[p[ok]] = owner[ok]
            new.append(p[ok])
        points = np.concatenate(new)
    # Disconnected leaf tips (e.g. tall spruce) sometimes only touch a
    # branch diagonally. Restrict a second hop to high, detached spruce tips.
    for y in range(2, len(grid)-2, 8):
        strip = grid[y:y+8]
        yy, zz, xx = np.where((strip == 2) & (labels[y:y+8] == 0))
        p = (yy+y)*step + zz*row + xx
        # Read a snapshot so that order within a strip cannot create a
        # chain to a different tree. Bound propagation to two cells.
        for hop in (0, 1):
            targets = []
            for a in (0, -1, 1):
                for b in (0, -1, 1):
                    for c in (0, -1, 1):
                        if a == b == c == 0:
                            continue
                        q = p+a*step+b*row+c
                        owner = flat[q]
                        take = (owner > 0) & (blocks[q] == 2) & (p//step >= bottom[owner]+3+5*hop)
                        targets.append((p[take], owner[take]))
                        p = p[~take]
            for positions, values in targets:
                flat[positions] = values
    # Shallow spruce branches use trapdoors in air up to two blocks
    # from the trunk. Do not extend through a chain of architectural trim.
    for height, y, z, x in seeds:
        if height < 15:
            continue
        view = np.s_[y:y+height, z-2:z+3, x-2:x+3]
        local = labels[view]
        local[grid[view] == 6] = labels[y,z,x]
    return labels, seeds


def bake(root, output, sample):
    start = time.monotonic()
    grid, tiles, candidates = read_cells(root)
    trees = trunks(grid, candidates)
    print('roots', len(candidates), 'stems', len(trees), time.monotonic()-start, flush=True)
    labels, seeds = assign(grid, trees)
    print('objects', len(seeds), 'heights', Counter(h for h, *_ in seeds), time.monotonic()-start, flush=True)
    x0, z0 = np.min(list(tiles), axis=0)*32 - 2
    for x, z, y in ([(1582,28,10),(350,1196,15),(349,1202,15),(-310,674,91)] if sample else []):
        group = labels[y+18,z-z0,x-x0]
        sy = np.s_[y+16:y+68,z-z0-6:z-z0+7,x-x0-6:x-x0+7]
        print(x,z,'tree',group,'members',Counter(grid[sy][labels[sy]==group].tolist()),flush=True)
    textures = {}
    for line in (root/'uv.txt').read_text().splitlines()[1:]:
        u,v,w,h,name = line.split()
        if name.startswith('minecraft:block/'):
            textures[name.split('/')[-1]] = (int(u),int(v))
    def one(item):
        (x, z), (i, j, h) = item
        ids = labels[2:h+2, j:j+32, i:i+32]
        if not ids.any():
            return None
        return emit(root, x, z, ids, soil_caps(grid, ids, (i, j, h), textures))
    jobs = list(tiles.items())
    if sample:
        jobs = [(p,t) for p,t in jobs if any(abs(p[0]-i//32)<=2 and abs(p[1]-j//32)<=2
                for i,j in [(1577,20),(349,1196),(261,1129),(-310,674),(2032,322)])]
    with ThreadPoolExecutor(6) as pool, output.open('wb') as f:
        f.write(b'EVF2')
        cells = quads = valid = 0
        for i, result in enumerate(pool.map(one, jobs)):
            if result:
                record, count, faces = result
                cells += count
                quads += faces
                valid += 1
                f.write(record)
            if i % 1000 == 999:
                print(i+1, 'tiles',round(time.monotonic()-start,1), flush=True)
        print(valid, 'sectors', cells, 'cells', quads, 'faces', f.tell(), 'bytes', time.monotonic()-start)
def soil_caps(grid, labels, tile, textures):
    """Restore faces culled between a full ground block and full trunk.
    They stay inside the trunk when it is visible. Same EVG1 batch/material.
    """
    x, z, h = tile
    visible = (grid[2:h+2, z:z+32, x:x+32] == 1) & (labels > 0)
    y, j, i = np.where(visible)
    pos, uv, attrs = [], [], []
    for face, (dx, dy, dz) in enumerate(((0,-1,0),(0,1,0),(0,0,-1),(0,0,1),(-1,0,0),(1,0,0))):
        near = grid[y+2-dy, j+z-dz, i+x-dx] == 3
        if not near.any():
            continue
        normal = np.array([dx,dy,dz])
        a = np.array([0,0,1]) if dy else np.array([0,1,0])
        b = np.cross(normal, a)
        quad = (normal + 1 + np.array([-a-b,a-b,a+b,-a+b]))*.5
        base = np.column_stack([i[near],y[near]-16,j[near]]) - normal
        pos.append(base[:,None,:]+quad)
        grass = face == 1
        u,v = textures['grass_block_top' if grass else 'dirt']
        corners = np.array([(16,16),(16,0),(0,0),(0,16)])
        uv.append(np.tile((corners+(u,v))/(4096,2048), (len(base),1,1)))
        attrs.append(np.tile((132,174,82,face) if grass else (195,195,195,face),(len(base)*4,1)))
    if not pos:
        return b''
    return (np.concatenate(pos).astype('<f4').tobytes() + np.concatenate(uv).astype('<f4').tobytes() +
            np.concatenate(attrs).astype('u1').tobytes())



# Per-sector voxel ownership for camera probes, and matching per-vertex
# ownership for the EVG1 opaque batch. No extra nodes or draws per tree.
def emit(root, x, z, ids, caps):
    stream = (root/'tiles'/f'{x}_{z}.evg').read_bytes()
    magic, n, _ = struct.unpack_from('<4sII', stream)
    assert magic == b'EVG1' and n % 4 == 0
    raw = zlib.decompress(stream[12:])
    verts = np.frombuffer(raw, '<f4', n*3).reshape(-1,4,3)
    face = np.frombuffer(raw, np.uint8, n*4, n*20).reshape(-1,16)[:,3] & 7
    normal = np.array([(0,-1,0),(0,1,0),(0,0,-1),(0,0,1),(-1,0,0),(1,0,0)], np.float32)
    center = (verts[:,0] + verts[:,2]) * .5 - normal[face] * .004
    i, h, j = np.floor(center).astype(np.int32).T
    h += 16
    good = (i>=0) & (i<32) & (j>=0) & (j<32) & (h>=0) & (h<len(ids))
    owners = np.zeros(len(face), '<u4')
    owners[good] = ids[h[good],j[good],i[good]]
    owners[owners!=0] |= 0xff0000
    assert len(caps) <= 4096 * 24
    gpu = zlib.compress(owners.repeat(4).tobytes() + caps, 2)
    lo, hi = np.nonzero(ids.any(axis=(1,2)))[0][[0,-1]]
    cpu = zlib.compress(ids[lo:hi+1].tobytes(), 3)
    head = struct.pack('<hhIBBII', x,z,int.from_bytes(stream[-4:], 'little'),lo,hi-lo+1,len(cpu),len(gpu))
    return head + cpu + gpu, np.count_nonzero(ids), np.count_nonzero(owners)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('root', type=Path)
    parser.add_argument('--output', type=Path)
    parser.add_argument('--sample', action='store_true')
    args = parser.parse_args()
    if args.sample and not args.output:
        parser.error('use --output for a partial bake')
    bake(args.root, args.output or args.root/'trees.evf', args.sample)

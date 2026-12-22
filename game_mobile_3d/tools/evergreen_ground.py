"""Sparse exclusions for EVG1 terrain textures reused by props and sheltered floors.
Run python tools/evergreen_ground.py <GodotLab> (numpy, Pillow). No source edits.
"""
import argparse
from collections import Counter
from pathlib import Path
import struct
import zlib

import numpy as np
from PIL import Image

GROUND = set("""grass_block dirt coarse_dirt rooted_dirt gravel dirt_path stone andesite
tuff diorite granite sand red_sand snow snow_block clay mud moss_block moss_carpet podzol farmland""".split())
SPRITES = GROUND | {"farmland_moist", "grass_block_top", "grass_block_side",
                    "grass_block_side_overlay",
                    "dirt_path_top", "dirt_path_side", "podzol_top", "podzol_side"}
NORMAL = np.array([[0,-1,0],[0,1,0],[0,0,-1],[0,0,1],[-1,0,0],[1,0,0]], 'f4')


def roof(block):
    return block.endswith(('_planks', '_slab', '_stairs', '_bricks', '_tiles', '_concrete',
                           '_terracotta', '_wool', '_glass', '_carpet')) or block in {
        'bricks', 'glass', 'smooth_stone', 'smooth_quartz', 'quartz_block', 'iron_block',
        'polished_andesite', 'deepslate_tiles', 'copper_block', 'terracotta'}


def bake(root):
    names = [s.split()[0] for s in (root/'states.txt').read_text().splitlines()]
    terrain = np.array([name.removeprefix('minecraft:') in GROUND for name in names])
    cover = np.array([roof(name.split(':')[-1]) for name in names])
    with Image.open(root/'atlas.png') as image:
        w,h = image.size
    uv = np.zeros((h+1,w+1),bool)
    for row in (root/'uv.txt').read_text().splitlines()[1:]:
        a,b,c,d,name = row.split()
        if name.removeprefix('minecraft:block/') in SPRITES:
            x,y,dx,dy = map(int, (a,b,c,d))
            uv[y:y+dy+1,x:x+dx+1] = True
    packed = bytearray()
    tiles = total = kept = largest = 0
    exceptions = Counter()
    for line in (root/'tiles.tsv').read_text().splitlines():
        key = line.split()[0]
        blob = (root/'tiles'/(key+'.evg')).read_bytes()
        magic,n,glass = struct.unpack_from('<4sII',blob)
        raw = zlib.decompress(blob[12:])
        assert magic == b'EVG1' and n%4 == 0 and len(raw)==24*(n+glass)
        coords = np.frombuffer(raw,'<f4',n*2,n*12).reshape(-1,4,2)
        u,v = np.rint(coords[:,0]*[w,h]).astype(int).T
        q = np.flatnonzero(uv[v,u])
        if not len(q):
            continue
        total += len(q)
        pos = np.frombuffer(raw,'<f4',n*3).reshape(-1,4,3)[q]
        face = np.frombuffer(raw,'u1',n*4,n*20).reshape(-1,4,4)[q,0,3]&7
        assert face.max()<6
        x,y,z = np.floor((pos[:,0]+pos[:,2])*.5 - NORMAL[face]*.025).astype(int).T
        y += 16
        cells = np.frombuffer(zlib.decompress((root/'cells'/(key+'.z')).read_bytes()),'<u2').reshape(-1,32,32)
        ok = (x>=0)&(z>=0)&(x<32)&(z<32)&(y>=0)&(y<len(cells))
        owner = cells[y.clip(0,len(cells)-1),z.clip(0,31),x.clip(0,31)]
        # Roofs and built floors, not leaves or the canopy above a trail.
        roofs = cover[cells]
        high = np.where(roofs.any(0),len(cells)-1-roofs[::-1].argmax(0),-1)
        sheltered = high[z.clip(0,31),x.clip(0,31)] >= y+2
        mask = ~ok | ~terrain[owner] | sheltered
        ids = q[mask]
        if not len(ids):
            continue
        exceptions.update(owner[mask].tolist())
        largest = max(largest,len(ids))
        kept += len(ids)
        packed.extend(struct.pack('<hh4sH',*map(int,key.split('_')),blob[-4:],len(ids)))
        packed.extend(ids.astype('<u4').tobytes())
        tiles += 1
    data = zlib.compress(packed,6)
    print(tiles,total,kept,largest,len(data),[(names[i],n) for i,n in exceptions.most_common(14)])
    path = root/'ground.exg'
    temp = path.with_suffix('.exg.tmp')
    temp.write_bytes(struct.pack('<4sIII',b'EXG1',tiles,len(packed),len(data))+data)
    temp.replace(path)


if __name__ == '__main__':
    cli = argparse.ArgumentParser()
    cli.add_argument('root',type=Path)
    bake(cli.parse_args().root)

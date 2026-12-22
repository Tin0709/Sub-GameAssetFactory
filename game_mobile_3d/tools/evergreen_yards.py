"""Bake the Oakwood exterior survey from the EVG1 archive after evergreen_roofs.py.

python tools/evergreen_yards.py <GodotLab>
Each column carries two heights and flags for the closed lid, border and entrance.
"""
import argparse
from collections import Counter
from pathlib import Path
import struct
import zlib

import numpy as np
from scipy import ndimage as ndi

from evergreen_roofs import volume
from evergreen_sections import plans


def bake(root):
    names = np.array([s.split()[0].split(':')[-1]
                      for s in (root/'states.txt').read_text(encoding='utf8').splitlines()])
    tiles = {s[4].split('/')[-1]: tuple(map(int, s[:4]))
             for line in (root/'uv.txt').read_text(encoding='utf8').splitlines()
             if len(s := line.split()) == 5 and s[4].startswith('minecraft:block/')}
    entries = []
    total = caps = 0
    seen = set()
    slabs = np.char.endswith(names, '_slab') & ~np.isin(names, ['acacia_wood_slab', 'oak_slab'])
    material = (names != 'air') & ~np.char.endswith(names, '_leaves')
    for rec, mask in plans(root/'roofs.evr'):
        x,z,w,d,base,lid,top = rec
        if (x,z) in seen:
            continue  # street-level silhouette includes upper storeys
        seen.add((x,z))
        if not (1 <= base < top < 64):
            raise ValueError(rec)
        cells = volume(root,x,z,w,d,0,top)
        roof = slabs[cells]
        roof[:lid-2] = False
        # A detached garden shed can lie inside the bounding rectangle.
        # Use only columns assigned to this specific indoor survey.
        roof[:, mask == 0] = False
        tile = Counter(names[cells[roof]]).most_common()
        finish = next(k for k,n in tile if k != 'pale_oak_slab').removesuffix('_slab')
        uv = tiles[finish if finish in tiles else finish+'s']

        inside = mask >= 128
        # Include the wall course around each irregular floor, but preserve
        # garden cutouts, patios and space below cantilevered eaves.
        foundation = ndi.binary_dilation(inside, np.ones((3,3), bool))
        foundation &= (mask == 1) | ndi.binary_dilation(inside)
        border = foundation & ~ndi.binary_erosion(foundation)
        level = (mask & 63).astype(int)
        start = np.where(level != 0, base+level-1, top)
        start = np.minimum(start, np.where(roof.any(0), roof.argmax(0), top))
        # Full-height porch supports carry the lower eave even when they
        # stand clear of every wall (notably the two-storey garage).
        post = roof.any(0) & (cells[base:base+3] == cells[base]).all(0)
        post &= np.char.endswith(names[cells[base]], '_planks')
        post |= roof.any(0) & (names[cells[base]] == 'pale_oak_fence') & (cells[base] == cells[base+1])
        start[foundation | post] = base
        # Do not mistake the empty safety margin of an indoor cut for
        # the edge of a pitched roof, or classify tree crowns as masonry.
        blocks = material[cells] & (np.arange(top)[:, None, None] >= start)
        high = np.where(blocks.any(0), top-blocks[::-1].argmax(0), 0)
        low = np.where(high, start, 0)
        if not (high[foundation] > base).all():
            raise ValueError(f'Incomplete house footprint at {rec}')
        door = foundation & (mask < 128) & np.char.endswith(names[cells[base]], '_door')
        cols = np.stack([low + 128*border + 64*door, high + 128*foundation], -1).astype('u1')
        total += int((high > 0).sum())
        caps += int(foundation.sum())
        entries.append(struct.pack('<hhBBBBB4H', *rec, *uv) + mask.tobytes() + cols.tobytes())
    raw = b''.join(entries)
    if not entries or len(raw) > 1048576:
        raise ValueError('Invalid survey size')
    result = struct.pack('<4sII', b'EVY1', len(entries), len(raw)) + zlib.compress(raw, 9)
    dest = root/'yards.evy'
    temp = dest.with_suffix('.evy.tmp')
    temp.write_bytes(result)
    temp.replace(dest)
    print(len(entries), 'houses,', total, 'columns,', caps, 'covered,', len(result), 'bytes')


if __name__ == '__main__':
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument('root', type=Path)
    bake(cli.parse_args().root)

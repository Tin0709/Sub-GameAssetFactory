"""Bake optional, sparse Forest undergrowth beside existing Evergreen plants.

Run with the directory containing tiles.tsv, tiles/, cells/ and states.txt.
Never writes the source world or meshes. Requires numpy and scipy.
"""
import argparse
from pathlib import Path
import struct
import zlib

import numpy as np
from scipy.ndimage import uniform_filter, maximum_filter


def bake(root):
    states = (root / "states.txt").read_text(encoding="utf8").splitlines()
    blocks = np.array([s.split()[0] for s in states])
    air = np.isin(blocks, ["minecraft:air", "minecraft:cave_air"])
    grass = np.array([s == "minecraft:grass_block snowy=false" for s in states])
    wild = np.isin(blocks, ["minecraft:" + name for name in (
        "short_grass", "tall_grass", "fern", "large_fern", "azure_bluet",
        "oxeye_daisy", "dandelion", "poppy", "cornflower", "allium")])
    # Existing path surfaces, cultivated soil and built edges get a bare rim.
    avoid = np.array([name.endswith(("_concrete", "_planks", "_bricks", "_tiles",
                                     "_stairs", "_fence", "_wall", "_slab", "_door",
                                     "_carpet", "_path", "_terracotta")) or
                      name.split(":")[-1] in ("coarse_dirt", "rooted_dirt", "farmland",
                                               "gravel", "stone", "smooth_stone", "asphalt")
                      for name in blocks])
    overhead = avoid | np.array([name.endswith(("glass", "_wool", "_roof", "_shingles")) for name in blocks])
    air_id = states.index("minecraft:air")
    keys = [line.split()[0] for line in (root/"tiles.tsv").read_text().splitlines()]
    locations = np.array([list(map(int, k.split("_"))) for k in keys])
    origins = (locations - locations.min(0)) * 32
    shape = tuple((origins.max(0) + 32)[::-1])
    height = np.zeros(shape, np.uint8)
    clear = np.zeros(shape, bool)
    planted = np.zeros(shape, np.float32)
    exclude = np.zeros(shape, bool)
    dry = np.zeros(shape, bool)
    for key, (x, z) in zip(keys, origins):
        raw = zlib.decompress((root/"cells"/(key+".z")).read_bytes())
        data = np.frombuffer(raw, "<u2").reshape(-1, 32, 32)
        # Only the top grass surface of a column. No indoor floor fill or
        # scattered seedlings below overhangs with insufficient headroom.
        top = np.full((32, 32), -1, np.int32)
        gy, gz, gx = np.nonzero(grass[data])
        if not gy.size:
            continue
        np.maximum.at(top, (gz, gx), gy)
        u, v = np.nonzero(top >= 0)
        y = top[u,v]
        if y.max()+1 > 255:
            raise ValueError("Ground height exceeds EVP1 range")
        if y.max()+2 >= len(data):
            data = np.pad(data, ((0, 2), (0, 0), (0, 0)), constant_values=air_id)
        target = (u+z, v+x)
        height[target] = y+1
        above = data[y+1, u, v]
        clear[target] = air[above] & air[data[y+2, u, v]]
        # Do not grow extra blades under built roofs, decks and awnings.
        # Branches and leaves still allow a natural forest floor.
        for offset in range(3, 10):
            in_bounds = y + offset < len(data)
            if not np.any(in_bounds):
                break
            cells = data[np.minimum(y + offset, len(data) - 1), u, v]
            clear[target] &= ~(in_bounds & overhead[cells])
        planted[target] = wild[above]
        exclude[target] = avoid[above]
        dry[target] = True

    # Neighbourhoods are calculated across all sector edges in one continuous
    # field. Keep dense field interiors and feather the transition to lawns.
    local = uniform_filter(planted, size=7, mode="constant")
    broad = uniform_filter(planted, size=15, mode="constant")
    density = np.minimum(1., local * 5.5 + broad * 2.2)
    eligible = clear & (local > .025) & (broad > .025)
    eligible &= ~maximum_filter(exclude, size=3)
    # Shorter on the outer grass row next to dirt, roads and non-grass edges.
    density *= np.where(maximum_filter(~dry, size=3), .40, 1.)
    eligible &= density > .12
    packed = bytearray()
    count = tiles = 0
    for key, (x, z) in zip(keys, origins):
        yx = np.s_[z:z+32, x:x+32]
        rows = np.flatnonzero(eligible[yx])
        if not len(rows):
            continue
        levels = height[yx].ravel()[rows]
        vigor = np.rint(density[yx].ravel()[rows]*63).astype(np.uint32)
        # One little-endian 24-bit record per root. 10 XZ + 8 Y + 6 growth.
        codes = rows.astype(np.uint32) | (levels.astype(np.uint32)<<10) | (vigor<<18)
        with (root/"tiles"/(key+".evg")).open("rb") as handle:
            handle.seek(-4, 2)
            tag = handle.read(4)
        packed.extend(struct.pack("<hh4sH", *map(int,key.split("_")), tag, len(rows)))
        packed.extend(codes.astype("<u4").view("u1").reshape(-1,4)[:,:3].tobytes())
        count += len(rows)
        tiles += 1
    body = zlib.compress(packed, 4)
    dest = root/"undergrowth.evp"
    temp = dest.with_suffix(".evp.tmp")
    temp.write_bytes(struct.pack("<4sIII",b"EVP1", tiles, len(packed), len(body))+body)
    temp.replace(dest)
    print(f"{tiles} tiles, {count} candidates, {len(body)+16} bytes")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("root",type=Path)
    bake(parser.parse_args().root)
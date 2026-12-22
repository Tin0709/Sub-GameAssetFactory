"""Bake cosmetic EVL2 light for a private Evergreen EVG1 archive.

python evergreen_lamps.py PATH_TO_GODOTLAB [--tile X_Z ...]
Needs numpy and scipy. Leaves the world, original tiles and collisions intact.
"""
import argparse
from functools import lru_cache
from pathlib import Path
import struct
import zlib

import numpy as np
from scipy.ndimage import map_coordinates


def source(state):
    block = state.split()[0].split(":")[-1]
    if any(flag in state for flag in ("lit=false", "part=bottom", "part=middle")):
        return 0
    if "torchflower" in block:
        return 0
    if any(tag in block for tag in ("fluorescent", "sea_lantern", "pearlescent_froglight",
                                    "verdant_froglight", "end_rod", "soul_lantern", "soul_torch", "soul_wall_torch", "ceiling_lamp")):
        return 3
    if any(tag in block for tag in ("candle", "torch", "campfire")):
        return 1
    if any(tag in block for tag in ("lantern", "lamp", "froglight", "streetlight",
                                    "glowstone", "shroomlight")):
        return 2
    return 0


def transparent(state):
    name = state.split()[0].split(":")[-1]
    if name in ("air", "void_air", "cave_air"):
        return True
    if name.endswith("_door"):
        return "open=true" in state
    if not state.startswith("minecraft:"):
        return not any(k in name for k in ("wall", "brick", "cabinet", "bookshelf", "roof"))
    return any(tag in name for tag in (
        "glass", "torch", "rod", "button", "carpet", "iron_bars", "candle",
        "chain", "ladder", "leaves", "flower", "potted", "tall_grass", "short_grass",
        "_bed", "lantern", "rail", "fence", "plant", "vine", "sign", "banner", "water"))


def kernel(radius):
    # Inverse-square falloff with a soft finite support. Voxel visibility
    # rays precomputed once. The centre is the fixture rather than the camera.
    r = int(radius)
    points = np.indices((2*r+1,)*3, dtype=np.int32).reshape(3, -1) - r
    dist2 = (points**2).sum(axis=0)
    points = points[:, dist2 < radius**2]
    dist2 = (points**2).sum(axis=0)
    intensity = (1 - dist2 / radius**2)**2 / (1 + dist2 * .125)
    steps = np.arange(1, 2*r) / (2*r)
    rays = np.rint(points[:, None, :] * steps[None, :, None]).astype(np.int32)
    return points, intensity, rays


PAD = 8
SPAN = 32 + 2*PAD
KERNELS = {1: kernel(4), 2: kernel(7), 3: kernel(8)}
STRENGTH = [0., .42, 1.1, 1.55]


class Bake:
    def __init__(self, root):
        self.root = root
        states = (root / "states.txt").read_text(encoding="utf8").splitlines()
        self.sources = np.array(list(map(source, states)), dtype=np.uint8)
        self.passable = np.array(list(map(transparent, states))) | (self.sources > 0)

    @lru_cache(24)
    def tile(self, i, j):
        path = self.root / "cells" / f"{i}_{j}.z"
        if not path.exists():
            return np.zeros((1, 32, 32), np.uint16)
        return np.frombuffer(zlib.decompress(path.read_bytes()), "<u2").reshape(-1, 32, 32)

    @lru_cache(None)
    def lights(self, i, j):
        ids = self.sources[self.tile(i, j)]
        y, z, x = np.nonzero(ids)
        return np.stack((x + i*32, y - 16, z + j*32, ids[y, z, x]), axis=1)

    def field(self, i, j):
        nearby = [(x, z) for z in range(j-1, j+2) for x in range(i-1, i+2)]
        lights = np.concatenate([self.lights(x, z) for x, z in nearby])
        dx = lights[:, 0] - i*32 + PAD
        dz = lights[:, 2] - j*32 + PAD
        lights = lights[(dx >= 0) & (dz >= 0) & (dx < SPAN) & (dz < SPAN)]
        if not len(lights):
            return
        base = int(lights[:, 1].min()) - PAD
        ny = int(lights[:, 1].max()) - base + PAD + 1
        clear = np.ones((ny, SPAN, SPAN), bool)
        roof = np.zeros((SPAN, SPAN), bool)
        for x, z in nearby:
            cells = self.tile(x, z)
            x0, z0 = (x-i)*32 + PAD, (z-j)*32 + PAD
            x1, x2 = max(0, x0), min(SPAN, x0+32)
            z1, z2 = max(0, z0), min(SPAN, z0+32)
            columns = cells[:, z1-z0:z2-z0, x1-x0:x2-x0]
            y0 = base + 16
            a, b = max(0, -y0), min(ny, len(cells)-y0)
            if b > a:
                clear[a:b, z1:z2, x1:x2] = self.passable[columns[a+y0:b+y0]]
            roof[z1:z2, x1:x2] = (~self.passable[columns[ny+y0:]]).any(axis=0)
        light = np.zeros((4, ny, SPAN, SPAN), np.float32)
        anchors = []
        # Padding outside the tile is used only for visibility and shared edges.
        for x, y, z, typ in lights:
            cx, cy, cz = x-i*32+PAD, y-base, z-j*32+PAD
            enclosed = roof[cz, cx] or not clear[cy+1:, cz, cx].all()
            channel = (0 if enclosed else 2) + int(typ == 3)
            if PAD <= cx < SPAN-PAD and PAD <= cz < SPAN-PAD:
                anchors.append((int(x-i*32), int(y+16), int(z-j*32), int(typ) + 4*int(enclosed)))
            pts, power, rays = KERNELS[typ]
            iy, iz, ix = pts[0]+cy, pts[1]+cz, pts[2]+cx
            ok = (iz >= PAD-1) & (iz <= SPAN-PAD) & (ix >= PAD-1) & (ix <= SPAN-PAD)
            through = clear[rays[0][:, ok]+cy, rays[1][:, ok]+cz, rays[2][:, ok]+cx].all(axis=0)
            light[channel, iy[ok], iz[ok], ix[ok]] += power[ok]*through*STRENGTH[typ]
        return light, base, anchors

    def bake(self, key):
        i, j = map(int, key.split("_"))
        field = self.field(i, j)
        if field is None:
            return
        data, base, anchors = field
        raw = (self.root / "tiles" / (key+".evg")).read_bytes()
        magic, n, glass = struct.unpack_from("<4sII", raw)
        assert magic == b"EVG1" and n % 4 == 0
        buf = zlib.decompress(raw[12:])
        v = np.frombuffer(buf, "<f4", n*3).reshape(-1, 3)
        face = np.frombuffer(buf, np.uint8, n*4, n*20).reshape(-1, 4)[:, 3] & 7
        # Probe just in front of each face. Average tangential neighbours
        # at shared corners, so adjacent blocks and sectors meet smoothly.
        normals = np.array([(0,-1,0), (0,1,0), (0,0,-1), (0,0,1),
                            (-1,0,0), (1,0,0), (0,0,0), (0,0,0)], np.float32)
        coords = v + normals[face] * .49
        coords += [PAD-.5, -base-.5, PAD-.5]
        coords = coords.T[[1, 2, 0]]
        out = np.zeros((n, 4), np.uint8)
        for channel, layer in enumerate(data):
            if not layer.any():
                continue
            power = map_coordinates(layer, coords, order=1, prefilter=False)
            out[:, channel] = np.rint(255 * (1 - np.exp(-power))).astype(np.uint8)
        if not out.any():
            return
        header = struct.pack("<4sI", b"EVL2", n) + raw[-4:] + struct.pack("<I", len(anchors))
        return header + np.array(anchors, dtype=np.uint8).tobytes() + zlib.compress(out.tobytes(), 4)


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("root", type=Path)
    parser.add_argument("--tile", nargs="+")
    args = parser.parse_args()
    lamp = Bake(args.root)
    dest = args.root / "light"
    dest.mkdir(exist_ok=True)
    keys = args.tile or [line.split()[0] for line in (args.root / "tiles.tsv").read_text().splitlines()]
    total = count = 0
    for key in keys:
        payload = lamp.bake(key)
        path = dest / (key + ".evl")
        if payload is not None or path.is_file():
            # A previously illuminated tile can become unlit on rebake.
            tmp = path.with_suffix(".evl.tmp")
            tmp.write_bytes(payload or b"")
            tmp.replace(path)
            if payload:
                total += len(payload)
                count += 1
    print(f"EVL2 {count} / {len(keys)} tiles, {total} bytes")
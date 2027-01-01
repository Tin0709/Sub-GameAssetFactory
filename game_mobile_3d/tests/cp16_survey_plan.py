"""Select a walkable candidate per CP14 cell and independent building approaches.

Read the exact authored land.bin without re-baking it. Scores are just for
camera placement. No model of artistic approval is encoded in this pass.
"""
from pathlib import Path
import json
import struct
import sys
import zlib

import numpy as np
from scipy import ndimage as nd

WORLD = Path(__file__).resolve().parents[1] / "scenes/dev/world/cp14"
NAMES = "green forest meadow bank wet gravel crops corn grain trail track apron road lawn industrial cliff orchard fallow pasture furrow".split()


def read_planes(folder, shape):
    def plane(f, dtype, channels=1):
        size, count = struct.unpack("<II", f.read(8))
        data = zlib.decompress(f.read(count))
        assert size == len(data)
        return np.frombuffer(data, dtype).reshape(*shape, channels).squeeze()

    with (folder / "land.bin").open("rb") as f:
        kinds = plane(f, "u1", 3)[:, :, 0]
        height = plane(f, "<f4")
        for _ in range(3 * (shape[0] // 50) * (shape[1] // 50)):
            size, count = struct.unpack("<II", f.read(8))
            f.seek(count, 1)
        water = plane(f, "<f4")
        deck = plane(f, "<f4")
        crops = plane(f, "u1")
    return kinds, height, water, deck, crops


def survey(folder=WORLD):
    plan = json.loads((folder / "layout.json").read_text(encoding="utf8"))
    width, height = plan["extent_m"]
    assert width % 50 == height % 50 == 0
    kind, y, wet, deck, crops = read_planes(folder, (height, width))
    assert np.array_equal(np.bincount(kind.ravel()), json.loads((folder / "land.json").read_text())["coverage"])
    assert np.isfinite(y).all()
    span = np.isfinite(deck)
    floor = np.where(span, deck, y)
    rise = nd.maximum_filter(floor, 3) - nd.minimum_filter(floor, 3)
    blocked = ((kind == 4) & ~span) | (rise > 1.05) | (kind == 15)
    anchors = np.zeros_like(kind, dtype="f")
    buildings = []
    for b in plan["buildings"]:
        u, v = b["x"], b["z"]
        w, d = b["w"], b["d"]
        if b["yaw"] % 180:
            w, d = d, w
        blocked[max(0, int(v-d/2-1)):int(v+d/2+1), max(0, int(u-w/2-1)):int(u+w/2+1)] = True
        px, pz = b["px"], b["pz"]
        anchors[int(pz), int(px)] = 1.
        buildings.append(dict(key=b["id"], x=px-width/2, z=pz-height/2, zone=b["zone"], label=b["name"]))
    # Use multiple scales of context. A uniform field centre is also a
    # valid candidate. Avoid selecting a trail every time one is present.
    focus = nd.gaussian_filter(anchors, 3) * 61.
    footprint = nd.uniform_filter((kind != np.roll(kind, 1, 0)).astype("f") +
                                  (kind != np.roll(kind, 1, 1)).astype("f"), 15)
    relief = nd.maximum_filter(y, 15) - nd.minimum_filter(y, 15)
    access = np.isin(kind, [9, 10, 11, 12])
    edge = nd.uniform_filter((kind == 4).astype("f"), 15)
    score = (np.minimum(1., footprint*2.1) + np.minimum(1., relief*.2) + .85*focus +
             .85*access + .36*span + .62*np.minimum(edge*5., 1.) - np.minimum(1., rise)*.34)
    dry = nd.distance_transform_edt(blocked, return_distances=False, return_indices=True)
    cells = []
    for r in range(height//50):
        for c in range(width//50):
            index = r * (width//50) + c
            tag = chr(65+r) + ("%02d" % (1+c))
            z0, x0 = r*50, c*50
            sl = np.s_[z0:z0+50, x0:x0+50]
            valid = ~blocked[sl]
            dist = nd.distance_transform_edt(valid)
            rng = np.random.default_rng(161996 + index)
            row, col = np.mgrid[0:50, 0:50]
            zc, xc = rng.integers(16, 35, 2)
            preference = .36 if index % 5 else .08
            target = (preference * score[sl] + .12*np.minimum(dist, 4.) -
                      .048*np.hypot(row-zc, col-xc) + rng.random((50, 50))*.1)
            target[~valid] = -1000
            iz, ix = np.unravel_index(target.argmax(), target.shape)
            if not valid.any():
                iz, ix = dry[:, z0+25, x0+25] - (z0, x0)
            counts = np.bincount(kind[sl].ravel(), minlength=len(NAMES))
            freq = counts / 2500.
            entropy = float(-sum(f*np.log2(f) for f in freq if f))
            types = {NAMES[j]: int(counts[j]) for j in counts.argsort()[::-1] if counts[j]}
            houses = [b["id"] for b in plan["buildings"] if x0 <= b["x"] < x0+50 and z0 <= b["z"] < z0+50]
            minute = [720, 930, 720, 480, 720, 1050, 720][(c*3+r*11) % 7]
            cells.append(dict(id=index, key=tag, x=float(x0+ix+.5-width/2), z=float(z0+iz+.5-height/2),
                              t=minute, areas=types, top=next(iter(types)), walk_candidates=int(valid.sum()),
                              relief=round(float(np.ptp(y[sl])), 2), entropy=round(entropy, 2),
                              bridge=int(span[sl].sum()), crops=int((crops[sl] > 0).sum()), buildings=houses))
    assert sum(sum(cell["areas"].values()) for cell in cells) == width*height
    assert sum(len(cell["buildings"]) for cell in cells) == len(buildings)
    return {"cells": cells, "approaches": buildings}


if __name__ == "__main__":
    result = survey()
    print(len(result["cells"]), len(result["approaches"]), "without ground",
          [r["key"] for r in result["cells"] if not r["walk_candidates"]])
    Path(sys.argv[1]).write_text(json.dumps(result, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")

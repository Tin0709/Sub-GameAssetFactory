"""Audit the published quarry panels and the three dry haul-road tracks."""
import json
from pathlib import Path
import struct
import zlib

import numpy as np
from scipy import ndimage

from cell_cache import latest

ROOT = Path(__file__).resolve().parent
LEVEL = -1.5
ANCHOR = (752, -280)


def record(stream, dtype=None):
    raw, packed = struct.unpack("<II", stream.read(8))
    if dtype is None:
        stream.seek(packed, 1)
        return
    data = zlib.decompress(stream.read(packed))
    assert len(data) == raw, "Incomplete survey record"
    return np.frombuffer(data, dtype=dtype)


def pool(stream, atlas, bed, x0, z0):
    # Use the rendered quads, not just the atlas depth (which saturates).
    wet = atlas[:, :, 0] == 4
    labels, _ = ndimage.label(wet)
    label = labels[ANCHOR[1]-z0, ANCHOR[0]-x0]
    assert label, "Missing water at quarry centre"
    water = labels == label
    j, i = np.where(water)
    bounds = (i.min()+x0, i.max()+x0, j.min()+z0, j.max()+z0)
    print("QUARRY %.3f ha, occupied x %d..%d z %d..%d" % (len(i)/10000, *bounds))
    assert 620 <= bounds[0] <= bounds[1] <= 875 and -415 <= bounds[2] <= bounds[3] <= -140
    assert not atlas[j, i, 1].any(), "Standing water connected to stream"
    margin = ndimage.binary_dilation(water) & ~wet
    assert bed[margin].min() >= LEVEL, "Open edge under water"
    depth = LEVEL - bed[j, i]
    assert depth.min() > 0, "Land piercing the surface"
    seen = np.zeros_like(water, dtype=np.int32)
    for row in range(0, bed.shape[0], 50):
        for col in range(0, bed.shape[1], 50):
            mask = water[row:row+50, col:col+50]
            record(stream)  # overview
            panels = record(stream, "<f4" if mask.any() else None)
            record(stream)  # collider
            if panels is None:
                continue
            faces = panels.reshape(-1, 4, 3)[:-200]  # omit the four tile skirts
            top = faces[(faces[:, 2, 0] > faces[:, 0, 0]) & (faces[:, 2, 2] > faces[:, 0, 2])]
            u, v = top[:, 0, ::2].astype(int).T
            r, c = v-z0, u-x0
            sheet = water[r, c] & (top[:, 0, 1] > bed[r, c])
            assert np.all(top[sheet, :, 1] == LEVEL), "Non-level quarry quad"
            np.add.at(seen, (r[sheet], c[sheet]), 1)
    assert np.array_equal(seen, water), "Missing or duplicate water panel"
    print("QUARRY %d panels at %.1f m, depth %.1f..%.1f m, %d dry rim cells" %
          (len(i), LEVEL, depth.min(), depth.max(), margin.sum()))


def road(path, kinds, bed, x0, z0):
    xy = np.asarray(path, dtype=float).reshape(-1, 2)
    arc = np.r_[0., np.cumsum(np.linalg.norm(np.diff(xy, axis=0), axis=1))]
    assert np.isfinite(xy).all() and np.all(np.diff(arc) > 0)
    assert 15 <= xy[0, 1] <= 24 and xy[-1, 1] < -140, "Incomplete Mill Road approach"
    # Half-metre stations plus the exact endpoint. Test the final ten metres too.
    s = np.r_[np.arange(0., arc[-1], .5), arc[-1]]
    pts = np.stack([np.interp(s, arc, coord) for coord in xy.T], axis=1)
    normal = np.gradient(pts, axis=0)[:, ::-1]*[1., -1.]
    normal /= np.linalg.norm(normal, axis=1, keepdims=True)
    offsets = np.arange(-12, 13)*.1
    cross = pts[:, None, :] + offsets[None, :, None]*normal[:, None, :]
    u, v = np.floor(cross-[x0, z0]).astype(int).transpose(2, 0, 1)
    assert u.min() >= 0 and u.max() < kinds.shape[1] and v.min() >= 0 and v.max() < kinds.shape[0]
    material = kinds[v, u]
    assert not (material == 4).any(), "Water across haul road"
    invalid = ~np.isin(material, [9, 10, 11, 12])
    if invalid.any():
        row, col = np.argwhere(invalid)[0]
        raise AssertionError(("Narrow haul road", pts[row], offsets[col], material[row, col]))
    tracks = bed[v, u][:, [0, 12, 24]]
    delta = np.abs(np.diff(tracks, axis=0))
    rise = np.abs(tracks[20:-1] - tracks[:-21])
    tail = np.array([np.interp(arc[-1]-10., arc, coord) for coord in xy.T])
    tangent = pts[-20]-pts[-22]
    if np.linalg.norm(tangent) > .001:
        tail_normal = tangent[::-1]*[1., -1.]/np.linalg.norm(tangent)
    else:
        tail_normal = normal[-21]
    cx, cz = np.floor(tail + offsets[[0, 12, 24], None]*tail_normal - [x0, z0]).astype(int).T
    rise = np.vstack([rise, np.abs(tracks[-1]-bed[cz, cx])])
    roll = np.abs(tracks[:, 0]-tracks[:, 2])
    print("HAUL %.2f m, %d stations, dry width >=2.4 m, step %.3f m, rise %.3f m / 10 m, crossfall %.3f m" %
          (arc[-1], len(s), delta.max(), rise.max(), roll.max()))
    for title, values, cap in [("step", delta, .51), ("rise", rise, 1.51), ("crossfall", roll, .51)]:
        if values.max() > cap:
            station = np.unravel_index(values.argmax(), values.shape)[0]
            raise AssertionError((title, values.max(), pts[station]))


def office(kinds, bed, x0, z0):
    # Test the complete pad and the apron up to the west side of the scale.
    z, x = np.mgrid[-198:-170, 661:687]
    k = kinds[z-z0, x-x0]
    y = bed[z-z0, x-x0]
    pad = (667 <= x) & (x <= 676) & (-192 <= z) & (z <= -177)
    apron = (x > 676) & (-192 <= z) & (z <= -177)
    assert np.all(k[pad | apron] == 11), "Office or yard gravel missing"
    assert np.all(y[pad | apron] == 2.), "Office-to-yard grade"
    turf = (x < 676) & ~pad
    assert (k[turf] <= 2).all(), "Gravel spread onto office shoulders"
    step = max(np.abs(np.diff(y, axis=i)).max() for i in (0, 1))
    assert step <= .51, ("Office shoulder drop", step)
    # Test possible trunk slots, irrespective of the canopy RNG. Match
    # grove.gd's four axial 3 m probes. Diagonal crowns still need visual QA.
    free = (k <= 2)
    for dx, dz in [(3, 0), (-3, 0), (0, 3), (0, -3)]:
        free &= ~np.isin(kinds[z+dz-z0, x+dx-x0], [9, 10, 11, 12, 13, 14])
    clearance = np.hypot(np.maximum(abs(x+.5-671.5)-3.25, 0.),
                         np.maximum(abs(z+.5+184.5)-5.9, 0.))
    nearest = clearance[free].min()
    assert nearest >= 2., ("Tree risk at weigh office", nearest)
    print("OFFICE %d gravel cells at 2 m, shoulder step %.2f m, possible trunk clearance %.2f m" %
          (pad.sum(), step, nearest))


def store(kinds, bed, x0, z0):
    z, x = np.mgrid[-176:-151, 701:728]
    k = kinds[z-z0, x-x0]
    y = bed[z-z0, x-x0]
    pad = (702 <= x) & (x <= 720) & (-170 <= z) & (z <= -159)
    link = (702 <= x) & (x <= 720) & (z < -170)
    assert np.all(k[pad | link] == 11), "Parts store or north approach gravel missing"
    assert np.all(y[pad | link] == 2.), "Uneven parts store or north approach"
    assert (k[(z >= -170) & (x >= 702) & ~pad] <= 2).all(), "Store gravel outside pad"
    step = max(np.abs(np.diff(y, axis=i)).max() for i in (0, 1))
    assert step <= .51, ("Store shoulder drop", step)
    print("STORE %d gravel cells at 2 m, %d level yard cells, shoulder step %.2f m" %
          (pad.sum(), link.sum(), step))


def main():
    info = json.loads((ROOT/"fork.json").read_text(encoding="utf-8"))
    x0, z0, w, h = info["bounds"]
    cache = latest(ROOT/"forkB.cells")
    print("Checking", cache.name)
    with cache.open("rb") as stream:
        atlas = record(stream, "u1").reshape(h, w, 3)
        bed = record(stream, "<f4").reshape(h, w)
        pool(stream, atlas, bed, x0, z0)
        office(atlas[:, :, 0], bed, x0, z0)
        store(atlas[:, :, 0], bed, x0, z0)
        road(info["quarry"]["haul"], atlas[:, :, 0], bed, x0, z0)


if __name__ == "__main__":
    main()

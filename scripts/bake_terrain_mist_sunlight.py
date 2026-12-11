"""Bake terrain and cutout sunlight near shadow boundaries in the volume."""

import argparse
import hashlib
import json
from pathlib import Path

import numpy as np
from scipy.ndimage import gaussian_filter, maximum_filter

from bake_terrain_mist_visibility import surface_grid
from graphics.canopy_irradiance import index_shell, shell_transmission
from graphics.terrain_irradiance import Scene, terrain_half_cells


def transmitted_sun(solids, points, direction, planes):
    # A narrow cone softens sampling across cell boundaries.
    side = np.cross(direction, [0, 1, 0])
    side /= max(np.linalg.norm(side), 1e-8)
    tangent = np.cross(side, direction)
    visible = np.zeros(len(points))
    for delta in [np.zeros(3), .014 * side, -.014 * side, .014 * tangent, -.014 * tangent]:
        ray = direction + delta
        ray /= np.linalg.norm(ray)
        if ray[1] <= 0.:
            continue
        hits, _ = solids.trace(points, ray)
        clear = hits < 0
        if not planes:
            visible[clear] += .2
            continue
        origins = points[clear]
        rays = np.broadcast_to(ray, origins.shape)
        visible[clear] += .2 * shell_transmission(origins, rays, planes, solids.offset)
    return visible


def smooth(x):
    x = np.clip(x, 0, 1)
    return x * x * (3 - 2 * x)


def bake(layout, cutout, samples):
    offset = np.asarray(layout["offset"])
    leaves = cutout.get("cells", [])
    planes = index_shell(leaves, offset)
    terrain, start, heights = surface_grid(layout)
    x0, z0 = start
    nx, nz = terrain.shape[::-1]
    y0, y1 = heights
    top = max(y1, max((cell[1] / 2 + .5 for cell in leaves), default=y1))
    span = max(nx + 8, nz + 8, top - y0 + 6.5)
    spacing = max(1.25, np.ceil(span * 4 / 62) / 4)
    axes = [(x0 - 4, x0 + nx + 4), (y0 - 1.5, top + 5), (z0 - 4, z0 + nz + 4)]
    x, y, z = (np.arange(lo, hi + spacing, spacing) for lo, hi in axes)
    zz, yy, xx = np.meshgrid(z, y, x, indexing="ij")
    points = np.stack((xx, yy, zz), axis=-1).reshape(-1, 3)
    cells = terrain_half_cells(layout)
    solids = Scene(cells, offset, np.zeros((len(cells), 3)))
    world_points = points + offset
    low = np.array([x[0], y[0], z[0]])
    high = np.array([x[-1], y[-1], z[-1]])
    margins = np.minimum(points - low, high - points)
    taper = np.prod(smooth(margins / [5., 3., 5.]), axis=1)
    local = np.floor(points[:, [0, 2]]).astype(int) - start
    sample = local.clip(0, np.array([nx, nz]) - 1)
    # Use the actual floor below the sample, including under bridges. When
    # there is no support underneath, keep the rim taper's terrain envelope.
    down_hits, _ = solids.trace(world_points, [0., -1., 0.])
    floor = terrain[sample[:, 1], sample[:, 0]]
    supported = down_hits >= 0
    floor[supported] = (solids.cells[down_hits[supported], 1] + 1) * .5
    clear_of_floor = points[:, 1] > floor + .2
    fields = []
    for row in samples:
        visible = transmitted_sun(solids, world_points, np.asarray(row["incoming"], dtype=float), planes)
        shade = ((1 - visible) * clear_of_floor).reshape(zz.shape)
        nearby_shade = gaussian_filter(maximum_filter(shade, size=(5, 3, 5)), .65, mode="constant")
        source = smooth(nearby_shade.reshape(-1) * 1.1) * visible
        fields.append(np.rint(255 * taper * source).astype(np.uint8).reshape(zz.shape))
    support = np.nonzero(np.any(np.stack(fields), axis=0))
    if not len(support[0]):
        raise ValueError("No sunlit air near a shadow boundary")
    first = [max(int(axis.min()) - 1, 0) for axis in support]
    last = [min(int(axis.max()) + 2, extent) for axis, extent in zip(support, zz.shape)]
    crop = tuple(slice(a, b) for a, b in zip(first, last))
    dz, dy, dx = [b - a for a, b in zip(first, last)]
    count = len(samples)
    grids = [(columns, (count + columns - 1) // columns) for columns in range(1, min(8, count) + 1)]
    fitting = [(columns, rows) for columns, rows in grids if max(dx * columns, dy * rows, dz) <= 256]
    if not fitting:
        raise ValueError("Sunlit mist atlas exceeds the texture budget")
    # Keep the original Woodland packing for its sixteen samples. Wider tracks
    # fit by using more rows and can avoid unused tiles.
    columns, row_count = (4, 4) if count == 16 and (4, 4) in fitting else min(
        fitting, key=lambda grid: (grid[0] * grid[1], max(dx * grid[0], dy * grid[1]))
    )
    atlas = np.zeros((dz, dy * row_count, dx * columns), dtype=np.uint8)
    for i, field in enumerate(fields):
        row, column = divmod(i, columns)
        atlas[:, row * dy:(row + 1) * dy, column * dx:(column + 1) * dx] = field[crop]
    return atlas.tobytes(), {
        "origin": (low + offset + np.array(first[::-1]) * spacing).tolist(),
        "size": [dx, dy, dz],
        "dimensions": list(atlas.shape[::-1]),
        "step": float(spacing),
        "columns": columns,
        "terrain_trace": "solid-half-voxel/1",
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    for name in ("layout", "cutout_export", "sun_directions", "output"):
        parser.add_argument(name, type=Path)
    args = parser.parse_args()
    original = args.layout.read_bytes()
    digest = hashlib.sha256(original).hexdigest()
    cutout_export = json.loads(args.cutout_export.read_bytes())
    track = json.loads(args.sun_directions.read_bytes())
    if cutout_export.get("source_runtime_sha256") != digest or track.get("layout_sha256") != digest:
        parser.error("Terrain export and sun directions must come from the same layout")
    layout = json.loads(original)
    has_leaves = any(layout["palette"][row[3]]["category"] == "leaf" for row in layout["cells"])
    cutout = cutout_export.get("cutout_canopy", {})
    stamp = cutout.get("source_signature", "")
    if has_leaves and (not isinstance(stamp, str) or len(stamp) != 64 or not cutout.get("cells")):
        parser.error("Export the layout with --cutout-canopy to measure its leaf blocks")
    if not has_leaves and (cutout.get("cells") or stamp != ""):
        parser.error("The terrain export contains canopy coverage for a layout with no leaf blocks")
    samples = track["samples"]
    hours = np.array([row["hour"] for row in samples])
    rays = np.array([row["incoming"] for row in samples])
    if (not 2 <= len(samples) <= 32 or rays.shape != (len(samples), 3)
            or not np.isfinite(hours).all() or np.any(np.diff(hours) <= 0)
            or hours[0] < 0 or hours[-1] >= 24 or not np.isfinite(rays).all()
            or np.any(rays[:, 1] <= 0) or np.any(np.abs(np.linalg.norm(rays, axis=1) - 1) > .005)):
        parser.error("Invalid daylight samples")
    raw_path = args.output.with_suffix(".r8")
    metadata_path = args.output.with_suffix(".json")
    if raw_path.exists() or metadata_path.exists():
        parser.error("Choose a new output filename")
    raw, meta = bake(layout, cutout, samples)
    meta.update({"sha256": hashlib.sha256(raw).hexdigest(), "layout_sha256": digest,
                 "cutout_canopy_signature": stamp, "rows": samples, "bytes": len(raw)})
    with raw_path.open("xb") as output:
        output.write(raw)
    with metadata_path.open("x", encoding="utf-8") as output:
        json.dump(meta, output, indent=2)
    print(f"Sunlit mist atlas {meta['dimensions']}, {len(raw):,} bytes")


if __name__ == "__main__":
    main()

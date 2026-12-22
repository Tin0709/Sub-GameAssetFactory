"""Import World Map as exact metre-grid data, never executing NBT content.

The existing project NBT reader is reused. Packed values are decoded twice by
independent word-shift and bit-string methods before any output is written.
Cells retain Minecraft integer coordinates; Godot applies only ``offset`` and
adds 0.5 to X/Z when placing bottom-centred authored assets.
"""
from __future__ import annotations

import argparse
from bisect import bisect_left
from collections import Counter
import copy
import hashlib
import importlib.util
import json
import math
from pathlib import Path
import re
import shutil
from statistics import median
from tempfile import TemporaryDirectory


REPO = Path(__file__).resolve().parents[1]
GODOT_PROJECT = REPO / "game_mobile_3d"
DEFAULT_SOURCE = REPO / "game_mobile_3d/assets/maps/world_map/World Map.litematic"
DEFAULT_OUTPUT = REPO / "game_mobile_3d/assets/maps/world_map"
DEFAULT_BIOME = "meadow"
BIOME_QUALITY = {"essential": 0, "balanced": 1, "full": 2}
BIOME_DIRECTORY = "assets/graphics/biomes"
BIOME_PROFILE_SCRIPT = "res://scripts/biome_graphics_profile.gd"
AIR = {"minecraft:air", "minecraft:cave_air", "minecraft:void_air"}
MASK64 = (1 << 64) - 1
FULL_BLOCKS = {"stone": "stone_block", "dirt": "dirt_block", "coarse_dirt": "dirt_block",
               "grass_block": "grass_block"}
SLABS = {"warped_slab": "grass_slab", "granite_slab": "dirt_slab", "stone_slab": "stone_slab",
         "oak_slab": "leaf_slab"}
PLANTS = {"short_grass": "short_grass", "dandelion": "flower_yellow", "azure_bluet": "flower_white",
          "oxeye_daisy": "flower_white", "cornflower": "flower_blue", "poppy": "flower_red"}


def read_source(path):
    reader_path = REPO / "blender/environment/studies/dungeons_ground_style_v2/read_user_litematic_layouts_v1.py"
    spec = importlib.util.spec_from_file_location("existing_litematic_reader", reader_path)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module.read_nbt(Path(path))


def unpack_indices(words, bits, volume):
    """Litematica entries are contiguous and may straddle signed 64-bit words."""
    if bits < 2 or volume < 0 or len(words) != (volume * bits + 63) // 64:
        raise ValueError("Unexpected packed block-state length or bit width")
    unsigned = [word & MASK64 for word in words]
    mask = (1 << bits) - 1
    indices = []
    for index in range(volume):
        word, shift = divmod(index * bits, 64)
        value = unsigned[word] >> shift
        if shift + bits > 64:
            value |= unsigned[word + 1] << (64 - shift)
        indices.append(value & mask)
    return indices


def unpack_reference(words, bits, volume):
    """Independent audit: concatenate each word's least-significant bit first."""
    if bits < 2 or volume < 0 or len(words) != (volume * bits + 63) // 64:
        raise ValueError("Unexpected reference packed length or bit width")
    bit_string = "".join(format(word & MASK64, "064b")[::-1] for word in words)
    return [int(bit_string[start:start + bits][::-1], 2) for start in range(0, volume * bits, bits)]


def map_state(state):
    """Reject states whose visible meaning the authored asset mapping cannot keep."""
    name = state.get("Name", "")
    if not name.startswith("minecraft:") or set(state) - {"Name", "Properties"}:
        raise ValueError(f"Unsupported block state: {state}")
    short = name.removeprefix("minecraft:")
    props = state.get("Properties", {})
    allowed = {}
    height, base = 1, 0
    if short in FULL_BLOCKS:
        kind, category = FULL_BLOCKS[short], "terrain"
        if short == "grass_block":
            allowed = {"snowy": {"false"}}
    elif short in SLABS:
        kind = SLABS[short]
        category = "leaf" if short == "oak_slab" else "terrain"
        allowed = {"type": {"bottom", "top", "double"}, "waterlogged": {"false"}}
        slab_type = props.get("type")
        if slab_type not in allowed["type"]:
            raise ValueError(f"Unsupported slab state: {state}")
        height = 1 if slab_type == "double" else .5
        base = .5 if slab_type == "top" else 0
        if slab_type == "double":
            kind = {"grass_slab": "grass_block", "dirt_slab": "dirt_block",
                    "stone_slab": "stone_block", "leaf_slab": "leaf"}[kind]
    elif short == "oak_leaves":
        kind, category = "leaf", "leaf"
        allowed = {"distance": {str(i) for i in range(1, 8)}, "persistent": {"true", "false"},
                   "waterlogged": {"false"}}
    elif short in PLANTS:
        kind, category = PLANTS[short], "plant"
    elif short == "tall_grass":
        allowed = {"half": {"lower", "upper"}}
        if props.get("half") not in allowed["half"]:
            raise ValueError(f"Unsupported tall-grass state: {state}")
        kind, category = ("tall_grass", "plant") if props["half"] == "lower" else ("tall_grass_upper", "paired_upper")
    elif short == "red_wool":
        kind, category = "boundary_marker", "marker"
    else:
        raise ValueError(f"Unsupported block state: {state}")
    if any(key not in allowed or value not in allowed[key] for key, value in props.items()):
        raise ValueError(f"Unsupported block properties: {state}")
    return {"state": copy.deepcopy(state), "kind": kind, "category": category,
            "height": height, "base_y_offset": base}


def decode_regions(root):
    palette, global_indices, cells, occupied, regions = [], {}, [], {}, []
    minimum, maximum = [None] * 3, [None] * 3
    if not root.get("Regions"):
        raise ValueError("Schematic contains no regions")
    for region_name, region in root["Regions"].items():
        size = [region["Size"][axis] for axis in "xyz"]
        if any(not isinstance(value, int) or value == 0 for value in size):
            raise ValueError(f"Invalid region dimensions: {size}")
        position = [region["Position"][axis] for axis in "xyz"]
        dimensions = [abs(value) for value in size]
        low = [position[i] + min(0, size[i] + 1) for i in range(3)]
        high = [low[i] + dimensions[i] - 1 for i in range(3)]
        for axis in range(3):
            minimum[axis] = low[axis] if minimum[axis] is None else min(minimum[axis], low[axis])
            maximum[axis] = high[axis] if maximum[axis] is None else max(maximum[axis], high[axis])
        sx, sy, sz = dimensions
        volume = sx * sy * sz
        local_palette = region["BlockStatePalette"]
        if not local_palette:
            raise ValueError("Empty block-state palette")
        palette_lookup = []
        for state in local_palette:
            if state.get("Name") in AIR:
                if set(state) != {"Name"}:
                    raise ValueError(f"Unsupported air state: {state}")
                palette_lookup.append(None)
                continue
            mapped = map_state(state)
            key = json.dumps(state, sort_keys=True, separators=(",", ":"))
            if key not in global_indices:
                global_indices[key] = len(palette)
                palette.append(mapped)
            palette_lookup.append(global_indices[key])
        bits = max(2, (len(local_palette) - 1).bit_length())
        indices = unpack_indices(region["BlockStates"], bits, volume)
        if indices != unpack_reference(region["BlockStates"], bits, volume):
            raise ValueError(f"Independent unpack mismatch in {region_name}")
        nonair_count = 0
        for index, local_id in enumerate(indices):
            if local_id >= len(local_palette):
                raise ValueError(f"Block-state index outside palette in {region_name} at {index}: {local_id}")
            global_id = palette_lookup[local_id]
            if global_id is None:
                continue
            # Signed size changes the region's minimum, never storage-axis order.
            coord = (index % sx + low[0], index // (sx * sz) + low[1], (index // sx) % sz + low[2])
            if coord in occupied:
                raise ValueError(f"Non-air region overlap/duplicate/conflict at {coord}: {occupied[coord]} and {region_name}")
            occupied[coord] = region_name
            cells.append([*coord, global_id])
            nonair_count += 1
        regions.append({"name": region_name, "position": position, "signed_size": size,
                        "min": low, "max": high, "volume": volume, "bits_per_entry": bits,
                        "nonair_count": nonair_count, "source_palette": local_palette,
                        "ignored_entity_count": len(region.get("Entities", [])),
                        "ignored_block_entity_count": len(region.get("TileEntities", []))})
    totals = {"RegionCount": len(regions), "TotalVolume": sum(region["volume"] for region in regions),
              "TotalBlocks": len(cells)}
    for key, actual in totals.items():
        if key in root.get("Metadata", {}) and root["Metadata"][key] != actual:
            raise ValueError(f"Metadata {key}={root['Metadata'][key]} differs from decoded {actual}")
    return {"palette": palette, "cells": sorted(cells), "regions": regions,
            "source_bounds": {"min": minimum, "max": maximum}, "totals": totals,
            "independent_unpack_verified": True}


def validate_tall_pairs(cells, palette):
    by_coord = {tuple(cell[:3]): palette[cell[3]] for cell in cells}
    pairs = 0
    for (x, y, z), entry in by_coord.items():
        if entry["kind"] not in {"tall_grass", "tall_grass_upper"}:
            continue
        lower = entry["kind"] == "tall_grass"
        partner = by_coord.get((x, y + (1 if lower else -1), z), {})
        expected = "tall_grass_upper" if lower else "tall_grass"
        if partner.get("kind") != expected:
            raise ValueError(f"Unpaired tall-grass {'lower' if lower else 'upper'} at {(x, y, z)}")
        pairs += int(lower)
    return pairs


def derive_border(cells, palette, source_bounds, mode="markers"):
    markers = [tuple(cell[:3]) for cell in cells if palette[cell[3]]["category"] == "marker"]
    if mode not in {"bounds", "markers"}:
        raise ValueError(f"Unknown boundary mode: {mode}")
    if mode == "bounds":
        low, high = source_bounds["min"], source_bounds["max"]
        offset = [-(low[0] + high[0] + 1) // 2, 0, -(low[2] + high[2] + 1) // 2]
        return {
            "min": [low[0] + offset[0], low[1] - 2, low[2] + offset[2]],
            "max": [high[0] + 1 + offset[0], high[1] + 9, high[2] + 1 + offset[2]],
            "source_min": low, "source_max": high, "marker_count": len(markers),
        }, offset
    if not markers:
        raise ValueError("No red-wool boundary markers")
    heights = {cell[1] for cell in markers}
    if len(heights) != 1:
        raise ValueError("Boundary markers span more than one height")
    marker_y = next(iter(heights))
    x0, x1 = min(cell[0] for cell in markers), max(cell[0] for cell in markers)
    z0, z1 = min(cell[2] for cell in markers), max(cell[2] for cell in markers)
    if (x1 - x0 + 1, z1 - z0 + 1) != (100, 100):
        raise ValueError("Boundary marker outer extents must be exactly 100 by 100 metres")
    expected = {(x, marker_y, z) for x in range(x0, x1 + 1) for z in range(z0, z1 + 1)
                if x in (x0, x1) or z in (z0, z1)}
    if set(markers) != expected or len(markers) != len(expected):
        raise ValueError("Boundary markers do not form a complete, unique rectangular perimeter")
    offset = [-(x0 + x1 + 1) // 2, 0, -(z0 + z1 + 1) // 2]
    solids = [(cell, palette[cell[3]]) for cell in cells if palette[cell[3]]["category"] in {"terrain", "leaf"}]
    lowest = min([source_bounds["min"][1]] + [cell[1] + entry["base_y_offset"] for cell, entry in solids])
    highest = max([source_bounds["max"][1] + 1] +
                  [cell[1] + entry["base_y_offset"] + entry["height"] for cell, entry in solids])
    return {"min": [-50, lowest - 2, -50], "max": [50, highest + 8, 50],
            "source_min": [x0, marker_y, z0], "source_max": [x1, marker_y, z1],
            "marker_count": len(markers)}, offset


def terrain_face_audit(cells, palette):
    """Exact exposed area from 1 x 0.5 x 1m terrain occupancy, including bottoms.

    Leaves are alpha cutouts and do not occlude opaque terrain. No chunk partition
    is involved, so this reference catches faces accidentally hidden at seams.
    Counts describe half-height surface patches, not a renderer's quad merging.
    """
    voxels = {}
    for x, y, z, palette_id in cells:
        entry = palette[palette_id]
        if entry["category"] != "terrain":
            continue
        base = int(2 * (y + entry["base_y_offset"]))
        for half_y in range(base, base + int(2 * entry["height"])):
            voxels[(x, half_y, z)] = entry["kind"]
    directions = {"neg_x": (-1, 0, 0), "pos_x": (1, 0, 0), "neg_y": (0, -1, 0),
                  "pos_y": (0, 1, 0), "neg_z": (0, 0, -1), "pos_z": (0, 0, 1)}
    counts = {name: 0 for name in directions}
    by_kind = {}
    for (x, half_y, z), kind in voxels.items():
        areas = by_kind.setdefault(kind, {name: 0 for name in directions})
        for name, (dx, dy, dz) in directions.items():
            if (x + dx, half_y + dy, z + dz) not in voxels:
                counts[name] += 1
                areas[name] += 1 if dy else .5
    area = {name: count * (1 if name.endswith("y") else .5) for name, count in counts.items()}
    return {"half_voxel_count": len(voxels), "exposed_patch_counts": counts, "area_m2": area,
            "expected_area": area,
            "total_area_m2": sum(area.values()), "area_m2_by_kind": by_kind,
            "includes_bottom_faces": True, "leaf_occludes_terrain": False,
            "method": "independent global 1 x 0.5 x 1 metre occupancy; horizontal faces 1m2, vertical patches 0.5m2"}


def centre_ground_candidates(cells, palette, offset):
    """Near-centre terrain surfaces with two metres of solid-free headroom."""
    columns = {}
    for x, y, z, palette_id in cells:
        entry = palette[palette_id]
        if entry["category"] in {"terrain", "leaf"}:
            columns.setdefault((x, z), []).append((y + entry["base_y_offset"], entry["height"], entry["category"]))
    candidates = []
    for (x, z), spans in columns.items():
        world_x, world_z = x + offset[0] + .5, z + offset[2] + .5
        distance = world_x * world_x + world_z * world_z
        if distance > 36:
            continue
        for base, height, category in spans:
            if category != "terrain":
                continue
            top = base + height
            if any(other_base < top + 2 and other_base + other_height > top for other_base, other_height, _ in spans):
                continue
            candidates.append({"source_cell_xz": [x, z], "ground_y": top,
                               "world_feet": [world_x, top + offset[1], world_z], "centre_distance_squared": distance})
    return sorted(candidates, key=lambda row: (row["centre_distance_squared"], -row["ground_y"], row["source_cell_xz"]))[:16]


def terrain_atmosphere_base(runtime, houses=()):
    """Use ground beneath selected buildings even if roofs dominate the median."""
    floors = {(i, j): y for x, y, z, w, _, d in houses
              for i in range(x, x + w) for j in range(z, z + d)}
    low = runtime["border"]["source_min"]
    high = runtime["border"]["source_max"]
    tops = {}
    for x, y, z, palette_id in runtime["cells"]:
        entry = runtime["palette"][palette_id]
        if entry["category"] != "terrain" or not (low[0] <= x <= high[0] and low[2] <= z <= high[2]):
            continue
        top = y + entry["base_y_offset"] + entry["height"]
        column = (x, z)
        if column in floors and top > floors[column]:
            continue
        tops[column] = max(top, tops.get(column, top))
    if not tops:
        return None
    return float(median(tops.values())) + runtime["offset"][1]


def import_source(source, output, *, border_mode="markers", new_output=False):
    source, output = Path(source).resolve(), Path(output).resolve()
    root, source_hash = read_source(source)
    decoded = decode_regions(root)
    cells, palette = decoded["cells"], decoded["palette"]
    pair_count = validate_tall_pairs(cells, palette)
    border, offset = derive_border(cells, palette, decoded["source_bounds"], border_mode)
    runtime = {"schema_version": 1, "source_sha256": source_hash, "source_bounds": decoded["source_bounds"],
               "offset": offset, "border": border, "palette": palette, "cells": cells}
    counts = Counter(cell[3] for cell in cells)
    kind_counts = Counter()
    category_counts = Counter()
    for palette_id, count in counts.items():
        kind_counts[palette[palette_id]["kind"]] += count
        category_counts[palette[palette_id]["category"]] += count
    outside = sum(not (border["source_min"][0] <= cell[0] <= border["source_max"][0] and
                       border["source_min"][2] <= cell[2] <= border["source_max"][2]) for cell in cells)
    runtime_bytes = (json.dumps(runtime, ensure_ascii=False, separators=(",", ":")) + "\n").encode("utf-8")
    manifest = {
        "schema_version": 1, "source_file": str(source), "copied_source_file": "World Map.litematic",
        "source_sha256": source_hash, "runtime_sha256": hashlib.sha256(runtime_bytes).hexdigest(),
        "source_version": root.get("Version"), "minecraft_data_version": root.get("MinecraftDataVersion"),
        "source_metadata": root.get("Metadata", {}), "decoded_totals": decoded["totals"],
        "source_bounds": decoded["source_bounds"],
        "occupied_bounds": {"min": [min(cell[i] for cell in cells) for i in range(3)],
                            "max": [max(cell[i] for cell in cells) for i in range(3)]},
        "regions": decoded["regions"], "unit_m": 1,
        "coordinate_contract": "Source cells are integer minimum corners. Godot cell corner = source + offset; bottom-centred asset = source + offset + (0.5, base_y_offset, 0.5). No rotation/reflection/scaling.",
        "offset": offset, "source_origin_in_godot": offset, "border": border,
        "border_validation": {"complete_perimeter": True, "unique_markers": True, "single_height": True,
                              "outer_face_width_m": 100, "outer_face_depth_m": 100,
                              "vertical_clearance_above_source_m": 8, "extends_below_source_m": 2},
        "independent_unpack_verified": decoded["independent_unpack_verified"],
        "unsupported": [], "duplicate_nonair_cells": 0, "tall_grass_pairs": pair_count,
        "nonair_outside_border": outside, "counts_by_kind": dict(sorted(kind_counts.items())),
        "counts_by_category": dict(sorted(category_counts.items())),
        "state_mapping": [{"palette_index": i, **entry, "source_count": counts[i]} for i, entry in enumerate(palette)],
        "expected_terrain_faces": terrain_face_audit(cells, palette),
        "centre_ground_candidates": centre_ground_candidates(cells, palette, offset),
    }
    if border_mode == "bounds":
        manifest["border_validation"] = {
            "mode": "bounds", "complete_perimeter": False,
            "outer_face_width_m": border["max"][0] - border["min"][0],
            "outer_face_depth_m": border["max"][2] - border["min"][2],
            "vertical_clearance_above_source_m": 8, "extends_below_source_m": 2,
        }
    # Complete validation before making a package, and preserve the original bytes.
    output.mkdir(parents=True, exist_ok=not new_output)
    destination = output / "World Map.litematic"
    if source != destination:
        shutil.copyfile(source, destination)
    if hashlib.sha256(destination.read_bytes()).hexdigest() != source_hash:
        raise ValueError("Copied schematic hash differs from source")
    (output / "runtime.json").write_bytes(runtime_bytes)
    (output / "manifest.json").write_text(json.dumps(manifest, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    return runtime, manifest


def require_portable_biome(biome, option="--biome"):
    if not re.fullmatch(r"[A-Za-z0-9_]+", biome):
        raise ValueError(f"{option} requires a preset file name without .tres or a directory")
    directory = (GODOT_PROJECT / BIOME_DIRECTORY).resolve()
    path = directory / f"{biome}.tres"
    if path.resolve().parent != directory:
        raise ValueError(f"Biome preset must stay in {BIOME_DIRECTORY}")
    loader = re.compile(
        rf'^\[ext_resource\b[^\n]*\bpath="{re.escape(BIOME_PROFILE_SCRIPT)}"'
        r'[^\n]*\bid="([^"]+)"[^\n]*\]$', re.MULTILINE)
    try:
        if not any(entry.name == path.name for entry in directory.iterdir()):
            raise FileNotFoundError(path)
        source = path.read_text(encoding="utf-8-sig")
    except (OSError, UnicodeError) as error:
        raise ValueError(f"Cannot read biome preset {path}") from error
    declarations, section, properties = source.partition("\n[resource]")
    match = loader.search(declarations)
    if not declarations.startswith("[gd_resource ") or not section or not match or not re.search(
            rf'^script\s*=\s*ExtResource\("{re.escape(match[1])}"\)\s*$',
            properties, re.MULTILINE):
        raise ValueError(f"{path.name} must use BiomeGraphicsProfile")
    if re.search(r'^use_forest_reference\s*=\s*true\b', properties, re.MULTILINE) or re.search(
            r'^(?:atmosphere|finish)_reference_(?:path|sha256)\s*=\s*"[^"\n]+',
            properties, re.MULTILINE):
        raise ValueError(f"{path.name} requires private reference data and cannot be used on an imported map")
    validate_biome_dependencies(path, declarations, GODOT_PROJECT.resolve())


def validate_biome_dependencies(preset, declarations, project):
    external_paths = re.compile(r'^\[ext_resource\b[^\n]*\bpath="([^"\n]+)"', re.MULTILINE)
    pending = [(preset, declarations)]
    visited = {preset.resolve()}
    while pending:
        owner, text = pending.pop()
        for dependency in external_paths.findall(text):
            if dependency.startswith("res://"):
                resource = (project / dependency.removeprefix("res://")).resolve()
            elif not Path(dependency).anchor and "://" not in dependency:
                resource = (owner.parent / dependency).resolve()
            else:
                raise ValueError(f"{preset.name} has a dependency outside the Godot project: {dependency}")
            if not resource.is_relative_to(project):
                raise ValueError(f"{preset.name} has a dependency outside the Godot project: {dependency}")
            if not resource.is_file():
                raise ValueError(f"{preset.name} has an unavailable dependency: {dependency} (from {owner.name})")
            if resource in visited or resource.suffix.lower() not in {".tres", ".tscn"}:
                continue
            visited.add(resource)
            try:
                pending.append((resource, resource.read_text(encoding="utf-8-sig")))
            except (OSError, UnicodeError) as error:
                raise ValueError(f"Cannot read {preset.name} dependency {dependency} (from {owner.name})") from error


def seeded_canopies(runtime, seeds, houses=()):
    """Follow touching leaf faces at or above each seed, then pack exact cell runs."""
    dx, dy, dz = runtime["offset"]
    # Each lower cover extends through the upper storeys. Store the union
    # in source columns, including overhanging eaves, before flood filling.
    protected = {}
    for house in houses:
        a, b, c, width, height, depth = house["cover"]
        for i in range(a - dx, a - dx + width):
            for j in range(c - dz, c - dz + depth):
                lower = b - dy
                upper = lower + height
                if (i, j) in protected:
                    lo, hi = protected[i, j]
                    lower, upper = min(lo, lower), max(hi, upper)
                protected[i, j] = lower, upper

    leaves = {}
    for x, y, z, index in runtime["cells"]:
        entry = runtime["palette"][index]
        if entry["category"] == "leaf":
            if (x, z) in protected:
                lo, hi = protected[x, z]
                if lo <= y < hi:
                    continue
            bottom = y + entry["base_y_offset"]
            leaves[x, y, z] = bottom, bottom + entry["height"]

    selected = set()
    # A component reached from a lower seed includes every path from a higher
    # seed inside it. Sorting by height lets all seeds share one visited set.
    for n, seed in sorted(enumerate(seeds, 1), key=lambda item: item[1][1]):
        start = tuple(seed)
        if start not in leaves:
            raise ValueError(f"--canopy-seed #{n} {start} is not a leaf cell outside declared roof regions")
        if start in selected:
            continue
        selected.add(start)
        stack = [start]
        while stack:
            x, y, z = stack.pop()
            low, high = leaves[x, y, z]
            for neighbour in ((x-1, y, z), (x+1, y, z), (x, y, z-1), (x, y, z+1),
                              (x, y-1, z), (x, y+1, z)):
                if neighbour[1] < start[1] or neighbour in selected or neighbour not in leaves:
                    continue
                other_low, other_high = leaves[neighbour]
                overlap = min(high, other_high) - max(low, other_low)
                if overlap < 0 or (neighbour[1] == y and overlap == 0):
                    continue
                selected.add(neighbour)
                stack.append(neighbour)

    # Merge only adjacent boxes with identical cross sections. A single
    # bounding box would also capture unrelated roof leaves inside gaps.
    boxes = [(x + dx, y + dy, z + dz, 1, 1, 1) for x, y, z in selected]
    for axis in (0, 2, 1):
        lines = {}
        for box in boxes:
            key = box[:axis] + box[axis+1:]
            lines.setdefault(key, []).append(box[axis])
        boxes = []
        for key, positions in lines.items():
            positions.sort()
            first = last = positions[0]
            for pos in positions[1:] + [positions[-1] + 2]:
                if pos != last + 1:
                    box = list(key)
                    box.insert(axis, first)
                    box[axis + 3] = last - first + 1
                    boxes.append(tuple(box))
                    first = pos
                last = pos
    return sorted(boxes, key=lambda b: (b[1], b[0], b[2]))


def canopy_regions(runtime, boxes):
    """Validate schematic boxes against authored leaf cells before map publication."""
    leaves = sorted((x, y, z) for x, y, z, index in runtime["cells"]
                    if runtime["palette"][index]["category"] == "leaf")
    bounds = runtime["source_bounds"]
    regions = []
    seen = set()
    for n, box in enumerate(boxes, 1):
        label = f"--canopy #{n}"
        if not isinstance(box, (list, tuple)) or len(box) != 6 or any(type(v) is not int for v in box):
            raise ValueError(f"{label} expects six integers X Y Z WIDTH HEIGHT DEPTH")
        x, y, z, w, h, d = box
        if min(w, h, d) <= 0:
            raise ValueError(f"{label} requires positive dimensions")
        if any(p < low or p + size - 1 > high for p, size, low, high in
               zip(box[:3], box[3:], bounds["min"], bounds["max"])):
            raise ValueError(f"{label} extends beyond schematic bounds")
        if tuple(box) in seen:
            continue
        seen.add(tuple(box))
        # Integer boxes include slab and full-block centres in the same source cell.
        start, stop = bisect_left(leaves, (x,)), bisect_left(leaves, (x + w,))
        if not any(y <= leaves[i][1] < y + h and z <= leaves[i][2] < z + d for i in range(start, stop)):
            raise ValueError(f"{label} contains no leaf cells")
        dx, dy, dz = runtime["offset"]
        regions.append((x + dx, y + dy, z + dz, w, h, d))
    return regions


def map_scene_source(scene_name, runtime_path, biome, comparison, overrides, shelf=None, houses=(), canopies=()):
    canopy_properties = ""
    if canopies:
        values = ", ".join("AABB(" + ", ".join(map(str, region)) + ")" for region in canopies)
        canopy_properties = f"tree_canopy_regions = Array[AABB]([{values}])\n"
    house_resources = house_properties = ""
    if houses:
        if __package__:
            from .graphics.house_reveal import scene_fields
        else:
            from graphics.house_reveal import scene_fields
        house_resources, house_properties = scene_fields(houses)
    runtime_resource = "res://" + runtime_path.relative_to(GODOT_PROJECT).as_posix()
    shelf_resource = ""
    shelf_properties = ""
    if shelf is not None and shelf["active_cells"]:
        texture = runtime_path.parent / "stone_shelf/stone_shelf_corners.tres"
        texture_path = json.dumps("res://" + texture.relative_to(GODOT_PROJECT).as_posix(), ensure_ascii=False)
        shelf_resource = f'[ext_resource type="Texture2D" path={texture_path} id="stone_shelf"]\n'
        shelf_properties = ('stone_shelf_corners = ExtResource("stone_shelf")\n'
                            f'stone_shelf_layout_sha256 = {json.dumps(shelf["layout_sha256"])}\n')
    return (
        f'[gd_scene load_steps={6 + bool(shelf_resource) + bool(houses) + len(houses)} format=3]\n\n'
        '[ext_resource type="PackedScene" path="res://scenes/GameplayMap.tscn" id="base"]\n'
        '[ext_resource type="Script" path="res://scripts/world_map.gd" id="map"]\n'
        '[ext_resource type="Script" path="res://scripts/biome_graphics_profile.gd" id="profile"]\n'
        f'[ext_resource type="Resource" path="res://{BIOME_DIRECTORY}/{biome}.tres" id="biome"]\n'
        f'[ext_resource type="Resource" path="res://{BIOME_DIRECTORY}/{comparison}.tres" id="comparison"]\n'
        f'{shelf_resource}{house_resources}\n'
        f'[node name="{scene_name}" instance=ExtResource("base")]\n'
        'script = ExtResource("map")\n'
        f'map_layout_path = {json.dumps(runtime_resource, ensure_ascii=False)}\n'
        'biome_graphics = ExtResource("biome")\n'
        'comparison_biomes = Array[ExtResource("profile")]([ExtResource("comparison")])\n'
        + shelf_properties + house_properties + canopy_properties
        + "".join(f"{name} = {value}\n" for name, value in overrides.items())
    )


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", nargs="?", type=Path, default=DEFAULT_SOURCE)
    parser.add_argument("--output", type=Path, default=DEFAULT_OUTPUT)
    parser.add_argument("--border", choices=("markers", "bounds"), default="markers")
    parser.add_argument("--scene", type=Path, help="Create a new playable Godot scene under game_mobile_3d/scenes/maps")
    parser.add_argument("--house", type=int, nargs=6, action="append",
                        metavar=("X", "Y", "Z", "WIDTH", "HEIGHT", "DEPTH"),
                        help="Generate editable roof regions in --scene. Repeat for each house. "
                             "Use source minimum X/Z, standing Y and outer size including eaves.")
    parser.add_argument("--canopy", type=int, nargs=6, action="append",
                        metavar=("X", "Y", "Z", "WIDTH", "HEIGHT", "DEPTH"),
                        help="Tag tree leaves in a source box. Repeat for each crown. Takes precedence over roof leaves.")
    parser.add_argument("--canopy-seed", type=int, nargs=3, action="append", metavar=("X", "Y", "Z"),
                        help="Mark connected leaf cells at or above this source leaf. Repeat for separate trees.")
    parser.add_argument("--canopy-file", type=Path, help="JSON array of source canopy boxes for --scene")
    parser.add_argument("--stone-shelf", action="store_true", help="Bake a layout-bound stone shelf texture for the new scene")
    parser.add_argument("--biome", metavar="PRESET", help=f"Portable .tres file name in {BIOME_DIRECTORY} (default: meadow)")
    parser.add_argument("--compare-biome", metavar="PRESET",
                        help="Portable preset to offer beside the starting biome in the graphics menu")
    parser.add_argument("--quality", choices=BIOME_QUALITY, help="Override Biome Quality on the new scene")
    parser.add_argument("--start-hour", type=float, help="Override the starting hour from 0 to 24")
    parser.add_argument("--start-overcast", type=float, help="Override the starting cloud coverage from 0 to 1")
    parser.add_argument("--atmosphere-base-y", type=float,
                        help="Override the terrain-derived fog height in Godot metres")
    args = parser.parse_args()
    overrides = {}
    if args.quality is not None:
        overrides["biome_quality"] = BIOME_QUALITY[args.quality]
    if args.start_hour is not None:
        if not 0 <= args.start_hour <= 24:
            parser.error("--start-hour must be between 0 and 24")
        overrides["biome_start_hour"] = args.start_hour
    if args.start_overcast is not None:
        if not 0 <= args.start_overcast <= 1:
            parser.error("--start-overcast must be between 0 and 1")
        overrides["biome_start_overcast"] = args.start_overcast
    if args.atmosphere_base_y is not None:
        if not math.isfinite(args.atmosphere_base_y):
            parser.error("--atmosphere-base-y must be finite")
        overrides["biome_atmosphere_base_y"] = args.atmosphere_base_y
    if overrides and args.scene is None:
        parser.error("Map graphics overrides require --scene")
    output = args.output.resolve()
    if args.border == "bounds" and output == DEFAULT_OUTPUT.resolve():
        parser.error("--border bounds requires a separate map --output")
    if args.biome is not None and not args.scene:
        parser.error("--biome requires --scene")
    if args.compare_biome is not None and not args.scene:
        parser.error("--compare-biome requires --scene")
    if args.stone_shelf and not args.scene:
        parser.error("--stone-shelf requires --scene")
    if args.house and not args.scene:
        parser.error("--house requires --scene")
    boxes = args.canopy or []
    if args.canopy_seed and not args.scene:
        parser.error("--canopy-seed requires --scene")
    if (boxes or args.canopy_file) and not args.scene:
        parser.error("--canopy and --canopy-file require --scene")
    if args.canopy_file:
        try:
            extra = json.loads(args.canopy_file.read_text(encoding="utf-8-sig"))
        except (OSError, ValueError) as error:
            parser.error(f"--canopy-file: {error}")
        if not isinstance(extra, list) or not extra:
            parser.error("--canopy-file expects a non-empty JSON array of boxes")
        boxes.extend(extra)
    canopies = []
    scene_info = {}
    if args.scene:
        scene = args.scene.resolve()
        if (not scene.is_relative_to(GODOT_PROJECT / "scenes/maps")
                or scene.suffix != ".tscn"
                or not re.fullmatch(r"[A-Za-z_][A-Za-z0-9_]*", scene.stem)):
            parser.error("--scene must be a .tscn under game_mobile_3d/scenes/maps with a simple node name")
        maps = GODOT_PROJECT / "assets/maps"
        if output == maps or not output.is_relative_to(maps):
            parser.error("--scene requires a new --output directory under game_mobile_3d/assets/maps")
        if scene.exists() or output.exists():
            parser.error("--scene and --output must both be new to preserve any existing map work")
        biome = DEFAULT_BIOME if args.biome is None else args.biome
        comparison = args.compare_biome
        if comparison is None:
            comparison = "humid_woodland" if biome == DEFAULT_BIOME else DEFAULT_BIOME
        if comparison == biome:
            parser.error("--compare-biome must differ from --biome")
        try:
            require_portable_biome(biome)
            require_portable_biome(comparison, "--compare-biome")
        except ValueError as error:
            parser.error(str(error))
        scene_info = {"scene": str(scene), "biome": biome, "comparison_biome": comparison}
        if overrides:
            scene_info["graphics_overrides"] = overrides
    shelf = None
    houses = []
    if args.stone_shelf:
        try:
            from graphics.stone_shelf import bake
        except ModuleNotFoundError as error:
            parser.error(f"--stone-shelf requires the graphics baker and its NumPy, Pillow and SciPy dependencies ({error})")
    if args.house or args.stone_shelf or boxes or args.canopy_seed:
        output.parent.mkdir(parents=True, exist_ok=True)
        with TemporaryDirectory(prefix=".map-import-", dir=output.parent) as temporary:
            staging = Path(temporary) / output.name
            runtime, manifest = import_source(args.source, staging, border_mode=args.border, new_output=True)
            if args.house:
                if __package__:
                    from .graphics.house_reveal import house_regions
                else:
                    from graphics.house_reveal import house_regions
                warnings = []
                try:
                    houses = house_regions(runtime, args.house, warnings)
                except ValueError as error:
                    parser.error(str(error))
                if warnings:
                    scene_info["house_warnings"] = warnings
                scene_info["houses"] = args.house
                scene_info["roof_reveal_regions"] = houses
            if boxes or args.canopy_seed:
                try:
                    if boxes:
                        canopies = canopy_regions(runtime, boxes)
                    if args.canopy_seed:
                        generated = seeded_canopies(runtime, args.canopy_seed, houses)
                        canopies = list(dict.fromkeys(canopies + generated))
                        scene_info["canopy_seeds"] = args.canopy_seed
                except ValueError as error:
                    parser.error(str(error))
                scene_info["tree_canopy_regions"] = canopies
            if args.stone_shelf:
                shelf = bake(staging / "runtime.json", staging / "stone_shelf", godot_texture=True)
                scene_info["stone_shelf"] = shelf
            staging.rename(output)
    else:
        runtime, manifest = import_source(args.source, output, border_mode=args.border, new_output=bool(args.scene))
    if args.scene:
        scene_settings = dict(overrides)
        if houses:
            scene_settings["prefer_exterior_spawn"] = "true"
        if args.atmosphere_base_y is None:
            base_y = terrain_atmosphere_base(runtime, args.house or ())
            if base_y is not None:
                scene_settings["biome_atmosphere_base_y"] = base_y
                scene_info["atmosphere_base_y_from_terrain"] = base_y
        scene_source = map_scene_source(scene.stem, output / "runtime.json", biome, comparison, scene_settings, shelf, houses, canopies)
        scene.parent.mkdir(parents=True, exist_ok=True)
        with scene.open("x", encoding="utf-8", newline="\n") as handle:
            handle.write(scene_source)
    print(json.dumps({"output": str(args.output), **scene_info, "source_sha256": runtime["source_sha256"],
                      "cells": len(runtime["cells"]), "border": runtime["border"],
                      "counts_by_kind": manifest["counts_by_kind"],
                      "terrain_area_m2": manifest["expected_terrain_faces"]["area_m2"],
                      "centre_ground_candidates": manifest["centre_ground_candidates"][:4]}, indent=2))


if __name__ == "__main__":
    main()

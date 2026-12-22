"""Build editable Godot reveal regions inside author-selected Litematica boxes.

Only a rectangular, one-block wall ring with a continuous roof and a flat
floor is inferred. Reject ambiguous layouts rather than widening a removal mask.
"""
from collections import defaultdict


def _rect(points):
    xs, zs = zip(*points)
    return min(xs), min(zs), max(xs) - min(xs) + 1, max(zs) - min(zs) + 1


def _area(rect):
    x, z, w, d = rect
    return {(i, j) for i in range(x, x + w) for j in range(z, z + d)}


def _walls(uprights):
    # Detached balcony supports and door gaps should not shift a wall line.
    connected = {(x, z) for x, z in uprights
                 if any(p in uprights for p in ((x - 1, z), (x + 1, z), (x, z - 1), (x, z + 1)))}
    if not connected:
        raise ValueError("no wall corners")
    x, z, w, d = _rect(connected)
    if w < 4 or d < 4 or not all((i, j) in uprights for i in (x, x+w-1) for j in (z, z+d-1)):
        raise ValueError("expected four corners on one rectangular footprint")
    return x, z, w, d


def _stairs(gap, below, inner):
    # A final full step touches the landing. Keep that row as well as the
    # hole and half-step, but never cut out an adjacent wall or furniture.
    if gap != _area(_rect(gap)):
        raise ValueError("non-rectangular or multiple stair openings")
    neighbours = {(x + dx, z + dz) for x, z in gap for dx, dz in ((1, 0), (-1, 0), (0, 1), (0, -1))}
    landing = (neighbours & below & inner) - gap
    opening = gap | landing
    if not landing or _area(_rect(opening)) != opening:
        raise ValueError("cannot identify a straight stair landing")
    return _rect(opening)


def _floors(box, full, occupied, roof_leaves, warnings):
    x, base, z, width, height, depth = box
    end = base + height
    footprint = _area((x, z, width, depth))
    layers = defaultdict(set)
    for level in range(base - 1, end):
        layers[level] = full[level] & footprint
    walls = _walls(layers[base] & layers[base + 1])
    left, back, w, d = walls
    building = _area(walls)
    inner = _area((left + 1, back + 1, w - 2, d - 2))
    ring = building - inner
    if not building <= layers[base - 1]:
        raise ValueError("floor is incomplete or points at the wrong standing height")
    openings = ring - occupied[base] - occupied[base + 1]
    if len(ring & layers[base]) < len(ring) * .6 or not openings:
        raise ValueError("missing exterior wall or two-block doorway")
    low_openings = openings & occupied[base + 2]
    if low_openings and warnings is not None:
        warnings.append({
            "message": "Low wall openings. Test clearance with the player collider before relying on these doors.",
            "world_xz": sorted(low_openings),
            "standing_y": base,
        })
    roof = next((y for y in range(base + 2, end) if building <= layers[y]), None)
    if roof is None:
        # Only the last ceiling may use full leaves. Keep the original solid
        # wall, stair, post and intermediate-floor tests for the whole house.
        for y in range(base + 2, end):
            if roof_leaves[y] and building - layers[y] <= roof_leaves[y]:
                roof = y
                layers[y] |= footprint & roof_leaves[y]
                break
    if roof is None:
        raise ValueError("missing continuous roof inside the selected box")
    if footprint & occupied[end]:
        raise ValueError("box cuts through an upper floor or roof")
    # Keep low benches, pots and steps outside the wall. Only full-height
    # columns reaching the eaves count as exterior pieces.
    posts = set.intersection(*(layers[y] for y in range(base, roof + 1))) - building
    if len(posts) > 4:
        raise ValueError("more than four separate post cells")
    pieces = [(i, j, 1, 1) for i, j in sorted(posts)]
    levels = []
    bottom = base
    for y in range(base + 2, roof + 1):
        gap = inner - layers[y]
        if y != roof and len(gap) > .4 * len(inner):
            continue
        if y - bottom < 2 or (not gap and y != roof):
            raise ValueError("ambiguous ceiling or stair opening")
        level = dict(interior=(left, bottom, back, w, y - bottom, d),
                     cover=(x, y, z, width, end - y, depth), exterior_wall_xz=walls)
        if gap:
            level["stair_opening_xz"] = _stairs(gap, layers[y-1], inner)
        if pieces:
            level["exterior_pieces_xz"] = pieces
            level["exterior_piece_drop"] = bottom - base
        levels.append(level)
        bottom = y + 1
    return levels


def house_regions(runtime, boxes, warnings=None):
    """Convert [min x, standing y, min z, width, height, depth] from source cells."""
    if not boxes:
        return []
    dx, dy, dz = runtime["offset"]
    full, occupied, roof_leaves = defaultdict(set), defaultdict(set), defaultdict(set)
    for x, y, z, index in runtime["cells"]:
        entry = runtime["palette"][index]
        if entry["category"] not in ("terrain", "leaf"):
            continue
        point = x + dx, z + dz
        occupied[y + dy].add(point)
        if entry["category"] == "terrain" and entry["height"] == 1:
            full[y + dy].add(point)
        elif entry["category"] == "leaf" and entry["height"] == 1:
            roof_leaves[y + dy].add(point)
    claimed = set()
    regions = []
    for number, (x, y, z, w, h, d) in enumerate(boxes, 1):
        try:
            bounds = runtime["source_bounds"]
            if any(start < lo or start + size - 1 > hi for start, size, lo, hi in zip(
                    (x, y, z), (w, h, d), bounds["min"], bounds["max"])):
                raise ValueError("box extends beyond schematic bounds")
            if not (4 <= w <= 128 and 4 <= d <= 128 and 3 <= h <= 64):
                raise ValueError("expected width/depth 4–128 and height 3–64")
            box = (x + dx, y + dy, z + dz, w, h, d)
            footprint = _area((box[0], box[2], w, d))
            if claimed & footprint:
                raise ValueError("overlapping house footprints")
            claimed.update(footprint)
            regions.extend(_floors(box, full, occupied, roof_leaves, warnings))
        except ValueError as error:
            raise ValueError(f"--house #{number}: {error}") from error
    return regions


def scene_fields(regions):
    if not regions:
        return "", ""
    lines = ['[ext_resource type="Script" path="res://scripts/roof_reveal_region.gd" id="roof"]']
    refs = []
    for index, level in enumerate(regions):
        key = f"HouseFloor_{index}"
        refs.append(f'SubResource("{key}")')
        lines.extend(["", f'[sub_resource type="Resource" id="{key}"]', 'script = ExtResource("roof")',
                      "reveal_whole_section = true", "exterior_wall_width = 1.0"])
        for field, value in level.items():
            if field == "exterior_pieces_xz":
                rects = ", ".join(f"Rect2{r}" for r in value)
                lines.append(f"{field} = Array[Rect2]([{rects}])")
            elif field == "exterior_piece_drop":
                lines.append(f"{field} = {value}.0")
            else:
                shape = "AABB" if len(value) == 6 else "Rect2"
                lines.append(f"{field} = {shape}{value}")
    return "\n".join(lines) + "\n", 'roof_reveal_regions = Array[ExtResource("roof")]([' + ", ".join(refs) + '])\n'

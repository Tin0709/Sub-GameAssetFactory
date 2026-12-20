extends RefCounted
## Infer only free-standing, rectangular decks over a flat walkable floor.
## Read the existing collision half-grid before the terrain cap meshes are built.
const Region := preload("res://scripts/roof_reveal_region.gd")
const MAX_SIDE := 24
const MAX_CLEARANCE := 8

static func _extent(grid: Dictionary, corner: Vector3i, step: Vector3i) -> int:
	var size := 1
	while size <= MAX_SIDE and grid.has(corner + step * size):
		size += 1
	return size if size >= 3 and size <= MAX_SIDE else 0


static func _deck(cells: Dictionary, grid: Dictionary, leaves: Dictionary, corner: Vector3i, shift: Vector3) -> Region:
	var width := _extent(grid, corner, Vector3i.RIGHT)
	var depth := _extent(grid, corner, Vector3i.BACK)
	if width == 0 or depth == 0:
		return null
	# Probe one inside column. The deck's top half may sit on a second
	# half, but every non-corner column must then have the same open gap.
	var centre := corner + Vector3i(1, 0, 1)
	var slab := 2 if grid.has(centre + Vector3i.DOWN) else 1
	var gap := 0
	while gap <= MAX_CLEARANCE * 2 and not grid.has(centre + Vector3i.DOWN * (slab + gap)):
		gap += 1
	if gap < 5 or gap > MAX_CLEARANCE * 2:
		return null
	var floor_half := gap + slab
	for x in range(-1, width + 1):
		for z in range(-1, depth + 1):
			var top := corner + Vector3i(x, 0, z)
			# Do not open a slice of a cliff, an adjacent roof or a staircase.
			if x < 0 or z < 0 or x >= width or z >= depth:
				if grid.has(top) or grid.has(top + Vector3i.DOWN):
					return null
				continue
			# A railing, plant or upper floor would be left floating.
			if cells.has(Vector3i(top.x, (top.y + 1) >> 1, top.z)):
				return null
			var pier := (x == 0 or x == width - 1) and (z == 0 or z == depth - 1)
			for drop in floor_half + 1:
				var sample_point := top + Vector3i.DOWN * drop
				if grid.has(sample_point) != (pier or drop < slab or drop == floor_half) or leaves.has(sample_point):
					return null
	# Include the whole upper block of each post. This lets the standard
	# roof-cap builder close all four posts exactly on a block boundary.
	var base := Vector3(corner.x, (corner.y - 1) * .5, corner.z) + shift
	var height := (floor_half - 2) * .5
	var region := Region.new()
	region.cover = AABB(base, Vector3(width, 1., depth))
	region.interior = AABB(base - Vector3.UP * height, Vector3(width, height, depth))
	region.reveal_whole_section = true
	return region


static func detect(cells: Dictionary, grid: Dictionary, leaves: Dictionary, shift: Vector3,
		authored: Array[Region]) -> Array[Region]:
	var found: Array[Region] = []
	for cell: Vector3i in cells:
		if cells.has(cell + Vector3i.LEFT) or cells.has(cell + Vector3i.FORWARD) or not cells.has(cell + Vector3i.DOWN):
			continue
		var corner := Vector3i(cell.x, cell.y * 2 + 1, cell.z)
		if not grid.has(corner) or grid.has(corner + Vector3i.UP):
			continue
		var deck := _deck(cells, grid, leaves, corner, shift)
		if deck == null:
			continue
		var space := deck.interior.merge(deck.cover)
		var claimed := false
		for room in authored:
			if room != null and (room.reveal_bounds().intersects(space) or room.interior.intersects(space)):
				claimed = true
				break
		if not claimed:
			found.append(deck)
	return found


## A deck can hide the actor before their boots enter its footprint, and
## after they leave it. Only extend the reveal along the actual sight line.
static func in_front(spans: Array[Region], feet: Vector3, ray: Vector3, previous: Region) -> Region:
	if ray.y <= 0.:
		return null
	var best: Region
	var nearest := INF
	for span in spans:
		if feet.y < span.interior.position.y - .04 or feet.y >= span.cover.position.y:
			continue
		# Include the shoulder and held item before the centre ray hits.
		var pad := .85 + (span.exit_margin if previous == span else 0.)
		var box := span.cover.grow(pad)
		box.position.y = span.cover.position.y
		box.size.y = span.cover.size.y + 1.5
		# Sweep from head to boots by extending the deck up by the body height.
		var origin := feet + Vector3.UP * 1.85
		var hit = box.intersects_segment(origin, origin + ray)
		if hit != null and origin.distance_squared_to(hit) < nearest:
			best = span
			nearest = origin.distance_squared_to(hit)
	return best

## CPU-only conversion of EVG1 grass quads. Shared read-only across tile jobs.
extends RefCounted

const SPRITES := ["minecraft:block/short_grass", "minecraft:block/tall_grass_bottom",
		"minecraft:block/tall_grass_top"]
var _corners: Dictionary[Vector2, int] = {}
var _bounds: Array[AABB] = []


func setup(path: String, size: Vector2i, bounds: Array[AABB]) -> bool:
	var file := FileAccess.open(path, FileAccess.READ)
	if not file or file.get_line().to_int() != size.x or bounds.size() != 3:
		return false
	var found := {}
	while file.get_position() < file.get_length():
		var row := file.get_line().split(" ", false)
		if row.size() != 5 or not row[4] in SPRITES:
			continue
		var id := SPRITES.find(row[4])
		var origin := Vector2(row[0].to_float(), row[1].to_float())
		var span := Vector2(row[2].to_float(), row[3].to_float())
		if found.has(id) or span.x <= 0 or span.y <= 0 or origin.x < 0 or origin.y < 0 \
				or origin.x + span.x > size.x or origin.y + span.y > size.y:
			return false
		found[id] = true
		for offset in [Vector2.ZERO, Vector2.RIGHT, Vector2.DOWN, Vector2.ONE]:
			_corners[(origin + offset * span) / Vector2(size)] = id
	_bounds = bounds
	return _corners.size() == 12


func extract(solid: Array, key: Vector2i) -> Array:
	if solid.is_empty():
		return []
	var vertices: PackedVector3Array = solid[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = solid[Mesh.ARRAY_TEX_UV]
	var colors: PackedByteArray = solid[Mesh.ARRAY_CUSTOM0]
	var patches := {}
	for i in range(0, uv.size(), 4):
		if not _corners.has(uv[i]):
			continue
		var id := _corners[uv[i]]
		if _corners.get(uv[i + 2], -1) != id:
			continue
		# Both diagonals, front and back, have the same center. Preserve
		# the original planting jitter and Y, even across negative sectors.
		var root := (vertices[i] + vertices[i + 2]) * .5
		root.y = floorf(root.y) - (1. if id == 2 else 0.)
		var cell := Vector3i(root.floor())
		if not patches.has(cell):
			patches[cell] = [root, 0, PackedInt32Array()]
		var entry: Array = patches[cell]
		entry[1] |= 1 << id
		entry[2].append(i)
	if patches.is_empty():
		return []
	var groups := [PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array()]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key)
	for entry: Array in patches.values():
		# Leave incomplete tall plants in the original Minecraft batch.
		if entry[1] != 1 and entry[1] != 6:
			continue
		var tall: bool = entry[1] == 6
		var root: Vector3 = entry[0]
		var yaw := rng.randf_range(0., TAU)
		var first := rng.randi_range(0, 1)
		var variation := rng.randf_range(.88, 1.1)
		for j in (1 if tall else 3):
			var species := 2 if tall else (first + j) % 2
			var angle := yaw + j * 2.13 + rng.randf_range(-.27, .27)
			var spread := Vector2(1.06, 1.65) if tall else Vector2(.99 - j * .07, .89 - j * .135)
			# Keep the tall stem centered. Fan the shorter flanks from separate
			# roots within this cell so they don't meet in a visible star.
			var at := root
			if j > 0:
				at += Basis(Vector3.UP, angle).x * .21
			_add_patch(groups[species], _bounds[species], at, angle, spread * variation,
					rng.randf_range(0., TAU), .11 if tall else .34)
		# Face ids 6/7 are unused in EVG1. Preserve the actual normal in the
		# high bits so G can restore the original cards without a sector reload.
		for i: int in entry[2]:
			for v in range(i * 4 + 3, i * 4 + 16, 4):
				colors[v] = 6 | ((colors[v] & 7) << 3)
	solid[Mesh.ARRAY_CUSTOM0] = colors
	return groups


func _add_patch(data: PackedFloat32Array, bounds: AABB, root: Vector3, yaw: float,
		size: Vector2, phase: float, lean: float) -> void:
	var width := size.x / maxf(bounds.size.x, bounds.size.z)
	var shape := Basis(Vector3.RIGHT, Vector3(lean, 1., -.28 * lean), Vector3.BACK)
	var pose := Basis(Vector3.UP, yaw) * shape * Basis.from_scale(Vector3(width, size.y / bounds.size.y, width))
	var pivot := bounds.get_center()
	pivot.y = bounds.position.y
	var at := root - pose * pivot
	data.append_array(PackedFloat32Array([
		pose.x.x, pose.y.x, pose.z.x, at.x, pose.x.y, pose.y.y, pose.z.y, at.y,
		pose.x.z, pose.y.z, pose.z.z, at.z, phase, 0., 0., 1.]))

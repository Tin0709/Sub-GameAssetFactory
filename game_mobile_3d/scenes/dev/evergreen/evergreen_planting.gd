## CPU-only conversion of EVG1 grass quads. Shared read-only across tile jobs.
extends RefCounted

const Flora := preload("evergreen_flora.gd")
const SPRITES := ["minecraft:block/short_grass", "minecraft:block/tall_grass_bottom",
		"minecraft:block/tall_grass_top"]
var _corners: Dictionary[Vector2, int] = {}
var _variants: Dictionary[int, int] = {}
var _fern_top := -1
var _bounds: Array[AABB] = []


func setup(path: String, size: Vector2i, bounds: Array[AABB]) -> bool:
	var file := FileAccess.open(path, FileAccess.READ)
	if not file or file.get_line().to_int() != size.x or bounds.size() < 3:
		return false
	_corners.clear()
	_variants.clear()
	_fern_top = -1
	var sprites := SPRITES.duplicate()
	for sprite: String in Flora.SPRITES:
		var kind: int = Flora.SPRITES[sprite]
		if kind < bounds.size() and bounds[kind].has_volume():
			_variants[sprites.size()] = kind
			sprites.append("minecraft:block/" + sprite)
	var found := {}
	while file.get_position() < file.get_length():
		var row := file.get_line().split(" ", false)
		if row.size() != 5 or not row[4] in sprites:
			continue
		var id := sprites.find(row[4])
		if row[4] == "minecraft:block/large_fern_top":
			_fern_top = id
		var origin := Vector2(row[0].to_float(), row[1].to_float())
		var span := Vector2(row[2].to_float(), row[3].to_float())
		if found.has(id) or span.x <= 0 or span.y <= 0 or origin.x < 0 or origin.y < 0 \
				or origin.x + span.x > size.x or origin.y + span.y > size.y:
			return false
		found[id] = true
		for offset in [Vector2.ZERO, Vector2.RIGHT, Vector2.DOWN, Vector2.ONE]:
			_corners[(origin + offset * span) / Vector2(size)] = id
	_bounds = bounds
	return found.has(0) and found.has(1) and found.has(2)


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
		# Pots and decorations can reuse the atlas. Only take full-height
		# ground crosses, rooted on a block boundary.
		if _variants.has(id):
			var diagonal := (vertices[i] - vertices[i + 2]).abs()
			var bottom := minf(vertices[i].y, vertices[i + 2].y)
			if not is_equal_approx(diagonal.y, 1.) or not is_equal_approx(bottom, roundf(bottom)) \
					or diagonal.x < .85 or diagonal.z < .85:
				continue
		# Both diagonals, front and back, have the same center. Preserve
		# the original planting jitter and Y, even across negative sectors.
		var root := (vertices[i] + vertices[i + 2]) * .5
		root.y = floorf(root.y) - (1. if id == 2 or id == _fern_top else 0.)
		var cell := Vector3i(root.floor())
		if not patches.has(cell):
			patches[cell] = [root, 0, PackedInt32Array(), _variants.get(id, -1)]
		var entry: Array = patches[cell]
		if entry[3] != _variants.get(id, -1):
			entry[1] |= 8
		elif entry[3] == Flora.LARGE:
			entry[1] |= 4 if id == _fern_top else 2
		else:
			entry[1] |= 1 if entry[3] >= 0 else (1 << id)
		entry[2].append(i)
	if patches.is_empty():
		return []
	var groups := []
	for i in _bounds.size():
		groups.append(PackedFloat32Array())
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key)
	var fan := _bounds.size() > Flora.FAN and _bounds[Flora.FAN].has_volume()
	for entry: Array in patches.values():
		# Leave incomplete tall plants in the original Minecraft batch.
		if entry[1] != 1 and entry[1] != 6:
			continue
		var tall: bool = entry[1] == 6
		var root: Vector3 = entry[0]
		if entry[3] >= 0:
			if entry[2].size() != (8 if tall else 4):
				continue
			_add_flora(groups, entry[3], root, key, fan)
			_mark(colors, entry[2])
			continue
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
			var phase := rng.randf_range(0., TAU)
			if fan and not tall:
				if j < 2:
					var size := Vector2(1.17, .83) if j == 0 else Vector2(1.05, .62)
					_add_patch(groups[Flora.FAN], _bounds[Flora.FAN], at, angle, size * variation, phase, 0.)
			else:
				_add_patch(groups[species], _bounds[species], at, angle, spread * variation,
						phase, .11 if tall else .34)
		_mark(colors, entry[2])
	solid[Mesh.ARRAY_CUSTOM0] = colors
	return groups


func undergrowth(roots: PackedByteArray, key: Vector2i) -> PackedFloat32Array:
	var data := PackedFloat32Array()
	if _bounds.size() <= Flora.FAN or not _bounds[Flora.FAN].has_volume():
		return data
	var bounds := _bounds[Flora.FAN]
	for i in range(0, roots.size(), 3):
		var code := roots.decode_u16(i)
		var x := code & 31
		var z := (code >> 5) & 31
		var y := (code >> 10) + ((roots[i + 2] & 3) << 6) - 16
		var vigor := float(roots[i + 2] >> 2) / 63.
		var h := hash(Vector2i(x, z) + key * 32)
		if float(h & 255) / 255. > vigor:
			continue
		var angle := float((h >> 8) & 255) * TAU / 256.
		var height := (.25 + vigor * .49) * (.80 + .28 * float((h >> 16) & 255) / 255.)
		var at := Vector3(x + .5, y, z + .5)
		var phase := float((h >> 24) & 255) * TAU / 256.
		_add_patch(data, bounds, at, angle, Vector2(.81 + .57 * vigor, height), phase, 0.)
	return data


func _mark(colors: PackedByteArray, faces: PackedInt32Array) -> void:
	# Preserve actual normals in the high bits for instant A/B with G.
	for i in faces:
		for v in range(i * 4 + 3, i * 4 + 16, 4):
			colors[v] = 6 | ((colors[v] & 7) << 3)


func _add_flora(groups: Array, kind: int, root: Vector3, key: Vector2i, fan: bool) -> void:
	var data: PackedFloat32Array = groups[kind]
	# Independent per-cell orientation keeps all previously approved grass
	# identical even when a new flower becomes available in the same tile.
	var cell := Vector2(root.x, root.z).floor() + Vector2(key * 32) + Vector2(.5, .5)
	var seed_value := hash(Vector3(cell.x, root.y, cell.y))
	var yaw := float(seed_value & 3) * PI * .5
	var bounds := _bounds[kind]
	var extent := maxf(bounds.size.x, bounds.size.z)
	var max_height := 1.62 if kind == Flora.LARGE else (.9 if kind == Flora.FERN else .74)
	var width := 1.5 if kind == Flora.LARGE else (1.14 if kind == Flora.FERN else .90)
	var fit := minf(1., minf(width / extent, max_height / bounds.size.y))
	fit *= .93 + .07 * float((seed_value >> 2) & 255) / 255.
	var phase := float((seed_value >> 10) & 255) * TAU / 256.
	var height := bounds.size.y * fit
	if kind == Flora.LARGE:
		height *= 1.53
	_add_patch(data, bounds, root, yaw, Vector2(extent * fit, height), phase, 0.)
	data[-3] = cell.x
	data[-2] = cell.y
	data[-1] = fit
	# Small leaves underneath flower stems share the existing batch and
	# use only the planted cell. Keep shorter blossoms above the tips.
	if fan and kind < Flora.FERN:
		var size := Vector2(.84, minf(.29, height * .47))
		_add_patch(groups[Flora.FAN], _bounds[Flora.FAN], root, phase, size, yaw, 0.)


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

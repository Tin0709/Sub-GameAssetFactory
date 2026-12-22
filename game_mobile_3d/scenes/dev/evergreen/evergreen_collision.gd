extends Node3D
## Local collision cache. EVC1 contains merged, quantized Minecraft collision
## boxes grouped into 8-block cells. Visual foliage is not a solid mesh.
const CELL := 8
const RADIUS := 3
const MATERIALS := ["", "grass", "dirt", "stone"]
const EMPTY := Vector3i(-9999, -9999, -9999)

class Surface:
	extends StaticBody3D
	var footstep: String

var _file: FileAccess
var _cells_path := ""
var _full_blocks := PackedByteArray()
var _header: PackedByteArray
var _tiles := {}
var _active := {}
var _shapes := {}
var _center := EMPTY


func open(root: String) -> bool:
	_file = FileAccess.open(root.path_join("collision.evc"), FileAccess.READ)
	if _file == null or _file.get_32() != 0x31435645 or _file.get_32() != 7654:
		return false
	_cells_path = root.path_join("cells")
	_full_blocks.clear()
	var physics := root.path_join("physics.txt")
	if FileAccess.file_exists(physics):
		# Match the full-cube predicate used when EVC1 discards buried boxes.
		for shape in FileAccess.get_file_as_string(physics).split("\n"):
			_full_blocks.append(int(shape.strip_edges() == "[AABB[0.0, 0.0, 0.0] -> [1.0, 1.0, 1.0]]"))
	_header = _file.get_buffer(7654 * 12)
	return _header.size() == 7654 * 12


func _tile(key: Vector2i) -> Dictionary:
	if _tiles.has(key):
		return _tiles[key]
	var groups := {}
	if key.x < -12 or key.x >= 77 or key.y < -14 or key.y >= 72:
		return groups
	var index := ((key.y + 14) * 89 + key.x + 12) * 12
	var size := _header.decode_u32(index + 8)
	_file.seek(_header.decode_u32(index))
	var data := _file.get_buffer(_header.decode_u32(index + 4)).decompress(size, FileAccess.COMPRESSION_DEFLATE)
	var at := 0
	while at + 6 <= data.size():
		var side := int(data[at])
		var block := Vector3i(key.x * 4 + side % 4, data[at + 1] - 2, key.y * 4 + (side >> 2))
		var end := at + 6 + data.decode_u32(at + 2) * 13
		if end > data.size():
			break
		groups[block] = data.slice(at + 6, end)
		if block == WEST_TRIM / CELL:
			_support_trim(block, groups[block])
		at = end
	if at != size:
		push_error("Evergreen collision tile damaged %s" % key)
		return {}
	_tiles[key] = groups
	return groups


func _cell_data(cell: Vector3i) -> PackedByteArray:
	return _tile(Vector2i(cell.x >> 2, cell.z >> 2)).get(cell, PackedByteArray())


static func _vec(data: PackedByteArray, i: int) -> Vector3:
	return Vector3(data.decode_s16(i), data.decode_s16(i + 2), data.decode_s16(i + 4)) / 256.0


# At the west door the stone trim is a sunken stair, not a flight.
# A 0.6 m capsule wedges between the two equal rims of the 0.5 m groove.
# Extend only its upper tread across the recess, checking both rims and
# the shallow bottom against the loaded boxes before accepting each row.
const WEST_TRIM := Vector3i(2029, 20, 322)


static func _sill(data: PackedByteArray, origin: Vector3) -> bool:
	var low := false
	var rim := false
	for i in range(0, data.size(), 13):
		var a := _vec(data, i + 1) - origin
		var b := _vec(data, i + 7) - origin
		if a.z > 0. or b.z < 1.:
			continue
		if a.x <= -1. and b.x == 0. and b.y == 1. and a.y <= .5:
			rim = true
		if a == Vector3.ZERO and b == Vector3(1., .5, 1.):
			low = true
	return low and rim


static func _support_trim(cell: Vector3i, data: PackedByteArray) -> void:
	var local := Vector3(WEST_TRIM - cell * CELL)
	for i in range(0, data.size(), 13):
		var edge := _vec(data, i + 1)
		var d := edge - local
		if d.x == .5 and d.y == .5 and d.z in [0., 1., 2.] and data[i] == 3 \
				and _vec(data, i + 7) - edge == Vector3(.5, .5, 1.) \
				and _sill(data, edge - Vector3(.5, .5, 0.)):
			data.encode_s16(i + 1, int((edge.x - .5) * 256.))


func _attach(cell: Vector3i) -> void:
	var data := _cell_data(cell)
	if data.is_empty():
		return
	var group := Node3D.new()
	group.position = Vector3(cell * CELL)
	for i in range(0, data.size(), 13):
		var minimum := _vec(data, i + 1)
		var extent := _vec(data, i + 7) - minimum
		if extent.x <= 0 or extent.y <= 0 or extent.z <= 0:
			continue
		if not _shapes.has(extent):
			var shape := BoxShape3D.new()
			shape.size = extent
			_shapes[extent] = shape
		var body := Surface.new()
		body.footstep = MATERIALS[data[i]]
		body.position = minimum + extent * 0.5
		var collision := CollisionShape3D.new()
		collision.name = "Collision"
		collision.shape = _shapes[extent]
		body.add_child(collision)
		group.add_child(body)
	_active[cell] = group
	add_child(group)


func follow(point: Vector3) -> void:
	var center := Vector3i((point / CELL).floor())
	if center == _center:
		return
	_center = center
	for key: Vector3i in _active.keys():
		var diff := (key - center).abs()
		if maxi(diff.x, diff.z) > RADIUS + 1 or diff.y > 3:
			_active[key].queue_free()
			_active.erase(key)
	for key: Vector2i in _tiles.keys():
		var diff := (key - Vector2i(center.x >> 2, center.z >> 2)).abs()
		if maxi(diff.x, diff.y) > 2:
			_tiles.erase(key)
	for z in range(-RADIUS, RADIUS + 1):
		for x in range(-RADIUS, RADIUS + 1):
			for y in range(-2, 3):
				var cell := center + Vector3i(x, y, z)
				if not _active.has(cell):
					_attach(cell)


func clear() -> void:
	for group: Node in _active.values():
		group.free()
	_active.clear()
	_center = EMPTY


# Read only the short interval below the displayed sole. This also works
# on the interpolation frame before a streamed collision shape is published.
func contact_height(center: Vector2, bottom: float) -> float:
	var high := bottom + .21
	var low := bottom - .31
	var result := -INF
	for j in range(floori(high / CELL), floori(low / CELL) - 1, -1):
		var key := Vector3i(floori(center.x / CELL), j, floori(center.y / CELL))
		var data := _cell_data(key)
		var x := center.x - key.x * CELL
		var z := center.y - key.z * CELL
		for i in range(0, data.size(), 13):
			var b := _vec(data, i + 7)
			var top := b.y + j * CELL
			if top <= low or top > high or b.x <= x or b.z <= z:
				continue
			var a := _vec(data, i + 1)
			if a.x <= x and a.z <= z:
				result = maxf(result, top)
	return result


# EVC1 contains the exposed shell. A hollow interval below a window can
# actually be solid dirt. Verify only roofed travel candidates, never steps
# or physics ticks. One local cache per request, including sector boundaries.
func _buried(point: Vector3, cache: Dictionary) -> bool:
	var x := floori(point.x)
	var z := floori(point.z)
	var tile := Vector2i(x >> 5, z >> 5)
	if not cache.has(tile):
		var path := _cells_path.path_join("%d_%d.z" % [tile.x, tile.y])
		var column := PackedByteArray()
		if not _full_blocks.is_empty() and FileAccess.file_exists(path):
			column = FileAccess.get_file_as_bytes(path).decompress_dynamic(2048 * 512, FileAccess.COMPRESSION_DEFLATE)
		cache[tile] = column
	var data: PackedByteArray = cache[tile]
	if data.is_empty() or data.size() % 2048 != 0:
		return true
	for y in range(floori(point.y), ceili(point.y + 1.97)):
		var offset := ((y + 16) * 1024 + (z & 31) * 32 + (x & 31)) * 2
		if offset >= data.size():
			break
		if offset < 0:
			return true
		var block := data.decode_u16(offset)
		if block >= _full_blocks.size() or _full_blocks[block]:
			return true
	return false


# Resolve the column before moving the live actor. This works even if Godot
# hasn't published the physics bodies for a newly requested sector yet.
func landing(hint: Vector3) -> Vector3:
	var source := {}
	for radius in range(10):
		for z in range(-radius, radius + 1):
			for x in range(-radius, radius + 1):
				if maxi(absi(x), absi(z)) != radius:
					continue
				var p := Vector3(floorf(hint.x) + x + 0.5, hint.y, floorf(hint.z) + z + 0.5)
				var cell := Vector3i((p / CELL).floor())
				var floor_y := -INF
				var ceiling := INF
				for j in range(cell.y + 1, cell.y - 3, -1):
					var key := Vector3i(cell.x, j, cell.z)
					var data := _cell_data(key)
					var local := p - Vector3(key * CELL)
					for i in range(0, data.size(), 13):
						var a := _vec(data, i + 1)
						var b := _vec(data, i + 7)
						if a.x >= local.x + .36 or a.z >= local.z + .36 or b.x <= local.x - .36 or b.z <= local.z - .36:
							continue
						var top := b.y + j * CELL
						if top <= p.y + 0.65:
							if a.x < local.x and b.x > local.x and a.z < local.z and b.z > local.z:
								floor_y = maxf(floor_y, top)
						else:
							ceiling = minf(ceiling, a.y + j * CELL)
				if is_finite(floor_y) and ceiling - floor_y > 1.97:
					if is_finite(ceiling) and _buried(Vector3(p.x, floor_y, p.z), source):
						continue
					p.y = floor_y + .035
					return p
	return Vector3.INF

## EVG1 stores two quad batches per sector in local X/Z and Minecraft world Y.
## No Godot objects or executable variants are read from the map.
extends RefCounted

const MAX_VERTICES := 1048576
const STRIDE := 24
var _indices := PackedInt32Array()
var _positions_header := var_to_bytes(PackedVector3Array())
var _uv_header := var_to_bytes(PackedVector2Array())
var _meadow: Dictionary[Vector2i, PackedByteArray] = {}
var _sheltered: Dictionary[Vector2i, PackedByteArray] = {}
var _trails: Dictionary[Vector2i, PackedByteArray] = {}


func load_shelter(path: String) -> bool:
	return _load_mask(path, "EXG1", 4, _sheltered, 65535)


func load_trails(path: String) -> bool:
	return _load_mask(path, "EVT1", 4, _trails)


# Optional compact mask. Parse once before the first worker can see it.
func load_meadow(path: String) -> bool:
	return _load_mask(path, "EVP1", 3, _meadow)


func _load_mask(path: String, magic: String, stride: int, output: Dictionary, max_records := 1024) -> bool:
	output.clear()
	if not FileAccess.file_exists(path):
		return false
	var file := FileAccess.open(path, FileAccess.READ)
	if not file or file.get_length() < 16 or file.get_length() > 32*1024*1024:
		return false
	if file.get_buffer(4).get_string_from_ascii() != magic:
		return false
	var count := file.get_32()
	var length := file.get_32()
	if count < 1 or count > 65536 or length > 32*1024*1024 or length < count * (10 + stride):
		return false
	if file.get_32() != file.get_length() - 16:
		return false
	var raw := file.get_buffer(file.get_length() - 16).decompress(length, FileAccess.COMPRESSION_DEFLATE)
	if raw.size() != length:
		return false
	var tiles: Dictionary[Vector2i, PackedByteArray] = {}
	var offset := 0
	for i in count:
		if offset + 10 > length:
			return false
		var key := Vector2i(raw.decode_s16(offset), raw.decode_s16(offset + 2))
		var n := raw.decode_u16(offset + 8)
		var end := offset + 10 + n * stride
		if n < 1 or n > max_records or end > length or tiles.has(key):
			return false
		tiles[key] = raw.slice(offset + 4, end)
		offset = end
	if offset != length:
		return false
	output.assign(tiles)
	return true


# Surface records refer to opaque quad indices. Mark just the runtime
# copy using reserved face 7, five bits of mask in the light channel and
# three integer bits above the atlas U range. The shader restores U
# and the upward face before any material, alpha or opening calculations.
func _mark_trails(arrays: Array, records: PackedByteArray) -> void:
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var colors: PackedByteArray = arrays[Mesh.ARRAY_CUSTOM0]
	var previous := -1
	for offset in range(6, records.size(), 4):
		var i := (records.decode_u32(offset) >> 8) * 4
		if i <= previous or i + 3 >= uv.size() or colors[i * 4 + 3] != 1 or uv[i].x <= 0. or uv[i].x >= 1.:
			return
		previous = i
	for offset in range(6, records.size(), 4):
		var i := (records.decode_u32(offset) >> 8) * 4
		for j in range(i, i + 4):
			uv[j].x = -uv[j].x - float(records[offset] & 7)
			colors[j * 4 + 3] = (records[offset] & 248) | 7


# Negative V reserves the original material for props and roofed ground.
# Restore V before all texture reads, including the stencil and shadow passes.
func _mark_shelter(arrays: Array, records: PackedByteArray) -> void:
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var previous := -1
	for offset in range(6, records.size(), 4):
		var i := records.decode_u32(offset) * 4
		if i <= previous or i + 3 >= uv.size():
			return
		previous = i
	for offset in range(6, records.size(), 4):
		var i := records.decode_u32(offset) * 4
		for j in range(i, i + 4):
			uv[j].y = -uv[j].y


func prepare(largest_surface: int) -> void:
	# Minecraft quads are counterclockwise. Reverse winding for Godot.
	_indices.resize(largest_surface / 4 * 6)
	var j := 0
	for v in range(0, largest_surface, 4):
		_indices[j] = v
		_indices[j + 1] = v + 2
		_indices[j + 2] = v + 1
		_indices[j + 3] = v
		_indices[j + 4] = v + 3
		_indices[j + 5] = v + 2
		j += 6


func read_tile(path: String, fixtures: Array[Vector4] = [], roots: PackedByteArray = PackedByteArray(), tags: PackedInt64Array = PackedInt64Array()) -> Array:
	roots.clear()
	var data := FileAccess.get_file_as_bytes(path)
	if data.size() < 13 or data.decode_u32(0) != 0x31475645:
		return []
	var solid := data.decode_u32(4)
	var glass := data.decode_u32(8)
	for n: int in [solid, glass]:
		if n % 4 != 0 or n > MAX_VERTICES or n / 4 * 6 > _indices.size():
			return []
	var length := (solid + glass) * STRIDE
	var raw := data.slice(12).decompress(length, FileAccess.COMPRESSION_DEFLATE)
	if length == 0 or raw.size() != length:
		return []
	var opaque := _batch(raw, 0, solid)
	if solid > 0:
		var parts := path.get_file().get_basename().split("_")
		if parts.size() == 2:
			var key := Vector2i(parts[0].to_int(), parts[1].to_int())
			var tag := data.decode_u32(data.size() - 4)
			tags.append(tag)
			var shelter: PackedByteArray = _sheltered.get(key, PackedByteArray())
			if not shelter.is_empty() and shelter.decode_u32(0) == tag:
				_mark_shelter(opaque, shelter)
			var trails: PackedByteArray = _trails.get(key, PackedByteArray())
			if not trails.is_empty() and trails.decode_u32(0) == tag:
				_mark_trails(opaque, trails)
			var plants: PackedByteArray = _meadow.get(key, PackedByteArray())
			if not plants.is_empty() and plants.decode_u32(0) == tag:
				roots.append_array(plants.slice(6))
		var light := path.get_base_dir().get_base_dir().path_join("light").path_join(path.get_file().get_basename() + ".evl")
		var samples := _light_samples(light, solid, data.decode_u32(data.size() - 4), fixtures)
		if not samples.is_empty():
			opaque[Mesh.ARRAY_CUSTOM1] = samples
	return [opaque, _batch(raw, solid * STRIDE, glass)]


# The last four bytes of the original zlib stream identify the geometry.
# Old, missing or partial optional light fields fall back to the source atlas.
func _light_samples(path: String, vertices: int, tile_tag: int, fixtures: Array[Vector4]) -> PackedByteArray:
	if not FileAccess.file_exists(path):
		return PackedByteArray()
	var f := FileAccess.open(path, FileAccess.READ)
	if not f or f.get_length() < 24 or f.get_length() > vertices * 4 + 65536:
		return PackedByteArray()
	if f.get_32() != 0x324c5645 or f.get_32() != vertices or f.get_32() != tile_tag:
		return PackedByteArray()
	var count := f.get_32()
	if count > 8192 or f.get_length() < 24 + count * 4:
		return PackedByteArray()
	var anchors := f.get_buffer(count * 4)
	var raw := f.get_buffer(f.get_length() - f.get_position()).decompress(vertices * 4, FileAccess.COMPRESSION_DEFLATE)
	if raw.size() != vertices * 4:
		return PackedByteArray()
	for i in range(0, anchors.size(), 4):
		if anchors[i] < 32 and anchors[i + 2] < 32 and anchors[i + 3] in [1, 2, 3, 5, 6, 7]:
			fixtures.append(Vector4(anchors[i] + .5, anchors[i + 1] - 15.5, anchors[i + 2] + .5, anchors[i + 3]))
	return raw


func _batch(raw: PackedByteArray, start: int, n: int) -> Array:
	if n == 0:
		return []
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	# Decode contiguous float streams in native code with a fixed packed-array type.
	var pos := _positions_header.duplicate()
	pos.encode_u32(4, n)
	pos.append_array(raw.slice(start, start + n * 12))
	arrays[Mesh.ARRAY_VERTEX] = bytes_to_var(pos)
	start += n * 12
	var uv := _uv_header.duplicate()
	uv.encode_u32(4, n)
	uv.append_array(raw.slice(start, start + n * 8))
	arrays[Mesh.ARRAY_TEX_UV] = bytes_to_var(uv)
	start += n * 8
	arrays[Mesh.ARRAY_CUSTOM0] = raw.slice(start, start + n * 4)
	arrays[Mesh.ARRAY_INDEX] = _indices.slice(0, n / 4 * 6)
	return arrays

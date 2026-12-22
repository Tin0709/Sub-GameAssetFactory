## EVG1 stores two quad batches per sector in local X/Z and Minecraft world Y.
## No Godot objects or executable variants are read from the map.
extends RefCounted

const MAX_VERTICES := 1048576
const STRIDE := 24
var _indices := PackedInt32Array()
var _positions_header := var_to_bytes(PackedVector3Array())
var _uv_header := var_to_bytes(PackedVector2Array())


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


func read_tile(path: String) -> Array:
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
	return [_batch(raw, 0, solid), _batch(raw, solid * STRIDE, glass)]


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


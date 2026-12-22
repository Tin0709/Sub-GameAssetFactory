## One ID per connected crown and its trunk, even across streamed sectors.
## CPU probes see the same IDs as the vertex stream. Shadows and collision
## keep the original tree. Missing or stale records leave the old cue intact.
extends RefCounted

const SIZE := 256
const HOLD := .18
const HIDE := .13
const RETURN := .28

class Sector:
	var base: int
	var ceiling: int
	var data: PackedByteArray

var path := ""
var offsets: Dictionary[Vector2i, int] = {}
var sectors: Dictionary[Vector2i, Sector] = {}
var enabled := true
var fades: Dictionary[int, float] = {}
var _linger: Dictionary[int, float] = {}
var _texture: ImageTexture
var _weights := PackedByteArray()
var _materials: Array[ShaderMaterial] = []
var _showing := false
var _last := Vector3.INF
var _axis := Vector3.ZERO
var _hits: Dictionary[int, int] = {}
var _range := 0.
var _lead := Vector3.ZERO


func setup(source: String, solids: Array[ShaderMaterial], stencil: ShaderMaterial) -> void:
	if not FileAccess.file_exists(source):
		return
	var file := FileAccess.open(source, FileAccess.READ)
	if not file or file.get_length() < 22 or file.get_buffer(4).get_string_from_ascii() != "EVF2":
		return
	var index: Dictionary[Vector2i, int] = {}
	var end := file.get_length()
	while file.get_position() < end:
		if file.get_position() + 18 > end:
			return
		var head := file.get_buffer(18)
		var key := Vector2i(head.decode_s16(0), head.decode_s16(2))
		var c := head.decode_u32(10)
		var g := head.decode_u32(14)
		if index.has(key) or head[9] == 0 or head[8] + head[9] > 240 or c == 0 or g == 0:
			return
		if c > 524288 or g > 4194304 or file.get_position() + c + g > end:
			return
		index[key] = file.get_position() - 14
		file.seek(file.get_position() + c + g)
	path = source
	offsets = index
	_weights.resize(SIZE * SIZE)
	_texture = ImageTexture.create_from_image(Image.create_from_data(SIZE, SIZE, false, Image.FORMAT_R8, _weights))
	_materials.assign([solids[0], solids[2]])
	if stencil:
		_materials.append(stencil)
	for mat in _materials:
		mat.set_shader_parameter("tree_fades", _texture)


# Worker reads only immutable offsets. Never share a cursor between jobs.
func decode(key: Vector2i, tag: int, batch: Array, reader: RefCounted) -> Sector:
	if not offsets.has(key) or batch.is_empty():
		return null
	var file := FileAccess.open(path, FileAccess.READ)
	if not file:
		return null
	file.seek(offsets[key])
	if file.get_32() != tag:
		return null
	var sector := Sector.new()
	sector.base = file.get_8() - 16
	var layers := file.get_8()
	sector.ceiling = sector.base + layers
	var c := file.get_32()
	var g := file.get_32()
	var n: int = batch[Mesh.ARRAY_VERTEX].size()
	sector.data = file.get_buffer(c).decompress(layers * 2048, FileAccess.COMPRESSION_DEFLATE)
	var attrib := file.get_buffer(g).decompress(n * 4 + 4096 * 24, FileAccess.COMPRESSION_DEFLATE)
	if sector.data.size() != layers * 2048 or attrib.size() < n * 4:
		return null
	# Extra faces reconstruct the ground under solid trunks. Preserve
	# existing quad indices (door & grass references) and all light data.
	var extra := attrib.size() - n * 4
	if extra > 0:
		if extra % 96 != 0:
			return null
		var vertices := extra / 24
		var caps: Array = reader._batch(attrib, n * 4, vertices)
		for slot in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_CUSTOM0]:
			batch[slot].append_array(caps[slot])
		if batch[Mesh.ARRAY_CUSTOM1] != null:
			batch[Mesh.ARRAY_CUSTOM1].resize((n + vertices) * 4)
		batch[Mesh.ARRAY_INDEX] = reader._indices.slice(0, (n + vertices) / 4 * 6)
		attrib.resize(n * 4)
		attrib.resize((n + vertices) * 4)
	batch[Mesh.ARRAY_CUSTOM2] = attrib
	return sector


func register(key: Vector2i, sector: Sector) -> void:
	if sector:
		sectors[key] = sector
		_last = Vector3.INF


func retire(key: Vector2i) -> void:
	if sectors.erase(key):
		_last = Vector3.INF


func _trace(origin: Vector3, axis: Vector3, distance: float, score: int) -> void:
	var previous := Vector2i(9999, 9999)
	var sector: Sector
	var p := origin + axis * .38
	var step := axis * .42
	var last_id := 0
	for i in range(ceili(distance / .42)):
		var x := floori(p.x)
		var z := floori(p.z)
		var y := floori(p.y)
		p += step
		var key := Vector2i(x >> 5, z >> 5)
		if key != previous:
			previous = key
			sector = sectors.get(key)
		if not sector or y < sector.base or y >= sector.ceiling:
			continue
		var id := sector.data.decode_u16(((y - sector.base) << 11) + ((z & 31) << 6) + ((x & 31) << 1))
		if id and id != last_id:
			_hits[id] = _hits.get(id, 0) + score
			last_id = id


func update(feet: Vector3, camera: Camera3D, playing: bool, delta: float, velocity: Vector3) -> void:
	if not _texture:
		return
	var active := enabled and playing and camera.projection == Camera3D.PROJECTION_ORTHOGONAL
	if not active:
		if _showing:
			for mat in _materials:
				mat.set_shader_parameter("tree_groups", false)
			_showing = false
			fades.clear()
			_linger.clear()
			_hits.clear()
			_weights.fill(0)
			_last = Vector3.INF
		return
	var axis := camera.global_basis.z
	var distance := (camera.global_position - feet).dot(axis) - camera.near
	var lead := (Vector3(velocity.x, 0., velocity.z) * .115).limit_length(.78)
	var dirty := false
	if not _showing:
		_showing = true
		for mat in _materials:
			mat.set_shader_parameter("tree_groups", true)
		dirty = true
	if (feet.distance_squared_to(_last) > .0004 or not axis.is_equal_approx(_axis)
			or absf(_range - distance) > .1 or lead.distance_squared_to(_lead) > .0004):
		_lead = lead
		_last = feet
		_axis = axis
		_range = distance
		_hits.clear()
		# A central face or chest hit is decisive. Require more than a
		# single grazing sample at a shoulder to avoid a popping skyline.
		var side := camera.global_basis.x * .32
		_trace(feet + Vector3.UP * 1.63, axis, distance, 2)
		_trace(feet + Vector3.UP, axis, distance, 2)
		_trace(feet + Vector3.UP * .4, axis, distance, 1)
		_trace(feet + Vector3.UP * 1.35 + side, axis, distance, 1)
		_trace(feet + Vector3.UP * 1.35 - side, axis, distance, 1)
		# Start a close trunk fade just before the runner's face reaches
		# the obstruction. Do not predict distant crowns or a vertical jump.
		if lead.length_squared() > .01:
			_trace(feet + lead + Vector3.UP * 1.58, axis, minf(7., distance), 2)
			_trace(feet + lead + Vector3.UP * .92, axis, minf(7., distance), 2)
	for id in _hits:
		if _hits[id] >= 2 or fades.has(id):
			_linger[id] = HOLD
			if not fades.has(id):
				fades[id] = 0.
	for id: int in fades.keys():
		var hide := _linger[id] > 0.
		_linger[id] -= delta
		var amount := move_toward(fades[id], 1. if hide else 0., delta / (HIDE if hide else RETURN))
		if amount != fades[id]:
			dirty = true
			fades[id] = amount
			_weights[id] = roundi(smoothstep(0., 1., amount) * 255.)
		if amount <= 0.:
			fades.erase(id)
			_linger.erase(id)
	if dirty:
		_texture.update(Image.create_from_data(SIZE, SIZE, false, Image.FORMAT_R8, _weights))

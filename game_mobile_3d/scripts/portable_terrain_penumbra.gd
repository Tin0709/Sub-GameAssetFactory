extends RefCounted
## Adds back a bounded amount of diffuse sunlight at calibrated stone shadow edges.

const INCLUDE := "res://materials/world_map_portable_penumbra.gdshaderinc"
const MIST_BASE := &"gaf_mist_base"

var _lookup: ImageTexture
var _atlas: Texture2DArray
var _keys: PackedVector3Array
var _hours: Vector2
var _origin: Vector3i
var _span: Vector3i
var _offset: Vector3
var _sampling: Vector3
var _receivers: Array[ShaderMaterial] = []
var _native: Dictionary[ShaderMaterial, Shader] = {}
var _variants: Dictionary[Shader, Shader] = {}
var _last_direction := Vector3.ZERO
var _last_mix := Vector3.ZERO
var _last_gain := 0.0

func load_field(path: String, layout: String, terrain_materials: Array) -> bool:
	if (path.is_empty() or RenderingServer.get_current_rendering_method() != &"mobile"
			or RenderingServer.get_rendering_device() == null
			or ProjectSettings.get_setting_with_override("rendering/shading/overrides/force_vertex_shading")
			or not ResourceLoader.exists(path)):
		return false
	var field := ResourceLoader.load(path)
	if field == null:
		return false
	var hash: String = field.get_meta(&"layout_sha256", "")
	if hash.length() != 64 or FileAccess.get_sha256(layout) != hash:
		return false

	var keys: PackedVector3Array = field.get_meta(&"direction_keys", PackedVector3Array())
	var hours: Vector2 = field.get_meta(&"hour_limits", Vector2.ZERO)
	var origin: Vector3i = field.get_meta(&"origin", Vector3i.ZERO)
	var span: Vector3i = field.get_meta(&"span", Vector3i.ZERO)
	var offset: Vector3 = field.get_meta(&"offset", Vector3.ZERO)
	var sampling: Vector3 = field.get_meta(&"sampling", Vector3.ZERO)
	var size: Vector2i = field.get_meta(&"atlas_size", Vector2i.ZERO)
	var index: PackedByteArray = field.get_meta(&"index", PackedByteArray())
	var layers: PackedByteArray = field.get_meta(&"layers", PackedByteArray())
	if (keys.size() < 2 or keys.size() > 8 or not hours.is_finite() or hours.x < 0.
			or hours.x >= hours.y or hours.y > 24. or not offset.is_finite() or not sampling.is_finite()
			or sampling.x <= 0. or sampling.x > .24 or sampling.y < 2. or sampling.y > 64.
			or sampling.z < 1. or fmod(sampling.y, 1.) != 0. or fmod(sampling.z, 1.) != 0.
			or span.x < 1 or span.y < 1 or span.z < 1 or span.x > 128 or span.y > 32 or span.z > 128
			or size.x < 1 or size.y < 1 or size.x > 512 or size.y > 512):
		return false
	var tile := int(sampling.y) + 2
	if size.x != int(sampling.z) * tile or size.y % tile != 0:
		return false
	for i in keys.size():
		if not keys[i].is_finite() or not keys[i].is_normalized():
			return false
		if i > 0 and keys[i - 1].y >= keys[i].y:
			return false

	var index_height := span.y * span.z * 5
	var layer_bytes := size.x * size.y
	if index_height > 2048 or index.size() != span.x * index_height * 4 or layers.size() != layer_bytes * keys.size():
		return false
	var tile_count := int(sampling.z) * (size.y / float(tile))
	for address in range(0, index.size(), 4):
		var id := index.decode_float(address)
		if not is_finite(id) or id < 0. or id > tile_count or fmod(id, 1.) != 0.:
			return false

	for row: Array in terrain_materials:
		var material := row[3] as ShaderMaterial
		if material != null and not _receivers.has(material) and int(material.get_shader_parameter(&"ground_grade")) == 3:
			_receivers.append(material)
	if _receivers.is_empty():
		return false

	var images: Array[Image] = []
	for i in keys.size():
		images.append(Image.create_from_data(size.x, size.y, false, Image.FORMAT_R8,
			layers.slice(i * layer_bytes, (i + 1) * layer_bytes)))
	var atlas := Texture2DArray.new()
	if atlas.create_from_images(images) != OK:
		return false
	_atlas = atlas
	_lookup = ImageTexture.create_from_image(Image.create_from_data(span.x, index_height, false, Image.FORMAT_RF, index))
	_keys = keys
	_hours = hours
	_origin = origin
	_span = span
	_offset = offset
	_sampling = sampling
	return true

func supports_hour(hour: float) -> bool:
	return hour > _hours.x and hour < _hours.y

func prepare_shaders(bases: Array[Shader], mist: Node) -> void:
	for base in bases:
		var variant := _variant(base)
		if variant == null:
			continue
		variant.get_rid()
		if is_instance_valid(mist):
			mist.material_variant(variant).get_rid()


func sync(direction: Vector3, gain: float, mist: Node) -> void:
	if gain <= 0.:
		restore(mist)
		return
	var orbit := _last_mix if direction == _last_direction else _project_direction(direction)
	if orbit.z <= 0.:
		restore(mist)
		return
	var changed := direction != _last_direction or gain != _last_gain
	for material in _receivers:
		var shader := material.shader
		var base := _base(shader)
		var native: Shader = _native.get(material)
		var needs_binding: bool = native == null or _variants.get(native) != base
		if needs_binding:
			_native.erase(material)
			var variant := _variant(base)
			if variant == null:
				continue
			_native[material] = base
			material.shader = mist.material_variant(variant) if shader != base and is_instance_valid(mist) else variant
			material.set_shader_parameter(&"penumbra_lookup", _lookup)
			material.set_shader_parameter(&"penumbra_layers", _atlas)
			material.set_shader_parameter(&"penumbra_cell_origin", _origin)
			material.set_shader_parameter(&"penumbra_cell_offset", _offset)
			material.set_shader_parameter(&"penumbra_span", _span)
		if changed or needs_binding:
			material.set_shader_parameter(&"penumbra_sun_direction", direction)
			material.set_shader_parameter(&"penumbra_orbit", orbit)
			material.set_shader_parameter(&"penumbra_profile", Vector4(gain, _sampling.x, _sampling.y, _sampling.z))
	_last_direction = direction
	_last_mix = orbit
	_last_gain = gain

func restore(mist: Node) -> void:
	for material in _native:
		var base := _base(material.shader)
		var native := _native[material]
		if _variants.get(native) == base:
			material.shader = mist.material_variant(native) if material.shader != base and is_instance_valid(mist) else native
	_native.clear()

func _variant(base: Shader) -> Shader:
	if base == null:
		return null
	if _variants.has(base):
		return _variants[base]
	var source := base.code
	if (not source.contains("varying vec3 surface_world;") or not source.contains("uniform float native_specular")
			or source.contains("#define GAF_WORLD_DIRECT_CLOUD") or source.contains("void light(")):
		_variants[base] = null
		return null
	if ProjectSettings.get_setting_with_override("rendering/shading/overrides/force_lambert_over_burley"):
		source = source.replace("shader_type spatial;", "shader_type spatial;\n#define GAF_PENUMBRA_LAMBERT")
	var shader := Shader.new()
	shader.code = source + "\n#include \"%s\"\n" % INCLUDE
	_variants[base] = shader
	return shader

static func _base(shader: Shader) -> Shader:
	return shader.get_meta(MIST_BASE, shader) if shader != null else null

func _project_direction(direction: Vector3) -> Vector3:
	var best_cosine := -1.0
	var best_layer := 0
	var best_blend := 0.0
	for i in _keys.size() - 1:
		var segment := _keys[i + 1] - _keys[i]
		var weight := clampf((direction - _keys[i]).dot(segment) / maxf(segment.length_squared(), .00001), 0., 1.)
		var cosine := direction.dot(_keys[i].lerp(_keys[i + 1], weight).normalized())
		if cosine > best_cosine:
			best_cosine = cosine
			best_layer = i
			best_blend = weight
	var track := best_layer + best_blend
	var last := float(_keys.size() - 1)
	var edge := smoothstep(0., .37, track) * (1. - smoothstep(last - .37, last, track))
	return Vector3(best_layer, best_blend, edge * smoothstep(.9995, .99992, best_cosine))

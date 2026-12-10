extends RefCounted
## Shared radiance recipe for the ambient sky and its baked lighting data.

const FIELD := preload("res://materials/world_map_ambient.gdshader")
const RADIANCE_SIZE := Sky.RADIANCE_SIZE_32
const PROCESS_MODE := Sky.PROCESS_MODE_QUALITY
const VERTICAL := Vector3(.15, .25, .45)
const HORIZONTAL := .18

static var _identity := ""

static func create_sky() -> Sky:
	var material := ShaderMaterial.new()
	material.shader = FIELD
	var sky := Sky.new()
	sky.sky_material = material
	sky.radiance_size = RADIANCE_SIZE
	sky.process_mode = PROCESS_MODE
	return sky

static func update_sky(material: ShaderMaterial, color: Color, energy: float) -> void:
	# At full sky contribution Mobile takes ambient energy from this linear radiance.
	var linear := color.srgb_to_linear()
	var mean := Vector3(linear.r, linear.g, linear.b) * energy
	material.set_shader_parameter(&"center", mean)
	material.set_shader_parameter(&"vertical", mean * VERTICAL)
	material.set_shader_parameter(&"horizontal", mean * HORIZONTAL)

static func identity() -> String:
	if _identity.is_empty():
		# Change this version if the color conversion or energy convention changes.
		var shader_hash := FIELD.code.replace("\r\n", "\n").sha256_text()
		var recipe := ["gaf-linear-ambient/v1", RADIANCE_SIZE, PROCESS_MODE, VERTICAL, HORIZONTAL, shader_hash]
		var hashing := HashingContext.new()
		hashing.start(HashingContext.HASH_SHA256)
		hashing.update(var_to_bytes(recipe))
		_identity = "gaf-ambient:" + hashing.finish().hex_encode()
	return _identity

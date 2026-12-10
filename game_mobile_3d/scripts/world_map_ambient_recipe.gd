extends RefCounted
## Shared radiance recipe for the ambient sky and its baked lighting data.

const FIELD := preload("res://materials/world_map_ambient.gdshader")
const RADIANCE_SIZE := Sky.RADIANCE_SIZE_32
const PROCESS_MODE := Sky.PROCESS_MODE_QUALITY
const VERTICAL := Vector3(.15, .25, .45)
const HORIZONTAL := .18
const LEGACY_RECIPE := "gaf-ambient:02abba37f400ff6fb2c3d09685308e763c8729d77acca3993ef18b88c2860910"
const LEGACY_SHADER := "f228a2ed45bc1908ea1d12479524f4ad8d0f266b4f3402e2046a506365924745"
const LEGACY_SCRIPTS := [
	"f7019665e073ecb90836611667217e68538559f34ba2e396ea750b30bd100de0",
	"1bf7cd898519fb678fdb549b85a79c612a3a8d77b7234cab0a39f595fff97d49",
]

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

static func matches(saved: Variant) -> bool:
	if not saved is String or saved.is_empty():
		return false
	var current := identity()
	if saved == current:
		return true
	# The former inline recipe and its first extraction produce the same sky.
	var parts: PackedStringArray = saved.split(":", false, 2)
	return current == LEGACY_RECIPE and parts.size() == 2 \
		and parts[0] in LEGACY_SCRIPTS and parts[1] == LEGACY_SHADER

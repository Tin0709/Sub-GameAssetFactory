extends Node
## Original diffuse fill, not spatial GI. Owns only this map's sky bindings.
const FIELD = preload("res://materials/world_map_ambient.gdshader")
const OWNED := ["sky", "ambient_light_source", "ambient_light_sky_contribution", "reflected_light_source"]
var level: Node3D
var enabled := true
var _environment: Environment
var _previous: Dictionary = {}
var _applied: Dictionary = {}
var _sky: Sky
var _material: ShaderMaterial
var _color := Color(-1, -1, -1)
var _energy := -1.0

func setup(world: Node3D) -> void:
	level = world
	refresh()

func available() -> bool:
	return RenderingServer.get_current_rendering_method() == "mobile" \
		and RenderingServer.get_rendering_device() != null \
		and not ProjectSettings.get_setting("rendering/lights_and_shadows/use_physical_light_units", false)

func is_active() -> bool:
	return _environment != null

func diffuse_sky_center(environment: Environment) -> Vector3:
	if environment == null or environment != _environment or environment.sky != _sky \
			or environment.ambient_light_source != Environment.AMBIENT_SOURCE_SKY \
			or not is_equal_approx(environment.ambient_light_sky_contribution, 1.):
		return Vector3.ZERO
	var linear := environment.ambient_light_color.srgb_to_linear()
	var center := Vector3(linear.r, linear.g, linear.b) * environment.ambient_light_energy
	return center if center.is_finite() else Vector3.ZERO

func set_enabled(value: bool) -> void:
	enabled = value
	refresh()

func _supported_background(environment: Environment) -> bool:
	# Sky baking has its own background-energy pathway. Only the calibrated
	# non-physical, unit-energy configuration is supported; others retain COLOR.
	return environment.background_mode in [Environment.BG_COLOR, Environment.BG_CLEAR_COLOR] \
		and is_equal_approx(environment.background_energy_multiplier, 1.0)

func _eligible(environment: Environment) -> bool:
	# A visible/foreign sky or ambient reflections need their own lighting model.
	return environment != null and environment.sky == null \
		and _supported_background(environment) \
		and environment.ambient_light_source == Environment.AMBIENT_SOURCE_COLOR \
		and environment.reflected_light_source in [Environment.REFLECTION_SOURCE_SKY, Environment.REFLECTION_SOURCE_DISABLED]

func _update_field() -> void:
	var color := _environment.ambient_light_color
	var energy := _environment.ambient_light_energy
	if color == _color and energy == _energy: return
	_color = color
	_energy = energy
	# Full sky contribution bypasses Environment ambient energy in Mobile.
	# Bake that energy into the original linear radiance, not into display RGB.
	var mean := diffuse_sky_center(_environment)
	_material.set_shader_parameter("center", mean)
	_material.set_shader_parameter("vertical", mean * Vector3(0.15, 0.25, 0.45))
	_material.set_shader_parameter("horizontal", mean * 0.18)

func refresh() -> void:
	var candidate: Environment
	if enabled and available() and is_instance_valid(level) and level.look != null and level.look.stage == 2:
		var world_environment: WorldEnvironment = level.get_node("WorldEnvironment")
		var camera: Camera3D = level.get_viewport().get_camera_3d()
		# Camera exposure also scales the sky-bake pathway. Keep the existing
		# constant fill when an uncalibrated exposure owner is present.
		if world_environment.camera_attributes == null and (camera == null or camera.attributes == null):
			candidate = world_environment.environment
	if candidate != _environment: _restore()
	if candidate == null: return
	if _environment != null:
		# Another owner can replace bindings without being overwritten on teardown.
		for field: String in OWNED:
			if _environment.get(field) != _applied[field]:
				_restore()
				return
		if not _supported_background(candidate):
			_restore()
			return
	else:
		if not _eligible(candidate): return
		if _sky == null:
			_material = ShaderMaterial.new()
			_material.shader = FIELD
			_sky = Sky.new()
			_sky.sky_material = _material
			_sky.radiance_size = Sky.RADIANCE_SIZE_32
			_sky.process_mode = Sky.PROCESS_MODE_QUALITY
		_environment = candidate
		for field: String in OWNED: _previous[field] = candidate.get(field)
		_applied = {
			"sky": _sky,
			"ambient_light_source": Environment.AMBIENT_SOURCE_SKY,
			"ambient_light_sky_contribution": 1.0,
			"reflected_light_source": Environment.REFLECTION_SOURCE_DISABLED,
		}
		for field: String in OWNED: candidate.set(field, _applied[field])
	_update_field()

func _restore() -> void:
	if _environment == null: return
	for field: String in OWNED:
		if _environment.get(field) == _applied[field]:
			_environment.set(field, _previous[field])
	_environment = null
	_previous.clear()
	_applied.clear()

func _process(_delta: float) -> void:
	refresh()

func _exit_tree() -> void:
	_restore()

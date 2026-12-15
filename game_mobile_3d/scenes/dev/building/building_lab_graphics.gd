extends Node

const WorldLook = preload("res://scripts/world_map_look.gd")
const WorldShowcase = preload("res://scripts/world_map_showcase.gd")
const DirectionalAmbient = preload("res://scripts/world_map_ambient.gd")
const ForestAtmosphere = preload("res://scripts/world_map_forest_atmosphere.gd")
const RenderSettings = preload("res://scripts/biome_render_settings.gd")
const FOREST_PROFILE = preload("res://assets/graphics/biomes/forest_reference.tres")
const NOON := 12.0
const LUMA := Vector3(0.2126, 0.7152, 0.0722)

var _world: WorldEnvironment
var _viewport: Viewport
var _gameplay: Environment
var _fog_range: Vector2
var _inspection: Environment
var _compositor: Compositor
var _bloom: CompositorEffect
var _previous_compositor: Compositor
var _previous_msaa: Viewport.MSAA
var _previous_hdr := false
var _owns_shadow_atlas := false


func setup(world: WorldEnvironment, sun: DirectionalLight3D) -> void:
	_world = world
	_viewport = world.get_viewport()
	_previous_compositor = world.compositor
	_previous_msaa = _viewport.msaa_3d
	_previous_hdr = _viewport.use_hdr_2d

	var preset = WorldLook.PRESET
	_gameplay = preset.environment.duplicate()
	for property: String in preset.sun_settings:
		sun.set(property, preset.sun_settings[property])
	for property: String in WorldLook.BALANCED_DAY_PALETTE:
		_gameplay.set(property, WorldLook.BALANCED_DAY_PALETTE[property])
	for property: String in WorldLook.ATMOSPHERE_FOG:
		_gameplay.set(property, WorldLook.ATMOSPHERE_FOG[property])
	_gameplay.background_color = WorldLook.ATMOSPHERE_BACKDROP

	_inspection = _gameplay.duplicate()
	_inspection.ambient_light_color = Color(0.69, 0.75, 0.83)
	_inspection.ambient_light_energy = 0.41
	_inspection.fog_enabled = false
	_inspection.glow_enabled = false

	var forest := ForestAtmosphere.new(FOREST_PROFILE.atmosphere_reference_path,
		FOREST_PROFILE.atmosphere_reference_sha256)
	var phase := forest.sample(NOON)
	if not phase.is_empty():
		_apply_forest_noon(sun, phase)

	_fog_range = Vector2(_gameplay.fog_depth_begin, _gameplay.fog_depth_end)
	var device := RenderingServer.get_rendering_device()
	if device != null and RenderingServer.get_current_rendering_method() == "mobile":
		sun.shadow_blur = WorldLook.REVIEW_SHADOW_BLUR
		sun.shadow_normal_bias = WorldLook.REVIEW_SHADOW_NORMAL_BIAS
		var usage := RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT | RenderingDevice.TEXTURE_USAGE_DEPTH_STENCIL_ATTACHMENT_BIT
		var depth_16bit := device.texture_is_format_supported_for_usage(RenderingDevice.DATA_FORMAT_D16_UNORM, usage)
		RenderingServer.directional_shadow_atlas_set_size(preset.shadow_atlas_size, depth_16bit or preset.shadow_16bit)
		RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH)
		_owns_shadow_atlas = true

		if not ProjectSettings.get_setting("rendering/lights_and_shadows/use_physical_light_units", false):
			_gameplay.sky = DirectionalAmbient.create_sky()
			DirectionalAmbient.update_sky(_gameplay.sky.sky_material, _gameplay.ambient_light_color, _gameplay.ambient_light_energy)
			_gameplay.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
			_gameplay.ambient_light_sky_contribution = 1.0
			_gameplay.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED

		var hdr_usage := RenderingDevice.TEXTURE_USAGE_COLOR_ATTACHMENT_BIT | RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT
		if forest.available() and device.texture_is_format_supported_for_usage(RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT, hdr_usage):
			_bloom = WorldLook.LOCAL_EXPOSURE.new()
			_bloom.set_review_strength(WorldShowcase.LOCAL_EXPOSURE_STRENGTH)
			_bloom.set_coherent_bloom_source(true)
			_bloom.set_bloom_local_response(WorldShowcase.DEFAULT_BLOOM_LOCAL_RESPONSE)
			_bloom.set_air_bloom(true)
			_compositor = Compositor.new()
			var effects: Array[CompositorEffect] = []
			if _previous_compositor != null:
				effects.assign(_previous_compositor.compositor_effects)
			effects.append(_bloom)
			_compositor.compositor_effects = effects

	set_detail(false)


func _apply_forest_noon(sun: DirectionalLight3D, phase: Dictionary) -> void:
	var ambient := _gameplay.ambient_light_color.srgb_to_linear()
	var source := Vector3(ambient.r, ambient.g, ambient.b)
	var tint: Vector3 = source * phase.ambient_tint * WorldShowcase.NOON_SKY_TINT
	tint *= source.dot(LUMA) / maxf(tint.dot(LUMA), 0.000001)
	var sky_peak := maxf(1.0, tint[tint.max_axis_index()])
	_gameplay.ambient_light_color = Color(tint.x / sky_peak, tint.y / sky_peak, tint.z / sky_peak).linear_to_srgb()
	_gameplay.ambient_light_energy *= float(phase.ambient_energy_scale) * sky_peak * FOREST_PROFILE.ambient_hour_scale(NOON)
	_gameplay.ambient_light_color = FOREST_PROFILE.tint_ambient(NOON, _gameplay.ambient_light_color)

	var key := WorldLook.DAYLIGHT_POCKET_SUN_COLOR.srgb_to_linear()
	var rgb: Vector3 = Vector3(key.r, key.g, key.b) * phase.key_color_scale
	var key_peak := maxf(1.0, rgb[rgb.max_axis_index()])
	sun.light_color = Color(rgb.x / key_peak, rgb.y / key_peak, rgb.z / key_peak).linear_to_srgb()
	sun.light_energy = WorldLook.DAYLIGHT_POCKET_SUN_ENERGY * float(phase.key_scale) * key_peak \
		* WorldShowcase.noon_direct_scale(NOON) * FOREST_PROFILE.surface_sun_scale(NOON)

	var fog: Vector3 = phase.fog_color
	# This is WorldMap's depth-fog fallback. It works with all of the lab's imported materials.
	RenderSettings.apply_depth_fog(_gameplay, Color(fog.x, fog.y, fog.z), phase.fog_opacity, phase.fog_begin, phase.fog_end)
	_gameplay.fog_depth_curve = WorldShowcase.FOREST_FOG_DEPTH_CURVE
	RenderSettings.apply_grade(_gameplay, phase.contrast_scale, phase.saturation_scale)
	RenderSettings.apply_bloom(_gameplay, true, _gameplay.glow_intensity * phase.glow_scale,
		_gameplay.glow_bloom * phase.bloom_scale, WorldShowcase.FOREST_GLOW_THRESHOLD)


# WorldMap keeps its camera at a fixed distance. Ignore extra lab camera travel
# so zooming out does not move the whole site behind the fog bank.
func set_camera_pullback(meters: float) -> void:
	var start := _fog_range.x + meters
	if is_equal_approx(_gameplay.fog_depth_begin, start):
		return
	_gameplay.fog_depth_end = _fog_range.y + meters
	_gameplay.fog_depth_begin = start


func set_detail(enabled: bool) -> void:
	_world.environment = _inspection if enabled else _gameplay
	_viewport.msaa_3d = Viewport.MSAA_4X if enabled else Viewport.MSAA_2X
	var use_bloom := not enabled and _bloom != null
	_viewport.use_hdr_2d = _previous_hdr or use_bloom
	_world.compositor = _compositor if use_bloom else _previous_compositor
	_gameplay.glow_enabled = not use_bloom
	set_process(use_bloom)


func _process(_delta: float) -> void:
	if _bloom.failure().is_empty():
		return
	push_warning("Building Lab is using Environment glow: " + _bloom.failure())
	_release_bloom()
	set_detail(false)


func _release_bloom() -> void:
	if _bloom == null:
		return
	var effect := _bloom
	effect.enabled = false
	_bloom = null
	RenderingServer.call_on_render_thread(effect.release_on_render_thread)


func _exit_tree() -> void:
	_release_bloom()
	if is_instance_valid(_world) and _world.compositor == _compositor:
		_world.compositor = _previous_compositor
	_viewport.msaa_3d = _previous_msaa
	_viewport.use_hdr_2d = _previous_hdr
	if _owns_shadow_atlas:
		const SHADOW_SETTINGS := "rendering/lights_and_shadows/directional_shadow/"
		RenderingServer.directional_shadow_atlas_set_size(
			int(ProjectSettings.get_setting_with_override(SHADOW_SETTINGS + "size")),
			bool(ProjectSettings.get_setting_with_override(SHADOW_SETTINGS + "16_bits")))
		RenderingServer.directional_soft_shadow_filter_set_quality(
			int(ProjectSettings.get_setting_with_override(SHADOW_SETTINGS + "soft_shadow_filter_quality")) as RenderingServer.ShadowQuality)


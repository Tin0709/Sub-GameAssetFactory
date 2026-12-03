extends Node
## Bind the current portable woodland art recipe to the new map's cameras.
## Map-specific lighting fields from WorldMap belong to the original terrain.

const PROFILE = preload("res://assets/graphics/biomes/humid_woodland.tres")
const Tone = preload("res://scripts/world_map_showcase_palette.gd")
const Settings = preload("res://scripts/biome_render_settings.gd")
const DayNight = preload("res://scripts/biome_day_night.gd")
const LocalExposure = preload("res://scripts/world_map_local_exposure.gd")

var _palette := Tone.new()
var _noon := _palette.sample(12.)
var _sun: DirectionalLight3D
var _environment: Environment
var _camera: Camera3D
var _finish: LocalExposure
var _phase: Dictionary
var _finish_weight := 0.0


func setup(sun: DirectionalLight3D, world: WorldEnvironment, camera: Camera3D) -> void:
	_sun = sun
	_environment = world.environment.duplicate() as Environment
	world.environment = _environment
	_camera = camera
	set_process(false)
	if RenderingServer.get_current_rendering_method() == "mobile" and RenderingServer.get_rendering_device() != null:
		_finish = LocalExposure.new()
		_finish.set_coherent_bloom_source(true)
		var compositor := Compositor.new()
		compositor.compositor_effects = [_finish]
		camera.compositor = compositor


func apply_hour(hour: float) -> void:
	var phase := hour / 24.
	_phase = _palette.sample(hour, {}, true)
	Settings.apply_lighting(_sun, _environment, _phase, _noon, PROFILE.noon_sun_rotation,
		PROFILE.noon_sun_color, PROFILE.noon_sun_energy, PROFILE.noon_ambient_color, PROFILE.noon_ambient_energy)
	var shadow_shape := clampf(DayNight.sample_curve(PROFILE.day_shadow_shape_by_hour, phase, 0.), 0., 1.)
	_sun.shadow_blur = PROFILE.shadow_blur * PROFILE.shadow_edge_blur_hour_scale(hour) * (1. + PROFILE.day_shadow_blur_gain * shadow_shape)
	_sun.shadow_opacity = lerpf(PROFILE.shadow_opacity, 1., PROFILE.day_shadow_opacity_mix * shadow_shape)
	var sky := PROFILE.noon_sky_color * Color(_phase.sky) / Color(_noon.sky)
	var fog := PROFILE.noon_fog_color * Color(_phase.fog) / Color(_noon.fog)
	var exposure := PROFILE.exposure * float(_phase.exposure) / float(_noon.exposure)
	var day_night = PROFILE.day_night
	if day_night != null:
		_sun.light_color = day_night.sample_color(day_night.sun_color, phase, _sun.light_color)
		_sun.rotation_degrees = day_night.sample_sun_rotation(_sun.rotation_degrees, phase, 1.)
		_environment.ambient_light_color = day_night.sample_color(day_night.ambient_color, phase,
			_environment.ambient_light_color)
		sky = day_night.sample_color(day_night.sky_color, phase, sky)
		fog = day_night.sample_color(day_night.fog_color, phase, fog)
		exposure = day_night.sample_curve(day_night.exposure, phase, exposure)
	_sun.light_energy *= maxf(0., DayNight.sample_curve(PROFILE.key_energy_by_hour, phase, 1.))
	_sun.light_energy *= PROFILE.surface_sun_scale(hour, 1.)
	_environment.ambient_light_energy *= PROFILE.ambient_hour_scale(hour)
	_environment.ambient_light_color = PROFILE.tint_ambient(hour, _environment.ambient_light_color, 1.)
	_environment.background_color = sky
	_environment.fog_enabled = true
	_environment.fog_mode = Environment.FOG_MODE_DEPTH
	_environment.fog_depth_curve = PROFILE.fog_depth_curve
	_environment.fog_light_energy = PROFILE.fog_light_energy
	var density := PROFILE.noon_fog_density * float(_phase.fog_amount) / float(_noon.fog_amount)
	density *= DayNight.sample_curve(PROFILE.fog_density_by_hour, phase, 1.)
	# Use the portable clear-air curve without changing this map's noon anchor.
	# This scene uses native depth fog for both GLB assets and terrain.
	var air := clampf(DayNight.sample_curve(PROFILE.essential_fog_scale_by_hour, phase, 1.),0.,1.)
	density *= lerpf(PROFILE.essential_fog_scale,1.0,air)
	Settings.apply_depth_fog(_environment, fog, clampf(density, 0., 1.),
		PROFILE.fog_depth_m.x, maxf(PROFILE.fog_depth_m.y, PROFILE.fog_depth_m.x + .1))
	_environment.tonemap_mode = PROFILE.tonemap
	_environment.tonemap_exposure = clampf(exposure, .1, 4.)
	_environment.adjustment_enabled = true
	_environment.adjustment_color_correction = PROFILE.color_correction
	Settings.apply_grade(_environment, PROFILE.contrast,
		PROFILE.saturation * float(_phase.saturation) / float(_noon.saturation))
	Settings.apply_bloom(_environment, PROFILE.glow_intensity > 0.,
		PROFILE.glow_intensity, PROFILE.glow_bloom, PROFILE.glow_hdr_threshold)
	_apply_finish(phase)


func _apply_finish(phase: float) -> void:
	if _finish == null:
		return
	_finish_weight = clampf(DayNight.sample_curve(PROFILE.adaptive_bloom_by_hour, phase, 1.), 0., 1.)
	if is_equal_approx(_finish_weight,1.0):
		_finish_weight = 1.0
	var active := PROFILE.adaptive_bloom and _finish_weight > 0. and _camera.is_current() and _finish.failure().is_empty()
	_finish.enabled = active
	set_process(false)
	if not active:
		return
	_finish.set_review_strength(PROFILE.local_exposure * _finish_weight)
	_finish.set_air_bloom(PROFILE.adaptive_bloom_gain > 0.)
	_finish.set_air_bloom_response(PROFILE.adaptive_bloom_gain * _finish_weight)
	_finish.set_bloom_local_response(PROFILE.adaptive_bloom_response)
	_finish.set_bloom_prefilter(PROFILE.adaptive_bloom_prefilter)
	_finish.set_air_bloom_spread(PROFILE.adaptive_bloom_spread)
	_finish.set_bloom_shadow_support(DayNight.sample_curve(PROFILE.adaptive_bloom_shadow_support_by_hour, phase, 0.))
	_finish.set_scene_edges(PROFILE.display_edge_strength * _finish_weight,_environment.tonemap_exposure)
	if PROFILE.adaptive_bloom_gain > 0.:
		# A fixed hour also needs a handoff when the first render finishes.
		set_process(not _transfer_glow())


func _process(_delta: float) -> void:
	if _transfer_glow():
		set_process(false)


func _transfer_glow() -> bool:
	if not _finish.enabled or not _camera.is_current() or not _finish.failure().is_empty():
		return true
	var status := _finish.snapshot()
	if status.frames <= 0 or status.bytes <= 0:
		return false
	var native_weight := 1.0-_finish_weight
	_environment.glow_enabled = PROFILE.glow_intensity > 0. and native_weight > 0.
	_environment.glow_intensity = PROFILE.glow_intensity * native_weight
	_environment.glow_bloom = PROFILE.glow_bloom * native_weight
	return true


func finish_status() -> Dictionary:
	if _finish == null:
		return {}
	var status := _finish.snapshot()
	status["active"] = _finish.enabled
	status["scene_edges_active"] = _finish.enabled and bool(status.get("scene_edges_active",false))
	status["native_glow_active"] = _environment.glow_enabled
	status["fog_density"] = _environment.fog_density
	return status


func _exit_tree() -> void:
	if _finish != null:
		_finish.enabled = false
		RenderingServer.call_on_render_thread(_finish.release_on_render_thread)

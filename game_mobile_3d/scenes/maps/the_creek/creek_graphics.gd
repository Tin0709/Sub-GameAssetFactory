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


func setup(sun: DirectionalLight3D, world: WorldEnvironment, camera: Camera3D) -> void:
	_sun = sun
	_environment = world.environment.duplicate() as Environment
	world.environment = _environment
	_camera = camera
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
	var weight := clampf(DayNight.sample_curve(PROFILE.adaptive_bloom_by_hour, phase, 1.), 0., 1.)
	var active := PROFILE.adaptive_bloom and weight > 0. and _camera.is_current() and _finish.failure().is_empty()
	_finish.enabled = active
	if not active:
		return
	_finish.set_review_strength(PROFILE.local_exposure * weight)
	_finish.set_air_bloom(PROFILE.adaptive_bloom_gain > 0.)
	_finish.set_air_bloom_response(PROFILE.adaptive_bloom_gain * weight)
	_finish.set_bloom_local_response(PROFILE.adaptive_bloom_response)
	_finish.set_bloom_prefilter(PROFILE.adaptive_bloom_prefilter)
	_finish.set_air_bloom_spread(PROFILE.adaptive_bloom_spread)
	_finish.set_bloom_shadow_support(DayNight.sample_curve(PROFILE.adaptive_bloom_shadow_support_by_hour, phase, 0.))
	var status := _finish.snapshot()
	if status.frames > 0 and status.bytes > 0 and PROFILE.adaptive_bloom_gain > 0.:
		_environment.glow_enabled = weight < 1.
		_environment.glow_intensity = PROFILE.glow_intensity * (1. - weight)
		_environment.glow_bloom = PROFILE.glow_bloom * (1. - weight)


func finish_status() -> Dictionary:
	return {} if _finish == null else _finish.snapshot()


func _exit_tree() -> void:
	if _finish != null:
		_finish.release_on_render_thread()

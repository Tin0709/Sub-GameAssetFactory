extends RefCounted
## One instance per view. All distances are metres along the camera axis.
## No scene search, global shader state, generated textures or file IO.
##
## Minimal map adapter (keep rig as a member of the owning scene)
##   const Rig = preload("res://scripts/landscape_light/light_rig.gd")
##   var rig = Rig.new(preload("res://assets/graphics/biomes/sycamore_day.tres"))
##   # Bind once when the view is ready. Only a camera is mandatory.
##   rig.bind(camera, sun, lantern)
##   rig.light(minutes, focus_world_position, room_weight)
##   # Update framing after camera changes, light after clock or room changes.
##   rig.frame(focus_world_position)
##   # Before changing cameras or leaving this map
##   rig.release()
##
## Duplicate the preset before changing it. Use overlay=true only after a
## host map has applied its own light, sky and post stack. Release before
## that host rebuilds its lighting. For a standalone map the focus height
## defines the fog plane. No lookup data from a previous map is required.
const Profile = preload("day_profile.gd")
const SkyField = preload("res://scripts/world_map_ambient_recipe.gd")
const SUN_FIELDS := [&"basis", &"light_energy", &"light_color", &"shadow_enabled", &"shadow_opacity",
	&"shadow_blur", &"shadow_bias", &"shadow_normal_bias", &"directional_shadow_max_distance",
	&"directional_shadow_fade_start", &"directional_shadow_mode"]
const GUIDE_FIELDS := [&"light_energy", &"light_color", &"omni_range", &"omni_attenuation", &"visible", &"shadow_blur", &"shadow_opacity"]
var profile: Profile
var _camera: Camera3D
var _sun: DirectionalLight3D
var _guide: OmniLight3D
var _sun_state := {}
var _guide_state := {}
var _previous: Environment
var _env: Environment
var _sky: Sky
var _depth := 0.
var contact := 0.
var _sample := {}
var _air_scale := 1.
var _shadow_floor := 0.
var _blur := 1.
# Per binding. Camera framing refreshes must not discard a lighting study's edge width.
var shadow_edge_scale := 1.
var _bindings: Array[Callable] = []

func _init(preset: Profile = null) -> void:
	profile = preset if preset and preset.schema_version == 1 else Profile.new()

## Overlay keeps an existing map's sky, exposure, actor lighting and compositor.
## Standalone owns a private Environment and can drive a map with no graphics stack.
func bind(camera: Camera3D, sun: DirectionalLight3D = null, guide: OmniLight3D = null, overlay := false) -> void:
	release()
	if not is_instance_valid(camera):return
	_camera = camera
	_sun = sun
	_guide = guide
	_previous = camera.environment
	if sun:
		for field in SUN_FIELDS:_sun_state[field] = sun.get(field)
		_shadow_floor = sun.directional_shadow_max_distance if overlay else profile.minimum_shadow_distance
		_blur = sun.shadow_blur if overlay else 1.13
	if guide:
		for field in GUIDE_FIELDS:_guide_state[field] = guide.get(field)
	if not overlay:
		_env = _previous.duplicate() if _previous else Environment.new()
		if not _sky:_sky = SkyField.create_sky()
		_env.sky = _sky
		_env.background_mode = Environment.BG_COLOR
		_env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
		_env.ambient_light_sky_contribution = 1.
		_env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
		_env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
		_env.tonemap_white = 4.
		_env.adjustment_enabled = true
		_env.adjustment_color_correction = null
		_env.adjustment_contrast = 1.08
		_env.fog_mode = Environment.FOG_MODE_DEPTH
		_env.fog_enabled = true
		_env.fog_depth_curve = 1.17
		_env.glow_enabled = profile.quality > 0 and profile.bloom > 0.
		_env.glow_intensity = profile.bloom
		_env.glow_hdr_threshold = .91
		_env.glow_bloom = .035
		camera.environment = _env
	camera.tree_exiting.connect(release, CONNECT_ONE_SHOT)

## Optional material/light adapters receive the same clock sample. Register
## after bind. They own map-local parameters and reset them on an empty sample.
func listen(receiver: Callable) -> void:
	if receiver.is_valid() and not _bindings.has(receiver):_bindings.append(receiver)

func release() -> void:
	shadow_edge_scale = 1.
	if is_instance_valid(_camera):
		if _camera.tree_exiting.is_connected(release):_camera.tree_exiting.disconnect(release)
		if _env and _camera.environment == _env:_camera.environment = _previous
	if is_instance_valid(_sun):
		for field in _sun_state:_sun.set(field,_sun_state[field])
	if is_instance_valid(_guide):
		for field in _guide_state:_guide.set(field,_guide_state[field])
	for receiver in _bindings:
		if receiver.is_valid():receiver.call({})
	_bindings.clear()
	_sun_state.clear()
	_guide_state.clear()
	_sample = {}
	_camera = null
	_sun = null
	_guide = null
	_previous = null
	_env = null

## Recompute on zoom, pitch or arm changes. Use a stable target plane rather
## than the animated skeleton, so a walking cycle cannot pump the shadow atlas.
func frame(focus: Vector3) -> void:
	if not is_instance_valid(_camera) or not _camera.is_inside_tree():return
	var axes := _camera.global_basis.orthonormalized()
	_depth = maxf(0.,axes.z.dot(_camera.global_position - focus))
	if _env:
		_env.fog_depth_begin = maxf(2.,_depth - 1.5)
		_env.fog_depth_end = _env.fog_depth_begin + profile.depth_falloff
		_env.fog_height = focus.y + 1.3
	if not is_instance_valid(_sun):return
	var tilt := absf(axes.y.y) / maxf(.01,absf(axes.z.y))
	var aspect := 1.
	if _camera.keep_aspect == Camera3D.KEEP_WIDTH:
		aspect = maxf(.1,_camera.get_viewport().get_visible_rect().size.aspect())
	var far_ground := _depth
	if _camera.projection == Camera3D.PROJECTION_ORTHOGONAL:
		far_ground += _camera.size * .5 * tilt / aspect
	else:
		var rise := tan(deg_to_rad(_camera.fov) * .5) / aspect
		if _camera.projection == Camera3D.PROJECTION_FRUSTUM:
			rise = (_camera.size * .5 + absf(_camera.frustum_offset.y)) / (aspect * maxf(.01,_camera.near))
		far_ground /= maxf(.04,1. - rise * tilt)
	var limit: float = profile.maximum_shadow_distance * [.78,1.,1.35][clampi(profile.quality,0,2)]
	var start := profile.fade_start
	var reach := (far_ground + profile.receiver_margin) / maxf(.01,start)
	var cap := minf(_camera.far,maxf(limit,_shadow_floor))
	var distance := minf(cap,maxf(_shadow_floor,ceilf(reach)))
	_sun.directional_shadow_fade_start = start
	if not is_equal_approx(_sun.directional_shadow_max_distance,distance):
		_sun.directional_shadow_max_distance = distance
	_sun.shadow_blur = _blur * profile.shadow_softness * shadow_edge_scale

func light(minutes: float, focus: Vector3, indoors := 0., key_axis := Vector3.ZERO) -> void:
	if not is_instance_valid(_camera):return
	_sample = profile.sample(minutes,indoors)
	var p := _sample
	_air_scale = p.air
	frame(focus)
	contact = profile.contact_floor * (1. + .22*p.night)
	if is_instance_valid(_guide):
		_guide.shadow_blur = lerpf(_guide_state.shadow_blur, 2.75, p.lamp)
		_guide.shadow_opacity = minf(_guide_state.shadow_opacity,profile.lamp_shadow_strength)
		_guide.light_color = Color(_guide_state.light_color).lerp(profile.lantern,clampf(p.lamp*profile.lamp_warmth,0.,1.))
	if _env:
		if is_instance_valid(_sun):
			if key_axis.is_finite() and not Vector2(key_axis.x,key_axis.z).is_zero_approx():
				_sun.basis = Basis.looking_at(-key_axis,Vector3.UP)
			else:
				_sun.basis = Basis.from_euler(Vector3(p.pitch,p.yaw,0.) * PI / 180.)
			_sun.light_color = p.key
			_sun.light_energy = p.energy
			_sun.shadow_enabled = true
			_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
			_sun.shadow_opacity = .89
			_sun.shadow_bias = .095
			_sun.shadow_normal_bias = .62
		SkyField.update_sky(_sky.sky_material,p.ambient,p.ambient_energy)
		_env.background_color = p.sky
		_env.tonemap_exposure = p.exposure * (1. + .52*p.night)
		_env.adjustment_saturation = p.saturation
		_env.fog_light_color = p.fog
		_env.fog_light_energy = lerpf(.40,.49,p.night)
		_env.fog_density = p.fog_amount * _air_scale * (1. + .55*p.night)
		_env.fog_height_density = .075
		if is_instance_valid(_guide):
			_guide.light_color = profile.lantern
			_guide.omni_range = profile.lantern_range
			_guide.omni_attenuation = .055
			_guide.light_energy = p.lamp * profile.lantern_energy
			_guide.visible = p.lamp > .001
	for receiver in _bindings:
		if receiver.is_valid():receiver.call(p)

## Adjust the host's fresh volumetric sample, never an accumulated value.
func shape_air(settings: Dictionary, indoors := 0.) -> void:
	if _sample.is_empty():return
	var strength: float = _air_scale * (1. + .25*_sample.night) * lerpf(1.,profile.interior_haze,clampf(indoors,0.,1.))
	if settings.has("volume_density"):settings.volume_density *= strength
	if settings.has("near_layer"):
		var near: Vector3 = settings.near_layer
		near.y *= strength
		settings.near_layer = near

extends Node
## Applies biome resources to the map's own environment and light.

const Profile = preload("res://scripts/biome_graphics_profile.gd")
const RenderSettings = preload("res://scripts/biome_render_settings.gd")
const Weather = preload("res://scripts/biome_weather.gd")
const DayNight = preload("res://scripts/biome_day_night.gd")
const DiffuseRegion = preload("res://scripts/local_diffuse_region.gd")
const ActorGroundLight = preload("res://scripts/world_map_actor_ground_light.gd")
const Palette = preload("res://scripts/world_map_showcase_palette.gd")
const MistVolume = preload("res://scripts/world_map_atmosphere_volume.gd")
const TerrainMistVisibility = preload("res://scripts/terrain_mist_visibility.gd")
const TerrainSunlitMist = preload("res://scripts/terrain_sunlit_mist.gd")
const TerrainPenumbra = preload("res://scripts/portable_terrain_penumbra.gd")
const LocalExposure = preload("res://scripts/world_map_local_exposure.gd")
const PathFixture = preload("res://scripts/world_map_forest_path_light.gd")
const PathLamppost = preload("res://scripts/world_map_path_lamppost.gd")
const ExteriorGround = preload("res://scripts/world_map_exterior_ground.gd")
const MEADOW = preload("res://assets/graphics/biomes/meadow.tres")
const HUMID_WOODLAND = preload("res://assets/graphics/biomes/humid_woodland.tres")
const HOURS := [7., 12., 16.5, 18.5, 22.]
const LINEAR_LUMA := Vector3(.2126, .7152, .0722)
enum Quality { ESSENTIAL, BALANCED, FULL }
const QUALITY_LABELS := ["Nhẹ", "Cân bằng", "Đầy đủ"]

var quality := Quality.FULL
var _weather := Weather.new()
var weather_weight: float:
	get: return _weather.weight if _profile != null and _profile.overcast != null else 0.
var _world: Node3D
var _profile: Profile
var _palette := Palette.new()
var _noon := _palette.sample(12.)
var _cycle := false
var _fog_enabled := true
var _fog_revision := 0
var _profile_index := 0
var _switch_backdrop: MeshInstance3D
var _choices: Array[Profile] = []
var _settings_status: Label
var _settings_preset: OptionButton
var _settings_quality: OptionButton
var _actor_ground_light: ActorGroundLight
var _night_return := Vector3.ZERO
var _interior_return := Vector3.ZERO
var _has_interiors := false
var _player_pool: OmniLight3D
var _pool_source_power := 0.
var _pool_source_radius := 1.
var _pool_softness_slider: HSlider
var _player_pool_sliders := {}
var _leaf_lamp_slider: HSlider
var _leaf_opening_slider: HSlider
var _tree_cue_slider: HSlider
var _tree_lift_slider: HSlider
var _tree_day_slider: HSlider
var _tree_fill_slider: HSlider
var _moon_balance_slider: HSlider
var _pool_air_slider: HSlider
var _pool_rise_slider: HSlider
var _leaf_radius := 0.
var _turf_weight := 0.
var _turf_slider: HSlider
var _leaf_lamp_strength := 0.
var _pool_drag_before := 1.
var _pool_shadow := 0.
var _sun_course_slider: HSlider
var _sun_course_drag_before := 1.
var _surface_sun_slider: HSlider
var _surface_sun_drag_before := 1.
var _day_shadow_slider: HSlider
var _day_shadow_drag_before := 1.
var _shadow_edge_slider: HSlider
var _shadow_grid_slider: HSlider
var _lamp_highlights_slider: HSlider
var _fixture_shadow_slider: HSlider
var _fixture_body_slider: HSlider
var _shadow_edge_drag_before := 1.
var _shadow_blur_sun: DirectionalLight3D
var _shadow_blur_base := 0.
var _shadow_zoom_weight := 0.
var _mobile_renderer := false
var _ambient_tint_slider: HSlider
var _sky_blend_slider: HSlider
var _twilight_sky_slider: HSlider
var _twilight_ambient_slider: HSlider
var _dusk_fade_slider: HSlider
var _evening_balance_slider: HSlider
var _ambient_tint_drag_before := 1.
var _sabre_slider: HSlider
var _skin_slider: HSlider
var _actor_ground_slider: HSlider
var _actor_lamp_slider: HSlider
var _foot_slider: HSlider
var _pool_chroma_slider: HSlider
var _actor_sun_slider: HSlider
var _actor_ground_drag_before := 1.
var _display_edge_slider: HSlider
var _display_edge_drag_before := 0.
var _night_bloom_slider: HSlider
var _night_bloom_drag_before := 1.
var _stone_ledge_slider: HSlider
var _penumbra: TerrainPenumbra
var _penumbra_sun: DirectionalLight3D
var _penumbra_slider: HSlider
var _terrain_irradiance_slider: HSlider
var _wall_sky_tint_slider: HSlider
var _wall_sky_tint_before := 1.
var _terrain_irradiance_before := 1.
var _grass_root_contact_slider: HSlider
var _grass_blade_slider: HSlider
var _meadow_slider: HSlider
var _turf_shade_slider: HSlider
var _turf_balance_slider: HSlider
var _penumbra_before := 1.
var _stone_ledge_drag_before := 1.
var _stone_ledge_occlusion := 0.
var _stone_tread_contact_transport := 0.
var _stone_shelf_field: Texture2D
var _stone_shelf_state := Vector3.ZERO
var _stone_shelf_slider: HSlider
var _stone_shelf_drag_before := 1.
var _mist: MistVolume
var _mist_light_binding: Dictionary = {}
var _mist_visibility_slider: HSlider
var _mist_visibility_before := 1.
var _sunlit_mist: TerrainSunlitMist
var _mist_sun: DirectionalLight3D
var _mist_sun_energy := 0.
var _sunlit_mist_slider: HSlider
var _sunlit_mist_before := 1.
var _mist_front_slider: HSlider
var _mist_front_drag_before := 1.
var _mist_clearance_slider: HSlider
var _mist_clearance_drag_before := 1.
var _mist_depth_slider: HSlider
var _mist_depth_drag_before := 1.
var _twilight_haze_slider: HSlider
var _twilight_haze_drag_before := 1.
var _allow_spatial_mist := true
var _path_fixture := PathFixture.new()
var _path_lamppost := PathLamppost.new()
var _allow_fixture_scatter := true
var _exterior_ground: ExteriorGround
var _mist_sample: Dictionary
var _allow_adaptive_bloom := true
var _finish_effect: LocalExposure
var _finish_camera: Camera3D
var _finish_compositor: Compositor
var _previous_compositor: Compositor
var _native_glow_environment_id := 0
var _native_glow_limits := Vector2.ZERO
var _local_diffuse_source := Vector4.ZERO
var _additional_diffuse_source := Vector4.ZERO
var _local_diffuse_bounds := Vector4.ZERO
var _local_diffuse_ambient := Vector3.ZERO
var _allow_local_diffuse := true

func setup(world: Node3D, profile: Profile, alternatives: Array[Profile]) -> void:
	_world = world
	DiffuseRegion.claim(self)
	RenderingServer.global_shader_parameter_set("gaf_portable_ledge_occlusion", 0.)
	RenderingServer.global_shader_parameter_set("gaf_portable_tread_contact_transport", 0.)
	RenderingServer.global_shader_parameter_set("gaf_stone_shelf_state", Vector3.ZERO)
	if RenderingServer.get_current_rendering_method() == "mobile":
		_stone_shelf_field = _world.validated_stone_shelf_corners()
	RenderingServer.global_shader_parameter_set("gaf_stone_shelf_field", _stone_shelf_field)
	quality = world.biome_quality
	_mobile_renderer = RenderingServer.get_current_rendering_method() == &"mobile" \
		and RenderingServer.get_rendering_device() != null
	_has_interiors = _mobile_renderer and world.geometry.roof_regions.any(
		func(room) -> bool: return room != null and room.reflects_interior())
	if _has_interiors:
		world.geometry.interior_reflection_changed.connect(_follow_interior)
	_choices.append(profile)
	for choice in alternatives:
		if choice != null and not choice.use_forest_reference and not _choices.has(choice):
			_choices.append(choice)
	# An Inspector reassignment can make the only authored comparison equal to the starting biome.
	if _choices.size() == 1:
		_choices.append(HUMID_WOODLAND if profile == MEADOW else MEADOW)
	_load_terrain_mist_visibility()
	_load_sunlit_mist()
	if not world.terrain_penumbra_path.is_empty():
		var penumbra := TerrainPenumbra.new()
		if penumbra.load_field(world.terrain_penumbra_path, world.map_layout_path, world.look.terrain_materials):
			_penumbra = penumbra
			_penumbra_sun = world.get_node("Sun") as DirectionalLight3D
	if world.exterior_ground_reach > 0:
		var foothills := ExteriorGround.new()
		var contacts := _choices.any(func(choice: Profile) -> bool: return choice.exterior_tread_contact_by_hour != null)
		if foothills.build_portable(world, world.exterior_ground_reach, contacts):
			_exterior_ground = foothills
			foothills.name = "PortableExteriorGround"
			world.add_child(foothills)
		else:
			foothills.free()
	set_profile(profile)
	var start_overcast: float = world.biome_start_overcast
	var start_hour: float = world.biome_start_hour
	var initial_hour := start_hour if 0. <= start_hour and start_hour <= 24. else profile.start_hour
	set_weather(start_overcast if 0. <= start_overcast and start_overcast <= 1. else profile.start_overcast, 0.)
	_world.showcase.set_hour(initial_hour)
	_cycle = profile.auto_cycle

func add_settings_controls(parent: VBoxContainer) -> Label:
	_settings_preset = OptionButton.new()
	_settings_preset.name = "BiomePreset"
	for profile: Profile in _choices:
		_settings_preset.add_item(profile.display_name)
	_settings_preset.disabled = _choices.size() < 2
	_settings_preset.item_selected.connect(func(index: int) -> void: set_profile(_choices[index]))
	parent.add_child(_settings_preset)

	_settings_quality = OptionButton.new()
	_settings_quality.name = "BiomeQuality"
	for label: String in QUALITY_LABELS:
		_settings_quality.add_item(label)
	_settings_quality.item_selected.connect(func(index: int) -> void: set_quality(index as Quality))
	parent.add_child(_settings_quality)

	if _choices.any(func(profile: Profile) -> bool: return _has_sun_course(profile)):
		_sun_course_slider = HSlider.new()
		_sun_course_slider.name = "PortableSunCourse"
		_sun_course_slider.max_value = 1.
		_sun_course_slider.step = .05
		_sun_course_slider.value_changed.connect(func(value: float):
			_world.showcase.set_lighting_scale(&"sun_course_adjustment", value))
		_sun_course_slider.drag_started.connect(func():
			_sun_course_drag_before = _world.showcase._lighting_scale(&"sun_course_adjustment"))
		_sun_course_slider.drag_ended.connect(func(changed: bool):
			if changed:
				_world.showcase._settings.remember_edit(_world.showcase.set_lighting_scale.bind(
					&"sun_course_adjustment", _sun_course_drag_before)))
		parent.add_child(_sun_course_slider)

	if _choices.any(func(profile: Profile) -> bool: return profile.surface_sun_gain_by_hour != null):
		_surface_sun_slider = HSlider.new()
		_surface_sun_slider.name = "PortableSurfaceSun"
		_surface_sun_slider.max_value = 1.
		_surface_sun_slider.step = .05
		_surface_sun_slider.value_changed.connect(func(value: float):
			_world.showcase.set_lighting_scale(&"surface_sun", value))
		_surface_sun_slider.drag_started.connect(func():
			_surface_sun_drag_before = _world.showcase._lighting_scale(&"surface_sun"))
		_surface_sun_slider.drag_ended.connect(func(changed: bool):
			if changed:
				_world.showcase._settings.remember_edit(_world.showcase.set_lighting_scale.bind(
					&"surface_sun", _surface_sun_drag_before)))
		parent.add_child(_surface_sun_slider)

	if _choices.any(func(profile: Profile) -> bool: return profile.day_shadow_shape_by_hour != null):
		_day_shadow_slider = HSlider.new()
		_day_shadow_slider.name = "PortableDayShadow"
		_day_shadow_slider.max_value = 1.
		_day_shadow_slider.step = .05
		_day_shadow_slider.value_changed.connect(func(value: float):
			_world.showcase.set_lighting_scale(&"day_shadow_shape", value))
		_day_shadow_slider.drag_started.connect(func():
			_day_shadow_drag_before = _world.showcase._lighting_scale(&"day_shadow_shape"))
		_day_shadow_slider.drag_ended.connect(func(changed: bool):
			if changed:
				_world.showcase._settings.remember_edit(_world.showcase.set_lighting_scale.bind(
					&"day_shadow_shape", _day_shadow_drag_before)))
		parent.add_child(_day_shadow_slider)

	if _choices.any(_has_shadow_edge):
		_shadow_edge_slider = HSlider.new()
		_shadow_edge_slider.name = "PortableShadowEdge"
		_shadow_edge_slider.max_value = 1.
		_shadow_edge_slider.step = .05
		_shadow_edge_slider.value_changed.connect(func(value: float):
			_world.showcase.set_lighting_scale(&"portable_shadow_edge", value))
		_shadow_edge_slider.drag_started.connect(func():
			_shadow_edge_drag_before = _world.showcase._lighting_scale(&"portable_shadow_edge"))
		_shadow_edge_slider.drag_ended.connect(func(changed: bool):
			if changed:
				_world.showcase._settings.remember_edit(_world.showcase.set_lighting_scale.bind(
					&"portable_shadow_edge", _shadow_edge_drag_before)))
		parent.add_child(_shadow_edge_slider)
	if _mobile_renderer and _choices.any(func(p: Profile) -> bool: return p.shadow_grid_roll_by_hour != null):
		_shadow_grid_slider = _mix_slider(parent, "PortableShadowGrid", &"portable_shadow_grid")
	var has_lamp_site: bool = _world.biome_path_lamp_xz.is_finite()
	if _mobile_renderer and not _world.is_device_review() and _choices.any(func(p: Profile) -> bool:
		return p.lamp_highlight_compression > 0. and ((has_lamp_site and p.path_fixture_by_hour != null) \
			or (OS.has_feature("editor") and p.cuboid_lantern and p.player_pool_by_hour != null))):
		_lamp_highlights_slider = _mix_slider(parent, "PortableLampHighlights", &"lamp_highlights")
	if _mobile_renderer and not _world.is_device_review() and _world.has_path_floor_probe() \
			and _choices.any(func(p: Profile) -> bool: return p.path_fixture_by_hour != null and p.path_fixture_shadow > 0.):
		_fixture_shadow_slider = _mix_slider(parent, "PortableFixtureShadow", &"path_fixture_shadow")
	if _mobile_renderer and not _world.is_device_review() and _world.biome_path_fixture_xz.is_finite() \
			and _choices.any(func(p: Profile) -> bool: return p.keep_unlit_fixtures and p.path_fixture_by_hour != null):
		_fixture_body_slider = _mix_slider(parent, "PortableFixtureBody", &"fixed_fixture_body")
		_fixture_body_slider.step = 1.

	if _choices.any(func(profile: Profile) -> bool: return profile.ambient_tint_by_hour != null):
		_ambient_tint_slider = HSlider.new()
		_ambient_tint_slider.name = "PortableAmbientTint"
		_ambient_tint_slider.max_value = 1.
		_ambient_tint_slider.step = .05
		_ambient_tint_slider.value_changed.connect(func(value: float):
			_world.showcase.set_lighting_scale(&"ambient_tint_by_hour", value))
		_ambient_tint_slider.drag_started.connect(func():
			_ambient_tint_drag_before = _world.showcase._lighting_scale(&"ambient_tint_by_hour"))
		_ambient_tint_slider.drag_ended.connect(func(changed: bool):
			if changed:
				_world.showcase._settings.remember_edit(_world.showcase.set_lighting_scale.bind(
					&"ambient_tint_by_hour", _ambient_tint_drag_before)))
		parent.add_child(_ambient_tint_slider)
	if _choices.any(func(profile: Profile) -> bool: return profile.has_sky_blend()):
		_sky_blend_slider = _mix_slider(parent, "PortableSkyBlend", &"sky_blend")
	if _choices.any(func(profile: Profile) -> bool: return profile.has_twilight_sky()):
		_twilight_sky_slider = _mix_slider(parent, "PortableTwilightSky", &"twilight_sky_chroma")
	if _choices.any(func(profile: Profile) -> bool: return profile.has_twilight_ambient()):
		_twilight_ambient_slider = _mix_slider(parent, "PortableTwilightAmbient", &"twilight_ambient")
	if _choices.any(func(profile: Profile) -> bool: return profile.has_portable_dusk_fade()):
		_dusk_fade_slider = _mix_slider(parent, "PortableDuskFade", &"dusk_key_fade")
	if _choices.any(func(profile: Profile) -> bool: return profile.has_evening_balance()):
		_evening_balance_slider = _mix_slider(parent, "PortableEveningBalance", &"evening_balance")
	if _choices.any(func(p: Profile) -> bool: return p.moon_balance_by_hour != null or p.player_pool_contrast_gain != 1.):
		_moon_balance_slider = _mix_slider(parent, "PortableMoonBalance", &"portable_moon_balance")

	if _mobile_renderer and _world.geometry.has_imported_leaf_blocks() \
			and _choices.any(func(p: Profile) -> bool: return p.leaf_opening_radius > 0.):
		_leaf_opening_slider = _mix_slider(parent, "PortableLeafOpening", &"portable_leaf_opening")
	if _world.look.has_tree_canopy() and preload("res://scripts/world_map_canopy_player_cue.gd").supported() \
			and _choices.any(func(p: Profile) -> bool: return p.tree_silhouette_strength > 0.):
		_tree_cue_slider = _mix_slider(parent, "PortableTreeCue", &"canopy_player_cue")
		if _world.look.has_tree_gap_filter() and _choices.any(func(p: Profile) -> bool: return p.cue_leaf_fill > 0.):
			_tree_fill_slider = _mix_slider(parent, "PortableTreeFill", &"cue_leaf_fill")
		if _choices.any(func(p: Profile) -> bool: return p.canopy_day_gain != Vector3.ONE):
			_tree_day_slider = _mix_slider(parent, "PortableTreeDay", &"canopy_day_gain")
		if _choices.any(func(p: Profile) -> bool: return p.canopy_cue_lift_by_hour != null):
			_tree_lift_slider = _mix_slider(parent, "PortableTreeLift", &"canopy_cue_lift")
	if _mobile_renderer and _choices.any(func(p: Profile) -> bool: return p.player_pool_by_hour != null):
		if _choices.any(func(p: Profile) -> bool: return p.player_pool_by_hour != null and p.player_pool_softness > 0.):
			_pool_softness_slider = _mix_slider(parent, "PortablePoolSoftness", &"portable_pool_softness")
		if _choices.any(func(p: Profile) -> bool: return p.night_turf_lamp_chroma > 1.):
			_turf_slider = _mix_slider(parent, "PortableTurfLamp", &"lantern_grass_tone")
		if _choices.any(func(p: Profile) -> bool: return p.has_lantern_rise()):
			_pool_rise_slider = _mix_slider(parent, "PortablePoolRise", &"lantern_rise")
		if _choices.any(func(p: Profile) -> bool: return p.player_pool_scatter > 0. and p.spatial_mist):
			_pool_air_slider = _mix_slider(parent, "PortablePoolAir", &"lantern_air")
			_pool_air_slider.max_value = 2.
		if _world.geometry.has_imported_leaf_blocks() and _choices.any(_has_leaf_lamp):
			_leaf_lamp_slider = _mix_slider(parent, "PortableLeafLamp", &"night_leaf_lamp_shoulder")
		for effect: StringName in [&"lantern", &"lantern_terrain_shadow"]:
			var slider := HSlider.new()
			slider.name = "PortablePlayerPool" if effect == &"lantern" else "PortablePlayerShadow"
			slider.max_value = 2. if effect == &"lantern" else 1.
			slider.step = .05
			slider.value_changed.connect(func(value: float): _world.showcase.set_lighting_scale(effect, value))
			slider.drag_started.connect(func(): _pool_drag_before = _world.showcase._lighting_scale(effect))
			slider.drag_ended.connect(func(changed: bool):
				if changed:
					_world.showcase._settings.remember_edit(_world.showcase.set_lighting_scale.bind(effect, _pool_drag_before)))
			_player_pool_sliders[effect] = slider
			parent.add_child(slider)

	if _world.look.player_material.sabre != null and _choices.any(func(p: Profile) -> bool: return p.sabre_sun_spread > 0.):
		_sabre_slider = _mix_slider(parent, "SabreSunSpread", &"sabre_sun_spread")
	if _world.showcase.player_contact != null and _world.showcase.player_contact.available() \
			and _choices.any(func(p: Profile) -> bool: return p.sole_contact_strength > 0.):
		_foot_slider = _mix_slider(parent, "PlayerSoleContact", &"foot_contact")
	if _has_actor_ground_settings():
		if _world.player.get("primary_ready") == true and _choices.any(func(p: Profile) -> bool: return p.survivor_lamp_wrap > 0.):
			_skin_slider = _mix_slider(parent, "SurvivorLampWrap", &"survivor_lamp_wrap")
		_actor_ground_slider = HSlider.new()
		_actor_ground_slider.name = "ActorGroundLightScale"
		_actor_ground_slider.max_value = 1.
		_actor_ground_slider.step = .05
		_actor_ground_slider.tooltip_text = "Kéo về 0 để so sánh với ánh sáng gốc. Áp dụng lúc thiếu sáng."
		_actor_ground_slider.value_changed.connect(set_actor_ground_scale)
		_actor_ground_slider.drag_started.connect(func():
			_actor_ground_drag_before = _world.showcase._lighting_scale(&"actor_ground_light"))
		_actor_ground_slider.drag_ended.connect(func(changed: bool):
			if changed:
				_world.showcase._settings.remember_edit(set_actor_ground_scale.bind(_actor_ground_drag_before)))
		parent.add_child(_actor_ground_slider)
		if _choices.any(func(p: Profile) -> bool: return p.actor_lamp_spread > 0.):
			_actor_lamp_slider = _mix_slider(parent, "ActorLampSpread", &"actor_lamp_spread")
		if _choices.any(func(p: Profile) -> bool: return p.actor_pool_chroma > 0. and p.actor_lamp_spread > 0.):
			_pool_chroma_slider = _mix_slider(parent, "ActorPoolChroma", &"actor_pool_chroma")
		if _choices.any(func(p: Profile) -> bool: return p.actor_sun_return_by_hour != null):
			_actor_sun_slider = _mix_slider(parent, "ActorSunReturn", &"actor_sun_return")

	if _choices.any(func(profile: Profile) -> bool: return profile.adaptive_bloom):
		_display_edge_slider = HSlider.new()
		_display_edge_slider.name = "DisplayEdgeStrength"
		_display_edge_slider.max_value = 1.
		_display_edge_slider.step = .05
		_display_edge_slider.tooltip_text = "Giảm rung ở mép đá, lá và nhân vật khi đổi góc nhìn. Dùng ở mức Đầy đủ cùng hậu kỳ của biome."
		_display_edge_slider.value_changed.connect(func(value: float):
			_world.showcase.set_lighting_scale(&"display_edge_strength", value))
		_display_edge_slider.drag_started.connect(func():
			_display_edge_drag_before = _world.showcase._lighting_scale(&"display_edge_strength"))
		_display_edge_slider.drag_ended.connect(func(changed: bool):
			if changed:
				_world.showcase._settings.remember_edit(_world.showcase.set_lighting_scale.bind(
					&"display_edge_strength", _display_edge_drag_before)))
		parent.add_child(_display_edge_slider)

	if _choices.any(func(profile: Profile) -> bool:
			return profile.adaptive_bloom_shadow_support_by_hour != null or profile.balanced_night_glow_by_hour != null):
		_night_bloom_slider = HSlider.new()
		_night_bloom_slider.name = "PortableNightBloom"
		_night_bloom_slider.max_value = 1.
		_night_bloom_slider.step = .05
		_night_bloom_slider.value_changed.connect(func(value: float):
			_world.showcase.set_lighting_scale(&"night_soft_bloom", value))
		_night_bloom_slider.drag_started.connect(func():
			_night_bloom_drag_before = _world.showcase._lighting_scale(&"night_soft_bloom"))
		_night_bloom_slider.drag_ended.connect(func(changed: bool):
			if changed:
				_world.showcase._settings.remember_edit(_world.showcase.set_lighting_scale.bind(
					&"night_soft_bloom", _night_bloom_drag_before)))
		parent.add_child(_night_bloom_slider)

	if _choices.any(func(profile: Profile) -> bool: return profile.stone_ledge_occlusion_by_hour != null):
		_stone_ledge_slider = HSlider.new()
		_stone_ledge_slider.name = "StoneLedgeOcclusion"
		_stone_ledge_slider.max_value = 1.
		_stone_ledge_slider.step = .05
		_stone_ledge_slider.tooltip_text = "Giữ bóng sát chân bậc và làm dịu dải tối trên mặt đá ngang có nắng."
		_stone_ledge_slider.value_changed.connect(func(value: float):
			_world.showcase.set_lighting_scale(&"stone_foot_fill", value))
		_stone_ledge_slider.drag_started.connect(func():
			_stone_ledge_drag_before = _world.showcase._lighting_scale(&"stone_foot_fill"))
		_stone_ledge_slider.drag_ended.connect(func(changed: bool):
			if changed:
				_world.showcase._settings.remember_edit(_world.showcase.set_lighting_scale.bind(
					&"stone_foot_fill", _stone_ledge_drag_before)))
		parent.add_child(_stone_ledge_slider)

	if _stone_shelf_field != null and _choices.any(func(profile: Profile) -> bool: return profile.stone_shelf_redistribution_by_hour != null):
		_stone_shelf_slider = HSlider.new()
		_stone_shelf_slider.name = "StoneShelfRedistribution"
		_stone_shelf_slider.max_value = 1.
		_stone_shelf_slider.step = .05
		_stone_shelf_slider.value_changed.connect(func(value: float):
			_world.showcase.set_lighting_scale(&"stone_top_shadow_fill", value))
		_stone_shelf_slider.drag_started.connect(func():
			_stone_shelf_drag_before = _world.showcase._lighting_scale(&"stone_top_shadow_fill"))
		_stone_shelf_slider.drag_ended.connect(func(changed: bool):
			if changed:
				_world.showcase._settings.remember_edit(_world.showcase.set_lighting_scale.bind(
					&"stone_top_shadow_fill", _stone_shelf_drag_before)))
		parent.add_child(_stone_shelf_slider)

	if _penumbra != null and _choices.any(func(profile: Profile) -> bool: return profile.stone_penumbra_strength > 0.):
		_penumbra_slider = HSlider.new()
		_penumbra_slider.name = "WoodlandStonePenumbra"
		_penumbra_slider.max_value = 1.
		_penumbra_slider.step = .05
		_penumbra_slider.value_changed.connect(func(value: float):
			_world.showcase.set_lighting_scale(&"portable_stone_penumbra", value))
		_penumbra_slider.drag_started.connect(func():
			_penumbra_before = _world.showcase._lighting_scale(&"portable_stone_penumbra"))
		_penumbra_slider.drag_ended.connect(func(changed: bool):
			if changed:
				_world.showcase._settings.remember_edit(_world.showcase.set_lighting_scale.bind(
					&"portable_stone_penumbra", _penumbra_before)))
		parent.add_child(_penumbra_slider)

	if (_choices.any(func(profile: Profile) -> bool: return profile.terrain_irradiance_by_hour != null)
			and RenderingServer.get_current_rendering_method() == &"mobile"
			and not _world.terrain_irradiance_path.is_empty() and ResourceLoader.exists(_world.terrain_irradiance_path)):
		_terrain_irradiance_slider = HSlider.new()
		_terrain_irradiance_slider.name = "PortableTerrainIrradiance"
		_terrain_irradiance_slider.max_value = 1.
		_terrain_irradiance_slider.step = .05
		_terrain_irradiance_slider.value_changed.connect(func(value: float):
			_world.showcase.set_lighting_scale(&"portable_terrain_irradiance", value))
		_terrain_irradiance_slider.drag_started.connect(func():
			_terrain_irradiance_before = _world.showcase._lighting_scale(&"portable_terrain_irradiance"))
		_terrain_irradiance_slider.drag_ended.connect(func(changed: bool):
			if changed:
				_world.showcase._settings.remember_edit(_world.showcase.set_lighting_scale.bind(
					&"portable_terrain_irradiance", _terrain_irradiance_before)))
		parent.add_child(_terrain_irradiance_slider)
		if _choices.any(func(profile: Profile) -> bool: return profile.stone_wall_sky_tint_by_hour != null):
			_wall_sky_tint_slider = HSlider.new()
			_wall_sky_tint_slider.name = "PortableWallSkyTint"
			_wall_sky_tint_slider.max_value = 1.
			_wall_sky_tint_slider.step = .05
			_wall_sky_tint_slider.value_changed.connect(func(value: float):
				_world.showcase.set_lighting_scale(&"portable_wall_sky_tint", value))
			_wall_sky_tint_slider.drag_started.connect(func():
				_wall_sky_tint_before = _world.showcase._lighting_scale(&"portable_wall_sky_tint"))
			_wall_sky_tint_slider.drag_ended.connect(func(changed: bool):
				if changed:
					_world.showcase._settings.remember_edit(_world.showcase.set_lighting_scale.bind(
						&"portable_wall_sky_tint", _wall_sky_tint_before)))
			parent.add_child(_wall_sky_tint_slider)

	if RenderingServer.get_current_rendering_method() == &"mobile" and _world.look.meadow_print_ready():
		if _choices.any(func(profile: Profile) -> bool: return profile.meadow_print_strength > 0.):
			_meadow_slider = _mix_slider(parent, "PortableMeadowPrint", &"meadow_print")
	if RenderingServer.get_current_rendering_method() == &"mobile" and _world.look.grass_root_contact_ready():
		if _choices.any(func(profile: Profile) -> bool: return profile.grass_root_contact_by_hour != null):
			_grass_root_contact_slider = _mix_slider(parent, "PortableGrassRootContact", &"source_grass_root_match")
		if _choices.any(func(profile: Profile) -> bool: return profile.grass_blade_by_hour != null):
			_grass_blade_slider = _mix_slider(parent, "PortableGrassBlade", &"grass_blade_color")
		if _world.look.foliage_light_available():
			_turf_shade_slider = _mix_slider(parent, "PortableTurfShade", &"turf_shade_key")
		if _choices.any(func(profile: Profile) -> bool: return profile.has_turf_balance()):
			_turf_balance_slider = _mix_slider(parent, "PortableTurfBalance", &"turf_sun_balance")

	if not _mist_light_binding.is_empty():
		_mist_visibility_slider = HSlider.new()
		_mist_visibility_slider.name = "TerrainMistVisibility"
		_mist_visibility_slider.max_value = 1.
		_mist_visibility_slider.step = .05
		_mist_visibility_slider.value_changed.connect(func(value: float):
			_world.showcase.set_lighting_scale(&"terrain_mist_visibility", value))
		_mist_visibility_slider.drag_started.connect(func():
			_mist_visibility_before = _world.showcase._lighting_scale(&"terrain_mist_visibility"))
		_mist_visibility_slider.drag_ended.connect(func(changed: bool):
			if changed:
				_world.showcase._settings.remember_edit(_world.showcase.set_lighting_scale.bind(
					&"terrain_mist_visibility", _mist_visibility_before)))
		parent.add_child(_mist_visibility_slider)

	if _sunlit_mist != null:
		_sunlit_mist_slider = HSlider.new()
		_sunlit_mist_slider.name = "PortableSunlitMist"
		_sunlit_mist_slider.max_value = 1.
		_sunlit_mist_slider.step = .05
		_sunlit_mist_slider.value_changed.connect(func(value: float):
			_world.showcase.set_lighting_scale(&"portable_sunlit_mist", value))
		_sunlit_mist_slider.drag_started.connect(func():
			_sunlit_mist_before = _world.showcase._lighting_scale(&"portable_sunlit_mist"))
		_sunlit_mist_slider.drag_ended.connect(func(changed: bool):
			if changed:
				_world.showcase._settings.remember_edit(_world.showcase.set_lighting_scale.bind(
					&"portable_sunlit_mist", _sunlit_mist_before)))
		parent.add_child(_sunlit_mist_slider)

	if _choices.any(_has_mist_front):
		_mist_front_slider = HSlider.new()
		_mist_front_slider.name = "PortableMistFrontTransfer"
		_mist_front_slider.max_value = 1.
		_mist_front_slider.step = .05
		_mist_front_slider.value_changed.connect(func(value: float):
			_world.showcase.set_lighting_scale(&"mist_front_transfer", value))
		_mist_front_slider.drag_started.connect(func():
			_mist_front_drag_before = _world.showcase._lighting_scale(&"mist_front_transfer"))
		_mist_front_slider.drag_ended.connect(func(changed: bool):
			if changed:
				_world.showcase._settings.remember_edit(_world.showcase.set_lighting_scale.bind(
					&"mist_front_transfer", _mist_front_drag_before)))
		parent.add_child(_mist_front_slider)

	if _choices.any(func(profile: Profile) -> bool: return profile.mist_midground_clearance_by_hour != null):
		_mist_clearance_slider = HSlider.new()
		_mist_clearance_slider.name = "PortableMistMidgroundClearance"
		_mist_clearance_slider.max_value = 1.
		_mist_clearance_slider.step = .05
		_mist_clearance_slider.value_changed.connect(func(value: float):
			_world.showcase.set_lighting_scale(&"mist_midground_clearance", value))
		_mist_clearance_slider.drag_started.connect(func():
			_mist_clearance_drag_before = _world.showcase._lighting_scale(&"mist_midground_clearance"))
		_mist_clearance_slider.drag_ended.connect(func(changed: bool):
			if changed:
				_world.showcase._settings.remember_edit(_world.showcase.set_lighting_scale.bind(
					&"mist_midground_clearance", _mist_clearance_drag_before)))
		parent.add_child(_mist_clearance_slider)

	if _choices.any(func(profile: Profile) -> bool: return profile.mist_depth_sampling_by_hour != null):
		_mist_depth_slider = HSlider.new()
		_mist_depth_slider.name = "PortableMistDepthSampling"
		_mist_depth_slider.max_value = 1.
		_mist_depth_slider.step = .05
		_mist_depth_slider.value_changed.connect(func(value: float):
			_world.showcase.set_lighting_scale(&"mist_depth_sampling", value))
		_mist_depth_slider.drag_started.connect(func():
			_mist_depth_drag_before = _world.showcase._lighting_scale(&"mist_depth_sampling"))
		_mist_depth_slider.drag_ended.connect(func(changed: bool):
			if changed:
				_world.showcase._settings.remember_edit(_world.showcase.set_lighting_scale.bind(
					&"mist_depth_sampling", _mist_depth_drag_before)))
		parent.add_child(_mist_depth_slider)

	if _choices.any(func(profile: Profile) -> bool: return profile.twilight_ground_haze != null):
		_twilight_haze_slider = HSlider.new()
		_twilight_haze_slider.name = "PortableTwilightHaze"
		_twilight_haze_slider.max_value = 1.
		_twilight_haze_slider.step = .05
		_twilight_haze_slider.value_changed.connect(func(value: float):
			_world.showcase.set_lighting_scale(&"twilight_ground_haze", value))
		_twilight_haze_slider.drag_started.connect(func():
			_twilight_haze_drag_before = _world.showcase._lighting_scale(&"twilight_ground_haze"))
		_twilight_haze_slider.drag_ended.connect(func(changed: bool):
			if changed:
				_world.showcase._settings.remember_edit(_world.showcase.set_lighting_scale.bind(
					&"twilight_ground_haze", _twilight_haze_drag_before)))
		parent.add_child(_twilight_haze_slider)

	_settings_status = Label.new()
	parent.add_child(_settings_status)
	_refresh_settings()
	return _settings_status

func _refresh_settings() -> void:
	if _settings_status == null:
		return
	var hour: float = _world.showcase.hour
	var weather_status := "Mây %d%%" % roundi(weather_weight * 100.) if _profile.overcast != null else "Preset không có cấu hình mây"
	_settings_status.text = "%02d:%02d · %s" % [int(hour), int(fmod(hour, 1.) * 60.), weather_status]
	var index := _choices.find(_profile)
	if _settings_preset.selected != index:
		_settings_preset.select(index)
	if _settings_quality.selected != quality:
		_settings_quality.select(quality)
	if _sun_course_slider != null:
		_sun_course_slider.set_value_no_signal(_world.showcase._lighting_scale(&"sun_course_adjustment"))
		_sun_course_slider.editable = _has_sun_course(_profile) and _world.look.stage == 2
	if _surface_sun_slider != null:
		_surface_sun_slider.set_value_no_signal(_world.showcase._lighting_scale(&"surface_sun"))
		_surface_sun_slider.editable = _profile.surface_sun_gain_by_hour != null and _world.look.stage == 2
	if _day_shadow_slider != null:
		_day_shadow_slider.set_value_no_signal(_world.showcase._lighting_scale(&"day_shadow_shape"))
		_day_shadow_slider.editable = _profile.day_shadow_shape_by_hour != null and _world.look.stage == 2
	if _shadow_edge_slider != null:
		_shadow_edge_slider.set_value_no_signal(_world.showcase._lighting_scale(&"portable_shadow_edge"))
		_shadow_edge_slider.editable = _has_shadow_edge(_profile) and _world.look.stage == 2
	if _shadow_grid_slider != null:
		_shadow_grid_slider.set_value_no_signal(_world.showcase._lighting_scale(&"portable_shadow_grid"))
		_shadow_grid_slider.editable = _world.look.stage == 2 and _uses_shadow_grid(_world.get_node("Sun"))
	if _lamp_highlights_slider != null:
		_lamp_highlights_slider.set_value_no_signal(_world.showcase._lighting_scale(&"lamp_highlights"))
	if _fixture_shadow_slider != null:
		_fixture_shadow_slider.set_value_no_signal(_world.showcase._lighting_scale(&"path_fixture_shadow"))
	if _fixture_body_slider != null:
		_fixture_body_slider.set_value_no_signal(_world.showcase._lighting_scale(&"fixed_fixture_body"))
	if _sky_blend_slider != null:
		_sky_blend_slider.set_value_no_signal(_world.showcase._lighting_scale(&"sky_blend"))
		_sky_blend_slider.editable = _uses_sky_blend() and _world.look.stage == 2
	if _twilight_sky_slider != null:
		_twilight_sky_slider.set_value_no_signal(_world.showcase._lighting_scale(&"twilight_sky_chroma"))
		_twilight_sky_slider.editable = _profile.has_twilight_sky() and _world.look.stage == 2
	if _twilight_ambient_slider != null:
		_twilight_ambient_slider.set_value_no_signal(_world.showcase._lighting_scale(&"twilight_ambient"))
		_twilight_ambient_slider.editable = _profile.has_twilight_ambient() and _world.look.stage == 2
	if _dusk_fade_slider != null:
		_dusk_fade_slider.set_value_no_signal(_world.showcase._lighting_scale(&"dusk_key_fade"))
		_dusk_fade_slider.editable = _profile.has_portable_dusk_fade() and _world.look.stage == 2
	if _evening_balance_slider != null:
		_evening_balance_slider.set_value_no_signal(_world.showcase._lighting_scale(&"evening_balance"))
		_evening_balance_slider.editable = _profile.has_evening_balance() and _world.look.stage == 2
	if _moon_balance_slider != null:
		_moon_balance_slider.set_value_no_signal(_world.showcase._lighting_scale(&"portable_moon_balance"))
		_moon_balance_slider.editable = _world.look.stage == 2 and (_profile.moon_balance_by_hour != null \
			or _profile.player_pool_contrast_gain != 1.)
	if _pool_air_slider != null:
		_pool_air_slider.set_value_no_signal(_world.showcase._lighting_scale(&"lantern_air"))
	if _pool_rise_slider != null:
		_pool_rise_slider.set_value_no_signal(_world.showcase._lighting_scale(&"lantern_rise"))
		_pool_rise_slider.editable = quality != Quality.ESSENTIAL and _profile.player_pool_by_hour != null \
			and _profile.has_lantern_rise() and _world.look.stage == 2
	if _ambient_tint_slider != null:
		_ambient_tint_slider.set_value_no_signal(_world.showcase._lighting_scale(&"ambient_tint_by_hour"))
		_ambient_tint_slider.editable = _profile.ambient_tint_by_hour != null and _world.look.stage == 2
	if _tree_cue_slider != null:
		_tree_cue_slider.set_value_no_signal(_world.showcase._lighting_scale(&"canopy_player_cue"))
		_tree_cue_slider.editable = tree_cue_strength() > 0.
	if _tree_fill_slider != null:
		_tree_fill_slider.set_value_no_signal(_world.showcase._lighting_scale(&"cue_leaf_fill"))
		_tree_fill_slider.editable = tree_cue_strength() > 0. and _profile.cue_leaf_fill > 0.
	if _tree_day_slider != null:
		_tree_day_slider.set_value_no_signal(_world.showcase._lighting_scale(&"canopy_day_gain"))
		_tree_day_slider.editable = tree_cue_strength() > 0. and tree_day_gain() != Vector3.ONE
	if _tree_lift_slider != null:
		_tree_lift_slider.set_value_no_signal(_world.showcase._lighting_scale(&"canopy_cue_lift"))
		_tree_lift_slider.editable = tree_cue_strength() > 0. and _profile.canopy_cue_lift_by_hour != null \
			and _profile.canopy_cue_response != Vector2.ONE
	if _leaf_opening_slider != null:
		_leaf_opening_slider.set_value_no_signal(_world.showcase._lighting_scale(&"portable_leaf_opening"))
		_leaf_opening_slider.editable = _profile.leaf_opening_radius > 0. and _world.look.stage == 2 \
			and _world.view_mode == "gameplay"
	if _leaf_lamp_slider != null:
		_leaf_lamp_slider.set_value_no_signal(_world.showcase._lighting_scale(&"night_leaf_lamp_shoulder"))
		_leaf_lamp_slider.editable = _has_leaf_lamp(_profile) and quality != Quality.ESSENTIAL and _world.look.stage == 2
	if _turf_slider != null:
		_turf_slider.set_value_no_signal(_world.showcase._lighting_scale(&"lantern_grass_tone"))
		_turf_slider.editable = _profile.player_pool_by_hour != null and _profile.night_turf_lamp_chroma > 1. \
			and quality != Quality.ESSENTIAL and _world.look.stage == 2 and _world.showcase._lighting_scale(&"lantern") > 0.
	if _pool_softness_slider != null:
		_pool_softness_slider.set_value_no_signal(_world.showcase._lighting_scale(&"portable_pool_softness"))
		_pool_softness_slider.editable = _profile.player_pool_by_hour != null and _profile.player_pool_softness > 0. \
			and quality != Quality.ESSENTIAL and _world.look.stage == 2
	for effect: StringName in _player_pool_sliders:
		var slider: HSlider = _player_pool_sliders[effect]
		slider.set_value_no_signal(_world.showcase._lighting_scale(effect))
		slider.editable = _profile.player_pool_by_hour != null and quality != Quality.ESSENTIAL \
			and (effect == &"lantern" or (quality == Quality.FULL and _profile.lantern_terrain_shadow > 0.))
	if _sabre_slider != null:
		_sabre_slider.set_value_no_signal(_world.showcase._lighting_scale(&"sabre_sun_spread"))
		_sabre_slider.editable = _profile.sabre_sun_spread > 0. and _world.look.stage == 2
	_sync_sole_slider()
	if _actor_ground_slider != null:
		_actor_ground_slider.set_value_no_signal(_world.showcase._lighting_scale(&"actor_ground_light"))
		_actor_ground_slider.editable = _essential_return_enabled() or _interior_return_enabled() or (quality != Quality.ESSENTIAL \
			and _profile.actor_ground_light_by_hour != null and _actor_ground_light != null and _actor_ground_light.supported)
		if _skin_slider != null:
			_skin_slider.set_value_no_signal(_world.showcase._lighting_scale(&"survivor_lamp_wrap"))
			_skin_slider.editable = _actor_ground_slider.editable and quality == Quality.FULL and _actor_ground_slider.value > 0. \
				and _profile.player_pool_by_hour != null and _profile.actor_player_pool_return > 0. and _profile.survivor_lamp_wrap > 0.
		if _actor_lamp_slider != null:
			_actor_lamp_slider.set_value_no_signal(_world.showcase._lighting_scale(&"actor_lamp_spread"))
			_actor_lamp_slider.editable = _actor_ground_slider.editable and quality == Quality.FULL \
				and _actor_ground_slider.value > 0. and _profile.player_pool_by_hour != null \
				and _profile.actor_player_pool_return > 0. and _profile.actor_lamp_spread > 0.
		if _pool_chroma_slider != null:
			_pool_chroma_slider.set_value_no_signal(_world.showcase._lighting_scale(&"actor_pool_chroma"))
			_pool_chroma_slider.editable = _actor_lamp_slider.editable and _actor_lamp_slider.value > 0. and _profile.actor_pool_chroma > 0.
		if _actor_sun_slider != null:
			_actor_sun_slider.set_value_no_signal(_world.showcase._lighting_scale(&"actor_sun_return"))
			_actor_sun_slider.editable = _actor_ground_slider.editable and quality == Quality.FULL \
				and _actor_ground_slider.value > 0. and _profile.actor_sun_return_by_hour != null

	if _display_edge_slider != null:
		_display_edge_slider.set_value_no_signal(_world.showcase._lighting_scale(&"display_edge_strength"))
		_display_edge_slider.editable = quality == Quality.FULL and _profile.adaptive_bloom \
			and RenderingServer.get_current_rendering_method() == "mobile" and RenderingServer.get_rendering_device() != null

	if _night_bloom_slider != null:
		_night_bloom_slider.set_value_no_signal(_world.showcase._lighting_scale(&"night_soft_bloom"))
		_night_bloom_slider.editable = (quality == Quality.FULL and _profile.adaptive_bloom
			and _profile.adaptive_bloom_gain > 0. and _profile.adaptive_bloom_shadow_support_by_hour != null
			and RenderingServer.get_current_rendering_method() == "mobile" and RenderingServer.get_rendering_device() != null)

	if _stone_ledge_slider != null:
		_stone_ledge_slider.set_value_no_signal(_world.showcase._lighting_scale(&"stone_foot_fill"))
		_stone_ledge_slider.editable = _stone_ledge_available()

	if _stone_shelf_slider != null:
		_stone_shelf_slider.set_value_no_signal(_world.showcase._lighting_scale(&"stone_top_shadow_fill"))
		_stone_shelf_slider.editable = _stone_shelf_available()

	if _mist_visibility_slider != null:
		_mist_visibility_slider.set_value_no_signal(_world.showcase._lighting_scale(&"terrain_mist_visibility"))
		_mist_visibility_slider.editable = _mist_visibility_available()

	if _sunlit_mist_slider != null:
		_sunlit_mist_slider.set_value_no_signal(_world.showcase._lighting_scale(&"portable_sunlit_mist"))
		_sunlit_mist_slider.editable = _sunlit_mist_available()

	if _mist_front_slider != null:
		_mist_front_slider.set_value_no_signal(_world.showcase._lighting_scale(&"mist_front_transfer"))
		_mist_front_slider.editable = is_instance_valid(_mist) and _mist.visible and _has_mist_front(_profile)

	if _mist_clearance_slider != null:
		_mist_clearance_slider.set_value_no_signal(_world.showcase._lighting_scale(&"mist_midground_clearance"))
		_mist_clearance_slider.editable = is_instance_valid(_mist) and _mist.visible and _profile.mist_midground_clearance_by_hour != null

	if _mist_depth_slider != null:
		_mist_depth_slider.set_value_no_signal(_world.showcase._lighting_scale(&"mist_depth_sampling"))
		_mist_depth_slider.editable = _mist_depth_available()
	if _twilight_haze_slider != null:
		_twilight_haze_slider.set_value_no_signal(_world.showcase._lighting_scale(&"twilight_ground_haze"))
		_twilight_haze_slider.editable = _twilight_haze_available()
	if _penumbra_slider != null:
		_penumbra_slider.set_value_no_signal(_world.showcase._lighting_scale(&"portable_stone_penumbra"))
		_penumbra_slider.editable = _profile.stone_penumbra_strength > 0. and quality == Quality.FULL
	if _terrain_irradiance_slider != null:
		_terrain_irradiance_slider.set_value_no_signal(_world.showcase._lighting_scale(&"portable_terrain_irradiance"))
		_terrain_irradiance_slider.editable = _profile.terrain_irradiance_by_hour != null and quality != Quality.ESSENTIAL \
			and _world.terrain_light != null and _world.terrain_light.uses_portable_encoding()
	if _wall_sky_tint_slider != null:
		_wall_sky_tint_slider.set_value_no_signal(_world.showcase._lighting_scale(&"portable_wall_sky_tint"))
		_wall_sky_tint_slider.editable = _terrain_irradiance_slider.editable and _profile.stone_wall_sky_tint_by_hour != null

	if _grass_root_contact_slider != null:
		_grass_root_contact_slider.set_value_no_signal(_world.showcase._lighting_scale(&"source_grass_root_match"))
		_grass_root_contact_slider.editable = _grass_palette_available() and _profile.grass_root_contact_by_hour != null
	if _meadow_slider != null:
		_meadow_slider.set_value_no_signal(_world.showcase._lighting_scale(&"meadow_print"))
		_meadow_slider.editable = _meadow_available()
	if _grass_blade_slider != null:
		_grass_blade_slider.set_value_no_signal(_world.showcase._lighting_scale(&"grass_blade_color"))
		_grass_blade_slider.editable = _grass_palette_available() and _profile.grass_blade_by_hour != null
	if _turf_shade_slider != null:
		_turf_shade_slider.set_value_no_signal(_world.showcase._lighting_scale(&"turf_shade_key"))
		_turf_shade_slider.editable = turf_shade_available()
	if _turf_balance_slider != null:
		_turf_balance_slider.set_value_no_signal(_world.showcase._lighting_scale(&"turf_sun_balance"))
		_turf_balance_slider.editable = _grass_palette_available() and _profile.has_turf_balance()

func _mix_slider(parent: VBoxContainer, node_name: String, effect: StringName) -> HSlider:
	var slider := HSlider.new()
	slider.name = node_name
	slider.max_value = 1.
	slider.step = .05
	slider.value_changed.connect(func(value: float): _world.showcase.set_lighting_scale(effect, value))
	slider.drag_started.connect(func(): slider.set_meta(&"before", _world.showcase._lighting_scale(effect)))
	slider.drag_ended.connect(func(changed: bool):
		if changed:
			_world.showcase._settings.remember_edit(_world.showcase.set_lighting_scale.bind(
				effect, slider.get_meta(&"before", 1.))))
	parent.add_child(slider)
	return slider

func _meadow_available() -> bool:
	# Grass tops are sufficient, even before a map has plant instances.
	return _profile.meadow_print_strength > 0. and _world.look.stage == 2 and _world.view_mode == "gameplay" \
		and _world.look.meadow_print_ready() and RenderingServer.get_current_rendering_method() == &"mobile"

func _grass_palette_available() -> bool:
	return _world.look.stage == 2 \
		and _world.view_mode == "gameplay" and _world.look.grass_root_contact_ready() \
		and RenderingServer.get_current_rendering_method() == &"mobile"

func _update_grass_root_contact() -> void:
	var contact := 0.
	var blades := Vector3.ONE
	var lift := 0.
	var pigment := 0.
	if _meadow_available():
		pigment = minf(_profile.meadow_print_strength, 1.) * _world.showcase._lighting_scale(&"meadow_print")
	if _grass_palette_available():
		var hour: float = _world.showcase.hour
		var amount := DayNight.sample_curve(_profile.grass_root_contact_by_hour, fposmod(hour, 24.) / 24., 0.)
		contact = clampf(amount, 0., .6) * _world.showcase._lighting_scale(&"source_grass_root_match")
		blades = _profile.grass_blade_gain(hour, _world.showcase._lighting_scale(&"grass_blade_color"))
		var weight := _profile.turf_balance_weight(hour, weather_weight, _world.showcase._lighting_scale(&"turf_sun_balance"))
		lift = _profile.turf_balance_lift(hour, weight)
	_world.look.set_grass_palette(contact, blades, lift)
	_world.look.set_meadow_print(pigment)

func turf_shade_default() -> float:
	return clampf(_profile.turf_shade_key, 0., 1.) if _profile != null and is_finite(_profile.turf_shade_key) else 0.

func turf_shade_available() -> bool:
	return _world.look.stage == 2 and _world.view_mode == "gameplay" and _world.look.foliage_light_available() \
		and not _world.look.direct_clouds_active() and not _world.look.foliage_light_active() and not _world.showcase._balanced_preview

func _sync_turf_shade() -> void:
	if not DiffuseRegion.owns(self):
		return
	var state := Vector4.ZERO
	var weight := Profile.turf_shade_weight(_world.showcase.hour, weather_weight, _world.showcase._lighting_scale(&"turf_shade_key"))
	if weight > 0. and turf_shade_available():
		var sun: DirectionalLight3D = _world.get_node("Sun")
		if sun.shadow_enabled and sun.is_visible_in_tree() and sun.light_energy > 0.:
			var axis := sun.global_basis.z.normalized()
			state = Vector4(axis.x, axis.y, axis.z, weight)
	if state != _world.showcase._turf_shade_key:
		_world.showcase._turf_shade_key = state
		RenderingServer.global_shader_parameter_set("gaf_portable_turf_shade", state)
		_world.look.set_portable_turf_enabled(state.w > 0.)

func refresh_grass_root_contact_settings() -> void:
	_sync_turf_shade()
	_update_grass_root_contact()
	_refresh_settings()

func _twilight_haze_available() -> bool:
	return is_instance_valid(_mist) and _mist.visible and _profile.twilight_ground_haze != null

func _mist_depth_available() -> bool:
	return is_instance_valid(_mist) and _mist.visible and _profile.mist_depth_sampling_by_hour != null \
		and not _world.showcase._balanced_preview

func _has_mist_front(profile: Profile) -> bool:
	return profile.mist_front_transfer_by_hour != null or profile.mist_front_scatter_by_hour != null

func refresh_mist_settings() -> void:
	_update_spatial_mist()
	_refresh_settings()

func _load_terrain_mist_visibility() -> void:
	var path: String = _world.terrain_mist_visibility_path
	if (not _choices.any(func(profile: Profile) -> bool: return profile.terrain_mist_visibility_by_hour != null)
			or RenderingServer.get_current_rendering_method() != "mobile"
			or RenderingServer.get_rendering_device() == null or path.is_empty() or not ResourceLoader.exists(path)):
		return
	var field := load(path) as TerrainMistVisibility
	if field != null:
		_mist_light_binding = field.binding_for_layout(_world.map_layout_path, _world.geometry)

func _mist_visibility_available() -> bool:
	return (not _mist_light_binding.is_empty() and quality != Quality.ESSENTIAL and _profile.spatial_mist
		and _profile.terrain_mist_visibility_by_hour != null and _world.look.stage == 2)

func _load_sunlit_mist() -> void:
	var path: String = _world.terrain_sunlit_mist_path
	if (path.is_empty() or RenderingServer.get_current_rendering_method() != "mobile"
			or RenderingServer.get_rendering_device() == null or not ResourceLoader.exists(path)
			or not _choices.any(func(profile: Profile) -> bool: return profile.sunlit_mist_by_hour != null)):
		return
	var field := load(path) as TerrainSunlitMist
	if field != null and field.matches_layout(_world.map_layout_path, _world.geometry):
		_sunlit_mist = field
		_mist_sun = _world.get_node("Sun") as DirectionalLight3D

func _sunlit_mist_available() -> bool:
	return (is_instance_valid(_mist) and _mist.visible and _sunlit_mist != null
		and _profile.sunlit_mist_by_hour != null)

func _sunlit_mist_parameters() -> PackedFloat32Array:
	if not _sunlit_mist_available():
		return PackedFloat32Array(TerrainSunlitMist.ZERO)
	var hour: float = _world.showcase.hour
	var gain := clampf(DayNight.sample_curve(_profile.sunlit_mist_by_hour, hour / 24., 0.), 0., .42)
	gain *= _world.showcase._lighting_scale(&"portable_sunlit_mist")
	return _sunlit_mist.parameters(_mist_sun, _mist_sun_energy, hour, gain, maxf(.05, _profile.sunlit_mist_ambient_limit))

func refresh_mist_visibility() -> void:
	_refresh_settings()
	_update_mist_visibility()

func _update_mist_visibility() -> void:
	if _mist_light_binding.is_empty():
		return
	var gain := 0.
	if _mist_visibility_available():
		var phase: float = _world.showcase.hour / 24.
		gain = clampf(DayNight.sample_curve(_profile.terrain_mist_visibility_by_hour, phase, 0.), 0., .8)
		gain *= _world.showcase._lighting_scale(&"terrain_mist_visibility")
	_mist_light_binding.valid = gain > 0.
	_mist_light_binding.ambient_floor = 1. - gain

func _stone_ledge_available() -> bool:
	return (_profile.stone_ledge_occlusion_by_hour != null and quality != Quality.ESSENTIAL
		and _world.look.stage == 2 and RenderingServer.get_current_rendering_method() == "mobile")

func refresh_stone_lighting() -> void:
	_refresh_settings()
	_update_stone_ledge()
	_update_stone_shelf()
	if _world.terrain_light != null:
		_world.terrain_light.refresh()
	_update_stone_penumbra()

func terrain_irradiance_gain() -> float:
	if _profile == null or quality == Quality.ESSENTIAL or _world.showcase._balanced_preview:
		return 0.
	var gain := DayNight.sample_curve(_profile.terrain_irradiance_by_hour, _world.showcase.hour / 24., 0.)
	return clampf(gain, 0., 1.) * _world.showcase._lighting_scale(&"portable_terrain_irradiance")

func terrain_wall_sky_axis() -> Vector2:
	var phase: float = _world.showcase.hour / 24.
	var gain := clampf(DayNight.sample_curve(_profile.stone_wall_sky_tint_by_hour, phase, 0.), 0., 1.)
	gain *= _world.showcase._lighting_scale(&"portable_wall_sky_tint")
	if gain <= 0.:
		return Vector2.ZERO
	var sun := _world.get_node("Sun") as DirectionalLight3D
	var direction := sun.global_basis.z
	var horizontal := Vector2(direction.x, direction.z)
	return horizontal.normalized() * (gain * lerpf(1., .45, _weather.weight))

func prepare_stone_penumbra_shaders() -> void:
	if _penumbra != null and quality == Quality.FULL \
			and _choices.any(func(profile: Profile) -> bool: return profile.stone_penumbra_strength > 0.):
		_penumbra.prepare_shaders(_world.look.penumbra_receiver_shaders(), _mist)


func _update_stone_penumbra() -> void:
	if _penumbra == null:
		return
	var sun := _penumbra_sun
	if (not DiffuseRegion.owns(self) or _profile == null or _profile.stone_penumbra_strength <= 0.
			or quality != Quality.FULL or _world.look.stage != 2 or _world.view_mode != "gameplay"
			or not _penumbra.supports_hour(_world.showcase.hour) or _world.look.direct_clouds_active()
			or (_world.terrain_light != null and _world.terrain_light.is_active()
				and not _world.terrain_light.uses_portable_encoding())
			or sun == null or not sun.visible or not sun.shadow_enabled
			or sun.light_energy <= 0. or sun.light_angular_distance >= .0001):
		_penumbra.restore(_mist)
		return
	var gain := _profile.stone_penumbra_strength * (1. - smoothstep(.1, .6, weather_weight))
	gain *= _world.showcase._lighting_scale(&"portable_stone_penumbra")
	_penumbra.sync(sun.global_basis.z.normalized(), gain, _mist)

func _update_stone_ledge() -> void:
	if not DiffuseRegion.owns(self):
		return
	var strength := 0.
	var tread := 0.
	if _stone_ledge_available():
		var phase: float = _world.showcase.hour / 24.
		var maximum := DayNight.sample_curve(_profile.stone_ledge_occlusion_by_hour, phase, 0.)
		var scale: float = _world.showcase._lighting_scale(&"stone_foot_fill")
		strength = clampf(maximum, 0., .35) * scale
		if _world.view_mode == "gameplay":
			tread = _profile.stone_tread_contact_transport * clampf(maximum / .20, 0., 1.) * scale
	if strength != _stone_ledge_occlusion:
		_stone_ledge_occlusion = strength
		RenderingServer.global_shader_parameter_set("gaf_portable_ledge_occlusion", strength)
	if tread != _stone_tread_contact_transport:
		_stone_tread_contact_transport = tread
		RenderingServer.global_shader_parameter_set("gaf_portable_tread_contact_transport", tread)

func _stone_shelf_available() -> bool:
	return (_stone_shelf_field != null and _profile.stone_shelf_redistribution_by_hour != null
		and _profile.stone_shelf_redistribution > 0. and quality != Quality.ESSENTIAL
		and _world.look.stage == 2 and _world.view_mode == "gameplay")


func _update_stone_shelf() -> void:
	if not DiffuseRegion.owns(self):
		return
	var state := Vector3.ZERO
	if _stone_shelf_available():
		var origin: Vector2 = _world.look.path_map_origin
		var phase: float = _world.showcase.hour / 24.
		var strength := DayNight.sample_curve(_profile.stone_shelf_redistribution_by_hour, phase, 0.)
		strength *= _profile.stone_shelf_redistribution * _world.showcase._lighting_scale(&"stone_top_shadow_fill")
		if is_finite(strength) and strength > 0.:
			state = Vector3(origin.x, origin.y, clampf(strength, 0., 1.))
	if state != _stone_shelf_state:
		_stone_shelf_state = state
		RenderingServer.global_shader_parameter_set("gaf_stone_shelf_state", state)


func display_edge_default() -> float:
	return _profile.display_edge_strength if _profile != null else 0.

func refresh_finish_settings() -> void:
	_refresh_settings()
	_update_finish()

func surface_sky_scale(hour: float, strength: float) -> float:
	return _profile.surface_sky_scale(hour, weather_weight, strength) if _profile != null else 1.

func recipe_selection() -> Dictionary:
	return {"profile": _profile.resource_path, "quality": int(quality)}

func apply_recipe_selection(selection: Dictionary) -> void:
	var path: Variant = selection.get("profile", "")
	var saved_quality: Variant = selection.get("quality", -1)
	if not path is String or path.is_empty() or not saved_quality is int \
			or saved_quality < Quality.ESSENTIAL or saved_quality > Quality.FULL:
		return
	for profile: Profile in _choices:
		if profile.resource_path != path:
			continue
		if profile != _profile or saved_quality != quality:
			quality = saved_quality as Quality
			set_profile(profile)
		return

func set_profile(profile: Profile) -> void:
	if profile == null or profile.use_forest_reference:
		return
	_profile = profile
	var slot := _choices.find(profile)
	if slot >= 0:
		_profile_index = slot
	refresh()
	_release_effects_outside_budget()

# Mobile fog displays the previous solid background on the first frame.
# Draw at reverse-Z far depth only for that frame, matching the distant terrain tint.
func _sync_switch_backdrop() -> void:
	var camera := _world.get_node("Camera3D") as Camera3D
	var env: Environment = _world.get_node("WorldEnvironment").environment
	if not camera.is_current() or camera.projection != Camera3D.PROJECTION_ORTHOGONAL \
			or env.background_mode != Environment.BG_COLOR or not env.fog_enabled \
			or not is_zero_approx(env.fog_sky_affect) or not is_equal_approx(env.background_energy_multiplier, 1.):
		return
	if not is_instance_valid(_switch_backdrop):
		_switch_backdrop = MeshInstance3D.new()
		_switch_backdrop.mesh = QuadMesh.new()
		_switch_backdrop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_switch_backdrop.ignore_occlusion_culling = true
		var mat := ShaderMaterial.new()
		mat.shader = Shader.new()
		mat.shader.code = """
shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_draw_never;
uniform vec3 tint;
void vertex() { POSITION = vec4(VERTEX.xy * 2.0, 0.0, 1.0); }
void fragment() { ALBEDO = tint; }
"""
		_switch_backdrop.material_override = mat
		camera.add_child(_switch_backdrop)
		_switch_backdrop.position.z = -(camera.near + camera.far) * .5
	var c := env.background_color.srgb_to_linear().srgb_to_linear()
	(_switch_backdrop.material_override as ShaderMaterial).set_shader_parameter("tint", Vector3(c.r, c.g, c.b))
	_switch_backdrop.show()
	if not RenderingServer.frame_post_draw.is_connected(_switch_backdrop.hide):
		RenderingServer.frame_post_draw.connect(_switch_backdrop.hide, CONNECT_ONE_SHOT)

func set_quality(value: Quality) -> void:
	if value == quality or value < Quality.ESSENTIAL or value > Quality.FULL:
		return
	quality = value
	refresh()
	_release_effects_outside_budget()

func _release_effects_outside_budget() -> void:
	var finish_allowed := quality == Quality.FULL and _profile.adaptive_bloom \
		and (_profile.local_exposure > 0. or _profile.adaptive_bloom_gain > 0.)
	if not finish_allowed and _finish_effect != null:
		_release_inactive(_finish_effect)
	if (quality == Quality.ESSENTIAL or not _profile.spatial_mist) and is_instance_valid(_mist):
		_mist.suspend()
		_release_inactive(_mist.effect)

# A rapid switch can re-enable the effect before the render thread drains the queue.
func _release_inactive(effect: CompositorEffect) -> void:
	RenderingServer.call_on_render_thread(func() -> void:
		if not effect.enabled:
			effect.release_frame_resources_on_render_thread()
	)

func set_weather(overcast: float, seconds: float = 2.5) -> void:
	var previous := weather_weight
	_weather.set_target(overcast, seconds)
	if weather_weight != previous:
		refresh()

func _process(delta: float) -> void:
	if _belt != null and _belt.lit:
		_world.showcase._update_glass_zoom(_belt, _profile)
	var weather_changed := _weather.advance(delta) and _profile.overcast != null
	# Setting the hour refreshes lighting, mist and the finish with the latest weather.
	if _cycle and _world.look.stage == 2:
		_world.showcase.set_hour(DayNight.advance(_world.showcase.hour, delta, _profile.cycle_minutes * 60.))
		return
	if weather_changed:
		refresh()
		return
	if _shadow_zoom_weight > 0.:
		_update_shadow_zoom()
	if _path_lamppost.support != null and _path_lamppost.fixture.visible and _path_lamppost.support.collision_layer == 0:
		_update_fixture(_world.showcase.hour / 24.)
	_update_local_diffuse()
	_update_finish()
	_update_spatial_mist()
	_update_stone_penumbra()

func _has_sun_course(profile: Profile) -> bool:
	return profile.day_night != null and profile.day_night.has_sun_course_offsets()

func _has_shadow_edge(profile: Profile) -> bool:
	return profile.shadow_edge_blur_by_hour != null \
		or (_mobile_renderer and profile.shadow_zoom_stability_by_hour != null)

func _uses_shadow_grid(sun: DirectionalLight3D) -> bool:
	return _mobile_renderer and RenderSettings.supports_shadow_grid(sun, _profile.shadow_grid_roll_by_hour)

func _update_shadow_zoom() -> void:
	var blur := _shadow_blur_base
	if _shadow_zoom_weight > 0. and _world.view_mode == "gameplay" \
			and _shadow_blur_sun.directional_shadow_mode == DirectionalLight3D.SHADOW_ORTHOGONAL:
		var viewport := _world.get_viewport()
		var camera := viewport.get_camera_3d()
		var extent := viewport.get_visible_rect().size
		if camera != null and camera.projection == Camera3D.PROJECTION_ORTHOGONAL and extent.x > 0. and extent.y > 0.:
			var aspect := extent.aspect()
			var span := Vector2(aspect, 1.) if camera.keep_aspect == Camera3D.KEEP_HEIGHT else Vector2(1., 1. / aspect)
			var depth := camera.far - camera.near
			var anchor: float = _world.CAMERA_SIZE_DEFAULT
			# A single directional shadow map covers the bounding sphere of the orthographic view volume.
			var reference_squared := (anchor * span).length_squared() + depth * depth
			var current_squared := (camera.size * span).length_squared() + depth * depth
			blur *= lerpf(1., sqrt(reference_squared / current_squared), _shadow_zoom_weight)
	if not is_equal_approx(_shadow_blur_sun.shadow_blur, blur):
		_shadow_blur_sun.shadow_blur = blur

func refresh_player_pool() -> void:
	_update_player_pool(_world.showcase.hour)
	_update_spatial_mist()
	_refresh_settings()


func tree_gap_fill() -> float:
	if _profile == null or not is_finite(_profile.cue_leaf_fill):
		return 0.
	return clampf(_profile.cue_leaf_fill, 0., 1.) * _world.showcase._lighting_scale(&"cue_leaf_fill")


func tree_day_gain() -> Vector3:
	return _profile.canopy_day_gain if _profile != null else Vector3.ONE


func tree_cue_response(hour: float) -> Vector2:
	if _profile == null or _profile.canopy_cue_lift_by_hour == null:
		return Vector2.ONE
	return _profile.canopy_response(hour, _world.showcase._lighting_scale(&"canopy_cue_lift"))


func tree_cue_gain() -> float:
	return clampf(_profile.tree_silhouette_gain, 0., 16.) if is_finite(_profile.tree_silhouette_gain) else 1.


func sole_strength() -> float:
	if quality != Quality.FULL or _world.view_mode != "gameplay" or _world.look.stage != 2 \
			or _profile == null or not is_finite(_profile.sole_contact_strength):
		return 0.
	return clampf(_profile.sole_contact_strength, 0., .75)


func _sync_sole_slider() -> void:
	if _foot_slider != null:
		_foot_slider.set_value_no_signal(_world.showcase._lighting_scale(&"foot_contact"))
		_foot_slider.editable = sole_strength() > 0.


func refresh_sole_settings() -> void:
	_sync_sole_slider()
	if _world.showcase.player_contact != null:
		_world.showcase.player_contact.refresh()


func tree_cue_strength() -> float:
	if _world.view_mode != "gameplay" or _world.look.stage != 2 or quality == Quality.ESSENTIAL \
			or _profile == null or not is_finite(_profile.tree_silhouette_strength):
		return 0.
	return clampf(_profile.tree_silhouette_strength, 0., 1.)


func follow_leaf_opening(focus: Vector3, camera: Camera3D) -> void:
	var active: bool = _world.view_mode == "gameplay" and camera.is_current()
	if not active or _world.look.stage != 2 or _profile == null:
		_world.look.set_leaf_opening(Vector4.ZERO)
		return
	var state := Vector4(focus.x, focus.y + .92, focus.z, _leaf_radius)
	# A zero on an available brush slider deliberately closes both openings.
	if _profile.leaf_opening_radius != 0.:
		_world.look.set_leaf_opening(state if _leaf_radius > 0. else Vector4.ZERO)
		return
	# No brush control. Only authored roofs and crowns follow the actor.
	var crown := Vector4.ZERO
	if _world.look.has_tree_canopy() and is_finite(_profile.tree_opening_radius) and _profile.tree_opening_radius > 0.:
		crown = Vector4(state.x, state.y, state.z, minf(_profile.tree_opening_radius, 1.))
	var roof := Vector4(state.x, state.y, state.z, 1.) if _world.look.has_leaf_roof() else Vector4.ZERO
	_world.look.set_leaf_opening(Vector4.ZERO, roof, crown)

func _refresh_leaf_opening() -> void:
	if not _mobile_renderer or not _world.geometry.has_imported_leaf_blocks():
		return
	_leaf_radius = 0.
	if _world.look.stage == 2 and is_finite(_profile.leaf_opening_radius):
		_leaf_radius = clampf(_profile.leaf_opening_radius, 0., 1.) \
			* _world.showcase._lighting_scale(&"portable_leaf_opening")
	follow_leaf_opening(_world.presentation.player_position(), _world.get_node("Camera3D"))

func _has_leaf_lamp(profile: Profile) -> bool:
	return profile.player_pool_by_hour != null and is_finite(profile.night_leaf_lamp_shoulder_strength) \
		and profile.night_leaf_lamp_shoulder_strength > 0.

func _apply_pool_falloff(power: float) -> void:
	# Mist already has finite falloff. Keep its authored source independent
	# of the normalization needed by the native OmniLight on solid surfaces.
	_pool_source_power = power
	_pool_source_radius = clampf(_profile.player_pool_radius, 3., 12.)
	var softness := 0.
	if is_finite(_profile.player_pool_softness) and _profile.player_pool_softness > 0.:
		softness = clampf(_profile.player_pool_softness * _world.showcase._lighting_scale(&"portable_pool_softness"), 0., 1.)
	var radius := _pool_source_radius
	var gain := 1.
	if softness > 0.:
		# Match the old light on the ring of ground around the feet. Tighten
		# the quartic window to avoid brightening distant grass on wide pools.
		var pivot := minf(3.15, radius * .55)
		var trim := _profile.player_pool_range_trim
		trim = clampf(trim, 0., .15) if is_finite(trim) else .15
		radius -= minf(radius * trim, maxf(0., radius - 5.5)) * softness
		var original := 1. - pow(pivot / _pool_source_radius, 4.)
		var adjusted := 1. - pow(pivot / radius, 4.)
		gain = pow(original / adjusted, 2.) / pow(pivot, softness)
	_player_pool.omni_attenuation = 1. - softness
	_player_pool.omni_range = radius
	_player_pool.light_energy = power * gain


func register_player_meshes(meshes: Array[MeshInstance3D]) -> void:
	if _actor_ground_light != null:
		_actor_ground_light.register_meshes(meshes)


var _belt: Node3D
var _belt_checked := false

func _sync_belt(power: float) -> void:
	if not OS.has_feature("editor"):
		return
	if not _belt_checked and _world.player.get("primary_ready") == true:
		_belt_checked = true
		_belt = _world.player.get("lantern")
	if _profile.cuboid_lantern and not _belt_checked and _mobile_renderer:
		_belt_checked = true
		var rig := _world.player.get_node_or_null("Visual/Model/Player_Cuboid_Rig/Skeleton3D") as Skeleton3D
		if rig != null:
			_belt = preload("res://scripts/world_map_player_lantern.gd").new()
			add_child(_belt)
			_belt.setup(_world.player, rig)
			if not _belt.ready_private:
				_belt.free()
				_belt = null
	if _belt == null:
		return
	var relative_power := power / maxf(.001, _profile.player_pool_energy)
	# Legacy cuboid presets used a fixed 16% ramp. Keep it for unset profiles.
	var fade := _profile.lantern_glass_fade_below
	var glow := _profile.lantern_glass_scale(relative_power) if is_finite(fade) and fade > 0. \
		else smoothstep(0., .16, relative_power)
	_belt.set_lit(_profile.cuboid_lantern and glow > 0.)
	var compression: float = _profile.lamp_highlight_compression * _world.showcase._lighting_scale(&"lamp_highlights")
	_belt.set_emission_gain(_world.showcase.LANTERN_EMISSION_GAIN * glow, compression)
	var kai = _world.showcase._kai_skin
	if kai != null and kai.visible:
		kai.set_lantern_gain(glow if _profile.cuboid_lantern else 0., compression)

func _update_player_pool(hour: float) -> void:
	_apply_player_pool(hour)
	if _actor_ground_light != null and _world.player.get("primary_ready") == true:
		var gain: float = _profile.survivor_lamp_wrap * _world.showcase._lighting_scale(&"survivor_lamp_wrap")
		_actor_ground_light.set_skin_gain(gain if quality == Quality.FULL and _world.look.stage == 2 else 0.)


func _apply_player_pool(hour: float) -> void:
	var power := 0.
	if _mobile_renderer and _profile.player_pool_by_hour != null and quality != Quality.ESSENTIAL \
			and _world.look.stage == 2 and _world.view_mode == "gameplay":
		var lamp_hour := _profile.lantern_sample_hour(hour, _world.showcase._lighting_scale(&"lantern_rise"))
		power = clampf(DayNight.sample_curve(_profile.player_pool_by_hour, lamp_hour / 24., 0.), 0., 1.) \
			* _profile.player_pool_energy * _world.showcase._lighting_scale(&"lantern")
		if is_finite(_profile.player_pool_contrast_gain) and _profile.player_pool_contrast_gain != 1.:
			power *= lerpf(1., clampf(_profile.player_pool_contrast_gain, 0., 2.),
				_world.showcase._lighting_scale(&"portable_moon_balance"))
	_sync_belt(power if is_finite(power) else 0.)
	_leaf_lamp_strength = 0.
	if not is_finite(power) or power <= 0.:
		_pool_source_power = 0.
		if _player_pool != null and _player_pool.visible:
			_world.look.set_leaf_player_lamp(Vector4.ZERO)
			_world.look.set_turf_pool(Vector4.ZERO, 0.)
			if _actor_ground_light != null:
				_actor_ground_light.set_player_pool(null, 0.)
			_player_pool.hide()
			_player_pool.light_energy = 0.
			_world.showcase.apply_player_shadow(_player_pool, 0.)
			RenderingServer.frame_pre_draw.disconnect(_follow_player)
		return
	if _world.geometry.has_imported_leaf_blocks() and _has_leaf_lamp(_profile):
		_leaf_lamp_strength = clampf(_profile.night_leaf_lamp_shoulder_strength, 0., 1.) \
			* _world.showcase._lighting_scale(&"night_leaf_lamp_shoulder")
	if _player_pool == null:
		_player_pool = _world.showcase.create_player_light()
		_player_pool.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(_player_pool)
	if _actor_ground_light != null:
		var gain: float = _profile.actor_player_pool_return
		if quality == Quality.FULL and gain > 0. and _profile.lantern_ground_return_by_hour != null:
			var moon := _profile.moon_balance_weight(hour, _world.showcase._lighting_scale(&"portable_moon_balance"))
			gain = lerpf(gain, 1., _profile.lantern_handoff_weight(hour, moon))
		gain *= _world.showcase._lighting_scale(&"actor_ground_light")
		var spread: float = _profile.actor_lamp_spread * _world.showcase._lighting_scale(&"actor_lamp_spread")
		_actor_ground_light.set_player_pool(_player_pool, gain if quality == Quality.FULL else 0.,
			spread, _profile.actor_lamp_side_return)
	_turf_weight = 0.
	if is_finite(_profile.night_turf_lamp_chroma) and _profile.night_turf_lamp_chroma > 1.:
		_turf_weight = clampf((_profile.night_turf_lamp_chroma - 1.) / .8, 0., 1.) * _world.showcase.moonlight_weight(hour) \
			* _world.showcase._lighting_scale(&"lantern_grass_tone") * smoothstep(0., 1., power)
	_player_pool.light_color = _profile.player_pool_color
	_apply_pool_falloff(power)
	_pool_shadow = clampf(_profile.lantern_terrain_shadow, 0., 1.) \
		* _world.showcase._lighting_scale(&"lantern_terrain_shadow") if quality == Quality.FULL else 0.
	if not _player_pool.visible:
		_player_pool.show()
		RenderingServer.frame_pre_draw.connect(_follow_player)
	_follow_player()


func _follow_player() -> void:
	# Follow the final interpolated pose, including when both the clock and weather are paused.
	var review = _world.showcase
	_player_pool.global_position = review.overhead_light_origin()
	var camera := _world.get_node("Camera3D") as Camera3D
	review.apply_player_shadow(_player_pool, _pool_shadow if camera.is_current() else 0.)
	if _turf_weight > 0. and camera.is_current():
		var origin := _player_pool.global_position
		var blockers := PackedByteArray()
		if _player_pool.shadow_enabled:
			blockers = _world.geometry.mist_blockers(origin, _player_pool.shadow_opacity)
		var radius := _player_pool.omni_range
		_world.look.set_turf_pool(Vector4(origin.x, origin.y, origin.z, 1. / (radius * radius)), _turf_weight, blockers)
	else:
		_world.look.set_turf_pool(Vector4.ZERO, 0.)
	if _world.geometry.has_imported_leaf_blocks():
		var pos := _player_pool.global_position
		_world.look.set_leaf_player_lamp(Vector4(pos.x, pos.y, pos.z, _leaf_lamp_strength) \
			if _leaf_lamp_strength > 0. and camera.is_current() else Vector4.ZERO)


func _has_actor_ground_settings() -> bool:
	if not ActorGroundLight.available():
		return false
	for profile in _choices:
		if profile.actor_ground_light_by_hour != null or (_has_interiors and profile.interior_actor_return_by_hour != null):
			return true
	return false


func set_actor_ground_scale(value: float) -> void:
	_world.showcase.set_lighting_scale(&"actor_ground_light", value)


func _essential_return_enabled() -> bool:
	return quality == Quality.ESSENTIAL and _mobile_renderer and _world.look.stage == 2 \
		and _world.view_mode == "gameplay" and _profile.essential_actor_return > 0. \
		and _profile.actor_ground_light_by_hour != null and _profile.player_pool_by_hour != null


func _interior_return_enabled() -> bool:
	return _has_interiors and _profile.interior_actor_return_by_hour != null \
		and _world.look.stage == 2 and _world.view_mode == "gameplay"


func _follow_interior() -> void:
	if _interior_return != Vector3.ZERO:
		_world.look.set_night_return(_night_return + _interior_return * _world.geometry.interior_reflection)


func _refresh_face_sky() -> void:
	_night_return = Vector3.ZERO
	_interior_return = Vector3.ZERO
	if _essential_return_enabled() or _interior_return_enabled():
		var env: Environment = _world.get_node("WorldEnvironment").environment
		var light := env.ambient_light_color.srgb_to_linear() * env.ambient_light_energy
		var sky := Vector3(light.r, light.g, light.b)
		var scale: float = _world.showcase._lighting_scale(&"actor_ground_light")
		if _essential_return_enabled():
			_night_return = _profile.night_actor_return(_world.showcase.hour, sky, scale)
		if _interior_return_enabled():
			_interior_return = _profile.interior_actor_return(_world.showcase.hour, sky, scale)
	if _interior_return == Vector3.ZERO:
		_world.look.set_night_return(_night_return)
	else:
		_follow_interior()
	if _actor_ground_light != null and _world.player.get("primary_ready") == true:
		var gameplay: bool = _mobile_renderer and _world.look.stage == 2 and _world.view_mode == "gameplay"
		var sky_gain := 0.
		if gameplay and quality == Quality.FULL and _profile.survivor_sky_by_hour != null:
			sky_gain = DayNight.sample_curve(_profile.survivor_sky_by_hour, _world.showcase.hour / 24., 0.)
			sky_gain *= _world.showcase._lighting_scale(&"actor_ground_light") * _world.showcase._lighting_scale(&"actor_sun_return")
		_actor_ground_light.set_face_sky(_profile.survivor_sky_wrap, _profile.survivor_sky_cover, gameplay, sky_gain)


func refresh_actor_ground_settings() -> void:
	_update_actor_ground_light(_world.showcase.hour)
	_refresh_face_sky()
	_update_player_pool(_world.showcase.hour)
	_update_actor_fixture_source()
	_refresh_settings()


func _update_actor_ground_light(hour: float) -> void:
	var curve := _profile.actor_ground_light_by_hour
	if _actor_ground_light == null and curve != null and ActorGroundLight.available():
		_actor_ground_light = ActorGroundLight.new()
		add_child(_actor_ground_light)
		_actor_ground_light.setup(_world)
	if _actor_ground_light == null:
		return
	var power := 0.
	if quality != Quality.ESSENTIAL and _world.look.stage == 2 and _world.view_mode == "gameplay":
		power = DayNight.sample_curve(curve, hour / 24., 0.)
		power *= lerpf(1., _profile.actor_ground_light_cloudy_scale, weather_weight)
		if curve != null and quality == Quality.FULL and weather_weight > 0. and _profile.actor_cloud_floor_by_hour != null:
			var floor_gain := DayNight.sample_curve(_profile.actor_cloud_floor_by_hour, hour / 24., 0.)
			power = maxf(power, clampf(floor_gain, 0., .85) * weather_weight)
		power *= _world.showcase._lighting_scale(&"actor_ground_light")
	var sun_gain := 0.
	if power > 0. and quality == Quality.FULL and _profile.actor_sun_return_by_hour != null:
		sun_gain = DayNight.sample_curve(_profile.actor_sun_return_by_hour, hour / 24., 0.)
		sun_gain *= _world.showcase._lighting_scale(&"actor_ground_light") * _world.showcase._lighting_scale(&"actor_sun_return")
	var near_gain := _profile.actor_lamp_near_return
	_actor_ground_light.side_near_gain = clampf(near_gain, 0., 1.) if is_finite(near_gain) else 0.
	var pivot := _profile.actor_lamp_near_pivot
	_actor_ground_light.side_near_pivot = clampf(pivot, 0., 1.5) if is_finite(pivot) else 0.
	var lateral := 0.
	if sun_gain > 0. and _profile.actor_side_daylight_by_hour != null:
		lateral = DayNight.sample_curve(_profile.actor_side_daylight_by_hour, hour / 24., 0.)
	_actor_ground_light.set_sun_gain(sun_gain, hour, lateral)
	var lift := _profile.actor_sun_return_lift
	_actor_ground_light.sun_return_lift = clampf(lift, 0., .65) if sun_gain > 0. and is_finite(lift) else 0.
	_actor_ground_light.set_power(power)
	_actor_ground_light.pool_chroma = clampf(_profile.actor_pool_chroma * _world.showcase._lighting_scale(&"actor_pool_chroma"), 0., 1.) if is_finite(_profile.actor_pool_chroma) else 0.


func _update_actor_fixture_source() -> void:
	if _actor_ground_light == null:
		return
	var source := _path_lamppost.light
	if not is_instance_valid(source) or not source.is_visible_in_tree():
		source = _path_fixture.light
	var gain: float = _profile.actor_fixture_return * _world.showcase._lighting_scale(&"actor_ground_light")
	_actor_ground_light.set_fixture_source(source, gain)


func _uses_sky_blend() -> bool:
	return _profile.has_sky_blend() and _profile.day_night != null \
		and _profile.day_night.ambient_color != null and _profile.day_night.ambient_color.get_point_count() > 0


func _ambient_rgb(hour: float) -> Vector3:
	var linear := _profile.day_night.ambient_color.sample(hour / 24.).srgb_to_linear()
	return Vector3(linear.r, linear.g, linear.b)


func refresh() -> void:
	var hour: float = _world.showcase.hour
	_refresh_leaf_opening()
	_update_actor_ground_light(hour)
	_update_player_pool(hour)
	_update_grass_root_contact()
	_refresh_settings()
	_update_stone_ledge()
	_update_stone_shelf()
	_update_mist_visibility()
	if is_instance_valid(_exterior_ground):
		_exterior_ground.visible = (quality != Quality.ESSENTIAL and _world.look.stage == 2
			and _world.view_mode == "gameplay")
		_exterior_ground.set_mist_edge_weight(DayNight.sample_curve(_profile.exterior_mist_edge_by_hour, hour / 24., 0.))
		_exterior_ground.set_tread_contact_weight(DayNight.sample_curve(_profile.exterior_tread_contact_by_hour, hour / 24., 0.))
	if _world.look.stage != 2:
		_interior_return = Vector3.ZERO
		if _actor_ground_light != null:
			_actor_ground_light.set_face_sky(0.)
		_world.look.set_night_return(Vector3.ZERO)
		_shadow_zoom_weight = 0.
		_world.showcase.sync_cliff_vista(false)
		_update_local_diffuse()
		_update_fixture(0.)
		_update_actor_fixture_source()
		_update_spatial_mist()
		_update_finish()
		_update_stone_penumbra()
		_sync_turf_shade()
		return
	var env: Environment = _world.get_node("WorldEnvironment").environment
	var sun: DirectionalLight3D = _world.get_node("Sun")
	var p := _palette.sample(hour, {}, true)
	RenderSettings.apply_lighting(sun, env, p, _noon, _profile.noon_sun_rotation, _profile.noon_sun_color,
		_profile.noon_sun_energy, _profile.noon_ambient_color, _profile.noon_ambient_energy)
	var time := hour / 24.
	var shadow_shape: float = clampf(DayNight.sample_curve(_profile.day_shadow_shape_by_hour, time, 0.), 0., 1.) \
		* _world.showcase._lighting_scale(&"day_shadow_shape")
	var blur := _weather.shadow_blur(_profile.overcast, _profile.shadow_blur, hour)
	var edge_strength: float = _world.showcase._lighting_scale(&"portable_shadow_edge")
	blur *= _profile.shadow_edge_blur_hour_scale(hour, edge_strength)
	var opacity := _weather.shadow_opacity(_profile.overcast, _profile.shadow_opacity, hour)
	_shadow_blur_sun = sun
	_shadow_blur_base = blur * (1. + _profile.day_shadow_blur_gain * shadow_shape)
	_shadow_zoom_weight = clampf(DayNight.sample_curve(_profile.shadow_zoom_stability_by_hour, time, 0.), 0., 1.) \
		* edge_strength if _mobile_renderer else 0.
	_update_shadow_zoom()
	sun.shadow_opacity = lerpf(opacity, 1., _profile.day_shadow_opacity_mix * shadow_shape)
	var sky := _profile.noon_sky_color * Color(p.sky) / Color(_noon.sky)
	var fog_color := _profile.noon_fog_color * Color(p.fog) / Color(_noon.fog)
	var exposure := _profile.exposure * float(p.exposure) / float(_noon.exposure)
	var day_night := _profile.day_night
	var rotation := sun.rotation_degrees
	if day_night != null:
		sun.light_color = day_night.sample_color(day_night.sun_color, time, sun.light_color)
		env.ambient_light_color = day_night.sample_color(day_night.ambient_color, time, env.ambient_light_color)
		if _uses_sky_blend():
			var original := env.ambient_light_color.srgb_to_linear()
			var current := Vector3(original.r, original.g, original.b)
			var mixed := _profile.blend_sky(hour, current, _ambient_rgb, _world.showcase._lighting_scale(&"sky_blend"))
			if mixed != current:
				env.ambient_light_color = Color(mixed.x, mixed.y, mixed.z, original.a).linear_to_srgb()
		sky = day_night.sample_color(day_night.sky_color, time, sky)
		fog_color = day_night.sample_color(day_night.fog_color, time, fog_color)
		exposure = day_night.sample_curve(day_night.exposure, time, exposure)
		rotation = day_night.sample_sun_rotation(rotation, time, _world.showcase._lighting_scale(&"sun_course_adjustment"))
	if _uses_shadow_grid(sun):
		rotation.z += RenderSettings.shadow_roll_degrees(_profile.shadow_grid_roll_by_hour, time,
			_world.showcase._lighting_scale(&"portable_shadow_grid"))
	if rotation != sun.rotation_degrees:
		sun.rotation_degrees = rotation
	var key_scale := DayNight.sample_curve(_profile.key_energy_by_hour, time, 1.)
	sun.light_energy *= maxf(0., key_scale)
	if _profile.dusk_key_departure_shape > 0.:
		sun.light_energy *= _profile.portable_dusk_scale(hour, _world.showcase._lighting_scale(&"dusk_key_fade"))
	if _profile.twilight_sky_ratio != Vector3.ZERO:
		_profile.apply_twilight_sky(env, hour, _world.showcase._lighting_scale(&"twilight_sky_chroma"))
	env.ambient_light_energy *= _profile.ambient_hour_scale(hour)
	if _profile.evening_balance_reduction != Vector2.ZERO:
		var evening := _profile.evening_light_scale(hour, _world.showcase._lighting_scale(&"evening_balance"))
		sun.light_energy *= evening.x
		env.ambient_light_energy *= evening.y
	var fog_density := _profile.noon_fog_density * float(p.fog_amount) / float(_noon.fog_amount)
	var fog_scale := DayNight.sample_curve(_profile.fog_density_by_hour, time, 1.)
	fog_density *= maxf(0., fog_scale)
	var saturation := _profile.saturation * float(p.saturation) / float(_noon.saturation)
	var old_sky := env.background_color
	env.background_color = sky
	_fog_revision += 1
	env.fog_enabled = _fog_enabled
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_curve = _profile.fog_depth_curve
	env.fog_light_energy = _profile.fog_light_energy
	RenderSettings.apply_depth_fog(env, fog_color, fog_density, _profile.fog_depth_m.x,
		maxf(_profile.fog_depth_m.y, _profile.fog_depth_m.x + .1))
	env.tonemap_mode = _profile.tonemap
	env.tonemap_exposure = clampf(exposure, .1, 4.)
	env.adjustment_enabled = true
	env.adjustment_color_correction = _profile.color_correction
	RenderSettings.apply_grade(env, _profile.contrast, saturation)
	RenderSettings.apply_bloom(env, _profile.glow_intensity > 0.,
		_profile.glow_intensity, _profile.glow_bloom, _profile.glow_hdr_threshold)
	_weather.apply_lighting(_profile.overcast, sun, env, hour)
	_mist_sun_energy = sun.light_energy
	sun.light_energy *= _profile.surface_sun_scale(hour, _world.showcase._lighting_scale(&"surface_sun"))
	env.ambient_light_color = _profile.twilight_ambient_color(hour, env.ambient_light_color,
		_world.showcase._lighting_scale(&"twilight_ambient"), weather_weight)
	env.ambient_light_color = _profile.tint_ambient(hour, env.ambient_light_color,
		_world.showcase._lighting_scale(&"ambient_tint_by_hour"))
	env.ambient_light_color = _profile.evening_sky_color(hour, env.ambient_light_color,
		_world.showcase._lighting_scale(&"evening_balance"))
	var moon := 0.
	if _profile.moon_balance_by_hour != null:
		moon = _profile.moon_balance_weight(hour, _world.showcase._lighting_scale(&"portable_moon_balance"))
		sun.light_color = Profile.moon_light_color(sun.light_color, _profile.moon_key_rgb, moon)
		env.ambient_light_color = Profile.moon_light_color(env.ambient_light_color, _profile.moon_sky_rgb, moon)
	if _world.ambient != null:
		_world.ambient.refresh()
	# Resolve the new key direction and ambient energy before sampling a time jump.
	_refresh_face_sky()
	# Keep the native fallback in the same density range as the spatial mist across the day.
	var fog_gain := 1.
	if quality == Quality.ESSENTIAL and _profile.spatial_mist:
		fog_gain = _fallback_fog_gain(time)
	env.fog_density *= fog_gain
	_weather.apply_air(_profile.overcast, env, fog_gain)
	# Ignore gradual clock changes. A second edit in the same frame must update the pending tint.
	if _mobile_renderer:
		if not env.fog_enabled:
			env.background_color = RenderSettings.mobile_clear_color(env, env.background_color)
		var change := env.background_color - old_sky
		if (_switch_backdrop != null and _switch_backdrop.visible) or maxf(absf(change.r), maxf(absf(change.g), absf(change.b))) > .008:
			_sync_switch_backdrop()
	if moon > 0. and is_finite(_profile.moon_saturation_scale):
		env.adjustment_saturation *= lerpf(1., clampf(_profile.moon_saturation_scale, 0., 1.), moon)
	env.fog_density = clampf(env.fog_density, 0., 1.)
	_world.showcase.sync_cliff_vista(quality != Quality.ESSENTIAL)
	_update_fixture(time)
	_update_actor_fixture_source()
	_prepare_spatial_mist(env, fog_color, time)
	if _profile.mist_startup_clear_retention != null and is_instance_valid(_mist) and _mist.visible and not _mist._gate:
		if not RenderingServer.frame_pre_draw.is_connected(_apply_startup_fog):
			RenderingServer.frame_pre_draw.connect(_apply_startup_fog, CONNECT_ONE_SHOT)
	_update_local_diffuse()
	_update_finish()
	_update_stone_penumbra()
	_sync_turf_shade()

func _fallback_fog_gain(time: float) -> float:
	var clear_scale := DayNight.sample_curve(_profile.essential_fog_scale_by_hour, time, 1.)
	var overcast_scale := DayNight.sample_curve(_profile.essential_overcast_fog_scale_by_hour, time, 1.)
	return _profile.essential_fog_scale * maxf(0., clear_scale) * lerpf(1., maxf(0., overcast_scale), _weather.weight)

# Wait until all settings edits for this frame have settled. Keep native fog
# close to the spatial field while the render thread allocates its first grid.
func _apply_startup_fog() -> void:
	if not is_inside_tree() or _profile.mist_startup_clear_retention == null or not is_instance_valid(_mist) \
			or not _mist.visible or _mist._gate or quality == Quality.ESSENTIAL or not _mist.failure().is_empty():
		return
	var env: Environment = _world.get_node("WorldEnvironment").environment
	var density := env.fog_density
	var time: float = _world.showcase.hour / 24.
	var retain := DayNight.sample_curve(_profile.mist_startup_clear_retention, time, 0.)
	env.fog_density *= lerpf(clampf(_fallback_fog_gain(time), 0., 1.), 1., clampf(retain, 0., 1.) * (1. - _weather.weight))
	# A post-draw observer may already have applied another biome or weather edit.
	var revision := _fog_revision
	var temporary := env.fog_density
	RenderingServer.frame_post_draw.connect(func() -> void:
		if revision == _fog_revision and env.fog_density == temporary:
			env.fog_density = density
	, CONNECT_ONE_SHOT)

func _update_local_diffuse() -> void:
	if not DiffuseRegion.owns(self):
		return
	var source := Vector4.ZERO
	var bounds := Vector4.ZERO
	var ambient := Vector3.ZERO
	var region = _world.local_diffuse_region
	var gain := 0.0
	if _allow_local_diffuse and quality != Quality.ESSENTIAL and _world.look.stage == 2 \
			and _world.view_mode == "gameplay" \
			and _profile.local_diffuse_strength > 0. and RenderingServer.get_current_rendering_method() == "mobile":
		var time: float = _world.showcase.hour / 24.
		gain = _profile.local_diffuse_strength * clampf(DayNight.sample_curve(_profile.local_diffuse_by_hour, time, 1.), 0., 1.)
		if _profile.overcast != null:
			gain *= lerpf(1., _profile.overcast.local_diffuse_scale, weather_weight)
	if gain > 0. and region != null and region.is_valid():
		source = region.source(gain)
		bounds = region.bounds()
	_additional_diffuse_source = DiffuseRegion.publish_additional(_world.additional_local_diffuse_region, gain, _additional_diffuse_source)
	if source.w > 0. or _additional_diffuse_source.w > 0.:
		var env: Environment = _world.get_node("WorldEnvironment").environment
		var linear := env.ambient_light_color.srgb_to_linear()
		ambient = Vector3(linear.r, linear.g, linear.b) * env.ambient_light_energy
	if bounds != _local_diffuse_bounds:
		_local_diffuse_bounds = bounds
		RenderingServer.global_shader_parameter_set("gaf_local_diffuse_region", bounds)
	if ambient != _local_diffuse_ambient:
		_local_diffuse_ambient = ambient
		RenderingServer.global_shader_parameter_set("gaf_local_diffuse_ambient", ambient)
	if source != _local_diffuse_source:
		_local_diffuse_source = source
		RenderingServer.global_shader_parameter_set("gaf_local_diffuse_source", source)

func _update_finish() -> void:
	var camera := _world.get_node("Camera3D") as Camera3D
	var env: Environment = _world.get_node("WorldEnvironment").environment
	var combined: bool = _world.look.stage == 2
	var weight := 1.
	if _profile.adaptive_bloom_by_hour != null:
		weight = clampf(_profile.adaptive_bloom_by_hour.sample(_world.showcase.hour / 24.), 0., 1.)
	var wanted: bool = combined and quality == Quality.FULL and _allow_adaptive_bloom and _profile.adaptive_bloom and weight > 0. \
		and _world.view_mode == "gameplay" and camera.is_current() \
		and (_profile.local_exposure > 0. or _profile.adaptive_bloom_gain > 0.) \
		and RenderingServer.get_current_rendering_method() == "mobile" \
		and RenderingServer.get_rendering_device() != null
	if wanted and _finish_effect == null:
		_ensure_compositor(camera)
		_finish_effect = LocalExposure.new()
		var chain := _finish_compositor.compositor_effects.duplicate()
		chain.append(_finish_effect)
		_finish_compositor.compositor_effects = chain
	if _finish_effect != null:
		wanted = wanted and camera.compositor == _finish_compositor and _finish_effect.failure().is_empty()
		_finish_effect.enabled = wanted
		if wanted:
			var strength := _profile.local_exposure * weight
			if not is_equal_approx(_finish_effect._review_strength, strength):
				_finish_effect.set_review_strength(strength)
			_finish_effect.set_air_bloom(_profile.adaptive_bloom_gain > 0.)
			var balance := _profile.bloom_balance_at(_world.showcase.moonlight_weight(_world.showcase.hour))
			_finish_effect.set_air_bloom_response(_profile.adaptive_bloom_gain * weight * balance.x)
			_finish_effect.set_bloom_local_response(Profile.balanced_bloom_response(_profile.adaptive_bloom_response, balance.z))
			_finish_effect.set_bloom_prefilter(_profile.adaptive_bloom_prefilter)
			var phase: float = _world.showcase.hour / 24.
			var shadow_support := DayNight.sample_curve(_profile.adaptive_bloom_shadow_support_by_hour, phase, 0.)
			_finish_effect.set_bloom_shadow_support(shadow_support * _world.showcase._lighting_scale(&"night_soft_bloom"))
			_finish_effect.set_air_bloom_spread(_profile.adaptive_bloom_spread * balance.y)
			_finish_effect.set_scene_edges(_world.showcase._lighting_scale(&"display_edge_strength") * weight,
				env.tonemap_exposure)
	if combined:
		# Keep native glow until the custom pass has completed one successful frame.
		var custom_bloom := false
		if wanted and _profile.adaptive_bloom_gain > 0.:
			var state := _finish_effect.snapshot()
			custom_bloom = state.frames > 0 and state.bytes > 0
		var native_weight := 1. - weight if custom_bloom else 1.
		env.glow_enabled = _profile.glow_intensity > 0. and native_weight > 0.
		env.glow_intensity = _profile.glow_intensity * native_weight
		env.glow_bloom = _profile.glow_bloom * native_weight
		_update_native_glow_limits(env)

func _update_native_glow_limits(env: Environment) -> void:
	var env_id := env.get_instance_id()
	if env_id != _native_glow_environment_id:
		_native_glow_environment_id = env_id
		_native_glow_limits = Vector2(env.glow_hdr_scale, env.glow_hdr_luminance_cap)
	var mix := 0.
	var track := _profile.balanced_night_glow_by_hour
	if track != null and quality == Quality.BALANCED and _world.view_mode == "gameplay" \
			and RenderingServer.get_current_rendering_method() == "mobile":
		mix = clampf(track.sample(_world.showcase.hour / 24.), 0., 1.) \
			* _world.showcase._lighting_scale(&"night_soft_bloom")
	var threshold := lerpf(_profile.glow_hdr_threshold, _profile.balanced_night_glow_threshold, mix)
	var knee := lerpf(_native_glow_limits.x, _profile.balanced_night_glow_knee, mix)
	var cap := lerpf(_native_glow_limits.y, _profile.balanced_night_glow_cap, mix)
	if not is_equal_approx(env.glow_hdr_threshold, threshold):
		env.glow_hdr_threshold = threshold
	if not is_equal_approx(env.glow_hdr_scale, knee):
		env.glow_hdr_scale = knee
	if not is_equal_approx(env.glow_hdr_luminance_cap, cap):
		env.glow_hdr_luminance_cap = cap

func _ensure_compositor(camera: Camera3D) -> void:
	if _finish_compositor != null:
		return
	_finish_camera = camera
	_previous_compositor = camera.compositor
	var source := _previous_compositor
	if source == null:
		var world_environment: WorldEnvironment = _world.get_node("WorldEnvironment")
		source = world_environment.compositor
	_finish_compositor = Compositor.new()
	if source != null:
		_finish_compositor.compositor_effects = source.compositor_effects.duplicate()
	camera.compositor = _finish_compositor

func _exit_tree() -> void:
	if RenderingServer.frame_pre_draw.is_connected(_follow_player):
		RenderingServer.frame_pre_draw.disconnect(_follow_player)
	if _penumbra != null:
		_penumbra.restore(_mist)
	if is_instance_valid(_exterior_ground):
		_exterior_ground.queue_free()
	if DiffuseRegion.owns(self):
		RenderingServer.global_shader_parameter_set("gaf_portable_turf_shade", Vector4.ZERO)
		RenderingServer.global_shader_parameter_set("gaf_portable_ledge_occlusion", 0.)
		RenderingServer.global_shader_parameter_set("gaf_portable_tread_contact_transport", 0.)
		RenderingServer.global_shader_parameter_set("gaf_stone_shelf_state", Vector3.ZERO)
		RenderingServer.global_shader_parameter_set("gaf_stone_shelf_field", null)
	DiffuseRegion.release(self)
	if is_instance_valid(_mist):
		_mist.suspend()
		_mist.queue_free()
	if is_instance_valid(_finish_camera) and _finish_camera.compositor == _finish_compositor:
		_finish_camera.compositor = _previous_compositor
	if _finish_effect != null:
		_finish_effect.enabled = false
		RenderingServer.call_on_render_thread(_finish_effect.release_on_render_thread)

func _update_fixture(time: float) -> void:
	# Device review mirrors the exported build even when started from the editor.
	if _world.is_device_review():
		return
	var curve := _profile.path_fixture_by_hour
	var phase := clampf(curve.sample(time), 0., 1.) if curve != null and _world.look.stage == 2 else 0.
	var lamp_wanted: bool = _world.biome_path_lamp_xz.is_finite() and curve != null and _world.look.stage == 2
	var compression: float = _profile.lamp_highlight_compression * _world.showcase._lighting_scale(&"lamp_highlights") \
		if lamp_wanted and not _world.showcase._balanced_preview else 0.
	var lamp_active := _path_lamppost.update(_world, lamp_wanted, phase, _profile.path_fixture_energy, compression)
	if _lamp_highlights_slider != null:
		# Low ceilings may reject the post while the player still carries a lantern.
		var belt_available := _belt != null and _profile.cuboid_lantern and _profile.player_pool_by_hour != null \
			and quality != Quality.ESSENTIAL
		_lamp_highlights_slider.editable = (lamp_active or belt_available) and _profile.lamp_highlight_compression > 0. \
			and not _world.showcase._balanced_preview
	var anchor: Vector2 = _world.biome_path_fixture_xz
	var enabled: bool = not lamp_active and curve != null and _world.look.stage == 2 and anchor.is_finite()
	if _fixture_body_slider != null:
		_fixture_body_slider.editable = enabled and _profile.keep_unlit_fixtures and not _world.showcase._balanced_preview
	if anchor.is_finite():
		_path_fixture.update(_world, 0. if lamp_active else phase, _profile.path_fixture_energy,
			Vector2.ZERO, anchor, enabled and _world.showcase.keep_unlit_fixtures(_profile), _world.biome_path_fixture_probe_y)
	if _world.has_path_floor_probe():
		var source := _path_lamppost.light if lamp_active else _path_fixture.light
		var probe: float = _world.biome_path_lamp_probe_y if lamp_active else _world.biome_path_fixture_probe_y
		var supported: bool = is_instance_valid(source) and is_finite(probe) and (lamp_active or enabled) \
			and quality == Quality.FULL and _profile.path_fixture_shadow > 0. and not _world.showcase._balanced_preview
		if _fixture_shadow_slider != null:
			_fixture_shadow_slider.editable = supported
		_world.showcase.apply_fixture_shadow(source, _profile.path_fixture_shadow if supported else 0.)

func _fixture_air() -> PackedFloat32Array:
	if not _allow_fixture_scatter or not is_instance_valid(_mist) or not _mist.visible:
		return PackedFloat32Array()
	if is_instance_valid(_path_lamppost.fixture) and _path_lamppost.fixture.visible:
		return _path_lamppost.air_parameters(_profile.path_fixture_scatter)
	return _path_fixture.air_parameters(_profile.path_fixture_scatter)

func _prepare_spatial_mist(env: Environment, clear_fog_color: Color, time: float) -> void:
	var active := quality != Quality.ESSENTIAL and _profile.spatial_mist and RenderingServer.get_current_rendering_method() == "mobile" \
		and RenderingServer.get_rendering_device() != null
	if not active:
		_mist_sample.clear()
		_update_spatial_mist()
		return
	if _mist == null:
		var camera := _world.get_node("Camera3D") as Camera3D
		_ensure_compositor(camera)
		_mist = MistVolume.new()
		camera.add_child(_mist)
		_mist.setup()
		_mist.lantern_blockers = _world.geometry.mist_blockers
		if not _world.is_device_review() and _world.has_path_floor_probe():
			_mist.effect.path_blockers = _world.geometry.mist_blockers
		_mist.set_sky_field(_world.mist_sky_field)
		if _sunlit_mist != null:
			_mist.effect.directional_grid = _sunlit_mist.texture
			_mist.effect.directional_ambient_limit = true
			_mist.effect.directional_provider = _sunlit_mist_parameters
		_mist.material_provider = _mist_materials
		if not _mist_light_binding.is_empty():
			_mist.light_provider = func() -> Dictionary: return _mist_light_binding
		_mist.compositor_owned = _owns_finish_compositor
		_mist.path_light_provider = _fixture_air
		_mist.noise_strength = .28
	_mist.screen_tile_pixels = 32 if quality == Quality.BALANCED else 16
	var tint := Vector3(env.fog_light_color.r, env.fog_light_color.g, env.fog_light_color.b)
	var phase_density := env.fog_density / maxf(_profile.noon_fog_density, .05)
	var density := _profile.mist_extinction * phase_density
	var scatter_scale := DayNight.sample_curve(_profile.mist_scatter_energy_by_hour, time, 1.)
	var base_y: float = _world.biome_atmosphere_base_y
	if not is_finite(base_y):
		base_y = _world.spawn_position.y
	_mist_sample = {
		"fog_begin": env.fog_depth_end,
		"fog_color": tint,
		"volume_density": density,
		"region_overcast_weight": weather_weight,
		"height_falloff": _profile.mist_height_falloff,
		"near_layer": Vector3(env.fog_depth_begin, density, base_y),
		"near_fade_start": .8,
		"scatter_energy": clampf(_profile.mist_scatter * scatter_scale, 0., 1.),
		"entry_scatter_gain": _profile.sample_mist_entry_scatter(time),
		"sky_scatter_source": _profile.sample_mist_sky_scatter(time, env, 1., 1., weather_weight) if _mist.has_sky_field() else Vector4.ZERO,
		"player_light_color": Vector3.ZERO,
		"player_light_weight": 0.,
	}
	var tint_track := _profile.mist_scatter_color_by_hour
	if tint_track != null and tint_track.get_point_count() > 0:
		var phase_tint := tint_track.sample(time).srgb_to_linear()
		var source := Vector3(phase_tint.r, phase_tint.g, phase_tint.b)
		var source_luma := source.dot(LINEAR_LUMA)
		if source_luma > .00001:
			var clear := clear_fog_color.srgb_to_linear()
			var clear_luma := Vector3(clear.r, clear.g, clear.b).dot(LINEAR_LUMA)
			_mist_sample.linear_scatter_rgb = source * (clear_luma / source_luma)
	_weather.apply_medium(_profile.overcast, _mist_sample, time)
	var local_strength := _profile.local_mist_strength * lerpf(.55, 1., weather_weight)
	var local_weight := clampf(DayNight.sample_curve(_profile.local_mist_by_hour, time, 1.), 0., 1.)
	var alternate_weight := clampf(DayNight.sample_curve(_profile.alternate_mist_by_hour, time, 0.), 0., 1.)
	var additional_weight := clampf(DayNight.sample_curve(_profile.additional_mist_by_hour, time, 1.), 0., 1.)
	_mist.set_local_region_for_phase(_world.local_mist_region, local_strength * local_weight,
		_world.alternate_mist_region, local_strength * alternate_weight)
	_mist.set_additional_local_region(_world.additional_mist_region, local_strength * additional_weight)
	_update_spatial_mist()

func _mist_materials() -> Array:
	var receivers: Array = _world.showcase._mist_materials()
	if _path_fixture.material != null:
		receivers.append(_path_fixture.material)
	if _path_lamppost.material != null:
		receivers.append(_path_lamppost.material)
	return receivers

func _owns_finish_compositor(compositor: Compositor) -> bool:
	return compositor == _finish_compositor

func _update_spatial_mist() -> void:
	if not is_instance_valid(_mist):
		if _pool_air_slider != null:
			_pool_air_slider.editable = false
		return
	var camera: Camera3D = _mist.get_parent()
	_mist.visible = _allow_spatial_mist and _fog_enabled and not _mist_sample.is_empty() \
		and _world.look.stage == 2 and _world.view_mode == "gameplay" \
		and camera.projection == Camera3D.PROJECTION_ORTHOGONAL and camera.is_current() \
		and _mist.failure().is_empty()
	var scatter := _profile.player_pool_scatter
	var lit: bool = _mist.visible and is_finite(scatter) and scatter > 0. and _player_pool != null and _player_pool.visible
	if _pool_air_slider != null:
		_pool_air_slider.editable = lit
	if _mist.visible:
		var position: Vector3 = _world.presentation.player_position()
		var subject_depth := -camera.global_basis.z.dot(position - camera.global_position)
		var near_layer: Vector3 = _mist_sample.near_layer
		_mist_sample.ground_haze = _profile.sample_ground_haze(_world.showcase.hour, subject_depth, near_layer.z,
			1., _world.showcase._lighting_scale(&"twilight_ground_haze"))
		var time: float = _world.showcase.hour / 24.
		_mist_sample.depth_sampling_weight = DayNight.sample_curve(_profile.mist_depth_sampling_by_hour, time, 0.) \
			* _world.showcase._lighting_scale(&"mist_depth_sampling") if not _world.showcase._balanced_preview else 0.
		var front := _profile.sample_mist_front(time, _world.showcase._lighting_scale(&"mist_front_transfer"))
		_mist_sample.front_transfer_m = front.x
		_mist_sample.front_scatter_advance_m = front.y
		_mist_sample.near_clearance = DayNight.sample_curve(_profile.mist_midground_clearance_by_hour, time, 0.) \
			* _world.showcase._lighting_scale(&"mist_midground_clearance")
		_mist_sample.rear_ambient = _profile.sample_mist_rear_ambient(time,
			_world.mist_rear_ambient_region, subject_depth, _world.showcase._lighting_scale(&"mist_rear_ambient"))
		if _mist.has_sky_field():
			var canopy_ambient := DayNight.sample_curve(_profile.mist_canopy_ambient_by_hour, time, 0.)
			_mist_sample.canopy_scatter_occlusion = Vector2(
				canopy_ambient * _world.showcase._lighting_scale(&"mist_canopy_ambient"), subject_depth)
		# The fog field evaluates point falloff even when the source is dark.
		# Keep the radius positive and clear both parameters when switching biome or quality.
		var warm := 0.
		if lit:
			warm = _pool_source_power * minf(1., scatter) * _world.showcase._lighting_scale(&"lantern_air")
		var color := _player_pool.light_color if warm > 0. else Color.BLACK
		_mist_sample.player_light_color = Vector3(color.r, color.g, color.b)
		_mist_sample.player_light_weight = warm
		_mist.recovered_point_kernel = warm > 0.
		_mist.lantern_light = _player_pool if warm > 0. else null
		_mist.publish(_mist_sample, position, near_layer.z, _world.look.elapsed, true,
			_pool_source_radius if warm > 0. else 1.)
		if warm > 0.:
			_mist.set_warm_emitter(_world.showcase.overhead_light_origin())
	if _mist_front_slider != null:
		_mist_front_slider.editable = _mist.visible and _has_mist_front(_profile)
	if _sunlit_mist_slider != null:
		_sunlit_mist_slider.editable = _sunlit_mist_available()
	if _mist_clearance_slider != null:
		_mist_clearance_slider.editable = _mist.visible and _profile.mist_midground_clearance_by_hour != null
	if _mist_depth_slider != null:
		_mist_depth_slider.editable = _mist_depth_available()
	if _twilight_haze_slider != null:
		_twilight_haze_slider.editable = _twilight_haze_available()

func handle_key(event: InputEventKey) -> bool:
	match event.physical_keycode:
		KEY_T:
			if event.shift_pressed:
				_cycle = not _cycle
			else:
				_world.showcase.set_hour(DayNight.next_hour(_world.showcase.hour, HOURS))
		KEY_F6:
			if _profile.overcast != null:
				_world.showcase.set_weather(0. if _weather.target > 0. else 1.)
		KEY_H:
			_fog_enabled = not _fog_enabled
			refresh()
		KEY_F7:
			if event.shift_pressed:
				set_quality(Quality.BALANCED if quality == Quality.FULL else
					Quality.ESSENTIAL if quality == Quality.BALANCED else Quality.FULL)
			else:
				_allow_adaptive_bloom = not _allow_adaptive_bloom
				_update_finish()
		KEY_J:
			if event.alt_pressed:
				_allow_local_diffuse = not _allow_local_diffuse
				_update_local_diffuse()
			elif event.shift_pressed:
				_allow_fixture_scatter = not _allow_fixture_scatter
			else:
				_allow_spatial_mist = not _allow_spatial_mist
				_update_spatial_mist()
		KEY_F8:
			_profile_index = (_profile_index + 1) % _choices.size()
			set_profile(_choices[_profile_index])
		_:
			return false
	return true

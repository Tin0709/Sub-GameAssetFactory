extends SceneTree

const MAP := preload("res://scenes/maps/m2_v1/MeadowBiomeReview.tscn")
const MEADOW := preload("res://assets/graphics/biomes/meadow.tres")
const PROFILE := preload("res://scripts/biome_graphics_profile.gd")
const FOREST := preload("res://assets/graphics/biomes/forest_reference.tres")
const WEATHER := preload("res://scripts/biome_weather.gd")
var failures: Array[String] = []

func _initialize() -> void:
	verify.call_deferred()

func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)

func verify_weather_shadow() -> void:
	var blend = WEATHER.new()
	check(blend.has_method("shadow_opacity"), "Weather resolves shadow opacity from the authored base")
	if not blend.has_method("shadow_opacity"):
		return
	var base := .782
	check(blend.shadow_opacity(FOREST.overcast, base, 12.) == base, "Clear Noon keeps the base opacity exactly")
	blend.set_target(.5, 0.)
	check(is_equal_approx(blend.shadow_opacity(FOREST.overcast, base, 12.), base * .91), "Half cloud applies half the Noon response")
	blend.set_target(1., 0.)
	check(is_equal_approx(blend.shadow_opacity(FOREST.overcast, base, 12.), base * .82), "Full cloud softens Noon shadows by 18 percent")
	check(blend.shadow_opacity(FOREST.overcast, base, 12., 0.) == base, "The adjustment can be disabled")
	for hour: float in [7., 10.25, 13.75, 16.5, 19.5, 22.]:
		check(is_equal_approx(blend.shadow_opacity(FOREST.overcast, base, hour), base), "The Forest response is neutral at %s" % hour)
	check(blend.shadow_opacity(MEADOW.overcast, base, 12.) == base, "A weather profile without a shadow curve stays neutral")
	check(blend.shadow_opacity(null, base, 12.) == base, "A map without weather stays neutral")

func verify_weather_shadow_blur() -> void:
	var blend = WEATHER.new()
	check(blend.has_method("shadow_blur"), "Weather resolves penumbra width independently of opacity")
	if not blend.has_method("shadow_blur"):
		return
	var base := 1.242
	check(blend.shadow_blur(FOREST.overcast, base, 7.) == base, "Clear weather keeps the shadow filter")
	blend.set_target(.5, 0.)
	check(is_equal_approx(blend.shadow_blur(FOREST.overcast, base, 7.), base * 1.3), "Half cloud applies half the blur increase")
	blend.set_target(1., 0.)
	for hour: float in [7., 16.5]:
		check(is_equal_approx(blend.shadow_blur(FOREST.overcast, base, hour), base * 1.6), "Soft cloud penumbra at %s" % hour)
	for hour: float in [0., 12., 19.5, 22.]:
		check(blend.shadow_blur(FOREST.overcast, base, hour) == base, "No blur change at protected hour %s" % hour)
	check(blend.shadow_blur(FOREST.overcast, base, 7., 0.) == base, "Weather blur can be disabled")
	check(blend.shadow_blur(MEADOW.overcast, base, 7.) == base, "An unconfigured biome retains its blur")
	check(blend.shadow_blur(null, base, 7.) == base, "Missing weather retains its blur")

func verify_forest_skylight_handoffs() -> void:
	# Preserve the calibrated daytime and twilight anchors on both sides of the ramps.
	for hour: float in [0., 2.5, 3.5, 4.5, 5.5, 12., 18.75, 19.5, 22.]:
		check(is_equal_approx(FOREST.ambient_hour_scale(hour), 1.),
			"Forest skylight is neutral at %s" % hour)
	for sample: Vector2 in [Vector2(245., .9), Vector2(1144., .895), Vector2(1162., 1.055)]:
		var hour := sample.x / 60.
		check(is_equal_approx(FOREST.ambient_hour_scale(hour), sample.y)
			and is_equal_approx(FOREST.ambient_hour_scale(hour, .5), lerpf(1., sample.y, .5))
			and FOREST.ambient_hour_scale(hour, 0.) == 1.,
			"Forest sky handoff follows the ambient slider at minute %d" % sample.x)
	for bounds in [Vector2i(210, 270), Vector2i(1125, 1170)]:
		var previous := 1.
		for minute in range(bounds.x, bounds.y + 1):
			var gain: float = FOREST.ambient_hour_scale(minute / 60.)
			check(absf(gain - previous) < .014, "Skylight changes smoothly at minute %d" % minute)
			previous = gain

func verify_overhead_clearance() -> void:
	var terrain = preload("res://scripts/world_map_geometry.gd").new()
	root.add_child(terrain)
	terrain.position = Vector3(-8., 3., 5.)
	terrain._offset = Vector3(10., -5., 7.)
	var sole: Vector3 = terrain.to_global(terrain._offset + Vector3(-1.5, .5, -.5))
	check(terrain.has_method("overhead_light_height"), "Imported terrain must provide overhead light clearance")
	if terrain.has_method("overhead_light_height"):
		# A half slab 2.5 m above the feet, with a solid column beside it.
		terrain._occupied_halves[Vector3i(-2, 6, -1)] = true
		for half in range(0, 9):
			terrain._occupied_halves[Vector3i(-3, half, -1)] = true
		var height: float = terrain.overhead_light_height(sole, 2.71)
		check(height > 2. and height < 2.5, "A low slab leaves the light just above the actor")
		check(terrain.overhead_light_height(sole, .65) == .65, "A low source never gets lifted")
		check(terrain.overhead_light_height(sole + Vector3.UP * 3., 2.71) == 2.71,
			"Walking atop the same bridge restores open sky")
		check(terrain.overhead_light_height(sole + Vector3.RIGHT * 2., 2.71) == 2.71,
			"An open path next to the bridge keeps its original light")
		var previous := height
		for step in 81:
			var current: float = terrain.overhead_light_height(sole + Vector3.RIGHT * step * .02, 2.71)
			check(current >= previous - .0001 and current - previous < .03, "Soft approach to a ceiling edge")
			previous = current
		check(is_equal_approx(previous, 2.71), "The light leaves the ceiling completely")
		terrain._occupied_halves.erase(Vector3i(-2, 6, -1))
		check(terrain.overhead_light_height(sole, 2.71) == 2.71, "A wall without a ceiling needs no adjustment")
	terrain.free()


func verify_grass_blade_color() -> void:
	check(FOREST.has_method("grass_blade_gain"), "Grass blade gain must come from the biome")
	if not FOREST.has_method("grass_blade_gain"):
		return
	for biome in [FOREST, preload("res://assets/graphics/biomes/humid_woodland.tres")]:
		var full: Vector3 = biome.grass_blade_gain(7., 1.)
		check(full.y < full.x and full.y < full.z, "Day grass follows the warmer ground palette")
		check(biome.grass_blade_gain(16.5, .5).is_equal_approx(Vector3.ONE.lerp(full, .5)), "Half strength")
		check(biome.grass_blade_gain(7., 0.) == Vector3.ONE, "Blade adjustment can be disabled")
		for hour in [0., 12., 19.5, 22., 24., INF]:
			check(biome.grass_blade_gain(hour, 1.) == Vector3.ONE, "Neutral blade gain at %s" % hour)
		var peak := 0.
		var previous := Vector3.ONE
		for minute in range(1441):
			var gain: Vector3 = biome.grass_blade_gain(minute / 60., 1.)
			peak = maxf(peak, previous.distance_to(gain))
			previous = gain
		check(peak < .01, "No sudden change in blade color")
	var empty = PROFILE.new()
	check(empty.grass_blade_gain(7., 1.) == Vector3.ONE, "No biome curve leaves grass alone")


func verify_turf_balance() -> void:
	for profile in [FOREST, preload("res://assets/graphics/biomes/humid_woodland.tres")]:
		var previous := 0.
		var peak := 0.
		for minute in range(1441):
			var hour := minute / 60.
			var amount: float = profile.turf_balance_weight(hour, 0., 1.)
			var lift: float = profile.turf_balance_lift(hour, amount)
			peak = maxf(peak, absf(previous - lift))
			previous = lift
		check(peak < .01 and previous == 0., "Ground sunlight blends across the day and midnight")
		for hour in [7., 16.5]:
			var full: float = profile.turf_balance_weight(hour, 0., 1.)
			var cloudy: float = profile.turf_balance_weight(hour, 1., 1.)
			check(full > cloudy and cloudy > 0. and profile.turf_balance_lift(hour, full) > 0., "Clouds reduce sun on turf")
			check(profile.turf_balance_weight(hour, 0., 0.) == 0., "Ground light can be disabled")
		for hour in [0., 5., 10.5, 12., 13.5, 19.5, 22., 24.]:
			check(is_zero_approx(profile.turf_balance_weight(hour, 0., 1.)), "No change to midday or night")
	check(PROFILE.new().turf_balance_weight(7., 0., 1.) == 0., "Unconfigured biome has no turf boost")


func verify_sky_blend() -> void:
	var current := Vector3(.2, .4, .7)
	var sampler := func(h: float) -> Vector3: return Vector3(h, 0., 0.)
	var full: Vector3 = FOREST.blend_sky(5.5, current, sampler, 1.)
	check(full.is_equal_approx((current + Vector3(11., 0., 0.)) / 3.), "Diffuse sky samples both sides of dawn")
	check(FOREST.blend_sky(5.5, current, sampler, .5).is_equal_approx(current.lerp(full, .5)), "Half sky blend")
	for hour in [0., 4.5, 5., 7., 12., 16.5, 19.5, 22.]:
		check(FOREST.blend_sky(hour, current, Callable(), 1.) == current, "Outside dawn requires no extra sky samples")
	check(PROFILE.new().blend_sky(5.5, current, Callable(), 1.) == current, "Empty biome keeps the current sky")
	var profile = FOREST.duplicate()
	profile.sky_blend_minutes = 0.
	check(profile.blend_sky(5.5, current, Callable(), 1.) == current, "Zero radius keeps the source")
	profile.sky_blend_minutes = 30.
	profile.sky_blend_by_hour = Curve.new()
	profile.sky_blend_by_hour.add_point(Vector2(0., 1.))
	profile.sky_blend_by_hour.add_point(Vector2(1., 1.))
	check(profile.blend_sky(0., current, sampler, 1.).is_equal_approx((current + Vector3(24., 0., 0.)) / 3.),
		"Neighbor hours wrap at midnight")


func verify() -> void:
	verify_sky_blend()
	verify_turf_balance()
	verify_grass_blade_color()
	verify_overhead_clearance()
	verify_forest_skylight_handoffs()
	verify_weather_shadow()
	verify_weather_shadow_blur()
	check("day_night" in PROFILE.new(), "Biome must accept a day/night resource")
	check("start_overcast" in PROFILE.new(), "Starting weather must be a biome setting")
	if not failures.is_empty():
		finish()
		return
	check(FOREST.get("ground_haze") != null and FOREST.get("twilight_ground_haze") != null,
		"Forest authors both low-air envelopes in its biome preset")
	var world = MAP.instantiate()
	var profile = world.biome_graphics.duplicate()
	profile.start_overcast = .25
	world.biome_graphics = profile
	root.add_child(world)
	current_scene = world
	await process_frame
	var graphics = world.biome_controller
	var light: DirectionalLight3D = world.get_node("Sun")
	var env: Environment = world.get_node("WorldEnvironment").environment
	check(world.map_ready and world.geometry.cells.size() == 5632, "Load actual second Litematica map")
	check(not world.showcase.forest_active() and world.grove == null and world.showcase.forest.phases.is_empty(),
		"Portable map skips even reading the private Forest atmosphere")
	var opening_hour: float = world.showcase.hour
	world.showcase.set_hour(0.)
	var midnight_azimuth := light.rotation_degrees.y
	world.showcase.set_hour(2.5)
	var first_turn := wrapf(light.rotation_degrees.y - midnight_azimuth, -180., 180.)
	world.showcase.set_hour(5.)
	var total_turn := wrapf(light.rotation_degrees.y - midnight_azimuth, -180., 180.)
	check(is_equal_approx(first_turn, 75.) and is_equal_approx(total_turn, 150.),
		"Portable predawn light crosses the azimuth seam along the shorter arc")
	world.showcase.set_hour(opening_hour)
	check(profile.get("twilight_ground_haze") != null,
		"Woodland profile loads its own twilight envelope")
	if profile.has_method("sample_ground_haze"):
		var noon_haze: PackedFloat32Array = profile.sample_ground_haze(12., 20., 3.)
		var twilight_haze: PackedFloat32Array = profile.sample_ground_haze(19.5, 20., 3.)
		check(noon_haze.is_empty() and twilight_haze.size() == 8 and twilight_haze[4] > 0.,
			"Woodland only publishes low-air scattering at twilight")
		check(profile.sample_ground_haze(19.5, 20., 3., 1., 0.).is_empty()
			and MEADOW.sample_ground_haze(19.5, 20., 3.).is_empty(),
			"Layer controls and Meadow leave the shared payload neutral")
		if twilight_haze.size() == 8:
			var moved: PackedFloat32Array = profile.sample_ground_haze(19.5, 24., 10.)
			check(is_equal_approx(twilight_haze[3], 12.) and is_equal_approx(twilight_haze[4], 3.),
				"Woodland supports a broader softly lit twilight layer over the same base height")
			check(is_equal_approx(moved[0] - twilight_haze[0], 4.) and is_equal_approx(moved[2] - twilight_haze[2], 7.),
				"Moving the subject or changing map elevation moves the depth or height envelope")
	else:
		check(false, "Both maps need the same low-air sampling function")
	check(profile.day_night != null and is_equal_approx(graphics.weather_weight, .25),
		"Woodland profile must load with its own day/night colors and starting weather")
	var settings = world.showcase._settings
	var preset := settings._widgets.get("biome-preset") as OptionButton
	var quality := settings._widgets.get("biome-quality") as OptionButton
	check(preset != null and quality != null, "Imported maps expose biome and quality in the mouse settings menu")
	if preset != null and quality != null:
		var map_hud := world.get_node("HUD") as CanvasLayer
		var was_visible := map_hud.visible
		var hud_key := InputEventKey.new()
		hud_key.physical_keycode = KEY_L
		hud_key.pressed = true
		world._input(hud_key)
		check(map_hud.visible != was_visible, "L still toggles the HUD on an imported map")
		world._input(hud_key)
		map_hud.show()
		settings.gear.pressed.emit()
		check(settings.panel.visible and preset.is_visible_in_tree() and quality.is_visible_in_tree(),
			"Settings opens both selections through the gear button")
		var start_position: Vector3 = world.player.position
		var start_hour: float = world.showcase.hour
		preset.get_popup().about_to_popup.emit()
		preset.select(1)
		preset.item_selected.emit(1)
		check(graphics._profile == MEADOW and is_equal_approx(world.showcase.hour, start_hour)
			and is_equal_approx(graphics.weather_weight, .25) and world.player.position == start_position,
			"Mouse-selected biome keeps hour, weather and the same player")
		settings._undo_button.pressed.emit()
		check(graphics._profile == profile and preset.selected == 0, "Undo restores the previous biome")
		quality.get_popup().about_to_popup.emit()
		quality.select(0)
		quality.item_selected.emit(0)
		check(graphics.quality == 0, "Mouse-selected quality applies immediately")
		settings._undo_button.pressed.emit()
		check(graphics.quality == 2 and quality.selected == 2, "Undo restores the previous quality")
		settings.set_open(false)
		var shortcut := InputEventKey.new()
		shortcut.pressed = true
		shortcut.physical_keycode = KEY_F8
		world._input(shortcut)
		check(preset.selected == 1 and graphics._profile == MEADOW, "F8 also updates the displayed selection")
		world._input(shortcut)
		shortcut.physical_keycode = KEY_F7
		shortcut.shift_pressed = true
		world._input(shortcut)
		check(quality.selected == 1 and graphics.quality == 1, "Shift+F7 updates the displayed quality")
		graphics.set_quality(2)
		map_hud.visible = was_visible
	if profile.day_night == null:
		finish(world)
		return
	profile.set("shadow_blur", 2.1)
	profile.set("shadow_opacity", .66)
	profile.set("fog_depth_curve", 2.2)
	profile.set("fog_light_energy", .81)
	graphics.set_weather(0., 0.)
	world.showcase.set_hour(12.)
	check(is_equal_approx(light.shadow_blur, 2.1) and is_equal_approx(light.shadow_opacity, .66),
		"Directional shadow softness and opacity come from the selected biome")
	check(is_equal_approx(env.fog_depth_curve, 2.2) and is_equal_approx(env.fog_light_energy, .81),
		"Depth fog shape and lighting come from the selected biome")
	var original_weather = profile.overcast
	profile.overcast = FOREST.overcast
	graphics.set_weather(1., 0.)
	world.showcase.set_hour(16.5)
	world.showcase.set_lighting_scale(&"portable_shadow_edge", 0.)
	world.showcase.set_lighting_scale(&"day_shadow_shape", 0.)
	check(is_equal_approx(light.shadow_blur, 2.1 * 1.6) and is_equal_approx(light.shadow_opacity, .66),
		"The imported map can opt into the shared cloudy blur independently of opacity")
	world.showcase.set_lighting_scale(&"day_shadow_shape", 1.)
	check(is_equal_approx(light.shadow_blur, 2.1 * 1.6 * 1.35)
		and is_equal_approx(light.shadow_opacity, lerpf(.66, 1., .4)),
		"Optional daytime shadows compose with the weather profile")
	profile.overcast = original_weather
	graphics.set_weather(0., 0.)
	world.showcase.set_hour(12.)
	var key_track: Curve = profile.key_energy_by_hour
	var fog_track: Curve = profile.fog_density_by_hour
	profile.key_energy_by_hour = null
	profile.fog_density_by_hour = null
	graphics.refresh()
	var key_without_track := light.light_energy
	var fog_without_track := env.fog_density
	profile.key_energy_by_hour = Curve.new()
	profile.fog_density_by_hour = Curve.new()
	graphics.refresh()
	check(is_equal_approx(light.light_energy, key_without_track), "Empty sun energy track uses the inherited energy")
	check(is_equal_approx(env.fog_density, fog_without_track), "Empty fog density track uses the inherited density")
	profile.key_energy_by_hour = key_track
	profile.fog_density_by_hour = fog_track
	graphics.refresh()
	for code in [KEY_U, KEY_P]:
		var event := InputEventKey.new()
		event.pressed = true
		event.physical_keycode = code
		world._unhandled_input(event)
	check(env.adjustment_color_correction == profile.color_correction, "Legacy grading shortcut cannot override the biome")
	check(is_equal_approx(env.fog_depth_curve, 2.2), "Legacy fog shortcut cannot override the biome")
	world.look.refresh_directional_shadow_blur(light)
	check(is_equal_approx(light.shadow_blur, 2.1), "Shadow refresh retains the active biome radius")
	check(light.light_color.is_equal_approx(profile.noon_sun_color), "Authored Noon remains unchanged")
	check(env.fog_light_color.is_equal_approx(profile.noon_fog_color), "Noon fog retains its anchor")
	verify_portable_ambient_tint(world, profile, light, env)
	verify_shadow_grid(world, light)
	world.showcase.set_lighting_scale(&"portable_shadow_grid", 0.)
	verify_portable_sun_course(world, light, env)
	world.showcase.set_lighting_scale(&"portable_shadow_grid", 1.)
	verify_portable_day_shadows(world, profile, light, env)
	verify_portable_shadow_edge(world, light, env)
	verify_portable_shadow_zoom(world, light)
	verify_portable_surface_sun(world, light, env)
	verify_portable_twilight_haze(world)
	verify_perimeter_mist(world)
	world.showcase.set_hour(7.)
	var morning := light.light_color
	var morning_fog := env.fog_light_color
	var morning_fill := env.ambient_light_color
	var morning_sky := env.background_color
	check(morning.is_equal_approx(profile.day_night.sun_color.sample(7. / 24.)), "Sun phase comes from the biome")
	check(morning_fog.is_equal_approx(profile.day_night.fog_color.sample(7. / 24.)), "Fog phase comes from the biome")
	check(morning_fill.is_equal_approx(profile.day_night.ambient_color.sample(7. / 24.)), "Ambient phase comes from the biome")
	check(morning_sky.is_equal_approx(profile.day_night.sky_color.sample(7. / 24.)), "Sky phase comes from the biome")
	world.showcase.set_weather(1., .2)
	graphics.set_process(false)
	graphics._process(.1)
	check(is_equal_approx(graphics.weather_weight, .5), "Overcast blends smoothly and keeps time independent")
	check(light.light_color.is_equal_approx(morning.lerp(profile.overcast.key_color, .5)), "Weather blends over biome sun")
	check(env.fog_light_color.is_equal_approx(morning_fog.lerp(profile.overcast.fog_color, .5)), "Weather blends over biome fog")
	world.showcase.set_weather(0., 0.)
	check(morning.is_equal_approx(light.light_color) and morning_fog.is_equal_approx(env.fog_light_color), "Clear restores authored phase")
	profile.day_night = profile.day_night.duplicate()
	var angle_track := Curve.new()
	angle_track.min_value = -90.
	angle_track.max_value = 90.
	angle_track.add_point(Vector2(7. / 24., -24.))
	var exposure_track := Curve.new()
	exposure_track.max_value = 2.
	exposure_track.add_point(Vector2(7. / 24., .88))
	profile.day_night.set("sun_pitch_degrees", angle_track)
	profile.day_night.set("exposure", exposure_track)
	world.showcase.set_lighting_scale(&"sun_course_adjustment", 0.)
	check(is_equal_approx(light.rotation_degrees.x, -24.), "Biome can override the phase sun elevation")
	world.showcase.set_lighting_scale(&"sun_course_adjustment", 1.)
	check(is_equal_approx(light.rotation_degrees.x, -29.5),
		"The portable morning offset composes with an authored elevation")
	check(is_equal_approx(env.tonemap_exposure, .88), "Biome can override the phase exposure")
	world.showcase.set_hour(9.5)
	check(light.light_color.is_equal_approx(morning.lerp(profile.noon_sun_color, .5)),
		"Morning and Noon colors blend continuously between authored keys")
	world.showcase.set_hour(23.999)
	var before_midnight := env.fog_light_color
	world.showcase.set_hour(0.)
	check(before_midnight.is_equal_approx(env.fog_light_color) or (Vector3(before_midnight.r,before_midnight.g,before_midnight.b) - Vector3(env.fog_light_color.r,env.fog_light_color.g,env.fog_light_color.b)).length() < .001, "No color discontinuity at midnight")
	world.showcase.set_hour(7.)
	graphics.set_profile(MEADOW)
	check(is_equal_approx(light.shadow_blur, 1.25) and is_equal_approx(light.shadow_opacity, .782),
		"Switching biome restores legacy shadow defaults")
	check(is_equal_approx(env.fog_depth_curve, 1.7) and is_equal_approx(env.fog_light_energy, .75),
		"Switching biome restores legacy fog defaults")
	check(not light.light_color.is_equal_approx(morning), "Another profile on the same map resolves different lighting")
	check(is_equal_approx(world.showcase.hour, 7.) and MEADOW.day_night == null, "Switch keeps current hour and supports older presets")
	graphics.set_profile(profile)
	check(light.light_color.is_equal_approx(morning), "Switching back restores color without editing the map")
	world.set_reference_look(false)
	env = world.get_node("WorldEnvironment").environment
	check(is_equal_approx(light.shadow_blur, 1.1) and not is_equal_approx(env.fog_depth_curve, 2.2),
		"Baseline retains its own sun and fog")
	world.set_reference_look(true)
	env = world.get_node("WorldEnvironment").environment
	check(env.fog_light_color.is_equal_approx(morning_fog), "Baseline toggle restores biome values")
	graphics.set_quality(0)
	check(env.fog_light_color.is_equal_approx(morning_fog), "Mobile quality fallback retains biome tint")
	check(is_equal_approx(env.fog_depth_curve, 2.2) and is_equal_approx(env.fog_light_energy, .81),
		"Essential fallback keeps authored fog shape and lighting")
	check(is_equal_approx(light.shadow_blur, 2.1 * 1.32 * (1. + .35 * .35))
		and is_equal_approx(light.shadow_opacity, lerpf(.66, 1., .4 * .35)),
		"Baseline restore reapplies the same biome shadows")
	check(world.map_ready and world.player.is_physics_processing(), "Gameplay controller remains active")
	world.free()
	await process_frame

	world = MAP.instantiate()
	world.set("biome_start_hour", 19.5)
	world.set("biome_start_overcast", .65)
	world.set("biome_atmosphere_base_y", 6.)
	world.comparison_biomes.assign([world.biome_graphics, FOREST, null])
	root.add_child(world)
	current_scene = world
	await process_frame
	graphics = world.biome_controller
	check(is_equal_approx(world.showcase.hour, 19.5) and is_equal_approx(graphics.weather_weight, .65),
		"Imported map can choose first hour and weather without editing either biome resource")
	check(is_equal_approx(world.biome_graphics.start_hour, 12.) and is_zero_approx(world.biome_graphics.start_overcast),
		"Map overrides never mutate the shared preset")
	var compare := world.showcase._settings._widgets.get("biome-preset") as OptionButton
	check(compare != null and not compare.disabled and compare.item_count == 2,
		"Changing the scene's biome to its only portable comparison keeps a usable selector")
	var cycle_biome := InputEventKey.new()
	cycle_biome.physical_keycode = KEY_F8
	cycle_biome.pressed = true
	world._input(cycle_biome)
	check(graphics._profile == MEADOW, "F8 selects the other portable biome when the explicit comparison duplicates the start")
	check(is_equal_approx(world.showcase.hour, 19.5) and is_equal_approx(graphics.weather_weight, .65),
		"Switching biome does not reset map overrides into the running clock or weather")
	graphics.set_profile(world.biome_graphics)
	var without_weather = world.biome_graphics.duplicate()
	without_weather.overcast = null
	light = world.get_node("Sun")
	env = world.get_node("WorldEnvironment").environment
	var cloudy_energy := light.light_energy
	var cloudy_fog := env.fog_light_color
	graphics.set_profile(without_weather)
	check(is_zero_approx(graphics.weather_weight) and light.light_energy > cloudy_energy
		and not env.fog_light_color.is_equal_approx(cloudy_fog),
		"A biome without overcast uses its clear lighting and atmosphere")
	graphics.set_profile(world.biome_graphics)
	check(is_equal_approx(graphics.weather_weight, .65) and is_equal_approx(light.light_energy, cloudy_energy)
		and env.fog_light_color.is_equal_approx(cloudy_fog),
		"Comparing with a biome without overcast preserves the map's weather")
	graphics.set_process(false)
	world.showcase.set_weather(1., 1.)
	graphics._process(.25)
	graphics.set_profile(without_weather)
	graphics._process(.5)
	graphics.set_profile(world.biome_graphics)
	check(is_equal_approx(graphics.weather_weight, lerpf(.65, 1., smoothstep(0., 1., .75))),
		"The weather transition continues across biome changes")
	world.showcase.set_weather(.65, 0.)
	if RenderingServer.get_current_rendering_method() == "mobile" and RenderingServer.get_rendering_device() != null:
		var sample: Dictionary = graphics._mist_sample
		var near_layer: Vector3 = sample.get("near_layer", Vector3.ZERO)
		var haze: PackedFloat32Array = sample.get("ground_haze", PackedFloat32Array())
		check(is_equal_approx(near_layer.z, 6.) and is_equal_approx(graphics._mist._base, 6.)
			and haze.size() == 8 and is_equal_approx(haze[2], 6.4),
			"Near transmission and twilight scattering use the same map-authored height")
	var shadow_profile = world.biome_graphics.duplicate()
	shadow_profile.overcast = FOREST.overcast
	graphics.set_profile(shadow_profile)
	world.showcase.set_hour(12.)
	graphics.set_weather(1., 0.)
	for i in 3:
		graphics.refresh()
	check(is_equal_approx(light.shadow_opacity, shadow_profile.shadow_opacity * .82),
		"An imported map applies its weather curve without accumulating the multiplier")
	graphics.set_weather(0., 0.)
	check(is_equal_approx(light.shadow_opacity, shadow_profile.shadow_opacity),
		"Returning to clear weather restores the imported map's shadow opacity")
	finish(world)

func verify_portable_ambient_tint(world: Node, profile: Resource, light: DirectionalLight3D, env: Environment) -> void:
	const EFFECT := &"ambient_tint_by_hour"
	const LUMA := Vector3(.2126, .7152, .0722)
	world.showcase.set_hour(19.5)
	var dusk: Color = env.ambient_light_color
	var base: Color = profile.day_night.ambient_color.sample(19.5 / 24.)
	var dusk_linear := dusk.srgb_to_linear()
	var base_linear := base.srgb_to_linear()
	check(dusk.r > base.r and dusk.b > base.b, "Woodland accents the diffuse sky at dusk")
	check(is_equal_approx(Vector3(dusk_linear.r,dusk_linear.g,dusk_linear.b).dot(LUMA),
		Vector3(base_linear.r,base_linear.g,base_linear.b).dot(LUMA)), "Dusk tint preserves the diffuse source luminance")
	var slider := world.showcase._settings._widgets.get(String(EFFECT)) as HSlider
	check(slider != null and slider.editable and slider.value == 1., "The imported biome exposes the active tint control")
	var sky_field: Node = world.ambient
	if sky_field.is_active():
		var center := Vector3(dusk_linear.r,dusk_linear.g,dusk_linear.b) * env.ambient_light_energy
		check(sky_field._material.get_shader_parameter("center").is_equal_approx(center),
			"Changing the hour immediately publishes the new ambient color to the sky")
	if slider != null:
		var key_energy := light.light_energy
		var fog := env.fog_light_color
		slider.drag_started.emit()
		slider.value = 0.
		slider.drag_ended.emit(true)
		check(env.ambient_light_color.is_equal_approx(base), "The portable tint control updates lighting immediately")
		check(light.light_energy == key_energy and env.fog_light_color == fog,
			"The ambient control preserves the directional source and fog color")
		world.showcase._settings._undo_button.pressed.emit()
		check(slider.value == 1. and env.ambient_light_color.is_equal_approx(dusk), "Undo restores the tint and slider")
		var file := "user://woodland_sky_validation_%d.cfg" % OS.get_process_id()
		slider.value = .35
		check(world.showcase.save_lighting_mix(file) == OK, "The existing lighting recipe can save the tint")
		slider.value = 0.
		check(world.showcase.load_lighting_mix(file) == OK
			and is_equal_approx(slider.value,.35) and env.ambient_light_color.r > base.r,
			"Loading the shared recipe republishes the portable tint")
		DirAccess.remove_absolute(file)
		world.showcase.reset_lighting_mix()
	for hour: float in [7.,12.,16.5,22.]:
		world.showcase.set_hour(hour)
		var authored: Color = profile.day_night.ambient_color.sample(hour / 24.)
		if hour == 22.:
			var ratio: Vector3 = profile.moon_sky_rgb
			var expected := authored.srgb_to_linear() * Color(ratio.x, ratio.y, ratio.z)
			check(env.ambient_light_color.is_equal_approx(expected.linear_to_srgb()),
				"Night applies the moon palette once in linear space")
			var night_saturation := env.adjustment_saturation
			world.showcase.set_lighting_scale(&"portable_moon_balance", 0.)
			check(is_equal_approx(night_saturation, env.adjustment_saturation * profile.moon_saturation_scale),
				"Night grade leaves the base saturation available for comparison")
		check(env.ambient_light_color.is_equal_approx(authored),
			"Outside dusk the base ambient track remains intact at %s" % hour)
	world.showcase.set_lighting_scale(&"portable_moon_balance", 1.)
	var blue := Vector3(.02, .06, .29)
	var fill: Vector3 = profile.night_actor_return(0., blue, 1.)
	check(fill.x > fill.y and fill.y > 0. and fill.z == 0. and profile.night_actor_return(24., blue, 1.) == fill,
		"Essential returns missing channels continuously at midnight")
	check(profile.night_actor_return(12., blue, 1.) == Vector3.ZERO
		and profile.night_actor_return(22., Vector3.ONE, 1.) == Vector3.ZERO
		and profile.night_actor_return(22., blue, NAN) == Vector3.ZERO
		and MEADOW.night_actor_return(22., blue, 1.) == Vector3.ZERO, "Neutral, invalid and daytime inputs")
	check(profile.moon_balance_weight(0., 1.) == profile.moon_balance_weight(24., 1.)
		and absf(profile.moon_balance_weight(23.999, 1.) - profile.moon_balance_weight(.001, 1.)) < .000001,
		"Moon balance wraps seamlessly at midnight")
	check(profile.moon_balance_weight(19.5, 1.) == 0. and profile.moon_balance_weight(5.25, 1.) == 0.
		and is_equal_approx(profile.moon_balance_weight(20.625, 1.), .5)
		and is_equal_approx(profile.moon_balance_weight(3.75, 1.), .5),
		"Moon color fades into both the evening and dawn tracks")


func verify_shadow_grid(world: Node, light: DirectionalLight3D) -> void:
	var review = world.showcase
	var slider := review._settings._widgets.get("portable_shadow_grid") as HSlider
	if not world.biome_controller._mobile_renderer:
		check(slider == null, "Non-mobile fallback omits shadow grid adjustment")
		return
	check(slider != null and slider.editable and slider.value == 1., "Woodland enables shadow stability")
	if slider == null:
		return
	for h: float in [0., 5., 6., 7., 9., 12., 14., 16.5, 17.5, 19.5, 22.]:
		review.set_hour(h)
		var angle := light.rotation_degrees.z
		var direction := light.global_basis.z
		var settings := [light.shadow_blur, light.shadow_opacity, light.light_color, light.light_energy]
		slider.drag_started.emit()
		slider.value = 0.
		slider.drag_ended.emit(true)
		var active := h in [6., 7., 9., 14., 16.5, 17.5]
		check((absf(angle - light.rotation_degrees.z) > .001) == active, "Shadow grid schedule at %s" % h)
		check(direction.distance_to(light.global_basis.z) < .000001
			and settings == [light.shadow_blur, light.shadow_opacity, light.light_color, light.light_energy],
			"Changing sample axes preserves light direction, energy, color and shadow softness")
		review._settings._undo_last()
		world.biome_controller.refresh()
		check(slider.value == 1. and is_equal_approx(light.rotation_degrees.z, angle), "Grid undo never accumulates")

func verify_portable_sun_course(world: Node, light: DirectionalLight3D, env: Environment) -> void:
	const EFFECT := &"sun_course_adjustment"
	world.showcase.set_hour(16.5)
	var new_direction := light.rotation_degrees
	var energy := light.light_energy
	var color := light.light_color
	var fog := env.fog_light_color
	var slider := world.showcase._settings._widgets.get(String(EFFECT)) as HSlider
	check(slider != null and slider.value == 1. and slider.editable,
		"Woodland exposes its active afternoon direction control")
	check(is_equal_approx(new_direction.y, 88.5) and absf(new_direction.x + 20.11383) < .001,
		"Woodland starts with the calibrated afternoon direction")
	if slider == null:
		return
	slider.drag_started.emit()
	slider.value = 0.
	slider.drag_ended.emit(true)
	check(light.rotation_degrees.is_equal_approx(Vector3(-16., 35., 0.)),
		"The direction control restores the authored base without delay")
	check(light.light_energy == energy and light.light_color == color and env.fog_light_color == fog,
		"Changing directions leaves the color and power of the light and fog intact")
	world.showcase._settings._undo_button.pressed.emit()
	check(slider.value == 1. and light.rotation_degrees.is_equal_approx(new_direction),
		"Undo restores the current afternoon direction")
	for sample: Vector3 in [Vector3(7., -16.5, -54.), Vector3(8.5, -27., -46.)]:
		world.showcase.set_hour(sample.x)
		check(light.rotation_degrees.is_equal_approx(Vector3(sample.y, sample.z, 0.)),
			"Woodland starts with the calibrated morning direction at %s" % sample.x)
		var base_energy := light.light_energy
		var base_fog := env.fog_light_color
		var base_color := light.light_color
		slider.value = 0.
		check(light.rotation_degrees.y < sample.z
			and light.light_energy == base_energy and env.fog_light_color == base_fog and light.light_color == base_color,
			"Morning direction toggles independently of fog and light power at %s" % sample.x)
		slider.value = 1.
	# Bound the projected shadow of a unit post on level ground through both
	# handoffs, including the minutes between the control points.
	for window in [Vector2i(150, 420), Vector2i(1065, 1170)]:
		var longest := 0.
		var fastest := 0.
		var previous := -1.
		for minute in range(window.x, window.y + 1):
			world.showcase.set_hour(minute / 60.)
			var incoming := light.global_basis.z.normalized()
			var length := Vector2(incoming.x, incoming.z).length() / maxf(.001, incoming.y)
			longest = maxf(longest, length)
			if previous >= 0.:
				fastest = maxf(fastest, absf(length - previous))
			previous = length
		check(longest <= 12. and fastest < .2,
			"Woodland shadow length and change per minute stay bounded in %s (%.2f, %.3f)" % [window, longest, fastest])
	world.showcase.set_hour(5.25)
	var dawn_rotation := light.rotation_degrees
	slider.value = 0.
	check(dawn_rotation.x < light.rotation_degrees.x and is_equal_approx(dawn_rotation.y, light.rotation_degrees.y),
		"The dawn lift changes only elevation before the original azimuth transition")
	slider.value = 1.
	# The first two directions in the existing sunlit mist atlas precede 07:00.
	for sample: Vector2 in [Vector2(6.5, .20590134), Vector2(6.75, .24786066)]:
		world.showcase.set_hour(sample.x)
		check(is_equal_approx(light.global_basis.z.y, sample.y),
			"Woodland rejoins the baked mist elevation at %s" % sample.x)
	for hour: float in [0., 2.5, 12., 19.5, 22.]:
		world.showcase.set_hour(hour)
		var active_angle := light.rotation_degrees
		slider.value = 0.
		check(light.rotation_degrees.is_equal_approx(active_angle), "Direction curve is neutral at %s" % hour)
		slider.value = 1.
	world.showcase.set_hour(16.5)
	var file := "user://woodland_course_validation_%d.cfg" % OS.get_process_id()
	slider.value = .35
	var saved := light.rotation_degrees
	check(world.showcase.save_lighting_mix(file) == OK, "The shared recipe saves the afternoon direction control")
	slider.value = 0.
	check(world.showcase.load_lighting_mix(file) == OK and is_equal_approx(slider.value,.35)
		and light.rotation_degrees.is_equal_approx(saved), "Loading a recipe restores the portable direction")
	var old := ConfigFile.new()
	if old.load(file) == OK:
		old.set_value("recipe", "version", 241)
		old.erase_section_key("strengths", String(EFFECT))
		check(old.save(file) == OK and world.showcase.load_lighting_mix(file) == OK and slider.value == 0.,
			"Older recipes keep their previous direction")
	DirAccess.remove_absolute(file)
	world.showcase.reset_lighting_mix()


func verify_portable_day_shadows(world: Node, profile: Resource, light: DirectionalLight3D,
		env: Environment) -> void:
	const EFFECT := &"day_shadow_shape"
	world.showcase.set_lighting_scale(&"portable_shadow_edge", 0.)
	world.showcase.set_hour(16.5)
	var slider := world.showcase._settings._widgets.get(String(EFFECT)) as HSlider
	check(slider != null and slider.value == 1. and slider.editable,
		"Woodland exposes its daytime shadow control")
	var expected := Vector2(lerpf(profile.shadow_opacity, 1., .4), profile.shadow_blur * 1.35)
	check(Vector2(light.shadow_opacity, light.shadow_blur).is_equal_approx(expected),
		"Woodland defaults to less direct light in shadow and a softer afternoon penumbra")
	if slider == null:
		return
	var source := [light.rotation_degrees, light.light_energy, light.light_color,
		env.ambient_light_color, env.ambient_light_energy, env.fog_light_color, env.fog_density]
	slider.drag_started.emit()
	slider.value = 0.
	slider.drag_ended.emit(true)
	check(is_equal_approx(light.shadow_opacity, profile.shadow_opacity)
		and is_equal_approx(light.shadow_blur, profile.shadow_blur), "Zero restores both authored shadow parameters")
	check(source == [light.rotation_degrees, light.light_energy, light.light_color,
		env.ambient_light_color, env.ambient_light_energy, env.fog_light_color, env.fog_density],
		"The daytime shadow control preserves directional, ambient and fog settings")
	world.showcase._settings._undo_button.pressed.emit()
	check(slider.value == 1. and Vector2(light.shadow_opacity, light.shadow_blur).is_equal_approx(expected),
		"Undo restores afternoon shadow shape")
	world.showcase.set_hour(7.)
	check(light.shadow_opacity > profile.shadow_opacity and light.shadow_opacity < expected.x
		and light.shadow_blur > profile.shadow_blur and light.shadow_blur < expected.y,
		"Dawn uses a gentler adjustment than afternoon")
	for hour: float in [12., 19.5, 22.]:
		world.showcase.set_hour(hour)
		check(is_equal_approx(light.shadow_opacity, profile.shadow_opacity)
			and is_equal_approx(light.shadow_blur, profile.shadow_blur),
			"The daytime shadow adjustment preserves the protected hour %s" % hour)
	var path := "user://woodland_shadow_validation_%d.cfg" % OS.get_process_id()
	slider.value = .35
	check(world.showcase.save_lighting_mix(path) == OK, "The shared recipe saves daytime shadows")
	slider.value = 0.
	check(world.showcase.load_lighting_mix(path) == OK and is_equal_approx(slider.value, .35),
		"Loading restores the saved daytime shadows")
	var old := ConfigFile.new()
	if old.load(path) == OK:
		old.set_value("recipe", "version", 242)
		old.erase_section_key("strengths", String(EFFECT))
		check(old.save(path) == OK and world.showcase.load_lighting_mix(path) == OK and slider.value == 0.,
			"Existing recipes retain their earlier shadow shape")
	DirAccess.remove_absolute(path)
	world.showcase.reset_lighting_mix()


func verify_portable_shadow_edge(world: Node, light: DirectionalLight3D, env: Environment) -> void:
	const EFFECT := &"portable_shadow_edge"
	var review = world.showcase
	review.set_weather(0., 0.)
	review.set_hour(7.)
	var slider := review._settings._widgets.get(String(EFFECT)) as HSlider
	check(slider != null and slider.value == 1. and slider.editable,
		"Woodland exposes the independent shadow edge control at its default strength")
	if slider == null:
		return
	for row: Vector2 in [Vector2(7.,1.32), Vector2(12.,1.), Vector2(16.5,1.16),
		Vector2(19.5,1.), Vector2(22.,1.)]:
		review.set_hour(row.x)
		slider.value = 1.
		var widened := light.shadow_blur
		var lighting := [light.rotation_degrees, light.light_color, light.light_energy, light.shadow_opacity,
			env.ambient_light_color, env.ambient_light_energy, env.fog_density, env.fog_light_color]
		slider.drag_started.emit()
		slider.value = 0.
		slider.drag_ended.emit(true)
		check(is_equal_approx(widened,light.shadow_blur*row.y), "Expected radius multiplier at hour %s" % row.x)
		check(lighting == [light.rotation_degrees, light.light_color, light.light_energy, light.shadow_opacity,
			env.ambient_light_color, env.ambient_light_energy, env.fog_density, env.fog_light_color],
			"The edge control changes only shadow radius")
		review._settings._undo_button.pressed.emit()
		check(is_equal_approx(light.shadow_blur,widened) and slider.value == 1., "Undo restores the shadow radius")
	var path := "user://portable_shadow_edge_validation_%d.cfg" % OS.get_process_id()
	review.set_hour(16.5)
	slider.value = .35
	check(review.save_lighting_mix(path) == OK, "The recipe saves portable shadow softness")
	slider.value = 0.
	check(review.load_lighting_mix(path) == OK and is_equal_approx(slider.value,.35), "Loading restores portable shadow softness")
	var older := ConfigFile.new()
	if older.load(path) == OK and older.has_section_key("strengths",String(EFFECT)):
		older.set_value("recipe","version",258)
		older.erase_section_key("strengths",String(EFFECT))
		check(older.save(path) == OK and review.load_lighting_mix(path) == OK and slider.value == 0.,
			"Older recipes keep their authored shadow softness")
	DirAccess.remove_absolute(path)
	review.reset_lighting_mix()


func verify_portable_shadow_zoom(world: Node, light: DirectionalLight3D) -> void:
	var profile = world.biome_graphics
	check(profile.get("shadow_zoom_stability_by_hour") is Curve, "Woodland authors a shadow zoom stability schedule")
	if not profile.get("shadow_zoom_stability_by_hour") is Curve:
		return
	var review = world.showcase
	var graphics = world.biome_controller
	var camera := world.get_node("Camera3D") as Camera3D
	var previous_size := camera.size
	review.set_hour(16.5)
	camera.size = 14.5
	graphics.refresh()
	var original_blur := light.shadow_blur
	var direction := light.global_transform
	var opacity := light.shadow_opacity
	camera.size = 42.
	graphics._process(0.)
	var extent := world.get_viewport().get_visible_rect().size
	var aspect := extent.x / extent.y
	var span := Vector2(aspect, 1.) if camera.keep_aspect == Camera3D.KEEP_HEIGHT else Vector2(1., 1. / aspect)
	var depth := camera.far - camera.near
	var width := span.length_squared()
	var mobile := RenderingServer.get_current_rendering_method() == &"mobile" and RenderingServer.get_rendering_device() != null
	var expected := sqrt((14.5 * 14.5 * width + depth * depth) / (42. * 42. * width + depth * depth)) if mobile else 1.
	check(is_equal_approx(light.shadow_blur, original_blur * expected), "Live zoom updates the shadow footprint in world units")
	check(light.shadow_opacity == opacity and light.global_transform == direction, "Zoom correction keeps shadow opacity and direction")
	review.set_lighting_scale(&"portable_shadow_edge", 0.)
	var off := light.shadow_blur
	camera.size = 14.5
	graphics._process(0.)
	check(is_equal_approx(light.shadow_blur, off), "Shadow zoom correction respects the existing slider at zero")
	review.set_lighting_scale(&"portable_shadow_edge", 1.)
	review.set_hour(12.)
	var noon := light.shadow_blur
	camera.size = 42.
	graphics._process(0.)
	check(is_equal_approx(light.shadow_blur, noon), "Noon keeps its authored shadow blur through zoom")
	camera.size = previous_size
	graphics.refresh()


func verify_portable_surface_sun(world: Node, light: DirectionalLight3D, env: Environment) -> void:
	const EFFECT := &"surface_sun"
	var review = world.showcase
	var graphics = world.biome_controller
	var slider := review._settings._widgets.get(String(EFFECT)) as HSlider
	check(slider != null and slider.value == 1. and slider.editable,
		"Woodland exposes the shared surface sunlight control at full strength")
	if slider == null:
		return
	for phase: Vector2 in [Vector2(7., 1.10), Vector2(12., 1.), Vector2(16.5, 1.10),
		Vector2(19.5, 1.), Vector2(22., 1.)]:
		review.set_weather(.75 if phase.x == 16.5 else 0., 0.)
		review.set_hour(phase.x)
		var enabled := light.light_energy
		var air := [env.fog_light_color, env.fog_density, env.ambient_light_color, env.ambient_light_energy]
		slider.drag_started.emit()
		slider.value = 0.
		slider.drag_ended.emit(true)
		check(is_equal_approx(enabled, light.light_energy * phase.y),
			"Surface sunlight multiplier follows the biome at hour %s" % phase.x)
		check(air == [env.fog_light_color, env.fog_density, env.ambient_light_color, env.ambient_light_energy],
			"Surface sunlight keeps fog and ambient settings independent")
		review._settings._undo_button.pressed.emit()
		check(slider.value == 1. and is_equal_approx(light.light_energy, enabled), "Undo restores surface sunlight")
	var path := "user://portable_surface_sun_validation_%d.cfg" % OS.get_process_id()
	slider.value = .35
	check(review.save_lighting_mix(path) == OK, "Save the shared sunlight strength from an imported map")
	slider.value = 0.
	check(review.load_lighting_mix(path) == OK and is_equal_approx(slider.value, .35),
		"Loading a mix restores its sunlight strength")
	DirAccess.remove_absolute(path)
	slider.value = 1.
	var selected = graphics._profile
	var custom = selected.duplicate()
	var track := Curve.new()
	track.min_value = -1.
	track.add_point(Vector2(0., 0.))
	track.add_point(Vector2(.8, 0.))
	track.add_point(Vector2(.875, -.4))
	track.add_point(Vector2(1., 0.))
	custom.surface_sun_gain_by_hour = track
	graphics.set_profile(custom)
	review.set_hour(21.)
	slider.value = 0.
	var unscaled := light.light_energy
	var medium: float = graphics._mist_sun_energy
	slider.value = 1.
	check(unscaled > 0. and is_equal_approx(light.light_energy, .6 * unscaled)
		and graphics._mist_sun_energy == medium, "Imported map attenuates surfaces independently of mist")
	check(custom.surface_sun_scale(NAN) == 1. and custom.surface_sun_scale(21., INF) == 1.,
		"Invalid surface controls leave the source unchanged")
	track.set_point_value(2, -1.)
	check(is_equal_approx(custom.surface_sun_scale(21.), .25), "A negative track cannot extinguish the source")
	graphics.set_profile(MEADOW)
	check(not slider.editable, "A biome without a surface sunlight curve keeps its existing light")
	graphics.set_profile(selected)
	review.set_weather(0., 0.)


func verify_portable_twilight_haze(world: Node) -> void:
	const EFFECT := &"twilight_ground_haze"
	var graphics: Node = world.biome_controller
	world.showcase.set_hour(19.5)
	var slider := world.showcase._settings._widgets.get(String(EFFECT)) as HSlider
	check(slider != null and slider.value == 1., "Woodland exposes the shared twilight haze control")
	if slider == null:
		return
	var mist: Node = graphics._mist
	var available: bool = is_instance_valid(mist) and mist.visible
	check(slider.editable == available, "The twilight control reflects Mobile mist availability")
	if not available:
		return
	mist._process(0.)
	var optics: PackedByteArray = mist.effect._parameters.duplicate()
	var haze: PackedByteArray = mist.effect._ground_haze_parameters.duplicate()
	check(is_equal_approx(haze.decode_float(16), 3.), "The widened twilight layer reaches the mist renderer")
	slider.drag_started.emit()
	slider.value = 0.
	slider.drag_ended.emit(true)
	mist._process(0.)
	check(mist.effect._ground_haze_parameters.decode_float(16) == 0.
		and optics == mist.effect._parameters, "Removing twilight haze preserves the optical payload")
	world.showcase._settings._undo_button.pressed.emit()
	mist._process(0.)
	check(slider.value == 1. and haze == mist.effect._ground_haze_parameters,
		"Undo restores the twilight haze payload")
	var file := "user://woodland_twilight_validation_%d.cfg" % OS.get_process_id()
	slider.value = .35
	check(world.showcase.save_lighting_mix(file) == OK, "The lighting preset saves the twilight haze setting")
	slider.value = 0.
	check(world.showcase.load_lighting_mix(file) == OK and is_equal_approx(slider.value, .35),
		"Loading a lighting preset republishes the twilight haze setting")
	mist._process(0.)
	check(is_equal_approx(mist.effect._ground_haze_parameters.decode_float(16), 1.05),
		"The restored amount reaches the mist renderer")
	DirAccess.remove_absolute(file)
	world.showcase.reset_lighting_mix()


func verify_perimeter_mist(world: Node) -> void:
	var exterior: Node = world.biome_controller._exterior_ground
	check(is_instance_valid(exterior), "The imported Meadow has exterior terrain")
	if not is_instance_valid(exterior):
		return
	var material: ShaderMaterial = exterior.material
	var plane: Variant = material.get_shader_parameter("portable_mist_edge_height")
	check(plane is float and is_equal_approx(plane, world.look.path_map_image.get_pixel(0, 0).g),
		"The flat perimeter supplies its own ground height to the exterior mist")
	for hour: float in [7., 12., 16.5, 19.5, 22.]:
		world.showcase.set_hour(hour)
		var weight: Variant = material.get_shader_parameter("portable_mist_edge_weight")
		check(weight is float and is_equal_approx(weight, 1. if hour == 19.5 else 0.),
			"Meadow exterior mist transition samples its biome phase at %s" % hour)


func finish(world: Node = null) -> void:
	if world != null:
		world.free()
	print("BIOME_DAY_WEATHER failures=", failures)
	quit(int(not failures.is_empty()))

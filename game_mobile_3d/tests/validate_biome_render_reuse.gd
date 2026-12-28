extends SceneTree

const FOREST_SCENE := preload("res://scenes/WorldMap.tscn")
const PORTABLE_SCENE := preload("res://scenes/maps/m2_v1/MeadowBiomeReview.tscn")
const MEADOW := preload("res://assets/graphics/biomes/meadow.tres")
const AMBIENT_RECIPE := preload("res://scripts/world_map_ambient_recipe.gd")
var failures: Array[String] = []
var checks := 0

func _initialize() -> void:
	run.call_deferred()

func check(condition: bool, reason: String) -> void:
	checks += 1
	if not condition:
		failures.append(reason)

func run() -> void:
	if not OS.has_feature("editor") or OS.get_environment("GAF_SHOWCASE_PLAYER") == "original":
		push_error("Biome reuse check needs the normal private Forest editor launch.")
		quit(1)
		return
	var forest = FOREST_SCENE.instantiate()
	root.add_child(forest)
	current_scene = forest
	await process_frame
	var showcase = forest.showcase
	var forest_settings = forest.biome_graphics
	check(forest_settings.bloom_balance_at(0.) == Vector3.ONE and MEADOW.bloom_balance_at(1.) == Vector3.ONE,
		"Night balance leaves noon and neutral biomes untouched")
	var night: Vector3 = forest_settings.bloom_balance_at(1.)
	var previous := -1.
	var continuous := true
	for step in 101:
		var response := MEADOW.balanced_bloom_response(step * .01, night.z)
		continuous = continuous and response > previous and response >= 0. and response <= 1.
		previous = response
	check(continuous and previous == 1. and MEADOW.balanced_bloom_response(0., night.z) == 0.,
		"Local bloom slider preserves endpoints and remains responsive at night")
	check(forest.map_ready and forest_settings.use_forest_reference, "F5 uses Forest preset")
	check(AMBIENT_RECIPE.matches(AMBIENT_RECIPE.identity()) and not AMBIENT_RECIPE.matches("")
		and not AMBIENT_RECIPE.matches("gaf-ambient:unknown"), "Cache identity requires a known radiance recipe")
	if RenderingServer.get_rendering_device() != null and RenderingServer.get_current_rendering_method() == &"mobile":
		check(forest.terrain_light.installed and forest.player_light.cache_ready and showcase.air_light._grid_ready,
			"Forest installs its verified terrain, actor and atmospheric lighting data")
	var boulder = forest.get_node_or_null("PlayableBoulder")
	if RenderingServer.get_rendering_device() != null and RenderingServer.get_current_rendering_method() == "mobile":
		check(boulder != null and boulder.active, "F5 places the authored stone and enables its support")
		if boulder != null:
			check(boulder.roots.size() > 0, "The stone has verified grass roots beneath its surface")
			check(showcase._mist_materials().has(boulder.material), "The stone takes the same spatial mist as terrain")
			var toggle := showcase.panel.find_child("PlayableBoulder", true, false) as CheckButton
			check(toggle != null and toggle.button_pressed, "The settings menu exposes the active stone comparison")
			if toggle != null:
				toggle.button_pressed = false
			check(not boulder.visual.visible and boulder.collider.collision_layer == 0,
				"Stone comparison restores the walkable meadow")
			var before := (forest.player as CharacterBody3D).position
			forest.player.position = Vector3(-19., 3.02, 24.)
			boulder.set_requested(true)
			check(not boulder.active, "Stone waits while the player overlaps its placement")
			forest.player.position = before
			await process_frame
			check(boulder.active, "Stone restores visual and collision once the player moves away")
			showcase.compare_baseline()
			await process_frame
			check(not boulder.active and boulder.requested, "Baseline hides the stone while retaining its setting")
			showcase.compare_baseline()
			await process_frame
			check(boulder.active and showcase._mist_materials().has(boulder.material),
				"Returning from baseline restores the terrain and fog receiver")
	else:
		check(boulder == null, "Compatibility does not load the private stone")
	forest.set_review_view("overview")
	var forest_camera := forest.get_node("Camera3D") as Camera3D
	check(forest_camera.position == Vector3(-8.5, 140., -1.) and forest_camera.size == 150.,
		"The reference overview keeps its approved framing")
	forest.set_review_view("gameplay")
	check(forest_settings.overcast != null, "Forest needs its own overcast resource")
	if RenderingServer.get_rendering_device() != null and RenderingServer.get_current_rendering_method() == "mobile":
		check_sky_blend(forest, 5.5)
		var leaf_material: ShaderMaterial = forest.grove._canopy_appearance
		var leaf_control := showcase._lighting_sliders.get(&"night_leaf_lamp_shoulder") as HSlider
		showcase.set_hour(22.)
		check(leaf_control != null and leaf_control.editable
			and is_equal_approx(float(leaf_material.get_shader_parameter("twilight_leaf_lamp_shoulder")), .30),
			"Fresh Forest Night uses the adjustable leaf response to the player lamp")
		showcase.set_lighting_scale(&"night_leaf_lamp_shoulder", 0.)
		check(is_zero_approx(float(leaf_material.get_shader_parameter("twilight_leaf_lamp_shoulder"))),
			"Zero restores the earlier night leaf response")
		showcase.set_lighting_scale(&"night_leaf_lamp_shoulder", 1.)
		showcase.set_hour(19.5)
		check(is_equal_approx(float(leaf_material.get_shader_parameter("twilight_leaf_lamp_shoulder")), .40),
			"The night adjustment preserves the existing twilight leaf shoulder")
		showcase.set_hour(12.)
		check(is_zero_approx(float(leaf_material.get_shader_parameter("twilight_leaf_lamp_shoulder"))),
			"The leaf shoulder is absent at approved Noon")
		var diffuse_slider := showcase._lighting_sliders.get(&"shadow_diffuse_return") as HSlider
		check(diffuse_slider != null and is_equal_approx(diffuse_slider.value, 1.),
			"The default diffuse shadow return is adjustable")
		var sun_for_shade := forest.get_node("Sun") as DirectionalLight3D
		for time: float in [7., 16.5, 12., 19.5, 22.]:
			showcase.set_hour(time)
			await process_frame
			await RenderingServer.frame_post_draw
			var state: Variant = showcase.get("_shadow_diffuse_state")
			var expected := .036 if time in [7., 16.5] else 0.
			check(state is Vector4 and is_equal_approx(state.w, expected),
				"Diffuse return follows the biome curve at %.1f" % time)
		showcase.set_hour(7.)
		showcase.set_lighting_scale(&"shadow_diffuse_return", 0.)
		await process_frame
		await RenderingServer.frame_post_draw
		var disabled: Variant = showcase.get("_shadow_diffuse_state")
		check(disabled is Vector4 and disabled.is_zero_approx(), "Zero slider removes the added diffuse return")
		showcase.set_lighting_scale(&"shadow_diffuse_return", 1.)
		sun_for_shade.shadow_enabled = false
		await process_frame
		await RenderingServer.frame_post_draw
		disabled = showcase.get("_shadow_diffuse_state")
		check(disabled is Vector4 and disabled.is_zero_approx(), "Disabling sun shadows clears the diffuse return")
		sun_for_shade.shadow_enabled = true
		showcase.set_hour(12.)
		var bark_slider := showcase._lighting_sliders.get(&"bark_irradiance") as HSlider
		check(bark_slider != null and is_equal_approx(bark_slider.value, 1.), "Bark skylight has a live comparison slider")
		for time: float in [12., 16.5, 19.5]:
			showcase.set_hour(time)
			await process_frame
			await RenderingServer.frame_post_draw
			var bark: Variant = forest.grove._spruce_appearance.get_shader_parameter("bark_irradiance")
			check(bark is Vector4 and is_equal_approx(bark.w, .60 if time == 16.5 else 0.),
				"Bark skylight follows the biome phase at %.1f" % time)
		showcase.set_hour(12.)
	check(forest_settings.get("bark_diffuse_return_by_hour") is Curve, "Bark diffuse return uses the biome schedule")
	if showcase.mist != null:
		var bark_return := showcase._lighting_sliders.get(&"bark_diffuse_return") as HSlider
		check(bark_return != null and is_equal_approx(bark_return.value, 1.), "F5 exposes the default bark diffuse return")
		for time: float in [7., 12., 16.5, 22.]:
			showcase.set_hour(time)
			await process_frame
			await RenderingServer.frame_post_draw
			var value: Variant = forest.grove._spruce_appearance.get_shader_parameter("bark_diffuse_return")
			check(value is Vector3 and ((value.length() > .001) == (time in [7., 16.5])),
				"Bark diffuse return reaches the active tree material at %.1f" % time)
		showcase.set_hour(16.5)
		showcase.set_lighting_scale(&"bark_diffuse_return", 0.)
		await process_frame
		await RenderingServer.frame_post_draw
		check(forest.grove._spruce_appearance.get_shader_parameter("bark_diffuse_return") == Vector3.ZERO,
			"Live comparison clears bark light")
		showcase.set_lighting_scale(&"bark_diffuse_return", 1.)
		showcase.set_hour(12.)
	check(forest_settings.get("actor_side_sky_by_hour") is Curve,
		"Valorie side sky gain comes from the biome schedule")
	if showcase.mist != null:
		var side_slider := showcase._lighting_sliders.get(&"actor_side_sky") as HSlider
		check(side_slider != null and is_equal_approx(side_slider.value, 1.), "F5 enables lateral sky on Valorie")
		var side_material: ShaderMaterial
		for m: ShaderMaterial in forest.look._direct_actor_materials:
			if m != null and m.get_meta("verified_valorie", false):
				side_material = m
				break
		check(side_material != null, "Verified Valorie material")
		if side_material != null:
			for time: float in [7., 12., 16.5, 22.]:
				showcase.set_hour(time)
				await process_frame
				await RenderingServer.frame_post_draw
				var side: Variant = side_material.get_shader_parameter("actor_side_sky")
				check(side is float and is_equal_approx(side, 1. if time in [7., 16.5] else 0.),
					"Valorie side sky respects the default phase at %.1f" % time)
			showcase.set_hour(16.5)
			await process_frame
			showcase.set_lighting_scale(&"actor_side_sky", .37)
			check(is_equal_approx(side_material.get_shader_parameter("actor_side_sky"), .37),
				"The live side-light slider reaches Valorie")
			showcase.set_lighting_scale(&"actor_side_sky", 1.)
			showcase.set_hour(12.)
	check(forest_settings.get("projected_opening_recovery_by_hour") is Curve,
		"Forest sunlight opening response comes from the biome preset")
	check(forest_settings.get("alternate_mist_by_hour") is Curve,
		"Forest's low mist has a biome-authored schedule")
	check(forest_settings.get("mist_sky_scatter_by_hour") is Curve,
		"Forest sky in mist is scheduled by the biome")
	if showcase.mist != null:
		var sky_control: HSlider = showcase._lighting_sliders.get(&"mist_sky_scatter")
		check(sky_control != null and sky_control.editable and is_equal_approx(sky_control.value, 1.),
			"F5 exposes and enables sky scattering by default")
		var dusk_control: HSlider = showcase._lighting_sliders.get(&"mist_dusk_sky_scatter")
		check(dusk_control != null and dusk_control.editable and is_equal_approx(dusk_control.value, 1.),
			"F5 exposes an independent twilight sky scattering control")
		for time: float in [7., 12., 16.5, 19.5, 22.]:
			showcase.set_hour(time)
			await process_frame
			await RenderingServer.frame_post_draw
			var gain: float = showcase.mist.effect.snapshot().get("sky_air_gain", -1.)
			var expected: float = {7.: 1.25, 16.5: 1.25, 19.5: 1.8}.get(time, 0.)
			check(is_equal_approx(gain, expected),
				"Shared volume receives the biome sky gain at %.1f" % time)
		showcase.set_hour(16.5)
		showcase.set_lighting_scale(&"mist_sky_scatter", 0.)
		await process_frame
		await RenderingServer.frame_post_draw
		check(is_zero_approx(showcase.mist.effect.snapshot().get("sky_air_gain", -1.)),
			"Live comparison clears the sky source")
		showcase.set_lighting_scale(&"mist_sky_scatter", 1.)
		showcase.set_hour(12.)
	if showcase.mist != null:
		var entry_control: HSlider = showcase._lighting_sliders.get(&"mist_entry_scatter")
		check(entry_control != null and is_equal_approx(entry_control.value, 1.),
			"The main Forest settings expose the default near-entry scatter comparison")
		showcase.set_hour(7.)
		await process_frame
		await RenderingServer.frame_post_draw
		var entry_payload: PackedByteArray = showcase.mist.effect._ground_haze_parameters
		check(is_equal_approx(entry_payload.decode_float(28), 3.8), "Forest sends the dawn scatter gain to the volume")
		showcase.set_lighting_scale(&"mist_entry_scatter", 0.)
		await process_frame
		await RenderingServer.frame_post_draw
		entry_payload = showcase.mist.effect._ground_haze_parameters
		check(is_zero_approx(entry_payload.decode_float(28)), "Live comparison clears just the entry gain")
		showcase.set_lighting_scale(&"mist_entry_scatter", 1.)
		showcase.set_hour(12.)
		await process_frame
		await RenderingServer.frame_post_draw
		entry_payload = showcase.mist.effect._ground_haze_parameters
		check(is_zero_approx(entry_payload.decode_float(28)), "Approved Noon has no entry gain")
		var actor_shade_control: HSlider = showcase._lighting_sliders.get(&"actor_shade_sky")
		check(actor_shade_control != null and is_equal_approx(actor_shade_control.value, 1.),
			"The main settings expose the Valorie canopy sky comparison")
		var actor_receiver: ShaderMaterial
		for material: ShaderMaterial in forest.look._direct_actor_materials:
			if material != null and material.get_meta("verified_valorie", false):
				actor_receiver = material
				break
		check(actor_receiver != null, "Valorie has a verified receiver")
		if actor_receiver != null:
			showcase.set_hour(7.)
			await process_frame
			await RenderingServer.frame_post_draw
			var actor_gain: Variant = actor_receiver.get_shader_parameter("actor_shade_sky")
			check(actor_gain is float and is_equal_approx(actor_gain, .68),
				"Valorie receives dawn canopy sky from the biome")
			showcase.set_lighting_scale(&"actor_shade_sky", 0.)
			actor_gain = actor_receiver.get_shader_parameter("actor_shade_sky")
			check(actor_gain is float and is_zero_approx(actor_gain), "Live comparison clears the extra sky")
			showcase.set_lighting_scale(&"actor_shade_sky", 1.)
			for hour: float in [12., 22.]:
				showcase.set_hour(hour)
				await process_frame
				await RenderingServer.frame_post_draw
				actor_gain = actor_receiver.get_shader_parameter("actor_shade_sky")
				check(actor_gain is float and is_zero_approx(actor_gain), "Noon and night keep their earlier actor sky")
		var wall_sky_control: HSlider = showcase._lighting_sliders.get(&"stone_wall_sky")
		check(wall_sky_control != null and is_equal_approx(wall_sky_control.value, 1.),
			"Main settings expose the default stone-side sky comparison")
		var stone: ShaderMaterial
		for row: Array in forest.look.terrain_materials:
			var material := row[3] as ShaderMaterial
			if material != null and material.get_shader_parameter("ground_grade") == 3:
				stone = material
				break
		check(stone != null, "The main map has a stone transport receiver")
		if stone != null:
			showcase.set_hour(16.5)
			await process_frame
			await RenderingServer.frame_post_draw
			var wall_sky: Variant = stone.get_shader_parameter("stone_wall_sky")
			check(wall_sky is float and is_equal_approx(wall_sky, .75),
				"The afternoon profile reaches the stone diffuse receiver")
			showcase.set_lighting_scale(&"stone_wall_sky", 0.)
			wall_sky = stone.get_shader_parameter("stone_wall_sky")
			check(wall_sky is float and is_zero_approx(wall_sky),
				"The live comparison restores the old stone sky")
			showcase.set_lighting_scale(&"stone_wall_sky", 1.)
			for hour: float in [12., 22.]:
				showcase.set_hour(hour)
				await process_frame
				await RenderingServer.frame_post_draw
				wall_sky = stone.get_shader_parameter("stone_wall_sky")
				check(wall_sky is float and is_zero_approx(wall_sky),
					"The sky addition bypasses protected Noon and night")
		showcase.set_hour(20.25)
		showcase._update_mist()
		var late_region = forest.get("alternate_mist_region")
		check(late_region != null and showcase.mist._local_region == late_region
			and is_equal_approx(showcase.mist._local_gain, .42),
			"Forest uses the new pocket after the daylight region fades out")
		check(showcase.mist._additional_region == forest.night_mist_region,
			"The cliff still uses its own night mist")
		showcase.set_lighting_scale(&"alternate_local_mist", 0.)
		check(is_zero_approx(showcase.mist._local_gain), "The live slider restores the previous mist")
		showcase.set_lighting_scale(&"alternate_local_mist", .42)
		showcase.set_hour(12.)
		showcase._update_mist()
		check(is_zero_approx(showcase.mist._local_gain), "The authored pocket is absent at approved Noon")
		check(showcase._settings._widgets.has("low-mist") and showcase._lighting_sliders.has(&"alternate_local_mist"),
			"The settings menu exposes both the quick hour and the live comparison")
	if showcase.projected_sun.available():
		showcase.set_lighting_scale(&"projected_sun", .40)
		showcase.set_lighting_scale(&"projected_sun_openings", .60)
		for hour: float in [9.5, 14.25]:
			showcase.set_hour(hour)
			check(is_equal_approx(showcase.projected_sun._opening_recovery, .30),
				"Protected daytime shoulders keep projected openings visible")
		showcase.set_hour(12.)
		check(is_zero_approx(showcase.projected_sun._opening_recovery), "Noon has no extra opening recovery")
		showcase.set_hour(19.5)
		check(is_zero_approx(showcase.projected_sun._opening_recovery), "Twilight has no extra sunlight opening")
		showcase.set_hour(9.5)
		showcase.set_weather(1., 0.)
		check(is_equal_approx(showcase.projected_sun._opening_recovery, .15),
			"Overcast keeps only the original opening response")
		showcase.set_weather(0., 0.)
		showcase.set_lighting_scale(&"projected_sun", 0.)
		check(is_zero_approx(showcase.projected_sun._opening_recovery), "Opening recovery needs the map's valid projection")
		showcase.set_lighting_scale(&"projected_sun", .40)
	check(showcase.has_method("set_weather"), "Forest needs the same weather interface as imported maps")
	if forest_settings.overcast != null and showcase.has_method("set_weather"):
		var sun: DirectionalLight3D = forest.get_node("Sun")
		var env: Environment = forest.get_node("WorldEnvironment").environment
		showcase.set_hour(7.)
		var clear := sun.light_energy
		var clear_tint := env.fog_light_color
		showcase.set_weather(.5, 0.)
		check(is_equal_approx(sun.light_energy, clear * lerpf(1., forest_settings.overcast.key_energy_scale, .5)),
			"Forest applies shared sunlight response once")
		check(env.fog_light_color.is_equal_approx(clear_tint.lerp(forest_settings.overcast.fog_color, .5)),
			"Forest applies shared fog color response")
		for index in 3:
			await process_frame
		check(is_equal_approx(sun.light_energy, clear * lerpf(1., forest_settings.overcast.key_energy_scale, .5)),
			"Weather does not accumulate each refresh")
		check(is_equal_approx(showcase.hour, 7.), "Weather keeps the hour independent")
		showcase.set_weather(0., 0.)
		check(is_equal_approx(sun.light_energy, clear) and env.fog_light_color.is_equal_approx(clear_tint),
			"Clear restores the untouched lighting and fog")
		showcase.set_hour(12.)
		var noon := sun.light_energy
		showcase.set_weather(1., 0.)
		check(is_equal_approx(sun.light_energy, noon * forest_settings.overcast.key_energy_scale),
			"Noon can use overcast on both rendering paths")
		showcase.set_weather(0., 0.)
		check(is_equal_approx(sun.light_energy, noon), "Clearing weather restores the Noon anchor")
	forest.free()
	await process_frame
	var map = PORTABLE_SCENE.instantiate()
	map.terrain_irradiance_path = ""
	root.add_child(map)
	current_scene = map
	await process_frame
	var graphics = map.biome_controller
	var mobile := RenderingServer.get_rendering_device() != null and RenderingServer.get_current_rendering_method() == "mobile"
	var camera := map.get_node("Camera3D") as Camera3D
	if mobile:
		for index in 8:
			await process_frame
			await RenderingServer.frame_post_draw
	var opened_compositor := camera.compositor
	check(map.map_ready and map.geometry.cells.size() == 5632 and graphics != null,
		"Second map uses imported geometry and portable controller")
	check(map.terrain_irradiance_path.is_empty() and map.terrain_light.cache == null,
		"An imported map without a bake does not load Forest irradiance data")
	if graphics != null and graphics._penumbra != null:
		check(graphics._penumbra._variants.size() == 1 and graphics._penumbra._native.is_empty(),
			"Penumbra prepares the native stone variant without changing the Noon materials")
	check(map.get_node_or_null("PlayableBoulder") == null, "A second map keeps its own placement data")
	if mobile:
		await check_player_pool(map)
		await check_lateral_return(map)
		check_grass_blades(map)
		check_sky_blend(map, 5.)
	check_portable_recipe(map)
	var gameplay_size := camera.size
	map.set_review_view("overview")
	var low: Array = map.runtime.border.min
	var high: Array = map.runtime.border.max
	check(Vector2(camera.position.x, camera.position.z).is_equal_approx(
		Vector2((low[0] + high[0]) * .5, (low[2] + high[2]) * .5)),
		"An imported overview centers on its boundary")
	var overview_frame := root.get_visible_rect()
	for x: float in [low[0], high[0]]:
		for z: float in [low[2], high[2]]:
			check(overview_frame.has_point(camera.unproject_position(Vector3(x, high[1], z))),
				"Every imported boundary corner fits inside the overview")
	var aspect := overview_frame.size.aspect()
	var tight_fit := maxf(50., 50. / aspect) if camera.keep_aspect == Camera3D.KEEP_HEIGHT else maxf(50., 50. * aspect)
	check(camera.size >= tight_fit and camera.size < tight_fit * 1.25, "The 50 m map fills its overview")
	map.set_review_view("gameplay")
	check(is_equal_approx(camera.size, gameplay_size), "Leaving the overview restores play zoom")
	check(not map.biome_graphics.use_forest_reference and not map.showcase.projected_sun.available(),
		"An imported map never binds the private Forest projection")
	if graphics != null:
		var sun: DirectionalLight3D = map.get_node("Sun")
		var env: Environment = map.get_node("WorldEnvironment").environment
		map.showcase.set_hour(7.)
		var clear := sun.light_energy
		var clear_tint := env.fog_light_color
		graphics.set_weather(.5, 0.)
		check(is_equal_approx(sun.light_energy, clear * lerpf(1., map.biome_graphics.overcast.key_energy_scale, .5)),
			"Imported map applies the same weather formula")
		check(env.fog_light_color.is_equal_approx(clear_tint.lerp(map.biome_graphics.overcast.fog_color, .5)),
			"Imported map applies the same fog color formula")
		graphics.set_weather(0., 0.)
		check(is_equal_approx(sun.light_energy, clear) and env.fog_light_color.is_equal_approx(clear_tint),
			"Imported map can also restore clear")
		if mobile:
			for index in 30:
				await process_frame
				await RenderingServer.frame_post_draw
			check(graphics._mist.visible and graphics._mist.effect.snapshot().ready and graphics._mist.failure().is_empty(),
				"Spatial fog runs on the second map")
			var local_clear: PackedByteArray = graphics._mist.effect._local_mist_parameters.duplicate()
			var secondary_clear: PackedByteArray = graphics._mist.effect._additional_mist_parameters.duplicate()
			graphics.set_weather(.5, 0.)
			graphics._mist._process(0.)
			var primary_values: PackedFloat32Array = graphics._mist.effect._local_mist_parameters.to_float32_array()
			var secondary_values: PackedFloat32Array = graphics._mist.effect._additional_mist_parameters.to_float32_array()
			check(Vector3(primary_values[0], primary_values[1], primary_values[2]).is_equal_approx(Vector3(-2.125, 2.6, -6.625)),
				"Cloud weight moves the western mist partway without changing its height")
			check(Vector3(secondary_values[0], secondary_values[1], secondary_values[2]).is_equal_approx(Vector3(6.125, 2.7, -12.625)),
				"The stone garden mist has its own half-cloud position")
			graphics.set_weather(1., 0.)
			graphics._mist._process(0.)
			primary_values = graphics._mist.effect._local_mist_parameters.to_float32_array()
			secondary_values = graphics._mist.effect._additional_mist_parameters.to_float32_array()
			check(Vector3(primary_values[0], primary_values[1], primary_values[2]).is_equal_approx(Vector3(-4.25, 2.6, -5.25))
				and Vector3(secondary_values[0], secondary_values[1], secondary_values[2]).is_equal_approx(Vector3(7.75, 2.7, -13.75)),
				"Full cloud sends both imported-map mist pockets to their authored locations")
			graphics.set_weather(0., 0.)
			graphics._mist._process(0.)
			check(graphics._mist.effect._local_mist_parameters == local_clear
				and graphics._mist.effect._additional_mist_parameters == secondary_clear,
				"Clearing the weather restores both mist payloads exactly")
			var selected_profile = map.biome_graphics
			# Change settings from a post-draw observer before the first-frame fog reset.
			var burst_env: Environment = map.get_node("WorldEnvironment").environment
			for change_weather in [false, true]:
				graphics.set_profile(MEADOW)
				for tick in 4:
					await RenderingServer.frame_post_draw
				graphics.set_profile(selected_profile)
				await RenderingServer.frame_post_draw
				if change_weather:
					graphics.set_weather(.75, 0.)
				else:
					graphics.set_profile(MEADOW)
				var expected_fog := burst_env.fog_density
				await process_frame
				check(is_equal_approx(burst_env.fog_density, expected_fog),
					"First-frame mist reset respects a later " + ("weather edit" if change_weather else "biome selection"))
			graphics.set_weather(0., 0.)
			graphics.set_profile(selected_profile)
			for tick in 4:
				await RenderingServer.frame_post_draw
			check(is_equal_approx(graphics._mist_sample.scatter_energy, .483),
				"Woodland uses its authored 07:00 scattering on opening the imported scene")
			var front_slider := map.find_child("PortableMistFrontTransfer", true, false) as HSlider
			check(front_slider != null and front_slider.editable and front_slider.value == 1.,
				"The imported map exposes the enabled midground mist setting")
			check(is_equal_approx(graphics._mist._profile.front_scatter_advance_m, .85)
				and graphics._mist._profile.front_transfer_m == 0.,
				"Woodland advances only the in-scattering at 07:00")
			if front_slider != null:
				front_slider.value = .5
				check(is_equal_approx(graphics._mist._profile.front_scatter_advance_m, .425),
					"The map settings slider scales the submitted lookup")
				front_slider.value = 1.
			var clearance_slider := map.find_child("PortableMistMidgroundClearance", true, false) as HSlider
			var depth_slider := map.find_child("PortableMistDepthSampling", true, false) as HSlider
			check(depth_slider != null and depth_slider.editable and depth_slider.value == 1.
				and graphics._mist._profile.depth_sampling_weight == 1.,
				"Woodland enables depth sampling and exposes it on the imported map")
			if depth_slider != null:
				map.showcase._settings.set_open(true)
				check(depth_slider.is_visible_in_tree()
					and map.find_child("Info_mist_depth_sampling", true, false) != null,
					"The portable menu displays the control with its explanation")
				depth_slider.drag_started.emit()
				depth_slider.value = .5
				depth_slider.drag_ended.emit(true)
				check(is_equal_approx(graphics._mist._profile.depth_sampling_weight, .5),
					"The depth control scales the active biome weight")
				map.showcase._settings._undo_last()
				check(depth_slider.value == 1. and graphics._mist._profile.depth_sampling_weight == 1.,
					"Undo restores both the control and the mist weight")
				map.showcase._settings.set_open(false)
			check(clearance_slider != null and clearance_slider.editable and clearance_slider.value == 1.,
				"The imported map exposes the independent midground extinction control")
			check(is_equal_approx(graphics._mist.effect._near_clearance_parameters.decode_float(0), .55),
				"Woodland submits its authored 07:00 clearance")
			if clearance_slider != null:
				clearance_slider.value = .5
				await process_frame
				await RenderingServer.frame_post_draw
				check(is_equal_approx(graphics._mist.effect._near_clearance_parameters.decode_float(0), .275)
					and is_equal_approx(graphics._mist._profile.front_scatter_advance_m, .85),
					"Changing the extinction preserves the in-scattering lookup")
				clearance_slider.value = 1.
			map.showcase.set_hour(12.)
			await process_frame
			await RenderingServer.frame_post_draw
			check(graphics._mist._profile.front_scatter_advance_m == 0.
				and graphics._mist.effect._near_clearance_parameters.decode_float(0) == 0.
				and graphics._mist._profile.depth_sampling_weight == 0.,
				"The noon lookups stay neutral")
			map.showcase.set_hour(7.)
			var inherited_profile = selected_profile.duplicate()
			inherited_profile.set("mist_front_scatter_by_hour", null)
			inherited_profile.set("mist_midground_clearance_by_hour", null)
			inherited_profile.set("mist_depth_sampling_by_hour", null)
			inherited_profile.set("mist_scatter_color_by_hour", null)
			inherited_profile.set("mist_scatter_energy_by_hour", null)
			graphics.set_profile(inherited_profile)
			await process_frame
			await RenderingServer.frame_post_draw
			check(graphics._mist._profile.front_scatter_advance_m == 0. and (front_slider == null or not front_slider.editable),
				"A different preset without front scattering clears the lookup and disables the slider")
			check(graphics._mist.effect._near_clearance_parameters.decode_float(0) == 0.
				and (clearance_slider == null or not clearance_slider.editable),
				"A different preset without clearance restores the original extinction")
			check(graphics._mist._profile.depth_sampling_weight == 0.
				and (depth_slider == null or not depth_slider.editable),
				"A different preset without a depth schedule restores the original sampling")
			await process_frame
			await RenderingServer.frame_post_draw
			var chromatic_profile = inherited_profile.duplicate()
			var scatter_color := Gradient.new()
			scatter_color.set_color(0, Color(.45, .7, 1.))
			scatter_color.set_color(1, Color(.45, .7, 1.))
			var scatter_energy := Curve.new()
			scatter_energy.max_value = 2.
			scatter_energy.add_point(Vector2(7. / 24., 1.5))
			scatter_energy.add_point(Vector2(.5, 1.))
			chromatic_profile.set("mist_scatter_color_by_hour", scatter_color)
			chromatic_profile.set("mist_scatter_energy_by_hour", scatter_energy)
			var entry_gain := Curve.new()
			entry_gain.max_value = 4.
			entry_gain.add_point(Vector2(7. / 24., 2.))
			entry_gain.add_point(Vector2(.5, 0.))
			chromatic_profile.set("mist_entry_scatter_by_hour", entry_gain)
			var old_near: Vector3 = graphics._mist_sample.near_layer
			var old_density: float = graphics._mist_sample.volume_density
			var old_payload: PackedByteArray = graphics._mist.effect._parameters
			graphics.set_profile(chromatic_profile)
			await process_frame
			await RenderingServer.frame_post_draw
			var payload: PackedByteArray = graphics._mist.effect._parameters
			var rgb := Vector3(payload.decode_float(112), payload.decode_float(116), payload.decode_float(120))
			var old_rgb := Vector3(old_payload.decode_float(112), old_payload.decode_float(116), old_payload.decode_float(120))
			var luma := Vector3(.2126, .7152, .0722)
			check(rgb.z > rgb.y and rgb.y > rgb.x and not rgb.is_equal_approx(old_rgb)
				and is_equal_approx(rgb.dot(luma), old_rgb.dot(luma)),
				"A portable preset independently tints spatial scattering at the original source luminance")
			check(is_equal_approx(payload.decode_float(124), .63)
				and old_near.is_equal_approx(graphics._mist_sample.near_layer)
				and is_equal_approx(old_density, graphics._mist_sample.volume_density)
				and env.fog_light_color.is_equal_approx(clear_tint),
				"The 07:00 scattering curve reaches the shader without altering extinction or depth fog")
			var entry_payload: PackedByteArray = graphics._mist.effect._ground_haze_parameters
			check(is_equal_approx(entry_payload.decode_float(28), 2.),
				"An imported biome authors the same entry response without Forest or local haze assets")
			graphics.set_weather(1., 0.)
			var cloud_source: Vector3 = graphics._mist_sample.get("linear_scatter_rgb", Vector3.ZERO)
			var cloud_tint: Color = selected_profile.overcast.fog_color.srgb_to_linear()
			check(cloud_source.normalized().is_equal_approx(Vector3(cloud_tint.r, cloud_tint.g, cloud_tint.b).normalized())
				and is_equal_approx(cloud_source.dot(luma), rgb.dot(luma)),
				"Overcast retints the authored scattering at constant luminance")
			graphics.set_weather(0., 0.)
			map.showcase.set_hour(12.)
			await process_frame
			await RenderingServer.frame_post_draw
			payload = graphics._mist.effect._parameters
			check(is_equal_approx(payload.decode_float(124), .42), "Noon uses the authored neutral energy multiplier")
			graphics.set_profile(inherited_profile)
			map.showcase.set_hour(7.)
			await process_frame
			await RenderingServer.frame_post_draw
			check(not graphics._mist_sample.has("linear_scatter_rgb"), "Changing profile clears the optional tint")
			entry_payload = graphics._mist.effect._ground_haze_parameters
			check(is_zero_approx(entry_payload.decode_float(28)), "Switching biome clears the prior entry response")
			var alternate_profile = selected_profile.duplicate()
			var alternate_track := Curve.new()
			alternate_track.add_point(Vector2(0., .8))
			alternate_track.add_point(Vector2(1., .8))
			var primary_track := Curve.new()
			primary_track.add_point(Vector2(0., 1.))
			primary_track.add_point(Vector2(.5, 0.))
			primary_track.add_point(Vector2(1., 1.))
			alternate_profile.local_mist_by_hour = primary_track
			alternate_profile.alternate_mist_by_hour = alternate_track
			var previous_alternate: Resource = map.alternate_mist_region
			map.alternate_mist_region = map.local_mist_region.duplicate()
			map.alternate_mist_region.center_m += Vector3(5., 0., -1.5)
			graphics.set_profile(alternate_profile)
			check(graphics._mist._local_region == map.local_mist_region,
				"A live primary region keeps its slot on an imported map")
			await process_frame
			await RenderingServer.frame_post_draw
			var regions: Dictionary = graphics._mist.effect.snapshot()
			check(regions.get("overlap_mist_gain", 0.) > 0. and regions.additional_mist_gain > 0.,
				"All three authored mist regions contribute while their curves overlap")
			map.showcase.set_hour(12.)
			check(graphics._mist._local_region == map.alternate_mist_region and graphics._mist._local_gain > 0.,
				"The alternate curve can fill the same slot on the imported map")
			await process_frame
			await RenderingServer.frame_post_draw
			check(is_zero_approx(graphics._mist.effect.snapshot().get("overlap_mist_gain", -1.)),
				"Moving the alternate to the primary slot clears its overlap")
			map.alternate_mist_region = previous_alternate
			graphics.set_profile(selected_profile)
			map.showcase.set_hour(7.)
			var attached_compositor := camera.compositor
			check(attached_compositor == opened_compositor, "Adaptive bloom keeps the camera compositor used at Noon")
			check(attached_compositor.compositor_effects.has(graphics._mist.effect) \
				and attached_compositor.compositor_effects.has(graphics._finish_effect)
				and graphics._finish_effect.snapshot().frames > 0,
				"A map opened at noon adds bloom at dusk on the same compositor as the warmed medium")
			var edge_slider := map.find_child("DisplayEdgeStrength",true,false) as HSlider
			check(edge_slider != null and is_equal_approx(edge_slider.value,.60),
				"Woodland defaults to a moderate portable edge strength")
			for index in 6:
				await process_frame
				await RenderingServer.frame_post_draw
			var edges: Dictionary = graphics._finish_effect.snapshot()
			check(edges.get("scene_edges_active",false), "Portable edge pass runs after bounded exposure and before engine grading")
			map.showcase.set_lighting_scale(&"display_edge_strength",0.)
			for index in 6:
				await process_frame
				await RenderingServer.frame_post_draw
			var original: Dictionary = graphics._finish_effect.snapshot()
			check(not original.get("scene_edges_active",false) and original.bytes == edges.bytes,
				"Turning off portable edges keeps the same scratch memory budget and only removes the filter")
			map.showcase.set_lighting_scale(&"display_edge_strength",.60)
			check(env.fog_density > 0., "Ordinary materials keep valid native fog while custom receivers substitute the medium")
			var full_bytes: int = graphics._mist.effect.snapshot().bytes
			graphics.set_quality(1)
			for index in 8:
				await process_frame
				await RenderingServer.frame_post_draw
			var balanced_bytes: int = graphics._mist.effect.snapshot().bytes
			check(graphics._mist.visible and balanced_bytes > 0 and balanced_bytes < full_bytes,
				"Changing from Full to Balanced rebuilds a smaller mist grid")
			check(not graphics._finish_effect.enabled, "Balanced skips adaptive bloom")
			check(edge_slider != null and not edge_slider.editable and not graphics._finish_effect.snapshot().get("scene_edges_active",false),
				"Balanced releases the edge filter with the adaptive finish")
			graphics.set_quality(2)
			map.showcase.set_hour(19.5)
			for index in 8:
				await process_frame
				await RenderingServer.frame_post_draw
			check(graphics._mist.effect.snapshot().bytes == full_bytes and graphics._finish_effect.enabled,
				"Switching back to Full restores the larger grid and adaptive bloom")
			check(not graphics._mist_sample.get("ground_haze", PackedFloat32Array()).is_empty(),
				"Woodland twilight reaches the shared mist renderer")
			map.showcase.set_hour(12.)
			check(graphics._mist_sample.get("ground_haze", PackedFloat32Array()).is_empty(),
				"Returning to Noon clears twilight parameters")
			map.showcase.set_hour(19.5)
			var woodland = map.biome_graphics
			for index in 8:
				await process_frame
				await RenderingServer.frame_post_draw
			check(graphics._mist.effect.snapshot().bytes > 0 and graphics._finish_effect.snapshot().bytes > 0,
				"Woodland allocates both effects before comparing biomes")
			var programs := await compositor_programs(graphics._mist.effect, graphics._finish_effect)
			graphics.set_profile(MEADOW)
			check(not graphics._mist.visible and graphics._mist_sample.is_empty(),
				"Switching preset cannot leave the previous medium active")
			for index in 8:
				await process_frame
				await RenderingServer.frame_post_draw
			check(graphics._mist.effect.snapshot().bytes == 0,
				"Meadow releases the unused spatial mist grid even at Full quality")
			check(graphics._finish_effect.snapshot().bytes == 0,
				"Meadow releases the unused adaptive bloom textures even at Full quality")
			check(await compositor_programs(graphics._mist.effect, graphics._finish_effect) == programs,
				"Meadow releases frame resources while keeping reusable compositor programs")
			check(env.fog_density > 0. and env.glow_enabled and is_equal_approx(map.showcase.hour, 19.5),
				"Meadow keeps built-in fog and glow and the current time")
			graphics.set_profile(woodland)
			for index in 8:
				await process_frame
				await RenderingServer.frame_post_draw
			check(graphics._mist.effect.snapshot().ready and graphics._finish_effect.snapshot().bytes > 0,
				"Returning to Woodland rebuilds both effects on the existing camera")
			check(await compositor_programs(graphics._mist.effect, graphics._finish_effect) == programs,
				"Returning to Woodland reuses the original mist and bloom pipelines")
			graphics.set_quality(0)
			await process_frame
			await RenderingServer.frame_post_draw
			check(not graphics._mist.visible and not graphics._finish_effect.enabled and env.fog_density > 0.,
				"Quality fallback uses native depth fog and skips the adaptive effect")
			graphics.set_quality(2)
			for index in 15:
				await process_frame
				await RenderingServer.frame_post_draw
			map.set_review_view("overview")
			await process_frame
			await RenderingServer.frame_post_draw
			check(not graphics._mist.visible and env.fog_density > 0.,
				"Changing camera restores native depth fog in overview")
		else:
			check(graphics._mist == null and graphics._finish_effect == null and env.fog_density > 0.,
				"Compatibility renderer uses depth fog without compositor allocations")
	map.free()
	await process_frame
	if mobile:
		await check_meadow_irradiance()
		await process_frame
		await check_portable_trail()
	print("BIOME_SHARED_CHECKS ", checks, " failures=", failures)
	quit(int(not failures.is_empty()))

func compositor_programs(mist: CompositorEffect, finish: CompositorEffect) -> Dictionary:
	var receipt := {}
	RenderingServer.call_on_render_thread(func() -> void:
		receipt["mist"] = mist._pipeline
		receipt["finish"] = finish._programs.duplicate(true)
	)
	await RenderingServer.frame_post_draw
	return receipt


func check_mist_blockers(geometry: Node3D, source: Vector3) -> void:
	# Trace through the topmost occupied half cell in the imported layout.
	var top := Vector3i(0, -2147483648, 0)
	for cell: Vector3i in geometry._occupied_halves:
		if cell.y > top.y:
			top = cell
	var surface: Vector3 = geometry._offset + Vector3(top.x + .5, (top.y + 1) * .5, top.z + .5)
	var above := geometry.to_global(surface + Vector3.UP)
	var below := geometry.to_global(surface - Vector3.UP * .01)
	check(geometry.terrain_blocks_segment(above, below)
		and geometry.terrain_blocks_segment(below, above), "Sun and return rays detect a solid half cell either way")
	check(not geometry.terrain_blocks_segment(above, geometry.to_global(surface + Vector3.UP * .01))
		and not geometry.terrain_blocks_segment(above, above), "Sun queries stop at the receiver")
	var original: PackedByteArray = geometry.mist_blockers(source, .75)
	if original.size() != 592:
		check(false, "Expected a full lamp grid before cache checks")
		return
	var frozen := original.duplicate()
	check(is_same(original, geometry.mist_blockers(source, .75)), "Grass and mist reuse the same lamp snapshot")
	var dim: PackedByteArray = geometry.mist_blockers(source, .25)
	check(dim.decode_float(12) == .25 and dim.slice(16) == frozen.slice(16) and original == frozen,
		"Changing lamp opacity keeps the old snapshot intact")
	var anchor := geometry.global_position
	var shift := Vector3(2., 1., -4.)
	geometry.global_position = anchor + shift
	var translated: PackedByteArray = geometry.mist_blockers(source + shift, .25)
	geometry.global_position = anchor
	check(translated.decode_float(0) == frozen.decode_float(0) + shift.x and translated.slice(16) == frozen.slice(16)
		and dim.decode_float(0) == frozen.decode_float(0), "Moving the map refreshes only the grid header")
	# Compare each sliding window to the uncompressed half-blocks, including
	# movement in both vertical directions and a teleport without overlap.
	var offsets := [Vector3.ZERO, Vector3(1, 1, -1), Vector3(-1, -2, 1), Vector3(14, 0, 0)]
	for offset: Vector3 in offsets:
		var grid: PackedByteArray = geometry.mist_blockers(source + offset, .75)
		if grid.size() != 592:
			check(false, "Lamp blocker grid must have a header and 144 columns")
			return
		var origin := Vector3(grid.decode_float(0), grid.decode_float(4), grid.decode_float(8))
		var first := Vector3i((geometry.to_local(origin) - geometry._offset).round())
		var matches := grid.decode_float(12) == .75
		for column in 144:
			var mask := grid.decode_u32(16 + 4 * column)
			var cell := Vector3i(first.x + column % 12, first.y * 2, first.z + floori(column / 12.))
			for half in 24:
				if bool(mask & (1 << half)) != geometry._occupied_halves.has(cell):
					matches = false
				cell.y += 1
		check(matches, "Lamp grid follows solid terrain at offset %s" % offset)
	check(original == frozen, "Sliding lamp grid preserves in-flight frames")


func check_player_pool(map: Node3D) -> void:
	var graphics = map.biome_controller
	var review = map.showcase
	var profile: Resource = graphics._profile
	var quality: int = graphics.quality
	var slider := review._settings._widgets.get("lantern") as HSlider
	var shade := review._settings._widgets.get("lantern_terrain_shadow") as HSlider
	var leaves := review._settings._widgets.get("night_leaf_lamp_shoulder") as HSlider
	var opening := review._settings._widgets.get("portable_leaf_opening") as HSlider
	check((opening != null) == map.geometry.has_imported_leaf_blocks() and profile.leaf_opening_radius > 0.
		and MEADOW.leaf_opening_radius == 0., "Woodland opens only imported foliage on supported layouts")
	check((leaves != null) == map.geometry.has_imported_leaf_blocks(),
		"Woodland offers leaf response only for layouts with imported leaves")
	check(slider != null and shade != null, "Imported map exposes both player light controls")
	if slider == null or shade == null:
		return
	var atlas := map.get_viewport().positional_shadow_atlas_size
	graphics.set_quality(graphics.Quality.FULL)
	review.set_hour(22.)
	var lamp := graphics.get("_player_pool") as OmniLight3D
	check(is_instance_valid(lamp) and lamp.visible and lamp.shadow_enabled, "Woodland player lights terrain at night")
	if lamp == null:
		return
	check_mist_blockers(map.geometry, lamp.global_position)
	var turf := review._settings._widgets.get("lantern_grass_tone") as HSlider
	check(turf != null and turf.editable and map.look._turf_pool_weight > 0., "Woodland enables turf lamp control")
	if turf == null:
		return
	turf.value = .35
	check(is_equal_approx(map.look._turf_pool_weight, .35), "Turf slider reaches the material binding")
	check(graphics._mist._lantern_grid().size() == 592, "Full quality provides terrain for mist shadows")
	check(lamp.omni_shadow_mode == OmniLight3D.SHADOW_DUAL_PARABOLOID
		and lamp.basis.z.is_equal_approx(Vector3.BACK), "Imported map keeps the default shadow projection")
	var energy := lamp.light_energy
	var source: float = profile.player_pool_energy * profile.player_pool_contrast_gain
	var soft := review._settings._widgets.get("portable_pool_softness") as HSlider
	check(soft != null and soft.editable and soft.value == 1. and lamp.omni_attenuation == 0.,
		"Woodland defaults to bounded near lighting")
	if soft != null:
		var radius := lamp.omni_range
		var warm: float = graphics._mist_sample.player_light_weight
		var pivot := 3.15
		var ring := energy * pow(1. - pow(pivot / radius, 4.), 2.)
		soft.drag_started.emit()
		soft.value = 0.
		soft.drag_ended.emit(true)
		check(lamp.omni_attenuation == 1. and lamp.omni_range == profile.player_pool_radius
			and lamp.light_energy > energy and is_equal_approx(lamp.light_energy, source) and lamp.shadow_enabled,
			"Zero restores authored falloff and power")
		check(is_equal_approx(ring, lamp.light_energy / pivot * pow(1. - pow(pivot / lamp.omni_range, 4.), 2.)),
			"Pool keeps incident light at the walking ring")
		check(warm == graphics._mist_sample.player_light_weight and graphics._mist._radius == profile.player_pool_radius,
			"Surface softness leaves warm scattering unchanged")
		review._settings._undo_last()
		check(soft.value == 1. and lamp.light_energy == energy and lamp.omni_range == radius, "Undo restores soft pool")
		soft.value = .5
		check(lamp.omni_attenuation == .5 and lamp.light_energy > energy and is_equal_approx(lamp.omni_range, radius)
			and graphics._mist_sample.player_light_weight == warm, "Partial softness blends continuously")
		soft.value = 1.
		check(is_equal_approx(radius, 8.) and radius == profile.player_pool_radius, "Woodland keeps full lamp reach")
		var old_trim: float = profile.player_pool_range_trim
		profile.player_pool_range_trim = .15
		soft.value = .5
		check(is_equal_approx(lamp.omni_range, 7.4), "Legacy trim interpolates with softness")
		soft.value = 1.
		check(is_equal_approx(lamp.omni_range, 6.8), "Legacy trim preserves compact reach")
		profile.player_pool_range_trim = old_trim
		graphics.refresh()
	var air := review._settings._widgets.get("lantern_air") as HSlider
	var balance := review._settings._widgets.get("portable_moon_balance") as HSlider
	var sky: Environment = map.get_node("WorldEnvironment").environment
	var moon := map.get_node("Sun") as DirectionalLight3D
	var key := moon.light_color
	var ambient := sky.ambient_light_color
	check(air != null and balance != null and air.editable and balance.editable,
		"Portable night offers independent air and light controls")
	if air != null and balance != null:
		var density: float = graphics._mist_sample.volume_density
		check(is_equal_approx(graphics._mist_sample.player_light_weight, source * profile.player_pool_scatter)
			and is_equal_approx(graphics._mist._radius, profile.player_pool_radius)
			and (graphics._mist._actor + Vector3.UP * 1.4).is_equal_approx(lamp.global_position),
			"Warm scattering keeps the authored envelope at the current lamp pose")
		air.drag_started.emit()
		air.value = 0.
		air.drag_ended.emit(true)
		check(graphics._mist_sample.player_light_weight == 0. and graphics._mist_sample.volume_density == density
			and lamp.light_energy == energy and ambient == sky.ambient_light_color and key == moon.light_color,
			"Turning off scattered light leaves surface lighting and extinction alone")
		check(graphics._mist._lantern_grid().is_empty(), "No blocker update when warm mist is off")
		review._settings._undo_last()
		check(graphics._mist_sample.player_light_weight > 0. and air.value == 1., "Undo restores scattered light")
		balance.value = 0.
		check(sky.ambient_light_color.g > ambient.g and moon.light_color.g > key.g
			and is_equal_approx(lamp.light_energy, energy / profile.player_pool_contrast_gain)
			and is_equal_approx(graphics._mist_sample.player_light_weight, profile.player_pool_energy * profile.player_pool_scatter),
			"Zero removes the moon contrast gain from surface light and air")
		balance.value = 1.
		check(sky.ambient_light_color == ambient and moon.light_color == key and lamp.light_energy == energy,
			"Night source adjustment never accumulates")
	check(graphics._has_leaf_lamp(profile) and not graphics._has_leaf_lamp(MEADOW),
		"Only the woodland preset opts into the leaf response on this map")
	if leaves == null:
		check(map.look._leaf_player_lamp == Vector4.ZERO, "No leaf light binding on open ground")
	var ground = graphics._actor_ground_light
	if ground != null and ground.supported:
		check(ground._player_pool == lamp and ground._player_pool_gain > 0., "Night lighting feeds the ground receivers")
		var chroma := review._settings._widgets.get("actor_pool_chroma") as HSlider
		check(chroma != null and chroma.editable and chroma.value == 1., "Woodland lamp color control")
		if chroma != null:
			chroma.drag_started.emit()
			chroma.value = .5
			chroma.drag_ended.emit(true)
			check(is_equal_approx(ground.pool_chroma, profile.actor_pool_chroma * .5), "Live reflected hue")
			review._settings._undo_last()
			check(chroma.value == 1. and ground.pool_chroma == profile.actor_pool_chroma, "Undo reflected hue")
		var spread := review._settings._widgets.get("actor_lamp_spread") as HSlider
		check(spread != null and spread.editable and spread.value == 1. and profile.actor_lamp_spread > 0.
			and ground._lamp_spread == profile.actor_lamp_spread, "Woodland defaults to wider lamp return")
		if spread != null:
			var power: float = ground._power
			var air_gain: float = graphics._mist_sample.player_light_weight
			spread.drag_started.emit()
			spread.value = .5
			spread.drag_ended.emit(true)
			check(is_equal_approx(ground._lamp_spread, profile.actor_lamp_spread * .5) and ground._power == power
				and lamp.light_energy == energy and graphics._mist_sample.player_light_weight == air_gain,
				"Live spread changes only the reflected component")
			review._settings._undo_last()
			check(spread.value == 1. and ground._lamp_spread == profile.actor_lamp_spread, "Undo restores diffuse spread")
			graphics.set_quality(graphics.Quality.BALANCED)
			check(not spread.editable and ground._lamp_spread == 0., "Balanced keeps sky fill only")
			graphics.set_quality(graphics.Quality.FULL)
			check(spread.editable and ground._lamp_spread == profile.actor_lamp_spread, "Full resumes diffuse spread")
		var original_track: Curve = profile.lantern_ground_return_by_hour
		var track := Curve.new()
		track.add_point(Vector2(0., .75))
		track.add_point(Vector2(1., .75))
		profile.lantern_ground_return_by_hour = track
		graphics.refresh_player_pool()
		check(is_equal_approx(ground._player_pool_gain, profile.actor_player_pool_return),
			"Full moonlight leaves the original player return intact")
		review.set_hour(19.5)
		var dusk_power := lamp.light_energy
		var dusk_gain: float = ground._player_pool_gain
		profile.lantern_ground_return_by_hour = null
		graphics.refresh_player_pool()
		check(dusk_gain > ground._player_pool_gain and is_equal_approx(lamp.light_energy, dusk_power)
			and is_equal_approx(ground._player_pool_gain, profile.actor_player_pool_return),
			"Biome curve fills the missing moonlight without changing direct light or the default")
		profile.lantern_ground_return_by_hour = original_track
		var sunlight: HSlider = graphics._actor_sun_slider
		check(sunlight != null and sunlight.editable and ground._sun_gain == 0.,
			"Woodland keeps the sunset handoff independent of reflected sunlight")
		for hour in [7., 16.5]:
			review.set_hour(hour)
			var full_gain: float = ground._sun_gain
			check(profile.actor_sun_return_lift > 0. and is_equal_approx(ground.sun_return_lift, profile.actor_sun_return_lift),
				"Woodland reads the effective patch height from its preset")
			review.set_lighting_scale(&"actor_sun_return", 0.)
			check(ground.sun_return_lift == 0., "No raised patch when reflected sunlight is disabled")
			var fill: float = ground._power
			review.set_lighting_scale(&"actor_sun_return", .5)
			check(full_gain > 0. and is_equal_approx(ground._sun_gain, full_gain * .5)
				and ground._power == fill, "Sun slider affects only the directional return")
			review.set_lighting_scale(&"actor_sun_return", 1.)
		graphics.set_quality(graphics.Quality.BALANCED)
		check(ground._sun_gain == 0. and ground._power > 0. and not sunlight.editable,
			"Balanced retains sky fill without tracing sunlight")
		check(ground.sun_return_lift == 0., "No sun patch lift at Balanced")
		graphics.set_quality(graphics.Quality.FULL)
		review.set_lighting_scale(&"actor_ground_light", 0.)
		check(ground._sun_gain == 0. and not sunlight.editable, "Disabling receivers also disables sunlight")
		review.set_lighting_scale(&"actor_ground_light", 1.)
		check(ground._sun_gain > 0. and sunlight.editable, "Restoring receivers restores sunlight")
		for transition in [15.25, 18.]:
			review.set_hour(transition)
			check(ground._sun_gain > 0. and ground._sun_gain < 1.1
				and is_equal_approx(ground._side_daylight, ground._sun_gain * .75),
				"Both diagonals follow the same afternoon fade at %s" % transition)
		review.set_hour(16.5)
		for frame in 6:
			await physics_frame
		var lateral: float = ground._side_daylight
		check(is_equal_approx(lateral, .825) and ground._side_gain == 0.
			and ground._side_lights.size() == 2 and MEADOW.actor_side_daylight_by_hour == null,
			"Woodland uses the second floor diagonal at 16:30 without a lamp")
		var daylight_energy: float = map.get_node("Sun").light_energy
		review.set_lighting_scale(&"actor_sun_return", .5)
		check(is_equal_approx(ground._side_daylight, .5 * lateral)
			and map.get_node("Sun").light_energy == daylight_energy, "Sun return slider scales indirect light only")
		review.set_lighting_scale(&"actor_sun_return", 0.)
		check(ground._side_daylight == 0. and not ground._side_lights[0].visible
			and not ground._side_lights[1].visible, "No stale afternoon contribution")
		review.set_lighting_scale(&"actor_sun_return", 1.)
		graphics.set_quality(graphics.Quality.BALANCED)
		check(ground._side_daylight == 0., "Balanced skips extra daylight rays")
		graphics.set_quality(graphics.Quality.FULL)
		for anchor in [7., 14.25, 18.75, 19.5, 22., 12.]:
			review.set_hour(anchor)
			check(is_zero_approx(ground._side_daylight), "Lateral daylight clears at %s" % anchor)
		check(ground._sun_gain == 0., "Approved noon stays unchanged")
		check(ground.sun_return_lift == 0., "No sun patch lift at noon")
		var saved_weather: float = graphics.weather_weight
		graphics.set_weather(0., 0.)
		check(ground._power == 0., "Clear noon retains the approved neutral receiver")
		graphics.set_weather(.75, 0.)
		check(is_equal_approx(ground._power, .2475) and ground._sun_gain == 0.,
			"Overcast noon uses diffuse fill without a directional return")
		review.set_lighting_scale(&"actor_ground_light", 0.)
		check(ground._power == 0., "Ground light control can remove overcast fill")
		review.set_lighting_scale(&"actor_ground_light", 1.)
		graphics.set_quality(graphics.Quality.BALANCED)
		check(ground._power == 0., "Balanced skips additional noon lights")
		graphics.set_quality(graphics.Quality.FULL)
		graphics.set_weather(saved_weather, 0.)
		check(ground._lamp_spread == 0., "No stale lamp response at noon")
		review.set_hour(22.)
		check(ground._sun_gain == 0., "Moonlight cannot drive the sunlight response")
		check(ground.sun_return_lift == 0., "No sun patch lift at moonlight")
		review.set_lighting_scale(&"actor_ground_light", 0.)
		check(ground._player_pool_gain == 0. and lamp.visible, "Ground comparison keeps direct lighting")
		review.set_lighting_scale(&"actor_ground_light", 1.)
	var other := OmniLight3D.new()
	other.shadow_enabled = true
	map.add_child(other)
	graphics.refresh_player_pool()
	check(not lamp.shadow_enabled and map.get_viewport().positional_shadow_atlas_size == atlas,
		"Existing local shadow casters keep their original atlas")
	check(map.look._turf_header.w == 0., "Turf releases blockers when another caster owns the atlas")
	other.free()
	graphics.refresh_player_pool()
	check(lamp.shadow_enabled, "The player can resume terrain shadows after the other light exits")
	check(map.look._turf_header.w > 0., "Turf shadows resume with the atlas")
	check(energy > 0. and lamp.global_position.is_equal_approx(map.presentation.player_position() + Vector3.UP * 2.71),
		"Pool follows the rendered position, independent of the map origin")
	shade.value = 0.
	check(graphics._mist._lantern_grid().is_empty(), "Terrain shadow slider also releases the mist grid")
	check(not lamp.shadow_enabled and lamp.visible and map.get_viewport().positional_shadow_atlas_size == atlas,
		"Shadow comparison releases the atlas without hiding the pool")
	shade.value = 1.
	slider.drag_started.emit()
	slider.value = 0.
	slider.drag_ended.emit(true)
	check(not lamp.visible and not lamp.shadow_enabled, "Zero intensity removes the light and its shadows")
	check(not turf.editable and map.look._turf_pool_weight == 0., "Lamp off locks turf tone")
	check(graphics._mist_sample.player_light_weight == 0. and graphics._mist._radius > 0.,
		"Zero lamp strength clears scatter without a zero falloff denominator")
	review._settings._undo_last()
	check(lamp.visible and lamp.shadow_enabled and is_equal_approx(lamp.light_energy, energy), "Undo restores both")
	check(turf.editable and is_equal_approx(turf.value, .35) and is_equal_approx(map.look._turf_pool_weight, .35),
		"Undo restores the previous grass response")
	graphics.set_quality(graphics.Quality.BALANCED)
	check(lamp.visible and not lamp.shadow_enabled and not shade.editable, "Balanced uses the unshadowed pool")
	check(soft != null and soft.editable and lamp.light_energy == energy and lamp.omni_attenuation == 0.,
		"Balanced also bounds the pool without extra lights")
	check(graphics._mist_sample.player_light_weight > 0., "Balanced uses the same mist emitter")
	check(graphics._mist._lantern_grid().is_empty(), "Balanced does not request terrain samples")
	check(turf.editable and map.look._turf_header.w == 0., "Balanced retains tint without blockers")
	if ground != null:
		check(ground._player_pool_gain == 0., "Balanced skips extra ground visibility rays")
	graphics.set_quality(graphics.Quality.ESSENTIAL)
	check(not lamp.visible and not slider.editable, "Essential skips the dynamic player light")
	var returned: Vector3 = map.look._night_return
	check(returned.x > returned.y and returned.y > 0. and returned.z == 0., "Essential evening diffuse")
	var body: Array = map.look.actor_materials[0]
	var adapted := body[0].get_active_material(body[1]) as ShaderMaterial
	check(adapted != null and adapted.get_shader_parameter("portable_night_return") == returned,
		"Portable controller receives the same night compensation")
	graphics._actor_ground_slider.value = 0.
	check(map.look._night_return == Vector3.ZERO, "Night response disabled")
	graphics._actor_ground_slider.value = 1.
	check(not turf.editable and map.look._turf_pool_weight == 0., "Essential releases turf palette")
	check(air != null and not air.editable and not graphics._mist.visible, "Essential skips the mist emitter")
	graphics.set_quality(graphics.Quality.FULL)
	graphics.set_profile(MEADOW)
	check(not lamp.visible and not lamp.shadow_enabled and not slider.editable, "No curve means no player light")
	check(soft != null and not soft.editable, "No pool softness on neutral biome")
	check(not turf.editable and map.look._turf_pool_weight == 0., "Neutral biome releases turf palette")
	turf.value = 1.
	check(balance != null and not balance.editable and air != null and not air.editable, "Neutral biome leaves night controls inactive")
	graphics.set_profile(profile)
	map.set_review_view("overview")
	check(not lamp.visible and not lamp.shadow_enabled, "Overview keeps the map free of player lighting")
	map.set_review_view("gameplay")
	check(lamp.visible and lamp.shadow_enabled, "Gameplay restores the current lighting")
	var previous := 1.
	for minute in range(180, 361):
		var weight: float = profile.player_pool_by_hour.sample(minute / 1440.)
		check(weight >= 0. and weight <= previous + .000001 and previous - weight < .017,
			"Player light fades continuously at minute %d" % minute)
		previous = weight
	var strength := {0.: 1., 24.: 1., 3.: 1., 3.75: .5, 4.5: .25, 5.25: .1325,
		6.: 0., 19.5: .5, 7.: 0., 12.: 0., 16.5: 0.}
	for hour: float in strength:
		review.set_hour(hour)
		check(lamp.visible == (strength[hour] > 0.) and lamp.shadow_enabled == lamp.visible,
			"Player light and shadow respect the biome at %s" % hour)
		check(is_equal_approx(lamp.light_energy, strength[hour] * energy), "Player pool strength at %s" % hour)
		check(is_equal_approx(graphics._mist_sample.player_light_weight, source * (lamp.light_energy / energy) * profile.player_pool_scatter),
			"Air follows the lamp fade at %s" % hour)
		if hour == 6.:
			check(map.get_viewport().positional_shadow_atlas_size == atlas, "Sunrise releases the lamp atlas")
	check(map.get_viewport().positional_shadow_atlas_size == atlas, "Daylight restores the original atlas")
	graphics.set_quality(quality)
	review.set_hour(12.)

func check_fixture_visibility() -> void:
	var terrain := preload("res://scripts/world_map_geometry.gd").new()
	root.add_child(terrain)
	var source := Vector3(.5, .09, .5)
	var feet := Vector3(2.5, .01, .5)
	check(terrain.actor_light_visibility(source, feet) == Vector3.ONE, "Unobstructed patch reaches all heights")
	terrain._occupied_halves[Vector3i(1, 0, 0)] = true
	check(terrain.actor_light_visibility(source, feet) == Vector3(0., 0., 1.), "Half block leaves a path to the head")
	terrain._occupied_halves[Vector3i(1, 1, 0)] = true
	check(terrain.actor_light_visibility(source, feet) == Vector3.ZERO, "Solid wall blocks the return path")
	terrain.free()

func check_lateral_return(map: Node3D) -> void:
	check_fixture_visibility()
	var graphics = map.biome_controller
	var review = map.showcase
	var original: int = graphics.quality
	graphics.set_quality(graphics.Quality.FULL)
	review.set_hour(22.)
	for frame in 6:
		await physics_frame
	var ground = graphics._actor_ground_light
	var pivot: float = ground.side_near_pivot
	check(pivot == 1.25 and MEADOW.actor_lamp_near_pivot == 0., "Only Woodland opts into short-patch spreading")
	var direction := Vector2(-1.45, 1.1)
	var center := Vector2(.5, .5)
	var near_edge := Vector2(.5, .59)
	var radius: float = ground._near_radius(near_edge, direction)
	check(radius > ground.MIN_RADIUS and radius < ground.SHORT_RADIUS
		and (near_edge + direction * radius).floor() != (near_edge + direction).floor(),
		"Short ground tap contracts before the blocked column")
	check(is_equal_approx(radius, ground._near_radius(-near_edge, -direction))
		and is_equal_approx(radius, ground._near_radius(near_edge + Vector2(-7., 12.), direction)),
		"Return width follows the terrain grid under translation and reflection")
	check(is_equal_approx(ground._near_radius(center, direction), ground.SHORT_RADIUS)
		and is_equal_approx(ground._near_radius(Vector2(.5, .1), direction), ground.NEAR_RADIUS),
		"Normal near floor and center taps keep their sampled location")
	ground.side_near_pivot = 0.
	check(is_equal_approx(ground._near_radius(near_edge, direction), ground.SHORT_RADIUS),
		"Zero pivot keeps earlier layout sampling")
	ground.side_near_pivot = pivot
	var sides = ground.get("_side_lights")
	check(sides != null and sides.size() == 2, "Woodland samples both sides of the lit meadow")
	if sides != null and sides.size() == 2:
		var primary: Vector3 = ground._spots[0].global_position - map.player.global_position
		for light: OmniLight3D in sides:
			var offset: Vector3 = light.global_position - map.player.global_position
			check(light.visible and light.light_energy > 0. and not light.shadow_enabled
				and light.light_cull_mask == ground.RECEIVER_LAYER and light.light_specular == 0.,
				"Only the character receives diffuse light from the lateral patch")
			check(absf(Vector2(offset.x, offset.z).dot(Vector2(primary.x, primary.z))) < .01,
				"Side samples cover the missing direction")
		var energy: float = graphics._player_pool.light_energy
		review.set_lighting_scale(&"actor_lamp_spread", 0.)
		check(not sides[0].visible and not sides[1].visible and graphics._player_pool.light_energy == energy,
			"Zero spread removes lateral lights without dimming the ground")
		review.set_lighting_scale(&"actor_lamp_spread", 1.)
		for frame in 4:
			await physics_frame
		check(sides[0].visible and sides[1].visible, "Spread recovers on a paused clock")
		# Use a short displacement on the same plane, below the teleport threshold.
		var before: Vector3 = map.player.global_position
		var strength: float = review._lighting_scale(&"lantern")
		# Below the energy ceiling, any stale position used for one of the
		# two symmetric paths shows up directly in the sampled radiance.
		review.set_lighting_scale(&"lantern", .35)
		for step in [1., -1., 0.]:
			map.player.global_position = before + Vector3.RIGHT * .24 * step
			map.player.reset_physics_interpolation()
			ground._sample_next = true
			await physics_frame
			await RenderingServer.frame_post_draw
			check(ground._pool_return[0].x > 0. and ground._pool_return[0].x < .3
				and ground._pool_return[0].is_equal_approx(ground._pool_return[1]),
				"Both ground samples use the same physics pose as the overhead light")
			var pose: Vector3 = map.presentation.player_position()
			for i in 2:
				var axis: Vector3 = ground.OFFSETS[i]
				var main_delta: Vector3 = ground._spots[i].global_position - pose - axis
				var side_delta: Vector3 = sides[i].global_position - pose - Vector3(axis.z, 0., -axis.x)
				check(Vector2(main_delta.x, main_delta.z).length() < .001
					and Vector2(side_delta.x, side_delta.z).length() < .001,
					"Both diffuse pairs stay centered on the rendered actor on flat ground")
		review.set_lighting_scale(&"lantern", strength)
		graphics.set_quality(graphics.Quality.ESSENTIAL)
		check(not ground.is_physics_processing() and not RenderingServer.frame_pre_draw.is_connected(ground._follow_pose),
			"Essential stops tracking inactive light receivers")
		graphics.set_quality(graphics.Quality.BALANCED)
		check(ground.is_physics_processing() and RenderingServer.frame_pre_draw.is_connected(ground._follow_pose),
			"Balanced resumes tracking the main pair")
		check(not sides[0].visible and not sides[1].visible, "Balanced skips both side lights")
		graphics.set_quality(graphics.Quality.FULL)
		for frame in 4:
			await physics_frame
		review.set_hour(6.)
		check(not sides[0].visible and not sides[1].visible, "Dawn clears the extra lights even with sky bounce")
	graphics.set_quality(original)
	review.set_hour(12.)

func check_sky_blend(map: Node3D, hour: float) -> void:
	var review = map.showcase
	var slider := review._settings._sliders.get("sky_blend") as HSlider
	check(slider != null and slider.editable and slider.value == 1., "Skylight blend starts enabled")
	if slider == null:
		return
	var env: Environment = map.get_node("WorldEnvironment").environment
	var sun := map.get_node("Sun") as DirectionalLight3D
	var saved_hour: float = review.hour
	review.set_hour(hour)
	var before := env.ambient_light_color
	var direct := sun.light_energy
	var fog := env.fog_light_color
	slider.drag_started.emit()
	slider.value = 0.
	slider.drag_ended.emit(true)
	check(not env.ambient_light_color.is_equal_approx(before), "Sky changes immediately at dawn")
	check(sun.light_energy == direct and env.fog_light_color == fog, "Sun and fog stay independent of sky smoothing")
	review._settings._undo_last()
	check(env.ambient_light_color.is_equal_approx(before) and slider.value == 1., "Undo restores sky tint")
	review.set_hour(saved_hour)


func check_portable_trail() -> void:
	# Same imported geometry as Forest, with a portable palette and no data
	# from the smaller test layout. Never edit either stored scene.
	var map = PORTABLE_SCENE.instantiate()
	map.map_layout_path = "res://assets/maps/world_map/runtime.json"
	map.terrain_mist_visibility_path = ""
	map.terrain_irradiance_path = ""
	map.terrain_penumbra_path = ""
	root.add_child(map)
	current_scene = map
	await process_frame
	var look = map.look
	check(map.map_ready and not look._trail_materials.is_empty(), "Exposed path finds soil materials")
	for item: Array in look.terrain_materials:
		var mat: ShaderMaterial = item[3]
		if item[2].resource_name != "DI_V3_dirt":
			check(mat not in look._trail_materials, "Other materials cannot claim the soil pass")
		elif mat in look._trail_materials:
			check(mat.shader.code.contains("#define GAF_WORLD_TRAIL") and mat.get_shader_parameter("meadow_page") == look._meadow_page
				and mat.get_shader_parameter("path_surface_map") == look.path_map, "Soil shares meadow ink and height survey")
	if not look._trail_materials.is_empty():
		var soil: ShaderMaterial = look._trail_materials[0]
		var cut: ShaderMaterial = map.geometry._make_cutaway_material(soil)
		check(cut.shader.code.contains("#define GAF_WORLD_TRAIL") and cut.get_shader_parameter("path_surface_map") == look.path_map
			and cut.get_shader_parameter("meadow_page") == look._meadow_page, "Cutaway preserves soil survey and ink")
		map.showcase.set_lighting_scale(&"meadow_print", 0.)
		check(soil.get_shader_parameter("meadow_print") == 0., "Trail slider switches off")
		map.showcase.set_lighting_scale(&"meadow_print", 1.)
		check(is_equal_approx(soil.get_shader_parameter("meadow_print"), map.biome_graphics.meadow_print_strength),
			"Trail slider restores the biome strength")
	map.free()

func check_meadow_print(map: Node3D) -> void:
	check(map.look._trail_materials.is_empty(), "Buried dirt does not bind a trail material")
	var review = map.showcase
	var slider := review._settings._sliders.get("meadow_print") as HSlider
	var strength: float = map.biome_controller._profile.meadow_print_strength
	check(slider != null and slider.editable and strength > 0., "Woodland exposes grass print")
	if slider == null or map.look._turf_materials.is_empty(): return
	var page: Texture2D = map.look._meadow_page
	check(page != null and page.get_size() == Vector2(128,128), "Shared turf page size")
	for mat: ShaderMaterial in map.look._turf_materials + map.look._ground_blended_grass:
		check(mat.shader.code.contains("#define GAF_WORLD_MEADOW") and mat.get_shader_parameter("meadow_page") == page
			and is_equal_approx(mat.get_shader_parameter("meadow_print"), strength), "Turf and blades share the biome print")
	var cut: ShaderMaterial = map.geometry._make_cutaway_material(map.look._turf_materials[0])
	check(cut.get_shader_parameter("meadow_page") == page and cut.shader.code.contains("#define GAF_WORLD_MEADOW"),
		"New cutaway keeps the print")
	var gain: Vector3 = map.look._grass_blade_gain
	slider.drag_started.emit()
	slider.value = 0.
	slider.drag_ended.emit(true)
	check(map.look._meadow_print == 0. and gain == map.look._grass_blade_gain, "Print leaves daylight intact")
	review._settings._undo_last()
	check(is_equal_approx(map.look._meadow_print, strength) and page == map.look._meadow_page, "Undo reuses the turf page")

func check_grass_blades(map: Node3D) -> void:
	check_meadow_print(map)
	var review = map.showcase
	var slider := review._settings._sliders.get("grass_blade_color") as HSlider
	check(slider != null and slider.editable, "Woodland exposes its blade palette")
	if slider == null:
		return
	review.set_hour(16.5)
	var turf := review._settings._sliders.get("turf_sun_balance") as HSlider
	check(turf != null and turf.editable and map.look._turf_direct_lift > 0., "Woodland lights the ground under grass")
	if turf != null:
		var lift: float = map.look._turf_direct_lift
		turf.drag_started.emit()
		turf.value = 0.
		turf.drag_ended.emit(true)
		check(map.look._turf_direct_lift == 0., "Turf control can switch off in gameplay")
		review._settings._undo_last()
		check(is_equal_approx(map.look._turf_direct_lift, lift) and turf.value == 1., "Undo restores turf sunlight")
		check(not map.look._turf_materials.is_empty(), "Portable grass ground materials exist")
		for ground: ShaderMaterial in map.look._turf_materials:
			check(is_equal_approx(ground.get_shader_parameter("portable_turf_direct_lift"), lift), "Turf receives the biome lift")
	var full: Vector3 = map.biome_controller._profile.grass_blade_rgb
	var contact: float = map.look._grass_root_contact_ev
	check(map.look._grass_blade_gain == full, "Uses the biome's grass response at 16:30")
	slider.drag_started.emit()
	slider.value = 0.
	slider.drag_ended.emit(true)
	check(map.look._grass_blade_gain == Vector3.ONE and map.look._grass_root_contact_ev == contact,
		"Blade control leaves ground contact alone")
	review._settings._undo_last()
	check(map.look._grass_blade_gain == full and slider.value == 1., "Undo restores the blade response")
	for material: ShaderMaterial in map.look._ground_blended_grass:
		check(material.get_shader_parameter("grass_blade_gain") == full, "Grass material uses the biome palette")
	review.set_hour(12.)
	check(map.look._grass_blade_gain == Vector3.ONE, "Noon clears the palette")


func check_portable_recipe(map: Node3D) -> void:
	var graphics = map.biome_controller
	var review = map.showcase
	var woodland: Resource = graphics._profile
	var initial_quality: int = graphics.quality
	var recipe_path := "user://biome_recipe_validation_%d.cfg" % OS.get_process_id()
	var highlights: HSlider = review._settings._widgets.get("lamp_highlights")
	var has_belt := is_instance_valid(graphics._belt)
	review.set_hour(16.5)
	review.set_weather(.6, 0.)
	graphics.set_quality(graphics.Quality.BALANCED)
	review.set_lighting_scale(&"source_grass_root_match", .4)
	review.set_lighting_scale(&"grass_blade_color", .55)
	review.set_lighting_scale(&"meadow_print", .65)
	review.set_lighting_scale(&"sky_blend", .6)
	review.set_lighting_scale(&"lantern", .65)
	review.set_lighting_scale(&"night_leaf_lamp_shoulder", .42)
	review.set_lighting_scale(&"portable_leaf_opening", .55)
	review.set_lighting_scale(&"portable_moon_balance", .75)
	review.set_lighting_scale(&"lantern_air", .65)
	review.set_lighting_scale(&"actor_sun_return", .45)
	review.set_lighting_scale(&"actor_pool_chroma", .65)
	review.set_lighting_scale(&"actor_lamp_spread", .65)
	review.set_lighting_scale(&"portable_shadow_grid", .65)
	review.set_lighting_scale(&"lamp_highlights", .45)
	if has_belt:
		check(highlights != null and highlights.editable, "Portable belt exposes glass control without a post")
	check(review.save_lighting_mix(recipe_path) == OK, "Portable mix saves to a test slot")
	graphics.set_profile(MEADOW)
	graphics.set_quality(graphics.Quality.ESSENTIAL)
	if has_belt:
		check(highlights != null and not highlights.editable, "No glass control on Essential meadow")
	review.set_lighting_scale(&"lamp_highlights", .1)
	review.set_lighting_scale(&"source_grass_root_match", .8)
	review.set_lighting_scale(&"grass_blade_color", .25)
	review.set_lighting_scale(&"meadow_print", .25)
	check(map.look._meadow_print == 0., "Unpainted biome clears the grass print")
	review.set_lighting_scale(&"sky_blend", .1)
	review.set_lighting_scale(&"lantern", .35)
	review.set_lighting_scale(&"night_leaf_lamp_shoulder", .15)
	review.set_lighting_scale(&"portable_leaf_opening", .25)
	review.set_lighting_scale(&"portable_moon_balance", .35)
	review.set_lighting_scale(&"lantern_air", .5)
	review.set_lighting_scale(&"actor_sun_return", .8)
	review.set_lighting_scale(&"actor_pool_chroma", .2)
	review.set_lighting_scale(&"actor_lamp_spread", .2)
	review.set_lighting_scale(&"portable_shadow_grid", .3)
	review.set_hour(19.5)
	var before: Dictionary = review._mix_snapshot(true)
	check(review.load_lighting_mix(recipe_path) == OK, "Portable mix loads from a test slot")
	check(is_equal_approx(review._lighting_scale(&"lamp_highlights"), .45), "Recipe restores glass independently of pool energy")
	if has_belt:
		check(highlights != null and highlights.editable and is_equal_approx(highlights.value, .45),
			"Restoring Woodland reactivates the belt slider at its saved strength")
	check(is_equal_approx(review._lighting_scale(&"actor_sun_return"), .45), "Sunlight survives a recipe round trip")
	check(is_equal_approx(review._lighting_scale(&"actor_pool_chroma"), .65), "Reflected hue recipe round trip")
	check(is_equal_approx(review._lighting_scale(&"actor_lamp_spread"), .65), "Lamp spread survives a recipe round trip")
	check(is_equal_approx(review._lighting_scale(&"portable_shadow_grid"), .65), "Recipe restores shadow grid strength")
	check(graphics._profile == woodland and graphics.quality == graphics.Quality.BALANCED,
		"Loading a portable mix restores its selectable biome and quality")
	check(is_equal_approx(review._lighting_scale(&"sky_blend"), .6), "Mix restores sky blend strength")
	check(is_equal_approx(review._lighting_scale(&"grass_blade_color"), .55), "Mix restores grass blade response")
	check(is_equal_approx(map.look._meadow_print, .65 * woodland.meadow_print_strength), "Mix restores biome print strength")
	check(is_equal_approx(review._lighting_scale(&"lantern"), .65), "Mix restores player light strength")
	check(is_equal_approx(review._lighting_scale(&"night_leaf_lamp_shoulder"), .42),
		"Leaf response survives a preset round trip independently of lamp energy")
	check(is_equal_approx(review._lighting_scale(&"portable_leaf_opening"), .55),
		"Leaf opening survives a preset round trip independently of leaf lighting")
	check(is_equal_approx(review._lighting_scale(&"portable_moon_balance"), .75)
		and is_equal_approx(review._lighting_scale(&"lantern_air"), .65), "Night and mist settings survive a round trip")
	check(is_equal_approx(review._lighting_scale(&"source_grass_root_match"), .4), "Mix restores its slider values")
	check(is_equal_approx(review.hour, 19.5) and is_equal_approx(graphics.weather_weight, .6),
		"Loading a look preserves the live clock and weather")
	review._remember_mix_edit(before)
	review._settings._undo_last()
	check(graphics._profile == MEADOW and graphics.quality == graphics.Quality.ESSENTIAL
		and is_equal_approx(review._lighting_scale(&"actor_sun_return"), .8)
		and is_equal_approx(review._lighting_scale(&"actor_lamp_spread"), .2)
		and is_equal_approx(review._lighting_scale(&"portable_shadow_grid"), .3)
		and is_equal_approx(review._lighting_scale(&"night_leaf_lamp_shoulder"), .15)
		and is_equal_approx(review._lighting_scale(&"portable_leaf_opening"), .25)
		and is_equal_approx(review._lighting_scale(&"portable_moon_balance"), .35)
		and is_equal_approx(review._lighting_scale(&"lantern_air"), .5)
		and is_equal_approx(review._lighting_scale(&"grass_blade_color"), .25)
		and is_equal_approx(review._lighting_scale(&"source_grass_root_match"), .8),
		"Undo restores the biome, quality and slider values preceding a load")
	var config := ConfigFile.new()
	check(config.load(recipe_path) == OK, "The portable recipe can be inspected")
	config.set_value("biome", "profile", "res://assets/graphics/biomes/forest_reference.tres")
	check(config.save(recipe_path) == OK and review.load_lighting_mix(recipe_path) == OK
		and graphics._profile == MEADOW and graphics.quality == graphics.Quality.ESSENTIAL,
		"An unavailable biome leaves the receiving map's selection and quality in place")
	if config.has_section("biome"):
		config.erase_section("biome")
	check(config.save(recipe_path) == OK and review.load_lighting_mix(recipe_path) == OK
		and graphics._profile == MEADOW and graphics.quality == graphics.Quality.ESSENTIAL,
		"Slider-only recipes keep their original behavior")
	config.set_value("recipe", "version", 278)
	config.erase_section_key("strengths", "actor_pool_chroma")
	config.erase_section_key("strengths", "actor_lamp_spread")
	check(config.save(recipe_path) == OK and review.load_lighting_mix(recipe_path) == OK
		and review._lighting_scale(&"actor_pool_chroma") == 0. and review._lighting_scale(&"actor_lamp_spread") == 0., "Earlier recipes retain their original lamp reflection")
	config.set_value("recipe", "version", 270)
	config.erase_section_key("strengths", "portable_shadow_grid")
	check(config.save(recipe_path) == OK and review.load_lighting_mix(recipe_path) == OK
		and review._lighting_scale(&"portable_shadow_grid") == 0., "Old recipes retain their original shadow alignment")
	config.set_value("recipe", "version", 269)
	config.erase_section_key("strengths", "actor_sun_return")
	check(config.save(recipe_path) == OK and review.load_lighting_mix(recipe_path) == OK
		and review._lighting_scale(&"actor_sun_return") == 0., "Earlier recipes keep the original shaded face")
	config.set_value("recipe", "version", 260)
	config.erase_section_key("strengths", "portable_moon_balance")
	config.erase_section_key("strengths", "grass_blade_color")
	config.erase_section_key("strengths", "turf_sun_balance")
	config.erase_section_key("strengths", "sky_blend")
	check(config.save(recipe_path) == OK and review.load_lighting_mix(recipe_path) == OK
		and review._lighting_scale(&"grass_blade_color") == 0. and review._lighting_scale(&"turf_sun_balance") == 0.,
		"Older recipes preserve blade color and turf balance")
	check(review._lighting_scale(&"sky_blend") == 0., "Old recipes keep the unfiltered ambient source")
	check(review._lighting_scale(&"portable_moon_balance") == 0. and review._lighting_scale(&"lantern_air") == 0.,
		"Old portable recipes keep the earlier moon and unlit mist")
	DirAccess.remove_absolute(recipe_path)
	graphics.set_profile(woodland)
	graphics.set_quality(initial_quality)
	review.reset_lighting_mix()
	review.set_weather(0., 0.)
	review.set_hour(12.)

func check_meadow_irradiance() -> void:
	var map = PORTABLE_SCENE.instantiate()
	if not ResourceLoader.exists(map.terrain_irradiance_path):
		map.free()
		return
	root.add_child(map)
	current_scene = map
	var graphics = map.biome_controller
	if graphics._penumbra != null:
		check(graphics._penumbra._variants.size() == 2 and graphics._penumbra._native.is_empty(),
			"Penumbra prepares both stone receiver variants before the first afternoon")
	map.showcase.set_hour(7.)
	await process_frame
	var slider := map.find_child("PortableTerrainIrradiance", true, false) as HSlider
	check(map.terrain_light.uses_portable_encoding() and map.terrain_light.is_active(),
		"The present Meadow bake applies in gameplay at dawn")
	if not map.terrain_light.portable_plant_sky.materials.is_empty():
		for batch: MultiMeshInstance3D in map.geometry.vegetation_batches:
			if batch.get_meta("kind", "") not in ["short_grass", "tall_grass"]:
				continue
			var instances := batch.multimesh
			for surface in instances.mesh.get_surface_count():
				var material := instances.mesh.surface_get_material(surface)
				var uses_bake: bool = map.terrain_light.portable_plant_sky.materials.has(material)
				check(uses_bake == instances.use_custom_data, "%s uses its own grass skylight material" % batch.name)
	check(slider != null and slider.editable and slider.value == 1.,
		"The valid bake exposes its default gameplay strength")
	check(slider != null and map.showcase._settings._body.is_ancestor_of(slider),
		"The terrain skylight slider appears on the imported map's default settings page")
	var wall_slider := map.find_child("PortableWallSkyTint", true, false) as HSlider
	check(wall_slider != null and wall_slider.editable and wall_slider.value == 1.,
		"Baked wall skylight exposes its default color control")
	var stone: ShaderMaterial
	for material: ShaderMaterial in map.terrain_light._receiver_materials():
		if material.get_shader_parameter("ground_grade") == 3 and material.shader.code.contains("GAF_WORLD_PORTABLE_IRRADIANCE"):
			stone = material
			break
	check(stone != null and stone.get_shader_parameter("portable_wall_sky_axis") is Vector2
		and stone.get_shader_parameter("portable_wall_sky_axis") != Vector2.ZERO,
		"Morning wall skylight receives the direction of the sun")
	if wall_slider != null and stone != null:
		wall_slider.value = 0.
		check(map.terrain_light.is_active() and stone.get_shader_parameter("portable_wall_sky_axis") == Vector2.ZERO,
			"Wall color can be disabled independently of the baked skylight")
		wall_slider.value = 1.
	map.showcase.set_lighting_scale(&"portable_terrain_irradiance", 0.)
	check(not map.terrain_light.is_active(), "Zero strength restores the native ambient path")
	map.showcase.set_lighting_scale(&"portable_terrain_irradiance", 1.)
	map.showcase.set_hour(12.)
	await process_frame
	check(not map.terrain_light.is_active(), "The authored curve protects Noon from terrain sky attenuation")
	map.showcase.set_hour(16.5)
	if graphics._penumbra != null:
		check(graphics._penumbra._variants.size() == 2 and not graphics._penumbra._native.is_empty(),
			"First afternoon reuses the prepared baked stone variant")
	graphics.set_quality(1)
	await process_frame
	check(map.terrain_light.is_active(), "Balanced retains the bake with the tuned biome")
	graphics.set_quality(0)
	await process_frame
	check(not map.terrain_light.is_active(), "Essential uses the native ambient path")
	graphics.set_quality(2)
	graphics.set_profile(MEADOW)
	await process_frame
	check(not map.terrain_light.is_active(), "A biome with no terrain curve uses the native ambient path")
	map.free()
	await process_frame

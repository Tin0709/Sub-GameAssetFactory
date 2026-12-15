extends SceneTree

var failures: Array[String] = []

func _initialize() -> void:
	run.call_deferred()

func check(value: bool, message: String) -> void:
	if not value:
		failures.append(message)

func run() -> void:
	verify_floor_selection()
	var world = load("res://scenes/WorldMap.tscn").instantiate()
	root.add_child(world)
	current_scene = world
	await process_frame
	if world.is_device_review():
		await verify_device_review(world)
		print("DEVICE_PATH_LAMPPOST failures=", failures)
		quit(int(not failures.is_empty()))
		return
	var review = world.showcase
	var lamp = review.get("path_lamppost")
	var mobile := RenderingServer.get_current_rendering_method() == "mobile" and RenderingServer.get_rendering_device() != null
	check(lamp != null, "F5 owns an authored ForestA1 path lamp")
	if lamp != null:
		await physics_frame
		check((lamp.fixture != null) == mobile, "Only the private Mobile route loads the source mesh")
		if lamp.fixture != null:
			check(lamp.fixture.visible and lamp.light.light_energy == 0., "The unlit post is present at Noon")
			verify_statue(review)
			await verify_lamp(world, review, lamp)
	world.free()
	await process_frame
	if mobile:
		await verify_portable()
		await verify_portable_body()
	print("PATH_LAMPPOST failures=", failures)
	quit(int(not failures.is_empty()))

func verify_floor_selection() -> void:
	var world = load("res://scripts/world_map.gd").new()
	world.runtime = {"offset": [-8., -5., 3.]}
	var column := Vector2i(2, 4)
	var point := Vector2(-5.5, 7.5)
	world.columns[column] = 5.
	world.solid_intervals[column] = [Vector2(4.5, 5.), Vector2(0., .5), Vector2(.5, 1.)]
	check(world.fixture_floor(point, INF) == 0., "Unspecified floor keeps the upper slab")
	check(world.fixture_floor(point, -3.) == -4., "Probe selects the walk below the slab")
	check(world.fixture_floor(point, -4.) == -4., "A probe may touch the floor")
	check(is_nan(world.fixture_floor(point, -.25)) and is_nan(world.fixture_floor(point, -6.)),
		"A probe inside stone or below the map cannot place a light")
	check(is_nan(world.fixture_floor(point + Vector2.RIGHT, -3.)), "Empty column has no floor")
	var base := Vector3(-6., -4., 7.)
	check(world.fixture_space_clear(AABB(base, Vector3(1., 3.5, 1.))), "Clearance reaches the underside")
	check(not world.fixture_space_clear(AABB(base, Vector3(1., 4., 1.))), "Tall shaft hits the ceiling")
	world.solid_intervals[column + Vector2i.RIGHT] = [Vector2(1., 2.)]
	check(not world.fixture_space_clear(AABB(base, Vector3(1.1, 1., 1.))), "Check overhang into adjacent column")
	world.free()

func verify_device_review(world: Node3D) -> void:
	for i in 2:
		var graphics = world.biome_controller
		check(world.map_ready and graphics != null, "Device review opens the portable biome")
		if graphics != null:
			world.showcase.set_hour(22.)
			await process_frame
			check(not graphics._path_lamppost._attempted and graphics._path_lamppost.fixture == null,
				"Device review never requests the external lamppost or its collider")
			check(not graphics._path_fixture._attempted and graphics._path_fixture.fixture == null,
				"Device review never requests the external firepit")
			check(graphics._fixture_air().is_empty(), "Device mist has no external fixture light")
			check(not world.showcase.air_light.source_ready, "Device review skips the external air light proof")
			var distant = world.showcase.distant_terrain
			check(not distant._attempted and distant.vista == null and distant.visual == null,
				"Device review never requests the external terrain mesh or texture atlas")
		world.free()
		await process_frame
		if i == 0:
			world = load("res://scenes/maps/m2_v1/MeadowBiomeReview.tscn").instantiate()
			root.add_child(world)
			current_scene = world
			await process_frame

func verify_atlas_guard(body: MeshInstance3D, material: ShaderMaterial) -> void:
	check(material.get_shader_parameter("guard_atlas") == true, "Static lamp uses bounded atlas sampling")
	var arrays := body.mesh.surface_get_arrays(0)
	if arrays[Mesh.ARRAY_COLOR] == null:
		check(false, "Missing fixture texel bounds")
		return
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	check(colors.size() == uv.size() and colors.size() % 3 == 0, "Fixture has per-triangle bounds")
	for i in range(0, colors.size(), 3):
		var rect := colors[i]
		if rect != colors[i + 1] or rect != colors[i + 2] or rect.r > rect.b or rect.g > rect.a:
			check(false, "All corners must share one ordered texel rectangle")
			return
		# The interiors of the two verified 64px lamp atlases must retain their texels.
		var center := ((uv[i] + uv[i + 1] + uv[i + 2]) / 3.).clamp(Vector2.ZERO, Vector2.ONE)
		var bounded := center.clamp(Vector2(rect.r, rect.g), Vector2(rect.b, rect.a))
		if (center * 64.).floor().min(Vector2(63., 63.)) != (bounded * 64.).floor():
			check(false, "Atlas guard changed the texel at triangle centre %d" % i)
			return

func verify_statue(review) -> void:
	var statue = review.forest_replay
	var control := review._lighting_sliders.get(&"fixed_fixture_body") as HSlider
	check(control != null and control.step == 1. and control.value == 1., "Forest exposes fixed fixtures")
	check(is_instance_valid(statue.fixture), "The fixture is ready before its first evening")
	if control == null or not is_instance_valid(statue.fixture):
		return
	verify_atlas_guard(statue._body, statue._material)
	var location: Vector3 = statue.fixture.global_position
	for minute in [1095., 1095.01, 1170., 1320., 0., 299.99, 300., 420., 720.]:
		review.set_hour(minute / 60.)
		check(statue.fixture.visible and statue.fixture.global_position == location, "Stable stone body at %s" % minute)
		if minute >= 300. and minute <= 1095.:
			check(statue._material.get_shader_parameter("radiant_strength") == 0.
				and statue._submitted_bounce == Vector4.ZERO and statue._submitted_surface_gain == 0.,
				"Unlit stone has no emission or indirect light at %s" % minute)
		elif minute == 1320.:
			check(statue._submitted_emission > 0. and statue._submitted_bounce.w > 0., "Night glow still lights the steps")
	control.drag_started.emit()
	control.value = 0.
	control.drag_ended.emit(true)
	check(not statue.fixture.visible, "Old visibility can be compared at noon")
	check(statue._body.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "Legacy statue shadow stays off")
	review._settings._undo_last()
	check(statue._body.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON, "Undo restores the stone's shadow")
	check(statue.fixture.visible and control.value == 1., "Undo restores the unlit statue while paused")
	review.set_lighting_scale(&"forest_replay_emission", 0.)
	check(not statue.fixture.visible, "Explicitly disabling the prop takes precedence")
	review.set_lighting_scale(&"forest_replay_emission", 1.)

func verify_lamp(world: Node3D, review, lamp) -> void:
	verify_atlas_guard(lamp.fixture.find_children("*", "MeshInstance3D", true, false)[0], lamp.material)
	review.set_hour(19.15)
	var middle: float = lamp.light.light_energy
	review.set_hour(19.5)
	await process_frame
	await process_frame
	check(middle > 0. and middle < lamp.light.light_energy, "Dusk ramps the light without hiding the mesh")
	check(lamp.fixture.visible and review._point_scope_supported(), "Fixed light preserves player lantern handling")
	check(review.point_kernel_state.w > 0., "Existing player lantern stays active at dusk")
	check(is_equal_approx(lamp.light.omni_range, 3.5), "Local path fixture has the bounded 3.5 m range")
	check(lamp.air_parameters(.5).size() == 12, "Shared mist receives the fixed light")
	check(review._lighting_sliders.has(&"forest_path_lamppost"), "The older fixture is available in the lighting menu")
	var highlights := review._lighting_sliders.get(&"lamp_highlights") as HSlider
	check(highlights != null and highlights.value == 1. and highlights.editable, "Soft lamp cores default on")
	if highlights != null:
		var stone: ShaderMaterial = review.forest_replay._material
		var old_energy: float = lamp.light.light_energy
		var old_air: PackedFloat32Array = lamp.air_parameters(.5)
		var old_bounce: Vector4 = review.forest_replay._submitted_bounce
		var glass: StandardMaterial3D = world.player.lantern._emission_materials[0]
		var soft := Vector3(glass.emission_energy_multiplier, stone.get_shader_parameter("radiant_strength"),
			lamp.material.get_shader_parameter("lamp_emission"))
		highlights.value = 0.
		check(glass.emission_energy_multiplier > soft.x and stone.get_shader_parameter("radiant_strength") > soft.y
			and lamp.material.get_shader_parameter("lamp_emission") > soft.z, "All three emissive materials respond while paused")
		check(lamp.light.light_energy == old_energy and lamp.air_parameters(.5) == old_air
			and review.forest_replay._submitted_bounce == old_bounce, "Light on surfaces and in air stays independent")
		highlights.value = 1.
		check(is_equal_approx(glass.emission_energy_multiplier, soft.x), "Restoring the slider is non-cumulative")
	review.set_lighting_scale(&"forest_path_light", 0.)
	check(lamp.fixture.visible and lamp.light.light_energy == 0., "The strength slider changes light while leaving the post in place")
	review.set_lighting_scale(&"forest_path_light", .7)
	world.set_review_view("overview")
	await process_frame
	check(lamp.fixture.visible, "Overview keeps the placed post")
	world.set_review_view("gameplay")
	var support: StaticBody3D = lamp.support
	var player: CharacterBody3D = world.player
	var start := Transform3D(player.global_basis, support.global_position + Vector3(.65, -1.4, 0.))
	var hit := KinematicCollision3D.new()
	var offset := Vector3(-1.3, 0., 0.)
	check(player.test_move(start, offset, hit) and hit.get_collider() == support, "The visible shaft stops a direct sweep")
	start.origin.z += 1.
	check(not player.test_move(start, offset), "A route one metre from the post stays clear")
	review.set_lighting_scale(&"forest_path_lamppost", 0.)
	await physics_frame
	check(not lamp.fixture.visible and support.collision_layer == 0 and review.forest_path_light.fixture.visible,
		"Selecting the older fixture removes the post and its collision")
	player.set_physics_process(false)
	player.global_position = support.global_position - Vector3.UP * 1.4
	review.set_lighting_scale(&"forest_path_lamppost", 1.)
	await physics_frame
	check(support.collision_layer == 0, "Selecting the post while standing in its footprint does not trap the player")
	player.global_position += Vector3(1.,0.,0.)
	await process_frame
	await physics_frame
	check(support.collision_layer == 1, "The post becomes solid after the player clears its footprint")
	world.set_reference_look(false)
	await process_frame
	check(not lamp.fixture.visible and support.collision_layer == 0, "Baseline has no added post or blocker")
	check(not review.forest_replay.fixture.visible and not review.forest_path_light.fixture.visible,
		"Comparison mode hides the additional bodies")

func verify_portable_body() -> void:
	var world = load("res://scenes/maps/m2_v1/MeadowBiomeReview.tscn").instantiate()
	root.add_child(world)
	current_scene = world
	await process_frame
	var review = world.showcase
	var graphics = world.biome_controller
	var body = graphics._path_fixture
	var slider := review._settings._widgets.get("fixed_fixture_body") as HSlider
	check(is_instance_valid(body.fixture) and slider != null and slider.editable, "Imported layout has a fixed stone fixture")
	if is_instance_valid(body.fixture) and slider != null:
		var profile = graphics._profile
		for hour in [12., 19.5, 19.501, 22., 0., 7., 12.]:
			review.set_hour(hour)
			check(body.fixture.visible and body.material.get_shader_parameter("phase_coverage") == 1.,
				"Clock never dissolves opaque stone at %s" % hour)
			if hour == 12.:
				check(not body.light.visible and body.light.light_energy == 0. and graphics._fixture_air().is_empty(),
					"No residual light on the ground or in mist")
			if hour == 22.:
				check(body.light.visible and body.light.light_energy > 0., "Dusk turns lamp back on")
		slider.value = 0.
		check(not body.fixture.visible, "Portable slider allows the original reveal")
		check(body._body.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "Dissolving mesh casts no solid shadow")
		slider.value = 1.
		check(body._body.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON, "Permanent fixture casts a shadow")
		graphics.set_profile(load("res://assets/graphics/biomes/meadow.tres"))
		check(not body.fixture.visible and not slider.editable, "Map can switch to a preset with no lamp")
		graphics.set_profile(profile)
		check(body.fixture.visible and slider.editable, "Restoring the preset restores its fixture")
		world.set_reference_look(false)
		check(not body.fixture.visible, "Portable baseline hides the fixture")
	world.free()
	await process_frame

func verify_portable() -> void:
	var atlas := root.positional_shadow_atlas_size
	var world = load("res://scenes/maps/m2_v1/MeadowBiomeReview.tscn").instantiate()
	world.biome_path_lamp_xz = Vector2(4.5, -4.5)
	world.biome_path_lamp_yaw_degrees = 25.
	world.biome_path_lamp_probe_y = 3.
	root.add_child(world)
	current_scene = world
	await process_frame
	var graphics = world.biome_controller
	var lamp = graphics._path_lamppost
	check(world.map_ready and lamp.fixture != null, "Imported map can place the same private fixture")
	if lamp.fixture != null:
		check(lamp.fixture.visible and lamp.light.light_energy == 0., "Imported biome keeps the post unlit at Noon")
		world.showcase.set_hour(22.)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var effect = graphics._mist.effect
		check(effect._path_grid.size() == effect.LANTERN_GRID_BYTES
			and effect._path_origin.is_equal_approx(lamp.light.global_position), "Mist grid follows the selected lamp")
		check(lamp.light.light_energy > 0. and graphics._fixture_air().size() == 12,
			"Imported biome supplies its own night phase and common fog lights")
		var shade := world.showcase._settings._widgets.get("path_fixture_shadow") as HSlider
		var pool: OmniLight3D = graphics._player_pool
		check(shade != null and shade.editable and shade.value == 1., "Probed post has an independent shadow control")
		check(lamp.light.shadow_enabled and pool.shadow_enabled and root.positional_shadow_atlas_size == mini(atlas, 1024)
			and lamp.light.shadow_caster_mask == pool.shadow_caster_mask, "Only terrain casts into the shared atlas")
		if shade != null:
			var lit: PackedFloat32Array = graphics._fixture_air()
			shade.drag_started.emit()
			shade.value = 0.
			shade.drag_ended.emit(true)
			check(not lamp.light.shadow_enabled and pool.shadow_enabled and lit == graphics._fixture_air(),
				"Disabling fixture shadows preserves player shadows and volume lighting")
			world.showcase._settings._undo_last()
			check(lamp.light.shadow_enabled and shade.value == 1., "Undo restores shadow while paused")
			shade.value = .5
			check(is_equal_approx(lamp.light.shadow_opacity, graphics._profile.path_fixture_shadow * .5), "Half strength")
			shade.value = 1.
			graphics.set_quality(graphics.Quality.BALANCED)
			check(not shade.editable and not lamp.light.shadow_enabled and root.positional_shadow_atlas_size == atlas,
				"Balanced releases both shadows")
			graphics.set_quality(graphics.Quality.FULL)
			world.showcase.set_lighting_scale(&"lantern", 0.)
			check(lamp.light.shadow_enabled and not pool.shadow_enabled, "Post can use atlas independently")
			var other := OmniLight3D.new()
			other.shadow_enabled = true
			world.add_child(other)
			await RenderingServer.frame_post_draw
			check(not lamp.light.shadow_enabled and root.positional_shadow_atlas_size == atlas,
				"Unrelated light gets priority even without the player pool")
			world.showcase.set_lighting_scale(&"lantern", 1.)
			check(not pool.shadow_enabled and not lamp.light.shadow_enabled, "Both yield to the other light")
			other.free()
			await RenderingServer.frame_post_draw
			check(pool.shadow_enabled and lamp.light.shadow_enabled, "Both resume after the other light leaves")
		var control := world.showcase._settings._widgets.get("lamp_highlights") as HSlider
		check(control != null and control.editable, "Imported map exposes the same lamp control")
		if control != null:
			var compressed: float = lamp.material.get_shader_parameter("lamp_emission")
			var air: PackedFloat32Array = graphics._fixture_air()
			control.value = 0.
			check(lamp.material.get_shader_parameter("lamp_emission") > compressed and graphics._fixture_air() == air,
				"Imported fixture changes its glass independently of the mist")
			control.value = 1.
		world.set_reference_look(false)
		check(not lamp.fixture.visible and lamp.support.collision_layer == 0, "Imported map also suspends the comparison collider")
	world.free()
	await process_frame
	check(root.positional_shadow_atlas_size == atlas, "Map exit restores atlas")

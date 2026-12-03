extends SceneTree

const MAP := "res://scenes/maps/the_creek/TheCreek.tscn"
const Layout = preload("res://scenes/maps/the_creek/creek_layout.gd")
const Terrain = preload("res://scenes/maps/the_creek/creek_terrain.gd")

var failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_verify")


func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)


func _verify() -> void:
	check(ProjectSettings.get_setting("application/run/main_scene") == "res://scenes/WorldMap.tscn",
		"The Creek must leave the existing F5 entry point in place")
	if not ResourceLoader.exists(MAP, "PackedScene"):
		check(false, "The Creek must have an independent launchable scene")
		_finish()
		return
	var scene := load(MAP) as PackedScene
	if scene == null:
		check(false, "The Creek scene could not be loaded")
		_finish()
		return
	var world := scene.instantiate()
	world.quiet_review = true
	root.add_child(world)
	await physics_frame
	await physics_frame
	check(world.get("map_ready") == true, "The Creek must finish constructing its independent map")
	check(world.get_node_or_null("Actors/Player") is CharacterBody3D, "The current player must spawn")
	for name: String in ["Town", "Neighborhood", "Farms", "ChurchHill", "CreekValley", "Cliffs"]:
		check(world.has_node("Districts/" + name), "Missing district " + name)
	check(world.has_node("Terrain"), "Map needs its own block terrain")
	_check_water(world.get_node_or_null("LandscapeDetails/Water"))
	_check_fences(world)
	_check_hinterland(world)
	_check_oak_grid(world)
	check(world.get_node("Camera3D").current, "Gameplay camera should be active")
	for hour: float in [6.0,12.0,18.5,22.0]:
		world.set_hour(hour)
		check(is_equal_approx(world.get("hour"), hour), "Could not set review hour " + str(hour))
	world.set_overview(true)
	check(world.get_node("OverviewCamera").current, "Overview should be available")
	check(not world.get_node("Districts/Cliffs/ScenicPerimeter").visible,
		"The site plan view should show the playable rectangle")
	world.set_overview(false)
	check(world.get_node("Districts/Cliffs/ScenicPerimeter").visible,
		"The gameplay camera needs the scenic terrain")
	check(world.get_node("Camera3D").current, "Switching back must restore gameplay camera")
	_check_review_zoom(world)
	await _check_lighting(world)
	var player := world.get_node_or_null("Actors/Player") as CharacterBody3D
	if player:
		for ix in 24:
			await physics_frame
		check(player.is_on_floor(), "The player must spawn above reachable terrain")
	world.queue_free()
	await process_frame
	_finish()


func _check_review_zoom(world: Node3D) -> void:
	var gameplay := world.get_node("Camera3D") as Camera3D
	var overview := world.get_node("OverviewCamera") as Camera3D
	var gameplay_size := gameplay.size
	var overview_size := overview.size
	var overview_home := overview.position
	var anchor := root.get_visible_rect().size * Vector2(.72,.29)
	var wheel := InputEventMouseButton.new()
	wheel.position = anchor
	wheel.pressed = true
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	root.push_input(wheel,true)
	check(gameplay.size < gameplay_size and overview.size == overview_size,
		"The wheel zooms the active gameplay camera")
	var close_size := gameplay.size
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	root.push_input(wheel,true)
	check(gameplay.size > close_size, "Wheel down zooms out")
	world.set_overview(true)
	var point := overview.project_ray_origin(anchor)
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	root.push_input(wheel,true)
	check(overview.size < overview_size and overview.project_ray_origin(anchor).distance_to(point) < .01,
		"Overview zoom keeps the location under the cursor fixed")
	for i in 32:
		root.push_input(wheel,true)
	check(overview.size >= 12.0, "Overview zoom is bounded")
	var key := InputEventKey.new()
	key.physical_keycode = KEY_0
	key.pressed = true
	root.push_input(key,true)
	check(is_equal_approx(overview.size,overview_size) and overview.position.is_equal_approx(overview_home),
		"Zero restores the fitted overview")
	world.set_overview(false)
	key.physical_keycode = KEY_KP_ADD
	root.push_input(key,true)
	check(gameplay.size < gameplay_size, "Keypad Plus also zooms gameplay")
	key.physical_keycode = KEY_0
	root.push_input(key,true)
	check(is_equal_approx(gameplay.size,gameplay_size), "Zero restores gameplay framing")


func _check_lighting(world: Node3D) -> void:
	var env: Environment = world.get_node("WorldEnvironment").environment
	var glass := world.dressing.get("_lamp_glass") as StandardMaterial3D
	world.set_hour(12.0)
	check(is_equal_approx(env.fog_density,0.21), "The portable curve preserves the noon air anchor")
	if glass != null:
		check(is_zero_approx(glass.emission_energy_multiplier), "Lamp glass follows the light schedule during daylight")
	world.set_hour(22.0)
	if glass != null:
		check(glass.emission_energy_multiplier > .75, "Lamp glass must emit after dusk")
	if RenderingServer.get_current_rendering_method() != "mobile" or RenderingServer.get_rendering_device() == null:
		return
	for frame: int in 60:
		await RenderingServer.frame_post_draw
	var night: Dictionary = world.graphics.finish_status()
	check(bool(night.get("active",false)) and bool(night.get("scene_edges_active",false)),
		"The shared exposure and edge finish must both render at night")
	check(str(night.get("error","missing compositor state")).is_empty(), "The render finish must report no error")
	check(not env.glow_enabled, "Native glow must yield after the night compositor renders")
	world.set_overview(true)
	var overview: Dictionary = world.graphics.finish_status()
	check(not bool(overview.get("active",true)) and env.glow_enabled,
		"The gameplay finish must not run on the overview camera")
	world.set_overview(false)
	world.set_hour(12.0)
	var noon: Dictionary = world.graphics.finish_status()
	check(not bool(noon.get("active",true)) and not bool(noon.get("scene_edges_active",true)),
		"The night finish must be disabled at noon")


func _check_water(water: Node) -> void:
	if water == null:
		check(false, "The river and pond should have their own chunked surface")
		return
	var directions := {}
	var has_shoal := false
	var has_deep_bed := false
	var has_pond := false
	var has_cascade := false
	var has_cascade_turn := false
	var has_rapids := false
	var sloping_vertices := 0
	var falling_vertices := 0
	for child: MeshInstance3D in water.get_children():
		var arrays: Array = child.mesh.surface_get_arrays(0)
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var fields: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		for i in fields.size():
			var field := fields[i]
			if normals[i].y < 0.5:
				has_cascade = has_cascade or field.a > 0.94
				has_cascade_turn = has_cascade_turn or (field.a > 0.94 and absf(normals[i].x) > 0.9)
				falling_vertices += int(field.a > 0.94)
			elif field.a > 0.1:
				directions[Vector2i(roundi(field.g * 8.0), roundi(field.b * 8.0))] = true
				has_shoal = has_shoal or (field.r > 0.0 and field.r < 0.15)
				has_deep_bed = has_deep_bed or field.r > 0.55
				has_rapids = has_rapids or field.a > 0.6
				sloping_vertices += int(normals[i].y < 0.9997 and normals[i].y > 0.98)
			else:
				has_pond = has_pond or (absf(field.g - 0.5) < 0.01 and absf(field.b - 0.5) < 0.01)
	check(directions.size() > 3, "The creek current should follow more than one bearing")
	check(has_shoal and has_deep_bed, "Water depth data should distinguish the shallow bank and deep runs")
	check(has_pond, "The pond should have no advected current")
	check(has_rapids and has_cascade, "Rapids and descending water need their own motion")
	check(has_cascade_turn, "Waterfall ledges should stagger across the channel")
	check(sloping_vertices >= 45, "The current should follow long shallow grades between pools")
	check(falling_vertices <= 82, "Most of the channel must flow without vertical waterfall sheets")


func _check_fences(world: Node3D) -> void:
	var fences := world.find_children("FenceCollision*","StaticBody3D",true,false)
	var graphics := world.find_children("FieldFence*","MultiMeshInstance3D",true,false)
	var dry_panels := 0
	var wet_panels := 0
	var visible_panels := 0
	for batch: MultiMeshInstance3D in graphics:
		var source := batch.multimesh.mesh
		visible_panels += batch.multimesh.instance_count
		if world.sources.fence_verified:
			check(source.get_aabb().size.is_equal_approx(Vector3(1.0,1.0,.25)),
				"The preview must use the original PlainsA1 fence module")
			var wood := source.surface_get_material(0) as StandardMaterial3D
			check(wood != null and wood.albedo_texture != null,
				"The local MD2 fence must include its source atlas")
	for body: StaticBody3D in fences:
		for collider: CollisionShape3D in body.get_children():
			var box := collider.shape as BoxShape3D
			var wet := false
			for fraction: float in [-0.43,-0.25,0.0,0.25,0.43]:
				var point := collider.to_global(Vector3(box.size.x * fraction,0.0,0.0))
				wet = wet or is_finite(world.terrain.water_height_at(point.x,point.z))
			if wet:
				wet_panels += 1
			else:
				dry_panels += 1
	check(dry_panels > 40, "Dry fence lines should retain panels and collision")
	check(wet_panels == 0, "Fence panels must not hang into the creek")
	check(visible_panels == dry_panels + wet_panels, "Each fence panel has matching collision")


func _check_hinterland(world: Node3D) -> void:
	var perimeter := world.get_node_or_null("Districts/Cliffs/ScenicPerimeter") as Node3D
	if perimeter == null:
		check(false, "The map needs scenery beyond all playable edges")
		return
	check(perimeter.find_children("*","CollisionShape3D",true,false).is_empty(),
		"Scenic land and background trees should add no collision")
	check(perimeter.find_children("HinterlandCenterline*","MeshInstance3D",false,false).size() == 2,
		"The decorative road markings must disappear with the scenic terrain in the overview")
	var east_west_chunks := ceili((Terrain.X_MAX-Terrain.X_MIN)/24.0)
	var join_tests := {
		"NorthHinterland": [east_west_chunks, Vector3.BACK, float(Terrain.Z_MIN)],
		"SouthHinterland": [east_west_chunks, Vector3.FORWARD, -float(Terrain.Z_MAX)],
		"WestHinterland": [11, Vector3.RIGHT, float(Terrain.X_MIN)],
		"EastHinterland": [11, Vector3.LEFT, -float(Terrain.X_MAX)],
	}
	for label: String in join_tests:
		var node := perimeter.get_node(label)
		var rule: Array = join_tests[label]
		check(node.get_child_count() == rule[0], "%s must cull in separate chunks" % label)
		for chunk: MeshInstance3D in node.get_children():
			var bounds := chunk.get_aabb()
			var direction: Vector3 = rule[1]
			var projected := (chunk.position + bounds.get_support(direction)).dot(direction)
			check(is_equal_approx(projected,rule[2]), "%s needs a continuous join to the playable grid" % label)
	var main_water: MeshInstance3D = world.get_node("LandscapeDetails/Water").get_child(0)
	for side: String in ["WestHinterland","SouthHinterland"]:
		var streams := 0
		for chunk: MeshInstance3D in perimeter.get_node(side).get_children():
			for surface: int in chunk.mesh.get_surface_count():
				if chunk.mesh.surface_get_name(surface) == "creek":
					streams += 1
					check(chunk.mesh.surface_get_material(surface) == main_water.material_override,
						"The scenic creek reuses the same verified water material")
		check(streams > 0, "The creek must continue past the %s border" % side)
	var limits := world.get_node("PlayableBoundary")
	check(limits.get_child_count() == 4, "The playable terrain needs four safe edges")
	if world.sources.oak_variants > 0:
		check(world.dressing.scenic_tree_count > 20, "Use the same MD2 oaks for the surrounding scenery")


func _check_oak_grid(world: Node3D) -> void:
	if world.sources.oak_variants == 0:
		return
	var trunks: Array[Node] = world.dressing.find_children("OakTrunks*","StaticBody3D",false,false)
	var visuals: Array[Node] = world.dressing.find_children("MD2OakBatch*","MultiMeshInstance3D",false,false)
	var locations := {}
	var off_grid := 0
	for body: StaticBody3D in trunks:
		for collider: CollisionShape3D in body.get_children():
			var trunk: CylinderShape3D = collider.shape
			var foot := collider.global_position - Vector3.UP * trunk.height * 0.5
			if not is_equal_approx(foot.x-0.5,roundf(foot.x-0.5)) or not is_equal_approx(foot.z,roundf(foot.z)):
				off_grid += 1
			var spot := Vector2(foot.x,foot.z)
			check(not locations.has(spot), "Only one oak may use a terrain block")
			locations[spot] = foot.y
			for offset: Vector2 in [Vector2(-0.46,-0.46),Vector2(0.46,-0.46),Vector2(-0.46,0.46),Vector2(0.46,0.46)]:
				check(absf(world.terrain.height_at(spot.x+offset.x,spot.y+offset.y)-foot.y) < 0.001,
					"Each tree trunk must be supported by its entire terrain block")
	check(locations.size() == world.dressing.tree_count, "Verify a trunk collision for every oak")
	check(off_grid == 0, "The oak trunks must be at full block centers")
	for reference: Vector2 in Layout.ORCHARD_TREES:
		var intended := Layout.from_reference(reference)
		var planted := false
		for spot: Vector2 in locations:
			planted = planted or spot.distance_squared_to(intended) < 1.15 * 1.15
		check(planted, "Every place in the two orchard rows should have a rooted tree")
	if DisplayServer.get_name() == "headless":
		return
	var base_by_mesh := {}
	var rendered := {}
	var rotated := 0
	for visual: MultiMeshInstance3D in visuals:
		var batch := visual.multimesh
		var mesh_id := batch.mesh.get_instance_id()
		if not base_by_mesh.has(mesh_id):
			base_by_mesh[mesh_id] = _oak_mesh_foot(batch.mesh)
		for index in batch.instance_count:
			var transform := visual.global_transform * batch.get_instance_transform(index)
			var foot: Vector3 = transform * base_by_mesh[mesh_id]
			var spot := Vector2(roundf(foot.x-0.5)+0.5,roundf(foot.z))
			if foot.distance_to(Vector3(spot.x,locations.get(spot,INF),spot.y)) < 0.003:
				rendered[spot] = true
			var axis := transform.basis.x
			if not is_equal_approx(absf(axis.x)+absf(axis.z),1.0) or not is_zero_approx(axis.y):
				rotated += 1
			check(transform.basis.y.is_equal_approx(Vector3.UP) and is_equal_approx(transform.basis.determinant(),1.0),
				"Oak assets keep their upright pose and original scale")
	check(rendered.size() == world.dressing.tree_count, "The visible oak bases match the block-centered trunk colliders")
	check(rotated == 0, "The oak meshes must use cardinal orientations")


func _oak_mesh_foot(mesh: Mesh) -> Vector3:
	var positions := PackedVector3Array()
	for index in mesh.get_surface_count():
		positions.append_array(mesh.surface_get_arrays(index)[Mesh.ARRAY_VERTEX])
	var bottom := mesh.get_aabb().position.y
	var low := Vector2(INF,INF)
	var high := Vector2(-INF,-INF)
	for point: Vector3 in positions:
		if point.y <= bottom + 0.003:
			low = low.min(Vector2(point.x,point.z))
			high = high.max(Vector2(point.x,point.z))
	var center := (low+high)*0.5
	return Vector3(center.x,bottom,center.y)


func _finish() -> void:
	for failure in failures:
		push_error(failure)
	print("The Creek scene assertions, failures=", failures.size())
	quit(int(not failures.is_empty()))

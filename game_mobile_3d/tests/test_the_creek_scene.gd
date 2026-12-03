extends SceneTree

const MAP := "res://scenes/maps/the_creek/TheCreek.tscn"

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
	_check_hinterland(world.get_node_or_null("Districts/Cliffs/NorthHinterland"))
	check(world.get_node("Camera3D").current, "Gameplay camera should be active")
	for hour: float in [6.0,12.0,18.5,22.0]:
		world.set_hour(hour)
		check(is_equal_approx(world.get("hour"), hour), "Could not set review hour " + str(hour))
	world.set_overview(true)
	check(world.get_node("OverviewCamera").current, "Overview should be available")
	world.set_overview(false)
	check(world.get_node("Camera3D").current, "Switching back must restore gameplay camera")
	var player := world.get_node_or_null("Actors/Player") as CharacterBody3D
	if player:
		for ix in 24:
			await physics_frame
		check(player.is_on_floor(), "The player must spawn above reachable terrain")
	world.queue_free()
	await process_frame
	_finish()


func _check_water(water: Node) -> void:
	if water == null:
		check(false, "The river and pond should have their own chunked surface")
		return
	var directions := {}
	var has_bank := false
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
				has_bank = has_bank or field.r > 0.49
				has_rapids = has_rapids or field.a > 0.6
				sloping_vertices += int(normals[i].y < 0.9997 and normals[i].y > 0.98)
			else:
				has_pond = has_pond or (absf(field.g - 0.5) < 0.01 and absf(field.b - 0.5) < 0.01)
	check(directions.size() > 3, "The creek current should follow more than one bearing")
	check(has_bank, "Water should encode a separate shallow bank")
	check(has_pond, "The pond should have no advected current")
	check(has_rapids and has_cascade, "Rapids and descending water need their own motion")
	check(has_cascade_turn, "Waterfall ledges should stagger across the channel")
	check(sloping_vertices >= 45, "The current should follow long shallow grades between pools")
	check(falling_vertices <= 82, "Most of the channel must flow without vertical waterfall sheets")


func _check_fences(world: Node3D) -> void:
	var fences := world.find_children("FenceCollision*","StaticBody3D",true,false)
	var dry_panels := 0
	var wet_panels := 0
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


func _check_hinterland(hinterland: Node3D) -> void:
	if hinterland == null:
		check(false, "The northern ridge needs terrain beyond the visible playable edge")
		return
	check(hinterland.get_child_count() == 9, "Hinterland should cull in separate chunks")
	check(hinterland.find_children("*","CollisionShape3D",true,false).is_empty(), "Scenic land adds no playable collision")
	for chunk: MeshInstance3D in hinterland.get_children():
		var bounds := chunk.position.z + chunk.get_aabb().end.z
		check(is_equal_approx(bounds,-66.0), "Scenery must meet the north map edge")


func _finish() -> void:
	for failure in failures:
		push_error(failure)
	print("The Creek scene assertions, failures=", failures.size())
	quit(int(not failures.is_empty()))

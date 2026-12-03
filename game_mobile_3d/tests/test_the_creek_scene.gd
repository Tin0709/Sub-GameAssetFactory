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


func _finish() -> void:
	for failure in failures:
		push_error(failure)
	print("The Creek scene assertions, failures=", failures.size())
	quit(int(not failures.is_empty()))

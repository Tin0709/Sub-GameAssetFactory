extends "res://tests/test_mechanic_lab_zombie_detour.gd"

var comparisons := 0

func run() -> void:
	var lab := LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	lab._set_combat_audio(false)
	var group := spawn_detour_group(lab, 2, true)
	if group == null:
		quit(1)
		return
	var a := group.get_child(0) as ZOMBIE
	var b := group.get_child(1) as ZOMBIE
	if group.get_child_count() != 2 or not is_instance_valid(a.lab_sight_probe) \
			or a.lab_sight_probe != b.lab_sight_probe or a.lab_sight_probe.enabled:
		failures.append("Expected one manual probe outside the actor list")
	var wall := add_wall(lab, Vector3.UP, Vector3(3, 2, 0.15), 0.0)
	await physics_frame
	var from := Vector3(0, 1, -2)
	var to := Vector3(0, 1, 2)
	var pose := wall.global_transform
	var away := pose.translated(Vector3.RIGHT * 5)
	for moved in [false, true, false]:
		PhysicsServer3D.body_set_state(wall.get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, away if moved else pose)
		if a._sight_ray_clear(from, to) != moved or b._sight_ray_clear(to, from) != moved:
			failures.append("Stale wall contact after changing the physics transform")
		compare(a, Vector3.UP, to)
		compare(b, from, from)
		compare(a, Vector3.UP, Vector3.UP)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9371
	for angle in [0.0, 0.52, 1.57]:
		wall.rotation.y = angle
		await physics_frame
		for i in 512:
			var start := Vector3(rng.randf_range(-3, 3), rng.randf_range(-1, 3), -2)
			var end := Vector3(rng.randf_range(-3, 3), rng.randf_range(-1, 3), 2)
			compare(a, start, end)
			compare(b, end, start)
	lab.free()
	await check_sight_with_arena_fixtures()
	await check_sight_with_new_wall()
	await check_sight_after_crowd_dies()
	print("LAB_SIGHT_PROBE comparisons=", comparisons, " failures=", failures)
	quit(int(not failures.is_empty()))

func compare(actor: ZOMBIE, start: Vector3, end: Vector3) -> void:
	var query := PhysicsRayQueryParameters3D.create(start, end, ZOMBIE.LEVEL_COLLISION_MASK)
	query.hit_from_inside = true
	var clear := actor.get_world_3d().direct_space_state.intersect_ray(query).is_empty()
	comparisons += 1
	if actor._sight_ray_clear(start, end) != clear and failures.size() < 10:
		failures.append("Mismatch %s -> %s" % [start, end])

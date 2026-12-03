extends "res://tests/test_mechanic_lab_zombie_detour.gd"

func run() -> void:
	await check_blocked_pose()
	print("LAB_ZOMBIE_PRESENCE failures=", failures)
	quit(0 if failures.is_empty() else 1)

func check_blocked_pose() -> void:
	var lab := LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	lab.player.set_physics_process(false)
	var zombies := spawn_detour_group(lab, 32)
	if zombies == null:
		lab.free()
		return
	zombies.set_actions_stuff_animation(true)
	for x in [-1.06, 1.06]:
		add_wall(lab, Vector3(x, 0.35, -2.8), Vector3(0.2, 0.7, 5.2), 0.0)
	var follower := zombies.get_child(0) as ZOMBIE
	var left := zombies.get_child(1) as ZOMBIE
	var right := zombies.get_child(2) as ZOMBIE
	left.position = Vector3(-0.34, 0.02, -2.0)
	right.position = Vector3(0.34, 0.02, -2.0)
	follower.position = Vector3(0.0, 0.02, -3.8)
	follower.animation.play(ZOMBIE.IDLE)
	follower.animation.advance(0.0)
	lab.camera.size = 30.0
	for tick in 112:
		await physics_frame
	var phase_before := follower.animation.current_animation_position
	var visible: bool = lab.camera.is_position_in_frustum(follower.combat_center())
	var before := follower.animation.current_animation
	var origin := follower.global_position
	for tick in 10:
		await physics_frame
	var phase_after := follower.animation.current_animation_position
	var pose_progress := absf(phase_after - phase_before)
	var stalled := follower.global_position.distance_to(origin) < 0.01
	if not visible or not stalled:
		failures.append("The blocked fixture must show a stationary zombie inside the wide camera")
	if before in ZOMBIE.WALK_STEP_NOTIFIES or pose_progress < 0.05:
		failures.append("A visible zombie blocked by the crowd should keep playing a standing animation")
	var release := left if follower._blocking_zombie_id == right.get_instance_id() else right
	release.global_position.x += signf(release.global_position.x) * 3.0
	PhysicsServer3D.body_set_state(release.get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, release.global_transform)
	var resumed_gait := false
	for tick in 12:
		await physics_frame
		resumed_gait = resumed_gait or follower.animation.current_animation in ZOMBIE.WALK_STEP_NOTIFIES
	var progress := follower.global_position.distance_to(origin)
	if not resumed_gait or progress < 0.10:
		failures.append("Opening a route should resume movement and locomotion quickly")
	print("LAB_BLOCKED_VISIBLE ", JSON.stringify({"visible": visible, "stalled": stalled,
		"clip": before, "pose_progress": pose_progress, "resumed": resumed_gait, "movement_m": progress}))
	lab.free()
	await physics_frame

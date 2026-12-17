extends "res://tests/test_mechanic_lab_zombie_detour.gd"

func run() -> void:
	Engine.physics_ticks_per_second = 60
	for baby in [false, true]:
		await check_single_queue(baby, true)
		await check_single_queue(baby, false)
		await check_lethal_blocker_release(baby)
		await check_compound_blocker_release(baby)
		await check_packed_blocker_release(baby)
	await check_paired_blocker_release()
	await check_packed_crossing()
	print("QUEUE failures=", failures)
	quit(int(not failures.is_empty()))

func check_single_queue(baby: bool, corridor: bool) -> void:
	var lab := LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	lab.player.set_physics_process(false)
	lab._set_combat_audio(false)
	var group := spawn_detour_group(lab, 32, baby)
	if group == null:
		lab.free()
		return
	var follower := group.get_child(0) as ZOMBIE
	var blocker := group.get_child(1) as ZOMBIE
	if corridor:
		for x in [-0.60, 0.60]:
			add_wall(lab, Vector3(x, 0.45, -3), Vector3(0.2, 0.9, 4), 0.0)
	blocker.position = Vector3(0, 0.001, -2.3)
	follower.position = Vector3(0, 0.001, -4)
	follower.animation.play(ZOMBIE.IDLE, 0.0)
	follower.animation.advance(0.0)
	for frame in 90:
		await physics_frame
	var samples := follower.ragdoll.sample_count
	var skipped := 0
	for frame in 48:
		await physics_frame
		skipped += int(follower._skipped_blocked_step)
	print("SINGLE baby=", baby, " corridor=", corridor, " skipped=", skipped,
		" pose=", follower.ragdoll.sample_count - samples, " pos=", follower.position)
	if follower.ragdoll.sample_count - samples != 48 or skipped > 42:
		failures.append("The queue lost pose samples or delayed the retry too long")
	if corridor and skipped != 42:
		failures.append("Expected six collision retries in the single-file corridor")
	if not corridor:
		if skipped > 36 or follower.position.z <= blocker.position.z or follower.telegraph_serial == 0:
			failures.append("On open ground the follower should pass the blocker and attack")
		lab.free()
		await physics_frame
		return
	# Force the release off the normal retry boundary.
	var stride := maxi(1, roundi(Engine.physics_ticks_per_second / ZOMBIE.PACKED_WALK_RETRY_HZ))
	if Engine.get_physics_frames() % stride == follower._crowd_slot % stride:
		await physics_frame
	var start := follower.position
	blocker.position.x += 4
	PhysicsServer3D.body_set_state(blocker.get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, blocker.global_transform)
	await physics_frame
	if follower._skipped_blocked_step:
		failures.append("A moved blocker must wake the physics check immediately")
	# The server may retain the previous contact until the next tick.
	await physics_frame
	if follower.position.z <= start.z:
		failures.append("The follower stayed pinned after its blocker left")
	lab.free()
	await physics_frame

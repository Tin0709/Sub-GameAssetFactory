extends "res://tests/test_mechanic_lab_zombie_detour.gd"

func run() -> void:
	var lab := LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	lab._set_combat_audio(false)
	lab.player.set_physics_process(false)
	var group := spawn_detour_group(lab, ZOMBIE.CROWD_RETRY_MIN_ZOMBIES, true)
	if group == null:
		quit(1)
		return
	var peer := group.get_child(2) as ZOMBIE
	peer.position = Vector3.ZERO
	group.get_child(0).set_physics_process(false)
	await physics_frame
	await physics_frame
	for i in 2:
		var chaser := group.get_child(i) as ZOMBIE
		var bounds := chaser._corpse_floor.shape as BoxShape3D
		var space := chaser.get_world_3d().direct_space_state
		chaser._blocked_walk = true
		var radius := peer._live_capsule.radius + chaser._live_capsule.radius
		var count := 0
		var differences := 0
		# Compare the same flank with and without the crowd shortcut.
		# At the lateral sweep origin the capsules are 0.1 mm apart.
		# Approach from both sides of the clearance offset.
		for j in 4096:
			var normal := Vector3.RIGHT.rotated(Vector3.UP, TAU * (j % 2048) / 2048.0)
			var tangent := normal.cross(Vector3.UP).normalized()
			var clearance := normal.normalized() * ZOMBIE.LAB_DETOUR_WALL_CLEARANCE
			var separation := normal * (radius + 0.0001) * (1.0 if j < 2048 else -1.0)
			chaser.position = separation - clearance + Vector3.DOWN * 0.0002
			var goal := tangent * ZOMBIE.LAB_DETOUR_LENGTH + clearance
			var reference := chaser._choose_detour_waypoint(space, bounds, normal, goal,
				0.9, false, false, ZOMBIE.LAB_DETOUR_LENGTH, tangent)
			if not reference.is_finite():
				continue
			count += 1
			var packed := chaser._choose_detour_waypoint(space, bounds, normal, goal,
				0.9, true, false, ZOMBIE.LAB_DETOUR_LENGTH, tangent)
			if packed != reference:
				differences += 1
				if differences <= 2:
					print("Peer tangent chaser=", i, " sample=", j, " expected=", reference, " got=", packed)
		if count < 4000 or differences > 0:
			failures.append("Grazing a peer must preserve the clear lateral path in a crowd")
		print("TANGENT baby=", chaser.is_baby, " clear=", count, " differences=", differences)
		chaser.position = Vector3(16, 0.02, 12)
		await physics_frame
	lab.free()
	print("PEER_TANGENT failures=", failures)
	quit(0 if failures.is_empty() else 1)

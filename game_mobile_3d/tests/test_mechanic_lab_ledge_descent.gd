extends "res://tests/test_mechanic_lab_zombie_detour.gd"
## Chase off a two-block cap. A baby can see the player at the foot of
## the wall but its horizontal stopping distance leaves it out of reach.

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--hz="):
			var hz := int(arg.trim_prefix("--hz="))
			if hz not in [30, 60, 120]:
				quit(2)
				return
			Engine.physics_ticks_per_second = hz
	for blocked in [0, 1, -1, 2]: # open, +X blocked, -X blocked, both blocked
		await check_descent(blocked)
	print("LEDGE_DESCENT hz=", Engine.physics_ticks_per_second, " failures=", failures)
	quit(int(not failures.is_empty()))

func check_descent(blocked: int) -> void:
	var lab := LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	lab._set_combat_audio(false)
	var player = lab.player
	player.scripted_input = true
	var hz := Engine.physics_ticks_per_second
	var yaw := 0.0 if blocked == 0 else deg_to_rad(32.0)
	var heading := Basis(Vector3.UP, yaw)
	add_wall(lab, heading * Vector3(0, 1, -5), Vector3(10, 2, 10), yaw)
	var gate: PhysicsBody3D
	for side in [-1, 1]:
		if side == blocked or blocked == 2:
			gate = add_wall(lab, heading * Vector3(0.78 * side, 0.7, 0.6), Vector3(0.4, 1.4, 1.2), yaw)
	player._reset_map_actor_at(heading * Vector3(0, 2.01, -1.8))
	var group := spawn_detour_group(lab, ZOMBIE.CROWD_RETRY_MIN_ZOMBIES if blocked == -1 else 1, true)
	if group == null:
		lab.free()
		return
	group.set_actions_stuff_animation(blocked != -1)
	var chaser := group.get_child(0) as ZOMBIE
	chaser.position = heading * Vector3(0, 2.02, -8.5)
	var hits: Array[int] = []
	chaser.melee_hit.connect(func(amount: int): hits.append(amount))
	for i in hz * 3:
		await physics_frame
		if chaser._target_aggressive and chaser.position.dot(heading.z) > -6.9:
			break
	if not chaser._target_aggressive:
		failures.append("Start in pursuit")
	var forward := Vector2(heading.z.x, heading.z.z)
	player.requested_direction = forward
	player.requested_run = true
	var previous := chaser.position
	var skipped_step := false
	var dropped := false
	var landed := false
	var premature := false
	var seen_fall := false
	var crossed := 0.0
	for i in hz * 4:
		await physics_frame
		if (chaser.position - previous).slide(Vector3.UP).length() > ZOMBIE.BABY_SPEED / hz + 0.01:
			skipped_step = true
		previous = chaser.position
		if player.position.y < 0.01:
			dropped = true
		if dropped:
			player.requested_direction = -forward
		elif player.position.dot(heading.z) > 0.36:
			player.requested_direction = Vector2.ZERO
		if blocked == 2 and i == hz * 2:
			if chaser.position.y < 1.95 or chaser.telegraph_serial != 0 or not chaser._target_visible:
				failures.append("Wait above the blocked landing without attacking")
			gate.free()
		if chaser.position.y < 0.01 and chaser.is_on_floor() and not landed:
			landed = true
			crossed = chaser.position.dot(heading.x)
		if not landed and chaser.telegraph_serial > 0:
			premature = true
		if chaser.animation.current_animation == ZOMBIE.ActionsStuff.FALL:
			seen_fall = true
		if not hits.is_empty():
			break
	print("DROP blocked=", blocked, " hero=", player.position * heading, " zombie=", chaser.position * heading,
		" crossed=", crossed, " fall=", seen_fall, " premature=", premature, " hits=", hits)
	if skipped_step:
		failures.append("Approach the edge at normal chase speed")
	if not dropped or not landed or premature or hits != [ZOMBIE.BABY_MELEE_DAMAGE]:
		failures.append("Descend before attacking, blocked=%d" % blocked)
	if blocked != -1 and not seen_fall:
		failures.append("Keep A&S fall animation on the descent")
	if absi(blocked) == 1 and crossed * blocked > -0.5:
		failures.append("Take the free side of the landing")
	lab.free()

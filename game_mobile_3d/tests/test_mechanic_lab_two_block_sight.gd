extends "res://tests/test_mechanic_lab_zombie_detour.gd"
## Exercise actual jump input, occlusion and contact on two-block platforms.
## Pass --hz=30, --hz=60 or --hz=120 to select the physics rate.

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--hz="):
			var hz := arg.trim_prefix("--hz=").to_int()
			if hz not in [30, 60, 120]:
				quit(2)
				return
			Engine.physics_ticks_per_second = hz
	for baby in [false, true]:
		await check_two_block_sight(baby, false, true)
		await check_two_block_sight(baby, true, false)
	await check_two_block_contact(2.0, false, true)
	await check_two_block_contact(2.001, false, true)
	await check_two_block_contact(2.001, true, true)
	await check_two_block_contact(2.02, false, false)
	print("LAB_TWO_BLOCK_SIGHT hz=", Engine.physics_ticks_per_second, " failures=", failures)
	quit(0 if failures.is_empty() else 1)

func check_two_block_sight(baby: bool, crowd: bool, actions: bool) -> void:
	var lab := LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	lab._set_combat_audio(false)
	var player = lab.player
	player.scripted_input = true
	add_wall(lab, Vector3(0, 1, -3), Vector3(10, 2, 6), 0.0)
	player._reset_map_actor_at(Vector3(0, 0.01, 0.36))
	var hz := Engine.physics_ticks_per_second
	var group := spawn_detour_group(lab, ZOMBIE.CROWD_RETRY_MIN_ZOMBIES if crowd else 1, baby)
	if group == null:
		lab.free()
		return
	group.set_actions_stuff_animation(actions)
	var chaser := group.get_child(0) as ZOMBIE
	chaser.position = Vector3(0, 0.02, 8.6)
	var hits: Array[int] = []
	chaser.melee_hit.connect(func(amount: int): hits.append(amount))
	for i in hz * 3:
		await physics_frame
		if chaser._target_aggressive and chaser.position.z < 6.3:
			break
	if not chaser._target_aggressive or chaser.position.z >= 6.3:
		failures.append("The zombie must be pursuing before the player jumps")
	# Jump from the foot of the ledge. Stop far enough back to hide the torso.
	player.requested_direction = Vector2.UP
	player.requested_run = true
	player.requested_jump = true
	for i in hz:
		await physics_frame
		player.requested_jump = false
		if player.is_on_floor():
			break
	player.requested_direction = Vector2.ZERO
	if not player.is_on_floor() or absf(player.position.y - 2.0) > 0.01:
		failures.append("The sight fixture must jump onto the two-block ledge")
	var lost := 0
	var running := 0
	for i in hz * 4:
		await physics_frame
		if not chaser._target_visible or not chaser._target_aggressive:
			lost += 1
		if i >= hz * 2 and chaser.animation.current_animation in ZOMBIE.WALK_STEP_NOTIFIES:
			running += 1
	print("LEDGE_HOLD baby=", baby, " crowd=", crowd, " actions=", actions, " player=", player.position,
		" chaser=", chaser.position, " lost=", lost, " running=", running, " swings=", chaser.telegraph_serial)
	if lost > 0 or running > 0 or not chaser._elevated_sight_only or chaser.telegraph_serial > 0 or not hits.is_empty():
		failures.append("Watch the visible head without running at the wall or swinging through the ledge")
	var cover := add_wall(lab, Vector3(0, 3.2, -0.1), Vector3(4, 2.4, 0.12), 0.0)
	for i in ceili(hz * 0.18):
		await physics_frame
	if chaser._target_visible:
		failures.append("Full cover must break head sight even during an alert")
	cover.free()
	# Cross the upper floor, then walk off away from the zombie.
	player.requested_direction = Vector2.RIGHT
	for i in roundi(hz * 0.38):
		await physics_frame
	player.requested_direction = Vector2.DOWN
	for i in roundi(hz * 0.75):
		await physics_frame
	player.requested_direction = Vector2.ZERO
	for i in hz * 3:
		await physics_frame
		if not hits.is_empty():
			break
	print("LEDGE_RETURN baby=", baby, " player=", player.position, " chaser=", chaser.position, " hits=", hits)
	if not player.is_on_floor() or player.position.y > 0.01 or hits.is_empty() or hits[0] != int(chaser._melee_damage):
		failures.append("Chase and attack must resume when the player leaves the two-block platform")
	lab.free()

func check_two_block_contact(height: float, interrupt: bool, expect_swing: bool) -> void:
	var lab := LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	lab._set_combat_audio(false)
	var player = lab.player
	player.scripted_input = true
	add_wall(lab, Vector3(0, height * 0.5, -3), Vector3(10, height, 6), 0.0)
	player._reset_map_actor_at(Vector3(0, height + 0.01, -0.52))
	for i in 6:
		await physics_frame
	var group := spawn_detour_group(lab, 1)
	if group == null:
		lab.free()
		return
	var chaser := group.get_child(0) as ZOMBIE
	chaser.position = Vector3(0, 0.02, 4.9)
	var hits: Array[int] = []
	chaser.melee_hit.connect(func(amount: int): hits.append(amount))
	var wound_up := false
	for i in Engine.physics_ticks_per_second * 4:
		await physics_frame
		if chaser.telegraph_serial > 0 and not wound_up:
			wound_up = true
			if interrupt:
				player.requested_direction = Vector2.UP
				player.requested_run = true
		if not hits.is_empty() or (wound_up and interrupt and not chaser.can_play_telegraph(1)):
			await physics_frame
			break
	print("LEDGE_CONTACT height=", height, " interrupt=", interrupt, " dy=", player.position.y - chaser.position.y,
		" swing=", wound_up, " hits=", hits)
	var expected := [ZOMBIE.MELEE_DAMAGE] if expect_swing and not interrupt else []
	if wound_up != expect_swing or hits != expected:
		failures.append("At the vertical range boundary, both windup and contact require an exposed torso")
	lab.free()

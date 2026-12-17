extends "res://tests/test_mechanic_lab_zombie_detour.gd"
## Chase the player down a ledge in a pair, then isolate a landing on
## a living capsule. Use --hz=30, --hz=60 or --hz=120.

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--hz="):
			var hz := int(arg.trim_prefix("--hz="))
			if hz not in [30, 60, 120]:
				quit(2)
				return
			Engine.physics_ticks_per_second = hz
	await check_pair()
	await check_ledge_steps()
	await check_occupied_landing()
	await check_oblique_landing()
	await check_oblique_landing(true)
	await check_closing_lane()
	await check_blocked_slide()
	await check_slide(false, true)
	for actions in [false, true]:
		await check_slide(actions)
	print("GROUP_DESCENT hz=", Engine.physics_ticks_per_second, " failures=", failures)
	quit(int(not failures.is_empty()))

func spawn_pair(lab: Node3D) -> Array[ZOMBIE]:
	var pair: Array[ZOMBIE] = []
	var group := lab.get_node("Zombies")
	for i in 2:
		if not group.spawn(lab.player, Basis.IDENTITY, lab.get_node("CombatEffects"), true, true):
			failures.append("Spawn two babies")
			return []
		pair.append(group.get_child(i))
	return pair

func check_pair() -> void:
	var lab := LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	lab._set_combat_audio(false)
	var player = lab.player
	player.scripted_input = true
	var hz := Engine.physics_ticks_per_second
	add_wall(lab, Vector3(0, 1, -6), Vector3(12, 2, 12), 0.0)
	player._reset_map_actor_at(Vector3(0, 2.01, -1.8))
	var pair := spawn_pair(lab)
	if pair.is_empty():
		lab.free()
		return
	for i in 2:
		pair[i].position = Vector3(-0.36 + i * 0.72, 2.01, -8.5)
	for i in hz * 3:
		await physics_frame
		if pair[0]._target_aggressive and pair[0].position.z > -6.9:
			break
	player.requested_direction = Vector2.DOWN
	player.requested_run = true
	var dropped := false
	var premature := false
	var peak_overlap := 0.0
	var diameter := pair[0].contact_capsule_dimensions().x * 2.0
	for i in hz * 3:
		await physics_frame
		if pair[0].position.y > 1.99 and pair[1].position.y > 1.99:
			var gap := (pair[0].position - pair[1].position).slide(Vector3.UP).length()
			peak_overlap = maxf(peak_overlap, diameter - gap)
		if player.position.y < 0.01:
			dropped = true
		if dropped:
			player.requested_direction = Vector2.UP
		elif player.position.z > 0.36:
			player.requested_direction = Vector2.ZERO
		for zombie in pair:
			if zombie.telegraph_serial > 0 and zombie.position.y > 0.01:
				premature = true
		if pair[0].telegraph_serial > 0 and pair[1].telegraph_serial > 0:
			break
	print("PAIR hero=", player.position, " first=", pair[0].position, " second=", pair[1].position,
		" peak_overlap=", peak_overlap)
	if peak_overlap > 0.025:
		failures.append("Converging chasers should leave space for each other on the upper floor")
	if not dropped or premature or pair[0].position.x * pair[1].position.x >= 0.0:
		failures.append("Use separate landing lanes before attacking")
	for zombie in pair:
		if zombie.telegraph_serial == 0 or not zombie.is_on_floor() or zombie.position.y > 0.01:
			failures.append("Both chasers should attack from the lower floor")
	lab.free()

func check_ledge_steps() -> void:
	var group := preload("res://scripts/mechanic_lab_zombies.gd").new()
	# Opposite sides of the X=0 cell boundary, with a larger earlier walker.
	var start := Vector3(-0.5, 2.0, -0.1)
	var step := Vector3(0.2, 0.0, 0.0)
	var peer := Vector3(0.24, 2.0, -0.1)
	group.record_ledge_step(peer, ZOMBIE.ADULT_RADIUS)
	var limited := group.limit_ledge_step(start, step, 0.24)
	if limited.x <= 0.0 or (start + limited).distance_to(peer) < ZOMBIE.ADULT_RADIUS + 0.24 - 0.003:
		failures.append("Leave the remaining gap open to movement without walking into the earlier peer")
	if group.limit_ledge_step(start + step, -step, 0.24) != -step \
			or group.limit_ledge_step(start + Vector3.UP, step, 0.24) != step:
		failures.append("Do not block separating contacts or another level")
	await physics_frame
	if group.limit_ledge_step(start, step, 0.24) != step:
		failures.append("Do not retain an earlier walker's footprint across physics ticks")
	group.free()

func check_occupied_landing() -> void:
	var lab := LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	lab._set_combat_audio(false)
	var player = lab.player
	player.scripted_input = true
	var hz := Engine.physics_ticks_per_second
	var yaw := deg_to_rad(32.0)
	var h := Basis(Vector3.UP, yaw)
	add_wall(lab, h * Vector3(0, 1, -5), Vector3(10, 2, 10), yaw)
	player._reset_map_actor_at(h * Vector3(0, 0.01, 0.31))
	# Publish the reset transform before adding a chaser above the player.
	# Otherwise the previous pose can carry it off the lip as a moving floor.
	await physics_frame
	var group := lab.get_node("Zombies")
	for i in 3:
		if not group.spawn(player, Basis.IDENTITY, lab.get_node("CombatEffects"), true, true):
			failures.append("Spawn chaser and two occupied near lanes")
			lab.free()
			return
		var actor := group.get_child(i) as ZOMBIE
		if i == 0:
			actor.position = h * Vector3(0, 2.01, -0.08)
		else:
			actor.set_physics_process(false)
			actor.position = h * Vector3(-0.76 if i == 1 else 0.76, 0.001, 0.31)
	var chaser := group.get_child(0) as ZOMBIE
	# A free shaft beyond a thin wall is a dead end. Only open +X once
	# both of the normal landing points have been tested while occupied.
	var gate := add_wall(lab, h * Vector3(0.47, 0.7, 0.65), Vector3(0.06, 1.4, 1.3), yaw)
	add_wall(lab, h * Vector3(-0.47, 0.7, 0.65), Vector3(0.06, 1.4, 1.3), yaw)
	for frame in hz * 2:
		await physics_frame
		if chaser._drop_point.is_finite() or chaser.position.y < 1.95 or chaser.telegraph_serial != 0:
			failures.append("Do not descend behind a wall even if there is room to land")
			break
	if not chaser._target_visible or not chaser._target_aggressive:
		failures.append("Keep tracking the visible player above the occupied lanes")
	gate.free()
	var landed := false
	var premature := false
	var landing := Vector3.ZERO
	for frame in hz * 4:
		await physics_frame
		if not landed and chaser.is_on_floor() and chaser.position.y < 0.01:
			landing = chaser.position * h
			landed = true
		if chaser.telegraph_serial != 0:
			premature = not landed
			break
	print("FLANK landed=", landed, " at=", landing, " premature=", premature, " attacks=", chaser.telegraph_serial,
		" last=", chaser.position * h, " visible=", chaser._target_visible)
	if not landed or premature or landing.x < 1.2 or chaser.telegraph_serial == 0:
		failures.append("Use the clear outer landing and attack only after reaching the lower floor")
	lab.free()

func check_oblique_landing(corridor := false) -> void:
	var lab := LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	lab._set_combat_audio(false)
	var player = lab.player
	player.scripted_input = true
	add_wall(lab, Vector3(0, 1, -5), Vector3(10, 2, 10), 0.0)
	player._reset_map_actor_at(Vector3(0, 0.01, 0.30))
	await physics_frame
	var pair := spawn_pair(lab)
	if pair.size() != 2:
		lab.free()
		return
	var chaser := pair[0]
	chaser.position = Vector3(-0.82, 2.001, -0.13)
	pair[1].set_physics_process(false)
	pair[1].position = Vector3(-0.74, 0.001, 0.96)
	if corridor:
		# Only a diagonal exit fits between these low walls. The second
		# zombie stays away from the lane so terrain alone blocks the sides.
		pair[1].position = Vector3(-4, 0.001, 4)
		chaser.position = Vector3(-0.32, 2.001, -0.11)
		for x in [-0.78, 0.78]:
			add_wall(lab, Vector3(x, 0.7, 0.6), Vector3(0.4, 1.4, 1.2), 0.0)
	var landed := false
	var initial_health: int = lab.player_health
	for frame in Engine.physics_ticks_per_second * 3:
		await physics_frame
		# A glancing slide can reach the 1.4 m side step. Require a real
		# melee contact from terrain, never a windup on a living support.
		var below_lip := chaser.position.y < (1.41 if corridor else 0.01)
		if below_lip and chaser.is_on_floor() and not chaser._on_living_support():
			landed = true
		if chaser.telegraph_serial > 0 and not landed:
			failures.append("Premature swing above the exit")
			break
		if lab.player_health < initial_health:
			break
	print("OBLIQUE landed=", landed, " at=", chaser.position, " attacks=", chaser.telegraph_serial)
	if not landed or chaser.telegraph_serial == 0 or lab.player_health >= initial_health:
		failures.append("Walk around the occupied landing before starting the attack")
	lab.free()


func check_closing_lane() -> void:
	var lab := LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	lab._set_combat_audio(false)
	var player = lab.player
	player.scripted_input = true
	add_wall(lab, Vector3(0, 1, -5), Vector3(10, 2, 10), 0.0)
	player._reset_map_actor_at(Vector3(0, 0.01, 0.5))
	await physics_frame
	var group := lab.get_node("Zombies")
	if not group.spawn(player, Basis.IDENTITY, lab.get_node("CombatEffects"), true, true):
		failures.append("Spawn a chaser over the returning player")
		lab.free()
		return
	var chaser := group.get_child(0) as ZOMBIE
	chaser.position = Vector3(0, 2.01, -0.12)
	var point := Vector3(0, 0, 0.5)
	# Recreate two consecutive sightings. The near shafts are clear, but
	# cutting diagonally to either one would cross the player's head.
	chaser._last_seen_travel = Vector3(0, 0, -0.4)
	var near := chaser._find_step_down(point, false)
	var wide := chaser._find_step_down(point, true)
	chaser._last_seen_travel = Vector3.ZERO
	var settled := chaser._find_step_down(point, false)
	print("CLOSING near=", near, " wide=", wide, " settled=", settled)
	if near.is_finite() or not wide.is_finite() or not settled.is_finite() or absf(wide.x) <= absf(settled.x):
		failures.append("Avoid crossing an approaching player and reopen the close lane once stationary")
	lab.free()

func check_blocked_slide() -> void:
	var lab := LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	lab._set_combat_audio(false)
	var player = lab.player
	player.scripted_input = true
	add_wall(lab, Vector3(0, 1, -5), Vector3(10, 2, 10), 0.0)
	player._reset_map_actor_at(Vector3(0, 0.01, 0.303))
	await physics_frame
	var pair := spawn_pair(lab)
	if pair.is_empty():
		lab.free()
		return
	var chaser := pair[0]
	var support := pair[1]
	support.set_physics_process(false)
	support.position = Vector3(-0.265, 0.001, 1.288)
	chaser.position = Vector3(-0.19, 1.41, 1.04)
	var touched := false
	var landed := false
	for frame in Engine.physics_ticks_per_second * 2:
		await physics_frame
		if chaser.is_on_floor():
			if chaser.position.y > 0.5:
				touched = true
			elif chaser.position.y < 0.01:
				landed = true
				break
	var gap := (chaser.position - (player.position as Vector3)).slide(Vector3.UP).length()
	print("BLOCKED_SLIDE touched=", touched, " landed=", landed, " end=", chaser.position, " gap=", gap)
	if not touched or not landed or gap < chaser._player_clearance() + 0.02:
		failures.append("Avoid pinning the player against a wall when sliding off another chaser")
	lab.free()

func check_slide(actions: bool, lose_sight := false) -> void:
	var lab := LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	lab._set_combat_audio(false)
	var player = lab.player
	player.scripted_input = true
	player._reset_map_actor_at(Vector3(0, 0.01, 0))
	var pair := spawn_pair(lab)
	if pair.is_empty():
		lab.free()
		return
	lab.get_node("Zombies").set_actions_stuff_animation(actions)
	var chaser := pair[0]
	var support := pair[1]
	var hz := Engine.physics_ticks_per_second
	support.set_physics_process(false)
	support.position = Vector3(0, 0.001, 0.88)
	# Let gravity place the new zombie on its stationary neighbor.
	chaser.position = support.position + Vector3(0.07, 1.92, 0.01)
	var touched := false
	var premature := false
	var landed := false
	for i in hz * 2:
		await physics_frame
		if chaser.is_on_floor():
			if chaser.position.y > 0.5:
				if lose_sight and not touched:
					# Occlusion during the drop must not steer us back into
					# the support while searching for a distant last sighting.
					chaser._target_aggressive = true
					chaser._target_visible = false
					chaser._last_seen_position = Vector3(-3, 0, 0)
					var step := chaser._chase_velocity(1.0 / hz, true, false, chaser.position, ZOMBIE.IDLE)
					if not chaser._drop_point.is_finite() or step.dot(chaser.get_floor_normal()) <= 0.0:
						failures.append("Slide downhill even after losing sight")
					lab.free()
					return
				touched = true
			elif chaser.position.y < 0.01:
				landed = true
		if chaser.telegraph_serial > 0:
			premature = not landed
			break
	print("SLIDE actions=", actions, " touched=", touched, " landed=", landed, " end=", chaser.position)
	if lose_sight or not touched or not landed or premature or chaser.telegraph_serial == 0:
		failures.append("Slide off a living head, land and only then start the attack")
	lab.free()

extends "res://tests/test_mechanic_lab_step_up.gd"

func run() -> void:
	var lab := LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	lab._set_combat_audio(false)
	await check_drop(lab, "Adult", [Vector3.ZERO], false)
	await check_drop(lab, "Baby", [Vector3.ZERO], true)
	var wall := add_box(lab, Vector3(3.0, 4.0, 0.2), Vector3(0.0, 2.0, 0.72))
	await check_drop(lab, "Two adults by a wall", [Vector3(-0.42, 0.0, 0.0),
		Vector3(0.42, 0.0, 0.0)], false)
	wall.free()
	await check_short_crowd_descent(lab, true)
	await check_short_crowd_descent(lab, false)
	await check_short_crowd_descent(lab, false, true)
	await check_unsteered_jump(lab, false)
	await check_unsteered_jump(lab, true)
	await check_steer_from_capsule_pocket(lab, false)
	await check_steer_from_capsule_pocket(lab, true)
	await check_steep_capsule_landing(lab, false)
	await check_steep_capsule_landing(lab, true)
	await check_moving_crowd_landing(lab)
	await check_side_capsule_stall(lab)
	await check_grounded_glance(lab, false)
	await check_grounded_glance(lab, true)
	var step := add_box(lab, Vector3(2.0, 1.0, 2.0), Vector3(0.0, 0.5, 0.0))
	await check_drop(lab, "Stone step", [], false, 1.0)
	step.free()
	await check_supported_jump(lab)
	await check_buffered_push_off(lab, "Tap before capsule contact", 10, true)
	await check_buffered_push_off(lab, "Tap too early", 12, false, false, false, 5.0)
	await check_buffered_push_off(lab, "Cancelled tap", 10, false, false, true)
	await check_buffered_push_off(lab, "Tap before level contact", 17, false, true)
	await check_push_off_attack(lab)
	await check_push_off_crossbow(lab)
	print("PLAYER_CROWD_LANDING checks=", checks, " failures=", failures)
	lab.free()
	quit(0 if failures.is_empty() else 1)

func check_grounded_glance(lab, baby: bool) -> void:
	var player = lab.player
	var group: Node = lab.get_node("Zombies")
	var created: bool = group.spawn(player, Basis.IDENTITY, lab.get_node("CombatEffects"), true, baby)
	check(created, "Grounded glance has a living zombie")
	if not created:
		return
	var zombie = group.get_child(-1)
	zombie.set_physics_process(false)
	var spacing: float = player.get_node("BodyCollision").shape.radius + zombie._live_capsule.radius
	var angle: float = player.wall_min_slide_angle
	var mask: int = player.collision_mask
	var scripted: bool = player.scripted_input
	var run_input: bool = player.requested_run
	player.scripted_input = true
	for trial: Dictionary in [
		{"side": 0}, {"side": -1}, {"side": 1},
		{"side": -1, "run": true}, {"side": 1, "run": true}, {"side": 1, "run": true, "wall": true},
	]:
		var side: int = trial.side
		var sprint: bool = trial.get("run", false)
		var label := "Grounded glance baby=%s %s" % [baby, trial]
		var wall: StaticBody3D
		if trial.get("wall", false):
			wall = add_box(lab, Vector3(0.1, 3, 5), Vector3(0.52, 1.5, 1.7))
		player.requested_direction = Vector2.ZERO
		player._reset_map_actor_at(Vector3(0, 0.01, 0))
		zombie.position = Vector3(-side * spacing * sin(deg_to_rad(3.0)), 0.001, 1.7)
		zombie.reset_physics_interpolation()
		await tick(6)
		player.requested_run = sprint
		player.requested_direction = Vector2.DOWN
		var closest := INF
		var valid := true
		for frame in 65:
			await physics_frame
			var offset: Vector3 = player.position - zombie.position
			closest = minf(closest, offset.slide(Vector3.UP).length() - spacing)
			valid = valid and player.has_ground_support() and not player._crowd_descent_active \
				and player.wall_min_slide_angle == angle and player.collision_mask == mask
		check(valid and closest >= -0.005 and closest < 0.03, label + " keeps solid contact and restores settings")
		if side == 0:
			check(absf(player.position.x) < 0.01 and player.position.z < zombie.position.z, label + " stays blocked head-on")
		elif wall != null:
			check(player.position.x < 0.18 and player.position.z < zombie.position.z, label + " respects the side wall")
			wall.free()
		elif sprint:
			check(side * player.position.x > 0.4 and player.position.z > zombie.position.z, label + " runs past the capsule")
		else:
			check(side * player.position.x > 0.09, label + " slides towards the open side")
	player.requested_direction = Vector2.ZERO
	player.requested_run = run_input
	player.scripted_input = scripted
	zombie.free()

func check_drop(lab, label: String, positions: Array, baby: bool, floor_height := 0.0) -> void:
	var player = lab.player
	var group: Node = lab.get_node("Zombies")
	player._reset_map_actor_at(Vector3(0.0, floor_height + 0.03, 0.0))
	await tick(8)
	check(player.drop_for_lab(3.0), label + " starts a drop from real floor support")
	for at: Vector3 in positions:
		var created: bool = group.spawn(player, Basis.IDENTITY, lab.get_node("CombatEffects"), true, baby)
		check(created, label + " has a source zombie capsule")
		if created:
			var zombie := group.get_child(group.get_child_count() - 1) as CharacterBody3D
			zombie.global_position = at
			zombie.reset_physics_interpolation()
			zombie.set_physics_process(false)

	var false_ground_ticks := 0
	var grounded_tick := 0
	var physical_support_ticks := 0
	for index in 90:
		await physics_frame
		if player.global_position.y > floor_height + 0.05:
			physical_support_ticks += int(player.is_on_floor())
			false_ground_ticks += int(player._grounded)
		elif player._grounded:
			grounded_tick = index + 1
			break
	print("PLAYER_DROP ", label, " real_floor_tick=", grounded_tick,
		" false_ground_ticks=", false_ground_ticks, " capsule_support_ticks=", physical_support_ticks,
		" position=", player.global_position)
	check(false_ground_ticks == 0, label + " does not trigger a landing above level geometry")
	check(grounded_tick > 0 and grounded_tick <= 66, label + " reaches the real floor promptly")
	for zombie in group.get_children():
		zombie.free()

func check_short_crowd_descent(lab, has_exit: bool, baby := false) -> void:
	var walls := Node3D.new()
	lab.add_child(walls)
	for x in [-0.79, 0.79]:
		add_box(walls, Vector3(0.10, 3.0, 2.8), Vector3(x, 1.5, 0.0))
	add_box(walls, Vector3(1.7, 3.0, 0.10), Vector3(0.0, 1.5, -0.52))
	var front := 1.02 if has_exit else 0.74
	var end_wall := add_box(walls, Vector3(1.7, 3.0, 0.10), Vector3(0.0, 1.5, front))
	await prepare_crowd_support(lab, baby)
	var player = lab.player
	var start: Vector3 = player.global_position
	if has_exit:
		var floor_tick := -1
		for i in 90:
			await physics_frame
			if player.has_ground_support():
				floor_tick = i + 1
				break
		var travel: float = player.global_position.z - start.z
		check(floor_tick > 0 and floor_tick <= 60 and travel > 0.5 and travel <= front - 0.33,
			"The supported player uses a short descent while respecting the end wall")
		print("PLAYER_SHORT_CROWD_DESCENT floor_tick=", floor_tick, " travel_m=", travel)
	else:
		var original_mask: int = player.collision_mask
		player.requested_direction = Vector2(0.0, 1.0)
		var steer_floor_tick := -1
		var farthest := 0.0
		for i in 65:
			await physics_frame
			farthest = maxf(farthest, player.global_position.z)
			if player.has_ground_support() and steer_floor_tick < 0:
				steer_floor_tick = i + 1
		check(steer_floor_tick > 0 and steer_floor_tick <= 50,
			"Holding a direction frees the player from the live capsule support")
		check(farthest < front - 0.33 and player.collision_mask == original_mask,
			"The descent respects the solid end wall and preserves the collision mask")
		end_wall.free()
		await tick(32)
		check(player.global_position.z > 1.35 and not player._crowd_descent_active,
			"The player can leave the crowd and resumes normal collision after clearing it")
		player.requested_direction = Vector2(0.0, -1.0)
		await tick(36)
		check(player.global_position.z > 0.18 and player.has_ground_support(),
			"Approaching the same zombies on foot is blocked normally")
		player.requested_direction = Vector2.ZERO
		print("PLAYER_CROWD_STEER baby=", baby, " floor_tick=", steer_floor_tick, " wall_limit=", farthest)
	for zombie in lab.get_node("Zombies").get_children():
		zombie.free()
	walls.free()
	player.scripted_input = false

func check_unsteered_jump(lab, baby: bool) -> void:
	var walls := Node3D.new()
	lab.add_child(walls)
	for x in [-0.79, 0.79]:
		add_box(walls, Vector3(0.10, 3.0, 2.8), Vector3(x, 1.5, 0.0))
	add_box(walls, Vector3(1.7, 3.0, 0.10), Vector3(0.0, 1.5, -0.52))
	add_box(walls, Vector3(1.7, 3.0, 0.10), Vector3(0.0, 1.5, 0.74))
	var player = lab.player
	var group := lab.get_node("Zombies") as Node
	player._reset_map_actor_at(Vector3(0.0, 0.03, 0.0))
	player.scripted_input = false
	await tick(8)
	Input.action_press(&"jump")
	await tick(4)
	Input.action_release(&"jump")
	check(player._jump_stage == "JumpTakeoff", "Space launches the unsteered jump")
	await tick(17)
	for x: float in [-0.42, 0.42]:
		check(group.spawn(player, Basis.IDENTITY, lab.get_node("CombatEffects"), true, baby),
			"The unsteered jump has a live capsule")
		var zombie := group.get_child(-1) as CharacterBody3D
		zombie.position = Vector3(x * (0.6 if baby else 1.0), 0.0, 0.0)
		zombie.reset_physics_interpolation()
		zombie.set_physics_process(false)
	check(await wait_for_crowd_support(player), "The unsteered jump contacts the live capsules")
	var floor_tick := 0
	var before: Vector3 = player.global_position
	for i in 60:
		await physics_frame
		if player.has_ground_support() and player.global_position.y < 0.05:
			floor_tick = i + 1
			break
	print("PLAYER_UNSTEERED_JUMP baby=", baby, " floor_tick=", floor_tick,
		" before=", before, " end=", player.global_position)
	check(floor_tick > 0 and floor_tick <= 40,
		"The unsteered jump reaches the terrain without pressing Space again (baby: %s)" % baby)
	check(absf(player.global_position.x) < 0.42 and player.global_position.z < 0.41,
		"The unsteered descent respects the stone walls")
	for zombie in group.get_children():
		zombie.free()
	walls.free()

func check_steer_from_capsule_pocket(lab, near_wall: bool) -> void:
	var player = lab.player
	var group := lab.get_node("Zombies") as Node
	var wall: StaticBody3D
	if near_wall:
		wall = add_box(lab, Vector3(0.1, 3.5, 5.0), Vector3(0.62, 1.75, 0.0))
	player.scripted_input = true
	player._reset_map_actor_at(Vector3(0.0, 3.03, 0.0))
	for x: float in [-0.33, 0.33]:
		for z: float in [-0.33, 0.33]:
			check(group.spawn(player, Basis.IDENTITY, lab.get_node("CombatEffects"), true, true),
				"The pocket has a baby zombie")
			var zombie := group.get_child(-1) as CharacterBody3D
			zombie.position = Vector3(x, 0.0, z)
			zombie.reset_physics_interpolation()
			zombie.set_physics_process(false)
	check(await wait_for_crowd_support(player), "The player lands between the four capsules")
	var start: Vector3 = player.global_position
	player.requested_direction = Vector2.DOWN
	player.requested_run = true
	var floor_tick := 0
	for i in 65:
		await physics_frame
		if player.has_ground_support() and player.global_position.y < 0.05:
			floor_tick = i + 1
			break
	var travel: float = player.global_position.z - start.z
	print("PLAYER_CAPSULE_POCKET wall=", near_wall, " floor_tick=", floor_tick, " travel=", travel)
	check(floor_tick > 0 and travel > 0.65,
		"Holding movement leaves the capsule pocket without a second jump (wall: %s)" % near_wall)
	player.requested_direction = Vector2.ZERO
	player.requested_run = false
	player.scripted_input = false
	for zombie in group.get_children():
		zombie.free()
	if wall != null:
		wall.free()

func check_steep_capsule_landing(lab, baby: bool) -> void:
	var walls := Node3D.new()
	lab.add_child(walls)
	var side := -0.402028 if baby else -0.579135
	var front := 0.443588 if baby else 0.597379
	add_box(walls, Vector3(0.10, 3.0, 4.0), Vector3(side, 1.5, 0.0))
	add_box(walls, Vector3(4.0, 3.0, 0.10), Vector3(0.0, 1.5, -0.70))
	add_box(walls, Vector3(4.0, 3.0, 0.10), Vector3(0.0, 1.5, front))
	var player = lab.player
	var group := lab.get_node("Zombies") as Node3D
	player.scripted_input = true
	player.requested_direction = Vector2.ZERO
	player._reset_map_actor_at(Vector3(0.0, 0.03, 0.0))
	await tick(4)
	check(player.has_ground_support(), "The steep capsule jump starts on the level floor")
	player.requested_jump = true
	await tick(4)
	player.requested_jump = false
	await tick(16)
	# Recreate the steep side overlap at the same descent height, independent
	# of the jump apex. Spawning too early turns this into a head landing.
	for _i in 10:
		if player.position.y < 1.51:
			break
		await physics_frame
	check(not player.has_ground_support() and player.velocity.y < 0.0,
		"The player reaches the capsule on the descent of a normal jump")
	check(group.spawn(player, Basis.IDENTITY, lab.get_node("CombatEffects"), true, baby),
		"The steep landing has a live zombie")
	var zombie := group.get_child(-1) as CharacterBody3D
	zombie.position = Vector3(0.174201, 0.0, -0.393886) if baby else Vector3(0.147023, 0.0, -0.22)
	zombie.reset_physics_interpolation()
	zombie.set_physics_process(false)
	var floor_tick := 0
	var saw_wall_only := false
	var false_landings := 0
	var max_fall_step := 0.0
	var crossed_wall := false
	for i in 70:
		var before_y: float = player.global_position.y
		await physics_frame
		max_fall_step = maxf(max_fall_step, before_y - player.global_position.y)
		saw_wall_only = saw_wall_only or (player.is_on_wall() and not player.is_on_floor()
			and player.global_position.y > 0.10)
		crossed_wall = crossed_wall or player.global_position.z > front - 0.33 \
			or player.global_position.x < side + 0.33 or player.global_position.z < -0.37
		if i == 13:
			player.requested_direction = Vector2(-0.717461, -0.696598) if baby else Vector2(0.848471, -0.529242)
		if player.has_ground_support():
			if player.global_position.y < 0.05:
				floor_tick = i + 1
				break
			false_landings += 1
	print("PLAYER_STEEP_CAPSULE baby=", baby, " floor_tick=", floor_tick, " max_fall_step=", max_fall_step)
	check(saw_wall_only, "The live capsule wedges the falling player without Godot floor contact")
	check(floor_tick > 0 and floor_tick <= 45, "The player escapes the steep zombie contact (baby: %s)" % baby)
	check(false_landings == 0 and not crossed_wall,
		"Escaping the steep capsule preserves terrain collision and only lands on level geometry")
	check(max_fall_step <= 0.23, "The player leaves the wedge without a sudden drop")
	zombie.free()
	walls.free()
	player.requested_direction = Vector2.ZERO
	player.scripted_input = false

func check_moving_crowd_landing(lab) -> void:
	var room := Node3D.new()
	lab.add_child(room)
	var half_width := 0.542952299118042
	for x: float in [-half_width, half_width]:
		add_box(room, Vector3(0.10, 3.8, 5.5), Vector3(x, 1.9, 0.0))
	add_box(room, Vector3(2.7, 3.8, 0.10), Vector3(0.0, 1.9, 0.59))
	var player = lab.player
	var group := lab.get_node("Zombies") as Node3D
	player.scripted_input = true
	player.requested_direction = Vector2.ZERO
	player.requested_run = true
	player._reset_map_actor_at(Vector3(-0.053911060094833, 0.03, -1.379836559295654))
	await tick(4)
	var original_health: int = lab.player_health
	lab.player_health = 100000
	var spawn_offset := 0.138228058815002
	var spacing := half_width - 0.35
	var starts: Array[Vector3] = [
		Vector3(spawn_offset + 0.23, 0.001, 0.01), Vector3(spawn_offset - 0.28, 0.001, 0.16),
		Vector3(-spacing, 0.001, 0.36), Vector3(spacing, 0.001, 0.36),
	]
	for index in starts.size():
		check(group.spawn(player, Basis.IDENTITY, lab.get_node("CombatEffects"), true, index == 1),
			"The chasing-crowd jump has a live zombie")
		var zombie := group.get_child(-1) as CharacterBody3D
		zombie.position = starts[index]
		zombie.reset_physics_interpolation()
	player.requested_jump = true
	player.requested_direction = Vector2(0.195260658860207, 0.980751395225525)
	await tick(4)
	player.requested_jump = false
	var floor_tick := 0
	var saw_capsule_support := false
	var crossed_wall := false
	for i in 70:
		await physics_frame
		saw_capsule_support = saw_capsule_support or not player._crowd_support.is_zero_approx()
		crossed_wall = crossed_wall or absf(player.global_position.x) > 0.21 or player.global_position.z > 0.25
		if player.has_ground_support() and player.global_position.y < 0.05:
			floor_tick = i + 1
			break
	print("PLAYER_MOVING_CROWD floor_tick=", floor_tick, " end=", player.global_position)
	check(saw_capsule_support, "The jump meets support from the chasing crowd")
	check(floor_tick > 0 and floor_tick <= 36,
		"Holding movement over the chasing crowd resumes descent and lands within 0.6 seconds")
	check(not crossed_wall, "The steered crowd descent respects the level walls")
	player.requested_direction = Vector2.ZERO
	player.requested_run = false
	player.scripted_input = false
	lab.player_health = original_health
	for zombie in group.get_children():
		zombie.free()
	room.free()

func check_side_capsule_stall(lab) -> void:
	var room := Node3D.new()
	lab.add_child(room)
	for x: float in [-0.487, 0.557]:
		add_box(room, Vector3(0.10, 3.0, 4.0), Vector3(x, 1.5, 0.0))
	for z: float in [-0.70, 0.552]:
		add_box(room, Vector3(4.0, 3.0, 0.10), Vector3(0.0, 1.5, z))
	add_box(room, Vector3(2.4, 0.12, 2.2), Vector3(0.0, 3.29, 0.0))
	var player = lab.player
	var group := lab.get_node("Zombies") as Node3D
	player.scripted_input = true
	player.requested_direction = Vector2.ZERO
	player._reset_map_actor_at(Vector3(0.0, 0.03, 0.0))
	await tick(4)
	player.requested_jump = true
	await tick(4)
	player.requested_jump = false
	await tick(6)
	# Recreate live capsules entering from below while the player starts to fall.
	for spot: Vector3 in [Vector3(0.0555, 0.0, -0.30449), Vector3(-0.57734, 0.0, 0.34351)]:
		check(group.spawn(player, Basis.IDENTITY, lab.get_node("CombatEffects"), true),
			"The low-ceiling jump has a live zombie")
		var zombie := group.get_child(-1) as CharacterBody3D
		zombie.position = spot
		zombie.reset_physics_interpolation()
		zombie.set_physics_process(false)
	var floor_tick := 0
	var saw_wall_only := false
	var max_drop := 0.0
	for i in 55:
		var before_y: float = player.global_position.y
		await physics_frame
		saw_wall_only = saw_wall_only or (player.is_on_wall() and not player.is_on_floor()
			and player.global_position.y > 0.5)
		max_drop = maxf(max_drop, before_y - player.global_position.y)
		if i == 13:
			player.requested_direction = Vector2(0.554, 0.833)
		if player.has_ground_support() and player.global_position.y < 0.05:
			floor_tick = i + 1
			break
	print("PLAYER_SIDE_CAPSULE floor_tick=", floor_tick, " max_drop=", max_drop, " end=", player.global_position)
	check(saw_wall_only, "The low ceiling produces capsule side contact in the air")
	check(floor_tick > 0 and max_drop < 0.23,
		"The player drops out of side contacts without saving up a fall impulse")
	# Contact recovery can start already overlapping a side wall due to the
	# deliberately wedged spawn, but it must land on the playable side.
	check(player.global_position.x > -0.14 and player.global_position.x < 0.23
		and player.global_position.z > -0.38 and player.global_position.z < 0.24,
		"The side-contact recovery lands inside the solid walls")
	player.requested_direction = Vector2.ZERO
	player.scripted_input = false
	for zombie in group.get_children():
		zombie.free()
	room.free()

func check_supported_jump(lab) -> void:
	var player = lab.player
	var group := lab.get_node("Zombies") as Node
	await prepare_crowd_support(lab)
	var height: float = player.global_position.y
	check(height > 1.0 and not player.has_ground_support(), "Capsule support remains distinct from level support")
	player.requested_jump = true
	await tick(2)
	var pushed_off: bool = player.global_position.y > height + 0.15 and player._jump_stage == "JumpTakeoff"
	check(pushed_off, "A fresh jump press pushes off the living capsules through the normal jump pose")
	player.requested_jump = false
	if pushed_off:
		check(await wait_for_crowd_support(player), "The player can return to the capsules before touching the level")
		height = player.global_position.y
		player.requested_jump = true
		await tick(2)
		check(player.global_position.y < height + 0.08 and player._jump_stage != "JumpTakeoff",
			"A second jump press on the same crowd cannot launch again")
		player.requested_jump = false
	for zombie in group.get_children():
		zombie.free()
	for i in 120:
		if player.has_ground_support():
			break
		await physics_frame
	check(player.has_ground_support(), "The player regains real floor support")
	check(player._crowd_push_off_available, "Real floor support rearms the next crowd push-off")
	player.scripted_input = false

func check_push_off_attack(lab) -> void:
	var player = lab.player
	var group := lab.get_node("Zombies") as Node
	for tapped in [true, false]:
		await prepare_crowd_support(lab)
		player.scripted_input = false
		var clips: Array[String] = []
		var record := func(_index, clip, _serial): clips.append(clip)
		player.attack_accepted.connect(record)
		if tapped:
			send_attack_key(true)
			send_attack_key(false)
		Input.action_press(&"jump")
		if not tapped:
			send_attack_key(true)
		await tick(3)
		check(clips == ["AirAttack"] and player.combo.phase == &"air_attack"
			and player.combo.held == not tapped and not player.is_on_floor(),
			"Exactly one fresh aerial strike survives the push-off (released tap: %s)" % tapped)
		Input.action_release(&"jump")
		if not tapped:
			send_attack_key(false)
		for zombie in group.get_children():
			zombie.free()
		check(group.spawn(player, Basis.IDENTITY, lab.get_node("CombatEffects"), true, false),
			"The push-off dive has one grounded target")
		if group.get_child_count() > 0:
			var target := group.get_child(0) as CharacterBody3D
			var target_position: Vector3 = player.global_position + player.visual.global_basis.z * 1.5
			target_position.y = 0.0
			target.global_position = target_position
			target.reset_physics_interpolation()
			target.set("health", 100)
			target.set_physics_process(false)
			await tick(90)
			check(clips == ["AirAttack"] and target.get("health") == 80,
				"The Sabre dive from crowd support deals 20 damage once")
			target.free()
		player.attack_accepted.disconnect(record)

func send_attack_key(pressed: bool) -> void:
	var key := InputEventKey.new()
	key.physical_keycode = KEY_E
	key.pressed = pressed
	root.push_input(key, true)

func check_push_off_crossbow(lab) -> void:
	var menu := lab.get_node("HUD/Weapon") as OptionButton
	var index := menu.get_item_index(lab.Weapon.CROSS_POLLINATOR)
	menu.select(index)
	menu.item_selected.emit(index)
	check(lab.player.crossbow_equipped, "Cross Pollinator equips for the push-off fixture")
	if not lab.player.crossbow_equipped:
		return
	await prepare_crowd_support(lab)
	var player = lab.player
	player.scripted_input = false
	var ammo: int = lab._crossbow.ammo
	var clips: Array[String] = []
	var record := func(_index, clip, _serial): clips.append(clip)
	player.attack_accepted.connect(record)
	send_attack_key(true)
	send_attack_key(false)
	Input.action_press(&"jump")
	await tick(3)
	Input.action_release(&"jump")
	check(not player.is_on_floor() and clips.size() == 1 and clips[0] != "AirAttack" and not player.combo.held,
		"A released Cross Pollinator tap survives push-off as a ranged action")
	await tick(45)
	check(lab._crossbow.ammo == ammo - 1 and clips.size() == 1,
		"The Cross Pollinator push-off tap releases one bolt")
	player.attack_accepted.disconnect(record)

func check_buffered_push_off(lab, label: String, press_tick: int, expect_launch: bool,
		level_only := false, cancel_inputs := false, drop_height := 3.0) -> void:
	await start_crowd_drop(lab, level_only, drop_height)
	var player = lab.player
	player.scripted_input = false
	await tick(press_tick)
	check(player.velocity.y < 0.0 and not player.is_on_floor(), label + " starts on the descent")
	check(player._time_since_grounded + 1.0 / Engine.physics_ticks_per_second > player.coyote_time,
		label + " is evaluated after the ordinary coyote window")
	Input.action_press(&"jump")
	await tick(1)
	Input.action_release(&"jump")
	check(player._crowd_support.is_zero_approx() and not player.has_ground_support(),
		label + " releases before support")
	if cancel_inputs:
		player.release_inputs()
	var saw_capsule := false
	var launch_count := 0
	var was_taking_off := false
	for i in 60:
		await physics_frame
		saw_capsule = saw_capsule or not player._crowd_support.is_zero_approx()
		var taking_off: bool = player._jump_stage == "JumpTakeoff"
		if taking_off and not was_taking_off:
			launch_count += 1
			check(saw_capsule, label + " launches after living capsule contact")
		was_taking_off = taking_off
	check(saw_capsule == (not level_only), label + " reaches the intended support")
	check(launch_count == int(expect_launch), label + " consumes one eligible press and expires otherwise")
	print("PLAYER_BUFFERED_PUSH_OFF ", label, " launches=", launch_count, " saw_capsule=", saw_capsule)
	for zombie in lab.get_node("Zombies").get_children():
		zombie.free()

func prepare_crowd_support(lab, baby := false) -> void:
	await start_crowd_drop(lab, false, 3.0, baby)
	check(await wait_for_crowd_support(lab.player), "Living zombie capsules catch the player above the level floor")

func start_crowd_drop(lab, level_only := false, drop_height := 3.0, baby := false) -> void:
	var player = lab.player
	var group := lab.get_node("Zombies") as Node
	player.scripted_input = true
	player._reset_map_actor_at(Vector3(0.0, 0.03, 0.0))
	await tick(8)
	check(player.drop_for_lab(drop_height), "The push-off fixture drops from real floor support")
	if level_only:
		return
	for x in [-0.42, 0.42]:
		var created: bool = group.spawn(player, Basis.IDENTITY, lab.get_node("CombatEffects"), true, baby)
		check(created, "The push-off fixture has a live capsule")
		if created:
			var zombie := group.get_child(group.get_child_count() - 1) as CharacterBody3D
			zombie.position = Vector3(x * (0.6 if baby else 1.0), 0.0, 0.0)
			zombie.reset_physics_interpolation()
			zombie.set_physics_process(false)

func wait_for_crowd_support(player) -> bool:
	for i in 100:
		if not player._crowd_support.is_zero_approx():
			return true
		await physics_frame
	return false

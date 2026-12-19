extends "res://tests/test_mechanic_lab_step_up.gd"

func run() -> void:
	var lab := LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	lab._set_combat_audio(false)
	await tick(8)
	var player = lab.player
	player.scripted_input = true
	check(player.measured_jump_active, "The Lab uses the measured movement profile")
	var original_hz := Engine.physics_ticks_per_second
	for hz in [30, 60, 120]:
		Engine.physics_ticks_per_second = hz
		await check_arc(lab, hz, false)
		await check_arc(lab, hz, true)
		await check_wall(lab, hz, 2.0, false)
		await check_wall(lab, hz, 2.0, true)
		await check_wall(lab, hz, 3.0, true)
		# Straddle the near and far takeoff timings from the moving arcs.
		# Include glancing approaches with automatic steps disabled.
		for angle in [-20.0, 0.0, 20.0]:
			for distance in [1.17, 1.43]:
				await check_wall(lab, hz, 2.0, true, angle, distance, false)
		await check_ledge(lab, hz, false)
		await check_ledge(lab, hz, true)
		await check_jump_layout(lab, hz)
	Engine.physics_ticks_per_second = original_hz
	print("TWO_BLOCK_JUMP checks=", checks, " failures=", failures)
	lab.free()
	quit(0 if failures.is_empty() else 1)

func check_jump_layout(lab, hz: int) -> void:
	var picker := lab.get_node("HUD/ArenaLayout") as OptionButton
	var arena = lab.get_node("ArenaFixtures")
	var player = lab.player
	player._reset_map_actor_at(Vector3(0, 0.01, 0))
	await tick(8)
	if picker.item_count <= arena.JUMP_LAYOUT or picker.is_item_disabled(arena.JUMP_LAYOUT):
		check(false, "The jump arena is available with the Lab stone tiles")
		return
	picker.select(arena.JUMP_LAYOUT)
	picker.item_selected.emit(arena.JUMP_LAYOUT)
	await tick(2)
	var wall := arena.get_node_or_null("JumpWall/Collision") as CollisionShape3D
	check(wall != null and wall.shape.size == Vector3(6, 2, 1)
		and wall.global_position == Vector3(0, 1, 3.5), "The menu builds a full two-block wall")
	var preset: Dictionary = lab._capture_tuning()
	player.requested_direction = Vector2.DOWN
	player.requested_run = true
	for frame in hz:
		await physics_frame
		if player.position.z >= 1.7:
			break
	var distance: float = 3.0 - player.position.z
	player.requested_jump = true
	await physics_frame
	player.requested_jump = false
	var cleared := false
	for frame in hz:
		await physics_frame
		if player.has_ground_support():
			break
		if player.position.z > 4.0 + player.get_node("BodyCollision").shape.radius:
			cleared = true
	player.requested_direction = Vector2.ZERO
	print("MENU_WALL hz=", hz, " takeoff=", distance, " landing=", player.position)
	check(cleared and player.has_ground_support() and absf(player.position.y) < 0.01,
		"Running from the arena centre clears the far edge before landing")
	check(lab._select_arena_layout(arena.STEP_LAYOUT) and player.auto_step_enabled
		and not arena.has_node("JumpWall"), "Switching back keeps the one-block platform")
	check(lab._apply_tuning(preset) and arena.has_node("JumpWall"), "Reload the jump arena preset")
	await check_wall_input(lab.player, hz)
	check(lab._select_arena_layout(0) and arena.get_child_count() == 0, "Remove all arena obstacles")

func check_wall_input(player, hz: int) -> void:
	# A + S from spawn approaches the wall at a slight angle with the Lab camera.
	# Exercise the input path after preset restore, including a one-tick jump tap.
	player.scripted_input = false
	player._reset_map_actor_at(Vector3(0, 0.01, 0))
	await tick(8)
	Input.action_press("move_left")
	Input.action_press("move_backward")
	for frame in hz:
		await physics_frame
		if player.position.z >= 1.8:
			break
	var distance: float = 3.0 - player.position.z
	check(player.has_ground_support() and distance > 0.9 and distance <= 1.2,
		"Reach the takeoff point on foot with the default camera")
	Input.action_press("jump")
	var crossed := false
	var radius: float = player.get_node("BodyCollision").shape.radius
	for frame in hz:
		await physics_frame
		if frame == 0:
			Input.action_release("jump")
		if player.has_ground_support():
			break
		if player.position.z > 4.0 + radius and absf(player.position.x) < 3.0 - radius:
			crossed = true
	Input.action_release("move_left")
	Input.action_release("move_backward")
	player.scripted_input = true
	print("INPUT_WALL hz=", hz, " takeoff=", distance, " landing=", player.position)
	check(crossed and player.has_ground_support() and absf(player.position.y) < 0.01,
		"A + S and a single jump clear the restored wall without landing on top")

func check_arc(lab, hz: int, ceiling: bool) -> void:
	var player = lab.player
	var roof: StaticBody3D
	if ceiling:
		roof = add_box(lab, Vector3(5, 0.2, 5), Vector3(0, 2.6, 0))
	player._reset_map_actor_at(Vector3(0, 0.01, 0))
	await tick(8)
	var start: float = player.position.y
	var peak := 0.0
	var hit_roof := false
	var flight := 0.0
	player.requested_jump = true
	for frame in range(1, hz + 1):
		await physics_frame
		player.requested_jump = false
		peak = maxf(peak, player.position.y - start)
		hit_roof = hit_roof or player.is_on_ceiling()
		if player.has_ground_support():
			flight = float(frame) / hz
			break
	print("ARC hz=", hz, " ceiling=", ceiling, " rise=", peak, " air=", flight)
	check(flight > 0.0 and absf(player.position.y - start) < 0.01, "Returns to the floor")
	if ceiling:
		check(hit_roof and peak < 1.0, "Takeoff stops at a low ceiling")
		roof.free()
	else:
		check(absf(peak - 2.428) < 0.015, "Matches the measured capsule rise")
		check(absf(flight - 0.531) <= 1.0 / hz, "Matches normal flight time")

func check_wall(lab, hz: int, height: float, run_up: bool, angle := 0.0,
		distance := 1.55, auto_step := true) -> void:
	const HALF_WIDTH := 5.0
	var wall := add_box(lab, Vector3(2 * HALF_WIDTH, height, 1), Vector3(0, height * 0.5, 0.5))
	var player = lab.player
	player._reset_map_actor_at(Vector3(0, 0.01, -4.0 if run_up else -0.36))
	var original_step: bool = player.auto_step_enabled
	player.auto_step_enabled = auto_step
	await tick(8)
	player.requested_direction = Vector2.DOWN.rotated(deg_to_rad(angle))
	player.requested_run = true
	if run_up:
		for i in hz:
			await physics_frame
			if player.position.z >= -distance:
				break
		check(player.velocity.z > 4.0, "Reaches the wall at speed")
	var takeoff: float = -player.position.z
	check(player.has_ground_support() and takeoff > 0.0, "Starts on the near side")
	player.requested_jump = true
	var crossed_in_air := false
	var radius: float = player.get_node("BodyCollision").shape.radius
	for i in hz:
		await physics_frame
		player.requested_jump = false
		if player.has_ground_support():
			break
		if player.position.z > 1.0 + radius and absf(player.position.x) < HALF_WIDTH - radius:
			crossed_in_air = true
	print("WALL hz=", hz, " height=", height, " run=", run_up, " angle=", angle,
		" auto_step=", auto_step, " takeoff=", takeoff, " landing=", player.position)
	check(player.has_ground_support() and absf(player.position.y) < 0.01, "Lands on level terrain")
	if height == 2.0:
		check(crossed_in_air and player.position.z > 1.0 + radius, "Clears both edges in one jump")
	else:
		check(not crossed_in_air and player.position.z <= -radius + 0.01, "Three blocks stop the player")
	player.auto_step_enabled = original_step
	wall.free()

func check_ledge(lab, hz: int, run: bool) -> void:
	# Approach under continuous input. A two-block step must require a
	# deliberate jump, then give solid support on the upper surface.
	var platform := add_box(lab, Vector3(8, 2, 8), Vector3(0, 1, 4))
	var player = lab.player
	player._reset_map_actor_at(Vector3(0, 0.01, -0.6))
	player.auto_step_enabled = true
	await tick(8)
	player.requested_direction = Vector2.DOWN
	player.requested_run = run
	await tick(roundi(hz * 0.25))
	var label := "Ledge %d Hz run=%s " % [hz, run]
	check(player.is_on_floor() and player.position.z < 0.0 and absf(player.position.y) < 0.01,
		label + "no automatic climb")
	player.requested_jump = true
	await physics_frame
	player.requested_jump = false
	check(not player.is_on_floor(), label + "takes off against the wall")
	for frame in hz:
		await physics_frame
		if player.is_on_floor():
			break
	print(label, "landing=", player.position)
	check(player.is_on_floor() and player.position.z > 0.0 and absf(player.position.y - 2.0) < 0.01,
		label + "lands on top")
	player.requested_direction = Vector2.ZERO
	await tick(roundi(hz * 0.25))
	check(player.is_on_floor() and absf(player.position.y - 2.0) < 0.01 and absf(player.velocity.y) < 0.01,
		label + "remains supported after stopping")
	platform.free()

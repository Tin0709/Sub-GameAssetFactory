extends SceneTree

const LAB := preload("res://scenes/dev/MechanicLab.tscn")
var failures: Array[String] = []
var results: Array[Dictionary] = []
var checks := 0

func _initialize() -> void:
	run.call_deferred()

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)
		push_error(message)

func add_box(parent: Node3D, size: Vector3, center: Vector3, layer := 1) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = center
	body.collision_layer = layer
	body.collision_mask = 0
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)
	parent.add_child(body)
	return body

func tick(count: int) -> void:
	for i in count:
		await physics_frame

func traverse(lab, label: String, options: Dictionary) -> void:
	var player = lab.player
	var height: float = options.get("height", 1.0)
	var allow: bool = options.get("should_climb", true)
	var collider := add_box(lab, Vector3(options.get("width", 1.0), height, 1.0),
		Vector3(0, height * 0.5, -2), options.get("layer", 1))
	var ceiling: StaticBody3D
	if options.get("ceiling", false):
		ceiling = add_box(lab, Vector3(3, 0.3, 5), Vector3(0, 2.55, -2))
	player._reset_map_actor_at(options.get("start", Vector3(0, 0.03, 0)))
	player.auto_step_enabled = options.get("enabled", true)
	player.scripted_input = true
	await tick(8)
	check(player.is_on_floor(), label + " starts grounded")
	player.requested_direction = options.get("direction", Vector2.UP)
	player.requested_run = options.get("run", false)
	var highest := 0.0
	var maximum_rise := 0.0
	var maximum_lateral_speed := 0.0
	var airborne := false
	var seen_clips := {}
	var reached := false
	var steps := 0
	var ascent_ticks := 0
	var blocked_ticks := 0
	var hz := Engine.physics_ticks_per_second
	for i in ceili(1.6 * hz):
		var previous: Vector3 = player.position
		var was_stepping: bool = player.smooth_step_active
		await physics_frame
		maximum_rise = maxf(maximum_rise, player.position.y - previous.y)
		highest = maxf(highest, player.position.y)
		if player.smooth_step_active:
			steps += int(not was_stepping)
			if options.has("soften_input"):
				player.requested_direction = player.requested_direction.normalized() * options.soften_input
			ascent_ticks += 1
			maximum_lateral_speed = maxf(maximum_lateral_speed, absf(player.position.x - previous.x) * hz)
			blocked_ticks += int(player.current_speed < 0.01)
		airborne = airborne or player.active_clip.begins_with("Jump")
		seen_clips[player.active_clip] = true
		if player.is_on_floor() and player.position.y > height - 0.015:
			reached = true
			break
	check(reached == allow and steps == int(allow), label + " accepts only valid steps")
	check(highest <= (height + 0.015 if allow else 0.02), label + " has no height overshoot")
	check(maximum_rise <= 6.5 / hz and not airborne, label + " interpolates without entering jump clips")
	if allow:
		check(not seen_clips.has("Idle"), label + " preserves the active gait over the face")
		check(blocked_ticks <= 1, label + " keeps moving horizontally during ascent")
	if options.has("lateral_speed_limit"):
		check(maximum_lateral_speed <= options.lateral_speed_limit,
			label + " preserves travel speed parallel to the riser")
	results.append({"case": label, "highest_m": highest, "max_rise_m": maximum_rise,
		"ascent_ticks": ascent_ticks, "blocked_ticks": blocked_ticks, "reached": reached, "clips": seen_clips.keys(),
		"max_lateral_m_s": maximum_lateral_speed})
	player._reset_map_actor_at(Vector3(0, 0.03, 0))
	collider.free()
	if ceiling != null:
		ceiling.free()
	await tick(2)

func press_key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)

func check_step_lifecycle(lab) -> void:
	var player = lab.player
	var bottom := add_box(lab, Vector3(2, 1, 3), Vector3(0, 0.5, -3))
	var top := add_box(lab, Vector3(2, 1, 1), Vector3(0, 1.5, -3.9))
	player.auto_step_enabled = true
	player.scripted_input = true
	player._reset_map_actor_at(Vector3(0, 0.03, 0))
	await tick(8)
	player.requested_direction = Vector2.UP
	var arrivals: Array[int] = []
	for i in 140:
		await physics_frame
		if player.is_on_floor() and player.position.y > 0.98:
			var level := roundi(player.position.y)
			if level not in arrivals:
				arrivals.append(level)
		if arrivals.size() == 2:
			break
	check(arrivals == [1, 2], "Two individual risers can be climbed in sequence")
	player._reset_map_actor_at(Vector3(0, 0.03, 0))
	await tick(8)
	player.requested_direction = Vector2.UP
	for i in 65:
		await physics_frame
		if player.smooth_step_active and player.position.y > 0.22:
			break
	check(player.smooth_step_active, "Release case starts in the middle of an ascent")
	var release_y: float = player.position.y
	player.requested_direction = Vector2.ZERO
	await tick(2)
	check(not player.smooth_step_active and player.position.y <= release_y + 0.005,
		"Releasing direction stops the upward assist")
	await tick(25)
	check(player.is_on_floor() and player.position.y < 0.005, "Gravity returns the player to the lower floor")
	player._reset_map_actor_at(Vector3(0, 0.03, 0))
	await tick(8)
	player.requested_jump = true
	await tick(1)
	check(player.active_clip == "JumpTakeoff" and not player.smooth_step_active,
		"Jump input on the ground uses the original takeoff")
	player._reset_map_actor_at(Vector3(0, 0.03, 0))
	bottom.free()
	top.free()
	await tick(2)

func check_live_course(lab) -> void:
	var picker: OptionButton = lab.get_node("HUD/ArenaLayout")
	var player = lab.player
	check(picker.item_count == 4 and picker.selected == 0 and not player.auto_step_enabled,
		"Lab opens in the empty arena with auto-step dormant")
	picker.item_selected.emit(3)
	var platform := lab.get_node_or_null("ArenaFixtures/StepPlatform") as StaticBody3D
	check(picker.selected == 3 and platform != null and player.auto_step_enabled,
		"Selecting the public arena enables the trial")
	if platform == null:
		return
	check(is_equal_approx((platform.get_node("Collision").shape as BoxShape3D).size.y, 1.0),
		"Course collision is exactly one block high")
	for key in [KEY_NONE, KEY_SHIFT]:
		lab.reset_player()
		player.scripted_input = false
		await tick(8)
		if key != KEY_NONE:
			press_key(key, true)
		press_key(KEY_W, true)
		var on_platform := false
		var airborne := false
		var camera_tracks_step := false
		for i in 100:
			await physics_frame
			airborne = airborne or player.active_clip.begins_with("Jump")
			camera_tracks_step = camera_tracks_step or (player.smooth_step_active and lab._camera_support_height > 0.1)
			if player.is_on_floor() and player.position.y >= 0.985:
				on_platform = true
				break
		press_key(KEY_W, false)
		if key != KEY_NONE:
			press_key(key, false)
		check(on_platform and not airborne, ("W + Shift" if key != KEY_NONE else "W") + " reaches the platform")
		check(camera_tracks_step, "The camera follows the climb before the player reaches the top")
	lab.reset_player()
	picker.item_selected.emit(0)
	check(picker.selected == 0 and not player.auto_step_enabled
		and lab.get_node_or_null("ArenaFixtures/StepPlatform") == null, "Returning to the empty arena turns off auto-step")

func check_step_surface_feedback(lab) -> void:
	await tick(2)
	if not lab._select_arena_layout(3):
		check(false, "The surface feedback fixture has a stone step")
		return
	var player = lab.player
	var contacts: Array[Dictionary] = []
	var record := func(point: Vector3, landed: bool):
		var ground: Dictionary = lab._player_foot_contact_at(point) if not landed else {}
		contacts.append({"stepping": player.smooth_step_active, "landed": landed,
			"height": player.position.y, "surface": ground.get("surface", "")})
	player.surface_contact.connect(record)
	for direction in [Vector2(-1, -1).normalized(), Vector2.UP]:
		lab.reset_player()
		player._reset_map_actor_at(Vector3(-1.8 - 2.0 * direction.x / -direction.y, 0.03, 0.0))
		player.scripted_input = true
		await tick(8)
		contacts.clear()
		player.requested_direction = direction
		player.requested_run = true
		var reached := false
		var top_ticks := 0
		var peak_step_speed := 0.0
		for i in 90:
			await physics_frame
			if player.smooth_step_active:
				peak_step_speed = maxf(peak_step_speed, player.current_speed)
			if player.is_on_floor() and player.position.y >= 0.985:
				reached = true
				top_ticks += 1
			if top_ticks >= 8:
				break
		check(reached, "The running feedback fixture reaches the one-block platform")
		check(peak_step_speed <= player.run_speed + 0.08,
			"Controlled step-up stays at ground pace (%.3f m/s)" % peak_step_speed)
		check(not contacts.any(func(event): return event.stepping or event.landed),
			"Controlled step-up submits no floating foot contact or jump landing")
		if direction == Vector2.UP:
			check(contacts.any(func(event): return event.height > 0.985 and event.surface == "stone"),
				"An actual plant on top still submits the normal stone footstep")
	player.surface_contact.disconnect(record)
	lab.reset_player()
	lab._select_arena_layout(0)

func step_attack_input(pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = KEY_E
	event.pressed = pressed
	root.push_input(event, true)

func check_step_attack(lab, weapon: int, stop_moving := false, reset := false) -> void:
	await tick(2)
	check(lab._select_arena_layout(3), "The attack fixture uses the public one-block arena")
	lab.reset_player()
	var player = lab.player
	lab._select_weapon(weapon)
	player._reset_map_actor_at(Vector3(-1.8, 0.03, 0.0))
	player.scripted_input = true
	await tick(8)
	var serial: int = player.combo.serial
	player.requested_direction = Vector2.UP
	player.requested_run = true
	for frame in 45:
		await physics_frame
		if player.smooth_step_active and player.position.y > 0.22:
			break
	check(player.smooth_step_active and not player.is_on_floor(), "The attack tap occurs on the riser")
	if stop_moving:
		player.requested_direction = Vector2.ZERO
	step_attack_input(true)
	step_attack_input(false)
	if reset:
		lab.reset_player()
	var attacks_started := 0
	var started_grounded := false
	var attack_height := -1.0
	var air_attack := false
	for frame in 72:
		await physics_frame
		if player.combo.serial > serial and attacks_started == 0:
			attack_height = player.position.y
			started_grounded = player.is_on_floor()
			player.requested_direction = Vector2.ZERO
		attacks_started = player.combo.serial - serial
		air_attack = air_attack or player.active_clip == "AirAttack"
	if reset:
		check(attacks_started == 0, "Reset clears a pending step attack")
	else:
		check(attacks_started == 1 and started_grounded and not air_attack,
			"A tap on the riser starts exactly one ground attack after real support")
		check(attack_height <= 0.015 if stop_moving else attack_height >= 0.985,
			"The queued attack uses the floor reached by the current movement intent")
	print("LAB_STEP_ATTACK weapon=", weapon, " stop=", stop_moving, " reset=", reset,
		" starts=", attacks_started, " grounded=", started_grounded, " height=", attack_height)
	lab.reset_player()
	player._reset_map_actor_at(Vector3(0.0, 0.03, 0.0))
	await tick(2)
	lab._select_arena_layout(0)

func run() -> void:
	var lab := LAB.instantiate()
	root.add_child(lab)
	lab._set_combat_audio(false)
	var player = lab.player
	if not player.primary_ready:
		push_error("The MechanicLab source player is required")
		quit(1)
		return
	if "--step-attack" in OS.get_cmdline_user_args():
		await check_step_attack(lab, lab.Weapon.SABRE)
		await check_step_attack(lab, lab.Weapon.SWORD, true)
		await check_step_attack(lab, lab.Weapon.CROSS_POLLINATOR)
		await check_step_attack(lab, lab.Weapon.SABRE, false, true)
		print("LAB_STEP_ATTACK_DONE failures=", failures)
		lab.free()
		quit(0 if failures.is_empty() else 1)
		return
	for hz in [30, 60, 120]:
		Engine.physics_ticks_per_second = hz
		await traverse(lab, "walk %d Hz" % hz, {})
		await traverse(lab, "run %d Hz" % hz, {"run": true})
		await traverse(lab, "diagonal %d Hz" % hz, {
			"start": Vector3(-0.8, 0.03, -0.7), "direction": Vector2(1, -1).normalized()})
		for side in [-1.0, 1.0]:
			var inward := Vector2(side, -1.0).normalized()
			var corner := Vector3(-side * 0.4, 0.03, -1.5) - Vector3(inward.x, 0, inward.y)
			await traverse(lab, "run into corner (%d) %d Hz" % [side, hz], {
				"start": corner, "direction": inward, "run": true})
	Engine.physics_ticks_per_second = 60
	var inward := Vector2(1, -1).normalized()
	var corner := Vector3(-0.4, 0.03, -1.5) - Vector3(inward.x, 0, inward.y)
	await traverse(lab, "diagonal corner under a low ceiling", {
		"start": corner, "direction": inward, "run": true, "ceiling": true, "should_climb": false})
	await traverse(lab, "diagonal movement out past the corner", {
		"start": Vector3(0.4, 0.03, -1.5) - Vector3(inward.x, 0, inward.y),
		"direction": inward, "run": true, "should_climb": false})
	await traverse(lab, "disabled", {"enabled": false, "should_climb": false})
	await traverse(lab, "over height", {"height": 1.015, "should_climb": false})
	await traverse(lab, "wall", {"height": 2.5, "should_climb": false, "run": true})
	await traverse(lab, "low ceiling", {"ceiling": true, "should_climb": false})
	await traverse(lab, "narrow object", {"width": 0.35, "should_climb": false})
	await traverse(lab, "actor layer", {"layer": 4, "should_climb": false})
	await traverse(lab, "slow analog approach", {
		"start": Vector3(0, 0.03, -1.05), "direction": Vector2.UP * 0.2})
	var shallow_diagonal := Vector2.UP.rotated(deg_to_rad(60.0))
	for hz in [30, 60, 120]:
		Engine.physics_ticks_per_second = hz
		await traverse(lab, "slow diagonal %d Hz" % hz, {
			"width": 4.0, "start": Vector3(-0.55, 0.03, -1.05),
			"direction": shallow_diagonal * 0.20, "lateral_speed_limit": 0.38})
	Engine.physics_ticks_per_second = 60
	await traverse(lab, "lightening the stick during a slow diagonal step", {
		"width": 4.0, "start": Vector3(-0.55, 0.03, -1.05),
		"direction": shallow_diagonal * 0.20, "soften_input": 0.15})
	await traverse(lab, "light directional nudge", {
		"start": Vector3(0, 0.03, -1.05), "direction": Vector2.UP * 0.15, "should_climb": false})
	await check_step_lifecycle(lab)
	player.auto_step_enabled = false
	await check_live_course(lab)
	await check_step_surface_feedback(lab)
	await check_step_attack(lab, lab.Weapon.SABRE)
	print("MECHANIC_LAB_STEP_UP ", JSON.stringify({"checks": checks, "failures": failures, "trials": results}))
	lab.free()
	quit(0 if failures.is_empty() else 1)

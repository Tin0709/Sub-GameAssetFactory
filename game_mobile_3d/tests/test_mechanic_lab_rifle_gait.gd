extends SceneTree
## Measure feet on the live rig. A moving root alone must not pass this check.
var failures: Array[String] = []
var lab
var player

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	if not ok:
		failures.append(label)
		printerr("FAIL ", label)

func ticks(count: int) -> void:
	for i in count:
		await physics_frame

func stride(slot: int, direction: Vector2, running: bool, aim: bool) -> void:
	lab.reset_player()
	player.scripted_input = true
	player.visual.rotation.y = 0.0
	player.hybrid_motion.facing.reset(0.0)
	# Both turn keys hold a steady look vector, independent of camera position.
	player._q = aim
	player._c = aim
	player.requested_direction = direction
	player.requested_run = running
	await ticks(28)
	player.attack(true)
	var label := "%s %s %s" % [lab.FIELD_SET[slot], direction, "run" if running else "walk"]
	var low := INF
	var high := -INF
	var across := 0.0
	var steps := 0
	var planted := [false, false]
	var motion = player.rifle.motion
	player.foot_placement.reset_metrics()
	for i in 42:
		await physics_frame
		if player.rifle.action != "fire" or i < 6:
			continue
		var feet: Array = player.direction_adapter.observe_soles(player.position.y, true)
		var offset: Vector3 = feet[0].center - feet[1].center
		var span := Vector2(offset.x, offset.z)
		low = minf(low, direction.dot(span))
		high = maxf(high, direction.dot(span))
		across = maxf(across, absf(direction.cross(span)))
		for side in 2:
			if player.foot_placement.last.contacts[side]:
				planted[side] = true
		steps += 1
	var stats: Dictionary = player.foot_placement.snapshot()
	print("GAIT ", label, " samples=", steps, " stride=", high-low, " transverse=", across,
		" near_ground=", stats.near_ground_travel_rms_m_s, " contacts=", planted)
	check(steps >= 24 and high-low > (1.8 if running else 1.35), label + " alternating stride")
	check(across < 0.36, label + " follows travel")
	check(planted[0] and planted[1], label + " both supporting feet")
	if aim:
		check(absf(player.visual.rotation.y) < 0.01, label + " independent torso heading")
	if running and direction == Vector2.RIGHT:
		var previous := Vector3.ZERO
		var peak := 0.0
		for step in 16:
			if step == 1:
				player.requested_direction = -direction
			await physics_frame
			var feet: Array = player.direction_adapter.observe_soles(player.position.y, true)
			var span: Vector3 = feet[0].center - feet[1].center
			if step > 0:
				peak = maxf(peak, previous.distance_to(span))
			previous = span
		check(peak < 0.46, label + " smooth reversal")
	player.attack(false)
	player._q = false
	player._c = false
	player.requested_direction = Vector2.ZERO
	await ticks(16)
	check(motion._step_weight == 0.0, label + " release")

func run() -> void:
	lab = preload("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	await ticks(25)
	lab._set_combat_audio(false)
	player = lab.player
	for slot: int in lab.FIELD_SET:
		lab._select_weapon(slot)
		check(lab._equipped_weapon == slot, "equip " + str(slot))
		await stride(slot, Vector2.RIGHT, true, true)
		await stride(slot, Vector2.LEFT, false, true)
		await stride(slot, Vector2.UP, true, true)
		await stride(slot, Vector2(1, 1).normalized(), true, false)
	print("LAB_FIELD_GAIT failures=", failures)
	lab.free()
	quit(int(not failures.is_empty()))

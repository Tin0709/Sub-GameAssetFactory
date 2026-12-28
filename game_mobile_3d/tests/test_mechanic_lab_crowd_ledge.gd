extends "res://tests/test_mechanic_lab_zombie_detour.gd"
## Run headless with --fixed-fps 60 -- --hz=30 (or 60, 120).
## Pair scans are diagnostic work, so don't use this as a frame-time benchmark.
## Add --mixed for 34 babies, 33 adults and 33 Mossy zombies.
## --gate-first starts the corner on a fresh physics clock to vary staggered sight updates.

func run() -> void:
	var yaw := 0.0
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--angle="):
			yaw = deg_to_rad(float(arg.trim_prefix("--angle=")))
		if arg.begins_with("--hz="):
			var rate := int(arg.trim_prefix("--hz="))
			if rate not in [30, 60, 120]:
				quit(2)
				return
			Engine.physics_ticks_per_second = rate
	var gate_first := OS.get_cmdline_user_args().has("--gate-first")
	for gate in [gate_first, not gate_first]:
		await check_escape(gate, yaw)
	if Engine.physics_ticks_per_second == 30:
		await check_glancing_jump()
	for mossy in [false, true]:
		await check_hidden_torso(mossy)
	print("CROWD_LEDGE failures=", failures)
	quit(int(not failures.is_empty()))

func check_hidden_torso(mossy: bool) -> void:
	var lab := LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	lab._set_combat_audio(false)
	var player = lab.player
	player.scripted_input = true
	add_wall(lab, Vector3(0, 1, -5), Vector3(10, 2, 10), 0.0)
	player._reset_map_actor_at(Vector3(0, 0.001, 0.54))
	for frame in 3:
		await physics_frame
	var group := lab.get_node("Zombies")
	if not group.spawn(player, Basis.IDENTITY, lab.get_node("CombatEffects"), true, false, mossy):
		failures.append("Spawn adult ledge chaser")
		lab.free()
		return
	var actor := group.get_child(0) as ZOMBIE
	actor.position = Vector3(0, 2.001, -0.73)
	actor._target_aggressive = true
	actor._last_seen_position = player.position
	var head_only := false
	var landed := false
	for frame in Engine.physics_ticks_per_second * 4:
		await physics_frame
		head_only = head_only or actor._elevated_sight_only
		landed = landed or (actor.is_on_floor() and actor.position.y < 0.05)
		if actor.telegraph_serial > 0:
			break
	print("TORSO mossy=", mossy, " head_only=", head_only, " landed=", landed,
		" position=", actor.position, " attacks=", actor.telegraph_serial)
	if not head_only or not landed or actor.telegraph_serial == 0:
		failures.append("Follow the visible head around the lip before attacking")
	lab.free()

func check_glancing_jump() -> void:
	var lab := LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	lab._set_combat_audio(false)
	var player = lab.player
	player.scripted_input = true
	add_wall(lab, Vector3(0, 1, -6), Vector3(12, 2, 12), 0.0)
	player._reset_map_actor_at(Vector3(0, 0.001, 0.301))
	for frame in 4:
		await physics_frame
	var group := lab.get_node("Zombies")
	for xz in [Vector2(0.243, -0.049), Vector2(-0.472, 0.055)]:
		if not group.spawn(player, Basis.IDENTITY, lab.get_node("CombatEffects"), true, true):
			failures.append("Spawn ledge guards")
			lab.free()
			return
		var actor := group.get_child(-1) as ZOMBIE
		actor.set_physics_process(false)
		actor.position = Vector3(xz.x, 2.0, xz.y)
	await physics_frame
	player.requested_direction = Vector2.LEFT
	player.requested_run = true
	player.requested_jump = true
	await physics_frame
	player.requested_jump = false
	print("GLANCE ", player.position, " ", player.velocity)
	if not player.is_on_wall() or player.velocity.y <= 0.0:
		failures.append("Exercise an actual rising contact at the lip")
	if player.velocity.x > 0.01 or Vector2(player.velocity.x, player.velocity.z).length() > 8.01:
		failures.append("Glancing contact must not reverse or boost horizontal takeoff")
	lab.free()

func check_escape(gate: bool, yaw: float) -> void:
	var mixed := "--mixed" in OS.get_cmdline_user_args()
	var lab := LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	lab._set_combat_audio(false)
	lab.player_health = 10000
	var player = lab.player
	player.scripted_input = true
	var h := Basis(Vector3.UP, yaw)
	var depth := 14.0 if mixed else 12.0
	add_wall(lab, h * Vector3(0, 1, -depth * 0.5), Vector3(12, 2, depth), yaw)
	if gate:
		add_wall(lab, h * Vector3(0.78, 0.7, 0.6), Vector3(0.4, 1.4, 1.2), yaw)
	player._reset_map_actor_at(h * Vector3(0, 2.01, -1.8))
	var group := lab.get_node("Zombies")
	group.set_actions_stuff_animation(true)
	group._skin_rng.seed = 32
	var actors: Array[ZOMBIE] = []
	var hits: Array[int] = []
	var sizes := PackedVector2Array()
	for i in 100:
		var baby := not mixed or i % 3 == 0
		var mossy := mixed and i % 3 == 2
		if not group.spawn(player, Basis.IDENTITY, lab.get_node("CombatEffects"), true, baby, mossy):
			failures.append("Spawn full crowd")
			lab.free()
			return
		var actor := group.get_child(i) as ZOMBIE
		var pitch := Vector2(0.92, 0.92) if mixed else Vector2(0.72, 0.70)
		actor.position = h * Vector3((i % 10 - 4.5) * pitch.x, 2.01, -4.3 - floori(i / 10.0) * pitch.y)
		sizes.append(actor.contact_capsule_dimensions())
		actors.append(actor)
		actor.melee_hit.connect(func(amount): hits.append(amount))
	var hz := Engine.physics_ticks_per_second
	for frame in hz * 3:
		await physics_frame
		if actors[0]._target_aggressive:
			break
	var positions := PackedVector3Array()
	var supported := PackedInt32Array()
	positions.resize(actors.size())
	supported.resize(actors.size())
	var longest := 0
	var overlap_samples := 0
	var ledge_samples := 0
	var display_samples := 0
	var worst := 0.0
	var dropped := false
	player.requested_run = true
	var outward := Vector2(h.z.x, h.z.z)
	player.requested_direction = outward
	for frame in hz * 4:
		await physics_frame
		dropped = dropped or player.position.y < 0.01
		if dropped:
			player.requested_direction = -outward
		elif player.position.dot(h.z) > 0.36:
			player.requested_direction = Vector2.ZERO
		for i in actors.size():
			var actor := actors[i]
			var p := actor.position
			positions[i] = p
			if p.y > 0.16 and actor.is_on_floor() and actor._on_living_support():
				supported[i] += 1
				longest = maxi(longest, supported[i])
			else:
				supported[i] = 0
			for j in i:
				var diff := p - positions[j]
				var diameter := sizes[i].x + sizes[j].x
				if diff.x * diff.x + diff.z * diff.z > (diameter + 0.1) ** 2:
					continue
				if absf(p.y - 2.0) < 0.1 and absf(positions[j].y - 2.0) < 0.1:
					var flat := Vector2(diff.x, diff.z)
					var displayed := flat + actor._ledge_shift - actors[j]._ledge_shift
					if flat.length() < diameter - 0.025:
						ledge_samples += 1
					if displayed.length() < diameter - 0.025:
						display_samples += 1
				# Feet are at the actor origin. Compare the two capsule axes.
				var center_gap := diff.y + (sizes[i].x + sizes[i].y) - (sizes[j].x + sizes[j].y)
				diff.y = maxf(0.0, absf(center_gap) - sizes[i].y - sizes[j].y)
				if diff.length_squared() < (diameter - 0.025) ** 2:
					overlap_samples += 1
					worst = maxf(worst, diameter - diff.length())
	print("LEDGE body=", ledge_samples, " displayed=", display_samples)
	if hz == 30 and ledge_samples >= 20 and display_samples * 2 > ledge_samples:
		failures.append("Reduce visible crowd overlap without moving the collision bodies")
	var origin: Vector3 = player.position
	var peak := 0.0
	player.requested_direction = Vector2(-h.x.x, -h.x.z)
	player.requested_jump = true
	for frame in hz:
		await physics_frame
		player.requested_jump = false
		peak = maxf(peak, player.position.y - origin.y)
	var escape := (origin - (player.position as Vector3)).dot(h.x)
	if peak > 2.50:
		failures.append("A glancing ceiling contact must not amplify takeoff lift")
	print("ESCAPE hz=", hz, " gate=", gate, " samples=", overlap_samples, " penetration=", worst,
		" supported_s=", float(longest) / hz, " hits=", hits.size(), " jump=", peak, " distance=", escape)
	if not dropped or hits.is_empty() or origin.y > 0.05:
		failures.append("Must establish pressure at the foot of the wall")
	if peak < 2.0 or escape < 5.0 or not player.has_ground_support():
		failures.append("Jump clear of the crowd and regain ground within one second")
	if longest > hz:
		failures.append("Chaser stranded on a living support for over a second")
	var first := actors[0]
	var before := first.global_position
	first.add_ledge_shift(Vector2.RIGHT)
	if not is_equal_approx(first._ledge_shift.length(), 0.045) or first.global_position != before:
		failures.append("Keep the capped render correction separate from gameplay")
	group._bow_aim_target = first
	group.present_target_outline(-1, true)
	var outline: MeshInstance3D = group._target_outline
	if outline.get_instance_shader_parameter(&"ledge_shift") != first._ledge_shift:
		failures.append("New outline inherits the displayed position")
	first._clear_ledge_shift()
	first._peer_shift = Vector2(0.01, 0)
	first._previous_peer_shift = first._peer_shift
	first._batch_shift = Vector2(-0.007, 0.003)
	first._batch_tick = Engine.get_physics_frames()
	first._process(0.0)
	var expected := first._batch_shift if group.batched_crowd_step else first._peer_shift
	if outline.get_instance_shader_parameter(&"ledge_shift") != expected or first.global_position != before:
		failures.append("Peer smoothing must move the outline and leave the collider alone")
	first.take_hit(100, Vector3.RIGHT)
	if first._batch_tick >= 0 or first._batch_shift != Vector2.ZERO \
			or first._peer_shift != Vector2.ZERO or first._previous_peer_shift != Vector2.ZERO \
			or outline.get_instance_shader_parameter(&"ledge_shift") != Vector2.ZERO:
		failures.append("A hit clears both interpolated samples and the outline")
	group._bow_aim_target = null
	group.present_target_outline(-1, false)
	if first.health > 0 or first._ledge_shift != Vector2.ZERO:
		failures.append("Clear the render correction before ragdoll handoff")
	lab.free()

extends SceneTree
## Measure actual rotated collider corners during the first half-second of a rocket kill.
## -- --sweep covers 26 starting gaps and the first full second, including the floor seam.
## -- --angled covers four oblique directions, allowing 1.2 s for lateral rolls.

func _initialize():
	run.call_deferred()

func run():
	var lab = load("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	lab._set_combat_audio(false)
	var p = lab.player
	p.scripted_input = true
	for i in 15: await physics_frame
	var menu = lab.get_node("HUD/Weapon")
	menu.select(lab.Weapon.ROCKET_JUMPER)
	menu.item_selected.emit(menu.selected)
	var r = lab._rifle
	var group = lab.get_node("Zombies")
	group._load_baby_assets()
	if not group.prepare_mossy_wave():
		quit(2)
		return
	if not lab._select_arena_layout(4):
		quit(2)
		return
	p._reset_map_actor_at(Vector3(0,0,-2))
	for i in 15: await physics_frame
	var rocket=r.rocket
	group._trial_skin_rng=RandomNumberGenerator.new()
	group._trial_skin_rng.seed=1337
	var failures := 0
	var angled := OS.get_cmdline_user_args().has("--angled")
	var sweep := angled or OS.get_cmdline_user_args().has("--sweep")
	var gaps: Array[float] = [0.05, 0.55, 1.2]
	if angled:
		gaps.clear()
		for idx in 48:
			gaps.append(0.20 + (idx % 12) * 0.10)
	elif sweep:
		gaps.clear()
		for idx in 26:
			gaps.append(idx * 0.05)
	var high_chests := 0
	var ticks := 72 if angled else (60 if sweep else 30)
	for index in gaps.size():
		var gap := gaps[index]
		var angle := deg_to_rad(float([-30, -15, 15, 30][floori(index / 12.0)])) if angled else 0.0
		var origin_offset := Vector3(0.72 * sin(angle), 0.78, -0.72 * cos(angle))
		var victims := []
		for i in 3:
			var at := Vector3((i - 1) * 1.85, 0.002, 3.0 - gap - (0.24 if i == 1 else 0.43))
			group._spawn_at(at, at + Vector3.FORWARD, p, lab.get_node("CombatEffects"), true, i == 1, i == 2)
			var actor = group.get_child(-1)
			actor._play_loop(actor.IDLE)
			actor.health = 1
			actor.corpse_lifetime = 4.0
			victims.append(actor)
		for i in 3: await physics_frame
		for actor in victims:
			var pos: Vector3 = actor.global_position
			rocket.start = p.global_position
			rocket.serial += 1
			rocket.burst(pos + origin_offset, [actor], Vector3.BACK, {actor: pos})
		var moss_contact := false
		var peak := [0.0, 0.0, 0.0]
		var speed := [0.0, 0.0, 0.0]
		var last_height := [0.0, 0.0, 0.0]
		for tick in ticks:
			await physics_frame
			for i in 3:
				var bodies: Dictionary = victims[i].ragdoll.bodies
				if not bodies.has("Head"): continue
				# Resting corpses release their physics bodies before one second.
				last_height[i] = bodies.Chest.global_position.y
				if i == 2 and victims[i]._moss_count == 1 and victims[i]._moss_planes[1].w == -1.0 and victims[i]._moss_floor_active:
					moss_contact = true
				speed[i] = maxf(speed[i], bodies.Chest.linear_velocity.length())
				var shape: CollisionShape3D = bodies.Head.get_child(0)
				var size: Vector3 = shape.shape.size
				var box := AABB(-size * 0.5, size)
				for k in 8:
					var point := shape.global_transform * box.get_endpoint(k)
					if point.y < 2 and absf(point.x) < 3:
						peak[i] = maxf(peak[i], point.z - 3.0)
		if not moss_contact or victims[0]._moss_floor_active or victims[1]._moss_floor_active:
			failures += 1
		failures += check_moss_contacts(victims[2])
		print("gap=", gap, " peak=", peak, " speed=", speed)
		for i in 3:
			if peak[i] > 0.04 or speed[i] < 2.0 or speed[i] > 12.0:
				failures += 1
			if sweep and last_height[i] > 0.8:
				high_chests += 1
				print("High brace at gap ", gap, " angle ", rad_to_deg(angle), " type ", i, " y ", last_height[i])
			victims[i].queue_free()
		await physics_frame
	if sweep:
		failures += high_chests
		print("Chests above 0.8 m after ", ticks, " ticks: ", high_chests, " / ", gaps.size() * 3)
	lab.free()
	print("Rocket head contact failures=", failures)
	quit(int(failures > 0))

func check_moss_contacts(moss) -> int:
	# Probe the actual fixture whitelist and material instance parameters.
	var failures := 0
	moss._update_moss_wall(Vector3(-3.48, 1.3, -4.22))
	var active := 0
	for key in [&"moss_half", &"moss_half_b", &"moss_half_c"]:
		var half_size = moss._mesh.get_instance_shader_parameter(key)
		if half_size is Vector4 and half_size.y > 0.0:
			active += 1
	if active != 3:
		print("corner contacts=", active)
		failures += 1
	moss._update_moss_wall(Vector3(-1.8, 1.3, -3))
	if moss._moss_count != 1 or moss._moss_planes[1].y < 0.5 or moss._moss_planes[1].w != 0.0:
		print("missing step cap")
		failures += 1
	for key in [&"moss_half_b", &"moss_half_c"]:
		if moss._mesh.get_instance_shader_parameter(key) != Vector4.ZERO:
			failures += 1
	moss._update_moss_wall(Vector3(0, 2.3, 3.5))
	if moss._moss_count != 1 or moss._moss_planes[1].y < 1.0 or moss._moss_planes[1].w != 0.0:
		print("missing high cap")
		failures += 1
	var previous := Vector2.ZERO
	for i in 21:
		moss._update_moss_wall(Vector3(0, 2.1 + i * 0.01, 2.7 + i * 0.01))
		var current := Vector2(moss._moss_planes[0].w, moss._moss_planes[1].w)
		if i > 0 and previous.distance_to(current) > 0.08:
			print("face jump ", previous, " -> ", current)
			failures += 1
		previous = current
	moss._update_moss_wall(Vector3(0, 0.4, 0))
	if moss._moss_count != 0 or not moss._moss_floor_active:
		failures += 1
	return failures

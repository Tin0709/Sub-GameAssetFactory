extends SceneTree
## Use the real trigger and collision solver, isolating a constant lateral stride.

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
	var failed := []
	var direct := 0
	# At the edge of lock range the muzzle can still reach a transverse
	# runner. Diagonal strides can leave only splash, or outrun it entirely.
	var edge_cases := [
		[23.95, 0.0, "direct"], [21.0, 30.0, "direct"],
		[23.95, 15.0, "splash"], [23.95, 45.0, "outside"],
		[23.95, 0.0, "manual"], [24.2, 0.0, "unlocked"]]
	var cases := []
	for distance in [5.0, 12.0, 20.0]:
		for kind in ["baby", "mossy", "adult"]:
			cases.append([distance, 0.0, "direct", kind])
	cases.append([12.0, 0.0, "manual", "baby"])
	for edge in edge_cases:
		cases.append(edge + ["baby"])
	var direct_cases := 0
	for trial in 2 * cases.size():
		var scenario: Array = cases[trial / 2]
		var distance: float = scenario[0]
		var angle := deg_to_rad(scenario[1])
		var expected: String = scenario[2]
		var manual := expected == "manual"
		var baby: bool = scenario[3] == "baby"
		var mossy: bool = scenario[3] == "mossy"
		var sign_x := -1.0 if trial % 2 == 0 else 1.0
		direct_cases += int(expected == "direct")
		lab.reset_player()
		p.scripted_input = true
		p.visual.rotation.y = 0.0
		p.hybrid_motion.facing.reset(0.0)
		p._q = manual
		p._c = manual
		for i in 20: await physics_frame
		var at: Vector3 = p.global_position + Vector3(0, 0.002, distance)
		group._spawn_at(at, p.global_position, p, lab.get_node("CombatEffects"), true, baby, mossy)
		var actor = group.get_child(-1)
		actor.set_physics_process(false)
		actor.max_health = 100
		actor.health = 100
		actor._play_loop(actor.IDLE)
		var stride: Vector3 = Vector3(sign_x * cos(angle), 0, sin(angle)) * actor._chase_speed
		actor.global_position = at - stride * (4.0 / Engine.physics_ticks_per_second)
		for j in 4:
			await physics_frame
			move_actor(actor, stride)
		if not actor.is_on_floor() or absf(actor.global_position.x - at.x) > 0.001:
			failed.append([trial, "setup"])
		if (baby and distance == 12.0 and not manual) or expected == "splash":
			# A low post in the predicted lane, then another across the
			# runner's path. Neither blocks the original centre line.
			var source: Vector3 = p.global_position + Vector3.UP * 1.25
			var lead: Vector3 = r.rocket.crossing_point(actor, source)
			if not lead.is_finite():
				failed.append([trial, "clear lane"])
			else:
				var wall := StaticBody3D.new()
				var shape := CollisionShape3D.new()
				var box := BoxShape3D.new()
				box.size = Vector3(0.4, 2.0, 0.4)
				shape.shape = box
				wall.add_child(shape)
				lab.add_child(wall)
				for start in [source, actor.combat_center()]:
					wall.global_position = start.lerp(lead, 0.5)
					await physics_frame
					if r.rocket.crossing_point(actor, source).is_finite():
						failed.append([trial, "covered lead", start])
				wall.queue_free()
				await physics_frame
		p.attack(true)
		await physics_frame
		p.attack(false)
		var rocket = r.rocket
		var heading: Vector3 = rocket.heading
		var yaw_error := rad_to_deg(heading.slide(Vector3.UP).angle_to(r.mount.global_basis.y.slide(Vector3.UP)))
		if not manual and yaw_error > (9.0 if distance < 6.0 else 4.0):
			failed.append([trial, "muzzle yaw", yaw_error])
		var last_tip: Vector3 = rocket.cursor
		var ticks := 0
		var lifetime := ceili(rocket.FLIGHT_RANGE * Engine.physics_ticks_per_second / rocket.FLIGHT_SPEED)
		var previous: Vector3 = actor._live_collision.global_position
		while not rocket.detonated and ticks < lifetime + 2:
			last_tip = rocket.cursor
			previous = actor._live_collision.global_position
			move_actor(actor, stride)
			await physics_frame
			ticks += 1
			if rocket.heading != heading:
				failed.append([trial, "steering"])
				break
		var dims: Vector2 = actor.contact_capsule_dimensions()
		var phase: float = last_tip.distance_to(rocket.cursor) * Engine.physics_ticks_per_second / rocket.FLIGHT_SPEED
		var offset: Vector3 = rocket.cursor - previous.lerp(actor._live_collision.global_position, phase)
		offset.y -= clampf(offset.y, -dims.y, dims.y)
		var error := absf(offset.length() - dims.x)
		var contact: bool = rocket.detonated and actor._hit_index == 1 and error <= 0.002
		print("CROSS ", [trial, distance, stride.x, ticks, heading.x, yaw_error, actor._hit_index, error])
		var flown: float = rocket.start.distance_to(rocket.cursor)
		if not rocket.detonated or flown > rocket.FLIGHT_RANGE + 0.001:
			failed.append([trial, "range", flown])
		if manual or expected == "unlocked":
			if absf(heading.x) > 0.1 or actor._hit_index != 0:
				failed.append([trial, "unexpected assist", heading])
		elif expected in ["splash", "outside"]:
			if contact or absf(flown - rocket.FLIGHT_RANGE) > 0.001 or ticks != lifetime \
					or actor._hit_index != int(expected == "splash"):
				failed.append([trial, expected, ticks, flown, actor._hit_index])
		elif contact:
			if actor.health != 0:
				failed.append([trial, "direct hit on moving 100 HP target", actor.health])
			direct += 1
		else:
			failed.append([trial, "miss"])
		actor.queue_free()
		await physics_frame
	lab.free()
	print("CROSSING ", direct, " / ", direct_cases, " ", failed)
	quit(int(not failed.is_empty()))

func move_actor(actor: CharacterBody3D, stride: Vector3) -> void:
	actor.velocity = stride + Vector3.DOWN * 0.25
	actor.move_and_slide()

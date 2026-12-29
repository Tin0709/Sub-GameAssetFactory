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
	for trial in 20:
		var manual := trial >= 18
		var baby := trial % 3 == 0 or manual
		var mossy := trial % 3 == 1 and not manual
		var sign_x := -1.0 if trial % 2 == 0 else 1.0
		var distance: float = 12.0 if manual else [5.0, 12.0, 20.0][trial / 6]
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
		var stride: Vector3 = Vector3.RIGHT * sign_x * actor._chase_speed
		actor.global_position = at - stride * (4.0 / Engine.physics_ticks_per_second)
		for j in 4:
			await physics_frame
			move_actor(actor, stride)
		if not actor.is_on_floor() or absf(actor.global_position.x - at.x) > 0.001:
			failed.append([trial, "setup"])
		if trial == 9:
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
		var previous: Vector3 = actor._live_collision.global_position
		while not rocket.detonated and ticks < 54:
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
		if manual:
			if heading.x * sign_x > 0.1 or contact: failed.append([trial, "manual steering"])
		elif contact:
			direct += 1
		else:
			failed.append([trial, "miss"])
		actor.queue_free()
		await physics_frame
	lab.free()
	print("CROSSING ", direct, " / 18 ", failed)
	quit(int(not failed.is_empty()))

func move_actor(actor: CharacterBody3D, stride: Vector3) -> void:
	actor.velocity = stride + Vector3.DOWN * 0.25
	actor.move_and_slide()

extends SceneTree
## Fire while the shoulder recovers from a vanished target on the arena step.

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
	if not lab._select_arena_layout(3):
		quit(2)
		return
	var failures := []
	for delay in [1,3,6,9,12,15,16,17,18,21,30,2,10]:
		lab.reset_player()
		p._reset_map_actor_at(Vector3(-1.8,1.002,-2.65))
		p.scripted_input = true
		p.visual.rotation.y=0.
		p.hybrid_motion.facing.reset(0.)
		p._q = true
		p._c = true
		for i in 22: await physics_frame
		var point := Vector3(-1.8,0.002,-1.55)
		group._spawn_at(point,Vector3(-1.8,0.002,-2.65),p,lab.get_node("CombatEffects"),true,true,false)
		var a = group.get_child(-1)
		a._play_loop(a.IDLE)
		a.health=1
		for i in 35: await physics_frame
		a.queue_free()
		var replacement
		if delay == 2:
			var next := Vector3(-1.8,0.002,4.0)
			group._spawn_at(next,Vector3(-1.8,0.002,-2.65),p,lab.get_node("CombatEffects"),true,false,false)
			replacement = group.get_child(-1)
			replacement.set_physics_process(false)
			replacement.max_health = 100
			replacement.health = 100
		var wall: StaticBody3D
		if delay == 10:
			# Below the reticle but directly across the descending projectile.
			wall = StaticBody3D.new()
			var shape := CollisionShape3D.new()
			var box := BoxShape3D.new()
			box.size = Vector3(2.0, 1.8, 0.12)
			shape.shape = box
			wall.add_child(shape)
			lab.add_child(wall)
			wall.global_position = Vector3(-1.8,0.9,-0.40)
		for i in delay: await physics_frame
		var before: Vector3 = r.mount.global_basis.y.normalized()
		p.attack(true)
		await physics_frame
		p.attack(false)
		var axis: Vector3 = r.mount.global_basis.y.normalized()
		var rocket = r.rocket
		var heading: Vector3 = rocket.heading
		var error := rad_to_deg(axis.angle_to(heading))
		var steps := 0
		while not rocket.detonated and steps < 90:
			await physics_frame
			steps += 1
		if not rocket.detonated or r.shots != 1 or r.ammo != 0 or rocket.heading != heading:
			failures.append([delay,"cycle"])
		if before.angle_to(axis) > deg_to_rad(3.0):
			failures.append([delay,"snap"])
		if replacement != null:
			if replacement._hit_index != 1 or rocket.cursor.z < 3.0:
				failures.append([delay,"replacement"])
			replacement.queue_free()
		elif wall != null:
			if not rocket.wall_mode or absf(rocket.cursor.z + 0.46) > 0.01:
				failures.append([delay,"cover"])
			wall.queue_free()
		else:
			if absf(rocket.cursor.y) > 0.01 or not rocket._dust_enabled:
				failures.append([delay,"floor"])
			if delay <= 16 and (axis.y > -0.22 or error > 2.0):
				failures.append([delay,"barrel"])
			if delay >= 21 and rocket.cursor.z < 18.0:
				failures.append([delay,"range"])
		print("LOST ",[delay,snappedf(rad_to_deg(asin(axis.y)),0.1),snappedf(rad_to_deg(asin(heading.y)),0.1),snappedf(error,0.1),steps,rocket.cursor])
	lab.free()
	print("ROCKET_LOSS ",failures)
	quit(int(not failures.is_empty()))

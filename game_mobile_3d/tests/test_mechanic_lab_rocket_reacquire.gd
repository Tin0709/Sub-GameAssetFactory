extends SceneTree
## Swap targets in both directions before the shoulder has settled.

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
	for trial in 40:
		var descending := trial >= 20
		var delay: int = [1,2,4,6,9,12,15,18,24,30][trial % 10]
		var moving := trial % 20 >= 10
		lab.reset_player()
		p._reset_map_actor_at(Vector3(-1.8,1.002,-2.65))
		p.scripted_input = true
		p.visual.rotation.y=0.
		p.hybrid_motion.facing.reset(0.)
		p._q = true
		p._c = true
		for i in 22: await physics_frame
		var point := Vector3(-1.8,0.002,6.0 if descending else -1.55)
		group._spawn_at(point,Vector3(-1.8,0.002,-2.65),p,lab.get_node("CombatEffects"),true,not descending,false)
		var a = group.get_child(-1)
		a._play_loop(a.IDLE)
		if descending: a.set_physics_process(false)
		a.health=1
		for i in 35: await physics_frame
		a.queue_free()
		var next := Vector3(-1.8,0.002,-1.55 if descending else 4.0)
		group._spawn_at(next,Vector3(-1.8,0.002,-2.65),p,lab.get_node("CombatEffects"),true,descending,false)
		var replacement = group.get_child(-1)
		replacement.max_health = 100
		replacement.health = 100
		if moving:
			replacement._play_loop(replacement.IDLE)
			replacement.investigate_shot(p.global_position,Engine.get_physics_frames())
		else:
			replacement.set_physics_process(false)
		for i in delay: await physics_frame
		var prev: Vector3 = r.mount.global_basis.y.normalized()
		p.attack(true)
		await physics_frame
		p.attack(false)
		var rocket = r.rocket
		var heading: Vector3 = rocket.heading
		var axis: Vector3 = r.mount.global_basis.y.normalized()
		var peak := rad_to_deg(axis.angle_to(prev))
		var initial := rad_to_deg(axis.angle_to(heading))
		var errors := []
		var settle := 99
		var hand := 0.0
		var fired: bool = r.shots==1 and r.ammo==0 and not rocket.detonated
		for tick in 26:
			prev=axis
			await physics_frame
			axis=r.mount.global_basis.y.normalized()
			peak=maxf(peak,rad_to_deg(axis.angle_to(prev)))
			var pose: Transform3D=p.visual.global_transform.affine_inverse()*r.mount.global_transform
			for side in ["L","R"]:
				var palm: Vector3=p.skeleton.get_bone_global_pose(p.skeleton.find_bone("J_"+side+"_Hand")).origin
				hand=maxf(hand,palm.distance_to(pose*(r.Rocket.FORE_GRIP if side=="L" else r.Rocket.REAR_GRIP)))
			var error := rad_to_deg(axis.angle_to(heading))
			if error < 10.0 and settle==99: settle=tick+1
			if tick in [2,5,8,11,14,17]: errors.append(snappedf(error,0.1))
		if not fired or not rocket.detonated or heading != rocket.heading or replacement._hit_index != 1:
			failures.append([moving,delay,"shot"])
		if descending:
			if heading.z <= 0.0 or heading.y > -0.8 or rocket.cursor.z < rocket.start.z or rocket.wall_mode:
				failures.append([moving,delay,"backward",heading,rocket.cursor])
			if delay <= 6 and errors[3] > 13.0:
				failures.append([moving,delay,"late dip",errors])
		elif settle > 14:
			failures.append([moving,delay,"late lift",settle])
		if peak > 7.5 or hand > 0.055:
			failures.append([moving,delay,settle,peak,hand])
		print("LANE ",[descending,moving,delay,fired,snappedf(initial,0.1),settle,snappedf(peak,0.1),snappedf(hand,0.001),errors,replacement._hit_index])
		replacement.queue_free()
		await physics_frame
	lab.free()
	print("REACQUIRE ",failures)
	quit(int(not failures.is_empty()))

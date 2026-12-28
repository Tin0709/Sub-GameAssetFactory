extends SceneTree
## Fire from the stone step at live ground pursuers. Distances are initial spawn offsets.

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
	if not lab._select_arena_layout(3):
		quit(2)
		return
	var failures := []
	for kind in ["baby","adult","mossy"]:
		var baby: bool = kind == "baby"
		for dist in [3.0,3.5,4.0,4.5,5.0,6.0,9.0,13.0,17.0]:
			lab.reset_player()
			p._reset_map_actor_at(Vector3(-1.8,1.002,-2.65))
			p.scripted_input = true
			p.visual.rotation.y=0.
			p.hybrid_motion.facing.reset(0.)
			p._q = true
			p._c = true
			for i in 22: await physics_frame
			var point := Vector3(-1.8,0.002,dist-2.65)
			group._spawn_at(point,Vector3(-1.8,0.002,-2.65),p,lab.get_node("CombatEffects"),true,baby,kind=="mossy")
			var a = group.get_child(-1)
			a._play_loop(a.IDLE)
			a.investigate_shot(p.global_position,Engine.get_physics_frames())
			a.max_health = 100
			a.health = 100
			for i in 14: await physics_frame
			var pos: Vector3 = a.global_position
			var vel: Vector3 = a.get_real_velocity()
			p.attack(true)
			await physics_frame
			p.attack(false)
			var rocket = r.rocket
			var heading: Vector3 = rocket.heading
			var axis: Vector3 = r.mount.global_basis.y.normalized()
			var left: Vector3 = p.skeleton.get_bone_global_pose(p.skeleton.find_bone("J_L_Hand")).origin
			var right: Vector3 = p.skeleton.get_bone_global_pose(p.skeleton.find_bone("J_R_Hand")).origin
			var pose: Transform3D=p.visual.global_transform.affine_inverse()*r.mount.global_transform
			var error := axis.angle_to(heading)
			var limit := 13.0 if dist == 3.0 else (8.0 if dist == 3.5 else 5.0)
			if rocket.start.y < 1.18 or rocket.start.z < -2.0 or heading.z < 0.0:
				failures.append([kind,dist,"ledge clearance",rocket.start,heading])
			if error > deg_to_rad(limit):
				failures.append([kind,dist,"barrel angle",rad_to_deg(error)])
			if left.distance_to(pose*r.Rocket.FORE_GRIP) > 0.045 or right.distance_to(pose*r.Rocket.REAR_GRIP) > 0.045:
				failures.append([kind,dist,"grip"])
			var tick := 0
			var prev: Vector3 = a._live_collision.global_position
			while not rocket.detonated and tick<90:
				prev=a._live_collision.global_position
				await physics_frame
				tick+=1
				if rocket.heading != heading:
					failures.append([kind,dist,"steering"])
					break
			var dims: Vector2 = a.contact_capsule_dimensions()
			var diff: Vector3 = rocket.cursor-prev
			diff.y -= clampf(diff.y,-dims.y,dims.y)
			# The contact lies between physics samples. Allow one tick of target travel.
			var tolerance := vel.length() / Engine.physics_ticks_per_second + 0.01
			print("LEDGE ", [kind, dist, pos.z, vel.z, tick, rocket.cursor, a._hit_index, a.health])
			if not rocket.detonated or a._hit_index != 1 or a.health >= 100:
				failures.append([kind,dist,"hit"])
			if dist >= 6.0 and (vel.z > -1.0 or rocket.cursor.y < 0.1 or absf(diff.length()-dims.x) > tolerance):
				failures.append([kind,dist,"intercept"])
			a.queue_free()
			await physics_frame
	lab.free()
	print("DOWNHILL ",failures)
	quit(int(not failures.is_empty()))

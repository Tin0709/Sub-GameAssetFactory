extends SceneTree
## Recover from steep aim without snapping when a target disappears or reload starts.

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
	for scenario in ["manual","kill","leave","release","swap_lane","empty_shot"]:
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
		var last: Vector3 = r.mount.global_basis.y.normalized()
		var last_tip: Vector3 = r.mount.to_global(r.profile.tip)
		var start := rad_to_deg(asin(last.y))
		var max_deg := 0.0
		var peak := 0.0
		var grip := 0.0
		var level := -1
		match scenario:
			"manual","kill": p.attack(true)
			"leave","empty_shot": a.queue_free()
			"release":
				p._q = false
				p._c = false
			"swap_lane": a.global_position += Vector3.RIGHT*2
		for tick in 65:
			if scenario == "manual" and tick == 3: r.begin_reload()
			if scenario == "empty_shot" and tick == 3: p.attack(true)
			await physics_frame
			if tick in [1,4]: p.attack(false)
			var axis: Vector3 = r.mount.global_basis.y.normalized()
			var tip: Vector3 = r.mount.to_global(r.profile.tip)
			var deg := rad_to_deg(axis.angle_to(last))
			var pose: Transform3D=p.visual.global_transform.affine_inverse()*r.mount.global_transform
			var palm: Vector3 = p.skeleton.get_bone_global_pose(p.skeleton.find_bone("J_R_Hand")).origin
			var err := palm.distance_to(pose*r.Rocket.REAR_GRIP)
			grip=maxf(grip,err)
			peak=maxf(peak,last_tip.distance_to(tip))
			max_deg=maxf(max_deg,deg)
			if level<0 and axis.y > -0.1: level=tick
			last=axis
			last_tip=tip
		var fired: bool = scenario in ["kill","manual","empty_shot"]
		if start > -65.0 or level < 0 or level > 32 or max_deg > 6.5 or peak > 0.11 or grip > 0.06:
			failures.append([scenario,"recovery",start,level,max_deg,peak,grip])
		if r.shots != int(fired) or (fired and r.action != "reload"):
			failures.append([scenario,"cycle"])
		if scenario in ["manual","kill"] and is_instance_valid(a) and a.health > 0:
			failures.append([scenario,"no kill"])
		print("RET ",[scenario,start,level,max_deg,peak,grip,r.shots,is_instance_valid(a) and a.health<=0])
		if is_instance_valid(a): a.queue_free()
		await physics_frame
	lab.free()
	print("ROCKET_RECOVERY ",failures)
	quit(int(not failures.is_empty()))

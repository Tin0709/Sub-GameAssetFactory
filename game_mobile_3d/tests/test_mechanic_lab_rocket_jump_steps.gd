extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var lab = load("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	lab._set_combat_audio(false)
	var p = lab.player
	p.scripted_input = true
	for i in 15:
		await physics_frame
	var menu := lab.get_node("HUD/Weapon") as OptionButton
	menu.select(lab.Weapon.ROCKET_JUMPER)
	menu.item_selected.emit(lab.Weapon.ROCKET_JUMPER)
	var r = lab._rifle
	var failures: Array[String] = []
	# Sideways jump while reloading. Each box begins or ends at x = 0.
	var rises := [0.5, 1.0, 2.0, -0.5, -1.0, -2.0]
	var paths: Array[Vector3] = []
	# Signed height, lateral direction, fore/aft direction.
	for direction in [1.0, -1.0]:
		for rise in rises:
			paths.append(Vector3(rise, direction, 0))
	for height in [1.0, 2.0]:
		for slope in [-1.0, 1.0]:
			paths.append(Vector3(height, 1, slope))
	# Opposite lead foot at the stride crossover.
	paths.append(Vector3(2, -1, -1))
	for i in paths.size():
		var rise := paths[i].x
		var direction := paths[i].y
		var travel := Vector2(direction, paths[i].z).normalized()
		var lead := 11 if paths[i].z != 0 and direction < 0 else 8
		var offset := 1.65 if paths[i].z == 0 else 0.47 + (lead - 1) * absf(travel.x) * 8.0 / 60.0
		var height := absf(rise)
		var step := StaticBody3D.new()
		var collision := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(30, height, 40)
		collision.shape = box
		step.add_child(collision)
		step.position = Vector3(signf(rise) * direction * 15, height * 0.5, 0)
		lab.add_child(step)
		lab.reset_player()
		p.global_position = Vector3(-offset * direction, maxf(0, -rise) + 0.02, 0)
		p.reset_physics_interpolation()
		p.scripted_input = true
		p.visual.rotation.y = 0.0
		p.hybrid_motion.facing.reset(0.0)
		p._q = true
		p._c = true
		p.requested_run = true
		p.requested_direction = Vector2.ZERO
		var launch := Vector3.ZERO
		var landing := Vector3.ZERO
		var contact := -1
		var air := 0
		var wall := 0
		var depth := 0.0
		var air_depth := 0.0
		var stalls := 0
		var last := -INF
		for tick in 206:
			if tick in [38, 42]:
				p.attack(tick == 38)
			if tick == 78 - lead:
				p.requested_direction = travel
			p.requested_jump = tick == 78
			await physics_frame
			if tick < 78 - lead or tick > 156:
				continue
			if tick == 77:
				launch = p.global_position
			if p.is_on_wall():
				wall += 1
			if not p._grounded:
				air += 1
			elif air > 0 and contact == -1:
				landing = p.global_position
				contact = tick
				if r.action != "reload":
					failures.append("Not reloading during landing")
			if direction * p.global_position.x <= last + 0.001:
				stalls += 1
			last = direction * p.global_position.x
			for side in 2:
				for pt: Vector3 in p.foot_placement._samples(side).points:
					var overlap := maxf(-pt.y, minf(height - pt.y, pt.x * signf(rise) * direction))
					if p._grounded:
						depth = maxf(depth, overlap)
					else:
						air_depth = maxf(air_depth, overlap)
		print("ROCKET_STEP ", travel, " ", rise, " launch=", launch, " landing=", landing, " contact=", contact,
			" air=", air, " wall=", wall, " stalls=", stalls, " depth=", depth, " airborne=", air_depth, " ammo=", r.ammo, " shots=", r.shots)
		if air < 20 or contact < 0 or landing.x * direction < 0.5 or absf(landing.y - maxf(rise, 0.0)) > 0.01 \
				or stalls > 3 or r.shots != 1 or r.ammo != 1:
			failures.append("Traversal or reload %d" % i)
		if maxf(depth, air_depth) > 0.005:
			failures.append("Boot penetration %d" % i)
		p.requested_direction = Vector2.ZERO
		p._q = false
		p._c = false
		step.free()
		await physics_frame
	print("ROCKET_STEPS failures=", failures)
	lab.free()
	quit(int(not failures.is_empty()))

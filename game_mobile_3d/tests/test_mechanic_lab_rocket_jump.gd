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
	# Jump in the first, middle and last part of reload, or just after firing.
	var takeoffs := [78, 78, 78, 78, 78, 114, 132, 46, 74, 140]
	for j in takeoffs.size():
		lab.reset_player()
		p.scripted_input = true
		p.visual.rotation.y = 0.0
		p.hybrid_motion.facing.reset(0.0)
		p._q = true
		p._c = true
		p.requested_run = j != 1
		p.requested_direction = Vector2.ZERO if j == 0 else Vector2.RIGHT
		var jump: int = takeoffs[j]
		var previous_span := Vector3.ZERO
		var previous_tip := Vector3.ZERO
		var worst_span := 0.0
		var worst_tip := 0.0
		var depth := 0.0
		var airborne := 0
		var landed := -1
		var landed_during_reload := false
		var launch_action := ""
		for tick in 206:
			if tick in [38, 42]:
				p.attack(tick == 38)
			p.requested_jump = tick == jump
			if tick == jump + 17:
				if j == 3:
					p.requested_direction = Vector2.ZERO
				if j == 4:
					p.requested_direction = Vector2.LEFT
			await physics_frame
			if tick < jump - 1:
				continue
			if tick == jump:
				launch_action = r.action
			if not p._grounded:
				airborne += 1
			elif airborne > 0 and landed == -1:
				landed = tick
				landed_during_reload = r.action == "reload"
			if landed != -1 and tick >= landed + 12:
				continue
			var feet: Array = p.direction_adapter.observe_soles(p.position.y, p._grounded)
			var span: Vector3 = feet[0].center - feet[1].center
			var tip: Vector3 = p.visual.to_local(r.mount.to_global(r.profile.tip))
			if tick >= jump:
				worst_span = maxf(worst_span, previous_span.distance_to(span))
				worst_tip = maxf(worst_tip, previous_tip.distance_to(tip))
			if landed >= 0:
				depth = maxf(depth, -minf(feet[0].height, feet[1].height))
			previous_span = span
			previous_tip = tip
		print("ROCKET_LAND ", j, " action=", launch_action, " air=", airborne,
			" span_step=", worst_span, " muzzle_step=", worst_tip, " depth=", depth)
		if airborne < 20 or not landed_during_reload or r.ammo != 1 or r.shots != 1 \
				or launch_action != ("fire" if jump < 74 else "reload"):
			failures.append("Incomplete flight and reload %d" % j)
		if depth > 0.005 or worst_span > 0.5 or worst_tip > 0.10:
			failures.append("Jump continuity or floor penetration %d" % j)
		p.requested_direction = Vector2.ZERO
		p._q = false
		p._c = false
		for i in 24:
			await physics_frame
	print("ROCKET_JUMP failures=", failures)
	lab.free()
	quit(int(not failures.is_empty()))

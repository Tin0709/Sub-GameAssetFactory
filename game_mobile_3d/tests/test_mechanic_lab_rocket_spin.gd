extends SceneTree

const Rocket := preload("res://scripts/mechanic_lab_rocket.gd")

func _initialize():
	run.call_deferred()

func run():
	seed(1234)
	var lab = load("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	lab._set_combat_audio(false)
	lab.player.set_physics_process(false)
	var group = lab.get_node("Zombies")
	group.corpse_lifetime = 7.0
	group._load_baby_assets()
	if not group.prepare_mossy_wave():
		quit(2)
		return
	var rocket := Rocket.new()
	lab.add_child(rocket)
	rocket.setup(group, lab.get_node("CombatAudio"), lab.camera)
	var failures := []
	var rows := []
	for i in 18:
		var pos := Vector3((i % 6 - 2.5)*4.0, 0, (i / 6 - 1)*6.0)
		group._spawn_at(pos, lab.player.global_position, lab.player, lab.get_node("CombatEffects"), true, i%3==1, i%3==2)
		var a = group.get_child(-1)
		a._play_loop(a.IDLE)
		# Keep health identical so even a single point at the edge is lethal.
		a.health = 1
		a.set_physics_process(false)
		rows.append({"a":a, "peak":0.0, "lift":0.0, "spin":0.0, "park":-1, "tilt":0.0})
	for t in 4: await physics_frame
	for i in rows.size():
		var row = rows[i]
		var a = row.a
		var pos: Vector3 = a.global_position
		var distance: float = [0.55,1.45,2.55][i / 6]
		var point := pos - Vector3.RIGHT * distance + Vector3.UP * (0.045 if i%6 < 3 else 0.78)
		rocket.start = point
		rocket.serial = 100000000 + i
		a.set_physics_process(true)
		rocket.burst(point,[a,a],Vector3.RIGHT,{a:pos})
	for t in 300:
		await physics_frame
		for row in rows:
			var a = row.a
			if a._corpse_parked:
				if row.park < 0: row.park = t
				continue
			if not a.ragdoll.running: continue
			var chest = a.ragdoll.bodies.Chest
			if not row.has("start"):
				row.start = chest.global_position
				row.spin = chest.angular_velocity.z
			var movement: Vector3 = chest.global_position - row.start
			row.peak = maxf(row.peak,movement.x)
			row.lift = maxf(row.lift,movement.y)
			if not row.has("down") and absf(a._corpse_axis().normalized().y) < 0.4:
				row.down = t
			if t == 6:
				row.tilt = absf(a._corpse_axis().normalized().y)
	for i in rows.size():
		var r = rows[i]
		print("SPIN %d kick %.3f rot %.3f axis %.3f x %.3f y %.3f park %d down %d" % [i,r.a.blast_velocity.x,r.spin,r.tilt,r.peak,r.lift,r.park,r.get("down",-1)])
		if r.a._hit_index != 1 or r.a.health != 0 or r.park < 0 or r.get("down", 999) > 48:
			failures.append("contact or settling %d" % i)
		if i < 6:
			var mid = rows[i + 6]
			var edge = rows[i + 12]
			if absf(r.spin) < 6.0 or absf(mid.spin) >= absf(r.spin) or absf(edge.spin) >= absf(mid.spin) \
					or absf(edge.spin) > absf(r.spin) * 0.70:
				failures.append("angular falloff %d" % i)
			if i < 3 and r.lift <= rows[i + 3].lift + 0.15:
				failures.append("ground lift %d" % i)
	print("ROCKET_SPIN ", failures)
	lab.free()
	quit(int(not failures.is_empty()))

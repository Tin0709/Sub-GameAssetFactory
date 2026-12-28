extends SceneTree
## Measure actual rotated collider corners during the first half-second of a rocket kill.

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
	for gap in [0.05, 0.55, 1.2]:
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
			rocket.burst(pos + Vector3(0, 0.78, -0.72), [actor], Vector3.BACK, {actor: pos})
		var moss_contact := false
		var peak := [0.0, 0.0, 0.0]
		var speed := [0.0, 0.0, 0.0]
		for tick in 30:
			await physics_frame
			for i in 3:
				var bodies: Dictionary = victims[i].ragdoll.bodies
				if not bodies.has("Head"): continue
				if i == 2 and victims[i]._moss_normal == Vector2(0, -1) and victims[i]._moss_floor_active:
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
		print("gap=", gap, " peak=", peak, " speed=", speed)
		for i in 3:
			if peak[i] > 0.04 or speed[i] < 2.0 or speed[i] > 12.0:
				failures += 1
			victims[i].queue_free()
		await physics_frame
	lab.free()
	print("Rocket head contact failures=", failures)
	quit(int(failures > 0))

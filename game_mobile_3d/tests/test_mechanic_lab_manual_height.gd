extends "res://tests/test_mechanic_lab_zombie_detour.gd"

func run() -> void:
	var lab = LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	lab._set_combat_audio(false)
	var p = lab.player
	p.scripted_input = true
	var group = lab.get_node("Zombies")
	group._load_baby_assets()
	for frame in 15:
		await physics_frame
	var trials := 0
	for slot in lab.FIELD_SET:
		lab._select_weapon(slot)
		if lab._equipped_weapon != slot:
			failures.append("Missing weapon %s" % slot)
			continue
		var rifle = p.rifle
		for scenario in ["front", "cursor", "off_axis", "wall", "adult", "close", "pursuit"]:
			lab.reset_player()
			p.visual.rotation.y = 0.0
			p.hybrid_motion.facing.reset(0.0)
			var heading := Vector3.BACK
			if scenario == "cursor":
				p._right = true
				for frame in 5:
					await physics_frame
				heading = (p.aim_point - p.global_position).slide(Vector3.UP).normalized()
			var distance := 3.0
			if scenario == "close":
				distance = 1.0
			elif scenario == "pursuit":
				distance = 5.0
			var point: Vector3 = p.global_position + heading * distance
			if scenario == "off_axis":
				point.x += 1.1
			var wall: PhysicsBody3D
			if scenario == "wall":
				wall = add_wall(lab, p.global_position + Vector3(0, 1.0, 1.8), Vector3(3, 2, 0.2), 0.0)
			group._spawn_at(point, p.global_position, p, lab.get_node("CombatEffects"), true, scenario != "adult")
			var target = group.get_child(-1)
			if scenario == "pursuit":
				target._play_loop(ZOMBIE.IDLE)
				target.investigate_shot(p.global_position, Engine.get_physics_frames())
			else:
				target.set_physics_process(false)
			target.max_health = 100
			target.health = 100
			for frame in 3:
				await physics_frame
			if scenario != "cursor":
				p._q = true
				p._c = true
			await physics_frame
			if scenario == "pursuit" and target.velocity.dot(heading) >= -1.0:
				failures.append("%s target not approaching" % rifle._selected)
			trials += 1
			p.attack(true)
			for frame in 6:
				await physics_frame
				if rifle.shots > 0:
					break
			p.attack(false)
			if rifle.shots != 1 or not p.combat_requested:
				failures.append("%s %s missing manual shot" % [rifle._selected, scenario])
			if scenario == "cursor" and (not p.has_aim_point or heading.dot((p.aim_point - p.global_position).normalized()) < 0.999):
				failures.append("cursor projection %s vs %s" % [p.aim_point, point])
			p._right = false
			p._q = false
			p._c = false
			var should_hit: bool = scenario in ["front", "cursor", "adult", "close", "pursuit"]
			if (target.health < 100) != should_hit or target._hit_index != int(should_hit):
				failures.append("%s %s hp=%s" % [rifle._selected, scenario, target.health])
			target.free()
			if wall:
				wall.free()
			await physics_frame
	lab.free()
	print("FIELD_MANUAL_HEIGHT trials=", trials, " failures=", failures)
	quit(int(not failures.is_empty()))

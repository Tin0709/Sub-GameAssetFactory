extends "res://tests/test_mechanic_lab_ranged_aim.gd"

func run() -> void:
	var lab = Lab.instantiate()
	root.add_child(lab)
	current_scene = lab
	lab._set_combat_audio(false)
	await ticks(12)
	var p = lab.player
	var group = lab.get_node("Zombies")
	group._load_baby_assets()
	var trials := 0
	for mode in ["crossbow", "bow", "charged"]:
		var slot = lab.Weapon.CROSS_POLLINATOR if mode == "crossbow" else lab.Weapon.BOW
		lab.reset_player()
		var picker := lab.get_node("HUD/Weapon") as OptionButton
		picker.select(slot)
		picker.item_selected.emit(slot)
		var weapon = lab._crossbow if mode == "crossbow" else lab._bow
		if weapon == null or lab._equipped_weapon != slot:
			check(false, "equip "+mode)
			continue
		var origins: Array[Vector3] = []
		var record := func(point): origins.append(point)
		weapon.shot_fired.connect(record)
		var held := ceili(Engine.physics_ticks_per_second * (Bow.CHARGE_TIME + 0.1)) if mode == "charged" else 2
		for scenario in ["front", "close", "cursor", "off_axis", "wall", "adult", "pursuit", "far", "behind_adult", "overhang", "close_wall"]:
			lab.reset_player()
			await ticks(12)
			var heading := Vector3.BACK
			if scenario == "cursor":
				p._right = true
				await ticks(5)
				heading = (p.aim_point - p.global_position).slide(Vector3.UP).normalized()
			else:
				key(KEY_Q, true)
				key(KEY_C, true)
				p.visual.rotation.y = 0.0
				p.hybrid_motion.facing.reset(0.0)
			var point: Vector3 = p.global_position + heading * (1.0 if scenario == "close" else 3.0)
			if scenario in ["overhang", "close_wall"]:
				point = p.global_position + heading * (0.85 if scenario == "close_wall" else 0.65)
			if scenario == "far":
				point = p.global_position + heading * 7.25
			if scenario == "off_axis":
				point.x += 1.2
			var wall: StaticBody3D
			if scenario in ["wall", "close_wall"]:
				wall = StaticBody3D.new()
				var collision := CollisionShape3D.new()
				collision.shape = BoxShape3D.new()
				collision.shape.size = Vector3(3, 2, 0.04 if scenario == "close_wall" else 0.2)
				wall.add_child(collision)
				lab.add_child(wall)
				wall.position = p.global_position + Vector3(0, 1, 0.54 if scenario == "close_wall" else 1.7)
				# The post must not move the shooter out of the fixture.
				p.add_collision_exception_with(wall)
			if scenario == "pursuit":
				point += heading * (2.5 + held * 8.5 / Engine.physics_ticks_per_second)
			var guard
			if scenario == "behind_adult":
				group._spawn_at(p.global_position + heading * 1.8, p.global_position, p, lab.get_node("CombatEffects"), true)
				guard = group.get_child(-1)
				guard.set_physics_process(false)
				guard.max_health = 100
				guard.health = 100
			group._spawn_at(point, p.global_position, p, lab.get_node("CombatEffects"), true, scenario != "adult")
			var target = group.get_child(-1)
			target.health = 100
			target.max_health = 100
			if scenario == "pursuit":
				target._play_loop(target.IDLE)
				target.investigate_shot(p.global_position, Engine.get_physics_frames())
			else:
				target.set_physics_process(false)
			await ticks(3)
			origins.clear()
			trials += 1
			var label := "%s %s" % [mode, scenario]
			check(p.combat_requested and p.has_aim_point == (scenario == "cursor"), label+" manual")
			if scenario == "pursuit":
				check(target.velocity.dot(heading) < -1.0, label+" approaching")
			await fire(held)
			await ticks(15)
			print(label," muzzle=",origins," hp=",target.health," player=",p.global_position)
			var damage := 8 if mode == "crossbow" else (54 if mode == "charged" else 18)
			var expected := 0 if scenario in ["wall", "close_wall", "off_axis", "behind_adult"] else damage
			if guard:
				check(guard.health == 100 - damage, label+" first hit")
				guard.free()
			check(origins.size() == 1 and target.health == 100 - expected, label)
			key(KEY_Q, false)
			key(KEY_C, false)
			p._right = false
			target.free()
			if wall:
				p.remove_collision_exception_with(wall)
				wall.free()
			await ticks(2)
		weapon.shot_fired.disconnect(record)
	lab.free()
	print("ARROW_HEIGHT trials=",trials," failures=",failures)
	quit(int(not failures.is_empty()))

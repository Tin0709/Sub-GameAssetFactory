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
	for i in 15:
		await physics_frame
	var trials := 0
	for slot in [lab.Weapon.BOW, lab.Weapon.CROSS_POLLINATOR] + lab.FIELD_SET.keys():
		lab.reset_player()
		var menu := lab.get_node("HUD/Weapon") as OptionButton
		menu.select(slot)
		menu.item_selected.emit(slot)
		if lab._equipped_weapon != slot:
			failures.append("FIXTURE equip %s" % slot)
			continue
		var label := str(menu.get_item_text(slot))
		var passed := 0
		var cases := [
			[-2.0, "open"], [-1.0, "open"], [-0.5, "open"],
			[0.5, "open"], [1.0, "open"], [2.0, "open"],
			[-2.0, "wall"], [2.0, "wall"], [-2.0, "side"], [2.0, "side"],
		]
		for scenario in cases:
			var elevation: float = scenario[0]
			var kind: String = scenario[1]
			for baby in [false, true]:
				lab.reset_player()
				var high := maxf(0.0, -elevation)
				var height := absf(elevation)
				var z := 0.0 if elevation < 0 else 6.0
				var platform := add_wall(lab, Vector3(0, height / 2.0, z), Vector3(3, height, 1.2), 0.0)
				p._reset_map_actor_at(Vector3(0, high + 0.03, 0))
				var pos := Vector3(0, maxf(elevation, 0.0), 6)
				var cover: PhysicsBody3D
				if kind == "side":
					pos.x += 1.1
				elif kind == "wall":
					cover = add_wall(lab, Vector3(0, 2.0, 3), Vector3(4, 4, 0.2), 0.0)
				group._spawn_at(pos, p.global_position, p, lab.get_node("CombatEffects"), true, baby)
				var a = group.get_child(-1)
				a.set_physics_process(false)
				a.health = 100
				a.max_health = 100
				p._q = true
				p._c = true
				for i in 12:
					await physics_frame
				if not p.is_on_floor() or absf(p.global_position.y - high) > 0.01 or not p.combat_requested:
					failures.append("FIXTURE %s player %s" % [label, p.global_position])
				trials += 1
				if kind != "open":
					var start: Vector3 = p.global_position + Vector3.UP * 1.25
					if group.manual_elevation_point(p.global_position, start, Vector3.BACK, 7.5).is_finite():
						failures.append(label + " pitch changed for " + kind)
				p.attack(true)
				for i in 2:
					await physics_frame
				p.attack(false)
				for i in 32:
					await physics_frame
				var expected_hits := 3 if slot == lab.Weapon.MOSS else 1
				if kind != "open":
					expected_hits = 0
				if (a.health < 100) == (expected_hits > 0) and a._hit_index == expected_hits:
					passed += 1
				else:
					failures.append("%s %s height=%s baby=%s hp=%s" % [label, kind, elevation, baby, a.health])
				a.free()
				platform.free()
				if cover:
					cover.free()
				await physics_frame
		print("SCORE ", label," ",passed,"/",cases.size() * 2)
	lab.free()
	print("SUMMARY ",trials," failed=",failures.size())
	for message in failures:
		print("MISS ",message)
	quit(int(not failures.is_empty()))

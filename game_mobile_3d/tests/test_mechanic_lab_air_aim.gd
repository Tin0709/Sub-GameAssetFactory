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
		var label := menu.get_item_text(slot)
		var projectile = lab._bow if slot == lab.Weapon.BOW else (lab._crossbow if slot == lab.Weapon.CROSS_POLLINATOR else null)
		var heights: Array[float] = []
		var on_release := func(_pos): heights.append(p.global_position.y)
		if projectile:
			projectile.shot_fired.connect(on_release)
		for phase in [7, 16, 27]:
			for baby in [false, true]:
				lab.reset_player()
				p._reset_map_actor_at(Vector3.UP * 0.03)
				group._spawn_at(Vector3(0, 0, 5), p.global_position, p, lab.get_node("CombatEffects"), true, baby)
				var a = group.get_child(-1)
				a.set_physics_process(false)
				a.health = 100
				a.max_health = 100
				p._q = true
				p._c = true
				for i in 12:
					await physics_frame
				heights.clear()
				var trigger: int = phase - (6 if slot == lab.Weapon.BOW else 1)
				var peak := 0.0
				var hits := 0
				for frame in 50:
					p.requested_jump = frame == 0
					if frame == trigger:
						p.attack(true)
					if frame == trigger + 2:
						p.attack(false)
					await physics_frame
					peak = maxf(peak, p.global_position.y)
					if not projectile and p.rifle.shots > heights.size():
						heights.append(p.global_position.y)
					hits = a._hit_index
				trials += 1
				var expected := 3 if slot == lab.Weapon.MOSS else 1
				var info := "%s phase=%d baby=%s release=%s hits=%d" % [label, phase, baby, heights, hits]
				if peak < 2.4 or not p.is_on_floor() or heights.size() != expected or not p.combat_requested:
					failures.append("FIXTURE "+info+" peak="+str(peak))
				elif hits != expected or a.health == 100:
					failures.append("MISS "+info)
				print("SHOT ",info)
				a.free()
				await physics_frame
		if projectile:
			projectile.shot_fired.disconnect(on_release)
	lab.free()
	print("SUMMARY ",trials," failed=",failures.size())
	for message in failures:
		print(message)
	quit(int(not failures.is_empty()))

extends SceneTree

var failures := []
var impacts := 0

func _initialize():
	run.call_deferred()

func check(ok: bool, label: String):
	if not ok:
		failures.append(label)

func on_voice(key: StringName):
	if key == &"rifle_Rocket Jumper_impact":
		impacts += 1

func select(menu: OptionButton, index: int):
	menu.select(index)
	menu.item_selected.emit(index)
	check(menu.selected == index, "selection %d" % index)

func run():
	if AudioServer.get_driver_name() != "Dummy":
		quit(2)
		return
	var baseline := []
	var scene = load("res://scenes/dev/MechanicLab.tscn")
	for weapon in ["", "SABRE", "COPPER"]:
		var lab = scene.instantiate()
		var switch: int = lab.Weapon.get(weapon, -1)
		check(weapon.is_empty() or switch >= 0, weapon)
		root.add_child(lab)
		current_scene = lab
		var p = lab.player
		p.scripted_input = true
		lab._set_combat_audio(true)
		lab._combat_audio.weapon_voice_started.connect(on_voice)
		impacts = 0
		for i in 15: await physics_frame
		var menu = lab.get_node("HUD/Weapon")
		select(menu, lab.Weapon.ROCKET_JUMPER)
		var group = lab.get_node("Zombies")
		group._spawn_at(p.global_position + Vector3.BACK * 8, p.global_position, p, lab.get_node("CombatEffects"), true, false, false)
		var target = group.get_child(-1)
		target._play_loop(target.IDLE)
		target.set_physics_process(false)
		target.max_health = 100
		target.health = 100
		p._q = true
		p._c = true
		for i in 24: await physics_frame
		var r = lab._rifle
		var rocket = r.rocket
		check(r.fx == null, "launcher starts without field batches")
		p.attack(true)
		for i in 4: await physics_frame
		p.attack(false)
		p._q = false
		p._c = false
		check(r.ammo == 0 and not rocket.detonated, "launch")
		if switch >= 0:
			select(menu, switch)
			check((r.fx != null) == (switch == lab.Weapon.COPPER), "allocate only for Copper")
		var rows = lab.get_node("HUD/ImpactFxPanel/Rows")
		rows.get_node("RibbonOpacity/Slider").value = 0
		for i in 3: await physics_frame
		check(rocket.stream.visible_instance_count == 1, "live trail %d" % switch)
		var ticks := 0
		while not rocket.detonated and ticks < 40:
			await physics_frame
			ticks += 1
		var result := [ticks, target.health, target._hit_index, rocket.cursor, target._knockback]
		print("SWAP ", switch, " ", result)
		if switch == -1:
			baseline = result
		check(result == baseline and target.health < 100 and target._hit_index == 1, "impact %d" % switch)
		check(rocket.fx.is_visible_in_tree() and rocket.ring.visible, "blast")
		rows.get_node("SlamOpacity/Slider").value = 0
		for i in 2: await physics_frame
		check(not rocket.ring.visible, "live ring %d" % switch)
		for i in 42: await physics_frame
		check(impacts == 1 and target._hit_index == 1, "single impact %d sound %d" % [switch, impacts])
		check(not rocket.is_physics_processing(), "cleanup")
		if switch >= 0:
			select(menu, lab.Weapon.ROCKET_JUMPER)
			check(r.ammo == 0, "empty on return")
			for i in 112: await physics_frame
			check(r.ammo == 1 and r.reload_time < 0, "reload")
		if weapon.is_empty():
			# The arena can change between launcher setup and the first cartridge shot.
			check(lab._select_arena_layout(1), "add cover before field setup")
			select(menu, lab.Weapon.COPPER)
			var pool = r.fx
			check(pool != null and not pool._arena_bounds.is_empty() and
				pool._arena_bounds == lab.get_node("ArenaFixtures").active_bounds(), "lazy pool inherits cover")
			select(menu, lab.Weapon.ROCKET_JUMPER)
			check(lab._select_arena_layout(0), "clear cover while launcher selected")
			select(menu, lab.Weapon.FLINT)
			check(r.fx == pool and pool._arena_bounds.is_empty(), "shared pool follows cover changes")
			var before: int = r.ammo
			p.attack(true)
			for i in 4: await physics_frame
			p.attack(false)
			check(r.ammo == before - 1 and pool._pulse.visible, "first cartridge shot after launcher")
		lab._set_combat_audio(false)
		lab.free()
		await process_frame
	# Dummy playback is mixed in wall time even under --fixed-fps.
	var deadline := Time.get_ticks_msec() + 180
	while Time.get_ticks_msec() < deadline:
		OS.delay_msec(10)
		await process_frame
	print("SWAP failures ", failures)
	quit(int(not failures.is_empty()))

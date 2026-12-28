extends SceneTree
## A blast against stone must lose only the blocked component of the push.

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
	var failures := 0
	for angled in [false, true]:
		var radial := Vector3(0.6, 0, 0.8) if angled else Vector3.BACK
		for i in 3:
			var at := Vector3(0, 0.002, 2.95 - (0.24 if i == 1 else 0.43))
			group._spawn_at(at, at + Vector3.FORWARD, p, lab.get_node("CombatEffects"), true, i == 1, i == 2)
			var actor = group.get_child(-1)
			actor._play_loop(actor.IDLE)
			actor.max_health = 100
			actor.health = 100
			for j in 3: await physics_frame
			var pos: Vector3 = actor.global_position
			rocket.start = p.global_position
			rocket.serial += 1
			rocket.burst(pos + Vector3.UP * 0.78 - radial * 0.72, [actor], radial, {actor: pos})
			var contact := false
			for tick in 15:
				var before: Vector3 = actor._knockback
				var decay: float = actor._knockback_deceleration
				await physics_frame
				if not actor.is_on_wall(): continue
				contact = true
				var expected := before.x * (1.0 - decay / (Engine.physics_ticks_per_second * before.length()))
				var remaining: Vector3 = actor._knockback
				print("wall ", [angled, i, tick, expected, remaining])
				if before.z < 0.1 or absf(remaining.z) > 0.01 or absf(remaining.x - expected) > 0.01:
					failures += 1
				if angled and (expected < 0.1 or absf(actor._knockback_deceleration / remaining.length() - decay / (before.length() - decay / Engine.physics_ticks_per_second)) > 0.01):
					failures += 1
				break
			if not contact: failures += 1
			actor.queue_free()
			await physics_frame
	lab.free()
	print("Rocket wall push failures=", failures)
	quit(int(failures > 0))

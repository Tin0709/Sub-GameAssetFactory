extends "res://tests/test_mechanic_lab_zombie_detour.gd"

# Isolate attack cadence from crowd routing. One stationary target, three clear lanes.
func run() -> void:
	for hz in [30, 60, 120]:
		Engine.physics_ticks_per_second = hz
		for actions in [true, false]:
			await check_cadence(hz, actions)
	print("ATTACK_CADENCE failures=", failures)
	quit(int(not failures.is_empty()))

func check_cadence(hz: int, actions: bool) -> void:
	var lab = LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	lab._set_combat_audio(false)
	lab.player_health = 10000
	var player = lab.player
	player.scripted_input = true
	player._reset_map_actor_at(Vector3.ZERO)
	var group = lab.get_node("Zombies")
	group.set_actions_stuff_animation(actions)
	var hits := [[], [], []]
	var starts := [[], [], []]
	for i in 3:
		group.spawn(player, Basis.IDENTITY, lab.get_node("CombatEffects"), true, i == 0, i == 2)
		var actor = group.get_child(i)
		actor.position = Vector3(0, 0.001, 0.95 if i == 0 else 1.25).rotated(Vector3.UP, TAU * i / 3.0)
		actor.look_at(Vector3(0, 0.001, 0), Vector3.UP, true)
		actor.melee_hit.connect(func(_amount): hits[i].append(Engine.get_physics_frames()))
	for tick in hz * 9:
		await physics_frame
		for i in 3:
			if group.get_child(i).telegraph_serial > starts[i].size():
				starts[i].append(Engine.get_physics_frames())
	for i in 3:
		var label := "%d Hz ACT=%s %s" % [hz, actions, ["baby", "adult", "mossy"][i]]
		var period := 1.01 if i == 0 else 1.54
		var contact := 0.60 if i == 0 else 0.375
		if starts[i].size() != (9 if i == 0 else 6) or hits[i].size() > starts[i].size():
			failures.append(label + " unexpected attack count")
			continue
		for j in starts[i].size():
			var start: int = starts[i][j]
			if j > 0 and absf(start - starts[i][j - 1] - period * hz) > 1.1:
				failures.append(label + " cadence drift")
			# The last swing can still be in windup at the sampling boundary.
			if j >= hits[i].size():
				if Engine.get_physics_frames() - start > contact * hz + 2:
					failures.append(label + " missing contact")
			elif absf(hits[i][j] - start - contact * hz) > 2:
				failures.append(label + " mistimed contact")
	lab.free()

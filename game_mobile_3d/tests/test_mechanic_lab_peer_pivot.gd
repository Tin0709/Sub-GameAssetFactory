extends SceneTree
## Trigger the final step of a crowd flank on the real actor, including
## facing, movement solver and animation clock. Compare an ordinary chase.
var failures := []

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	seed(1234)
	for actions in [false, true]:
		await exercise(actions)
	print("PEER_PIVOT failures ", failures)
	quit(int(not failures.is_empty()))

func exercise(actions: bool) -> void:
	var lab = load("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	lab._set_combat_audio(false)
	lab.player.set_physics_process(false)
	var group = lab.get_node("Zombies")
	group.set_actions_stuff_animation(actions)
	group._load_baby_assets()
	if not group.prepare_mossy_wave():
		failures.append("missing Mossy assets")
		lab.free()
		return
	var base: Vector3 = lab.player.global_position
	for kind in 3:
		var at := base + Vector3.BACK * 9.0
		group._spawn_at(at, base, lab.player, lab.get_node("CombatEffects"), true, kind == 1, kind == 2)
		var actor = group.get_child(-1)
		actor._play_loop(actor.IDLE)
		actor.investigate_shot(base, Engine.get_physics_frames())
		for i in 8: await physics_frame
		for angle in [180.0, -140.0, 50.0, 0.0, -180.0]:
			# Leave sight on the final flank step. The last known position
			# stays straight ahead even as the player moves to the side.
			var lost: bool = angle == -180.0
			if lost:
				lab.player.global_position = base + Vector3.RIGHT * 32.0
			actor.rotation.y = PI + deg_to_rad(angle)
			actor._peer_flank = angle != 0.0
			actor._chase_detour = actor.global_position if actor._peer_flank else Vector3.INF
			actor._chase_detour_time = 0.5
			var speeds := PackedFloat32Array()
			var phase: float = actor.animation.current_animation_position
			var clock_steps := 0
			var abrupt := 0.0
			for tick in 9:
				await physics_frame
				if lost and (actor._target_visible or not actor._target_aggressive or absf(actor.get_real_velocity().x) > 0.005):
					failures.append(["last sighting", actions, kind, tick])
				var speed: float = -actor.get_real_velocity().z / actor._chase_speed
				if tick > 0:
					abrupt = maxf(abrupt, absf(speed - speeds[-1]))
				speeds.append(speed)
				var now: float = actor.animation.current_animation_position
				if actor.animation.current_animation in actor.WALK_STEP_NOTIFIES and not is_equal_approx(phase, now):
					clock_steps += 1
				phase = now
			print("PIVOT ", [actions, kind, angle, speeds, clock_steps, abrupt])
			if speeds[-1] < 0.99 or speeds[0] < 0.10 or abrupt > 0.40 or clock_steps < 8:
				failures.append(["stride", actions, kind, angle])
			if (absf(angle) > 120 and speeds[0] > 0.24) or (absf(angle) < 60 and speeds[0] < 0.99):
				failures.append(["turn", actions, kind, angle])
		lab.player.global_position = base
		actor.queue_free()
		await physics_frame
	lab.free()

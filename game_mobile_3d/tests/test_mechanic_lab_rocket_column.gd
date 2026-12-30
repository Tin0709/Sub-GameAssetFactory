extends SceneTree
## Contact response after a real Rocket Jumper shot into a column of survivors.
## Run with 60 Hz physics, --fixed-fps 30, 60 or 120 and --audio-driver Dummy.
var failures := []
var reference: Array[Vector3] = []

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	for order in [[0,1,2], [0,2,1], [1,0,2], [1,2,0], [2,0,1], [2,1,0]]:
		await exercise(order)
	await check_pairs()
	print("ROCKET_COLUMN failures ", failures)
	quit(int(not failures.is_empty()))

func exercise(order: Array) -> void:
	seed(1234)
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
	p.visual.rotation.y = 0.0
	p.hybrid_motion.facing.reset(0.0)
	p._q = true
	p._c = true
	var group = lab.get_node("Zombies")
	if not group.prepare_mossy_wave():
		failures.append("missing Mossy assets")
		lab.free()
		return
	for i in 25: await physics_frame
	var actors := [null, null, null]
	var base: Vector3 = p.global_position
	for index: int in order:
		var at := base + Vector3.BACK * (8.0 + index * 0.93)
		group._spawn_at(at, base, p, lab.get_node("CombatEffects"), false, false, index == 1)
		var a = group.get_child(-1)
		# The front actor must survive the 105-point direct hit for the
		# solver to transfer momentum down the column.
		if index == 0:
			a.max_health = 106
			a.health = 106
		a._play_loop(a.IDLE)
		a.investigate_shot(base, Engine.get_physics_frames())
		actors[index] = a
	var hit := -1
	var start := Vector3.ZERO
	var peak := Vector3.ZERO
	var gap := INF
	var budget := 0.0
	var end := Vector3.ZERO
	var deviation := 0.0
	var clock_error := 0.0
	var planted_ticks := 0
	var false_starts := 0
	var resumed := false
	for f in 115:
		if f == 10 or f == 13:
			p.attack(f == 10)
		await physics_frame
		if hit < 0:
			if not lab._rifle.rocket.detonated:
				continue
			hit = f
			for i in 3:
				var a = actors[i]
				start[i] = a.global_position.z
				budget += a._knockback.length_squared() / (2.0 * a._knockback_deceleration)
		for i in 3:
			var a = actors[i]
			end[i] = a.global_position.z - start[i]
			# Poise waits two seconds after the hit. Losing or doubling an
			# actor step changes this timer even when its capsule is blocked.
			var expected: float = a.POISE_RECOVERY_DELAY - float(f-hit) / Engine.physics_ticks_per_second
			clock_error = maxf(clock_error, absf(a._poise_recovery_wait - expected))
			if f - hit < 24:
				peak[i] = maxf(peak[i], end[i])
				if i > 0:
					var prev = actors[i-1]
					gap = minf(gap, a.global_position.distance_to(prev.global_position) - a._live_capsule.radius - prev._live_capsule.radius)
		var rear = actors[2]
		if not resumed and rear._gait_requested and rear._knockback_control_left <= 0.0 and rear._knockback == Vector3.ZERO:
			if rear.is_on_wall() and rear.get_real_velocity().length_squared() < 0.0001:
				planted_ticks += 1
				if rear.animation.current_animation in rear.WALK_STEP_NOTIFIES:
					false_starts += 1
			elif rear.get_real_velocity().length_squared() > 0.25:
				resumed = true
				if rear.animation.current_animation not in rear.WALK_STEP_NOTIFIES:
					failures.append(["late gait", order])
		if f - hit < 24:
			if reference.size() == f - hit:
				reference.append(end)
			else:
				deviation = maxf(deviation, end.distance_to(reference[f - hit]))
	print("COLUMN ", [order, hit, peak, gap, budget, end, deviation, clock_error])
	print("REAR ", [order, planted_ticks, false_starts, resumed])
	if planted_ticks < 1 or false_starts > 0 or not resumed:
		failures.append(["rear gait", order, planted_ticks, false_starts, resumed])
	if hit < 0 or gap < -0.002 or peak.x + peak.y + peak.z > budget + 0.03:
		failures.append(["impact or excess travel", order])
	if deviation > 0.002 or clock_error > 0.0001 or not group._blast_order.is_empty():
		failures.append(["order or actor clock", order, deviation, clock_error])
	for i in 3:
		var a = actors[i]
		if a.health != [1, 57, 46][i] or a._hit_index != 1:
			failures.append(["damage", order, i, a.health, a._hit_index])
		if peak[i] < 0.42 or end[i] > peak[i] - 0.40 or not a._knockback.is_zero_approx() or a._knockback_control_left > 0.0:
			failures.append(["shove or pursuit", order, i])
	lab.free()

## Edge of a blast with default HP, including a peer outside the blast set.
func check_pairs() -> void:
	seed(444)
	var lab = load("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	lab._set_combat_audio(false)
	lab.player.set_physics_process(false)
	var group = lab.get_node("Zombies")
	group._load_baby_assets()
	if not group.prepare_mossy_wave() or not lab._select_arena_layout(4):
		failures.append("missing wall fixture")
		lab.free()
		return
	lab.player._reset_map_actor_at(Vector3(0, 0, -3))
	for t in 10: await physics_frame
	var rocket = preload("res://scripts/mechanic_lab_rocket.gd").new()
	lab.add_child(rocket)
	rocket.setup(group, lab.get_node("CombatAudio"), lab.camera)
	var base: Vector3 = lab.player.global_position
	for wall in [false, true]:
		for mossy in [false, true]:
			for both in [false, true]:
				var actors := []
				var feet := {}
				var distance := 1.71 if mossy else 1.90
				var spacing := 0.69 if mossy else 0.51
				for j in 2:
					var pos := Vector3(0, 0.002, (2.62 if wall else -0.05) - (1-j) * spacing)
					group._spawn_at(pos, base, lab.player, lab.get_node("CombatEffects"), true, j == 1 or not mossy, j == 0 and mossy)
					var a = group.get_child(-1)
					a._play_loop(a.IDLE)
					a.set_physics_process(false)
					actors.append(a)
				for i in 3: await physics_frame
				for a in actors:
					feet[a] = a.global_position
					a.set_physics_process(true)
					a.investigate_shot(base, Engine.get_physics_frames())
				rocket.start = base
				rocket.serial += 1
				var origin: Vector3 = feet[actors[0]] - Vector3.BACK * distance + Vector3.UP * 0.3
				rocket.burst(origin, actors if both else [actors[0]], Vector3.BACK, feet)
				var rear = actors[1]
				var last: float = rear._knockback.z
				var moved := 0.0
				var transferred := false
				for t in 29:
					await physics_frame
					moved = maxf(moved, rear.global_position.z - feet[rear].z)
					if rear._knockback.z > last + 0.03:
						transferred = true
					last = rear._knockback.z
				print("PAIR ", [wall, mossy, both, moved, transferred])
				if transferred != both or (both and moved < 0.05) or (wall and moved > 0.141) \
						or rear.health != (7 if both else 8) or actors[0].health != (2 if mossy else 1) \
						or not rear._knockback.is_zero_approx() or not actors[0]._knockback.is_zero_approx():
					failures.append(["pair", wall, mossy, both, moved])
				for a in actors: a.queue_free()
				await physics_frame
	lab.free()

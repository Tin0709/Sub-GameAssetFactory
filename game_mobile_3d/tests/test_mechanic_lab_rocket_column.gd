extends SceneTree
## Contact response after a real Rocket Jumper shot into a column of survivors.
## Run with 60 Hz physics, --fixed-fps 30, 60 or 120 and --audio-driver Dummy.
var failures := []

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	for reverse in [false, true]:
		await exercise(reverse)
	print("ROCKET_COLUMN failures ", failures)
	quit(int(not failures.is_empty()))

func exercise(reverse: bool) -> void:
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
	var actors := []
	var base: Vector3 = p.global_position
	for j in 3:
		var index := 2 - j if reverse else j
		var at := base + Vector3.BACK * (8.0 + index * 0.93)
		group._spawn_at(at, base, p, lab.get_node("CombatEffects"), false, false, index == 1)
		var a = group.get_child(-1)
		a._play_loop(a.IDLE)
		a.investigate_shot(base, Engine.get_physics_frames())
		actors.append(a)
	if reverse:
		actors.reverse()
	var hit := -1
	var start := Vector3.ZERO
	var peak := Vector3.ZERO
	var gap := INF
	var budget := 0.0
	var end := Vector3.ZERO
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
			if f - hit < 24:
				peak[i] = maxf(peak[i], end[i])
				if i > 0:
					var prev = actors[i-1]
					gap = minf(gap, a.global_position.distance_to(prev.global_position) - a._live_capsule.radius - prev._live_capsule.radius)
	print("COLUMN ", [reverse, hit, peak, gap, budget, end])
	if hit < 0 or gap < -0.045 or peak.x + peak.y + peak.z > budget + 0.03:
		failures.append(["impact or excess travel", reverse])
	for i in 3:
		var a = actors[i]
		if a.health != [19, 57, 46][i] or a._hit_index != 1:
			failures.append(["damage", reverse, i, a.health, a._hit_index])
		if peak[i] < 0.42 or end[i] > peak[i] - 0.40 or not a._knockback.is_zero_approx() or a._knockback_control_left > 0.0:
			failures.append(["shove or pursuit", reverse, i])
	lab.free()

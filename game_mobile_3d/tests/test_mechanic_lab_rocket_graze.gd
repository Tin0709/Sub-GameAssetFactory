extends SceneTree
## A grazing blast against pursuit must not interrupt a living stride.
const Rocket := preload("res://scripts/mechanic_lab_rocket.gd")
var failures := []

func _initialize():
	run.call_deferred()

func run():
	for use_actions in [false, true]:
		await exercise(use_actions, false)
		await exercise(use_actions, true)
	print("GRAZE failures ", failures)
	quit(int(not failures.is_empty()))

func exercise(use_actions: bool, short_lock: bool):
	seed(1234)
	var lab = load("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	lab._set_combat_audio(false)
	lab.player.set_physics_process(false)
	var group = lab.get_node("Zombies")
	group.set_actions_stuff_animation(use_actions)
	group._load_baby_assets()
	if not group.prepare_mossy_wave():
		quit(2)
		return
	var rocket := Rocket.new()
	lab.add_child(rocket)
	rocket.setup(group, lab.get_node("CombatAudio"), lab.camera)
	var base: Vector3 = lab.player.global_position
	var actors := []
	var distances := [2.35,2.40,2.45,2.50,2.55,2.59]
	if short_lock:
		distances = [2.21,2.22,2.23,2.24,2.25,2.27,2.29,2.30,2.33]
	var count := distances.size() * 3
	for i in count:
		var dir := Vector3.RIGHT.rotated(Vector3.UP, TAU*i/count)
		group._spawn_at(base+dir*10.0, base, lab.player, lab.get_node("CombatEffects"), true, i%3==1, i%3==2)
		var actor = group.get_child(-1)
		actor._play_loop(actor.IDLE)
		actor.investigate_shot(base, Engine.get_physics_frames())
		actor.max_health = 100
		actor.health = 100
		actors.append(actor)
	for i in 20: await physics_frame
	var cases := []
	for i in actors.size():
		var a = actors[i]
		var pos: Vector3 = a.global_position
		var motion: Vector3 = a.get_real_velocity().slide(Vector3.UP)
		if motion.length() < 0.1:
			failures.append("no pursuit %d" % i)
		var along := motion.normalized()
		var radial := -along
		var distance: float = distances[i / 3]
		var gait: StringName = a.animation.current_animation
		rocket.start = base
		rocket.serial = 100000000 + i
		rocket.burst(pos-radial*distance+Vector3.UP*0.3, [a,a], radial, {a:pos})
		var push: Vector3 = a._knockback
		var slip: float = push.dot(along) * push.length() / (2.0 * a._knockback_deceleration)
		cases.append({"pos":pos, "along":along, "dist":distance, "speed":motion.length(),
			"slow":0, "idle":0, "lock":a._knockback_control_left, "slip":slip,
			"previous":0.0, "peak":0.0, "phase":a.animation.current_animation_position, "held":0})
		if a.animation.current_animation != gait or gait not in a.WALK_STEP_NOTIFIES:
			failures.append("gait %d %s %s" % [i,gait,a.animation.current_animation])
		var damage := maxi(1, roundi(32.0 * (1.0 - smoothstep(0.0, Rocket.R, distance))))
		if a._hit_index != 1 or a.health != 100 - damage:
			failures.append("contact %d" % i)
	for tick in 24:
		await physics_frame
		for i in actors.size():
			var a = actors[i]
			var row = cases[i]
			# Exclude the sudden impact itself. A graze must not snap back
			# to a full sprint or hold a running pose through the recovery.
			var speed: float = a.get_real_velocity().dot(row.along)
			if tick > 0:
				row.peak = maxf(row.peak, absf(speed - row.previous))
			row.previous = speed
			var phase: float = a.animation.current_animation_position
			row.held += int(phase == row.phase and absf(speed) > 0.2)
			row.phase = phase
			row.slow += int(a.get_real_velocity().length() < 0.2)
			row.idle += int(a._living_state(a.animation.current_animation) == a.IDLE)
	for i in actors.size():
		var a = actors[i]
		var row = cases[i]
		var travel: float = (a.global_position - row.pos).dot(row.along)
		var interrupted: bool = row.slow > 1 or row.lock >= 0.13 if short_lock else row.slow > 0 or row.lock > 0.0
		var expected: float = row.speed * (24.0 / Engine.physics_ticks_per_second - row.lock) + row.slip
		if row.peak > 0.25 * row.speed or row.held > 0 or absf(travel - expected) > 0.001:
			failures.append(["recovery", use_actions, i, row.peak, row.held, travel - expected])
		if row.idle or interrupted or travel < row.speed * (0.34 - row.lock) or not a._knockback.is_zero_approx():
			failures.append("stride %d" % i)
		print("GRAZE %d %.2f hp%d v%.2f slow%d idle%d lock%.3f moved%.3f" % [i,row.dist,100-a.health,row.speed,row.slow,row.idle,row.lock,travel])
	lab.free()
	await process_frame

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
	for i in 18:
		var dir := Vector3.RIGHT.rotated(Vector3.UP, TAU*i/18.0)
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
		var distance: float = [2.35,2.40,2.45,2.50,2.55,2.59][i / 3]
		if short_lock:
			distance = [2.23,2.25,2.27,2.29,2.30,2.33][i / 3]
		var gait: StringName = a.animation.current_animation
		rocket.start = base
		rocket.serial = 100000000 + i
		rocket.burst(pos-radial*distance+Vector3.UP*0.3, [a,a], radial, {a:pos})
		cases.append({"pos":pos, "along":along, "dist":distance, "speed":motion.length(), "slow":0, "idle":0, "lock":a._knockback_control_left})
		if a.animation.current_animation != gait or gait not in a.WALK_STEP_NOTIFIES:
			failures.append("gait %d %s %s" % [i,gait,a.animation.current_animation])
		if a._hit_index != 1 or a.health != (98 if short_lock else 99):
			failures.append("contact %d" % i)
	for tick in 24:
		await physics_frame
		for i in actors.size():
			var a = actors[i]
			var row = cases[i]
			row.slow += int(a.get_real_velocity().length() < 0.2)
			row.idle += int(a._living_state(a.animation.current_animation) == a.IDLE)
	for i in actors.size():
		var a = actors[i]
		var row = cases[i]
		var travel: float = (a.global_position - row.pos).dot(row.along)
		var interrupted: bool = row.slow > 1 or row.lock >= 0.13 if short_lock else row.slow > 0 or row.lock > 0.0
		if row.idle or interrupted or travel < row.speed * (0.34 - row.lock) or not a._knockback.is_zero_approx():
			failures.append("stride %d" % i)
		print("GRAZE %d %.2f hp%d v%.2f slow%d idle%d lock%.3f moved%.3f" % [i,row.dist,100-a.health,row.speed,row.slow,row.idle,row.lock,travel])
	lab.free()
	await process_frame

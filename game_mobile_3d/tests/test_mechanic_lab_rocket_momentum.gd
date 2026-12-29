extends SceneTree
## Exercise actual pursuit and the same blast from different directions.
const Rocket := preload("res://scripts/mechanic_lab_rocket.gd")
var failures := []

func _initialize():
	run.call_deferred()

func run():
	for distance in [0.72, 1.95, 2.35]:
		await exercise(distance)
	print("MOM failures ", failures)
	quit(int(not failures.is_empty()))

func exercise(distance: float):
	seed(1234)
	var lab = load("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	lab._set_combat_audio(false)
	lab.player.set_physics_process(false)
	var group = lab.get_node("Zombies")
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
		if i >= 9:
			actor.health = 1
		else:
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
		var radial := along.rotated(Vector3.UP, float((i / 3) % 3)*PI/2.0)
		rocket.start = base
		rocket.serial = 100000000 + i
		rocket.burst(pos-radial*distance+Vector3.UP*0.3, [a,a], radial, {a:pos})
		cases.append([pos, along, radial, motion.length(), a._knockback])
		if a._hit_index != 1 or (a.health > 0) != (i < 9):
			failures.append("contact %d" % i)
	for i in 22: await physics_frame
	for i in actors.size():
		var a = actors[i]
		var row = cases[i]
		var along: Vector3 = row[1]
		var radial: Vector3 = row[2]
		if i < 9:
			var travel: Vector3 = a.global_position - row[0]
			var exposure := 1.0 - smoothstep(0.0, Rocket.R, distance)
			var push := 1.6 * exposure * (1.0 + 0.38 * smoothstep(0.15, 0.80, exposure))
			if a.is_baby:
				push *= a.BABY_DEATH_LAUNCH_SCALE ** 2
			if distance == 2.35:
				# Pursuit can steer during a graze. Check the radial contribution
				# before steering, then ensure the stride actually continued.
				var slip: Vector3 = row[4] * 0.13 * 0.5
				if slip.distance_to(radial * push) > 0.002 or travel.dot(along) < row[3] * 0.30 or not a._knockback.is_zero_approx():
					failures.append("graze %d" % i)
				continue
			var drift := travel - radial * push
			print("MOM live ", i, " distance ",distance, " speed ", row[3], " displacement ", travel.dot(radial), " carry ", drift.dot(along))
			if drift.dot(along) <= 0.005 or drift.length() > minf(push*0.26, 0.33) \
					or drift.slide(along).length() > 0.002 or not a._knockback.is_zero_approx():
				failures.append("drift %d" % i)
		else:
			var inherited := Vector3.ZERO
			var mass := 0.0
			for part in a.ragdoll.inherited:
				var m: float = a.ragdoll.bodies[part].mass
				mass += m
				inherited += a.ragdoll.inherited[part].linear*m
			var carry := inherited.dot(along)/maxf(mass,0.001)
			print("MOM lethal ", i, " speed ", row[3], " inherited ", carry)
			if not a.ragdoll.running or carry < 0.1 or carry > 3.01:
				failures.append("inherit %d" % i)
	lab.free()
	await process_frame

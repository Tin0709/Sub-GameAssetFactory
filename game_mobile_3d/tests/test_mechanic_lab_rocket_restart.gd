extends SceneTree
## After a real blast, measure the planted foot and first pursuit steps at 60 Hz.
const Rocket := preload("res://scripts/mechanic_lab_rocket.gd")
var failures := []

func _initialize():
	run.call_deferred()

func run():
	for variant in 3:
		await exercise(false, variant)
	await exercise(true, 0)
	print("RECOVERY failures ", failures)
	quit(int(not failures.is_empty()))

func exercise(use_actions: bool, variant: int):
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
	for i in 12:
		var dir := Vector3.RIGHT.rotated(Vector3.UP, TAU*i/12.0)
		group._spawn_at(base+dir*11.0, base, lab.player, lab.get_node("CombatEffects"), true, i%3==1, i%3==2)
		var actor = group.get_child(-1)
		if not use_actions and not actor.is_baby:
			actor._walk_clip = actor.WALK_CLIPS[variant]
		actor._play_loop(actor.IDLE)
		actor.investigate_shot(base, Engine.get_physics_frames())
		actor.max_health = 100
		actor.health = 100
		actors.append(actor)
	for i in 20: await physics_frame

	var rows := []
	for i in actors.size():
		var actor = actors[i]
		var pos: Vector3 = actor.global_position
		var radial := (pos - base).slide(Vector3.UP).normalized()
		var distance: float = [0.72, 1.7, 1.95, 2.12][i / 3]
		rocket.start = base
		rocket.serial = 100000000 + i
		rocket.burst(pos - radial * distance + Vector3.UP * 0.3, [actor], radial, {actor:pos})
		var staggered: bool = actor._living_state(actor.animation.current_animation) == actor.STAGGER
		var wait: float = actor.STAGGER_DURATION if staggered else actor._knockback_control_left
		rows.append({"start":-1, "wait":wait, "speed":0.0, "peak":0.0, "feet":feet(actor),
			"slip":0.0, "first":0.0, "phase":0.0, "full":-1, "heading":-radial})
		if actor._hit_index != 1 or actor.health <= 0 or wait < actor.LIVING_LOOP_BLEND:
			failures.append(["setup", use_actions, i])
	for tick in 54:
		await physics_frame
		for i in actors.size():
			var a = actors[i]
			var row = rows[i]
			var soles := feet(a)
			var forward: float = a.get_real_velocity().dot(row.heading)
			if row.start < 0 and a.animation.current_animation in a.WALK_STEP_NOTIFIES and a._gait_requested:
				row.start = tick
			if row.start >= 0 and tick < row.start + 10:
				if tick < row.start + 3:
					var leg := 0 if row.feet[0].y < row.feet[1].y else 1
					var shift: Vector3 = soles[leg] - row.feet[leg]
					row.slip += absf(shift.dot(row.heading))
					row.first += forward / Engine.physics_ticks_per_second
				row.peak = maxf(row.peak, absf(forward - row.speed))
				row.speed = forward
				row.phase = a.animation.current_animation_position
				if row.full < 0 and forward >= a._chase_speed * 0.99:
					row.full = tick - row.start
			row.feet = soles
	for i in actors.size():
		var row = rows[i]
		var a = actors[i]
		print("RESUME ", [use_actions, variant, i, row.start, row.full, row.peak, row.first, row.slip, row.phase])
		if row.start < 0 or absf(row.start - row.wait * Engine.physics_ticks_per_second) > 1.1 \
				or row.peak > a._chase_speed * 0.36 or row.full < 2 or row.full > 8 \
				or row.first > a._chase_speed * 0.024 or row.phase <= 0.0 \
				or row.slip > (0.14 if a.is_baby else 0.09):
			failures.append(["resume", use_actions, variant, i])
	lab.free()
	await process_frame

# Horizontal displacement of the lower foot socket is a sliding proxy.
func feet(actor) -> Array[Vector3]:
	var rig: Skeleton3D = actor.ragdoll.skeleton
	var result: Array[Vector3] = []
	for side in ["J_L_", "J_R_"]:
		var bone := rig.find_bone(side + ("Leg" if actor.is_baby else "Foot"))
		var pose := rig.global_transform * rig.get_bone_global_pose(bone)
		result.append(pose * Vector3(0, 0, 0.375) if actor.is_baby else pose.origin)
	return result

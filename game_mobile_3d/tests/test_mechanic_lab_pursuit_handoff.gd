extends "res://tests/test_mechanic_lab_zombie_detour.gd"

enum Motion { PURSUIT, REST, PATROL, STOP }

# Same motion and fatal hit with a continuous view, a camera reveal just
# before the hit, and an offscreen batch that finished on the hit tick.
func run() -> void:
	var lab := LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	lab._set_combat_audio(false)
	lab.player.set_physics_process(false)
	for i in 8:
		await physics_frame
	lab.set_process(false)
	for actions in [false, true]:
		lab.get_node("Zombies").set_actions_stuff_animation(actions)
		for baby in [false, true]:
			for trial in [[Motion.PURSUIT, 3], [Motion.PURSUIT, 40], [Motion.REST, 19],
					[Motion.PATROL, 1], [Motion.PATROL, 33], [Motion.STOP, 1], [Motion.STOP, 19]]:
				var motion: Motion = trial[0]
				var ticks: int = trial[1]
				var reference := await replay(lab, baby, ticks, -1, motion)
				for age in [3, 0]:
					var other := await replay(lab, baby, ticks, age, motion)
					var peak := Vector3.ZERO
					for key in reference.launch:
						var a: Dictionary = reference.launch[key]
						var b: Dictionary = other.launch[key]
						peak.x = maxf(peak.x, a.linear.distance_to(b.linear))
						peak.y = maxf(peak.y, a.angular.distance_to(b.angular))
					for i in reference.flight.size():
						peak.z = maxf(peak.z, reference.flight[i].distance_to(other.flight[i]))
					var label := "%s actions=%s baby=%s ticks=%d age=%d" % [Motion.keys()[motion], actions, baby, ticks, age]
					print("LAB_PURSUIT_HANDOFF ", label, " peak_mps_radps_m=", peak)
					if reference.cues != other.cues:
						failures.append("Zoom changed step positions or cue timing " + label)
					if motion == Motion.PATROL and ticks == 33 and reference.cues.is_empty():
						failures.append("Patrol must cross a foot contact " + label)
					if reference.launch.is_empty() or peak.x > 0.001 or peak.y > 0.002 or peak.z > 0.005:
						failures.append("Zoom changed inherited motion or flight " + label)
	lab.free()
	await physics_frame
	print("LAB_PURSUIT_HANDOFF_END failures=", failures)
	quit(int(not failures.is_empty()))

func replay(lab: Node3D, baby: bool, ticks: int, age: int, motion: Motion) -> Dictionary:
	var group := lab.get_node("Zombies")
	var camera: Camera3D = lab.camera
	var start := camera.global_position
	var origin: Vector3 = lab.player.global_position
	var heading := camera.global_basis.x.slide(Vector3.UP).normalized()
	camera.size = 30.0 if age < 0 else 4.5
	var distance := (13.5 if baby else 8.75) if motion == Motion.PURSUIT else 24.0
	var point := origin - heading * distance + Vector3.UP * 0.02
	# Same walk variant, seed and launch spin in all trials.
	group._spawn_serial = 0
	group._spawn_at(point, origin, lab.player, lab.get_node("CombatEffects"), true, baby)
	var actor := group.get_child(0) as ZOMBIE
	actor.rotation.y = atan2(heading.x, heading.z)
	var hz := Engine.physics_ticks_per_second
	var stride := maxi(1, roundi(hz / ZOMBIE.LAB_BACKGROUND_POSE_HZ))
	var step := Vector3.ZERO
	if motion == Motion.PURSUIT:
		for i in 6:
			await physics_frame
		actor._target_aggressive = true
		actor._target_visible = true
		actor._last_seen_position = origin
		actor._play_gait()
		step = heading * actor._chase_speed / float(hz)
	else:
		actor._roam_wait = 20.0
		actor.animation.play(actor._living_clip(ZOMBIE.IDLE), 0.0)
		actor.animation.advance(0.0)
		for i in 38:
			await physics_frame
		# Carry deferred samples into the first tick of the opposite loop.
		actor._crowd_slot = posmod(Engine.get_physics_frames() + ticks - 1 - age, stride)
		if motion == Motion.STOP:
			actor._roam_destination = actor.global_position + heading * 5.0
		for i in 16:
			await physics_frame
		actor._roam_destination = actor.global_position + heading * 6.0 if motion == Motion.PATROL else Vector3.INF
		actor._idle_audio_phase = 0.0
		if not actor.idle_audio.has_connections():
			actor.idle_audio.connect(func(_point: Vector3): pass)
	actor._crowd_slot = posmod(Engine.get_physics_frames() + ticks - 1 - age, stride)
	var begin := Engine.get_physics_frames()
	var cues := []
	actor.step_audio.connect(func(p: Vector3): cues.append([Engine.get_physics_frames() - begin, p]))
	for i in ticks:
		var before := actor._idle_audio_index
		lab.player.global_position += step
		camera.global_position += step
		await physics_frame
		if before != actor._idle_audio_index:
			cues.append([i, "idle"])
	if age > 0:
		camera.size = 30.0
		group.present_lab_zombie_poses()
	actor.take_hit(actor.health, -heading)
	await physics_frame
	var launch := actor.ragdoll.inherited.duplicate(true)
	var flight := PackedVector3Array()
	for tick in 22:
		for body: PhysicalBone3D in actor.ragdoll.bodies.values():
			flight.append(body.global_position)
		await physics_frame
	actor.free()
	lab.player.global_position = origin
	camera.global_position = start
	await physics_frame
	return {"launch": launch, "flight": flight, "cues": cues}

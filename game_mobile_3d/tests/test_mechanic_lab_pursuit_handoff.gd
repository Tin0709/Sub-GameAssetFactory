extends "res://tests/test_mechanic_lab_zombie_detour.gd"

# Same pursuit and fatal hit with a continuous view, a camera reveal just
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
			for ticks in [3, 40]:
				var reference := await replay(lab, baby, ticks, -1)
				for age in [3, 0]:
					var other := await replay(lab, baby, ticks, age)
					var peak := Vector3.ZERO
					for key in reference.launch:
						var a: Dictionary = reference.launch[key]
						var b: Dictionary = other.launch[key]
						peak.x = maxf(peak.x, a.linear.distance_to(b.linear))
						peak.y = maxf(peak.y, a.angular.distance_to(b.angular))
					for i in reference.flight.size():
						peak.z = maxf(peak.z, reference.flight[i].distance_to(other.flight[i]))
					var label := "actions=%s baby=%s ticks=%d age=%d" % [actions, baby, ticks, age]
					print("LAB_PURSUIT_HANDOFF ", label, " peak_mps_radps_m=", peak)
					if reference.launch.is_empty() or peak.x > 0.001 or peak.y > 0.002 or peak.z > 0.005:
						failures.append("Zoom changed inherited motion or flight " + label)
	lab.free()
	await physics_frame
	print("LAB_PURSUIT_HANDOFF_END failures=", failures)
	quit(int(not failures.is_empty()))

func replay(lab: Node3D, baby: bool, ticks: int, age: int) -> Dictionary:
	var group := lab.get_node("Zombies")
	var camera: Camera3D = lab.camera
	var start := camera.global_position
	var origin: Vector3 = lab.player.global_position
	var heading := camera.global_basis.x.slide(Vector3.UP).normalized()
	camera.size = 30.0 if age < 0 else 4.5
	var point := origin - heading * (13.5 if baby else 8.75) + Vector3.UP * 0.02
	# Same walk variant, seed and launch spin in all trials.
	group._spawn_serial = 0
	group._spawn_at(point, origin, lab.player, lab.get_node("CombatEffects"), true, baby)
	var actor := group.get_child(0) as ZOMBIE
	actor.rotation.y = atan2(heading.x, heading.z)
	for i in 6:
		await physics_frame
	actor._target_aggressive = true
	actor._target_visible = true
	actor._last_seen_position = origin
	actor._play_gait()
	var hz := Engine.physics_ticks_per_second
	var stride := maxi(1, roundi(hz / ZOMBIE.LAB_BACKGROUND_POSE_HZ))
	actor._crowd_slot = posmod(Engine.get_physics_frames() + ticks - 1 - age, stride)
	var step := heading * actor._chase_speed / float(hz)
	for i in ticks:
		lab.player.global_position += step
		camera.global_position += step
		await physics_frame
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
	return {"launch": launch, "flight": flight}

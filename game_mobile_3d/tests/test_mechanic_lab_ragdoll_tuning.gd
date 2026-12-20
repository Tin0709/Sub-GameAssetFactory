extends SceneTree

const Zombie := preload("res://scripts/mechanic_lab_zombie.gd")

var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
		printerr("FAIL ", message)

func run() -> void:
	var lab = preload("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	root.size = Vector2i(1280, 720)
	await process_frame
	await process_frame
	lab.get_node("HUD/Settings").button_pressed = true
	lab.get_node("HUD/Tab1").pressed.emit()
	await check_ragdoll_physics_controls(lab)
	var launch := lab.get_node_or_null("HUD/RagdollTuning/Launch/Slider") as HSlider
	var gravity := lab.get_node_or_null("HUD/RagdollTuning/Gravity/Slider") as HSlider
	var lifetime := lab.get_node_or_null("HUD/RagdollLifetime/Slider") as HSlider
	check(lifetime != null and lifetime.is_visible_in_tree(), "Corpse lifetime is adjustable in MechanicLab")
	if lifetime != null:
		await check_corpse_lifetime(lab, lifetime)
		click_slider(lifetime, true)
		check(lifetime.value == 5.0, "The control offers the five-second reference")
	check(launch != null and gravity != null and launch.is_visible_in_tree() and gravity.is_visible_in_tree(),
		"Both tuning sliders are visible in MechanicLab")
	if launch != null and gravity != null:
		check(launch.value == 100.0 and gravity.value == 100.0, "Sliders start at the reference settings")
		var baseline := await replay_combo(lab)
		click_slider(launch, true)
		check(launch.value == 1000.0, "A pointer click can increase ragdoll launch to 1000%")
		var stronger := await replay_combo(lab)
		launch.value = 500.0
		var middle := await replay_combo(lab)
		launch.value = 100.0
		click_slider(gravity, false)
		check(gravity.value == 25.0, "A pointer click can reduce ragdoll gravity to 25%")
		var lighter := await replay_combo(lab)
		click_slider(gravity, true)
		check(gravity.value == 1000.0, "A pointer click can increase ragdoll gravity to 1000%")
		var heavier := await replay_combo(lab)
		click_slider(launch, true)
		var combined := await replay_combo(lab)
		check(combined.health == baseline.health and combined.impulse.is_equal_approx(stronger.impulse)
			and is_equal_approx(combined.flight, heavier.flight) and is_equal_approx(combined.ground_scale, 10.0),
			"The two maximum settings work together")
		check(baseline.health == [36, 22, 0] and stronger.health == baseline.health
			and lighter.health == baseline.health and heavier.health == baseline.health,
			"Every setting preserves all three actual Sabre damage events")
		check(baseline.impulse.length() > 0.0 and stronger.impulse.is_equal_approx(baseline.impulse * 10.0)
			and lighter.impulse.is_equal_approx(baseline.impulse)
			and heavier.impulse.is_equal_approx(baseline.impulse), "Only the launch slider changes the lethal impulse")
		check(stronger.flight_speed > middle.flight_speed * 1.15 and middle.flight_speed > baseline.flight_speed * 1.5,
			"The open floor still shows a stronger launch at 1000% than at 500%")
		check(is_equal_approx(baseline.flight, -50.0) and is_equal_approx(stronger.flight, baseline.flight)
			and is_equal_approx(lighter.flight, -12.5) and is_equal_approx(heavier.flight, -500.0),
			"Only the gravity slider changes the flight acceleration")
		check(is_equal_approx(lighter.ground_scale, 0.25) and is_equal_approx(heavier.ground_scale, 10.0),
			"The grounded ragdoll finishes its gravity blend at either setting")
		check(heavier.rested and combined.rested,
			"At 1000% gravity the real Sabre combo settles and releases the grounded rig")
		print("RAGDOLL_TUNING flight=", [baseline.flight, stronger.flight, lighter.flight, heavier.flight],
			" impulse=", [baseline.impulse.length(), stronger.impulse.length()],
			" ground_scales=", [lighter.ground_scale, heavier.ground_scale],
			" horizontal_speeds=", [baseline.flight_speed, middle.flight_speed, stronger.flight_speed])
		await check_tuned_wall_contact(lab, 88, Zombie.WALK_CLIPS[0], 2, 11, 0.35)
		await check_tuned_wall_contact(lab, 92, Zombie.STAGGER, 11, 7, 0.42)
		await check_tuned_wall_contact(lab, 87, Zombie.ATTACK, 3, 17, 0.38)
		launch.value = 100.0
		await check_tuned_wall_contact(lab, 53, Zombie.STAGGER, 11, 7, 0.55)
	lab.free()
	print("MECHANIC_LAB_RAGDOLL_TUNING failures=", failures)
	quit(0 if failures.is_empty() else 1)

func check_ragdoll_physics_controls(lab: Node) -> void:
	var drawer := lab.get_node_or_null("HUD/RagdollPhysicsButton") as Button
	check(drawer != null, "The Lab offers advanced ragdoll controls")
	if drawer == null:
		return
	var panel := lab.get_node("HUD/RagdollPhysicsPanel") as PanelContainer
	check(not panel.visible, "The advanced controls start collapsed")
	drawer.button_pressed = true
	check(panel.is_visible_in_tree(), "The tuning button opens the physics controls")
	var mass := panel.get_node("Rows/Mass/Slider") as HSlider
	var damping := panel.get_node("Rows/Damping/Slider") as HSlider
	var joints := panel.get_node("Rows/JointSpan/Slider") as HSlider
	check(mass.value == 100.0 and damping.value == 100.0 and joints.value == 100.0,
		"All three controls start at the existing physics settings")
	await process_frame
	click_slider(mass, true)
	click_slider(damping, true)
	click_slider(joints, true)
	check(mass.value == 200.0 and damping.value == 200.0 and joints.value == 150.0,
		"The opened controls accept mouse input")
	drawer.button_pressed = false
	var group := lab.get_node("Zombies")
	var player := lab.get("player") as CharacterBody3D
	player.set_physics_process(false)
	var lifetime := lab.get_node("HUD/RagdollLifetime/Slider") as HSlider
	lifetime.value = 3.0
	for baby: bool in [false, true]:
		var button := lab.get_node("HUD/SpawnBabyZombie" if baby else "HUD/SpawnZombie") as Button
		var reference: Dictionary
		for tuned: bool in [false, true]:
			mass.value = 100.0
			damping.value = 100.0
			joints.value = 100.0
			button.pressed.emit()
			check(group.get_child_count() == 1, "The real spawn button creates one tuning subject")
			if group.get_child_count() != 1:
				break
			var actor := group.get_child(0) as Zombie
			actor.position = Vector3(16.0, 0.01, 15.0)
			actor.animation.play(Zombie.IDLE, 0.0)
			actor.animation.advance(0.0)
			var original_mass: float = actor.ragdoll.bodies.Head.mass
			if tuned:
				mass.value = 200.0
				damping.value = 50.0
				joints.value = 125.0
			check(is_equal_approx(actor.ragdoll.bodies.Head.mass, original_mass),
				"Changing the slider keeps living mass until the lethal hit")
			actor.take_hit(actor.health, Vector3.BACK)
			# Editing after the hit must leave this corpse's settings latched.
			mass.value = 50.0
			damping.value = 200.0
			joints.value = 50.0
			await physics_frame
			await physics_frame
			check(actor.ragdoll.running, "The lethal hit launches a regular ragdoll")
			if not actor.ragdoll.running:
				actor.free()
				break
			# This fixture launches on open terrain with no wall correction.
			# Derive the center independently from the captured pose, before flight.
			var weighted := Vector3.ZERO
			var total_mass := 0.0
			for part_name in actor.ragdoll.bodies:
				var part: PhysicalBone3D = actor.ragdoll.bodies[part_name]
				var pose: Transform3D = actor.ragdoll.current[part_name]
				weighted += pose.origin * part.mass
				total_mass += part.mass
			check(actor.ragdoll.handoff_center_of_mass.distance_to(weighted / total_mass) < 0.0001,
				"The tumble pivots around the captured mass center for the selected rig and mass")
			var head := actor.ragdoll.bodies.Head as PhysicalBone3D
			var joint: RID = actor.ragdoll.source_joint_rids[&"Head"]
			var sample := {
				"mass": head.mass,
				"damping": Vector2(head.linear_damp, head.angular_damp),
				"spans": Vector2(
					PhysicsServer3D.cone_twist_joint_get_param(joint, PhysicsServer3D.CONE_TWIST_JOINT_SWING_SPAN),
					PhysicsServer3D.cone_twist_joint_get_param(joint, PhysicsServer3D.CONE_TWIST_JOINT_TWIST_SPAN)),
				"impulse": actor.ragdoll.total_applied_impulse,
			}
			check(is_equal_approx(head.mass, original_mass * (2.0 if tuned else 1.0)),
				"The lethal hit applies the selected mass to the authored body distribution")
			if tuned:
				check(sample.damping.is_equal_approx(reference.damping * 0.5),
					"The solver receives both linear and angular damping scales")
				check(sample.spans.is_equal_approx(reference.spans * 1.25),
					"The active native cone joint uses the selected swing and twist limits")
				check(sample.impulse.is_equal_approx(reference.impulse),
					"The chosen mass does not rescale the strike's launch impulse")
				for frame in 100:
					if actor._corpse_landed:
						break
					await physics_frame
				check(actor._corpse_landed and is_instance_valid(head),
					"The adjusted corpse reaches the ground")
				if actor._corpse_landed and is_instance_valid(head):
					await physics_frame
					var blend := smoothstep(0.0, Zombie.DEATH_LANDING_BLEND_TIME, actor._landing_age)
					var base := lerpf(reference.damping.x, Zombie.DEATH_LANDING_LINEAR_DAMP, blend)
					check(is_equal_approx(head.linear_damp, base * 0.5),
						"Ground contact retains the latched damping")
			else:
				check(sample.spans.x > 0.0 and sample.spans.y > 0.0,
					"The baseline enables the authored cone joint")
				reference = sample
			print("RAGDOLL_ADVANCED baby=", baby, " tuned=", tuned, " ", sample)
			actor.free()
	mass.value = 100.0
	damping.value = 100.0
	joints.value = 100.0
	lifetime.value = 1.2
	player.set_physics_process(true)

func check_corpse_lifetime(lab, slider: HSlider) -> void:
	check(is_equal_approx(slider.value, 1.2), "The mobile trial starts at 1.2 seconds")
	var group: Node = lab.get_node("Zombies")
	lab.player.set_physics_process(false)
	lab.get_node("HUD/SpawnZombie").pressed.emit()
	lab.get_node("HUD/SpawnBabyZombie").pressed.emit()
	check(group.get_child_count() == 2, "Both zombie ages spawn through the HUD")
	if group.get_child_count() != 2:
		lab.player.set_physics_process(true)
		return
	var adult := group.get_child(0) as Zombie
	var baby := group.get_child(1) as Zombie
	adult.take_hit(adult.health, Vector3.BACK)
	slider.value = 5.0
	baby.take_hit(baby.health, Vector3.BACK)
	var ages := [0.0, 0.0]
	adult.tree_exiting.connect(func(): ages[0] = adult._corpse_age)
	baby.tree_exiting.connect(func(): ages[1] = baby._corpse_age)
	for i in 2:
		await physics_frame
	check(adult.ragdoll.running and baby.ragdoll.running, "Both lifetimes permit the regular MD2 ragdoll handoff")
	var adult_chest: WeakRef = weakref(adult.ragdoll.bodies.get("Chest"))
	var baby_chest: WeakRef = weakref(baby.ragdoll.bodies.get("Chest"))
	var tick := 1.0 / Engine.physics_ticks_per_second
	var adult_mid_fade := false
	var baby_first_fade := INF
	var baby_mid_fade := false
	var early_fade := false
	for i in ceili(1.3 / tick):
		await physics_frame
		if is_instance_valid(adult):
			var progress: Variant = adult._mesh.get_instance_shader_parameter(&"corpse_fade")
			adult_mid_fade = adult_mid_fade or (progress is float and progress > 0.3 and progress < 0.7)
			# The last render sample may be ahead of the completed physics age.
			early_fade = early_fade or (progress is float and progress > 0.0 and adult._corpse_age + tick < 1.02 - 0.00001)
	check(not is_instance_valid(adult) and is_instance_valid(baby),
		"Changing the control applies to the next lethal hit, including on a zombie already alive")
	check(ages[0] >= 1.2 - 0.00001 and ages[0] <= 1.2 + tick, "The short corpse releases on its lifetime tick")
	check(adult_chest.get_ref() == null, "The short deadline frees the adult ragdoll bodies")
	for i in ceili(5.0 / tick):
		if not is_instance_valid(baby):
			break
		var progress: Variant = baby._mesh.get_instance_shader_parameter(&"corpse_fade")
		if progress is float and progress > 0.0:
			baby_first_fade = minf(baby_first_fade, baby._corpse_age)
		if absf(baby._corpse_age - 4.5) < tick * 0.5:
			baby_mid_fade = progress is float and absf(progress - 0.5) < 0.08
		await physics_frame
	check(not is_instance_valid(baby) and ages[1] >= 5.0 - 0.00001 and ages[1] <= 5.0 + tick,
		"The same release path supports the five-second reference")
	check(baby_chest.get_ref() == null, "The long deadline frees the baby ragdoll bodies")
	check(adult_mid_fade and not early_fade, "The short lifetime keeps its last 180 ms fade")
	check(baby_first_fade >= 4.0 - tick and baby_first_fade <= 4.0 + 3.0 * tick and baby_mid_fade,
		"The five-second reference starts dissolving at four seconds and reaches half coverage at 4.5 seconds")
	print("RAGDOLL_CORPSE_LIFETIMES ", ages, " reference_fade_first_sample_s=", baby_first_fade)
	lab.player.set_physics_process(true)

func click_slider(slider: HSlider, high: bool) -> void:
	var rect := slider.get_global_rect()
	var position := Vector2(rect.end.x - 1.0 if high else rect.position.x + 1.0, rect.get_center().y)
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
		event.position = position
		event.global_position = position
		event.pressed = pressed
		root.push_input(event, true)

func replay_combo(lab) -> Dictionary:
	lab.reset_player()
	var group = lab.get_node("Zombies")
	group._spawn_serial = 1
	lab.get_node("HUD/SpawnZombie").pressed.emit()
	var result := {"health": [], "impulse": Vector3.ZERO, "flight": 0.0, "flight_speed": 0.0,
		"ground_scale": 0.0, "rested": false}
	var zombie = group.get_child(0)
	if zombie == null:
		return result
	var record_health := func(_point, _direction, _clip, _index, _serial, _lethal):
		result.health.append(zombie.health)
	group.sabre_contact.connect(record_health)
	for i in 56:
		await physics_frame
	var attack := InputEventKey.new()
	attack.physical_keycode = KEY_E
	attack.pressed = true
	root.push_input(attack, true)
	for i in 140:
		if zombie.health == 0:
			break
		await physics_frame
	var release := InputEventKey.new()
	release.physical_keycode = KEY_E
	root.push_input(release, true)
	group.sabre_contact.disconnect(record_health)
	for i in 140:
		await physics_frame
		if zombie._corpse_parked:
			break
		if not zombie.ragdoll.running:
			continue
		result.impulse = zombie.ragdoll.total_applied_impulse
		var chest: PhysicalBone3D = zombie.ragdoll.bodies.Chest
		var state := PhysicsServer3D.body_get_direct_state(chest.get_rid())
		if result.flight == 0.0 and state and not zombie._corpse_landed:
			result.flight = state.total_gravity.y
			var momentum := Vector3.ZERO
			var mass := 0.0
			for body: PhysicalBone3D in zombie.ragdoll.bodies.values():
				momentum += body.linear_velocity * body.mass
				mass += body.mass
			result.flight_speed = (momentum / mass).slide(Vector3.UP).length()
		if result.ground_scale == 0.0 and zombie.ragdoll.floor_landing_blended:
			result.ground_scale = chest.gravity_scale
	result.rested = zombie._corpse_parked and zombie.ragdoll.bodies.is_empty()
	zombie.free()
	await physics_frame
	return result


func check_tuned_wall_contact(lab, seed: int, clip: StringName, heading: int, source_frame: int,
		gap_limit: float) -> void:
	lab.reset_player()
	var wall := StaticBody3D.new()
	wall.position = Vector3(4.5, 1.5, 0.0)
	var collider := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.30, 3.0, 96.0)
	collider.shape = box
	wall.add_child(collider)
	var group: Node = lab.get_node("Zombies")
	# Replay the recorded adult source pose and oblique Sabre finisher by this face.
	group._spawn_serial = seed
	lab.player_health = 10000
	for i in 90:
		await physics_frame
	lab.player.set_physics_process(false)
	lab.get_node("HUD/SpawnZombie").pressed.emit()
	await physics_frame
	lab.player.set_physics_process(true)
	if group.get_child_count() != 1:
		check(false, "The tuned wall test loads a verified adult zombie")
		wall.free()
		return
	var zombie := group.get_child(0) as Zombie
	for i in 75:
		await physics_frame
	Input.action_press("move_backward")
	for i in 120:
		await physics_frame
	Input.action_release("move_backward")
	for i in 300:
		await physics_frame
	lab.add_child(wall)
	await physics_frame
	await physics_frame
	zombie.global_position = Vector3(4.35 - zombie._live_capsule.radius - 0.02, 0.02, (seed - 49.5) * 0.9)
	zombie.rotation.y = TAU * float(heading) / 16.0
	zombie.velocity = Vector3.ZERO
	zombie.reset_physics_interpolation()
	zombie.animation.stop()
	zombie.ragdoll.skeleton.reset_bone_poses()
	zombie.animation.play(clip, 0.0)
	zombie.animation.advance(0.0)
	zombie.animation.seek(float(source_frame) / 30.0, true)
	zombie.ragdoll.sample(1.0 / 60.0)
	zombie.ragdoll.sample(1.0 / 60.0)
	zombie.ragdoll_launch_multiplier = group.ragdoll_launch_multiplier
	zombie.ragdoll_gravity_multiplier = group.ragdoll_gravity_multiplier
	var direction := Vector3.RIGHT.rotated(Vector3.UP, deg_to_rad(25.0))
	zombie.take_hit(100, direction, Vector2.ZERO, 0.0, 800.0, Zombie.DeathStrike.SABRE_FINISHER)
	await process_frame
	var peak := 0.0
	var active := false
	var crossed := false
	for i in 201:
		await physics_frame
		if zombie._corpse_parked:
			break
		if not zombie.ragdoll.running:
			continue
		active = true
		peak = maxf(peak, zombie.ragdoll.max_anchor_error())
		for part: PhysicalBone3D in zombie.ragdoll.bodies.values():
			crossed = crossed or part.global_position.x > 4.655
	check(active and zombie.ragdoll._wall_handoff_frame >= 0 and peak < gap_limit,
		"The %s pose keeps its joint gap below %.2f m at %d%% launch and %d%% gravity" % [
			clip, gap_limit, roundi(zombie.ragdoll_launch_multiplier * 100.0),
			roundi(zombie.ragdoll_gravity_multiplier * 100.0)])
	check(zombie._corpse_parked and not crossed, "The tuned adult wall ragdoll settles without crossing the wall")
	print("RAGDOLL_TUNED_WALL pose=", clip, " gap_m=", peak, " parked=", zombie._corpse_parked)
	zombie.free()
	wall.free()
	await physics_frame

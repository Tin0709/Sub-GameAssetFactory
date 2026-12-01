extends SceneTree

const Zombie := preload("res://scripts/mechanic_lab_zombie.gd")

# Run in a renderer with 60 Hz physics and --fixed-fps 240.
class PartReadback:
	var label: String
	var body: PhysicalBone3D
	var bind: int
	var inverse_bind: Transform3D
	var body_to_bone: Transform3D
	var previous_position := Vector3.ZERO
	var moving_subframes := 0
	var position_error := 0.0
	var basis_error := 0.0

var failures: Array[String] = []

func _initialize() -> void:
	if DisplayServer.get_name() == "headless":
		print("MECHANIC_LAB_RAGDOLL_RENDER skipped=renderer_required")
		quit()
		return
	call_deferred("run")

func run() -> void:
	for baby in [false, true]:
		await check_interpolated_death(baby)
	print("MECHANIC_LAB_RAGDOLL_RENDER failures=", failures)
	quit(int(not failures.is_empty()))

func check_interpolated_death(baby: bool) -> void:
	var lab = preload("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	lab._set_combat_audio(false)
	await ticks(15)
	var zombies := lab.get_node("Zombies")
	if not zombies.spawn(lab.player, Basis.IDENTITY, lab.get_node("CombatEffects"), false, baby):
		failures.append("MechanicLab spawns the verified zombie for the render test")
		lab.free()
		return
	var zombie = zombies.get_child(0)
	var skin_modifier := zombie.ragdoll._skin_interpolation as SkeletonModifier3D
	var living_updates := [0]
	if skin_modifier == null or skin_modifier.active:
		failures.append("The spawned Lab rig prepares a dormant skin modifier (baby: %s)" % baby)
	else:
		skin_modifier.modification_processed.connect(func(): living_updates[0] += 1)
	zombie.set_physics_process(false)
	await ticks(15)
	if living_updates[0] != 0:
		failures.append("The dormant modifier does not evaluate while the zombie is alive (baby: %s)" % baby)
	zombie.global_position = lab.player.global_position + lab.player.visual.global_basis.z * 1.4
	zombie.health = 8
	zombie.set_physics_process(true)
	var mesh := zombie._mesh as MeshInstance3D
	var reference := mesh.get_skin_reference()
	var skin := reference.get_skin()
	var skeleton := zombie.ragdoll.skeleton as Skeleton3D
	var parts: Array[PartReadback] = []
	for name: String in zombie.ragdoll.bodies:
		var body: PhysicalBone3D = zombie.ragdoll.bodies[name]
		var bone := body.get_bone_id()
		var bone_name := skeleton.get_bone_name(bone)
		for bind in skin.get_bind_count():
			if skin.get_bind_bone(bind) != bone and skin.get_bind_name(bind) != bone_name:
				continue
			var part := PartReadback.new()
			part.label = name
			part.body = body
			part.bind = bind
			part.inverse_bind = skin.get_bind_pose(bind).affine_inverse()
			part.body_to_bone = body.body_offset.affine_inverse()
			parts.append(part)
			break
	if parts.size() != 6:
		failures.append("The zombie skin binds all six physical bones (baby: %s)" % baby)
		lab.free()
		return
	attack(true)
	await ticks(2)
	attack(false)
	var last_tick := -1
	var pose_samples := 0
	var fade_error := 0.0
	var fade_subframes := 0
	var last_fade := 0.0
	var release_age := [0.0]
	zombie.tree_exiting.connect(func(): release_age[0] = zombie._corpse_age)
	for frame in 440:
		await RenderingServer.frame_post_draw
		if not is_instance_valid(zombie):
			break
		var tick := Engine.get_physics_frames()
		if zombie._corpse_age >= 0.05 and zombie._corpse_age <= 0.22:
			pose_samples += 1
			var rig_to_world := skeleton.global_transform
			for part in parts:
				var rendered := RenderingServer.skeleton_bone_get_transform(reference.get_skeleton(), part.bind)
				var pose := rig_to_world * rendered * part.inverse_bind
				var expected := part.body.get_global_transform_interpolated() * part.body_to_bone
				part.position_error = maxf(part.position_error, pose.origin.distance_to(expected.origin))
				var basis_error := maxf(pose.basis.x.distance_to(expected.basis.x),
					maxf(pose.basis.y.distance_to(expected.basis.y), pose.basis.z.distance_to(expected.basis.z)))
				part.basis_error = maxf(part.basis_error, basis_error)
				if tick == last_tick and pose.origin.distance_to(part.previous_position) > 0.001:
					part.moving_subframes += 1
				part.previous_position = pose.origin
		if zombie._corpse_age >= zombie.corpse_lifetime - Zombie.LAB_CORPSE_FADE_SECONDS - 0.04:
			var age: float = zombie._corpse_age + Engine.get_physics_interpolation_fraction() / Engine.physics_ticks_per_second
			var expected := 1.0 - smoothstep(0.0, Zombie.LAB_CORPSE_FADE_SECONDS, zombie.corpse_lifetime - age)
			var parameter: Variant = mesh.get_instance_shader_parameter(&"corpse_fade")
			var fade := float(parameter) if parameter != null else 0.0
			fade_error = maxf(fade_error, absf(fade - expected))
			if tick == last_tick and fade > last_fade + 0.00001:
				fade_subframes += 1
			last_fade = fade
		last_tick = tick
	if pose_samples < 10:
		failures.append("The lethal Sabre strike exposes enough flight frames (baby: %s)" % baby)
	for part in parts:
		if part.moving_subframes < 5 or part.position_error > 0.001 or part.basis_error > 0.001:
			failures.append("The rendered %s follows its interpolated rigid body (baby: %s)" % [part.label, baby])
		print("RAGDOLL_PART baby=", baby, " part=", part.label, " subframes=", part.moving_subframes,
			" position_error_m=", part.position_error, " basis_error=", part.basis_error)
	if fade_subframes < 15 or fade_error > 0.00001 or not is_equal_approx(release_age[0], 1.2):
		failures.append("Corpse fade advances between solver ticks and finishes at the release deadline (baby: %s)" % baby)
	print("RAGDOLL_RENDER baby=", baby, " pose_samples=", pose_samples,
		" fade_subframes=", fade_subframes, " fade_error=", fade_error, " release_age=", release_age[0])
	lab.free()
	await ticks(2)

func ticks(count: int) -> void:
	for i in count:
		await physics_frame

func attack(pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = KEY_E
	event.pressed = pressed
	root.push_input(event, true)

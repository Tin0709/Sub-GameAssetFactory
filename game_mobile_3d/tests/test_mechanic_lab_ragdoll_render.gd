extends SceneTree

# Run in a renderer with 60 Hz physics and --fixed-fps 240.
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
	zombie.set_physics_process(false)
	await ticks(15)
	zombie.global_position = lab.player.global_position + lab.player.visual.global_basis.z * 1.4
	zombie.health = 8
	zombie.set_physics_process(true)
	var mesh := zombie._mesh as MeshInstance3D
	var reference := mesh.get_skin_reference()
	var skin := reference.get_skin()
	var head: PhysicalBone3D = zombie.ragdoll.bodies.Head
	var head_bone: int = head.get_bone_id()
	var skeleton := zombie.ragdoll.skeleton as Skeleton3D
	var bind := -1
	for i in skin.get_bind_count():
		if skin.get_bind_bone(i) == head_bone or skin.get_bind_name(i) == skeleton.get_bone_name(head_bone):
			bind = i
			break
	if bind < 0:
		failures.append("The zombie skin binds its head bone")
		lab.free()
		return
	var bind_inverse := skin.get_bind_pose(bind).affine_inverse()
	var offset_inverse := head.body_offset.affine_inverse()
	attack(true)
	await ticks(2)
	attack(false)
	var last_tick := -1
	var last_position := Vector3.ZERO
	var moving_subframes := 0
	var pose_error := 0.0
	for frame in 240:
		await RenderingServer.frame_post_draw
		if not is_instance_valid(zombie) or zombie._corpse_age > 0.22:
			break
		if zombie._corpse_age < 0.05:
			continue
		var rendered := RenderingServer.skeleton_bone_get_transform(reference.get_skeleton(), bind)
		var position := (skeleton.global_transform * rendered * bind_inverse).origin
		var expected := (head.get_global_transform_interpolated() * offset_inverse).origin
		pose_error = maxf(pose_error, position.distance_to(expected))
		var tick := Engine.get_physics_frames()
		if tick == last_tick and position.distance_to(last_position) > 0.001:
			moving_subframes += 1
		last_tick = tick
		last_position = position
	if moving_subframes < 5 or pose_error > 0.001:
		failures.append("The lethal Sabre strike interpolates the rendered head between solver ticks (baby: %s)" % baby)
	print("RAGDOLL_RENDER baby=", baby, " subframes=", moving_subframes, " pose_error_m=", pose_error)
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

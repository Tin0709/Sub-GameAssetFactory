extends SceneTree

var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, text: String) -> void:
	if not ok:
		failures.append(text)
		printerr("FAIL ", text)

func run() -> void:
	var lab = preload("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	await physics_frame
	await physics_frame
	var picker := lab.get_node_or_null("HUD/PlayerSkin") as OptionButton
	check(picker != null, "MechanicLab HUD offers a skin selector")
	if picker == null:
		quit(1)
		return
	check(picker.item_count == 5 and picker.get_item_text(0).contains("MD2")
		and picker.get_item_text(1).contains("Kai") and picker.get_item_text(2).contains("Hank")
		and picker.get_item_text(3).contains("Cole") and picker.get_item_text(4).contains("Jade"),
		"Jade is appended without changing existing skin IDs")
	check(picker.selected == 0, "Lab still opens on the existing MD2 appearance")
	var actor: CharacterBody3D = lab.player
	var rig: Skeleton3D = actor.skeleton
	var md2 := actor.model.find_child("SabrePrototypeBody", true, false) as MeshInstance3D
	var weapon := actor.model.find_child("SabrePrototypeSabre", true, false) as MeshInstance3D
	var md2_lantern := actor.get("lantern") as Node3D
	check(md2_lantern != null and md2_lantern.visible, "The MD2 skin retains its original lantern presentation")
	lab._on_player_hit(6)
	var position_before := actor.global_position
	var health_before: int = lab.player_health
	var serial_before: int = actor.combo.serial
	picker.select(1)
	picker.item_selected.emit(1)
	var kai := actor.get_node_or_null("KaiAppearance") as Node3D
	check(kai != null and kai.is_visible_in_tree() and not md2.visible, "Selecting Kai swaps the live player meshes")
	check(md2_lantern == null or not md2_lantern.is_visible_in_tree(), "Kai shows only his attached lantern")
	if kai == null:
		quit(1)
		return
	check(lab.player == actor and actor.skeleton == rig and weapon.is_visible_in_tree()
		and actor.global_position == position_before and lab.player_health == health_before
		and actor.combo.serial == serial_before, "Skin swap preserves actor, position, health, weapon and combo")
	var kai_rig := kai.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var kai_mesh := kai.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	check(kai_mesh.material_overlay != null, "A skin loaded during a hit inherits the flash")
	var head := kai_rig.find_bone("J_Head")
	var lantern := kai_rig.find_bone("J_Kai_Lantern_Sway")
	var tail := kai_rig.find_bone("J_Headband_Tail_A")
	var tail_b := kai_rig.find_bone("J_Headband_Tail_B")
	check(head >= 0 and lantern >= 0 and tail >= 0 and tail_b >= 0, "Kai keeps the rig and all three sway bones")
	check(kai_rig.find_bone("J_Kai_Rope_Sway") < 0, "The old rope is removed from the Lab skin")
	var lamp := kai.find_child("Kai Run | MD2 metal lantern", true, false) as MeshInstance3D
	var clasp := kai.find_child("Kai Run | MD2 lantern clasp", true, false) as MeshInstance3D
	var pouch := kai.find_child("Kai Right Hip Pouch", true, false) as MeshInstance3D
	check(lamp != null and clasp != null and pouch != null, "The new lantern, clasp and fixed right-hip pouch are loaded")
	if lamp != null:
		var material := lamp.get_active_material(0) as BaseMaterial3D
		check(material != null and material.emission_enabled and material.emission_texture != null
			and material.albedo_texture != null, "The lantern uses textured yellow emission and its dark frame")
	if pouch != null:
		check(pouch.get_aabb().end.x < -0.23 and uses_bone(pouch, kai_rig, &"J_Shoulders")
			and not uses_bone(pouch, kai_rig, &"J_Kai_Lantern_Sway"), "The large pouch sits on Kai's right and is fixed to the belt")
	if lantern < 0 or tail < 0 or tail_b < 0:
		quit(1)
		return
	actor.scripted_input = true
	actor.requested_run = true
	actor.requested_direction = Vector2(1, 0)
	var lantern_samples: Array[Quaternion] = []
	var tail_samples: Array[Quaternion] = []
	var tail_b_samples: Array[Quaternion] = []
	for i in 55:
		await physics_frame
		await process_frame
		if i > 20:
			lantern_samples.append(kai_rig.get_bone_pose_rotation(lantern))
			tail_samples.append(kai_rig.get_bone_pose_rotation(tail))
			tail_b_samples.append(kai_rig.get_bone_pose_rotation(tail_b))
	check(lamp != null and uses_bone(lamp, kai_rig, &"J_Kai_Lantern_Sway"), "The lantern is skinned to the handle pivot")
	check(actor.current_speed > 2.0 and deltas(lantern_samples) > 0.10
		and deltas(tail_samples) > 0.10 and deltas(tail_b_samples) > 0.10, "Running drives all three accessories through a real gait")
	check(kai_mesh.material_overlay == null, "The flash expires on Kai")
	picker.select(0)
	picker.item_selected.emit(0)
	check(not kai.visible and md2.is_visible_in_tree() and weapon.is_visible_in_tree(),
		"Switching back while moving restores MD2 and preserves the weapon")
	check(md2_lantern != null and md2_lantern.visible, "Returning to MD2 restores its original lantern presentation")
	picker.select(1)
	picker.item_selected.emit(1)
	check(actor.get_node_or_null("KaiAppearance") == kai and kai.is_visible_in_tree(), "Repeated swaps reuse one Kai rig")
	actor.requested_direction = Vector2.ZERO
	actor.requested_run = false
	for i in 18:
		await physics_frame
	var weapons := lab.get_node("HUD/Weapon") as OptionButton
	weapons.select(lab.Weapon.CROSS_POLLINATOR)
	weapons.item_selected.emit(lab.Weapon.CROSS_POLLINATOR)
	check(actor.crossbow_equipped, "Kai retains the live Lab weapon selector")
	actor.attack(true)
	for i in 3:
		await physics_frame
	check(actor.combo.active(), "An equipped crossbow can fire on Kai")
	var shot_serial: int = actor.combo.serial
	picker.select(0)
	picker.item_selected.emit(0)
	check(actor.combo.active() and actor.combo.serial == shot_serial and actor.crossbow_equipped,
		"Changing skin mid-attack leaves the same shot active")
	picker.select(1)
	picker.item_selected.emit(1)
	actor.attack(false)
	for i in 15:
		await physics_frame
	lab._on_player_hit(999)
	check(picker.disabled and kai.visible, "Defeat retains the chosen appearance")
	lab.reset_player()
	check(not picker.disabled and picker.selected == 1 and kai.visible, "Respawn keeps Kai and enables the skin selector")
	await check_hank(lab, picker, actor, md2, kai)
	await check_cole(lab, picker, actor, md2)
	await check_jade(lab, picker, actor, md2)
	lab.free()
	print("MECHANIC_LAB_SKIN failures=", failures)
	quit(int(not failures.is_empty()))


func check_hank(lab: Node3D, picker: OptionButton, actor: CharacterBody3D, md2: MeshInstance3D, kai: Node3D) -> void:
	check(not picker.is_item_disabled(2), "The local Hank export enables the option")
	lab._on_player_hit(6)
	picker.select(2)
	picker.item_selected.emit(2)
	var hank := actor.get_node_or_null("HankAppearance") as Node3D
	check(hank != null and hank.is_visible_in_tree() and not kai.visible and not md2.visible,
		"Hank replaces Kai while using the live actor")
	if hank == null:
		return
	var parts := hank.find_children("*", "MeshInstance3D", true, false)
	check(parts.size() == 6, "Hank loads exactly the six Blender cuboids")
	var head := hank.find_child("HankHead", true, false) as MeshInstance3D
	var arm := hank.find_child("HankRightArm", true, false) as MeshInstance3D
	check(head != null and arm != null and is_equal_approx(arm.get_aabb().size.x, 3.0 / 16.0),
		"Hank keeps the original Slim arms")
	if head == null or arm == null:
		return
	var face: StandardMaterial3D = hank._face
	check(face.albedo_texture.get_size() == Vector2(96, 96) and is_equal_approx(face.uv1_scale.x, 1.0 / 6.0)
		and face.texture_filter == BaseMaterial3D.TEXTURE_FILTER_NEAREST,
		"Hank samples the packed pixel-expression atlas")
	check(head.material_overlay != null and arm.material_overlay != null, "Hank inherits an active damage flash")
	var start_head_position := head.global_position
	for i in 30:
		await physics_frame
	await process_frame
	check(head.material_overlay == null, "Hank's damage flash expires")
	var saw_blink := false
	var saw_glance := false
	for i in 170:
		await physics_frame
		await process_frame
		saw_blink = saw_blink or maxf(face.uv1_offset.x, face.uv1_offset.y) >= 4.0 / 6.0 - 0.001
		saw_glance = saw_glance or (face.uv1_offset.x > 0.15 and face.uv1_offset.x < 0.18)
	check(saw_blink and saw_glance, "The native idle drives Hank's blink and glance tiles")

	actor.requested_direction = Vector2(1, 0)
	actor.requested_run = true
	for i in 24:
		await physics_frame
		await process_frame
	check(actor.current_speed > 2.0 and start_head_position.distance_to(head.global_position) > 0.5,
		"Hank follows the live running pose and player position")
	var weapons := lab.get_node("HUD/Weapon") as OptionButton
	weapons.select(lab.Weapon.SABRE)
	weapons.item_selected.emit(lab.Weapon.SABRE)
	actor.requested_direction = Vector2.ZERO
	actor.requested_run = false
	actor.attack(true)
	for i in 3:
		await physics_frame
	check(actor.combo.active(), "Hank can attack using the existing melee rig")
	var serial: int = actor.combo.serial
	picker.select(0)
	picker.item_selected.emit(0)
	check(not head.is_visible_in_tree() and not hank.is_processing() and md2.is_visible_in_tree(),
		"Returning to MD2 hides and suspends Hank")
	picker.select(2)
	picker.item_selected.emit(2)
	check(actor.get_node_or_null("HankAppearance") == hank and actor.combo.serial == serial
		and actor.combo.active(), "Re-selecting Hank reuses the appearance during the same attack")
	actor.attack(false)


func check_cole(lab: Node3D, picker: OptionButton, actor: CharacterBody3D, md2: MeshInstance3D) -> void:
	var index := picker.get_item_index(lab.PlayerSkin.COLE)
	check(index >= 0 and not picker.is_item_disabled(index), "The local Cole export enables the option")
	if index < 0 or picker.is_item_disabled(index):
		return
	var hank := actor.get_node("HankAppearance") as Node3D
	var health: int = lab.player_health
	var serial: int = actor.combo.serial
	var was_attacking: bool = actor.combo.active()
	picker.select(index)
	picker.item_selected.emit(index)
	var cole := actor.get_node_or_null("ColeAppearance") as Node3D
	check(cole != null and cole.is_visible_in_tree() and not hank.visible and not md2.visible,
		"Cole replaces the previous appearance on the live player")
	check(lab.player_health == health and actor.combo.serial == serial and actor.combo.active() == was_attacking,
		"Cole preserves health and the current attack")
	if cole == null:
		return
	var head := cole.find_child("ColeHead", true, false) as MeshInstance3D
	var arm := cole.find_child("ColeRightArm", true, false) as MeshInstance3D
	check(cole.find_children("*", "MeshInstance3D", true, false).size() == 6 and head != null and arm != null,
		"Cole mounts all six Blender parts")
	if head == null or arm == null:
		return
	var material := head.get_active_material(0) as StandardMaterial3D
	check(material != null and material.albedo_texture.get_size() == Vector2(64, 64)
		and material.texture_filter == BaseMaterial3D.TEXTURE_FILTER_NEAREST and material.uv1_scale == Vector3.ONE,
		"Cole uses the original 64-pixel texture")
	lab.reset_player()
	await physics_frame
	await process_frame
	var head_center := head.get_aabb().get_center()
	var origin := head.to_global(head_center)
	var arm_rest := arm.global_basis.get_rotation_quaternion()
	actor.requested_direction = Vector2(1, 0)
	actor.requested_run = true
	for tick in 24:
		await physics_frame
		await process_frame
	check(actor.current_speed > 2.0 and head.to_global(head_center).distance_to(origin) > 0.5
		and not arm_rest.is_equal_approx(arm.global_basis.get_rotation_quaternion()),
		"Cole follows the running skeleton")
	actor.requested_direction = Vector2.ZERO
	actor.requested_run = false
	actor.attack(true)
	for tick in 3:
		await physics_frame
	check(actor.combo.active(), "Cole can attack with the equipped weapon")
	actor.attack(false)
	picker.select(0)
	picker.item_selected.emit(0)
	check(not cole.is_processing() and not head.is_visible_in_tree() and md2.is_visible_in_tree(),
		"Switching to MD2 hides Cole")


func check_jade(lab: Node3D, picker: OptionButton, actor: CharacterBody3D, md2: MeshInstance3D) -> void:
	var index := picker.get_item_index(lab.PlayerSkin.JADE)
	check(index >= 0 and not picker.is_item_disabled(index), "The private Jade export enables her option")
	if index < 0 or picker.is_item_disabled(index):
		return
	var serial: int = actor.combo.serial
	var health: int = lab.player_health
	picker.select(index)
	picker.item_selected.emit(index)
	var jade := actor.get_node_or_null("JadeAppearance") as Node3D
	check(jade != null and jade.is_visible_in_tree() and not md2.visible
		and actor.combo.serial == serial and lab.player_health == health, "Jade swaps in during combat")
	if jade == null:
		return
	var rig := jade.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var body := jade.find_child("JadeBody", true, false) as MeshInstance3D
	var hair := jade.find_child("JadeHair", true, false) as MeshInstance3D
	var sash := jade.find_child("JadeSash", true, false) as MeshInstance3D
	check(rig.get_bone_count() == 44 and jade.find_child("JadeFringe", true, false) != null
		and uses_bone(hair, rig, &"HairFlow") and uses_bone(sash, rig, &"SashLongTip")
		and uses_bone(body, rig, &"J_Mouth"), "Jade keeps her face and articulated hair and ties")
	var pixels := body.get_active_material(0) as StandardMaterial3D
	check(pixels.albedo_texture.get_size() == Vector2(64, 64) and pixels.roughness_texture != null
		and pixels.texture_filter == BaseMaterial3D.TEXTURE_FILTER_NEAREST, "Jade retains the 64px skin and roughness")
	lab.reset_player()
	for state in ["Idle", "Walk", "Run"]:
		actor.requested_direction = Vector2.ZERO if state == "Idle" else Vector2.RIGHT
		actor.requested_run = state == "Run"
		var hair_samples: Array[Quaternion] = []
		var sash_samples: Array[Quaternion] = []
		# Sample a whole loop after the transition, including the quiet idle hold.
		var seconds := 80.0 / 30.0 if state == "Idle" else 1.0
		for tick in 20 + ceili(seconds * Engine.physics_ticks_per_second):
			await physics_frame
			await process_frame
			if tick >= 20:
				# The Blender idle and walk clips keep HairRoot stationary.
				hair_samples.append(rig.get_bone_pose_rotation(rig.find_bone("HairFlow")))
				sash_samples.append(rig.get_bone_pose_rotation(rig.find_bone("SashLong")))
		check(actor.active_clip == state and deltas(hair_samples) > 0.003 and deltas(sash_samples) > 0.003,
			"Hair and ties animate in " + state)
		var head := rig.get_bone_global_pose(rig.find_bone("J_Head"))
		for side in ["L", "R"]:
			var eye := rig.get_bone_global_pose(rig.find_bone("J_" + side + "_EyeIris"))
			var relative := head.affine_inverse() * eye.origin
			check(absf(relative.z + 0.09079) < 0.003 and absf(relative.y - 0.25568) < 0.003,
				"Jade's " + side + " eye stays below her fringe in " + state)
	actor.requested_direction = Vector2.ZERO
	actor.requested_run = false
	picker.select(0)
	picker.item_selected.emit(0)
	check(not jade.is_processing() and not jade.visible and md2.visible, "Hidden Jade stops processing")
	picker.select(index)
	picker.item_selected.emit(index)
	check(actor.get_node("JadeAppearance") == jade and jade.is_processing(), "Selecting Jade reuses one rig")


func deltas(values: Array[Quaternion]) -> float:
	var largest := 0.0
	for value: Quaternion in values:
		largest = maxf(largest, values[0].angle_to(value))
	return largest


func uses_bone(mesh: MeshInstance3D, rig: Skeleton3D, bone: StringName) -> bool:
	var bone_index := rig.find_bone(bone)
	for surface in mesh.mesh.get_surface_count():
		var arrays := mesh.mesh.surface_get_arrays(surface)
		var ids: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		for i in ids.size():
			if weights[i] > 0.001 and (mesh.skin.get_bind_name(ids[i]) == bone
					or (bone_index >= 0 and mesh.skin.get_bind_bone(ids[i]) == bone_index)):
				return true
	return false

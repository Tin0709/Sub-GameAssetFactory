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
	var names := ["MD2", "Jade", "Rex", "Jake", "Rowan", "Finn", "Ivy", "Reid"]
	var ids := [0, 4, 5, 6, 7, 8, 9, 10]
	check(picker.item_count == names.size(), "The Lab exposes all active skins")
	for i in names.size():
		check(picker.get_item_text(i) == "Skin · " + names[i] and picker.get_item_id(i) == ids[i],
			"Stable ID for " + names[i])
	check(picker.selected == 0, "Lab still opens on the existing MD2 appearance")
	var actor: CharacterBody3D = lab.player
	var rig: Skeleton3D = actor.skeleton
	var md2 := actor.model.find_child("SabrePrototypeBody", true, false) as MeshInstance3D
	var weapon := actor.model.find_child("SabrePrototypeSabre", true, false) as MeshInstance3D
	var md2_lantern := actor.get("lantern") as Node3D
	check(md2_lantern != null and md2_lantern.visible, "The MD2 skin retains its original lantern presentation")
	actor.scripted_input = true
	await check_survivor(lab, picker, actor, md2, "Rex", lab.PlayerSkin.REX, "NapeL", 34)
	await check_survivor(lab, picker, actor, md2, "Jake", lab.PlayerSkin.JAKE, "", 32)
	await check_survivor(lab, picker, actor, md2, "Rowan", lab.PlayerSkin.ROWAN, "NapeM", 35)
	await check_survivor(lab, picker, actor, md2, "Ivy", lab.PlayerSkin.IVY, "", 32)
	await check_survivor(lab, picker, actor, md2, "Reid", lab.PlayerSkin.REID, "", 32)
	await check_survivor(lab, picker, actor, md2, "Finn", lab.PlayerSkin.FINN, "Tie", 33)
	var finn := actor.get_node_or_null("FinnAppearance") as Node3D
	if finn == null:
		quit(1)
		return
	check(actor.skeleton == rig and not md2_lantern.visible, "The live player rig stays active without the MD2 lantern")
	var finn_index := picker.get_item_index(lab.PlayerSkin.FINN)
	picker.select(0)
	picker.item_selected.emit(0)
	check(not finn.visible and md2.is_visible_in_tree() and weapon.is_visible_in_tree(),
		"Switching back while moving restores MD2 and preserves the weapon")
	check(md2_lantern != null and md2_lantern.visible, "Returning to MD2 restores its original lantern presentation")
	picker.select(finn_index)
	picker.item_selected.emit(finn_index)
	check(actor.get_node_or_null("FinnAppearance") == finn and finn.is_visible_in_tree(), "Repeated swaps reuse one Finn rig")
	actor.requested_direction = Vector2.ZERO
	actor.requested_run = false
	for i in 18:
		await physics_frame
	var weapons := lab.get_node("HUD/Weapon") as OptionButton
	weapons.select(lab.Weapon.CROSS_POLLINATOR)
	weapons.item_selected.emit(lab.Weapon.CROSS_POLLINATOR)
	check(actor.crossbow_equipped, "Finn retains the live Lab weapon selector")
	actor.attack(true)
	for i in 3:
		await physics_frame
	check(actor.combo.active(), "An equipped crossbow can fire on Finn")
	var shot_serial: int = actor.combo.serial
	picker.select(0)
	picker.item_selected.emit(0)
	check(actor.combo.active() and actor.combo.serial == shot_serial and actor.crossbow_equipped,
		"Changing skin mid-attack leaves the same shot active")
	picker.select(finn_index)
	picker.item_selected.emit(finn_index)
	actor.attack(false)
	for i in 15:
		await physics_frame
	lab._on_player_hit(999)
	check(picker.disabled and finn.visible, "Defeat retains the chosen appearance")
	lab.reset_player()
	check(not picker.disabled and picker.selected == finn_index and finn.visible, "Respawn keeps Finn and enables the skin selector")
	await check_jade(lab, picker, actor, md2)
	lab.free()
	print("MECHANIC_LAB_SKIN failures=", failures)
	quit(int(not failures.is_empty()))


func check_survivor(lab: Node3D, picker: OptionButton, actor: CharacterBody3D, md2: MeshInstance3D,
		character: String, id: int, extra: String, joint_count: int) -> void:
	var index := picker.get_item_index(id)
	check(index >= 0 and not picker.is_item_disabled(index), character + " is available")
	if index < 0 or picker.is_item_disabled(index):
		return
	lab.reset_player()
	actor.scripted_input = true
	lab._on_player_hit(6)
	var health: int = lab.player_health
	var serial: int = actor.combo.serial
	var before := actor.global_position
	picker.select(index)
	picker.item_selected.emit(index)
	var skin := actor.get_node_or_null(character + "Appearance") as Node3D
	check(skin != null and skin.is_visible_in_tree() and not md2.visible and lab._selected_skin == id,
		character + " replaces the visible body")
	if skin == null:
		return
	check(lab.player_health == health and actor.combo.serial == serial and actor.global_position == before,
		character + " keeps the current player state")
	var rig := skin.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var body := skin.find_child(character + "Body", true, false) as MeshInstance3D
	var hair := skin.find_child(character + "Hair", true, false) as MeshInstance3D
	var gear := skin.find_child(character + "Gear", true, false) as MeshInstance3D
	check(rig.get_bone_count() == joint_count and uses_bone(body, rig, &"J_Mouth")
		and uses_bone(hair, rig, &"J_Head") and uses_bone(gear, rig, &"J_R_Arm"),
		character + " keeps the weighted face, hair and outfit")
	for mesh: MeshInstance3D in [body, hair, gear]:
		var mat := mesh.get_active_material(0) as StandardMaterial3D
		check(mat.albedo_texture.get_size() == Vector2(64, 64) and mat.roughness_texture != null
			and mat.texture_filter == BaseMaterial3D.TEXTURE_FILTER_NEAREST, character + " pixel materials")
		check(mesh.material_overlay != null, character + " inherits the damage flash")
	if not extra.is_empty():
		check(uses_bone(gear if extra == "Tie" else hair, rig, extra), character + " accessory weights")
	for state in ["Idle", "Walk", "Run"]:
		actor.requested_direction = Vector2.ZERO if state == "Idle" else Vector2.RIGHT
		actor.requested_run = state == "Run"
		var samples: Array[Quaternion] = []
		for tick in 90:
			await physics_frame
			await process_frame
			if tick >= 24 and not extra.is_empty():
				samples.append(rig.get_bone_pose_rotation(rig.find_bone(extra)))
		check(actor.active_clip == state and body.material_overlay == null, character + " " + state)
		if not extra.is_empty() and (state == "Run" or character != "Rex"):
			check(deltas(samples) > 0.003, character + " accessory movement in " + state)
		var head := rig.get_bone_global_pose(rig.find_bone("J_Head"))
		for side in ["L", "R"]:
			var eye := rig.get_bone_global_pose(rig.find_bone("J_" + side + "_EyeIris"))
			var relative := head.affine_inverse() * eye.origin
			check(absf(relative.z + 0.09079) < 0.003 and absf(relative.y - 0.25581) < 0.003,
				character + " eye follows Blender in " + state)
	actor.requested_direction = Vector2.ZERO
	actor.requested_run = false
	picker.select(0)
	picker.item_selected.emit(0)
	check(not skin.visible and not skin.is_processing() and md2.visible, character + " suspends when hidden")
	picker.select(index)
	picker.item_selected.emit(index)
	check(actor.get_node(character + "Appearance") == skin and skin.is_processing(), character + " reuses its rig")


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
	# Each source scene has a different nape and side profile on the same rig.
	var hair_triangles := {"Idle": 96, "Walk": 114, "Run": 82}
	var idle_hair: Mesh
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
		check(hair.is_visible_in_tree() and hair.mesh.get_faces().size() == 3 * hair_triangles[state]
			and uses_bone(hair, rig, &"J_Head") and uses_bone(hair, rig, &"HairFlow")
			and hair.get_active_material(0) == pixels, "Jade uses her layered hair in " + state)
		if state == "Idle":
			idle_hair = hair.mesh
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
	for tick in 24:
		await physics_frame
		await process_frame
	check(hair.mesh == idle_hair and jade.find_children("*", "MeshInstance3D", true, false).size() == 4,
		"Jade returns to the cached idle hair with only one hair instance")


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

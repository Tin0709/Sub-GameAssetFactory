extends SceneTree
## Head-local facial alignment in the live Lab, including interpolated display poses.
const FEATURES := [&"J_L_EyeIris", &"J_R_EyeIris", &"J_L_Eyebrow", &"J_R_Eyebrow",
	&"J_Mouth", &"J_L_EyePupil", &"J_R_EyePupil"]
var lab
var player
var rig: Skeleton3D
var failures := {}
var samples := 0
var worst := 0.0

func _initialize() -> void:
	call_deferred("run")

func pose() -> Array[Transform3D]:
	var world: Array = player.render_presenter.display_world
	var head: Transform3D = world[rig.find_bone("J_Head")]
	var result: Array[Transform3D] = []
	for feature in FEATURES:
		result.append(head.affine_inverse() * world[rig.find_bone(feature)])
	return result

func ticks(count: int, state: String) -> void:
	for frame in count:
		await physics_frame
		player.render_presenter.prepare(0.5)
		var face := pose()
		for i in [0, 1, 4]:
			var rest := rig.get_bone_rest(rig.find_bone("J_Head")).affine_inverse() * rig.get_bone_rest(rig.find_bone(FEATURES[i]))
			var distance := face[i].origin.distance_to(rest.origin)
			worst = maxf(worst, distance)
			if distance > 0.003:
				failures[state + " " + str(FEATURES[i])] = distance
		samples += 1

func run() -> void:
	lab = preload("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	for i in 24:
		await physics_frame
	lab._set_combat_audio(false)
	player = lab.player
	rig = player.skeleton
	player.scripted_input = true
	var entry: Dictionary = lab.CrossPollinator.shot_clip_entry(lab.WeaponSource.research_root())
	player.clear_prepared_crossbow_clips()
	var poses := {}
	for slot in lab.FIELD_SET:
		var label: String = lab.FIELD_SET[slot]
		lab._select_weapon(slot)
		lab.reset_player()
		await ticks(20, "idle")
		if lab._equipped_weapon != slot:
			failures[label + " selection"] = lab._equipped_weapon
		player.requested_direction = Vector2.RIGHT
		player.requested_run = false
		await ticks(37, "walk")
		if player.rifle.motion._mode != "walk/":
			failures[label + " walk"] = player.rifle.motion._mode
		player.requested_run = true
		await ticks(45, "run")
		if player.rifle.motion._mode != "run/":
			failures[label + " run"] = player.rifle.motion._mode
		player._q = true
		await ticks(24, "aim")
		poses[label + " aim"] = pose()
		player.attack(true)
		await ticks(5, "fire")
		poses[label + " fire"] = pose()
		player.attack(false)
		player._q = false
		await ticks(46, "recovery")
		if player.rifle.face._weight != 0.0:
			failures[label + " stuck expression"] = player.rifle.face._weight
		player.rifle.begin_reload()
		await ticks(26, "reload")
		if player.rifle.action != "reload":
			failures[label + " reload"] = player.rifle.action
		player.requested_direction = Vector2.ZERO
		await ticks(15, "stop")
	var scene: Node3D = player._prepared_crossbow_clips.get(entry.path)
	if scene == null:
		failures["missing shared crossbow source"] = true
	var warm = lab.Rifle.Face.new()
	warm.setup(player)
	if warm._expression != player.rifle.face._expression or player._prepared_crossbow_clips.get(entry.path) != scene:
		failures["warm expression changed or consumed source"] = true
	lab._select_weapon(lab.Weapon.CROSS_POLLINATOR)
	if is_instance_valid(scene) or player._prepared_crossbow_clips.has(entry.path):
		failures["source retained after crossbow import"] = true
	var loaded = lab.Rifle.Face.new()
	loaded.setup(player)
	if loaded._expression.size() != warm._expression.size() or warm._expression.is_empty():
		failures["loaded expression size"] = true
	else:
		for i in warm._expression.size():
			if not warm._expression[i].is_equal_approx(loaded._expression[i]):
				failures["loaded expression mismatch"] = i
	lab.reset_player()
	await ticks(30, "switch")
	player.attack(true)
	await ticks(4, "crossbow")
	if player.rifle != null or player.active_clip != "NativeCrossPollinatorShot":
		failures["reference clip"] = player.active_clip
	var reference := pose()
	if reference[1].basis.z.length() > 0.05 or reference[0].basis.z.length() < 1.2:
		failures["crossbow squint"] = reference[1].basis.z.length()
	for state: String in poses:
		for i in FEATURES.size():
			var t: Transform3D = poses[state][i]
			var ref := reference[i]
			var error := maxf(t.origin.distance_to(ref.origin), maxf(t.basis.x.distance_to(ref.basis.x),
				maxf(t.basis.y.distance_to(ref.basis.y), t.basis.z.distance_to(ref.basis.z))))
			if error > 0.001:
				failures[state + " " + str(FEATURES[i])] = error
	print("FIELD_FACE samples=", samples, " max_offset=", worst, " compared=", poses.size(), " failures=", failures)
	lab.free()
	quit(int(not failures.is_empty()))

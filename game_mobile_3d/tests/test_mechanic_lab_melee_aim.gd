extends SceneTree

const Lab := preload("res://scenes/dev/MechanicLab.tscn")

var failures: Array[String] = []

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		Engine.physics_ticks_per_second = int(args[0])
	run.call_deferred()

func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
		printerr("FAIL ", message)

func attack(pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = KEY_E
	event.pressed = pressed
	root.push_input(event, true)

func run() -> void:
	var lab = Lab.instantiate()
	root.add_child(lab)
	current_scene = lab
	for frame in ceili(Engine.physics_ticks_per_second * 0.2):
		await physics_frame
	var menu := lab.get_node("HUD/Weapon") as OptionButton
	var pickaxe: int = lab.Weapon.PICKAXE
	menu.select(pickaxe)
	menu.item_selected.emit(pickaxe)
	check(lab.player.clips.has("NativePickaxeAttack3"), "The lab equips the native Pickaxe combo")
	if failures.is_empty():
		await replay(lab, false)
		await replay(lab, true)
		await replay_outline_handoff(lab, lab.Weapon.SABRE)
		await replay_outline_handoff(lab, lab.Weapon.BOW)
		await replay_manual_aim(lab, false)
		await replay_manual_aim(lab, true)
		await replay_manual_aim(lab, false, true)
		await replay_manual_aim(lab, true, true)
		await replay_released_manual_aim(lab)
		await replay_manual_combo_handoff(lab)
	print("MECHANIC_LAB_MELEE_AIM ", JSON.stringify({"hz": Engine.physics_ticks_per_second, "failures": failures}))
	quit(0 if failures.is_empty() else 1)



func replay_manual_combo_handoff(lab: Node3D) -> void:
	lab.reset_player()
	lab._select_weapon(lab.Weapon.SABRE)
	var rate := Engine.physics_ticks_per_second
	for frame in ceili(rate * 0.20):
		await physics_frame
	var group := lab.get_node("Zombies")
	var player: CharacterBody3D = lab.player
	var origin := player.global_position
	var targets: Array[CharacterBody3D] = []
	for offset: Vector3 in [Vector3(-0.16, 0, 1.20), Vector3(0.30, 0, 1.70)]:
		lab.get_node("HUD/SpawnZombie").pressed.emit()
		var target: CharacterBody3D = group.get_children().back()
		target.set_physics_process(false)
		target.global_position = origin + offset
		target.health = 100
		targets.append(target)
	player.visual.rotation.y = atan2(-0.16, 1.20)
	attack(true)
	await physics_frame
	var first_serial: int = player.combo.serial
	for frame in rate:
		await physics_frame
		if targets[0].health < 100:
			break
	check(targets[0].health == 88, "The first Sabre strike lands on the automatic target")
	var turn := InputEventKey.new()
	turn.physical_keycode = KEY_Q
	turn.pressed = true
	root.push_input(turn, true)
	for frame in rate:
		await physics_frame
		if player.combo.serial != first_serial:
			break
	var chained_serial: int = player.combo.serial
	var heading: Vector3 = player.visual.global_basis.z
	var windup: bool = player.combo.ground_windup_active()
	check(chained_serial != first_serial and windup and player.combat_requested,
		"Q stays down until the second Sabre strike is accepted")
	targets[1].global_position = origin + heading * 1.70
	targets[0].health = 100
	targets[1].health = 100
	turn.pressed = false
	root.push_input(turn, true)
	attack(false)
	var held_after_release: bool = player.keeps_manual_melee_aim(chained_serial)
	for frame in rate:
		await physics_frame
		if targets[0].health < 100 or targets[1].health < 100:
			break
	var heading_error := rad_to_deg(heading.angle_to(player.visual.global_basis.z))
	var hp := [targets[0].health, targets[1].health]
	print("MANUAL_CHAIN_AIM ", JSON.stringify({"hz": rate, "first_serial": first_serial,
		"chained_serial": chained_serial, "manual_aim": held_after_release, "hp": hp, "turn_deg": heading_error}))
	check(held_after_release and heading_error < 0.1 and hp[1] == 86,
		"The new strike keeps the manual heading sampled when the combo advanced")
	for target in targets:
		target.free()


func replay_released_manual_aim(lab: Node3D) -> void:
	lab.reset_player()
	lab._select_weapon(lab.Weapon.SABRE)
	var rate := Engine.physics_ticks_per_second
	for frame in roundi(0.20 * rate):
		await physics_frame
	var player: CharacterBody3D = lab.player
	var group := lab.get_node("Zombies")
	var origin := player.global_position
	var targets: Array[CharacterBody3D] = []
	for offset: Vector3 in [Vector3(-0.16, 0.0, 1.20), Vector3(0.16, 0.0, 1.60)]:
		lab.get_node("HUD/SpawnZombie").pressed.emit()
		var target: CharacterBody3D = group.get_children().back()
		target.set_physics_process(false)
		target.global_position = origin + offset
		target.health = 100
		targets.append(target)
	player.visual.rotation.y = atan2(-0.16, 1.20)
	attack(true)
	await physics_frame
	attack(false)
	check(group._aim_target == targets[0], "A tap starts on the closer automatically targeted zombie")
	var turn := InputEventKey.new()
	turn.physical_keycode = KEY_Q
	turn.pressed = true
	root.push_input(turn, true)
	for frame in roundi(0.066 * rate):
		await physics_frame
	check(targets.all(func(target): return target.health == 100), "The player releases Q before the Sabre strike hits")
	var heading: Vector3 = player.visual.global_basis.z
	turn.pressed = false
	root.push_input(turn, true)
	for frame in roundi(0.21 * rate):
		await physics_frame
		if targets.any(func(target): return target.health < 100):
			break
	var hp := [targets[0].health, targets[1].health]
	var turn_error: float = heading.angle_to(player.visual.global_basis.z)
	check(hp == [96, 88] and turn_error < deg_to_rad(0.1),
		"The current strike still follows the direction set before releasing Q")
	print("RELEASED_MANUAL_SABRE hp=", hp, " yaw_change_deg=", rad_to_deg(turn_error))
	for frame in rate:
		await physics_frame
	attack(true)
	await physics_frame
	attack(false)
	check(group._aim_target == targets[0], "The next strike can auto-aim again")
	for frame in rate:
		await physics_frame
	for target in targets:
		target.free()


func replay_manual_aim(lab: Node3D, covered: bool, crowd := false) -> void:
	lab.reset_player()
	lab._select_weapon(lab.Weapon.SABRE)
	for frame in ceili(Engine.physics_ticks_per_second * 0.2):
		await physics_frame
	var player: CharacterBody3D = lab.player
	var group := lab.get_node("Zombies") as Node3D
	var origin := player.global_position
	var targets: Array[CharacterBody3D] = []
	for offset: Vector3 in [Vector3(-0.32, 0, 1.15), Vector3(0.36, 0, 1.68)]:
		lab.get_node("HUD/SpawnZombie").pressed.emit()
		var zombie := group.get_children().back() as CharacterBody3D
		zombie.set_physics_process(false)
		zombie.global_position = origin + offset
		zombie.set("health", 100)
		targets.append(zombie)
	if crowd:
		group.set("has_living_crowd", true)
		group._watch_lab_sight_geometry()
		check(group.has_verified_lab_floor(lab.get_node("Ground/Collision")),
			"The crowded melee fixture starts with verified terrain")
	attack(true)
	await physics_frame
	attack(false)
	check(group.get("_aim_target") == targets[0], "Sabre begins with the closer automatic target")
	var cover: StaticBody3D
	if covered:
		cover = StaticBody3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(0.45, 2.1, 0.2)
		var collision := CollisionShape3D.new()
		collision.shape = shape
		cover.add_child(collision)
		lab.add_child(cover)
		cover.global_position = origin + Vector3(0.27, 1.0, 1.22)
		if crowd:
			check(not group.has_verified_lab_floor(lab.get_node("Ground/Collision")),
				"A blocker added during windup invalidates the verified terrain")
	var turn := InputEventKey.new()
	turn.physical_keycode = KEY_Q
	turn.pressed = true
	root.push_input(turn, true)
	await physics_frame
	check(player.combat_requested and player.turn_axis > 0.0, "The real Q press overrides auto-aim")
	for frame in ceili(Engine.physics_ticks_per_second * 0.50):
		await physics_frame
		if targets[0].get("health") < 100 or targets[1].get("health") < 100:
			break
	var heading: Vector3 = player.visual.global_basis.z
	var auto_angle := heading.angle_to(targets[0].global_position - origin)
	var manual_angle := heading.angle_to(targets[1].global_position - origin)
	check(manual_angle < auto_angle, "The manual turn puts the intended target closer to the strike heading")
	print("MANUAL_SABRE_AIM ", JSON.stringify({"covered": covered, "automatic_hp": targets[0].get("health"),
		"manual_hp": targets[1].get("health"), "automatic_angle_deg": rad_to_deg(auto_angle),
		"manual_angle_deg": rad_to_deg(manual_angle), "crowd": crowd}))
	if covered:
		check(targets[0].get("health") == 88 and targets[1].get("health") == 100,
			"Cover excludes the manually aligned target before choosing the direct hit")
		cover.free()
	else:
		check(targets[0].get("health") == 96 and targets[1].get("health") == 88,
			"The manual target takes the full hit and the previous automatic target takes splash")
	turn.pressed = false
	root.push_input(turn, true)
	for target in targets:
		target.free()
	if crowd:
		group.set("has_living_crowd", false)

func replay(lab: Node3D, move_inside: bool) -> void:
	lab.reset_player()
	for frame in ceili(Engine.physics_ticks_per_second * 0.2):
		await physics_frame
	var group = lab.get_node("Zombies")
	var origin: Vector3 = lab.player.global_position
	var zombies: Array[CharacterBody3D] = []
	for offset in [Vector3(0.0, 0.0, 0.95), Vector3(2.35, 0.0, 0.20)]:
		lab.get_node("HUD/SpawnZombie").pressed.emit()
		if group.get_child_count() == zombies.size():
			check(false, "The melee aim fixture spawns both targets")
			return
		var target: CharacterBody3D = group.get_children().back()
		target.set_physics_process(false)
		target.set("health", 100)
		target.global_position = origin + offset
		zombies.append(target)
	var close := zombies[0]
	var reachable := zombies[1]
	var clips: Array[String] = []
	var accepted := func(_index, clip, _serial): clips.append(clip)
	lab.player.attack_accepted.connect(accepted)
	attack(true)
	for frame in 5 * Engine.physics_ticks_per_second:
		await physics_frame
		if clips.size() == 2 and move_inside:
			close.global_position.z = origin.z + 1.85
		if clips.size() == 3:
			break
	attack(false)
	check(clips == ["NativePickaxeAttack1", "NativePickaxeAttack2", "NativePickaxeAttack3"],
		"Held E enters the third strike after the two light Pickaxe hits")
	check(int(close.get("health")) == 68 and int(reachable.get("health")) == 100,
		"The first two strikes still hit the closest target")
	if move_inside:
		await physics_frame
		check(group._aim_target == close, "The finisher initially locks the closer target inside its strike area")
		close.global_position.z = origin.z + 0.95
	await physics_frame
	check(group._aim_target == reachable, "The finisher selects a target it can reach (moved inside: %s)" % move_inside)
	await process_frame
	await process_frame
	var outline := lab.find_child("AimTargetOutline", true, false) as MeshInstance3D
	check(outline != null and outline.is_visible_in_tree() and outline.get_parent() == reachable.get("_mesh"),
		"The windup outline follows the reachable target after retargeting")
	for frame in Engine.physics_ticks_per_second:
		await physics_frame
	print("PICKAXE_FINISHER ", JSON.stringify({"moved_inside": move_inside,
		"close_hp": close.get("health"), "reachable_hp": reachable.get("health")}))
	check(int(close.get("health")) == 68 and int(reachable.get("health")) == 76,
		"The finisher lands one full hit on the reachable target (moved inside: %s)" % move_inside)
	check(is_instance_valid(outline) and not outline.visible,
		"The target outline releases when the windup ends")
	lab.player.attack_accepted.disconnect(accepted)
	for zombie in zombies:
		zombie.free()


func replay_outline_handoff(lab: Node3D, slot: int) -> void:
	lab.reset_player()
	for frame in ceili(Engine.physics_ticks_per_second * 0.2):
		await physics_frame
	lab._select_weapon(slot)
	var bow: bool = slot == lab.Weapon.BOW
	var group := lab.get_node("Zombies")
	lab.get_node("HUD/SpawnZombie").pressed.emit()
	if group.get_child_count() != 1:
		check(false, "The target outline handoff has one stationary zombie")
		return
	var target: CharacterBody3D = group.get_child(0)
	target.set_physics_process(false)
	target.set("health", 100)
	target.global_position = lab.player.global_position + Vector3.BACK * (4.2 if bow else 1.55)
	for frame in ceili(Engine.physics_ticks_per_second * 0.2):
		await physics_frame
	var contact_times: Array[float] = []
	var on_grounded := func(_index, _clip, _serial, time: float): contact_times.append(time)
	var on_release := func(_serial, _charged, _target): contact_times.append(lab.player.bow_release_pose_time)
	lab.player.grounded_sabre_impact.connect(on_grounded)
	lab.player.bow_released.connect(on_release)
	var samples: Array[Dictionary] = []
	var on_frame := func():
		var outline := group.get("_target_outline") as MeshInstance3D
		var drawn: bool = is_instance_valid(outline) and outline.is_visible_in_tree() and outline.get_parent() == target.get("_mesh")
		samples.append({"clock": lab.player.render_presenter.display_clock, "drawn": drawn})
	process_frame.connect(on_frame)
	attack(true)
	for frame in ceili(Engine.physics_ticks_per_second * (0.75 if bow else 0.03)):
		await physics_frame
	attack(false)
	for frame in ceili(Engine.physics_ticks_per_second * 0.50):
		await physics_frame
	process_frame.disconnect(on_frame)
	lab.player.grounded_sabre_impact.disconnect(on_grounded)
	lab.player.bow_released.disconnect(on_release)
	var cue := "Bow release" if bow else "Sabre impact"
	check(contact_times.size() == 1 and int(target.get("health")) < 100, "%s reaches the test target" % cue)
	if not contact_times.is_empty():
		var time: float = contact_times.front()
		var showed_windup := false
		var early_gaps := 0
		var late_frames := 0
		for sample in samples:
			var before: bool = sample.clock < time - 0.000001
			if before:
				showed_windup = showed_windup or sample.drawn
				if showed_windup and not sample.drawn:
					early_gaps += 1
			elif sample.drawn:
				late_frames += 1
		check(showed_windup and early_gaps == 0 and late_frames == 0,
			"%s holds its aim outline until the presented pose (early gaps %d, late frames %d)" % [cue, early_gaps, late_frames])
	target.free()


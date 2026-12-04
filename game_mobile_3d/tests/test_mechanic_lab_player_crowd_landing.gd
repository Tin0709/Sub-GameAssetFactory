extends "res://tests/test_mechanic_lab_step_up.gd"

func run() -> void:
	var lab := LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	lab._set_combat_audio(false)
	await check_drop(lab, "Adult", [Vector3.ZERO], false)
	await check_drop(lab, "Baby", [Vector3.ZERO], true)
	var wall := add_box(lab, Vector3(3.0, 4.0, 0.2), Vector3(0.0, 2.0, 0.72))
	await check_drop(lab, "Two adults by a wall", [Vector3(-0.42, 0.0, 0.0),
		Vector3(0.42, 0.0, 0.0)], false)
	wall.free()
	var step := add_box(lab, Vector3(2.0, 1.0, 2.0), Vector3(0.0, 0.5, 0.0))
	await check_drop(lab, "Stone step", [], false, 1.0)
	step.free()
	await check_supported_jump(lab)
	print("PLAYER_CROWD_LANDING checks=", checks, " failures=", failures)
	lab.free()
	quit(0 if failures.is_empty() else 1)

func check_drop(lab, label: String, positions: Array, baby: bool, floor_height := 0.0) -> void:
	var player = lab.player
	var group: Node = lab.get_node("Zombies")
	player._reset_map_actor_at(Vector3(0.0, floor_height + 0.03, 0.0))
	await tick(8)
	check(player.drop_for_lab(3.0), label + " starts a drop from real floor support")
	for at: Vector3 in positions:
		var created: bool = group.spawn(player, Basis.IDENTITY, lab.get_node("CombatEffects"), true, baby)
		check(created, label + " has a source zombie capsule")
		if created:
			var zombie := group.get_child(group.get_child_count() - 1) as CharacterBody3D
			zombie.global_position = at
			zombie.reset_physics_interpolation()
			zombie.set_physics_process(false)

	var false_ground_ticks := 0
	var grounded_tick := 0
	var physical_support_ticks := 0
	for index in 90:
		await physics_frame
		if player.global_position.y > floor_height + 0.05:
			physical_support_ticks += int(player.is_on_floor())
			false_ground_ticks += int(player._grounded)
		elif player._grounded:
			grounded_tick = index + 1
			break
	print("PLAYER_DROP ", label, " real_floor_tick=", grounded_tick,
		" false_ground_ticks=", false_ground_ticks, " capsule_support_ticks=", physical_support_ticks,
		" position=", player.global_position)
	check(false_ground_ticks == 0, label + " does not trigger a landing above level geometry")
	check(grounded_tick > 0 and grounded_tick <= 66, label + " reaches the real floor promptly")
	for zombie in group.get_children():
		zombie.free()

func check_supported_jump(lab) -> void:
	var player = lab.player
	var group := lab.get_node("Zombies") as Node
	player.scripted_input = true
	player._reset_map_actor_at(Vector3(0.0, 0.03, 0.0))
	await tick(8)
	check(player.drop_for_lab(3.0), "The push-off fixture drops from real floor support")
	for x in [-0.42, 0.42]:
		var created: bool = group.spawn(player, Basis.IDENTITY, lab.get_node("CombatEffects"), true, false)
		check(created, "The push-off fixture has an adult capsule")
		if created:
			var zombie := group.get_child(group.get_child_count() - 1) as CharacterBody3D
			zombie.position = Vector3(x, 0.0, 0.0)
			zombie.reset_physics_interpolation()
			zombie.set_physics_process(false)

	check(await wait_for_crowd_support(player), "The adults catch the player above the level floor")
	var height: float = player.global_position.y
	check(height > 1.0 and not player.has_ground_support(), "Capsule support remains distinct from level support")
	player.requested_jump = true
	await tick(2)
	var pushed_off: bool = player.global_position.y > height + 0.15 and player._jump_stage == "JumpTakeoff"
	check(pushed_off, "A fresh jump press pushes off the living capsules through the normal jump pose")
	player.requested_jump = false
	if pushed_off:
		check(await wait_for_crowd_support(player), "The player can return to the capsules before touching the level")
		height = player.global_position.y
		player.requested_jump = true
		await tick(2)
		check(player.global_position.y < height + 0.08 and player._jump_stage != "JumpTakeoff",
			"A second jump press on the same crowd cannot launch again")
		player.requested_jump = false
	for zombie in group.get_children():
		zombie.free()
	for i in 120:
		if player.has_ground_support():
			break
		await physics_frame
	check(player.has_ground_support(), "The player regains real floor support")
	check(player._crowd_push_off_available, "Real floor support rearms the next crowd push-off")
	player.scripted_input = false

func wait_for_crowd_support(player) -> bool:
	for i in 100:
		if not player._crowd_support.is_zero_approx():
			return true
		await physics_frame
	return false

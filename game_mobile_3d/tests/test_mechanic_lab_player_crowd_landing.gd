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

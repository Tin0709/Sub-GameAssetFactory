extends "res://tests/test_mechanic_lab_zombie_detour.gd"

func pick(menu: OptionButton, percent: int) -> void:
	menu.select(menu.get_item_index(percent))
	menu.item_selected.emit(menu.selected)

func run() -> void:
	var lab = LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	lab._set_combat_audio(false)
	lab.player.scripted_input = true
	lab.player._reset_map_actor_at(Vector3.ZERO)
	var group = lab.get_node("Zombies")
	var menu: OptionButton = lab.get_node("HUD/ZombieSight")
	if menu.get_selected_id() != 100:
		failures.append("Unexpected starting sight")
	pick(menu, 50)
	for i in 3:
		if not group.spawn(lab.player, Basis.IDENTITY, lab.get_node("CombatEffects"), true, i == 1, i == 2):
			quit(1)
			return
		var actor = group.get_child(i)
		actor.position = Vector3(0, 0.001, 23.0 if i == 1 else 16.0).rotated(Vector3.UP, TAU * i / 3.0)
		if actor._sight_radius_squared != (56.25 if i == 1 else 25.0):
			failures.append("Spawn did not inherit sight setting")
	for tick in 45:
		await physics_frame
	for actor in group.get_children():
		if actor._target_aggressive:
			failures.append("Detected beyond short radius")
	pick(menu, 200)
	var saved: Dictionary = lab._capture_tuning()
	for tick in 60:
		await physics_frame
	for actor in group.get_children():
		if not actor._target_aggressive:
			failures.append("Failed long-range detection " + str(actor.name))
	pick(menu, 50)
	for tick in 30:
		await physics_frame
	for actor in group.get_children():
		if not actor._target_aggressive:
			failures.append("Range change bypassed loss delay")
	for tick in 110:
		await physics_frame
	for actor in group.get_children():
		# Baby covers 17 blocks during the two-second memory window.
		if actor.is_baby:
			if not actor._target_aggressive or not actor._target_visible:
				failures.append("Baby failed to reacquire during pursuit")
		elif actor._target_aggressive:
			failures.append("Chase persisted outside new radius " + str(actor.name))
	lab.player._reset_map_actor_at(Vector3(35, 0, 0))
	for tick in 140:
		await physics_frame
	if group.get_child(1)._target_aggressive:
		failures.append("Baby continued pursuit after losing sight completely")
	if not lab._apply_tuning(saved) or group._lab_sight_percent != 200:
		failures.append("Sight preset restore failed")
	saved.erase("zombie_sight")
	if not lab._apply_tuning(saved) or group._lab_sight_percent != 100:
		failures.append("Old preset should restore standard sight")
	print("SIGHT_CONTROL failures=", failures)
	quit(int(not failures.is_empty()))

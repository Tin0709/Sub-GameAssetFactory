extends "res://tests/test_mechanic_lab_zombie_detour.gd"

func run() -> void:
	for hz in [30, 60, 120]:
		Engine.physics_ticks_per_second = hz
		await trial(hz)
	print("SIGHT_WALL ", failures)
	quit(int(not failures.is_empty()))

func trial(hz: int) -> void:
	var lab = LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	lab._set_combat_audio(false)
	lab.player.scripted_input = true
	lab.player._reset_map_actor_at(Vector3.ZERO)
	var group = lab.get_node("Zombies")
	var menu: OptionButton = lab.get_node("HUD/ZombieSight")
	menu.select(menu.get_item_index(200))
	menu.item_selected.emit(menu.selected)
	add_wall(lab, Vector3(0, 2, 5), Vector3(10, 4, 1), 0)
	for i in 3:
		if not group.spawn(lab.player, Basis.IDENTITY, lab.get_node("CombatEffects"), true, i == 1, i == 2):
			failures.append("Spawn failed")
			lab.free()
			return
		group.get_child(i).position = Vector3((i - 1) * 2, 0.001, 26 if i == 1 else 14)
	for tick in hz:
		await physics_frame
	for actor in group.get_children():
		if actor._target_visible or actor._target_aggressive:
			failures.append("Through wall "+str(actor.name))
	lab.player._reset_map_actor_at(Vector3(10, 0, 0))
	for tick in roundi(hz * 0.7):
		await physics_frame
	for actor in group.get_children():
		if not actor._target_aggressive:
			failures.append("Opening missed "+str(actor.name))
	lab.player._reset_map_actor_at(Vector3(-3, 0, 0))
	for tick in roundi(hz * 0.5):
		await physics_frame
	for actor in group.get_children():
		if actor._target_visible or not actor._target_aggressive or absf(actor._last_seen_position.x - 10.0) > 0.1:
			failures.append("Hidden position leaked "+str(actor.name))
	# Baby can round the corner within the two-second memory window.
	# Check the wall independently of the AI's cached visibility flag.
	var wall_box := AABB(Vector3(-5, 0, 4.5), Vector3(10, 4, 1))
	for tick in roundi(hz * 1.8):
		await physics_frame
		var baby = group.get_child(1)
		if baby._last_seen_position.x < 0.0:
			if wall_box.intersects_segment(baby.combat_center(), Vector3(-3, 1, 0)) != null:
				failures.append("Baby learned the new position behind cover")
	for actor in group.get_children():
		if actor.is_baby:
			if not actor._target_visible or not actor._target_aggressive or actor._last_seen_position.x > -2.9:
				failures.append("Baby failed to reacquire after rounding the corner")
		elif actor._target_aggressive or actor.telegraph_serial > 0:
			failures.append("Failed to disengage "+str(actor.name))
	print("WALL ", hz, " ", failures)
	lab.free()

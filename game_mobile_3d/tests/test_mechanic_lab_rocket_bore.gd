extends SceneTree
## Shoulder-only contacts through real weapon input. Freeze AI to isolate overlap.

func _initialize():
	run.call_deferred()

func run():
	var lab = load("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	lab._set_combat_audio(false)
	var p = lab.player
	p.scripted_input = true
	for i in 15: await physics_frame
	var menu = lab.get_node("HUD/Weapon")
	menu.select(lab.Weapon.ROCKET_JUMPER)
	menu.item_selected.emit(menu.selected)
	var r = lab._rifle
	var group = lab.get_node("Zombies")
	group._load_baby_assets()
	if not group.prepare_mossy_wave():
		quit(2)
		return
	var failed := []
	for kind in ["adult", "mossy", "baby", "baby_high", "beside", "adult_kill", "mossy_kill", "baby_high_kill"]:
		lab.reset_player()
		p.scripted_input = true
		p.visual.rotation.y = 0.0
		p.hybrid_motion.facing.reset(0.0)
		p._q = true
		p._c = true
		for i in 30: await physics_frame
		# The outside edge of the capsule intersects the shoulder tube only.
		var pos: Vector3 = p.global_position + Vector3(-0.69, 0, 0.70)
		if kind == "beside": pos.x -= 0.35
		if kind.begins_with("baby_high"): pos += Vector3(0.115, 0.896, 0.16)
		group._spawn_at(pos,Vector3(0,pos.y,0),p,lab.get_node("CombatEffects"),true,kind.begins_with("baby"),kind.begins_with("mossy"))
		var a = group.get_child(-1)
		a.set_physics_process(false)
		a.global_position = pos
		# Check both sides of the one-shot boundary on all three rigs.
		a.max_health = 106
		var lethal: bool = kind.ends_with("_kill")
		a.health = 105 if lethal else 106
		for i in 3: await physics_frame
		var tip: Vector3 = r.mount.to_global(r.profile.tip)
		var base: Vector3 = p.global_position + Vector3.UP * 1.25
		var space = lab.get_world_3d().direct_space_state
		var direct = space.intersect_ray(PhysicsRayQueryParameters3D.create(base,tip,4))
		var bore = space.intersect_ray(PhysicsRayQueryParameters3D.create(tip-r.mount.global_basis.y*1.30,tip,4))
		p.attack(true)
		await physics_frame
		p.attack(false)
		var rocket = r.rocket
		tip = rocket.start
		var blocked: bool = kind not in ["baby","beside"]
		print("BORE ", [kind, rocket.detonated, rocket.cursor, a._hit_index, a.health])
		if r.shots != 1 or not direct.is_empty() or bore.has("position") != blocked or rocket.detonated != blocked:
			failed.append([kind,"contact"])
		if blocked and not bore.is_empty() and (rocket.cursor.distance_to(bore.position)>0.015 or rocket._flashing or rocket.wall_mode):
			failed.append([kind,"impact"])
		for i in 5: await physics_frame
		var expected_hp := (0 if lethal else 1) if blocked else 106
		if a._hit_index != int(blocked) or a.health != expected_hp:
			failed.append([kind,"damage"])
		if (a.health <= 0) != lethal: failed.append([kind,"survival"])
		if blocked and rocket.stream.visible_instance_count != 0: failed.append("trail")
		if not blocked and (rocket.detonated or rocket.cursor.distance_to(tip)<0.9): failed.append("flight")
		a.queue_free()
		await physics_frame
	check_shared_core(lab, failed)
	lab.free()
	print("ROCKET_BORE ",failed)
	quit(int(not failed.is_empty()))

func check_shared_core(lab, failed: Array) -> void:
	# Two non-overlapping bodies share one core. A third is on the
	# original splash curve and should only receive one hit.
	var p = lab.player
	var group = lab.get_node("Zombies")
	var center: Vector3 = p.global_position + Vector3(4, 0, 4)
	var offsets := [Vector3.LEFT * 0.44, Vector3.RIGHT * 0.30, Vector3.BACK]
	var actors := []
	var feet := {}
	for i in offsets.size():
		var pos: Vector3 = center + offsets[i]
		group._spawn_at(pos, p.global_position, p, lab.get_node("CombatEffects"), true, i == 1, i == 2)
		var actor = group.get_child(-1)
		actor.set_physics_process(false)
		actor.global_position = pos
		actor.max_health = 105
		actor.health = 105
		actors.append(actor)
		feet[actor] = pos
	var rocket = lab._rifle.rocket
	rocket.serial += 1
	rocket.burst(center + Vector3.UP * 0.5, actors + [actors[2]], Vector3.BACK, feet)
	for i in actors.size():
		if actors[i].health != [0, 0, 83][i] or actors[i]._hit_index != 1:
			failed.append(["shared core", i, actors[i].health, actors[i]._hit_index])

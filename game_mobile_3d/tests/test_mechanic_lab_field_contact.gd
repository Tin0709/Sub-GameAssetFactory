extends "res://tests/test_mechanic_lab_zombie_detour.gd"
## Check the first presented pose, not just the authoritative hitscan.

var lab
var group
var points: Array[Vector3] = []
var trials := 0

func run() -> void:
	lab = LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	lab.player.scripted_input = true
	lab._set_combat_audio(false)
	group = lab.get_node("Zombies")
	group.sabre_contact.connect(func(point, _direction, _clip, _index, _serial, _lethal): points.append(point))
	for i in 20:
		await physics_frame
	for slot in lab.FIELD_SET:
		lab._select_weapon(slot)
		if lab._equipped_weapon != slot:
			failures.append("Field Set unavailable %s" % slot)
			continue
		for yaw in [PI, PI * 0.5, 0.0]:
			await fire(1.25, yaw)
			await fire(3.55, yaw)
	lab.free()
	print("FIELD_CONTACT trials=", trials, " failures=", failures)
	quit(int(not failures.is_empty()))

func fire(distance: float, yaw: float) -> void:
	trials += 1
	lab.reset_player()
	var player = lab.player
	var rifle = player.rifle
	var fx = rifle.fx
	var direction := Vector3.BACK
	player.visual.rotation.y = yaw
	player.hybrid_motion.facing.reset(yaw)
	group._spawn_at(player.global_position + direction * distance, player.global_position,
		player, lab.get_node("CombatEffects"), false)
	var target = group.get_child(-1)
	target.set_physics_process(false)
	target.max_health = 100
	target.health = 100
	target.animation.play(target._living_clip(ZOMBIE.IDLE), 0.0)
	target.animation.advance(0.0)
	for i in 12:
		await physics_frame
	points.clear()
	player.attack(true)
	var label := "%s %.2f m %.0f deg" % [rifle._selected, distance, rad_to_deg(yaw)]
	for frame in 16:
		await process_frame
		if DisplayServer.get_name() == "headless":
			# SceneTree timers run after the presenter and the FX process.
			await create_timer(0.0).timeout
		else:
			await RenderingServer.frame_post_draw
		if rifle.shots == 0:
			continue
		player.attack(false)
		var pulse = fx._groups[fx._current]
		var presenter = player.render_presenter
		var mount: Transform3D = presenter.display_meshes[rifle.mesh_index]
		var tip: Vector3 = mount * rifle.profile.tip
		if rifle.shots != 1 or points.size() != 1 or target.health >= 100 or not pulse.hit_actor:
			failures.append(label + " expected one confirmed hit")
		elif (tip - presenter.display_actor).dot(direction) < 0.9:
			failures.append(label + " muzzle still facing away")
		elif distance < 1.5:
			if lab._ranged_wall_mount != rifle.mount or not lab._body_wall_mask._active.is_empty():
				failures.append(label + " cover should affect only the barrel")
			if pulse.shown_contacts == 0 or fx._ribbons.multimesh.visible_instance_count != 0:
				failures.append(label + " expected immediate contact without a reverse dash")
			if fx._flash.origin.distance_to(points[0]) > 0.01 or not fx._pulse.visible:
				failures.append(label + " flash beyond contact")
		elif lab._ranged_wall_mount != null:
			failures.append(label + " stale close target cover")
		elif pulse.origin.distance_to(tip) > 0.001 or fx._ribbons.multimesh.visible_instance_count == 0:
			failures.append(label + " expected forward dash from displayed muzzle")
		break
	if rifle.shots == 0:
		failures.append(label + " trigger timeout")
	target.free()
	await physics_frame

extends "res://tests/test_mechanic_lab_zombie_detour.gd"
## Local Field Set. Silent Dummy mixer, real player input and static collision.
var lab
var trials := 0
var chips: Array[Vector3] = []

func run() -> void:
	if AudioServer.get_driver_name() != "Dummy":
		quit(2)
		return
	lab = LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	lab.player.scripted_input = true
	lab._set_combat_audio(true)
	for frame in 20:
		await physics_frame
	for slot in lab.FIELD_SET:
		lab._select_weapon(slot)
		if lab._equipped_weapon != slot:
			failures.append("Missing Field Set %s" % slot)
			continue
		if lab._combat_audio._stone_chips.is_empty():
			failures.append("No impact ready on equip")
		var fx = lab.player.rifle.fx
		if not fx.stone_struck.is_connected(record_chip):
			fx.stone_struck.connect(record_chip)
		for angle in [0.0, -30.0, 30.0]:
			await fire(0.65, deg_to_rad(angle))
			await fire(1.04, deg_to_rad(angle))
		await fire(3.8, 0.0)
	lab._set_combat_audio(false)
	lab.free()
	# Dummy releases stopped audio playbacks on the real mixer clock.
	OS.delay_msec(200)
	await process_frame
	print("FIELD_COVER trials=", trials, " failures=", failures)
	quit(int(not failures.is_empty()))

func record_chip(point: Vector3, _generation: int) -> void:
	chips.append(point)

func fire(distance: float, yaw: float) -> void:
	trials += 1
	lab.reset_player()
	var p = lab.player
	p.visual.rotation.y = 0.0
	p.hybrid_motion.facing.reset(0.0)
	var rifle = p.rifle
	var fx = rifle.fx
	var near_wall := distance < 1.1
	var normal := Vector3.FORWARD.rotated(Vector3.UP, yaw)
	var face := Plane(normal, Vector3.BACK * distance)
	var wall := add_wall(lab, Vector3.BACK * distance + Vector3.UP * 1.25 - normal * 0.16,
		Vector3(4, 2.5, 0.32), yaw)
	var zombies = lab.get_node("Zombies")
	zombies._spawn_at(Vector3.BACK * (distance + 1.2), p.global_position, p, lab.get_node("CombatEffects"), false)
	var target = zombies.get_child(-1)
	target.set_physics_process(false)
	var hp: int = target.health
	for frame in 12:
		await physics_frame
	var label := "%s %.2f m %.0f deg" % [rifle._selected, distance, rad_to_deg(yaw)]
	chips.clear()
	var chip_start: int = lab._combat_audio._stone_next
	p.attack(true)
	var shown := 0
	for frame in 24:
		await process_frame
		await create_timer(0.0).timeout
		if rifle.shots == 0:
			continue
		p.attack(false)
		if rifle.shots > 1:
			break
		var pulse = fx._groups[fx._current]
		if shown == 0:
			if pulse.ends.size() != rifle.stats.rays or pulse.fans == 0 or pulse.hit_actor:
				failures.append(label + " missing wall contact")
			for end: Vector3 in pulse.ends:
				if absf(face.distance_to(end)) > 0.005:
					failures.append(label + " wrong face")
			if near_wall and (pulse.shown_contacts == 0 or fx._ribbons.multimesh.visible_instance_count != 0):
				failures.append(label + " missing immediate glint or reverse dash")
			if not near_wall and (pulse.shown_contacts != 0 or fx._ribbons.multimesh.visible_instance_count == 0):
				failures.append(label + " long flight missing")
		if face.distance_to(fx._flash.origin) < -0.001 or face.distance_to(pulse.origin) < -0.001:
			failures.append(label + " muzzle beyond wall")
		if fx._debris_mode != 2:
			var casing = fx._pool[(fx._cursor + fx.LIMIT - 1) % fx.LIMIT]
			if face.distance_to(casing.position) < -0.001:
				failures.append(label + " casing behind wall")
		for i in fx._smoke.multimesh.visible_instance_count:
			if face.distance_to(fx._smoke.multimesh.get_instance_transform(i).origin) < -0.001:
				failures.append(label + " smoke behind wall")
		var audible: bool = pulse.shown_contacts != 0
		if lab._combat_audio._stone_next - chip_start != int(audible):
			failures.append(label + " stone playback count")
		if chips.size() != int(audible):
			failures.append(label + " stone audio timing or count")
		shown += 1
		if pulse.age >= 0.05:
			break
	if shown == 0 or hp != target.health:
		failures.append(label + " no shot or damage through wall")
	target.free()
	wall.free()
	await physics_frame

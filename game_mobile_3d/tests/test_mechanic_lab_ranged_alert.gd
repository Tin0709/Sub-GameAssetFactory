extends "res://tests/test_mechanic_lab_zombie_detour.gd"
## Fire from outside normal sight. Move the shooter during flight and check
## the surviving victim investigates only the launch point. Run with Dummy.

var lab
var group
var cries := 0
var serial := 0
const SOURCE := Vector3(3, 0, 2)

func run() -> void:
	lab = LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	lab._set_combat_audio(false)
	lab.player.scripted_input = true
	group = lab.get_node("Zombies")
	group.prepare_mossy_wave()
	group._load_baby_assets()
	group.mossy_alert.connect(func(_where): cries += 1)
	await ticks(20)
	lab.player.set_physics_process(false)
	lab.set_process(false)
	group.set_lab_sight_percent(100)
	for slot in [lab.Weapon.CROSS_POLLINATOR, lab.Weapon.BOW, lab.Weapon.COPPER]:
		lab._select_weapon(slot)
		if lab._equipped_weapon != slot:
			failures.append("Weapon unavailable %d" % slot)
			continue
		for actions in [false, true]:
			group.set_actions_stuff_animation(actions)
			for kind in 3:
				await check_shot(slot, kind, actions)
				if slot != lab.Weapon.COPPER:
					await check_cover_timing(slot, kind, true)
					await check_cover_timing(slot, kind, false)
				if slot == lab.Weapon.BOW:
					await check_arrow_order(kind, true)
					await check_arrow_order(kind, false)
	await check_cover()
	lab.free()
	await physics_frame
	print("LAB_RANGED_ALERT_END trials=", serial, " failures=", failures)
	quit(int(not failures.is_empty() or serial != 54))

func ticks(count: int) -> void:
	for i in count:
		await physics_frame

func spawn_victim(kind: int, distance: float) -> ZOMBIE:
	var point := SOURCE + Vector3(0, 0.01, -distance)
	group._spawn_at(point, SOURCE, lab.player, lab.get_node("CombatEffects"), false, kind == 1, kind == 2)
	var z := group.get_child(-1) as ZOMBIE
	# Baby health is normally too low to observe an arrow's nonlethal reaction.
	z.max_health = 80
	z.health = z.max_health
	z._roam_wait = 20.0
	z.animation.play(z._living_clip(ZOMBIE.IDLE), 0.0)
	return z

func check_shot(slot: int, kind: int, actions: bool) -> void:
	var player = lab.player
	player.global_position = SOURCE
	var z := spawn_victim(kind, 18.0 if kind == 1 else 12.0)
	await ticks(12)
	var at := z.global_position
	var label := "%d/%d/%s" % [slot, kind, actions]
	if z._target_aggressive or z._target_visible:
		failures.append("Setup inside sight " + label)
	cries = 0
	serial += 1
	var center := z.combat_center()
	var start := SOURCE + Vector3.UP * 1.25
	var direction := start.direction_to(center)
	var muzzle := start + direction * 0.7
	match slot:
		lab.Weapon.CROSS_POLLINATOR:
			lab._crossbow.fire(muzzle, direction, serial, start)
		lab.Weapon.BOW:
			lab._bow.fire_arrow(muzzle, direction, serial, start, false)
		_:
			player.rifle._target = center
			player.rifle._fire(player)
	player.global_position.x += 22.0
	for i in 45:
		if z.health != z.max_health:
			break
		if z._target_aggressive:
			failures.append("Alert before contact " + label)
			break
		await physics_frame
	if z.health == z.max_health or z.health <= 0:
		failures.append("Expected nonlethal contact " + label)
		z.free()
		return
	var memory := z._last_seen_position
	var elapsed := 0
	var seen := false
	var best := 0.0
	var hz := Engine.physics_ticks_per_second
	for i in roundi(ZOMBIE.LAB_SIGHT_LOSS_DELAY * hz) + 6:
		if z._target_aggressive:
			elapsed += 1
		seen = seen or z._target_visible
		best = maxf(best, z.global_position.z - at.z)
		await physics_frame
	print("LAB_RANGED_ALERT ", label, " hp=", z.health, " ticks=", elapsed, " advance=", best, " cries=", cries)
	if absi(elapsed - roundi(ZOMBIE.LAB_SIGHT_LOSS_DELAY * hz)) > 1 or best < 1.0 or cries != int(kind == 2):
		failures.append("Wrong investigation duration, motion or alert sound " + label)
	if seen or (memory - SOURCE).slide(Vector3.UP).length() > 0.02 or z._target_aggressive or z.telegraph_serial > 0:
		failures.append("Tracked hidden target or stayed alert " + label)
	z.free()
	await physics_frame

func check_cover_timing(slot: int, kind: int, hide_in_flight: bool) -> void:
	# Run across a real sight boundary either before or just after impact.
	# Only the last unobstructed sample can supersede the launch point.
	var player = lab.player
	player.global_position = SOURCE
	var hz := Engine.physics_ticks_per_second
	var z := spawn_victim(kind, 9.5 if hide_in_flight else 7.5)
	var wall := add_wall(lab, SOURCE + Vector3(3.55, 1.5, -1.35), Vector3(6, 3, 0.2), 0.0)
	cries = 0
	await ticks(2)
	serial += 1
	var start := SOURCE + Vector3.UP * 1.15
	var dir := start.direction_to(z.combat_center())
	if slot == lab.Weapon.BOW:
		lab._bow.reset()
		lab._bow.fire_arrow(start + dir * 0.6, dir, serial, start, false)
	else:
		lab._crossbow.reset()
		lab._crossbow.fire(start + dir * 0.6, dir, serial, start)
	var last_clear := SOURCE
	var contact := -1
	var hidden := -1
	for i in hz:
		if hide_in_flight or contact >= 0:
			player.global_position.x += 6.0 / hz
		await physics_frame
		if z._target_visible:
			last_clear = player.global_position
		elif hidden < 0:
			hidden = i
		if contact < 0 and z.health < z.max_health:
			contact = i
			if not z._target_aggressive:
				failures.append("Unnoticed hit %d" % serial)
		if contact >= 0 and hidden >= 0:
			break
	var error := last_clear.distance_to(z._last_seen_position)
	if mini(contact, hidden) < 0 or (hidden < contact) != hide_in_flight or last_clear.distance_to(SOURCE) < 0.25:
		failures.append("Missing observation or wrong cover timing %d" % serial)
	elif error > 0.001 or not z._target_aggressive or z._target_visible or cries != int(kind == 2):
		failures.append("Lost sighting after impact %d" % serial)
	z.free()
	wall.free()
	await physics_frame

func check_arrow_order(kind: int, fast_second: bool) -> void:
	# Exercise the flight solver directly. Both damage events must land,
	# but only the more recent launch should determine the search point.
	lab.player.global_position = SOURCE
	var z := spawn_victim(kind, 22.0)
	cries = 0
	await ticks(10)
	serial += 1
	lab._bow.reset()
	var hz := Engine.physics_ticks_per_second
	for i in 2:
		lab.player.global_position = SOURCE + Vector3.RIGHT * (i * 0.6)
		var origin: Vector3 = lab.player.global_position + Vector3.UP * 1.15
		var dir := origin.direction_to(z.combat_center())
		lab._bow.fire_arrow(origin + dir * 0.65, dir, 400 - serial * 2 - i, origin, i == int(fast_second))
		if i == 0:
			await ticks(roundi(0.1 * hz))
	var newest: Vector3 = lab.player.global_position
	lab.player.global_position.x += 22
	var first := 0
	for i in hz:
		await physics_frame
		if first == 0 and z.health < z.max_health:
			first = z.max_health - z.health
		if z.health == 8:
			break
	var error := (z._last_seen_position - newest).slide(Vector3.UP).length()
	if z.health != 8 or first != 54 or z._target_visible or error > 0.001 or not z._target_aggressive or cries != int(kind == 2):
		failures.append("Arrow damage, order or alert changed %d" % serial)
	z.free()
	await physics_frame

func check_cover() -> void:
	lab.player.global_position = SOURCE
	var z := spawn_victim(2, 12.0)
	await ticks(12)
	cries = 0
	var hit := {"collider": z, "position": z.combat_center(), "shot_origin": SOURCE}
	group.strike_bolt(hit, Vector3.FORWARD, 101)
	var wall := add_wall(lab, SOURCE + Vector3(0, 2, -4), Vector3(16, 4, 0.5), 0.0)
	await ticks(75)
	if z._target_visible or not z._target_aggressive or z.telegraph_serial > 0:
		failures.append("Investigation through cover should not grant sight")
	group.strike_bolt(hit, Vector3.FORWARD, 102)
	await ticks(65)
	if z._target_visible or not z._target_aggressive or cries != 1:
		failures.append("Repeated hit should refresh memory without duplicate alerts")
	wall.free()
	await ticks(5)
	if not z._target_visible or not z._target_aggressive or cries != 1:
		failures.append("Should resume pursuit when sight clears")
	z.free()
	var doomed := spawn_victim(2, 12.0)
	await ticks(10)
	doomed.health = 1
	group.strike_bolt({"collider": doomed, "position": doomed.combat_center(), "shot_origin": SOURCE},
		Vector3.FORWARD, 103)
	if doomed.health > 0 or doomed._target_aggressive or cries != 1:
		failures.append("Lethal contact must not trigger a living alert")
	doomed.free()

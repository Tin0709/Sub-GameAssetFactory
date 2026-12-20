extends "res://tests/test_mechanic_lab_zombie_detour.gd"

# A chaser is going around a stationary zombie when the player crosses to
# the opposite side. Another zombie still occupies the final approach.
func run() -> void:
	var original_hz := Engine.physics_ticks_per_second
	for hz in [30, 60, 120]:
		Engine.physics_ticks_per_second = hz
		for side in [-1.0, 1.0]:
			await check_crossing(hz, side, false)
			await check_crossing(hz, side, true)
	Engine.physics_ticks_per_second = original_hz
	print("PEER_FLANK_END failures=", failures)
	quit(0 if failures.is_empty() else 1)

func check_crossing(hz: int, side: float, wall: bool) -> void:
	var lab := LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	lab._set_combat_audio(false)
	lab.player.set_physics_process(false)
	lab.player.position = Vector3(0, 0.01, 0)
	var group := spawn_detour_group(lab, ZOMBIE.CROWD_RETRY_MIN_ZOMBIES)
	if group == null:
		lab.free()
		return
	var chaser := group.get_child(0) as ZOMBIE
	var blocker := group.get_child(1) as ZOMBIE
	var front := group.get_child(2) as ZOMBIE
	chaser.set_physics_process(false)
	chaser.position = Vector3(0, 0.001, -5)
	var gap := blocker._live_capsule.radius + chaser._live_capsule.radius + 0.001
	blocker.position = chaser.position + Vector3.BACK * gap
	front.position = Vector3(-side * 2.0, 0.001, -0.96)
	chaser._crowd_slot = 0 if side > 0 else 1
	chaser._last_seen_position = lab.player.position
	chaser._target_aggressive = true
	chaser._target_visible = true
	chaser.animation.play(chaser._living_clip(ZOMBIE.IDLE), 0.0)
	chaser.animation.advance(0.0)
	await physics_frame
	await physics_frame
	chaser.set_physics_process(true)
	var start := -1
	var furthest := 0.0
	var turn_seconds := INF
	for tick in hz * 2:
		await physics_frame
		if start < 0:
			if not chaser._chase_detour.is_finite():
				continue
			start = tick
			if side * chaser._chase_detour.x < 2.9:
				failures.append("Expected a full initial detour in the mirrored direction")
			if wall:
				add_wall(lab, Vector3(1.55 * side, 0.25, -3.15), Vector3(2.4, 0.5, 0.20), 0.0)
		var elapsed := float(tick - start) / hz
		# Delay the crossing until the flank is committed, then move at run speed.
		lab.player.position.x = -side * clampf((elapsed - 1.0 / 30.0) * 7.8, 0.0, 3.0)
		furthest = maxf(furthest, chaser.position.x * side)
		# Measure forward progress relative to the original lane, not a yaw change.
		if chaser.position.z > -4.6:
			turn_seconds = elapsed
			break
	if start < 0 or not is_finite(turn_seconds):
		failures.append("Chaser never turned toward the crossing player")
	elif wall and furthest < 2.8:
		failures.append("A wall across the new lane must preserve the original flank")
	elif not wall and (furthest > 2.55 or turn_seconds > 1.05):
		failures.append("Chaser ran too far away from the player despite an open lane")
	print("PEER_FLANK hz=", hz, " side=", side, " wall=", wall,
		" lateral_m=", furthest, " turn_s=", turn_seconds)
	lab.free()
	await physics_frame

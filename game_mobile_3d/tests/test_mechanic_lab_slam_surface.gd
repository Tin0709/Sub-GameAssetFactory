extends "res://tests/test_mechanic_lab_two_block_slam.gd"
## A second jump may cancel the pose, but the first strike hit the stone.
## Check actual particles and voices, including hits with the ring hidden.

var landed_tick := -1
var strike := -1

func run() -> void:
	if AudioServer.get_driver_name() != "Dummy":
		printerr("Run this test with --audio-driver Dummy")
		quit(2)
		return
	var lab := LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	await tick(12)
	lab._set_combat_audio(true)
	check(lab._select_arena_layout(2), "Load stone receivers")
	set_platform(lab.get_node("ArenaFixtures/RearWall"), -1.0)
	set_platform(lab.get_node("ArenaFixtures/SideWall"), -3.5)
	var player = lab.player
	player.scripted_input = true
	player.heavy_jump_landed.connect(func(_point, _facing, serial, _height):
		landed_tick = Engine.get_physics_frames()
		strike = serial)
	var opacity := lab.get_node("HUD/ImpactFxPanel/Rows/SlamOpacity/Slider") as Range
	for weapon in ["SABRE", "CURVED_GREATSWORD", "CLEAVER", "PICKAXE", "SHOVEL"]:
		player._reset_map_actor_at(Vector3(0, 0.01, 4), PI)
		await tick(10)
		lab._select_weapon(lab.Weapon[weapon])
		check(lab._equipped_weapon == lab.Weapon[weapon], "Equip " + weapon)
		opacity.value = 100
		var held := await sample_surface(lab, weapon, false)
		opacity.value = 0
		var repeated := await sample_surface(lab, weapon, true)
		check(held == repeated, "Same ground timing and audio anchor after re-jump " + weapon)
	lab._set_combat_audio(false)
	print("SLAM_SURFACE checks=", checks, " failures=", failures)
	lab.free()
	var until_ms := Time.get_ticks_msec() + 120
	while Time.get_ticks_msec() < until_ms:
		await process_frame
	quit(int(not failures.is_empty()))

func sample_surface(lab, weapon: String, repeat_jump: bool) -> Array:
	var player = lab.player
	var dust = lab._movement_dust
	var audio = lab._combat_audio
	var label := "%s repeat=%s" % [weapon, repeat_jump]
	player._reset_map_actor_at(Vector3(0, 0.01, 2.55), PI)
	await tick(10)
	lab._clear_camera_shake()
	dust.clear()
	audio.reset()
	landed_tick = -1
	player.requested_direction = Vector2.UP
	player.requested_run = true
	player.requested_jump = true
	await physics_frame
	player.requested_jump = false
	await tick(11)
	player.attack(true)
	await tick(2)
	player.attack(false)
	for i in 48:
		await physics_frame
		if landed_tick >= 0:
			break
	check(landed_tick >= 0, "Landed " + label)
	player.requested_direction = Vector2.ZERO
	player.requested_jump = repeat_jump
	var voices := []
	var next_voice: int = audio._next_surface_landing_voice
	var puffs: Array[float] = []
	var fragments: Array[float] = []
	var seen := {}
	for i in 18:
		await physics_frame
		player.requested_jump = false
		if i == 4:
			check(player.has_ground_support() != repeat_jump, "Second jump state " + label)
		if next_voice != audio._next_surface_landing_voice:
			var voice: AudioStreamPlayer3D = audio._surface_landing_voices[next_voice]
			check(voice.stream in audio._groups[&"slam_stone"], "Correct surface " + label)
			voices.append(voice.global_position.snappedf(0.001))
			next_voice = audio._next_surface_landing_voice
		for particle in dust._particles:
			if seen.has(particle) or not particle.sprite.visible or particle.contact_tick < landed_tick:
				continue
			seen[particle] = true
			var stamp := snappedf(particle.contact_tick - landed_tick, 0.001)
			if particle.debris_drag > 0.0:
				fragments.append(stamp)
			elif particle.cover_radius == dust.COMBAT_PUFF_COVER_RADIUS:
				puffs.append(stamp)
	puffs.sort()
	check(puffs.size() == (2 if weapon == "CLEAVER" else 1), "Dust layers " + label)
	check(voices.size() == (0 if weapon == "CURVED_GREATSWORD" else 1), "Surface voices " + label)
	var minimum := 5 if weapon == "SHOVEL" or dust.detailed_debris else 3
	check(fragments.is_empty() if weapon == "SABRE" else fragments.size() in range(minimum, minimum + 3),
		"One debris burst where authored " + label)
	check(lab._shake_serial == strike and lab._pending_tool_ground_cues.is_empty(), "Shake and drain " + label)
	return [puffs, fragments.front() if not fragments.is_empty() else null, voices]

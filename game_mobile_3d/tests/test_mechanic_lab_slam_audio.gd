extends "res://tests/test_mechanic_lab_two_block_slam.gd"
## Verify actual spatial voices after the landing pose is interrupted.
const GROUPS := {
	"SWORD": &"slam", "CLEAVER": &"tool_cleaver_4", "PICKAXE": &"tool_pickaxe_4",
	"SHOVEL": &"tool_shovel_4", "AXE": &"tool_axe_4", "GAUNTLETS": &"gauntlet_slam",
	"BASIC_GAUNTLETS": &"tool_gauntlet_4",
}

var landed_tick := -1
var impact := Vector3.INF

func run() -> void:
	if AudioServer.get_driver_name() != "Dummy":
		printerr("Run this test with --audio-driver Dummy")
		quit(2)
		return
	var lab := LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	await tick(15)
	lab._set_combat_audio(true)
	check(lab._select_arena_layout(2), "Load stone platforms")
	set_platform(lab.get_node("ArenaFixtures/RearWall"), -1.0)
	set_platform(lab.get_node("ArenaFixtures/SideWall"), -3.5)
	var player = lab.player
	player.scripted_input = true
	player.heavy_jump_landed.connect(func(_point, _facing, _serial, _height):
		landed_tick = Engine.get_physics_frames()
		impact = lab._slam_burst_point)
	for weapon: String in GROUPS:
		player._reset_map_actor_at(Vector3(0, 0.01, 4), PI)
		await tick(8)
		lab._select_weapon(lab.Weapon[weapon])
		check(lab._equipped_weapon == lab.Weapon[weapon], "Equip " + weapon)
		for place in ["ledge", "gap", "wall"]:
			var normal := await play_slam(lab, weapon, place, "hold")
			var interrupted := await play_slam(lab, weapon, place, "jump")
			check(normal >= 0 and absi(normal - interrupted) <= 1, "Same impact timing for %s %s" % [weapon, place])
		if weapon == "CLEAVER":
			await play_slam(lab, weapon, "gap", "reset")
			await play_slam(lab, weapon, "gap", "mute")
			lab._set_combat_audio(true)
	lab._set_combat_audio(false)
	print("SLAM_AUDIO checks=", checks, " failures=", failures)
	lab.free()
	# The Dummy mixer drains stopped Ogg streams in wall time even at fixed FPS.
	var until_ms := Time.get_ticks_msec() + 120
	while Time.get_ticks_msec() < until_ms:
		await process_frame
	quit(int(not failures.is_empty()))

func play_slam(lab, weapon: String, place: String, action: String) -> int:
	var start: Vector3 = {"ledge": Vector3(0, 0.01, 2.55), "gap": Vector3(0, 2.01, -1.35),
		"wall": Vector3(0, 0.01, 0.5)}[place]
	var player = lab.player
	var audio = lab._combat_audio
	player._reset_map_actor_at(start, PI)
	await tick(10)
	audio.reset()
	landed_tick = -1
	impact = Vector3.INF
	player.requested_direction = Vector2.UP if place == "ledge" else Vector2.ZERO
	player.requested_run = place == "ledge"
	player.requested_jump = true
	await physics_frame
	player.requested_jump = false
	await tick(11)
	player.attack(true)
	await tick(2)
	player.attack(false)
	var label := "%s %s %s" % [weapon, place, action]
	var heard: Dictionary[int, int] = {}
	var first := -1
	var handled := false
	for i in 56:
		await physics_frame
		player.requested_jump = false
		if landed_tick < 0:
			continue
		if not handled:
			handled = true
			player.requested_direction = Vector2.ZERO
			match action:
				"jump": player.requested_jump = true
				"mute": lab._set_combat_audio(false)
				"reset": lab.reset_player()
		if action == "jump" and Engine.get_physics_frames() == landed_tick + 5:
			check(not player.has_ground_support(), "Second jump launched " + label)
		for slot in audio._voices.size():
			var frame: int = audio._started_frames[slot]
			if frame < landed_tick or audio._voice_groups[slot] != GROUPS[weapon] or heard.get(slot, -1) == frame:
				continue
			check(first == -1, "One primary voice " + label)
			heard[slot] = frame
			first = frame - landed_tick
			var voice := audio._voices[slot] as AudioStreamPlayer3D
			check(voice.global_position.distance_to(impact) < 0.002, "Sound follows the verified impact " + label)
	check(handled and impact.is_finite(), "Detected touchdown " + label)
	if action in ["mute", "reset"]:
		check(first == -1 and lab._pending_attack_audio.is_empty(), "Cancel pending impact on " + label)
	else:
		check(first >= 0 and first < 10, "Prompt weapon contact " + label)
	print("VOICE ", label, " impact=", impact, " delay_ticks=", first)
	return first

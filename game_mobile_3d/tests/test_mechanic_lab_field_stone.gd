extends "res://tests/test_mechanic_lab_wall_audio.gd"
## Local verified stone and Field Set banks. Silent real-time mixer only.
var strikes: Array[Vector3] = []

func run() -> void:
	if AudioServer.get_driver_name() != "Dummy":
		quit(2)
		return
	lab = Lab.instantiate()
	root.add_child(lab)
	current_scene = lab
	await process_frame
	audio = lab._combat_audio
	lab._set_combat_audio(true)
	lab._select_arena_layout(1)
	lab._select_weapon(lab.Weapon.COPPER)
	for frame in 6:
		if not audio._stone_chips.is_empty():
			break
		await process_frame
	check(not audio._stone_chips.is_empty(), "First chip prepared ahead of unrelated equipment")
	for frame in 240:
		if audio._stone_chips.size() == 3:
			break
		await process_frame
	check(audio._stone_chips.size() == 3, "Three verified short takes ready")
	if lab._rifle == null or audio._stone_chips.is_empty():
		print("Missing private Field Set or stone media")
		quit(2)
		return
	var rifle = lab._rifle
	var fx = rifle.fx
	fx.stone_struck.connect(func(point, _generation): strikes.append(point))
	var bytes := 0
	for chip: AudioStreamWAV in audio._stone_chips:
		bytes += chip.data.size()
		check(absf(chip.get_length() - 0.09) < 0.001, "90 ms dry chip")
		check(chip.data.decode_s16(chip.data.size() - 2) == 0, "Faded release")
	for weapon in [lab.Weapon.COPPER, lab.Weapon.MOSS, lab.Weapon.FLINT, lab.Weapon.SLATE, lab.Weapon.BIRCH]:
		lab._select_weapon(weapon)
		await create_timer(0.12).timeout
		strikes.clear()
		await physics_frame
		lab.player.combat_requested = false
		rifle._target = Vector3(0, 1.25, -6)
		rifle._fire(lab.player)
		var group = fx._groups[fx._current]
		var label: String = rifle._selected
		check(group.fans > 0 and strikes.is_empty(), label + " hitscan before presentation")
		var trial := label in ["Copper", "Moss"]
		for frame in 30:
			await process_frame
			if group.shown_contacts != 0:
				break
			check(strikes.is_empty(), label + " no early impact")
		check(group.shown_contacts != 0 and strikes.size() == int(trial), label + " first visual contact")
		await create_timer(0.12).timeout
		check(audio._stone_next == int(trial) and strikes.size() == int(trial), label + " no replay")
		if trial and not strikes.is_empty():
			check(strikes[0].is_equal_approx(group.ends[0]), label + " exact spatial position")
			check(audio._stone_voices[0].bus == lab._lab_audio_mix.bus_name(Mix.Layer.WEAPON), "Weapon slider")
	lab._select_weapon(lab.Weapon.COPPER)
	await create_timer(0.12).timeout
	# Multiple rays, mixed actor / stone, non-stone, muted and invalidated shots.
	strikes.clear()
	var point := Vector3(0.0, 1.25, -4.5)
	for scenario in ["multiple", "actor", "soft", "miss", "silent", "reset"]:
		audio.reset()
		var generation: int = -1 if scenario == "silent" else audio.playback_generation
		fx.burst(rifle.mount.global_transform, rifle.profile.tip, 0.0, 4, 1.0, generation, true, true)
		fx.trail(point, scenario != "miss", Vector3.ZERO if scenario == "soft" else Vector3.BACK)
		if scenario == "multiple":
			fx.trail(point + Vector3.RIGHT, true, Vector3.BACK)
		elif scenario == "actor":
			fx.confirm_actor_hit()
		elif scenario == "reset":
			audio.reset()
		await create_timer(0.16).timeout
		check(audio._stone_next == int(scenario == "multiple"), scenario + " cue count")
	var gen: int = audio.playback_generation
	audio.play_field_stone(point * 6.0, gen)
	check(audio._stone_next == 0, "Out of range")
	for i in 20:
		audio.play_field_stone(point, gen)
	check(audio._stone_next == 20 and audio._stone_voices.size() == 2, "Bounded independent pool")
	lab._set_combat_audio(false)
	audio.play_field_stone(point, gen)
	check(audio._stone_next == 0, "Mute and reset")
	for voice in audio._stone_voices:
		check(not voice.playing and voice.stream == null, "No lingering playback")
	print("FIELD_STONE pcm_bytes=", bytes, " failures=", failures)
	lab.queue_free()
	await create_timer(0.2).timeout
	quit(int(not failures.is_empty()))

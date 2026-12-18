extends "res://tests/test_mechanic_lab_wall_audio.gd"

func run() -> void:
	if AudioServer.get_driver_name() != "Dummy":
		quit(2)
		return
	lab = Lab.instantiate()
	root.add_child(lab)
	current_scene = lab
	await create_timer(0.4).timeout
	audio = lab._combat_audio
	lab._set_combat_audio(true)
	for index in [lab.Weapon.FLINT, lab.Weapon.COPPER, lab.Weapon.MOSS, lab.Weapon.BIRCH, lab.Weapon.SLATE]:
		lab._select_weapon(index)
		await create_timer(0.35).timeout
		var label: String = lab.FIELD_SET[index]
		check(lab._equipped_weapon == index, label + " equip")
		var start: int = audio._casing_next
		var shots: int = lab._rifle.shots
		key(true)
		await physics_frame
		await physics_frame
		key(false)
		for i in 64:
			await physics_frame
		var fired: int = lab._rifle.shots - shots
		var played: int = audio._casing_next - start
		print("CASING ", [label, fired, played])
		check(fired > 0 and played == fired, label + " one cue per shot")
		if played > 0:
			var voice = audio._casing_voices[(audio._casing_next - 1) % 3]
			var sample := "hull_soft" if label == "Flint" else "brass_soft"
			check(voice.stream == audio._casings[sample], label + " grass material")
			check(voice.bus == lab._lab_audio_mix.bus_name(Mix.Layer.WEAPON), label + " bus")
	check(audio._casing_voices.size() <= 3, "Limited polyphony")
	audio.reset()
	for surface in ["grass", "dirt", "stone"]:
		audio.play_casing(Vector3.UP, surface, false)
		var voice = audio._casing_voices[(audio._casing_next - 1) % 3]
		check(voice.stream == audio._casings["brass" if surface == "stone" else "brass_soft"], surface)
		print("SURFACE ", [surface, voice.volume_db])
	lab._set_combat_audio(false)
	for voice in audio._casing_voices:
		check(not voice.playing, "Immediate mute")
	lab._set_combat_audio(true)
	key(true)
	for i in 4:
		await physics_frame
	key(false)
	lab._set_combat_audio(false)
	lab._set_combat_audio(true)
	for i in 50:
		await physics_frame
	check(audio._casing_next == 0, "No delayed sound after mute")
	lab.free()
	await create_timer(0.25).timeout
	print("CASINGS ", failures)
	quit(int(not failures.is_empty()))

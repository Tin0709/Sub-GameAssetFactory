extends "res://tests/test_mechanic_lab_wall_audio.gd"

# Only weak references: observing a playing voice must not prolong its life.
var playbacks := {}

func observe_voices() -> void:
	for voice in audio._voices + audio._casing_voices:
		if voice.has_stream_playback():
			var playback = voice.get_stream_playback()
			if playback != null:
				playbacks[playback.get_instance_id()] = weakref(playback)

func pending_voices() -> int:
	var pending := 0
	for ref in playbacks.values():
		if ref.get_ref() != null:
			pending += 1
	return pending

func check_step_audio() -> void:
	lab.reset_player()
	for tick in 8:
		await physics_frame
	check(lab._select_arena_layout(3), "Build stone tread for casing audio")
	var fx = lab._rifle.fx
	var previous_slot: int = lab._equipped_weapon
	var previous_mode: int = fx._debris_mode
	var contacts: Array[Vector3] = []
	var capture := func(point, _fixture, _hull, _generation): contacts.append(point)
	fx.casing_landed.connect(capture)
	for slot in [lab.Weapon.COPPER, lab.Weapon.FLINT]:
		lab._select_weapon(slot)
		check(lab._equipped_weapon == slot, "Equip casing material fixture")
		var family := "hull" if slot == lab.Weapon.FLINT else "brass"
		for mode in [0, 1]:
			for surface in ["step", "grass", "dirt", "stone"]:
				var on_step: bool = surface == "step"
				var hard: bool = on_step or surface == "stone"
				var gain := -25.0 if hard else (-27.0 if surface == "dirt" else -30.0)
				lab._select_floor_surface(lab.FLOOR_SURFACES.find("grass"))
				lab.reset_player()
				lab.player.global_position = Vector3(-2.8 if on_step else -0.5, 1.01, -3.4)
				for tick in 12:
					await physics_frame
				check(lab.player.is_on_floor() and lab.player.global_position.y > 0.99, "Shooter stands on stone")
				fx._debris_mode = mode
				contacts.clear()
				var start: int = audio._casing_next
				key(true)
				await physics_frame
				key(false)
				for tick in 6:
					await physics_frame
				check(contacts.is_empty() and audio._casing_next == start, "No casing cue during flight")
				if not on_step:
					lab._select_floor_surface(lab.FLOOR_SURFACES.find(surface))
					check(lab._floor_surface == surface, "Change surface during flight")
				for tick in 59:
					await physics_frame
				print("STEP_AUDIO ", [family, mode, surface, contacts, audio._casing_next - start])
				check(contacts.size() == 1 and audio._casing_next == start + 1, "One cue per landing")
				if contacts.size() != 1 or audio._casing_next != start + 1:
					continue
				var voice = audio._casing_voices[start % 3]
				var expected_y := 1.035 if on_step else 0.04
				check(absf(contacts[0].y - expected_y) < 0.01, "Shell lands on intended surface")
				check(voice.global_position.is_equal_approx(contacts[0]), "Sound follows the first contact")
				check(voice.stream == audio._casings[family if hard else family + "_soft"], "Material at impact")
				check(voice.volume_db == gain, "Surface gain at impact")
	fx.casing_landed.disconnect(capture)
	fx._debris_mode = previous_mode
	lab._select_floor_surface(lab.FLOOR_SURFACES.find("grass"))
	lab.reset_player()
	check(lab._select_arena_layout(0), "Restore open floor")
	for tick in 8:
		await physics_frame
	lab._select_weapon(previous_slot)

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
	await check_step_audio()
	# A falling shooter compresses the arrival times. Count contacts rather
	# than simultaneous mixer voices, which are intentionally limited.
	for hz in [30, 60, 120]:
		var earlier := playbacks.values()
		Engine.physics_ticks_per_second = hz
		lab.reset_player()
		for i in hz / 2:
			await physics_frame
		var landed := []
		var capture := func(point, _on_fixture, _hull, _generation): landed.append(point)
		lab._rifle.fx.casing_landed.connect(capture)
		lab.get_node("HUD/DropHigh").pressed.emit()
		check(lab.player.global_position.y > 6.9, "Slate starts above the arena")
		var start: int = audio._casing_next
		var shots: int = lab._rifle.shots
		key(true)
		for i in hz + 1:
			await physics_frame
			observe_voices()
		key(false)
		for i in hz * 2:
			await physics_frame
			observe_voices()
		for ref in earlier:
			check(ref.get_ref() == null, "Previous magazine playback released by %d Hz round" % hz)
		print("PLAYBACK ", [hz, playbacks.size(), pending_voices()])
		lab._rifle.fx.casing_landed.disconnect(capture)
		var fired: int = lab._rifle.shots - shots
		print("DROP ", [hz, fired, landed.size(), audio._casing_next - start])
		check(fired == 20 and landed.size() == fired and audio._casing_next - start == fired,
			"All twenty Slate casings land at %d Hz" % hz)
		check(audio._casing_voices.size() <= 3, "A full magazine stays within the audio budget")
	lab.free()
	# Fixed FPS accelerates SceneTree timers, but the Dummy mixer drains in real time.
	var start_ms := Time.get_ticks_msec()
	while pending_voices() > 0 and Time.get_ticks_msec() - start_ms < 1000:
		await process_frame
	print("DRAIN ", [playbacks.size(), pending_voices(), Time.get_ticks_msec() - start_ms])
	check(not playbacks.is_empty() and pending_voices() == 0, "Weapon and casing playback released after teardown")
	print("CASINGS ", failures)
	quit(int(not failures.is_empty()))

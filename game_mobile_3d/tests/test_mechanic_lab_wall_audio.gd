extends SceneTree
## PC only, real-time Dummy mixer. Requires the private Field Set banks.
const Lab := preload("res://scenes/dev/MechanicLab.tscn")
const Mix := preload("res://scripts/mechanic_lab_audio_mix.gd")
const NEAR := Vector3(-2.6, 0, -3.25)
var failures: Array[String] = []
var lab
var audio

func _initialize() -> void:
	run.call_deferred()

func check(valid: bool, label: String) -> void:
	if not valid:
		failures.append(label)

func active() -> int:
	var count := 0
	for voice in audio.reflections._voices:
		count += int(voice.playing)
	return count

func play_at(feet: Vector3) -> void:
	lab.player.global_position = feet
	audio.reset()
	check(audio._play_weapon_cue(lab._rifle.preview_sound(), feet + Vector3.UP * 1.25, -11), "onset")

func check_corner_crossing(label: String, bus: StringName) -> void:
	# Cross the end of the side wall during a burst. The rear return fires
	# three times, the side return only twice. Neither may reuse a busy player.
	var fx = audio.reflections
	var onset: AudioStream = audio._groups[lab._rifle.preview_sound()][0]
	fx.clear()
	var old_side: AudioStreamPlayer3D
	for z in [0.25, 0.55, 0.20]:
		var feet := Vector3(-2.6, 0.0, z)
		fx.play(audio, onset, feet + Vector3.UP * 1.25, feet + Vector3.UP * 1.55, -11.0, bus)
		var side: AudioStreamPlayer3D = fx._voices[2] if fx._voices[2].playing else fx._voices[3]
		if z == 0.25:
			old_side = side
		elif z == 0.55:
			check(side == old_side and is_equal_approx(side.global_position.z, 0.25),
				label + " departing wall keeps its original return")
		else:
			check(side != old_side and side.playing and is_equal_approx(side.global_position.z, z),
				label + " re-entering wall alternates its own voice")
	check(active() == 2, label + " both returns live before mute")
	# The same corner with the side wall enumerated first. Losing its
	# reflection must not route a duplicate rear return into the vacated bank.
	var walls: Array[AABB] = fx._walls.duplicate()
	walls.reverse()
	fx.set_walls(walls)
	for z in [0.25, 0.55, 0.20]:
		var feet := Vector3(-2.6, 0.0, z)
		fx.play(audio, onset, feet + Vector3.UP * 1.25, feet + Vector3.UP * 1.55, -11.0, bus)
		var side_count := 0
		var rear_count := 0
		for voice in fx._voices:
			if voice.playing:
				side_count += int(is_equal_approx(voice.global_position.x, -3.75))
				rear_count += int(is_equal_approx(voice.global_position.z, -4.5))
		check(side_count == 1 and rear_count == 1, label + " one return per wall at " + str(z))
	walls.reverse()
	# A recessed firing spot with two close side walls and a distant end wall.
	var recess: Array[AABB] = [
		AABB(Vector3(-3, 0, -6.5), Vector3(6, 3, 0.5)),
		AABB(Vector3(-2, 0, -3), Vector3(0.5, 3, 6)),
		AABB(Vector3(1, 0, -3), Vector3(0.5, 3, 6)),
	]
	for order in 3:
		fx.set_walls(recess)
		fx.play(audio, onset, Vector3.UP * 1.25, Vector3.UP * 1.55, -11.0, bus)
		var near_returns := 0
		for voice in fx._voices:
			if voice.playing and is_zero_approx(voice.global_position.z):
				near_returns += 1
		check(near_returns == 2 and active() == 2, label + " strongest pair in order " + str(order))
		recess.append(recess.pop_front())
	# Keep the nearer rear face and one lateral return during tiny aim shifts.
	var alley: Array[AABB] = [
		AABB(Vector3(-3, 0, -1.5), Vector3(6, 3, 0.5)),
		AABB(Vector3(-3.1, 0, -1), Vector3(0.5, 3, 4)),
		AABB(Vector3(2.6, 0, -1), Vector3(0.5, 3, 4)),
	]
	fx.set_walls(alley)
	for x in [-0.02, 0.02, -0.02, 0.02, 0.45]:
		var p := Vector3(x, 0, 0)
		fx.play(audio, onset, p + Vector3.UP * 1.25, p + Vector3.UP * 1.55, -11.0, bus)
		var lateral := 0.0
		for voice in fx._voices:
			if voice.playing and is_zero_approx(voice.global_position.z):
				lateral = voice.global_position.x
		check(is_equal_approx(lateral, 2.6 if x > 0.4 else -2.6),
			label + " stable lateral direction with a deliberate crossing at " + str(x))
	for i in ceili(fx.BURST_GAP * Engine.physics_ticks_per_second) + 2:
		await physics_frame
	var left := Vector3(-0.02, 0, 0)
	fx.play(audio, onset, left + Vector3.UP * 1.25, left + Vector3.UP * 1.55, -11.0, bus)
	check(fx._voices.any(func(v): return v.playing and is_equal_approx(v.global_position.x, -2.6)),
		label + " fresh burst picks the slightly nearer left wall")
	fx.set_walls(walls)

func key(pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = KEY_E
	event.pressed = pressed
	root.push_input(event, true)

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
	var meter := AudioEffectCapture.new()
	var sustained := "--sustained" in OS.get_cmdline_user_args()
	meter.buffer_length = 4.0 if sustained else 2.0
	var bus := AudioServer.get_bus_index(lab._lab_audio_mix.bus_name(Mix.Layer.WEAPON))
	AudioServer.add_bus_effect(bus, meter)
	for index in [lab.Weapon.COPPER, lab.Weapon.MOSS]:
		lab.reset_player()
		await create_timer(0.2).timeout
		lab._select_weapon(index)
		if lab._equipped_weapon != index:
			printerr("Missing local Field Set media or failed to equip ", index)
			quit(2)
			return
		var label: String = lab.FIELD_SET[index]
		check(lab._select_arena_layout(0), "clear arena")
		play_at(NEAR)
		check(active() == 0, "no wall")
		check(lab._select_arena_layout(1), "rear wall")
		play_at(Vector3(0, 0, 6))
		check(active() == 0, "distant wall")
		play_at(Vector3(6, 0, -3))
		check(active() == 0, "beyond edge")
		play_at(NEAR + 2.5 * Vector3.UP)
		check(active() == 0, "above wall")
		play_at(NEAR)
		check(active() == 1, "one reflection")
		if active() == 1:
			var voice = audio.reflections._voices.filter(func(v): return v.playing)[0]
			check(voice.global_position.is_equal_approx(Vector3(-2.6, 1.4, -4.5)), "point on stone face")
			check(voice.bus == AudioServer.get_bus_name(bus), "uses live weapon slider")
		check(lab._select_arena_layout(2) and active() == 0, "layout clears old field")
		play_at(NEAR)
		check(active() == 2, "both faces at corner")
		var slider := lab.get_node("HUD/AudioMixPanel/Rows/WallReturn/Slider") as HSlider
		var levels := {}
		for voice in audio.reflections._voices:
			if voice.playing:
				levels[voice] = voice.volume_db
		slider.value = 50
		for voice in levels:
			check(absf(voice.volume_db - levels[voice] - linear_to_db(0.5)) < 0.001, "Half gain on live returns")
			check(voice.max_db == voice.volume_db, "Close-range ceiling follows return level")
		slider.value = 0
		check(active() == 0 and audio._space_current.playing, "Wall mute leaves the late field alone")
		play_at(NEAR)
		check(active() == 0 and audio._space_current.playing, "Wall mute survives audio reset")
		slider.value = 100
		play_at(NEAR)
		check(active() == 2, "New shot restores both faces")
		await check_corner_crossing(label, AudioServer.get_bus_name(bus))
		lab._set_combat_audio(false)
		check(active() == 0, "mute")
		lab._set_combat_audio(true)
		check(active() == 0, "preview does not excite walls")
		await create_timer(0.3).timeout
		audio.reset()
		await create_timer(0.12).timeout
		meter.clear_buffer()
		var before: int = lab._rifle.shots
		key(true)
		var peak_count := 0
		var returns := {}
		# Compare three equal 600 ms windows. Moss needs a fresh press
		# after its three-shot burst, while Copper stays held throughout.
		for tick in (108 if sustained else 41):
			if sustained and label == "Moss":
				if tick % 36 == 18:
					key(false)
				elif tick > 0 and tick % 36 == 0:
					key(true)
			await physics_frame
			peak_count = maxi(peak_count, active())
			for voice in audio.reflections._voices:
				if voice.playing and voice.has_stream_playback():
					returns[voice.get_stream_playback().get_instance_id()] = true
		key(false)
		var count: int = lab._rifle.shots - before
		var peak := 0.0
		var pcm := meter.get_buffer(meter.get_frames_available())
		if sustained:
			check(count == (18 if label == "Copper" else 9), label + " sustained cadence")
			check(meter.get_discarded_frames() == 0, label + " uninterrupted capture")
			var window := roundi(AudioServer.get_mix_rate() * 0.6)
			check(pcm.size() >= 2 * window, label + " enough mixer frames")
			if pcm.size() >= 2 * window:
				var first := 0.0
				var last := 0.0
				for i in window:
					first += pcm[i].length_squared()
					last += pcm[pcm.size() - window + i].length_squared()
				check(first > 0.0 and last > 0.0, label + " audible start and finish")
				if first > 0.0 and last > 0.0:
					var growth := linear_to_db(sqrt(last / first))
					print(label, " final vs first 600ms dB=", growth)
					check(absf(growth) < 3.0, label + " stable volley energy")
		for frame in pcm:
			peak = maxf(peak, maxf(absf(frame.x), absf(frame.y)))
		print(label, " events=", count, " returns=", returns.size(), " wall voices=", peak_count, " mix peak=", peak)
		check(returns.size() == 2 * count, label + " both returns start for every corner event")
		check(count >= 3 and peak_count == 2 and audio.reflections._voices.size() == 4, "bounded live volley")
		check(peak > 0.02 and peak < 0.95, "headroom")
		await create_timer(0.32).timeout
		check(active() == 0 and audio._space_current.playing, "only the late field remains")
		play_at(NEAR)
		lab.reset_player()
		check(active() == 0, "presentation reset")
		await create_timer(0.2).timeout
		play_at(NEAR)
		var outgoing_tail = audio._space_current
		lab._select_weapon(lab.Weapon.SABRE)
		check(outgoing_tail.playing, "Late gun tail survives equipment change")
		check(active() == 0 and lab._equipped_weapon == lab.Weapon.SABRE, "switch")
	# Isolate the wall voices from the dry shot and any late field.
	AudioServer.add_bus()
	var probe := AudioServer.bus_count - 1
	AudioServer.set_bus_name(probe, "WallProbe")
	var capture := AudioEffectCapture.new()
	AudioServer.add_bus_effect(probe, capture)
	for index in [lab.Weapon.FLINT, lab.Weapon.BIRCH, lab.Weapon.SLATE]:
		lab.reset_player()
		lab._select_weapon(index)
		var label: String = lab.FIELD_SET[index]
		check(lab._equipped_weapon == index, label + " equipped")
		lab._select_arena_layout(0)
		play_at(NEAR)
		check(active() == 0, label + " open ground")
		lab._select_arena_layout(2)
		audio.reflections.set_level(0)
		play_at(NEAR)
		check(active() == 0, label + " muted")
		audio.reflections.set_level(100)
		await create_timer(0.20).timeout
		capture.clear_buffer()
		play_at(NEAR)
		check(active() == 2, label + " corner")
		for voice in audio.reflections._voices:
			if voice.playing:
				voice.bus = &"WallProbe"
		await create_timer(0.32).timeout
		var peak := 0.0
		for frame in capture.get_buffer(capture.get_frames_available()):
			peak = maxf(peak, frame.length())
		print(label, " wall-only peak=", peak)
		check(peak > 0.001 and peak < 0.25, label + " audible bounded return")
		check(active() == 0, label + " finished")
		audio.reset()
		var shots_before: int = lab._rifle.shots
		var returns := {}
		key(true)
		for tick in (60 if label == "Slate" else 42):
			await physics_frame
			for voice in audio.reflections._voices:
				if voice.playing and voice.has_stream_playback():
					returns[voice.get_stream_playback().get_instance_id()] = true
		key(false)
		var count: int = lab._rifle.shots - shots_before
		print(label, " live events=", count, " returns=", returns.size())
		if label == "Slate":
			check(count == 20 and audio._space_current.playing, "Slate full magazine and final tail")
		check(count > 0 and returns.size() == 2 * count, label + " two faces per live shot")
		check(audio.reflections._voices.size() == 4, label + " bounded pool")
		var last_tail = audio._space_current
		check(last_tail.playing, label + " final tail in corner")
		lab._select_weapon(lab.Weapon.SABRE)
		check(last_tail.playing, label + " final tail survives equipment change")
	AudioServer.remove_bus(probe)
	# A low obstacle blocks the near side of the ray, but has no face at ear height.
	var walls: Array[AABB] = [AABB(Vector3(-3,0,-4), Vector3(6,3,1)),
		AABB(Vector3(-1,0,-1.5), Vector3(2,1.31,1))]
	lab.reset_player()
	await create_timer(0.2).timeout
	lab._select_weapon(lab.Weapon.COPPER)
	audio.reflections.set_walls(walls)
	play_at(Vector3.ZERO)
	check(active() == 0, "blocked return")
	AudioServer.remove_bus_effect(bus, 0)
	lab.free()
	await create_timer(0.25).timeout
	print("LAB_WALL_AUDIO failures=", failures)
	quit(int(not failures.is_empty()))

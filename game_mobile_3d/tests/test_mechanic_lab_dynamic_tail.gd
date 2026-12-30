extends SceneTree
## Real-time mixer check. Requires the private PESTBOUND B stems.
## --headless --audio-driver Dummy --max-fps 120 -s res://tests/test_mechanic_lab_dynamic_tail.gd
const Field = preload("res://scripts/mechanic_lab_field_set.gd")
const Rifle = preload("res://scripts/mechanic_lab_rifle.gd")
const Sound = preload("res://scripts/mechanic_lab_combat_audio.gd")
const Mix = preload("res://scripts/mechanic_lab_audio_mix.gd")
const POINT := Vector3.FORWARD * 2.0

var failures: Array[String] = []

# Exercise the original Ogg path without moving any local media.
class StockField extends Field:
	func _shot_mix(_label: String) -> AudioStreamWAV:
		return null

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)

# Exercise a catch-up frame without relying on OS scheduling. A count of
# three active players alone still passes if the waveform is just 3x louder.
func capture_launches(audio, meter: AudioEffectCapture, group: StringName, count: int) -> PackedVector2Array:
	audio.reset()
	await create_timer(0.25).timeout
	meter.clear_buffer()
	for i in count:
		check(audio._play_weapon_cue(group, POINT, -11, Sound.WeaponCue.LAUNCH), "launch submitted")
	await create_timer(0.36).timeout
	return meter.get_buffer(meter.get_frames_available())

func first_sample(pcm: PackedVector2Array) -> int:
	for i in pcm.size():
		if absf(pcm[i].x + pcm[i].y) > 0.001:
			return i
	return -1

func check_catch_up(audio, meter: AudioEffectCapture, group: StringName) -> void:
	var single := await capture_launches(audio, meter, group, 1)
	var triple := await capture_launches(audio, meter, group, 3)
	var start := first_sample(single)
	var first := first_sample(triple)
	var rate := AudioServer.get_mix_rate()
	var size := roundi(0.017 * rate)
	var gap := 0.021 * rate
	if group == Field.sound_group("Slate", "shoot"):
		gap = 0.030 * rate
	elif group in [Field.sound_group("Flint", "shoot"), Field.sound_group("Birch", "shoot")]:
		gap = 0.033 * rate
	if start < 0 or first < 0 or single.size() < start + size or triple.size() < first + ceili(2 * gap) + size + 3:
		check(false, str(group) + " missing mixer samples")
		return
	var energy := 0.0
	var peak := 0.0
	var stacked := 0.0
	for i in size:
		energy += single[start + i].length_squared()
	for frame in single:
		peak = maxf(peak, frame.length())
	for frame in triple:
		stacked = maxf(stacked, frame.length())
	# Match the measured transient at each expected offset. Allow small
	# fractional-sample differences between the input WAV and mixer clocks.
	var matches := []
	for i in 3:
		var best := 0.0
		for shift in range(-3, 4):
			var at := first + roundi(i * gap) + shift
			if at < 0:
				continue
			var dot := 0.0
			for j in size:
				dot += single[start + j].dot(triple[at + j])
			best = maxf(best, dot / maxf(energy, 1e-9))
		matches.append(best)
		check(best > 0.65 and best < 1.4, str(group) + " distinct onset " + str(i))
	print("MIX ", group, " matches=", matches, " peak ratio=", stacked / maxf(peak, 1e-9))
	check(stacked < peak * 2.25, str(group) + " avoid summed peak")
	audio.reset()

func run() -> void:
	if AudioServer.get_driver_name() != "Dummy":
		printerr("Use the silent Dummy audio driver.")
		quit(2)
		return
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.make_current()
	var mix := Mix.new()
	root.add_child(mix)
	var audio := Sound.new()
	audio.lab_mix = mix
	root.add_child(audio)
	var field := Field.new()
	if not field.load_catalog(Rifle.library().path_join("MechanicLab")):
		printerr("Missing private Field Set catalog")
		quit(2)
		return
	audio.set_enabled(true, POINT)
	audio.reset()
	var bus := AudioServer.get_bus_index(mix.bus_name(Mix.Layer.WEAPON))
	var meter := AudioEffectCapture.new()
	meter.buffer_length = 1.0
	AudioServer.add_bus_effect(bus, meter)
	var children := audio.get_child_count()
	for label in ["Copper", "Moss", "Flint", "Birch", "Slate"]:
		if not field.load_sounds(label, audio):
			failures.append("Missing bank for " + label)
			continue
		var group := Field.sound_group(label, "shoot")
		audio.reset()
		var rifle := Rifle.new()
		rifle._audio = audio
		rifle._selected = label
		for i in Sound.VOICES_PER_POOL:
			check(audio._play_weapon_cue(Field.sound_group(label, "draw"), POINT, -15), label + " fill pool")
		rifle._sound("shoot", POINT, -11)
		check(audio._voice_groups.has(group), label + " shot survives a full transient pool")
		rifle._sound("flesh_hit", POINT, -15)
		check(audio._voice_groups.has(Field.sound_group(label, "flesh_hit")) and audio._voice_groups.has(group),
			label + " confirmed hit and muzzle onset coexist")
		# Simulate two confirmed hits and the next launch before a mixer update.
		rifle._sound("flesh_hit", POINT, -15)
		rifle._sound("shoot", POINT, -11)
		check(audio._voice_groups.count(group) == 2 and audio._voice_groups.count(Field.sound_group(label, "flesh_hit")) == 2,
			label + " repeated hits leave room for the next muzzle onset")
		audio.reset()
		for i in Sound.VOICES_PER_POOL:
			check(audio._play_weapon_cue(group, POINT, -11, Sound.WeaponCue.LAUNCH), label + " fill protected pool")
		var mechanism := Field.sound_group(label, "dry_fire")
		check(not audio._play_weapon_cue(mechanism, POINT, -15), label + " same-tick click cannot steal a muzzle onset")
		var deadline := Time.get_ticks_msec() + 500
		# Playback time includes the source's silent lead-in, even when skipped.
		var protect := Sound.WEAPON_ONSET_SECONDS + float(audio._voices[0].stream.get_meta(&"lab_burst_pad", 0.0))
		while audio._voices[0].playing and audio._voices[0].get_playback_position() < protect and Time.get_ticks_msec() < deadline:
			await process_frame
		check(audio._play_weapon_cue(mechanism, POINT, -15), label + " click recovers after protected onset")
		rifle.free()
		audio.reset()
		var source: AudioStream = audio._groups[group][0]
		var has_tail := source.has_meta(&"lab_space")
		check(has_tail, label + " tail selection")
		if label in ["Flint", "Birch"]:
			var stock := StockField.new()
			var mixed: Array = audio._groups[group]
			check(stock.load_catalog(field._folder) and stock.load_sounds(label, audio)
				and audio._groups[group][0] is AudioStreamOggVorbis, label + " combined fallback")
			for i in Sound.VOICES_PER_POOL:
				check(audio._play_weapon_cue(group, POINT, -11, Sound.WeaponCue.LAUNCH), label + " stacked shot")
			audio.clear_weapon_cues(true)
			check(audio._voice_groups.count(group) == 1, label + " one combined tail on switch")
			for i in Sound.VOICES_PER_POOL:
				check(audio._play_weapon_cue(Field.sound_group("Copper", "shoot"), POINT, -11, Sound.WeaponCue.LAUNCH), label + " new launch takes priority")
			check(not audio._voice_groups.has(group), label + " tail released under pressure")
			audio.reset()
			audio._groups[group] = mixed
		if not has_tail:
			continue
		await check_catch_up(audio, meter, group)
		# Exercise the fastest supported cadence, including Slate auto.
		var profile: Dictionary = field.profiles[label]
		var rate := float(profile.burst.bpm if label == "Moss" else profile.rpm)
		var interval := maxf(60.0 / rate, profile.get("incremental", {}).get("bolt_time", 0.0))
		var gap := roundi(Engine.physics_ticks_per_second * interval)
		var tail: AudioStreamWAV = source.get_meta(&"lab_space")
		check(float(tail.get_meta(&"lab_release_seconds", 0.070)) < interval,
			label + " release fits before voice reuse")
		var hit := Field.sound_group(label, "flesh_hit")
		audio.reset()
		var last_shot_usec := 0
		for i in int({"Slate": 20, "Flint": 5, "Birch": 10}.get(label, 8)):
			last_shot_usec = Time.get_ticks_usec()
			var old := audio._space_current
			check(audio._play_weapon_cue(group, POINT, -11, Sound.WeaponCue.LAUNCH), label + " onset")
			var current := audio._space_current
			check(current != old and current.playing, label + " independent voice")
			check(current.bus == mix.bus_name(Mix.Layer.WEAPON), label + " volume routing")
			check(current.global_position.is_equal_approx(POINT), label + " spatial origin")
			if i > 0:
				check(old.playing, label + " previous tail starts fading")
			check(audio._play_weapon_cue(hit, POINT, -15, Sound.WeaponCue.CONTACT), label + " concurrent contact")
			for frame in gap:
				await physics_frame
				check(current.playing, label + " contact must not steal current tail")
		check(audio.get_child_count() == children + 2, label + " bounded voice count")
		# Remove the onset and impact from the measurement window.
		await create_timer(0.25).timeout
		meter.clear_buffer()
		await create_timer(0.22).timeout
		var peak := 0.0
		for sample in meter.get_buffer(meter.get_frames_available()):
			peak = maxf(peak, sample.length())
		print(label, " late peak ", peak)
		check(peak > 0.001 and peak < 0.2, label + " audible final reflection")
		check(not audio._space_previous.playing, label + " prior tail released")
		# Playback drains on the real mixer, independently of SceneTree timers.
		# Allow two mixer blocks for submission and completion notification.
		var block := AudioServer.get_time_since_last_mix() + AudioServer.get_time_to_next_mix()
		var end_usec := last_shot_usec + roundi((tail.get_length() + 2.0 * block + 0.05) * 1e6)
		while audio._space_current.playing and Time.get_ticks_usec() < end_usec:
			await process_frame
		print(label, " tail length=", tail.get_length(), " block=", block,
			" elapsed=", (Time.get_ticks_usec() - last_shot_usec) / 1e6)
		check(not audio._space_current.playing, label + " natural end")
		audio._play_weapon_cue(group, POINT, -11)
		audio.clear_weapon_cues()
		check(not audio._space_current.playing, label + " switch clears tail")
		audio._play_weapon_cue(group, POINT, -11)
		await physics_frame
		audio._play_weapon_cue(group, POINT, -11)
		audio.reset()
		check(audio._space_current.stream == null and audio._space_previous.stream == null, label + " reset")
		audio._play_weapon_cue(group, POINT, -11)
		await create_timer(0.14).timeout
		check(audio._space_current.playing, label + " no stale fade callback")
		audio.set_enabled(false, POINT)
		check(not audio._space_current.playing and not audio._space_previous.playing, label + " mute")
		audio.set_enabled(true, POINT)
	# Force three paired events before the mixer can advance.
	audio.reset()
	var launch := Field.sound_group("Copper", "shoot")
	var impact := Field.sound_group("Copper", "flesh_hit")
	for i in 3:
		check(audio._play_weapon_cue(launch, POINT, -11, Sound.WeaponCue.LAUNCH), "catch-up launch")
		check(audio._play_weapon_cue(impact, POINT, -15, Sound.WeaponCue.CONTACT), "catch-up hit")
	check(audio._voice_groups.count(launch) == 3 and audio._voice_groups.count(impact) == 3, "six independent onsets")
	check(audio._voices.size() <= (Sound.FLIGHT_POOL + 1) * Sound.VOICES_PER_POOL, "bounded shared bank")
	audio.clear_weapon_cues()
	for i in range(Sound.FLIGHT_POOL * Sound.VOICES_PER_POOL, audio._voices.size()):
		if audio._voice_groups[i] == impact:
			check(audio._voices[i].playing, "borrowed hit retains its tail on switch")
		else:
			check(not audio._voices[i].playing and audio._voices[i].stream == null, "launch slot returned on switch")
	check(audio._voice_groups.count(impact) == 3, "switch keeps all confirmed impacts")
	# After the flight bank has warmed up, six fresh cues may still be
	# pending when the next close-range impact arrives on a slow mixer.
	audio.reset()
	var steps := Sound.STEP_POOL * Sound.VOICES_PER_POOL
	var first_flight := Sound.FLIGHT_POOL * Sound.VOICES_PER_POOL
	var step_bus: StringName = audio._voices[steps].bus
	for i in 3:
		audio._play_weapon_cue(launch, POINT, -11, Sound.WeaponCue.LAUNCH)
		audio._play_weapon_cue(impact, POINT, -15, Sound.WeaponCue.CONTACT)
	var held := audio._borrowed_contact_slot
	check(held >= first_flight, "repeated hit in warm flight bank")
	check(audio._play_weapon_cue(impact, POINT, -15, Sound.WeaponCue.CONTACT), "one idle step can carry a hit")
	var reserve := audio._borrowed_contact_slot
	check(reserve >= steps and reserve < first_flight and audio._voices[reserve].bus == mix.bus_name(Mix.Layer.WEAPON),
		"one temporary weapon route")
	check(audio._voice_groups.count(launch) == 3 and audio._voice_groups.count(impact) == 4,
		"existing attacks and hits preserved")
	check(not audio._play_weapon_cue(impact, POINT, -15, Sound.WeaponCue.CONTACT), "only one step can be borrowed")
	audio.reset()
	check(reserve >= steps and audio._voices[reserve].bus == step_bus, "step routing restored")
	audio.queue_crossbow_samples(Sound._research_root())
	var bolts: Array[Node3D] = []
	for i in Sound.VOICES_PER_POOL:
		var bolt := Node3D.new()
		root.add_child(bolt)
		bolt.position = POINT + Vector3.RIGHT * i
		bolts.append(bolt)
	audio.start_projectile_flight(bolts[0], &"crossbow_flight")
	var active := audio._flight_targets.find_key(bolts[0]) as AudioStreamPlayer3D
	check(active != null, "original crossbow flight starts")
	for i in 2:
		audio._play_weapon_cue(launch, POINT, -11, Sound.WeaponCue.LAUNCH)
		audio._play_weapon_cue(impact, POINT, -15, Sound.WeaponCue.CONTACT)
	check(audio._voice_groups.count(impact) == 2, "two confirmed hits before switch")
	audio.clear_weapon_cues()
	check(audio._voice_groups.count(impact) == 2, "switch keeps both confirmed impacts while flight bank has room")
	for i in range(1, bolts.size()):
		audio.start_projectile_flight(bolts[i], &"crossbow_flight")
	check(audio._flight_targets.size() == bolts.size(), "return borrowed capacity on demand")
	bolts[0].position += Vector3.FORWARD
	audio._physics_process(0.0)
	check(active != null and active.playing and active.global_position == bolts[0].position,
		"the first bolt retains its moving voice through both switches")
	for bolt in bolts:
		audio.stop_projectile_flight(bolt)
		bolt.free()
	check(audio._flight_targets.is_empty(), "all three flights released")
	audio.reset()
	# Keep this slot-allocation fixture alive across a full Dummy mix block.
	# Short muzzle samples can finish before playback position is observable.
	var original = audio._groups[launch]
	audio._groups[launch] = [original[0].get_meta(&"lab_space")]
	for i in 2 * Sound.VOICES_PER_POOL:
		check(audio._play_weapon_cue(launch, POINT, -11, Sound.WeaponCue.LAUNCH), "full launch bank")
	var now := Engine.get_physics_frames()
	check(audio._rifle_overflow_slot(now) == -1, "same-tick overflow is protected")
	var first := Sound.FLIGHT_POOL * Sound.VOICES_PER_POOL
	var timeout := Time.get_ticks_msec() + 500
	while audio._voices[first].get_playback_position() < Sound.WEAPON_ONSET_SECONDS and Time.get_ticks_msec() < timeout:
		await process_frame
	var reuse := audio._rifle_overflow_slot(Engine.get_physics_frames())
	check(reuse >= first and audio._voices[reuse].playing, "a mixed overflow tail can yield before ending")
	audio.reset()
	audio._groups[launch] = original
	AudioServer.remove_bus_effect(bus, 0)
	audio.free()
	camera.free()
	mix.free()
	await create_timer(0.28).timeout
	print("DYNAMIC_TAIL failures=", failures)
	quit(int(not failures.is_empty()))


extends SceneTree

const COMBAT_AUDIO = preload("res://scripts/mechanic_lab_combat_audio.gd")
const ZOMBIE = preload("res://scripts/mechanic_lab_zombie.gd")
const LAB_SCRIPT = preload("res://scripts/mechanic_lab.gd")
var failures: Array[String] = []
var checks := 0

class BeforeAudioDispatch extends Node:
	var hit: Callable

	func _physics_process(_delta: float) -> void:
		set_physics_process(false)
		hit.call()

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)
		push_error(label)

func tone() -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = 48000
	var data := PackedByteArray()
	data.resize(48000)
	for i in 24000:
		var t := float(i) / stream.mix_rate
		data.encode_s16(2 * i, roundi(5000.0 * (sin(TAU * 1000.0 * t) + sin(TAU * 8000.0 * t))))
	stream.data = data
	return stream

func band_power(frames: PackedVector2Array, hz: float) -> float:
	var x := 0.0
	var y := 0.0
	var count := mini(4800, frames.size() - 4800)
	for i in count:
		var phase := TAU * hz * i / AudioServer.get_mix_rate()
		var sample := frames[4800 + i].x
		x += sample * cos(phase)
		y += sample * sin(phase)
	return (x * x + y * y) / float(count * count) if count > 0 else 0.0

func capture_ratio(voice: AudioStreamPlayer3D, capture: AudioEffectCapture) -> float:
	voice.stop()
	await create_timer(0.08).timeout
	capture.clear_buffer()
	voice.play()
	await create_timer(0.35).timeout
	var frames := capture.get_buffer(capture.get_frames_available())
	voice.stop()
	var low := band_power(frames, 1000.0)
	return band_power(frames, 8000.0) / low if low > 0.00000001 else -1.0

func next_zombie_hit(lab, capture: AudioEffectCapture = null) -> int:
	var before: int = lab.player_health
	for i in 180:
		await physics_frame
		if lab.player_health < before:
			return before - lab.player_health
		if capture != null:
			capture.clear_buffer()
	return 0

func check_movement_audio(bus: int, capture: AudioEffectCapture) -> void:
	var lab = preload("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	var movement = lab.get_node_or_null("MovementAudio")
	check(movement != null, "MechanicLab connects player contacts to a movement audio node")
	if movement == null:
		lab.free()
		return
	var toggle := lab.get_node("HUD/CombatAudioToggle") as CheckButton
	check(not toggle.button_pressed and not movement.footsteps_enabled
		and movement.groups.get("grass", []).size() == 6 and movement.rejected_count == 0,
		"All six private grass samples load while lab audio starts muted")
	var grass_rows: Array = movement.reader.data.audio.grass
	var moved_row: Dictionary = grass_rows[0].duplicate()
	var normalized := String(moved_row.path).replace("\\", "/")
	var extraction := normalized.rfind("/extracted/")
	check(extraction >= 0, "The verified grass sample belongs to the Research extraction")
	if extraction >= 0:
		moved_row.path = "Z:\\Old MD2 Research\\" + normalized.substr(extraction + 1).replace("/", "\\")
		var moved := movement.reader.audio_stream(moved_row) as AudioStreamOggVorbis
		check(moved != null and is_equal_approx(moved.get_length(), movement.groups.grass[0].stream.get_length()),
			"MechanicLab resolves an old absolute path to the same verified grass sample")
		moved_row.sha256 = "0".repeat(64)
		check(movement.reader.audio_stream(moved_row) == null, "A relocated grass sample still requires its original checksum")
	for voice: AudioStreamPlayer3D in movement.step_voices:
		voice.bus = AudioServer.get_bus_name(bus)
	Input.action_press("move_forward")
	for i in 35:
		await physics_frame
	check(movement.event_count.grass == 0, "Muted locomotion schedules no sounds")
	Input.action_release("move_forward")
	for i in 25:
		await physics_frame
	toggle.button_pressed = true
	for i in 20:
		await physics_frame
	check(movement.event_count.grass == 0, "Idle on grass schedules no steps")
	capture.clear_buffer()
	Input.action_press("move_forward")
	for i in 65:
		await physics_frame
	var steps: int = movement.event_count.grass
	var peak := 0.0
	for sample in capture.get_buffer(capture.get_frames_available()):
		peak = maxf(peak, maxf(absf(sample.x), absf(sample.y)))
	check(steps >= 3 and peak > 0.001 and peak < 0.9,
		"Movement contacts send MD2 grass steps to the mixer with headroom")
	Input.action_release("move_forward")
	Input.action_press("jump")
	for i in 10:
		await physics_frame
		if not lab.player._grounded:
			break
	Input.action_release("jump")
	var before_landing: int = movement.event_count.grass
	var stayed_quiet := true
	for i in 75:
		capture.clear_buffer()
		await physics_frame
		if lab.player._grounded:
			break
		stayed_quiet = stayed_quiet and movement.event_count.grass == before_landing
	check(lab.player._grounded and stayed_quiet and movement.event_count.landing == 1
		and movement.event_count.grass == before_landing
		and movement.last_sources.get("land_grass", "").begins_with("sfx_player_land_grassPath_"),
		"A normal jump plays the pinned MD2 landing family without adding a grass footstep")
	for i in 12:
		await physics_frame
	var landing_peak := 0.0
	for sample in capture.get_buffer(capture.get_frames_available()):
		landing_peak = maxf(landing_peak, maxf(absf(sample.x), absf(sample.y)))
	check(landing_peak > 0.001 and landing_peak < 0.9, "The ordinary landing produces audible PCM with headroom")
	toggle.button_pressed = false
	check(not movement.footsteps_enabled and not movement.step_voices.any(func(voice): return voice.playing),
		"Turning off lab audio stops movement voices immediately")
	await check_movement_support(lab, movement, toggle)
	toggle.button_pressed = true
	movement.groups.land_grass.clear()
	var previous_slot: int = movement._step_index
	var previous_landing: int = movement.event_count.landing
	var previous_steps: int = movement.event_count.grass
	var previous_roles: Array = movement._step_landing.duplicate()
	var touchdowns: Array[Vector3] = []
	lab.player.surface_contact.connect(func(point, landed):
		if landed:
			touchdowns.append(point))
	check(lab.player.drop_for_lab(0.35), "The missing landing media fixture starts a real drop")
	for i in 45:
		await physics_frame
		if not touchdowns.is_empty():
			break
	check(touchdowns.size() == 1 and lab.player.is_on_floor(), "The player still lands on grass without landing media")
	check(movement._step_index == previous_slot and movement.event_count.landing == previous_landing
		and movement.event_count.grass == previous_steps and movement._step_landing == previous_roles,
		"A missing landing family never spends a verified footstep or changes the voice pool")
	var steps_after_touchdown: int = movement.event_count.grass
	lab.player.surface_contact.emit(lab.player.global_position, false)
	check(movement.event_count.grass == steps_after_touchdown + 1, "Footsteps still play without a landing family")
	toggle.button_pressed = false
	print("MECHANIC_LAB_MOVEMENT_AUDIO steps=", steps, " landing=", movement.event_count.landing,
		" step_peak=", peak, " landing_peak=", landing_peak)
	lab.free()

func check_movement_support(lab, movement, toggle: CheckButton) -> void:
	lab.reset_player()
	toggle.button_pressed = true
	var dust := lab.get_node("MovementDust") as Node3D
	var floor_body := lab.get_node("Ground") as StaticBody3D
	floor_body.position.y += 0.25
	lab.player.global_position += Vector3.UP * 0.75
	for i in 45:
		await physics_frame
	check(lab.player.is_on_floor(), "The raised grass floor physically supports the player")
	var landing_count: int = movement.event_count.landing
	check(lab.player.drop_for_lab(0.25), "The grass floor fixture starts a real ordinary drop")
	for i in 45:
		await physics_frame
		if movement.event_count.landing > landing_count:
			break
	var landed_at: Vector3 = lab.player.global_position
	var last_event: Dictionary = movement.events.back()
	check(movement.event_count.landing == landing_count + 1 and last_event.key == "land_grass"
		and is_equal_approx(float(last_event.at[1]), 0.25),
		"Ordinary landing audio uses the raised floor height instead of the posed soles")
	check(dust.get_children().any(func(particle): return particle.visible),
		"The supported ordinary landing still emits dust")
	dust.clear()
	var before: int = movement.events.size()
	lab.player.surface_contact.emit(landed_at + Vector3.UP * 2.0, false)
	lab.player.surface_contact.emit(Vector3(51.0, 0.25, 0.0), false)
	check(movement.events.size() == before and not dust.get_children().any(func(particle): return particle.visible),
		"Feet in the air or past the grass edge start neither steps nor grass dust")
	toggle.button_pressed = false
	await create_timer(0.08).timeout

func check_movement_audio_manifest_fallback() -> void:
	var setting := "MD2_OVERWORLD_BUNDLE"
	var old_path := OS.get_environment(setting)
	var had_path := OS.has_environment(setting)
	var missing := ProjectSettings.globalize_path("user://absent_mechanic_lab_audio_fixture.json")
	check(not FileAccess.file_exists(missing), "The fallback test starts without an audio manifest")
	var stale := ProjectSettings.globalize_path("user://stale_mechanic_lab_audio_%d.json" % OS.get_process_id())
	var file := FileAccess.open(stale, FileAccess.WRITE)
	check(file != null, "The stale ambience manifest fixture can be written")
	if file == null:
		return
	file.store_string(JSON.stringify({
		"schema": "private_overworld_v1", "private_only": true,
		"audio": {"grass": [{"path": "Z:/Old MD2 Research/extracted/missing_grass.ogg", "sha256": "0".repeat(64)}]},
	}))
	file.close()
	for path in [missing, stale]:
		var fixture := "missing manifest" if path == missing else "manifest with unavailable media"
		OS.set_environment(setting, path)
		var lab = preload("res://scenes/dev/MechanicLab.tscn").instantiate()
		root.add_child(lab)
		current_scene = lab
		if had_path:
			OS.set_environment(setting, old_path)
		else:
			OS.unset_environment(setting)
		var movement = lab.get_node_or_null("MovementAudio")
		check(movement != null, "MechanicLab falls back to its verified movement bank (%s)" % fixture)
		if movement != null:
			check(movement.groups.get("grass", []).size() == 6 and movement.groups.get("land_grass", []).size() == 4
				and movement.rejected_count == 0 and not movement.footsteps_enabled,
				"The standalone bank loads ten verified streams and starts muted (%s)" % fixture)
			lab.get_node("HUD/CombatAudioToggle").button_pressed = true
			for i in 12:
				await physics_frame
			var player: CharacterBody3D = lab.player
			player.surface_contact.emit(player.global_position, false)
			player.surface_contact.emit(player.global_position, true)
			check(movement.event_count.grass == 1 and movement.event_count.landing == 1
				and movement.last_sources.get("land_grass", "").begins_with("sfx_player_land_grassPath_"),
				"Ground contacts dispatch the verified grass step and landing banks (%s)" % fixture)
		lab.free()
	DirAccess.remove_absolute(stale)

func check_movement_audio_partial_bundle() -> void:
	var directory := ProjectSettings.globalize_path("user://mechanic_lab_step_only_%d" % OS.get_process_id())
	var manifest_dir := directory.path_join("godot_lab/overworld_fidelity_v001")
	var manifest_path := manifest_dir.path_join("bundle.private.json")
	var step_path := directory.path_join("step.ogg")
	var original_step := LAB_SCRIPT.WeaponSource.research_root().path_join(LAB_SCRIPT.STEP_DIRECTORY) \
		.path_join("sfx_player_stepGrass-001_soundWave.ogg")
	var prepared := DirAccess.make_dir_recursive_absolute(manifest_dir) == OK \
		and DirAccess.copy_absolute(original_step, step_path) == OK
	check(prepared, "A copied bundle can carry its own verified footstep without a landing bank")
	if not prepared:
		return
	var manifest := FileAccess.open(manifest_path, FileAccess.WRITE)
	check(manifest != null, "The step-only audio manifest can be written")
	if manifest == null:
		return
	var sample: Array = LAB_SCRIPT.FLOOR_STEP_BANKS.grass[1][0]
	manifest.store_string(JSON.stringify({
		"schema": "private_overworld_v1", "private_only": true,
		"audio": {"grass": [{"name": "fixture_step", "path": step_path, "sha256": sample[0], "seconds": sample[1]}]},
		"audio_config": {"footsteps_db": -11.0},
	}))
	manifest.close()
	var setting := "MD2_OVERWORLD_BUNDLE"
	var saved_manifest := OS.get_environment(setting)
	var had_manifest := OS.has_environment(setting)
	OS.set_environment(setting, manifest_path)
	var lab = preload("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	if had_manifest:
		OS.set_environment(setting, saved_manifest)
	else:
		OS.unset_environment(setting)
	var movement = lab.get_node_or_null("MovementAudio")
	check(movement != null, "A step-only manifest creates the Lab movement mixer")
	if movement != null:
		check(movement.groups.grass.size() == 1 and movement.groups.grass[0].name == "fixture_step"
			and movement.config.footsteps_db == -11.0, "Recovery preserves the selected bundle step and mix")
		check(movement.groups.land_grass.size() == 4 and movement.rejected_count == 0,
			"A step-only bundle recovers all four checksum-pinned MD2 landings from Research")
		lab.get_node("HUD/CombatAudioToggle").button_pressed = true
		for i in 12:
			await physics_frame
		lab.player.surface_contact.emit(lab.player.global_position, true)
		check(movement.event_count.grass == 0 and movement.event_count.landing == 1
			and movement.last_sources.get("land_grass", "").begins_with("sfx_player_land_grassPath_"),
			"The recovered landing reaches the Lab without playing the copied bundle's footstep")
	lab.free()
	for path in [manifest_path, step_path, manifest_dir, manifest_dir.get_base_dir(), directory]:
		DirAccess.remove_absolute(path)

func check_landing_voice_under_step_burst(bus: int, capture: AudioEffectCapture) -> void:
	var lab = preload("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	var toggle := lab.get_node("HUD/CombatAudioToggle") as CheckButton
	toggle.button_pressed = true
	var movement = lab.get_node("MovementAudio")
	var player: CharacterBody3D = lab.player
	for i in 12:
		await physics_frame
	# Deliver the real movement event at grounded positions while the mixer
	# is waiting for its next update. Repeat after playback has started.
	var point := player.global_position
	player.surface_contact.emit(point, true)
	var landing: AudioStreamPlayer3D
	for voice: AudioStreamPlayer3D in movement.step_voices:
		if voice.playing and movement.groups.land_grass.any(func(row): return row.stream == voice.stream):
			landing = voice
			break
	check(landing != null, "A supported landing queues an original grass landing sample")
	if landing == null:
		lab.free()
		return
	var source := landing.stream
	for i in 4:
		player.surface_contact.emit(point + Vector3.RIGHT * (i + 1) * 0.1, false)
	check(landing.playing and landing.stream == source,
		"A burst of supported footsteps keeps the landing onset queued")
	landing.bus = AudioServer.get_bus_name(bus)
	capture.clear_buffer()
	await create_timer(0.12).timeout
	var peak := 0.0
	for sample in capture.get_buffer(capture.get_frames_available()):
		peak = maxf(peak, maxf(absf(sample.x), absf(sample.y)))
	check(landing.playing and landing.stream == source and landing.get_playback_position() > 0.0
		and peak > 0.001 and peak < 0.9, "The original landing reaches the isolated mixer through the burst")
	for i in 4:
		player.surface_contact.emit(point + Vector3.LEFT * (i + 1) * 0.1, false)
	check(landing.playing and landing.stream == source, "Further supported steps keep the active landing tail")
	toggle.button_pressed = false
	check(not landing.playing, "Muting stops the protected landing voice")
	print("MECHANIC_LAB_LANDING_VOICE peak=", peak, " preserved=", landing.stream == source)
	await create_timer(0.08).timeout
	lab.free()

func check_run_step_after_landing(bus: int, capture: AudioEffectCapture) -> void:
	var lab = preload("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	var movement = lab.get_node("MovementAudio")
	var player = lab.player
	var step_ticks: Array[int] = []
	player.surface_contact.connect(func(_point: Vector3, landed: bool):
		if not landed:
			step_ticks.append(Engine.get_physics_frames()))
	lab.reset_player()
	lab.get_node("HUD/CombatAudioToggle").button_pressed = true
	for voice: AudioStreamPlayer3D in movement.step_voices:
		voice.bus = AudioServer.get_bus_name(bus)
	for i in 3:
		await physics_frame
	Input.action_press("move_forward")
	for i in 28:
		await physics_frame
	var landing_before: int = movement.event_count.landing
	Input.action_press("jump")
	for i in 9:
		await physics_frame
		if not player._grounded:
			break
	Input.action_release("jump")
	for i in 75:
		await physics_frame
		if movement.event_count.landing > landing_before:
			break
	var steps_before: int = movement.event_count.grass
	var touchdown: float = player.simulation_clock
	step_ticks.clear()
	var landing: AudioStreamPlayer3D
	for voice: AudioStreamPlayer3D in movement.step_voices:
		if voice.playing and movement.groups.land_grass.any(func(row): return row.stream == voice.stream):
			landing = voice
			break
	check(landing != null and movement.event_count.landing == landing_before + 1,
		"The running jump queues one grass landing")
	if landing == null:
		Input.action_release("move_forward")
		lab.free()
		return
	var landing_source := landing.stream
	await physics_frame
	check(movement.event_count.grass == steps_before, "The touchdown pose does not add an immediate footstep")

	var zombies := lab.get_node("Zombies")
	var ear: Vector3 = lab.get_node("CombatAudio").zombie_listener.global_position
	capture.clear_buffer()
	for tick in 7:
		for i in 100:
			zombies.zombie_attack_audio.emit(ear + Vector3(2.0, 0.0, i * 0.08), true)
		await physics_frame
	var step_voice: AudioStreamPlayer3D
	for voice: AudioStreamPlayer3D in movement.step_voices:
		if voice.playing and movement.groups.grass.any(func(row): return row.stream == voice.stream):
			step_voice = voice
			break
	check(movement.event_count.grass == steps_before + 1 and step_voice != null
		and landing.playing and landing.stream == landing_source,
		"The first new running plant plays alongside the landing during a zombie cue burst")
	var dust := lab.get_node("MovementDust")
	var wind := lab.get_node("MovementWind")
	var contact_tick := step_ticks[0] if not step_ticks.is_empty() else -1
	check(step_ticks.size() == 1
		and dust._particles.any(func(puff): return puff.contact_tick == contact_tick and puff.sprite.visible)
		and wind._wakes.any(func(wake): return wake.contact_tick == contact_tick and wake.mesh.visible),
		"The restored running plant starts dust and wind on the same physics tick")
	check(player.simulation_clock - touchdown < 0.15, "The fixture samples the first tenth-second after touchdown")
	Input.action_release("move_forward")
	await create_timer(0.10).timeout
	if step_voice != null:
		check(step_voice.get_playback_position() > 0.0, "The first new running step reaches the mixer")
	var peak := 0.0
	for sample in capture.get_buffer(capture.get_frames_available()):
		peak = maxf(peak, maxf(absf(sample.x), absf(sample.y)))
	check(peak > 0.001 and peak < 0.9, "The post-landing movement mix has headroom")
	print("MECHANIC_LAB_POST_LANDING_STEP count=", movement.event_count.grass - steps_before, " peak=", peak)
	lab.free()

func check_crossbow_fire_under_impact_burst(audio: Node, bus: int, capture: AudioEffectCapture) -> void:
	audio.queue_crossbow_samples(audio._research_root())
	audio.reset()
	var point := Vector3.FORWARD * 2.0
	audio.crossbow_fired(point)
	var fire_samples: Array = audio._groups.get(&"crossbow_fire", [])
	var fire: AudioStreamPlayer3D
	for voice: AudioStreamPlayer3D in audio._voices:
		if voice.playing and voice.stream in fire_samples:
			fire = voice
			break
	check(fire != null, "Polaris queues the original firing sample")
	if fire == null:
		return
	var source := fire.stream
	for i in 25:
		audio.crossbow_impact(point + Vector3.RIGHT * i * 0.1)
	check(fire.playing and fire.stream == source
		and audio._next_choice.get(&"crossbow_hit", -1) == 2,
		"A simultaneous volley of impacts keeps the firing onset and two impact cues")
	var bus_name := AudioServer.get_bus_name(bus)
	for voice: AudioStreamPlayer3D in audio._voices:
		voice.bus = &"Master"
	fire.bus = bus_name
	capture.clear_buffer()
	await create_timer(0.11).timeout
	var peak := 0.0
	for sample in capture.get_buffer(capture.get_frames_available()):
		peak = maxf(peak, maxf(absf(sample.x), absf(sample.y)))
	check(fire.stream == source and peak > 0.001 and peak < 0.9,
		"The isolated original firing sample reaches the mixer through the impacts")
	print("MECHANIC_LAB_CROSSBOW_FIRE peak=", peak)
	fire.bus = &"Master"
	audio.reset()
	for i in 3:
		audio.crossbow_impact(point)
	audio.crossbow_fired(point)
	check(audio._voices.any(func(voice): return voice.playing and voice.stream in fire_samples),
		"Polaris can still fire when the impacts arrive first on the same tick")
	audio.reset()

func check_bow_fire_during_crossbow_impacts(bus: int, capture: AudioEffectCapture) -> void:
	var lab = preload("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	for i in 12:
		await physics_frame
	var menu := lab.get_node("HUD/Weapon") as OptionButton
	for weapon in [3, 6]:
		menu.select(weapon)
		menu.item_selected.emit(weapon)
	var audio = lab.get_node("CombatAudio")
	lab.get_node("HUD/CombatAudioToggle").button_pressed = true
	var samples: Array = audio._groups.get(&"bow_fire", [])
	check(lab._bow != null and samples.size() == 3, "Standard Bow loads its three source firing samples")
	if lab._bow == null or samples.is_empty():
		lab.free()
		return
	var point: Vector3 = lab.player.global_position + Vector3.UP
	audio.reset()
	# Reset selects the first weapon voice. Route it before playback starts
	# so its short firing onset reaches the capture bus from the first mix.
	var firing := audio._voices[0] as AudioStreamPlayer3D
	firing.bus = AudioServer.get_bus_name(bus)
	capture.clear_buffer()
	var impact_before: int = audio._next_choice.get(&"crossbow_hit", 0)
	lab._bow.fire_arrow(point, Vector3.FORWARD, 1, point, true)
	# Bolts can land on the following physics tick after Bow fires.
	await physics_frame
	for i in 25:
		audio.crossbow_impact(point + Vector3.RIGHT * float(i) * 0.1)
	check(firing.playing and firing.stream in samples
		and audio._next_choice.get(&"crossbow_hit", 0) == (impact_before + 2) % 3,
		"A Bow release keeps its pinned sample through next-tick impacts from old crossbow bolts")
	# Wait for the mixer to advance, since the headless audio driver can
	# deliver several physics ticks' worth of audio in one batch.
	for i in 30:
		if firing.get_playback_position() >= 0.1 and capture.get_frames_available() > 0:
			break
		await physics_frame
	var peak := 0.0
	for value in capture.get_buffer(capture.get_frames_available()):
		peak = maxf(peak, maxf(absf(value.x), absf(value.y)))
	check(peak > 0.001 and peak < 0.9, "Standard Bow's firing onset reaches the isolated mixer")
	print("MECHANIC_LAB_BOW_FIRE peak=", peak)
	audio.reset()
	for i in 3:
		audio.crossbow_impact(point)
	lab._bow.fire_arrow(point, Vector3.FORWARD, 2, point, false)
	check(audio._voices.any(func(voice): return voice.playing and voice.stream in samples),
		"Bow can fire when old crossbow impacts fill the shared voices first")
	audio.set_enabled(false, point)
	lab.free()

func check_weapon_onsets_under_mixed_impacts(audio: Node, bus: int, capture: AudioEffectCapture) -> void:
	audio.set_enabled(true, Vector3.ZERO)
	audio.reset()
	audio.sword_equipped = true
	var point := Vector3.FORWARD * 2.0
	var weapon_voices: Array[AudioStreamPlayer3D] = audio._voices.slice(0, audio.VOICES_PER_POOL)
	var firing := weapon_voices[0] as AudioStreamPlayer3D
	firing.bus = AudioServer.get_bus_name(bus)
	capture.clear_buffer()
	audio.crossbow_fired(point)
	var fire_stream := firing.stream
	audio.crossbow_impact(point)
	audio.crossbow_impact(point)
	audio.contact(point, 601, false)
	audio.slam_landed(point)
	check(fire_stream in audio._groups[&"crossbow_fire"] and firing.playing and firing.stream == fire_stream,
		"A melee hit and landing preserve a crossbow firing onset queued on the same tick")
	var sword_voice: AudioStreamPlayer3D
	var landing_voice: AudioStreamPlayer3D
	for voice: AudioStreamPlayer3D in weapon_voices:
		if voice.stream in audio._groups[&"sword_hit"]:
			sword_voice = voice
		elif voice.stream in audio._groups[&"slam"]:
			landing_voice = voice
	check(sword_voice != null and landing_voice != null,
		"The confirmed sword hit and heavy landing each claim a bolt impact voice")
	var catch_up_frame := Engine.get_physics_frames() + ceili(0.10 * Engine.physics_ticks_per_second)
	if sword_voice != null and landing_voice != null:
		var hit_stream := sword_voice.stream
		var landing_stream := landing_voice.stream
		var choice: int = audio._next_choice.get(&"crossbow_fire", 0)
		# Advance multiple simulation ticks without yielding to the mixer.
		var next_shot: AudioStreamPlayer3D = audio._play(&"crossbow_fire", point, -9.0, catch_up_frame)
		check(next_shot == null and audio._next_choice.get(&"crossbow_fire", 0) == choice
			and firing.stream == fire_stream and sword_voice.stream == hit_stream
			and landing_voice.stream == landing_stream,
			"Later simulation ticks cannot steal weapon onsets that have yet to mix")
		await physics_frame
		for i in 25:
			audio.crossbow_impact(point + Vector3.RIGHT * i * 0.1)
		check(firing.stream == fire_stream and sword_voice.playing and sword_voice.stream == hit_stream
			and landing_voice.playing and landing_voice.stream == landing_stream,
			"Following-tick bolt impacts cannot steal the three active weapon onsets")
	var peak := 0.0
	for i in 24:
		await physics_frame
		for sample in capture.get_buffer(capture.get_frames_available()):
			peak = maxf(peak, maxf(absf(sample.x), absf(sample.y)))
		if peak > 0.001:
			break
	check(firing.stream == fire_stream and peak > 0.001 and peak < 0.9,
		"The protected firing stream reaches the Dummy mixer during mixed weapon cues")
	var deadline := Time.get_ticks_msec() + 500
	while firing.playing and firing.get_playback_position() < 0.08 and Time.get_ticks_msec() < deadline:
		await process_frame
	var firing_tail_ready := firing.playing and firing.get_playback_position() >= 0.08
	var all_slots_playing := weapon_voices.all(func(voice): return voice.playing)
	var next_shot: AudioStreamPlayer3D = audio._play(&"crossbow_fire", point, -9.0, catch_up_frame)
	check(firing_tail_ready and all_slots_playing and next_shot != null
		and next_shot.stream in audio._groups[&"crossbow_fire"],
		"A later shot can reclaim a weapon tail once its onset has reached the mixer")
	print("MECHANIC_LAB_MIXED_WEAPON_ONSETS peak=", peak)
	firing.bus = &"Master"
	audio.reset()
	audio.sword_equipped = false
	audio.set_enabled(false, point)

func check_weapon_swing_onset(audio: Node, bus: int, capture: AudioEffectCapture) -> void:
	audio.set_enabled(true, Vector3.ZERO)
	if not audio._groups.has(&"gauntlet_swing_2") and not audio._weapon_sample_jobs.has(&"gauntlet_swing_2"):
		audio.queue_gauntlet_samples(audio._research_root())
	if not audio._groups.has(&"crossbow_hit") and not audio._weapon_sample_jobs.has(&"crossbow_hit"):
		audio.queue_crossbow_samples(audio._research_root())
	audio.reset()
	var point := Vector3.FORWARD * 2.0
	var swing := audio._voices[0] as AudioStreamPlayer3D
	var old_bus := swing.bus
	swing.bus = AudioServer.get_bus_name(bus)
	capture.clear_buffer()
	audio.gauntlet_swung(point, 2, false)
	var swing_stream := swing.stream
	audio.crossbow_impact(point + Vector3.LEFT)
	audio.crossbow_impact(point + Vector3.RIGHT)
	check(audio._voice_groups.count(&"crossbow_hit") == 2, "Two bolt impacts fill the remaining weapon voices")
	audio.weapon_contact(point, 710)
	check(swing_stream in audio._groups.get(&"gauntlet_swing_2", []) and swing.stream == swing_stream,
		"The confirmed melee hit keeps the pending swing when another voice can yield")
	check(audio._voice_groups.has(&"hit"), "The confirmed hit still claims a weapon voice")
	var peak := 0.0
	var deadline := Time.get_ticks_msec() + 400
	while peak < 0.001 and Time.get_ticks_msec() < deadline:
		await process_frame
		for frame in capture.get_buffer(capture.get_frames_available()):
			peak = maxf(peak, maxf(absf(frame.x), absf(frame.y)))
	check(swing.stream == swing_stream and peak > 0.001 and peak < 0.9,
		"The preserved swing reaches the isolated Dummy mix")
	print("MELEE_SWING_VOICE peak=", peak)
	swing.bus = old_bus
	audio.reset()
	for i in COMBAT_AUDIO.VOICES_PER_POOL:
		audio.crossbow_impact(point)
	audio.gauntlet_swung(point, 2, false)
	check(audio._voice_groups.has(&"gauntlet_swing_2") and audio._voice_groups.count(&"crossbow_hit") == 2,
		"A new swing can reclaim an ordinary transient when the weapon pool is full")
	audio.reset()
	audio.gauntlet_swung(point, 2, false)
	audio.crossbow_fired(point)
	audio.weapon_contact(point, 711)
	audio.weapon_contact(point, 712)
	check(audio._voice_groups.has(&"crossbow_fire") and audio._voice_groups.count(&"hit") == 2,
		"A confirmed contact can reclaim a swing when all other voices have protected onsets")
	audio.reset()
	audio.set_enabled(false, point)

func check_overlapping_heavy_landings(audio: Node, bus: int, capture: AudioEffectCapture) -> void:
	audio.set_enabled(true, Vector3.ZERO)
	audio.reset()
	await create_timer(0.08).timeout
	var point := Vector3.FORWARD * 2.0
	var grass_samples: Array = audio._groups[&"slam_grass"]
	var first_choice: int = audio._next_choice.get(&"slam_grass", 0)
	var weapon_voices: Array[AudioStreamPlayer3D] = audio._voices.slice(0, COMBAT_AUDIO.VOICES_PER_POOL)
	var weapon_buses: Array[StringName] = []
	for voice in weapon_voices:
		weapon_buses.append(voice.bus)
		voice.bus = &"Master"
	for i in COMBAT_AUDIO.VOICES_PER_POOL:
		audio._play(&"hit", point, -9.0, -1, true)
	check(weapon_voices.size() == COMBAT_AUDIO.VOICES_PER_POOL and weapon_voices.all(func(voice): return voice.playing),
		"The weapon pool is filled with three pending hit onsets")
	var mix_bus := AudioServer.get_bus_name(bus)
	var surface_voices: Array[AudioStreamPlayer3D] = audio._surface_landing_voices
	var first_surface_bus := AudioServer.bus_count
	var surface_captures: Array[AudioEffectCapture] = []
	var surface_peaks: Array[float] = []
	for i in surface_voices.size():
		AudioServer.add_bus()
		var layer_bus := first_surface_bus + i
		var bus_name := StringName("HeavyLandingLayer%d" % i)
		AudioServer.set_bus_name(layer_bus, bus_name)
		AudioServer.set_bus_send(layer_bus, mix_bus)
		var layer_capture := AudioEffectCapture.new()
		layer_capture.buffer_length = 2.0
		AudioServer.add_bus_effect(layer_bus, layer_capture)
		surface_voices[i].bus = bus_name
		surface_captures.append(layer_capture)
		surface_peaks.append(0.0)
	capture.clear_buffer()
	var contacts := [point, point + Vector3.RIGHT, point + Vector3.LEFT]
	for contact in contacts:
		audio.slam_landed(contact)
	var overflow := point + Vector3.RIGHT * 2.0
	audio.slam_landed(overflow)
	var layers := audio.get_children().filter(func(child):
		return child is AudioStreamPlayer3D and child.playing and child.stream in grass_samples)
	var samples_at: Dictionary[Vector3, AudioStream] = {}
	for voice: AudioStreamPlayer3D in layers:
		samples_at[voice.global_position] = voice.stream
	var positions_preserved := layers.size() == contacts.size()
	for i in contacts.size():
		var expected: AudioStream = grass_samples[(first_choice + i) % grass_samples.size()]
		positions_preserved = positions_preserved and samples_at.get(contacts[i]) == expected
	check(positions_preserved, "A fourth ground contact cannot replace the three pending surface onsets")
	check(audio._next_choice[&"slam_grass"] == (first_choice + contacts.size()) % grass_samples.size(),
		"An overflow above the surface voice budget does not consume a sample")
	check(weapon_voices.all(func(voice): return voice != null and voice.playing and voice.stream in audio._groups[&"hit"]),
		"The ground contacts preserve the three pending weapon onsets")
	# The audio clock can finish a short voice before a slow frame resumes.
	# The isolated buses retain the mixed samples from each landing.
	var peak := 0.0
	for tick in 24:
		await physics_frame
		for sample in capture.get_buffer(capture.get_frames_available()):
			peak = maxf(peak, maxf(absf(sample.x), absf(sample.y)))
		for i in surface_captures.size():
			var layer_capture := surface_captures[i]
			for sample in layer_capture.get_buffer(layer_capture.get_frames_available()):
				surface_peaks[i] = maxf(surface_peaks[i], maxf(absf(sample.x), absf(sample.y)))
		if peak > 0.001 and surface_peaks.all(func(value): return value > 0.001):
			break
	check(surface_peaks.size() == contacts.size() and surface_peaks.all(func(value): return value > 0.001)
		and peak > 0.001 and peak < 0.9, "Heavy landing debris alone reaches the silent mixer")
	var deadline := Time.get_ticks_msec() + 1000
	while Time.get_ticks_msec() < deadline and surface_voices.all(func(voice):
			return voice.playing and voice.get_playback_position() < COMBAT_AUDIO.WEAPON_ONSET_SECONDS):
		await process_frame
	audio.slam_landed(overflow)
	check(surface_voices.any(func(voice): return voice.playing and voice.global_position == overflow),
		"A surface contact can reuse a voice once its onset has reached the mixer")
	audio.set_enabled(false, point)
	check(layers.all(func(voice): return not voice.playing and voice.stream == null),
		"Mute clears every active heavy ground contact")
	for voice in surface_voices:
		voice.bus = &"Master"
	for i in surface_captures.size():
		AudioServer.remove_bus(first_surface_bus)
	for i in weapon_voices.size():
		weapon_voices[i].bus = weapon_buses[i]
	print("MECHANIC_LAB_HEAVY_SURFACE layers=", layers.size(), " peaks=", surface_peaks, " mix_peak=", peak)

func check_heavy_landing_weapon_priority(audio: COMBAT_AUDIO) -> void:
	var point := Vector3.FORWARD * 2.0
	audio.set_enabled(true, point)
	audio.prepare_melee_tool(audio._research_root(), &"shovel")
	if not audio._groups.has(&"gauntlet_slam") and not audio._weapon_sample_jobs.has(&"gauntlet_slam"):
		audio.queue_gauntlet_samples(audio._research_root())
	var landings := {
		&"slam": audio.sword_landing_impact.bind(point),
		&"tool_shovel_4": audio.tool_landed.bind(&"shovel", point),
		&"gauntlet_slam": audio.gauntlet_slam_landed.bind(point),
	}
	for group: StringName in landings:
		audio.reset()
		for slot in COMBAT_AUDIO.VOICES_PER_POOL:
			audio._play(&"hit", point + Vector3.RIGHT * (slot + 1), -9.0, -1, true)
		var initial_groups := audio._voice_groups.slice(0, COMBAT_AUDIO.VOICES_PER_POOL)
		landings[group].call()
		var slot := audio._borrowed_contact_slot
		check(slot >= COMBAT_AUDIO.VOICES_PER_POOL and audio._voice_groups[slot] == group
			and audio._voices[slot].playing and audio._voices[slot].global_position == point,
			"The %s landing uses the idle reserve at the impact position" % group)
		check(initial_groups.count(&"hit") == COMBAT_AUDIO.VOICES_PER_POOL
			and audio._voice_groups.slice(0, COMBAT_AUDIO.VOICES_PER_POOL) == initial_groups,
			"The %s landing keeps the three protected weapon onsets" % group)
		if group == &"tool_shovel_4":
			audio.tool_landing_accent(&"shovel", point)
			check(slot >= 0 and audio._voice_groups[slot] == group,
				"The Shovel dirt accent yields to the primary landing when the reserve is busy")
		audio.reset()
		for index in COMBAT_AUDIO.VOICES_PER_POOL:
			audio._play(&"hit", point + Vector3.RIGHT * (index + 1), -9.0, -1, true)
			audio._play(&"zombie_step", point + Vector3.LEFT * (index + 1), -9.0)
		var steps := audio._voices.slice(COMBAT_AUDIO.STEP_POOL * COMBAT_AUDIO.VOICES_PER_POOL)
		check(steps.size() == COMBAT_AUDIO.VOICES_PER_POOL and steps.all(func(voice): return voice.playing),
			"The crowded landing has no flight voices and three active footsteps")
		var original_bus := audio._surface_landing_voices[0].bus
		landings[group].call()
		audio.surface_impact(point, "grass")
		var layers := audio._surface_landing_voices.filter(func(voice): return voice.playing)
		check(layers.size() == 2 and layers.any(func(voice): return voice.stream in audio._groups[group])
			and layers.any(func(voice): return voice.stream in audio._groups[&"slam_grass"]),
			"The %s contact and surface layer coexist when the weapon and step pools are full" % group)
		check(steps.all(func(voice): return voice.playing and voice.stream in audio._groups[&"zombie_step"]),
			"The %s landing leaves the existing footsteps playing" % group)
		var landing := audio._landing_weapon_voice
		audio.surface_impact(point + Vector3.RIGHT, "grass")
		audio.surface_impact(point + Vector3.LEFT, "grass")
		check(landing != null and landing.playing and landing.stream in audio._groups[group],
			"The surface pool wraps without cutting off the active %s landing" % group)
		audio.reset()
		check(landing != null and landing.bus == original_bus and audio._landing_weapon_voice == null,
			"Reset returns the borrowed %s voice to its surface bus" % group)
	audio.set_enabled(false, point)

func check_sabre_debris_audio(bus: int, capture: AudioEffectCapture) -> void:
	var lab = preload("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	var audio = lab.get_node("CombatAudio")
	var movement = lab.get_node("MovementAudio")
	var dust: Node3D = lab.get_node("MovementDust")
	var toggle := lab.get_node("HUD/CombatAudioToggle") as CheckButton
	toggle.button_pressed = true
	var swing = lab.player.reference_audio
	for voice: AudioStreamPlayer in swing.voices:
		voice.bus = AudioServer.get_bus_name(bus)
	var landings: Array[int] = []
	var touchdown_points: Array[Vector3] = []
	lab.player.heavy_jump_landed.connect(func(point, _forward, _serial, _height):
		landings.append(Engine.get_physics_frames())
		touchdown_points.append(point))
	for attempt in 4:
		for i in 20:
			await physics_frame
		if attempt == 0:
			check(lab.player.drop_for_lab(16.0), "The extended drop exercises the airborne loop")
		else:
			lab.get_node("HUD/DropMedium").pressed.emit()
		var before_swing: int = swing.played_count
		var before_swing_events: int = swing.event_count
		for i in 2:
			await physics_frame
		var attack := InputEventKey.new()
		attack.physical_keycode = KEY_E
		attack.pressed = true
		root.push_input(attack, true)
		for i in 2:
			await physics_frame
		attack = InputEventKey.new()
		attack.physical_keycode = KEY_E
		root.push_input(attack, true)
		for i in Engine.physics_ticks_per_second:
			await physics_frame
			if landings.size() > attempt:
				break
		check(landings.size() == attempt + 1, "The audio fixture performs a real Sabre landing")
		if landings.size() != attempt + 1:
			break
		check(swing.played_count == before_swing, "The looping aerial Sabre pose is quiet before touchdown")
		var before := mini(attempt, 1)
		check(audio._next_choice.get(&"slam_grass", 0) == before,
			"Sabre floor contact waits for the montage debris cue")
		capture.clear_buffer()
		if attempt == 1:
			lab.reset_player()
		elif attempt == 2:
			toggle.button_pressed = false
			toggle.button_pressed = true
		elif attempt == 3:
			lab._on_player_hit(100)
		var playback_frame := -1
		var dust_tick := -1.0
		var dust_draw_frame := -1
		var swing_frame := -1
		var swing_notify_frame := -1
		var debris_frame := landings[attempt] + ceili(0.045126423 * Engine.physics_ticks_per_second)
		for i in 18:
			await physics_frame
			if attempt == 0 and Engine.get_physics_frames() == debris_frame:
				for cue in COMBAT_AUDIO.VOICES_PER_POOL:
					audio._play(&"hit", touchdown_points[attempt], -9.0, -1, true)
			if swing_notify_frame < 0 and swing.event_count > before_swing_events:
				swing_notify_frame = Engine.get_physics_frames() - 1
			if swing_frame < 0 and swing.played_count > before_swing:
				swing_frame = Engine.get_physics_frames() - 1
			if playback_frame < 0 and audio._next_choice.get(&"slam_grass", 0) != before:
				playback_frame = Engine.get_physics_frames() - 1
			if dust_draw_frame < 0:
				for particle in dust._particles:
					if not particle.sprite.visible or not is_equal_approx(particle.opacity, 0.72):
						continue
					dust_tick = particle.contact_tick
					if particle.sprite.layers != 0:
						dust_draw_frame = Engine.get_physics_frames() - 1
						break
		if attempt == 0:
			var swing_ticks := ceili(0.033083633 * Engine.physics_ticks_per_second)
			check(swing_notify_frame == landings[attempt] + swing_ticks and swing.event_count == before_swing_events + 1,
				"Sabre schedules one swing at the authored post-audio key after landing")
			check(swing_frame >= swing_notify_frame and swing.played_count == before_swing + 1,
				"Sabre plays the landing swing once presentation reaches the notify")
			var touchdown := touchdown_points[attempt]
			var grass_voices: Array = audio.get_children().filter(func(voice):
				return voice is AudioStreamPlayer3D and voice.stream in audio._groups[&"slam_grass"])
			check(grass_voices.size() == 1 and grass_voices[0].global_position.is_equal_approx(
				Vector3(touchdown.x, 0.0, touchdown.z)),
				"The Sabre debris sample is positioned at the physical touchdown")
			var delay_ticks := ceili(0.045126423 * Engine.physics_ticks_per_second)
			check(dust_tick == landings[attempt] + delay_ticks and playback_frame == dust_draw_frame
				and audio._next_choice.get(&"slam_grass", 0) == 1 and audio._next_choice.get(&"slam", 0) == 0,
				"Sabre keeps the authored dust delay and plays one verified grass cue with the visible burst")
			var peak := 0.0
			for sample in capture.get_buffer(capture.get_frames_available()):
				peak = maxf(peak, maxf(absf(sample.x), absf(sample.y)))
			check(peak > 0.001 and peak < 0.9, "The timed Sabre swing reaches the isolated mixer bus")
			print("MECHANIC_LAB_SABRE_DEBRIS_AUDIO landing=", landings[attempt], " swing=", swing_frame,
				" playback=", playback_frame, " peak=", peak)
		else:
			check(playback_frame == -1 and swing_frame == -1 and swing.played_count == before_swing,
				"Reset, mute and defeat discard unplayed Sabre swing and grass cues")
	check(movement.event_count.landing == 0, "The heavy attack does not also play ordinary landing audio")
	toggle.button_pressed = false
	lab.free()

func check_sabre_crowd_audio(bus: int, capture: AudioEffectCapture) -> void:
	var lab = preload("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	var audio = lab.get_node("CombatAudio")
	var toggle := lab.get_node("HUD/CombatAudioToggle") as CheckButton
	toggle.button_pressed = true
	var reactions: Array[AudioStreamPlayer3D] = audio._voices.slice(COMBAT_AUDIO.VOICES_PER_POOL,
		2 * COMBAT_AUDIO.VOICES_PER_POOL)
	for voice in reactions:
		voice.bus = AudioServer.get_bus_name(bus)
	for i in 20:
		await physics_frame
	var hit_choice: int = audio._next_choice.get(&"hit", 0)
	var forward: Vector3 = lab.player.visual.global_basis.z
	var centre: Vector3 = lab.player.global_position + forward * 1.5
	var right := Vector3.UP.cross(forward)
	var health := [100, 8, 8, 8, 100, 100, 8]
	var group := lab.get_node("Zombies")
	for i in health.size():
		lab.get_node("HUD/SpawnZombie").pressed.emit()
		var zombie = group.get_child(i)
		zombie.set_physics_process(false)
		zombie.collision_layer = 0
		zombie.global_position = centre + right * (i - 3) * 0.35
		zombie.max_health = 100
		zombie.health = health[i]
	var deaths: Array[Vector3] = []
	var hits: Array[int] = []
	group.sabre_contact.connect(func(point, _direction, clip, _index, _serial, lethal):
		if clip == "AirAttack":
			hits.append(Engine.get_physics_frames())
			if lethal:
				deaths.append(point))
	lab.get_node("HUD/DropMedium").pressed.emit()
	for i in 2:
		await physics_frame
	var attack := InputEventKey.new()
	attack.physical_keycode = KEY_E
	attack.pressed = true
	root.push_input(attack, true)
	for i in 2:
		await physics_frame
	attack = InputEventKey.new()
	attack.physical_keycode = KEY_E
	root.push_input(attack, true)
	capture.clear_buffer()
	for i in Engine.physics_ticks_per_second:
		await physics_frame
		if not hits.is_empty():
			break
	print("MECHANIC_LAB_SABRE_CROWD hits=", hits, " deaths=", deaths.size(),
		" health=", group.get_children().map(func(zombie): return zombie.health))
	check(hits.size() == health.size() and hits.all(func(frame): return frame == hits[0])
		and deaths.size() == 4 and group.get_children().map(func(zombie): return zombie.health)
			== [60, 0, 0, 0, 60, 60, 0],
		"A real Sabre dive applies all seven hits on the same physics frame")
	await process_frame
	await process_frame
	check(audio._next_choice.get(&"hit", 0) == (hit_choice + 1) % 5,
		"A crowd dive presents one weapon hit after its contact")
	var listener := lab.player.get_node("CombatAudioListener") as AudioListener3D
	var ear := listener.global_position
	deaths.sort_custom(func(a: Vector3, b: Vector3): return a.distance_squared_to(ear) < b.distance_squared_to(ear))
	var audible_deaths: Array[Vector3] = []
	for voice in reactions:
		if voice.playing and voice.stream in audio._groups[&"death"]:
			audible_deaths.append(voice.global_position)
	check(audible_deaths.size() == 3 and audible_deaths.all(func(point): return point in deaths.slice(0, 3)),
		"The three nearest death cues play through same-frame overflow")
	check(audio._next_choice.get(&"death", -1) == 0 and audio._next_choice.get(&"hurt", 0) == 0,
		"Suppressed zombie reactions do not advance sample rotation")
	await create_timer(0.2).timeout
	var peak := 0.0
	for sample in capture.get_buffer(capture.get_frames_available()):
		peak = maxf(peak, maxf(absf(sample.x), absf(sample.y)))
	check(peak > 0.001 and peak < 0.9, "The isolated zombie reaction pool reaches the mixer with headroom")
	audio.reset()
	var points: Array[Vector3] = []
	for i in 100:
		var point := ear + Vector3(2.0, 0.0, (100 - i) * 0.04)
		points.append(point)
		audio.contact(point, 1001, false)
	await process_frame
	await process_frame
	var nearest := points.slice(-3)
	check(reactions.all(func(voice): return voice.stream in audio._groups[&"hurt"] and voice.global_position in nearest),
		"A far-first hurt burst plays the three nearest reactions")
	var hurt_choice: int = audio._next_choice.get(&"hurt", 0)
	for point in points:
		audio.contact(point, 1002, false)
		audio.contact(point, 1002, true)
	await process_frame
	await process_frame
	check(reactions.all(func(voice): return voice.stream in audio._groups[&"death"] and voice.global_position in nearest)
		and audio._next_choice.get(&"hurt", 0) == hurt_choice,
		"The nearest deaths replace active hurts without selecting suppressed hurt samples")
	# Model consecutive physics ticks delivering cues before a rendered frame.
	audio.reset()
	var onset_frame := Engine.get_physics_frames()
	var near_death_points := [ear + Vector3.RIGHT, ear + Vector3.RIGHT * 2.0, ear + Vector3.RIGHT * 3.0]
	for point: Vector3 in near_death_points:
		audio.contact(point, 1100, true)
	audio.flush_zombie_combat_cues()
	var death_variant: int = audio._next_choice[&"death"]
	var future := onset_frame + ceili(0.10 * Engine.physics_ticks_per_second)
	check(audio._play(&"death", ear + Vector3.RIGHT * 20.0, COMBAT_AUDIO.DEATH_GAIN_DB, future) == null
		and audio._next_choice[&"death"] == death_variant,
		"A fresh death onset survives simulation catch-up")
	await physics_frame
	audio.contact(ear + Vector3.RIGHT * 20.0, 1101, true)
	audio.flush_zombie_combat_cues()
	check(Engine.get_physics_frames() > onset_frame
		and reactions.all(func(voice): return voice.global_position in near_death_points)
		and audio._next_choice[&"death"] == death_variant,
		"A distant death on the next physics tick preserves the three nearby death onsets")
	var closest := ear + Vector3.RIGHT * 0.5
	audio.contact(closest, 1102, true)
	audio.flush_zombie_combat_cues()
	check(reactions.all(func(voice): return voice.global_position in [closest, near_death_points[0], near_death_points[1]]),
		"A closer death can replace the farthest recent onset")
	for i in 6:
		await physics_frame
	var onset_mixed := await wait_for_zombie_onset(reactions)
	var later_death := ear + Vector3.RIGHT * 10.0
	audio.contact(later_death, 1103, true)
	audio.flush_zombie_combat_cues()
	check(onset_mixed and reactions.any(func(voice): return voice.global_position == later_death),
		"A later kill can use a reaction voice after the earlier onsets")
	audio.reset()
	var death_choice: int = audio._next_choice.get(&"death", 0)
	audio.contact(ear + Vector3.RIGHT * 40.0, 1003, true)
	await process_frame
	await process_frame
	check(reactions.all(func(voice): return voice.stream == null)
		and audio._next_choice.get(&"death", 0) == death_choice,
		"An out-of-range death does not reserve a reaction voice")
	audio.contact(nearest[0], 1004, true)
	toggle.button_pressed = false
	await create_timer(0.08).timeout
	check(reactions.all(func(voice): return voice.stream == null), "Muting discards queued zombie reactions")
	lab.free()

func check_baby_zombie_reactions(bus: int, capture: AudioEffectCapture) -> void:
	var lab = preload("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	var group := lab.get_node("Zombies")
	lab.get_node("HUD/SpawnZombie").pressed.emit()
	lab.get_node("HUD/SpawnBabyZombie").pressed.emit()
	check(group.get_child_count() == 2, "The reaction fixture loads both source zombie models")
	if group.get_child_count() != 2:
		lab.free()
		return
	for zombie in group.get_children():
		zombie.set_physics_process(false)
	var toggle := lab.get_node("HUD/CombatAudioToggle") as CheckButton
	toggle.button_pressed = true
	var audio := lab.get_node("CombatAudio")
	var reactions: Array[AudioStreamPlayer3D] = audio._voices.slice(
		COMBAT_AUDIO.VOICES_PER_POOL, COMBAT_AUDIO.VOICES_PER_POOL * 2)
	for voice in reactions:
		voice.bus = AudioServer.get_bus_name(bus)
	var ear: Vector3 = audio.zombie_listener.global_position
	var strike := {"damage": 1, "stagger": 0.0, "strength": 500.0, "angle": 15.0}
	for case: Array in [[0, false, &"hurt", 2], [1, false, &"baby_hurt", 2],
			[0, true, &"death", 3], [1, true, &"baby_death", 3]]:
		var zombie := group.get_child(case[0]) as ZOMBIE
		var bank: Array = audio._groups.get(case[2], [])
		check(bank.size() == case[3], "%s loads all verified variants" % case[2])
		for variant in case[3]:
			audio.reset()
			await create_timer(0.08).timeout
			capture.clear_buffer()
			zombie.health = 1 if case[1] else 8
			var point := ear + Vector3.FORWARD * 2.0
			group.strike_bolt({"collider": zombie, "position": point}, Vector3.FORWARD, 500 + variant, strike)
			audio.flush_zombie_combat_cues()
			check(reactions[0].playing and reactions[0].global_position == point
				and variant < bank.size() and reactions[0].stream == bank[variant],
				"A real %s strike plays variant %d from the correct reaction bank" % [case[2], variant + 1])
			if case[0] == 1:
				check(is_equal_approx(reactions[0].pitch_scale, 1.0), "Baby reactions reuse the voice at neutral pitch")
			else:
				var cents := 1200.0 * log(reactions[0].pitch_scale) / log(2.0)
				check(cents >= -200.01 and cents <= 300.01 and not is_zero_approx(cents),
					"The adult reaction varies pitch inside the range inferred from the cooked event")
			if variant == 0:
				await create_timer(0.25).timeout
				var peak := 0.0
				for sample in capture.get_buffer(capture.get_frames_available()):
					peak = maxf(peak, maxf(absf(sample.x), absf(sample.y)))
				check(peak > 0.001 and peak < 0.9, "%s reaches the silent mixer with headroom" % case[2])
				print("MECHANIC_LAB_ZOMBIE_REACTION ", case[2], " peak=", peak)
	check(audio._groups.get(&"hurt") == audio._groups.get(&"baby_hurt")
		and audio._groups.get(&"death") == audio._groups.get(&"baby_death"),
		"Adult and baby cues reuse the decoded media for the corroborated waveforms")
	audio.reset()
	var near_points := [ear + Vector3.FORWARD, ear + Vector3.FORWARD * 2.0, ear + Vector3.FORWARD * 3.0]
	for strike_index: int in [4, 3, 2, 1, 0]:
		var zombie := group.get_child(strike_index % 2) as ZOMBIE
		zombie.health = 1
		var point := ear + Vector3.FORWARD * (strike_index + 1.0)
		group.strike_bolt({"collider": zombie, "position": point}, Vector3.FORWARD, 509, strike)
	audio.flush_zombie_combat_cues()
	var baby_deaths: Array = audio._groups.get(&"baby_death", [])
	var adult_deaths: Array = audio._groups.get(&"death", [])
	check(reactions.all(func(voice):
		return voice.playing and (voice.stream in baby_deaths if voice.global_position == near_points[1]
			else voice.global_position in [near_points[0], near_points[2]] and voice.stream in adult_deaths)),
		"Adult and Baby Zombie deaths share the three nearest reaction voices")
	await physics_frame
	var adult := group.get_child(0) as ZOMBIE
	adult.health = 8
	group.strike_bolt({"collider": adult, "position": ear}, Vector3.FORWARD, 510, strike)
	audio.flush_zombie_combat_cues()
	check(reactions.all(func(voice): return voice.global_position in near_points),
		"An adult hurt cannot interrupt a Baby Zombie death")
	toggle.button_pressed = false
	check(reactions.all(func(voice): return not voice.playing), "Muting stops both zombie reaction banks")
	lab.free()

func check_baby_zombie_swing(bus: int, capture: AudioEffectCapture) -> void:
	var lab = preload("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	var group := lab.get_node("Zombies")
	lab.get_node("HUD/SpawnBabyZombie").pressed.emit()
	var baby := group.get_child(0) as ZOMBIE if group.get_child_count() == 1 else null
	check(baby != null and baby.is_baby, "The swing fixture loads the source Baby Zombie")
	if baby == null:
		lab.free()
		return
	lab.player.set_physics_process(false)
	baby.set_physics_process(false)
	baby.global_position = lab.player.global_position + Vector3.FORWARD * 2.5
	baby.rotation.y = 0.0
	var toggle := lab.get_node("HUD/CombatAudioToggle") as CheckButton
	toggle.button_pressed = true
	var audio := lab.get_node("CombatAudio")
	var bank: Array = audio._groups.get(&"baby_swing", [])
	check(bank.size() == 4, "All four verified Baby Zombie swing samples load")
	var baby_hits: Array = audio._groups.get(&"baby_hit", [])
	check(baby_hits.map(func(sample): return roundi(sample.get_length() * 48000.0))
		== [14961, 17640, 16112, 24000], "Baby Zombie impacts retain the original durations")
	if "--require-combat-pcm" in OS.get_cmdline_user_args():
		check(baby_hits.size() == 4 and baby_hits.all(func(take): return take is AudioStreamWAV),
			"The Lab with a listener loads verified PCM for all four Baby Zombie impacts")
	var start: int = COMBAT_AUDIO.ATTACK_POOL * COMBAT_AUDIO.VOICES_PER_POOL
	var attacks: Array[AudioStreamPlayer3D] = audio._voices.slice(start, start + COMBAT_AUDIO.VOICES_PER_POOL)
	for voice in attacks:
		voice.bus = AudioServer.get_bus_name(bus)
	audio.reset()
	await create_timer(0.08).timeout
	capture.clear_buffer()
	baby.animation.stop()
	baby.animation.play(ZOMBIE.ATTACK, 0.0)
	baby.animation.advance(0.0)
	baby.animation.seek(17.0 / 30.0, true)
	baby._advance_animation(1.0 / 60.0, Vector3.ZERO)
	audio.flush_zombie_combat_cues()
	check(not attacks.any(func(voice): return voice.playing), "No swing voice before the release pose")
	var initial_hp: int = lab.player_health
	baby._advance_animation(1.0 / 60.0, Vector3.ZERO)
	audio.flush_zombie_combat_cues()
	check(bank.size() == 4 and attacks[0].playing and attacks[0].stream == bank[0]
		and attacks[0].global_position == baby.combat_center(),
		"Crossing release plays one swing at the Baby Zombie before the damage frame")
	baby._advance_animation(0.2, Vector3.ZERO)
	audio.flush_zombie_combat_cues()
	check(lab.player_health == initial_hp and audio._next_choice.get(&"baby_swing", 0) == 1
		and audio._next_choice.get(&"zombie_hit", 0) == 0,
		"A real missed swing plays once and never starts the melee contact sample")
	await create_timer(0.22).timeout
	var peak := 0.0
	for sample in capture.get_buffer(capture.get_frames_available()):
		peak = maxf(peak, maxf(absf(sample.x), absf(sample.y)))
	check(peak > 0.001 and peak < 0.9, "The source swing reaches the silent mixer with headroom")
	print("MECHANIC_LAB_BABY_SWING peak=", peak)
	audio.reset()
	baby.global_position = lab.player.global_position + Vector3.FORWARD * 1.15
	var swing_choice: int = audio._next_choice.get(&"baby_swing", 0)
	baby.animation.seek(17.0 / 30.0, true)
	baby._advance_animation(0.15, Vector3.ZERO)
	audio.flush_zombie_combat_cues()
	check(lab.player_health == initial_hp - ZOMBIE.BABY_MELEE_DAMAGE
		and attacks.any(func(voice): return voice.playing and voice.stream in bank)
		and attacks.any(func(voice): return voice.playing and voice.stream in audio._groups.get(&"baby_hit", []))
		and audio._next_choice.get(&"baby_swing", 0) == (swing_choice + 1) % 4
		and audio._next_choice.get(&"baby_hit", 0) == 1,
		"Crossing both markers in one update retains the swing, confirmed cue, and source damage")
	audio.reset()
	var point := baby.combat_center()
	var ear: Vector3 = audio.zombie_listener.global_position
	var swing_origins := [ear + Vector3.RIGHT * 0.75, ear + Vector3.RIGHT * 2.5, ear + Vector3.RIGHT * 5.0]
	for i in COMBAT_AUDIO.VOICES_PER_POOL:
		group.zombie_swing_audio.emit(swing_origins[i])
	audio.flush_zombie_combat_cues()
	check(attacks.all(func(voice): return voice.playing and voice.stream in bank),
		"The overflow fixture fills all three attack voices with swings")
	var windup_point := ear + Vector3.FORWARD
	group.zombie_attack_audio.emit(windup_point, false)
	audio.flush_zombie_combat_cues()
	var positions := attacks.map(func(voice): return voice.global_position)
	check(positions.has(windup_point) and positions.has(swing_origins[0])
		and positions.has(swing_origins[1]) and not positions.has(swing_origins[2]),
		"A nearby windup replaces the farthest eligible swing")
	print("MECHANIC_LAB_SWING_WINDUP_PRIORITY ", JSON.stringify(positions.map(
		func(origin: Vector3): return origin.distance_to(ear))))
	var contact_point := ear + Vector3.BACK
	group.zombie_attack_audio.emit(contact_point, true)
	audio.flush_zombie_combat_cues()
	positions = attacks.map(func(voice): return voice.global_position)
	check(positions.has(contact_point) and positions.has(windup_point) and positions.has(swing_origins[0]),
		"A confirmed hit keeps the windup and the closest remaining swing")
	check(audio._play(&"baby_swing", point, -20.0) == null,
		"A swing never steals an occupied attack voice")
	var idle_voice := audio.get_node_or_null("ZombieIdle") as AudioStreamPlayer3D
	check(idle_voice != null, "The saturated swing fixture has the ambient zombie voice")
	if idle_voice != null:
		var idle_origin := ear + Vector3.RIGHT * 1.25
		audio.queue_zombie_idle(idle_origin)
		audio.flush_zombie_idle()
		var idle_stream := idle_voice.stream
		audio.baby_swing(ear + Vector3.BACK * (COMBAT_AUDIO.ZOMBIE_IDLE_DISTANCE + 0.1))
		audio.flush_zombie_combat_cues()
		check(idle_voice.playing and idle_voice.stream == idle_stream and idle_voice.global_position == idle_origin,
			"A distant overflow swing leaves the ambient zombie voice playing")
		group.zombie_swing_audio.emit(point)
		audio.flush_zombie_combat_cues()
		check(idle_voice.playing and idle_voice.stream in bank and idle_voice.global_position == point
			and is_equal_approx(idle_voice.volume_db, COMBAT_AUDIO.BABY_SWING_GAIN_DB)
			and attacks.map(func(voice): return voice.global_position) == positions,
			"A nearby overflow swing takes the ambient voice and keeps all three attack voices")
		var selected_swing := idle_voice.stream
		audio.baby_swing(point + Vector3.RIGHT)
		audio.flush_zombie_combat_cues()
		check(idle_voice.stream == selected_swing and idle_voice.global_position == point,
			"A second overflow swing cannot restart the one already playing")
		audio.reset()
		check(not idle_voice.playing, "Reset stops the overflow swing")
		audio.queue_zombie_idle(idle_origin)
		audio.flush_zombie_idle()
		check(idle_voice.playing and idle_voice.stream in audio._groups[&"zombie_idle"]
			and is_equal_approx(idle_voice.volume_db, COMBAT_AUDIO.ZOMBIE_IDLE_GAIN_DB)
			and is_equal_approx(idle_voice.max_db, COMBAT_AUDIO.ZOMBIE_IDLE_GAIN_DB),
			"The ambient voice returns to its idle gain after the swing")
	audio.reset()
	for origin: Vector3 in swing_origins:
		group.zombie_swing_audio.emit(origin)
	audio.flush_zombie_combat_cues()
	group.baby_attack_audio.emit(contact_point, true)
	audio.flush_zombie_combat_cues()
	positions = attacks.map(func(voice): return voice.global_position)
	check(positions.has(contact_point) and positions.has(swing_origins[0])
		and positions.has(swing_origins[1]) and not positions.has(swing_origins[2]),
		"A Baby Zombie hit replaces the farthest swing in a saturated pool")
	print("MECHANIC_LAB_SWING_CONTACT_PRIORITY ", JSON.stringify(positions.map(
		func(origin: Vector3): return origin.distance_to(ear))))
	audio.reset()
	var nearby: Array[Vector3] = []
	for i in COMBAT_AUDIO.VOICES_PER_POOL:
		nearby.append(ear + Vector3.RIGHT * (i + 2))
		audio.baby_swing(nearby[i])
	audio.flush_zombie_combat_cues()
	var windup_choice: int = audio._next_choice.get(&"zombie_windup", 0)
	for i in 100:
		audio.zombie_attack(ear + Vector3.FORWARD * (12.0 + i * 0.15), false)
	audio.flush_zombie_combat_cues()
	check(attacks.all(func(voice): return voice.playing and voice.stream in bank and voice.global_position in nearby)
		and audio._next_choice.get(&"zombie_windup", 0) == windup_choice,
		"A distant crowd cannot cut off nearby swing onsets or consume windup variants")
	var onset_mixed := await wait_for_zombie_onset(attacks)
	audio.zombie_attack(ear + Vector3.FORWARD * 12.0, false)
	audio.flush_zombie_combat_cues()
	check(onset_mixed and attacks.any(func(voice): return voice.playing and voice.stream in audio._groups[&"zombie_windup"]),
		"Distant windups can reuse a swing voice after the mixer plays the onset")
	toggle.button_pressed = false
	check(attacks.all(func(voice): return not voice.playing), "Muting stops Baby Zombie swings")
	lab.free()

func check_local_hurt(bus: int, capture: AudioEffectCapture) -> void:
	var lab = preload("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	var audio = lab.get_node("CombatAudio")
	var toggle := lab.get_node("HUD/CombatAudioToggle") as CheckButton
	check(not toggle.button_pressed and not audio.enabled and AudioServer.is_bus_mute(0),
		"The lab starts with the combat mix muted")
	lab.get_node("HUD/SpawnZombie").pressed.emit()
	var muted_damage := await next_zombie_hit(lab)
	check(muted_damage == 6 and audio._next_choice.get(&"player_hurt", 0) == 0
		and audio._next_choice.get(&"zombie_windup", 0) == 0 and audio._next_choice.get(&"zombie_hit", 0) == 0,
		"Zombie attacks while muted schedule no combat samples")
	toggle.button_pressed = true
	var before_windup: int = lab.player_health
	for i in 180:
		if audio._next_choice.get(&"zombie_windup", 0) == 1 or lab.player_health < before_windup:
			break
		await physics_frame
	check(audio._next_choice.get(&"zombie_windup", 0) == 1 and lab.player_health == before_windup,
		"The zombie telegraph plays before damage")
	var local_voice := audio.get_node_or_null("PlayerHurt") as AudioStreamPlayer
	check(local_voice != null and audio._groups.get(&"player_hurt", []).size() == 3,
		"Three pinned MD2 player-hurt files decode into a local stereo voice")
	if local_voice != null:
		local_voice.bus = AudioServer.get_bus_name(bus)
		capture.clear_buffer()
		var heard_damage := await next_zombie_hit(lab, capture)
		check(heard_damage == 6 and local_voice.stream in audio._groups[&"player_hurt"]
			and audio._next_choice.get(&"player_hurt", 0) == 1,
			"Confirmed zombie contact starts the player-hurt voice in the same physics tick")
		# The spatial hit queue drains in the render callback, which can
		# follow more than one physics tick at low render rates.
		await process_frame
		await process_frame
		check(audio._next_choice.get(&"zombie_hit", 0) == 1, "A confirmed strike also plays the zombie's contact cue")
		await create_timer(0.16).timeout
		var peak := 0.0
		for frame in capture.get_buffer(capture.get_frames_available()):
			peak = maxf(peak, maxf(absf(frame.x), absf(frame.y)))
		check(peak > 0.005 and peak < 0.5, "The local hurt cue reaches the mixer with headroom (peak %.4f)" % peak)
		print("MECHANIC_LAB_PLAYER_HURT_PEAK ", peak)
		for i in 180:
			if audio._next_choice.get(&"zombie_windup", 0) == 2:
				break
			await physics_frame
		var before_miss: int = lab.player_health
		lab.player.global_position += Vector3.RIGHT * 8.0
		await create_timer(0.5).timeout
		check(audio._next_choice.get(&"zombie_windup", 0) == 2
			and audio._next_choice.get(&"zombie_hit", 0) == 1 and lab.player_health == before_miss,
			"A windup plays once when the player leaves reach, without a contact cue")
		await check_local_hurt_onset(lab, audio, local_voice, capture)
		var final_hurt_choice: int = audio._next_choice[&"player_hurt"]
		lab._on_player_hit(lab.player_health)
		check(lab.player_health == 0 and audio._next_choice[&"player_hurt"] != final_hurt_choice
			and local_voice.stream == audio._groups[&"player_hurt"][final_hurt_choice],
			"The final hit submits a fresh hurt cue during the defeat transition")
		var defeat_voice := audio.get_node_or_null("PlayerDefeat") as AudioStreamPlayer
		check(defeat_voice != null and audio._groups.get(&"player_defeat", []).size() == 1,
			"The pinned MD2 defeat cue has its own local voice")
		if defeat_voice != null:
			check(defeat_voice.playing and defeat_voice.stream in audio._groups.get(&"player_defeat", []),
				"The lethal hit starts the defeat cue alongside the final hurt")
			defeat_voice.bus = AudioServer.get_bus_name(bus)
			local_voice.stop()
			await create_timer(0.08).timeout
			capture.clear_buffer()
			await create_timer(0.25).timeout
			lab._on_player_hit(6)
			await create_timer(0.12).timeout
			var defeat_peak := 0.0
			for frame in capture.get_buffer(capture.get_frames_available()):
				defeat_peak = maxf(defeat_peak, maxf(absf(frame.x), absf(frame.y)))
			check(defeat_voice.get_playback_position() > 0.30 and defeat_peak > 0.001 and defeat_peak < 0.9,
				"The defeat cue reaches the mixer without restarting (peak %.4f)" % defeat_peak)
			print("MECHANIC_LAB_PLAYER_DEFEAT_PEAK ", defeat_peak)
			lab.reset_player()
			check(not defeat_voice.playing and defeat_voice.stream == null,
				"Retry clears the previous defeat cue")
			await physics_frame
			lab._on_player_hit(lab.player_health)
			check(defeat_voice.playing, "A new defeat plays its cue after retry")
		toggle.button_pressed = false
		if defeat_voice != null:
			check(not defeat_voice.playing and defeat_voice.stream == null,
				"Muting clears the active defeat cue")
		check(not local_voice.playing and local_voice.stream == null and AudioServer.is_bus_mute(0),
			"Turning audio off stops a live player-hurt cue and restores mute")
		await create_timer(0.1).timeout
	lab.free()

func check_local_hurt_onset(lab, audio, voice: AudioStreamPlayer, capture: AudioEffectCapture) -> void:
	await physics_frame
	capture.clear_buffer()
	lab._on_player_hit(6)
	var frame := Engine.get_physics_frames()
	var stream := voice.stream
	var choice: int = audio._next_choice[&"player_hurt"]
	var health: int = lab.player_health
	await physics_frame
	var onset := voice.get_playback_position()
	lab._on_player_hit(5)
	var held: bool = voice.stream == stream and audio._next_choice[&"player_hurt"] == choice
	check(Engine.get_physics_frames() > frame and held and lab.player_health == health - 5,
		"A hit on the next physics tick preserves the local hurt cue and still applies damage")
	# Dummy can wait almost 93 ms between batches at 44.1 kHz.
	await create_timer(0.24).timeout
	var peak := 0.0
	for sample in capture.get_buffer(capture.get_frames_available()):
		peak = maxf(peak, maxf(absf(sample.x), absf(sample.y)))
	check(peak > 0.005 and peak < 0.5, "The protected local hurt reaches the mixer with headroom")
	for i in 24:
		if not voice.playing or voice.get_playback_position() >= 0.05:
			break
		await process_frame
	var ready_position := voice.get_playback_position()
	lab._on_player_hit(6)
	check(voice.stream == audio._groups[&"player_hurt"][choice] and audio._next_choice[&"player_hurt"] != choice,
		"A later hit can play a fresh local hurt cue")
	print("MECHANIC_LAB_PLAYER_HURT_ONSET seconds=", onset, " held=", held, " peak=", peak,
		" next_seconds=", ready_position)
	# Reproduce the inactive playback state after the mixer consumes a short clip in one batch.
	voice.stop()
	choice = audio._next_choice[&"player_hurt"]
	health = lab.player_health
	await physics_frame
	lab._on_player_hit(5)
	check(not voice.playing and audio._next_choice[&"player_hurt"] == choice and lab.player_health == health - 5,
		"A hit inside the local hurt window stays quiet even when the voice has stopped")
	for i in ceili(COMBAT_AUDIO.PLAYER_HURT_ONSET_SECONDS * Engine.physics_ticks_per_second):
		await physics_frame

func check_zombie_steps(bus: int, capture: AudioEffectCapture) -> void:
	var lab = preload("res://scenes/dev/MechanicLab.tscn").instantiate()
	# Observe the inactive step channel through the full tumble and settling interval.
	lab.get_node("Zombies").corpse_lifetime = ZOMBIE.CORPSE_LIFETIME
	root.add_child(lab)
	current_scene = lab
	var group := lab.get_node("Zombies")
	group.set_actions_stuff_animation(false) # The phase assertions below measure MD2's three original walk clips.
	var audio = lab.get_node("CombatAudio")
	var toggle := lab.get_node("HUD/CombatAudioToggle") as CheckButton
	toggle.button_pressed = true
	var step_samples: Array = audio._groups.get(&"zombie_step", [])
	check(step_samples.size() == 5, "Five pinned MD2 zombie step samples decode")
	if step_samples.size() != 5:
		lab.free()
		return
	var voices: Array = audio._voices.slice(3 * COMBAT_AUDIO.VOICES_PER_POOL, 4 * COMBAT_AUDIO.VOICES_PER_POOL)
	for voice in voices:
		voice.bus = AudioServer.get_bus_name(bus)
	var button := lab.get_node("HUD/SpawnZombie") as Button
	button.pressed.emit()
	var zombie := group.get_child(0) as ZOMBIE
	zombie.global_position = Vector3(0.0, 0.02, 9.0)
	var contacts: Array[Dictionary] = []
	var record_contact := func(point: Vector3):
		contacts.append({"point": point, "phase": zombie.animation.current_animation_position})
	zombie.step_audio.connect(record_contact)
	capture.clear_buffer()
	for i in 180:
		await physics_frame
		if contacts.size() >= 2:
			break
	var phases := contacts.map(func(event): return event.phase)
	check(phases.size() == 2 and absf(phases[0] - 0.427282) < 0.018
		and absf(phases[1] - 1.281282) < 0.018,
		"The real chasing zombie steps on its two source walk contacts")
	await process_frame
	await process_frame
	check(audio._next_choice.get(&"zombie_step", 0) == 2 and voices.any(func(voice):
		return voice.stream in step_samples and absf(voice.global_position.y) < 0.01),
		"Both steps use the grounded grass contact for playback")
	var peak := 0.0
	for frame in capture.get_buffer(capture.get_frames_available()):
		peak = maxf(peak, maxf(absf(frame.x), absf(frame.y)))
	check(peak > 0.001 and peak < 0.35, "The step pool produces spatial PCM with headroom")
	var before_death: int = contacts.size()
	zombie.take_hit(100, Vector3.FORWARD)
	for i in 100:
		await physics_frame
	check(contacts.size() == before_death, "Airborne and settled corpses post no walking sounds")
	zombie.free()
	for clip_index in range(1, ZOMBIE.WALK_CLIPS.size()):
		button.pressed.emit()
		zombie = group.get_child(group.get_child_count() - 1) as ZOMBIE
		zombie.global_position = Vector3(0.0, 0.02, 10.0)
		var variant_phases: Array[float] = []
		var sample := func(_point: Vector3): variant_phases.append(zombie.animation.current_animation_position)
		zombie.step_audio.connect(sample)
		for i in 240:
			await physics_frame
			if variant_phases.size() == 3:
				break
		check(zombie._walk_clip == ZOMBIE.WALK_CLIPS[clip_index] and variant_phases.size() == 3
			and absf(variant_phases[0] - 0.427282) < 0.018
			and absf(variant_phases[1] - 1.281282) < 0.018
			and absf(variant_phases[2] - 0.427282) < 0.018,
			"The zombie walk variant keeps both contacts and repeats correctly across the loop")
		zombie.free()
	audio.reset()
	var before_overflow: int = audio._next_choice.get(&"zombie_step", 0)
	var near: Vector3 = lab.player.global_position + Vector3.FORWARD * 2.0
	lab._on_zombie_step(near + Vector3.FORWARD * 30.0)
	lab._on_zombie_step(near + Vector3.UP * 2.0)
	check(audio._next_choice.get(&"zombie_step", 0) == before_overflow,
		"Distant and unsupported contacts produce no cue")
	for i in 100:
		lab._on_zombie_step(near)
	await process_frame
	await process_frame
	check(voices.size() == 3 and voices.all(func(voice): return voice.playing)
		and audio._next_choice.get(&"zombie_step", 0) == (before_overflow + 3) % step_samples.size(),
		"A 100-step burst uses only three voices without restarting them")
	group.zombie_attack_audio.emit(near, false)
	await process_frame
	await process_frame
	check(audio._next_choice.get(&"zombie_windup", 0) == 1, "Step overflow leaves a telegraph voice available")
	toggle.button_pressed = false
	check(voices.all(func(voice): return not voice.playing and voice.stream == null),
		"Muting the lab stops all step voices")
	lab._on_zombie_step(near)
	check(audio._next_choice.get(&"zombie_step", -1) == (before_overflow + 3) % step_samples.size(),
		"A muted foot contact starts no sample")
	toggle.button_pressed = true
	audio.reset()
	var origin: Vector3 = lab.player.global_position
	var selected_distances: Array[float] = [2.0, 4.0, 6.0]
	for distance: float in [10.0, 8.0, 6.0, 4.0, 2.0]:
		lab._on_zombie_step(origin + Vector3.FORWARD * distance)
	# A closer contact on another collider must not crowd out grass steps.
	lab._on_zombie_step(origin + Vector3.UP * 2.0)
	await process_frame
	await process_frame
	var played_distances: Array[float] = []
	for voice in voices:
		if voice.stream in step_samples:
			played_distances.append(absf(voice.global_position.z - origin.z))
	played_distances.sort()
	check(played_distances == selected_distances,
		"Same-tick step overflow selects the nearest supported contacts")
	audio.reset()
	# Hold the normal render flush while several physics ticks post contacts.
	lab.set_process(false)
	var queued_at := Engine.get_physics_frames()
	var catchup_choice: int = audio._next_choice.get(&"zombie_step", 0)
	for distances in [[9.0, 10.0, 11.0], [5.0, 6.0, 7.0], [1.0, 2.0, 3.0]]:
		for distance: float in distances:
			lab._on_zombie_step(origin + Vector3.FORWARD * distance)
		await physics_frame
	check(Engine.get_physics_frames() > queued_at and not voices.any(func(voice): return voice.playing)
		and audio._next_choice.get(&"zombie_step", 0) == catchup_choice,
		"Catch-up steps wait for the render flush before choosing streams")
	capture.clear_buffer()
	audio.flush_zombie_steps()
	lab.set_process(true)
	played_distances.clear()
	for voice in voices:
		if voice.playing and voice.stream in step_samples:
			played_distances.append(absf(voice.global_position.z - origin.z))
	played_distances.sort()
	check(played_distances == [1.0, 2.0, 3.0]
		and audio._next_choice.get(&"zombie_step", 0) == (catchup_choice + 3) % step_samples.size(),
		"A slow render frame plays the nearest grounded steps across its physics ticks")
	await create_timer(0.12).timeout
	var catchup_peak := 0.0
	for sample in capture.get_buffer(capture.get_frames_available()):
		catchup_peak = maxf(catchup_peak, maxf(absf(sample.x), absf(sample.y)))
	check(catchup_peak > 0.001 and catchup_peak < 0.35, "The selected catch-up steps reach the silent mixer")
	print("MECHANIC_LAB_STEP_CATCHUP distances=", played_distances, " peak=", catchup_peak)
	await check_zombie_foley_while_moving(lab, audio, group, voices)
	audio.reset()
	var before_reset: int = audio._next_choice.get(&"zombie_step", 0)
	lab._on_zombie_step(near)
	lab.reset_player()
	await process_frame
	await process_frame
	check(audio._next_choice.get(&"zombie_step", 0) == before_reset,
		"Retry discards a step awaiting playback")
	lab._on_zombie_step(near)
	toggle.button_pressed = false
	await process_frame
	await process_frame
	check(audio._next_choice.get(&"zombie_step", 0) == before_reset,
		"Muting discards a step awaiting playback")
	await create_timer(0.1).timeout
	# Keep contacts posted before a floor change, then resolve them together
	# with a later contact on the raised stone fixture.
	toggle.button_pressed = true
	audio.reset()
	lab.set_process(false)
	await physics_frame
	check(lab._select_arena_layout(3), "The zombie surface test has a stone platform")
	lab._select_floor_surface(1)
	await physics_frame
	var dirt_point := Vector3(1.0, 0.0, 0.0)
	var grass_point := Vector3(-1.0, 0.0, 0.0)
	var stone_point := Vector3(-1.8, 1.0, -3.0)
	lab._on_zombie_step(dirt_point)
	lab._select_floor_surface(0)
	lab._on_zombie_step(grass_point)
	lab._on_zombie_step(stone_point)
	var dirt_samples: Array = lab._movement_audio.groups.get("dirt", []).map(func(row): return row.stream)
	var stone_samples: Array = lab._movement_audio.groups.get("stone", []).map(func(row): return row.stream)
	audio.flush_zombie_steps()
	for entry in [[dirt_point, dirt_samples, "dirt"], [grass_point, step_samples, "grass"],
			[stone_point, stone_samples, "stone"]]:
		var matched := voices.any(func(voice):
			return voice.playing and voice.global_position.is_equal_approx(entry[0]) and voice.stream in entry[1])
		check(matched, "The mixed zombie step batch uses its original %s support and sample" % entry[2])
	check(audio._voices.size() == 4 * COMBAT_AUDIO.VOICES_PER_POOL, "Surface steps share the existing zombie voice budget")
	print("MECHANIC_LAB_ZOMBIE_STEP_AUDIO phases=", phases, " peak=", peak)
	lab.free()

func check_zombie_attack_overflow(bus: int, capture: AudioEffectCapture) -> void:
	var lab = preload("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	var audio := lab.get_node("CombatAudio") as COMBAT_AUDIO
	var group := lab.get_node("Zombies")
	var toggle := lab.get_node("HUD/CombatAudioToggle") as CheckButton
	toggle.button_pressed = true
	var voices := audio._voices.slice(2 * COMBAT_AUDIO.VOICES_PER_POOL, 3 * COMBAT_AUDIO.VOICES_PER_POOL)
	for voice in voices:
		voice.bus = AudioServer.get_bus_name(bus)
	await create_timer(0.12).timeout
	var points: Array[Vector3] = []
	for i in 100:
		var point: Vector3 = lab.player.global_position + Vector3(2.0, 1.0, (100 - i) * 0.04)
		points.append(point)
		group.zombie_attack_audio.emit(point, false)
	await process_frame
	await process_frame
	var nearest_points := points.slice(-3)
	check(audio._next_choice.get(&"zombie_windup", 0) == 3
		and voices.all(func(voice): return voice.global_position in nearest_points),
		"A same-tick attack burst plays the three nearest telegraphs")
	check(voices.all(func(voice):
		var cents := 1200.0 * log(voice.pitch_scale) / log(2.0)
		return cents >= -200.01 and cents <= 300.01 and not is_zero_approx(cents)),
		"Adult windups use the pitch range inferred from the cooked event")
	# Let the real-time mixer start the telegraphs before the contact burst.
	await create_timer(0.10).timeout
	capture.clear_buffer()
	for point in points:
		group.zombie_attack_audio.emit(point, true)
	await process_frame
	await process_frame
	var hit_voices := voices.filter(func(voice): return voice.stream in audio._groups[&"zombie_hit"])
	check(audio._next_choice.get(&"zombie_hit", 0) == 3 and hit_voices.size() == voices.size()
		and hit_voices.all(func(voice): return voice.global_position in nearest_points),
		"Confirmed contacts replace windups with the three nearest contact cues")
	check(audio._groups.get(&"zombie_hit") == audio._groups.get(&"baby_swing")
		and hit_voices.all(func(voice): return is_equal_approx(voice.pitch_scale, 1.0)),
		"Confirmed contacts share the neutral-pitch waveforms used by swings")
	var hit_streams := voices.map(func(voice): return voice.stream)
	for point in points:
		group.zombie_attack_audio.emit(point, false)
	await process_frame
	await process_frame
	check(audio._next_choice.get(&"zombie_windup", 0) == 3
		and hit_streams == voices.map(func(voice): return voice.stream),
		"Overflow windups cannot cut off confirmed contact cues")
	var initial_hp: int = lab.player_health
	for i in 4:
		group.player_hit.emit(ZOMBIE.MELEE_DAMAGE)
	check(lab.player_health == initial_hp - 24 and audio._next_choice.get(&"player_hurt", 0) == 1,
		"Same-tick damage is applied fully while the local hurt cue starts once")
	var local_voice := audio.get_node("PlayerHurt") as AudioStreamPlayer
	var onset_seconds := COMBAT_AUDIO.PLAYER_HURT_ONSET_SECONDS
	var next_hurt_frame := Engine.get_physics_frames() + ceili(onset_seconds * Engine.physics_ticks_per_second)
	for i in 24:
		await physics_frame
		if (Engine.get_physics_frames() >= next_hurt_frame
				and (not local_voice.playing or local_voice.get_playback_position() >= onset_seconds)):
			break
	group.player_hit.emit(ZOMBIE.MELEE_DAMAGE)
	check(lab.player_health == initial_hp - 30 and audio._next_choice.get(&"player_hurt", 0) == 2,
		"A later hit starts a new local hurt cue after the onset window")
	await create_timer(0.30).timeout
	var peak := 0.0
	for frame in capture.get_buffer(capture.get_frames_available()):
		peak = maxf(peak, maxf(absf(frame.x), absf(frame.y)))
	check(peak > 0.005 and peak < 0.9, "The contact pool produces PCM with headroom")
	await check_zombie_attack_onsets(audio, group, voices)
	await check_zombie_tail_priority(audio)
	await check_zombie_cue_catchup(lab, audio, group)
	audio.reset()
	var windup_choice: int = audio._next_choice.get(&"zombie_windup", 0)
	group.zombie_attack_audio.emit(lab.player.global_position + Vector3.RIGHT * 40.0, false)
	await process_frame
	await process_frame
	check(audio._next_choice.get(&"zombie_windup", 0) == windup_choice
		and voices.all(func(voice): return voice.stream == null),
		"An out-of-range telegraph does not reserve a voice or advance the sample")
	group.zombie_attack_audio.emit(points[-1], false)
	audio.reset()
	await process_frame
	await process_frame
	check(voices.all(func(voice): return voice.stream == null), "Reset clears queued zombie attacks")
	group.zombie_attack_audio.emit(points[-1], true)
	toggle.button_pressed = false
	await create_timer(0.08).timeout
	check(voices.all(func(voice): return voice.stream == null),
		"Muting clears queued contact cues")
	print("MECHANIC_LAB_ZOMBIE_ATTACK_OVERFLOW peak=", peak)
	lab.free()

func check_zombie_foley_while_moving(lab: Node, audio: COMBAT_AUDIO, group: Node, voices: Array) -> void:
	var player := lab.player as CharacterBody3D
	var original := player.global_position
	var ear_offset := audio.zombie_listener.global_position - original
	var idle := audio._zombie_idle_voice
	var emit := func(offset: Vector3):
		var point := original + offset
		lab._on_zombie_step(point)
		group.zombie_idle_audio.emit(point + ear_offset)

	lab.set_process(false)
	audio.reset()
	for i in 96:
		emit.call(Vector3.FORWARD * (8.0 + i * 0.02))
	for x in [-1.0, -1.1, -1.2, 1.25]:
		emit.call(Vector3.RIGHT * x)
	# The nearest sole is airborne. It never takes a grounded step voice.
	lab._on_zombie_step(original + Vector3.UP * 2.0)
	await physics_frame
	player.global_position = original + Vector3.RIGHT * 0.35
	audio.flush_zombie_steps()
	audio.flush_zombie_idle()
	check(voices.all(func(voice): return voice.playing)
		and is_equal_approx(voices[0].global_position.x - original.x, 1.25)
		and is_equal_approx(voices[1].global_position.x - original.x, -1.0)
		and is_equal_approx(voices[2].global_position.x - original.x, -1.1),
		"Moving toward a grounded step promotes it into the three closest voices")
	check(idle.playing and is_equal_approx(idle.global_position.x - original.x, 1.25),
		"Moving toward an idle zombie gives it the single vocalization voice")

	audio.reset()
	player.global_position = original
	var enters := COMBAT_AUDIO.ZOMBIE_STEP_DISTANCE + 0.08
	emit.call(Vector3.RIGHT * enters)
	emit.call(Vector3.LEFT * (COMBAT_AUDIO.ZOMBIE_STEP_DISTANCE - 0.10))
	player.global_position = original + Vector3.RIGHT * 0.35
	audio.flush_zombie_steps()
	audio.flush_zombie_idle()
	check(voices[0].playing and is_equal_approx(voices[0].global_position.x - original.x, enters)
		and not voices[1].playing and not voices[2].playing,
		"Step hearing range reflects the new listener position")
	check(idle.playing and is_equal_approx(idle.global_position.x - original.x, enters),
		"Idle hearing range reflects the new listener position")
	audio.reset()
	player.global_position = original
	lab.set_process(true)

func check_zombie_cue_catchup(lab: Node, audio: COMBAT_AUDIO, group: Node) -> void:
	var ear := audio.zombie_listener.global_position
	var near := [ear + Vector3.RIGHT, ear + Vector3.RIGHT * 2.0, ear + Vector3.RIGHT * 3.0]
	var far := [ear + Vector3.LEFT * 10.0, ear + Vector3.LEFT * 11.0, ear + Vector3.LEFT * 12.0]
	var attacks := audio._voices.slice(COMBAT_AUDIO.ATTACK_POOL * COMBAT_AUDIO.VOICES_PER_POOL,
		(COMBAT_AUDIO.ATTACK_POOL + 1) * COMBAT_AUDIO.VOICES_PER_POOL)
	var reactions := audio._voices.slice(COMBAT_AUDIO.REACTION_POOL * COMBAT_AUDIO.VOICES_PER_POOL,
		(COMBAT_AUDIO.REACTION_POOL + 1) * COMBAT_AUDIO.VOICES_PER_POOL)
	var emit_cues := func(points: Array, confirmed: bool):
		for point: Vector3 in points:
			group.zombie_attack_audio.emit(point, confirmed)
			audio.contact(point, 1, confirmed, "NativeBowAction")

	# Hold the normal render flush while the events cross physics ticks.
	lab.set_process(false)
	for confirmed in [false, true]:
		audio.reset()
		var attack := &"zombie_hit" if confirmed else &"zombie_windup"
		var reaction := &"death" if confirmed else &"hurt"
		var attack_before: int = audio._next_choice.get(attack, 0)
		var reaction_before: int = audio._next_choice.get(reaction, 0)
		emit_cues.call(far, confirmed)
		await physics_frame
		emit_cues.call(near, confirmed)
		check((attacks + reactions).all(func(voice): return voice.stream == null)
			and audio._next_choice.get(attack, 0) == attack_before
			and audio._next_choice.get(reaction, 0) == reaction_before,
			"Older physics ticks reserve no attack or reaction voice before the render flush")
		audio.flush_zombie_combat_cues()
		check(audio._next_choice.get(attack, 0) == (attack_before + 3) % audio._groups[attack].size()
			and attacks.all(func(voice): return voice.global_position in near and voice.stream in audio._groups[attack]),
			"The render flush selects the three nearest %s cues across ticks" % attack)
		check(audio._next_choice.get(reaction, 0) == (reaction_before + 3) % audio._groups[reaction].size()
			and reactions.all(func(voice): return voice.global_position in near and voice.stream in audio._groups[reaction]),
			"The render flush selects the three nearest %s cues across ticks" % reaction)

	audio.reset()
	var windups_before: int = audio._next_choice.get(&"zombie_windup", 0)
	var hurts_before: int = audio._next_choice.get(&"hurt", 0)
	emit_cues.call(near, false)
	await physics_frame
	emit_cues.call(far, true)
	audio.flush_zombie_combat_cues()
	check(audio._next_choice.get(&"zombie_windup", 0) == windups_before
		and attacks.all(func(voice): return voice.stream in audio._groups[&"zombie_hit"]),
		"Confirmed contacts win over queued telegraphs across ticks without starting the telegraphs")
	check(audio._next_choice.get(&"hurt", 0) == hurts_before
		and reactions.all(func(voice): return voice.stream in audio._groups[&"death"]),
		"Lethal reactions win over queued hurt cues across ticks without starting them")

	audio.reset()
	var listener := audio.zombie_listener
	var listener_position := listener.position
	var right_contact := ear + Vector3.RIGHT * 1.25
	var left_contact := ear + Vector3.LEFT
	var next_left_contact := ear + Vector3.LEFT * 1.1
	for i in 96:
		emit_cues.call([ear + Vector3.BACK * (10.0 + i * 0.1)], true)
	emit_cues.call([left_contact, next_left_contact, ear + Vector3.LEFT * 1.2, right_contact], true)
	await physics_frame
	listener.global_position = ear + Vector3.RIGHT * 0.35
	emit_cues.call([far[0]], true)
	audio.flush_zombie_combat_cues()
	var closest_at_flush := [right_contact, left_contact, next_left_contact]
	check(attacks.map(func(voice): return voice.global_position) == closest_at_flush,
		"A moving listener plays the three closest attack cues in playback order")
	check(reactions.map(func(voice): return voice.global_position) == closest_at_flush,
		"A moving listener plays the three closest reactions from a burst of 100 hits")

	audio.reset()
	listener.global_position = ear
	var entering := ear + Vector3.RIGHT * (COMBAT_AUDIO.SPATIAL_VOICE_DISTANCE + 0.10)
	var leaving := ear + Vector3.LEFT * (COMBAT_AUDIO.SPATIAL_VOICE_DISTANCE - 0.10)
	emit_cues.call([entering, leaving], true)
	listener.global_position = ear + Vector3.RIGHT * 0.35
	audio.flush_zombie_combat_cues()
	check(attacks[0].stream != null and attacks[0].global_position == entering and attacks[1].stream == null
		and reactions[0].stream != null and reactions[0].global_position == entering and reactions[1].stream == null,
		"Combat cues enter or leave hearing range at the listener's playback position")
	listener.position = listener_position

	audio.reset()
	emit_cues.call(near, false)
	audio.flush_zombie_combat_cues()
	hurts_before = audio._next_choice.get(&"hurt", 0)
	var future := Engine.get_physics_frames() + ceili(0.1 * Engine.physics_ticks_per_second)
	check(audio._play(&"hurt", far[0], COMBAT_AUDIO.HURT_GAIN_DB, future) == null
		and reactions.all(func(voice): return voice.global_position in near)
		and audio._next_choice.get(&"hurt", 0) == hurts_before,
		"A distant hurt cue cannot replace a nearby onset the mixer has not played yet")
	var close_reaction: AudioStream = reactions[0].stream
	var close_telegraph: AudioStream = attacks[0].stream
	var priority_point := ear + Vector3.LEFT * 1.25
	emit_cues.call([priority_point], true)
	audio.flush_zombie_combat_cues()
	check(reactions[0].stream == close_reaction and reactions[0].global_position == near[0]
		and reactions[2].stream in audio._groups[&"death"] and reactions[2].global_position == priority_point,
		"A lethal reaction reclaims the farthest hurt voice and preserves the nearest onset")
	check(attacks[0].stream == close_telegraph and attacks[0].global_position == near[0]
		and attacks[2].stream in audio._groups[&"zombie_hit"] and attacks[2].global_position == priority_point,
		"A confirmed attack reclaims the farthest telegraph and preserves the nearest onset")
	print("MECHANIC_LAB_ZOMBIE_CUE_CATCHUP attacks=", attacks.size(), " reactions=", reactions.size())
	audio.reset()
	lab.set_process(true)

func check_zombie_attack_onsets(audio: COMBAT_AUDIO, group: Node,
		voices: Array[AudioStreamPlayer3D]) -> void:
	var ear := audio.zombie_listener.global_position
	var near := [ear + Vector3.RIGHT, ear + Vector3.RIGHT * 2.0, ear + Vector3.RIGHT * 3.0]
	var closest := ear + Vector3.RIGHT * 0.5
	var far := ear + Vector3.RIGHT * 10.0
	var catch_up_ticks := ceili(0.10 * Engine.physics_ticks_per_second)
	for confirmed in [false, true]:
		audio.reset()
		var cue := &"zombie_hit" if confirmed else &"zombie_windup"
		var gain := COMBAT_AUDIO.ZOMBIE_HIT_GAIN_DB if confirmed else COMBAT_AUDIO.ZOMBIE_WINDUP_GAIN_DB
		for point: Vector3 in near:
			group.zombie_attack_audio.emit(point, confirmed)
		audio.flush_zombie_combat_cues()
		var choice: int = audio._next_choice.get(cue, 0)

		# Schedule several physics ticks before yielding to the mixer.
		var future := Engine.get_physics_frames() + catch_up_ticks
		check(audio._play(cue, far, gain, future) == null
			and audio._next_choice.get(cue, 0) == choice,
			"A fresh %s onset survives simulation catch-up" % cue)
		await physics_frame
		for i in 100:
			group.zombie_attack_audio.emit(far + Vector3.BACK * i * 0.12, confirmed)
		audio.flush_zombie_combat_cues()
		check(voices.all(func(voice): return voice.global_position in near)
			and audio._next_choice.get(cue, 0) == choice,
			"Nearby %s onsets survive a distant burst on the next tick" % cue)

		var closer := audio._play(cue, closest, gain)
		var positions := voices.map(func(voice): return voice.global_position)
		check(closer != null and positions.has(closest) and positions.has(near[0]) and positions.has(near[1]),
			"A closer %s replaces the farthest protected voice" % cue)
		var onset_mixed := await wait_for_zombie_onset(voices)
		check(onset_mixed and audio._play(cue, far, gain, future + catch_up_ticks) != null,
			"Later %s cues can use voices once the onset has mixed" % cue)

func check_zombie_tail_priority(audio: COMBAT_AUDIO) -> void:
	var ear := audio.zombie_listener.global_position
	var near := ear + Vector3.RIGHT * 0.75
	var middle := ear + Vector3.RIGHT * 2.50
	var far := ear + Vector3.RIGHT * 5.00
	var incoming := ear + Vector3.BACK * 1.50
	var cases := {
		&"zombie_hit": COMBAT_AUDIO.ATTACK_POOL,
		&"death": COMBAT_AUDIO.REACTION_POOL,
	}
	for cue: StringName in cases:
		audio.reset()
		var first: int = cases[cue] * COMBAT_AUDIO.VOICES_PER_POOL
		var pool := audio._voices.slice(first, first + COMBAT_AUDIO.VOICES_PER_POOL)
		for point: Vector3 in [near, middle, far]:
			audio._play(cue, point, -14.0)
		var deadline := Time.get_ticks_msec() + 500
		var tails_ready := false
		while Time.get_ticks_msec() < deadline:
			tails_ready = pool.all(func(voice: AudioStreamPlayer3D):
				return voice.playing and voice.get_playback_position() / voice.pitch_scale >= COMBAT_AUDIO.ZOMBIE_ONSET_SECONDS)
			if tails_ready:
				break
			await process_frame
		check(tails_ready, "All three %s voices reach their tails before replacement" % cue)
		var replacement := audio._play(cue, incoming, -14.0)
		check(replacement == pool[2] and pool[0].global_position == near and pool[1].global_position == middle,
			"A new %s uses the farthest eligible tail and keeps the nearby voices" % cue)
	audio.reset()

func wait_for_zombie_onset(voices: Array[AudioStreamPlayer3D]) -> bool:
	var deadline := Time.get_ticks_msec() + 500
	# The mixer and physics tick may clear their onset guards on different frames.
	var guard_ticks := ceili(COMBAT_AUDIO.ZOMBIE_ONSET_SECONDS * Engine.physics_ticks_per_second)
	var earliest_tick := Engine.get_physics_frames() + guard_ticks + 1
	while Time.get_ticks_msec() < deadline:
		if Engine.get_physics_frames() >= earliest_tick:
			for voice in voices:
				if not voice.playing or voice.get_playback_position() / voice.pitch_scale >= COMBAT_AUDIO.ZOMBIE_ONSET_SECONDS:
					return true
		await process_frame
	return false

func check_melee_tool_variants(audio: Node3D, bus: int, capture: AudioEffectCapture) -> void:
	audio.set_enabled(true, Vector3.FORWARD * 2.0)
	var voice: AudioStreamPlayer3D = audio._voices[0]
	var previous_bus := voice.bus
	voice.bus = AudioServer.get_bus_name(bus)
	var counts := {
		&"cleaver": [3, 3, 2, 0, 2, 0],
		&"gauntlet": [4, 3, 3, 3, 3, 3],
		&"pickaxe": [3, 3, 3, 3, 3, 3],
		&"shovel": [1, 3, 3, 1, 1, 3],
		&"axe": [1, 1, 1, 3, 3, 0],
	}
	for tool: StringName in counts:
		audio.reset()
		audio.prepare_melee_tool(audio._research_root(), tool)
		for frame in 70:
			if audio._weapon_sample_jobs.is_empty():
				break
			audio.prepare_queued_samples()
			await process_frame
		for slot in counts[tool].size():
			var group := StringName("tool_%s_%d" % [tool, slot])
			check(audio._groups.get(group, []).size() == counts[tool][slot],
				"%s keeps all verified variants in its source audio family" % group)
		var middle := StringName("tool_%s_1" % tool)
		var variants: Array = audio._groups.get(middle, [])
		if variants.size() < 2:
			continue
		var selected: Array[AudioStream] = []
		for i in variants.size():
			audio.reset()
			audio.tool_swung(tool, Vector3.FORWARD * 2.0, 1, false)
			selected.append(audio._voices[0].stream)
		check(selected == variants, "%s rotates through its grounded swing variants" % tool)
		audio.reset()
		await create_timer(0.06).timeout
		capture.clear_buffer()
		audio.tool_swung(tool, Vector3.FORWARD * 2.0, 1, false)
		await create_timer(0.25).timeout
		var peak := 0.0
		for frame in capture.get_buffer(capture.get_frames_available()):
			peak = maxf(peak, maxf(absf(frame.x), absf(frame.y)))
		check(audio._voices[0].stream == variants[0] and peak > 0.001 and peak < 0.9,
			"%s wraps to the first variant and produces PCM without clipping" % tool)
		print("MELEE_TOOL_AUDIO ", tool, " variants=", variants.size(), " peak=", peak)
	audio.reset()
	voice.bus = previous_bus

func check_zombie_idle_audio(bus: int, capture: AudioEffectCapture) -> void:
	var lab = preload("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	var toggle := lab.get_node("HUD/CombatAudioToggle") as CheckButton
	toggle.button_pressed = true
	var audio = lab.get_node("CombatAudio")
	var idle := audio.get_node_or_null("ZombieIdle") as AudioStreamPlayer3D
	var samples: Array = audio._groups.get(&"zombie_idle", [])
	check(idle != null and samples.size() == 3, "The Lab decodes three corroborated zombie idle samples")
	if idle == null or samples.size() != 3:
		lab.free()
		return
	var group := lab.get_node("Zombies")
	lab.get_node("HUD/SpawnZombie").pressed.emit()
	var zombie := group.get_child(0) as ZOMBIE
	zombie.set_physics_process(false)
	zombie.global_position = lab.player.global_position + Vector3.FORWARD * 3.0
	var idle_events: Array[float] = []
	var idle_point: Array[Vector3] = []
	zombie.connect(&"idle_audio", func(point: Vector3):
		# Simulation emits before presentation advances the visible pose.
		idle_events.append(zombie._idle_audio_phase)
		idle_point.append(point))
	var early_events := 0
	for i in 64:
		zombie.animation.play(ZOMBIE.WALK_CLIPS[0], 0.0)
		zombie._advance_animation(0.0, Vector3.ZERO)
		zombie.animation.play(ZOMBIE.IDLE, 0.0)
		var count := idle_events.size()
		zombie._advance_animation(0.05, Vector3.ZERO)
		early_events += idle_events.size() - count
		zombie._advance_animation(0.02, Vector3.ZERO)
		check(absf(zombie.animation.current_animation_position - 0.07) < 0.0001,
			"Visible idle pose reaches the cue step")
	check(early_events == 0 and idle_events.size() in range(18, 47)
		and idle_events.all(func(t): return absf(t - 0.07) < 0.0001),
		"Idle vocalization rolls its chance only on the authored 0.0669 second contact")
	var idle_index := zombie._idle_audio_index
	var idle_length := zombie.animation.get_animation(ZOMBIE.IDLE).length
	zombie._advance_animation(idle_length - 0.10, Vector3.ZERO)
	zombie._advance_animation(0.10, Vector3.ZERO)
	check(zombie._idle_audio_index == idle_index + 1, "Loop wrap rechecks the authored idle cue once")
	var cue_count := idle_events.size()
	zombie.animation.play(ZOMBIE.WALK_CLIPS[0], 0.0)
	zombie.animation.seek(0.0, true)
	zombie._advance_animation(0.10, Vector3.ZERO)
	check(idle_events.size() == cue_count, "Walking does not post the idle vocalization")
	idle.bus = AudioServer.get_bus_name(bus)
	capture.clear_buffer()
	audio.flush_zombie_idle()
	check(idle.playing and idle.stream in samples and not idle_point.is_empty()
		and idle.global_position == idle_point[0] and idle.pitch_scale >= pow(2.0, -200.0 / 1200.0) - 0.0001
		and idle.pitch_scale <= pow(2.0, 300.0 / 1200.0) + 0.0001,
		"The nearest idle cue posts a source-family sample inside the inferred pitch envelope")
	await create_timer(0.32).timeout
	var peak := 0.0
	for frame in capture.get_buffer(capture.get_frames_available()):
		peak = maxf(peak, maxf(absf(frame.x), absf(frame.y)))
	check(peak > 0.001 and peak < 0.35, "The idle voice reaches the silent mixer with headroom")
	audio.reset()
	var listener: Vector3 = audio.zombie_listener.global_position
	var before: int = audio._next_choice.get(&"zombie_idle", 0)
	audio.queue_zombie_idle(listener + Vector3.FORWARD * (COMBAT_AUDIO.ZOMBIE_IDLE_DISTANCE + 1.0))
	audio.flush_zombie_idle()
	check(not idle.playing and audio._next_choice.get(&"zombie_idle", 0) == before,
		"An idle zombie outside the hearing range uses no voice")
	for i in range(100, 0, -1):
		audio.queue_zombie_idle(listener + Vector3.FORWARD * i * 0.25)
	audio.flush_zombie_idle()
	var closest := listener + Vector3.FORWARD * 0.25
	check(idle.global_position == closest and idle.playing
		and audio._next_choice.get(&"zombie_idle", 0) == (before + 1) % samples.size(),
		"A hundred idle notifies share a single voice and the nearest one wins")
	var idle_stream := idle.stream
	audio.queue_zombie_idle(closest)
	audio.zombie_attack(closest, false)
	audio.flush_zombie_combat_cues()
	audio.flush_zombie_idle()
	check(idle.playing and idle.stream == idle_stream and audio._next_choice.get(&"zombie_windup", 0) == 1,
		"Idle overflow leaves the attack pool available and the idle voice playing")
	audio.reset()
	audio.queue_zombie_idle(closest)
	toggle.button_pressed = false
	audio.flush_zombie_idle()
	check(not idle.playing and idle.stream == null, "Muting clears queued and active zombie idle sounds")
	print("MECHANIC_LAB_ZOMBIE_IDLE events=", cue_count, " peak=", peak)
	# Let the Dummy mixer release playback before freeing the scene.
	await create_timer(0.10).timeout
	lab.free()

func check_equipped_weapon_previews(bus: int, capture: AudioEffectCapture) -> void:
	var lab = preload("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	for i in 12:
		await physics_frame
	var menu := lab.get_node("HUD/Weapon") as OptionButton
	var toggle := lab.get_node("HUD/CombatAudioToggle") as CheckButton
	var audio = lab.get_node("CombatAudio")
	toggle.button_pressed = true
	for voice: AudioStreamPlayer3D in audio._voices:
		voice.bus = AudioServer.get_bus_name(bus)
	toggle.button_pressed = false
	for fixture: Array in [
		[0, &"hit"], [1, &"sword_hit"], [2, &"curved_hit"], [3, &"crossbow_fire"], [4, &"gauntlet_hit"],
		[5, &"tool_cleaver_0"], [6, &"bow_fire"], [7, &"tool_gauntlet_5"], [8, &"tool_pickaxe_5"],
		[9, &"tool_shovel_5"], [10, &"tool_axe_0"],
	]:
		var index: int = fixture[0]
		var group: StringName = fixture[1]
		menu.select(index)
		menu.item_selected.emit(index)
		check(menu.selected == index, "%s equips before enabling audio" % menu.get_item_text(index))
		await create_timer(0.10).timeout
		capture.clear_buffer()
		var choices: Dictionary = audio._next_choice.duplicate()
		var next_variant: int = audio._next_choice.get(group, 0)
		toggle.button_pressed = true
		var samples: Array = audio._groups.get(group, [])
		var preview: Array = audio._voices.filter(func(voice): return voice.playing)
		check(preview.size() == 1 and next_variant < samples.size() and preview[0].stream == samples[next_variant],
			"Enabling audio with %s previews its next verified sample" % menu.get_item_text(index))
		check(audio._next_choice == choices,
			"%s preview preserves the next sample for combat" % menu.get_item_text(index))
		await create_timer(0.16).timeout
		var peak := 0.0
		for frame in capture.get_buffer(capture.get_frames_available()):
			peak = maxf(peak, maxf(absf(frame.x), absf(frame.y)))
		check(peak > 0.001 and peak < 0.9, "%s preview reaches the mixer with headroom" % menu.get_item_text(index))
		toggle.button_pressed = false
	await create_timer(0.12).timeout
	lab.free()

func check_base_audio_worker() -> void:
	var baseline := COMBAT_AUDIO.new()
	root.add_child(baseline)
	var ear := AudioListener3D.new()
	baseline.add_child(ear)
	baseline.zombie_listener = ear
	baseline._queue_base_samples()
	for job in baseline._base_sample_jobs:
		baseline._load_sample.callv(job)
	check(baseline._groups.has(&"zombie_idle"), "Reference bank includes listener samples")
	for mode in ["wait", "enable", "exit"]:
		var audio := COMBAT_AUDIO.new()
		root.add_child(audio)
		audio.zombie_listener = ear
		audio.queue_base_samples()
		var task := audio._base_task
		audio.queue_base_samples()
		check(task >= 0 and audio._base_task == task, "Single worker " + mode)
		if mode == "exit":
			root.remove_child(audio)
		elif mode == "enable":
			audio.set_enabled(true, Vector3.ZERO)
		else:
			var deadline := Time.get_ticks_msec() + 2000
			while audio._base_task >= 0 and Time.get_ticks_msec() < deadline:
				audio.prepare_queued_samples()
				await process_frame
		check(audio._base_task < 0 and audio._base_sample_jobs.is_empty(), "Joined audio worker " + mode)
		for group in baseline._groups:
			var expected: Array = baseline._groups[group]
			var actual: Array = audio._groups.get(group, [])
			check(actual.size() == expected.size(), "Complete bank " + mode + str(group))
			for i in mini(actual.size(), expected.size()):
				var a: AudioStream = actual[i]
				var b: AudioStream = expected[i]
				check(a.get_class() == b.get_class() and a.get_length() == b.get_length()
					and (not a is AudioStreamWAV or (b is AudioStreamWAV and a.data == b.data)),
					"Ordered take " + mode + str(group) + str(i))
		audio.free()
	baseline.free()
	await create_timer(0.25).timeout

func check_first_enable_after_preparation() -> void:
	var lab := preload("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	var audio := lab.get_node("CombatAudio") as COMBAT_AUDIO
	var master_muted := AudioServer.is_bus_mute(0)
	check(audio != null, "MechanicLab has its private combat sound consumer")
	if audio == null:
		lab.free()
		return
	var initial := audio._groups.size()
	for frame in 80:
		await process_frame
	check(initial == 0 and not audio.enabled and audio._voices.is_empty()
		and AudioServer.is_bus_mute(0) == master_muted,
		"Opening MechanicLab does not play sound or create combat voices")
	var prepared := audio._groups.has(&"hit") and audio._groups.has(&"zombie_step") \
		and audio._groups.has(&"slam_grass") and audio._base_sample_jobs.is_empty()
	check(prepared, "Lab prepares its verified base sound bank without a crowd or audio toggle")
	if prepared:
		var next: AudioStream = audio._groups[&"hit"][0]
		lab.get_node("HUD/CombatAudioToggle").button_pressed = true
		check(audio._voices[0].stream == next and audio._next_choice.get(&"hit", 0) == 0,
			"First enable previews the already prepared Sabre sample without consuming it")
	lab.free()
	await create_timer(0.12).timeout

func check_first_melee_switch_preparation() -> void:
	var lab := preload("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	var audio := lab.get_node("CombatAudio") as COMBAT_AUDIO
	var toggle := lab.get_node("HUD/CombatAudioToggle") as CheckButton
	var menu := lab.get_node("HUD/Weapon") as OptionButton
	for frame in 80:
		await process_frame
	check(not audio._groups.has(&"pickaxe_equip"), "Muted startup leaves optional equipment audio unloaded")
	toggle.button_pressed = true
	var samples_before: int = audio._groups.values().reduce(func(total, samples): return total + samples.size(), 0)
	audio.prepare_queued_samples()
	var samples_added: int = audio._groups.values().reduce(func(total, samples): return total + samples.size(), 0) - samples_before
	check(samples_added in [1, 2], "One idle preparation slice adds at most two optional samples")
	for frame in 80:
		await process_frame
	var equip_clips: Array = audio._groups.get(&"pickaxe_equip", []).duplicate()
	check(equip_clips.size() == 3 and audio._next_choice.get(&"pickaxe_equip", 0) == 0,
		"The active Lab prepares verified equipment variants before the first menu switch")
	menu.select(8)
	menu.item_selected.emit(8)
	check(menu.selected == 8 and audio._voices.any(func(voice): return voice.playing and voice.stream in equip_clips),
		"The real weapon picker plays the prepared equipment cue on its first switch")
	check(audio._groups.get(&"tool_pickaxe_0", []).size() == 3
		and not audio._groups.has(&"tool_pickaxe_1") and not audio._groups.has(&"tool_pickaxe_4"),
		"The first audible equip prepares the first swing and defers unused combat families")
	audio.tool_landed(&"pickaxe", lab.player.global_position)
	var landing_clips: Array = audio._groups.get(&"tool_pickaxe_4", []).duplicate()
	check(landing_clips.size() == 3 and audio._voices.any(func(voice): return voice.playing and voice.stream in landing_clips),
		"An immediate landing can play the complete requested family while preparation is pending")
	toggle.button_pressed = false
	for frame in 24:
		await process_frame
	check(not audio._groups.has(&"tool_pickaxe_1"), "Muting pauses optional weapon preparation")
	toggle.button_pressed = true
	for frame in 40:
		await process_frame
	check(audio._groups.get(&"tool_pickaxe_1", []).size() == 3
		and audio._groups.get(&"tool_pickaxe_4", []) == landing_clips
		and audio._groups.get(&"pickaxe_equip", []) == equip_clips,
		"Resuming preparation completes the tool bank without appending duplicate samples")
	toggle.button_pressed = false
	await create_timer(0.12).timeout
	lab.free()

func check_special_weapon_preparation() -> void:
	var lab := preload("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	var audio := lab.get_node("CombatAudio") as COMBAT_AUDIO
	var toggle := lab.get_node("HUD/CombatAudioToggle") as CheckButton
	var menu := lab.get_node("HUD/Weapon") as OptionButton
	for frame in 45:
		await physics_frame
	for index: int in [6, 3, 4]:
		menu.select(index)
		menu.item_selected.emit(index)
		check(menu.selected == index, "The first special-weapon switch uses the real HUD")
	check(audio._voices.is_empty() and not audio._groups.has(&"crossbow_fire")
		and not audio._groups.has(&"gauntlet_hit")
		and audio._weapon_sample_jobs.has(&"crossbow_fire")
		and audio._weapon_sample_jobs.has(&"gauntlet_hit"),
		"Muted first equip queues both combat banks without decoding them")
	var bow_families: Array[StringName] = [&"bow_fire", &"bow_draw", &"bow_unequip", &"bow_charged_flight"]
	check(bow_families.all(func(group: StringName):
		return not audio._groups.has(group) and audio._weapon_sample_jobs.has(group)),
		"Muted first equip queues all four Bow families without decoding them")
	toggle.button_pressed = true
	var hits: Array = audio._groups.get(&"gauntlet_hit", [])
	check(hits.size() == COMBAT_AUDIO.GAUNTLET_HIT_HASHES.size()
		and audio._voices.any(func(voice): return voice.playing and voice.stream == hits[0])
		and audio._next_choice.get(&"gauntlet_hit", 0) == 0,
		"Enabling on the gauntlets previews the first verified hit without consuming it")
	var point: Vector3 = lab.get("player").global_position
	audio.reset()
	audio.gauntlet_swung(point, 0, false)
	check(audio._groups.get(&"gauntlet_swing_0", []).size() == COMBAT_AUDIO.GAUNTLET_SWING_HASHES.light.size()
		and audio._voice_groups.has(&"gauntlet_swing_0") and not audio._groups.has(&"gauntlet_swing_1"),
		"An immediate gauntlet swing drains only its complete family")
	audio.gauntlet_slam_landed(point)
	check(audio._groups.get(&"gauntlet_slam", []).size() == COMBAT_AUDIO.GAUNTLET_SLAM_HASHES.size()
		and audio._groups.get(&"mauler_dive", []).size() == COMBAT_AUDIO.MAULER_DIVE_HASHES.size()
		and audio._voice_groups.has(&"gauntlet_slam") and audio._voice_groups.has(&"mauler_dive"),
		"The first gauntlet landing retains both source audio layers")
	menu.select(3)
	menu.item_selected.emit(3)
	check(menu.selected == 3 and audio._voice_groups.has(&"crossbow_equip"),
		"Crossbow can play its equip cue before preparation finishes")
	check(audio._voice_groups.has(&"gauntlet_slam") and audio._voice_groups.has(&"mauler_dive"),
		"The incoming equip cue uses the last voice while both confirmed impacts keep playing")
	audio.reset()
	audio.crossbow_fired(point)
	audio.crossbow_impact(point)
	check(audio._voice_groups.has(&"crossbow_fire") and audio._voice_groups.has(&"crossbow_hit"),
		"The first crossbow fire and impact both play before preparation finishes")
	var bolt := Node3D.new()
	lab.add_child(bolt)
	audio.start_projectile_flight(bolt, &"crossbow_flight")
	check(audio._flight_targets.size() == 1 and audio._voice_groups.has(&"crossbow_flight"),
		"The first flying bolt starts its own prepared spatial cue")
	var group_count: int = audio._groups.size()
	toggle.button_pressed = false
	for frame in 10:
		await process_frame
	check(audio._groups.size() == group_count and audio._flight_targets.is_empty()
		and not audio._voices.any(func(voice): return voice.playing),
		"Muting pauses preparation and releases the active bolt's cue")
	toggle.button_pressed = true
	menu.select(6)
	menu.item_selected.emit(6)
	audio.reset()
	var bow: Node = lab.get("_bow")
	bow.play_charge(point)
	check(audio._groups.get(&"bow_draw", []).size() == 4 and audio._voice_groups.has(&"bow_draw")
		and not audio._groups.has(&"bow_fire") and not audio._groups.has(&"bow_charged_flight"),
		"An immediate Bow draw prepares only its own source family")
	check(bow.fire_arrow(point, Vector3.FORWARD, 26, point, false)
		and audio._groups.get(&"bow_fire", []).size() == 3 and audio._voice_groups.has(&"bow_fire")
		and not audio._groups.has(&"bow_charged_flight"),
		"An immediate normal shot has all first-shot variants before flight")
	lab.free()
	await create_timer(0.12).timeout

func push_melee_attack(pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = KEY_E
	event.pressed = pressed
	root.push_input(event, true)

func record_montage_notify(_serial: int, sample_time: float, actor: CharacterBody3D, cue: Dictionary) -> void:
	cue.clip = actor.combo.time
	cue.rate = actor.combo.playback_rate()
	cue.clock = actor.effects.clock
	cue.sample = sample_time

func montage_notify_is_presented(actor: CharacterBody3D, cue: Dictionary, notify_time: float) -> bool:
	if cue.is_empty():
		return false
	const TOLERANCE := 0.000002
	var overshoot: float = cue.clip - notify_time
	var sample: float = cue.clock - overshoot / cue.rate
	return (overshoot >= -TOLERANCE and overshoot <= cue.rate / Engine.physics_ticks_per_second + TOLERANCE
		and absf(cue.sample - sample) <= TOLERANCE and actor.render_presenter.display_clock + TOLERANCE >= sample)

func check_tool_montage_audio() -> void:
	var lab = preload("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	var player: CharacterBody3D = lab.player
	var menu := lab.get_node("HUD/Weapon") as OptionButton
	var audio := lab.get_node("CombatAudio") as COMBAT_AUDIO
	var dust = lab.get_node("MovementDust")
	var toggle := lab.get_node("HUD/CombatAudioToggle") as CheckButton
	toggle.button_pressed = true
	# Clip clocks read from the three source combo and landing montages.
	for row: Array in [
		[5, "cleaver", [0.069257, 0.110463, 0.234550], 0.258477],
		[8, "pickaxe", [0.0, 0.017121, 0.186744], 0.624878],
		[9, "shovel", [0.175533, 0.251809, 0.0], 0.462851],
	]:
		var slot: int = row[0]
		var name: String = row[1]
		var times: Array = row[2]
		lab.reset_player()
		for i in 8:
			await physics_frame
		menu.select(slot)
		menu.item_selected.emit(slot)
		audio.reset()
		check(lab._equipped_weapon == slot, "%s is equipped for the montage audio test" % name)
		var swing_cues := {}
		var record_swing := func(index: int, airborne: bool, sample_time: float) -> void:
			if not airborne and not swing_cues.has(index):
				var cue := {}
				record_montage_notify(index, sample_time, player, cue)
				swing_cues[index] = cue
		var record_zero_swing := func(index: int, clip: String, _serial: int, at: float) -> void:
			if clip != "AirAttack" and times[index] == 0.0 and not swing_cues.has(index):
				swing_cues[index] = {"clip": 0.0, "rate": player.combo.playback_rate(), "clock": at, "sample": at}
		player.tool_swing_audio_cue.connect(record_swing)
		player.attack_accepted_timed.connect(record_zero_swing)
		push_melee_attack(true)
		var played := {}
		for i in Engine.physics_ticks_per_second * 6:
			await physics_frame
			for swing in times.size():
				var group := StringName("tool_%s_%d" % [name, swing])
				if played.has(group) or not audio._voice_groups.has(group):
					continue
				var wanted: float = times[swing]
				var cue: Dictionary = swing_cues.get(swing, {})
				check(montage_notify_is_presented(player, cue, wanted),
					"%s swing %d follows the presented montage notify %.6f" % [name, swing + 1, wanted])
				played[group] = cue.get("clip", -1.0)
			if played.size() == times.size():
				break
		push_melee_attack(false)
		player.tool_swing_audio_cue.disconnect(record_swing)
		player.attack_accepted_timed.disconnect(record_zero_swing)
		check(played.size() == times.size(), "%s plays the three grounded swing groups" % name)

		lab.reset_player()
		for i in 8:
			await physics_frame
		var surface_group := &"slam_grass"
		var surface_choice: int = audio._next_choice.get(surface_group, 0)
		var landing := {}
		var accent := {}
		var record_landing := record_montage_notify.bind(player, landing)
		var record_accent := record_montage_notify.bind(player, accent)
		player.tool_landing_audio_cue.connect(record_landing, CONNECT_ONE_SHOT)
		player.tool_landing_accent_cue.connect(record_accent, CONNECT_ONE_SHOT)
		var debris_contact := {}
		var record_debris := func() -> void:
			if not debris_contact.is_empty():
				return
			for particle in dust._particles:
				if particle.sprite.visible and particle.debris_drag > 0.0:
					debris_contact.point = particle.origin
					debris_contact.played_in_physics = audio._next_choice.get(surface_group, 0) != surface_choice
					break
		player.physics_pose_ready.connect(record_debris)
		check(player.drop_for_lab(3.0), "%s can enter the aerial montage audio fixture" % name)
		for i in 8:
			await physics_frame
		push_melee_attack(true)
		await physics_frame
		await physics_frame
		push_melee_attack(false)
		var landing_group := StringName("tool_%s_4" % name)
		var accent_group := &"tool_shovel_6"
		var expects_accent := name == "shovel"
		var heard_landing := false
		var heard_accent := false
		for i in Engine.physics_ticks_per_second * 3:
			await physics_frame
			if not heard_landing and audio._voice_groups.has(landing_group):
				var wanted: float = row[3]
				check(montage_notify_is_presented(player, landing, wanted),
					"%s landing audio follows the presented montage notify %.6f" % [name, wanted])
				heard_landing = true
				played[landing_group] = landing.get("clip", -1.0)
			if expects_accent and not heard_accent and audio._voice_groups.has(accent_group):
				var voice: AudioStreamPlayer3D = audio._voices[audio._voice_groups.find(accent_group)]
				check(montage_notify_is_presented(player, accent, 0.466195),
					"The Shovel dirt layer follows its own presented montage cue")
				check(absf(voice.stream.get_length() - 0.069667) < 0.001,
					"The Shovel dirt layer uses the pinned 70 ms source")
				heard_accent = true
				played[accent_group] = accent.get("clip", -1.0)
			if heard_landing and (not expects_accent or heard_accent):
				break
		check(heard_landing, "%s plays its own landing sample" % name)
		for i in 10:
			await physics_frame
		if player.tool_landing_audio_cue.is_connected(record_landing):
			player.tool_landing_audio_cue.disconnect(record_landing)
		if player.tool_landing_accent_cue.is_connected(record_accent):
			player.tool_landing_accent_cue.disconnect(record_accent)
		player.physics_pose_ready.disconnect(record_debris)
		check(not debris_contact.is_empty() and not debris_contact.played_in_physics,
			"%s keeps the surface sample pending when physics spawns the debris" % name)
		var surface_takes: Array = audio._groups.get(surface_group, [])
		check(surface_choice < surface_takes.size() and audio._next_choice.get(surface_group, 0) != surface_choice
			and audio._surface_landing_voices.any(func(voice):
				return voice.stream == surface_takes[surface_choice] and voice.global_position.is_equal_approx(
					debris_contact.get("point", Vector3.INF))),
			"%s plays the surface sample at the debris contact after presentation" % name)
		check(audio._voice_groups.count(landing_group) == 1, "%s landing plays once even after the damage gate" % name)
		if expects_accent:
			check(heard_accent and audio._voice_groups.count(accent_group) == 1,
				"The Shovel dirt layer plays exactly once alongside the weapon impact")
		else:
			check(not audio._voice_groups.has(accent_group), "%s does not use the Shovel dirt layer" % name)
		print("TOOL_AUDIO_TIMELINE ", name, " ", played)

	await check_tool_flight_audio(lab, menu, audio)
	await check_cleaver_body_landing_audio(lab, menu)
	await check_shovel_recovery_surface_audio(lab, menu)

	lab.reset_player()
	for i in 8:
		await physics_frame
	push_melee_attack(true)
	await physics_frame
	await physics_frame
	push_melee_attack(false)
	lab.reset_player()
	for i in 20:
		await physics_frame
	check(not audio._voice_groups.has(&"tool_shovel_0"), "Reset during the windup cancels the scheduled Shovel swing")
	toggle.button_pressed = false
	lab.free()
	await create_timer(0.10).timeout

func check_tool_flight_audio(lab, menu: OptionButton, audio: Node3D) -> void:
	var actor = lab.player
	for fixture: Array in [
		[lab.Weapon.PICKAXE, "pickaxe", 5.0, 0.033385, 1],
		[lab.Weapon.PICKAXE, "pickaxe", 70.0, 0.033385, 2],
		[lab.Weapon.SHOVEL, "shovel", 70.0, 0.338963, 1],
		[lab.Weapon.SHOVEL, "shovel", 7.0, 0.338963, 0],
	]:
		lab.reset_player()
		for i in 10:
			await physics_frame
		menu.select(fixture[0])
		menu.item_selected.emit(fixture[0])
		audio.reset()
		var label := "%s from %.0f m" % [fixture[1], fixture[2]]
		var cues: Array[Dictionary] = []
		var record_flight := func(index: int, airborne: bool, sample_time: float) -> void:
			if airborne and not actor.combo.air_landing_started:
				var cue := {}
				record_montage_notify(index, sample_time, actor, cue)
				cues.append(cue)
		actor.tool_swing_audio_cue.connect(record_flight)
		check(actor.drop_for_lab(fixture[2]), "%s starts a real drop" % label)
		await physics_frame
		await physics_frame
		push_melee_attack(true)
		await physics_frame
		push_melee_attack(false)
		var frames: Dictionary[int, float] = {}
		var group := StringName("tool_%s_3" % fixture[1])
		var landed := false
		for i in 3 * Engine.physics_ticks_per_second:
			for slot in audio._voice_groups.size():
				if audio._voice_groups[slot] != group:
					continue
				var frame: int = audio._started_frames[slot]
				if frames.has(frame):
					continue
				var cue: Dictionary = cues[frames.size()] if frames.size() < cues.size() else {}
				frames[frame] = cue.get("clip", -1.0)
				check(montage_notify_is_presented(actor, cue, fixture[3]),
					"%s whoosh follows the presented airborne cue" % label)
			if actor.combo.air_landing_started:
				landed = true
				break
			await physics_frame
		actor.tool_swing_audio_cue.disconnect(record_flight)
		check(landed and frames.size() == fixture[4] and cues.size() == fixture[4], "%s plays the expected airborne cues" % label)
		print("TOOL_FLIGHT_AUDIO ", label, " times=", frames.values())


func check_cleaver_body_landing_audio(lab, menu: OptionButton) -> void:
	var actor = lab.player
	var movement = lab.get_node("MovementAudio")
	const CUE_TIME := 0.280097
	for fixture: Array in [[0, "grass"], [1, "dirt"], [2, "stone"], [1, "dirt", 2]]:
		lab.reset_player()
		lab._select_floor_surface(fixture[0])
		for i in 10:
			await physics_frame
		menu.select(lab.Weapon.CLEAVER)
		menu.item_selected.emit(lab.Weapon.CLEAVER)
		check(lab._equipped_weapon == lab.Weapon.CLEAVER, "The Meat Cleaver is equipped for the body landing test")
		var baseline: int = movement.event_count.landing
		var cue := {}
		var record_cue := record_montage_notify.bind(actor, cue)
		actor.tool_landing_accent_cue.connect(record_cue, CONNECT_ONE_SHOT)
		check(actor.drop_for_lab(5.0), "The Cleaver test starts a drop on %s" % fixture[1])
		await physics_frame
		await physics_frame
		push_melee_attack(true)
		await physics_frame
		push_melee_attack(false)
		var played_at := INF
		var presented := false
		var touchdown := {}
		for i in 2 * Engine.physics_ticks_per_second:
			await physics_frame
			if actor.combo.air_landing_started and touchdown.is_empty():
				touchdown = lab._tool_touchdown.get("surface_contact", {})
				if fixture.size() == 3:
					lab._select_floor_surface(fixture[2])
			if movement.event_count.landing > baseline and is_inf(played_at):
				played_at = cue.get("clip", -1.0)
				presented = montage_notify_is_presented(actor, cue, CUE_TIME)
				var event: Dictionary = movement.events.back()
				var at := Vector3(event.at[0], event.at[1], event.at[2])
				check(event.key == "land_" + fixture[1] and at.is_equal_approx(touchdown.get("position", Vector3.INF)),
					"The Cleaver body cue uses the captured %s touchdown" % fixture[1])
		if actor.tool_landing_accent_cue.is_connected(record_cue):
			actor.tool_landing_accent_cue.disconnect(record_cue)
		check(movement.event_count.landing == baseline + 1 and presented,
			"The Cleaver plays one %s body landing at the presented montage cue" % fixture[1])
		print("CLEAVER_BODY_LANDING surface=", fixture[1], " clip=", played_at, " floor_changed=", fixture.size() == 3)
	lab._select_floor_surface(0)


func check_shovel_recovery_surface_audio(lab, menu: OptionButton) -> void:
	var actor = lab.player
	var movement = lab.get_node("MovementAudio")
	for fixture: Array in [[0, "grass"], [1, "dirt"], [2, "stone"]]:
		lab.reset_player()
		lab._select_floor_surface(fixture[0])
		for i in 10:
			await physics_frame
		menu.select(lab.Weapon.SHOVEL)
		menu.item_selected.emit(lab.Weapon.SHOVEL)
		var baseline: int = movement.event_count.landing
		var cue := {}
		var record_cue := record_montage_notify.bind(actor, cue)
		actor.tool_recovery_landing_cue.connect(record_cue, CONNECT_ONE_SHOT)
		check(actor.drop_for_lab(7.0), "The Shovel recovery test starts on %s" % fixture[1])
		await physics_frame
		await physics_frame
		push_melee_attack(true)
		await physics_frame
		push_melee_attack(false)
		var shown := INF
		var presented := false
		var sampled_soles: Array[float] = []
		for i in 2 * Engine.physics_ticks_per_second:
			await physics_frame
			if sampled_soles.is_empty() and actor.combo.air_landing_started and actor.combo.time >= 1.07145:
				for sole: Dictionary in actor.direction_adapter.observe_soles(actor.global_position.y, true):
					sampled_soles.append(sole.height)
			if movement.event_count.landing > baseline and is_inf(shown):
				shown = cue.get("clip", -1.0)
				presented = montage_notify_is_presented(actor, cue, 1.071450)
				var event: Dictionary = movement.events.back()
				check(event.key == "land_" + fixture[1] and absf(float(event.at[1])) < 0.03,
					"The Shovel recovery cue uses the supported %s bank" % fixture[1])
		if actor.tool_recovery_landing_cue.is_connected(record_cue):
			actor.tool_recovery_landing_cue.disconnect(record_cue)
		check(movement.event_count.landing == baseline + 1 and presented,
			"The Shovel plays exactly one %s recovery landing at the presented montage cue" % fixture[1])
		print("SHOVEL_RECOVERY_LANDING surface=", fixture[1], " clip=", shown, " soles=", sampled_soles)
	lab._select_floor_surface(0)


func check_bow_impact_audio(bus: int, capture: AudioEffectCapture) -> void:
	var lab = preload("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	for i in 12:
		await physics_frame
	lab._select_weapon(lab.Weapon.BOW)
	var audio = lab._combat_audio
	var bow = lab._bow
	check(bow != null, "The Standard Bow is available for impact audio")
	if bow == null:
		lab.free()
		return
	lab._set_combat_audio(true)
	var wall := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.0, 2.4, 0.12)
	collider.shape = shape
	wall.add_child(collider)
	wall.position = Vector3(0.0, 1.2, 2.8)
	lab.add_child(wall)
	var zombies := lab.get_node("Zombies")
	check(zombies.spawn(lab.player, Basis.IDENTITY, lab.get_node("CombatEffects")),
		"The Bow audio fixture has a living target")
	if zombies.get_child_count() == 0:
		lab.free()
		return
	var target := zombies.get_child(0) as CharacterBody3D
	target.set_physics_process(false)
	target.global_position = Vector3(3.0, 0.0, 0.0)
	for i in 10:
		await physics_frame
	var stone_take: AudioStream
	for fixture in [[0, &"bow_hit_grass"], [1, &"bow_hit_dirt"], [2, &"bow_hit_stone"],
			[-1, &"bow_hit_stone"], [-2, &"bow_hit_target"], [0, &""]]:
		audio.reset()
		bow.reset()
		var slot: int = fixture[0]
		var cue: StringName = fixture[1]
		var expected := lab.get_node("Ground") as Node3D
		var origin := Vector3(-1.75, 1.6, 0.0)
		var direction := Vector3.DOWN
		if slot >= 0:
			lab._select_floor_surface(slot)
		elif slot == -1:
			expected = wall
			origin = Vector3(0.0, 1.2, 0.0)
			direction = Vector3.BACK
		else:
			expected = target
			origin = Vector3(0.0, 1.1, 0.0)
			direction = Vector3.RIGHT
		if cue.is_empty():
			lab._set_combat_audio(false)
		for voice: AudioStreamPlayer3D in audio._voices:
			voice.bus = &"Master"
		var impacts: Array[Dictionary] = []
		var voices: Array[AudioStreamPlayer3D] = []
		var routed := func(hit: Dictionary, _direction: Vector3, _serial: int, _strike: Dictionary):
			impacts.append(hit)
			for index in audio._voices.size():
				if cue.is_empty() or audio._voice_groups[index] != cue:
					continue
				var voice := audio._voices[index] as AudioStreamPlayer3D
				voice.bus = AudioServer.get_bus_name(bus)
				voices.append(voice)
		bow.arrow_impact.connect(routed)
		capture.clear_buffer()
		check(bow.fire_arrow(origin, direction, -601, origin, slot % 2 != 0),
			"The Standard Bow fires a projectile for the %s fixture" % cue)
		for i in 18:
			await physics_frame
			if not impacts.is_empty():
				break
		bow.arrow_impact.disconnect(routed)
		check(impacts.size() == 1 and impacts[0].collider == expected,
			"The intended receiver is hit once for %s" % cue)
		check(voices.size() == int(not cue.is_empty()),
			"The collision routes one impact voice to %s when audio is on" % cue)
		if not voices.is_empty():
			var voice := voices[0]
			check(voice.global_position.distance_to(impacts[0].position) < 0.001 and voice.stream is AudioStreamWAV,
				"The local impact take starts at the swept collision")
			if slot == 2:
				stone_take = voice.stream
			elif slot == -1:
				check(voice.stream != stone_take, "Repeated hard impacts alternate the original takes")
		await create_timer(0.21).timeout
		var peak := 0.0
		for sample in capture.get_buffer(capture.get_frames_available()):
			peak = maxf(peak, maxf(absf(sample.x), absf(sample.y)))
		check(peak == 0.0 if cue.is_empty() else peak > 0.004 and peak < 0.5,
			"The silent mixer captures the isolated %s impact with headroom" % cue)
		print("BOW_IMPACT_MIX cue=", cue, " peak=", peak, " voices=", voices.size())
	lab._set_combat_audio(false)
	lab.free()

func check_local_melee_hit_audio(bus: int, capture: AudioEffectCapture) -> void:
	for tool in [[5, &"lab_hit_cleaver"], [10, &"lab_hit_axe"]]:
		var lab = preload("res://scenes/dev/MechanicLab.tscn").instantiate()
		root.add_child(lab)
		current_scene = lab
		for i in 12:
			await physics_frame
		lab._select_weapon(tool[0])
		lab._set_combat_audio(true)
		var audio = lab._combat_audio
		var bank: StringName = tool[1]
		audio.reset()
		push_melee_attack(true)
		for i in 2:
			await physics_frame
		push_melee_attack(false)
		for i in 37:
			await physics_frame
		check(not audio._voice_groups.has(bank) and audio._next_choice.get(bank, 0) == 0,
			"The empty swing does not play or consume a %s hit take" % bank)
		lab.reset_player()
		var pack := lab.get_node("Zombies")
		var forward: Vector3 = lab.player.visual.global_basis.z
		var side := Vector3.UP.cross(forward)
		for offset in [0.0, -0.5, 0.5]:
			if pack.spawn(lab.player, Basis.IDENTITY, lab.get_node("CombatEffects")):
				var target := pack.get_child(pack.get_child_count() - 1) as CharacterBody3D
				target.set_physics_process(false)
				target.global_position = lab.player.global_position + forward * 1.4 + side * offset
				target.set("health", 100)
				target.set("max_health", 100)
		check(pack.get_child_count() == 3, "The %s crowd fixture has three targets" % bank)
		for i in 6:
			await physics_frame
		for voice: AudioStreamPlayer3D in audio._voices:
			voice.bus = &"Master"
		var strikes := {}
		pack.sabre_contact.connect(func(point: Vector3, _direction, _clip, index: int, serial: int, _lethal):
			if not strikes.has(serial):
				capture.clear_buffer()
				strikes[serial] = {"index": index, "count": 0, "voices": 0, "stream": null, "point": point}
			strikes[serial].count += 1)
		capture.clear_buffer()
		var last_choice: int = audio._next_choice.get(bank, 0)
		push_melee_attack(true)
		for i in 155:
			await physics_frame
			var choice: int = audio._next_choice.get(bank, 0)
			if choice == last_choice or strikes.is_empty():
				continue
			last_choice = choice
			var row: Dictionary = strikes.values().back()
			var newest := -1
			var voice: AudioStreamPlayer3D
			for slot in audio._voices.size():
				var started: int = audio._started_frames[slot]
				if audio._voice_groups[slot] != bank or started < newest:
					continue
				if started > newest:
					newest = started
					row.voices = 0
				row.voices += 1
				voice = audio._voices[slot]
			if voice != null:
				row.stream = voice.stream
				check(voice.global_position.distance_to(row.point) < 0.001 and voice.playing,
					"The displayed hit plays at the original primary contact")
				voice.bus = AudioServer.get_bus_name(bus)
			if strikes.size() == 3:
				break
		push_melee_attack(false)
		var rows := strikes.values()
		check(rows.map(func(row): return row.index) == [0, 1, 2]
			and rows.all(func(row): return row.count == 3 and row.voices == 1 and row.stream is AudioStreamWAV),
			"Each %s combo beat hits three targets and plays one local impact" % bank)
		if rows.size() == 3:
			check(rows[0].stream != null and rows[0].stream == rows[2].stream
				and rows[0].stream != rows[1].stream,
				"The %s combo alternates its two impact takes" % bank)
		await create_timer(0.24).timeout
		var peak := 0.0
		for sample in capture.get_buffer(capture.get_frames_available()):
			peak = maxf(peak, maxf(absf(sample.x), absf(sample.y)))
		check(peak > 0.004 and peak < 0.5, "The isolated %s finisher produces PCM with headroom" % bank)
		print("LOCAL_MELEE_HIT bank=", bank, " contacts=", rows.map(func(row): return row.count),
			" voices=", rows.map(func(row): return row.voices), " peak=", peak)
		lab._set_combat_audio(false)
		lab.free()

func check_timed_projectile_launch_audio() -> void:
	var lab := preload("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	for tick in 14:
		await physics_frame
	lab.set_process(false)
	var wall := StaticBody3D.new()
	wall.position = Vector3(0.0, 1.2, 2.8)
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.6, 2.4, 0.12)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	wall.add_child(collider)
	lab.add_child(wall)
	var audio = lab._combat_audio
	for is_bow in [false, true]:
		for fixture: String in ["flight", "muzzle", "fast_impact", "mute", "muted_launch", "reset", "switch", "untimed"]:
			lab._select_weapon(lab.Weapon.BOW if is_bow else lab.Weapon.CROSS_POLLINATOR)
			lab._set_combat_audio(fixture != "muted_launch")
			audio.reset()
			var weapon = lab._bow if is_bow else lab._crossbow
			var release: StringName = &"bow_fire" if is_bow else &"crossbow_fire"
			var impact: StringName = &"bow_hit_stone" if is_bow else &"crossbow_hit"
			audio._next_choice[release] = 0
			audio._next_choice[impact] = 0
			var muzzle := fixture == "muzzle"
			var sample: float = -1.0 if fixture == "untimed" else lab.player.effects.clock
			var clearance := Vector3(0.0, 1.1, 2.4 if muzzle else 0.0)
			var origin := clearance + Vector3.BACK * 0.6 if muzzle else clearance
			var direction := Vector3.BACK if muzzle or fixture == "fast_impact" else Vector3.RIGHT
			var fired: bool = weapon.fire_arrow(origin, direction, 600, clearance, true, sample) if is_bow \
					else weapon.fire(origin, direction, 600, clearance, sample)
			var label := "%s %s" % [weapon.name, fixture]
			var immediate := int(fixture == "untimed")
			check(fired and audio._next_choice[release] == immediate and audio._flight_targets.size() == immediate,
				"%s queues release and flight at simulation time without playing timed audio" % label)
			if sample >= 0.0:
				weapon.present_projectiles(sample - 0.001)
				check(audio._next_choice[release] == 0 and audio._flight_targets.is_empty(),
					"%s stays quiet before display time" % label)
			if fixture == "fast_impact":
				for tick in 20:
					if not weapon._pending_impacts.is_empty():
						break
					await physics_frame
				check(weapon._pending_impacts.size() == 1, "%s reaches the wall during the held frame" % label)
				await physics_frame
			elif fixture == "mute" or fixture == "muted_launch":
				lab._set_combat_audio(false)
				lab._set_combat_audio(true)
			elif fixture == "reset":
				lab.reset_player()
			elif fixture == "switch":
				lab._select_weapon(lab.Weapon.SABRE)
			var launch_before_impact: Array[int] = []
			var record := func(_hit: Dictionary): launch_before_impact.append(audio._next_choice[release])
			weapon.impact_presented.connect(record)
			weapon.present_projectiles(INF)
			weapon.present_projectiles(INF)
			var release_count := int(fixture not in ["mute", "muted_launch", "reset"])
			var flight_count := int(fixture in ["flight", "switch", "untimed"])
			check(audio._next_choice[release] == release_count and audio._flight_targets.size() == flight_count,
				"%s presents one release and starts a flight voice only for a visible shot" % label)
			var has_impact := muzzle or fixture == "fast_impact"
			check(audio._next_choice[impact] == int(has_impact)
				and launch_before_impact == ([1] if has_impact else []),
				"%s retains impact timing with release preceding it" % label)
			print("TIMED_LAUNCH_AUDIO ", label, " release=", audio._next_choice[release],
				" flight=", audio._flight_targets.size(), " impact=", audio._next_choice[impact])
			weapon.impact_presented.disconnect(record)
			weapon.reset()
	lab._set_combat_audio(false)
	lab.free()
	await create_timer(0.14).timeout

func check_timed_projectile_impact_audio() -> void:
	var lab = preload("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	for tick in 14:
		await physics_frame
	# Hold only the render callback. Collisions and damage must still run.
	lab.set_process(false)
	var wall := StaticBody3D.new()
	wall.position = Vector3(0.0, 1.2, 2.8)
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.6, 2.4, 0.12)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	wall.add_child(collider)
	lab.add_child(wall)
	var pack := lab.get_node("Zombies")
	var spawned: bool = pack.spawn(lab.player, Basis.IDENTITY, lab.get_node("CombatEffects"), false, false)
	check(spawned, "The projectile audio fixture spawns its target")
	if not spawned:
		lab.free()
		return
	var target := pack.get_child(0) as CharacterBody3D
	target.set_physics_process(false)
	target.position = Vector3(3.0, 0.0, 0.0)
	var audio = lab._combat_audio
	AudioServer.add_bus()
	var monitor := AudioServer.bus_count - 1
	AudioServer.set_bus_name(monitor, "ProjectileContactMonitor")
	var capture := AudioEffectCapture.new()
	AudioServer.add_bus_effect(monitor, capture)
	var flying := Node3D.new()
	lab.add_child(flying)
	flying.position = Vector3(-2.0, 1.0, 0.0)
	var older_flights: Array[Node3D] = [flying]
	for i in 2:
		var older := Node3D.new()
		lab.add_child(older)
		older.position = flying.position + Vector3.BACK * float(i + 1)
		older_flights.append(older)
	for is_bow in [false, true]:
		for fixture: String in ["target", "wall", "muzzle", "mute", "saturated_target", "saturated_wall",
				"protected_target", "full_flight_target"]:
			lab._select_weapon(lab.Weapon.BOW if is_bow else lab.Weapon.CROSS_POLLINATOR)
			lab._set_combat_audio(true)
			audio.reset()
			target.set("health", 100)
			var hits: Array[Dictionary] = []
			var ended: Array[Node3D] = []
			var weapon = lab._bow if is_bow else lab._crossbow
			var record_hit := func(hit: Dictionary, _direction: Vector3, _serial: int): hits.append(hit)
			var record_end := func(bolt: Node3D): ended.append(bolt)
			weapon.bolt_impact.connect(record_hit)
			weapon.bolt_ended.connect(record_end)
			for tick in 3:
				await physics_frame
			var full_flight := fixture == "full_flight_target"
			var protected_contact := fixture == "protected_target" or full_flight
			var hits_target := fixture in ["target", "saturated_target"] or protected_contact
			var saturated := fixture.begins_with("saturated_")
			var blocked_at_launch := fixture == "muzzle"
			var cue: StringName = (&"bow_hit_target" if hits_target else &"bow_hit_stone") if is_bow else &"crossbow_hit"
			audio._next_choice[cue] = 0
			var clearance := Vector3(0.0, 1.1, 2.4 if blocked_at_launch else 0.0)
			var origin := clearance + Vector3.BACK * 0.6 if blocked_at_launch else clearance
			var direction := Vector3.RIGHT if hits_target else Vector3.BACK
			var sample_time: float = lab.player.effects.clock
			var fired: bool = weapon.fire_arrow(origin, direction, 1500, clearance, true, sample_time) if is_bow \
				else weapon.fire(origin, direction, 1500, clearance, sample_time)
			for tick in 18:
				if not hits.is_empty():
					break
				await physics_frame
			var label := "%s %s" % [weapon.name, fixture]
			var expected: Node3D = target if hits_target else wall
			check(fired and hits.size() == 1 and hits[0].collider == expected
				and weapon._pending_impacts.size() == 1, "The %s impact is simulated before it is shown" % label)
			if hits_target:
				check(target.get("health") < 100, "The %s impact already applies damage" % label)
			var before: int = audio._next_choice.get(cue, 0)
			check(before == 0 and ended.is_empty() and audio._reaction_hurts.points.is_empty(),
				"The %s impact cue, reaction and flight end await presentation" % label)
			if fixture == "wall":
				lab._select_weapon(lab.Weapon.SABRE)
			elif fixture == "mute":
				lab._set_combat_audio(false)
				lab._set_combat_audio(true)
			# Let the interpolation clock cross the contact before presenting it.
			await physics_frame
			var ongoing_flight: AudioStreamPlayer3D
			if protected_contact:
				var flight_group := &"bow_charged_flight" if is_bow else &"crossbow_flight"
				audio.start_projectile_flight(flying, flight_group)
				if full_flight:
					for older in older_flights.slice(1):
						audio.start_projectile_flight(older, flight_group)
					check(audio._flight_targets.size() == audio.VOICES_PER_POOL,
						"The %s fixture occupies all flight voices" % label)
				ongoing_flight = audio._flight_targets.find_key(flying)
				check(ongoing_flight != null and ongoing_flight.playing, "The %s fixture has an older projectile in flight" % label)
				for i in audio.VOICES_PER_POOL:
					audio.play_weapon_contact(clearance, &"sword_hit")
				check(audio._voice_groups.slice(0, audio.VOICES_PER_POOL).count(&"sword_hit") == audio.VOICES_PER_POOL,
					"The %s fixture fills all weapon voices with protected onsets" % label)
			if saturated:
				for i in audio.VOICES_PER_POOL:
					audio.crossbow_switched(true, Vector3.FORWARD)
				check(audio._voice_groups.count(&"crossbow_equip") == audio.VOICES_PER_POOL,
					"The %s fixture fills all weapon voices with ordinary cues" % label)
			weapon.present_projectiles(INF)
			var expected_choice := int(fixture not in ["mute", "saturated_wall"])
			var after: int = audio._next_choice.get(cue, 0)
			weapon.present_projectiles(INF)
			check(after == expected_choice and audio._next_choice.get(cue, 0) == after
				and ended.size() == int(not blocked_at_launch)
				and audio._reaction_hurts.points.size() == int(hits_target)
				and weapon._pending_impacts.is_empty(),
				"The %s presentation submits each live cue once and ends the flight" % label)
			print("TIMED_PROJECTILE_AUDIO ", label, " before=", before, " shown=", after,
				" reactions=", audio._reaction_hurts.points.size(), " flight_ends=", ended.size())
			if hits_target:
				var slot: int = audio._voice_groups.find(cue)
				check(slot >= 0, "The %s impact claims a mixer voice" % label)
				if slot >= 0:
					var voice: AudioStreamPlayer3D = audio._voices[slot]
					var stream := voice.stream
					var point := voice.global_position
					if protected_contact:
						var pool_start: int = (audio.STEP_POOL if full_flight else audio.FLIGHT_POOL) * audio.VOICES_PER_POOL
						check(slot >= pool_start and slot < pool_start + audio.VOICES_PER_POOL
							and audio._voice_groups.slice(0, audio.VOICES_PER_POOL).count(&"sword_hit") == audio.VOICES_PER_POOL
							and ongoing_flight != null and ongoing_flight.playing
							and voice.bus == audio._output_bus(lab._lab_audio_mix.Layer.WEAPON),
							"The %s keeps every protected onset and uses the spare voice on the weapon bus" % label)
						audio.play_weapon_contact(clearance, &"hit")
						check(audio._voice_groups.count(&"hit") == 0, "Only one confirmed hit can borrow a voice")
						for older in older_flights:
							audio.stop_projectile_flight(older)
						check(voice.playing and voice.stream == stream,
							"Ending the older flight leaves the confirmed impact at its own contact")
					if saturated:
						audio.weapon_contact(point, 1501)
						audio.weapon_contact(point, 1502)
						check(voice.playing and voice.stream == stream
							and audio._voice_groups.count(&"crossbow_equip") == 0,
							"The %s keeps its onset alongside launch and melee contact" % label)
					var menu := lab.get_node("HUD/Weapon") as OptionButton
					menu.select(lab.Weapon.SABRE)
					menu.item_selected.emit(lab.Weapon.SABRE)
					check(lab._equipped_weapon == lab.Weapon.SABRE and voice.playing
						and voice.stream == stream and voice.global_position == point
						and audio._next_choice[cue] == after,
						"The %s impact keeps playing from the original contact after an equipment change" % label)
					if saturated or protected_contact:
						var old_bus := voice.bus
						voice.bus = AudioServer.get_bus_name(monitor)
						capture.clear_buffer()
						var peak := 0.0
						var deadline := Time.get_ticks_msec() + 500
						while peak <= 0.001 and Time.get_ticks_msec() < deadline:
							await process_frame
							for frame in capture.get_buffer(capture.get_frames_available()):
								peak = maxf(peak, maxf(absf(frame.x), absf(frame.y)))
						voice.bus = old_bus
						check(peak > 0.001 and peak < 0.95, "The %s reaches the isolated Dummy mix" % label)
						print("PROJECTILE_CONTACT_PCM ", label, " peak=", peak)
						if protected_contact:
							var tail_deadline := Time.get_ticks_msec() + 500
							while voice.playing and voice.get_playback_position() < audio.WEAPON_ONSET_SECONDS \
									and Time.get_ticks_msec() < tail_deadline:
								await process_frame
							check(voice.playing and voice.get_playback_position() >= audio.WEAPON_ONSET_SECONDS,
								"The %s reaches a replaceable tail" % label)
							for i in audio.VOICES_PER_POOL:
								audio._voices[i].stop()
							for i in audio.VOICES_PER_POOL:
								audio.play_weapon_contact(point, &"sword_hit")
							audio.play_weapon_contact(point, &"hit")
							check(voice.playing and voice.stream in audio._groups[&"hit"],
								"A new confirmed contact can reuse the borrowed voice after its onset")
						lab._set_combat_audio(false)
						check(not voice.playing and voice.stream == null, "Muting still stops the retained %s impact" % label)
						if full_flight:
							check(voice.bus == audio._output_bus(lab._lab_audio_mix.Layer.ZOMBIE),
								"Stopping a borrowed step voice restores its original bus")
			weapon.bolt_impact.disconnect(record_hit)
			weapon.bolt_ended.disconnect(record_end)
			weapon.reset()
	AudioServer.remove_bus(monitor)
	lab.free()
	# Dummy drains stopped playbacks on wall time, including at a fixed simulation FPS.
	var drain_until := Time.get_ticks_msec() + 140
	while Time.get_ticks_msec() < drain_until:
		await process_frame

func check_timed_melee_contact_audio() -> void:
	for fixture: String in ["normal", "switch", "mute", "reset"]:
		var lab := preload("res://scenes/dev/MechanicLab.tscn").instantiate()
		root.add_child(lab)
		current_scene = lab
		for i in 14:
			await physics_frame
		lab._select_weapon(lab.Weapon.SWORD)
		lab._set_combat_audio(true)
		var audio = lab._combat_audio
		audio.reset()
		var zombies := lab.get_node("Zombies")
		for i in 4:
			assert(zombies.spawn(lab.player, Basis.IDENTITY, lab.get_node("CombatEffects"), false, i % 2 == 1))
			var zombie = zombies.get_child(i)
			zombie.set_physics_process(false)
			zombie.global_position = Vector3(0.0 if i == 0 else float(i - 2) * 0.55, 0.0, 1.2 + i * 0.27)
			zombie.health = 8 if i == 0 else 100
		for i in 8:
			await physics_frame
		lab.set_process(false)
		push_melee_attack(true)
		for i in 2:
			await physics_frame
		push_melee_attack(false)
		for i in 48:
			await physics_frame
			if not lab._pending_melee_feedback.is_empty():
				break
		var pending: Array = lab._pending_melee_feedback
		check(pending.size() == 4, fixture + " waits for the four visuals")
		if pending.is_empty():
			lab.free()
			continue
		var ready: float = pending[0].time
		var committed: Array = []
		for zombie in zombies.get_children():
			committed.append(zombie.health)
		var before := [int(audio._next_choice.get(&"sword_hit", 0)),
			audio._reaction_hurts.points.size(), audio._reaction_deaths.points.size()]
		check(before == [0, 0, 0], fixture + " waits for weapon audio and both reaction layers")
		check(committed == [0, 96, 96, 96], fixture + " applies the direct hit and three splash hits in physics")
		lab._present_melee_feedback(ready - 0.0001)
		check(lab._pending_melee_feedback.size() == 4, fixture + " presents no cue before its timestamp")
		if fixture == "switch":
			for i in 60:
				if not lab.player.combo.active():
					break
				await physics_frame
			lab._select_weapon(lab.Weapon.SABRE)
			check(lab._equipped_weapon == lab.Weapon.SABRE, "The real picker switches weapons during the delayed presentation")
		elif fixture == "mute":
			lab._set_combat_audio(false)
			lab._set_combat_audio(true)
		elif fixture == "reset":
			lab.reset_player()
		lab._present_melee_feedback(ready)
		var after := [int(audio._next_choice.get(&"sword_hit", 0)),
			audio._reaction_hurts.points.size(), audio._reaction_deaths.points.size()]
		var expected: Array = [0, 0, 0] if fixture in ["mute", "reset"] else [1, 3, 1]
		check(after == expected and audio._next_choice.get(&"hit", 0) == 0,
			fixture + " routes audio exactly once with the original weapon")
		lab._present_melee_feedback(ready + 1.0)
		check(audio._next_choice.get(&"sword_hit", 0) == expected[0] and audio._reaction_hurts.points.size() == expected[1],
			fixture + " cannot submit the same contact again")
		print("MELEE_PRESENT_TEST ", fixture, " damage=", committed, " before=", before, " shown=", after)
		lab.free()
		await process_frame
	await create_timer(0.14).timeout

func check_melee_swings_follow_presentation(weapon: int, discard := false) -> void:
	var lab := preload("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	for i in 14:
		await physics_frame
	lab._set_combat_audio(true)
	lab._select_weapon(weapon)
	check(lab._equipped_weapon == weapon, "The swing timing fixture equips its weapon")
	var player = lab.player
	var audio: COMBAT_AUDIO = lab._combat_audio
	var reference = player.reference_audio
	var group := &"gauntlet_swing_0"
	var gauntlet := weapon == LAB_SCRIPT.Weapon.GAUNTLETS
	var dispatched := func() -> int:
		return audio._next_choice.get(group, 0) if gauntlet else reference.played_count
	var before: int = dispatched.call()
	var accepted: Array[int] = []
	var expected_onsets: Array[float] = []
	player.attack_accepted_timed.connect(func(_index: int, _clip: String, serial: int, at: float):
		accepted.append(serial)
		if gauntlet:
			expected_onsets.append(at)
		else:
			for sample: Dictionary in reference.pending:
				if sample.serial == serial:
					expected_onsets.append(sample.at))
	lab.set_process(false)
	player.set_process(false)
	push_melee_attack(true)
	await physics_frame
	push_melee_attack(false)
	for i in 22:
		await physics_frame
	check(accepted.size() == 1, "One E tap accepts a single swing with the presentation held")
	check(dispatched.call() == before, "Weapon %d waits for the displayed swing pose" % weapon)
	check(expected_onsets.size() == 1 and lab._pending_attack_audio.size() == 1
		and absf(float(lab._pending_attack_audio.front().time) - expected_onsets[0]) <= 0.000001,
		"Weapon %d retains its precise substep and sample timing" % weapon)
	if discard:
		lab._set_combat_audio(false)
		lab._set_combat_audio(true)
	lab.set_process(true)
	player.set_process(true)
	for i in 4:
		await process_frame
	check(dispatched.call() == before + (0 if discard else 1),
		"Weapon %d plays one displayed cue, or none if audio was muted" % weapon)
	lab._set_combat_audio(false)
	lab.free()
	await process_frame


func check_timed_melee_swings() -> void:
	for weapon in [LAB_SCRIPT.Weapon.SABRE, LAB_SCRIPT.Weapon.SWORD,
			LAB_SCRIPT.Weapon.CURVED_GREATSWORD, LAB_SCRIPT.Weapon.GAUNTLETS]:
		await check_melee_swings_follow_presentation(weapon)
	await check_melee_swings_follow_presentation(LAB_SCRIPT.Weapon.SABRE, true)
	await check_melee_swings_follow_presentation(LAB_SCRIPT.Weapon.GAUNTLETS, true)
	var drain_until := Time.get_ticks_msec() + 140
	while Time.get_ticks_msec() < drain_until:
		await process_frame


func check_melee_contact_survives_weapon_switch() -> void:
	var lab := preload("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	for i in 14:
		await physics_frame
	lab._set_combat_audio(true)
	var audio: COMBAT_AUDIO = lab._combat_audio
	audio.reset()
	var zombies := lab.get_node("Zombies")
	var spawned: bool = zombies.spawn(lab.player, Basis.IDENTITY, lab.get_node("CombatEffects"), false, false)
	check(spawned, "The melee tail fixture spawns a target")
	if not spawned:
		lab.free()
		return
	var target := zombies.get_child(0) as CharacterBody3D
	target.set_physics_process(false)
	target.global_position = lab.player.global_position + Vector3.BACK * 1.26
	target.set("health", 100)
	lab.set_process(false)
	push_melee_attack(true)
	await physics_frame
	push_melee_attack(false)
	for i in Engine.physics_ticks_per_second * 2:
		await physics_frame
		if not lab.player.combo.active():
			break
	check(target.get("health") == 88 and not lab.player.combo.active(),
		"A Sabre hit resolves and the weapon picker is available after recovery")
	lab._present_melee_feedback(INF)
	var hit_slot := audio._voice_groups.find(&"hit")
	check(hit_slot >= 0, "The confirmed melee contact starts a spatial voice")
	if hit_slot >= 0:
		var voice: AudioStreamPlayer3D = audio._voices[hit_slot]
		var stream := voice.stream
		var playback := voice.get_stream_playback()
		var point := voice.global_position
		var count: int = audio._next_choice.get(&"hit", 0)
		var menu := lab.get_node("HUD/Weapon") as OptionButton
		menu.select(lab.Weapon.SWORD)
		menu.item_selected.emit(lab.Weapon.SWORD)
		check(lab._equipped_weapon == lab.Weapon.SWORD and voice.playing and voice.stream == stream
			and voice.get_stream_playback() == playback and voice.global_position == point
			and audio._next_choice.get(&"hit", 0) == count,
			"The Sabre contact continues at the hit point through the Sword switch")
		check(audio._voice_groups.has(&"sabre_unequip") and audio._voice_groups.has(&"sword_equip"),
			"The remaining weapon voices play both equipment cues")
		lab._set_combat_audio(false)
		check(not voice.playing and voice.stream == null, "Muting stops the retained melee contact")
	lab.free()
	var drain_until := Time.get_ticks_msec() + 140
	while Time.get_ticks_msec() < drain_until:
		await process_frame


func check_dive_contact_audio_position() -> void:
	for placements: Array in [
		[Vector3(2.25, 0.0, 1.6), Vector3(-0.4, 0.0, 1.65), Vector3(-0.95, 0.0, 2.1)],
		[Vector3(-0.95, 0.0, 2.1), Vector3(-0.4, 0.0, 1.65), Vector3(2.25, 0.0, 1.6)],
		[Vector3(2.4, 0.0, 1.5), Vector3(-1.65, 0.0, 1.5)],
	]:
		var lab := preload("res://scenes/dev/MechanicLab.tscn").instantiate()
		root.add_child(lab)
		current_scene = lab
		for i in 16:
			await physics_frame
		lab._set_combat_audio(true)
		var audio = lab._combat_audio
		audio.reset()
		var zombies := lab.get_node("Zombies")
		for i in placements.size():
			assert(zombies.spawn(lab.player, Basis.IDENTITY, lab.get_node("CombatEffects"), false, i == 1))
			var zombie := zombies.get_child(i) as CharacterBody3D
			zombie.set_physics_process(false)
			zombie.global_position = placements[i]
			zombie.set("health", 48)
		for i in 6:
			await physics_frame
		lab.set_process(false)
		assert(lab.player.drop_for_lab(5.0))
		for i in 6:
			await physics_frame
		push_melee_attack(true)
		for i in 2:
			await physics_frame
		push_melee_attack(false)
		for i in 120:
			await physics_frame
			if not lab._pending_melee_feedback.is_empty():
				break
		var pending: Array = lab._pending_melee_feedback
		check(pending.size() == placements.size(), "The diving strike queues every contact for presentation")
		if pending.size() != placements.size():
			lab.free()
			continue
		var ready: float = pending[0].time
		var point: Vector3 = pending[1].audio_point
		check(pending[1].splash == (placements.size() == 2) and audio._next_choice.get(&"hit", 0) == 0,
			"The dive keeps a single weapon cue pending while damage distinguishes direct and splash hits")
		lab._present_melee_feedback(ready)
		var slot: int = audio._voice_groups.find(&"hit")
		check(slot >= 0 and audio._voices[slot].global_position.is_equal_approx(point),
			"The dive's weapon cue comes from the contact nearest its landing center")
		lab._present_melee_feedback(ready + 1.0)
		check(audio._next_choice.get(&"hit", 0) == 1 and audio._reaction_hurts.points.size() == placements.size(),
			"The dive submits one weapon onset and the individual reactions once")
		lab._set_combat_audio(false)
		lab.free()
		await process_frame
	await create_timer(0.14).timeout

func check_queued_zombie_telegraph(baby: bool, outcome: String) -> void:
	var lab := preload("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	for frame in 20:
		await physics_frame
	lab._select_weapon(lab.Weapon.SWORD)
	lab._set_combat_audio(true)
	var group := lab.get_node("Zombies")
	group.set_actions_stuff_animation(true)
	var audio: COMBAT_AUDIO = lab._combat_audio
	var player: CharacterBody3D = lab.player
	if not group.spawn(player, Basis.IDENTITY, lab.get_node("CombatEffects"), false, baby):
		check(false, "The queued telegraph fixture spawns its zombie")
		lab.free()
		return
	var zombie := group.get_child(0) as ZOMBIE
	var forward: Vector3 = lab.player.visual.global_basis.z
	zombie.global_position = player.global_position + forward * (1.15 if baby else 1.45)
	zombie.look_at(player.global_position, Vector3.UP, true)
	zombie.reset_physics_interpolation()
	if outcome in ["killed", "confirmed"]:
		zombie.health = 1
	elif outcome == "staggered":
		zombie._poise = 0.001
	var trace := {"windup": false, "enemy_hits": 0, "sword_hits": 0}
	zombie.melee_audio.connect(func(_point: Vector3, contact: bool) -> void:
		if contact:
			trace.enemy_hits += 1
		elif not trace.windup:
			trace.windup = true
			lab.set_process(false))
	group.sabre_contact.connect(func(_point: Vector3, _direction: Vector3, _clip: String,
			_index: int, _serial: int, _dead: bool) -> void:
		trace.sword_hits += 1)
	for frame in 120:
		await physics_frame
		if trace.windup:
			break
	var label := "%s %s" % ["Baby" if baby else "Adult", outcome]
	check(trace.windup and audio._attack_windups.points.size() == 1, label + " queues a real telegraph")
	if outcome == "confirmed":
		for frame in 90:
			await physics_frame
			if trace.enemy_hits > 0:
				break
	if outcome != "continues":
		push_melee_attack(true)
		for frame in 30:
			await physics_frame
			if trace.sword_hits > 0:
				break
		push_melee_attack(false)
		var alive := zombie.health > 0
		var staggered := zombie._living_state(zombie.animation.current_animation) == ZOMBIE.STAGGER
		check(trace.sword_hits == 1 and (alive and staggered if outcome == "staggered" else not alive),
			label + " is interrupted by the real Sword hit")
	check(trace.enemy_hits == (1 if outcome == "confirmed" else 0), label + " keeps its expected attack contact")
	for frame in 4:
		await physics_frame
	await process_frame
	var pressure := outcome == "killed" and not baby
	if pressure:
		for i in COMBAT_AUDIO.VOICES_PER_POOL:
			var ear := audio.zombie_listener.global_position
			group.baby_attack_audio.emit(ear + Vector3.RIGHT * (2.5 + i), false)
	lab._process(0.0)
	if pressure:
		check(audio._voice_groups.count(&"baby_windup") == COMBAT_AUDIO.VOICES_PER_POOL,
			"A cancelled nearby telegraph leaves room for all three eligible warning voices")
	var windup := &"baby_windup" if baby else &"zombie_windup"
	var contact := &"baby_hit" if baby else &"zombie_hit"
	check(audio._voice_groups.has(windup) == (outcome == "continues"),
		label + " plays a queued telegraph only while the attack is still valid")
	check(audio._voice_groups.has(contact) == (outcome == "confirmed"),
		label + " keeps an already confirmed impact cue")
	if outcome in ["killed", "confirmed"]:
		check(audio._voice_groups.has(&"baby_death" if baby else &"death"), label + " retains the death sound")
	lab._set_combat_audio(false)
	lab.free()
	# The Dummy mixer uses wall time even when rendering has a fixed delta.
	var drain_until := Time.get_ticks_msec() + 140
	while Time.get_ticks_msec() < drain_until:
		await process_frame


func check_queued_zombie_telegraphs() -> void:
	await check_queued_zombie_telegraph(false, "continues")
	await check_queued_zombie_telegraph(false, "killed")
	await check_queued_zombie_telegraph(true, "killed")
	await check_queued_zombie_telegraph(false, "staggered")
	await check_queued_zombie_telegraph(true, "confirmed")


func check_dispatched_zombie_warning(baby: bool, interrupt: bool) -> void:
	var lab := preload("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	lab._set_combat_audio(true)
	var audio: COMBAT_AUDIO = lab._combat_audio
	var group := lab.get_node("Zombies")
	group.set_actions_stuff_animation(true)
	var player: CharacterBody3D = lab.player
	var spawned: bool = group.spawn(player, Basis.IDENTITY, lab.get_node("CombatEffects"), false, baby)
	check(spawned, "The spatial warning fixture spawns its zombie")
	if not spawned:
		lab.free()
		return
	var zombie := group.get_child(0) as ZOMBIE
	var forward: Vector3 = lab.player.visual.global_basis.z
	zombie.global_position = player.global_position + forward * (1.15 if baby else 1.45)
	zombie.look_at(player.global_position, Vector3.UP, true)
	zombie.reset_physics_interpolation()
	zombie.health = 1
	var windup := {"began": false}
	zombie.melee_audio.connect(func(_point: Vector3, contact: bool) -> void:
		if not contact and not windup.began:
			windup.began = true
			lab.set_process(false))
	var bus := AudioServer.bus_count
	var monitor := &"PendingWindupProbe"
	AudioServer.add_bus()
	AudioServer.set_bus_name(bus, monitor)
	var capture := AudioEffectCapture.new()
	AudioServer.add_bus_effect(bus, capture)
	for slot in COMBAT_AUDIO.VOICES_PER_POOL:
		audio._voices[COMBAT_AUDIO.ATTACK_POOL * COMBAT_AUDIO.VOICES_PER_POOL + slot].bus = monitor
	for tick in 160:
		await process_frame
		if windup.began:
			break
	var label := "%s %s" % ["Baby" if baby else "Adult", "cancelled" if interrupt else "continuing"]
	check(windup.began and audio._attack_windups.points.size() == 1, label + " queues a real warning")
	capture.clear_buffer()
	var submitted := Engine.get_physics_frames()
	audio.flush_zombie_combat_cues()
	var warning := &"baby_windup" if baby else &"zombie_windup"
	check(audio._voice_groups.has(warning), label + " has a voice reserved before the physics dispatch")
	var struck := {"tick": -1}
	if interrupt:
		var contact := BeforeAudioDispatch.new()
		contact.process_physics_priority = -1
		contact.hit = func() -> void:
			struck.tick = Engine.get_physics_frames()
			group._apply_contact(zombie, zombie.combat_center(), "Attack3", 2, 190,
				group.SABRE_STRIKES[2], Vector3.RIGHT, false, player.global_position)
		lab.add_child(contact)
	var deadline := Time.get_ticks_msec() + 190
	while Time.get_ticks_msec() < deadline:
		await process_frame
	var frames := capture.get_buffer(capture.get_frames_available())
	var peak := 0.0
	for sample in frames:
		peak = maxf(peak, maxf(absf(sample.x), absf(sample.y)))
	check(frames.size() >= 3000, label + " captures real mixer buffers")
	if interrupt:
		check(zombie.health == 0 and struck.tick == submitted + 1, label + " dies on the dispatch tick")
		check(peak <= 0.000001, label + " warning never reaches the mixer")
		check(not audio._voice_groups.has(warning), label + " releases the reserved voice")
	else:
		check(peak >= 0.001 and peak < 0.9, label + " warning plays normally")
	print("DISPATCHED_WARNING_SAMPLE case=", label, " frames=", frames.size(), " peak=", peak)
	lab._set_combat_audio(false)
	AudioServer.remove_bus(bus)
	lab.free()


func run() -> void:
	if "--base-audio-worker" in OS.get_cmdline_user_args():
		await check_base_audio_worker()
		print("BASE_WORKER checks=", checks, " failures=", failures)
		quit(int(not failures.is_empty()))
		return
	if "--surface-onset-budget" in OS.get_cmdline_user_args():
		var camera := Camera3D.new()
		root.add_child(camera)
		camera.make_current()
		var audio := COMBAT_AUDIO.new()
		root.add_child(audio)
		AudioServer.add_bus()
		var bus := AudioServer.bus_count - 1
		var capture := AudioEffectCapture.new()
		AudioServer.add_bus_effect(bus, capture)
		await check_overlapping_heavy_landings(audio, bus, capture)
		audio.free()
		camera.free()
		# Match the full suite's teardown so the audio thread can release Ogg playbacks.
		await create_timer(0.12).timeout
		AudioServer.remove_bus(bus)
		print("SURFACE_ONSET_BUDGET checks=", checks, " failures=", failures)
		quit(int(not failures.is_empty()))
		return
	if "--dispatched-zombie-warning" in OS.get_cmdline_user_args():
		await check_dispatched_zombie_warning(false, true)
		await check_dispatched_zombie_warning(true, true)
		await check_dispatched_zombie_warning(false, false)
		await create_timer(0.12).timeout
		print("DISPATCHED_ZOMBIE_WARNING checks=", checks, " failures=", failures)
		quit(int(not failures.is_empty()))
		return
	if "--timed-melee-swing" in OS.get_cmdline_user_args():
		await check_timed_melee_swings()
		print("MELEE_SWING_PRESENTATION checks=", checks, " failures=", failures)
		quit(int(not failures.is_empty()))
		return
	if "--melee-contact-switch" in OS.get_cmdline_user_args():
		await check_melee_contact_survives_weapon_switch()
		print("MELEE_CONTACT_SWITCH checks=", checks, " failures=", failures)
		quit(int(not failures.is_empty()))
		return
	if "--timed-projectile-launch" in OS.get_cmdline_user_args():
		await check_timed_projectile_launch_audio()
		print("TIMED_LAUNCH_AUDIO_TEST failures=", failures)
		quit(int(not failures.is_empty()))
		return
	if "--timed-melee-contact" in OS.get_cmdline_user_args():
		await check_timed_melee_contact_audio()
		await check_dive_contact_audio_position()
		print("TIMED_MELEE_AUDIO_TEST failures=", failures)
		quit(int(not failures.is_empty()))
		return
	if "--queued-zombie-telegraphs" in OS.get_cmdline_user_args():
		await check_queued_zombie_telegraphs()
		print("QUEUED_ZOMBIE_TELEGRAPHS checks=", checks, " failures=", failures)
		quit(int(not failures.is_empty()))
		return
	if "--timed-projectile-impact" in OS.get_cmdline_user_args():
		await check_timed_projectile_impact_audio()
		print("TIMED_PROJECTILE_AUDIO_TEST failures=", failures)
		quit(int(not failures.is_empty()))
		return
	if "--local-melee-hits" in OS.get_cmdline_user_args():
		AudioServer.add_bus()
		var index := AudioServer.bus_count - 1
		AudioServer.set_bus_name(index, "LocalMeleeHitMonitor")
		var hit_capture := AudioEffectCapture.new()
		AudioServer.add_bus_effect(index, hit_capture)
		await check_local_melee_hit_audio(index, hit_capture)
		AudioServer.remove_bus(index)
		print("LOCAL_MELEE_HIT_AUDIO failures=", failures)
		quit(int(not failures.is_empty()))
		return
	if "--bow-impact" in OS.get_cmdline_user_args():
		AudioServer.add_bus()
		var index := AudioServer.bus_count - 1
		AudioServer.set_bus_name(index, "BowImpactMonitor")
		var bow_capture := AudioEffectCapture.new()
		AudioServer.add_bus_effect(index, bow_capture)
		await check_bow_impact_audio(index, bow_capture)
		AudioServer.remove_bus(index)
		print("BOW_IMPACT_AUDIO failures=", failures)
		quit(int(not failures.is_empty()))
		return

	if "--tool-montage-audio" in OS.get_cmdline_user_args():
		await check_tool_montage_audio()
		print("MECHANIC_LAB_TOOL_AUDIO checks=", checks, " failures=", failures)
		quit(int(not failures.is_empty()))
		return
	if "--special-weapon-preparation" in OS.get_cmdline_user_args():
		await check_special_weapon_preparation()
		print("MECHANIC_LAB_SPECIAL_AUDIO checks=", checks, " failures=", failures)
		quit(int(not failures.is_empty()))
		return
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.make_current()
	var audio := COMBAT_AUDIO.new()
	root.add_child(audio)
	AudioServer.set_bus_mute(0, true)
	audio.set_enabled(true, Vector3.ZERO)
	check(not AudioServer.is_bus_mute(0), "Audio toggle enables playback")
	var expected := {&"hit": 5, &"hurt": 2, &"death": 3, &"slam": 3, &"slam_grass": 6,
		&"zombie_windup": 4, &"zombie_hit": 4}
	for group in expected:
		check(audio._groups.get(group, []).size() == expected[group],
			"All pinned MD2 variants decode for " + str(group))
	if "--require-combat-pcm" in OS.get_cmdline_user_args():
		var pcm_counts := {&"curved_hit": 3, &"hurt": 2, &"death": 3, &"zombie_windup": 4,
			&"zombie_hit": 4, &"zombie_step": 5}
		for group: StringName in pcm_counts:
			var takes: Array = audio._groups.get(group, [])
			check(takes.size() == pcm_counts[group] and takes.all(func(take): return take is AudioStreamWAV),
				"The real combat sound bank selects verified PCM for every %s take" % group)
	var original_frame_counts := {&"hurt": [36190, 35207], &"death": [76726, 73653, 58933],
		&"zombie_hit": [13399, 17213, 16869, 31411], &"zombie_windup": [33284, 31863, 35019, 25437],
		&"zombie_step": [35323, 34743, 23958, 17823, 25051]}
	for group in original_frame_counts:
		var decoded: Array = audio._groups.get(group, [])
		check(decoded.map(func(sample): return roundi(sample.get_length() * 48000.0)) == original_frame_counts[group],
			"Ordinary zombie %s loads the takes that match the original event durations" % group)
	audio.reset()
	audio.contact(Vector3.FORWARD * 2.0, 7, false)
	var hit_voice: AudioStreamPlayer3D
	for voice in audio._voices:
		if voice.stream in audio._groups.get(&"hit", []):
			hit_voice = voice
			break
	check(hit_voice != null, "First contact plays the Sabre hit")
	if hit_voice == null:
		quit(1)
		return
	var hit: AudioStream = hit_voice.stream
	for i in 12:
		audio.contact(Vector3.FORWARD * 2.0, 7, i % 2 == 0)
	check(hit_voice.stream == hit and hit_voice.playing, "Reaction burst never steals the current Sabre hit")
	audio.set_enabled(false, Vector3.ZERO)
	check(AudioServer.is_bus_mute(0) and not audio._voices.any(func(v): return v.playing or v.stream != null),
		"Audio toggle stops all voices and restores the project mute")

	AudioServer.add_bus()
	var bus := AudioServer.bus_count - 1
	AudioServer.set_bus_name(bus, &"MechanicLabAudioTest")
	var capture := AudioEffectCapture.new()
	capture.buffer_length = 1.0
	AudioServer.add_bus_effect(bus, capture)
	hit_voice.bus = &"MechanicLabAudioTest"
	hit_voice.global_position = Vector3.FORWARD * 4.0
	hit_voice.stream = tone()
	hit_voice.volume_db = -11.0
	hit_voice.max_db = -11.0
	var configured_db := hit_voice.attenuation_filter_db
	var configured_cutoff := hit_voice.attenuation_filter_cutoff_hz
	hit_voice.attenuation_filter_db = -24.0
	hit_voice.attenuation_filter_cutoff_hz = 5000.0
	var previous := await capture_ratio(hit_voice, capture)
	hit_voice.attenuation_filter_db = configured_db
	hit_voice.attenuation_filter_cutoff_hz = configured_cutoff
	var revised := await capture_ratio(hit_voice, capture)
	check(previous > 0.0 and revised > previous * 2.0 and revised > 0.90,
		"Combat voice preserves the 8 kHz test tone relative to 1 kHz")
	hit_voice.stream = null
	audio.set_enabled(true, Vector3.FORWARD * 2.0)
	audio.reset()
	for voice in audio._voices:
		voice.bus = &"MechanicLabAudioTest"
	audio.slam_landed(Vector3.FORWARD * 2.0)
	check(audio._next_choice.get(&"slam_grass", 0) == 1 and audio._next_choice.get(&"slam", 0) == 0,
		"Sabre landing selects the grass debris and no Sword-only layer")
	audio.reset()
	audio.sword_equipped = true
	capture.clear_buffer()
	audio.slam_landed(Vector3.FORWARD * 2.0)
	audio.contact(Vector3.FORWARD * 2.0, 8, false)
	audio.contact(Vector3.FORWARD * 2.0, 8, true)
	check(audio._next_choice.get(&"slam_grass", 0) == 2 and audio._next_choice.get(&"slam", 0) == 1,
		"Sword landing layers grass and Sword impact while hitting enemies")
	await create_timer(0.65).timeout
	var peak := 0.0
	for frame in capture.get_buffer(capture.get_frames_available()):
		peak = maxf(peak, maxf(absf(frame.x), absf(frame.y)))
	check(peak > 0.01 and peak < 0.9, "Simultaneous MD2 impact, slam and reactions have mix headroom")
	await check_crossbow_fire_under_impact_burst(audio, bus, capture)
	await check_weapon_onsets_under_mixed_impacts(audio, bus, capture)
	await check_weapon_swing_onset(audio, bus, capture)
	await check_overlapping_heavy_landings(audio, bus, capture)
	await check_melee_tool_variants(audio, bus, capture)
	check_heavy_landing_weapon_priority(audio)
	audio.set_enabled(false, Vector3.ZERO)
	await create_timer(0.08).timeout
	await check_bow_fire_during_crossbow_impacts(bus, capture)
	await check_bow_impact_audio(bus, capture)
	await check_timed_projectile_impact_audio()
	await check_timed_projectile_launch_audio()
	await check_timed_melee_contact_audio()
	await check_timed_melee_swings()
	await check_melee_contact_survives_weapon_switch()
	await check_dive_contact_audio_position()
	await check_local_melee_hit_audio(bus, capture)
	await check_equipped_weapon_previews(bus, capture)
	await check_local_hurt(bus, capture)
	await check_movement_audio(bus, capture)
	await check_movement_audio_manifest_fallback()
	await check_movement_audio_partial_bundle()
	await check_landing_voice_under_step_burst(bus, capture)
	await check_run_step_after_landing(bus, capture)
	await check_base_audio_worker()
	await check_first_enable_after_preparation()
	await check_first_melee_switch_preparation()
	await check_tool_montage_audio()
	await check_special_weapon_preparation()
	await check_sabre_debris_audio(bus, capture)
	await check_sabre_crowd_audio(bus, capture)
	await check_zombie_steps(bus, capture)
	await check_queued_zombie_telegraphs()
	await check_zombie_attack_overflow(bus, capture)
	await check_zombie_idle_audio(bus, capture)
	await check_baby_zombie_reactions(bus, capture)
	await check_baby_zombie_swing(bus, capture)
	print("MECHANIC_LAB_AUDIO ", JSON.stringify({"checks": checks, "failures": failures,
		"old_high_low_power_ratio": previous, "new_high_low_power_ratio": revised, "source_mix_peak": peak}))
	AudioServer.remove_bus_effect(bus, 0)
	audio.queue_free()
	camera.queue_free()
	# Let the mixer release stopped streams before dropping the temporary bus.
	await create_timer(0.12).timeout
	AudioServer.remove_bus(bus)
	quit(0 if failures.is_empty() else 1)


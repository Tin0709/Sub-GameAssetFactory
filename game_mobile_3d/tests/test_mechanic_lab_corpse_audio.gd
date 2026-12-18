extends SceneTree

const LAB := preload("res://scenes/dev/MechanicLab.tscn")
const ZOMBIE := preload("res://scripts/mechanic_lab_zombie.gd")
var failures: Array[String] = []

class CountedAcoustics extends "res://scripts/mechanic_lab_zombie_acoustics.gd":
	var queries := 0

	func transmission(point: Vector3, ear: Vector3) -> float:
		queries += 1
		return super.transmission(point, ear)

func _initialize() -> void:
	run.call_deferred()

func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
		push_error(message)

func ticks(count: int) -> void:
	for i in count:
		await physics_frame

func run() -> void:
	var lab := LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	await ticks(2)
	var group := lab.get_node("Zombies")
	var audio := lab.get_node("CombatAudio")
	check(group.has_signal(&"corpse_impact"), "The Lab routes a real ragdoll impact to combat audio")
	if not failures.is_empty():
		lab.free()
		quit(1)
		return
	for enabled in [true, false]:
		lab._set_combat_audio(enabled)
		await check_step_drop(lab, group, enabled)
	await check_budget(lab, audio)
	print("LAB_CORPSE_AUDIO failures=", failures)
	lab.free()
	quit(0 if failures.is_empty() else 1)

func check_step_drop(lab: Node3D, group: Node3D, enabled: bool) -> void:
	var player: CharacterBody3D = lab.player
	lab.reset_player()
	await ticks(2)
	if not lab._select_arena_layout(3):
		check(false, "The public stone step is available")
		return
	group.set_actions_stuff_animation(true)
	group.corpse_lifetime = 1.2
	group._spawn_serial = 8
	if not group.spawn(player, Basis.IDENTITY, lab.get_node("CombatEffects"), true, true):
		check(false, "The source Baby Zombie is available")
		return
	var zombie := group.get_child(0) as ZOMBIE
	zombie.set_physics_process(false)
	zombie.position = Vector3(-2.2, 1.003, -3.0)
	zombie.rotation.y = 0.09
	zombie.reset_physics_interpolation()
	zombie.animation.play(ZOMBIE.ActionsStuff.ATTACK, 0.0)
	zombie.animation.advance(0.0)
	zombie.animation.seek(0.285, true)
	zombie.ragdoll.sample(1.0 / 60.0)
	await ticks(2)
	zombie.ragdoll.sample(1.0 / 60.0)
	var events: Array[Dictionary] = []
	var started: Dictionary[StringName, Vector3] = {}
	var audio := lab.get_node("CombatAudio")
	var collect := func(point: Vector3, receiver: CollisionObject3D, impulse: float):
		events.append({"point": point, "body": receiver.name, "impulse": impulse, "age": zombie._corpse_age})
	group.connect(&"corpse_impact", collect)
	zombie.take_hit(zombie.health, Vector3.RIGHT.rotated(Vector3.UP, deg_to_rad(25.0)),
		Vector2.ZERO, 0.0, 500.0, ZOMBIE.DeathStrike.SABRE_GROUND)
	zombie.set_physics_process(true)
	for i in 76:
		await physics_frame
		for voice: AudioStreamPlayer3D in audio._corpse_impact_voices:
			if voice.stream != null:
				started[StringName(voice.stream.resource_name.get_slice("_variant", 0))] = voice.global_position
	group.disconnect(&"corpse_impact", collect)
	if enabled:
		check(events.size() == 2, "The step fall produces one stone cue and one grass cue")
		if events.size() == 2:
			check(events[0].body == &"StepPlatform" and absf(events[0].point.y - 1.0) < 0.02,
				"The first cue comes from a contact on the stone top")
			check(events[1].body == &"Ground" and absf(events[1].point.y) < 0.02,
				"The second cue comes from a contact with the lower grass")
			check(events[1].age - events[0].age > 0.25, "The stone and grass cues come from separate landings")
			check(started.get(&"body_fall_stone") == events[0].point and started.get(&"body_fall_grass") == events[1].point,
				"Stone and grass use their own sounds at the corresponding collision points")
	else:
		check(events.is_empty() and started.is_empty(), "Muting combat audio skips ragdoll impact detection and playback")
	print("CORPSE_IMPACTS enabled=", enabled, " events=", events)

func check_budget(lab: Node3D, audio: Node) -> void:
	lab._set_combat_audio(true)
	AudioServer.add_bus()
	var bus := AudioServer.bus_count - 1
	var capture := AudioEffectCapture.new()
	AudioServer.set_bus_name(bus, &"CorpseImpactTest")
	AudioServer.add_bus_effect(bus, capture)
	for voice: AudioStreamPlayer3D in audio._corpse_impact_voices:
		voice.bus = &"CorpseImpactTest"
	var ear: Vector3 = audio.zombie_listener.global_position
	for distance in [60.0, 6.0, 5.0, 3.0, 1.0, 2.0]:
		audio.queue_corpse_impact(ear + Vector3.RIGHT * distance, "grass", 14.0)
	audio.flush_zombie_combat_cues()
	var distances: Array[float] = []
	for voice: AudioStreamPlayer3D in audio._corpse_impact_voices:
		if voice.stream != null:
			distances.append(voice.global_position.distance_to(ear))
	distances.sort()
	check(distances == [1.0, 2.0], "The two nearest body impacts use independent voices")
	var stream: AudioStreamWAV = audio._corpse_impact_voices[0].stream
	if stream != null:
		var pcm := stream.data
		var peak := 0
		for offset in range(0, pcm.size(), 2):
			peak = maxi(peak, absi(pcm.decode_s16(offset)))
		check(peak > 5000 and peak < 30000 and pcm.decode_s16(0) == 0
			and pcm.decode_s16(pcm.size() - 2) == 0, "The generated body impact has level headroom and clean endpoints")
	var deadline := Time.get_ticks_msec() + 1500
	while capture.get_frames_available() < AudioServer.get_mix_rate() / 4 and Time.get_ticks_msec() < deadline:
		await process_frame
	var output_peak := 0.0
	for frame in capture.get_buffer(capture.get_frames_available()):
		output_peak = maxf(output_peak, maxf(absf(frame.x), absf(frame.y)))
	check(output_peak > 0.001 and output_peak < 0.25, "The two impact voices reach the mixer with headroom")
	print("CORPSE_IMPACT_MIX_PEAK ", output_peak)
	await check_tail_replacement(audio, capture, ear)
	await check_impact_strength_priority(audio, capture, ear)
	check_covered_batch(audio, ear)
	lab._set_combat_audio(false)
	for voice: AudioStreamPlayer3D in audio._corpse_impact_voices:
		check(voice.stream == null, "Muting clears every corpse impact voice")
	# Give the real mixer time to release the muted playback before removing its bus.
	capture.clear_buffer()
	deadline = Time.get_ticks_msec() + 1500
	while capture.get_frames_available() < AudioServer.get_mix_rate() / 10 and Time.get_ticks_msec() < deadline:
		await process_frame
	check(capture.get_frames_available() >= AudioServer.get_mix_rate() / 10,
		"The mixer drains stopped playback before the isolated bus is removed")
	AudioServer.remove_bus(bus)


func check_tail_replacement(audio: Node, capture: AudioEffectCapture, ear: Vector3) -> void:
	var first := ear + Vector3.RIGHT * 7.0
	var second := ear + Vector3.RIGHT * 10.0
	var nearby := ear + Vector3.LEFT * 2.0
	for voice: AudioStreamPlayer3D in audio._corpse_impact_voices:
		voice.stop()
	for point in [first, second]:
		audio.queue_corpse_impact(point, "grass", 14.0)
	audio.flush_zombie_combat_cues()
	var voices: Array[AudioStreamPlayer3D] = audio._corpse_impact_voices
	var position := func(voice: AudioStreamPlayer3D): return voice.global_position
	check(voices.map(position) == [first, second], "Both corpse impact channels are occupied")
	var next_stone: int = audio._next_choice.get(&"body_fall_stone", 0)
	audio.queue_corpse_impact(nearby, "stone", 20.0)
	audio.flush_zombie_combat_cues()
	check(voices.map(position) == [first, second] and audio._next_choice.get(&"body_fall_stone", 0) == next_stone,
		"A nearer impact preserves both pending corpse impact onsets")
	var deadline := Time.get_ticks_msec() + 1500
	while voices[1].playing and voices[1].get_playback_position() < 0.09 and Time.get_ticks_msec() < deadline:
		await process_frame
	check(voices.all(func(voice): return voice.playing) and voices[1].get_playback_position() >= 0.09,
		"The real mixer reaches a quiet tail while both voices are still occupied")
	audio.queue_corpse_impact(ear + Vector3.RIGHT * 13.0, "stone", 20.0)
	audio.flush_zombie_combat_cues()
	check(voices.map(position) == [first, second] and audio._next_choice.get(&"body_fall_stone", 0) == next_stone,
		"A farther impact preserves both tails without rotating the dropped sample")
	capture.clear_buffer()
	audio.queue_corpse_impact(nearby, "stone", 20.0)
	audio.queue_corpse_impact(ear + Vector3.RIGHT * 9.0, "stone", 20.0)
	audio.flush_zombie_combat_cues()
	check(voices.map(position) == [first, nearby],
		"A nearby impact reclaims only the farthest quiet tail")
	check(audio._next_choice.get(&"body_fall_stone", 0) == (next_stone + 1) % 2,
		"Only the selected near impact rotates the stone samples")
	deadline = Time.get_ticks_msec() + 1500
	while capture.get_frames_available() < AudioServer.get_mix_rate() / 12 and Time.get_ticks_msec() < deadline:
		await process_frame
	var peak := 0.0
	for frame in capture.get_buffer(capture.get_frames_available()):
		peak = maxf(peak, maxf(absf(frame.x), absf(frame.y)))
	check(peak > 0.01 and peak < 0.25, "The new impact reaches the mixer above the remaining tail")
	print("CORPSE_TAIL_MIX_PEAK ", peak)


func check_impact_strength_priority(audio: Node, capture: AudioEffectCapture, ear: Vector3) -> void:
	var voices: Array[AudioStreamPlayer3D] = audio._corpse_impact_voices
	var near := ear + Vector3.RIGHT
	var neighboring := ear + Vector3.RIGHT * 2.0
	var heavy := ear + Vector3.RIGHT * 3.0
	var second_heavy := ear + Vector3.RIGHT * 5.5
	var position := func(voice: AudioStreamPlayer3D): return voice.global_position
	for voice in voices:
		voice.stop()
	capture.clear_buffer()
	audio.queue_corpse_impact(near, "grass", 4.0)
	audio.queue_corpse_impact(neighboring, "grass", 5.0)
	audio.queue_corpse_impact(heavy, "stone", 30.0)
	audio.queue_corpse_impact(second_heavy, "dirt", 20.0)
	audio.queue_corpse_impact(ear + Vector3.RIGHT * 13.8, "dirt", 100.0)
	audio.queue_corpse_impact(ear + Vector3.RIGHT * 15.0, "grass", 100.0)
	audio.flush_zombie_combat_cues()
	check(voices.map(position) == [heavy, second_heavy],
		"The two more audible impacts win over nearer low-impulse contacts")
	var deadline := Time.get_ticks_msec() + 1500
	while capture.get_frames_available() < AudioServer.get_mix_rate() / 4 and Time.get_ticks_msec() < deadline:
		await process_frame
	var peak := 0.0
	for sample in capture.get_buffer(capture.get_frames_available()):
		peak = maxf(peak, maxf(absf(sample.x), absf(sample.y)))
	print("CORPSE_STRENGTH_VOICES positions=", voices.map(position), " peak=", peak)
	for voice in voices:
		voice.stop()
	audio.queue_corpse_impact(near, "grass", 4.0)
	audio.queue_corpse_impact(neighboring, "grass", 5.0)
	audio.flush_zombie_combat_cues()
	audio.queue_corpse_impact(heavy, "stone", 30.0)
	audio.flush_zombie_combat_cues()
	check(voices.map(position) == [near, neighboring], "A stronger impact preserves both pending onsets")
	deadline = Time.get_ticks_msec() + 1500
	while voices[1].playing and voices[1].get_playback_position() < 0.09 and Time.get_ticks_msec() < deadline:
		await process_frame
	check(voices.all(func(voice): return voice.playing) and voices[1].get_playback_position() >= 0.09,
		"Both weak impact channels reached their tails")
	audio.queue_corpse_impact(heavy, "stone", 30.0)
	audio.flush_zombie_combat_cues()
	check(voices.map(position) == [near, heavy],
		"A heavier impact can reclaim the quietest eligible tail even from slightly farther away")


func check_covered_batch(audio: Node, ear: Vector3) -> void:
	var original = audio.mob_sound
	var probe := CountedAcoustics.new()
	probe.set_walls([AABB(ear + Vector3(0.5, -1, -1), Vector3(0.6, 2, 2))])
	audio.mob_sound = probe
	var voices: Array[AudioStreamPlayer3D] = audio._corpse_impact_voices
	for voice in voices:
		voice.stop()
	var first := ear + Vector3.LEFT * 2
	var second := ear + Vector3.FORWARD * 2
	audio.queue_corpse_impact(ear + Vector3.RIGHT * 1.5, "stone", 20.0)
	audio.queue_corpse_impact(first, "dirt", 20.0)
	audio.queue_corpse_impact(second, "grass", 20.0)
	audio.queue_corpse_impact(ear + Vector3.BACK * 2, "grass", 20.0)
	for i in 96:
		audio.queue_corpse_impact(ear + Vector3.RIGHT * (4.0 + i * 0.08), "stone", 20.0)
	audio.flush_zombie_combat_cues()
	check(voices[0].global_position == first and voices[1].global_position == second,
		"Clear impacts outrank the blocked impact and ties preserve arrival order")
	print("CORPSE_BATCH contacts=100 transmission_queries=", probe.queries)
	check(probe.queries == 3, "Skip cover checks for impacts that cannot win a voice")
	for voice in voices:
		voice.stop()
	audio.mob_sound = original

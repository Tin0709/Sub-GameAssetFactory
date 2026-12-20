extends SceneTree
## PC headless, --audio-driver Dummy. Test on the actual Lab listener and stone layouts.
const Lab := preload("res://scenes/dev/MechanicLab.tscn")
const Sound := preload("res://scripts/mechanic_lab_combat_audio.gd")
const HIDDEN := Vector3(0, 0, -5.95)
const OPEN := Vector3(3.3, 0, -3.5)
var failures: Array[String] = []
var lab
var audio: Sound
var capture := AudioEffectCapture.new()

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failures.append(label)
		push_error(label)

func measured_level(layout: int, warning: bool) -> float:
	audio.reset()
	check(lab._select_arena_layout(layout), "stone arena")
	await create_timer(0.14).timeout
	audio._next_choice.clear()
	audio._zombie_vocal_pitch.seed = 34
	capture.clear_buffer()
	if warning:
		audio.zombie_attack(OPEN + Vector3.UP, false)
	else:
		for i in 12:
			var point := HIDDEN + Vector3.RIGHT * 0.35 * (i - 5.5)
			audio.queue_zombie_step(point)
			audio.queue_zombie_idle(point + Vector3.UP)
			audio.zombie_reaction(point + Vector3.UP, true)
	audio.flush_zombie_idle()
	audio.flush_zombie_steps()
	audio.flush_zombie_combat_cues()
	await create_timer(0.45).timeout
	var samples := capture.get_buffer(capture.get_frames_available())
	var energy := 0.0
	var count := 0
	for v in samples:
		if count == 0 and v.length_squared() < 1e-12:
			continue
		energy += (v.x + v.y) ** 2 * 0.25
		count += 1
		if count >= AudioServer.get_mix_rate() / 4:
			break
	check(count >= AudioServer.get_mix_rate() / 4 and energy > 0.00001, "real PCM")
	return linear_to_db(sqrt(energy / maxi(1, count)))

func check_crowd_ranking() -> void:
	# Compare the range shortcut to evaluating every ray, including tied points.
	for phase in 30:
		var ear := Vector3(-2.0, 1.55, -3.0 + 0.3 * phase)
		var points := PackedVector3Array()
		var costs: Array[float] = []
		for i in 100:
			var angle := float(i) * 1.3 + phase
			var point := ear + Vector3(sin(angle), 0, cos(angle)) * (0.7 + ((i * 17 + phase) % 100) * 0.14)
			point.y = 0.0
			if i == 1:
				point = points[0]
			points.append(point)
			costs.append(Sound._audibility_cost(point, ear, Sound.ZOMBIE_STEP_DISTANCE, audio.mob_sound))
		var expected: Array[int] = []
		for limit in range(1, 4):
			var best := costs.find(costs.min())
			expected.append(best)
			costs[best] = INF
			check(Sound._closest_audible_points(points, ear, Sound.ZOMBIE_STEP_DISTANCE, limit, audio.mob_sound) == expected,
				"Crowd audibility order at phase %d with %d voices" % [phase, limit])

func check_priority() -> void:
	audio.reset()
	for point in [HIDDEN, HIDDEN + Vector3.RIGHT * 0.35, HIDDEN + Vector3.RIGHT * 0.7, OPEN]:
		audio.queue_zombie_idle(point + Vector3.UP)
		audio.queue_zombie_step(point)
		audio.queue_corpse_impact(point, "grass", 10.0)
		audio.zombie_reaction(point + Vector3.UP, true)
	audio.flush_zombie_steps()
	audio.flush_zombie_idle()
	audio.flush_zombie_combat_cues()
	check(audio._zombie_idle_voice.global_position == OPEN + Vector3.UP, "clear idle wins")
	check(audio._corpse_impact_voices.any(func(v): return v.playing and v.global_position == OPEN),
		"clear impact remains audible")
	var steps := audio._voices.slice(Sound.STEP_POOL * Sound.VOICES_PER_POOL, Sound.FLIGHT_POOL * Sound.VOICES_PER_POOL)
	var clear_step: AudioStreamPlayer3D = steps[0]
	check(clear_step.global_position == OPEN and clear_step.attenuation_filter_db == 0.0,
		"clear step outranks three slightly nearer steps behind stone")
	var solo := Sound.ZOMBIE_STEP_GAIN_DB + audio.lab_mix.cue_trim_db(&"zombie_step")
	check(clear_step.volume_db < solo and clear_step.volume_db > solo - 1.5, "hidden feet share less power")
	check(audio._voices[Sound.REACTION_POOL * Sound.VOICES_PER_POOL].global_position == OPEN + Vector3.UP,
		"direct death reaction wins")
	var reused: AudioStreamPlayer3D = steps[1]
	check(reused.attenuation_filter_db < 0.0, "occluded texture")
	audio._start_spatial_voice(reused, audio._groups[&"hit"][0], OPEN, -9.0)
	check(reused.attenuation_filter_db == 0.0 and reused.max_db == -9.0 and not audio.mob_sound._dry.has(reused),
		"borrowed voice does not inherit occlusion")

func check_next_tick() -> void:
	# Spawn batches can straddle a frame boundary. A fresh, clear reaction
	# should replace a quiet, hidden peer and survive the reverse case.
	for entering in [true, false]:
		audio.reset()
		var first := HIDDEN if entering else OPEN
		var next := OPEN if entering else HIDDEN
		for i in 3:
			audio.zombie_reaction(first + Vector3.UP + Vector3.RIGHT * 0.1 * i, true)
		audio.flush_zombie_combat_cues()
		var frame := Engine.get_physics_frames() + 1
		var replaced := audio._play(&"death", next + Vector3.UP, Sound.DEATH_GAIN_DB, frame)
		check((replaced != null) == entering, "next tick reaction favors audibility, clear incoming=" + str(entering))

func check_reaction_bursts() -> void:
	var first := Sound.REACTION_POOL * Sound.VOICES_PER_POOL
	var near := OPEN + Vector3.UP
	for split in [false, true]:
		for baby in [false, true]:
			audio.reset()
			audio.zombie_attack(near, false)
			for i in 100:
				audio.zombie_reaction(near + Vector3.LEFT * (i * 0.01), false, baby)
				if split and i < 2:
					audio.flush_zombie_combat_cues()
			audio.flush_zombie_combat_cues()
			var voices := audio.mob_sound._solo_reactions
			check(voices.size() == 3, "Only admitted reactions share gain")
			var target := Sound.HURT_GAIN_DB + Sound.MobSound.REACTION_HEADROOM_DB - linear_to_db(sqrt(5.0 if baby else 3.0))
			for v in voices:
				check(v.playing and absf(v.volume_db - target) < 0.01 and v.max_db == v.volume_db,
					"Overlapping hurt mix split=%s baby=%s" % [split, baby])
			var warning := audio._voices[Sound.ATTACK_POOL * Sound.VOICES_PER_POOL]
			check(warning.playing and warning.volume_db == Sound.ZOMBIE_WINDUP_GAIN_DB,
				"Crowd reaction gain never applies to attack warnings")
	audio.reset()
	audio.zombie_reaction(near, true)
	audio.zombie_reaction(HIDDEN + Vector3.UP, true)
	audio.zombie_reaction(near + Vector3.RIGHT * 22, true)
	audio.flush_zombie_combat_cues()
	check(audio._voices[first].volume_db == Sound.DEATH_GAIN_DB, "Distant or covered peers leave the clear death intact")
	var hidden := audio._voices[first + 1]
	check(hidden.attenuation_filter_db < 0.0, "Covered reaction keeps its filter")
	audio._start_spatial_voice(hidden, audio._groups[&"hit"][0], near, -9.0)
	check(not audio.mob_sound._solo_reactions.has(hidden) and hidden.volume_db == -9.0,
		"Reused voice leaves the reaction mix")
	audio.reset()
	check(audio.mob_sound._solo_reactions.is_empty() and audio.mob_sound._reaction_start_us.is_empty(),
		"Reaction history cleared")

func check_step_range() -> void:
	var ear := audio.zombie_listener.global_position
	var first := Sound.STEP_POOL * Sound.VOICES_PER_POOL
	var solo := Sound.ZOMBIE_STEP_GAIN_DB + audio.lab_mix.cue_trim_db(&"zombie_step")
	for split in [false, true]:
		audio.reset()
		for distance in [10.0, 11.0]:
			audio.queue_zombie_step(ear + Vector3.RIGHT * distance)
		if split:
			audio.flush_zombie_steps()
		audio.queue_zombie_step(ear + Vector3.RIGHT)
		audio.flush_zombie_steps()
		var near := audio._voices[first + (2 if split else 0)]
		var loss := solo - near.volume_db
		print("STEP_RANGE split=", split, " loss_db=", loss)
		check(near.global_position.is_equal_approx(ear + Vector3.RIGHT) and loss >= -0.001 and loss < 0.2,
			"Far footfalls preserve nearby detail split=" + str(split))
	audio.reset()
	audio.queue_zombie_step(ear + Vector3.RIGHT)
	audio.flush_zombie_steps()
	audio.queue_zombie_step(ear + Vector3.RIGHT * 10.0)
	audio.queue_zombie_step(ear + Vector3.RIGHT * 11.0)
	audio.flush_zombie_steps()
	check(absf(solo - audio._voices[first].volume_db) < 0.2, "Late distant steps preserve a close onset")
	audio.reset()
	var edge := PackedVector3Array([ear + Vector3.RIGHT * Sound.ZOMBIE_STEP_DISTANCE])
	var indices: Array[int] = [0]
	check(audio.mob_sound.share_steps(edge, indices, ear, Sound.SPATIAL_UNIT_SIZE,
		Sound.ZOMBIE_STEP_DISTANCE) == 0.0, "No division by zero at the audible boundary")

func check_step_bursts() -> void:
	var solo := Sound.ZOMBIE_STEP_GAIN_DB + audio.lab_mix.cue_trim_db(&"zombie_step")
	var first := Sound.STEP_POOL * Sound.VOICES_PER_POOL
	# Multiple flushes can straddle a frame while all steps are still in their attack.
	for batches in [[3], [2, 1], [1, 2], [1, 1, 1]]:
		audio.reset()
		var count := 0
		for size in batches:
			for i in size:
				audio.queue_zombie_step(OPEN)
				count += 1
			audio.flush_zombie_steps()
			var target := solo - linear_to_db(sqrt(float(count)))
			for i in count:
				var voice := audio._voices[first + i]
				check(voice.playing and is_equal_approx(voice.volume_db, target)
					and is_equal_approx(voice.max_db, target), "even level across flushes " + str(batches))
	audio.reset()
	audio.queue_zombie_step(HIDDEN)
	audio.flush_zombie_steps()
	audio.queue_zombie_step(OPEN)
	audio.flush_zombie_steps()
	var clear := audio._voices[first + 1]
	var hidden := audio._voices[first]
	check(clear.volume_db > solo - 1.0 and clear.volume_db < solo
		and is_equal_approx(clear.volume_db - hidden.volume_db, Sound.MobSound.LOSS_DB),
		"an earlier sheltered step only slightly ducks an exposed footfall")
	audio._start_spatial_voice(hidden, audio._groups[&"hit"][0], OPEN, -9.0)
	audio.queue_zombie_step(OPEN)
	audio.flush_zombie_steps()
	check(hidden.volume_db == -9.0 and hidden.max_db == -9.0
		and is_equal_approx(clear.volume_db, solo - linear_to_db(sqrt(2.0))),
		"borrowed contact voice leaves the step budget")
	var reference := 0.0
	for split in [false, true]:
		audio.reset()
		audio.queue_zombie_step(OPEN)
		if split:
			audio.flush_zombie_steps()
		audio.queue_zombie_step(HIDDEN)
		audio.queue_zombie_step(HIDDEN)
		audio.flush_zombie_steps()
		if not split:
			reference = audio._voices[first].volume_db
		else:
			check(reference > solo - 1.5 and is_equal_approx(reference, audio._voices[first].volume_db),
				"two sheltered steps in a later batch preserve the first clear step")
	audio.reset()
	audio.queue_zombie_step(OPEN)
	audio.flush_zombie_steps()
	await create_timer(0.22).timeout
	audio.queue_zombie_step(OPEN)
	audio.flush_zombie_steps()
	check(hidden.playing and clear.playing and is_equal_approx(clear.volume_db, solo),
		"old tails leave a new footstep at its authored level")
	audio.reset()

func check_step_priority() -> void:
	var first := Sound.STEP_POOL * Sound.VOICES_PER_POOL
	var ear := audio.zombie_listener.global_position
	var near := Vector3(ear.x + 0.8, 0, ear.z)
	var far := Vector3(ear.x + 10, 0, ear.z)
	var old := audio._voices[first]
	audio.reset()
	audio._next_choice[&"zombie_step"] = 0
	# Exercise the same pool as a full crowd, with a real late grass transient.
	for i in 3:
		audio.queue_zombie_step(far + Vector3.RIGHT * (i * 0.1))
	audio.flush_zombie_steps()
	var sample := old.stream
	audio.queue_zombie_step(near)
	audio.flush_zombie_steps()
	check(old.stream == sample and audio._next_choice[&"zombie_step"] == 3,
		"a close step cannot interrupt fresh distant onsets")
	check(sample.get_meta(&"step_release_seconds", 0.0) == 0.36
		and audio._voices[first + 1].stream.get_meta(&"step_release_seconds", 0.0) == 0.41,
		"each verified sample keeps its own last accent")
	await create_timer(0.21).timeout
	audio.queue_zombie_step(near)
	audio.flush_zombie_steps()
	check(audio._next_choice[&"zombie_step"] == 3, "late grass accents stay protected")
	# Deterministic pressure without waiting for a narrow end-of-stream window.
	audio.reset()
	var long_sample := AudioStreamWAV.new()
	long_sample.mix_rate = 22050
	long_sample.format = AudioStreamWAV.FORMAT_16_BITS
	var silence := PackedByteArray()
	silence.resize(22050 * 4)
	long_sample.data = silence
	var originals: Array = audio._groups[&"zombie_step"]
	audio._groups[&"zombie_step"] = [long_sample, long_sample, long_sample, long_sample, long_sample]
	for scenario in ["distance", "cover", "peers", "borrowed", "mossy"]:
		audio.reset()
		audio._next_choice[&"zombie_step"] = 0
		var point := far
		if scenario == "cover":
			point = HIDDEN
		if scenario == "peers":
			point = near
		audio.queue_zombie_step(point)
		audio.flush_zombie_steps()
		if scenario == "borrowed":
			audio._start_spatial_voice(old, long_sample, far, -9.0)
		if scenario == "mossy":
			audio._voice_groups[first] = &"mossy_step"
		for i in 2:
			audio.queue_zombie_step(near)
		audio.flush_zombie_steps()
		await create_timer(0.55).timeout
		check(old.playing and old.get_playback_position() > 0.41, "old step fixture " + scenario)
		audio.queue_zombie_step(far)
		audio.flush_zombie_steps()
		check(audio._next_choice[&"zombie_step"] == 3, "distant step cannot take another voice")
		for i in 100:
			audio.queue_zombie_step(near + Vector3.RIGHT * (0.02 * (100 - i)))
		audio.queue_zombie_step(near)
		audio.flush_zombie_steps()
		var promote: bool = scenario in ["distance", "cover"]
		check(audio._next_choice[&"zombie_step"] == (4 if promote else 3)
			and old.global_position.is_equal_approx(near if promote else point),
			"only the closest clear contact may replace a quiet tail " + scenario)
		if scenario == "cover":
			check(old.attenuation_filter_db == 0.0, "replaced step drops the old wall filter")
		if scenario == "borrowed":
			check(old.volume_db == -9.0, "a borrowed contact keeps its original gain")
	audio._groups[&"zombie_step"] = originals
	audio.reset()

func check_motion() -> void:
	audio.reset()
	# Move past the finite end of the rear wall during a sustained idle.
	var idle := audio._zombie_idle_voice
	audio.queue_zombie_idle(Vector3(4.3, 1.0, -5.95))
	audio.flush_zombie_idle()
	var stream := idle.stream
	var base := Sound.ZOMBIE_IDLE_GAIN_DB
	check(idle.volume_db <= base - 8.0, "sheltered at start")
	var previous := idle.volume_db
	var intermediate := false
	for i in 26:
		var ear := Vector3(3.6 + 0.1 * i, 1.55, -3.5)
		audio.mob_sound.update(ear, 1.0 / 60.0)
		check(idle.volume_db >= previous - 0.001 and idle.volume_db < previous + 2.2, "smooth edge")
		intermediate = intermediate or (idle.volume_db > base - 8.0 and idle.volume_db < base - 1.0)
		previous = idle.volume_db
	check(intermediate and is_equal_approx(idle.volume_db, base) and idle.playing and idle.stream == stream,
		"an existing voice opens without a restart")
	for i in 6:
		audio.mob_sound.update(audio.zombie_listener.global_position, 1.0 / 60.0)
	check(idle.volume_db <= base - 8.0, "returns to cover")
	check(lab._select_arena_layout(0), "remove stone")
	for i in 6:
		audio.mob_sound.update(audio.zombie_listener.global_position, 1.0 / 60.0)
	check(is_equal_approx(idle.volume_db, base) and is_zero_approx(idle.attenuation_filter_db), "remove live cover")
	audio.reset()
	check(audio.mob_sound._dry.is_empty(), "reset clears tracked voices")

func run() -> void:
	if AudioServer.get_driver_name() != "Dummy":
		quit(2)
		return
	lab = Lab.instantiate()
	root.add_child(lab)
	current_scene = lab
	await create_timer(0.4).timeout
	lab.player.global_position = Vector3(0, 0, -3.5)
	lab._set_combat_audio(true)
	audio = lab._combat_audio
	capture.buffer_length = 1.0
	var effect := AudioServer.get_bus_effect_count(0)
	AudioServer.add_bus_effect(0, capture)
	var dry := await measured_level(0, false)
	var open_warning := await measured_level(0, true)
	var behind := await measured_level(1, false)
	var direct := await measured_level(1, true)
	print("MONO crowd ", dry, " -> ", behind, " warning ", open_warning, " -> ", direct)
	check(behind < dry - 7.0 and behind > dry - 15.0, "muffled crowd")
	check(absf(open_warning - direct) < 0.2, "unobstructed warning unchanged")
	check_crowd_ranking()
	check_priority()
	check_next_tick()
	check_reaction_bursts()
	check_step_range()
	await check_step_bursts()
	await check_step_priority()
	check_motion()
	lab.player.global_position = Vector3.ZERO
	await physics_frame
	await physics_frame
	check(lab._select_arena_layout(3), "step arena")
	var outside := Vector3(-5.5, 1.2, -4.7)
	var inside := Vector3(-1.0, 1.55, -4.0)
	var seam: float = audio.mob_sound.cover(outside, inside)
	print("CORNER_SEAM cover=", seam)
	check(seam > 0.95, "A solid corner blocks a path through the shared stone seam")
	check(audio.reflections._walls.size() == 3, "Acoustic joints do not create extra reflective walls")
	check(audio.mob_sound.cover(Vector3(-2, 1.2, -4.15), Vector3(-1, 1.55, -4.15)) == 0.0,
		"The open part of the L stays clear")
	var gap := audio.reflections._walls.duplicate()
	gap[1] = AABB(gap[1].position + Vector3.BACK * 0.2, gap[1].size)
	var probe := preload("res://scripts/mechanic_lab_zombie_acoustics.gd").new()
	probe.set_walls(gap)
	check(probe.cover(Vector3(-5.5, 1.2, -4.4), Vector3(-1, 1.55, -4.4)) == 0.0,
		"An actual gap between stone faces transmits sound")
	check(audio.mob_sound.cover(Vector3(-5.5, 1.2, 0.49), Vector3(-1, 1.55, 0.49)) < 0.05,
		"The exposed side wall edge still fades")
	check(audio.mob_sound.cover(outside + Vector3.UP * 2, inside + Vector3.UP * 2) == 0.0,
		"The shared seam cannot block sound above the cap")
	check(audio.mob_sound.cover(Vector3(-2, 1, -3), Vector3(-1, 2.55, -3)) == 0.0, "stone cap does not block itself")
	check(audio.mob_sound.cover(Vector3(-2, 0, -4.2), Vector3(-2, 1.55, -1.1)) > 0.5, "low step blocks foot")
	AudioServer.remove_bus_effect(0, effect)
	lab.free()
	await create_timer(0.2).timeout
	print("LAB_MOB_SOUND failures=", failures)
	quit(int(not failures.is_empty()))

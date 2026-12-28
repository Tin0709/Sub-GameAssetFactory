extends SceneTree
## Real-time PC mixer. Run --headless --audio-driver Dummy --max-fps 120
## with the private Rocket Jumper sound bank and Lab stone fixtures.

const Mix := preload("res://scripts/mechanic_lab_audio_mix.gd")
const IMPACT := &"rifle_Rocket Jumper_impact"
var failures: Array[String] = []

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failures.append(label)

func power(buf: PackedVector2Array, start: float, duration: float) -> float:
	var energy := 0.0
	var offset := roundi(start * AudioServer.get_mix_rate())
	var count := roundi(duration * AudioServer.get_mix_rate())
	for i in range(offset, mini(buf.size(), offset + count)):
		energy += buf[i].length_squared()
	return linear_to_db(sqrt(energy / (2.0 * count)))

func run() -> void:
	if AudioServer.get_driver_name() != "Dummy":
		quit(2)
		return
	var lab = load("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	lab.player.scripted_input = true
	lab._set_combat_audio(true)
	var audio = lab._combat_audio
	await create_timer(0.4).timeout
	lab._select_weapon(lab.Weapon.ROCKET_JUMPER)
	lab.player.global_position = Vector3(0, 0, -3.25)
	var source := Vector3(0, 1.3, -6.45)
	var meter := AudioEffectCapture.new()
	meter.buffer_length = 2.0
	AudioServer.add_bus_effect(AudioServer.get_bus_index(lab._lab_audio_mix.bus_name(Mix.Layer.WEAPON)), meter)
	var early := []
	var late := []
	for layout in [0, 1]:
		audio.reset()
		check(lab._select_arena_layout(layout), "arena")
		await create_timer(0.45).timeout
		meter.clear_buffer()
		check(audio._play_weapon_cue(IMPACT, source, -9.0, audio.WeaponCue.CONTACT), "impact")
		await create_timer(0.8).timeout
		var frames := meter.get_buffer(meter.get_frames_available())
		var first := 0
		while first < frames.size() and frames[first].length_squared() < 0.000001:
			first += 1
		check(first + int(0.5 * AudioServer.get_mix_rate()) < frames.size() and meter.get_discarded_frames() == 0, "signal")
		var onset := first / AudioServer.get_mix_rate()
		early.append(power(frames, onset, 0.065))
		late.append(power(frames, onset + 0.15, 0.3))
		print("WALL ", layout, " onset=", early.back(), " decay=", late.back(), " gain=", audio._space_current.volume_db)
	check(early[0] - early[1] > 4.0 and early[0] - early[1] < 8.0, "wall onset")
	check(late[0] - late[1] > 4.0 and late[0] - late[1] < 8.0, "wall decay")
	# A late impact can borrow a channel while the player is moving out
	# from behind cover. Both paths should recover without replaying the cue.
	audio.reset()
	lab.player.global_position = Vector3(4.05, 0, -3.25)
	source.x = 4.05
	await physics_frame
	check(audio._play_borrowed_contact(IMPACT, source, -9.0), "borrowed contact")
	var tail: AudioStreamPlayer3D = audio._space_current
	check(is_equal_approx(tail.volume_db, -15.0), "covered onset")
	var prior := tail.volume_db
	var partial := 0
	lab.player.requested_run = true
	lab.player.requested_direction = Vector2.RIGHT
	for tick in 24:
		await physics_frame
		check(tail.volume_db >= prior - 0.001 and is_equal_approx(tail.max_db, tail.volume_db), "smooth exit")
		partial += int(tail.volume_db > -14.99 and tail.volume_db < -9.01)
		prior = tail.volume_db
	lab.player.requested_direction = Vector2.ZERO
	print("EDGE ", partial, " intermediate ticks, gain=", prior, " player=", lab.player.global_position)
	check(partial > 0 and is_equal_approx(prior, -9.0) and tail.playing and tail == audio._space_current, "corner exit")
	lab.player.global_position = Vector3(4.05, 0, -3.25)
	await create_timer(0.16).timeout
	check(is_equal_approx(tail.volume_db, -15.0), "cover returns")
	check(lab._select_arena_layout(0), "clear layout")
	await create_timer(0.16).timeout
	check(is_equal_approx(tail.volume_db, -9.0), "layout removal restores level")
	audio.reset()
	check(not audio._blast_tail and not tail.playing, "no tail after reset")
	lab.free()
	await create_timer(0.25).timeout
	print("WALL_RESULT ", failures)
	quit(int(not failures.is_empty()))

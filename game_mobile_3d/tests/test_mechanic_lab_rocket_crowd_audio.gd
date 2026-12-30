extends SceneTree
## Real-time PC Dummy mixer. Requires the private Rocket Jumper bank.
## Run with --headless --audio-driver Dummy --max-fps 30 or 120.
const Mix := preload("res://scripts/mechanic_lab_audio_mix.gd")
const IMPACT := &"rifle_Rocket Jumper_impact"
const POINT := Vector3(0, 1.25, 4)
var failures: Array[String] = []
var lab
var audio
var meter := AudioEffectCapture.new()

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failures.append(label)

func hit(count: int, lethal := true, offset := Vector3.ZERO) -> void:
	for i in count:
		audio.zombie_reaction(POINT + offset + Vector3.RIGHT * (i % 3 - 1) * 0.3, lethal)
	check(audio._play_weapon_cue(IMPACT, POINT, -9.0, audio.WeaponCue.CONTACT), "impact admitted")
	audio.flush_zombie_combat_cues()

func measure(count: int) -> Vector3:
	audio.reset()
	await create_timer(0.25).timeout
	meter.clear_buffer()
	hit(count)
	await create_timer(1.1).timeout
	var buf := meter.get_buffer(meter.get_frames_available())
	var first := 0
	while first < buf.size() and buf[first].length_squared() < 0.000001:
		first += 1
	var rate := AudioServer.get_mix_rate()
	if first + ceili(rate * 0.90) > buf.size() or meter.get_discarded_frames() > 0:
		failures.append("incomplete mixer capture")
		return Vector3.ZERO
	var result := Vector3.ZERO
	var times := [Vector2(0.0, 0.09), Vector2(0.235, 0.42), Vector2(0.77, 0.90)]
	for i in times.size():
		var start := first + roundi(rate * times[i].x)
		var end := first + roundi(rate * times[i].y)
		var energy := 0.0
		for j in range(start, end):
			var mono := (buf[j].x + buf[j].y) * 0.5
			energy += mono * mono
		result[i] = linear_to_db(sqrt(energy / (end - start)))
	return result

func run() -> void:
	if AudioServer.get_driver_name() != "Dummy":
		quit(2)
		return
	lab = load("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	lab.player.scripted_input = true
	lab._set_combat_audio(true)
	await create_timer(0.45).timeout
	lab._select_weapon(lab.Weapon.ROCKET_JUMPER)
	audio = lab._combat_audio
	var mix = lab._lab_audio_mix
	var bus := AudioServer.get_bus_index(mix.bus_name(Mix.Layer.WEAPON))
	meter.buffer_length = 2.0
	AudioServer.add_bus_effect(bus, meter)
	# The first two shots lazily populate the alternating decay players.
	audio._play_weapon_cue(IMPACT, POINT, -9.0, audio.WeaponCue.CONTACT)
	var solo := await measure(1)
	check(audio._space_current != null and audio._space_previous != null, "tail pair ready")
	var voices: int = audio.get_child_count()
	var crowd := await measure(9)
	var diff := crowd - solo
	print("BLAST_MONO solo=", solo, " crowd=", crowd, " delta=", diff)
	check(diff.is_finite() and absf(diff.x) < 0.1 and absf(diff.z) < 0.4, "unchanged transient and late field")
	check(diff.y > 3.0 and diff.y < 8.0, "audible crowd roll")
	check(voices == audio.get_child_count(), "no extra voices")
	for row in [[1, true, 100, 0.0], [3, false, 100, 0.25], [2, true, 100, 0.5],
			[3, true, 0, 0.0], [3, true, 50, 0.5], [12, true, 100, 1.0]]:
		audio.reset()
		mix.set_level(Mix.Layer.ZOMBIE, row[2])
		hit(row[0], row[1])
		check(is_equal_approx(audio._blast_crowd_db, row[3] * audio.BLAST_CROWD_MAX_DB), "balance " + str(row))
	audio.reset()
	hit(3, true, Vector3.RIGHT * 6)
	check(audio._blast_crowd_db == 0.0, "unrelated reactions")
	audio.reset()
	hit(3)
	await physics_frame
	audio._play_weapon_cue(IMPACT, POINT, -9.0, audio.WeaponCue.CONTACT)
	audio.flush_zombie_combat_cues()
	check(audio._blast_crowd_db == 0.0, "earlier voices do not carry over")
	audio.reset()
	# Confirm that real pulse damage, queued reactions and the next mix
	# flush agree even with two physics ticks per rendered frame.
	lab.reset_player()
	var p = lab.player
	p.scripted_input = true
	p._q = true
	p._c = true
	p.visual.rotation.y = 0.0
	p.hybrid_motion.facing.reset(0.0)
	for i in 15: await physics_frame
	var zombies = lab.get_node("Zombies")
	for x in [-0.97, 0.0, 0.97]:
		var pos: Vector3 = p.global_position + Vector3(x, 0, 5.0)
		zombies._spawn_at(pos, p.global_position, p, lab.get_node("CombatEffects"), true, false, false)
		var actor = zombies.get_child(-1)
		actor.health = 1
		actor._play_loop(actor.IDLE)
		actor.investigate_shot(p.global_position, Engine.get_physics_frames())
	p.attack(true)
	var body := 0.0
	for tick in 30:
		await physics_frame
		if tick == 2:
			p.attack(false)
		body = maxf(body, audio._blast_crowd_db)
	check(lab._rifle.rocket.detonated and body > 0.0, "live crowd blast")
	lab._select_weapon(lab.Weapon.COPPER)
	audio._play_weapon_cue(&"rifle_Copper_shoot", POINT, -11.0, audio.WeaponCue.LAUNCH)
	check(not audio._blast_tail and audio._blast_crowd_db == 0.0, "gun tail independent")
	audio.reset()
	hit(3)
	lab._set_combat_audio(false)
	check(not audio._blast_pending and audio._blast_crowd_db == 0.0 and not audio._space_current.playing, "mute")
	AudioServer.remove_bus_effect(bus, AudioServer.get_bus_effect_count(bus) - 1)
	lab.free()
	await create_timer(0.3).timeout
	print("ROCKET_CROWD_AUDIO ", failures)
	quit(int(not failures.is_empty()))

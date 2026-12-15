extends SceneTree
## Real-time, silent mixer check with the private Natural Duffel sound bank.
const Lab := preload("res://scenes/dev/MechanicLab.tscn")
const Mix := preload("res://scripts/mechanic_lab_audio_mix.gd")
var failures: Array[String] = []
var player
var bag
var cloth
var cues: Array[int] = []

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)

func ticks(count: int) -> void:
	for i in count:
		var next: int = cloth._next
		await physics_frame
		if cloth._next != next:
			cues.append(cloth._clips.find(cloth._voices[next].stream))

func meter(bus: int) -> AudioEffectCapture:
	var cap := AudioEffectCapture.new()
	cap.buffer_length = 3.0
	AudioServer.add_bus_effect(bus, cap)
	return cap

func energy(cap: AudioEffectCapture) -> float:
	var power := 0.0
	for v in cap.get_buffer(cap.get_frames_available()):
		power += v.length_squared()
	return power

func silent() -> bool:
	return not cloth._voices.any(func(v): return v.playing)

func check_wall_strides(lab) -> void:
	var wall := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(48.0, 3.0, 0.45)
	collider.shape = box
	wall.add_child(collider)
	lab.add_child(wall)
	wall.position = Vector3(0, 1.5, 2)
	for yaw: float in [0.31, 1.2]:
		wall.rotation.y = yaw
		lab.reset_player()
		player.scripted_input = true
		await ticks(12)
		player.requested_direction = Vector2.DOWN
		player.requested_run = true
		await ticks(58)
		cues.clear()
		var steps: int = lab._movement_audio.event_count.grass
		var contact_ticks := 0
		for i in 100:
			await ticks(1)
			contact_ticks += int(player.is_on_wall() and player.has_ground_support())
		steps = lab._movement_audio.event_count.grass - steps
		print("DUFFEL_WALL yaw=", yaw, " contact=", contact_ticks, " steps=", steps, " cloth=", cues)
		check(contact_ticks >= 90, "sustained contact with the test wall")
		if yaw < 1.0:
			check(steps == 0 and cues.is_empty(), "no stride accents while sliding into the wall")
		else:
			check(steps > 0 and cues.has(2) and cues.has(3), "both swings while running along the wall")
		player.requested_direction = Vector2.ZERO
	wall.free()
	lab.reset_player()

func check_brush_restart() -> void:
	# Hold the phase away from a sweep. Only a real start can trigger a cue.
	cloth.reset()
	var starts := 0
	for i in 60:
		var before: int = cloth._next
		var moving := i != 16 and i != 32 and i < 40
		cloth.update(true, 1.0 / 60.0, 0.5, 0.5, moving, false, true, false)
		starts += int(before != cloth._next)
	check(starts == 1, "brief contact stalls do not restart the brush, heard %d" % starts)
	var last: int = cloth._next
	cloth.update(true, 1.0 / 60.0, 0.5, 0.5, true, false, true, false)
	check(last != cloth._next, "a sustained stop rearms the brush")
	cloth.reset()

func run() -> void:
	if AudioServer.get_driver_name() != "Dummy":
		quit(2)
		return
	var lab = Lab.instantiate()
	root.add_child(lab)
	current_scene = lab
	await create_timer(0.45).timeout
	var hud = lab.get_node("HUD")
	player = lab.player
	player.scripted_input = true
	lab._set_combat_audio(false)
	hud.get_node("PinkDuffel").button_pressed = true
	bag = hud._bag
	if bag == null or bag._foley._clips.size() != 6:
		printerr("Private bag or Natural Duffel bank unavailable")
		quit(2)
		return
	cloth = bag._foley
	var surface: StringName = lab._lab_audio_mix.bus_name(Mix.Layer.SURFACE)
	check(cloth._voices.size() == 2 and cloth._voices.all(func(v): return v.bus == surface), "Surface routing")
	# Capture the two layers independently, preserving the Lab output routing.
	var base := AudioServer.bus_count
	for i in 2:
		AudioServer.add_bus()
		AudioServer.set_bus_name(base+i, "BagTest%d" % i)
		AudioServer.set_bus_send(base+i, surface)
	for voice in cloth._voices:
		voice.bus = AudioServer.get_bus_name(base)
	for voice in lab._movement_audio.step_voices:
		voice.bus = AudioServer.get_bus_name(base+1)
	var fabric := meter(base)
	var feet := meter(base+1)
	player.requested_direction = Vector2.RIGHT
	await ticks(22)
	check(cues.is_empty() and silent(), "moving while muted")
	lab._set_combat_audio(true)
	for run_mode in [false, true]:
		player.requested_run = run_mode
		await ticks(18)
		cues.clear()
		fabric.clear_buffer()
		feet.clear_buffer()
		await ticks(125)
		var fp := energy(fabric)
		var sp := energy(feet)
		var relative := linear_to_db(sqrt(fp/maxf(sp, 0.000001)))
		print("run=",run_mode," clips=",cues," relative dB=",relative)
		check(fp > 0.00001 and sp > 0.00001 and relative < -7.0 and relative > -31.0, "soft but audible")
		if run_mode:
			check(cues.has(2) and cues.has(3) and cues.size() <= 10, "both swing accents")
		else:
			check(not cues.is_empty() and cues.all(func(i): return i in [0,1]), "quiet walk")
	player.requested_direction = Vector2.ZERO
	await ticks(36)
	check(silent(), "idle")
	cues.clear()
	player.requested_jump = true
	await ticks(3)
	player.requested_jump = false
	await ticks(53)
	check(cues == [4,5], "one lift and one landing " + str(cues))
	player.requested_direction = Vector2.LEFT
	await ticks(9)
	check(not silent(), "changing direction")
	hud.get_node("PinkDuffel").button_pressed = false
	check(silent(), "remove stops playback immediately")
	cues.clear()
	await ticks(30)
	check(cues.is_empty(), "no accents while removed")
	hud.get_node("PinkDuffel").button_pressed = true
	await ticks(9)
	check(not silent(), "re-equip")
	lab._set_combat_audio(false)
	await ticks(3)
	check(silent(), "mute in motion")
	lab._set_combat_audio(true)
	await ticks(7)
	lab.reset_player()
	check(silent(), "reset")
	await check_wall_strides(lab)
	check_brush_restart()
	lab.free()
	AudioServer.remove_bus(AudioServer.get_bus_index("BagTest1"))
	AudioServer.remove_bus(AudioServer.get_bus_index("BagTest0"))
	await create_timer(0.25).timeout
	print("NATURAL_DUFFEL failures=", failures)
	quit(int(not failures.is_empty()))

extends SceneTree

const Rifle := preload("res://scripts/mechanic_lab_rifle.gd")
const PREFIX := "rifle_Rocket Jumper_"
var failures := []
var cues := []
var ticks := []

func _initialize():
	run.call_deferred()

func check(ok: bool, what: String):
	if not ok:
		failures.append(what)

func _heard(group: StringName):
	ticks.append(Engine.get_physics_frames())
	cues.append(String(group).trim_prefix(PREFIX))
	print(Engine.get_physics_frames(), " ", group)

func run():
	if AudioServer.get_driver_name() != "Dummy":
		quit(2)
		return
	var lab = load("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	var p = lab.player
	p.scripted_input = true
	var audio = lab._combat_audio
	lab._set_combat_audio(true)
	audio.weapon_voice_started.connect(_heard)
	for i in 15: await physics_frame
	var menu = lab.get_node("HUD/Weapon")
	menu.select(lab.Weapon.ROCKET_JUMPER)
	menu.item_selected.emit(menu.selected)
	var r = lab._rifle
	check(r.preview_sound() == StringName(PREFIX+"shoot"), "preview group")
	for key in ["shoot","impact"]:
		var streams = audio._groups.get(StringName(PREFIX+key),[])
		check(streams.size()==1 and streams[0].has_meta(&"lab_wall_pulse"),key+" reflection")
	var incomplete := {}
	check(not Rifle.Rocket.prepare_sounds("missing",incomplete) and incomplete.is_empty(), "atomic fallback")
	var wall := StaticBody3D.new()
	var col := CollisionShape3D.new()
	col.shape = BoxShape3D.new()
	col.shape.size = Vector3(5,4,0.12)
	wall.add_child(col)
	lab.add_child(wall)
	p._q = true
	p._c = true
	var gains := {}
	audio.weapon_voice_started.connect(func(key):
		# With a fixed simulation clock the previous wall impact may still
		# be playing. Measure only the channel submitted on this tick.
		for slot in audio._voices.size():
			if audio._started_frames[slot] == Engine.get_physics_frames() and audio._voice_groups[slot] == key:
				var voice = audio._voices[slot]
				if voice.playing and voice.stream == audio._groups[key][0]:
					gains[String(key).trim_prefix(PREFIX)] = voice.volume_db)
	for distance in [6.0,18.0,40.0,0.9]:
		gains.clear()
		wall.global_position = p.global_position + Vector3(0,2,distance)
		for i in 20: await physics_frame
		cues.clear()
		ticks.clear()
		var observed_impact := false
		p.attack(true)
		for i in 150:
			await physics_frame
			if i==2: p.attack(false)
			# Compare against the actual contact on every tick of flight.
			# Shorter flight time can move the blast ahead of the first reload click.
			if not observed_impact:
				observed_impact = r.rocket.detonated
				check(cues.has("impact") == observed_impact, "detonation sync " + str([distance, i]))
			if i==3 and distance>5.:
				check(cues==["shoot"],"premature impact")
			if i==24 and distance <= 6.0:
				check(ticks.size()==2 and (ticks[1]-ticks[0])==(9 if distance>5. else 0),"impact tick")
				check(cues==["shoot","impact"],"flight cues")
				check(audio._space_current!=null and audio._space_current.stream.get_length()>1.4 and
					audio._space_current.global_position.distance_to(r.rocket.cursor)<0.001,"spatial decay")
			if i == 24 and distance <= 6.0:
				check(is_equal_approx(audio._space_current.volume_db, -9.0), "near tail")
			if i == 85 and distance > 6.0:
				check(is_equal_approx(audio._space_current.volume_db, gains.get("impact", -99.0)), "far tail")
		print("ROCKET_MIX ", distance, " ", gains)
		var order := ["shoot","impact","reload_empty_0","reload_empty_1","reload_empty_2","reload_empty_3"]
		if distance > 6.0:
			check(gains.get("impact", -99.0) > -2.0 and gains.get("impact", 2.0) <= 1.0, "far impact")
			check(gains.get("reload_empty_0", 0.0) < -16.0, "overlapping click")
			check(is_equal_approx(gains.get("reload_empty_1", 0.0), -15.0), "next click recovered")
		else:
			check(is_equal_approx(gains.get("impact", 0.0), -9.0), "close impact")
			check(is_equal_approx(gains.get("reload_empty_1", 0.0), -15.0), "clean reload")
		check(is_equal_approx(gains.get("reload_empty_3", 0.0), -15.0), "recovered click")
		check(cues == order, "reload " + str(distance))
	# A borrowed impact channel must also trigger the decay at the new position.
	audio.reset()
	var probe := Vector3(2,1,2)
	var borrowed = audio._play_borrowed_contact(StringName(PREFIX+"impact"),probe,-9.0)
	check(borrowed and audio._space_current!=null and audio._space_current.global_position.is_equal_approx(probe),"borrowed decay")
	cues.clear()
	lab._set_combat_audio(false)
	p.attack(true)
	for i in 8: await physics_frame
	p.attack(false)
	check(cues.is_empty() and r.rocket.detonated,"muted wall")
	print("ROCKET_AUDIO ", failures)
	lab.free()
	# Fixed FPS advances simulated timers faster than the Dummy mixer.
	var deadline := Time.get_ticks_msec() + 260
	while Time.get_ticks_msec() < deadline:
		OS.delay_msec(5)
		await process_frame
	quit(int(not failures.is_empty()))

extends SceneTree
## PC only. The Dummy mixer advances in wall time, physics at 60 Hz.
var cues := {}
var failures := []
var max_playing := 0
var stable := []
var memory_min := 0
var memory_max := 0

func _initialize():
	run.call_deferred()

func heard(key: StringName):
	if String(key).begins_with("rifle_Rocket Jumper_"):
		var cue := String(key).trim_prefix("rifle_Rocket Jumper_")
		cues[cue] = cues.get(cue, 0) + 1

func run():
	if AudioServer.get_driver_name() != "Dummy" or Engine.physics_ticks_per_second != 60:
		quit(2)
		return
	seed(1234)
	var args := OS.get_cmdline_user_args()
	var cycles := clampi(int(args[0]), 6, 300) if args.size() else 12
	var lab = load("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	var p = lab.player
	p.scripted_input = true
	lab._set_combat_audio(true)
	var audio = lab._combat_audio
	audio.weapon_voice_started.connect(heard)
	for i in 15: await physics_frame
	var menu = lab.get_node("HUD/Weapon")
	menu.select(lab.Weapon.ROCKET_JUMPER)
	menu.item_selected.emit(menu.selected)
	var r = lab._rifle
	var rocket = r.rocket
	var group = lab.get_node("Zombies")
	group._load_baby_assets()
	if not group.prepare_mossy_wave():
		quit(2)
		return
	group.corpse_lifetime = 1.2
	p._q = true
	p._c = true
	for i in 24: await physics_frame
	var base: Vector3 = p.global_position
	print("ROUND_COLUMNS cycle spawn_us hit_us first_peak_ragdoll_us median_us p95_us max_us ragdolls blast_instances remaining nodes orphans resources static_bytes weapon_slots")
	for cycle in cycles:
		var actors := []
		var before := Time.get_ticks_usec()
		for i in 3:
			var pos := base + Vector3([0.,-1.05,1.05][i],0,5.0)
			group._spawn_at(pos, base, p, lab.get_node("CombatEffects"), true, i==1, i==2)
			var a = group.get_child(-1)
			a._play_loop(a.IDLE)
			a.investigate_shot(base, Engine.get_physics_frames())
			a.health = 1
			actors.append(a)
		var spawn_us := Time.get_ticks_usec() - before
		cues.clear()
		var peak := 0
		var blast := 0
		var shot := -1
		var rag_us := 0
		var times := PackedInt64Array()
		for tick in 150:
			if tick==6: p.attack(true)
			if tick==9: p.attack(false)
			var start := Time.get_ticks_usec()
			await physics_frame
			var dt := Time.get_ticks_usec()-start
			times.append(dt)
			if rocket.detonated and shot < 0:
				shot = tick
			var running := 0
			for a in actors:
				if is_instance_valid(a) and a.ragdoll.running: running+=1
			if running>peak:
				peak = running
				rag_us = dt
			blast = maxi(blast, rocket.mm.visible_instance_count)
			if tick==36:
				for a in actors:
					if not is_instance_valid(a) or a.health>0 or a._hit_index!=1:
						failures.append(["contact",cycle])
			var playing := 0
			for voice in audio._voices: playing+=int(voice.playing)
			max_playing = maxi(max_playing,playing)
		for key in ["shoot","impact","reload_empty_0","reload_empty_1","reload_empty_2","reload_empty_3"]:
			if cues.get(key,0)!=1: failures.append(["voice",cycle,key,cues.get(key,0)])
		if peak!=3 or shot<0 or r.ammo!=1 or r.reload_time>=0 or group.get_child_count()!=0:
			failures.append(["cycle",cycle,peak,shot,r.ammo,group.get_child_count()])
		if rocket.is_physics_processing() or rocket.fx.visible or rocket.mm.visible_instance_count or rocket.stream.visible_instance_count or not rocket._live.is_empty():
			failures.append(["cleanup",cycle])
		var impact_us := times[shot] if shot>=0 else -1
		times.sort()
		var memory := OS.get_static_memory_usage()
		var counts := [get_node_count(), int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
			int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)), audio._voices.size()]
		# Allow the voice pool and delayed clip preparation to settle before comparing.
		if cycle == 10:
			stable = counts
			memory_min = memory
			memory_max = memory
		if cycle >= 10:
			memory_min = mini(memory_min, memory)
			memory_max = maxi(memory_max, memory)
			if counts[0] > stable[0]+2 or counts[1] > stable[1] or counts[3] > stable[3]:
				failures.append(["pool growth", cycle, counts])
		print("ROUND ", [cycle,spawn_us,impact_us,rag_us,times[75],times[142],times[-1],peak,blast,
			group.get_child_count(),counts[0],counts[1],counts[2],memory,counts[3]])
		if not failures.is_empty():
			break
	if cycles > 10:
		print("STATIC_RANGE_BYTES ",[memory_min,memory_max])
	lab._set_combat_audio(false)
	lab.free()
	for i in 24:
		OS.delay_msec(10)
		await process_frame
	print("SOAK ",cycles," peak playing ",max_playing," failures=",failures)
	quit(int(not failures.is_empty()))

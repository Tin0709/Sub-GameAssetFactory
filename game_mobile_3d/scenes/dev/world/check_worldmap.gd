extends SceneTree
## Read back the final gameplay lighting, including compositor overrides.
const Track=preload("../map_and_gameplay/forest_track.gd")
const Clock=preload("forest_clock.gd")
func _initialize():
	run.call_deferred()
func run():
	var args=OS.get_cmdline_user_args()
	var level=load("res://scenes/WorldMap.tscn").instantiate()
	root.add_child(level)
	current_scene=level
	for i in 40:await process_frame
	var sc=level.showcase
	sc.cycle_enabled=false
	var camera=level.get_node("Camera3D")
	var env=level.get_node("WorldEnvironment").environment
	print("WREF ",sc.forest_active()," ",sc._biome_profile.resource_path," camera ",camera.size," ",camera.position-level.player.position," msaa ",root.msaa_3d," sky ",env.sky)
	level.get_node("HUD").hide()
	var frames=[]
	var prior=Clock.local()
	var record="sample" in args
	var checks=[720,721,722,930,1140,1180,1260,1320,0,390]
	for minute in (range(1440) if record else checks):
		sc.set_hour(minute/60.)
		for i in (2 if record and minute%60!=0 else 8):await process_frame
		for attempt in 16:
			if sc.phase_finish.active==(sc.phase_finish.phase_weight(sc.hour)>0.):break
			await process_frame
		if sc.phase_finish.active!=(sc.phase_finish.phase_weight(sc.hour)>0.):
			printerr("WREF unsettled ",minute)
			quit(1)
			return
		await RenderingServer.frame_post_draw
		var row=Clock.read(level)
		if not sc.mist.visible or not sc.mist.failure().is_empty() or not is_equal_approx(sc.hour,minute/60.) or row.sky[Track.SKY.size()+2]!=Environment.TONE_MAPPER_FILMIC:
			printerr("WREF invalid ",minute," ",row.sky)
			quit(1)
			return
		if record:frames.append(row)
		if minute not in checks:continue
		var mismatch=[]
		if not prior.is_empty():
			for key in row:
				if row[key]==prior[minute][key]:continue
				if key=="mist":
					for k in row.mist:
						if row.mist[k]!=prior[minute].mist.get(k):
							mismatch.append([k,row.mist[k],prior[minute].mist.get(k)])
				else:mismatch.append(key)
		print("WREF ",minute," ",mismatch)
		root.get_texture().get_image().save_jpg(args[0]+"/source-%04d.jpg"%minute,.94)
	if record:
		var file=FileAccess.open_compressed(Clock.FILE+".partial",FileAccess.WRITE,FileAccess.COMPRESSION_ZSTD)
		file.store_var(frames)
		file.close()
		if DirAccess.rename_absolute(ProjectSettings.globalize_path(Clock.FILE+".partial"),ProjectSettings.globalize_path(Clock.FILE))!=OK:
			quit(1)
			return
		print("WREF cached ",frames.size())
	quit()

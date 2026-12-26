extends "res://tests/creek_048b.gd"
func run():
	var args=OS.get_cmdline_user_args()
	mode=args[1]
	base_dir=args[0]
	out=base_dir+"/"+mode
	DirAccess.make_dir_recursive_absolute(out)
	var pack="CP07" if mode.begins_with("base") else ""
	if pack!="" and not ProjectSettings.load_resource_pack(base_dir+"/"+pack+".zip"):
		quit(1)
		return
	lab=load("res://scenes/dev/architecture/ArchitectureLab.tscn").instantiate()
	lab.set_meta("review_dir",out+"/local")
	root.add_child(lab)
	current_scene=lab
	u=lab.workbench
	u.sticky=false
	lab.foreground=true
	lab.active_fps=120
	OS.low_processor_usage_mode=false
	if not args.has("--church"):u.nav.go("town" if pack!="" else "house8")
	s=lab.street
	vp=root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp,true)
	await wait_frames(45)
	if mode=="shell":
		await photo()
		print("END shell")
		quit(int(fail))
		return
	if mode.ends_with("_active"):
		lab.set_process(false)
		OS.low_processor_usage_mode=false
		Engine.max_fps=120
	if mode.begins_with("bench") or pack!="":await benchmark(pack)
	else:await photo()
	if s.lens==3:s.set_lens(1)
	if not u.inspector:await press(KEY_I)
	panel=u.inspector
	dump_geometry()
	await inventory()
	if pack=="" and not mode.begins_with("bench"):await studio()
	panel.leave()
	await wait_frames(4)
	print("END ",mode," ",fail)
	quit(int(fail))


func photo():
	check(u.nav.current()=="house8" and u.nav.stage()=="CP08","destination")
	s.command("fresh")
	var b=s.home()
	lab.get_node("Interface").hide()
	for mins in [720,1260,480,1080,910]:
		if mode=="shell" and mins not in [720,1260]:continue
		lab.lighting.set_minutes(mins)
		u.nav.go("house8")
		s.lighting()
		var f=str(mins)
		print("HOUR ",mins," ",b.mat.get_shader_parameter("parish_sun"))
		await shot47(f,12)
		for j in b.shots.size():
			if mins not in [720,1260] and not j in [0,1,3,4,10,12,14]:continue
			if mode=="shell" and j not in [0,1,3,9,10,11,12,13,14,19]:continue
			u.action("shot"+str(j))
			await shot47(f+"_"+str(j),6)
		if mode!="shell":
			b.tint=false
			s.lighting()
			for j in [1,3,4,12]:
				u.action("shot"+str(j))
				await shot47(f+"off"+str(j),5)
			b.tint=true
			s.lighting()
	lab.get_node("Interface").show()
func benchmark(_pack):pass
func studio():pass

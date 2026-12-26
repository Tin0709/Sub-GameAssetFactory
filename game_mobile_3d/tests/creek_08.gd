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
	if mode.begins_with("bench"):
		panel.switch_mode(true)
		panel.pick("house8/creek.upright/choir")
		await sample48("solo",panel.view.cam)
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
	lab.lighting.set_minutes(830)
	for state in ["fresh","aged"]:
		s.command(state)
		s.lighting()
		for j in [4,5,6,10,18,12,1,14,24,25,26]:
			u.action("shot"+str(j))
			await shot47(state+str(j),8)
	s.command("fresh")
	s.next_stop(2)
	await shot47("play",48)
	check(b.cover.hidden,"roof")
	s.pov()
	await shot47("eyes",46)
	check(not b.cover.hidden,"restore")
	s.pov()
	s.set_lens(1)
	s.focus_level(0)
	await shot47("plan",46)
	if not s.covered:s.command("roof")
	u.nav.go("house8")
	lab.get_node("Interface").show()
	await shot47("interface",42)
	s.command("story")
	check(b.refuge and b.exchange[0].disabled and not b.extras[0].disabled,"cots")
	s.command("story")
	check(not b.refuge and not b.exchange[0].disabled and b.extras[0].disabled,"pews")
func benchmark(pack):
	for k in ["town","night","shadow","east","mill","dusk"]:
		if pack=="CP048B" and k in ["west","play","office"]:continue
		u.nav.go("house2" if k in ["play","office"] else "town")
		lab.lighting.set_minutes(1290 if k in ["night","dark","shadow","office"] else 720)
		s.command("fresh")
		s.circuit=4 if k=="dark" else 0
		s.lighting()
		if k=="east" or k=="west":
			s.target=Vector3(57.,1.,-16.) if k=="east" else Vector3(-76.,1.,4.)
			s.orbit=2.54 if k=="east" else .46
			s.pitch=.547
			s.zoom=2.53 if k=="east" else 2.15
		if k in ["mill","dusk"]:
			lab.lighting.set_minutes(781 if k=="mill" else 1260)
			s.lighting()
			s.target=Vector3(14.,4.,41.)
			s.pitch=.45
			s.orbit=PI+.54
			s.zoom=.989
		if k=="play":s.next_stop(1)
		if k=="office":s.review.inspect(s,2)
		s.frame_view()
		var shadows=lab.lighting.sun.shadow_enabled
		if k=="shadow":lab.lighting.sun.shadow_enabled=false
		await sample48(k,s.view)
		lab.lighting.sun.shadow_enabled=shadows
	if pack!="":return
	u.nav.go("house8")
	s.command("fresh")
	var compare=["nave","plain","gold","goldoff","indoor","darkglass"]
	if mode.begins_with("bench2"):
		compare=["plain","nave","goldoff","gold","darkglass","indoor"]
	for k in compare+["follow","eyes"]:
		lab.lighting.set_minutes(910 if k in ["gold","goldoff"] else 1260 if k in ["indoor","darkglass"] else 720)
		s.home().tint=k not in ["plain","goldoff","darkglass"]
		if k=="follow":s.next_stop(2)
		elif k=="eyes":s.pov()
		else:s.review.inspect(s,1)
		s.lighting()
		await sample48(k,s.view)
	s.pov()
func studio():
	panel.switch_mode(true)
	for name in ["pew/0-1","pulpit/chancel","upright/choir","headstone/1-1","foldseat/0-1","percolator/urn","reliefcot/1","parishboard/foyer","parish_sign/road","deskphone/study"]:
		var id="house8/creek."+name
		panel.pick(id)
		check(panel.r.uid==id,"pick "+id)
		await shot47(name.get_slice("/",0),10)

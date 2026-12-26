extends "res://tests/creek_048b.gd"
func run():
	var args=OS.get_cmdline_user_args()
	mode=args[1]
	base_dir=args[0]
	out=base_dir+"/"+mode
	DirAccess.make_dir_recursive_absolute(out)
	var pack="CP08" if mode.begins_with("base") else ""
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
	if not args.has("--farm"):u.nav.go("town" if pack!="" else "farm")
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
		panel.pick("house11/creek.fieldmaster/tractor")
		await sample48("solo",panel.view.cam)
	if pack=="" and not mode.begins_with("bench"):await studio()
	panel.leave()
	await wait_frames(4)
	print("END ",mode," ",fail)
	quit(int(fail))


func photo():
	check(u.nav.current()=="farm" and u.nav.stage()=="CP09","route")
	await shot47("interface",12)
	lab.get_node("Interface").hide()
	for hour in [720,1260,480,910,1080,831]:
		if mode=="first" and hour!=720:continue
		s.command("aged" if hour==831 else "fresh")
		lab.lighting.set_minutes(hour)
		u.nav.go("farm")
		s.lighting()
		var f=str(hour)
		await shot47(f,13)
		for i in [9,10,11]:
			u.nav.go("house"+str(i))
			var b=s.home()
			var key=f+"_"+str(i)
			await shot47(key,9)
			for j in b.shots.size():
				if hour not in [720,1260,831] and j not in [0,1,4,8,9,13]:continue
				u.action("shot"+str(j))
				await shot47(key+"_"+str(j),6)
				if i==10 and j in [1,8,13]:
					b.shafts=false
					s.lighting()
					await shot47(key+"x"+str(j),4)
					b.shafts=true
					s.lighting()
	s.command("fresh")
	lab.lighting.set_minutes(810)
	for i in [9,10,11]:
		u.nav.go("house"+str(i))
		s.lighting()
		s.next_stop(1)
		await shot47("play"+str(i),49)
		check(s.home().cover.hidden,"roof"+str(i))
		s.pov()
		await shot47("eye"+str(i),45)
		check(not s.home().cover.hidden,"eyes"+str(i))
		s.pov()
		for j in (2 if i<11 else 1):
			s.focus_level(j)
			s.zoom=.972
			await shot47("plan"+str(i)+"_"+str(j),45)
			if i<11:check(s.home().storey.hidden==(j==0),"level"+str(i))
		if not s.covered:s.command("roof")
	u.nav.go("town")
	s.zoom=7.93
	s.orbit=.45
	s.pitch=.794
	s.target=Vector3(55.,0.,0.)
	s.frame_view()
	await shot47("world",42)
	lab.get_node("Interface").show()

func studio():
	panel.switch_mode(true)
	for suffix in ["9/creek.swing/east","9/creek.preserves/pantry","10/creek.hay/field1","10/creek.feed/2","10/creek.repair/barn","11/creek.fieldmaster/tractor","11/creek.barrow/bay","11/creek.ruralmail/road","11/creek.holloway/road","11/creek.stocktank/pen","11/creek.skid/skid"]:
		var id="house"+suffix
		panel.pick(id)
		check(panel.r.uid==id,"pick "+id)
		await shot47(suffix.get_slice(".",1).get_slice("/",0),10)

func benchmark(pack):pass

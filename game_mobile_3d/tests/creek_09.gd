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
		lab.get_node("Interface").hide()
		await valley()
		print("END shell")
		quit(int(fail))
		return
	if mode.ends_with("_active"):
		lab.set_process(false)
		OS.low_processor_usage_mode=false
		Engine.max_fps=120
	if mode.contains("east_"):
		u.nav.go("town")
		lab.lighting.set_minutes(720)
		s.command("fresh")
		s.lighting()
		s.target=Vector3(57.,1.,-16.)
		s.orbit=2.54
		s.pitch=.547
		s.zoom=2.53
		s.frame_view()
		await sample48("east",s.view)
		print("END east")
		quit(int(fail))
		return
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
	await valley()

func valley():
	s.command("fresh")
	lab.lighting.set_minutes(810)
	u.nav.go("town")
	s.lighting()
	s.zoom=7.527
	s.orbit=.156
	s.pitch=.899
	s.target=Vector3(51.,0.,-3.)
	s.frame_view()
	await shot47("world",42)
	lab.get_node("Interface").show()

func studio():
	panel.switch_mode(true)
	for suffix in ["9/creek.swing/east","9/creek.preserves/pantry","10/creek.hay/field1","10/creek.hayfork/west","10/creek.feed/2","10/creek.repair/barn","11/creek.fieldmaster/tractor","11/creek.barrow/bay","11/creek.ruralmail/road","11/creek.holloway/road","11/creek.stocktank/pen","11/creek.skid/skid"]:
		var id="house"+suffix
		panel.pick(id)
		check(panel.r.uid==id,"pick "+id)
		await shot47(suffix.get_slice(".",1).get_slice("/",0),10)

func benchmark(pack):
	for k in ["town","night","shadow","east"]:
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
		s.frame_view()
		var shadows=lab.lighting.sun.shadow_enabled
		if k=="shadow":lab.lighting.sun.shadow_enabled=false
		await sample48(k,s.view)
		lab.lighting.sun.shadow_enabled=shadows
	if pack!="":return
	var sequence=["farm","moon","aged","house","bed","barn","plain","gold","nightbarn","broken","props","empty","tractor","field","bare"]
	if mode.begins_with("bench2"):sequence.reverse()
	for k in sequence+["follow","eyes"]:
		var site="farm"
		if k in ["house","bed"]:site="house9"
		if k in ["barn","plain","gold","nightbarn","broken","follow","eyes"]:site="house10"
		if k in ["props","empty","tractor","field","bare"]:site="house11"
		if k!="eyes":u.nav.go(site)
		s.command("aged" if k in ["aged","broken"] else "fresh")
		lab.lighting.set_minutes(1260 if k in ["moon","bed","nightbarn"] else 1080 if k=="gold" else 910 if site=="house10" else 720)
		s.plan.homes[10].shafts=k!="plain"
		var yard=s.plan.homes[11]
		yard.layers.kit.visible=k!="empty"
		yard.layers.crop.visible=k!="bare"
		if k=="follow":s.next_stop(1)
		elif k=="eyes":s.pov()
		elif site!="farm":
			var angle=2 if site=="house9" else 1 if site=="house10" else 0 if k=="tractor" else 7 if k in ["field","bare"] else 9
			s.review.inspect(s,angle)
		s.lighting()
		s.frame_view()
		await sample48(k,s.view)
	s.pov()

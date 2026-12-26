extends "res://tests/creek_048b.gd"
func run():
	var args=OS.get_cmdline_user_args()
	mode=args[1]
	base_dir=args[0]
	out=base_dir+"/"+mode
	DirAccess.make_dir_recursive_absolute(out)
	var pack="CP09" if mode.begins_with("base") else ""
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
	if not args.has("--rural"):u.nav.go("town" if pack!="" else "rural")
	s=lab.street
	vp=root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp,true)
	await wait_frames(45)
	if mode.ends_with("_active"):
		lab.set_process(false)
		OS.low_processor_usage_mode=false
		Engine.max_fps=120
	if mode=="aerial":
		lab.get_node("Interface").hide()
		await aerial()
		print("END aerial ",fail)
		quit(int(fail))
		return
	if mode.begins_with("refine"):
		for key in ["aged","dark"]:
			u.nav.go("rural" if key=="aged" else "corn")
			s.command("aged")
			lab.lighting.set_minutes(720 if key=="aged" else 1260)
			if key=="dark":s.set_lens(3)
			s.lighting()
			await sample48(key,s.view)
		print("END refine ",fail)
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
		panel.pick("house12/creek.plough/iron")
		await sample48("solo",panel.view.cam)
	if pack=="" and not mode.begins_with("bench"):await studio()
	panel.leave()
	await wait_frames(4)
	print("END ",mode," ",fail)
	quit(int(fail))


func photo():
	check(u.nav.current()=="rural" and u.nav.stage()=="CP10","route")
	await shot47("interface",12)
	lab.get_node("Interface").hide()
	var land=s.plan.country
	for hour in [720,1260,480,1080,831,832]:
		if mode=="first" and hour!=720:continue
		s.command("aged" if hour==831 else "fresh")
		lab.lighting.set_minutes(831 if hour==832 else hour)
		check(lab.lighting.minutes==(831 if hour==832 else hour),"time "+str(hour))
		for site in land.LOOKS.keys()+["house12","farm"]:
			u.nav.go(site)
			s.lighting()
			var key=str(hour)+"_"+site
			await shot47(key,8)
			if site=="house12":
				for j in 6:
					s.review.inspect(s,j)
					await shot47(key+"_"+str(j),8)
		if hour in [720,831,832,1080]:
			for key in ["corn","wheat","mead","gravel","brook","grove","stubble","house12"]:
				u.nav.go(key)
				s.set_lens(3)
				if key=="house12":s.next_stop(1)
				await shot47(str(hour)+"_play"+key,33)
				s.pov()
				await shot47(str(hour)+"_eye"+key,27)
				s.pov()
	s.command("fresh")
	u.nav.go("house12")
	for minute in [517,720,932]:
		lab.lighting.set_minutes(minute)
		s.review.inspect(s,3)
		s.target=s.home().to_global(Vector3(-3.28,2.05,4.94))
		s.orbit=-1.223
		s.pitch=.214
		s.frame_view()
		await shot47("light"+str(minute),11)
		s.home().shafts=false
		s.frame_view()
		await shot47("unlit"+str(minute),8)
		s.home().shafts=true
	await aerial()
	await compare_land()

func aerial():
	lab.lighting.set_minutes(810)
	u.nav.go("town")
	s.lighting()
	s.zoom=10.957
	s.orbit=.006
	s.pitch=1.195
	s.target=Vector3(152.,4.,-20.)
	s.frame_view()
	await shot47("world",35)
	for hour in [455,1110,1260]:
		lab.lighting.set_minutes(hour)
		s.lighting()
		await shot47("sky"+str(hour),11)

func compare_land():
	# Matched sun, viewpoint and movement when inspecting the landforms.
	lab.lighting.set_minutes(810)
	s.lighting()
	u.nav.go("terrace")
	for i in [1,0,2]:
		s.command("r100"+str(i))
		await shot47("terrain"+str(i),11)
		s.set_lens(2)
		s.target=s.plan.country.to_global(Vector3(73.,8.1,85.))
		s.pitch=.265
		s.orbit=.507
		s.frame_view()
		await shot47("slope"+str(i),10)
		u.nav.go("terrace")
	u.nav.go("blades")
	s.set_lens(3)
	for i in 3:
		s.command("r101"+str(i))
		await shot47("leaf"+str(i),18)
	for i in 4:
		s.command("r102"+str(i))
		await shot47("tier"+str(i),12)
	lab.get_node("Interface").show()

func studio():
	panel.switch_mode(true)
	for item in ["plough/iron","bivouac/north"]:
		var id="house12/creek."+item
		panel.pick(id)
		check(panel.r.uid==id,"pick "+id)
		await shot47(item.get_slice("/",0),9)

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
	u.nav.go("farm")
	s.lighting()
	await sample48("farm",s.view)
	if pack!="":return
	var sequence=["rural","moon","aged","wheat","corn","stubble","mead","brook","grove","house12","broken","low","high","bare","still","cross","stem","shadows","wheat0","wheat1","wheat3","embankment","dark","soil","blade","hybrid"]
	if mode.begins_with("bench2"):sequence.reverse()
	var land=s.plan.country
	for k in sequence+["follow","eyes"]:
		var site=k if k in land.LOOKS or k=="house12" else "corn"
		if k in ["moon","aged"]:site="rural"
		if k in ["broken"]:site="house12"
		if k in ["embankment"]:site="brook"
		if k.begins_with("wheat"):site="wheat"
		if k in ["soil","blade","hybrid"]:site="terrace"
		u.nav.go(site)
		s.command("aged" if k in ["aged","broken","dark"] else "fresh")
		lab.lighting.set_minutes(1260 if k in ["moon","dark"] else 720)
		land.change([{"soil":0,"blade":1}.get(k,2),{"cross":0,"stem":1}.get(k,2),{"low":1,"high":3,"bare":0,"wheat0":0,"wheat1":1,"wheat3":3}.get(k,2),0. if k=="still" else 1.])
		if site in ["corn","wheat","stubble","mead","brook","grove"]:
			s.set_lens(3)
			if k in ["embankment","eyes"]:s.pov()
		if k=="broken":s.review.inspect(s,1)
		s.lighting()
		s.frame_view()
		var shadows=lab.lighting.sun.shadow_enabled
		if k=="shadows":lab.lighting.sun.shadow_enabled=false
		if k in ["follow","eyes"]:await sample_walk(k,s.view)
		else:await sample48(k,s.view)
		lab.lighting.sun.shadow_enabled=shadows

func sample_walk(label,cam):
	await wait_frames(60)
	var rows48=[]
	var from=s.player.position
	Input.action_press("move_forward")
	var last=Time.get_ticks_usec()
	for i in 300:
		await RenderingServer.frame_post_draw
		var tick=Time.get_ticks_usec()
		var row=[(tick-last)*.001,RenderingServer.viewport_get_measured_render_time_cpu(vp),RenderingServer.viewport_get_measured_render_time_gpu(vp)]
		last=tick
		for group in [Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_TYPE_SHADOW]:
			for field in [Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME]:
				row.append(root.get_render_info(group,field))
		row.append(Performance.get_monitor(Performance.MEMORY_STATIC)/1048576.)
		for field in [RenderingServer.RENDERING_INFO_VIDEO_MEM_USED,RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED]:
			row.append(RenderingServer.get_rendering_info(field)/1048576.)
		rows48.append(row)
	Input.action_release("move_forward")
	var walked=from.distance_to(s.player.position)
	print("MOTION ",label," ",walked)
	check(walked>6.,"motion "+label)
	write_data(label,rows48)
	print("PERF ",label,rows48[140])
	await shot47(label)

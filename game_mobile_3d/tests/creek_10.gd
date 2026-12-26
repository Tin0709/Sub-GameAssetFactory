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
		lab.lighting.set_minutes(mini(831,hour))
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
	lab.lighting.set_minutes(810)
	u.nav.go("town")
	s.lighting()
	s.zoom=11.53
	s.orbit=.06
	s.pitch=1.12
	s.target=Vector3(152.,4.,-5.)
	s.frame_view()
	await shot47("world",35)
	u.nav.go("terrace")
	for i in [2,1,0,2]:
		s.command("r100"+str(i))
		await shot47("terrain"+str(i),11)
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
	pass


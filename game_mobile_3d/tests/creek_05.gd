extends "res://tests/creek_048b.gd"

func run():
	var args=OS.get_cmdline_user_args()
	mode=args[1]
	base_dir=args[0]
	out=base_dir+"/"+mode
	DirAccess.make_dir_recursive_absolute(out)
	var old=mode.begins_with("base")
	if old and not ProjectSettings.load_resource_pack(base_dir+"/CP048B.zip"):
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
	if not args.has("--pine"):u.nav.go("house2" if old else "house3")
	s=lab.street
	vp=root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp,true)
	await wait_frames(32)
	Engine.max_fps=120
	lab.set_process(false)
	OS.low_processor_usage_mode=false
	if mode.begins_with("bench") or old:
		await measure5(old)
	else:
		await album()
	if s.lens==3:s.set_lens(1)
	if not u.inspector:await press(KEY_I)
	panel=u.inspector
	dump_geometry()
	await inventory()
	if not old:
		panel.switch_mode(true)
		panel.pick("house3/creek.pine_sign/approach")
		await shot47("studio")
		for item in [["dial/101","phone"],["checkin/desk","desk"],["case/102","bag"],["shower_rail/102","shower"],["ptac/102","ac"],["linen/wash","linen"]]:
			var uid="house3/creek."+item[0]
			panel.pick(uid)
			check(panel.r.uid==uid,"studio "+uid)
			await shot47(item[1])
	panel.leave()
	await wait_frames(4)
	print("END ",mode," ",fail)
	quit(int(fail))

func measure5(old):
	for k in ["town","night","alder","finch","east","eastNight"]:
		u.nav.go("town" if k in ["town","night","east","eastNight"] else k)
		lab.lighting.set_minutes(1290 if k in ["night","eastNight"] else 720)
		s.command("fresh")
		if k.begins_with("east"):
			s.target=Vector3(57.,1.,-16.)
			s.orbit=2.54
			s.pitch=.547
			s.zoom=2.53
		s.frame_view()
		s.lighting()
		await sample48(k,s.view)
	if mode.ends_with("2"):
		for h in [770,1240]:
			lab.lighting.set_minutes(h)
			s.target=Vector3(66.,1.,-20.)
			s.orbit=2.984
			s.pitch=.785
			s.zoom=1.98
			s.frame_view()
			s.lighting()
			await shot47("highway"+str(h),35)
	if not old:
		u.nav.go("house3")
		lab.lighting.set_minutes(720)
		s.lighting()
		await sample48("court",s.view)
		s.next_stop(2)
		await wait_frames(64)
		await sample48("room",s.view)
		if mode.ends_with("2"):
			s.review.inspect(s,10)
			lab.lighting.set_minutes(1260)
			for state in ["fresh","aged"]:
				s.command(state)
				s.lighting()
				await shot47(state+"102",55)

func album():
	check(u.nav.current()=="house3","opening")
	var b=s.home()
	check(u.nav.stage()=="CP05" and u.nav.entries().has("house3"),"route")
	s.command("fresh")
	lab.lighting.set_minutes(780)
	s.lighting()
	await shot47("front",28)
	for h in [780,1260]:
		lab.lighting.set_minutes(h)
		s.lighting()
		var k="day" if h==780 else "night"
		s.set_lens(1)
		await shot47(k,50)
		for i in b.shots.size():
			u.action("shot"+str(i))
			check(s.review.shot==i,"camera "+str(i))
			await shot47(k+str(i),12)
		s.next_stop(0)
		await shot47(k+"play",42)
		s.next_stop(1)
		await shot47(k+"lobby",59)
		s.next_stop(2)
		await shot47(k+"inside",65)
		check(b.cover.hidden,"roof hidden")
		s.pov()
		await shot47(k+"eyes",64)
		check(not b.cover.hidden,"roof restored")
		s.next_stop(7)
		await shot47(k+"porch",39)
		s.set_lens(1)
		s.focus_level(0)
		await shot47(k+"plan",66)
		if not s.covered:s.command("roof")
	for state in ["fresh","aged"]:
		s.command(state)
		lab.lighting.set_minutes(941)
		s.set_lens(1)
		s.lighting()
		await shot47(state,58)
		s.review.inspect(s,1)
		await shot47(state+"desk")
		s.review.inspect(s,10)
		await shot47(state+"walk")
	s.command("fresh")

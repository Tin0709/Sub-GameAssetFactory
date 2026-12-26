extends "res://tests/creek_048b.gd"
func run():
	var args=OS.get_cmdline_user_args()
	mode=args[1]
	base_dir=args[0]
	out=base_dir+"/"+mode
	DirAccess.make_dir_recursive_absolute(out)
	var pack="CP06" if mode.begins_with("base") else ""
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
	if not args.has("--shops"):u.nav.go("town" if pack!="" else "row")
	s=lab.street
	vp=root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp,true)
	await wait_frames(45)
	if mode.begins_with("bench") or pack!="":await measure6(pack)
	else:await tour6()
	if s.lens==3:s.set_lens(1)
	if not u.inspector:await press(KEY_I)
	panel=u.inspector
	dump_geometry()
	await inventory()
	if pack=="" and not mode.begins_with("bench"):await studio6()
	panel.leave()
	await wait_frames(4)
	print("END ",mode," ",fail)
	quit(int(fail))

func measure6(pack):
	for k in ["town","night","dark","shadow","east","west","play","office","mill","dusk"]:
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
			s.target=Vector3(-44.,1.53,35.)
			s.pitch=.45
			s.orbit=PI+.36
			s.zoom=1.16
		if k=="play":s.next_stop(1)
		if k=="office":s.review.inspect(s,2)
		s.frame_view()
		var shadows=lab.lighting.sun.shadow_enabled
		if k=="shadow":lab.lighting.sun.shadow_enabled=false
		await sample48(k,s.view)
		lab.lighting.sun.shadow_enabled=shadows
	if pack=="":await station6()

func tour6():
	check(u.nav.current()=="row" and u.nav.stage()=="CP07","entry")
	s.command("fresh")
	for h in [780,1095,1260]:
		var k={780:"day",1095:"evening",1260:"night"}[h]
		lab.lighting.set_minutes(h)
		u.nav.go("row")
		await shot47(k,24)
		for i in 3:
			var id="house"+str(i+5)
			u.nav.go(id)
			check(u.nav.current()==id,"nav "+id)
			var b=s.home()
			var f=k+str(i)
			await shot47(f,21)
			for j in b.shots.size():
				if (mode=="shell" or h==1095) and j not in [0,1,6]:continue
				u.action("shot"+str(j))
				check(s.review.shot==j,"preset")
				await shot47(f+"_"+str(j),5)
			if mode=="shell" or h==1095:continue
			s.next_stop(3)
			await shot47(f+"play",64)
			for j in 3:check(s.plan.homes[5+j].cover.hidden==(i==j),"independent roof")
			s.pov()
			await shot47(f+"eyes",64)
			check(not b.cover.hidden,"restore")
			s.pov()
			s.focus_level(0)
			await shot47(f+"plan",65)
			if not s.covered:s.command("roof")
			await wait_frames(60)
func station6():
	u.nav.go("house7")
	s.command("fresh")
	lab.lighting.set_minutes(1260)
	s.lighting()
	s.review.inspect(s,1)
	await sample48("vhs",s.view)
	for key in ["goods","reserve"]:s.home().layers[key].hide()
	await sample48("empty",s.view)
	for key in ["goods","reserve"]:s.home().layers[key].show()
	s.practicals.shadows=false
	s.practicals.last=Vector3.INF
	s.frame_view()
	await sample48("unshadowed",s.view)
	s.practicals.shadows=true
	s.practicals.last=Vector3.INF
	s.review.inspect(s,0)
	await sample48("glass",s.view)
	for node in s.home().layers.glass.get_children():node.hide()
	await sample48("bare",s.view)
	for node in s.home().layers.glass.get_children():node.show()
	s.next_stop(3)
	await sample48("follow",s.view)
	s.pov()
	await sample48("eyes",s.view)
func studio6():pass

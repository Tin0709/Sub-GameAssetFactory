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
	if mode=="postcards":
		await postcards()
		print("END postcards")
		quit()
		return
	if mode.ends_with("_active"):
		lab.set_process(false)
		OS.low_processor_usage_mode=false
		Engine.max_fps=120
		print("FIXED CAP ",Engine.max_fps)
	if mode.begins_with("bench") or pack!="":await measure_row(pack)
	else:await tour_row()
	if s.lens==3:s.set_lens(1)
	if not u.inspector:await press(KEY_I)
	panel=u.inspector
	dump_geometry()
	await inventory()
	if mode=="bench_active":
		panel.switch_mode(true)
		panel.pick("house7/creek.premieres/front")
		await wait_frames(10)
		await sample48("solo",panel.view.cam)
	if pack=="" and not mode.begins_with("bench"):await inspect_props()
	panel.leave()
	await wait_frames(4)
	print("END ",mode," ",fail)
	quit(int(fail))

func measure_row(pack):
	for k in ["town","night","dark","shadow","east","west","play","office","mill","dusk"]:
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
	if pack=="":await profile_shop()

func tour_row():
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
			await shot47(f+"play",40)
			for j in 3:check(s.plan.homes[5+j].cover.hidden==(i==j),"independent roof")
			s.pov()
			await shot47(f+"eyes",40)
			check(not b.cover.hidden,"restore")
			s.pov()
			s.focus_level(0)
			await shot47(f+"plan",42)
			if not s.covered:s.command("roof")
			await wait_frames(38)
	for state in ["fresh","aged"]:
		s.command(state)
		lab.lighting.set_minutes(850)
		for i in 3:
			u.nav.go("house"+str(i+5))
			s.lighting()
			for j in [[0,3],[2,4],[1,8]][i]:
				u.action("shot"+str(j))
				await shot47(state+str(i)+"_"+str(j),9)
		s.set_lens(2)
		s.target=s.home().to_global(Vector3(-.724,1.45,3.55))
		s.orbit=-.732
		s.pitch=.605
		s.frame_view()
		await shot47(state+"tapes",9)
	s.command("fresh")
	u.nav.go("row")
	var interface_node=lab.get_node("Interface")
	interface_node.hide()
	for mins in [780,1095,1260]:
		lab.lighting.set_minutes(mins)
		s.lighting()
		s.set_lens(1)
		s.orbit=PI+.19
		s.pitch=.393
		s.zoom=.798
		s.target=Vector3(-44.,2.26,34.93)
		s.frame_view()
		await shot47("street"+str(mins),16)
		s.set_lens(2)
		s.orbit=PI
		s.pitch=.087
		s.zoom=1.018
		s.target=Vector3(-44.,4.05,14.58)
		s.frame_view()
		await shot47("wide"+str(mins),8)
	interface_node.show()
	var atlas=s.home().mat.get_shader_parameter("stitch").get_image()
	if atlas.has_mipmaps():atlas.clear_mipmaps()
	var page=Image.create_empty(384,112,false,Image.FORMAT_RGBA8)
	page.fill(Color("222330"))
	for i in 38:
		page.blit_rect(atlas,Rect2i(i%12*40+4,644+i/12*40,32,24),Vector2i(6+i%10*38,2+i/10*28))
	page.resize(1536,448,Image.INTERPOLATE_NEAREST)
	page.save_webp(out+"/prints.webp",false)

func inspect_props():
	panel.switch_mode(true)
	for id in ["house5/creek.axe/hook","house5/creek.hardware_run/wall0","house6/creek.otc/aisle1","house6/creek.desk_phone/rx","house7/creek.premieres/front","house7/creek.return_slot/sidewalk"]:
		panel.pick(id)
		check(panel.r.uid==id,"pick "+id)
		await shot47(id.get_slice("/",1),10)
func profile_shop():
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

# Native viewport, no changes to trees, utilities or geometry for photography.
func postcards():
	lab.get_node("Interface").hide()
	for state in ["fresh","aged"]:
		u.nav.go("house7")
		s.command(state)
		lab.lighting.set_minutes(850)
		s.lighting()
		s.set_lens(2)
		s.actor.hide()
		s.target=s.home().to_global(Vector3(-.724,1.45,3.55))
		s.orbit=-.732
		s.pitch=.87
		s.frame_view()
		await shot47(state+"tapes",12)
	u.nav.go("row")
	s.command("fresh")
	for mins in [780,1095,1260]:
		lab.lighting.set_minutes(mins)
		s.lighting()
		s.set_lens(2)
		for i in 3:
			s.orbit=PI+[0.,.212,-.242][i]
			s.pitch=[.067,.114,.148][i]
			s.zoom=[1.317,1.244,1.204][i]
			s.target=[Vector3(-44.,3.011,19.82),Vector3(-47.3,4.256,17.85),Vector3(-40.7,4.329,18.84)][i]
			s.frame_view()
			await shot47("front"+str(i)+"_"+str(mins),9)

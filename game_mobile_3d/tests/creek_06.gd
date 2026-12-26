extends "res://tests/creek_048b.gd"
func run():
	var args=OS.get_cmdline_user_args()
	mode=args[1]
	base_dir=args[0]
	out=base_dir+"/"+mode
	DirAccess.make_dir_recursive_absolute(out)
	var pack="CP048B" if mode.begins_with("old") else "CP05" if mode.begins_with("base") else ""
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
	if not args.has("--fire"):u.nav.go("town" if pack!="" else "house4")
	s=lab.street
	vp=root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp,true)
	if mode=="clearance":await physics_frame
	else:await wait_frames(45)
	Engine.max_fps=120
	lab.set_process(false)
	OS.low_processor_usage_mode=false
	if mode=="clearance":
		for state in ["fresh","aged"]:
			s.command(state)
			await check_exit(s.home(),state)
		quit(int(fail))
		return
	if mode.begins_with("bench") or pack!="":await measure6(pack)
	else:await tour6()
	if s.lens==3:s.set_lens(1)
	if not u.inspector:await press(KEY_I)
	panel=u.inspector
	dump_geometry()
	await inventory()
	if mode.begins_with("bench"):
		panel.switch_mode(true)
		panel.pick("house4/creek.engine1/bay-a")
		await wait_frames(10)
		await sample48("solo",panel.view.cam)
	if pack=="" and not mode.begins_with("bench"):await studio6()
	panel.leave()
	await wait_frames(4)
	print("END ",mode," ",fail)
	quit(int(fail))

func measure6(pack):
	for k in ["town","night","dark","shadow","east","west","play","office"]:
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
		if k=="play":s.next_stop(1)
		if k=="office":s.review.inspect(s,2)
		s.frame_view()
		var shadows=lab.lighting.sun.shadow_enabled
		if k=="shadow":lab.lighting.sun.shadow_enabled=false
		await sample48(k,s.view)
		lab.lighting.sun.shadow_enabled=shadows
	if pack=="":await station6()

func tour6():
	check(u.nav.current()=="house4" and u.nav.stage()=="CP06","opening")
	var b=s.home()
	s.command("fresh")
	for h in [780,1260]:
		var k="day" if h==780 else "night"
		lab.lighting.set_minutes(h)
		s.lighting()
		s.set_lens(1)
		await shot47(k,72)
		check(b.cover.amount==0.,"roof fully restored")
		for i in b.shots.size():
			u.action("shot"+str(i))
			check(s.review.shot==i,"camera "+str(i))
			await shot47(k+str(i),10)
		s.next_stop(1)
		await shot47(k+"play",64)
		check(b.cover.hidden,"cover")
		s.pov()
		await shot47(k+"eyes",56)
		check(not b.cover.hidden,"closed")
		s.pov()
		s.next_stop(3)
		await shot47(k+"desk",48)
		s.set_lens(1)
		s.focus_level(0)
		await shot47(k+"plan",64)
		if not s.covered:s.command("roof")
	for state in ["fresh","aged"]:
		s.command(state)
		await check_exit(b,state)
		for h in [922,1260]:
			lab.lighting.set_minutes(h)
			s.lighting()
			for i in [0,1,5,12,15,16]:
				u.action("shot"+str(i))
				await shot47(state+str(h)+"_"+str(i),17)
	s.command("fresh")
	for value in [true,false]:
		s.command("story")
		await physics_frame
		await physics_frame
		check(b.provision.disabled==value and b.relief.disabled!=value and b.layers.ready.visible!=value,"toggle supply collision")

# Clearance proxy, no vehicle controller. Ignore only the parked truck itself.
func check_exit(b,state):
	await physics_frame
	await physics_frame
	var space=b.get_world_3d().direct_space_state
	var q=PhysicsShapeQueryParameters3D.new()
	q.shape=BoxShape3D.new()
	q.shape.size=Vector3(3.1,3.18,9.0)
	var poses=0
	for x in b.BAYS:
		for side in [-1,1]:
			for i in 101:
				var a:float=maxi(0,i-60)*PI/80.
				var z:float=lerpf(1.718,16.5,minf(i/60.,1.))+9.*sin(a)
				var pos=Vector3(x+side*9.*(1.-cos(a)),1.69,z)
				q.transform=b.global_transform*Transform3D(Basis(Vector3.UP,a*side),pos)
				for contact in space.intersect_shape(q):
					var ob=contact.collider
					var part=ob.shape_owner_get_owner(ob.shape_find_owner(contact.shape))
					if ob==b.solid and part.position.is_equal_approx(Vector3(-7.45,1.275,1.718)):continue
					check(false,str("exit ",state," ",x," ",side," ",pos," ",ob.name," ",part.global_position))
					return
				poses+=1
	print("COVER exits ",state," ",poses)

func studio6():
	panel.switch_mode(true)
	for id in ["engine1/bay-a","turnout/0","radio/desk","district_map/framed","hose/store","tools/shop"]:
		var uid="house4/creek."+id
		panel.pick(uid)
		check(panel.r.uid==uid,"pick "+uid)
		await shot47(id.get_slice("/",0),10)

func station6():
	u.nav.go("house4")
	lab.lighting.set_minutes(780)
	s.set_lens(1)
	s.lighting()
	await sample48("front",s.view)
	s.next_stop(1)
	await wait_frames(64)
	await sample48("bay",s.view)
	lab.lighting.set_minutes(1260)
	s.lighting()
	s.review.inspect(s,2)
	await sample48("engine",s.view)
	for key in ["engine","wheels"]:s.home().layers[key].hide()
	await sample48("empty",s.view)
	for key in ["engine","wheels"]:s.home().layers[key].show()

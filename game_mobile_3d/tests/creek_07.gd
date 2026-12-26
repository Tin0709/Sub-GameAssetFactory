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

func tour6():pass
func studio6():pass
func station6():pass

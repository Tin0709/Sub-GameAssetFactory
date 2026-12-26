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
	var land=s.plan.country
	var v=land.v
	var cells=0
	var maxrise=0.
	for j in v.NZ-1:
		for i in v.NX-1:
			var x=v.X0+v.CELL*i
			var z=v.Z0+v.CELL*j
			var at=v.elevation(x,z)
			maxrise=maxf(maxrise,maxf(absf(at-v.elevation(x+2,z)),absf(at-v.elevation(x,z+2))))
			check(absf(at*2.-roundf(at*2.))<.0001,"half")
			if x<=0 and z>=-62 and z<=58:check(at==0.,"seam")
			if absf(x-v.MERCER.x)<=6. and absf(z-v.MERCER.y)<=8.:check(at==6.,"pad")
			cells+=1
	print("SURVEY ",cells," rise ",maxrise)
	check(maxrise<=1.001,"slope")
	var copy=land.Survey.new(v.seed_value)
	check(copy.ground==v.ground and copy.land.get_data()==v.land.get_data(),"deterministic")
	var smaller=land.Survey.new(v.seed_value,[[34.,-17.,11.,9.,2,.0]],[[[[-120,33],[214,32]],1.6]])
	check(smaller.code(34,-17)==2 and smaller.code(49,-17)==0,"relayout")
	for k in land.LOOKS:
		u.nav.go(k)
		check(u.nav.current()==k and u.nav.stage()=="CP10","destination "+k)
		for aim in ["top","orbit","street","play","eyes"]:
			u.nav.orient(aim)
			await wait_frames(4)
			check(u.nav.current()==k and u.nav.lens()==aim,"view "+aim+" "+k)
	u.nav.go("wheat")
	u.open_section("rural")
	await shot47("tools",8)
	u.action("r1010")
	u.action("r1021")
	u.action("r1030")
	u.close()
	var snap=JSON.parse_string(JSON.stringify(u.nav.snapshot()))
	s.command("r1023")
	check(u.nav.restore(snap),"restore")
	check(land.field.technique==0 and land.field.quality==1 and land.field.gust==0,"field controls")
	u.open_section("visit")
	u.action("visit10")
	check(s.vista=="blades","last entry")
	print("CHECKS ",not fail)
	quit(int(fail))

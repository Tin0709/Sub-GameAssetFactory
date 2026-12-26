extends "res://tests/creek_04.gd"
# User references 01–13, fixed local coordinates. Never sample while benchmarking.
func run():
	await setup()
	print("ATLAS ",root.positional_shadow_atlas_size," / ",root.positional_shadow_atlas_16_bits)
	if "--compact" in OS.get_cmdline_user_args():
		root.positional_shadow_atlas_size=2048
		root.positional_shadow_atlas_16_bits=true
	await wait_frames(9)
	match mode:
		"views","isolate":await views()
		"data":dump()
		"bulbs","budget":await bulbs()
		"hours":await hours()
		"survey":await survey()
		"perf":await performance()
	lab.command("back")
	quit(int(fail))

func ref_cam(key:String,a:Vector3,b:Vector3,fov:=60.):
	s.set_lens(2)
	s.actor.hide()
	s.target=m.to_global(a)
	var back:Vector3=(s.target-m.to_global(b)).normalized()
	s.orbit=atan2(back.x,back.z)
	s.pitch=asin(back.y)
	s.zoom=fov/57.
	s.frame_view()
	await capture(key)

func views():
	m=s.plan.station
	lab.lighting.set_phase(1)
	await ref_cam("01",Vector3(-10.66,2.53,23.43),Vector3(-8.49,5.144,21.38),34.)
	await ref_cam("02",Vector3(-11.02,3.32,23.357),Vector3(-9.44,5.061,21.395),22.)
	lab.lighting.set_phase(3)
	wide(-2.,83.,12.7,Vector3(0,4.5,.85))
	await capture("03")
	if mode=="isolate":await ablate("roof")
	await ref_cam("06",Vector3(-.3,1.613,-18.15),Vector3(-.49,1.527,-4.1),39.)
	if mode=="isolate":
		await ablate("back")
		board("ablation")
		return
	await ref_cam("04",Vector3(3.732,1.573,3.219),Vector3(5.262,1.255,-.51),64.)
	s.command("roof")
	wide(-1.,86.,7.17,Vector3(3.878,1.,.404))
	await wait_frames(32)
	await capture("05")
	s.command("roof")
	await wait_frames(34)
	m=s.plan.homes[2]
	lab.lighting.set_phase(1)
	await ref_cam("07",Vector3(-2.493,4.824,-3.566),Vector3(-4.34,3.805,-1.585),40.)
	await ref_cam("08",Vector3(3.97,5.223,2.62),Vector3(3.867,5.17,.164),41.)
	lab.lighting.set_phase(3)
	await ref_cam("09",Vector3(-2.294,4.772,3.728),Vector3(-3.735,5.562,.241),74.)
	m=s.plan.homes[1]
	await ref_cam("10",Vector3(-8.789,2.621,.7),Vector3(-5.14,2.895,.68),52.)
	await ref_cam("11",Vector3(-1.747,1.57,-.024),Vector3(1.49,1.465,.466),54.)
	m=s.plan.homes[0]
	await ref_cam("12",Vector3(2.639,1.52,.482),Vector3(.91,1.258,-1.988),53.)
	await ref_cam("13",Vector3(4.857,1.56,-2.003),Vector3(6.91,1.13,-1.664),56.)
	board("sheet")

func ablate(tag):
	for option in ["use_zones","use_spill","power","omni","sun","shadow"]:
		match option:
			"omni":
				for l in m.lamps:l.hide()
				s.practicals.enabled=false
				s.update_cover()
			"sun":lab.lighting.sun.hide()
			"shadow":lab.lighting.sun.shadow_enabled=false
			_:m.mat.set_shader_parameter(option,false)
		await capture(tag+"_"+option)
		for l in m.lamps:l.show()
		s.practicals.enabled=true
		s.update_cover()
		lab.lighting.sun.show()
		lab.lighting.sun.shadow_enabled=true
		if option in ["use_zones","use_spill","power"]:m.mat.set_shader_parameter(option,true)

func dump():
	for b in [s.plan.market,s.plan.station]+s.plan.homes:
		var f:=FileAccess.open(out.path_join(str(b.name)+".csv"),FileAccess.WRITE)
		var tris=0
		for group in b.layers:
			for node in b.layers[group].get_children():
				if not node is MultiMeshInstance3D:continue
				var mm:MultiMesh=node.multimesh
				if not mm.use_custom_data:continue
				if mm.mesh==b.card:
					tris+=2*mm.instance_count
					continue
				if mm.mesh!=b.cube and mm.mesh!=b.chamfer:continue
				tris+=mm.instance_count*mm.mesh.surface_get_array_index_len(0)/3
				for i in mm.instance_count:
					var t:=mm.get_instance_transform(i)
					var p:=t.origin
					var sz:Vector3=t.basis.x.abs()+t.basis.y.abs()+t.basis.z.abs()
					var u:=mm.get_instance_custom_data(i)
					f.store_csv_line([group,p.x,p.y,p.z,sz.x,sz.y,sz.z,u.r,u.g,t.basis.orthonormalized().x.abs().max_axis_index(),float(absf(t.basis.orthonormalized().determinant())),t.basis.orthonormalized().x.abs().length_squared(),t.basis.x.normalized().abs().dot(Vector3.ONE)+t.basis.y.normalized().abs().dot(Vector3.ONE)])
		f.close()
		print("GEOMETRY ",b.name," ",tris)
		f=FileAccess.open(out.path_join(str(b.name)+".json"),FileAccess.WRITE)
		var shapes:=[]
		for body in b.solid.get_children():
			var r:Vector3=(body.basis*body.shape.size).abs()*.5
			var p:Vector3=body.position
			shapes.append([p.x,p.y,p.z,r.x,r.y,r.z,body.basis.y.y])
		f.store_string(JSON.stringify(shapes))
		f.close()

func toggle(which:int):
	s.circuit=which
	s.lighting()
	s.update_cover()

func bulbs():
	m=s.plan.homes[2]
	lab.lighting.set_phase(3)
	s.select_house(2)
	s.next_stop(6)
	s.player._reset_map_actor_at(m.to_global(Vector3(-4.643,3.21,1.971)),PI)
	s.pitch=1.037
	s.zoom=.361
	s.frame_view()
	await wait_frames(54)
	if mode=="budget":
		log_file=FileAccess.open(out.path_join("timing.csv"),FileAccess.WRITE)
		log_file.store_line("shot,frame,gpu,cpu,delta,draws,primitives")
		for key in ["off","bounce","table","ceiling","bare","both","both2"]:
			s.practicals.enabled=key!="bounce"
			s.practicals.shadows=key!="bare"
			toggle({"off":4,"ceiling":1,"table":2}.get(key,0))
			print("ACTIVE ",key," ",s.practicals.owners.size())
			await probe(key)
		log_file.close()
		return
	for i in [4,2,1,0]:
		toggle(i)
		await capture("jade"+str(i))
	for i in [4,2,1,0]:
		toggle(i)
		if i==4:
			s.set_lens(2)
			await wait_frames(52)
		await ref_cam("room"+str(i),Vector3(-2.294,4.772,3.728),Vector3(-3.735,5.562,.241),74.)
	for i in [4,2,1,0]:
		toggle(i)
		await ref_cam("lamp"+str(i),Vector3(-4.22,4.608,2.389),Vector3(-4.529,4.02,.62),61.)
	m=s.plan.station
	for i in [4,3]:
		toggle(i)
		await ref_cam("out"+str(i),Vector3(-.3,1.613,-13.15),Vector3(-.49,1.527,-4.1),39.)
	board("compare")
	lab.get_node("Interface").show()
	toggle(0)
	await click_ui("tab"+str(s.review.SUN))
	await click_ui("lamps")
	check(s.circuit==1,"circuit control")
	await capture("controls")

func hours():
	for b in [s.plan.market,s.plan.station]+s.plan.homes:
		m=b
		for hour in 24:
			lab.lighting.set_minutes(hour*60)
			s.lighting()
			wide(204 if b.has_method("observe") else 23,38,20 if b.has_method("observe") else 39,Vector3(0,1,0))
			await wait_frames(3)
			check(absf(b.mat.get_shader_parameter("night")-s.plan.market.mat.get_shader_parameter("night"))<.001,"clock")
			if hour in [7,12,17,22]:await capture(str(b.name)+str(hour))
		board(str(b.name)+"sky")

func survey():
	for b in [s.plan.market,s.plan.station]:
		m=b
		for i in [1,3]:
			lab.lighting.set_phase(i)
			if b==s.plan.market:
				await ref_cam("shelf"+str(i),Vector3(-5.81,1.51,2.02),Vector3(-7.32,1.25,.304))
				await ref_cam("office"+str(i),Vector3(4.81,1.57,-6.42),Vector3(3.97,1.09,-9.13))
				await ref_cam("cold"+str(i),Vector3(13.61,1.511,2.32),Vector3(15.9,1.35,.56))
			else:
				await ref_cam("staff"+str(i),Vector3(1.16,1.58,-1.7),Vector3(3.56,1.21,-.12))
				await ref_cam("queue"+str(i),Vector3(.09,1.69,2.41),Vector3(4.96,1.014,.125))
				await ref_cam("wc"+str(i),Vector3(5.79,1.6,-1.45),Vector3(6.38,.99,-3.08),76.)
	board("retail")
	for i in 3:
		m=s.plan.homes[i]
		lab.lighting.set_phase(1)
		for idx in [2,3,5,7]:
			var a=m.shots[idx]
			await ref_cam(str(m.name)+str(idx),Vector3(a[1],a[2],a[3]),Vector3(a[4],a[5],a[6]),67.)
	board("homes")

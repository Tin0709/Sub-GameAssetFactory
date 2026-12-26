extends "res://tests/creek_03.gd"
func run():
	await setup()
	await wait_frames(6)
	if mode in ["walk","perf","ram","light","clip","route","eyes","audit4"]:
		match mode:
			"walk":await journey()
			"perf":await performance()
			"ram":await memory_steps()
			"light":await daylight()
			"clip":await replay()
			"route":await access()
			"eyes":await sight()
			"audit4":await building_checks()
		lab.command("back")
		quit(int(fail))
		return
	for h in s.plan.homes:
		if mode=="C" and h.style!=2:continue
		m=h
		lab.lighting.set_minutes(930)
		wide(211,26,16.8,Vector3(0,1.31,1.4))
		await capture(m.name+"-day")
		if mode=="block":continue
		s.command("roof")
		await wait_frames(33)
		wide(177,80,15.2,Vector3(.48,0,0))
		await capture(m.name+"-plan")
		if h.style==2:
			s.inspect_lower=true
			s.update_cover()
			h.set_process(true)
			await wait_frames(35)
			print("LEVEL ",h.low,h.storey.hidden,h.storey.amount,s.covered,h.layers.up.get_child(0).cast_shadow,s.inspect_lower,h.upper.get_shader_parameter("upper_fade"))
			await capture(m.name+"-ground")
			s.inspect_lower=false
		s.command("roof")
		await wait_frames(33)
		for i in m.shots.size():
			var a=m.shots[i]
			await street_eye(m.name+str(i),Vector3(a[1],a[2],a[3]),Vector3(a[4],a[5],a[6]),69.)
		board(m.name+"-sheet")
	lab.command("back")
	quit(int(fail))

func capture(label:String):
	s.update_cover()
	await capture_viewport(label)

func journey():
	lab.get_node("Interface").show()
	await click_ui("block")
	await capture("district")
	board("district_ui")
	for i in 3:
		await click_ui("house"+str(i))
		m=s.home()
		await click_ui("tab1")
		for j in 8:
			await click_ui("visit"+str(j))
			await wait_frames(34)
			var v=m.to_local(s.player.position)
			var p=m.stops[j]
			check(s.location!="","room label")
			check(Vector2(v.x-p[1],v.z-p[2]).length()<.107 and abs(v.y-(p[3] if p.size()>3 else 0.))<.109,"spawn "+m.name+str(j))
			await capture(m.name+"go"+str(j))
		board(m.name+"walk")
	await click_ui("visit4")
	await wait_frames(36)
	await capture("before")
	Input.action_press("move_forward")
	for i in 122:
		await physics_frame
		if i%12==0:print("CLIMB ",i," ",m.to_local(s.player.position)," ",s.location)
	Input.action_release("move_forward")
	await wait_frames(33)
	await capture("after")
	check(s.player.position.y>3.1,"stairs")
	Input.action_press("move_backward")
	for i in 131:await physics_frame
	Input.action_release("move_backward")
	await wait_frames(33)
	print("DESCEND ",m.to_local(s.player.position))
	check(s.player.position.y<.15,"descend")
	await capture("down")
	board("stairs")

func caster_counts(node):
	var a:=[0,0]
	for child in node.find_children("*","GeometryInstance3D",true,false):
		if child.cast_shadow!=0 and child.is_visible_in_tree():
			a[0]+=1
			a[1]+=child.multimesh.instance_count if child is MultiMeshInstance3D else 1
	return a

func memory_steps():
	check(s.plan.homes.is_empty(),"use --meter-homes")
	for i in 4:
		if i>0:
			s.plan.add_home(i-1)
			s.lighting()
			s.frame_view()
		await wait_frames(60)
		print("MEM ",i," ",Performance.get_monitor(Performance.MEMORY_STATIC)," ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)," ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)," ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED))
		if i>0:
			var h=s.plan.homes[i-1]
			print("PRIVATE ",h.name," ",h.count*80," ",h.joint_span*h.joint_span*12*216," ",192*184*4*(2 if i==3 else 1)," ",caster_counts(h))
			check(h.atlas==m.atlas and h.chamfer==m.chamfer and h.cube==m.cube,"kit sharing")
			check(h.shared_batches.contacts!=m.shared_batches.contacts,"private contacts")

func performance():
	log_file=FileAccess.open(out.path_join("timing.csv"),FileAccess.WRITE)
	log_file.store_line("shot,frame,gpu,cpu,delta,draws,primitives")
	for phase in [1,3]:
		lab.lighting.set_phase(phase)
		m=s.plan.station
		wide(38,27,56,Vector3(-28.,2.,5.))
		await probe("junction"+str(phase))
		wide(10,40,91,Vector3(-16.,2.,19.))
		print("CASTERS all ",caster_counts(s.plan))
		await probe("all"+str(phase))
		await capture("town"+str(phase))
		if s.plan.homes.is_empty():continue
		for h in s.plan.homes:check(not h.interior_shown,"interior range cull")
		s.neighbourhood()
		await probe("homes"+str(phase))
		await capture("district"+str(phase))
		s.select_house(2)
		s.next_stop(7)
		await wait_frames(45)
		print("CASTERS cut ",caster_counts(s.plan.homes[2]))
		await probe("upstairs"+str(phase))
		await capture("jade"+str(phase))
		s.residential=-1
	log_file.close()
	board("perf")

func daylight():
	for h in s.plan.homes:
		m=h
		for j in 4:
			lab.lighting.set_phase(j)
			wide(194 if h.style==1 else 207,22,15.47,Vector3(.32,1.474,1.89))
			await capture(h.name+"outside"+str(j))
			var a=h.shots[[1,4,2][h.style]]
			await street_eye(h.name+"in"+str(j),Vector3(a[1],a[2],a[3]),Vector3(a[4],a[5],a[6]),69.)
			s.inspect_lower=true
			s.command("roof")
			await wait_frames(33)
			await capture(h.name+"cut"+str(j))
			check(h.cover.hidden and (h.style!=2 or h.storey.hidden),"preserve casters")
			s.command("roof")
			s.inspect_lower=false
			await wait_frames(33)
		board(h.name+"light")
		s.command("age")
		lab.lighting.set_phase(2)
		await street_eye(h.name+"aged",Vector3(3.26,1.731,12.),Vector3(.24,1.426,4.61),64.)
		s.command("age")
		images.clear()

func replay():
	var frame:=0
	for i in 3:
		lab.lighting.set_phase([1,2,1][i])
		s.select_house(i)
		m=s.home()
		s.set_lens(3)
		s.orbit=PI
		s.pitch=.835
		s.zoom=.654
		await wait_frames(40)
		Input.action_press("move_forward")
		for j in (351 if i==2 else 192):
			await physics_frame
			if j==[89,103,202][i]:Input.action_release("move_forward")
			if i==2:
				if j==111:Input.action_release("move_forward")
				if j==125:Input.action_press("move_forward")
				if j==220:Input.action_press("move_backward")
				if j==329:Input.action_release("move_backward")
				if j in [118,209,349]:print("STAIR ",j,m.to_local(s.player.position))
				if j==208:check(s.player.position.y>3.16,"up")
			elif j>105:
				s.orbit+=.015
				s.zoom=.654-.11*sin((j-105)*.035)
			if j%2==0:
				await record(frame)
				frame+=1
		print("END ",m.name," ",m.to_local(s.player.position))
		check(s.player.position.y<.14,"down")
		if i<2:check(m.to_local(s.player.position).z<3.1,"entry")
	board("replay")

func access():
	# Walkable disc centres on a 10 cm grid from the same shapes as Jade.
	for h in s.plan.homes:
		var rows:=[]
		for part in h.solid.get_children():
			var basis:Basis=part.basis
			if absf(basis.y.y)<.999:continue
			var half:Vector3=(basis*part.shape.size).abs()*.5
			var p:Vector3=part.position
			rows.append([p.x,p.y,p.z,half.x,half.y,half.z])
		var f:=FileAccess.open(out.path_join(h.name+".json"),FileAccess.WRITE)
		f.store_string(JSON.stringify([rows,h.stops,h.rooms.size()]))
		f.close()
	await wait_frames(2)

func sight():
	for i in 3:
		s.select_house(i)
		m=s.home()
		s.pov()
		for j in 8:
			s.next_stop(j)
			await wait_frames(10)
			await capture(m.name+"eye"+str(j))
		board(m.name+"eyes")
	s.focus_level(0)
	await wait_frames(32)
	check(m.storey.hidden,"inspecting ground")
	s.next_stop(7)
	await wait_frames(38)
	check(not m.storey.hidden and m.floor_index==1,"resume upper")
	s.command("roof")
	s.next_stop(4)
	Input.action_press("move_forward")
	for j in 80:await physics_frame
	Input.action_release("move_forward")
	for j in 45:
		s.orbit+=.066
		s.zoom=.61+.14*sin(j*.14)
		await physics_frame
	check(absf(s.player.position.y-2.1)<.36,"stair rest")
	await capture("turn")
	s.orbit=PI
	Input.action_press("move_backward")
	for j in 86:await physics_frame
	Input.action_release("move_backward")
	check(s.player.position.y<.15,"reverse")
	s.player._reset_map_actor_at(Vector3(61.25,.01,48.34),.15)
	for j in 4:
		s.orbit=PI*.5*j
		await wait_frames(20)
		await capture("tree"+str(j))
	board("occlusion")

func building_checks():
	s.select_house(0)
	m=s.home()
	var a=m.shots[7]
	for k in 4:
		s.option("edges",k)
		await street_eye("edge"+str(k),Vector3(a[1],a[2],a[3]),Vector3(a[4],a[5],a[6]),60.)
		check(m.mat.get_shader_parameter("finish_mode")==k,"edge preset")
	board("details")
	s.option("edges",2)
	s.select_house(2)
	s.next_stop(4)
	await wait_frames(42)
	var h=s.home()
	check(h.storey.hidden and h.cover.hidden,"cut both")
	for g in [h.layers.up,h.layers.decor_up,h.layers.roof]:
		for b in g.get_children():
			check(b.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY,"retain shadow")
	check(not h.glass_above.visible,"no glass fragments")
	var with_neighbours:=root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
	for i in 2:s.plan.homes[i].hide()
	await wait_frames(12)
	var solo:=root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
	print("FRUSTUM neighbouring lots ",with_neighbours," -> ",solo)
	for i in 2:s.plan.homes[i].show()
	s.neighbourhood()
	await wait_frames(42)
	for b in s.plan.homes:
		check(not b.interior_shown,"district interior")
		for batch in b.bevel_batches:check(batch.mesh==b.cube,"district LOD")
	s.select_house(1)
	await wait_frames(6)
	for batch in s.home().bevel_batches:check(batch.mesh==h.chamfer,"restore bevel")
	print("AUDIT ",not fail)

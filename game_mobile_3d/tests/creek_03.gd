extends "res://tests/creek_review.gd"
## CP03 | ArchitectureLab only, muted native viewport. No readbacks during timing.
var log_file:FileAccess
func probe(tag:String,walking:=false,n:=300):
	await wait_frames(90)
	if walking:Input.action_press("move_forward")
	var tick:=Time.get_ticks_usec()
	var series:=[[],[],[],[],[]]
	for i in n:
		await RenderingServer.frame_post_draw
		var now:=Time.get_ticks_usec()
		var data:=[RenderingServer.viewport_get_measured_render_time_gpu(vp),RenderingServer.viewport_get_measured_render_time_cpu(vp),(now-tick)*.001,root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)]
		tick=now
		for k in 5:series[k].append(data[k])
	if walking:Input.action_release("move_forward")
	for i in n:log_file.store_csv_line([tag,i,series[0][i],series[1][i],series[2][i],series[3][i],series[4][i]])
	var stats:=[]
	for vals in series:
		vals.sort()
		stats.append([snappedf(vals[n/2],.001),snappedf(vals[ceili(n*.95)-1],.001),snappedf(vals[ceili(n*.99)-1],.001)])
	print("METRIC ",tag," ",stats," MiB ",[Performance.get_monitor(Performance.MEMORY_STATIC)/1048576.,RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)/1048576.])
	log_file.flush()

func run():
	await setup()
	if mode=="bench":
		log_file=FileAccess.open(out.path_join("trace.csv"),FileAccess.WRITE)
		log_file.store_line("shot,frame,gpu,cpu,delta,draws,primitives")
		await probe("alder")
		for j in 2:
			start()
			await probe("cross"+str(j),true,246)
		await probe("shelf")
		log_file.close()
	elif mode=="profile":
		log_file=FileAccess.open(out.path_join("ablation.csv"),FileAccess.WRITE)
		start()
		await probe("walk",true,246)
		await probe("normal")
		for layer in ["goods","fit","text","roof","shell"]:
			if not m.layers.has(layer):continue
			m.layers[layer].hide()
			await probe("minus_"+layer,false,145)
			m.layers[layer].show()
		lab.lighting.sun.shadow_enabled=false
		await probe("noSunShadows")
		lab.lighting.sun.shadow_enabled=true
		var old=m.mat.shader
		var fast:=Shader.new()
		fast.code=old.code.replace("float ao=1.-clamp","float ao=1.-0.*clamp").replace("if(id==6.)ao","if(false)ao")
		m.mat.shader=fast
		await probe("noJoint")
		m.mat.shader=old
		await probe("control")
		log_file.close()
	elif mode=="street":
		m=s.plan.station
		for j in 2:
			lab.lighting.set_minutes([912,1230][j])
			for i in 4:
				wide([16.,-25.,38.,-2.][i],[24.,27.,27.,29.][i],[56.,58.,56.,59.][i],Vector3(-28.,2.,-2.))
				await capture("block%d%d"%[j,i])
		board("views")
	elif mode=="angles":
		lab.get_node("Interface").show()
		for place in ["alder","finch"]:
			await click_ui(place)
			for n in 8:
				await click_ui("shot"+str(n))
				check(s.review.shot==n and not s.actor.visible and s.view.current,"shot "+str(n))
				await capture(place+str(n))
			board(place)
	elif mode=="ui":
		await review_ui()
	elif mode=="drive":
		await drive()
	elif mode=="pair":
		log_file=FileAccess.open(out.path_join("pair.csv"),FileAccess.WRITE)
		log_file.store_line("shot,frame,gpu,cpu,delta,draws,primitives")
		m=s.plan.station
		for phase in [1,3]:
			lab.lighting.set_phase(phase)
			wide(38,27,56,Vector3(-28.,2.,5.))
			await probe("district"+str(phase))
			s.set_lens(2)
			s.view.position=m.to_global(Vector3(3.312,1.681,28.))
			s.view.look_at(m.to_global(Vector3(0,2.254,11.)))
			await probe("driveway"+str(phase))
			s.command("fuel")
			s.set_lens(3)
			await probe("island"+str(phase),true,186)
			print("TRAVEL ",m.to_local(s.player.position))
			s.next_stop()
			s.next_stop()
			s.next_stop()
			s.orbit=0.
			await probe("door"+str(phase),true,94)
			print("TRAVEL ",m.to_local(s.player.position))
			s.command("fuel")
		log_file.close()
	elif mode=="play":
		m=s.plan.station
		s.command("fuel")
		s.set_lens(3)
		for j in 8:
			s.next_stop()
			s.orbit=deg_to_rad([43.,-21.,0.,55.,116.,-71.,63.,193.][j])
			s.zoom=.56
			await wait_frames(34)
			await capture("jade"+str(j))
		board("play")
		s.command("age")
		await street_eye("empty",Vector3(2.73,1.66,12.51),Vector3(0.,1.73,4.5))
		await street_eye("sold",Vector3(-.74,1.56,3.72),Vector3(-1.92,1.23,-2.3))
		await street_eye("radio",Vector3(2.898,1.946,1.828),Vector3(3.145,1.324,.125),48.)
		await street_eye("abandoned",Vector3(2.876,1.622,23.42),Vector3(0.,1.5,13.81))
		board("after")
		s.command("age")
		await roof_check(m,Vector3(.14,1.561,3.325),Vector3(-1.85,1.,-2.34))
	elif mode=="station":
		m=s.plan.station
		audit()
		await gallery()
		await extras()
	elif mode=="sun":
		await roof_check(m,Vector3(-2.41,1.63,5.43),Vector3(-2.41,1.3,-3.))
		start()
		for i in 8:
			s.orbit=deg_to_rad(45.*i)
			s.pitch=.45+.175*(i%4)
			s.zoom=.57
			s.player._reset_map_actor_at(Vector3(-32,.01,6.)-Vector3(sin(s.orbit),0,cos(s.orbit))*5.4/tan(s.pitch),.54)
			await capture("crown"+str(i))
		board("tree")
	elif mode=="film":await film()
	else:
		audit()
		await times()
		await shadow_pair()
		await faults()
		await edges()
	lab.command("back")
	print("CP03 ",not fail)
	quit(int(fail))

func audit():
	# Exclude all rotated parts, including hose bends around the local X axis.
	var f:=FileAccess.open(out.path_join("parts.csv"),FileAccess.WRITE)
	for node in m.find_children("*","MultiMeshInstance3D",true,false):
		var mm:MultiMesh=node.multimesh
		for i in mm.instance_count:
			var t:Transform3D=mm.get_instance_transform(i)
			var basis:=t.basis.orthonormalized()
			if minf(basis.x.abs()[basis.x.abs().max_axis_index()],basis.y.abs()[basis.y.abs().max_axis_index()])<.999999:continue
			var size:Vector3=(t.basis*Vector3.ONE).abs()
			var prop:=mm.get_instance_custom_data(i)
			f.store_csv_line([node.get_parent().name,t.origin.x,t.origin.y,t.origin.z,size.x,size.y,size.z,prop.r,prop.g])
	f.close()

func roof_check(b,cam:Vector3,focus:Vector3):
	for i in 4:
		lab.lighting.set_phase(i)
		s.set_lens(2)
		s.actor.hide()
		s.view.position=b.to_global(cam)
		s.view.look_at(b.to_global(focus))
		for state in 2:
			if s.covered!=(state==0):s.command("roof")
			await wait_frames(32)
			check(b.cover.hidden==bool(state),"shadow mode")
			await capture("light%d_%d"%[i,state])
	if not s.covered:s.command("roof")
	board("sun")
	lab.lighting.set_minutes(810)
	s.lighting()

func street_eye(label:String,cam:Vector3,to:Vector3,angle:=63.):
	s.set_lens(2)
	s.actor.hide()
	s.view.fov=angle
	s.view.position=m.to_global(cam)
	s.view.look_at(m.to_global(to))
	await capture(label)

func wide(yaw:float,tilt:float,span:float,center:Vector3):
	s.set_lens(1)
	s.actor.hide()
	s.target=m.to_global(center)
	s.orbit=deg_to_rad(yaw)
	s.pitch=deg_to_rad(tilt)
	s.zoom=span/28.
	s.frame_view()

func gallery():
	lab.lighting.set_minutes(820)
	wide(-38,22,23,Vector3(0,2.6,10))
	await capture("finch")
	wide(32,38,28,Vector3(0,2.4,10))
	await capture("side")
	await street_eye("arrival",Vector3(-4.56,1.71,32),Vector3(0,2.68,14),50.)
	await street_eye("porch",Vector3(4.,1.62,13.18),Vector3(.4,1.99,4.),58.)
	await street_eye("pump",Vector3(2.42,1.606,18.94),Vector3(0,1.294,18),53.)
	await street_eye("service",Vector3(10.73,1.79,8.19),Vector3(8.16,1.523,3.2))
	await street_eye("price",Vector3(-12.08,1.88,31.54),Vector3(-8.,3.18,24.3),56.)
	await street_eye("back",Vector3(6.9,2.,-11.78),Vector3(-.86,1.774,-4.7))
	board("forecourt")
	await street_eye("mart",Vector3(.046,1.547,3.744),Vector3(-.63,1.267,-2.))
	await street_eye("checkout",Vector3(2.456,1.56,2.664),Vector3(3.641,1.251,0.))
	await street_eye("coffee",Vector3(4.746,1.586,2.483),Vector3(7.01,1.446,1.921))
	await street_eye("restroom",Vector3(6.71,1.563,-.518),Vector3(6.18,.874,-3.29))
	await street_eye("cold",Vector3(-3.457,1.56,-.344),Vector3(-2.798,1.28,-2.931))
	await street_eye("vending",Vector3(-5.577,1.436,7.881),Vector3(-6.547,1.383,4.89))
	board("inside")
	for i in [1,3]:
		lab.lighting.set_phase(i)
		wide(38,27,56,Vector3(-28.,2.,5.))
		await capture("district"+str(i))
		wide(-28,24,24,Vector3(0,2.6,10))
		await capture("isometric"+str(i))
		await street_eye("approach"+str(i),Vector3(3.312,1.681,28.),Vector3(0,2.254,11.),51.)
		await street_eye("open"+str(i),Vector3(-2.812,1.55,12.),Vector3(0,1.816,4.))
	board("district")

func extras():
	lab.lighting.set_minutes(774)
	await street_eye("phone",Vector3(-11.541,1.594,1.32),Vector3(-8.64,1.616,2.74),48.)
	await street_eye("deliver",Vector3(-2.61,1.68,-8.61),Vector3(-.131,1.819,-4.3))
	await street_eye("poster",Vector3(-3.58,1.62,1.876),Vector3(-4.946,1.653,3.74))
	await street_eye("cashier",Vector3(3.57,1.814,-1.077),Vector3(4.1,1.33,.084))
	await street_eye("reverse",Vector3(-9.37,1.94,14.7),Vector3(-9.,3.862,24.3),55.)
	await street_eye("island",Vector3(-3.39,1.573,21.81),Vector3(-6.33,1.458,17.6),48.)
	board("details")
	wide(13.,69.,31.,Vector3(0,1.92,10.47))
	await capture("upper")
	s.command("roof")
	await capture("plan")
	s.command("roof")
	wide(-12.,25.,23.74,Vector3(-.47,2.41,10.71))
	await capture("three")
	wide(15.,21.,24.,Vector3(0.,2.4,10.47))
	await capture("hero")
	board("overview")

func drive():
	m=s.plan.station
	s.command("fuel")
	s.set_lens(3)
	s.zoom=.72
	await wait_frames(32)
	Input.action_press("move_forward")
	var changes:=0
	var old:=false
	for i in 360:
		await physics_frame
		if i==192:
			Input.action_release("move_forward")
			Input.action_press("move_left")
		if i==238:
			Input.action_release("move_left")
			Input.action_press("move_forward")
		if i==358:Input.action_release("move_forward")
		if i in [100,192,238,359]:print("LOCATION ",i," ",m.to_local(s.player.position))
		if old!=m.canopy_open:
			changes+=1
			old=m.canopy_open
		if i%2==0:await record(i/2)
	print("TRANSITIONS ",changes)
	check(changes==2,"canopy transitions")
	check(m.cover.hidden and not m.canopy.hidden,"roofs independent")
	check(m.to_local(s.player.position).z<2.5,"walk into mart")
	for i in 120:
		await physics_frame
		s.orbit=i*.041
		s.pitch=.7+sin(i*.042)*.25
		if i%2==0:await record(180+i/2)
	s.set_lens(2)
	s.actor.hide()
	for i in 180:
		await physics_frame
		if i==90:lab.lighting.set_phase(3);s.lighting()
		var t:=i/179.
		s.view.position=m.to_global(Vector3(3.13+sin(t*TAU)*1.142,1.64+sin(t*PI)*.48,21.88-14.*t))
		s.view.look_at(m.to_global(Vector3(0,1.64,18.-14.*smoothstep(.18,.69,t))))
		if i%2==0:await record(240+i/2)
	board("replay")

func click_ui(key:String):
	await wait_frames(4)
	var panel=lab.panel
	check(panel.targets.has(key),"missing "+key)
	if not panel.targets.has(key):return
	check(panel.press(panel.targets[key].get_center()*panel.ratio),key)

func review_key(code:Key):
	var event:=InputEventKey.new()
	event.keycode=code
	event.pressed=true
	lab._unhandled_input(event)

func review_ui():
	var panel=lab.panel
	lab.get_node("Interface").show()
	await click_ui("finch")
	await capture("station")
	review_key(KEY_BRACKETLEFT)
	check(s.review.shot==7,"wrap back")
	review_key(KEY_BRACKETRIGHT)
	check(s.review.shot==0,"wrap forward")
	review_key(KEY_H)
	check(not lab.get_node("Interface").visible,"hide")
	review_key(KEY_H)
	await click_ui("pair")
	check(s.lens==1 and s.zoom==2.,"street overview")
	await click_ui("lens3")
	await click_ui("tab1")
	await click_ui("stop")
	check(s.point==0 and s.at_finch,"visit")
	await click_ui("pov")
	await click_ui("visit5")
	check(s.eyes and s.point==5,"select first-person stop")
	await click_ui("pov")
	await wait_frames(33)
	await capture("walk")
	await click_ui("tab0")
	await click_ui("shot2")
	await capture("pump")
	var pos=s.view.transform
	await click_ui("pin")
	await click_ui("tab4")
	await click_ui("aged")
	await click_ui("story")
	await capture("aged")
	await click_ui("tab2")
	for key in ["leaves2","edges3","reveal0"]:await click_ui(key)
	await capture("compare")
	panel.hover(panel.targets.edges2.get_center()*panel.ratio)
	await capture("tip")
	check(s.plan.station.finish_mode==3 and s.plan.station.plants.variant==2 and s.plan.station.cover.mode==0,"controls")
	await click_ui("tab3")
	await click_ui("light")
	await click_ui("roof")
	await click_ui("time3")
	await capture("sun")
	check(panel.clock.visible and lab.lighting.minutes==1320,"night")
	panel.clock.value=1128
	review_key(KEY_X)
	check(s.covered and lab.lighting.minutes==810 and not s.plan.station.aged and m.finish_mode==2 and m.plants.variant==1 and m.cover.mode==2,"restore A")
	await click_ui("swap")
	check(not s.covered and lab.lighting.minutes==1128 and m.aged and not m.layers.story.visible and m.plants.variant==2,"return B")
	check(s.view.transform.is_equal_approx(pos),"compare without camera jump")
	await click_ui("swap")
	await click_ui("pin")
	await click_ui("alder")
	check(not s.at_finch and not s.plan.station.aged,"return to Alder")
	await click_ui("tab0")
	await click_ui("shot5")
	await capture("office")
	await click_ui("fold")
	await capture("compact")
	await click_ui("fold")
	await click_ui("tab5")
	check(s.lens==0,"layout overview from a closeup")
	await capture("plans")
	await click_ui("layout0")
	await click_ui("layout3")
	check(s.plan.station!=null and s.layout==3,"back from studies")
	await click_ui("back")
	await capture_viewport("lab")
	check(not lab.street and panel.clock.visible and is_equal_approx(panel.clock.position.x,34.*panel.ratio),"restore slider")
	await click_ui("finch")
	check(lab.street.at_finch,"CP03 launcher")
	board("controls")

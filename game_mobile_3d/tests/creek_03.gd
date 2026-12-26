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

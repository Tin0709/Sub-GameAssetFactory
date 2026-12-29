extends "check_swing.gd"
const Span=preload("ledge_span.gd")
func run():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	var w=current_scene
	var player=w.street.player
	var path=[[-578.5,-279.5],[-575.,-275.],[-572.,-269.],[-570.2,-268.1]]
	path.append_array(Span.PATH)
	path.append_array(w.valley.survey.ledge_trail)
	for pt in w.valley.survey.lookout_trail:
		if pt[1]< -488.5 and pt[0]< -575.:path.append(pt)
	w.teleport(Span.CENTER.x,Span.CENTER.z)
	for i in 18:await physics_frame
	if player.position.distance_to(Span.CENTER)>.08 or w.submerged(-564.,-277.5):
		print("SWITCH failed landing ",player.position)
		quit(1)
		return
	var space=player.get_world_3d().direct_space_state
	for i in range(-17,18):
		for side in [-1,1]:
			var point=Span.CENTER+Span.ALONG.normalized()*i*.5+Vector3(3.,0.,2.).normalized()*side*.713
			var ray=PhysicsRayQueryParameters3D.create(point+Vector3.UP,point-Vector3.UP,1,[player.get_rid()])
			var result=space.intersect_ray(ray)
			if result.is_empty() or absf(result.position.y-w.spawn_height(point.x,point.z))>.03:
				print("SWITCH bad deck ",point," ",result)
				quit(1)
				return
	for station in w.valley.survey.ledge_trail:
		if w.valley.kind(station[0],station[1])!=9:
			print("SWITCH missing trail ",station)
			quit(1)
			return
	for foot in [-610.101,-608.579]:
		if w.valley.ground(foot,-378.51)!=26.:
			print("SWITCH bench ",foot)
			quit(1)
			return
	var metres=0.
	for i in range(1,path.size()):
		metres+=Vector2(path[i][0]-path[i-1][0],path[i][1]-path[i-1][1]).length()
	print("SWITCH metres ",metres)
	w.teleport(path.front()[0],path.front()[1])
	for i in 20:await physics_frame
	var timing="timing" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless"
	var capture="trail_frames" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless"
	if capture:
		folder=OS.get_cmdline_user_args()[0]
		w.get_node("Interface").hide()
	if timing or capture:
		w.set_camera(0)
		w.set_hour(930)
		RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	player.scripted_input=true
	for after in [false,true]:
		if after:
			w.cycle_state()
			w.set_hour(1260)
		if capture:
			leg=1 if after else 0
			frame_index=0
			RenderingServer.frame_post_draw.connect(on_trail)
		var sample=collect.bind(w)
		if timing:
			for i in 50:await process_frame
			last=Time.get_ticks_usec()
			process_frame.connect(sample)
		if not await traverse(w,player,path,"SWITCH "+str(after)):
			quit(1)
			return
		if capture:
			RenderingServer.frame_post_draw.disconnect(on_trail)
			print("SWITCH queue max ",backlog," nearest unfinished centre ",clearance," m")
			if clearance<70.:
				quit(1)
				return
		if timing:
			process_frame.disconnect(sample)
			report(after)
		player.requested_direction=Vector2.ZERO
		path.reverse()
		for i in 12:await physics_frame
	print("SWITCH PASS")
	quit()

var last:int
var rows=[]
func collect(w):
	var now=Time.get_ticks_usec()
	var v=w.valley
	var point=w.street.player.position
	var rid=root.get_viewport_rid()
	var stream=v.last_stream+v.stand_usec+v.window_usec
	var cell=Vector2i(floori(point.x/50.),floori(point.z/50.))*50
	rows.append([(now-last)*.001,RenderingServer.viewport_get_measured_render_time_cpu(rid),
		RenderingServer.viewport_get_measured_render_time_gpu(rid),
		root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
		root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME),
		Performance.get_monitor(Performance.MEMORY_STATIC)/1048576.,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)/1048576.,
		stream,v.stand_usec,v.window_usec,v.last_stream,v.pending.size(),int(v.pending.has(cell)),
		point,v.phases.duplicate() if v.trace_tiles else []])
	last=now

func report(after):
	print("SWITCH time ",after," ",rows.size()," frames median/p95/p99/max")
	var keys=["frame","cpu","gpu","draw","prim","ram","vram","stream_us","stand","window","tiles","waiting","underfoot"]
	for i in keys.size():
		var a=PackedFloat64Array()
		for row in rows:a.append(row[i])
		a.sort()
		print("SWITCH ",keys[i]," ",[a[a.size()/2],a[int(a.size()*.95)],a[int(a.size()*.99)],a[-1]])
	rows.sort_custom(func(a,b):return a[7]>b[7])
	for row in rows.slice(0,5):print("SWITCH peak ",row[13]," ",row[0]," ms ",row.slice(7,11)," ",row[14])
	rows.clear()

# Separate from real-time measurements. Match positions using --fixed-fps 30.
var folder:String
var frame_index:int
var leg:int
var backlog:=0
var clearance:=INF
func on_trail():
	frame_index+=1
	var w=current_scene
	var v=w.valley
	var at=w.street.player.position
	var here=Vector2(at.x,at.z)
	backlog=maxi(backlog,v.pending.size()+v.queue.size())
	for job in v.queue:
		clearance=minf(clearance,here.distance_to(Vector2(job[1])+Vector2(25,25)))
	for cell in v.pending:
		clearance=minf(clearance,here.distance_to(Vector2(cell)+Vector2(25,25)))
	if frame_index in [180,670,1260,1840,2260,2670]:
		var photo=preload("review_color.gd").capture(root)
		if photo.save_jpg(folder.path_join("%d-%04d.jpg"%[leg,frame_index]),.94)!=OK:
			push_error("SWITCH failed capture")
			quit(1)

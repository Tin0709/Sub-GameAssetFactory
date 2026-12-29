extends "check_glade.gd"
func run():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	var w=current_scene
	var trace="trace_tiles" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless"
	var shots="walk_shots" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless"
	if shots:
		trace=false
		w.get_node("Interface").hide()
		folder=ProjectSettings.globalize_path("res://../reports/cp13/")+("walkB" if w.valley.pace_cover else "walkA")
		DirAccess.make_dir_recursive_absolute(folder)
		w.set_hour(930)
	var plot=w.street.plan.get_node("Hale family plot")
	var v=w.valley
	for row in plot.ROWS:
		var center=plot.position+Vector3(row[0],0,row[1])
		for dx in [-.24,.24]:
			for dz in [-.44,.44]:
				if v.ground(center.x+dx,center.z+dz)!=v.ground(center.x,center.z):
					print("HALE uneven marker ",center)
					quit(1)
					return
	if v.ground(-697.5,713.5)!=v.ground(-695.5,713.5):
		print("HALE uneven doorway")
		quit(1)
		return
	if "verify_strips" in OS.get_cmdline_user_args():
		quit(check_strips(v))
		return
	var full="town" in OS.get_cmdline_user_args()
	var lane=[]
	for road in v.survey.lanes:
		if road[-2]==-700 and road[-1]==706:
			for i in range(0,road.size(),2):
				if full or road[i+1]>=420:lane.append([road[i],road[i+1]])
	if lane.size()<50:
		print("HALE survey missing")
		quit(1)
		return
	lane.pop_back()
	lane.append_array([[-696.5,709.],[-696.5,714.],[-696.5,717.5],[-697.4,719.],[-697.5,722.]])
	var span=0.
	for i in range(1,lane.size()):
		span+=Vector2(lane[i][0]-lane[i-1][0],lane[i][1]-lane[i-1][1]).length()
	if full and span<825.:
		print("HALE shortened road ",span)
		quit(1)
		return
	if shots:lane=lane.slice(-46)
	if "short" in OS.get_cmdline_user_args():lane=lane.slice(-10)
	print("HALE full route metres ",span," waypoints in test ",lane.size())
	w.teleport(lane[0][0],lane[0][1])
	for j in 15:await physics_frame
	var p=w.street.player
	p.scripted_input=true
	for phase in 2:
		if plot.layers.story.visible!=(phase==0):
			print("HALE flowers out of phase")
			quit(1)
			return
		if shots:
			step=0
			era=phase
			RenderingServer.frame_post_draw.connect(shoot)
		if trace:
			samples.clear()
			for i in 30:await RenderingServer.frame_post_draw
			before=Time.get_ticks_usec()
			RenderingServer.frame_post_draw.connect(sample)
		if not await traverse(w,p,lane,false,"HALE "+str(phase)):
			quit(1)
			return
		if shots:
			RenderingServer.frame_post_draw.disconnect(shoot)
		if trace:
			RenderingServer.frame_post_draw.disconnect(sample)
			summarize(phase)
		p.requested_direction=Vector2.ZERO
		lane.reverse()
		if phase==0:
			w.cycle_state()
			w.set_hour(1260)
			for j in 15:await physics_frame
	print("HALE PASS")
	quit()

var before:int
var samples=[]
func sample():
	var now=Time.get_ticks_usec()
	var w=current_scene
	var v=w.valley
	var vp=w.get_viewport()
	var rid=vp.get_viewport_rid()
	var at=w.street.player.position
	var total=v.stand_usec+v.window_usec+v.last_stream
	samples.append([now-before,total,v.stand_usec,v.window_usec,v.last_stream,
		roundi(1000.*RenderingServer.viewport_get_measured_render_time_cpu(rid)),
		roundi(1000.*RenderingServer.viewport_get_measured_render_time_gpu(rid)),
		vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
		vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME),
		v.queue.size()+v.pending.size(),roundi(at.x),roundi(at.z)]+Array(v.phases))
	before=now

func summarize(phase):
	print("HALE trace ",phase," n=",samples.size()," microseconds, counts. frame/refresh/stands/window/tile/cpu/gpu/draw/primitives/backlog")
	for field in 10:
		var col=samples.map(func(row):return row[field])
		col.sort()
		print("HALE field ",field," median p95 p99 max ",[col[col.size()/2],col[ceili(.95*col.size())-1],col[ceili(.99*col.size())-1],col[-1]])
	for field in 2:
		samples.sort_custom(func(a,b):return a[field]>b[field])
		for row in samples.slice(0,4):print("HALE peak ",field," ",row)

# Run separately from the timing pass. Include the perimeter grass buffer:
# the viewer appends it independently of the regular planting dictionary.
func check_strips(v):
	var woods=v.flora
	if not woods.viewer or not woods.viewer.blades:return 2
	var keys=[Vector2i(-700,700),Vector2i(-750,700),Vector2i(-600,600),
		Vector2i(-600,450),Vector2i(-650,400),Vector2i(-500,300),
		Vector2i(700,-350),Vector2i(250,-150),Vector2i(-600,-300),
		Vector2i(300,-50),Vector2i(-150,450),Vector2i(-400,-550)]
	var fringe=v.backdrop.grasses
	var borders=0
	for key in fringe.faces:
		if borders>=4:break
		if key not in keys:
			keys.append(key)
			borders+=1
	var failed=0
	for key in keys:
		var old=[]
		for stride in [5,2]:
			fringe.buffer.erase(key)
			var state=[{},0,0]
			while state[1]<50:woods.seed_strip(key,state,stride)
			state.append(fringe.buffer.get(key,{}))
			if stride==5:old=state
			elif state!=old:
				print("HALE strip mismatch ",key)
				failed+=1
	print("HALE strip cells ",keys.size()," extra perimeter ",borders," failed ",failed)
	return int(failed!=0 or borders==0)

# Separate from timing: readback stalls the GPU. Capture by render index with --fixed-fps 30.
var folder:String
var era:int
var step:int
func shoot():
	step+=1
	if step in [120,450,810,1040,1180]:
		var file=folder.path_join("%d-%04d.jpg"%[era,step])
		var img=preload("review_color.gd").capture(current_scene.camera.get_viewport())
		if img.save_jpg(file,.94)!=OK:push_error("HALE write failed "+file)

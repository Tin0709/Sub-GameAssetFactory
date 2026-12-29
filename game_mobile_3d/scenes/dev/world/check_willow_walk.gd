extends "check_haul_walk.gd"
## Exercise Willow Lane from the West Pond turn past the hayfields to
## the southern bend. Pass -- reverse to replay from the far end.
func run():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	var w=current_scene
	var lane:=PackedVector2Array()
	var survey=w.valley.survey.lanes[3]
	for index in range(0,survey.size(),2):
		lane.append(Vector2(survey[index],survey[index+1]))
	var first:=nearest_station(lane,Vector2(-522,305))
	var last:=nearest_station(lane,Vector2(-644,713))
	if first<0 or last<=first:
		print("WILLOW missing approach ",first," / ",last)
		quit(1)
		return
	var route:=lane.slice(first,last+1)
	if "reverse" in OS.get_cmdline_user_args():route.reverse()
	var metres:=0.
	for i in range(1,route.size()):
		metres+=route[i-1].distance_to(route[i])
	if metres<498. or metres>499.:
		print("WILLOW unexpected route ",metres," m")
		quit(1)
		return
	print("WILLOW ",route[0]," to ",route[-1]," via ",route.size()," surveyed points")
	if "outage" in OS.get_cmdline_user_args():w.cycle_state()
	w.set_hour(1180 if "dusk" in OS.get_cmdline_user_args() else 930)
	w.set_camera(0)
	var jade=w.street.player
	w.teleport(route[0].x,route[0].y)
	for i in 18:await physics_frame
	var start:=Vector2(jade.position.x,jade.position.z)
	if start.distance_to(route[0])>.25 or not jade.is_on_floor():
		print("WILLOW failed landing ",jade.position)
		quit(1)
		return
	jade.scripted_input=true
	jade.requested_run=true
	var measure="timing" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless"
	var sample=collect.bind(w)
	if measure:
		RenderingServer.viewport_set_measure_render_time(w.get_viewport().get_viewport_rid(),true)
		for frame in 45:await process_frame
		sample_start=Time.get_ticks_usec()
		process_frame.connect(sample)
	var ok=await follow(w,jade,route,metres)
	if measure:
		process_frame.disconnect(sample)
		for i in metrics.size():
			var data=metrics[i]
			data.sort()
			var n=data.size()
			print("WILLOW ",labels[i]," n ",n," median/p95/p99/max ",[data[n>>1],data[int(n*.95)],data[int(n*.99)],data[-1]])
		print("WILLOW longest streaming step near ",peak_point)
	jade.requested_direction=Vector2.ZERO
	jade.requested_run=false
	for i in 12:await physics_frame
	jade.scripted_input=false
	var finish:=Vector2(jade.position.x,jade.position.z)
	var miss:=finish.distance_to(route[-1])
	print("WILLOW finish ",jade.position," miss ",miss," grounded ",jade.is_on_floor())
	quit(int(not ok or miss>.45 or not jade.is_on_floor() or w.valley.kind(finish.x,finish.y) not in [9,10]))

func nearest_station(lane:PackedVector2Array,mark:Vector2)->int:
	var nearest:=-1
	var best:=1.
	for i in lane.size():
		var d:=lane[i].distance_squared_to(mark)
		if d<best:
			nearest=i
			best=d
	return nearest

var metrics=[[],[],[],[],[],[]]
var labels=["frame","render_cpu","gpu","stream","draws","primitives"]
var sample_start:int
var peak:=-1.
var peak_point:Vector3

func collect(w):
	var vp=w.get_viewport()
	var rid=vp.get_viewport_rid()
	var now=Time.get_ticks_usec()
	if now-sample_start>50000:
		print("WILLOW stall ",(now-sample_start)*.001," ms at ",w.street.player.position," stream us ",w.valley.last_stream," tick ",Engine.get_physics_frames())
	metrics[0].append((now-sample_start)*.001)
	sample_start=now
	metrics[1].append(RenderingServer.viewport_get_measured_render_time_cpu(rid))
	metrics[2].append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
	metrics[3].append(w.valley.last_stream*.001)
	metrics[4].append(vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))
	metrics[5].append(vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME))
	if w.valley.last_stream>peak:
		peak=w.valley.last_stream
		peak_point=w.street.player.position

extends "check_glade.gd"
## No reset between the hall, the exposed half-step, and the return climb.
func run():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	var w=current_scene
	var v=w.valley
	var signpost=w.street.plan.get_node("Hemlock canoe sign")
	var jade=w.street.player
	var trail=[]
	for pair in v.survey.canoe_trail:
		var a=Vector2(pair[0],pair[1])
		if v.kind(a.x,a.y)!=9:
			print("CANOE stale footpath ",a)
			quit(1)
			return
		trail.append(a)
	var approach="--gate" in OS.get_cmdline_user_args()
	var prefix=0
	if approach:
		# Start on the level approach, outside the half-step blend at x=841.
		var from_gate=[Vector2(839.5,430.5)]
		for pair in v.survey.camp_trail:
			if pair[1]>505.5:break
			from_gate.append(Vector2(pair[0],pair[1]))
		from_gate.append_array([Vector2(838.5,509.5),Vector2(834.5,509.5),Vector2(830.5,511.5),Vector2(826.5,511.5)])
		prefix=from_gate.size()
		trail=from_gate+trail
		var distance=0.
		for i in range(1,trail.size()):distance+=trail[i-1].distance_to(trail[i])
		print("CANOE path gate to bank ",distance," m")
	var destination=trail[0]
	trail.append_array([Vector2(703.42,455.5),Vector2(701.48,455.5),Vector2(697.,455.5),Vector2(696.,456.57)])
	w.teleport(destination.x,destination.y)
	for i in 22:await physics_frame
	jade.scripted_input=true
	var args=OS.get_cmdline_user_args()
	var photos="--photos" in args and DisplayServer.get_name()!="headless"
	var profile="--measure" in args and not photos
	if profile:process_frame.connect(sample)
	for leg in 2:
		if leg:w.cycle_state()
		w.set_hour(1260 if approach else (1120 if leg else 540))
		if approach:
			for j in 4:await process_frame
			for marker in ["Hemlock lodge fork","Hemlock supper fork"]:
				var post=w.street.plan.get_node(marker)
				if post.layers.story.visible!=(leg==1):
					print("CANOE wrong direction board ",marker)
					quit(1)
					return
			var bulbs=w.street.plan.camp_lamps
			if bulbs.size()!=3 or bulbs.any(func(l):return l.visible!=(leg==0)):
				print("CANOE circuit failed ",leg," count ",bulbs.size())
				quit(1)
				return
		w.street.orbit=1.13 if leg==0 else -1.82
		var worst=0.
		var frames=0
		var over=0
		if signpost.layers.story.visible!=(leg==1) or signpost.layers.normal.visible==(leg==1):
			print("CANOE era mismatch")
			quit(1)
			return
		for i in trail.size():
			var dest=trail[i]
			var here=Vector2(jade.position.x,jade.position.z)
			var budget=72+ceili(here.distance_to(dest)*22.)
			while here.distance_to(dest)>.21:
				jade.requested_direction=here.direction_to(dest)
				jade.requested_run=true
				await physics_frame
				frames+=1
				budget-=1
				here=Vector2(jade.position.x,jade.position.z)
				var gap=absf(jade.position.y-w.spawn_height(here.x,here.y))
				worst=maxf(worst,gap)
				if v.kind(here.x,here.y)==4:over+=1
				if budget<=0 or gap>1.04 or w.submerged(here.x,here.y) or not v.hits.has(Vector2i((here/50.).floor())*50):
					print("CANOE failed ",i," at ",jade.position," toward ",dest," gap ",gap)
					quit(1)
					return
			var mark=i if leg==0 else trail.size()-1-i
			if photos and (mark-prefix in [0,10,27,58,88,112,130,140,145,149] or (approach and mark in [10,36,40,65,83,87])):
				jade.requested_direction=Vector2.ZERO
				for step in 10:await process_frame
				await RenderingServer.frame_post_draw
				var img=root.get_texture().get_image()
				assert(img.save_jpg(args[0].path_join("boat-%d-%03d.jpg"%[leg,mark]),.91)==OK)
		jade.requested_direction=Vector2.ZERO
		for j in 16:await physics_frame
		print("CANOE ",leg," frames ",frames," over water ",over," gap ",worst," end ",jade.position)
		if over<20 or not jade.is_on_floor() or absf(jade.position.y-w.spawn_height(jade.position.x,jade.position.z))>.15:
			quit(1)
			return
		if profile:
			print("CANOE performance ",leg," frames ",times.size()," P50/P95/P99/peak ms frame ",stats(times)," CPU render ",stats(cpu)," GPU ",stats(gpu)," stream ",stats(stream)," slowest at ",slow_at)
			times.clear()
			cpu.clear()
			gpu.clear()
			stream.clear()
			peak=0.
			last=0
		trail.reverse()
	print("CANOE PASS")
	quit()

var times:Array[float]=[]
var cpu:Array[float]=[]
var gpu:Array[float]=[]
var stream:Array[float]=[]
var last:=0
var peak:=0.
var slow_at:Vector3

func sample():
	var now=Time.get_ticks_usec()
	if last:
		var dt=(now-last)*.001
		if dt>peak:
			peak=dt
			slow_at=current_scene.street.player.position
		times.append(dt)
		var rid=root.get_viewport_rid()
		cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(rid))
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
		stream.append(current_scene.valley.last_stream*.001)
	last=now

func stats(values):
	values.sort()
	var out=[]
	for fraction in [.5,.95,.99,1.]:
		out.append(snappedf(values[ceili(fraction*values.size())-1],.001))
	return out

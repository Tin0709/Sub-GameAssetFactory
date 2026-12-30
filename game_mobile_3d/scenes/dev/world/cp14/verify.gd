extends SceneTree
## Muted regression probe, run with --headless --audio-driver Dummy --fixed-fps 30
## --script res://scenes/dev/world/cp14/verify.gd -- routes doors
var w
var jade
var failures=0
var legs=0
var travel=0.
func _initialize():check.call_deferred()
func wait_ticks(n):
	for i in n:await physics_frame

func check():
	set_meta("cp14",true)
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	w=current_scene
	await wait_ticks(20)
	jade=w.street.player
	jade.scripted_input=true
	print("AUDIT ",w.valley.span," ",w.street.plan.crops.counts)
	for b in w.valley.layout.buildings:
		var label="%02d · %s"%[int(b.num),b.name]
		var loc=w.PLACES[label]
		w.teleport(loc[0],loc[1])
		await wait_ticks(18)
		var delta=Vector2(jade.position.x-loc[0],jade.position.z-loc[1])
		if delta.length()>1.5 or not jade.is_on_floor():
			print("FAIL lot ",b.id," ",delta," ",jade.position," ",jade.is_on_floor())
			failures+=1
	print("ARRIVALS ",92-failures,"/92")
	for aged in [false,true,false]:
		if w.street.plan.market.aged!=aged:w.cycle_state()
		await wait_ticks(10)
		var story=w.street.plan.outbreak
		if story.visible!=aged or story.get_child_count()!=4:
			print("FAIL phase ",aged)
			failures+=1
		for gate in story.get_children():
			if gate.solid.collision_layer!=int(aged):
				print("FAIL gate ",gate.position," ",aged)
				failures+=1
	print("PHASES ",failures," failures after 1996 / outbreak / 1996")
	if "doors" in OS.get_cmdline_user_args():await doorways()
	if "routes" in OS.get_cmdline_user_args():
		for route in w.valley.layout.routes:
			if "last" in OS.get_cmdline_user_args() and route[0] not in ["West Pond","Slate Run"]:continue
			print("BEGIN ",route[0]," ",Engine.get_process_frames())
			var path=[]
			for word in route[2].split(" "):
				var pair=word.split(",")
				path.append(Vector2(float(pair[0])-600.,float(pair[1])-450.))
			await follow(route[0],path)
	if "survey" in OS.get_cmdline_user_args() or "boiler" in OS.get_cmdline_user_args():
		await follow("Stores", [Vector2(-419,-184),Vector2(-392,-184),Vector2(-392,-196)])
		await follow("Bay B", [Vector2(-429,-271),Vector2(-429,-252),Vector2(-431.7,-252),Vector2(-429,-252),Vector2(-429,-229),Vector2(-418,-227)])
	if "survey" in OS.get_cmdline_user_args():
		# CP16 corrections. Start in the street and walk around the
		# fenced stock yard, into the mill and up each asphalt grade.
		for route in [["Stock",8],["Freight",0],["Repair",1],["Hill",5]]:
			var path=[]
			for point in w.valley.layout.roads.gravel[route[1]].points:
				path.append(Vector2(point[0]-600.,point[1]-450.))
			await follow(route[0],path)
		await follow("Turn", [Vector2(-416,-172),Vector2(-416,-120),Vector2(-408,-120)])
		await follow("Staff", [Vector2(-375,-148),Vector2(-372,-148),Vector2(-372,-125)])
		await follow("Shift", [Vector2(-386,-166),Vector2(-386,-183)])
		await follow("Green", [Vector2(-412,-126),Vector2(-369,-125),Vector2(-372,-72)])
		await follow("Briar", [Vector2(-502,0),Vector2(-502,-171)])
		await follow("North", [Vector2(-56,-140),Vector2(-56,-442)])
		await follow("Slate", [Vector2(504,0),Vector2(504,-186)])
		await follow("Branch", [Vector2(-300,-139),Vector2(-300,-165)])
		await follow("South", [Vector2(-56,142),Vector2(-56,440)])
	for b in w.valley.survey.bridges:
		var a=Vector2(b[0],b[1])
		var end=Vector2(b[2],b[3])
		await follow("Deck", [a.lerp(end,.015),a.lerp(end,.985)])
	print("DONE ",legs," legs, ",snappedf(travel,.1)," m, ",failures," exceptions")
	quit(1 if failures else 0)

func follow(label,path):
	var start=travel
	var before=failures
	w.teleport(path[0].x,path[0].y)
	await wait_ticks(12)
	jade.requested_run=true
	for k in range(1,path.size()):
		var goal=path[k]
		var best=INF
		var stale=0
		while true:
			var here=Vector2(jade.position.x,jade.position.z)
			var left=here.distance_to(goal)
			if left<.54:break
			if left<best-.08:
				best=left
				stale=0
			stale+=1
			if stale>65 or jade.position.y< -11.:
				failures+=1
				print("FAIL ",label," ",k," ",jade.position," toward ",goal)
				jade.requested_direction=Vector2.ZERO
				w.teleport(goal.x,goal.y)
				await wait_ticks(10)
				break
			jade.requested_direction=here.direction_to(goal)
			await physics_frame
			travel+=here.distance_to(Vector2(jade.position.x,jade.position.z))
		legs+=1
	jade.requested_direction=Vector2.ZERO
	print("TRAVEL ",label," ",snappedf(travel-start,.1)," m ",failures-before," stalls")

# Walk across the actual porch/door threshold then back to the arrival point.
# Target depths are in the original building frame, including reversed plots.
func doorways():
	var site=w.street.plan.settlement
	var depths={"SF-09":4.7,"SF-06":5.3,"SF-07":5.5,"SF-08":5.3,"SF-14":8.2,
		"SF-15":2.8,"Mill-M":13.4,"SF-11":8.,"SF-04":3.,"Mill-0":3.4,"Elm-1":3.7,"SF-01":3.4}
	var passed=0
	for phase in [0,1]:
		for id in depths:
			var b=site.at[id]
			var door=site.entry(id)
			w.teleport(door.x,door.z)
			await wait_ticks(14)
			var pos=b.to_local(door)
			var start_failures=failures
			for goal in [depths[id],pos.z]:
				var dest=b.to_global(Vector3(pos.x,0.,goal))
				for step in 460:
					var diff=Vector2(dest.x-jade.position.x,dest.z-jade.position.z)
					if diff.length()<.22:break
					jade.requested_direction=diff.normalized()
					await physics_frame
				jade.requested_direction=Vector2.ZERO
				await wait_ticks(4)
				var stop=b.to_local(jade.position)
				if Vector2(stop.x-pos.x,stop.z-goal).length()>.5:
					failures+=1
					print("FAIL threshold ",phase," ",id," ",stop," expected ",goal)
			if failures==start_failures:passed+=1
		w.cycle_state()
		await wait_ticks(10)
	print("DOORS ",passed,"/",depths.size()*2)

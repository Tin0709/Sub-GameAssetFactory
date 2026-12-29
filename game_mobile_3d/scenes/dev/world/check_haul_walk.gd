extends SceneTree
## Drive the real World controller from Mill Road to the flooded cut.
## Only the initial landing uses teleport. No pauses between survey points.
func _initialize():
	run.call_deferred()

func run():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	var w=current_scene
	var route:=PackedVector2Array()
	for pair in w.valley.survey.get("quarry",{}).get("haul",[]):
		route.append(Vector2(pair[0],pair[1]))
	var rim="rim_walk" in OS.get_cmdline_user_args()
	if rim:
		route.clear()
		for x in range(897,848,-1):
			var row:=[]
			for z in range(-334,-301):
				if w.valley.kind(x+.5,z+.5)==9:row.append(z+.5)
			if row.is_empty():
				print("HAUL missing survey trail at ",x)
				quit(1)
				return
			# Use a common dirt cell at each column boundary. A diagonal
			# between cell centres can graze adjacent turf on tight bends.
			if route.is_empty():
				route.append(Vector2(x+.5,row[0]))
				continue
			var join=clampf(route[-1].y,row.front(),row.back())
			if join!=route[-1].y:route.append(Vector2(x+1.5,join))
			route.append(Vector2(x+.5,join))
	var metres:=0.
	for i in range(1,route.size()):
		metres+=route[i-1].distance_to(route[i])
	if (rim and metres<50.) or (not rim and (metres<412. or route[0].y<15. or route[-1].y> -140.)):
		print("HAUL incomplete survey ",metres," m")
		quit(1)
		return
	var jade=w.street.player
	w.teleport(route[0].x,route[0].y)
	for i in 18:await physics_frame
	var start:=Vector2(jade.position.x,jade.position.z)
	if start.distance_to(route[0])>.25 or not jade.is_on_floor():
		print("HAUL failed landing ",jade.position," target ",route[0])
		quit(1)
		return
	jade.scripted_input=true
	jade.requested_run=true
	var ok=await follow(w,jade,route,metres)
	jade.requested_direction=Vector2.ZERO
	jade.requested_run=false
	for i in 12:await physics_frame
	jade.scripted_input=false
	var end:=Vector2(jade.position.x,jade.position.z)
	var miss:=end.distance_to(route[-1])
	print("HAUL end ",jade.position," miss ",miss," grounded ",jade.is_on_floor())
	quit(int(not ok or miss>.45 or not jade.is_on_floor() or w.submerged(end.x,end.y)))

func follow(w,jade,route:PackedVector2Array,metres:float):
	var here:=Vector2(jade.position.x,jade.position.z)
	var visited:={}
	var ticks:=0
	var travelled:=0.
	var worst:=0.
	var max_gap:=0.
	var air:=0
	var longest:=0
	for i in range(1,route.size()):
		var dest:=route[i]
		var budget:=Engine.physics_ticks_per_second*2
		while here.distance_to(dest)>.14:
			jade.requested_direction=here.direction_to(dest)
			await physics_frame
			ticks+=1
			budget-=1
			var before:=here
			here=Vector2(jade.position.x,jade.position.z)
			travelled+=before.distance_to(here)
			var key:=Vector2i((here/50.).floor())*50
			visited[key]=true
			var track:=Geometry2D.get_closest_point_to_segment(here,route[i-1],dest)
			var error:=here.distance_to(track)
			var gap:=absf(jade.position.y-w.valley.ground(here.x,here.y))
			var kind:int=w.valley.kind(here.x,here.y)
			worst=maxf(worst,error)
			max_gap=maxf(max_gap,gap)
			air=0 if jade.is_on_floor() else air+1
			longest=maxi(longest,air)
			if (budget<=0 or error>.35 or gap>.51 or air>Engine.physics_ticks_per_second*.25
					or not w.valley.hits.has(key) or kind not in [9,10,11,12] or w.wading.active):
				print("HAUL fault at ",jade.position," segment ",i," target ",dest,
					" track ",error," gap ",gap," air ",air," kind ",kind," loaded ",
					w.valley.hits.has(key)," wading ",w.wading.active," budget ",budget)
				return false
	print("HAUL ",route.size()," points ",metres," m travelled ",travelled," ticks ",ticks,
		" cells ",visited.size()," max deviation ",worst," max ground gap ",max_gap," longest air ",longest)
	# At right-angle stair turns the controller rounds each waypoint
	# within its 14 cm capture radius. Count only the turns, never skips.
	var turns:=0
	for i in range(1,route.size()-1):
		if route[i-1].direction_to(route[i]).dot(route[i].direction_to(route[i+1]))<.1:turns+=1
	return travelled>=metres-1.-turns*.14

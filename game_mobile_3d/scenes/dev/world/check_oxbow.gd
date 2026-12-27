extends "check_trail.gd"
## The wash ends on dry shingle. The first open water at z=347 is x=375.
## Both routes cross the z=350 collision join and turn without teleporting.
const DOWN=[
	Vector2(353.5,365.5),Vector2(358.5,360.5),Vector2(363.5,354.5),
	Vector2(366.5,353.5),Vector2(370.5,351.5),Vector2(373.5,348.5),
	Vector2(374.5,347.5)]
const ACROSS=[Vector2(368.5,358.5),Vector2(368.5,352.5),Vector2(368.5,344.5)]
const NORTH=Vector2i(350,300)
const SOUTH=Vector2i(350,350)

func run():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	var world=current_scene
	var v=world.valley
	var jade=world.street.player
	var failed=false
	for cross in [false,true]:
		var label="Cross" if cross else "Down"
		var route=(ACROSS if cross else DOWN).duplicate()
		world.teleport(route[0].x,route[0].y)
		for i in 12:await physics_frame
		if not check_seam(v):
			quit(1)
			return
		jade.scripted_input=true
		for way in ["out","back"]:
			if not await travel(v,jade,route,cross,label+" "+way):
				failed=true
				break
			route.reverse()
		jade.requested_direction=Vector2.ZERO
		jade.requested_run=false
		jade.scripted_input=false
	quit(int(failed))

func check_seam(v):
	# tiles.py averages the four adjacent cell tops at each corner.
	# Compare the two real HeightMapShape3D edges with those same cells.
	for key in [NORTH,SOUTH]:
		var body=v.hits.get(key)
		if not is_instance_valid(body) or body.get_child_count()==0:
			print("OXBOW missing collision tile ",key)
			return false
		var shape=body.get_child(0).shape
		if not shape is HeightMapShape3D or shape.map_width!=51 or shape.map_depth!=51:
			print("OXBOW invalid height grid ",key)
			return false
		var grid=shape.map_data
		for x in range(367,375):
			var expected=0.
			for dx in [-.5,.5]:
				for dz in [-.5,.5]:expected+=.25*v.ground(x+dx,350.+dz)
			var actual=grid[(350-key.y)*51+x-key.x]
			if absf(actual-expected)>.001:
				print("OXBOW seam ",key," x ",x," collision ",actual," survey ",expected)
				return false
	return true

func travel(v,jade,route,cross,label):
	var here=Vector2(jade.position.x,jade.position.z)
	var frames=0
	var worst=0.
	var low=INF
	var visited={}
	for dest in route:
		var budget=60+ceili(here.distance_to(dest)*22.)
		while here.distance_to(dest)>=.18:
			jade.requested_run=true
			jade.requested_direction=here.direction_to(dest)
			await physics_frame
			frames+=1
			budget-=1
			here=Vector2(jade.position.x,jade.position.z)
			var key=Vector2i((here/50.).floor())*50
			var y=v.ground(here.x,here.y)
			var gap=absf(jade.position.y-y)
			worst=maxf(worst,gap)
			low=minf(low,y)
			visited[key]=true
			if budget<=0 or gap>.51 or not v.hits.has(key) or v.kind(here.x,here.y)==4:
				print("OXBOW ",label," stopped ",jade.position," toward ",dest,
					" ground ",y," kind ",v.kind(here.x,here.y)," loaded ",v.hits.has(key)," budget ",budget)
				return false
	jade.requested_direction=Vector2.ZERO
	jade.requested_run=false
	for i in 10:await physics_frame
	here=Vector2(jade.position.x,jade.position.z)
	var dry=v.kind(here.x,here.y)!=4
	var arrived=here.distance_to(route.back())<.5 and jade.is_on_floor()
	# The transverse route must reach both dry banks and the lower bed.
	# Surface paint may change with the season.
	var rim=minf(v.ground(route.front().x,route.front().y),v.ground(route.back().x,route.back().y))
	var crossed=visited.has(NORTH) and visited.has(SOUTH) and (not cross or low<rim)
	print("OXBOW ",label," frames ",frames," delta ",worst," low ",low," end ",jade.position,
		" grounded ",jade.is_on_floor()," dry ",dry," crossed ",crossed)
	return arrived and dry and crossed

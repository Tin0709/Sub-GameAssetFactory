extends SceneTree
## Both directions, using the terrain collision and actual player step logic.
func _initialize():
	run.call_deferred()

# Verify both sides of the survey-to-shader boundary, including paths
# crossing a stream cell. Wheel tracks and the CPU map keep all bytes.
func check_footprint(v):
	var data=v.land.duplicate()
	var encoded=v.footpath_ink(data)
	var corners={}
	var edges=0
	var cells=0
	var steps=0
	for idx in v.top.size():
		var at=3*idx
		if v.land[at]!=9 or v.land[at+1]!=0:
			if data[at]!=v.land[at] or data[at+1]!=v.land[at+1] or data[at+2]!=v.land[at+2]:return false
			continue
		if data[at]!=28 or v.land[at+2]!=0:return false
		var pos=Vector2i(idx%v.span.x,idx/v.span.x)+v.offset
		var y=v.top[idx]
		var code=data[at+1]
		for dir in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			var d=v.ground(pos.x+dir.x,pos.y+dir.y)-y
			var expected=1 if d>.31 else 2 if d<-.31 else 0
			if code%3!=expected:return false
			if expected:steps+=1
			code/=3
		if code!=posmod(roundi(y*2),3):return false
		var bits=data[at+2]
		for delta in [Vector2i.ONE,Vector2i.DOWN,Vector2i.RIGHT,Vector2i.ZERO]:
			var corner=pos+delta
			if not corners.has(corner):
				var n=0
				for side in [Vector2i.ZERO,Vector2i.UP,Vector2i.LEFT,-Vector2i.ONE]:
					n+=int(v.kind(corner.x+side.x,corner.y+side.y)<3)
				corners[corner]=n
			if bits%4!=corners[corner]:return false
			bits/=4
			if posmod(corner.x,50)==0 or posmod(corner.y,50)==0:edges+=1
		cells+=1
	print("Footpaths ",cells," corners ",corners.size()," border samples ",edges," step edges ",steps)
	return encoded==cells and steps>0 and edges>0

func run():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	var world=current_scene
	var p=world.street.player
	var failed=false
	var args=OS.get_cmdline_user_args()
	if "footprint" in args:
		quit(0 if check_footprint(world.valley) else 1)
		return
	if "walks" in args:
		var routes={
			"west":[[-80.16,30.16],[-80.16,147.08],[-36,147.08]],
			"east":[[33.15,30.16],[33.15,38.855],[31.28,38.855],[31.28,147.08],[70,147.08]],
			"campus":[[81,70],[81,88.08],[81,121.],[81,125.34],[91.,125.34],[91.,120.],[79.,120.],[79.,125.34],[77.5,125.34],[77.5,121.],[81.,121.],[81.,95.77],[64.,95.77],[64.,79.92]],
			"park":[[-306,88.08],[96,88.08]],
			"elm":[[-306,147.08],[109,147.08]],
			"county":[[-50.63,-86.],[-50.63,-5.42],[-49.704,-5.42],[-49.704,10.117],[-58.5,10.117],[-58.5,18.7]],
			"oak":[[-50.63,-53.26],[76.,-53.26]],
			"post":[[-36,-53.26],[-36,-44.83],[51,-44.83],[51,-53.26]],
			"shops":[[51,-44.83],[71,-44.83]],
			"library":[[-36,62.],[4,62.],[4,88.08],[-36,88.08],[-36,62.]]}
		if "folds" in args:
			# Cross the flower bank, the saddle below the track and the deep
			# southern swale. The longer diagonals also cross tile boundaries.
			routes={"flower":[[589.,406.],[613.,415.],[628.,431.],[644.,444.]],
				"saddle":[[600.,472.],[618.,496.],[643.,517.],[651.,539.]],
				"swale":[[642.,471.],[660.,493.],[679.,502.],[692.,516.]]}
		if "cutbank" in args:
			routes={"spillway":[[257.5,-138.5],[257.5,-131.5],[253.5,-126.5],[250.5,-118.5]],
				"nose":[[240.5,-136.5],[241.5,-129.5],[244.5,-123.5]],
				"traverse":[[232.5,-128.5],[247.5,-131.5],[257.5,-132.5],[272.5,-133.5]]}
		for key in routes:
			if "folds" not in args and "cutbank" not in args and args.size()>1 and key not in args:continue
			var route=[]
			var a=Vector2(routes[key][0][0],routes[key][0][1])
			for pair in routes[key]:
				var b=Vector2(pair[0],pair[1])
				var n=maxi(1,ceili(a.distance_to(b)/5.))
				for i in range(1,n+1):
					var at=a.lerp(b,float(i)/n)
					route.append([at.x,at.y])
				a=b
			if await walk_trail(world,p,key,route):failed=true
	elif "diamond" in args:
		var stops=[[-106,-111],[-106,-102],[-106,-95],[-114,-95],[-120,-95],[-130,-88.5],[-140,-82],[-150,-79],[-159,-77],[-146.07,-89.93],[-159,-102.86],[-171.93,-89.93],[-159,-77]]
		if await walk_trail(world,p,"diamond",stops):failed=true
	elif "lanes" in args:
		var lanes=world.valley.survey.lanes
		for j in lanes.size():
			if args.size()>1 and str(j) not in args:continue
			var pairs=[]
			for i in range(0,lanes[j].size(),2):pairs.append([lanes[j][i],lanes[j][i+1]])
			if await walk_trail(world,p,"lane "+str(j),pairs):failed=true
	else:
		for name in ["bishop_trail","reed_trail"]:
			if await walk_trail(world,p,name):failed=true
		world.cycle_state()
		if await walk_trail(world,p,"reed_trail"):failed=true
	quit(int(failed))

func walk_trail(world,p,name,guide=[]):
	var route=world.valley.survey[name].duplicate() if guide.is_empty() else guide
	var failed=false
	for way in ["up","down"]:
		world.teleport(route[0][0],route[0][1])
		for i in 12:await physics_frame
		p.scripted_input=true
		p.requested_run=true
		var steps=0
		var worst=0.
		for pt in route:
			var end=Vector2(pt[0],pt[1])
			var miss=INF
			for frame in (400 if name=="diamond" else 145):
				var here=Vector2(p.position.x,p.position.z)
				miss=here.distance_to(end)
				if miss<.22:break
				p.requested_direction=here.direction_to(end)
				worst=maxf(worst,absf(p.position.y-world.valley.ground(here.x,here.y)))
				steps+=1
				await physics_frame
			if miss>=.22:
				print("Stuck at ",p.position," approaching ",end)
				failed=true
				break
		p.requested_direction=Vector2.ZERO
		p.scripted_input=false
		print(name," ",way," frames ",steps," ground delta ",worst," end ",p.position)
		if worst>1.05:failed=true
		route.reverse()
	return failed

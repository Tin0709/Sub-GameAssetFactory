extends "check_trail.gd"
## Headless, fixed 60 Hz. Walk from the cabin by default. Pass -- ford
## for the inlet alone or -- both to check both routes in one loaded world.
const POOL=Vector2i(-383,-511)
const LEVEL=43.5

func run():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	var world=current_scene
	if not check_pool(world.valley):
		quit(1)
		return
	var args=OS.get_cmdline_user_args()
	if "stands" in args:
		for key in world.valley.flora.stands:
			for t in world.valley.flora.stands[key]+world.valley.flora.outcrops.get(key,[]):
				var p=t.origin
				if (absf(p.x+316.)<8. and absf(p.z+504.)<7.) or (absf(p.x+362.)<6. and absf(p.z+503.)<10.):
					print("Glade root ",p," kind ",world.valley.kind(p.x,p.z)," size ",t.basis.get_scale().y)
		quit(0)
		return
	var failed=false
	for ford in [false,true]:
		if "both" not in args and ford!=("ford" in args):continue
		var key="glade_ford" if ford else "glade_trail"
		var route=world.valley.survey.get(key,[]).duplicate()
		if route.size()<2:
			print("Missing route ",key)
			failed=true
			continue
		world.teleport(route[0][0],route[0][1])
		for i in 12:await physics_frame
		var p=world.street.player
		p.scripted_input=true
		# Turn around at the endpoint without a second safe-landing search.
		for way in ["out","back"]:
			if not await traverse(world,p,route,ford,key+" "+way):
				failed=true
				break
			route.reverse()
		p.requested_direction=Vector2.ZERO
		p.requested_run=false
		p.scripted_input=false
	quit(int(failed))

func check_pool(v):
	# Decode the shipped bed and depth bytes, across both the still pond
	# and its flooded swale. A dry neighbour below the sheet leaves an open edge.
	var rim=0
	for z in range(-529,-485):
		for x in range(-413,-312):
			var i=v.index(x,z)
			if v.land[i*3]!=4:continue
			var still=v.land[i*3+1]==0
			var depth=.5*roundf((v.land[i*3+2]-128.)/34.)-(0. if still else .05)
			var y=v.top[i]+depth
			if not still or depth<=0. or not is_equal_approx(y,LEVEL):
				print("Glade water ",Vector2i(x,z)," face ",y," depth ",depth)
				return false
			for j in [i-1,i+1,i-v.span.x,i+v.span.x]:
				if v.land[j*3]==4:continue
				if v.top[j]<y-.001:
					print("Glade open shore at ",Vector2i(x,z)," face ",y," bank ",v.top[j])
					return false
				rim+=1
	print("Glade shoreline edges ",rim)
	var center=v.index(POOL.x,POOL.y)*3
	return rim>0 and v.land[center]==4 and v.land[center+1]==0

func traverse(world,p,route,ford,label):
	var v=world.valley
	var steps=0
	var wet=0
	var worst=0.
	for pair in route:
		var dest=Vector2(pair[0],pair[1])
		var here=Vector2(p.position.x,p.position.z)
		var budget=60+ceili(here.distance_to(dest)*22.)
		while here.distance_to(dest)>=.22:
			p.requested_run=true
			p.requested_direction=here.direction_to(dest)
			await physics_frame
			here=Vector2(p.position.x,p.position.z)
			steps+=1
			budget-=1
			var gap=absf(p.position.y-v.ground(here.x,here.y))
			worst=maxf(worst,gap)
			if v.kind(here.x,here.y)==4:wet+=1
			if budget<=0 or gap>1.05 or not v.hits.has(Vector2i((here/50.).floor())*50) or (not ford and wet>0):
				print(label," failed at ",p.position," toward ",dest," ground delta ",gap," wet ",wet)
				return false
	print(label," frames ",steps," wet ",wet," ground delta ",worst," end ",p.position)
	return steps>0 and (not ford or wet>0)

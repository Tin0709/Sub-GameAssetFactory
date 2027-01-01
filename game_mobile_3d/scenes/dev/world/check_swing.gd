extends "check_trail.gd"
const Bridge=preload("swing.gd")
func run():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	var w=current_scene
	var route=[]
	for line in w.valley.survey.lanes:
		if line[-2]==738 and line[-1]==565:
			for i in range(0,line.size()-2,2):route.append([line[i],line[i+1]])
	if route.size()<225 or not w.valley.redbud:
		print("SWING missing lane")
		quit(1)
		return
	if "short" in OS.get_cmdline_user_args():route=route.slice(-10)
	route.append_array(Bridge.PATH)
	# Follow the service path around the dining hall, then the council ring.
	route.append_array([[805.5,499.],[814.,498.],[823.,499.],[824.,505.],[823.,510.5],[830.,511.5],[837.,510.]])
	var metres=0.
	for i in range(1,route.size()):
		metres+=Vector2(route[i][0]-route[i-1][0],route[i][1]-route[i-1][1]).length()
	print("SWING metres ",metres)
	var p=w.street.player
	w.teleport(770.,540.)
	for i in 20:await physics_frame
	if p.position.distance_to(Bridge.CENTER)>.12 or not p.is_on_floor() or w.submerged(770.,540.):
		print("SWING bad landing ",p.position)
		quit(1)
		return
	# Sample the entire continuous collider, not just the centreline.
	var space=p.get_world_3d().direct_space_state
	for i in range(-62,63):
		var center=Bridge.CENTER+Vector3(1.,0.,-1.).normalized()*i*.5
		for side in [-1,1]:
			var across=Vector3(1.,0.,1.).normalized()*side
			var start=center+across*.66
			var q=PhysicsRayQueryParameters3D.create(start+Vector3.UP,start-Vector3.UP,1,[p.get_rid()])
			var floor_hit=space.intersect_ray(q)
			if floor_hit.is_empty() or absf(floor_hit.position.y-w.spawn_height(start.x,start.z))>.04:
				print("SWING broken tread ",start," ",floor_hit)
				quit(1)
				return
			if abs(i)>57:continue
			q.from=center+Vector3.UP*.74
			q.to=q.from+across*1.25
			if space.intersect_ray(q).is_empty():
				print("SWING missing rail ",i," ",side)
				quit(1)
				return
	print("SWING deck 250 rail 230")
	w.teleport(route[0][0],route[0][1])
	for j in 15:await physics_frame
	p.scripted_input=true
	for i in 2:
		if not await traverse(w,p,route,"SWING "+str(i)):
			quit(1)
			return
		p.requested_direction=Vector2.ZERO
		route.reverse()
		if i==0:
			w.cycle_state()
			w.set_hour(1260)
			for j in 15:await physics_frame
	print("SWING PASS")
	quit()

func traverse(world,p,route,label):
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
			var gap=absf(p.position.y-world.spawn_height(here.x,here.y))
			worst=maxf(worst,gap)
			if world.submerged(here.x,here.y):wet+=1
			if budget<=0 or gap>1.05 or not v.hits.has(Vector2i((here/50.).floor())*50) or wet>0:
				print(label," failed at ",p.position," toward ",dest," ground delta ",gap," wet ",wet)
				return false
	print(label," frames ",steps," wet ",wet," ground delta ",worst," end ",p.position)
	return steps>0 and wet==0

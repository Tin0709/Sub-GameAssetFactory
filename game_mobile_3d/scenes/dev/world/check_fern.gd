extends "check_swing.gd"
func run():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	var w=current_scene
	var p=w.street.player
	var stop=w.street.plan.get_node("Fern Hollow")
	var route=[[110.5,-424.5],[116.5,-406.5],[122.5,-388.5],[123.5,-385.5],
		[118.,-383.5],[117.55,-382.2],[115.63,-382.16],[115.4,-383.78],
		[115.89,-384.83],[115.69,-386.89],[111.86,-386.94],[111.81,-383.02],
		[114.72,-383.41],[115.42,-383.64],[115.5,-382.22],[118.,-382.14],
		[123.5,-385.5],[126.5,-378.5],[133.5,-361.5],[145.5,-334.5],[166.5,-289.5],
		[168.,-284.5],[177.,-283.],[190.,-280.],[177.,-283.],[169.,-283.],
		[172.5,-276.5],[178.5,-262.5]]
	w.teleport(169.,-283.)
	for j in 18:await physics_frame
	var post=Vector3(166.5,1.,-282.5)
	var ray=PhysicsRayQueryParameters3D.create(post+Vector3.UP*3.,post,1)
	var result=w.get_world_3d().direct_space_state.intersect_ray(ray)
	if result.is_empty() or absf(result.position.y-post.y-2.385)>.01:
		print("FERN missing fingerpost ",result)
		quit(1)
		return
	w.teleport(117.5,-382.5)
	for j in 18:await physics_frame
	for point in [Vector3(-1.1,1.174,-.92),Vector3(1.47,.52,.74),Vector3(-.73,.452,1.66),Vector3(1.78,.524,-1.38)]:
		var foot=stop.global_position+Vector3(point.x,0,point.z)
		var query=PhysicsRayQueryParameters3D.create(foot+Vector3.UP*2.,foot,1)
		var hit=w.get_world_3d().direct_space_state.intersect_ray(query)
		if absf(w.valley.ground(foot.x,foot.z)-foot.y)>.01 or hit.is_empty() or absf(hit.position.y-foot.y-point.y)>.01:
			print("FERN collision/grade mismatch ",foot," ",hit)
			quit(1)
			return
	print("FERN 4 contact points checked")
	w.teleport(route[0][0],route[0][1])
	for j in 15:await physics_frame
	p.scripted_input=true
	for phase in 2:
		if stop.layers.story.visible!=(phase==1) or stop.layers.packed.visible!=(phase==0):
			print("FERN state failed")
			quit(1)
			return
		if not await traverse(w,p,route,"FERN "+str(phase)):
			quit(1)
			return
		p.requested_direction=Vector2.ZERO
		if phase==0:
			w.cycle_state()
			w.set_hour(1260)
			route.reverse()
			for j in 12:await physics_frame
	print("FERN PASS")
	quit()

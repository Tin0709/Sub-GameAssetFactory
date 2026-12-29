extends "check_swing.gd"
func run():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	var w=current_scene
	var route=preload("bishop_brow.gd").PATH.duplicate()
	route.push_front([-48.,-570.])
	var site=preload("bishop_brow.gd").BENCH
	var views=0
	for i in w.VIEWS.size():
		var item=w.VIEWS[i]
		if not item[0].begins_with("Bishop Brow"):continue
		w.choose_lens(6+i)
		for frame in 18:await physics_frame
		var v=item[2]
		if v.size()==6:
			if w.lens_id!=2 or w.fly.distance_to(Vector3(v[0],v[1],v[2]))>.01:
				print("BROW invalid fly view")
				quit(1)
				return
		elif not w.street.player.is_on_floor() or Vector2(w.street.player.position.x,w.street.player.position.z).distance_to(Vector2(v[0],v[1]))>.2:
			print("BROW invalid arrival ",item[0])
			quit(1)
			return
		views+=1
	if views!=3:
		print("BROW missing lens")
		quit(1)
		return
	print("BROW lenses ",views)
	w.teleport(38.5,-551.5)
	for j in 18:await physics_frame
	var base=Vector3(site.x,w.valley.ground(site.x,site.y),site.y)
	var query=PhysicsRayQueryParameters3D.create(base+Vector3.UP*2.,base,1)
	var hit=w.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty() or absf(hit.position.y-base.y-.834)>.01:
		print("BROW missing monument ",hit)
		quit(1)
		return
	if "--timber" in OS.get_cmdline_user_args():
		# Follow the surveyed curve rather than cutting through the trees.
		route.append_array([[101.5,-469.5],[104.5,-451.5],[110.5,-424.5],
			[116.5,-406.5],[122.5,-388.5],[133.5,-361.5],[145.5,-334.5],
			[154.5,-316.5],[166.5,-289.5],[178.5,-262.5],[185.5,-244.5],
			[194.5,-217.5],[199.5,-199.5],[203.5,-181.5],[206.5,-163.5],
			[214.,-159.],[214.,-117.]])
	var metres=0.
	for i in range(1,route.size()):
		metres+=Vector2(route[i][0]-route[i-1][0],route[i][1]-route[i-1][1]).length()
	print("BROW metres ",metres)
	var p=w.street.player
	w.teleport(route[0][0],route[0][1])
	for j in 15:await physics_frame
	p.scripted_input=true
	for phase in 2:
		if not await traverse(w,p,route,"BROW "+str(phase)):
			quit(1)
			return
		p.requested_direction=Vector2.ZERO
		route.reverse()
		w.cycle_state()
		w.set_hour(1260)
		for j in 12:await physics_frame
	print("BROW PASS")
	quit()

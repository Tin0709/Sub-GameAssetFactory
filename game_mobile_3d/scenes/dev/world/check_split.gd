extends "check_swing.gd"
const Split=preload("willow_split.gd")

func run():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	var w=current_scene
	var p=w.street.player
	w.teleport(-434.,316.)
	for j in 20:await physics_frame
	if p.position.distance_to(Split.CENTER)>.12 or not p.is_on_floor():
		print("SPLIT landing failed ",p.position)
		quit(1)
		return
	var space=p.get_world_3d().direct_space_state
	for i in range(-27,28):
		for x in [-.55,0.,.55]:
			var a=Split.CENTER+Vector3(x,0.,i*.2)
			var query=PhysicsRayQueryParameters3D.create(a+Vector3.UP*.5,a-Vector3.UP*.5,1,[p.get_rid()])
			var solid=space.intersect_ray(query)
			if solid.is_empty() or absf(solid.position.y-w.spawn_height(a.x,a.z))>.05 or w.submerged(a.x,a.z):
				print("SPLIT bad deck ",a," ",solid)
				quit(1)
				return
	print("SPLIT deck 165")
	var route=[[-375.,168.],[-391.,192.],[-399.,213.],[-410.,237.],[-424.,265.]]
	route.append_array(Split.PATH)
	var metres:=0.
	for i in range(1,route.size()):
		metres+=Vector2(route[i][0]-route[i-1][0],route[i][1]-route[i-1][1]).length()
	print("SPLIT metres ",metres)
	w.teleport(route[0][0],route[0][1])
	for j in 20:await physics_frame
	p.scripted_input=true
	for i in 2:
		if not await traverse(w,p,route,"SPLIT "+str(i)):
			quit(1)
			return
		p.requested_direction=Vector2.ZERO
		if i==0:
			route.reverse()
			w.cycle_state()
			w.set_hour(1260)
			for j in 15:await physics_frame
	# Probe the approaches off centre. A downward ray alone missed a
	# character snag on the first version of the south bank.
	for x in [-434.38,-433.72]:
		var lane=[[x,307.],[x,324.]]
		p.scripted_input=false
		w.teleport(x,307.)
		for j in 20:await physics_frame
		p.scripted_input=true
		for j in 2:
			if not await traverse(w,p,lane,"SPLIT edge "+str(x)):
				quit(1)
				return
			p.requested_direction=Vector2.ZERO
			lane.reverse()
	print("SPLIT PASS")
	quit()

extends "check_swing.gd"

func run():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	var w=current_scene
	var kit=w.street.plan.get_node("County 6 morning pickup")
	var p=w.street.player
	var route=[[-48.,-365.],[-48.,-571.],[-52.3,-571.],[-52.8,-573.5],[-52.6,-575.],[-55.,-575.],[-55.,-571.],[-66.,-571.]]
	w.teleport(route[0][0],route[0][1])
	for j in 15:await physics_frame
	p.scripted_input=true
	for phase in 2:
		if w.street.plan.market.aged!=(phase==1):w.cycle_state()
		for j in 8:await physics_frame
		if kit.layers.story.visible!=(phase==1) or not await traverse(w,p,route,"RIDGE "+str(phase)):
			quit(1)
			return
		p.requested_direction=Vector2.ZERO
		if phase==0:
			var space=p.get_world_3d().direct_space_state
			for site in [Vector3(-53.75,0.,-573.48),Vector3(-53.884,0.,-572.25)]:
				var ray=PhysicsRayQueryParameters3D.create(site+Vector3.UP*2.,site,1,[p.get_rid()])
				var hit=space.intersect_ray(ray)
				if hit.get("collider")!=kit.solid or absf(w.valley.ground(site.x,site.z))>.001:
					print("RIDGE contact error ",site)
					quit(1)
					return
			# Sweep southbound bus and car approach to the Bishop carport.
			var probe=PhysicsShapeQueryParameters3D.new()
			var hull=BoxShape3D.new()
			probe.shape=hull
			probe.exclude=[p.get_rid()]
			probe.collision_mask=1
			for path in [[-48.,-603.,2.55,3.3,10.8,0.,60.],[-47.,-579.39,5.38,2.06,2.15,-15.,0.]]:
				hull.size=Vector3(path[2],path[3],path[4])
				probe.transform=Transform3D(Basis.IDENTITY,Vector3(path[0],.16+path[3]*.5,path[1]))
				probe.motion=Vector3.ZERO
				var occupied=not space.intersect_shape(probe,1).is_empty()
				probe.motion=Vector3(path[5],0.,path[6])
				if occupied or space.cast_motion(probe)[0]<1.:
					print("RIDGE clearance failed ",path)
					quit(1)
					return
			print("RIDGE bus and driveway swept clear")
			route.reverse()
			w.set_hour(1260)
	print("RIDGE PASS")
	quit()

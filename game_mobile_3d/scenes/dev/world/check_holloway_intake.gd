extends "check_swing.gd"
func run():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	var w=current_scene
	var p=w.street.player
	var site=w.street.plan.get_node_or_null("Holloway Intake")
	if not site:
		print("PUMP missing")
		quit(1)
		return
	var route=[[266.,75.],[270.5,73.5],[272.55,72.55],[273.7,71.74],[275.8,71.65],[276.32,73.48],[276.21,75.81],[274.,75.63],[272.62,75.32],[270.5,73.5],[266.,75.]]
	for x in [273.56,274.5,275.44]:
		for z in [73.21,73.95,74.69]:
			if w.valley.ground(x,z)!=0.:
				print("PUMP foundation ",x," ",z)
				quit(1)
				return
	if not w.submerged(275.03,81.52) or w.valley.ground(275.03,81.52)>-2.45:
		print("PUMP dry strainer")
		quit(1)
		return
	w.teleport(266.,75.)
	for i in 25:await physics_frame
	p.scripted_input=true
	for phase in 2:
		if not await traverse(w,p,route,"PUMP "+str(phase)):
			quit(1)
			return
		p.requested_direction=Vector2.ZERO
		var ray=PhysicsRayQueryParameters3D.create(Vector3(273.,.8,73.95),Vector3(274.5,.8,73.95),1,[p.get_rid()])
		var hit=w.get_world_3d().direct_space_state.intersect_ray(ray)
		if hit.get("collider")!=site.solid or site.layers.story.visible!=(phase==1) or site.layers.packed.visible!=(phase==0):
			print("PUMP collision or era ",hit,site.layers.story.visible)
			quit(1)
			return
		w.cycle_state()
		route.reverse()
		w.set_hour(1260)
		for i in 15:await physics_frame
	print("PUMP PASS")
	quit()

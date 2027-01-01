extends "check_glade.gd"
## Check the entire switchback, including collision residency at cell boundaries.
func run():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	var w=current_scene
	var p=w.street.player
	var route=w.valley.survey.radio_track.duplicate()
	if "bend" in OS.get_cmdline_user_args():
		var closest=0
		var gap=INF
		for i in route.size():
			var d=Vector2(route[i][0],route[i][1]).distance_to(Vector2(-685.,337.))
			if d<gap:
				gap=d
				closest=i
		var side=[[-685.,335.],[-685.,332.],[-685.62,331.72],[-685.22,329.68],[-684.31,330.63],[-683.66,331.62],[-685.,333.5],[-685.,335.],route[closest]]
		route=route.slice(0,closest+1)+side+route.slice(closest+1)
	route.append_array([[-814.,468.5],[-810.,468.5],[-807.4,466.],[-807.4,459.],[-807.4,458.],[-810.5,458.]])
	w.teleport(route[0][0],route[0][1])
	for i in 14:await physics_frame
	p.scripted_input=true
	if not await traverse(w,p,route,false,"RELAY ascent"):
		for j in p.get_slide_collision_count():
			var c=p.get_slide_collision(j)
			print("RELAY collider ",c.get_collider().get_path()," ",c.get_position()," ",c.get_collider_shape())
		quit(1)
		return
	p.requested_direction=Vector2.ZERO
	w.set_hour(1260)
	var lamp=w.street.plan.get_node("County repeater obstruction lamp")
	for phase in 2:
		for j in 40:await process_frame
		var watts=lamp.lens.emission_energy_multiplier
		print("RELAY light ",phase," ",watts)
		if (watts>0.)!=(phase==0):
			quit(1)
			return
		if phase==0:w.cycle_state()
	route.reverse()
	if not await traverse(w,p,route,false,"RELAY return"):
		quit(1)
		return
	p.requested_direction=Vector2.ZERO
	var slot=w.PLACES.keys().find("Gap-R · Winding Gap · County Radio")
	if slot<0:
		quit(1)
		return
	w.dropdown.item_selected.emit(slot)
	for i in 20:await physics_frame
	print("RELAY teleport ",p.position)
	if not p.is_on_floor() or p.position.distance_to(Vector3(-807.4,47.,464.5))>.25:
		quit(1)
		return
	print("RELAY PASS")
	quit()

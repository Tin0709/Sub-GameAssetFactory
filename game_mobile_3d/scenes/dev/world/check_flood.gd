extends "check_glade.gd"

func run():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	var w=current_scene
	var v=w.valley
	var i=v.index(-145,-174)
	var level=v.top[i]+.5*roundf((v.land[i*3+2]-128.)/34.)-.05
	if v.land[i*3]!=4 or not is_equal_approx(level,-2.55) or v.ground(-145.35,-167.55)!=-.5:
		print("GAUGE datum mismatch ",level," ",v.ground(-145.35,-167.55))
		quit(1)
		return
	var site=w.street.plan.get_node("Fork gauge")
	# Six-metre samples on the existing west path, then the last steps on sand.
	var route=[
		[-278.4, -70.7], [-276.2, -76.1], [-273.7, -81.4], [-270.9, -86.6],
		[-267.7, -91.7], [-264.4, -96.8], [-260.7, -101.7], [-256.8, -106.5],
		[-252.7, -111.2], [-248.4, -115.7], [-243.8, -120.1], [-239.1, -124.4],
		[-234.2, -128.5], [-229.2, -132.5], [-224.0, -136.2], [-218.7, -139.8],
		[-213.3, -143.3], [-207.8, -146.5], [-202.2, -149.5], [-196.5, -152.3],
		[-190.8, -154.9], [-185.0, -157.3], [-179.3, -159.4], [-173.5, -161.4],
		[-167.7, -163.0], [-162.0, -164.4], [-156.3, -165.6], [-150.6, -166.5],
	]
	route.append_array([[-146.5,-166.5],[-146.6,-168.5],[-145.2,-170.5],[-144.5,-172.4]])
	w.teleport(route[0][0],route[0][1])
	for j in 14:await physics_frame
	var p=w.street.player
	p.scripted_input=true
	for phase in 2:
		if site.layers.story.visible!=(phase==1) or not await traverse(w,p,route,false,"GAUGE "+str(phase)):
			for j in p.get_slide_collision_count():
				print("GAUGE ",p.get_slide_collision(j).get_collider().get_path())
			quit(1)
			return
		p.requested_direction=Vector2.ZERO
		if phase==0:
			route.reverse()
			w.cycle_state()
			w.set_hour(1260)
			for j in 12:await physics_frame
	print("GAUGE PASS")
	quit()

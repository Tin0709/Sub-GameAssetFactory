extends "check_swing.gd"
const Span=preload("ledge_span.gd")
func run():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	var w=current_scene
	var player=w.street.player
	var path=[[-578.5,-279.5],[-575.,-275.],[-572.,-269.],[-570.2,-268.1]]
	path.append_array(Span.PATH)
	path.append_array(w.valley.survey.ledge_trail)
	for pt in w.valley.survey.lookout_trail:
		if pt[1]< -488.5 and pt[0]< -575.:path.append(pt)
	w.teleport(Span.CENTER.x,Span.CENTER.z)
	for i in 18:await physics_frame
	if player.position.distance_to(Span.CENTER)>.08 or w.submerged(-564.,-277.5):
		print("SWITCH failed landing ",player.position)
		quit(1)
		return
	var space=player.get_world_3d().direct_space_state
	for i in range(-17,18):
		for side in [-1,1]:
			var point=Span.CENTER+Span.ALONG.normalized()*i*.5+Vector3(3.,0.,2.).normalized()*side*.713
			var ray=PhysicsRayQueryParameters3D.create(point+Vector3.UP,point-Vector3.UP,1,[player.get_rid()])
			var result=space.intersect_ray(ray)
			if result.is_empty() or absf(result.position.y-w.spawn_height(point.x,point.z))>.03:
				print("SWITCH bad deck ",point," ",result)
				quit(1)
				return
	for station in w.valley.survey.ledge_trail:
		if w.valley.kind(station[0],station[1])!=9:
			print("SWITCH missing trail ",station)
			quit(1)
			return
	for foot in [-610.101,-608.579]:
		if w.valley.ground(foot,-378.51)!=26.:
			print("SWITCH bench ",foot)
			quit(1)
			return
	var metres=0.
	for i in range(1,path.size()):
		metres+=Vector2(path[i][0]-path[i-1][0],path[i][1]-path[i-1][1]).length()
	print("SWITCH metres ",metres)
	w.teleport(path.front()[0],path.front()[1])
	for i in 20:await physics_frame
	player.scripted_input=true
	for after in [false,true]:
		if after:
			w.cycle_state()
			w.set_hour(1260)
		if not await traverse(w,player,path,"SWITCH "+str(after)):
			quit(1)
			return
		player.requested_direction=Vector2.ZERO
		path.reverse()
		for i in 12:await physics_frame
	print("SWITCH PASS")
	quit()

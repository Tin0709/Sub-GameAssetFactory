extends "check_swing.gd"

func run():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	var w=current_scene
	var rake=w.street.plan.get_node("High Meadow dump rake")
	var path=[]
	for lane in w.valley.survey.lanes:
		if lane[-2]!=738 or lane[-1]!=565:continue
		for i in range(0,lane.size(),2):
			if lane[i]<476 or lane[i]>650:continue
			path.append([lane[i],lane[i+1]])
			if lane[i]<=550 and lane[i+2]>550:
				path.append_array([[549,438],[547,436],[548,433],[552,433],[553,436],[551,438]])
	if path.size()<40 or rake.solid.get_child_count()!=5:
		quit(1)
		return
	var metres=0.
	for i in range(1,path.size()):
		metres+=Vector2(path[i][0]-path[i-1][0],path[i][1]-path[i-1][1]).length()
	print("RAKE metres per leg ",metres)
	var player=w.street.player
	w.teleport(path.front()[0],path.front()[1])
	for i in 20:await physics_frame
	player.scripted_input=true
	for after in [false,true]:
		if after:w.cycle_state()
		if rake.layers.story.visible!=after or not await traverse(w,player,path,"RAKE "+str(after)):
			quit(1)
			return
		player.requested_direction=Vector2.ZERO
		path.reverse()
		for i in 12:await physics_frame
	w.teleport(549.,438.)
	for i in 15:await physics_frame
	var space=player.get_world_3d().direct_space_state
	for x in [-1.54,0.,1.54]:
		var start=rake.to_global(Vector3(x,2.,0.))
		var q=PhysicsRayQueryParameters3D.create(start,start-Vector3.UP*1.5,1,[player.get_rid()])
		var ray=space.intersect_ray(q)
		if ray.is_empty() or ray.collider!=rake.solid:
			print("RAKE missing collision ",x)
			quit(1)
			return
	print("RAKE PASS")
	quit()

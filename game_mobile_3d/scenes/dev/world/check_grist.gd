extends "check_swing.gd"

func run():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	var w=current_scene
	var v=w.valley
	var mill=w.street.plan.get_node("Mercer mill ruins")
	# Verify the wet bearing seats as well as the dry entrance.
	for z in [-101.94,-100.5,-99.05]:
		var bed=v.ground(550.5,z)
		if v.kind(550.5,z)!=4 or bed< -5.02 or bed> -3.41:
			print("GRIST bad bed ",z," ",bed)
			quit(1)
			return
	var path=[[550.,24.],[550.,-48.],[552.5,-86.],[550.5,-90.5],[550.5,-93.5],[551.7,-95.],[553.,-93.7],[555.,-93.7],[558.,-94.],[560.,-97.],[570.,-96.],[580.,-92.]]
	var player=w.street.player
	var metres=0.
	for i in range(1,path.size()):
		metres+=Vector2(path[i][0]-path[i-1][0],path[i][1]-path[i-1][1]).length()
	print("GRIST metres per leg ",metres)
	w.teleport(path.front()[0],path.front()[1])
	for i in 20:await physics_frame
	player.scripted_input=true
	for after in [false,true]:
		if after:w.cycle_state()
		if mill.layers.story.visible!=after or not await traverse(w,player,path,"GRIST "+str(after)):
			quit(1)
			return
		player.requested_direction=Vector2.ZERO
		path.reverse()
		for i in 12:await physics_frame
	w.teleport(550.5,-93.5)
	for i in 15:await physics_frame
	var space=player.get_world_3d().direct_space_state
	for local in [Vector3(0,-1.08,-4.5),Vector3(0,-1.08,-1.23),Vector3(-2.52,-.72,1.485),Vector3(-4.08,1.,-1.)]:
		var end=mill.to_global(local)
		var ray=PhysicsRayQueryParameters3D.create(end+Vector3.UP*4.,end,1,[player.get_rid()])
		var result=space.intersect_ray(ray)
		if result.is_empty() or result.collider!=mill.solid:
			print("GRIST missing solid ",end)
			quit(1)
			return
	print("GRIST PASS")
	quit()

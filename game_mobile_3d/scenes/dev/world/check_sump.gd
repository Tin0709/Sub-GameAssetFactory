extends "check_swing.gd"

func run():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	var w=current_scene
	var v=w.valley
	if v.kind(708.08,-286.5)!=4 or v.ground(705.679,-286.5)!=-1.:
		quit(1)
		return
	var pump=w.street.plan.get_node("Slate Run sump")
	var path=[[721.,-333.],[717.7,-326.],[717.,-323.],[714.,-320.],[710.,-318.],[703.,-312.],[702.,-306.],[701.,-293.],[701.,-285.],[703.,-284.],[705.,-285.]]
	var player=w.street.player
	var metres=0.
	for i in range(1,path.size()):
		metres+=Vector2(path[i][0]-path[i-1][0],path[i][1]-path[i-1][1]).length()
	print("SUMP metres per leg ",metres)
	w.teleport(path.front()[0],path.front()[1])
	for i in 20:await physics_frame
	player.scripted_input=true
	for after in [false,true]:
		if after:w.cycle_state()
		if pump.layers.goods.visible==after or not await traverse(w,player,path,"SUMP "+str(after)):
			quit(1)
			return
		player.requested_direction=Vector2.ZERO
		path.reverse()
		for i in 12:await physics_frame
	w.teleport(703.,-284.)
	for i in 15:await physics_frame
	var space=player.get_world_3d().direct_space_state
	for local in [Vector3(-1.,.5,0),Vector3(.12,.5,0),Vector3(.999,.2,0)]:
		var end=pump.to_global(local)
		var ray=PhysicsRayQueryParameters3D.create(end+Vector3.UP*4.,end,1,[player.get_rid()])
		var result=space.intersect_ray(ray)
		if result.is_empty() or result.collider!=pump.solid:
			print("SUMP missing solid ",end)
			quit(1)
			return
	print("SUMP PASS")
	quit()

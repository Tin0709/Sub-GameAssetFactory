extends "check_swing.gd"

func run():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	var w=current_scene
	var v=w.valley
	var p=w.street.player
	var green:=0
	var total:=0
	for x in range(-460,-340):
		for z in range(185,284):
			var at:int=3*v.index(x,z)
			if v.land[at]!=17:continue
			total+=1
			if v.land[at+2]>=128:green+=1
	print("PADDOCK cover ",green," / ",total)
	if total!=5974 or green<total*.31 or green>total*.8:
		quit(1)
		return
	var route=[[-375.,168.],[-391.,192.],[-395.,217.],[-393.,219.],[-391.,221.],[-388.,219.],[-391.,217.],[-394.,219.],[-391.,235.],[-399.,255.],[-424.,268.],[-452.,289.]]
	w.teleport(route[0][0],route[0][1])
	for j in 15:await physics_frame
	var trough=w.find_child("Willow stock water",true,false)
	if trough==null:
		print("PADDOCK missing watering point")
		quit(1)
		return
	p.scripted_input=true
	for i in 2:
		if trough.layers.story.visible!=(i==1) or trough.layers.fresh.visible!=(i==0):
			print("PADDOCK wrong water level ",i)
			quit(1)
			return
		var space=p.get_world_3d().direct_space_state
		for pivot in [0.,1.45]:
			var foot=trough.to_global(Vector3(pivot,0,0))
			var query=PhysicsRayQueryParameters3D.create(foot+Vector3.UP*2.,foot-Vector3.UP*.1,1,[p.get_rid()])
			var found=space.intersect_ray(query)
			if found.is_empty() or absf(found.position.y-foot.y-(.58 if pivot==0. else 1.18))>.02:
				print("PADDOCK bad solid ",i," ",pivot," ",found)
				quit(1)
				return
		print("PADDOCK water state and contacts 2/2 era ",i)
		if not await traverse(w,p,route,"PADDOCK "+str(i)):
			quit(1)
			return
		p.requested_direction=Vector2.ZERO
		if i==0:
			route.reverse()
			w.cycle_state()
			w.set_hour(1260)
			for j in 15:await physics_frame
	print("PADDOCK PASS")
	quit()

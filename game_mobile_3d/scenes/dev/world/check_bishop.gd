extends "check_swing.gd"

func run():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	var w=current_scene
	var v=w.valley
	var green:=0
	var total:=0
	for x in range(-525,-224):
		for z in range(-384,-257):
			var at:int=3*v.index(x,z)
			if v.land[at]!=17:continue
			total+=1
			if v.land[at+2]>=128:green+=1
	print("BISHOP cover ",green," / ",total)
	if total!=17116 or green<total*.26 or green>total*.74:
		quit(1)
		return
	var route=[[-453.,-364.],[-432.,-332.],[-399.,-316.],[-375.,-282.],[-362.,-318.],[-282.,-305.],
		[-266.,-318.],[-246.,-318.],[-248.,-311.],[-256.,-311.],[-256.,-318.]]
	var p=w.street.player
	w.teleport(route[0][0],route[0][1])
	for j in 15:await physics_frame
	p.scripted_input=true
	for i in 2:
		if not await traverse(w,p,route,"BISHOP "+str(i)):
			quit(1)
			return
		p.requested_direction=Vector2.ZERO
		if i==0:
			var space=p.get_world_3d().direct_space_state
			for point in [Vector2(-253.,-315.54),Vector2(-253.,-312.46),Vector2(-251.13,-314.)]:
				var foot=Vector3(point.x,9.5,point.y)
				var query=PhysicsRayQueryParameters3D.create(foot+Vector3.UP*2.,foot-Vector3.UP*.15,1,[p.get_rid()])
				var found=space.intersect_ray(query)
				if found.is_empty() or found.position.y<9.88 or absf(v.ground(point.x,point.y)-9.5)>.001:
					print("BISHOP machine missing ",point," ",found)
					quit(1)
					return
			print("BISHOP wheel and tongue colliders 3/3")
			route.reverse()
			w.cycle_state()
			w.set_hour(1260)
			for j in 15:await physics_frame
	print("BISHOP PASS")
	quit()

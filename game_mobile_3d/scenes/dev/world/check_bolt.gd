extends "check_swing.gd"
func run():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	var w=current_scene
	var p=w.street.player
	var route=preload("bolt_ridge.gd").PATH.duplicate()
	var oak=w.street.plan.get_node("Lightning Oak")
	var trail=preload("bolt_ridge.gd")
	if "bare_flint" not in OS.get_cmdline_user_args():
		for mark in trail.MARKS:
			var q=Vector2(mark[0],mark[1])
			var land=w.valley
			if trail.path_dist(q)<.93 or land.land[3*land.index(q.x,q.y)]!=9:
				print("BOLT bad shoulder ",q)
				quit(1)
				return
			for sx in [-.34,.34]:
				for sz in [-.31,.31]:
					if land.ground(q.x+sx,q.y+sz)!=land.ground(q.x,q.y):
						print("BOLT footing over ledge ",q)
						quit(1)
						return
			print("BOLT stone ",q," trail offset ",trail.path_dist(q)," height ",land.ground(q.x,q.y))
	var metres=0.
	for j in range(1,route.size()):
		metres+=Vector2(route[j-1][0],route[j-1][1]).distance_to(Vector2(route[j][0],route[j][1]))
	print("BOLT route ",metres," oak ",oak.position)
	w.teleport(route[0][0],route[0][1])
	for j in 20:await physics_frame
	p.scripted_input=true
	for phase in 2:
		if not await traverse(w,p,route,"BOLT "+str(phase)):
			quit(1)
			return
		p.requested_direction=Vector2.ZERO
		if phase==0:
			if not oak.mat.get_shader_parameter("cutaway"):
				print("BOLT missing Jade reveal")
				quit(1)
				return
			w.street.plan.update_houses(p.position,w.camera.position,false)
			if oak.mat.get_shader_parameter("cutaway"):
				print("BOLT reveal leaked to fly camera")
				quit(1)
				return
			var foot=oak.position
			var ray=PhysicsRayQueryParameters3D.create(foot+Vector3.UP*1.3+Vector3.BACK*2.,foot+Vector3.UP*1.3,1,[p.get_rid()])
			if w.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
				print("BOLT trunk collision missing")
				quit(1)
				return
			w.cycle_state()
			w.set_hour(1260)
			route.reverse()
			for j in 15:await physics_frame
	if oak.tracking:
		print("BOLT stale reveal")
		quit(1)
		return
	print("BOLT PASS")
	quit()

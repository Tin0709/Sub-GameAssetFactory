extends "check_swing.gd"

func run():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	var w=current_scene
	var p=w.street.player
	var bin=w.street.plan.get_node("Mercer grain wagon")
	var route=[[166.5,-289.5],[168.,-284.5],[177.,-283.],[190.,-280.],
		[200.,-279.],[211.,-280.],[219.,-282.5],[229.,-289.],[235.,-297.],
		[238.,-304.],[243.4,-305.4],[243.5,-308.7],[248.,-308.8],
		[248.,-301.],[244.,-301.],[242.8,-304.],[238.,-304.]]
	w.teleport(242.,-303.5)
	for j in 18:await physics_frame
	var space=w.get_world_3d().direct_space_state
	for x in [-.97,.97]:
		for z in [-1.23,1.23]:
			var foot=bin.position+Vector3(x,0,z)
			if absf(w.valley.ground(foot.x,foot.z)-foot.y)>.01:
				print("MERCER floating ",foot)
				quit(1)
				return
	# Sweep a compact tractor envelope around the western pocket.
	var test=PhysicsShapeQueryParameters3D.new()
	var box=BoxShape3D.new()
	box.size=Vector3(2.44,2.9,4.8)
	test.shape=box
	test.collision_mask=1
	test.exclude=[p.get_rid()]
	for i in 72:
		var basis=Basis(Vector3.UP,TAU*i/72.)
		var center=Vector3(238.5,1.06,-304.5)+basis.x*4.25
		test.transform=Transform3D(basis,center)
		if not space.intersect_shape(test,1).is_empty():
			print("MERCER blocked ",center)
			quit(1)
			return
		for a in [-1,0,1]:
			for b in [-1,0,1]:
				var q=center+basis.x*1.22*a+basis.z*2.4*b
				if w.valley.kind(q.x,q.z) not in [9,10] or w.valley.ground(q.x,q.z)!=-.5:
					print("MERCER uneven ",q)
					quit(1)
					return
	print("MERCER turn clear 72")
	w.teleport(route[0][0],route[0][1])
	for j in 15:await physics_frame
	p.scripted_input=true
	for phase in 2:
		if bin.layers.story.visible==(phase==1) and bin.layers.packed.visible==(phase==0):
			if not await traverse(w,p,route,"MERCER "+str(phase)):
				quit(1)
				return
		else:
			print("MERCER wrong date")
			quit(1)
			return
		p.requested_direction=Vector2.ZERO
		if phase==0:
			w.cycle_state()
			w.set_hour(1260)
			route.reverse()
			for j in 12:await physics_frame
	print("MERCER PASS")
	quit()

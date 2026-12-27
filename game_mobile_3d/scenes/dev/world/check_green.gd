extends SceneTree
## Check the actual park walk, including both streets and the three side alleys.
func _initialize():
	run.call_deferred()

func run():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	var world=current_scene
	var plan=world.street.plan
	var land=world.valley
	var borders=land.flora.borders
	var failed=[]
	var trees=[]
	for key in land.flora.catalog:
		if absf(key.y+25)>170 or absf(key.x+25)>174:continue
		var group=land.flora.catalog[key]
		for species in group:
			for tr in group[species]:
				var p=tr.origin
				if p.z<47. or p.z>82. or absf(p.x)>106.:continue
				trees.append(p)
	var on_lawn=0
	for pos in trees:
		if 55.<pos.z and pos.z<80. and absf(pos.x)<100. and land.kind(pos.x,pos.z)==13:
			on_lawn+=1
			if absf(pos.y-land.ground(pos.x,pos.z))>.01:failed.append(["lawn",pos])
			for lane in [-36.,4.,81.]:
				if absf(pos.x-lane)<1.55 and pos.z>63.:failed.append(["path",pos])
	print("GREEN lawn ",on_lawn)
	for tree in borders.commons:
		var near=INF
		var other=null
		for p in trees:
			if p==tree:continue
			if tree.distance_to(p)<near:
				near=tree.distance_to(p)
				other=p
		if near<3.6 or trees.count(tree)!=1 or land.kind(tree.x,tree.z)!=13 or absf(tree.y-land.ground(tree.x,tree.z))>.01:
			failed.append([tree,other,near])
		if absf(tree.z-62.)<1.9 or minf(absf(tree.x+75.),absf(tree.x-37.))<5.0:failed.append(tree)
		for bench in plan.park_seats:
			var l=bench.to_local(tree)
			if absf(l.x)<3.2 and absf(l.z)<1.17:failed.append(["bench",bench.position,tree])
		if Rect2(-33.5,64.5,22.5,12.5).has_point(Vector2(tree.x,tree.z)):failed.append("library")
	if plan.park_seats.size()!=9 or borders.commons.size()!=borders.READING.size():failed.append("counts")
	for bench in plan.park_seats:
		var template=plan.park_seats[0 if bench.has_pots else 6]
		if bench.shared_batches.contacts!=template.shared_batches.contacts or bench.solid.get_child_count()!=(3 if bench.has_pots else 1):
			failed.append(bench.position)
		for shape in bench.solid.get_children():
			var aabb=shape.global_transform*AABB(-shape.shape.size*.5,shape.shape.size)
			var rect=Rect2(aabb.position.x,aabb.position.z,aabb.size.x,aabb.size.z)
			for lane in [Rect2(-37.,63.3,2.,16.7),Rect2(-33.,67.,6.,13.),Rect2(63.13,74.2,1.74,5.6),Rect2(-98.,60.8,196.,2.4)]:
				if rect.intersects(lane):failed.append(["access",rect,lane])
	print("GREEN tree, seat ",borders.commons.size()," ",plan.park_seats.size()," issues ",failed)
	if "park_probe" in OS.get_cmdline_user_args():print("GREEN local ",trees)
	if "shade_test" in OS.get_cmdline_user_args():
		var map=plan.clay.get_shader_parameter("contacts").get_image()
		for point in [Vector2(-30,65.25),Vector2(-30.884,65.25),Vector2(-28.062,65.25),Vector2(-33.09,63.83)]:
			var at=Vector2i((point+Vector2.ONE*112.)*4.)
			print("GREEN ground ",point," ",map.get_pixelv(at))
	var p=world.street.player
	var routes=[[Vector2(-98.,62.),Vector2(97.,62.)]]
	for x in [-36.,4.,81.]:routes.append([Vector2(x,62.),Vector2(x,80.)])
	routes.append([Vector2(-36.65,74.),Vector2(-36.65,64.)])
	routes.append([Vector2(-35.46,64.),Vector2(-35.46,74.)])
	routes.append([Vector2(64.,80.),Vector2(64.,74.56)])
	routes.append([Vector2(-91.,39.),Vector2(-94.15,39.)])
	for route in routes:
		world.teleport(route[0].x,route[0].y)
		for i in 12:await physics_frame
		p.scripted_input=true
		p.requested_run=true
		var dist=INF
		var lo=INF
		var hi=-INF
		for i in ceili(route[0].distance_to(route[1])*22.+100.):
			var here=Vector2(p.position.x,p.position.z)
			dist=here.distance_to(route[1])
			if dist<.23:break
			lo=minf(lo,p.position.y)
			hi=maxf(hi,p.position.y)
			p.requested_direction=here.direction_to(route[1])
			await physics_frame
		p.requested_direction=Vector2.ZERO
		p.scripted_input=false
		print("GREEN ",route," -> ",p.position," height ",lo," ",hi)
		if dist>=.23 or lo<-.24 or hi>.18:failed.append(route)
	print("GREEN issues ",failed)
	quit(int(not failed.is_empty()))

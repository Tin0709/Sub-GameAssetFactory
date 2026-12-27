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
	if plan.park_seats.size()!=6 or borders.commons.size()!=borders.READING.size():failed.append("counts")
	for bench in plan.park_seats:
		if bench.shared_batches.contacts!=plan.park_seats[0].shared_batches.contacts or bench.solid.get_child_count()!=3:failed.append(bench.position)
	print("GREEN tree, seat ",borders.commons.size()," ",plan.park_seats.size()," issues ",failed)
	if "park_probe" in OS.get_cmdline_user_args():print("GREEN local ",trees)
	var p=world.street.player
	var routes=[[Vector2(-98.,62.),Vector2(97.,62.)]]
	for x in [-36.,4.,81.]:routes.append([Vector2(x,62.),Vector2(x,80.)])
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

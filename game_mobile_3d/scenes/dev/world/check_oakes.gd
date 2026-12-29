extends "check_glade.gd"

func run():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	var w=current_scene
	var site=w.street.plan.get_node("Oakes harvest")
	if not check_rows(site,w.valley):
		push_error("OAKES plot lost its mulch, leaf budget or visibility parent")
		quit(1)
		return
	var route=[
		[37.0, 431.0], [30.1, 427.0], [23.5, 423.9], [17.1, 421.6],
		[10.9, 420.1], [4.9, 419.3], [-1.0, 419.2], [-6.7, 419.6],
		[-12.2, 420.6], [-17.7, 422.0], [-23.1, 423.9], [-28.4, 426.0],
		[-33.7, 428.4], [-38.9, 431.1], [-44.2, 433.9], [-49.4, 436.7],
		[-54.7, 439.6], [-60.1, 442.5], [-65.6, 445.2], [-71.1, 447.8],
		[-76.8, 450.2], [-82.6, 452.2], [-88.5, 454.0], [-94.5, 455.3],
		[-100.6, 456.2], [-106.7, 456.7],
		[-107.86,454.3],[-107.86,451.4],[-107.86,448.7],[-107.86,451.4],
		[-107.86,454.3],[-112.7, 456.7], [-118.7, 456.2],
		[-124.5, 455.1], [-130.2, 453.4], [-135.7, 451.1], [-141.0, 448.1],
		[-144.,446.]]
	var stall=w.street.plan.get_node("Oakes honor stand")
	# Stop beside the hitch, reach the box, circle the back, then follow the
	# same track into the family patch. No teleport between destinations.
	if "direct" not in OS.get_cmdline_user_args():
		route=[[35.4,374.],[35.4,413.],[30.,427.],[26.,429.],[26.,430.25],
				[26.14,432.7],[25.4,434.1],[22.87,434.2],[22.76,431.],
				[22.82,428.1],[24.5,427.4]]+route.slice(2)
	w.teleport(route[0][0],route[0][1])
	for j in 14:await physics_frame
	var p=w.street.player
	p.scripted_input=true
	for phase in 2:
		for dist in [60.,21.,3.,21.,60.]:
			var eye=stall.global_position+Vector3.UP*35.
			w.street.plan.update_houses(stall.global_position+Vector3.RIGHT*dist,eye,true)
			var small=stall.distant
			if (dist==60. and not small) or (dist==3. and small) or stall.layers.walls.visible==small or stall.layers.silhouette.visible!=small or stall.layers.market.visible!=(not small and phase==0) or stall.layers.load.visible!=(small and phase==0) or stall.layers.story.visible!=(not small and phase==1):
				push_error("OAKES stall failed to switch cargo")
				quit(1)
				return
		if site.layers.market.visible==(phase==1) or site.layers.story.visible!=(phase==1) or not await traverse(w,p,route,false,"OAKES "+str(phase)):
			for j in p.get_slide_collision_count():
				print("OAKES ",p.get_slide_collision(j).get_collider().get_path())
			quit(1)
			return
		p.requested_direction=Vector2.ZERO
		if phase==0:
			route.reverse()
			w.cycle_state()
			w.set_hour(1260)
			for j in 12:await physics_frame
	print("OAKES PASS")
	quit()

func check_rows(site,v):
	var far=site.layers.distant.get_child(0)
	for part in site.layers.walls.get_children():
		if part.get_node_or_null(part.visibility_parent)!=far:return false
	var leaves=site.get_node("Pumpkin leaves")
	var tris=leaves.mesh.surface_get_array_index_len(0)/3
	if tris<1 or tris>750:return false
	var mulch=site.get_node("Mulch")
	var ink=mulch.mesh.material.albedo_texture.get_image()
	if ink==null or ink.get_size()!=Vector2i(128,96):return false
	var plants=0
	for row in 4:
		for i in 5:
			var n=5*row+i
			if n in [9,14,18,19]:continue
			var x=-3.21+row*1.88
			var z=-1.76+i*1.03
			for spot in [Vector2(x,z),Vector2(x+(.23 if n%2 else -.19),z+.081)]:
				var world=site.global_position+Vector3(spot.x,0.,spot.y)
				if not is_equal_approx(v.ground(world.x,world.z),world.y):return false
				var local=mulch.to_local(world)
				var pixel=Vector2i((Vector2(local.x,local.z)+mulch.mesh.size*.5)*16.)
				if ink.get_pixelv(pixel).a<.5:return false
			plants+=1
	print("OAKES plants ",plants," foliage triangles ",tris)
	return plants==16

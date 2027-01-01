extends "check_glade.gd"
## From Pine Knob patrol house to the fire finder and back without resets.
func run():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	var w=current_scene
	var p=w.street.player
	var route=w.valley.survey.glade_trail.duplicate()
	route.append_array(w.valley.survey.lookout_trail)
	for m in preload("roadside.gd").PATROL_MARKS:
		var point=Vector2(m[0],m[1])
		var gap=INF
		for t in route:gap=minf(gap,point.distance_to(Vector2(t[0],t[1])))
		if gap<1.4 or w.valley.kind(m[0],m[1]) in [4,9]:
			print("WATCH misplaced post ",point," clearance ",gap)
			quit(1)
			return
	var total=0.
	for j in range(1,route.size()):
		var d=Vector2(route[j][0]-route[j-1][0],route[j][1]-route[j-1][1]).length()
		if d>(3.2 if j<w.valley.survey.glade_trail.size() else 1.55):
			print("WATCH gap ",d)
			quit(1)
			return
		total+=d
	print("WATCH route ",total)
	w.teleport(route[0][0],route[0][1])
	for i in 15:await physics_frame
	p.scripted_input=true
	if not await traverse(w,p,route,false,"WATCH outward"):
		quit(1)
		return
	var tower=w.street.plan.yards.filter(func(a):return a[0]=="Pine-T").front()[2]
	for spot in tower.walk_routes()[0]:
		var end=tower.to_global(Vector3(spot.x,0,spot.y))
		var goal=Vector2(end.x,end.z)
		var count=0
		while true:
			var pos=Vector2(p.position.x,p.position.z)
			if pos.distance_to(goal)<.15:break
			p.requested_direction=pos.direction_to(goal)
			await physics_frame
			count+=1
			if count>185:
				print("WATCH stuck ",tower.to_local(p.position)," to ",spot)
				quit(1)
				return
		p.requested_direction=Vector2.ZERO
		for i in 6:await physics_frame
		if spot.y<3.4 and absf(tower.to_local(p.position).y-10.5)>.095:
			print("WATCH deck mismatch ",p.position)
			quit(1)
			return
	w.cycle_state()
	route.reverse()
	if not await traverse(w,p,route,false,"WATCH return"):
		quit(1)
		return
	var slot=w.PLACES.keys().find("Pine-T · Pine Knob · Fire Watch")
	if slot<0:
		quit(1)
		return
	w.dropdown.item_selected.emit(slot)
	for i in 20:await physics_frame
	print("WATCH teleport ",p.position)
	if not p.is_on_floor() or p.position.distance_to(Vector3(-579.5,55.5,-495.))>.25:
		quit(1)
		return
	print("WATCH PASS")
	quit()

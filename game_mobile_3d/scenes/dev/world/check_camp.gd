extends "check_hemlock.gd"
## From High Meadow, wade the ford, turn uphill, circle the ashes, stop for
## lunch. Reverse in the other era without teleporting back to the entrance.
func run():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	var w=current_scene
	var v=w.valley
	var trail=soil_line(v)
	if trail.is_empty() or not v.survey.has("camp_trail"):
		quit(1)
		return
	for x in range(827,841):
		for z in range(426,434):
			if v.kind(x,z)==9:
				trail.append(Vector2(x+.5,z+.5))
				break
	for pair in v.survey.camp_trail:
		var p=Vector2(pair[0],pair[1])
		if v.kind(p.x,p.y)!=9 or trail.back().distance_to(p)>2.1:
			print("CAMP broken trail ",trail.back()," / ",p)
			quit(1)
			return
		trail.append(p)
		if p.y>=452. and trail[-2].y<452.:
			visit(trail,[Vector2(850.,452.5),Vector2(855.,452.5),Vector2(857.5,452.5)])
		if p.y>=469. and trail[-2].y<469.:
			visit(trail,[Vector2(835.,469.5),Vector2(829.,469.5),Vector2(826.5,469.5)])
		if p.y>=467. and trail[-2].y<467.:
			visit(trail,[Vector2(845.5,468.5),Vector2(850.,469.5),Vector2(857.5,469.5)])
	# Avoid walking through the fire pit at the survey centre.
	while trail.back().distance_to(Vector2(841.5,510.5))<3.:trail.pop_back()
	for j in 25:
		var a=-2.17+TAU*j/24.
		trail.append(Vector2(841.5,510.5)+2.19*Vector2(cos(a),sin(a)))
		if j==22:
			visit(trail,[Vector2(838.5,509.5),Vector2(834.5,509.5),Vector2(830.5,511.5),Vector2(826.5,511.5),Vector2(822.,510.5),Vector2(812.5,510.5)])
	trail.append_array([Vector2(840,506),Vector2(846,504),Vector2(849.35,502.5)])
	var ford=FORD.duplicate()
	var metres=0.
	var last=ford[0]
	for dest in ford+trail:
		metres+=last.distance_to(dest)
		last=dest
	print("CAMP metres per leg ",metres)
	var jade=w.street.player
	w.teleport(ford.front().x,ford.front().y)
	for i in 15:await physics_frame
	jade.scripted_input=true
	var gate=w.street.plan.get_node("Hemlock foot gate")
	for back in [false,true]:
		if back:w.cycle_state()
		if gate.layers.story.visible!=back or gate.layers.normal.visible==back:
			print("CAMP sign mismatch")
			quit(1)
			return
		for wet in ([false,true] if back else [true,false]):
			if not await traverse(w,jade,ford if wet else trail,wet,"CAMP "+str([back,wet])):
				quit(1)
				return
		jade.requested_direction=Vector2.ZERO
		jade.requested_run=false
		for i in 12:await physics_frame
		var end=ford.back() if back else trail.back()
		if not jade.is_on_floor() or Vector2(jade.position.x,jade.position.z).distance_to(end)>.5:
			print("CAMP wrong landing ",jade.position)
			quit(1)
			return
		trail.reverse()
		ford.reverse()
	jade.scripted_input=false
	for title in ["Camp Hemlock · Cổng","Camp Hemlock · Bếp lửa","Camp-H · Camp Hemlock · Hickory","Camp-L · Camp Hemlock · Laurel","Camp Hemlock · Bến canoe","Camp-S · Camp Hemlock · Sycamore","Camp-A · Camp Hemlock · Juniper","Camp-W · Camp Hemlock · Willow"]:
		var slot=w.PLACES.keys().find(title)
		if slot<0 or slot>=w.dropdown.item_count:
			quit(1)
			return
		w.dropdown.item_selected.emit(slot)
		for i in 18:await physics_frame
		var mark=w.PLACES[title]
		var err=Vector2(jade.position.x,jade.position.z).distance_to(Vector2(mark[0],mark[1]))
		print("CAMP menu ",title," err ",err," grounded ",jade.is_on_floor())
		if err>.2 or not jade.is_on_floor():
			quit(1)
			return
	for i in range(w.VIEWS.size()-10,w.VIEWS.size()):
		w.choose_lens(6+i)
		var view=w.VIEWS[i][2]
		if w.lens_id!=2 or w.fly.distance_to(Vector3(view[0],view[1],view[2]))>.01:
			print("CAMP lens failed ",i)
			quit(1)
			return
	print("CAMP PASS round trip and ten lenses")
	quit()

# Follow the same spur out and back without a teleport at the building.
func visit(path:Array,spur:Array):
	var junction=path.back()
	path.append_array(spur)
	for i in range(spur.size()-2,-1,-1):path.append(spur[i])
	path.append(junction)

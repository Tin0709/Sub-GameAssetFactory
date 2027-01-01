extends SceneTree
func _initialize():
	run.call_deferred()
func wait_view(tag):
	for frame in 7:await process_frame
	if DisplayServer.get_name()!="headless":
		preload("review_color.gd").capture(root).save_jpg(OS.get_cmdline_user_args()[0]+"/"+tag+".jpg",.93)
# Compare the actual colours under the vector overlay to the CPU map.
# Keep a representative normal HUD crop before isolating terrain.
func stream_key(w):
	var mini=w.minimap
	var v=w.valley
	var folder=OS.get_cmdline_user_args()[0]
	var total=0
	var missed=0
	var dry=0
	var trail=0
	var false_water=0
	if mini.chart.material.get_shader_parameter("hillshade"):
		var relief=mini.chart.material.get_shader_parameter("grove").get_image()
		var data:PackedByteArray=relief.get_data()
		var errors=0
		for z in relief.get_height():
			var origin=(4*z+2)*v.span.x+2
			for x in relief.get_width():
				var sample_at=(z*relief.get_width()+x)*4+3
				if data[sample_at]!=32+roundi(2.*v.top[origin+4*x]):errors+=1
		print("STREAM_KEY contour ",relief.get_size()," mismatches ",errors)
		if errors>0:return 1
	var markers={"lip":Vector3(661,17,-13),"fork":Vector3(-51,22,-189),
			"green":Vector3(246,19,-129),"hill":Vector3(-187,53,-425)}
	for tag in markers:
		w.fly=markers[tag]
		v.refresh(w.fly,true)
		mini.streets.show()
		mini.overlay.show()
		mini.zoom=2
		mini.apply_zoom()
		for tick in 8:await process_frame
		var rect=Rect2i(mini.chart.get_global_rect())
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().get_region(rect).save_png(folder+"/"+tag+".png")
		mini.streets.hide()
		mini.overlay.hide()
		for z in [1,2]:
			mini.zoom=z
			mini.apply_zoom()
			for tick in 3:await process_frame
			await RenderingServer.frame_post_draw
			var raw=root.get_texture().get_image().get_region(rect)
			var tint=mini.ZOOMS[z]
			for y in rect.size.y:
				for x in rect.size.x:
					var at=mini.location+(Vector2(x+.5,y+.5)-mini.SIZE*.5)/tint
					var id=3*v.index(at.x,at.y)
					var color=raw.get_pixel(x,y)
					var blue=color.b>color.r*1.44 and color.b>color.g
					if v.land[id]==4:
						total+=1
						if not blue:missed+=1
					elif v.land[id]==9:
						trail+=1
						if color.r<=color.g*1.177 or color.r>color.g*1.264:dry+=1
					elif blue:false_water+=1
	print("STREAM_KEY wet ",total," missed ",missed," paths ",trail," wrong ",dry," false water ",false_water)
	return int(mini.location==Vector2.INF or total==0 or trail==0 or missed+dry+false_water>0)

func route_gap(p,path):
	var gap=INF
	for i in range(1,path.size()):
		gap=minf(gap,p.distance_to(Geometry2D.get_closest_point_to_segment(p,path[i-1],path[i])))
	return gap

func check_ridge_routes(w):
	var routes=w.minimap.ridge_routes
	for key in ["lookout_trail","ledge_trail"]:
		var path=routes[key]
		var stations=w.valley.survey[key]
		assert(path.size()>=2 and path.size()<stations.size())
		assert(path[0]==Vector2(stations[0][0],stations[0][1]))
		assert(path[-1]==Vector2(stations[-1][0],stations[-1][1]))
		for station in stations:
			assert(route_gap(Vector2(station[0],station[1]),path)<.13)
	assert(route_gap(routes.ledge_trail[-1],routes.lookout_trail)<.25)
	assert(routes.footbridge==PackedVector2Array([Vector2(-569,-270),Vector2(-559,-285),routes.ledge_trail[0]]))

func run():
	var w=preload("World.tscn").instantiate()
	root.add_child(w)
	await process_frame
	w.set_camera(2)
	if w.valley.survey.has("ledge_trail"):check_ridge_routes(w)
	if "switch_map" in OS.get_cmdline_user_args():
		w.teleport(-564.,-277.5)
		w.fly=Vector3(-564.,6.,-277.5)
		await wait_view("trail_hud")
		w.toggle_map()
		w.zoom_chart(root.get_visible_rect().size*.5,3.)
		w.move_chart(Vector2(-567,-382)-Vector2(w.fly.x,w.fly.z))
		await wait_view("trail_map")
		print("SWITCH MAP ",w.minimap.ridge_routes.ledge_trail.size())
		quit()
		return
	if "creek_key" in OS.get_cmdline_user_args():
		var status=await stream_key(w)
		w.queue_free()
		await process_frame
		quit(status)
		return
	w.fly=Vector3(-45,33,18)
	w.street.pitch=.44
	var prepared=w.street.plan.yards.filter(func(row):return row[2].fitted).size()
	w.toggle_map()
	await wait_view("county")
	var before=w.street.player.position
	var key=InputEventKey.new()
	key.pressed=true
	if not w.labels.regions.is_empty():
		assert(w.labels.regions.size()==w.labels.Index.CHAPTERS.size())
		var click=InputEventMouseButton.new()
		click.position=w.labels.regions.keys()[3].get_center()
		click.button_index=MOUSE_BUTTON_LEFT
		click.pressed=true
		w._unhandled_input(click)
		await wait_view("chapter")
		assert("Holloway Farm" in w.labels.names.values())
		assert(w.fly==Vector3(188,0,-1) and w.atlas_zoom==6.)
	for i in w.labels.Index.CHAPTERS.size():
		key.keycode=KEY_1+i
		w._unhandled_input(key)
		await process_frame
		var entry=w.labels.Index.CHAPTERS[i]
		assert(w.atlas_zoom==entry[3] and w.lens_id==4)
	key.keycode=KEY_HOME
	w._unhandled_input(key)
	await wait_view("reset")
	assert(w.atlas_zoom==1. and w.street.player.position.distance_to(before)<.25)
	w.cycle_state()
	await wait_view("roadblocks")
	assert(w.street.plan.outbreak.visible)
	w.cycle_state()
	var cursor=root.get_visible_rect().size*.52
	var position=w.camera.project_position(cursor,840.)
	w.zoom_chart(cursor,4.)
	await wait_view("closer")
	assert(w.camera.project_position(cursor,840.).distance_to(position)<.01)
	w.move_chart(Vector2(-22,12)-Vector2(w.fly.x,w.fly.z))
	await wait_view("center")
	w.move_chart(Vector2(405,283)-Vector2(w.fly.x,w.fly.z))
	await wait_view("oxbow")
	assert(Vector2(405,283) in w.labels.targets.values())
	w.move_chart(Vector2(-225,-416)-Vector2(w.fly.x,w.fly.z))
	await wait_view("trail")
	assert(Vector2(-243,-464) in w.labels.targets.values())
	w.toggle_map()
	assert(w.lens_id==2 and w.fly==Vector3(-45,33,18) and is_equal_approx(w.street.pitch,.44))
	w.toggle_map()
	w.zoom_chart(root.get_visible_rect().size*.5,8.)
	w.move_chart(Vector2(669,40)-Vector2(w.fly.x,w.fly.z))
	await wait_view("reed")
	assert(Vector2(674,36.5) in w.labels.targets.values())
	w.move_chart(Vector2(-19,70)-Vector2(w.fly.x,w.fly.z))
	await wait_view("library")
	var library=Vector2(-19,80.5)
	assert(library in w.labels.targets.values())
	var from=w.street.player.position
	var add_pin=InputEventMouseButton.new()
	add_pin.button_index=MOUSE_BUTTON_LEFT
	add_pin.pressed=true
	add_pin.shift_pressed=true
	add_pin.position=w.labels.targets.find_key(library).get_center()
	w._unhandled_input(add_pin)
	await wait_view("pin")
	assert(w.waypoint==library and w.lens_id==4)
	assert(w.street.player.position.distance_to(from)<.25)
	w.move_chart(Vector2(-155,150)-Vector2(w.fly.x,w.fly.z))
	await wait_view("elm")
	assert(not w.street.plan.yards.any(func(row):return row[2].active))
	assert(w.street.plan.yards.filter(func(row):return row[2].fitted).size()==prepared)
	var label_count=w.labels.targets.size()
	assert(label_count>0)
	var found=false
	for rect in w.labels.targets:
		var where=w.labels.targets[rect]
		if not w.fronts.keys().any(func(k):return Vector2(w.PLACES[k][0],w.PLACES[k][1])==where):continue
		found=true
		var pin=w.labels.targets[rect]
		var e=InputEventMouseButton.new()
		e.pressed=true
		e.button_index=MOUSE_BUTTON_LEFT
		e.position=rect.get_center()
		w._unhandled_input(e)
		await wait_view("landing")
		assert(w.lens_id==0 and w.fronts.has(w.dropdown.text))
		var p=w.street.player.position
		assert(Vector2(p.x,p.z).distance_to(pin)<5.)
		assert(w.street.plan.yards.any(func(row):return row[0]==w.dropdown.text.get_slice(" · ",0) and row[2].active and row[2].fitted))
		print("CP12 CHART OK ",label_count," ",pin," ",p)
		break
	assert(found)
	assert(w.minimap.vicinity.text.contains("Park-L"))
	w.teleport(-19,80.5)
	await wait_view("here")
	assert(w.minimap.vicinity.text.contains("0 m"))
	w.toggle_map()
	await wait_view("pin_arrived")
	w.toggle_map()
	var clear=InputEventKey.new()
	clear.keycode=KEY_X
	clear.pressed=true
	w._unhandled_input(clear)
	await wait_view("cleared")
	assert(w.waypoint==Vector2.INF and w.minimap.vicinity.text.contains("Library"))
	w.teleport(-19,70)
	for i in 27:await process_frame
	await wait_view("reading")
	assert(w.minimap.vicinity.text.contains("Sảnh"))
	w.set_camera(2)
	w.fly=Vector3(-19,22,70)
	await wait_view("fly")
	var from_fly=w.fly
	w.toggle_map()
	await wait_view("free_chart")
	add_pin.position=root.get_visible_rect().size*Vector2(.715,.696)
	var aim=w.camera.project_position(add_pin.position,840.)
	w._unhandled_input(add_pin)
	assert(w.waypoint.distance_to(Vector2(aim.x,aim.z))<.1)
	w.toggle_map()
	await wait_view("fly_pin")
	assert(w.fly.is_equal_approx(from_fly) and w.minimap.vicinity.text.contains("Điểm ghim"))
	w._unhandled_input(clear)
	w.teleport(-159,-77)
	await wait_view("diamond")
	assert(w.valley.far.values().filter(func(n):return n.material_override==w.valley.park).size()==6)
	w.teleport(609,25)
	await wait_view("bridge_clear")
	assert(w.minimap.vicinity.text=="Mill Road")
	w.cycle_state()
	await wait_view("bridge_restricted")
	assert(w.street.plan.outbreak.visible)
	for loc in [Vector2(-474,321),Vector2(-474,313),Vector2(-490,334),Vector2(399,319),Vector2(285,90),Vector2(372,-177),Vector2(654,24),Vector2(214,-138),Vector2(-46,-189),Vector2(682,390)]:
		w.teleport(loc.x,loc.y)
		for tick in 29:await physics_frame
		var pos=w.street.player.position
		var d=loc.distance_to(Vector2(pos.x,pos.z))
		print("Water pin ",loc," -> ",pos," shift ",d)
		assert(not w.submerged(pos.x,pos.z) and w.street.player.is_on_floor())
		assert(d<46. if w.submerged(loc.x,loc.y) else d<.41)
	for label in w.labels.ROW:
		w.toggle_map()
		w.labels.chapter(0)
		for i in 5:await process_frame
		var coord=w.PLACES[label]
		var at=Vector2(coord[0],coord[1])
		var boxes=w.labels.targets.keys().filter(func(r):return w.labels.targets[r]==at)
		assert(not boxes.is_empty())
		var hit=boxes.back().get_center()
		var hover=InputEventMouseMotion.new()
		hover.position=hit
		w._unhandled_input(hover)
		await wait_view(label.left(3)+"-map")
		assert(w.labels.active==label)
		add_pin.position=hit
		add_pin.shift_pressed=false
		w._unhandled_input(add_pin)
		await wait_view(label.left(3)+"-entrance")
		var p=w.street.player.position
		assert(w.lens_id==0 and w.dropdown.text==label and Vector2(p.x,p.z).distance_to(at)<.35)
		print("MAIN STREET ",label," ",p)
		w.set_camera(2)
		assert(w.dropdown.selected==-1 and w.dropdown.text=="Đến địa điểm")
		w.toggle_map()
		assert(w.dropdown.selected==-1)
		w.toggle_map()
		assert(w.dropdown.selected==-1)
		w.set_camera(0)
		assert(w.dropdown.text==label)
	w.queue_free()
	await process_frame
	quit()

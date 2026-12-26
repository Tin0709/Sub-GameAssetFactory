extends SceneTree
func _initialize():
	run.call_deferred()
func wait_view(tag):
	for frame in 7:await process_frame
	if DisplayServer.get_name()!="headless":
		root.get_texture().get_image().save_jpg(OS.get_cmdline_user_args()[0]+"/"+tag+".jpg",.93)
func run():
	var w=preload("World.tscn").instantiate()
	root.add_child(w)
	await process_frame
	w.set_camera(2)
	w.fly=Vector3(-45,33,18)
	w.street.pitch=.44
	var prepared=w.street.plan.yards.filter(func(row):return row[2].fitted).size()
	w.toggle_map()
	await wait_view("county")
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
	assert(Vector2(-19,80.5) in w.labels.targets.values())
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
	w.teleport(609,25)
	await wait_view("bridge_clear")
	w.cycle_state()
	await wait_view("bridge_restricted")
	assert(w.street.plan.outbreak.visible)
	w.queue_free()
	await process_frame
	quit()

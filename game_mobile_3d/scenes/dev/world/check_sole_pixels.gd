extends SceneTree
## Run with --fixed-fps 60 on a live Mobile renderer. Compare the actual
## display pixels with a full terrain evaluation and a contact-free control.
func _initialize():run.call_deferred()
func run():
	var w=load("res://scenes/dev/world/World.tscn").instantiate()
	root.add_child(w)
	current_scene=w
	for i in 20:await process_frame
	w.set_camera(0)
	w.get_node("Interface").hide()
	var mat=w.valley.mat
	var old=mat.shader
	var original=old.code
	var baseline=original.replace(" && max(closest_boot.x,closest_boot.y)<1.21","")
	assert(baseline!=original)
	var off=original.replace("ALBEDO*=light;","ALBEDO*=1.;")
	assert(off!=original)
	w.teleport(145.,24.1)
	w.street.zoom=.47
	w.street.orbit=.52
	w.set_hour(990)
	for i in 65:await process_frame
	var p=w.street.player
	p.scripted_input=true
	p.requested_run=true
	p.requested_direction=Vector2.RIGHT
	var failures=0
	var airborne=false
	var landed=false
	var running=false
	for frame in 155:
		p.requested_jump=frame>=40 and frame<45
		await RenderingServer.frame_post_draw
		if frame not in [18,36,45,56,68,69,70,80,90,105,124,150]:continue
		w.process_mode=Node.PROCESS_MODE_DISABLED
		Engine.time_scale=0.
		for i in 12:await RenderingServer.frame_post_draw
		var shots=[]
		for version in [baseline,original,off,original]:
			old.code=version
			for i in 6:await RenderingServer.frame_post_draw
			var img=preload("res://scenes/dev/world/review_color.gd").capture(root)
			var uv=w.camera.unproject_position(p.showcase_display_position())/root.get_visible_rect().size
			var center=Vector2i(uv*Vector2(img.get_size()))
			shots.append(img.get_region(Rect2i(center-Vector2i(150,90),Vector2i(300,180))).get_data())
		var shown=p.showcase_display_position()
		var height=shown.y-w.valley.ground(shown.x,shown.z)
		var strength=maxf(w.look.soles.feet[0].w,w.look.soles.feet[1].w)
		var visible=shots[1]!=shots[2]
		if shots[0]!=shots[1] or shots[1]!=shots[3]:
			print("Mismatch ",frame," repeat ",shots[1]==shots[3])
			failures+=1
		if height>.6:
			airborne=true
			if visible or strength>0.:failures+=1
		elif height<.02:
			if not visible or strength<=0.:failures+=1
			if airborne:landed=true
			else:running=true
		print("SOLE FRAME ",frame," clearance ",height," strength ",strength," visible ",visible)
		w.process_mode=Node.PROCESS_MODE_INHERIT
		Engine.time_scale=1.
	if not (running and airborne and landed):failures+=1
	print("SOLE PIXEL failures ",failures)
	quit(int(failures>0))

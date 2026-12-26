extends "res://tests/creek_048b.gd"
# Replays only in a private review_dir. Run once with proof0 before changing
# geometry. proof1 locks world-space framing to both versions' bounds.
func keep_budget():
	if is_instance_valid(lab) and not lab.foreground:
		lab.foreground=true
		Engine.max_fps=120
		OS.low_processor_usage_mode=false

func run():
	process_frame.connect(keep_budget)
	if OS.get_cmdline_user_args()[1] in ["final","measure","galleryJoined"]:
		await super.run()
		return
	var args=OS.get_cmdline_user_args()
	base_dir=args[0]
	mode=args[1]
	out=base_dir+"/"+mode
	DirAccess.make_dir_recursive_absolute(out)
	if mode=="proof0" and not ProjectSettings.load_resource_pack(base_dir+"/CP10-before.zip"):
		quit(1)
		return
	lab=load("res://scenes/dev/architecture/ArchitectureLab.tscn").instantiate()
	lab.set_meta("review_dir",out+"/local")
	root.add_child(lab)
	current_scene=lab
	u=lab.workbench
	u.sticky=false
	lab.foreground=true
	lab.active_fps=120
	u.nav.go("house2")
	s=lab.street
	vp=root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp,true)
	await wait_frames(24)
	lab.set_process(false)
	Engine.max_fps=120
	OS.low_processor_usage_mode=false
	s.command("fresh")
	lab.lighting.set_minutes(720)
	if not u.inspector:await press(KEY_I)
	panel=u.inspector
	panel.hide()
	var cat=panel.catalog
	var v=panel.view
	var poses={}
	var original=base_dir+"/proof0/poses.json"
	if mode!="proof0" and FileAccess.file_exists(original):poses=JSON.parse_string(FileAccess.get_file_as_string(original))
	var seen={}
	var book=[]
	var targets="bowl sink microwave tissue folders checkout squeegee bin ice kitchen plate fridge trophy rod toolbox laundry radio journal rug tub planter fabric line deskphone landline desk_phone dial extinguisher ladder brewer percolator hydrant turnout claw saw spanner torch spade axe skip aid_kits rx_fridge bootrack feed vanity register service shop_till coffee trough mug cart hayfork waterbutt stocktank books post tools repair toys sewing bivouac ruralmail".split(" ")
	var records=cat.data.reviews.duplicate(true)
	for uid in cat.ordered:
		var r=cat.items[uid]
		var key=r.id+"/"+r.variant
		if seen.has(key):continue
		var stem="s"+str(seen.size())
		seen[key]=true
		if not r.id.trim_prefix("creek.") in targets:continue
		book.append([uid,stem])
	write_data("queue",book)
	dump_geometry()
	await inventory()
	for row in book:
		var r=cat.items[row[0]]
		var key=row[1]
		v.solo=true
		v.mode=0
		v.select(r)
		var span=v.span
		if not poses.has(key):poses[key]=[v.span,v.focus.x,v.focus.y,v.focus.z]
		var pose=poses[key]
		for j in (1 if mode=="check" else 5):
			v.mode=[0,0,2,3,4][j]
			v.redraw_view()
			v.angle=[.39,3.63,-.32,-.67,.48][j]
			v.tilt=[.56,.4,.79,.31,.54][j]
			if r.id in ["creek.plate","creek.rug","creek.folders","creek.journal"]:v.tilt+=.23
			if j<2:
				v.span=pose[0]
				v.focus=Vector3(pose[1],pose[2],pose[3])
			v.factor=(1.58 if r.id=="creek.bin" else .94) if j<2 else .83
			v.orbit()
			v.cam.h_offset=0.
			await snap(key+"_"+str(j))
		if mode=="check":continue
		v.mode=0
		v.solo=false
		v.select(r)
		v.overlay.hide()
		s.view.h_offset=0.
		s.lighting()
		await wait_frames(8)
		await snap(key+"_room")
		v.eye_view=true
		v.context_camera()
		s.lighting()
		await wait_frames(3)
		await snap(key+"_eye")
	write_data("poses",poses)
	check(records==cat.data.reviews,"no changes to reviews")
	print("STUDY ",book.size()," ",seen.size()," ",cat.items.size()," ",fail)
	panel.leave()
	await wait_frames(4)
	quit(int(fail))

func snap(label):
	await wait_frames(2)
	await RenderingServer.frame_post_draw
	var im=root.get_texture().get_image()
	im.resize(800,450,Image.INTERPOLATE_LANCZOS)
	im.save_webp(out+"/"+label+".webp",true,.93)

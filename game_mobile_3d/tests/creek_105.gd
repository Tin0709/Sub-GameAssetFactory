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
	if "--cp10-reference" in OS.get_cmdline_user_args():
		if not ProjectSettings.load_resource_pack(OS.get_cmdline_user_args()[0]+"/../CP10-before.zip"):
			quit(1)
			return
	if OS.get_cmdline_user_args()[1] in ["final","measure","galleryJoined"]:
		await super.run()
		return
	var args=OS.get_cmdline_user_args()
	base_dir=args[0]
	mode=args[1]
	out=base_dir+"/"+mode
	DirAccess.make_dir_recursive_absolute(out)
	if mode in ["proof0","refEyes"] and not ProjectSettings.load_resource_pack(base_dir+"/CP10-before.zip"):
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
	var restore_eyes=mode=="refEyes"
	var diagnostic="--diagnostic" in args
	var upstairs="--upstairs" in args
	var reshoot="--inserts" in args
	if restore_eyes:out=base_dir+"/proof0"
	var original=base_dir+"/proof0/poses.json"
	if (reshoot or upstairs or diagnostic or mode!="proof0") and FileAccess.file_exists(original):poses=JSON.parse_string(FileAccess.get_file_as_string(original))
	var seen={}
	var book=[]
	var targets="produce bowl sink microwave tissue folders checkout squeegee bin ice kitchen plate fridge trophy rod toolbox laundry radio journal rug tub planter fabric line deskphone landline desk_phone dial extinguisher ladder brewer percolator hydrant turnout claw saw spanner torch spade axe skip aid_kits rx_fridge bootrack feed vanity register service shop_till coffee trough mug cart hayfork waterbutt stocktank books post tools repair toys sewing bivouac ruralmail".split(" ")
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
		if upstairs and r.floor!=2:continue
		if reshoot and r.id.trim_prefix("creek.") not in ["fridge","line","ladder","toys","radio","produce","register","rx_fridge"]:continue
		v.solo=true
		v.mode=0
		v.select(r)
		if not poses.has(key):poses[key]=[v.span,v.focus.x,v.focus.y,v.focus.z]
		var pose=poses[key]
		for j in (0 if restore_eyes or upstairs else (1 if mode=="check" else 5)):
			if diagnostic and j!=3:continue
			v.mode=[0,0,2,3,4][j]
			v.redraw_view()
			# Give both versions the same contrast floor, including the frozen CP10 pack.
			v.neutral.background_color=Color("354144") if j==3 else Color("a4a5a6")
			if j==3:v.ground.material_override.albedo_color=Color("364345")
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
		if mode=="check" or diagnostic:continue
		s.command("aged" if key in ["s46","s332"] else "fresh")
		v.mode=0
		v.solo=false
		v.select(r)
		v.overlay.hide()
		var target=Vector3(pose[1],pose[2],pose[3])
		v.point=target
		v.extent=clampf(pose[0]*2.65,2.,12.)
		v.context_camera()
		s.view.h_offset=0.
		s.lighting()
		await wait_frames(68 if r.floor==2 else 8)
		await snap(key+"_room")
		eye_camera(r,key,target)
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

func eye_camera(r,key,target):
	var reach={"service":2.48,"register":2.9,"cart":3.45,"post":5.8,"coffee":2.1,
		"checkout":2.5,"ice":2.36,"skip":2.3,"kitchen":1.57,"bin":2.13,"line":3.22,
		"shop_till":2.16,"aid_kits":2.28,"rx_fridge":2.07,"turnout":2.27,
		"bootrack":2.03,"ladder":3.61,"stocktank":2.68,"hayfork":2.1,
		"percolator":1.86,"repair":1.84,"bivouac":1.78,"rod":1.54}.get(r.id.trim_prefix("creek."),1.16)
	var off=Vector3(.15,0,reach)
	if key=="s33":off=Vector3(.21,0,1.48)
	if key=="s67":off=Vector3(2.32,0,1.013)
	if key=="s43":off=Vector3(1.123,0,2.448)
	if key=="s60":target+=r.b.global_basis*r.frame.basis*Vector3(.73,.34,0)
	if key in ["s84","s85"]:off=Vector3(-.98,0,.679)
	if key=="s125":off=Vector3(.97,0,-2.691)
	if key=="s176":off=Vector3(-1.31,0,1.254)
	if key=="s138":off=Vector3(-.28,0,-.78)
	if key=="s80":off=Vector3(.73,0,1.735)
	if key=="s188":off=Vector3(-.16,0,1.243)
	if key=="s236":off=Vector3(-.35,0,1.965)
	var pos=target+r.b.global_basis*r.frame.basis*off
	pos.y=r.b.to_global(Vector3(0,1.58+3.2*(r.floor-1),0)).y
	var aim=Transform3D(Basis.IDENTITY,pos).looking_at(target,Vector3.UP)
	s.lens=2
	s.target=pos
	s.orbit=aim.basis.get_euler().y
	s.pitch=-aim.basis.get_euler().x
	s.zoom=1.1
	s.frame_view()

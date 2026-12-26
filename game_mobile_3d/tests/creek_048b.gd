extends "res://tests/creek_048.gd"
func run():
	var args=OS.get_cmdline_user_args()
	mode=args[1]
	base_dir=args[0]
	out=base_dir+"/"+mode
	DirAccess.make_dir_recursive_absolute(out)
	lab=load("res://scenes/dev/architecture/ArchitectureLab.tscn").instantiate()
	lab.set_meta("review_dir",out+"/local" if mode!="reload" else base_dir+"/audit/local")
	root.add_child(lab)
	current_scene=lab
	u=lab.workbench
	u.sticky=false
	lab.foreground=true
	lab.active_fps=120
	OS.low_processor_usage_mode=false
	if mode!="shortcut":u.nav.go("house2")
	s=lab.street
	vp=root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp,true)
	await wait_frames(24)
		lab.set_process(false)
	OS.low_processor_usage_mode=false
	Engine.max_fps=120
	print("RESULT ",RenderingServer.get_video_adapter_name()," ",root.size)
	if mode!="quick" and not mode.begins_with("gallery"):
		await streets()
	u.nav.go("house2")
	s.command("fresh")
	lab.lighting.set_minutes(720)
	if not u.inspector:await press(KEY_I)
	panel=u.inspector
	panel.hide()
	dump_geometry()
	if mode!="quick" and not mode.begins_with("gallery"):await profile48()
	if mode in ["before","after","quick"] or mode.begins_with("gallery"):
		await catalog_images()
	panel.leave()
	await wait_frames(5)
	print("END ",mode," ",fail)
	quit(int(fail))

func streets():
	s.command("fresh")
	for place in ["house0","house1","house2","alder","finch","town","night","aged","walk","eyes"]:
		u.nav.go("town" if place=="night" else ("alder" if place in ["aged","walk","eyes"] else place))
		lab.lighting.set_minutes(1290 if place=="night" else 720)
		s.command("aged" if place=="aged" else "fresh")
		if place in ["eyes","walk"]:
			s.set_lens(3)
			s.next_stop(6)
			s.eyes=place=="eyes"
			s.actor.visible=not s.eyes
		elif not place in ["town","night"]:
			s.inspect_lower=true
			if s.covered:s.command("roof")
		s.frame_view()
		s.lighting()
		await wait_frames(36)
		await sample48(place,s.view)

func catalog_images():
	var book=[]
	var variants={}
	var v=panel.view
	var cat=panel.catalog
	for solo in [true,false]:
		v.solo=solo
		for uid in cat.ordered:
			var r=cat.items[uid]
			var key=r.id+"/"+r.variant
			if solo and variants.has(key):continue
			var stem=("s"+str(variants.size())) if solo else ("p"+str(cat.ordered.find(uid)))
			if solo:variants[key]=stem
			else:book.append([uid,variants[key],stem,r.title,r.category,r.building,r.room,r.variant])
			if mode=="quick" and not solo:continue
			v.select(r)
			if solo:
				v.factor=.82
				v.orbit()
				v.cam.h_offset=0.
			else:
				v.overlay.hide()
				s.lighting()
			await wait_frames(2)
			await RenderingServer.frame_post_draw
			var im=root.get_texture().get_image()
			im.resize(800 if solo else 480,450 if solo else 270,Image.INTERPOLATE_LANCZOS)
			im.save_webp(out+"/"+stem+".webp",true,.91)
	write_data("shots",book)
	print("COVER ",cat.uses.size()," ",variants.size()," ",book.size())

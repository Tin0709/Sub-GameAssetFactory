extends "res://tests/creek_048.gd"
func run():
	var args=OS.get_cmdline_user_args()
	mode=args[1]
	base_dir=args[0]
	out=base_dir+"/"+mode
	DirAccess.make_dir_recursive_absolute(out)
	if (mode.begins_with("base") or mode=="galleryBase") and not ProjectSettings.load_resource_pack(base_dir+"/CP048A.zip"):
		quit(1)
		return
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
	await inventory()
	if mode in ["after","base","measure","base2","final","base3"]:
		panel.pick(IDS[2])
		panel.switch_mode(true)
		panel.show()
		panel.set_tab(0)
		await sample48("studio",panel.view.cam)
		panel.hide()
		panel.switch_mode(false)
	if mode!="quick" and not mode.begins_with("gallery"):await profile48()
	if mode in ["base2","final","base3","measure"]:
		await stress48(panel.view,["house0/creek.table/dining","house0/creek.chair/seat-a","house0/creek.radio/workbench","finch/creek.pump/0"],"mixed36")
	if mode in ["before","after","quick","final"] or mode.begins_with("gallery"):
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
			s.eyes=place=="eyes"
			s.next_stop(1)
			s.actor.visible=not s.eyes
		elif not place in ["town","night"]:
			s.inspect_lower=true
			if s.covered:s.command("roof")
		s.frame_view()
		s.lighting()
		await wait_frames(36)
		if place=="walk":
			Input.action_press("move_right")
			await sample48(place,s.view)
			Input.action_release("move_right")
		else:await sample48(place,s.view)

func catalog_images():
	var book=[]
	var variants={}
	var last_site=""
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
			if mode=="galleryBase" and solo:continue
			v.select(r)
			if solo:
				v.factor=.82
				v.orbit()
				v.cam.h_offset=0.
			else:
				s.view.h_offset=0.
				v.overlay.hide()
				s.lighting()
				var site=str(r.place,r.floor)
				if site!=last_site:await wait_frames(40)
				last_site=site
			await wait_frames(2)
			await RenderingServer.frame_post_draw
			var im=root.get_texture().get_image()
			im.resize(800 if solo else 480,450 if solo else 270,Image.INTERPOLATE_LANCZOS)
			im.save_webp(out+"/"+stem+".webp",true,.91)
	write_data("shots",book)
	print("COVER ",cat.uses.size()," ",variants.size()," ",book.size())

func inventory():
	var cat=panel.catalog
	var mat=panel.r.b.mat
	for t in ["stitch","plates","patterns"]:
		var pic=mat.get_shader_parameter(t).get_image()
		pic.clear_mipmaps()
		pic.save_png(out+"/"+t+".png")
	var total=[0,0]
	var material_ids={}
	var mesh_ids={}
	var buffers=[]
	var array=[0,0]
	for node in s.plan.find_children("*","GeometryInstance3D",true,false):
		var mesh
		var n=1
		if node is MultiMeshInstance3D and node.multimesh:
			var mm=node.multimesh
			mesh=mm.mesh
			n=mm.instance_count
		elif node is MeshInstance3D:mesh=node.mesh
		if not mesh:continue
		for j in mesh.get_surface_count():
			var data=mesh.surface_get_arrays(j)
			if data.is_empty() or data[Mesh.ARRAY_VERTEX]==null:continue
			var verts=data[Mesh.ARRAY_VERTEX].size()
			var tris=(data[Mesh.ARRAY_INDEX].size() if data[Mesh.ARRAY_INDEX]!=null else verts)/3
			if node.material_override:material_ids[node.material_override]=1
			elif mesh.surface_get_material(j):material_ids[mesh.surface_get_material(j)]=1
			total[0]+=n*tris
			total[1]+=n*verts
			if not mesh_ids.has(mesh):
				array[0]+=tris
				array[1]+=verts
		mesh_ids[mesh]=true
	for place in cat.buildings:
		var b=cat.buildings[place]
		for k in b.batch_nodes:buffers.append([place,k,b.batch_nodes[k].multimesh.instance_count])
	write_data("scene",{"resident":total,"source":array,"materials":material_ids.size(),"buffers":buffers})
	print("RESULT inventory ",total," ",array," ",material_ids.size())
	await wait_frames(3)

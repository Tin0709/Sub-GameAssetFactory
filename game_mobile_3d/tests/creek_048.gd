extends "res://tests/creek_047.gd"
const IDS=["house0/creek.bed/master","house0/creek.chest/master","house2/creek.computer/study","house0/creek.wc/bath","house0/creek.bed/child"]
var panel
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
	u.nav.go("house2")
	s=lab.street
	vp=root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp,true)
	await wait_frames(24)
	await press(KEY_I)
	panel=u.inspector
	lab.set_process(false)
	OS.low_processor_usage_mode=false
	Engine.max_fps=120
	print("RESULT ",RenderingServer.get_video_adapter_name()," ",root.size)
	panel.hide()
	dump_geometry()
	if mode in ["before","after","repeat"]:await profile48()
	else:await pictures()
	panel.leave()
	await wait_frames(5)
	print("END ",mode," ",fail)
	quit(int(fail))

func write_data(path,data):
	var file=FileAccess.open(out+"/"+path+".json",FileAccess.WRITE)
	file.store_string(JSON.stringify(data))

func dump_geometry():
	var cat=panel.catalog
	var data=[]
	var batches={}
	var tex={}
	var materials={}
	for r in cat.items.values():
		var st=cat.stats(r)
		var pieces=[]
		for bin in r.bins.values():
			var node=r.b.batch_nodes[bin[4]]
			var mm=node.multimesh
			var mat=node.material_override
			materials[mat.get_instance_id()]=true
			for t in st.bindings:
				if not tex.has(t):tex[t]=mat.get_shader_parameter(t).get_image().get_data_size()
			var key=r.place+"/"+bin[4]
			var cost=cat.surfaces[cat.mesh_for(r.b,bin)]
			batches[key]=[mm.instance_count,cost]
			for i in range(bin[0],bin[1]):
				var tr=r.frame.affine_inverse()*mm.get_instance_transform(i)
				var rect=tr*cat.UNIT
				var custom=mm.get_instance_custom_data(i)
				pieces.append([bin[2],bin[5],cost,cat.nav.vec(rect.position),cat.nav.vec(rect.end),custom.r,custom.g,key,i])
		st.pieces=pieces
		data.append(st)
		if r.id in ["creek.bed","creek.chest","creek.wc","creek.computer"]:print("RESULT ",r.uid," ",r.variant," ",st.triangles," ",st.vertices," ",r.floor)
	var meshes=[]
	for mesh in cat.surfaces:meshes.append(cat.surfaces[mesh])
	write_data("registry",{"items":data,"meshes":meshes,"batches":batches,"tex":tex,"mats":materials.size()})

func sample48(label,cam):
	await wait_frames(60)
	var rows48=[]
	var last=Time.get_ticks_usec()
	var base=cam.global_transform
	for i in 300:
		cam.global_transform=base.translated_local(Vector3(.12*sin(TAU*i/150.),0,0))
		await RenderingServer.frame_post_draw
		var tick=Time.get_ticks_usec()
		var row=[(tick-last)*.001,RenderingServer.viewport_get_measured_render_time_cpu(vp),RenderingServer.viewport_get_measured_render_time_gpu(vp)]
		last=tick
		for group in [Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_TYPE_SHADOW]:
			for field in [Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME]:
				row.append(root.get_render_info(group,field))
		row.append(Performance.get_monitor(Performance.MEMORY_STATIC)/1048576.)
		for field in [RenderingServer.RENDERING_INFO_VIDEO_MEM_USED,RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED]:
			row.append(RenderingServer.get_rendering_info(field)/1048576.)
		rows48.append(row)
	write_data(label,rows48)
	print("PERF ",label,rows48[140])
	await shot47(label)

func profile48():
	var v=panel.view
	panel.pick(IDS[0])
	s.lighting()
	v.extent=9.
	v.context_camera()
	v.overlay.hide()
	await sample48("room",s.view)
	panel.switch_mode(true)
	v.world.hide()
	var grid=Node3D.new()
	v.add_child(grid)
	grid.global_transform=panel.r.b.global_transform*panel.r.frame
	for j in 4:
		var r=panel.catalog.items[IDS[j]]
		var holder=Node3D.new()
		grid.add_child(holder)
		holder.transform=Transform3D(Basis.IDENTITY,Vector3([0,1.46,1.52,2.6][j],0,[0,-.65,.56,.15][j]))*r.frame.affine_inverse()
		v.assembly(r,0,holder)
		for node in holder.get_children():
			var mm=node.multimesh
			var count48=mm.instance_count
			var copies=mm.duplicate()
			copies.instance_count=count48*36
			for k in 36:
				var delta=r.frame.basis*Vector3((k%6-2.5)*4.2,0,(k/6-2.5)*3.1)
				for i in count48:
					var dest=k*count48+i
					copies.set_instance_transform(dest,mm.get_instance_transform(i).translated(delta))
					copies.set_instance_color(dest,mm.get_instance_color(i))
					copies.set_instance_custom_data(dest,mm.get_instance_custom_data(i))
			node.multimesh=copies
	v.cam.set_orthogonal(22.,.01,90.)
	v.cam.global_transform=grid.global_transform*Transform3D(Basis(Vector3.RIGHT,-1.16),Vector3(1,30,13))
	await sample48("repeat36",v.cam)
	grid.free()

func pictures():
	panel.dock.hide()
	panel.switch_mode(true)
	var v=panel.view
	for j in 5:
		panel.pick(IDS[j])
		v.factor=.72
		v.orbit()
		panel.align_camera()
		await shot47("piece"+str(j),10)
	panel.r.b.stitch.get_image().save_png(out+"/atlas.png")

extends "res://tests/creek_047.gd"
const IDS=["house0/creek.bed/master","house0/creek.chest/master","house2/creek.computer/study","house0/creek.wc/bath","house0/creek.bed/child"]
var panel
func run():
	var args=OS.get_cmdline_user_args()
	mode=args[1]
	base_dir=args[0]
	out=base_dir+"/"+mode
	DirAccess.make_dir_recursive_absolute(out)
	if mode.begins_with("base"):
		if not ProjectSettings.load_resource_pack(base_dir+"/../cp047/CP047-source.zip"):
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
	if not u.inspector:await press(KEY_I)
	panel=u.inspector
	lab.set_process(false)
	OS.low_processor_usage_mode=false
	Engine.max_fps=120
	print("RESULT ",RenderingServer.get_video_adapter_name()," ",root.size)
	panel.hide()
	if mode=="shortcut":
		await shortcuts()
		return
	dump_geometry()
	if mode in ["before","after","repeat"] or mode.begins_with("base") or mode.begins_with("perf"):await profile48()
	elif mode=="pan":await pan_test()
	else:await pictures()
	panel.leave()
	await wait_frames(5)
	print("END ",mode," ",fail)
	quit(int(fail))

func write_data(path,data):
	var dest=out+"/"+path+".json"
	var file=FileAccess.open(dest+".tmp",FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()
	check(DirAccess.rename_absolute(dest+".tmp",dest)==OK,"save "+path)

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
	v.point=Vector3(58.83399963,.623750031,44.4280014) # CP04.7 pivot, fixed across geometry changes.
	v.extent=9.
	v.context_camera()
	v.overlay.hide()
	await sample48("room",s.view)
	panel.switch_mode(true)
	v.world.hide()
	await stress48(v,IDS,"repeat36")

func stress48(v,group,label):
	var grid=Node3D.new()
	v.add_child(grid)
	grid.global_transform=panel.r.b.global_transform*panel.r.frame
	for j in 4:
		var r=panel.catalog.items[group[j]]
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
	await sample48(label,v.cam)
	grid.free()

func pictures():
	lab.set_process_input(false)
	lab.set_process_unhandled_input(false)
	u.set_process_input(false)
	var v=panel.view
	panel.pick(IDS[0])
	panel.switch_mode(true)
	panel.show()
	await shot47("inspector",15)
	panel.dock.hide()
	panel.align_camera()
	var details={}
	for j in 5:
		if not v.solo:panel.switch_mode(true)
		panel.pick(IDS[j])
		var r=panel.r
		var key=["bed","drawer","crt","wc","single"][j]
		var total=r.b.batch_nodes.size()
		var versions=[0,1,2] if j in [0,1,4] else [0,1,3]
		if j==1:versions.append(3)
		for style48 in ([0,2,3,4] if mode=="gallery" else [0]):
			panel.style(style48)
			v.factor=[.78,.8,.76,.87,.79][j]
			v.tilt=.63 if j==3 else .49
			v.orbit()
			panel.align_camera()
			var saved_cam=v.cam.global_transform
			for version in versions:
				if version==3 and style48!=0:continue
				panel.compare_to(version)
				var prefix=key+str(version)
				check(v.cam.global_transform.is_equal_approx(saved_cam),"camera "+prefix)
				check(panel.catalog.key(panel.r,2)==panel.catalog.key(r,2),"feedback key")
				details[prefix]=panel.catalog.stats(panel.r)
				await shot47(prefix+["-studio","","-albedo","-clay","-wire"][style48])
		panel.style(0)
		panel.compare_to(1)
		check(r.b.batch_nodes.size()==total,"restore batches")
		if mode=="gallery":
			for a in v.POSES.keys().slice(0,6):
				panel.pose(a)
				v.factor=.86
				v.orbit()
				await shot47(key+"-"+str(v.POSES.keys().find(a)))
				if j==0 and a=="Sau":
					panel.compare_to(0)
					await shot47("bed0-back")
					panel.compare_to(1)
			if j==0:
				v.jade=true
				v.reset()
				await shot47("jade")
				v.jade=false
				v.reset()
			if j==2:
				for part48 in r.parts:
					panel.part(part48)
					v.factor=.78
					v.orbit()
					await shot47("detail"+str(r.parts.find(part48)))
				panel.part("")
		if j==4:break
		panel.switch_mode(false)
		v.cut_front=false
		v.reset()
		await wait_frames(42)
		for pose48 in (["day","night","top","eye"] if mode=="gallery" else ["day","eye","night"]):
			lab.lighting.set_minutes(1290 if pose48=="night" else 720)
			v.extent=[4.45,2.25,2.12,2.52][j]
			v.azimuth=(r.b.global_basis*r.frame.basis).get_euler().y+[.19,-.18,-.35,.08][j]
			v.elevation=1.559 if pose48=="top" else [.92,.94,.86,1.13][j]
			v.cut_front=j==3 and pose48 in ["day","night"]
			v.point=r.b.to_global(r.center)
			var cam48
			for version in ([0,1,2] if j<2 else [0,1]):
				panel.compare_to(version)
				v.overlay.hide()
				if pose48=="eye":
					var pos=r.b.to_global(r.frame*Vector3([.28,.11,-.22,.07][j],1.58-r.frame.origin.y+3.2*(r.floor-1),[2.63,1.05,1.14,1.23][j]))
					var aim=Transform3D(Basis.IDENTITY,pos).looking_at(v.point,Vector3.UP)
					s.lens=2
					s.target=pos
					s.orbit=aim.basis.get_euler().y
					s.pitch=-aim.basis.get_euler().x
					s.zoom=1.06
					s.frame_view()
				s.lighting()
				if version==0:cam48=s.view.global_transform
				else:check(cam48.is_equal_approx(s.view.global_transform),"in situ camera")
				await shot47(key+str(version)+"-"+pose48,12)
				s.lens=1
		lab.lighting.set_minutes(720)
		s.lighting()
	panel.r.b.stitch.get_image().save_png(out+"/atlas.png")
	panel.switch_mode(false)
	for uid in ["house0/creek.computer/child","alder/creek.computer/office"]:
		panel.pick(uid)
		panel.room_pose(1)
		v.overlay.hide()
		await shot47(uid.get_slice("/",0),52)
	panel.pick(IDS[2])
	panel.room_pose(2)
	panel.clock_at(1290)
	panel.dock.show()
	panel.align_camera()
	await shot47("eye-ui",45)
	var pose_check=s.view.global_transform
	panel.compare_to(0)
	await wait_frames(4)
	check(pose_check.is_equal_approx(s.view.global_transform),"interactive perspective camera")
	await panel.capture()
	check(panel.r.preview==0 and v.eye_view and pose_check.is_equal_approx(s.view.global_transform),"capture restores variant")
	panel.compare_to(1)
	panel.clock_at(720)
	write_data("versions",details)

func shortcuts():
	panel.show()
	check(panel.view.solo and panel.choices.size()==panel.catalog.uses.size(),"full studio")
	var records=panel.catalog.data.reviews.duplicate(true)
	for j in 5:
		panel.pick(IDS[j])
		var idx=panel.choices.find(panel.r.uid)
		var pose_now=panel.view.cam.global_transform
		for version in [0,1,0,1]:
			panel.compare_to(version)
			await wait_frames(3)
			check(panel.view.cam.global_transform.is_equal_approx(pose_now),"shortcut pose changed")
		if j==0:await shot47("launch")
		check(panel.choices.find(panel.r.uid)==idx,"preview moved selection")
	panel.pick(IDS[0])
	check(panel.catalog.data.reviews==records,"feedback changed")
	panel.switch_mode(false)
	panel.room_pose(2)
	panel.clock_at(1290)
	panel.compare_to(0)
	var house=panel.r.b
	panel.leave()
	await wait_frames(3)
	for key in house.batch_nodes:check(not key.begins_with("compare/"),"preview leaked")
	print("END shortcut ",fail)
	quit(int(fail))

# Subpixel camera pan in the isolated studio. Store crops, never capture desktop or audio.
func pan_test():
	var v=panel.view
	panel.dock.hide()
	panel.switch_mode(true)
	for j in [0,1,2,3]:
		panel.pick(IDS[j])
		v.factor=.84
		v.orbit()
		panel.align_camera()
		var pivot=v.cam.global_transform
		for version in [0,1]:
			panel.compare_to(version)
			var seq=[]
			var last_image
			var rect=Rect2i(root.size/2-Vector2i(240,160),Vector2i(480,320))
			await wait_frames(10)
			for i in 33:
				v.cam.global_transform=pivot.translated_local(Vector3(i*.25*v.cam.size/root.size.y,0,0))
				await RenderingServer.frame_post_draw
				var img=root.get_texture().get_image().get_region(rect)
				if i%8==0:img.save_webp(out+"/p%d%d-%d.webp"%[j,version,i],true,.98)
				img.resize(120,80,Image.INTERPOLATE_LANCZOS)
				if last_image:
					var diff=0.
					for x in 120:
						for y in 80:
							diff+=absf(last_image.get_pixel(x,y).get_luminance()-img.get_pixel(x,y).get_luminance())
					seq.append(diff*255./9600.)
				last_image=img
			print("PERF pan ",j," ",version," ",percent(seq))

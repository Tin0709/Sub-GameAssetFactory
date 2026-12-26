extends "res://tests/review_alder.gd"
## Repeatable CP02.5 path, native viewport only, GUI disabled.
var m
var vp:RID
func setup():
	var args:=OS.get_cmdline_user_args()
	out=args[0]
	mode=args[1]
	DirAccess.make_dir_recursive_absolute(out)
	lab=load("res://scenes/dev/architecture/ArchitectureLab.tscn").instantiate()
	lab.set_meta("legacy_inspector",true) # Coordinate fixtures for the original inspector.
	root.add_child(lab)
	current_scene=lab
	lab.set_process(false)
	OS.low_processor_usage_mode=false
	Engine.max_fps=60
	await process_frame
	lab.command("street")
	s=lab.street
	m=s.plan.market
	lab.get_node("Interface").hide()
	vp=root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp,true)

func counts(label):
	var materials:={}
	var shadows:=0
	var instances:=0
	for mesh in m.find_children("*","GeometryInstance3D",true,false):
		if not mesh.is_visible_in_tree():continue
		instances+=1
		if mesh.material_override:materials[mesh.material_override.get_instance_id()]=1
		if mesh.cast_shadow!=0:shadows+=1
	print("COST ",label," ",[instances,materials.size(),shadows,Performance.get_monitor(Performance.MEMORY_STATIC),RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)])

func start():
	s.set_lens(3)
	s.orbit=deg_to_rad(31.)
	s.pitch=.66
	s.frame_view()

func measure(label:String,walk:=false,n:=120):
	for i in 24:await RenderingServer.frame_post_draw
	if walk:Input.action_press("move_forward")
	var data:=[[],[],[],[],[]]
	var tick=Time.get_ticks_usec()
	for i in n:
		await RenderingServer.frame_post_draw
		data[0].append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
		data[1].append(RenderingServer.viewport_get_measured_render_time_cpu(vp))
		data[2].append(root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))
		data[3].append(root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME))
		data[4].append((Time.get_ticks_usec()-tick)*.001)
		tick=Time.get_ticks_usec()
	if walk:
		Input.action_release("move_forward")
		print("END ",m.to_local(s.player.position))
	var summary:=[]
	for series in data:
		series.sort()
		summary.append([snappedf(series[n/2],.001),snappedf(series[ceili(.95*n)-1],.001)])
	print("STATS ",label," ",summary)
	counts(label)

func audit():
	var f:=FileAccess.open(out.path_join("parts.csv"),FileAccess.WRITE)
	for node in m.find_children("*","MultiMeshInstance3D",true,false):
		var mm:MultiMesh=node.multimesh
		for i in mm.instance_count:
			var t:Transform3D=mm.get_instance_transform(i)
			var size:Vector3=(t.basis*Vector3.ONE).abs()
			if t.basis.orthonormalized().x.abs()[t.basis.x.abs().max_axis_index()]<.999:continue
			var prop:=mm.get_instance_custom_data(i)
			f.store_csv_line(PackedStringArray([node.get_parent().name,str(t.origin.x),str(t.origin.y),str(t.origin.z),str(size.x),str(size.y),str(size.z),str(prop.r),str(prop.g)]))
	f.close()

func route():
	start()
	for i in 12:await physics_frame
	Input.action_press("move_forward")
	for i in 160:
		await physics_frame
		if i in [0,12,20,25,30,39,55,75,107,151]:
			await RenderingServer.frame_post_draw
			var pic:=root.get_texture().get_image()
			pic.convert(Image.FORMAT_RGB8)
			pic.resize(576,324,Image.INTERPOLATE_LANCZOS)
			images.append(pic)
	Input.action_release("move_forward")
	board("motion")

func run():
	await setup()
	audit()
	validate_meshes()
	if mode in ["before","perf"]:
		await measure("facade")
		start()
		await measure("walk",true,246)
		s.set_lens(3)
		s.command("stop")
		s.command("stop")
		await measure("inside")
		lab.lighting.set_phase(3)
		s.set_lens(2)
		await measure("night")
		lab.lighting.set_minutes(810)
		s.lighting()
	await more()
	lab.command("back")
	print("CP025 ",not fail)
	quit(int(fail))
func wait_frames(n:=28):
	for i in n:await RenderingServer.frame_post_draw

func times():
	for i in 4:
		lab.lighting.set_phase(i)
		await eye("in"+str(i),Vector3(-2.41,1.63,5.43),Vector3(-2.41,1.3,-3.))
		await eye("out"+str(i),Vector3(8,1.68,25),Vector3(-2,3,10),true)
	board("times")
	await orbit("spill",6,44,21,Vector3(0,1,13))
	await eye("threshold",Vector3(-6,1.58,6.),Vector3(-4,1.,13.))
	board("dark")
	lab.lighting.set_minutes(810)
	s.lighting()

func faults():
	await eye("sign",Vector3(-18.6,1.41,12.1),Vector3(-16.6,2.37,9.9))
	await eye("pipe",Vector3(-20.84,2.46,-13.51),Vector3(-16.9,2.19,-9.81))
	await eye("desk",Vector3(2.78,1.529,-7.43),Vector3(4.21,1.173,-9.1))
	await eye("ceramic",Vector3(8.44,1.482,-7.36),Vector3(7.85,.75,-8.94))
	board("faults")

func leaves():
	s.command("age")
	for i in 3:
		m.plants.grow(i)
		await eye("vine"+str(i),Vector3(-11.8,1.76,15.41),Vector3(-9.73,1.37,12.67))
		await eye("bed"+str(i),Vector3(-16.18,1.39,24.64),Vector3(-17.47,.59,22.51))
	board("plants")
	m.plants.grow(1)
	s.command("age")

func capture(label:String):
	if mode!="before" and m.cover.amount!=float(m.opened):await wait_frames()
	await super.capture(label)

func edges():
	for i in 4:
		m.mat.set_shader_parameter("finish_mode",i)
		await eye("edge"+str(i),Vector3(2.97,1.392,-7.811),Vector3(3.77,1.065,-9.033))
	board("edges")
	var kit=load("res://scenes/dev/architecture/creek/kit.gd").new()
	s.plan.add_child(kit)
	kit.global_transform=m.global_transform.translated(Vector3(310,0,0))
	kit.begin()
	kit.box(0,.6,-.72,12,8,.15,"a59584")
	kit.box(0,-.108,0,11,.21,7,"b9ae9b")
	for i in 9:
		var x:float=(i%3-1)*1.37
		var y:float=1.691-.66*(i/3)
		var c:String=["ae7244","52686a","ae9f8d","b55035","fff3d8","b8b198","7596ac","437968","66853c"][i]
		var id:int=[3,4,8,1,13,14,15,11,16][i]
		kit.box(x,y,-.207,1.14,.456,.668,c,id,.041)
		kit.box(x-.36,y+.011,.157,.245,.388,.23,c,id,.032)
	kit.finish()
	for i in 4:
		kit.mat.set_shader_parameter("finish_mode",i)
		s.set_lens(2)
		s.view.fov=37.
		s.view.position=kit.to_global(Vector3(1.02,1.89,3.91))
		s.view.look_at(kit.to_global(Vector3(0,1.,0)))
		await capture("swatch"+str(i))
	board("materials")
	kit.free()
	m.mat.set_shader_parameter("finish_mode",2)

func shadow_pair():
	if not s.covered:s.command("roof")
	await eye("lid",Vector3(-2.41,1.63,5.43),Vector3(-2.41,1.3,-3.))
	s.command("roof")
	await eye("shadow",Vector3(-2.41,1.63,5.43),Vector3(-2.41,1.3,-3.))
	for batch in m.cover.batches:batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.mat.set_shader_parameter("reveal",1.)
	await capture("leak")
	for batch in m.cover.batches:batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	s.command("roof")
	await wait_frames()
	await eye("exit",Vector3(10.88,1.53,-6.22),Vector3(10.85,.78,-10.15))
	board("shadow_test")

func more():
	if mode=="perf" or mode=="before":return
	if mode in ["stress","isolated"]:
		await stress()
		return
	if mode=="costs":
		await costs()
		return
	if mode=="film":
		await film()
		return
	if mode=="review":
		await compare()
		return
	if mode=="alpha":
		await transparency()
		return
	if mode=="full":
		await exteriors()
		await walkthrough()
		lab.lighting.set_minutes(810)
		s.lighting()
	await shadow_pair()
	await edges()
	await leaves()
	await faults()
	await interiors()
	await times()
	await route()

func costs():
	s.set_lens(3)
	s.command("stop")
	s.command("stop")
	await wait_frames()
	await wait_frames(160)
	await measure("reference")
	s.set_process(false)
	m.mat.set_shader_parameter("cutaway",false)
	s.plan.clay.set_shader_parameter("following",false)
	m.plants.mat.set_shader_parameter("following",false)
	await measure("no_occlusion")
	s.set_process(true)
	m.mat.set_shader_parameter("use_zones",false)
	await measure("no_zones")
	m.mat.set_shader_parameter("use_zones",true)
	for b in m.cover.batches:b.hide()
	await measure("no_shadow")
	for b in m.cover.batches:b.show()
	await measure("repeat")
	lab.lighting.set_phase(3)
	s.set_lens(2)
	await wait_frames()
	await measure("spill")
	m.mat.set_shader_parameter("use_spill",false)
	await measure("no_spill")
	m.mat.set_shader_parameter("use_spill",true)
	await measure("repeat_spill")

func stress():
	# Identical lens and lighting, isolated beyond the street. Release on teardown.
	var copies:=[]
	s.set_lens(1)
	s.target=Vector3(330.,1.,0.)
	s.orbit=0.
	s.zoom=93./28.
	s.pitch=1.087
	s.frame_view()
	for i in 4:
		var clone=load("res://scenes/dev/architecture/creek/alder.gd").new()
		s.plan.add_child(clone)
		clone.global_position=s.target+Vector3((i%2-.5)*48.,-1.,(i/2-.5)*47.-4.)
		if mode=="stress":clone.reuse_static_geometry(m)
		clone.build()
		copies.append(clone)
		if i==0 or i==3:
			await wait_frames()
			await wait_frames(140)
			await measure("stores"+str(i+1))
			await capture("stores"+str(i+1))
	board("stress")
	for clone in copies:clone.free()

func record(i:int):
	await RenderingServer.frame_post_draw
	var pic:=root.get_texture().get_image()
	pic.convert(Image.FORMAT_RGB8)
	pic.resize(960,540,Image.INTERPOLATE_LANCZOS)
	check(pic.save_jpg(out.path_join("f%04d.jpg"%i),.94)==OK,"film write")
	if i in [7,15,23,36,81,131,158,196,229,254,285,315]:
		pic.resize(576,324,Image.INTERPOLATE_LANCZOS)
		images.append(pic)

func film():
	start()
	await wait_frames()
	var changes:=0
	var was:=false
	for i in 360:
		await physics_frame
		if i==0:Input.action_press("move_forward")
		if i==157:
			Input.action_release("move_forward")
			Input.action_press("move_backward")
		if i==321:Input.action_release("move_backward")
		if i>=154:
			s.zoom=lerpf(1.,.61,smoothstep(154.,287.,i))
			s.orbit=deg_to_rad(31.+29.*smoothstep(277.,356.,i))
		if was!=m.opened:
			changes+=1
			print("CROSS ",i," ",m.to_local(s.player.position))
			was=m.opened
		if i%2==0:await record(i/2)
	print("CROSSES ",changes)
	check(changes==2,"entry and exit once each")
	for i in 120:
		await physics_frame
		s.orbit=deg_to_rad(31.+i*.55)
		s.zoom=.72
		s.player._reset_map_actor_at(Vector3(-32,.01,6.)-Vector3(sin(s.orbit),0,cos(s.orbit))*4.7,.54)
		if i%2==0:await record(180+i/2)
	for i in 180:
		await physics_frame
		if i==0:
			s.set_lens(2)
			s.actor.hide()
		var t:=i/179.
		var p:=Vector3(-18.4-1.6*sin(t*PI),1.77+sin(t*TAU)*.34,12.-25.*t)
		s.view.position=m.to_global(p)
		s.view.look_at(m.to_global(Vector3(-16.98,2.15,9.94-19.94*t)))
		if i%2==0:await record(240+i/2)
	board("replay")
	for i in 3:
		m.cover.mode=i
		m.mat.set_shader_parameter("reveal_mode",i)
		for reveal in [.295,.435]:
			m.set_process(false)
			start()
			m.cover.amount=0.
			m.cover.advance(true,reveal*.46)
			await wait_frames(3)
			var img:=root.get_texture().get_image()
			img.convert(Image.FORMAT_RGB8)
			img.resize(576,324,Image.INTERPOLATE_LANCZOS)
			images.append(img)
	board("modes")
	for i in 60:
		check(m.cover.crosses(Vector3(-6.,0.,13.2+sin(i)*.09)) or i==0,"hysteresis")

func validate_meshes():
	for mesh in [m.unit(false),m.unit(true)]:
		var arr=mesh.surface_get_arrays(0)
		var points:PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
		var normals:PackedVector3Array=arr[Mesh.ARRAY_NORMAL]
		var idx:PackedInt32Array=arr[Mesh.ARRAY_INDEX]
		for i in points.size():
			var u:int=int(arr[Mesh.ARRAY_TEX_UV][i].x)
			for d in 3:
				if d!=u:points[i][d]*=.76
		for j in range(0,idx.size(),3):
			var a:=points[idx[j]]
			var n:Vector3=(points[idx[j+2]]-a).cross(points[idx[j+1]]-a).normalized()
			check(n.dot(normals[idx[j]])>.999,"face winding")

func transparency():
	# Control only. Same opaque casters, extra transparent color-pass copies.
	start()
	await wait_frames()
	var transparent:ShaderMaterial=m.mat.duplicate()
	var shader:=Shader.new()
	shader.code=m.mat.shader.code.replace("void fragment(){","uniform float opacity=1.;\nvoid fragment(){\n ALPHA=opacity;")
	transparent.shader=shader
	for param in ["patterns","joints","irradiance","to_store","night","edge_gain","finish_mode","power"]:
		transparent.set_shader_parameter(param,m.mat.get_shader_parameter(param))
	for b in m.cover.batches:
		var copy:=MultiMeshInstance3D.new()
		m.add_child(copy)
		copy.multimesh=b.multimesh
		copy.material_override=transparent
		copy.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	for opacity in [.79,.36]:
		transparent.set_shader_parameter("opacity",opacity)
		await capture("transparent"+str(images.size()))
	board("alpha")

func compare():
	var original:=out.get_base_dir().get_base_dir().path_join("release")
	var now:=out.get_base_dir().path_join("final")
	for name in ["office","wc","night","play1","closed","staff"]:
		for folder in [original,now]:
			var img:=Image.load_from_file(folder.path_join(name+".webp"))
			check(img!=null,name)
			img.convert(Image.FORMAT_RGB8)
			img.resize(576,324,Image.INTERPOLATE_LANCZOS)
			images.append(img)
		if images.size()==6:board("before_after" if name=="night" else "before_after2")
	for phase in 4:
		lab.lighting.set_phase(phase)
		await eye("loading"+str(phase),Vector3(-10.78,1.67,-6.78),Vector3(-10.81,.48,-10.55))
		await eye("till"+str(phase),Vector3(-2.,1.64,2.52),Vector3(.27,1.,9.58))
	board("daylight")
	lab.lighting.set_minutes(810)
	s.lighting()
	for i in 3:
		s.set_lens(3)
		s.command("stop")
		s.command("stop")
		s.orbit=deg_to_rad([14,121,230][i])
		s.zoom=[.56,.96,1.37][i]
		s.pitch=[.49,.72,1.11][i]
		s.frame_view()
		await capture("yaw"+str(i))
		s.command("pov")
		check(s.eyes,"eyes")
		await wait_frames()
		check(not m.cover.hidden,"roof restored")
		s.command("pov")
		await wait_frames()
		check(m.cover.hidden,"cutaway restored")
	s.set_lens(3)
	s.command("age")
	s.command("leaves")
	s.command("edges")
	s.command("reveal")
	check(m.finish_mode==3 and m.cover.mode==0 and m.plants.variant==2,"cycle")
	s.show_layout(0)
	s.show_layout(3)
	m=s.plan.market
	s.set_lens(1)
	await capture("restore")
	board("rotation")

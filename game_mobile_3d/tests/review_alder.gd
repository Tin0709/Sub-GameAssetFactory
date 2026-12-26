extends SceneTree
## Native, muted ArchitectureLab review. Arguments after -- are a local output directory and mode.
var lab
var s
var out:String
var mode:String
var images:=[]
var fail:=false

func _initialize():
	call_deferred("run")

func check(ok:bool,reason:String):
	if not ok:
		push_error(reason)
		fail=true

func capture(label:String):
	await capture_viewport(label)

func capture_viewport(label:String):
	for i in 4:await process_frame
	await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	if root.use_hdr_2d:img.linear_to_srgb()
	check(img.save_webp(out.path_join(label+".webp"),false,.91)==OK,label)
	img.resize(576,324,Image.INTERPOLATE_LANCZOS)
	images.append(img)

func board(label:String):
	var sheet:=Image.create_empty(1152,324*ceili(images.size()*.5),false,Image.FORMAT_RGB8)
	for i in images.size():sheet.blit_rect(images[i],Rect2i(0,0,576,324),Vector2i(i%2*576,i/2*324))
	sheet.save_webp(out.path_join(label+".webp"),false,.93)
	images.clear()

func bench(label:String):
	var vp:=root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp,true)
	var stats:=[[],[],[],[]]
	var n:=240 if mode=="perf" else 60
	var warm:=45 if mode=="perf" else 16
	for i in n+warm:
		await RenderingServer.frame_post_draw
		if i<warm:continue
		stats[0].append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
		stats[1].append(RenderingServer.viewport_get_measured_render_time_cpu(vp))
		stats[2].append(root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))
		stats[3].append(root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME))
	for series in stats:series.sort()
	print("BENCH ",label," median_gpu_ms=",stats[0][n/2]," p95=",stats[0][ceili(.95*n)-1]," cpu_render_ms=",stats[1][n/2]," draws=",stats[2][n/2]," primitives=",stats[3][n/2])

func eye(id:String,at:Vector3,to:Vector3,show:=false):
	s.set_lens(2)
	s.actor.visible=show
	s.view.fov=63.
	s.view.position=s.plan.market.to_global(at)
	s.view.look_at(s.plan.market.to_global(to))
	await capture(id)

func orbit(id:String,a:float,p:float,width:float,focus:Vector3):
	s.set_lens(1)
	s.actor.show()
	s.orbit=deg_to_rad(a+31)
	s.pitch=deg_to_rad(p)
	s.zoom=width/28.
	s.target=s.plan.market.to_global(focus)
	s.frame_view()
	await capture(id)

func exteriors():
	await orbit("hero",32,23,24,Vector3(0,2.4,4))
	await eye("arrival",Vector3(8,1.68,25),Vector3(-2,3,10),true)
	await orbit("west",-67,24,25,Vector3(0,2,3))
	await orbit("east",81,31,27,Vector3.ZERO)
	await orbit("roof",0,72,29,Vector3(0,3,0))
	await orbit("back",207,24,23,Vector3(0,2,-4))
	board("tour")
	await eye("dock",Vector3(-16,1.64,-16),Vector3(-8,1.7,-10))
	await eye("service",Vector3(16,1.64,-16),Vector3(6,1.6,-10))
	await eye("canopy",Vector3(-14,1.7,14),Vector3(0,1.95,10),true)
	await orbit("district",124,33,99,Vector3(0,3,40))
	board("detail")

func interiors():
	s.command("roof")
	await orbit("plan",0,89,24,Vector3.ZERO)
	await orbit("cut",21,49,28,Vector3.ZERO)
	s.command("roof")
	await eye("checkout",Vector3(-3,1.68,8.4),Vector3(4,1.45,5.1))
	await eye("aisle",Vector3(-2.41,1.63,5.43),Vector3(-2.41,1.3,-3.))
	await eye("fruit",Vector3(-9.56,1.67,4.13),Vector3(-13.5,1.,.63))
	await eye("coolers",Vector3(13.47,1.67,5.42),Vector3(15.4,1.42,.12))
	board("shop")
	await eye("stock",Vector3(-10.5,1.65,-10.1),Vector3(-12.49,1.48,-5.))
	await eye("staff",Vector3(-.81,1.63,-6.79),Vector3(-1.,1.27,-9.14))
	await eye("wc",Vector3(8.08,1.58,-6.95),Vector3(7.86,1.11,-8.71))
	await eye("office",Vector3(4.1,1.59,-6.94),Vector3(3.63,1.16,-8.64))
	await eye("cold",Vector3(14.81,1.59,-6.91),Vector3(14.58,1.47,-9.1))
	await eye("bakery",Vector3(-10.44,1.67,-.61),Vector3(-12.3,1.5,-3.))
	board("rooms")
	await eye("crates",Vector3(-9.,1.63,-14.7),Vector3(-5.,1.03,-11.2))
	await eye("notice",Vector3(12.59,1.6,13.),Vector3(14.55,1.6,10.1))
	await eye("returns",Vector3(9.51,1.64,4.83),Vector3(12.85,1.06,7.03))
	await eye("packing",Vector3(-10.86,1.57,-6.45),Vector3(-13.72,1.36,-4.7))
	await eye("aisle_close",Vector3(-2.34,1.48,2.52),Vector3(-3.26,1.18,.45))
	await eye("hall",Vector3(9.9,1.55,-5.11),Vector3(4.,1.6,-5.82))
	board("corners")

func run():
	var args:=OS.get_cmdline_user_args()
	out=args[0]
	mode=args[1] if args.size()>1 else "all"
	DirAccess.make_dir_recursive_absolute(out)
	lab=load("res://scenes/dev/architecture/ArchitectureLab.tscn").instantiate()
	lab.set_meta("legacy_inspector",true) # Coordinate fixtures for the original inspector.
	root.add_child(lab)
	current_scene=lab
	lab.set_process(false)
	OS.low_processor_usage_mode=false
	Engine.max_fps=60
	await process_frame
	if mode=="base":
		lab.command("home")
		check(lab.home!=null and lab.home.profile==3,"C frame, B furniture")
		lab.get_node("Interface").hide()
		await capture("cottage")
		lab.home.overview(true)
		await capture("inside")
		for stop in [6,7]:
			lab.home.spawn(stop)
			for i in 16:await physics_frame
			await capture("jade"+str(stop))
		board("approved")
		lab.command("back")
		await process_frame
	if mode!="base" and "--alder" in args:
		await process_frame
		check(lab.street!=null,"shortcut")
	if not lab.street:lab.command("street")
	check(lab.lighting.minutes==810,"13:30 launch")
	print("SUN ",lab.lighting.minutes," ",lab.lighting.sun.light_energy," ",lab.lighting.sun.basis.z)
	s=lab.street
	lab.get_node("Interface").hide()
	if mode=="perf":
		for index in [2,3]:
			s.show_layout(index)
			s.set_lens(1)
			s.target=Vector3(-16,2,-20)
			s.orbit=1.13
			s.pitch=.43
			s.zoom=28./float(s.Plans.SIZE[index])
			s.frame_view()
			await bench(str(index)+"-front")
			s.set_lens(3)
			s.player._reset_map_actor_at(Vector3(-12,.02,-5),.15)
			await bench(str(index)+"-jade")
		s.command("stop")
		s.command("stop")
		await bench("inside")
		s.command("stop")
		s.command("pov")
		await bench("eyes")
		lab.command("back")
		print("PERF DONE ",not fail)
		quit(1 if fail else 0)
		return
	if mode=="all":
		s.show_layout(2)
		s.set_lens(1)
		s.target=Vector3(-16,2,-20)
		s.orbit=1.13
		s.pitch=.43
		s.zoom=28./float(s.Plans.SIZE[s.layout])
		s.frame_view()
		await bench("C-front")
		s.set_lens(3)
		await bench("C-jade")
		s.show_layout(3)
	if mode=="base":s.show_layout(2)
	s.set_lens(1)
	s.target=Vector3(-16,2,-20)
	s.orbit=1.13
	s.pitch=.43
	s.zoom=28./float(s.Plans.SIZE[s.layout])
	s.frame_view()
	await capture("lot")
	if mode!="draft":await bench("front")
	s.set_lens(3)
	s.player._reset_map_actor_at(Vector3(-12,.02,-5),.15)
	await capture("walk")
	if mode!="draft":await bench("jade")
	board("matched")
	if mode!="base":
		for id in ["lot","walk"]:
			for prefix in [out.get_base_dir().path_join("approved"),out]:
				var path:String=prefix.path_join(id+".webp")
				if not FileAccess.file_exists(path):continue
				var pic:=Image.load_from_file(path)
				pic.resize(576,324,Image.INTERPOLATE_LANCZOS)
				images.append(pic)
		if images.size()==4:board("compare")
		images.clear()
	if mode!="base":
		await exteriors()
		await interiors()
		await walkthrough()
	lab.command("back")
	print("REVIEW DONE ",not fail)
	quit(1 if fail else 0)

func walkthrough():
	var m=s.plan.market
	s.set_lens(1)
	lab.get_node("Interface").show()
	await capture("ui")
	check(lab.panel.press(lab.panel.targets.pov.get_center()*lab.panel.ratio) and s.eyes,"F button")
	s.command("pov")
	check(lab.panel.targets.has("pov") and lab.panel.targets.has("tab5"),"controls")
	lab.get_node("Interface").hide()
	s.set_lens(0)
	await capture("map")
	s.set_lens(3)
	for i in 3:
		s.command("stop")
		await capture("play"+str(i))
		check(m.opened,"auto roof")
		if mode=="all" and i==1:await bench("inside")
	s.command("pov")
	await capture("eyes")
	if mode=="all":await bench("eyes")
	board("playing")
	s.command("pov")
	for i in 4:
		s.command("stop")
		await capture("play"+str(i+3))
	board("route")
	for i in 4:
		lab.lighting.set_phase(i)
		await orbit("sun"+str(i),22,21,25,Vector3(0,2,4))
	board("time")
	await eye("night",Vector3(-13,1.57,21),Vector3(-1.,3,10),true)
	await eye("late",Vector3(-5.97,1.59,9),Vector3(-2,1.41,2))
	lab.lighting.set_phase(2)
	s.command("age")
	for item in ["wear","greenery","story"]:
		s.command(item)
		check(not m.layers[item].visible,item)
		s.command(item)
	check(m.aged and not m.layers.fresh.visible,"aged")
	await eye("closed",Vector3(-8.8,1.59,14.6),Vector3(-4.,1.57,10.))
	await eye("empty",Vector3(-5.97,1.59,9),Vector3(-2,1.41,2))
	await orbit("autumn",22,21,25,Vector3(0,2,4))
	s.command("age")
	await eye("open",Vector3(-8.8,1.59,14.6),Vector3(-4.,1.57,10.))
	board("season")
	s.set_lens(3)
	s.command("pov")
	print("START ",m.to_local(s.player.position))
	Input.action_press("move_forward")
	for i in 332:await physics_frame
	Input.action_release("move_forward")
	var foot=m.to_local(s.player.position)
	print("WALK ",foot)
	check(foot.z< -5. and foot.z> -10.,"traverse front and stock")
	s.player._reset_map_actor_at(m.to_global(Vector3(-10.8,.01,-14.)),.54)
	s.orbit=deg_to_rad(211.)
	s.frame_view()
	Input.action_press("move_forward")
	for i in 92:await physics_frame
	Input.action_release("move_forward")
	foot=m.to_local(s.player.position)
	print("RECEIVING ",foot)
	check(foot.z> -9.8,"traverse loading bay")
	var space=m.get_world_3d().direct_space_state
	# Capsule clearance for each room, entry and checkout. Probe at knee and shoulder.
	for path in [[-1.12,-5.16,-6.94],[3.84,-5.16,-7.],[7.86,-5.16,-7.31],[14.59,-5.16,-7.64],[10.9,-5.16,-11.1],[8.58,-.45,-5.17],[5.,6.,12.],[-2.32,4.,-2.],[-10.8,-13.,-5.21]]:
		for off in [-.28,.28]:
			for h in [.52,1.49]:
				var from:Vector3=m.to_global(Vector3(path[0]+off,h,path[1]))
				var to:Vector3=m.to_global(Vector3(path[0]+off,h,path[2]))
				var ray:=PhysicsRayQueryParameters3D.create(from,to,1,[s.player.get_rid()])
				check(space.intersect_ray(ray).is_empty(),"clear "+str(path))

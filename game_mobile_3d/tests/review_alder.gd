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
	for i in 76:
		await RenderingServer.frame_post_draw
		if i<16:continue
		stats[0].append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
		stats[1].append(RenderingServer.viewport_get_measured_render_time_cpu(vp))
		stats[2].append(root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))
		stats[3].append(root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME))
	for series in stats:series.sort()
	print("BENCH ",label," median_gpu_ms=",stats[0][30]," p95=",stats[0][56]," cpu_render_ms=",stats[1][30]," draws=",stats[2][30]," primitives=",stats[3][30])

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
	var market=s.plan.market
	market.open_roof(true)
	await orbit("plan",0,89,24,Vector3.ZERO)
	await orbit("cut",21,49,28,Vector3.ZERO)
	market.open_roof(false)
	await eye("checkout",Vector3(-3,1.68,8.4),Vector3(4,1.45,5.1))
	await eye("aisle",Vector3(-2.41,1.63,5.43),Vector3(-2.41,1.3,-3.))
	await eye("fruit",Vector3(-9.56,1.67,4.13),Vector3(-13.5,1.,.63))
	await eye("coolers",Vector3(13.47,1.67,5.42),Vector3(15.4,1.42,.12))
	board("shop")
	await eye("stock",Vector3(-10.5,1.65,-10.1),Vector3(-9.8,1.1,-5.))
	await eye("staff",Vector3(-1.23,1.64,-5.37),Vector3(-1.,1.27,-9.14))
	await eye("wc",Vector3(7.86,1.63,-5.74),Vector3(7.86,1.11,-8.71))
	await eye("office",Vector3(3.86,1.68,-5.88),Vector3(3.63,1.16,-8.64))
	await eye("cold",Vector3(14.63,1.67,-5.64),Vector3(14.58,1.47,-9.1))
	await eye("bakery",Vector3(-10.44,1.67,-.61),Vector3(-12.3,1.5,-3.))
	board("rooms")

func run():
	var args:=OS.get_cmdline_user_args()
	out=args[0]
	mode=args[1] if args.size()>1 else "all"
	DirAccess.make_dir_recursive_absolute(out)
	lab=load("res://scenes/dev/architecture/ArchitectureLab.tscn").instantiate()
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
	lab.command("street")
	s=lab.street
	lab.get_node("Interface").hide()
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
		await exteriors()
		await interiors()
	lab.command("back")
	print("REVIEW DONE ",not fail)
	quit(1 if fail else 0)

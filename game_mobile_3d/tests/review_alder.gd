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
	await bench("front")
	s.set_lens(3)
	s.player._reset_map_actor_at(Vector3(-12,.02,-5),.15)
	await capture("walk")
	await bench("jade")
	board("matched")
	lab.command("back")
	print("REVIEW DONE ",not fail)
	quit(1 if fail else 0)

extends SceneTree
## Read-only review of the street camera. Exercise the real lab and let
## the frame graph warm up after each change, including returning to Studio.
var args=OS.get_cmdline_user_args()
var lab
var faults=[]
var original_aa
func _initialize():
	run.call_deferred()

func check(label,ok):
	if not ok:
		print("LABCHECK mismatch ",label)
		faults.append(label)

func frames(n):
	for i in n:await process_frame
	await RenderingServer.frame_post_draw

func transitions(s,hdr):
	var look=s.street_finish.look
	var clay=s.plan.clay
	s.command("torch")
	await frames(4)
	check("dark",not s.trail_light.visible and look.mist._profile.player_light_weight==0.)
	s.command("torch")
	await frames(4)
	check("lamp on",s.trail_light.visible and look.mist._lantern_grid().size()==592)
	for mode in [1,2,0]:
		s.command("sky_mode")
		await frames(12)
		check("mode",s.street_finish.choice==mode)
		check("live",look.active==(mode!=2))
		check("layers",look.receivers.has(clay)==(mode!=2))
		if mode==2:
			check("rollback",root.use_hdr_2d==hdr and not s.view.compositor and not look.walker.enabled)
		s.pov()
		await frames(10)
		check("eyes",s.eyes and look.receivers.is_empty() and s.view.environment.fog_density>0.)
		s.pov()
		await frames(10)
		check("feet",not s.eyes and look.receivers.has(clay)==(mode!=2))
	for lens in [2,3,1,3,0,3]:
		s.set_lens(lens)
		await frames(10)
		check("swap",look.active==(lens==3))
		check("HDR restored",root.use_hdr_2d==(true if lens==3 else hdr))
	s.command("aged")
	await frames(10)
	check("grid",clay.get_shader_parameter("lamp_power")==0.)
	s.command("fresh")
	await frames(10)
	check("grid return",clay.get_shader_parameter("lamp_power")>.95)

func controls(s,hdr):
	var ui=lab.workbench
	lab.get_node("Interface").show()
	ui.open_section("light")
	OS.low_processor_usage_mode=false
	Engine.max_fps=60
	await frames(8)
	check("lab light menu",ui.sheet and ui.sheet.visible and ui.inspector==null)
	var img=await ui.clean_frame()
	img.save_jpg(args[0].path_join("menu-0000.jpg"),.95)
	ui.action("sky_mode")
	ui.action("torch")
	await frames(8)
	check("menu actions",not s.trail_light.enabled and s.street_finish.choice==1)
	ui.close()
	ui.inspect_furniture()
	await frames(6)
	ui.inspector.switch_mode(true)
	await frames(6)
	check("studio neutral",not s.street_finish.look.active and root.use_hdr_2d==hdr and not s.view.compositor)
	img=await ui.clean_frame()
	img.save_jpg(args[0].path_join("studio-0000.jpg"),.95)
	ui.inspector.leave()
	await frames(12)
	check("resume",s.street_finish.look.active and root.use_hdr_2d and s.street_finish.look.mist.effect.snapshot().ready)

func run():
	lab=preload("../architecture/ArchitectureLab.tscn").instantiate()
	if "interface" in args:
		lab.set_meta("review_dir","user://cp13_lab_test/"+str(OS.get_process_id()))
	else:lab.set_meta("legacy_inspector",true)
	root.add_child(lab)
	lab.set_process(false)
	OS.low_processor_usage_mode=false
	Engine.max_fps=80
	await frames(4)
	var hdr=root.use_hdr_2d
	original_aa=root.msaa_3d
	if lab.workbench:lab.workbench.sticky=false
	lab.command("street")
	var s=lab.street
	lab.get_node("Interface").hide()
	s.set_lens(3)
	if s.street_finish:
		if "no_grade" in args:s.street_finish.look.phase.set_requested(false)
		if "unlit" in args:s.toggle_lamp()
	await frames(18)
	for stop in ["alder","shop","finch","home"]:
		if stop=="shop":s.next_stop(2)
		if stop=="finch":s.command("fuel")
		if stop=="home":s.select_house(0)
		if s.lens!=3:s.set_lens(3)
		await frames(24)
		for minute in ([1260] if "night" in args else [720,1110,1260,0]):
			lab.lighting.set_minutes(minute)
			s.lighting()
			await frames(12)
			if "verify" in args:
				var look=s.street_finish.look
				var row=look.sample(minute)
				check("phase",look.phase.active==(look.phase.phase_weight(look.hour)>0.))
				check("AA",root.msaa_3d==Viewport.MSAA_2X)
				check("shade",look.receivers.has(s.plan.clay) and look.receivers.has(s.plan.country.mat))
				check("mist",look.mist.effect.snapshot().ready and s.view.environment.fog_density==0.)
				check("bloom",not s.view.environment.glow_enabled and look._exposure_effect.failure()=="")
				check("lamp",s.trail_light.visible==row.light[2][4])
				check("sky",s.view.environment.sky.sky_material.get_shader_parameter("center")==row.sky_rgb)
				check("sun",look.Track.read_values(lab.lighting.sun,look.Track.LIGHT)==row.light[0])
				check("lut",s.view.environment.adjustment_color_correction.resource_path==row.lut)
			print("LABCHECK ",stop," ",minute," feet ",s.player.position," fog ",s.view.environment.fog_density," hdr ",root.use_hdr_2d)
			if "shots" in args:
				var file=args[0].path_join("%s-%04d.jpg"%[stop,minute])
				var image=root.get_texture().get_image()
				image.convert(Image.FORMAT_RGBA8)
				if root.use_hdr_2d:image.linear_to_srgb()
				check("save",image.save_jpg(file,.96)==OK)
	if "verify" in args:
		await transitions(s,hdr)
	if lab.workbench:await controls(s,hdr)
	s.set_lens(1)
	await frames(5)
	check("review AA",root.msaa_3d==original_aa)
	check("hdr review",hdr==root.use_hdr_2d)
	check("grade review",s.view.compositor==null)
	lab.command("back")
	await frames(5)
	check("hdr exit",hdr==root.use_hdr_2d)
	check("camera",root.get_camera_3d()==lab.camera)
	print("LABCHECK faults ",faults)
	lab.queue_free()
	await frames(4)
	quit(0 if faults.is_empty() else 1)

extends SceneTree
## Optional local capture. Run with -- <output folder> <user reference image>.
const LAB=preload("res://scenes/dev/architecture/ArchitectureLab.tscn")
var failed:=false
var out:=""
var lab
var letter:="ABC"

func _initialize():
	call_deferred("run")

func check(ok:bool,msg:String):
	if ok:return
	push_error(msg)
	failed=true

func shot(id:String)->Image:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	if root.use_hdr_2d:img.linear_to_srgb()
	check(img.save_webp(out.path_join(id+".webp"),false,.94)==OK,"Save "+id)
	return img

func tile(board:Image,img:Image,x:int,y:int,w:int,h:int):
	img.resize(w,h,Image.INTERPOLATE_LANCZOS)
	board.blit_rect(img,Rect2i(0,0,w,h),Vector2i(x,y))

func run():
	var args:=OS.get_cmdline_user_args()
	var render:=DisplayServer.get_name()!="headless" and args.size()>=2
	var board:=Image.create_empty(1288,729,false,Image.FORMAT_RGB8)
	board.fill(Color("16211f"))
	if render:
		out=args[0]
		DirAccess.make_dir_recursive_absolute(out)
		tile(board,Image.load_from_file(args[1]),0,0,640,360)
	lab=LAB.instantiate()
	lab.set_meta("legacy_inspector",true) # Coordinate fixtures for the original inspector.
	root.add_child(lab)
	current_scene=lab
	await process_frame
	var original=lab.lighting.minutes
	var pos=lab.camera.transform
	if render:
		await RenderingServer.frame_post_draw
		check(lab.panel.press(lab.panel.targets.street.get_center()*lab.panel.ratio),"open button")
	else:lab.command("street")
	var s=lab.street
	s.show_layout(0)
	check(s.player!=null,"Jade")
	if render:
		await shot("ui")
		check(lab.panel.press(lab.panel.targets.lens2.get_center()*lab.panel.ratio) and s.lens==2,"lens button")
	lab.command("hide")
	for i in 3:
		if i:lab.command("layout"+str(i))
		print("PLAN ","ABC"[i]," buildings=",s.plan.buildings," sectors=",s.plan.get_child_count())
		check(s.plan.buildings>=14,"incomplete")
		var row:=Image.create_empty(1288,729,false,Image.FORMAT_RGB8)
		row.fill(Color("16211f"))
		for j in 4:
			lab.command("lens"+str(j))
			for k in 6:await physics_frame
			check(s.view.current and s.lens==j,"camera")
			if j==3:
				check(s.view.basis.is_equal_approx(Basis.looking_at(-Vector3(12,15,16))) and is_equal_approx(s.view.size,14.5),"gameplay")
			if render:
				var img:=await shot(letter[i]+str(j))
				tile(row,img,(j%2)*648,(j/2)*369,640,360)
				if j==1:tile(board,img,((i+1)%2)*648,((i+1)/2)*369,640,360)
		if render:row.save_webp(out.path_join(letter[i]+".webp"),false,.96)
		lab.command("stop")
		for k in 6:await physics_frame
		if render:await shot(letter[i]+"4")
		lab.command("reset")
		if s.player:
			var start=s.player.position
			Input.action_press("move_forward")
			for k in 25:await physics_frame
			Input.action_release("move_forward")
			check(s.player.position.distance_to(start)>.24,"Jade movement "+letter[i])
		lab.command("roof")
		check(not s.plan.roofs[0].visible,"roof")
		lab.command("roof")
	if render:board.save_webp(out.path_join("compare.webp"),false,.96)
	var back:=InputEventKey.new()
	back.keycode=KEY_ESCAPE
	back.pressed=true
	lab._unhandled_input(back)
	await process_frame
	check(lab.street==null and lab.mill.visible and lab.camera.current and lab.camera.transform==pos and lab.lighting.minutes==original and lab.panel.clock.visible,"return to lab")
	back.keycode=KEY_M
	lab._unhandled_input(back)
	for i in 4:lab.command("light")
	if render:
		await process_frame
		await RenderingServer.frame_post_draw
		lab.panel.press(lab.panel.targets.back.get_center()*lab.panel.ratio)
	else:lab.command("back")
	await process_frame
	check(lab.street==null and lab.lighting.minutes==original and lab.camera.current,"re-enter and leave")
	print("MAIN_STREET ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)

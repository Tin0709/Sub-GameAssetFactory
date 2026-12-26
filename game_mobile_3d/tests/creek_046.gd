extends "res://tests/creek_045.gd"
func run():
	out=OS.get_cmdline_user_args()[0]
	print("ARGS",OS.get_cmdline_user_args())
	mode=OS.get_cmdline_user_args()[1]
	DirAccess.make_dir_recursive_absolute(out)
	if mode=="size" and OS.get_cmdline_user_args().size()>2:
		root.borderless=true
		root.size=Vector2i(int(OS.get_cmdline_user_args()[2]),1440)
		await process_frame
	lab=load("res://scenes/dev/architecture/ArchitectureLab.tscn").instantiate()
	lab.set_meta("review_dir",out+"/local")
	root.add_child(lab)
	current_scene=lab
	lab.set_process(false)
	OS.low_processor_usage_mode=false
	u=lab.workbench
	u.sticky=false
	if mode=="views":u.nav.go("item0")
	if mode=="resume":
		check(u.nav.current()=="house2","restore last launch")
		print("RESUME ",u.nav.current())
		quit(int(fail))
		return
	lab.foreground=true
	await wait_frames(10)
	if mode!="views":
		await exercise()
		if mode=="all":check(reached_end,"incomplete tour")
		if lab.street or lab.home:lab.command("back")
		print("FINISH ",out)
		quit(int(fail))
		return
	await capture_viewport("library")
	lab.command("street")
	s=lab.street
	await wait_frames(10)
	await capture_viewport("street")
	s.select_house(2)
	await wait_frames(12)
	await capture_viewport("hawkins")
	s.next_stop(6)
	await wait_frames(40)
	await capture_viewport("room")
	lab.command("back")
	print("FINISH ",out)
	quit(int(fail))

var u
var reached_end:=false
func click_at(pos,which=1):
	var motion=InputEventMouseMotion.new()
	motion.position=pos
	root.push_input(motion,true)
	for down in [true,false]:
		var ev=InputEventMouseButton.new()
		ev.position=pos
		ev.button_index=which
		ev.pressed=down
		root.push_input(ev,true)
	await wait_frames(3)

func click(control):
	if not is_instance_valid(control):
		check(false,"invalid button")
		return
	await click_at(control.get_global_rect().get_center())

func press(code,ctrl=false):
	for state in [true,false]:
		var k=InputEventKey.new()
		k.keycode=code
		k.unicode=code if code<128 else 0
		k.pressed=state
		k.ctrl_pressed=ctrl
		root.push_input(k,true)
	await wait_frames(3)

func validate_ui():
	for node in [u.header,u.tray,u.sheet]:
		if is_instance_valid(node) and node.visible:
			check(root.get_visible_rect().grow(.5).encloses(node.get_global_rect()),"overflow "+str(node.get_global_rect()))
	for node in u.find_children("*","Button",true,false):
		if node.is_visible_in_tree():
			check(node.size.x+.5>=node.get_combined_minimum_size().x,"short "+node.text)
			if u.menu!="" and u.rows.is_ancestor_of(node):check(node.size.x<=u.rows.size.x+.5,"wide "+node.text)

func exercise():
	print("SIZE ",root.size," ",root.get_visible_rect())
	if mode=="size" and OS.get_cmdline_user_args().size()>2:check(root.size.y==1440,"height")
	u.nav.go("house2")
	u.scrub(810)
	s=lab.street
	s.next_stop(6)
	await wait_frames(34)
	validate_ui()
	await capture_viewport("main")
	await click(u.tabs.stage)
	check(u.menu=="stage","stage open")
	await capture_viewport("stage")
	await press(KEY_ESCAPE)
	check(u.menu=="","escape")
	await click(u.tabs.cam)
	await capture_viewport("camera")
	await click_at(Vector2(9,300))
	check(u.menu=="","outside")
	await click(u.tabs.dest)
	check(u.menu=="dest","dest open")
	await capture_viewport("dest")
	check(u.rows.get_child_count()>=u.nav.entries().size(),"catalog blank")
	if u.menu!="dest":return
	var pos=s.player.position
	var zoom=s.zoom
	await click_at(u.scroller.get_global_rect().get_center(),5)
	check(s.zoom==zoom,"scroll bleed")
	for ch in ["H","A","W","K"]:
		await press(ch.unicode_at(0))
	check(u.first_match=="house2" and s.player.position.distance_to(pos)<.01,"search leaked "+str(u.first_match))
	await capture_viewport("search")
	await press(KEY_ENTER)
	check(u.menu=="" and u.nav.current()=="house2","search enter")
	await click(u.tabs.tools)
	validate_ui()
	await capture_viewport("tools")
	u.open_section("visit")
	await capture_viewport("visit")
	validate_ui()
	if mode=="size":return
	u.action("visit6")
	await wait_frames(32)
	var xyz=s.player.global_position
	u.viewpoint("eyes")
	await wait_frames(10)
	u.viewpoint("front")
	u.viewpoint("play")
	await wait_frames(10)
	check(s.player.position.distance_to(xyz)<.04,"moved after camera "+str([s.player.position,xyz]))
	u.open_section("saved")
	u.memo.text="Phòng ngủ tầng hai"
	u.draft=u.memo.text
	await press(KEY_F8)
	await wait_frames(8)
	var paths=u.nav.recent()
	check(paths.size()>0 and FileAccess.file_exists(paths[0].get_base_dir()+"/screenshot.png"),"missing F8")
	if paths.size()>0:
		var shot=s.view.global_transform
		u.navigate("alder")
		u.recall(paths[0])
		await wait_frames(20)
		check(s.view.global_position.distance_to(shot.origin)<.04 and s.view.global_basis.is_equal_approx(shot.basis),"F8 mismatch")
		await capture_viewport("restored")
	await press(KEY_F8)
	await wait_frames(6)
	check(u.note_path!="" and u.section=="saved","new report")
	await capture_viewport("report")
	if u.note_path!="":
		var file=u.note_path
		u.memo.text="Test F8"
		await press(KEY_ENTER)
		check(JSON.parse_string(FileAccess.get_file_as_string(file)).note=="Test F8","new note")
	await press(KEY_H)
	check(u.mode==2,"clean")
	await capture_viewport("clean")
	await press(KEY_H)
	check(u.mode==0,"standard")
	u.focus_mode_set(1)
	await capture_viewport("minimal")
	await click(u.restore_button)
	check(u.mode==0,"minimal exit")
	u.open_section("finish")
	u.action("pin")
	var initial=s.plan.market.finish_mode
	u.action("edges"+str((initial+1)%4))
	u.action("swap")
	check(s.plan.market.finish_mode==initial,"AB")
	u.action("pin")
	u.open_section("debug")
	u.debug_toggle()
	await capture_viewport("debug")
	u.debug_toggle()
	u.close()
	await click_at(u.slider.get_global_rect().get_center())
	check(abs(lab.lighting.minutes-720)<6,"slider")
	u.navigate("finch")
	check(u.nav.lens()=="play" and s.at_finch,"keep walk")
	u.viewpoint("orbit")
	await capture_viewport("finch")
	u.viewpoint("top")
	await capture_viewport("gas_top")
	u.navigate("town")
	await capture_viewport("town")
	u.navigate("item0")
	lab.pick(Vector2(640,360))
	await capture_viewport("uv")
	lab.command("close")
	for id in u.nav.entries():
		u.navigate(id)
		await wait_frames(4)
		check(u.nav.current()==id,"goto "+id+" got "+u.nav.current())
		print("CHECK ",id)
		var start_view=u.nav.snapshot()
		check(u.nav.restore(start_view) and u.nav.current()==id,"initial restore "+id)
		for cam in u.nav.cameras():
			u.viewpoint(cam)
			await wait_frames(2)
			check(u.nav.lens()==cam,"lens "+cam+" at "+id)
		u.open_section("light")
		for group in u.groups():
			u.open_section(group)
			await wait_frames(2)
			validate_ui()
		u.close()
		var state=u.nav.snapshot()
		check(u.nav.restore(JSON.parse_string(JSON.stringify(state))),"restore "+id)
		await wait_frames(4)
		check(u.nav.current()==state.destination,"restore target "+id)
		if lab.home:await capture_viewport("home")
		if id=="set7":await capture_viewport("hearth")
	u.nav.go("house2")
	s=lab.street
	u.open_section("roof")
	u.action("level0")
	check(s.inspect_lower and not s.covered,"ground floor")
	u.action("level1")
	check(not s.inspect_lower and not s.covered,"upper floor")
	await click(u.roof)
	check(s.covered,"roof")
	for pair in [["age","aged"],["age","story"],["age","fresh"],["light","time3"],["light","lamps"],["roof","reveal1"],["leaves","leaves0"],["leaves","leaves2"],["leaves","leaves1"]]:
		u.open_section(pair[0])
		u.action(pair[1])
		await wait_frames(2)
	check(s.plan.market.plants.variant==1 and s.plan.market.cover.mode==1 and not s.plan.market.aged and s.circuit==1 and lab.lighting.minutes==1320,"tools")
	u.open_section("visit")
	u.action("shot0")
	check(s.review.shot==0 and not s.actor.visible,"detail")
	u.open_section("saved")
	u.record(false)
	check(u.nav.recent().size()>=3,"bookmark")
	u.reset_ui()
	u.reset_view()
	u.nav.go("set7")
	u.action("prop5")
	u.action("jade")
	u.action("jade")
	u.open_section("ab")
	u.action("compare")
	await wait_frames(3)
	u.close()
	u.nav.go("cottage")
	u.action("stop1")
	u.viewpoint("eyes")
	check(lab.home.first_person and lab.home.walking,"first person cottage")
	u.viewpoint("orbit")
	u.action("lamps")
	u.action("finish")
	u.nav.go("house2")
	u.sticky=true
	u.remember()
	u.sticky=false
	u.navigate("item0")
	check(u.nav.load_view(u.session_path) and u.nav.current()=="house2","session")
	reached_end=true

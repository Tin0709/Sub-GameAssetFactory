extends "res://tests/creek_048.gd"
func run():
	var args=OS.get_cmdline_user_args()
	mode=args[1]
	base_dir=args[0]
	out=base_dir+"/"+mode
	DirAccess.make_dir_recursive_absolute(out)
	lab=load("res://scenes/dev/architecture/ArchitectureLab.tscn").instantiate()
	lab.set_meta("review_dir",out+"/local" if mode!="restore" else base_dir+"/nav/local")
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
	if not u.inspector:await press(KEY_I)
	panel=u.inspector
	await wait_frames(10)
	var records=panel.catalog.data.reviews.duplicate(true)
	if mode=="restore":
		check(panel.view.solo and panel.browse==2 and panel.query=="pump" and panel.choices.size()==3 and panel.r.uid==panel.choices[-1],"restore")
		await shot47("restore")
	elif mode=="movie":await movie()
	else:await navigate()
	check(records==panel.catalog.data.reviews,"read mutated reviews")
	panel.leave()
	await wait_frames(3)
	print("END ",mode," ",fail)
	quit(int(fail))

func verify(idx):
	check(panel.choices.find(panel.r.uid)==idx,"wrong position "+str(idx))
	check(panel.nxt.disabled==(idx<0 or idx==panel.choices.size()-1),"next")
	check(panel.prev.disabled==(idx<=0),"prev")
	check(panel.counter.text==panel.digits(idx+1)+" / "+panel.digits(panel.choices.size()),"counter")
	check(root.get_visible_rect().grow(1.).encloses(panel.dock.get_global_rect()),"overflow")

func navigate():
	if not panel.view.solo:panel.switch_mode(true)
	panel.set_tab(0)
	panel.set_scope(2)
	panel.change("filter",0)
	panel.find_text("")
	for k in 3:
		panel.change("browse",k)
		await press(KEY_HOME)
		var n=panel.choices.size()
		var actual={}
		for item in panel.catalog.items.values():actual[panel.unique_key(item,k)]=true
		check(n==actual.size(),"scope count")
		verify(0)
		var first_world=panel.view.world
		await click(panel.prev)
		await press(KEY_LEFT)
		verify(0)
		check(is_instance_valid(first_world),"reloaded first")
		await click(panel.nxt)
		verify(1)
		await click(panel.counter)
		check(panel.number.has_focus(),"jump focus")
		panel.number.text=str(n/2+1)
		await press(KEY_HOME)
		verify(1)
		await press(KEY_ENTER)
		verify(n/2)
		await shot47("mid"+str(k))
		await press(KEY_END)
		var last_world=panel.view.world
		await click(panel.nxt)
		await press(KEY_RIGHT)
		verify(n-1)
		check(is_instance_valid(last_world),"reloaded last")
		await click(panel.prev)
		verify(n-2)
		for j in 5:
			var e=InputEventKey.new()
			e.pressed=true
			e.echo=true
			e.keycode=KEY_RIGHT
			panel.handle(e)
		await wait_frames(3)
		verify(n-1)
		print("COVER scope ",k," ",n)
	panel.pick(IDS[0])
	var idx=panel.choices.find(panel.r.uid)
	for version in [0,1,2,1]:
		panel.compare_to(version)
		await wait_frames(3)
		verify(idx)
	panel.set_scope(0)
	check(panel.choices.all(func(id):return panel.catalog.items[id].room==panel.r.room and panel.catalog.items[id].place==panel.r.place),"room")
	panel.set_scope(1)
	check(panel.choices.all(func(id):return panel.catalog.items[id].place=="house0"),"home")
	panel.set_scope(2)
	panel.change("category","bedroom")
	check(panel.choices.all(func(id):return panel.catalog.items[id].category=="bedroom"),"category")
	panel.change("category","")
	panel.change("filter",5)
	await wait_frames(3)
	verify(-1)
	panel.change("filter",4)
	panel.search.grab_focus()
	await press(KEY_Z)
	await press(KEY_Z)
	await press(KEY_Z)
	verify(-1)
	await press(KEY_HOME)
	await press(KEY_RIGHT)
	check(panel.search.has_focus(),"typing lost focus")
	await shot47("empty")
	panel.find_text("creek.phone")
	await wait_frames(3)
	verify(0)
	await shot47("one")
	panel.search.release_focus()
	panel.find_text("pump")
	await press(KEY_END)
	verify(2)
	await shot47("end")

var frame_id=0
func film(n=14):
	await wait_frames(4)
	for j in n:
		if not panel.choices.is_empty():
			panel.view.angle+=.017
			panel.view.orbit()
			panel.align_camera()
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg(out+"/frame%04d.jpg"%frame_id,.9)
		frame_id+=1

func movie():
	if not panel.view.solo:panel.switch_mode(true)
	panel.set_tab(0)
	panel.set_scope(2)
	panel.change("browse",0)
	await press(KEY_HOME)
	await film()
	for j in 3:
		await click(panel.nxt)
		await film(8)
	await click(panel.counter)
	await film(6)
	panel.number.text="42"
	await film(8)
	await press(KEY_ENTER)
	await film()
	await press(KEY_END)
	await film()
	await press(KEY_RIGHT)
	await film(5)
	for k in [1,2]:
		panel.change("browse",k)
		await film()
		await press(KEY_HOME)
		await film()
	panel.search.grab_focus()
	for code in [KEY_P,KEY_U,KEY_M,KEY_P]:
		await press(code)
		await film(4)
	await film()
	await press(KEY_ESCAPE)
	await press(KEY_END)
	await film()
	panel.find_text("creek.phone")
	await film()
	panel.find_text("zzzz")
	await film(9)
	panel.find_text("")
	panel.pick(IDS[0])
	await film(24)

extends "res://tests/creek_046.gd"
var base_dir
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
	if mode.begins_with("ui"):await tour()
	elif mode=="audit":await audit()
	elif mode=="memory":await memory_test()
	elif mode.begins_with("clip"):await clips()
	elif mode=="reload":
		await press(KEY_I)
		var store=u.inspector.catalog
		check(store.data.stars.has("house2/creek.computer/study"),"favorites reload")
		check(store.data.reviews["instance/house2/creek.computer/study"].note.contains("bàn phím"),"notes reload")
		print("RESTORE RELOAD OK")
		u.inspector.leave()
	else:await trial()
	print("END ",mode," ",fail)
	quit(int(fail))

func wheel(pos,idx):
	for down in [true,false]:
		var ev=InputEventMouseButton.new()
		ev.position=pos
		ev.button_index=idx
		ev.pressed=down
		ev.factor=1.
		root.push_input(ev,true)

func percent(values):
	values.sort()
	var r=[]
	for f in [.50,.95,.99]:r.append(snappedf(values[ceili(f*values.size())-1],.001))
	return r

func trial():
	var times=[[],[],[],[],[],[],[]]
	for k in ["dest","tools","stage","cam"]:
		for cycle in (6 if k in ["dest","tools"] else 1):
			var begin=Time.get_ticks_usec()
			u.toggle(k)
			if k=="tools":u.open_section("visit")
			await RenderingServer.frame_post_draw
			times[4].append((Time.get_ticks_usec()-begin)*.001)
			await wait_frames(4)
			var bar=u.scroller.get_v_scroll_bar()
			var limit=roundi(bar.max_value-bar.page)
			var good=0
			var expected=0
			var zoom=s.zoom
			var head=u.rows.get_child(0)
			var pos=u.scroller.get_global_rect().get_center()
			var tick=Time.get_ticks_usec()
			for i in (48 if k in ["dest","tools"] else 8):
				var down=i%24<12
				var start=u.scroller.scroll_vertical
				var hover=InputEventMouseMotion.new()
				hover.position=pos
				root.push_input(hover,true)
				var before=Time.get_ticks_usec()
				wheel(pos,5 if down else 4)
				times[3].append((Time.get_ticks_usec()-before)*.001)
				var moved=u.scroller.scroll_vertical!=start
				if (down and start<limit) or (not down and start>0):
					expected+=1
					if moved:good+=1
				await RenderingServer.frame_post_draw
				times[0].append((Time.get_ticks_usec()-tick)*.001)
				tick=Time.get_ticks_usec()
				times[1].append(RenderingServer.viewport_get_measured_render_time_cpu(vp))
				times[2].append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
				times[6].append((tick-before)*.001)
			print("RESULT ",k," ",cycle," moved ",good,"/",expected," limit ",limit," row stable ",is_instance_valid(head)," zoom ",s.zoom==zoom)
			check(s.zoom==zoom and lab.street==s and u.rows.get_child(0)==head,"scroll changed scene or rows")
			if mode!="before":check(good==expected,"scroll missed")
			begin=Time.get_ticks_usec()
			u.close()
			await RenderingServer.frame_post_draw
			times[5].append((Time.get_ticks_usec()-begin)*.001)
			await wait_frames(3)
	for i in times.size():print("PERF ",["frame","CPU","GPU","dispatch","open","close","to_draw"][i]," ",times[i].size()," ",percent(times[i]))

func shot47(id,n=5):
	await wait_frames(n)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_webp(out+"/"+id+".webp",true,.94)

func tour():
	await shot47("bar")
	await press(KEY_I)
	var ui=u.inspector
	var counts={}
	var details=[]
	for item in ui.catalog.items.values():
		counts[item.place]=counts.get(item.place,0)+1
		details.append(ui.catalog.stats(item))
	u.nav.save_view(out+"/catalog.json",{"items":details})
	print("COVER ",counts," ",ui.catalog.uses.size()," defs")
	await shot47("library",45)
	ui.pick("house2/creek.bed/master")
	ui.set_tab(1)
	await shot47("context",52)
	ui.switch_mode(true)
	await shot47("bed")
	ui.show_section("info")
	await wait_frames(3)
	ui.scroll.scroll_vertical=1000
	await shot47("info")
	for i in range(1,6):
		ui.style(i)
		await shot47("style"+str(i))
	ui.style(0)
	ui.toggle_flag("jade")
	await shot47("jade")
	ui.toggle_flag("jade")
	ui.pick("house2/creek.computer/study")
	await shot47("computer")
	ui.set_tab(2)
	ui.set_target(2)
	ui.rate(2)
	ui.update_entry("note","Ví dụ thử nghiệm · Kiểm tra lại khoảng cách bàn phím.")
	ui.refresh()
	await shot47("review")
	ui.favorite()
	ui.show_section("export")
	await shot47("export")
	await ui.capture()
	print("SAVE ",ui.footer.text)
	await ui.export_zip(2)
	print("ZIP ",ui.footer.text)
	ui.set_tab(1)
	ui.part("Bàn phím")
	await shot47("keyboard")
	ui.part("")
	ui.toggle_flag("axes")
	ui.toggle_flag("grid")
	ui.toggle_flag("perspective")
	await shot47("grid")
	ui.toggle_flag("axes")
	ui.toggle_flag("grid")
	ui.toggle_flag("perspective")
	ui.pick("alder/creek.cooler/5-MILK")
	await shot47("cooler")
	ui.pick("finch/creek.pump/0")
	await shot47("pump")
	ui.pick("house0/creek.mug/lounge")
	await shot47("mug")
	ui.pick("house0/creek.bed/master")
	ui.toggle_flag("collision")
	await shot47("collision")
	ui.toggle_flag("collision")
	ui.switch_mode(false)
	await shot47("room",43)
	ui.toggle_flag("cut_front")
	await shot47("cut")
	ui.leave()
	await shot47("restored",40)

func footprint():
	return [Performance.get_monitor(Performance.OBJECT_NODE_COUNT),Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT),Performance.get_monitor(Performance.MEMORY_STATIC)/1048576.,RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)/1048576.,root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)]

func audit():
	check(root.size.x>=1280,"size")
	await click(u.tabs.dest)
	var selected=u.rows.find_children("*","Button",true,false).filter(func(b):return b.get_meta("chosen",false))[0]
	check(u.scroller.get_global_rect().encloses(selected.get_global_rect()),"selected not visible")
	await press(KEY_UP)
	await press(KEY_ENTER)
	check(u.nav.current()=="house1","arrow selection "+u.nav.current())
	await click(u.tabs.dest)
	u.search.text="sieu"
	u.filter_list("hawKiNs")
	await press(KEY_ENTER)
	check(u.nav.current()=="house2","search")
	for k in u.groups():
		u.open_section(k)
		await wait_frames(3)
		var pos=u.scroller.get_global_rect().get_center()
		var z=s.zoom
		for j in 20:wheel(pos,5)
		for j in 20:wheel(pos,4)
		check(z==s.zoom and u.scroller.scroll_vertical==0,k)
		u.close()
	await press(KEY_I,true)
	u.nav.go("house2")
	s.next_stop(6)
	# Let the upstairs camera settle before comparing exact transforms at 120 Hz.
	await wait_frames(110)
	var old=s.view.global_transform
	var player=s.player.position
	var settings=s.review.settings(s)
	var start=footprint()
	var timings=[]
	var switching=[]
	var frames=[]
	for cycle in 12:
		var begin=Time.get_ticks_usec()
		u.inspect_furniture()
		var ui=u.inspector
		timings.append((Time.get_ticks_usec()-begin)*.001)
		await wait_frames(3)
		if cycle==0:
			check(ui.catalog.items.keys().filter(func(k):return not k.begins_with("house3/") and not k.begins_with("house4/") and k.get_slice("/",0) not in ["house5","house6","house7","house8","house9","house10","house11","house12"]).size()==288,"lost items")
			if s.plan.homes.size()>=8:
				check(ui.catalog.items.keys().filter(func(k):return k.get_slice("/",0) not in ["house5","house6","house7","house8","house9","house10","house11","house12"]).size()==447,"CP06 items")
			if s.plan.homes.size()>=4:
				check(ui.catalog.items.keys().filter(func(k):return not k.begins_with("house4/") and k.get_slice("/",0) not in ["house5","house6","house7","house8","house9","house10","house11","house12"]).size()==397,"CP05 items")
			ui.set_scope(2)
			ui.change("browse",2)
			ui.find_text("giuong ngu")
			check(ui.choices.size()==ui.catalog.uses["creek.bed"].size(),"Vietnamese search")
			ui.find_text("creek.pump")
			check(ui.choices.size()==3,"ID search")
			ui.find_text("")
			# Clearing a global search retains the pump. Return to Hawkins for the floor test.
			ui.pick("house2/creek.sofa/lounge")
			for level in [1,2]:
				ui.floor_to(level)
				await wait_frames(48)
				var uid="house2/creek.bed/master" if level==2 else "house2/creek.sofa/lounge"
				var item=ui.catalog.items[uid]
				var pos=s.view.unproject_position(item.b.to_global(item.center))
				await click_at(pos)
				print("PICK ",ui.r.uid," ",pos)
				check(ui.r.uid==uid,"pick "+uid)
			ui.set_tab(2)
			ui.set_target(2)
			await wait_frames(4)
			var edit=ui.rows.find_children("*","TextEdit",true,false)[0]
			edit.grab_focus()
			await press(KEY_I)
			await press(KEY_H)
			check(u.inspector==ui and ui.dock.visible,"typing leaked")
			await press(KEY_ESCAPE)
			ui.pick("house2/creek.computer/study")
			ui.rate(2)
			ui.update_entry("note","Ghi chú minh họa · Kiểm tra khoảng cách bàn phím.")
			if not ui.r.uid in ui.catalog.data.stars:ui.favorite()
			ui.pick("house0/creek.bed/master")
			ui.set_target(3)
			ui.rate(3)
			ui.update_entry("note","Ví dụ kiểm tra bố trí · Xem lại lối đi cạnh giường.")
			ui.set_target(0)
			ui.update_entry("note","Ghi chú thử riêng cho mẫu giường.")
			ui.switch_mode(true)
			await press(KEY_F8)
			while ui.busy:await process_frame
			for kind in [0,1,2,3]:
				await ui.export_zip(kind)
				print("PACK ",kind," ",ui.footer.text)
			ui.pick("house2/creek.computer/study")
			for part in ui.r.parts:
				ui.part(part)
				await wait_frames(2)
			ui.part("")
			for k in ui.Stage.POSES:ui.pose(k)
			for k in ["axes","grid","perspective","collision"]:ui.toggle_flag(k)
			await wait_frames(3)
			for k in ["axes","grid","perspective","collision"]:ui.toggle_flag(k)
			var last=Time.get_ticks_usec()
			for uid in ui.catalog.items:
				lab.active_until=Time.get_ticks_msec()+300
				begin=Time.get_ticks_usec()
				ui.pick(uid)
				switching.append((Time.get_ticks_usec()-begin)*.001)
				await RenderingServer.frame_post_draw
				frames.append((Time.get_ticks_usec()-last)*.001)
				last=Time.get_ticks_usec()
			print("PERF swap ",switching.size()," ",percent(switching)," frame ",percent(frames))
		else:
			ui.pick("house0/creek.bed/master")
			ui.switch_mode(true)
			await wait_frames(2)
		ui.leave()
		print("RETURN ",cycle," delta ",s.view.global_transform.origin-old.origin," offset ",s.view.h_offset)
		check(s.view.global_transform.is_equal_approx(old) and is_zero_approx(s.view.h_offset),"camera")
		check(s.player.position.is_equal_approx(player) and s.review.settings(s)==settings,"world")
		await wait_frames(5)
		if cycle in [0,1,5,11]:print("MEM ",cycle," ",footprint())
	print("PERF open_ms ",percent(timings)," before ",start)
	lab.set_process(false)
	OS.low_processor_usage_mode=false
	for id in ["alder","finch","house0","house1","house2","house3","house4","row","house5","house6","house7","house8","farm","house9","house10","house11","house12","rural","corn","district","town","pair","layout0","layout2","cottage","item0"]:
		u.nav.go(id)
		await wait_frames(6)
		var state=u.nav.snapshot()
		u.inspect_furniture()
		await wait_frames(3)
		u.inspector.switch_mode(true)
		await wait_frames(3)
		u.inspector.leave()
		await wait_frames(4)
		var end=u.nav.snapshot()
		print("RESTORE ",id," ",end.destination," ",u.nav.v3(state.position).distance_to(u.nav.v3(end.position)))
		check(end.destination==state.destination and state.minutes==end.minutes and u.nav.v3(state.position).distance_to(u.nav.v3(end.position))<.01,"restore "+id)
	lab.command("back")

var take=0
var clip_name=""
var pointer
func record_frames(n):
	for j in n:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg(out+"/"+clip_name+"%04d.jpg"%take,.955)
		take+=1

func move_to(p):
	var event=InputEventMouseMotion.new()
	event.position=p
	event.relative=p-pointer.position
	pointer.position=p
	root.push_input(event,true)

func select_in_world(ui,uid):
	var item=ui.catalog.items[uid]
	var pos=s.view.unproject_position(item.b.to_global(item.center))
	move_to(pos)
	await record_frames(13)
	await click_at(pos)
	check(ui.r.uid==uid,"click "+uid+" got "+ui.r.uid)
	await record_frames(23)

func clips():
	lab.set_process(false)
	OS.low_processor_usage_mode=false
	Engine.max_fps=60
	pointer=Polygon2D.new()
	pointer.polygon=PackedVector2Array([Vector2.ZERO,Vector2(2,20),Vector2(7,14),Vector2(13,22),Vector2(16,20),Vector2(11,11),Vector2(19,10)])
	pointer.color=Color("ffe690")
	lab.get_node("Interface").add_child(pointer)
	clip_name="scroll"
	move_to(u.tabs.dest.get_global_rect().get_center())
	await record_frames(15)
	await click(u.tabs.dest)
	var p=u.scroller.get_global_rect().get_center()
	move_to(p)
	await record_frames(17)
	for i in 38:
		wheel(p,5 if i<19 else 4)
		await record_frames(3)
	await record_frames(12)
	await press(KEY_ESCAPE)
	u.open_section("visit")
	p=u.scroller.get_global_rect().get_center()
	move_to(p)
	await record_frames(14)
	for i in 30:
		wheel(p,5 if i<15 else 4)
		await record_frames(3)
	await press(KEY_ESCAPE)
	await record_frames(12)
	clip_name="select"
	take=0
	var open=u.header.find_children("*","Button",true,false).filter(func(b):return b.text=="Nội thất")[0]
	move_to(open.get_global_rect().get_center())
	await record_frames(16)
	await click(open)
	var ui=u.inspector
	await record_frames(33)
	await select_in_world(ui,"house2/creek.sofa/lounge")
	await select_in_world(ui,"house2/creek.plate/seat-b")
	ui.set_tab(1)
	await record_frames(10)
	var level=ui.rows.find_children("*","Button",true,false).filter(func(b):return b.text=="Tầng 2")[0]
	move_to(level.get_global_rect().get_center())
	await record_frames(9)
	await click(level)
	await record_frames(35)
	await select_in_world(ui,"house2/creek.bed/master")
	await press(KEY_R)
	pointer.hide()
	await record_frames(38)
	clip_name="orbit"
	take=0
	ui.switch_mode(true)
	await record_frames(18)
	for i in 180:
		ui.view.angle=.56+i*TAU/180.
		ui.view.tilt=.48+sin(i*TAU/180.)*.23
		ui.view.orbit()
		await record_frames(1)
	ui.toggle_flag("jade")
	await record_frames(38)
	ui.toggle_flag("jade")
	ui.pick("house2/creek.computer/study")
	ui.show_section("display")
	await record_frames(38)
	for i in [3,4,5,0]:
		ui.style(i)
		await record_frames(27)
	ui.leave()

func memory_test():
	lab.set_process(false)
	OS.low_processor_usage_mode=false
	Engine.max_fps=120
	for k in 5:
		for i in 21:
			if k==0:u.toggle("dest")
			if k==1:
				var reg=preload("res://scenes/dev/architecture/furniture_catalog.gd").new()
				reg.setup(u.nav,s)
			if k>=2:u.inspect_furniture()
			if k>=3:u.inspector.switch_mode(true)
			if k==4:
				for n in 4:u.inspector.step(1)
			await wait_frames(2)
			if k==0:u.close()
			if k>=2:u.inspector.leave()
			await wait_frames(3)
			if i in [0,10,20]:print("MEM ",k," ",i," ",footprint()," ",Performance.get_monitor(Performance.OBJECT_COUNT))

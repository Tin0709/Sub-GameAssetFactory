extends "res://tests/creek_046.gd"
var base_dir
func run():
	var args=OS.get_cmdline_user_args()
	mode=args[1]
	base_dir=args[0]
	out=base_dir+"/"+mode
	DirAccess.make_dir_recursive_absolute(out)
	lab=load("res://scenes/dev/architecture/ArchitectureLab.tscn").instantiate()
	lab.set_meta("review_dir",out+"/local")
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
	await trial()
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

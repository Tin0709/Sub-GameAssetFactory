extends SceneTree
## CP13 actual navigation, overhead cutaway, upper platform and suite.
func _initialize():
	run.call_deferred()

func photo(name):
	for f in 26:await process_frame
	if DisplayServer.get_name()=="headless":return
	# ArchitectureLab can skip unchanged frames while in the background.
	# Request a native draw after each settled view, even with low-power mode.
	RenderingServer.force_draw(false)
	var path=OS.get_cmdline_user_args()[0].path_join(name+".jpg")
	assert(root.get_texture().get_image().save_jpg(path,.944)==OK)

func run():
	change_scene_to_file("res://scenes/dev/architecture/ArchitectureLab.tscn")
	await scene_changed
	for i in 5:await process_frame
	var b=current_scene.workbench
	b.nav.directory="user://cp13_isolated_test/lot_inspector"
	b.toggle("stage")
	b.browse_valley()
	await photo("station_list")
	var fail=0
	for id in ["SV-A","SV-B","SV-W","SV-T","Mill-M"]:
		b.navigate("cp12:"+id)
		await process_frame
		var s=current_scene.street
		var h=s.home()
		if not h or h.address!=id:
			print("BLOCKED ",id," not in registry")
			fail+=1
			continue
		for cam in ["front","back","orbit","top"]:
			b.nav.orient(cam)
			await photo(id+"_"+cam)
		s.focus_level(0)
		await photo(id+"_low")
		if id=="SV-T":
			s.focus_level(1)
			await photo(id+"_high")
		var walked=0
		for j in h.stops.size():
			s.next_stop(j)
			for f in 18:await physics_frame
			var at=h.to_local(s.player.position)
			var ref=h.stops[j]
			var dest=Vector3(ref[1],ref[3] if ref.size()>3 else 0.,ref[2])
			if at.distance_to(dest)>.33:
				fail+=1
				print("BLOCKED ",id," ",j," ",at," expected ",dest)
			walked+=1
			if j==0 or j==6 or (id=="Mill-M" and j==8):
				await photo(id+"_jade"+str(j))
		print("CP12 LAB ",id," positions ",walked," furniture ",h.furniture_rows.size()," failed ",fail)
	print("CP12 LAB done ",fail)
	quit(int(fail!=0))

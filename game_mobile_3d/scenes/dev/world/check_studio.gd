extends SceneTree
## --script res://scenes/dev/world/check_studio.gd -- <output> <address> <definition> ...
## Use the actual Inspector and a sandboxed history, never write approval data.
func _initialize():
	check.call_deferred()

func check():
	var args=OS.get_cmdline_user_args()
	if DisplayServer.get_name()=="headless" or args.size()<3:
		quit(2)
		return
	change_scene_to_file("res://scenes/dev/architecture/ArchitectureLab.tscn")
	await scene_changed
	for i in 5:await process_frame
	var bench=current_scene.workbench
	bench.nav.directory="user://cp12_isolated_test/lot_inspector"
	bench.toggle("stage")
	bench.browse_homes()
	var place="cp12:"+args[1]
	bench.navigate(place)
	for i in 4:await process_frame
	bench.inspect_furniture()
	for i in 4:await process_frame
	var inspector=bench.inspector
	var views=0
	for key in args.slice(2):
		var choices=inspector.catalog.items.keys().filter(func(id):return id.begins_with(place+"/creek."+key+"/"))
		if choices.is_empty():
			printerr("Unknown studio item ",place," ",key)
			quit(1)
			return
		inspector.pick(choices[0])
		if not inspector.view.solo:inspector.switch_mode(true)
		assert(inspector.r.uid==choices[0] and inspector.view.cam.current)
		for style in [0,1,2,3,4,5,6,7]:
			inspector.style(style if style<6 else 0)
			inspector.pose("Sau" if style==6 else "Góc ¾")
			if style==7:inspector.toggle_flag("jade")
			if inspector.dock.visible:inspector.hide_ui()
			for j in 5:await RenderingServer.frame_post_draw
			var img=root.get_texture().get_image()
			assert(img.save_jpg(args[0]+"/"+args[1]+"-"+key+"-"+str(style)+".jpg",.95)==OK)
			if style==7:inspector.toggle_flag("jade")
			views+=1
	inspector.leave()
	for i in 3:await process_frame
	assert(bench.nav.current()==place)
	print("STUDIO ",place," views ",views)
	quit()

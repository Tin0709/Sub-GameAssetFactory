extends SceneTree
## Isolated native snapshots of CP12 door artwork in ArchitectureLab's
## Furniture Inspector. No dependency on saved player reviews.
func _initialize():
	run.call_deferred()

func wait_for(n):
	for i in n:await process_frame

func run():
	var args=OS.get_cmdline_user_args()
	var out=args[0]
	var plan=preload("kitchen_life.gd").NOTES
	var kind=preload("../architecture/creek/living.gd").new()
	var standard=[kind.fridge_door(0),kind.fridge_door(1)]
	if not kind.solid.get_parent():kind.solid.free()
	kind.free()
	if standard!=[38,39]:
		printerr("Original kitchen changed")
		quit(1)
		return
	var kinds={}
	for id in preload("homestead.gd").LOTS:
		if not plan.has(id) or plan[id][0] not in [38,102,103,104] or plan[id][1] not in [39,105,106,107]:
			printerr("Missing door for ",id)
			quit(1)
			return
		kinds[str(plan[id])]=true
	print("Enamel ",plan.size()," addresses ",kinds.size()," pairs")
	if DisplayServer.get_name()=="headless":
		quit()
		return
	change_scene_to_file("res://scenes/dev/architecture/ArchitectureLab.tscn")
	await scene_changed
	await wait_for(6)
	var bench=current_scene.workbench
	bench.nav.directory="user://cp13_isolated_test/doors"
	bench.toggle("stage")
	bench.browse_homes()
	root.canvas_cull_mask=0
	var tables="sitting" in args
	var sets={"Mill-1":"checkers","Elm-2":"movie_night","Laurel-2":"patch_basket"}
	for key in (sets.keys() if tables else ["Mill-1","Mill-0","Ridge-0"]):
		var id="cp12:"+key
		bench.navigate(id)
		await wait_for(4)
		bench.inspect_furniture()
		await wait_for(4)
		var panel=bench.inspector
		var uid=(id+"/creek."+sets[key]+"/lounge") if tables else id+"/creek.fridge/kitchen"
		var item=panel.catalog.items.get(uid)
		if item==null or (not tables and item.variant!="base"):
			printerr("Unstable furniture key ",uid)
			quit(1)
			return
		var view=panel.view
		view.solo=true
		view.tint_selection=false
		for m in ([0,2,3,4] if tables or key=="Mill-1" else [0]):
			view.mode=m
			view.select(item)
			view.angle=.23
			view.tilt=.92 if tables else .195
			view.factor=.89
			view.orbit()
			view.cam.h_offset=0.
			await wait_for(12)
			await RenderingServer.frame_post_draw
			var image=preload("review_color.gd").capture(root)
			if image.save_jpg(out+"/"+key+"-"+str(m)+".jpg",.96)!=OK:
				quit(1)
				return
			print("Lab item ",uid," ",m," ",root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)," draws ",root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)," primitives")
		panel.leave()
		await wait_for(4)
	quit()

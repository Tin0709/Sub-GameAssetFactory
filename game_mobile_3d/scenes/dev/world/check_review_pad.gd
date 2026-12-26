extends SceneTree
## The shipping world uses its own layout. Check the actual isolated Lab plot,
## including props and story solids, against pavement and the Lab's invisible walls.
const H=preload("homestead.gd")
func _initialize():
	run.call_deferred()
func run():
	change_scene_to_file("res://scenes/dev/architecture/ArchitectureLab.tscn")
	await scene_changed
	for i in 4:await process_frame
	var bench=current_scene.workbench
	bench.nav.directory="user://cp12_isolated_test/lot_inspector"
	bench.toggle("stage")
	bench.browse_homes()
	var failed=[]
	var checked=0
	var whole=AABB()
	var rects=[]
	for id in H.LOTS.keys()+H.CIVIC.keys():
		bench.navigate("cp12:"+id)
		await process_frame
		var street=current_scene.street
		var b=street.home()
		if rects.is_empty():
			for barrier in street.plan.solid.get_children():
				var a=barrier.global_transform*AABB(-barrier.shape.size*.5,barrier.shape.size)
				if a.end.y>.095:rects.append(a)
		var lot=AABB()
		var message=""
		for shape in b.solid.get_children():
			var a=shape.global_transform*AABB(-shape.shape.size*.5,shape.shape.size)
			checked+=1
			lot=lot.merge(a) if lot.has_volume() else a
			if a.end.x> -78.68:message="sidewalk"
			if a.position.z<30.2:message="Mill Road"
			for other in rects:
				if a.grow(.29).intersects(other):message="barrier "+str(other.get_center())
		whole=whole.merge(lot) if whole.has_volume() else lot
		if message!="":failed.append([id,message])
		if DisplayServer.get_name()!="headless" and id in ["Six-W","Park-S","Mill-Y"]:
			bench.nav.orient("top")
			for j in 5:await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg(OS.get_cmdline_user_args()[0]+"/"+id+"-pad.jpg",.9)
	print("REVIEW ",checked," solid bounds ",whole," conflicts ",failed.size()," ",failed.slice(0,12))
	quit(int(not failed.is_empty()))

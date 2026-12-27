extends SceneTree
## Use the rendered transforms. Dummy MultiMesh data cannot validate screen edges.
const Home=preload("homestead.gd")
func _initialize():
	test.call_deferred()

func test():
	if DisplayServer.get_name()=="headless":quit(2);return
	if "narrow" in OS.get_cmdline_user_args():
		root.content_scale_size=Vector2i(960,720)
	change_scene_to_file("res://scenes/dev/architecture/ArchitectureLab.tscn")
	await scene_changed
	for i in 4:await process_frame
	var bench=current_scene.workbench
	var route=bench.nav
	route.directory="user://cp12_isolated_test/lot_inspector"
	bench.toggle("stage")
	bench.browse_homes()
	var views=0
	var failed=0
	var worst=Vector2.ONE
	for id in Home.LOTS.keys()+Home.CIVIC.keys():
		bench.navigate("cp12:"+id)
		await process_frame
		var street=current_scene.street
		var b=street.home()
		for lens in ["orbit","top","front","back"]:
			route.orient(lens)
			await process_frame
			var cam=street.view
			var size=root.get_visible_rect().size
			var margin=Vector2.ONE
			if lens in ["front","back"]:
				assert(cam.position.distance_to(b.position)<35.)
			for layer in Home.SHELL_GROUPS:
				if not b.layers.has(layer):continue
				for node in b.layers[layer].get_children():
					if not node is MultiMeshInstance3D:continue
					var mm=node.multimesh
					var box=mm.mesh.get_aabb()
					var eye=cam.global_transform.affine_inverse()*node.global_transform
					for j in mm.instance_count:
						var clip=(eye*mm.get_instance_transform(j))*box
						var distance=Vector2(maxf(absf(clip.position.x),absf(clip.end.x)),maxf(absf(clip.position.y),absf(clip.end.y)))
						margin=margin.min(Vector2(.5,.5)-distance*Vector2(1./size.aspect(),1.)/cam.size)
			worst=worst.min(margin)
			if margin.y<.126 or margin.x<.063:
				print("CLIP ",id," ",lens," ",margin)
				failed+=1
			if id in ["Pond-F","Mill-Y","Park-S","Mill-G","Six-W","Farm-S","Farm-G","Park-L","Ridge-4","Oak-4"] and (lens=="orbit" or id in ["Park-S","Six-W"]):
				await RenderingServer.frame_post_draw
				preload("review_color.gd").capture(root).save_jpg(OS.get_cmdline_user_args()[0]+"/"+id+"-"+lens+".jpg",.92)
			views+=1
	print("FRAMING ",root.get_visible_rect().size," ",views," worst margins ",worst," failed ",failed)
	quit(int(failed>0))

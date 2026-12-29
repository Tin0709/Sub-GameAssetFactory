extends SceneTree
## Run with --rendering-method mobile --resolution 640x360 --fixed-fps 60
## and user argument frozen_clouds. Isolate the cast shadows from visible leaves.
func _initialize():run.call_deferred()
func run():
	var w=load("res://scenes/dev/world/World.tscn").instantiate()
	root.add_child(w)
	current_scene=w
	for i in 20:await process_frame
	w.set_camera(0)
	w.get_node("Interface").hide()
	if not RenderingServer.get_rendering_device() or not w.valley.flora.viewer or not w.look.active:
		push_error("Needs Mobile rendering and the local Creek tree assets")
		quit(1)
		return
	var faults=0
	for point in [Vector2(-426,-514),Vector2(31,28.83),Vector2(-188,-408)]:
		w.teleport(point.x,point.y)
		w.street.zoom=1.14
		for i in 68:await process_frame
		Engine.time_scale=0.
		var mats=[w.valley.flora.canopy_mat,w.valley.flora.viewer.forest.canopy,w.valley.flora.viewer.oaks.canopy]
		var nodes=[]
		var originals=[]
		for obj in w.find_children("*","MultiMeshInstance3D",true,false):
			if not obj.visible or not obj.multimesh or not obj.multimesh.mesh or obj.cast_shadow==0:continue
			var mat=obj.material_override
			if not mat and obj.multimesh.mesh.get_surface_count()>0:mat=obj.multimesh.mesh.surface_get_material(0)
			if mat in mats:
				nodes.append(obj)
				originals.append(obj.cast_shadow)
		for hour in [420,720,990,1170,1320]:
			w.set_hour(hour)
			var shots=[]
			# Both shadow-only views must agree. Removing the casters
			# entirely must change the image or the sample is inconclusive.
			for mode in [0,1,2]:
				for obj in nodes:
					obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if mode<2 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					obj.visible=mode<2
				for mat in mats:mat.set_shader_parameter("crown_clearance",float(mode!=0))
				for i in 7:await RenderingServer.frame_post_draw
				var im=preload("res://scenes/dev/world/review_color.gd").capture(root)
				im.convert(Image.FORMAT_RGB8)
				shots.append(im)
			var equal=shots[0].get_data()==shots[1].get_data()
			var control=shots[0].compute_image_metrics(shots[2],false).mean
			print("PROOF ",point," ",hour," ",nodes.size()," equal ",equal," control ",control)
			if not equal or control<.01:faults+=1
		for i in nodes.size():
			nodes[i].visible=true
			nodes[i].cast_shadow=originals[i]
		Engine.time_scale=1.
	print("PROOF faults ",faults)
	quit(int(faults>0))

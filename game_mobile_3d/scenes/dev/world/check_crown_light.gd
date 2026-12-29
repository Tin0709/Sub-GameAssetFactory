extends SceneTree
## Mobile renderer. Compare frozen cutaway pairs after rotating the gameplay camera.
const Review=preload("review_color.gd")
func _initialize():run.call_deferred()

func run():
	var args=OS.get_cmdline_user_args()
	if args.size()!=1 or not DirAccess.dir_exists_absolute(args[0]) or not RenderingServer.get_rendering_device():
		push_error("Pass an existing review folder after -- and use a graphics device")
		quit(1)
		return
	var failures=0
	var w=preload("World.tscn").instantiate()
	root.add_child(w)
	current_scene=w
	for i in 20:await process_frame
	w.set_camera(0)
	w.get_node("Interface").hide()
	w.teleport(-426,-514)
	w.street.zoom=1.
	for i in 45:await process_frame
	var flora=w.valley.flora
	var board=Image.create(1200,1680,false,Image.FORMAT_RGB8)
	var start=w.street.orbit
	for j in 20:
		var angle=j%4
		var hour=[420,720,990,1170,1320][j/4]
		w.set_hour(hour)
		w.street.orbit=start+angle*PI*.5
		for i in 18:await process_frame
		w.process_mode=Node.PROCESS_MODE_DISABLED
		Engine.time_scale=0.
		var ref:PackedByteArray
		var pos=w.street.player.showcase_display_position()
		var mid=w.camera.unproject_position(pos+Vector3.UP*.86)/root.get_visible_rect().size
		for side in [-1,0,1]:
			var anchor=pos if side==1 else pos+Vector3.DOWN*100.
			for mat in [flora.canopy_mat,flora.mat]:mat.set_shader_parameter("hero",anchor)
			if flora.viewer:flora.viewer.sync_camera(anchor,true,Vector3.ZERO)
			for k in 4:await RenderingServer.frame_post_draw
			var img=Review.capture(root)
			img.convert(Image.FORMAT_RGB8)
			var pixels=img.get_data()
			if side>=0:
				var outside=0
				var peak=0
				var inside=0
				var r=4.5*img.get_height()/w.camera.size
				for y in img.get_height():
					for x in img.get_width():
						var i=3*(y*img.get_width()+x)+1
						if absi(pixels[i]-ref[i])<6 and absi(pixels[i-1]-ref[i-1])<6 and absi(pixels[i+1]-ref[i+1])<6:continue
						if Vector2(x,y).distance_squared_to(mid*Vector2(img.get_size()))>r*r:
							outside+=1
							for c in range(i-1,i+2):peak=maxi(peak,absi(pixels[c]-ref[c]))
							if outside<4:print("SPILL ",x," ",y," ",pixels.slice(i-1,i+2)," ",ref.slice(i-1,i+2))
						else:inside+=1
				# Bound visible spill including bloom. A/A must be stationary.
				# Report isolated low-amplitude post-process deltas, fail
				# coherent changes or any high-contrast outlier.
				if side==0:
					if inside+outside>0:failures+=1
				elif outside>1 or peak>=12 or inside==0:failures+=1
				print("WINDOW ",angle," minute ",hour," side ",side," inner ",inside," outer ",outside," peak ",peak," radius ",r)
			ref=pixels
			if side<0:continue
			if side:
				var origin=Vector2i(mid*Vector2(img.get_size()))-Vector2i(150,168)
				board.blit_rect(img,Rect2i(origin,Vector2i(300,336)),Vector2i(angle*300,(j/4)*336))
		Engine.time_scale=1.
		w.process_mode=Node.PROCESS_MODE_INHERIT
	if board.save_jpg(args[0].path_join("crown_angles.jpg"),.95)!=OK:failures+=1
	print("CROWN failures ",failures)
	quit(int(failures>0))

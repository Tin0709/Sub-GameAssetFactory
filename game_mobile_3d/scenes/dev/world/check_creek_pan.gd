extends SceneTree
## Mobile renderer, --resolution 640x360 --fixed-fps 60 --script res://scenes/dev/world/check_creek_pan.gd -- frozen_clouds
## Compare aligned luminance in final display space. Includes all shading and
## coverage changes. These are diagnostics, not a device performance score.
func _initialize():
	run.call_deferred()

func run():
	var w=preload("World.tscn").instantiate()
	root.add_child(w)
	current_scene=w
	for i in 20:await process_frame
	w.set_camera(0)
	w.get_node("Interface").hide()
	w.set_hour(720)
	var original=root.msaa_3d
	for p in [Vector2(-426,-514),Vector2(-188,-408),Vector2(617,422)]:
		w.teleport(p.x,p.y)
		w.street.zoom=1.43
		for i in 50:await process_frame
		w.manual=true
		Engine.time_scale=0.
		var c:Camera3D=w.camera
		var origin=c.global_position
		var size=root.get_texture().get_image().get_size()
		var step_px=root.get_visible_rect().size.x/size.x
		var pixel=c.project_position(Vector2(step_px,0),5.)-c.project_position(Vector2.ZERO,5.)
		for aa in [Viewport.MSAA_4X,Viewport.MSAA_2X]:
			root.msaa_3d=aa
			for mat in w.valley.flora.viewer._plants:
				if mat.shader.code.contains("#define GAF_GRASS_GRAZING"):
					mat.set_shader_parameter("grass_samples",0. if "raw_coverage" in OS.get_cmdline_user_args() else float(1<<aa))
			for j in 6:await RenderingServer.frame_post_draw
			# A hard alpha cutoff can score well on integral pans but crawl
			# at low speed. Also measure midpoint error over a full pixel.
			for stride in [.5,1.,2.]:
				var older=PackedByteArray()
				var prev=PackedByteArray()
				var high=0
				var total=0
				for i in 13:
					c.global_position=origin+pixel*i*stride
					for j in 3:await RenderingServer.frame_post_draw
					var im=preload("review_color.gd").capture(root)
					if im.get_size()!=size or size.x<64 or size.y<64:
						push_error("Unexpected test viewport")
						quit(1)
						return
					im.convert(Image.FORMAT_L8)
					var now=im.get_data()
					if (stride>=1. and i>0) or (stride<1. and i>=2 and i%2==0):
						for y in range(12,size.y-12):
							for x in range(12,size.x-12):
								var n=y*size.x+x
								var delta=absi(now[n]-prev[n+int(stride)])
								if stride<1.:
									delta=absi(now[n]+older[n]-2*prev[n])>>1
								total+=delta
								if delta>15:high+=1
					older=prev
					prev=now
				print("MIDPOINT " if stride<1. else "PAN ",p," ",size," samples ",1<<aa," stride ",stride," sum ",total," over15 ",high)
		c.global_position=origin
		root.msaa_3d=original
		w.manual=false
		Engine.time_scale=1.
	quit()

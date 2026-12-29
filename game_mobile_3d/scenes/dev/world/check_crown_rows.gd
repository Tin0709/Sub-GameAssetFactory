extends SceneTree
## Isolate vertical follow lag from wind, animation and player translation.
## Run on Mobile with --resolution 960x540 --fixed-fps 60.
const Review=preload("review_color.gd")
func _initialize():run.call_deferred()

func run():
	if not RenderingServer.get_rendering_device():
		quit(1)
		return
	var w=preload("World.tscn").instantiate()
	root.add_child(w)
	current_scene=w
	for i in 25:await process_frame
	w.get_node("Interface").hide()
	var failures=0
	for j in 2:
		w.teleport(-426,-514)
		w.street.zoom=[.78,1.22][j]
		w.street.pitch=[.61,.82][j]
		w.set_hour(720)
		for i in 48:await process_frame
		Engine.time_scale=0.
		var viewer=w.valley.flora.viewer
		if not viewer or not viewer.pine_ok or not w.look.active:
			push_error("Requires local Creek canopy assets and gameplay lighting")
			quit(1)
			return
		var y=w.street.cam_y
		var c=w.camera
		var size=Vector2(Review.capture(root).get_size())
		var step=c.size/size.y/c.global_basis.y.y
		var ref=c.unproject_position(w.street.player.position)
		var origin=Vector2i(size*.5)-Vector2i(120,160)
		var baseline:PackedByteArray
		var peak=0
		for shift in [0,2,4,6,8,10]:
			w.street.cam_y=y+step*shift
			for i in 4:await RenderingServer.frame_post_draw
			var diff=(c.unproject_position(w.street.player.position)-ref)*size/root.get_visible_rect().size
			if diff.distance_to(Vector2(0,shift))>.01:failures+=1
			var img=Review.capture(root)
			img.convert(Image.FORMAT_RGB8)
			var roi=Rect2i(origin+Vector2i(0,shift),Vector2i(240,280))
			if not Rect2i(Vector2i.ZERO,img.get_size()).encloses(roi):
				quit(1)
				return
			var pixels=img.get_region(roi).get_data()
			if shift==0:
				baseline=pixels
				continue
			var changed=0
			for k in range(0,pixels.size(),3):
				for ch in 3:
					if absi(pixels[k+ch]-baseline[k+ch])>16:
						changed+=1
						break
			peak=maxi(peak,changed)
		Engine.time_scale=1.
		print("CROWN ROWS ",j," peak ",peak," / 67200")
		# Allow isolated edge and post-process differences below 0.75%.
		if peak>504:failures+=1
	quit(int(failures>0))

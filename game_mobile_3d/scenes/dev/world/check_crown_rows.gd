extends SceneTree
## Isolate vertical follow lag and lateral pans from wind, animation and player translation.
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
		var home=c.global_position
		var peak=0
		var pan_peak=0
		var previous:PackedByteArray
		var drift=0
		var shadows=w.lighting.sun.shadow_enabled
		var mode=w.process_mode
		# Preserve the original vertical sweep. Start a fresh baseline
		# without sun shadows to isolate mask motion from shadow sampling.
		for index in range(-6,9):
			var pan=index>=0
			var offset=Vector2i(-index,-roundi(.75*index)) if pan else Vector2i(0,(index+6)*2)
			if not pan:
				w.street.cam_y=y+step*offset.y
			else:
				# Freeze follow and translate the orthographic eye by whole
				# pixels. Include odd shifts to catch repeating dither masks.
				w.process_mode=Node.PROCESS_MODE_DISABLED
				w.lighting.sun.shadow_enabled=false
				c.global_position=home+(c.global_basis.y*offset.y-c.global_basis.x*offset.x)*c.size/size.y
			for i in 4:await RenderingServer.frame_post_draw
			var diff=(c.unproject_position(w.street.player.position)-ref)*size/root.get_visible_rect().size
			if diff.distance_to(Vector2(offset))>.01:failures+=1
			var img=Review.capture(root)
			img.convert(Image.FORMAT_RGB8)
			var roi=Rect2i(origin+offset,Vector2i(240,280))
			if not Rect2i(Vector2i.ZERO,img.get_size()).encloses(roi):
				quit(1)
				return
			var pixels=img.get_region(roi).get_data()
			if offset==Vector2i.ZERO:
				baseline=pixels
				previous=pixels
				continue
			if pan:
				pan_peak=maxi(pan_peak,changed_pixels(previous,pixels))
				drift=maxi(drift,changed_pixels(baseline,pixels))
				previous=pixels
			else:
				peak=maxi(peak,changed_pixels(baseline,pixels))
		w.lighting.sun.shadow_enabled=shadows
		w.street.cam_y=y
		c.global_position=home
		w.process_mode=mode
		Engine.time_scale=1.
		print("CROWN ROWS ",j," peak ",peak," pan ",pan_peak," drift ",drift," / 67200")
		# Allow isolated edge and post-process differences below 0.75%.
		if maxi(peak,pan_peak)>504:failures+=1
	quit(int(failures>0))


func changed_pixels(a:PackedByteArray,b:PackedByteArray)->int:
	var count=0
	for k in range(0,a.size(),3):
		for ch in 3:
			if absi(a[k+ch]-b[k+ch])>16:
				count+=1
				break
	return count

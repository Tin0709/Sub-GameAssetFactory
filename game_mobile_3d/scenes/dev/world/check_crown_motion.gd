extends SceneTree
## Run with --fixed-fps 60 and a writable output directory after --.
const Review=preload("review_color.gd")
func _initialize():run.call_deferred()
func run():
	var args=OS.get_cmdline_user_args()
	if args.size()!=1 or not DirAccess.dir_exists_absolute(args[0]) or not RenderingServer.get_rendering_device():
		quit(1)
		return
	var w=preload("World.tscn").instantiate()
	root.add_child(w)
	current_scene=w
	for i in 20:await process_frame
	w.set_camera(0)
	w.get_node("Interface").hide()
	var p=w.street.player
	var board=Image.create(960,600,false,Image.FORMAT_RGB8)
	var fps=roundf(1./w.get_process_delta_time())
	if fps not in [30.,60.]:
		quit(1)
		return
	var failures=0
	for j in 3:
		w.teleport(-426,-514)
		w.set_hour([720,1170,1320][j])
		w.street.zoom=.78
		w.street.orbit=atan2(12.,16.)+PI*.5
		for i in 45:await process_frame
		p.scripted_input=true
		var start=p.position
		var distance=0.
		var prev=w.sight_lead
		var last=-1.
		var peak=0.
		var steps=[]
		var changes=[]
		var shots=[16,34,48,92]
		for frame in int(136*fps/60.):
			var i=int(frame*60./fps)
			p.requested_run=i<105
			p.requested_direction=Vector2.RIGHT if i<40 else Vector2.LEFT if i<105 else Vector2.ZERO
			if i>70:w.street.orbit+=.72/fps
			await RenderingServer.frame_post_draw
			distance=maxf(distance,p.position.distance_to(start))
			var step=w.sight_lead.distance_to(prev)
			steps.append(step)
			prev=w.sight_lead
			var img=Review.capture(root)
			img.convert(Image.FORMAT_RGB8)
			var center=w.camera.unproject_position(p.showcase_display_position())/root.get_visible_rect().size*Vector2(img.get_size())
			var region=Rect2i(Vector2i(center)-Vector2i(120,126),Vector2i(240,200))
			if i in shots:board.blit_rect(img,region,Vector2i(240*shots.find(i),200*j))
			var patch=img.get_region(region)
			patch.resize(12,10,Image.INTERPOLATE_TRILINEAR)
			var light=0.
			for y in 10:
				for x in 12:light+=patch.get_pixel(x,y).get_luminance()/120.
			if last>=0.:
				var delta=absf(light-last)
				changes.append(delta)
				if delta>peak:
					peak=delta
					print("PEAK ",j," ",i," ",delta," lead ",step)
			last=light
			await process_frame
		p.scripted_input=false
		steps.sort()
		changes.sort()
		print("MOTION ",j," travel ",distance," lead p95/max ",steps[int(.95*steps.size())]," ",steps.back()," luma p95/max ",changes[int(.95*changes.size())]," ",peak," rest ",prev.length())
		if steps.back()*fps>6.001 or steps.back()<.05:failures+=1
		if distance<1. or prev.length()>.04 or not is_finite(peak):failures+=1
	if board.save_jpg(args[0].path_join("motion.jpg"),.96)!=OK:failures+=1
	print("MOTION failures ",failures)
	quit(int(failures>0))

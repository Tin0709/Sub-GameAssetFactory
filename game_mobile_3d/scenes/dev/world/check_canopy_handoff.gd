extends SceneTree
## Isolate clock changes from animation and wind on the Mobile renderer.
const Review=preload("review_color.gd")
func _initialize():run.call_deferred()

func run():
	var w=preload("World.tscn").instantiate()
	root.add_child(w)
	current_scene=w
	for i in 25:await process_frame
	w.set_camera(0)
	w.get_node("Interface").hide()
	w.teleport(-426,-514)
	w.street.zoom=.82
	w.street.pitch=.40
	for i in 42:await process_frame
	var viewer=w.valley.flora.viewer
	if not viewer or not viewer.pine_ok or not w.look.active or not RenderingServer.get_rendering_device():
		push_error("Requires the live Mobile renderer and local Creek trees")
		quit(1)
		return
	Engine.time_scale=0.
	var failures=0
	for start in [222,1152,1435]:
		var previous:PackedByteArray
		var peak=0.
		var when=start
		var changed=0
		for step in 27:
			var minute=(start+step)%1440
			w.set_hour(minute)
			for k in 4:await RenderingServer.frame_post_draw
			var key=w.lighting.sun
			for mat in [w.valley.mat,w.valley.park,w.valley.flora.mat]:
				var weight=mat.get_shader_parameter("ground_direction_weight")
				if not is_equal_approx(weight,smoothstep(0.,.18,key.light_energy)):failures+=1
				if not mat.get_shader_parameter("sun_axis").is_equal_approx(key.global_basis.z):failures+=1
			var image=Review.capture(root)
			image.convert(Image.FORMAT_RGB8)
			var pixels=image.get_data()
			if step>0:
				if pixels!=previous:changed+=1
				var jumps=0
				var samples=0
				for i in range(0,pixels.size(),33):
					if maxi(absi(pixels[i]-previous[i]),maxi(absi(pixels[i+1]-previous[i+1]),absi(pixels[i+2]-previous[i+2])))>20:jumps+=1
					samples+=1
				var fraction=float(jumps)/samples
				if fraction>peak:
					peak=fraction
					when=minute
			previous=pixels
		print("HANDOFF ",start," peak ",peak," at ",when," changed ",changed)
		# A widespread flash affected over 11 percent of this view before.
		if peak>.01 or (start==1152 and changed<20):failures+=1
	# Both canopy families share a daylight-only shadow aperture.
	for minute in [420,720,990,1170,1320]:
		w.set_hour(minute)
		await RenderingServer.frame_post_draw
		var daylight=w.valley.mat.get_shader_parameter("day")*w.valley.mat.get_shader_parameter("ground_direction_weight")
		for stand in [viewer.forest,viewer.oaks if viewer.oak_ok else null]:
			if stand and not is_equal_approx(stand.canopy.get_shader_parameter("cloud_daylight"),daylight):failures+=1
		if w.look.drift.running:
			for receiver in viewer._plants+w.look.walker.surfaces:
				if not is_equal_approx(receiver.get_shader_parameter("cloud_beam_share"),daylight):failures+=1
		var aperture=viewer.forest.canopy.get_shader_parameter("shadow_gate")
		if aperture<0. or aperture>w.canopy_sun_gaps+.00001:failures+=1
		if minute==720 and not is_equal_approx(aperture,w.canopy_sun_gaps):failures+=1
		if minute>=1170 and aperture!=0.:failures+=1
		if viewer.oak_ok and not is_equal_approx(aperture,viewer.oaks.canopy.get_shader_parameter("shadow_gate")):failures+=1
		print("APERTURE ",minute," ",aperture)
	# Soil faces near the terrace show a smaller but measurable reversal.
	w.teleport(617,422)
	Engine.time_scale=1.
	for frame in 42:await process_frame
	Engine.time_scale=0.
	var before:PackedByteArray
	for h in [1164,1165]:
		w.set_hour(h)
		for k in 4:await RenderingServer.frame_post_draw
		var still=Review.capture(root)
		still.convert(Image.FORMAT_RGB8)
		var now=still.get_data()
		if h==1165:
			var changed=0
			for i in range(0,now.size(),3):
				if maxi(absi(now[i]-before[i]),maxi(absi(now[i+1]-before[i+1]),absi(now[i+2]-before[i+2])))>6:changed+=1
			var share=changed*3./now.size()
			print("TERRACE changed ",changed," share ",share)
			if share>.002 or now==before:failures+=1
		before=now
	Engine.time_scale=1.
	w.set_hour(720)
	await process_frame
	if viewer.forest.canopy.get_shader_parameter("return_sky").length()<=0.:failures+=1
	if w.valley.mat.get_shader_parameter("ground_direction_weight")!=1.:failures+=1
	w.air_choice(2)
	for k in 3:await process_frame
	for mat in [w.valley.mat,w.valley.park,w.valley.flora.mat]:
		if mat.get_shader_parameter("ground_direction_weight")!=1.:failures+=1
	w.air_choice(0)
	var cards=w.valley.flora.skyline
	for lens in [2,3]:
		w.set_camera(lens)
		for minute in [420,720,990,1170,1320]:
			w.set_hour(minute)
			await process_frame
			if lens==2 and not is_equal_approx(w.lighting.sun.directional_shadow_max_distance,w.flight_shadow_distance):failures+=1
			var expected=w.meadow_profile.leaf_gain(minute/60.)
			if w.valley.backdrop and w.valley.backdrop.ground_material.get_shader_parameter("printed"):
				var rim=w.valley.backdrop.ground_material
				var ground=w.valley.mat
				for key in ["clouds_enabled","cloud_field","cloud_time","cloud_shape"]:
					if rim.get_shader_parameter(key)!=ground.get_shader_parameter(key):failures+=1
				if w.look.drift.running:
					var axis=ground.get_shader_parameter("sun_axis")
					var gain=.87*ground.get_shader_parameter("day")*ground.get_shader_parameter("ground_direction_weight")
					if not rim.get_shader_parameter("border_sun").is_equal_approx(Vector4(axis.x,axis.y,axis.z,gain)):failures+=1
			var distant=[cards]
			if w.valley.backdrop:distant.append(w.valley.backdrop.firs)
			for surface in distant:
				var active=w.look.drift.running
				if bool(surface.get_shader_parameter("clouds_enabled"))!=active:failures+=1
				if active:
					if surface.get_shader_parameter("field_sun")!=w.valley.flora.canopy_mat.get_shader_parameter("field_sun"):failures+=1
					if surface.get_shader_parameter("cloud_field")!=w.look.drift.field:failures+=1
					if surface.get_shader_parameter("cloud_time")!=w.look.drift.elapsed:failures+=1
				elif surface.get_shader_parameter("cloud_field")!=null:failures+=1
			if not cards.get_shader_parameter("leaf_gain").is_equal_approx(expected):failures+=1
			if w.valley.backdrop and not w.valley.backdrop.firs.get_shader_parameter("leaf_gain").is_equal_approx(expected):failures+=1
	w.set_camera(4)
	w.set_hour(720)
	Engine.time_scale=0.
	for k in 6:await RenderingServer.frame_post_draw
	var chart=Review.capture(root).get_data()
	# Wait for the overview to stop streaming before changing the test input.
	# Keep an exact image comparison and fail if the baseline never settles.
	var settled=false
	var consecutive=0
	for attempt in 16:
		for k in 4:await RenderingServer.frame_post_draw
		var next=Review.capture(root).get_data()
		consecutive=consecutive+1 if next==chart else 0
		if consecutive>=3:
			settled=true
			break
		chart=next
	if not settled:
		push_error("Overview baseline did not settle")
		failures+=1
	var gain=cards.get_shader_parameter("leaf_gain")
	cards.set_shader_parameter("leaf_gain",Vector3.ONE)
	for k in 4:await RenderingServer.frame_post_draw
	var stable=chart==Review.capture(root).get_data()
	if not stable or not cards.get_shader_parameter("atlas") or gain==Vector3.ONE:failures+=1
	print("CHART stable ",stable," noon ",gain)
	cards.set_shader_parameter("leaf_gain",gain)
	var crowns=w.valley.flora.canopy_mat
	var clearance=crowns.get_shader_parameter("crown_clearance")
	crowns.set_shader_parameter("crown_clearance",0.)
	for k in 4:await RenderingServer.frame_post_draw
	var unchanged=chart==Review.capture(root).get_data()
	if not unchanged or clearance<=0.:failures+=1
	print("CHART clearance unchanged ",unchanged)
	crowns.set_shader_parameter("crown_clearance",clearance)
	Engine.time_scale=1.
	w.set_camera(0)
	for k in 4:await process_frame
	if w.look.drift.running and not w.look.drift.harvest.has(cards):failures+=1
	print("HANDOFF failures ",failures)
	quit(int(failures>0))

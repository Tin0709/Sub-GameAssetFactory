extends RefCounted
## Alternate the loaded terrain or street material only. No reload of survey,
## streaming cells, foliage, camera or clock during a paired comparison.
func run(review,w,path):
	var viewport=w.get_viewport()
	var rid=viewport.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid,true)
	var street="tread_probe" in w.args
	var target=w.street.plan.clay if street else w.valley.mat
	var atlas=target.get_shader_parameter("rural_atlas") if street else null
	var original=target.shader
	var reference=Shader.new()
	var switches="#define SOD_TURN\n#define SOD_FIT\n"
	if street:switches="#define RURAL_CONTACTS\n"
	if not original.code.contains(switches) or (street and not atlas):
		push_error("Paired probe needs the standard World shader and resources")
		return
	reference.code=original.code.replace(switches,"")
	var data={}
	var reverse="reverse_rim" in w.args
	var cameras=["baker_rim","baker_gate","shift_pad","street_ref"] if street else ["hill","step","timber","rise"]
	for key in cameras:
		match key:
			"hill","timber":
				var meadow=key=="hill"
				w.teleport(617. if meadow else -211.,422. if meadow else -420.)
				w.street.orbit=.51
				w.street.zoom=.61
				w.street.pitch=.73
			"step":
				var y=w.valley.ground(621.,420.)+1.24
				review.pose(w,[621.,y,420.,618.,y-.6414,425.])
			"rise":
				var y=w.valley.ground(614.,405.)+9.42
				review.pose(w,[614.,y,405.,618.,y-6.214,424.])
			_:
				review.mill_camera(w,key)
		w.set_hour(930 if street else 720)
		await review.wait_frames(65)
		for variant in [reference,original]:
			target.shader=variant
			if street and target.shader==original:target.set_shader_parameter("rural_atlas",atlas)
			await review.wait_frames(25)
		var samples=[]
		for side in [0,1,1,0,1,0,0,1]:
			var pick=1-side if reverse else side
			target.shader=original if pick else reference
			if street and target.shader==original:target.set_shader_parameter("rural_atlas",atlas)
			await review.wait_frames(16)
			var last=Time.get_ticks_usec()
			for i in 76:
				await RenderingServer.frame_post_draw
				var tick=Time.get_ticks_usec()
				samples.append([pick,(tick-last)*.001,
					RenderingServer.viewport_get_measured_render_time_cpu(rid),
					RenderingServer.viewport_get_measured_render_time_gpu(rid),
					viewport.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
					viewport.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)])
				last=tick
		data[key]=samples
		target.shader=original
		if street:target.set_shader_parameter("rural_atlas",atlas)
		print("BENCH ",key," ",samples.size())
	FileAccess.open(path+"/rim.json",FileAccess.WRITE).store_string(JSON.stringify(data))

extends SceneTree
## GPU-only round trip. Compare the player camera after the phase finish
## has taken ownership, then leave and re-enter through the other lenses.
const Clock=preload("forest_clock.gd")
const Track=Clock.Track
var faults=[]
func _initialize():
	run.call_deferred()
func check_value(label,a,b):
	if is_same(a,b) or a==b:return
	if typeof(a)==typeof(b):
		if a is float and abs(a-b)<.00001:return
		if (a is Vector3 or a is Vector2 or a is Basis or a is Color) and a.is_equal_approx(b):return
	if faults.size()<10:print("PROOF mismatch ",label," ",a," vs ",b)
	faults.append(label)
func check_keys(source,keys,values):
	for i in keys.size():check_value(keys[i],source.get(keys[i]),values[i])
func frames(n):
	for i in n:await process_frame
	await RenderingServer.frame_post_draw
func check_crossing(look):
	var bank=look.pockets
	var before=0.
	var far=0.
	var delta=0.
	var frame=look.row.duplicate()
	frame.scatter=1.
	for k in 1201:
		var point=Vector2(-429.+(k-600)*.05,-517.)
		bank.follow(point,look.mist,frame,k==0)
		var now=look.mist._profile.near_scatter.z
		if k>0:delta=maxf(delta,maxf(absf(now-before),absf(bank.mix-far)))
		if k==600:check_value("at bank",now,1.)
		before=now
		far=bank.mix
	check_value("50mm bank continuity",delta<.026,true)
	print("PROOF bank step ",delta)
	look.last_y=INF
	look.update_fog()

func run():
	var old=root.use_hdr_2d
	var w=preload("World.tscn").instantiate()
	root.add_child(w)
	current_scene=w
	await frames(16)
	if not w.look or not w.look.active:
		print("PROOF no gameplay lighting")
		quit(1)
		return
	var look=w.look
	check_value("current gameplay inputs",look.baseline.get("current",false),true)
	var src=Clock.local()
	var count=0
	for loc in [[-426,-514],[682,390],[-52,10]]:
		w.teleport(loc[0],loc[1])
		for h in [0,390,720,721,930,1050,1140,1180,1260,1320,1440]:
			w.set_hour(h)
			await frames(9)
			var row=Clock.unpack(src,h%1440)[h%Clock.STEP]
			var env=w.camera.environment
			check_value("clock",look.hour,(h%1440)/60.)
			check_keys(w.lighting.sun,Track.LIGHT,row.light[0])
			check_keys(w.lighting.sun,Clock.SHADOW,row.sun)
			check_keys(env,Track.SKY,row.light[1])
			check_keys(look._player_light,Track.LAMP,row.light[2])
			check_value("sky",env.sky.sky_material.get_shader_parameter("center"),row.sky_rgb)
			check_value("lut",env.adjustment_color_correction.resource_path,row.lut)
			check_value("mist",look.mist.effect.snapshot().ready,true)
			check_value("shader",look._exposure_effect.failure(),"")
			check_value("phase",look.phase.active,look.phase.phase_weight(look.hour)>0.)
			check_value("curve",env.tonemap_mode,Environment.TONE_MAPPER_LINEAR if look.phase.active else Environment.TONE_MAPPER_FILMIC)
			check_value("fog",env.fog_density,0.)
			check_value("edges",look._exposure_effect.snapshot().get("reference_failure",""),"")
			check_value("receiver",look.receivers.has(w.valley.mat),true)
			check_value("caster",look.receivers.has(w.street.plan.clay),true)
			check_value("shadow",w.valley.mat.get_shader_parameter("night_return"),Vector3.ZERO)
			count+=1
		print("PROOF ",loc," count ",count," failures ",faults.size()," programs ",look.compiled.size()," air ",look.mist.effect.snapshot().bytes)
	for lens in [2,1,3,4,0,1,0]:
		w.set_camera(lens)
		await frames(12)
		check_value("restore",look.active,lens<3)
		check_value("restore HDR",root.use_hdr_2d,true if lens<3 else old)
		check_value("restore shader",look.receivers.is_empty(),lens!=0)
		check_value("restore compositor",w.camera.compositor==look._exposure_compositor,lens<3)
		check_value("air menu",w.air_menu.visible,lens<3)
		check_value("mist volume",look.mist.visible,lens==0)
		if lens in [1,2]:
			check_value("wide lamp",look._player_light.visible,lens==1)
			check_value("wide phase",look.phase.active,true)
			check_value("far",w.camera.environment.fog_depth_end>200.,true)
			check_value("wide light",w.camera.environment.sky.sky_material.get_shader_parameter("center"),look.row.sky_rgb)
		if lens!=0:check_value("perspective sky",w.camera.environment.sky.sky_material.shader,preload("horizon.gdshader"))
	w.set_hour(1260)
	for i in [1,2,0]:
		var key=InputEventKey.new()
		key.pressed=true
		key.keycode=KEY_I
		w._unhandled_input(key)
		await frames(9)
		check_value("menu",w.air_menu.selected,i)
		check_value("grade",look.active,i!=2)
		check_value("fog plus",look.pockets.stronger,i==1)
		check_value("hdr",root.use_hdr_2d,i!=2 or old)
		if i!=2:check_value("phase ready",look.phase.active,true)
	# Switch between the portable, calibrated and optional evening finishes.
	# The height layer belongs only to the low floodplain in wide views.
	for lens in [2,1,0]:
		w.set_camera(lens)
		for h in [1260,720]:
			w.set_hour(h)
			for i in [1,0,1,2,0]:
				w.air_choice(i)
				await frames(5)
				var evening=i==1 and h==1260
				var low=evening and lens!=0
				check_value("shallow",w.camera.environment.fog_height_density>0.,low)
				if lens!=0:
					var basin=w.camera.environment.sky.sky_material.get_shader_parameter("basin")
					check_value("distant canopy",basin!=null and basin>0.,low)
				for mat in [w.valley.mat,w.valley.park,w.valley.backdrop.ground_material]:
					check_value("tint",mat.get_shader_parameter("stream_mist")>0.,evening)
					check_value("moon",mat.get_shader_parameter("moon_return")>0.,low)
	w.set_hour(1260)
	await frames(9)
	check_crossing(look)
	for on in [false,true]:
		var key=InputEventKey.new()
		key.pressed=true
		key.keycode=KEY_Y
		w._unhandled_input(key)
		await frames(6)
		check_value("lamp",look._player_light.visible,on)
		check_value("air",look.mist._profile.player_light_weight>0.,on)
	if "hud" in OS.get_cmdline_user_args():
		root.get_texture().get_image().save_jpg(OS.get_cmdline_user_args()[0]+"/hud.jpg",.94)
	w.cycle_state()
	w.set_hour(0)
	await frames(12)
	check_value("grid",w.street.plan.market.aged,true)
	check_value("light",look._player_light.visible,true)
	w.queue_free()
	await frames(3)
	check_value("root HDR",root.use_hdr_2d,old)
	print("PROOF checks ",count," failures ",faults.size()," HDR ",root.use_hdr_2d)
	quit(0 if faults.is_empty() else 1)

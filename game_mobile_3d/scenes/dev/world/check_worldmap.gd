extends SceneTree
## Read back the final gameplay lighting, including compositor overrides.
const Track=preload("../map_and_gameplay/forest_track.gd")
const Clock=preload("forest_clock.gd")
func _initialize():
	run.call_deferred()
func compare_fields(key,a,b,issues):
	if a==b:return
	if typeof(a)==typeof(b):
		if (a is Array or a is PackedFloat32Array) and a.size()==b.size():
			for i in a.size():compare_fields(key+"."+str(i),a[i],b[i],issues)
			return
		if a is Dictionary and a.size()==b.size() and b.has_all(a.keys()):
			for k in a:compare_fields(key+"."+str(k),a[k],b[k],issues)
			return
		if key=="light.0.0" and a.is_equal_approx(b):return
		if key=="light.0.4" and absf(a-b)<.00001:return
		# WorldMap samples the actual interpolated camera distance from the player.
		if key in ["mist.ground_haze.0","mist.ground_haze.1","mist.ground_haze.6"] and absf(a-b)<.001:return
		if key=="mist.canopy_scatter_occlusion" and a.x==b.x and absf(a.y-b.y)<.001:return
	issues.append([key,a,b])

func run():
	var args=OS.get_cmdline_user_args()
	var record="sample" in args
	var images=args[0] if not args.is_empty() and args[0]!="sample" else ""
	var signature=Clock.signature()
	if signature.is_empty() or not OS.has_feature("editor") or RenderingServer.get_rendering_device()==null:
		printerr("WREF needs the source project and a graphics device")
		quit(1)
		return
	var level=load("res://scenes/WorldMap.tscn").instantiate()
	root.add_child(level)
	current_scene=level
	for i in 40:await process_frame
	var sc=level.showcase
	if not sc or not sc.forest_active() or not sc.mist or not sc.phase_finish or not sc.phase_finish.available() or not level.look._exposure_effect:
		printerr("WREF missing Forest lighting or finish, previous cache retained")
		quit(1)
		return
	sc.cycle_enabled=false
	var camera=level.get_node("Camera3D")
	var env=level.get_node("WorldEnvironment").environment
	print("WREF ",sc.forest_active()," ",sc._biome_profile.resource_path," camera ",camera.size," ",camera.position-level.player.position," msaa ",root.msaa_3d," sky ",env.sky)
	var review=level.look.directional_shadow_review_active()
	var settings=level.look.PRESET
	var usage=RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT|RenderingDevice.TEXTURE_USAGE_DEPTH_STENCIL_ATTACHMENT_BIT
	print("WREF atlas ",settings.shadow_atlas_size," review ",review," depth16 ",settings.shadow_16bit or (review and RenderingServer.get_rendering_device().texture_is_format_supported_for_usage(RenderingDevice.DATA_FORMAT_D16_UNORM,usage)))
	level.get_node("HUD").hide()
	var frames=[]
	var slabs=[] if record else Clock.local()
	var errors=0
	var zoom_error=0.
	var fixed_error=0.
	var zoom_count=0
	if not record and slabs.is_empty():
		printerr("WREF no local baseline, run with -- sample")
		quit(1)
		return
	var checks=[720,721,722,930,1140,1180,1260,1320,0,390]
	for minute in (range(1440) if record else checks):
		sc.set_hour(minute/60.)
		for i in (2 if record and minute%60!=0 else 8):await process_frame
		for attempt in 16:
			if sc.phase_finish.active==(sc.phase_finish.phase_weight(sc.hour)>0.):break
			await process_frame
		if sc.phase_finish.active!=(sc.phase_finish.phase_weight(sc.hour)>0.):
			printerr("WREF unsettled ",minute)
			quit(1)
			return
		await RenderingServer.frame_post_draw
		var row=Clock.read(level)
		if not sc.mist.visible or not sc.mist.failure().is_empty() or not is_equal_approx(sc.hour,minute/60.) or row.sky[Track.SKY.size()+2]!=Environment.TONE_MAPPER_FILMIC:
			printerr("WREF invalid ",minute," ",row.sky)
			quit(1)
			return
		for width in [4.93,10.53,14.5,18.,19.56,20.,23.1,25.,26.,26.8,27.51,28.78,29.,31.,34.5,38.,39.15,46.]:
			var value=sc.zoom_exposure_blur_scale(width)
			var from_cache=Clock.zoom_response(row.signals.zoom_kernel,width)
			zoom_error=maxf(zoom_error,absf(value-from_cache))
			fixed_error=maxf(fixed_error,absf(value-row.signals.zoom))
			zoom_count+=1
		if sc.player_contact and sc.player_contact.available():
			var floor_gain=preload("res://scripts/world_map_player_contact.gd").STRENGTH*row.signals.foot_contact*sc.phase_finish.phase_weight(sc.hour)
			if not is_equal_approx(floor_gain,sc.player_contact._strength()):
				printerr("WREF sole gain mismatch ",minute)
				quit(1)
				return
		if record:frames.append(row)
		if minute not in checks:continue
		if "sole_probe" in args:
			var taps=sc.player_contact
			print("SOLES ",minute," gain ",taps._strength() if taps else -1," scale ",sc._lighting_scale(&"foot_contact")," feet ",taps.feet if taps else []," biome ",level.biome_controller.sole_strength() if level.biome_controller else -1)
		if "tuft_probe" in args and minute==930:
			for blade in sc.plants.grass_light._records:
				if not blade.turf:continue
				var data=preload("forest_clock.gd").blade_profile(blade.material)
				print("STALK ",data)
		if "cloud" in args:
			var blades=sc.plants.grass_light
			var sun=sc.projected_sun
			print("CLOUD ",minute," ",level.look.direct_clouds_active()," ",blades._clouds_enabled," ",blades._cloud_shape," ",blades._cloud_time," ",sun._weight," ",sun._shift," ",sun._local_region," ",sun._softness," ",sun._mip_bias," ",sun._opening_recovery," ",sun._contrast)
		if "blades" in args:
			var grass=sc.plants.grass_light
			print("GRASS ",minute," ",grass._ground_sky_state," ",grass._grass_shade_color," ",grass._turf_ambient_color," ",grass._grass_root_tone," ",grass._grass_ground_tone," ",grass._sky_height," ",grass._grass_root_palette," step ",grass._step_coverage," sky ",grass._twilight_ambient)
			if minute==930 and grass._ground_sky:
				var tex=grass._ground_sky.get_image()
				var incident:Array[Color]=[]
				for z in tex.get_height():
					for x in tex.get_width():
						var pixel=tex.get_pixel(x,z)
						if pixel.a>.95:incident.append(pixel)
				incident.sort_custom(func(a,b):return a.get_luminance()<b.get_luminance())
				print("GRASS diffuse ",tex.get_size()," ",tex.get_format()," ",incident.size())
				if not incident.is_empty():
					for t in [.02,.15,.45,.75,.92,.99]:print("GRASS p ",t," ",incident[int(t*incident.size())])
		if "probe" in args:
			var shaft=sc.directional_air
			print("SHAFT ",minute," ",shaft.available()," ",shaft.parameters().slice(0,8)," ",sc._directional_mist_response())
			print("FIXTURE ",minute," ",sc._path_air_source()," ",sc.air_field().get("valid",false)," ",sc._lighting_scale(&"forest_path_air")," ",sc._lighting_scale(&"forest_path_air_beam"))
			print("PROBE ",minute," on ",sc._player_light.shadow_enabled," opacity ",sc._player_light.shadow_opacity," buffer ",sc.mist._lantern_grid().size()," add ",row.regions," sky ",sc.mist.has_sky_field())
			if minute==1260:print("PROBE night ",row.mist)
		var mismatch=[]
		if not record:
			var page=Clock.unpack(slabs,minute)
			if page.is_empty() or not Clock.valid(page[minute%Clock.STEP]):
				printerr("WREF damaged sample ",minute)
				quit(1)
				return
			var before=page[minute%Clock.STEP]
			for key in row:compare_fields(key,row[key],before[key],mismatch)
			errors+=mismatch.size()
		print("WREF ",minute," ",mismatch)
		if images!="" and preload("review_color.gd").capture(root).save_jpg(images+"/source-%04d.jpg"%minute,.94)!=OK:
			printerr("WREF image output failed")
			quit(1)
			return
	print("WREF zoom samples ",zoom_count," fixed error ",fixed_error," restored ",zoom_error)
	if zoom_error>.000001:
		quit(1)
		return
	if record:
		if signature!=Clock.signature() or not Clock.store_day(frames,signature):
			quit(1)
			return
		print("WREF cached ",frames.size())
	quit(1 if errors>0 else 0)

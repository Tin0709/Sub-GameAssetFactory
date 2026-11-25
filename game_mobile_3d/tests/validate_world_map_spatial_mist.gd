extends SceneTree
var failures=[]
func check(ok:bool,message:String):
	if not ok:failures.append(message)
func _initialize():call_deferred("run")

func check_canopy_mist(s: Node) -> void:
	const CONTROL := &"mist_canopy_ambient"
	if not s.mist.has_sky_field() or s._biome_profile.mist_canopy_ambient_by_hour == null:
		return
	var first: PackedByteArray = s.mist.effect._sky_parameters.duplicate()
	var generation: int = s.mist.effect.snapshot().rebuilds
	check(first.size() == 48 and is_equal_approx(first.decode_float(28), .64),
		"F5 dawn enables mist shading through the existing sky field")
	check(first.decode_float(44) > 0., "Canopy mist protects the player's foreground depth")
	s.set_lighting_scale(CONTROL, 0.)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var disabled: PackedByteArray = s.mist.effect._sky_parameters
	check(disabled.decode_float(28) == 0. and disabled.decode_float(44) == 0.,
		"The canopy mist setting turns off both new parameters")
	check(first.slice(0,28) == disabled.slice(0,28), "Canopy shading preserves the existing sky source")
	check(generation == s.mist.effect.snapshot().rebuilds, "Canopy shading reuses the volume allocation")
	s.set_lighting_scale(CONTROL, 1.)
	for hour: float in [12., 19.5, 22., 7.]:
		s.set_hour(hour)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var current: PackedByteArray = s.mist.effect._sky_parameters
		check(is_equal_approx(current.decode_float(28), .64 if hour == 7. else 0.),
			"Canopy mist follows the biome's hours at %f" % hour)

func run():
	var w=load("res://scenes/WorldMap.tscn").instantiate();root.add_child(w)
	await create_timer(.4).timeout
	if not w.showcase.has_method("set_spatial_mist"):
		print("SPATIAL_MIST missing volume-depth control");w.free();quit(1);return
	var s=w.showcase;var native:bool=s.forest.available()
	s.set_hour(7.);s.set_atmosphere_review("combined");s.set_spatial_mist(true)
	await process_frame;await process_frame
	var env:Environment=w.get_node("WorldEnvironment").environment
	if native:
		check(s.mist.effect.snapshot().ready and s.mist.failure().is_empty(),"Shared medium generated before shading")
		check(s.mist.visible and env.fog_density==0.,"World-volume integration replaces global ramp")
		await check_canopy_mist(s)
		var original_tile: int = s.mist.screen_tile_pixels
		var original_bytes: int = s.mist.effect.snapshot().bytes
		for tile in [original_tile * 2, original_tile]:
			s.mist.screen_tile_pixels = tile
			for frame in 3:
				await RenderingServer.frame_post_draw
				check(s.mist._gate, "Active mist remains bound while changing the grid")
			var field: Dictionary = s.mist.effect.snapshot()
			check(field.ready and field.error.is_empty(), "Resized mist continues to integrate")
			check(field.bytes < original_bytes if tile != original_tile else field.bytes == original_bytes,
				"Mist allocates the requested grid and restores the original storage")
		env.fog_enabled=false;await process_frame;await process_frame
		check(not s.mist.visible,"H also disables volume")
		env.fog_enabled=true;await process_frame;await process_frame
		check(s.mist.visible,"H restores volume")
		s.set_spatial_mist(false);await process_frame
		check(not s.mist.visible and env.fog_density>0.,"Flat reference remains inspectable")
		s.set_spatial_mist(true);s.set_atmosphere_review("previous");await process_frame
		check(not s.mist.visible,"Previous hides volume")
	if native:
		s.set_atmosphere_review("combined");s.set_spatial_mist(true)
		for i in 5:await process_frame
		var exposure=w.look._exposure_effect
		w.look.set_local_exposure(false)
		for i in 5:await process_frame
		check(s.mist.effect in w.get_node("Camera3D").compositor.compositor_effects,"Mist survives exposure OFF")
		w.look.set_local_exposure(true)
		for i in 5:await process_frame
		check(w.look.local_exposure_active() and s.mist.effect in w.get_node("Camera3D").compositor.compositor_effects,"Exposure and mist share owned chain")
		s.mist.effect._report("error","injected test failure")
		for i in 4:await process_frame
		check(not s.mist.visible and env.fog_density>0.,"GPU failure restores reference haze")
		s.mist.effect._report("error","")
	var model=load("res://scripts/world_map_atmosphere_volume.gd")
	var a:float=model.integral(Vector3(0,0,0),Vector3(10,0,0),.1,0.,0.,0.,1024)
	check(absf(a-1.)<.00001,"Homogeneous optical depth is sigma times distance")
	var high:float=model.integral(Vector3(0,10,0),Vector3(10,10,0),.1,.2,0.,0.,1024)
	check(absf(high-exp(-2.))<.00001,"Height changes density in world space")
	check(model.integral(Vector3.ZERO,Vector3(2,0,0),.1,0.,0.,3.,1024)==0.,"Foreground before start remains clear")
	print("SPATIAL_MIST failures=",JSON.stringify(failures));w.free();await process_frame;quit(0 if failures.is_empty() else 1)

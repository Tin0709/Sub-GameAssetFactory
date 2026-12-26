extends SceneTree
## --headless --audio-driver Dummy --script res://scenes/dev/world/check_atmosphere.gd
## The real Mobile pass also exercises the private editor-only profiles if present.
func _initialize():
	test.call_deferred()

func test():
	var world=preload("World.tscn").instantiate()
	root.add_child(world)
	await process_frame
	var records={}
	var count=0
	for aged in [false,true]:
		if aged:world.cycle_state()
		for lens in [0,2,4]:
			world.set_camera(lens)
			for minutes in [390,480,720,930,1050,1140,1170,1260,0]:
				for enabled in [false,true,false,true]:
					world.street.creek_light=enabled
					world.set_hour(minutes)
					var env:Environment=world.camera.environment
					var key=[aged,lens,minutes,enabled]
					var sun=world.lighting.sun
					var pass_data=[env.tonemap_exposure,env.fog_density,env.fog_depth_begin,env.fog_depth_end,
						env.fog_light_color,env.ambient_light_color,env.ambient_light_energy,sun.light_color,
						sun.shadow_blur,sun.shadow_opacity,env.glow_intensity,env.glow_bloom,env.adjustment_saturation]
					var valid=env.fog_enabled==(lens!=4) and env.fog_depth_end>env.fog_depth_begin and env.tonemap_exposure>0.
					valid=valid and world.street.plan.market.aged==aged and env.glow_enabled
					if not valid or records.get(key,pass_data)!=pass_data:
						printerr("Nonrepeatable or invalid atmosphere ",key," ",pass_data)
						quit(1)
						return
					records[key]=pass_data
					count+=1
	print("CP12 light states ",records.size()," visits ",count," private ",world.lighting.active)
	world.queue_free()
	await process_frame
	quit()

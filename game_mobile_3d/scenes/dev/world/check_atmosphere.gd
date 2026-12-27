extends SceneTree
## --headless --audio-driver Dummy --script res://scenes/dev/world/check_atmosphere.gd
## The real Mobile pass also exercises the private editor-only profiles if present.
func _initialize():
	test.call_deferred()

# Verify the actual uploaded array including its mip chain. The headless
# dummy driver has no readable image, but material sharing is still testable.
func check_plates(v)->bool:
	if not v.mat.shader.code.contains("#define HOMESTEAD"):return true
	var plates=v.mat.get_shader_parameter("relief")
	if not plates is Texture2DArray or plates!=v.park.get_shader_parameter("relief"):return false
	if v.flora.mat.get_shader_parameter("cut_stone") and plates!=v.flora.mat.get_shader_parameter("slab_ink"):return false
	if v.mat.get_shader_parameter("sod_ink")!=v.park.get_shader_parameter("sod_ink"):return false
	var tree=v.flora.canopy_mat
	var leaves=tree.get_shader_parameter("leaf_print")
	if leaves!=v.flora.mat.get_shader_parameter("leaf_print"):return false
	if DisplayServer.get_name()=="headless":return true
	if tree.get_shader_parameter("woodcut"):
		var old=preload("ecology.gd").canopy_print().get_image().get_data()
		var packed=leaves.get_image().get_data()
		if packed.size()!=old.size()*2:return false
		var scars=0
		var moss=0
		for i in range(0,old.size(),2):
			if old[i]!=packed[i*2] or old[i+1]!=packed[i*2+1]:return false
			if i<128*128*2:
				if abs(packed[i*2+2]-128)>5:scars+=1
				if packed[i*2+3]>0:moss+=1
		print("Bark ",scars," lichen ",moss," original RG intact, added bytes ",old.size())
		if moss==0 or scars==0:return false
	var count=1 if "plain_sprigs" in OS.get_cmdline_user_args() else 2
	if plates.get_layers()!=count or not plates.has_mipmaps():return false
	var base=plates.get_layer_data(0).get_data()
	var proof=preload("earth_print.gd").new().bake(5).get_layer_data(0)
	if not proof or proof.get_data()!=base:return false
	if count==1:return true
	var tips=plates.get_layer_data(1).get_data()
	if tips.size()!=base.size():return false
	var differences=0
	var blades=0
	var style=1 if "sprigs" in OS.get_cmdline_user_args() else 2
	var original=preload("earth_print.gd").new().bake(5,style,false).get_layer_data(1).get_data()
	for i in tips.size():
		if i%4==2:
			if i<128*128*4 and tips[i]!=128:blades+=1
			continue
		if tips[i]!=original[i]:return false
		if tips[i]==base[i]:continue
		if i%4!=0:return false
		differences+=1
	print("Plate differences ",differences," meadow R, ",blades," lawn B, wall and original RGA intact")
	return differences>0 and blades>500 and blades<2200

func test():
	var world=preload("World.tscn").instantiate()
	root.add_child(world)
	# The original valley pass has distinct sky, colour and fog contracts.
	# check_forest_finish covers the gameplay compositor and lens hand-off.
	if world.look and world.look.phase:world.air_choice(2)
	await process_frame
	var options=OS.get_cmdline_user_args()
	if world.meter.cutting:
		var meter=world.meter
		var ray=Vector3(.745,.667,0.).normalized()
		var pine=Vector3(-426.,world.valley.ground(-426.,-514.),-514.)
		var field=Vector3(461.,world.valley.ground(461.,261.),261.)
		if not meter.has_cover(pine,ray) or meter.has_cover(field,ray):
			printerr("Crown coverage guard failed")
			quit(1)
			return
		world.set_camera(0)
		meter.track(pine,Vector3.ZERO,true)
		assert(meter.tracking)
		meter.track(pine,Vector3.ZERO,false)
		assert(not meter.tracking)
	if world.mode=="World" and not check_plates(world.valley):
		printerr("Terrain atlas or layer isolation failed")
		quit(1)
		return
	if world.mode=="World" and "no_print" not in options and "raw" not in options and "albedo" not in options:
		world.street.creek_light=true
		world.set_camera(0)
		var cube=world.camera.environment.adjustment_color_correction
		if cube==null or cube.get_width()!=32 or cube.get_depth()!=32 or cube.get_height()!=32:
			printerr("Missing camera colour cube")
			quit(1)
			return
	var records={}
	var count=0
	for aged in [false,true]:
		if aged:world.cycle_state()
		for lens in [0,1,2,3,4]:
			world.set_camera(lens)
			if world.valley.backdrop:assert(world.valley.backdrop.visible==(lens<3))
			for minutes in [390,420,480,540,720,930,990,1050,1140,1170,1260,0]:
				for enabled in [false,true,false,true]:
					world.street.creek_light=enabled
					world.set_hour(minutes)
					var env:Environment=world.camera.environment
					var key=[aged,lens,minutes,enabled]
					var sun=world.lighting.sun
					var pass_data=[env.tonemap_exposure,env.fog_density,env.fog_depth_begin,env.fog_depth_end,
						env.fog_light_color,env.ambient_light_color,env.ambient_light_energy,sun.light_color,
						sun.shadow_blur,sun.shadow_opacity,env.glow_intensity,env.glow_bloom,env.adjustment_saturation]
					var valid=env.fog_enabled==(lens<3) and env.fog_depth_end>env.fog_depth_begin and env.tonemap_exposure>0.
					var ground=world.valley.mat
					var fill=ground.get_shader_parameter("night_return")
					var active=enabled and world.lighting.lit and lens!=4 and world.mode=="World"
					for flag in ["old_moon","raw","albedo","--flat-air"]:
						if flag in options:active=false
					valid=valid and fill!=null and (fill!=Vector3.ZERO)==(active and (minutes<405 or minutes>1100))
					pass_data.append(fill)
					var flora=world.valley.flora
					for mat in [world.valley.park,flora.mat,flora.canopy_mat,flora.skyline]:
						valid=valid and mat.get_shader_parameter("night_return")==fill
					if flora.viewer:
						for mat in flora.viewer._plants:
							if mat.get_shader_parameter("creek_wash")!=null:
								valid=valid and mat.get_shader_parameter("night_return")==fill
					if ground.get_shader_parameter("sky_block"):
						var day=env.sky.sky_material.get_shader_parameter("day") if enabled and world.lighting.lit else 0.
						for field in [ground,world.valley.park]:
							valid=valid and is_equal_approx(field.get_shader_parameter("day"),day)
						var viewer=world.valley.flora.viewer
						if viewer and viewer.blades:
							for mat in viewer._plants:
								if mat.get_shader_parameter("creek_wash")==null:continue
								var mix=ground.get_shader_parameter("sky_block")*day
								valid=valid and is_equal_approx(mat.get_shader_parameter("sky_block"),mix)
					var meter=world.meter
					var film=world.street.film
					var applied=null if film==null or not enabled or lens==4 else film.cube
					valid=valid and env.adjustment_color_correction==applied and world.lighting.env.adjustment_color_correction==null
					var effect_expected=enabled and lens!=4 and meter.effect!=null
					var halo_expected=effect_expected and meter.halo
					valid=valid and world.street.plan.market.aged==aged and env.glow_enabled!=halo_expected
					if meter.effect:
						valid=valid and meter.effect.enabled==effect_expected and meter.effect.failure().is_empty()
						valid=valid and world.camera.compositor==meter.stack and meter.stack.compositor_effects.size()==1
					if enabled and lens==0:
						valid=valid and env.fog_depth_begin>=world.street.ARM.length()
					if not valid or records.get(key,pass_data)!=pass_data:
						printerr("Nonrepeatable or invalid atmosphere ",key," ",pass_data)
						quit(1)
						return
					records[key]=pass_data
					count+=1
	world.set_camera(2)
	for h in [390,720,1050,1260]:
		world.set_hour(h)
		var air=world.street
		var env=world.camera.environment
		var start=env.fog_depth_begin
		var end=env.fog_depth_end
		var density=env.fog_density
		for angle in [1.48,.78,.23,-.61]:
			air.pitch=angle
			var last=0.
			for y in range(0,591,5):
				var shift=air.flight_air(y)
				assert(shift>=last and env.fog_depth_end>env.fog_depth_begin)
				if angle<0 or y<=48:assert(shift==0.)
				if angle>1.4 and y>510:assert(shift>365.)
				last=shift
			air.flight_air(5.)
			assert(is_equal_approx(start,env.fog_depth_begin) and is_equal_approx(end,env.fog_depth_end))
			assert(is_equal_approx(density,env.fog_density))
			if air.lift_horizon and air.lift_air:
				assert(env.sky.sky_material.get_shader_parameter("horizon_dip")==0.)
				air.pitch=.25
				assert(air.flight_air(340.)>250.)
				assert(env.fog_density==1.)
				air.flight_air(5.)
				assert(is_equal_approx(density,env.fog_density))
	if world.meter.effect:
		for i in 10:await process_frame
		var stats=world.meter.effect.snapshot()
		if (stats.frames==0 or not stats.error.is_empty() or not stats.get("scene_edges_error","").is_empty()
				or (world.meter.cutting and stats.get("rim_bytes",0)!=32)
				or stats.get("scene_edges_active",false)!=(world.meter.edge_weight>0.)):
			printerr("Meter failed ",stats)
			quit(1)
			return
	print("Creek light states ",records.size()," visits ",count," private ",world.lighting.active," metered ",world.meter.effect!=null)
	world.queue_free()
	await process_frame
	quit()

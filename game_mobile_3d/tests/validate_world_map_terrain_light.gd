extends SceneTree
var failures:Array[String]=[]
var checks:=0
func _initialize()->void:call_deferred("run")
func check(ok:bool,message:String)->void:
	checks+=1
	if not ok:failures.append(message)

func check_dawn_shadow_grid(world: Node3D) -> void:
	const KEY := &"portable_shadow_grid"
	var review = world.showcase
	var sun: DirectionalLight3D = world.get_node("Sun")
	var slider := review._lighting_sliders.get(KEY) as HSlider
	check(slider != null and slider.editable and slider.value == 1., "Forest starts with the biome shadow grid")
	if slider == null:
		return
	var initial: float = review.hour
	for hour in [3.5, 4.45, 5., 6., 7., 12., 16.5, 19.5, 22.]:
		review.set_hour(hour)
		slider.value = 0.
		var base := sun.basis
		var power := sun.light_energy
		var blur := sun.shadow_blur
		var lamp: float = review._player_light.light_energy
		slider.value = 1.
		var live := sun.basis
		check(live.z.distance_to(base.z) < .000001 and sun.light_energy == power and sun.shadow_blur == blur
			and lamp == review._player_light.light_energy, "Shadow grid preserves sun and lamp at %s" % hour)
		if hour in [4.45, 5.]:
			var roll := rad_to_deg(base.x.signed_angle_to(live.x, base.z))
			check(roll > .5 and roll < 1.501, "Shallow dawn roll at %s" % hour)
			slider.value = .5
			check(absf(rad_to_deg(base.x.signed_angle_to(sun.basis.x, base.z)) - roll * .5) < .001, "Half roll")
			slider.value = 1.
			review.apply_time()
			check(live.is_equal_approx(sun.basis), "Changing strength cannot accumulate roll")
		else:
			check(live.is_equal_approx(base), "Outside dawn the Forest key stays unchanged at %s" % hour)
	review.set_hour(initial)

func check_noon_bounce(world: Node3D) -> void:
	var material: ShaderMaterial = world.look.terrain_materials[0][3]
	var noon_key: Vector3 = material.get_shader_parameter("terrain_key_radiance")
	var samples := PackedVector3Array()
	for tick in range(-25, 26):
		world.showcase.set_hour(12. + float(tick) * .01)
		await process_frame
		world.terrain_light.bind()
		samples.append(material.get_shader_parameter("terrain_key_radiance"))
	var max_step := 0.
	for i in range(1, samples.size()):
		max_step = maxf(max_step, samples[i].distance_to(samples[i - 1]))
	var peak := noon_key.length()
	check(peak > .001 and samples[25].is_equal_approx(noon_key), "Exact Noon retains baked terrain energy")
	check(max_step < .2 * peak, "Terrain energy changes smoothly around Noon (%f of peak)" % (max_step / maxf(peak, .0001)))
	world.showcase.set_hour(12.)
	await process_frame

func check_caster_matched_bounce(world: Node3D) -> void:
	var transport = world.terrain_light
	if not transport.has_method("set_day_bounce_layout"):
		check(false, "Terrain can consume a bake tied to the applied caster layout")
		return
	world.showcase.set_hour(16.5)
	await process_frame
	await process_frame
	check(transport.matched_day_bounce_active, "F5 selects the caster-matched bake")
	var corrected: ImageTexture3D = transport.day_bounce_texture
	var tree := world.find_child("BasinDaySpruce", true, false) as Node3D
	check(tree != null and corrected != null, "Matched tree and RGB9E5 texture are live")
	if tree == null or corrected == null:
		return
	var pose := tree.global_position
	tree.global_position += Vector3(.25, 0., 0.)
	transport._refresh_day_bounce()
	check(not transport.matched_day_bounce_active and transport.day_bounce_texture != corrected,
		"Moved caster switches to the original bake")
	tree.global_position = pose
	transport._refresh_day_bounce()
	check(transport.matched_day_bounce_active, "Restoring the verified caster resumes the correction")
	var region = transport._regional_sky.duplicate()
	var digest: String = region.sun_bounce_matched_layout_sha256
	check(region.load_matched_sun_bounce_texture("unknown") == null, "Unrecognized layout is rejected")
	var path: String = region.sun_bounce_matched_path
	region.sun_bounce_matched_path = path + ".missing"
	check(region.load_matched_sun_bounce_texture(digest) == null, "Missing alternate field is rejected")
	region.sun_bounce_matched_path = path
	region.sun_bounce_matched_sha256 = "0".repeat(64)
	check(region.load_matched_sun_bounce_texture(digest) == null, "Incorrect payload hash is rejected")
	region.sun_bounce_matched_sha256 = transport._regional_sky.sun_bounce_matched_sha256
	region.sun_bounce_sha256 = "0".repeat(64)
	check(region.load_matched_sun_bounce_texture(digest) == null, "Changed base field invalidates the correction")
	var afternoon = world.showcase.afternoon_lighting
	if afternoon.ready:
		check(afternoon.active and transport.day_bounce_texture == afternoon.terrain_texture,
			"Forest uses the matched afternoon field with the captured direction")
		world.showcase.set_atmosphere_review("haze")
		await process_frame
		check(not afternoon.active and transport.day_bounce_key == Vector4.ZERO,
			"Haze comparison clears the afternoon direction and terrain return")
		world.showcase.set_atmosphere_review("combined")
		await process_frame
		check(afternoon.active and transport.day_bounce_texture == afternoon.terrain_texture,
			"Combined comparison restores the verified afternoon field")
	world.showcase.set_hour(12.)
	await process_frame

func run()->void:
	var w=load("res://scenes/WorldMap.tscn").instantiate();root.add_child(w)
	await create_timer(.3).timeout
	check(w.look.has_method("set_terrain_review"),"Existing Look exposes independent terrain comparisons")
	check(w.get("terrain_light")!=null,"Existing map installs spatial terrain owner")
	if not w.look.has_method("set_terrain_review") or w.get("terrain_light")==null:
		w.free();print("TERRAIN_LIGHT checks=",checks," failures=",JSON.stringify(failures));quit(1);return
	var native:bool=RenderingServer.get_current_rendering_method()=="mobile" and RenderingServer.get_rendering_device()!=null
	var exporter=load("res://tools/export_world_map_terrain_light.gd")
	for chunk:Node3D in w.geometry.terrain_chunks:
		check(exporter.original_chunk_transform(chunk,w.geometry.CHUNK_SIZE),"Authoring accepts original translated chunks")
	var probe_chunk:=Node3D.new();probe_chunk.name="Terrain_-2_3";root.add_child(probe_chunk)
	probe_chunk.position=Vector3(-20,0,30)
	check(exporter.original_chunk_transform(probe_chunk,10),"Negative grid coordinates accepted")
	probe_chunk.position.x+=.25
	check(not exporter.original_chunk_transform(probe_chunk,10),"Moved authoring chunk rejected")
	probe_chunk.position.x-=.25;probe_chunk.rotation.y=.1
	check(not exporter.original_chunk_transform(probe_chunk,10),"Rotated authoring chunk rejected");probe_chunk.free()
	w.look.set_terrain_review("combined")
	check(w.terrain_light.is_active()==native,"Only supported Day configuration applies local lighting")
	for row in w.look.terrain_materials:
		var source:BaseMaterial3D=row[2];var m:ShaderMaterial=row[3]
		check(is_equal_approx(float(m.get_shader_parameter("native_specular")),source.metallic_specular),"Source specular is retained")
		check(is_equal_approx(float(m.get_shader_parameter("native_roughness")),source.roughness),"Source roughness is retained")
		var cut=w.geometry._make_cutaway_material(m)
		check(cut.get_shader_parameter("native_specular")==m.get_shader_parameter("native_specular"),"Cutaway retains PBR")
	if native:
		w.look.set_ground_bounce(false)
		check(w.terrain_light.is_active(),"Reflected sun toggle retains spatial sky")
		check(w.look.terrain_materials[0][3].get_shader_parameter("terrain_key_radiance")==Vector3.ZERO,"Shift F1 also gates new reflected sunlight")
		w.look.set_ground_bounce(true)
		check(w.terrain_light.error.is_empty(),"Cache validates all source data")
		check_dawn_shadow_grid(w)
		await check_stone_top_sky_color(w)
		await check_stone_tread_overcast_balance(w)
		await check_stone_tread_sky_headroom(w)
		await check_stone_wall_sky_balance(w)
		await check_stone_bounce_limit(w)
		await check_noon_bounce(w)
		await check_caster_matched_bounce(w)
		for energy in [0.,NAN,INF]:
			var probe=load("res://scripts/world_map_terrain_transport.gd").new();probe.level=w;probe.cache=w.terrain_light.cache.duplicate(true);probe.cache.set_meta("ambient_energy",energy)
			check(not probe._install() and "normalization" in probe.error,"Invalid normalization metadata fails closed");probe.free()
		var chunk:Node3D=w.geometry.terrain_chunks[0];var position:Vector3=chunk.position
		chunk.position.x+=.25;await process_frame;await process_frame
		check(not w.terrain_light.is_active(),"Changed world transform rejects stale transport")
		chunk.position=position;await process_frame;await process_frame
		check(w.terrain_light.is_active(),"Restored transform resumes transport")
		check(not w.look.ground_bounce_active(),"Legacy mineral bounce does not double count")
		w.showcase.set_hour(22.);await process_frame;await process_frame
		check(w.look.terrain_materials[0][3].get_shader_parameter("terrain_key_radiance")==Vector3.ZERO,"Night rejects cached Day sunlight")
		w.showcase.set_atmosphere_review("previous");await process_frame;await process_frame
		check(not w.terrain_light.is_active(),"Previous Night rejects unadapted Day transport")
		w.showcase.set_atmosphere_review("combined")
		w.showcase.set_hour(12.);await process_frame;await process_frame
		check(w.terrain_light.is_active(),"Noon restores local transport")
		w.look.set_stage(0);await process_frame
		check(not w.terrain_light.is_active(),"B restores baseline")
		w.look.set_stage(2);await process_frame
		await check_canopy_shadow_fill_redistribution(w)
	w.look.set_terrain_review("previous");await process_frame
	check(not w.terrain_light.is_active(),"Prior graphics remains inspectable")
	check(w.player.run_speed==7. and AudioServer.is_bus_mute(0),"Gameplay speed and mute retained")
	check(w.geometry.cells.size()==42996 and w.geometry.terrain_triangles==67694,"Map topology retained")
	w.free();print("TERRAIN_LIGHT checks=",checks," failures=",JSON.stringify(failures));quit(0 if failures.is_empty() else 1)

func check_canopy_shadow_fill_redistribution(world: Node3D) -> void:
	const STATE := &"applied_shadow_fill_redistribution"
	const CONTROL := &"canopy_ground_fill"
	var sky := world.get_node_or_null("SpruceSkyVisibility")
	if sky == null or not sky.proof_ready:
		return
	var was_visible: bool = world.grove.visible
	world.review_grove(true)
	world.showcase.set_hour(7.0)
	for cloud: float in [0.0, 0.45, 0.65, 1.0]:
		world.showcase.set_weather(cloud, 0.0)
		sky.refresh()
		var strength: Variant = sky.get(STATE)
		check(strength is float and is_equal_approx(strength, 1.0 - smoothstep(0.30, 0.78, cloud)),
			"Canopy shadow fill redistribution follows weather %s" % cloud)
	world.showcase.set_weather(0.0, 0.0)
	world.showcase.set_lighting_scale(CONTROL, 0.0)
	sky.refresh()
	check(sky.get(STATE) == 0.0, "Canopy shadow slider also disables redistribution")
	world.showcase.set_lighting_scale(CONTROL, 1.0)
	for hour: float in [12.0, 19.5, 22.0]:
		world.showcase.set_hour(hour)
		sky.refresh()
		check(sky.get(STATE) == 0.0, "Canopy shadow fill redistribution is inactive at %s" % hour)
	world.showcase.set_hour(7.0)
	world.set_grove_visible(false, world.player.global_position)
	sky.refresh()
	check(sky.get(STATE) == 0.0, "Unapplied canopy stops redistributing shadow fill")
	world.set_grove_visible(was_visible, world.player.global_position)
	world.showcase.set_hour(12.0)
	await process_frame

func check_stone_top_sky_color(w: Node) -> void:
	const CONTROL := &"stone_top_sky_color"
	const UNIFORM := "stone_top_sky_gain"
	var stone: ShaderMaterial
	for row in w.look.terrain_materials:
		if row[3].get_shader_parameter("ground_grade") == 3:
			stone = row[3]
			break
	check(stone != null and w.showcase._lighting_sliders.has(CONTROL), "WorldMap exposes upward stone sky color")
	if stone == null:
		return
	var expected := Vector2(pow(2., .23), pow(2., -.253))
	for hour in [7., 9., 12., 13.5, 16.5, 18.5, 19.5, 22.]:
		w.showcase.set_hour(hour)
		await process_frame
		var gain: Variant = stone.get_shader_parameter(UNIFORM)
		check(gain is Vector2 and gain.is_equal_approx(expected if hour in [9., 16.5] else Vector2.ZERO),
			"Stone sky color follows the Forest curve at %s" % hour)
	w.showcase.set_hour(16.5)
	await process_frame
	w.showcase.set_lighting_scale(CONTROL, 0.)
	check(stone.get_shader_parameter(UNIFORM) == Vector2.ZERO, "The live slider disables the stone color adjustment")
	w.showcase.set_lighting_scale(CONTROL, .5)
	var half_gain: Variant = stone.get_shader_parameter(UNIFORM)
	check(half_gain is Vector2 and half_gain.is_equal_approx(Vector2(sqrt(expected.x), sqrt(expected.y))),
		"The slider interpolates the stone color in stops")
	var path := "user://stone_sky_color_%d.cfg" % OS.get_process_id()
	check(w.showcase.save_lighting_mix(path) == OK, "The stone sky color is saved in the preset")
	w.showcase.set_lighting_scale(CONTROL, 0.)
	check(w.showcase.load_lighting_mix(path) == OK and stone.get_shader_parameter(UNIFORM) == half_gain,
		"The preset restores the same stone sky color")
	var config := ConfigFile.new()
	if config.load(path) == OK:
		config.set_value("recipe", "version", 235)
		config.erase_section_key("strengths", CONTROL)
		check(config.save(path) == OK and w.showcase.load_lighting_mix(path) == OK
			and stone.get_shader_parameter(UNIFORM) == Vector2.ZERO,
			"Prior presets preserve their original stone sky color")
	DirAccess.remove_absolute(path)
	w.showcase.reset_lighting_mix()
	check(stone.get_shader_parameter(UNIFORM) == expected, "Reset restores the biome stone color")
	w.showcase.set_hour(12.)
	await process_frame

func check_stone_tread_overcast_balance(w: Node) -> void:
	const CONTROL := &"stone_top_shadow_fill"
	const STATE := &"_stone_tread_overcast_mix"
	w.showcase.set_hour(16.5)
	for weather: float in [0., .55, .75, 1.]:
		w.showcase.set_weather(weather, 0.)
		await process_frame
		var value: Variant = w.showcase.get(STATE)
		check(value is float and is_equal_approx(value, .82 * smoothstep(.55, .95, weather)),
			"Stone tread fill responds smoothly to heavy overcast at %s" % weather)
	w.showcase.set_lighting_scale(CONTROL, 0.)
	check(w.showcase.get(STATE) == 0.,
		"The stone tread slider also disables the overcast adjustment")
	w.showcase.set_lighting_scale(CONTROL, 1.)
	for hour: float in [12., 19.5, 22.]:
		w.showcase.set_hour(hour)
		await process_frame
		check(w.showcase.get(STATE) == 0.,
			"Stone tread overcast adjustment is off at the protected hour %s" % hour)
	w.showcase.set_weather(0., 0.)
	w.showcase.set_hour(12.)
	await process_frame

func check_stone_wall_sky_balance(w: Node) -> void:
	const CONTROL := &"stone_wall_sky_balance"
	var stone: ShaderMaterial
	for row in w.look.terrain_materials:
		if row[3].get_shader_parameter("ground_grade") == 3:
			stone = row[3]
			break
	check(stone != null and w.showcase._lighting_sliders.has(CONTROL), "Forest exposes wall skylight balance")
	if stone == null:
		return
	w.showcase.set_hour(7.)
	await process_frame
	check(is_equal_approx(w.showcase.stone_wall_sky_balance_weight(), 1.), "Forest peaks at dawn")
	check(is_equal_approx(float(stone.get_shader_parameter(CONTROL)), 1.), "Default wall balance reaches the material")
	w.showcase.set_lighting_scale(CONTROL, .4)
	await process_frame
	check(is_equal_approx(float(stone.get_shader_parameter(CONTROL)), .4), "Wall setting updates the material")
	var path := "user://stone_wall_balance_%d.cfg" % OS.get_process_id()
	check(w.showcase.save_lighting_mix(path) == OK, "Save the wall balance preset")
	w.showcase.set_lighting_scale(CONTROL, 0.)
	check(w.showcase.load_lighting_mix(path) == OK, "Load the wall balance preset")
	await process_frame
	check(is_equal_approx(float(stone.get_shader_parameter(CONTROL)), .4), "Preset restores the wall balance strength")
	DirAccess.remove_absolute(path)
	w.showcase.reset_lighting_mix()
	for hour: float in [5.5, 6.25, 8.5, 9.25, 10., 12., 16.5, 19.5, 22.]:
		w.showcase.set_hour(hour)
		await process_frame
		var strength: float = stone.get_shader_parameter(CONTROL)
		if hour in [6.25, 8.5, 9.25]:
			check(strength > 0. and strength < 1., "Wall balance fades near dawn: " + str(hour))
		else:
			check(is_zero_approx(strength), "Wall balance is off outside dawn: " + str(hour))
	w.showcase.set_hour(12.)

func check_stone_bounce_limit(w: Node) -> void:
	const LIMIT := &"stone_bounce_limit"
	const FOCUS := &"day_stone_bounce_focus"
	var stone: ShaderMaterial
	for row in w.look.terrain_materials:
		if row[3].get_shader_parameter("ground_grade") == 3:
			stone = row[3]
			break
	check(stone != null, "Forest has an eligible stone material")
	if stone == null:
		return
	for hour: float in [7., 12., 14.5, 15.5, 16.5, 17.25, 18., 19.5, 22.]:
		w.showcase.set_hour(hour)
		await process_frame
		await process_frame
		var strength: float = stone.get_shader_parameter(LIMIT)
		if hour == 16.5:
			check(is_equal_approx(strength, 1.), "The limiter peaks at 16:30")
			var cutaway: ShaderMaterial = w.geometry._make_cutaway_material(stone)
			check(is_equal_approx(cutaway.get_shader_parameter(LIMIT), strength), "Cutaway inherits the limiter when created")
		elif hour in [15.5, 17.25]:
			check(strength > 0. and strength < 1., "The limiter fades smoothly at %s" % hour)
		else:
			check(is_zero_approx(strength), "Other phases retain authored bounce at %s" % hour)
	w.showcase.set_hour(16.5)
	await process_frame
	await process_frame
	var incident_key: Vector4 = stone.get_shader_parameter("day_bounce_key")
	w.showcase.set_lighting_scale(FOCUS, 0.)
	await process_frame
	check(stone.get_shader_parameter(LIMIT) == 0., "Turning off stone focus also turns off its limiter")
	check(incident_key != Vector4.ZERO and stone.get_shader_parameter("day_bounce_key") == incident_key,
		"Turning off extra focus preserves directional bounce")
	w.showcase.reset_lighting_mix()
	w.showcase.set_hour(12.)
	await process_frame

func check_stone_tread_sky_headroom(w: Node) -> void:
	const CONTROL := &"stone_tread_sky_headroom"
	const STATE := &"_stone_tread_sky_headroom"
	const LOCAL_SCALE := &"_stone_tread_local_sky_scale"
	w.showcase.set_hour(7.)
	await process_frame
	if not w.showcase._lighting_sliders.has(CONTROL):
		check(false, "The Forest tread sky control is present")
		w.showcase.set_hour(12.)
		return
	check(is_equal_approx(w.showcase.get(STATE), .85), "Default Forest recovers sky on open shaded treads")
	var local_scale: Variant = w.showcase.get(LOCAL_SCALE)
	check(local_scale is float and is_equal_approx(local_scale, .70),
		"Forest limits extra sky on less exposed treads")
	w.showcase.set_lighting_scale(CONTROL, .4)
	check(is_equal_approx(w.showcase.get(STATE), .34), "The tread sky control applies its requested strength")
	w.showcase.set_lighting_scale(&"stone_top_shadow_fill", 0.)
	check(w.showcase.get(STATE) == 0., "Tread sky requires the supported tread lighting")
	check(w.showcase.get(LOCAL_SCALE) == 1., "Disabled tread lighting releases the local sky limit")
	w.showcase.set_lighting_scale(&"stone_top_shadow_fill", 1.)
	check(is_equal_approx(w.showcase.get(STATE), .34), "Restoring tread lighting restores the selected strength")
	var path := "user://stone_tread_sky_%d.cfg" % OS.get_process_id()
	var config := ConfigFile.new()
	check(w.showcase.save_lighting_mix(path) == OK and config.load(path) == OK, "Save the tread sky preset")
	w.showcase.set_lighting_scale(CONTROL, 0.)
	check(w.showcase.load_lighting_mix(path) == OK and is_equal_approx(w.showcase.get(STATE), .34),
		"Restoring the preset restores the tread sky strength")
	config.set_value("recipe", "version", 238)
	if config.has_section_key("strengths", CONTROL):
		config.erase_section_key("strengths", CONTROL)
	check(config.save(path) == OK and w.showcase.load_lighting_mix(path) == OK and w.showcase.get(STATE) == 0.,
		"Older recipes keep their original tread response")
	DirAccess.remove_absolute(path)
	w.showcase.reset_lighting_mix()
	for hour: float in [12., 19.5, 22.]:
		w.showcase.set_hour(hour)
		await process_frame
		check(w.showcase.get(STATE) == 0., "Protected hour keeps the existing tread light")
		check(w.showcase.get(LOCAL_SCALE) == 1., "Protected hour keeps the local sky limit neutral")
	w.showcase.set_hour(12.)

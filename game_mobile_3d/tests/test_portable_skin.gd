extends SceneTree
## Local editor integration test. Requires the same verified skins as test_world_map_skin.gd.
const REVIEW := preload("res://scenes/dev/OverworldSkinReview.tscn")
const MEADOW := preload("res://assets/graphics/biomes/meadow.tres")
const WOODLAND := preload("res://assets/graphics/biomes/humid_woodland.tres")
var failures: Array[String] = []

func _initialize() -> void:
	run.call_deferred()

func frames(count: int) -> void:
	for i in count:
		await RenderingServer.frame_post_draw

func check(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)

func run() -> void:
	var w = REVIEW.instantiate()
	root.add_child(w)
	current_scene = w
	await frames(18)
	var s = w.showcase
	var c = w.biome_controller
	var picker: OptionButton = s._skin_picker
	var fallback: bool = w.is_device_review() or OS.get_environment("GAF_SHOWCASE_PLAYER") == "original"
	check(w.map_ready and c != null and not s.private_primary and not w.player_light.cache_ready,
		"Imported terrain stays independent of Forest transport")
	if fallback:
		check(picker == null and w.player.get("primary_ready") == null and w.player.is_physics_processing(),
			"Device and original review retain the portable controller")
	else:
		check(picker != null and c._skin_slider != null and w.player.get("primary_ready") == true,
			"The editor preview requires the local rig and Forward Mobile")
		if picker != null and c._skin_slider != null:
			await exercise(w, picker)
	w.free()
	await process_frame
	print("PORTABLE_SKIN failures=", failures)
	quit(int(not failures.is_empty()))

func exercise(w, picker: OptionButton) -> void:
	var s = w.showcase
	var c = w.biome_controller
	var player = w.player
	var slider: HSlider = c._skin_slider
	check(s._settings._widgets.get("player-skin") == picker and s._settings._widgets.get("survivor_lamp_wrap") == slider,
		"Settings expose both controls")
	var spread: HSlider = c._sabre_slider
	var blade: ShaderMaterial = w.look.player_material.sabre
	check(spread != null and blade != null and s._settings._widgets.get("sabre_sun_spread") == spread, "Blade controls")
	if spread == null or blade == null: return
	s.set_hour(7.)
	await frames(12)
	check(spread.editable and is_equal_approx(blade.get_shader_parameter("sabre_sun").w, WOODLAND.sabre_sun_spread), "Morning reflection")
	spread.drag_started.emit()
	spread.value = 0.
	spread.drag_ended.emit(true)
	check(blade.get_shader_parameter("sabre_sun") == Vector4.ZERO, "Disable reflection softening")
	s._settings._undo_last()
	check(spread.value == 1. and blade.get_shader_parameter("sabre_sun").w > 0., "Undo blade setting")
	for k in range(2, 9):
		picker.select(k)
		picker.item_selected.emit(k)
		await frames(2)
		var face = s._survivors[k].meshes[0].get_active_material(0)
		for h in [16.5, 12., 22., 7.]:
			s.set_hour(h)
			await frames(2)
			var sky: Vector4 = face.get_shader_parameter("survivor_face_sky")
			var hair: Vector3 = face.get_shader_parameter("survivor_hair_sky")
			var key: Vector3 = w.get_node("Sun").global_basis.z
			if h == 12.:
				var ground = c._actor_ground_light
				check(ground.is_processing() and not ground.is_physics_processing(), "Noon sky without ground taps %d" % k)
				check(ground._spots.all(func(l): return not l.visible), "No noon lamps %d" % k)
			if h in [7., 12., 16.5]:
				check(hair.is_finite() and hair[hair.min_axis_index()] > 0., "Tinted hair daylight %d %s" % [k,h])
				check(sky.w > 0. and Vector3(sky.x, sky.y, sky.z).is_equal_approx(key), "Face sky follows key %d %s" % [k,h])
			else:
				check(hair == Vector3.ZERO, "Neutral hair %d %s" % [k,h])
				check(sky == Vector4.ZERO, "Neutral sky wrap %d %s" % [k,h])
		s.set_lighting_scale(&"actor_sun_return", 0.)
		check(face.get_shader_parameter("survivor_hair_sky") == Vector3.ZERO, "Disable hair %d" % k)
		check(face.get_shader_parameter("survivor_face_sky") == Vector4.ZERO, "Disable sky wrap %d" % k)
		s.set_lighting_scale(&"actor_sun_return", 1.)
	s.set_hour(12.)
	var light = c._actor_ground_light
	# Check the incoming sky signal before terrain occlusion at a fixed pose.
	var midday: float = light._face_sky.w
	for minute in [554, 901]:
		s.set_hour(minute / 60.)
		check(midday > 0. and light._face_sky.w >= midday * .95, "Sky handoff at minute %d" % minute)
	s.set_hour(12.)
	s.set_lighting_scale(&"actor_sun_return", 0.)
	check(not light.is_processing() and light._hair_bound == Vector3.ZERO, "Noon slider off")
	s.set_lighting_scale(&"actor_sun_return", 1.)
	check(light.is_processing() and light._hair_bound.length() > 0., "Noon slider restore")
	c.set_quality(c.Quality.BALANCED)
	check(not light.is_processing() and light._hair_bound == Vector3.ZERO, "Balanced skips noon wrap")
	c.set_quality(c.Quality.FULL)
	c.set_profile(MEADOW)
	check(not light.is_processing() and light._hair_bound == Vector3.ZERO, "Neutral biome skips noon wrap")
	c.set_profile(WOODLAND)
	player.scripted_input = true
	s.set_hour(22.)
	await frames(30)
	check(c._belt == player.lantern and c._belt.lit and c._player_pool.visible, "Single rig lantern follows the biome")
	for k in [1,2,3,4,5,6,7,8,0,6]:
		picker.select(k)
		picker.item_selected.emit(k)
		await frames(3)
		check(s._active_skin == k and player.lantern.visible == (k != 1), "Select %d and keep only its fixture" % k)
		if k < 2 or not s._survivors.has(k):
			continue
		for mesh in s._survivors[k].meshes:
			var mat := mesh.get_active_material(0) as ShaderMaterial
			check(mesh.get_layer_mask_value(20) and mat != null and mat.get_shader_parameter("survivor_response") == true
				and mat.get_shader_parameter("skin_wrap_enabled") == true, "Biome and material response %s" % mesh.name)
	if not s._survivors.has(6):
		return
	var body: MeshInstance3D = s._survivors[6].meshes[0]
	var mat := body.get_active_material(0) as ShaderMaterial
	if mat == null:
		return
	var full: Vector3 = mat.get_shader_parameter("survivor_lamp_return")
	check(full.x > full.y and full.y > 0., "Warm floor return at night")
	slider.drag_started.emit()
	slider.value = 0.
	slider.drag_ended.emit(true)
	check(mat.get_shader_parameter("survivor_lamp_return") == Vector3.ZERO, "Live disable")
	s._settings._undo_last()
	check(slider.value == 1. and mat.get_shader_parameter("survivor_lamp_return") == full, "Undo")
	var path := "user://portable-skin-%d.cfg" % OS.get_process_id()
	spread.value = .65
	slider.value = .5
	check(s.save_lighting_mix(path) == OK, "Save")
	spread.value = 0.
	c.set_profile(MEADOW)
	await frames(5)
	check(not slider.editable and mat.get_shader_parameter("survivor_lamp_return") == Vector3.ZERO, "Neutral preset")
	slider.value = 0.
	check(s.load_lighting_mix(path) == OK and c._profile == WOODLAND and slider.value == .5, "Load and switch back")
	check(is_equal_approx(spread.value, .65) and blade.get_shader_parameter("sabre_sun") == Vector4.ZERO, "Restore setting at night")
	DirAccess.remove_absolute(path)
	await frames(24)
	check(mat.get_shader_parameter("survivor_lamp_return").x > 0., "Re-enter after preset switch")
	for mode in [1,0,2]:
		c.set_quality(mode)
		await frames(12)
		check((mat.get_shader_parameter("survivor_lamp_return").x > 0.) == (mode == 2), "Budget %s" % mode)
	await exercise_night_return(w, picker, mat)
	w.set_reference_look(false)
	await frames(3)
	check(not body.get_active_material(0) is ShaderMaterial, "Native material comparison")
	w.set_reference_look(true)
	s.set_hour(12.)
	await frames(12)
	check(blade.get_shader_parameter("sabre_sun") == Vector4.ZERO, "Preserve noon response")
	check(body.get_active_material(0) == mat and mat.get_shader_parameter("survivor_lamp_return") == Vector3.ZERO,
		"No stale night response at noon")
	s.set_hour(22.)
	var start: Vector3 = player.position
	player.requested_direction = Vector2.RIGHT
	player.requested_run = true
	# Measure locomotion over physics ticks even when rendering uncapped.
	for tick in 20:
		await physics_frame
	await frames(2)
	check(player.position.distance_to(start) > .3 and s._survivors[6].visible, "Moving with the selected skin")
	check(c._belt.global_position.distance_to(player.render_presenter.display_world[c._belt.spine] * c._belt.mount_offset) < .002,
		"Belt tracks the interpolated spine")


func exercise_night_return(w, picker: OptionButton, face: ShaderMaterial) -> void:
	var s = w.showcase
	var c = w.biome_controller
	var scale: HSlider = c._actor_ground_slider
	c.set_quality(c.Quality.ESSENTIAL)
	var fill: Vector3 = face.get_shader_parameter("portable_night_return")
	check(fill.x > fill.y and fill.y > 0. and fill.z == 0. and scale.editable, "Recover night color under blue sky")
	for k in 9:
		picker.select(k)
		picker.item_selected.emit(k)
		await frames(2)
		var seen := false
		for item: Array in w.look.actor_materials:
			if not item[0].is_visible_in_tree():
				continue
			var adapter := item[0].get_active_material(item[1]) as ShaderMaterial
			if adapter != null and adapter.get_shader_parameter("portable_night_return") == fill:
				seen = true
		check(seen, "Night response follows slot %d" % k)
	picker.select(6)
	picker.item_selected.emit(6)
	scale.drag_started.emit()
	scale.value = 0.
	scale.drag_ended.emit(true)
	check(face.get_shader_parameter("portable_night_return") == Vector3.ZERO, "Disable night color")
	s._settings._undo_last()
	check(face.get_shader_parameter("portable_night_return") == fill, "Undo night color")
	c.set_profile(MEADOW)
	check(face.get_shader_parameter("portable_night_return") == Vector3.ZERO, "Clear on neutral biome")
	c.set_profile(WOODLAND)
	for h in [0., 7., 12., 16.5, 19.5, 22.]:
		s.set_hour(h)
		var active: Vector3 = face.get_shader_parameter("portable_night_return")
		check((active.length() > 0.) == (h == 0. or h >= 19.5), "Night return at %s" % h)
		check(not c._player_pool.visible and not c._actor_ground_light.is_physics_processing(),
			"Essential stays within the lighting budget")
	c.set_quality(c.Quality.FULL)
	check(face.get_shader_parameter("portable_night_return") == Vector3.ZERO, "Full owns its lamp response")

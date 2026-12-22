extends SceneTree

var failures: Array[String]

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)

func draw(count: int) -> void:
	for index in count:
		await process_frame
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw

func check_cue_leaf_fill(world: Node) -> void:
	const KEY := &"cue_leaf_fill"
	var s = world.showcase
	var grove = world.grove
	var slider := s._lighting_sliders.get(KEY) as HSlider
	check(slider != null and slider.editable and slider.value == 1., "Forest leaf gap control")
	if slider == null: return
	s.set_hour(7.)
	world.sync_canopy_player_cue()
	var state := Vector2(grove.player_cue_weight, grove.trunk_reveal)
	check(grove.cue_leaf_fill == 1., "Leaf repair active on low sun")
	slider.drag_started.emit()
	slider.value = .5
	slider.drag_ended.emit(true)
	for mat in [grove._canopy_appearance, grove._spruce_appearance]:
		if mat == grove._spruce_appearance and not grove.spruce_available(): continue
		check(mat.get_shader_parameter("cue_leaf_fill") == .5 and mat.get_shader_parameter("spruce_leaf_mips") != null,
			"Visible tree uses leaf-only color at partial strength")
	for mat in [grove._canopy_shadow, grove._spruce_shadow]:
		check(not mat.get_shader_parameter("cue_leaf_fill"), "Shadow mask remains intact")
	s._settings._undo_last()
	check(grove.cue_leaf_fill == 1., "Undo leaf repair")
	var path := "user://test-canopy-gaps-%s.cfg" % OS.get_process_id()
	check(s.save_lighting_mix(path) == OK, "Save leaf repair")
	slider.value = 0.
	check(grove.cue_leaf_fill == 0. and state == Vector2(grove.player_cue_weight, grove.trunk_reveal), "Independent of trunk and stencil weight")
	check(s.load_lighting_mix(path) == OK and grove.cue_leaf_fill == 1., "Restore leaf repair")
	var cfg := ConfigFile.new()
	if cfg.load(path) == OK:
		cfg.set_value("recipe", "version", 288)
		cfg.erase_section_key("strengths", String(KEY))
		check(cfg.save(path) == OK and s.load_lighting_mix(path) == OK and grove.cue_leaf_fill == 0., "Older recipes preserve holes")
	DirAccess.remove_absolute(path)
	s.set_lighting_scale(KEY, 1.)
	s.set_hour(12.)
	world.sync_canopy_player_cue()
	check(grove.cue_leaf_fill == 0., "No leaf repair at noon")

func check_trunk_reveal(world: Node) -> void:
	const KEY := &"trunk_reveal"
	var s = world.showcase
	var grove = world.grove
	var slider := s._lighting_sliders.get(KEY) as HSlider
	check(slider != null and slider.editable and slider.value == 1., "Trunk reveal default")
	if slider == null:
		return
	s.set_hour(22.)
	world.sync_canopy_player_cue()
	check(grove.trunk_reveal == 1., "Foreground trees follow the biome setting")
	if grove.spruce_visible() and not grove._spruce_trunks.is_empty():
		var camera: Camera3D = world.get_node("Camera3D")
		var base: Vector3 = grove._spruce_trunks[0].get_parent_node_3d().global_position
		var axis := camera.global_basis.z.slide(Vector3.UP).normalized()
		var original_zoom := camera.size
		grove.update_focus(camera, base - axis * 2.5, true)
		var band: Vector4 = grove.trunk_filter(camera)
		var projected := camera.unproject_position(base) / camera.get_viewport().get_visible_rect().size
		check(band.w > .99 and is_equal_approx(band.x, projected.x) and band.y > grove.trunk_filter_top,
			"Partial trunk filter aligns with the projected tree")
		camera.size *= 2.
		check(is_equal_approx(grove.trunk_filter(camera).z * 2., band.z), "Filter span follows zoom")
		camera.size = original_zoom
		grove.update_focus(camera, base + axis * 2.5, true)
		check(grove.trunk_filter(camera) == Vector4.ZERO, "Trees behind the actor do not soften the view")
		grove.update_focus(camera, base - axis * 2.5, false)
		check(grove.trunk_filter(camera) == Vector4.ZERO, "Overview disables trunk filtering")
		grove.update_focus(camera, world.player.global_position, world.view_mode == "gameplay")
	slider.value = .5
	world.look.refresh_grove_lighting()
	for mat: ShaderMaterial in grove.visible_shading_materials():
		check(mat.get_shader_parameter("trunk_reveal") == .5, "Tree fade survives material rebinding")
	var path := "user://test-trunk-reveal-%s.cfg" % OS.get_process_id()
	check(s.save_lighting_mix(path) == OK, "Save trunk reveal")
	slider.value = 0.
	check(grove.trunk_reveal == 0. and grove.player_cue_weight == 1., "Return to silhouette only")
	check(s.load_lighting_mix(path) == OK and slider.value == .5, "Restore trunk reveal")
	var profile = s._biome_profile
	s._biome_profile = profile.duplicate()
	for value in [0., NAN]:
		s._biome_profile.trunk_reveal = value
		world.sync_canopy_player_cue()
		check(not s._cue_control_available(KEY) and grove.trunk_reveal == 0., "Optional biome control")
	s._biome_profile = profile
	var cfg := ConfigFile.new()
	if cfg.load(path) == OK:
		cfg.set_value("recipe", "version", 285)
		cfg.erase_section_key("strengths", String(KEY))
		check(cfg.save(path) == OK and s.load_lighting_mix(path) == OK and slider.value == 0.,
			"Old presets retain silhouette only")
	DirAccess.remove_absolute(path)
	s.set_lighting_scale(KEY, 1.)
	s.set_hour(12.)
	world.sync_canopy_player_cue()
	check(grove.trunk_reveal == 0., "Preserve noon")

func check_canopy_transition(world: Node) -> void:
	const KEY := &"canopy_cue_transition"
	var s = world.showcase
	var grove = world.grove
	var slider := s._lighting_sliders.get(KEY) as HSlider
	check(slider != null and slider.editable and slider.value == 1., "Progressive reveal is available by default")
	if slider == null:
		return
	for hour in [11.5, 11.75, 12., 12.25, 12.5, 22.]:
		s.set_hour(hour)
		world.sync_canopy_player_cue()
		var halfway: bool = hour == 11.75 or hour == 12.25
		var expected := Vector3(.5, 1., 1.) if halfway else Vector3.ZERO
		check(grove.player_cue_transition == expected, "Symmetric reveal at %s" % hour)
		check(is_equal_approx(grove.player_cue_weight, .5 if halfway else (0. if hour == 12. else 1.)),
			"Preserve the existing silhouette timing at %s" % hour)
	s.set_hour(11.75)
	world.sync_canopy_player_cue()
	s.set_lighting_scale(&"canopy_player_cue", .5)
	slider.value = .5
	check(grove.player_cue_transition == Vector3(.5, .5, .5) and is_equal_approx(grove.player_cue_weight, .25),
		"Changing the silhouette or reveal strength at a fixed time keeps the edge in place")
	world.look.refresh_grove_lighting()
	for mat: ShaderMaterial in grove.visible_shading_materials():
		check(mat.get_shader_parameter("player_cue_transition") == grove.player_cue_transition,
			"Rebinding grove materials restores the reveal")
	s.set_lighting_scale(&"canopy_player_cue", 1.)
	var path := "user://test-canopy-transition-%s.cfg" % OS.get_process_id()
	check(s.save_lighting_mix(path) == OK, "Save the reveal mix")
	slider.value = 0.
	check(grove.player_cue_transition == Vector3.ZERO and grove.player_cue_weight == .5, "Restore uniform fade")
	check(s.load_lighting_mix(path) == OK and slider.value == .5, "Restore the reveal slider")
	var profile = s._biome_profile
	s._biome_profile = profile.duplicate()
	for value in [0., NAN]:
		s._biome_profile.canopy_cue_transition = value
		world.sync_canopy_player_cue()
		check(not s._cue_control_available(KEY) and grove.player_cue_transition == Vector3.ZERO,
			"Missing or invalid biome mix keeps the uniform fade")
	s._biome_profile = profile
	var cfg := ConfigFile.new()
	if cfg.load(path) == OK:
		cfg.set_value("recipe", "version", 282)
		cfg.erase_section_key("strengths", String(KEY))
		check(cfg.save(path) == OK and s.load_lighting_mix(path) == OK and slider.value == 0.,
			"Older mixes preserve the uniform fade")
	DirAccess.remove_absolute(path)
	s.set_lighting_scale(KEY, 1.)
	s.set_hour(12.)
	world.sync_canopy_player_cue()

func check_canopy_shape(world) -> void:
	const KEY := &"canopy_cue_shape"
	var cue = world.canopy_player_cue
	var s = world.showcase
	var slider := s._lighting_sliders.get(KEY) as HSlider
	check(slider != null and slider.editable and slider.value == 1., "Canopy shading is available by default")
	if slider == null:
		return
	for hour in [0., 3.75, 4.5, 5.5, 7., 9., 12., 12. + 1e-13, 16.5, 18.5, 19.5, 22., 23.999]:
		s.set_hour(hour)
		world.sync_canopy_player_cue()
		var expected: bool = not is_equal_approx(hour, 12.) and hour > 3.75 and hour < 19.5
		check((cue.night_relief.x > .0001) == (hour < 5.5 or hour > 16.5),
			"Night gradient follows the two handoffs at %s" % hour)
		if hour >= 19.5 or hour <= 3.75:
			check(is_equal_approx(cue.night_relief.x, 1.), "Stable shape through midnight")
		if is_equal_approx(hour, 12.):
			check(cue.weight == 0. and cue.meshes.all(func(proxy): return not proxy.visible),
				"Clock drift at noon does not submit invisible proxies")
		check((cue.shape_weight > 0.) == expected, "Shading follows the biome and respects Noon at %s" % hour)
		if expected or cue.night_relief.x > .0001:
			var camera: Camera3D = world.get_node("Camera3D")
			var center: Vector3 = world.presentation.player_position() + Vector3.UP
			check(absf(cue.night_relief.y - camera.to_local(center).y) < .0021,
				"Day and night shading stay centered on the rendered pose at %s" % hour)
		else:
			check(cue.night_relief == Vector2.ZERO, "No stale projection at noon")
		for mat in cue._cue_materials:
			check(is_equal_approx(mat.get_shader_parameter("shape_weight"), cue.shape_weight),
				"Both skins receive the same cue at %s" % hour)
			check(mat.get_shader_parameter("night_relief") == cue.night_relief, "One gradient across equipment")
	s.set_hour(9.)
	world.sync_canopy_player_cue()
	var coverage: float = world.grove.player_cue_weight
	slider.value = .5
	check(is_equal_approx(cue.shape_weight, .5) and world.grove.player_cue_weight == coverage,
		"Live slider shades the silhouette without changing the tree opening")
	var path := "user://test-canopy-shape-%s.cfg" % OS.get_process_id()
	check(s.save_lighting_mix(path) == OK, "Save the canopy slider")
	slider.value = 0.
	check(cue.shape_weight == 0. and cue.night_relief == Vector2.ZERO and cue.weight > 0., "Zero restores the flat cue")
	check(s.load_lighting_mix(path) == OK and slider.value == .5, "Reload the canopy slider")
	s.set_hour(22.)
	world.sync_canopy_player_cue()
	check(is_equal_approx(cue.night_relief.x, .5), "Saved slider also controls the night gradient")
	slider.value = 0.
	check(cue.night_relief == Vector2.ZERO and cue.weight > 0., "Night comparison retains the original silhouette")
	slider.value = 1.
	var profile = s._biome_profile
	s._biome_profile = profile.duplicate()
	s._biome_profile.canopy_cue_night_by_hour = null
	world.sync_canopy_player_cue()
	check(cue.night_relief == Vector2.ZERO, "Biomes without a night curve keep the original cue")
	s._biome_profile = profile
	world.sync_canopy_player_cue()
	var cfg := ConfigFile.new()
	if cfg.load(path) == OK:
		cfg.set_value("recipe", "version", 264)
		cfg.erase_section_key("strengths", String(KEY))
		check(cfg.save(path) == OK and s.load_lighting_mix(path) == OK and slider.value == 0.,
			"Existing presets keep their original silhouette")
	DirAccess.remove_absolute(path)
	s.set_lighting_scale(KEY, 1.)
	s.set_hour(12.)
	world.sync_canopy_player_cue()

func check_canopy_tint(world: Node) -> void:
	const KEY := &"canopy_cue_tint"
	var s = world.showcase
	var cue = world.canopy_player_cue
	var slider := s._lighting_sliders.get(KEY) as HSlider
	check(slider != null and slider.editable and slider.value == 1., "Forest night cue tint defaults on")
	if slider == null:
		return
	var biome = s._biome_profile
	var fallback = biome.duplicate()
	fallback.canopy_cue_tint_by_hour = null
	check(fallback.canopy_tint(22., 1.) == Vector3.ONE, "Missing biome curve leaves the source tint alone")
	check(biome.canopy_tint(0., 1.) == biome.canopy_tint(24., 1.), "Cue tint wraps at midnight")
	for hour in [0., 4.5, 6., 7., 12., 16.5, 18.5, 19.5, 22.]:
		s.set_hour(hour)
		world.sync_canopy_player_cue()
		var expected: Vector3 = biome.canopy_tint(hour, 1.)
		check((expected == Vector3.ONE) == (hour >= 7. and hour <= 16.5), "Preserve daytime tint at %s" % hour)
		if hour in [7., 16.5]:
			expected = Vector3(1.9, 1.93, 2.2)
		elif hour == 6.:
			expected *= Vector3.ONE.lerp(biome.canopy_day_gain, smoothstep(5.5, 7., hour))
		check(cue.cue_tint.is_equal_approx(expected), "Cue follows the biome at %s" % hour)
		for mat in cue._cue_materials:
			check(mat.get_shader_parameter("cue_tint").is_equal_approx(expected), "Both skins receive the same canopy tint")
	var coverage := Vector2(cue.opacity_weight, world.grove.player_cue_weight)
	slider.drag_started.emit()
	slider.value = .5
	slider.drag_ended.emit(true)
	check(cue.cue_tint.is_equal_approx(Vector3.ONE.lerp(biome.canopy_cue_tint, .5)), "Half tint blends in linear RGB")
	s._settings._undo_last()
	check(slider.value == 1. and cue.cue_tint == biome.canopy_cue_tint, "Undo restores the cue tint")
	var path := "user://test-canopy-tone-%s.cfg" % OS.get_process_id()
	check(s.save_lighting_mix(path) == OK, "Save canopy tint")
	slider.value = 0.
	check(cue.cue_tint == Vector3.ONE and coverage == Vector2(cue.opacity_weight, world.grove.player_cue_weight),
		"Disabling tint preserves opacity and the tree opening")
	check(s.load_lighting_mix(path) == OK and slider.value == 1. and cue.cue_tint == biome.canopy_cue_tint,
		"Reload canopy tint immediately")
	var cfg := ConfigFile.new()
	if cfg.load(path) == OK:
		cfg.set_value("recipe", "version", 273)
		cfg.erase_section_key("strengths", String(KEY))
		check(cfg.save(path) == OK and s.load_lighting_mix(path) == OK and slider.value == 0. and cue.cue_tint == Vector3.ONE,
			"Earlier recipes preserve their original night color")
	DirAccess.remove_absolute(path)
	s.set_lighting_scale(KEY, 1.)
	s.set_hour(12.)
	world.sync_canopy_player_cue()

	var day := s._lighting_sliders.get(&"canopy_day_gain") as HSlider
	check(day != null and day.editable and day.value == 1., "Daylight cue enabled")
	if day == null: return
	s.set_hour(7.)
	world.sync_canopy_player_cue()
	var opening := Vector2(cue.opacity_weight, world.grove.player_cue_weight)
	day.drag_started.emit()
	day.value = .5
	day.drag_ended.emit(true)
	check(cue.cue_tint.is_equal_approx(Vector3.ONE.lerp(biome.canopy_day_gain, .5)), "Daytime slider blends immediately")
	s._settings._undo_last()
	check(day.value == 1. and cue.cue_tint == biome.canopy_day_gain, "Undo daytime gain")
	check(s.save_lighting_mix(path) == OK, "Save daytime gain")
	day.value = 0.
	check(cue.cue_tint == Vector3.ONE and opening == Vector2(cue.opacity_weight, world.grove.player_cue_weight), "Restore original day without opening leaves")
	check(s.load_lighting_mix(path) == OK and cue.cue_tint == biome.canopy_day_gain, "Restore daytime recipe")
	if cfg.load(path) == OK:
		cfg.set_value("recipe", "version", 287)
		cfg.erase_section_key("strengths", "canopy_day_gain")
		check(cfg.save(path) == OK and s.load_lighting_mix(path) == OK and day.value == 0. and cue.cue_tint == Vector3.ONE, "Preserve v287 daylight")
	DirAccess.remove_absolute(path)
	s.set_lighting_scale(&"canopy_day_gain", 1.)
	s.set_hour(12.)
	world.sync_canopy_player_cue()

func check_canopy_lift(world: Node) -> void:
	const KEY := &"canopy_cue_lift"
	var s = world.showcase
	var cue = world.canopy_player_cue
	var slider := s._lighting_sliders.get(KEY) as HSlider
	check(slider != null and slider.editable and slider.value == 1., "Forest night silhouette lift defaults on")
	if slider == null:
		return
	var biome = s._biome_profile
	var fallback = biome.duplicate()
	fallback.canopy_cue_lift_by_hour = null
	check(fallback.canopy_response(22., 1.) == Vector2.ONE, "No curve leaves the silhouette unchanged")
	check(biome.canopy_response(0., 1.) == biome.canopy_response(24., 1.), "Lift wraps at midnight")
	check(biome.canopy_response(NAN, 1.) == Vector2.ONE, "Invalid clock cannot poison the shader")
	for hour in [0., 4.5, 7., 12., 16.5, 18.5, 19.5, 22.]:
		s.set_hour(hour)
		world.sync_canopy_player_cue()
		var expected: Vector2 = biome.canopy_response(hour, 1.)
		check((expected == Vector2.ONE) == (hour >= 7. and hour <= 16.5), "Preserve daytime lift at %s" % hour)
		check(cue.cue_response == expected, "Cue follows the biome response at %s" % hour)
		for mat in cue._cue_materials:
			check(mat.get_shader_parameter("cue_response") == expected, "All actor surfaces share the lift")
	var coverage := Vector2(cue.opacity_weight, world.grove.player_cue_weight)
	slider.drag_started.emit()
	slider.value = .5
	slider.drag_ended.emit(true)
	check(cue.cue_response.is_equal_approx(Vector2.ONE.lerp(biome.canopy_cue_response, .5)), "Half lift blends both controls")
	s._settings._undo_last()
	check(slider.value == 1. and cue.cue_response == biome.canopy_cue_response, "Undo restores the lift")
	var path := "user://test-canopy-lift-%s.cfg" % OS.get_process_id()
	check(s.save_lighting_mix(path) == OK, "Save canopy lift")
	slider.value = 0.
	check(cue.cue_response == Vector2.ONE and coverage == Vector2(cue.opacity_weight, world.grove.player_cue_weight),
		"Disabling lift preserves opacity and the tree opening")
	check(s.load_lighting_mix(path) == OK and slider.value == 1. and cue.cue_response == biome.canopy_cue_response,
		"Reload canopy lift immediately")
	var cfg := ConfigFile.new()
	if cfg.load(path) == OK:
		cfg.set_value("recipe", "version", 286)
		cfg.erase_section_key("strengths", String(KEY))
		check(cfg.save(path) == OK and s.load_lighting_mix(path) == OK and slider.value == 0. and cue.cue_response == Vector2.ONE,
			"Earlier recipes keep their original silhouette brightness")
	DirAccess.remove_absolute(path)
	s.set_lighting_scale(KEY, 1.)
	s.set_hour(12.)
	world.sync_canopy_player_cue()

func check_canopy_contact(world: Node) -> void:
	# Three points along the same Forest crown. Freeze the pose and change
	# only proxy opacity so wind, lighting and the tree opening stay identical.
	root.size = Vector2i(960, 540)
	world.get_node("HUD").hide()
	world.showcase.cycle_enabled = false
	world.presentation.set_enabled(false)
	world.player.set_physics_process(false)
	world.look.freeze_motion(10.)
	world.showcase.set_hour(19.5)
	world.showcase.set_weather(0., 0.)
	var cue = world.canopy_player_cue
	var counts: Array[int] = []
	# Face across the camera ray. At the crown edge the old depth bias
	# retained ~12% of the full cue, compared with ~45% at contact.
	world.player.visual.rotation.y = PI / 2.
	for point in [Vector2(-4.39, -4.21), Vector2(-3.07, -2.45), Vector2(-2.11, -1.17)]:
		var y: float = world.surface_height(point.x, point.y) + .001
		world.player.position = Vector3(point.x, y, point.y)
		world.player.reset_physics_interpolation()
		world.player.render_presenter.reset_history()
		world._camera_ground_y = y
		world._camera_size_target = 10.
		world.set_review_view("gameplay")
		await draw(12)
		world.process_mode = Node.PROCESS_MODE_DISABLED
		world.showcase.mist.set_process(false)
		var pair: Array[Image] = []
		for opacity in [0., cue.opacity_weight]:
			for material in cue._cue_materials:
				material.set_shader_parameter("cue_weight", opacity)
			await draw(3)
			var frame := root.get_texture().get_image()
			pair.append(frame.get_region(Rect2i(frame.get_size() / 2 - Vector2i(100, 114), Vector2i(200, 190))))
		var changed := 0
		for y_px in 190:
			for x_px in 200:
				var delta := pair[0].get_pixel(x_px, y_px).linear_to_srgb() - pair[1].get_pixel(x_px, y_px).linear_to_srgb()
				if maxf(absf(delta.r), maxf(absf(delta.g), absf(delta.b))) > .04:
					changed += 1
		counts.append(changed)
		world.process_mode = Node.PROCESS_MODE_INHERIT
		world.showcase.mist.set_process(true)
	check(counts[0] > 0 and counts[1] > counts[0] * .3 and counts[2] == 0,
		"Kai's silhouette survives contact and clears in front of foliage, counts %s" % str(counts))

func check_prop_return(world: Node) -> void:
	var s = world.showcase
	var slider := s._lighting_sliders.get(&"forest_replay_bounce") as HSlider
	if not s.forest_replay.available(world):
		return
	check(slider != null and slider.editable, "Local bounce is adjustable")
	if slider == null:
		return
	s.cycle_enabled = false
	world.presentation.set_enabled(false)
	world.player.set_physics_process(false)
	s.set_hour(22.)
	slider.value = 1.
	var site: Vector2 = world.forest_replay_steps_site + Vector2(-1.25, .25)
	world.player.position = Vector3(site.x, world.surface_height(site.x, site.y) + .01, site.y)
	world.player.reset_physics_interpolation()
	world.player.render_presenter.reset_history()
	var expected: Vector3 = Vector3.ONE * s._biome_profile.actor_fixture_return
	check(expected.x > 0., "Default biome supplies a diffuse return")
	for skin in [1, 0]:
		s._skin_picker.select(skin)
		s._select_player_skin(skin)
		await draw(4)
		var count := 0
		for mat: ShaderMaterial in world.look._direct_actor_materials:
			if mat == null:
				continue
			var kai: bool = mat.get_meta("kai_matte_lighting", false)
			if not kai and not mat.get_meta("verified_valorie", false):
				continue
			var visible: bool = kai == (skin == 1)
			if visible:
				count += 1
			check(mat.get_shader_parameter("actor_prop_fill") == (expected if visible else Vector3.ZERO),
				"Only the current skin takes the prop's warm return")
		check(count > 0, "Skin %s has at least one receiving material" % skin)
	var core: float = s.forest_replay._submitted_emission
	var lamp: float = s._player_light.light_energy
	slider.drag_started.emit()
	slider.value = 0.
	slider.drag_ended.emit(true)
	await draw(2)
	check(s.forest_replay.actor_source() == Vector4.ZERO and core > 0.
		and core == s.forest_replay._submitted_emission and lamp == s._player_light.light_energy,
		"Removing spill preserves the emitter and the hip lamp")
	s._settings._undo_last()
	await draw(2)
	check(s.forest_replay.actor_source().w > 0., "Undo restores the mapped source")
	s.set_hour(12.)
	await draw(2)
	for mat: ShaderMaterial in world.look._direct_actor_materials:
		if mat != null and mat.get_meta("verified_valorie", false):
			check(mat.get_shader_parameter("actor_prop_fill") == Vector3.ZERO, "No residual fixture light at noon")

func check_lantern_return(world: Node) -> void:
	const KEY := &"valorie_twilight_ground_bounce"
	var s = world.showcase
	var slider := s._lighting_sliders.get(KEY) as HSlider
	check(slider != null and slider.editable and slider.value == 1., "Dusk return is adjustable on the original skin")
	if slider == null:
		return
	s.set_hour(19.5)
	await draw(12)
	var original: ShaderMaterial
	for m in world.look._direct_actor_materials:
		if m != null and m.get_meta("verified_valorie", false):
			original = m
			break
	check(original != null, "The original dusk receiver is present")
	if original == null:
		return
	var lamp: OmniLight3D = s._player_light
	var power := lamp.light_energy
	var full: Vector4 = original.get_shader_parameter("kai_ground_bounce")
	check(full.x > 0. and full.y > full.z, "Grass returns colored lantern light at dusk")
	check(not original.get_shader_parameter("kai_view_fill"), "Valorie keeps her own material fill")
	slider.value = 0.
	check(original.get_shader_parameter("kai_ground_bounce") == Vector4.ZERO and lamp.light_energy == power,
		"Turning off the ground return keeps the direct lamp")
	slider.value = .5
	var half_return: Vector4 = original.get_shader_parameter("kai_ground_bounce")
	check(is_equal_approx(half_return.x, full.x * .5) and half_return.w == full.w,
		"The live material scales irradiance and keeps the sampled floor height")
	var path := "user://test-valorie-return-%s.cfg" % OS.get_process_id()
	s.set_lighting_scale(&"kai_view_fill", .45)
	s.set_lighting_scale(&"kai_gear_lamp", .6)
	s.set_lighting_scale(&"actor_return_sky", .45)
	check(s.save_lighting_mix(path) == OK, "Save the ground return")
	s.set_lighting_scale(&"actor_return_sky", 1.)
	s.set_lighting_scale(&"kai_view_fill", 1.)
	s.set_lighting_scale(&"kai_gear_lamp", 1.)
	slider.value = 1.
	check(s.load_lighting_mix(path) == OK and slider.value == .5, "Restore the ground return")
	check(is_equal_approx(s._lighting_scale(&"kai_view_fill"), .45), "Kai fill survives preset reload")
	check(is_equal_approx(s._lighting_scale(&"kai_gear_lamp"), .6), "Kai trim survives preset reload")
	check(is_equal_approx(s._lighting_scale(&"actor_return_sky"), .45), "Kai sky return survives preset reload")
	var cfg := ConfigFile.new()
	if cfg.load(path) == OK:
		cfg.set_value("recipe", "version", 280)
		cfg.erase_section_key("strengths", "actor_return_sky")
		check(cfg.save(path) == OK and s.load_lighting_mix(path) == OK and s._lighting_scale(&"actor_return_sky") == 0.,
			"Older presets preserve the original bounce color")
		cfg.set_value("recipe", "version", 277)
		cfg.erase_section_key("strengths", "kai_gear_lamp")
		check(cfg.save(path) == OK and s.load_lighting_mix(path) == OK and s._lighting_scale(&"kai_gear_lamp") == 0.,
			"Older presets keep the original response on raised trim")
		cfg.set_value("recipe", "version", 276)
		cfg.erase_section_key("strengths", "kai_view_fill")
		check(cfg.save(path) == OK and s.load_lighting_mix(path) == OK and s._lighting_scale(&"kai_view_fill") == 0.,
			"Earlier presets retain the unfilled Kai shader")
		cfg.set_value("recipe", "version", 267)
		cfg.erase_section_key("strengths", String(KEY))
		check(cfg.save(path) == OK and s.load_lighting_mix(path) == OK and slider.value == 0.,
			"Old presets preserve their original twilight lighting")
	DirAccess.remove_absolute(path)
	s.set_lighting_scale(KEY, 1.)
	s.set_lighting_scale(&"kai_view_fill", 1.)
	s.set_lighting_scale(&"kai_gear_lamp", 1.)
	s.set_lighting_scale(&"actor_return_sky", 1.)
	var curve: Curve = s._biome_profile.lantern_ground_return_by_hour
	s._biome_profile.lantern_ground_return_by_hour = null
	check(s.lantern_ground_return_weight(false) == 0., "Missing curve has a neutral fallback")
	s._biome_profile.lantern_ground_return_by_hour = curve
	for hour in [0., 7., 12., 16.5, 21., 22.]:
		s.set_hour(hour)
		await draw(2)
		check(original.get_shader_parameter("kai_ground_bounce") == Vector4.ZERO,
			"The dusk return leaves other phases alone at %s" % hour)

func check_kai_trim(world: Node, kai: Node) -> void:
	var s = world.showcase
	var slider := s._lighting_sliders.get(&"kai_gear_lamp") as HSlider
	var wrap := kai.find_child("Kai Run | Left forearm wrap", true, false) as MeshInstance3D
	check(slider != null and slider.editable and slider.value == 1. and wrap != null, "Kai trim has a live slider and a receiver")
	if slider == null or wrap == null:
		return
	var mat := wrap.get_active_material(0) as ShaderMaterial
	var power: float = s._player_light.light_energy
	var strength: float = s._biome_profile.kai_gear_lamp_compression
	check(strength > 0. and mat.get_meta("kai_gear", false) and mat.get_shader_parameter("kai_gear_lamp") == strength,
		"Night lamp compression reaches the raised wrap")
	for receiver in world.look._direct_actor_materials:
		if receiver != null and receiver.get_shader_parameter("kai_gear_lamp"):
			var atlas := receiver.get_shader_parameter("atlas") as Texture2D
			check(receiver.get_meta("kai_matte_lighting", false) and atlas.resource_name.begins_with("Kai_Gear_"),
				"Exclude face, cloth, lamp and the other skin")
	slider.drag_started.emit()
	slider.value = 0.
	slider.drag_ended.emit(true)
	check(mat.get_shader_parameter("kai_gear_lamp") == 0. and power == s._player_light.light_energy, "Trim A/B keeps lamp power")
	s._settings._undo_last()
	check(slider.value == 1. and mat.get_shader_parameter("kai_gear_lamp") == strength, "Undo restores trim highlights")

func check_kai_view_fill(world: Node, material: ShaderMaterial) -> void:
	var s = world.showcase
	var slider := s._lighting_sliders.get(&"kai_view_fill") as HSlider
	check(slider != null and slider.editable and slider.value == 1., "Kai fill is adjustable")
	if slider == null:
		return
	s.set_hour(18.5)
	await draw(5)
	var full: float = material.get_shader_parameter("kai_view_fill")
	var power: float = s._player_light.light_energy
	check(full > 0. and full <= .12, "Kai matte receiver gets the bounded twilight response")
	slider.drag_started.emit()
	slider.value = .5
	slider.drag_ended.emit(true)
	check(is_equal_approx(material.get_shader_parameter("kai_view_fill"), full * .5)
		and power == s._player_light.light_energy, "Kai response updates without altering lantern power")
	s._settings._undo_last()
	check(slider.value == 1. and is_equal_approx(material.get_shader_parameter("kai_view_fill"), full),
		"Undo restores Kai response immediately")
	var track: Curve = s._biome_profile.kai_view_fill_by_hour
	s._biome_profile.kai_view_fill_by_hour = null
	check(s.kai_view_fill_weight() == 0., "Absent curve leaves the skin alone")
	s._biome_profile.kai_view_fill_by_hour = track
	s.set_hour(12.)
	s.set_weather(.75, 0.)
	await draw(4)
	check(is_equal_approx(material.get_shader_parameter("kai_view_fill"), .06), "Kai cloudy noon diffuse return")
	s.set_weather(0., 0.)
	await draw(4)
	check(is_zero_approx(material.get_shader_parameter("kai_view_fill")), "Kai clear noon stays unchanged")
	for hour in [0., 5.5, 7., 12., 16.5, 19.5, 22.]:
		s.set_hour(hour)
		await draw(3)
		var fill: float = material.get_shader_parameter("kai_view_fill")
		check((fill > 0.) == (hour in [5.5, 7., 16.5, 19.5]), "Kai fill follows the biome at %s" % hour)

func check_lantern_reversal(source) -> void:
	if not source.ready_private:
		return
	var lamp := preload("res://scripts/world_map_player_lantern.gd").new()
	lamp.profile = source.profile
	lamp.lantern_center = Node3D.new()
	lamp.add_child(lamp.lantern_center)
	for hz in [30., 60., 120.]:
		var dt: float = 1. / hz
		for target in [true, false]:
			lamp.set_lit(target)
			lamp._apply_toggle(.05)
			check(is_equal_approx(lamp.visual_scale, lamp.curve_value(lamp.profile[lamp.toggle_kind], .05)),
				"Uninterrupted lantern uses the authored curve")
			var before := lamp.visual_scale
			lamp.set_lit(not target)
			lamp._apply_toggle(0.)
			check(is_equal_approx(before, lamp.visual_scale), "Reversing keeps the current lantern scale")
			var smooth := true
			for i in int(hz * .5):
				var previous := lamp.visual_scale
				lamp._apply_toggle(dt)
				if absf(previous - lamp.visual_scale) > 12. * dt:
					smooth = false
			check(smooth and lamp.lantern_center.visible != target and is_equal_approx(lamp.visual_scale, float(not target)),
				"Reversal settles without a one-frame jump")
			lamp.set_lit(target)
			lamp._apply_toggle(.5)
	lamp.free()


func run() -> void:
	var world = load("res://scenes/WorldMap.tscn").instantiate()
	root.add_child(world)
	current_scene = world
	await draw(5)
	var actor: CharacterBody3D = world.player
	var rig: Skeleton3D = actor.skeleton
	var body := actor.model.find_child("SabrePrototypeBody", true, false) as MeshInstance3D
	var weapon := actor.model.find_child("SabrePrototypeSabre", true, false) as MeshInstance3D
	var original_lamp: Node3D = actor.lantern
	check_lantern_reversal(original_lamp)
	var picker = world.showcase._settings._widgets.get("player-skin") as OptionButton
	check(picker != null, "WorldMap character settings expose the live skin dropdown")
	if picker == null:
		finish(world)
		return
	check(picker.item_count == 9 and picker.selected == 0 and not picker.is_item_disabled(1),
		"Nine skins are listed and MD2 starts as the current look")
	if RenderingServer.get_rendering_device() != null and RenderingServer.get_current_rendering_method() == &"mobile":
		await check_lantern_return(world)
	var spawn := actor.global_position
	world.showcase.set_hour(22.)
	await draw(24)
	var old_position := actor.global_position
	var source_lamp_visual: Node3D = original_lamp.lantern_center
	var source_lit: bool = original_lamp.lit
	var source_toggle_time: float = original_lamp.toggle_time
	var point: OmniLight3D = world.showcase._player_light
	var point_origin := point.global_position if point != null else Vector3.INF
	var point_energy := point.light_energy if point != null else 0.
	var point_color := point.light_color if point != null else Color.BLACK
	picker.get_popup().about_to_popup.emit()
	picker.select(1)
	picker.item_selected.emit(1)
	var kai := actor.get_node_or_null("KaiAppearance") as Node3D
	check(kai != null and kai.is_visible_in_tree() and not body.is_visible_in_tree(),
		"Kai replaces the visible MD2 skin")
	if kai == null:
		finish(world)
		return
	check(actor == world.player and rig == actor.skeleton and weapon.is_visible_in_tree() and actor.global_position == old_position,
		"Appearance swap keeps the actor, same controller rig, weapon and position")
	var lamp := kai.find_child("Kai Run | MD2 metal lantern", true, false) as MeshInstance3D
	var leather := kai.find_child("Kai Run | Body", true, false) as MeshInstance3D
	var clasp := kai.find_child("Kai Run | MD2 lantern clasp", true, false) as MeshInstance3D
	check(lamp != null and clasp != null and lamp.is_visible_in_tree() and clasp.is_visible_in_tree(),
		"Kai uses its own authored lamp and clasp")
	check(actor.lantern == original_lamp and not original_lamp.is_visible_in_tree()
		and original_lamp.lantern_center == source_lamp_visual and original_lamp.lit == source_lit
		and original_lamp.toggle_time == source_toggle_time,
		"The shared lamp's state continues with only Kai's fixture showing")
	var mobile := RenderingServer.get_rendering_device() != null and RenderingServer.get_current_rendering_method() == &"mobile"
	if mobile:
		check(world.showcase._player_light == point and point.light_energy == point_energy and point.light_color == point_color
			and point.global_position == point_origin,
			"Skin change keeps the same light, color, intensity and overhead position")
		if world.canopy_player_cue.available(world):
			var cue := leather.get_node_or_null("CanopyCue") as MeshInstance3D
			check(cue != null and cue.is_visible_in_tree() and cue.mesh == leather.mesh and cue.skin == leather.skin
				and cue.get_node_or_null(cue.skeleton) == leather.get_node(leather.skeleton),
				"Kai body inherits the canopy cue and follows the same skin pose")
			check(not body.get_node("CanopyCue").is_visible_in_tree()
				and lamp.get_node_or_null("CanopyCue") == null, "The cue draws only the active skin and excludes the lantern")
			var face := kai.find_child("Kai Run | Face and expressions", true, false) as MeshInstance3D
			var face_cue := face.get_node_or_null("CanopyCue") as MeshInstance3D
			var blink := face.find_blend_shape_by_name(&"Blink")
			face.set_blend_shape_value(blink, .6)
			world.sync_canopy_player_cue()
			check(face_cue != null and is_equal_approx(face_cue.get_blend_shape_value(blink), .6),
				"The canopy cue follows the visible face morph")
		await draw(5)
		var material := leather.get_active_material(0) as ShaderMaterial
		check(material != null and material in world.look._direct_actor_materials
			and not material.get_meta("verified_valorie", false) and not material.get_shader_parameter("recovered_self_light"),
			"Kai responds to world light through its own material")
		if material != null:
			world.showcase.set_hour(16.5)
			await draw(4)
			var shoulder: float = world.showcase.player_sun_shoulder_weight()
			check(shoulder > 0. and material.get_shader_parameter("gaf_matte_opening") == true
				and is_equal_approx(float(material.get_shader_parameter("player_sun_shoulder")), shoulder),
				"Kai cloth and skin share Forest's daylight controls")
			check(not material.get_shader_parameter("recovered_roughness")
				and is_zero_approx(float(material.get_shader_parameter("player_sun_specular_normalization"))),
				"Kai skips the calibration specific to Valorie's textures")
			await check_kai_view_fill(world, material)
			world.showcase.set_hour(22.)
			await draw(18)
			check_kai_trim(world, kai)
			var face_mesh := kai.find_child("Kai Run | Face and expressions", true, false) as MeshInstance3D
			var face_material := face_mesh.get_active_material(0) as ShaderMaterial
			var bounce: Vector4 = material.get_shader_parameter("kai_ground_bounce")
			var sky_slider := world.showcase._lighting_sliders.get(&"actor_return_sky") as HSlider
			check(sky_slider != null and sky_slider.editable and sky_slider.value == 1., "Sky return defaults on")
			var delta: Vector3 = material.get_shader_parameter("actor_return_sky_delta")
			check(delta.z > 0. and delta.x < 0. and absf(delta.dot(Vector3(.2126,.7152,.0722))) < .000001
				and face_material.get_shader_parameter("actor_return_sky_delta") == delta,
				"Sky return balances the face and clothing at equal incident luminance")
			if sky_slider != null:
				sky_slider.drag_started.emit()
				sky_slider.value = 0.
				sky_slider.drag_ended.emit(true)
				check(material.get_shader_parameter("actor_return_sky_delta") == Vector3.ZERO
					and material.get_shader_parameter("kai_ground_bounce") == bounce and point.light_energy == point_energy,
					"Sky comparison keeps the bounce and overhead lamp unchanged")
				world.showcase._settings._undo_last()
				check(material.get_shader_parameter("actor_return_sky_delta") == delta, "Undo restores sky tint")
			check(Vector3(bounce.x, bounce.y, bounce.z).length() > .01
				and face_material.get_shader_parameter("kai_ground_bounce") == bounce,
				"The shared overhead light returns through the terrain to Kai's face and cloth at night")
			world.showcase.set_lighting_scale(&"kai_ground_bounce", 1.)
			var previous: Vector4 = material.get_shader_parameter("kai_ground_bounce")
			check(bounce.y > previous.y and is_equal_approx(bounce.w, previous.w),
				"Fresh Night uses stronger Kai ground return with the same sampled floor as the previous look")
			world.showcase.set_lighting_scale(&"kai_ground_bounce", 0.)
			await draw(4)
			check(material.get_shader_parameter("kai_ground_bounce") == Vector4.ZERO
				and material.get_shader_parameter("actor_return_sky_delta") == Vector3.ZERO
				and point.light_energy == point_energy and point.light_color == point_color,
				"The bounce comparison leaves the shared direct lamp alone")
			world.showcase.set_lighting_scale(&"kai_ground_bounce", 1.)
		var glass := lamp.get_active_material(0) as ShaderMaterial
		var native_glass := lamp.mesh.surface_get_material(0) as BaseMaterial3D
		check(glass != null and native_glass != null
			and glass.get_shader_parameter("atlas") == native_glass.albedo_texture
			and float(glass.get_shader_parameter("glow_energy")) > 0.,
			"Kai keeps the authored atlas and an active emitter")
		if glass != null and native_glass != null:
			# At 360p even the default camera can already be filtering the glass.
			var camera := root.get_camera_3d()
			var zoom := camera.size
			var pixels := root.size.y if camera.keep_aspect == Camera3D.KEEP_HEIGHT else root.size.x
			var original := native_glass.emission_texture
			var initial_map: Texture2D = glass.get_shader_parameter("glow_map")
			camera.size = pixels * root.scaling_3d_scale / 10.
			world.showcase._update_glass_zoom()
			var bank = world.showcase._glass_banks.get(glass)
			check(bank != null and not bank.masks.is_empty() and bank.masks[0] == original
				and bank.index == bank.STEPS and glass.get_shader_parameter("glow_map") == bank.masks.back()
				and bank.masks.back() != original, "Distant Kai glass uses the filtered native emission")
			camera.size = pixels * root.scaling_3d_scale / 32.
			world.showcase._update_glass_zoom()
			check(original != null and glass.get_shader_parameter("glow_map") == original
				and native_glass.emission_texture == original, "Close zoom restores Kai's original emission")
			camera.size = zoom
			world.showcase._update_glass_zoom()
			check(glass.get_shader_parameter("glow_map") == initial_map, "Returning to the same zoom restores the glass")
		if glass != null:
			check(glass.get_shader_parameter("gaf_matte_opening") != true,
				"The material response leaves the authored lantern outside the daylight receiver group")
		world.showcase.set_lantern_overhead(false)
		await draw(4)
		check(point.global_position.distance_to(kai.lantern_position()) < .03
			and point.light_energy == point_energy and point.light_color == point_color,
			"The same light follows the selected fixture in hip mode")
		world.showcase.set_hour(12.)
		var until_hidden := Time.get_ticks_msec() + 1500
		while source_lamp_visual.visible and Time.get_ticks_msec() < until_hidden:
			await draw(1)
		check(material == null or material.get_shader_parameter("kai_ground_bounce") == Vector4.ZERO,
			"The night ground return is absent at Noon")
		check(not point.visible and not source_lamp_visual.visible and lamp.is_visible_in_tree()
			and is_zero_approx(float(glass.get_shader_parameter("glow_energy"))),
			"The shared daytime curve dims Kai glass while retaining the authored fixture")
		for proxy: MeshInstance3D in world.canopy_player_cue.meshes:
			check(not proxy.is_visible_in_tree(), "The canopy cue keeps the approved Noon bypass")
		world.set_reference_look(false)
		check(leather.get_active_material(0) is BaseMaterial3D, "Baseline still uses the native Kai materials")
		world.set_reference_look(true)
		check(leather.get_active_material(0) is ShaderMaterial, "Combined restores Kai world lighting")
	else:
		check(leather.get_active_material(0) is BaseMaterial3D, "Fallback keeps native lit Kai materials")
	var enabled_before: bool = actor.is_physics_processing()
	actor.scripted_input = true
	actor.requested_direction = Vector2(1., 0.)
	actor.requested_run = true
	for i in 27:
		await physics_frame
	await draw(3)
	check(enabled_before and actor.global_position.distance_to(spawn) > .4 and kai.visible,
		"Selected Kai runs on the same controller")
	actor.requested_run = false
	actor.requested_direction = Vector2.ZERO
	world.showcase._settings._undo_button.pressed.emit()
	check(picker.selected == 0 and body.is_visible_in_tree() and original_lamp.visible and not kai.visible,
		"Settings Undo restores MD2 and its original lantern")
	if mobile:
		for proxy: MeshInstance3D in world.canopy_player_cue.meshes:
			check(not proxy.is_visible_in_tree(), "Restoring MD2 at Noon cannot re-enable the canopy cue")
	picker.select(1)
	picker.item_selected.emit(1)
	check(actor.get_node_or_null("KaiAppearance") == kai and kai.visible and weapon.is_visible_in_tree(),
		"Repeat selection uses the same rig")
	if mobile and world.canopy_player_cue.available(world):
		check_cue_leaf_fill(world)
		check_trunk_reveal(world)
		check_canopy_transition(world)
		check_canopy_shape(world)
		check_canopy_tint(world)
		check_canopy_lift(world)
		await check_canopy_contact(world)
	if mobile:
		await check_prop_return(world)
	await check_survivors(world, picker, body, weapon, mobile)
	finish(world)

func check_survivor_lamp(world: Node, skin: Node) -> void:
	const KEY := &"survivor_lamp_wrap"
	var s = world.showcase
	var slider := s._lighting_sliders.get(KEY) as HSlider
	check(slider != null and slider.editable and slider.value == 1., "The biome enables the skin return")
	if slider == null:
		return
	var mat := skin.meshes[0].get_active_material(0) as ShaderMaterial
	var full: Vector3 = mat.get_shader_parameter("survivor_lamp_return")
	var floor_light: Vector4 = mat.get_shader_parameter("kai_ground_bounce")
	var energy: float = s._player_light.light_energy
	check(full.x > full.y and full.y > 0., "Warmth follows the lit floor")
	slider.drag_started.emit()
	slider.value = .5
	slider.drag_ended.emit(true)
	var half_gain: Vector3 = mat.get_shader_parameter("survivor_lamp_return")
	check(half_gain.is_equal_approx(full * .5), "Paused slider updates the skin independently")
	s._settings._undo_last()
	check(slider.value == 1. and mat.get_shader_parameter("survivor_lamp_return") == full,
		"Undo restores the skin lighting")
	var path := "user://test-survivor-lamp-%s.cfg" % OS.get_process_id()
	check(s.save_lighting_mix(path) == OK, "Save skin response")
	slider.value = 0.
	check(mat.get_shader_parameter("survivor_lamp_return") == Vector3.ZERO
		and mat.get_shader_parameter("kai_ground_bounce") == floor_light and s._player_light.light_energy == energy,
		"Disabling the response preserves ground light and lamp power")
	check(s.load_lighting_mix(path) == OK and slider.value == 1., "Load skin response")
	var cfg := ConfigFile.new()
	if cfg.load(path) == OK:
		cfg.set_value("recipe", "version", 283)
		cfg.erase_section_key("strengths", String(KEY))
		check(cfg.save(path) == OK and s.load_lighting_mix(path) == OK and slider.value == 0.,
			"Older presets preserve their skin lighting")
	DirAccess.remove_absolute(path)
	s.set_lighting_scale(KEY, 1.)
	var biome = s._biome_profile
	s._biome_profile = biome.duplicate()
	s._biome_profile.survivor_lamp_wrap = 0.
	world.player_light.refresh(true)
	check(mat.get_shader_parameter("survivor_lamp_return") == Vector3.ZERO, "Neutral biome disables the skin return")
	s._biome_profile = biome
	s.set_hour(12.)
	await draw(4)
	check(mat.get_shader_parameter("survivor_lamp_return") == Vector3.ZERO, "No lamp return at noon")
	s.set_hour(22.)
	await draw(4)

func check_survivors(world: Node, picker: OptionButton, body: MeshInstance3D, weapon: MeshInstance3D, mobile: bool) -> void:
	var s = world.showcase
	var actor = world.player
	var names := ["Jade", "Rex", "Jake", "Rowan", "Finn", "Ivy", "Reid"]
	s.cycle_enabled = false
	s.set_hour(22.)
	actor.set_physics_process(true)
	world.presentation.set_enabled(true)
	actor.scripted_input = true
	actor.requested_run = true
	for slot in range(2, 9):
		var character: String = names[slot - 2]
		check(picker.get_item_text(slot).ends_with(character) and not picker.is_item_disabled(slot), character + " selectable")
		var before: Vector3 = actor.global_position
		picker.select(slot)
		picker.item_selected.emit(slot)
		var skin = actor.get_node_or_null(character + "Appearance")
		check(skin != null and skin.visible and actor.global_position == before, character + " keeps position")
		if skin == null:
			continue
		actor.requested_direction = Vector2.RIGHT if slot % 2 == 0 else Vector2.LEFT
		await draw(20)
		check(not body.is_visible_in_tree() and not s._kai_skin.visible and actor.lantern.is_visible_in_tree()
			and weapon.is_visible_in_tree(), character + " retains lantern and weapon")
		for other in s._survivors.values():
			check(other.is_processing() == (other == skin) and other.visible == (other == skin), character + " exclusive rig")
		check(skin.global_position.distance_to(actor.global_position) < .6, character + " follows running actor")
		if not mobile:
			continue
		var shared: Texture2D
		for mesh: MeshInstance3D in skin.meshes:
			var mat := mesh.get_active_material(0) as ShaderMaterial
			check(mat != null and mat.get_shader_parameter("survivor_response") == true, character + " adapted " + str(mesh.name))
			if mat == null:
				continue
			var response := mat.get_shader_parameter("rough_map") as Texture2D
			check(response != null and (shared == null or shared == response), character + " shares response atlas")
			shared = response
			check(mat.get_shader_parameter("player_local_light") == true and mat.get_shader_parameter("skin_wrap_enabled") == true,
				character + " receives indirect light and skin wrap")
			var proxy := mesh.get_node_or_null("CanopyCue") as MeshInstance3D
			if world.canopy_player_cue.tree_stencil_enabled:
				check(proxy != null and proxy.mesh == mesh.mesh, character + " current canopy geometry")
				if proxy != null:
					var mask := proxy.get_surface_override_material(0) as ShaderMaterial
					var hidden := mask.next_pass as ShaderMaterial
					check(mask.render_priority > 0 and hidden.render_priority > mask.render_priority,
						character + " resolves the silhouette after grove coverage")
					var relief: Vector2 = hidden.get_shader_parameter("night_relief")
					check(relief == world.canopy_player_cue.night_relief and is_equal_approx(relief.x, 1.),
						character + " initializes night shading even when switched on a paused clock")
			var gain: Vector3 = mat.get_shader_parameter("survivor_lamp_return")
			check(gain.is_finite() and gain.x > 0., character + " receives the lamp return while running")
			if character == "Jade" and mesh.mesh.get_surface_count() == 2:
				var lip := mesh.get_active_material(1) as ShaderMaterial
				check(lip.get_shader_parameter("survivor_lamp_return") == gain, "Jade's separate mouth matches her face")
		if slot == 2:
			await check_survivor_lamp(world, skin)
		if shared != null:
			var image := shared.get_image()
			var lobes := {}
			var has_metal := false
			for y in 64:
				for x in 64:
					var texel := image.get_pixel(x, y)
					lobes[texel.a8] = texel.g
					has_metal = has_metal or texel.b > .0
			check(lobes.size() == 4 and lobes.has(64) and lobes.has(128) and lobes[64] < lobes[0],
				character + " hair, eyes, skin and matte regions")
			check(has_metal == (character != "Jade"), character + " metal stays authored")
	actor.requested_direction = Vector2.ZERO
	actor.requested_run = false
	var count: int = world.look.actor_materials.size()
	var proxy_count: int = world.canopy_player_cue.meshes.size()
	var pairs := {}
	var surfaces := 0
	for proxy: MeshInstance3D in world.canopy_player_cue.meshes:
		for i in proxy.mesh.get_surface_count():
			var mask := proxy.get_surface_override_material(i) as ShaderMaterial
			var hidden := mask.next_pass as ShaderMaterial
			var texture = mask.get_shader_parameter("opacity_texture")
			var cutoff = mask.get_shader_parameter("cutoff")
			check(hidden.get_shader_parameter("opacity_texture") == texture and hidden.get_shader_parameter("cutoff") == cutoff,
				"Visible and hidden canopy passes agree on cutout")
			var key := [mask.render_priority, texture, cutoff]
			check(pairs.get(key, mask) == mask, "Identical canopy cutouts share both passes")
			pairs[key] = mask
			surfaces += 1
	if surfaces > 0:
		check(pairs.size() < surfaces and pairs.size() == world.canopy_player_cue._cue_materials.size(),
			"Each distinct canopy pair receives one update across all skins")
	for slot in [2, 1, 8, 0]:
		picker.select(slot)
		picker.item_selected.emit(slot)
		await draw(2)
	check(count == world.look.actor_materials.size() and proxy_count == world.canopy_player_cue.meshes.size(),
		"Repeated outfit changes reuse adapters and canopy proxies")
	check(body.is_visible_in_tree() and actor.lantern.visible and not s._kai_skin.visible, "Original restored after survivors")

func finish(world: Node) -> void:
	world.free()
	print("WORLD_MAP_SKIN failures=", failures)
	quit(int(not failures.is_empty()))

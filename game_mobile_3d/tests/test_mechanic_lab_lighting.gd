extends SceneTree

var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	root.scaling_3d_scale = 0.9
	var inherited_scale := root.scaling_3d_scale
	var inherited_mode := root.scaling_3d_mode
	var lab := preload("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	await settle()
	if lab.showcase.forest.available():
		var lantern := lab.player.get_node_or_null("AtmospherePlayerLight") as OmniLight3D
		check(lantern != null and is_zero_approx(lantern.rotation.y),
			"The flat Lab initializes its player light with the original shadow orientation")
	var scale_picker := lab.get_node_or_null("HUD/RenderScale") as OptionButton
	var mobile := RenderingServer.get_current_rendering_method() == &"mobile"
	check(is_equal_approx(root.scaling_3d_scale, inherited_scale), "Entering the Lab preserves its inherited render scale")
	var settings := lab.get_node("HUD/Settings") as Button
	check(scale_picker != null and not scale_picker.visible, "Collapsed HUD hides the render scale picker")
	settings.button_pressed = true
	var system_tab := lab.get_node("HUD/Tab2") as Button
	check(system_tab.is_visible_in_tree(), "Settings exposes the System tab")
	system_tab.pressed.emit()
	check(scale_picker != null and scale_picker.is_visible_in_tree() == mobile, "Only the Mobile renderer shows the Lab render scale picker")
	if mobile and scale_picker != null:
		check(scale_picker.get_item_count() == 3 and scale_picker.selected == 0,
			"The picker offers the inherited scale and both lower render scales")
		var original_rect := root.get_visible_rect()
		for choice in [Vector2(1, 0.85), Vector2(2, 0.75), Vector2(0, inherited_scale)]:
			scale_picker.select(int(choice.x))
			scale_picker.item_selected.emit(int(choice.x))
			await settle()
			check(is_equal_approx(root.scaling_3d_scale, choice.y), "The selected 3D scale is applied")
			check(root.get_visible_rect() == original_rect, "3D render scale leaves the canvas dimensions intact")
	settings.button_pressed = false
	check(not scale_picker.visible, "Closing settings hides the render scale picker")
	var sun := lab.get_node("Sun") as DirectionalLight3D
	var environment: Environment = lab.get_node("WorldEnvironment").environment
	var noon := [sun.basis, sun.light_color, sun.light_energy, environment.ambient_light_color,
		environment.ambient_light_energy, environment.background_color]
	var label := lab.get_node_or_null("HUD/TimeOfDay") as Label
	check(label != null and label.text.contains("12:00"), "Lab displays the Noon starting hour")
	for hour: String in ["16:30", "18:30", "19:30", "22:00", "02:30", "07:00", "12:00"]:
		press_time(false)
		await settle()
		check(label != null and label.text.contains(hour), "T changes the hour to " + hour)
		if hour == "16:30" and lab.showcase.forest_active():
			check(lab.showcase.projected_sun._weight > 0.0,
				"Afternoon uses the WorldMap projected sunlight when the private mask is present")
		if hour == "22:00":
			check(sun.light_energy < float(noon[2]) and not sun.basis.is_equal_approx(noon[0]), "Night changes the key light and direction")
			press_time(true)
			check(label != null and label.text.contains(hour), "Holding T does not skip phases")
			if lab.showcase.forest_active():
				check(lab.showcase.mist != null and lab.showcase.phase_finish != null
					and lab.showcase.mist.effect.snapshot().ready and lab.showcase.phase_finish.active,
					"Night enables the same spatial mist and phase finishing as WorldMap")
		if hour == "02:30" and lab.showcase.forest_active() and lab.showcase.sky_response.available():
			var ground := lab.get_node("Ground/Mesh").material_override as ShaderMaterial
			check(lab.showcase._dawn_turf_color > 0.0 and ground.shader.code.contains("#define GAF_WORLD_FLAT_TURF"),
				"Dawn applies the WorldMap turf color to the flat grass blocks")
	check(sun.basis.is_equal_approx(noon[0]) and noon.slice(1) == [sun.light_color, sun.light_energy,
		environment.ambient_light_color, environment.ambient_light_energy, environment.background_color],
		"Cycling restores the Noon lighting")
	var floor_shape := lab.get_node("Ground/Collision").shape as BoxShape3D
	check(floor_shape.size == Vector3(100.0, 1.0, 100.0), "The lab keeps its flat 100 × 100 collision floor")
	check(lab.showcase.projected_sun._weight == 0.0 and lab.showcase._dawn_turf_color == 0.0,
		"Noon restores the neutral sunlight projection and turf color")
	check_md2_grass(lab)
	if mobile and scale_picker != null:
		scale_picker.select(1)
		scale_picker.item_selected.emit(1)
	lab.free()
	check(is_equal_approx(root.scaling_3d_scale, inherited_scale) and root.scaling_3d_mode == inherited_mode,
		"Exiting the Lab restores the inherited viewport settings")
	print("MECHANIC_LAB_LIGHTING failures=", failures)
	quit(0 if failures.is_empty() else 1)

func check_md2_grass(lab: Node3D) -> void:
	var toggle := lab.get_node_or_null("HUD/MD2GrassToggle") as CheckButton
	var grass := lab.get_node_or_null("MD2Grass")
	check(toggle != null, "The Lab has a dedicated MD2 grass toggle")
	if toggle == null:
		return
	if grass == null:
		check(toggle.disabled and not OS.get_cmdline_user_args().has("--require-md2-grass"),
			"The MD2 grass toggle requires its verified private source bundle")
		return
	check(toggle.button_pressed and grass.visible and grass.instance_count == 10000,
		"MD2 grass starts visible on the full floor")
	check(grass.find_children("*", "CollisionObject3D", true, false).is_empty(),
		"Grass cards don't affect movement or combat collisions")
	var floor := lab.get_node("HUD/FloorSurface") as OptionButton
	for index in floor.item_count:
		if not floor.is_item_disabled(index):
			floor.item_selected.emit(index)
			check(grass.visible and grass.instance_count == 10000, "Grass stays visible in every floor style")
	var key := InputEventKey.new()
	key.physical_keycode = KEY_G
	key.pressed = true
	root.push_input(key, true)
	check(not toggle.button_pressed and not grass.visible and not grass.is_processing()
		and not grass.is_physics_processing(), "G switches off grass rendering and processing")
	var saved: Dictionary = lab._capture_tuning()
	var have_stone: bool = lab._select_arena_layout(3)
	if have_stone:
		check(grass.instance_count > 10000 and not grass.visible, "The stepped arena updates its cap grass while hidden")
	toggle.button_pressed = true
	check(grass.visible and lab._apply_tuning(saved) and not grass.visible and grass.instance_count == 10000,
		"Restoring a preset without fixtures removes cap grass and restores the saved visibility")

func settle() -> void:
	for i in 24:
		await process_frame

func press_time(echo: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = KEY_T
	event.pressed = true
	event.echo = echo
	root.push_input(event, true)
	if not echo:
		var release := InputEventKey.new()
		release.physical_keycode = KEY_T
		root.push_input(release, true)

func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
		printerr("FAIL ", message)

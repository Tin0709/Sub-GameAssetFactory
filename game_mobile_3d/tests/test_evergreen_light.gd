extends "res://tests/test_evergreen_play.gd"
## Requires the private EVG1 archive + optional EVL2 bake for the home fixture.
## Godot Mobile D3D12 / Vulkan --fixed-fps 60 --audio-driver Dummy.

func _night_switch() -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.keycode = KEY_F6
		event.physical_keycode = KEY_F6
		event.shift_pressed = true
		event.pressed = pressed
		root.push_input(event, true)
		await process_frame


func _check_sky() -> void:
	var sky = lab.showcase
	var env: Environment = lab.get_node("WorldEnvironment").environment
	_check(sky._lab_sky_profile == lab.climate, "Missing streamed sky")
	for hour in [7., 12., 16.5, 19.5, 22., 0.]:
		sky.set_hour(hour)
		var balanced := env.ambient_light_color
		var energy := env.ambient_light_energy
		await _night_switch()
		var previous := env.ambient_light_color
		_check(sky._lab_sky_profile == null and is_zero_approx(sky.weather_target()), "Shift+F6 changed weather")
		if hour in [7., 12., 16.5]:
			_check(previous == balanced, "Daylight drift %s" % hour)
		else:
			_check(previous.b > balanced.b and previous.r < balanced.r and balanced.b > balanced.g,
				"Night sky balance %s" % hour)
		await _night_switch()
		_check(env.ambient_light_color == balanced and env.ambient_light_energy == energy,
			"Repeated sky correction %s" % hour)


func _run() -> void:
	lab = load("res://scenes/dev/evergreen/EvergreenLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	var sky = lab.showcase
	var v = lab.map_view
	var sun = lab.get_node("Sun")
	await _ticks(24)
	_check(lab.travel(Vector3(1573, 10, 19)), "Home")
	await _ticks(60)
	for i in 360:
		if v.is_stream_ready():
			break
		await process_frame
	await _ticks(20)
	var lamps = v._lamps
	_check(v.is_stream_ready(), "Sector load")
	_check(lamps._active.size() > 0 and lamps._active.size() <= lamps.LIMIT, "Home fixtures")
	_check(lamps._bounce.is_visible_in_tree(), "Sky return")
	_check(v._live[Vector2i(49, 0)].mesh.surface_get_material(0) == v._materials[2], "Missing EVL2")
	_check(is_equal_approx(lab.terrain.contact_height(Vector2(1573.5, 19.5), 10.02), 10.), "Floor")
	_check(not is_finite(lab.terrain.contact_height(Vector2(1573.5, 19.5), 10.6)), "Air")
	_check(is_zero_approx(sky.weather_weight()), "Must start clear")
	await _check_sky()
	sky.set_hour(12.)
	var noon: float = sun.light_energy
	await _key(KEY_F6)
	await _ticks(72)
	var mid: float = sky.weather_weight()
	_check(absf(mid - .5) < .08, "Weather ramp")
	await _key(KEY_F6)
	_check(absf(sky.weather_weight() - mid) < .05, "Reversal pop")
	await _ticks(155)
	_check(is_zero_approx(sky.weather_weight()) and is_equal_approx(noon, sun.light_energy), "Noon reset")
	for h in [7., 12., 16.5, 19.5, 22.]:
		sky.set_hour(h)
		var clear: float = sun.light_energy
		sky.set_weather(1., 0.)
		_check(is_equal_approx(sun.light_energy, clear * lab.climate.overcast.key_energy_scale), "Cloud energy %s" % h)
		sky.set_weather(0., 0.)
		_check(is_equal_approx(sun.light_energy, clear), "Clear energy %s" % h)
	lab._select_skin(4)
	await _ticks(8)
	var outfit = v._outfit
	_check(outfit._last.is_zero_approx(), "No outdoor fill through a revealed roof")
	_check(lab.travel(Vector3(1581, 10, 19)), "Shaded garden")
	sky.set_hour(12.)
	await _ticks(52)
	_check(outfit._last.y > .1 and outfit._last_pool.is_zero_approx(), "Noon garden sky")
	var wind: Vector4 = v._materials[0].get_shader_parameter("grain_wind")
	_check(wind.w > 0. and is_equal_approx(Vector2(wind.x, wind.y).length(), 1.), "Missing crop wind direction")
	await _key(KEY_G)
	await _ticks(2)
	_check(v._materials[0].get_shader_parameter("grain_wind") == Vector4.ZERO, "Vanilla crop fallback")
	await _key(KEY_G)
	lab._select_skin(0)
	await _ticks(4)
	_check(outfit._native.size() == 2, "Prototype body and face")
	for id in [5, 6, 7, 8, 9, 10, 4]:
		lab._select_skin(id)
		await _ticks(4)
		_check(outfit._rows.size() == (5 if id == 4 else 3), "Outfit surfaces %d" % id)
		for row in outfit._rows:
			var mat: ShaderMaterial = row[0].get_active_material(row[1])
			_check(mat == row[3] and mat.get_shader_parameter("actor_shade_return").y > 0., "Missing response")
			if row[1] == 0:
				_check(mat.get_shader_parameter("survivor_response") == true, "Missing MRES")
	for mesh in lab._custom_skins[4].meshes:
		if mesh.visible:
			_check((mesh.layers & lamps.SUBJECT) != 0, "Skin missing light layer " + str(mesh.name))
	for hour in [23.99, 0., .01, 5., 6., 7., 16.5, 18., 19.5, 21., 22.]:
		sky.set_hour(hour)
		await _ticks(2)
		_check(sun.light_energy >= 0. and is_finite(sun.light_energy), "Invalid sunlight")
	await _key(KEY_F6)
	await _ticks(155)
	_check(is_equal_approx(sky.weather_weight(), 1.), "Not overcast")
	_check(outfit._last.is_zero_approx() and outfit._last_pool.x > .10, "Night garden lamp")
	var binding: Array = outfit._rows[0]
	await _key(KEY_F7)
	await _ticks(10)
	_check(not lab.on_map and is_zero_approx(sky.weather_weight()), "Arena did not clear")
	_check(sky._lab_sky_profile == null, "Arena sky leak")
	_check(lamps._active.is_empty() and not lamps._bounce.visible, "Arena fixture leak")
	_check(binding[0].get_surface_override_material(binding[1]) == binding[2], "Lab outfit not restored")
	await _key(KEY_F7)
	await _ticks(10)
	_check(lab.on_map and is_equal_approx(sky.weather_weight(), 1.), "Return to map")
	_check(sky._lab_sky_profile == lab.climate, "Sky not restored")
	_check(binding[0].get_active_material(binding[1]) == binding[3], "Map outfit not restored")
	lab.travel(Vector3(1267, 10, 732))
	await _ticks(65)
	lab._spawn_zombie()
	lab._spawn_baby_zombie()
	lab._spawn_mossy()
	await _ticks(10)
	var group = lab.get_node("Zombies")
	_check(group.get_child_count() == 3, "Zombie variants")
	for actor in group.get_children():
		_check(actor._mesh != null and (actor._mesh.layers & lamps.SUBJECT) != 0, "Unlit zombie")
	_check(not lamps._bounce.visible, "Outdoor return")
	print("EVERGREEN_LIGHT ", "FAIL" if failed else "PASS", " noon ", noon, " mid ", mid)
	quit(1 if failed else 0)

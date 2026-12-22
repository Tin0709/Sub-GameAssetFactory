extends "res://tests/test_evergreen_play.gd"
## Godot Mobile D3D12/Vulkan, --resolution 1280x720 --fixed-fps 60.
## The headless path checks the fallback and signed sector math only.

func _sample() -> Image:
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	return frame.get_region(Rect2i(frame.get_width() / 2 - 42, frame.get_height() / 2 - 110, 84, 144))


func _check_body(cue: Node, skin: int) -> void:
	lab._select_skin(skin)
	await _ticks(16)
	_check(lab._selected_skin == skin and cue._skins.has(skin), "Missing cue for skin %d" % skin)
	var lit := await _sample()
	for mat in cue._cue_materials:
		mat.set_shader_parameter("cue_weight", 0.)
	await _sample()
	var dim := await _sample()
	for mat in cue._cue_materials:
		mat.set_shader_parameter("cue_weight", 1.)
	var covered := 0
	for y in lit.get_height():
		for x in lit.get_width():
			var a := lit.get_pixel(x, y)
			var b := dim.get_pixel(x, y)
			if a.b - b.b > .26 and a.g - b.g > .23:
				covered += 1
	print("CUE_SKIN ", skin, " pixels ", covered)
	_check(covered > 500 and covered < 5000, "Unexpected silhouette coverage for skin %d" % skin)


func _run() -> void:
	lab = load("res://scenes/dev/evergreen/EvergreenLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	var v = lab.map_view
	var cue = v._cue
	await _ticks(40)
	_check(lab.travel(Vector3(1577, 10, 20)), "Yard landing")
	await _ticks(55)
	for i in 300:
		if v.is_stream_ready():
			break
		await process_frame
	_check(v.is_stream_ready(), "Yard sectors")
	await _ticks(6)
	if cue.marker != null:
		_check(cue.weight > 0. and not cue._marked.is_empty(), "Missing tree")
		for id in [4, 0, 5, 6, 7, 8, 9, 10, 4]:
			await _check_body(cue, id)
		_check(cue._skins.size() == 8, "Skin cache")
		_check(lab.player.render_presenter.mesh_followers.size() > 0, "No animated puppet")
		await _key(KEY_F4)
		await _ticks(4)
		_check(cue.weight == 0. and not v.playing, "Flight overlay")
		await _key(KEY_F4)
		await _ticks(10)
		_check(v.playing, "Player camera")
	else:
		_check(cue.weight == 0. and cue.meshes.is_empty(), "Unsupported renderer fallback")
		print("CUE_FALLBACK")
	lab.travel(Vector3(1267, 10, 732))
	await _ticks(50)
	_check(cue.weight == 0. and cue._marked.is_empty(), "Parking lot overlay")
	lab.travel(Vector3(1577, 10, 20))
	await _ticks(45)
	await _key(KEY_F7)
	await _ticks(6)
	_check(not lab.on_map and cue.weight == 0. and cue._marked.is_empty(), "Arena overlay")
	print("EVERGREEN_CUE ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)

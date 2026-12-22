extends "res://tests/test_evergreen_play.gd"
## Private EVG1 + ground.exg, Mobile Vulkan or D3D12. Compare outside the animated player's footprint.

func _switch() -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.keycode = KEY_G
		event.physical_keycode = KEY_G
		event.shift_pressed = true
		event.pressed = pressed
		root.push_input(event, true)
		await process_frame


func _shot() -> Image:
	for i in 3:
		await RenderingServer.frame_post_draw
	return root.get_texture().get_image()


func _run() -> void:
	lab = load("res://scenes/dev/evergreen/EvergreenLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	var v = lab.map_view
	await _ticks(35)
	_check(v._ground_ready and v._ground_enabled, "Missing ground palette or EXG1")
	if failed:
		quit(1)
		return
	var palette = v._landscape
	_check(palette.code("stone", Vector2i(4, 8), Vector2i(16, 16)) == palette.layers.stone * 4 + 2, "Phase")
	_check(palette.code("stone", Vector2i(4, 8), Vector2i(32, 32)) == 0, "Oversized atlas sprite")
	_check(palette.code("stone_bricks", Vector2i(4, 0), Vector2i(16, 16)) == 0, "Decorative stone")
	var tiles: Texture2DArray = v._materials[0].get_shader_parameter("trail_tiles")
	_check(tiles == v._materials[2].get_shader_parameter("trail_tiles"), "Lamp surface palette")
	var side := tiles.get_layer_data(palette.layers.grass_block_side)
	var top := side.get_pixel(5, 0)
	var base := side.get_pixel(5, 15)
	_check(top.g > top.r and base.r > base.g, "Side upside down")
	_check(lab.travel(Vector3(656, 32, -176)), "Rock face")
	await _ticks(60)
	for i in 400:
		if v.is_stream_ready():
			break
		await process_frame
	_check(v.is_stream_ready() and v._failed.is_empty(), "Mountain stream")
	lab.get_node("HUD").hide()
	lab.get_node("CombatHUD").hide()
	var grass: bool = v._grass.visible
	var trail: bool = v._trails_enabled
	await _key(KEY_G)
	_check(v._grass.visible != grass and v._ground_enabled, "Plain G should only change vegetation")
	await _key(KEY_G)
	_check(v._grass.visible == grass, "Plain G restore")
	var pos: Vector3 = lab.player.position
	var first := await _shot()
	await _switch()
	_check(not v._ground_enabled and v._grass.visible == grass and v._trails_enabled == trail, "Shift+G scope")
	_check(not v._materials[2].get_shader_parameter("forest_ground"), "Lit batch")
	var off := await _shot()
	await _switch()
	var second := await _shot()
	_check(v._ground_enabled and v._materials[0].get_shader_parameter("forest_ground"), "Ground restore")
	_check(lab.player.position.distance_to(pos) < .01, "Ground contact")
	var changed := 0
	var restored := 0
	# Exclude the centre of the frame where the animated player stands.
	for y in range(0, first.get_height(), 8):
		for x in range(0, first.get_width() / 3, 8):
			var a := first.get_pixel(x, y)
			changed += int(absf(a.r - off.get_pixel(x, y).r) > .025)
			restored += int(absf(a.r - second.get_pixel(x, y).r) > .025)
	_check(changed > 150 and restored < changed / 8, "A/B not reversible")
	print("EVERGREEN_GROUND ", changed, " residual ", restored, " ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)

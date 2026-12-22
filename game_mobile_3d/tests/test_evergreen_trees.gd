extends "res://tests/test_evergreen_play.gd"
## Run with Mobile, fixed 60 Hz and the EVF2 index baked from the private EVG1.
## Test the live geometry, not only the CPU probes. Tree IDs may change on rebake.


func _owner(pos: Vector3i) -> int:
	var s = lab.map_view.trees.sectors.get(Vector2i(pos.x >> 5, pos.z >> 5))
	if not s or s.base > pos.y or s.ceiling <= pos.y:
		return 0
	return s.data.decode_u16(((pos.y - s.base) << 11) + ((pos.z & 31) << 6) + ((pos.x & 31) << 1))


func _settle() -> void:
	await _ticks(40)
	for i in 360:
		if lab.map_view.is_stream_ready():
			break
		await process_frame
	await _ticks(28)
	_check(lab.map_view.is_stream_ready(), "Archive streaming")


func _run() -> void:
	lab = load("res://scenes/dev/evergreen/EvergreenLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	await _ticks(36)
	var v = lab.map_view
	var trees = v.trees
	_check(trees.enabled and trees.offsets.size() > 0, "Missing default tree index")
	await _key(KEY_M)
	await _key(KEY_X)
	await _settle()
	_check(not paused and lab.player.position.distance_to(Vector3(348,15,1193)) < 1., "Pinebrook map shortcut")
	var pine := _owner(Vector3i(350,15,1196))
	var neighbour := _owner(Vector3i(349,15,1202))
	_check(pine > 0 and neighbour > 0 and pine != neighbour, "Touching crowns incorrectly merged")
	_check(_owner(Vector3i(352,20,1196)) == pine and _owner(Vector3i(350,28,1196)) == pine, "Across sectors and decorative tip")
	_check(trees.fades.get(pine, 0.) == 1. and not trees.fades.has(neighbour), "Select only the blocking crown")
	_check(trees.fades.size() >= 2, "Overlapping trees missed")
	var camera: Camera3D = lab.camera
	var size := camera.size
	camera.size = 4.5
	await _ticks(15)
	_check(trees.fades.get(pine, 0.) == 1., "Zoom")
	camera.size = size
	lab.travel(Vector3(347,15,1198))
	await _ticks(3)
	_check(trees.fades.get(pine, 0.) == 1., "No release hysteresis")
	await _ticks(11)
	var mid: float = trees.fades.get(pine, 0.)
	_check(mid > 0. and mid < 1., "Missing soft release")
	lab.travel(Vector3(348,15,1193))
	await _ticks(3)
	_check(trees.fades.get(pine, 0.) > mid, "Reverse fade")
	lab.travel(Vector3(347,15,1198))
	await _settle()
	_check(not trees.fades.has(pine) and trees.fades.get(neighbour, 0.) == 1., "Passing next tree")
	# The tall spruce straddles four strips of foliage in projection.
	# A short gap in its leaves must not restore the crown mid-run.
	lab.travel(Vector3(348,15,1193))
	await _settle()
	var tall := _owner(Vector3i(363,15,1218))
	_check(tall > 0 and _owner(Vector3i(357,32,1216)) == tall, "Detached spruce tip")
	var actor = lab.player
	actor.scripted_input = true
	actor.requested_run = true
	var restored := false
	var switched := false
	for j in 210:
		actor.requested_direction = Vector2.DOWN if j < 96 else (Vector2.UP if j < 192 else Vector2.ZERO)
		await physics_frame
		await process_frame
		if trees.fades.get(tall, 0.) < .999:
			restored = true
		if not trees.fades.has(pine) and trees.fades.get(neighbour, 0.) == 1.:
			switched = true
	actor.scripted_input = false
	_check(switched and not restored and trees.fades.has(pine), "Moving, turning and running back")
	await _key(KEY_F4)
	await _ticks(5)
	_check(trees.fades.is_empty() and not trees._showing, "Free flight")
	await _key(KEY_F4)
	lab.travel(Vector3(1577,10,20))
	await _settle()
	var yard := _owner(Vector3i(1582,10,28))
	_check(yard > 0 and trees.fades.size() == 1 and trees.fades.has(yard), "Oakwood trunk")
	_check(_owner(Vector3i(1582,24,28)) == yard and _owner(Vector3i(1581,10,28)) == yard, "Tip and roots")
	_check(_owner(Vector3i(1582,9,28)) == 0, "Ground hidden")
	if RenderingServer.get_rendering_device() != null:
		# During the legacy cutout the lower trunk remains in this
		# projection. A complete fade should remove it well below the head.
		lab.get_node("HUD").hide()
		lab.get_node("CombatHUD").hide()
		var pos := camera.unproject_position(Vector3(1582.5,11.6,28.5))
		await _ticks(5)
		await RenderingServer.frame_post_draw
		var after := root.get_texture().get_image()
		trees.enabled = false
		await _ticks(7)
		await RenderingServer.frame_post_draw
		var before := root.get_texture().get_image()
		var changed := 0
		var rect := Rect2i(Vector2i(pos) - Vector2i(12,12), Vector2i(24,24))
		_check(Rect2i(Vector2i.ZERO, before.get_size()).encloses(rect), "Expected 1280x720")
		for x in range(rect.position.x,rect.end.x):
			for y in range(rect.position.y,rect.end.y):
				var diff := after.get_pixel(x,y) - before.get_pixel(x,y)
				if absf(diff.r) + absf(diff.g) + absf(diff.b) > .06:
					changed += 1
		print("Trunk delta ", changed, " / 576 at ",pos)
		_check(changed > 400, "Trunk visible through full fade")
		trees.enabled = true
	lab.travel(Vector3(2030,21,322))
	await _settle()
	for pos in [Vector3i(2035,20,348), Vector3i(2050,26,303), Vector3i(2051,26,316)]:
		_check(_owner(pos) == 0, "Tudor timber mistaken for tree")
	print("EVERGREEN_TREES ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)

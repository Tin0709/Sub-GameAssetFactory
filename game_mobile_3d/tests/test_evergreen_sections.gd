extends "res://tests/test_evergreen_play.gd"
## Godot Mobile, fixed 60 Hz, with the private EVR3 file. Test the same
## resident sectors and player with and without the replacement atlas.
const Plan := preload("res://scenes/dev/evergreen/evergreen_roof.gd")


func _settle(at: Vector3) -> void:
	_check(lab.travel(at), "Travel " + str(at))
	await _ticks(54)
	for i in 360:
		if lab.map_view.is_stream_ready():
			break
		await process_frame
	_check(lab.map_view.is_stream_ready(), "Streaming")


func _probe(atlas: Image, room: Resource, x: int, z: int) -> Vector2i:
	var cell: Vector2i = room._offset + Vector2i(x - int(room.cover.position.x), z - int(room.cover.position.z))
	var sample := atlas.get_pixelv(cell)
	return Vector2i(roundi(sample.r * 255.) & 63, roundi(sample.g * 255.))


func _run() -> void:
	lab = load("res://scenes/dev/evergreen/EvergreenLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	await _ticks(45)
	var v = lab.map_view
	if not v.tidy_rooms or v._section_columns == null or v._section_meshes.size() != 66:
		push_error("Missing EVR3 plans")
		quit(1)
		return
	var invalid := {}
	_check(Plan.new().load_sections(v._root.path_join("estate.evr"), v._openings.roof_regions,
			v._original_columns, invalid) == null and invalid.is_empty(), "Wrong source accepted")
	var atlas: Image = v._section_columns.get_image()
	var walls := 0
	var doors := 0
	var bad := 0
	for room in v._section_meshes:
		var x := int(room.cover.position.x)
		var z := int(room.cover.position.z)
		var w := int(room.cover.size.x)
		var d := int(room.cover.size.z)
		_check(v._section_meshes[room].get_surface_count() == 1, "Missing section batch")
		for j in d:
			for i in w:
				var info := _probe(atlas, room, x + i, z + j)
				var original: int = room._mask[j * w + i]
				if original >= 128 and (info.x < 2 or info.x > (original & 63)):
					bad += 1
				if info.y in [1,3]:
					walls += 1
					if info.x != (2 if info.y == 1 else 3):
						bad += 1
				if info.y in [2,4]:
					doors += 1
		if x == 1487 and room.interior.position.y == 17.:
			_check(_probe(atlas, room, 1491, 26) == Vector2i(1, 0), "Raised garage roof")
			_check(_probe(atlas, room, 1515, 27) == Vector2i(2, 0), "Broken lower eave")
		if x == 2021 and room.interior.position.y == 27.:
			_check(_probe(atlas, room, 2042, 309) == Vector2i(3, 3), "Raised bedroom wall")
			for k in range(333, 340):
				for u in range(2044, 2052):
					_check(_probe(atlas, room, u, k).y not in [1,3], "Cut inside Tudor stairs")
	print("walls=", walls, " doors=", doors, " bad=", bad)
	_check(walls == 3550 and doors > 400 and bad == 0, "Plan mismatch")
	await _settle(Vector3(1573,10,19))
	var house = v._openings._roof
	_check(_probe(atlas, house, 1569,17) == Vector2i(2,1), "Oakwood partition")
	_check(_probe(atlas, house, 1569,19) == Vector2i(3,2), "Oakwood doorway")
	var patch = v._caps[house]
	_check(patch.visible and patch.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "Cap visibility")
	lab.get_node("HUD").hide()
	lab.get_node("CombatHUD").hide()
	lab.camera.size = 21.
	await _ticks(6)
	var render := DisplayServer.get_name() != "headless"
	var after: Image
	if render:
		await RenderingServer.frame_post_draw
		after = root.get_texture().get_image()
	v.tidy_rooms = false
	await _ticks(6)
	_check(not patch.visible and v._drawn_caps.is_empty(), "Sticky cap")
	for mat in v._materials:
		_check(mat.get_shader_parameter("roof_columns") == v._original_columns, "Wrong A/B atlas")
	if render:
		await RenderingServer.frame_post_draw
		var before := root.get_texture().get_image()
		var point: Vector2 = lab.camera.unproject_position(Vector3(1569.5,11.,17.5))
		var changed := 0
		for y in range(-10,11):
			for x in range(-10,11):
				var pos := Vector2i(point) + Vector2i(x,y)
				if absf(before.get_pixelv(pos).get_luminance() - after.get_pixelv(pos).get_luminance()) > .035:
					changed += 1
		print("Wall ROI ", point, " changed ", changed)
		_check(changed > 40, "No wall change in render")
	v.tidy_rooms = true
	await _ticks(5)
	_check(patch.visible and v._drawn_caps.size() == 1, "Failed to restore")
	for step in [Vector3(1505,11,32), Vector3(1505,17,23), Vector3(2049,21,339)]:
		await _settle(step)
		_check(v._openings._roof.interior.position.y == step.y and not patch.visible, "Leaked previous floor")
		_check(v._drawn_caps.size() == 1 and v._drawn_caps[0].mesh == v._section_meshes[v._openings._roof], "Wrong slab")
	await _settle(Vector3(1548,10,30))
	_check(v._drawn_caps.is_empty() and v.indoor_weight() == 0., "Sticky cut on exit")
	print("EVERGREEN_SECTIONS ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)

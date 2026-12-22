extends "res://tests/test_evergreen_play.gd"
## Offscreen regression for exact placement, the G switch and low thresholds.
## Run with --headless --fixed-fps 60 --script res://tests/test_evergreen_cover.gd

func _move(heading: Vector2, ticks: int) -> void:
	var actor = lab.player
	actor.scripted_input = true
	actor.requested_run = true
	actor.requested_direction = heading
	for i in ticks:
		await physics_frame
		_check(actor.is_on_floor(), "Lost floor at Market threshold")
	actor.scripted_input = false
	await _ticks(29)


func _run() -> void:
	lab = load("res://scenes/dev/evergreen/EvergreenLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	var v = lab.map_view
	var actor = lab.player
	await _ticks(20)
	if not lab.on_map or not v._grass.planting:
		push_error("Requires local map and verified Forest plants")
		quit(1)
		return
	lab.travel(Vector3(261, 12, 1097))
	await _ticks(6)
	for i in 360:
		if v.is_stream_ready():
			break
		await _ticks(1)
	var sector := Vector2i(8, 34)
	if not v._live.has(sector):
		push_error("Missing Pinebrook sector")
		quit(1)
		return
	var chunk: MeshInstance3D = v._live[sector]
	var counts := Vector2i.ZERO
	var signature := {}
	for batch: MultiMeshInstance3D in chunk.get_children():
		var kind: int = v._grass.NAMES.find(String(batch.name))
		_check(kind >= 0, "Unknown Forest clump")
		counts[int(kind == 2)] += batch.multimesh.instance_count
		signature[kind] = batch.multimesh.buffer
	# Cross-check against cells/8_34.z in the preserved Minecraft archive.
	_check(counts == Vector2i(50 * 3, 4), "Grass count " + str(counts))
	var data: Array = v._reader.read_tile(v._root.path_join("tiles/8_34.evg"))
	var copies: Array = v._grass.planting.extract(data[0], sector)
	for i in copies.size():
		_check(signature.get(i) == copies[i], "Grass moved on reload")
	var marks := 0
	var colors: PackedByteArray = data[0][Mesh.ARRAY_CUSTOM0]
	for i in range(3, colors.size(), 4):
		if colors[i] & 7 == 6:
			marks += 1
	_check(marks == (50 + 4 * 2) * 16, "Original grass faces matched incorrectly")
	for enabled in [false, true]:
		await _key(KEY_G)
		_check(v._materials[0].get_shader_parameter("forest_grass") == enabled, "G atlas")
		for batch: MultiMeshInstance3D in chunk.get_children():
			_check(batch.visible == enabled, "G Forest batch")
		_check(not lab._lab_grass.visible, "Arena grass leaked")
	actor.scripted_input = true
	actor.requested_run = true
	actor.requested_direction = Vector2.RIGHT
	await _ticks(42)
	_check(not v._grass._field.active.is_empty() and actor.position.x > 265., "Grass spring")
	actor.scripted_input = false
	lab.travel(Vector3(1273, 10, 695))
	await _ticks(40)
	await _move(Vector2.UP, 75)
	_check(actor.position.z > 692.2 and v._openings._roof_weight < .01, "Closed door")
	lab.travel(Vector3(1270, 10, 695))
	await _ticks(40)
	await _move(Vector2.UP, 75)
	_check(actor.position.z < 688 and v._openings._roof_weight > .99, "Open door entry")
	await _move(Vector2.DOWN, 75)
	_check(actor.position.z > 694 and v._openings._roof_weight < .01, "Open door exit")
	for spot in [Vector3(1573, 10, 19), Vector3(2048, 21, 358), Vector3(2047, 27, 358)]:
		lab.travel(spot)
		await _ticks(45)
		var room = v._openings._roof
		_check(room != null and v._openings._roof_weight > .99 and
			is_equal_approx(room.interior.position.y, spot.y), "Wrong floor " + str(spot))
	await _key(KEY_F7)
	await _ticks(8)
	_check(is_equal_approx(lab._player_body.shape.height, lab._arena_height), "Arena height")
	_check(lab._lab_grass.visible and not v.visible, "Arena grass restore")
	print("EVERGREEN_COVER ", "FAIL" if failed else "PASS", " patches ", counts)
	quit(1 if failed else 0)

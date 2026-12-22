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


func _test_shift() -> void:
	const Field = preload("res://scenes/dev/actions_stuff_research/grass_md2_v001/interaction_field.gd")
	for shift in [Vector2i(26, 0), Vector2i(-21, 16), Vector2i(0, -26)]:
		var fixed := Field.new(34., true)
		var moving := Field.new(34., true)
		var delta := Vector2(shift) * fixed.cell
		var aim := Vector3(delta.x, 0., delta.y)
		var velo := aim.normalized() * 6.
		for tick in 70:
			var pos := aim + velo * (tick - 45) / 60.
			if tick == 45:
				moving.move_origin(shift)
				_check(moving.active.size() == fixed.active.size() and not moving.active.is_empty(), "Lost spring field")
				for j in moving.active:
					var k: int = j + shift.x + shift.y * moving.size
					_check(moving.pixels.decode_u32(j*4) == fixed.pixels.decode_u32(k*4), "Motion rebase")
					_check(moving.previous_pixels.decode_u32(j*4) == fixed.previous_pixels.decode_u32(k*4), "Previous rebase")
			fixed.advance(1./60., pos, velo)
			moving.advance(1./60., pos if tick < 45 else pos - aim, velo)
			if tick >= 45:
				var sample := Vector2(pos.x, pos.z) - delta.normalized() * .8
				_check(moving.sample_at(sample - delta).distance_to(fixed.sample_at(sample)) < .0001, "Spring discontinuity")
		moving.move_origin(Vector2i(70, 0))
		_check(moving.active.is_empty() and not moving.initialized, "Teleport reset")


func _run() -> void:
	_test_shift()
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
	# The MD2 bind mesh spans two terrain units. Accessories, idle sway and
	# the lintel clearance of the physics capsule are separate measurements.
	for skin in [0, 4, 5, 6, 7, 8, 9, 10]:
		lab._select_skin(skin)
		await _ticks(2)
		_check(lab._selected_skin == skin, "Skin " + str(skin))
		if lab._selected_skin != skin:
			continue
		var meshes: Array = lab._md2_skin_visibility.keys() if skin == 0 else lab._custom_skins[skin].meshes
		var bodies := 0
		for mesh: MeshInstance3D in meshes:
			if not String(mesh.name).to_lower().ends_with("body") or not mesh.is_visible_in_tree():
				continue
			bodies += 1
			var size := mesh.mesh.get_aabb().size * mesh.global_basis.get_scale().abs()
			_check(absf(size.y - 2.003417) < .006 and absf(size.x - .87466) < .002,
					"Body scale drift %s %s" % [skin, size])
		_check(bodies == 1, "Missing or duplicate body " + str(skin))
	lab._select_skin(4)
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
	var counts := {}
	var signature := {}
	for batch: MultiMeshInstance3D in chunk.get_children():
		if batch.name == &"Meadow":
			continue
		var kind: int = v._grass.NAMES.find(String(batch.name))
		_check(kind >= 0, "Unknown Forest clump")
		counts[kind] = batch.multimesh.instance_count
		signature[kind] = batch.multimesh.buffer
	# Cross-check against cells/8_34.z in the preserved Minecraft archive.
	# Two four-card fans per short plant. Flower stems also have a low
	# fan, and the large fern is a single instance spanning its two cells.
	var expected := {2:4, 3:6, 4:3, 5:7, 9:2, 11:9, 12:1, 13:50*2+18}
	_check(counts == expected, "Plant count " + str(counts))
	var roots := PackedByteArray([255])
	var fixtures: Array[Vector4] = []
	var data: Array = v._reader.read_tile(v._root.path_join("tiles/8_34.evg"), fixtures, roots)
	var meadow := chunk.get_node_or_null("Meadow") as MultiMeshInstance3D
	_check(meadow != null or v._reader._meadow.is_empty(), "Missing undergrowth in Pinebrook")
	if meadow:
		_check(roots.size() % 3 == 0 and meadow.multimesh.buffer == v._grass.planting.undergrowth(roots, sector), "Meadow moved on reload")
		await _key(KEY_K)
		_check(not meadow.visible and v._grass.visible and v._materials[0].get_shader_parameter("forest_grass"), "K should hide only meadow")
		await _key(KEY_K)
		_check(meadow.visible, "K restore meadow")
	var copies: Array = v._grass.planting.extract(data[0], sector)
	for i in copies.size():
		_check(signature.get(i, PackedFloat32Array()) == copies[i], "Plant moved on reload %d" % i)
	var marks := 0
	var colors: PackedByteArray = data[0][Mesh.ARRAY_CUSTOM0]
	for i in range(3, colors.size(), 4):
		if colors[i] & 7 == 6:
			marks += 1
	_check(marks == (50 + 4 * 2 + 29) * 16, "Original plant faces matched incorrectly")
	var layout := preload("res://scenes/dev/evergreen/evergreen_planting.gd").new()
	var bounds: Array[AABB] = v._grass.planting._bounds.duplicate()
	bounds[3] = AABB()
	bounds[13] = AABB()
	_check(layout.setup(v._root.path_join("uv.txt"), Vector2i(4096, 2048), bounds), "Partial inventory")
	var raw: Array = v._reader.read_tile(v._root.path_join("tiles/8_34.evg"))
	var partial := layout.extract(raw[0], sector)
	_check(partial[3].is_empty() and partial[13].is_empty() and partial[4] == copies[4], "Missing flower fallback")
	_check(partial[0].size() + partial[1].size() == 50 * 3 * 16, "Legacy Forest cover fallback")
	var changed := 0
	for i in range(3, colors.size(), 4):
		if raw[0][Mesh.ARRAY_CUSTOM0][i] & 7 == 6:
			changed += 1
	_check(changed == marks - 6 * 16, "Missing species must keep its original cards")
	# Actual clipped plants in the source. Sector 46_20 has an orphan
	# lower half of each species, 44_29 has two spare upper fern halves.
	for pair in [[Vector2i(46, 20), 5, 6], [Vector2i(44, 29), -1, 30]]:
		var key: Vector2i = pair[0]
		var tile: Array = v._reader.read_tile(v._root.path_join("tiles/%d_%d.evg" % [key.x, key.y]))
		var rows: Array = v._grass.planting.extract(tile[0], key)
		_check(rows[12].size() == pair[2] * 16, "Unpaired fern half " + str(key))
		if pair[1] >= 0:
			_check(rows[2].size() == pair[1] * 16, "Unpaired grass half " + str(key))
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
	await _key(KEY_F7)
	for code in [KEY_P, KEY_V]:
		await _key(KEY_M)
		await _key(code)
		await _ticks(30)
		var dest: Vector3 = v.LANDINGS[11 if code == KEY_P else 12]
		_check(not paused and actor.position.distance_to(dest) < 1.5, "Garden shortcut %d" % code)
	print("EVERGREEN_COVER ", "FAIL" if failed else "PASS", " patches ", counts)
	quit(1 if failed else 0)

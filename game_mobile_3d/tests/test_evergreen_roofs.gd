extends "res://tests/test_evergreen_play.gd"
## Run --headless --fixed-fps 60 with the Evergreen archive plus roofs.evr.
const Plan := preload("res://scenes/dev/evergreen/evergreen_roof.gd")


func _cross(heading: Vector2, count: int) -> void:
	var actor = lab.player
	var view = lab.map_view._openings
	actor.scripted_input = true
	actor.requested_run = true
	actor.requested_direction = heading
	var samples := 0
	for i in count:
		await physics_frame
		_check(actor.is_on_floor(), "Ground lost in garage")
		if view._roof_weight > 0. and view._roof_weight < 1.:
			samples += 1
	actor.requested_direction = Vector2.ZERO
	actor.scripted_input = false
	await _ticks(28)
	print("Crossing ", actor.position, " fade ", samples, " active ", view._roof_weight, " outgoing ", view._outgoing_weight)
	_check(samples >= 4, "Missing fade")


func _run() -> void:
	lab = load("res://scenes/dev/evergreen/EvergreenLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	await _ticks(35)
	var v = lab.map_view
	var viewer = v._openings
	var actor = lab.player
	var authored = lab.roof_reveal_regions
	_check(Plan.new().load_district("", [], authored) == authored, "Missing data fallback")
	var count := 0
	for room in viewer.roof_regions:
		if not room is Plan:
			continue
		count += 1
		var slot: Vector4 = room.wall_mask()
		_check(slot.z == -room.cover.size.x and slot.w == -room.cover.size.z, "Atlas bounds")
		var id: int = room._mask.find(128) # Would hide the ground itself.
		_check(id < 0, "Ground cut")
		_check(not room.contains_feet(room.cover.end), "Roof contact")
	_check(count == 64, "Expected 64 Oakwood floors")
	for mat in v._materials:
		_check(mat.get_shader_parameter("roof_columns") != null, "Unbound roof atlas")
	for point in [Vector3(1512, 11, 29), Vector3(1505, 17, 23)]:
		_check(lab.travel(point), "House travel")
		await _ticks(48)
		_check(viewer._roof is Plan and viewer._roof.interior.position.y == point.y and
				viewer._roof_weight > .999, "Storey " + str(point))
	await _key(KEY_M)
	await _key(KEY_N)
	await _ticks(48)
	_check(not paused and actor.position.distance_to(Vector3(1548.5, 10, 30.5)) < .3 and
			viewer._roof_weight < .01, "Garage shortcut")
	await _cross(Vector2.UP, 55)
	_check(actor.position.z < 27 and viewer._roof_weight > .999, "Garage entry")
	var garage = viewer._roof
	if garage is Plan:
		var apron := Vector3(1548.5, 10, 27.04)
		_check(not garage.contains_feet(apron) and garage.holds_exit(apron) and
				not garage.holds_exit(apron + Vector3.BACK * .1), "Exit hysteresis")
		_check(not garage.contains_feet(Vector3(1548.5, 19, 24.5)), "Opened below roof")
	await _cross(Vector2.DOWN, 55)
	_check(actor.position.z > 28 and viewer._roof_weight < .001 and viewer._outgoing_weight < .001,
			"Garage exit")
	print("EVERGREEN_ROOFS ", "FAIL" if failed else "PASS", " plans ", count)
	quit(1 if failed else 0)

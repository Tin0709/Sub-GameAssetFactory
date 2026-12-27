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
	var previous_shell: float = lab.map_view.indoor_weight() + lab.map_view.facade.weight
	var max_step := 0.
	for i in count:
		await physics_frame
		_check(actor.is_on_floor(), "Ground lost in garage")
		# This entrance has a projecting eave. The street and interior
		# fades must transfer coverage without a flash of the roof.
		var indoor: float = lab.map_view.indoor_weight()
		var shell: float = indoor + lab.map_view.facade.weight
		max_step = maxf(max_step, absf(shell - previous_shell))
		previous_shell = shell
		if indoor > .001 and indoor < .999 and lab.map_view.facade.weight > .001:
			_check(absf(shell - 1.) < .01, "Garage shell handoff")
		if view._roof_weight > 0. and view._roof_weight < 1.:
			samples += 1
	actor.requested_direction = Vector2.ZERO
	actor.scripted_input = false
	await _ticks(28)
	print("Crossing ", actor.position, " fade ", samples, " active ", view._roof_weight, " outgoing ", view._outgoing_weight)
	_check(samples >= 4, "Missing fade")
	_check(max_step < .18, "Abrupt garage shell change %f" % max_step)
	_check(lab.map_view.facade.weight < .001, "Exterior mask still active after crossing")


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
	var manor := 0
	var count := 0
	for room in viewer.roof_regions:
		if not room is Plan:
			continue
		if room in v._port:
			_check(room.cap_mesh.get_surface_count() == 1 and room.profile != Plan.Profile.HOUSE, "Port plan")
			continue
		if room in v._halls:
			_check(room.cap_mesh.get_surface_count() == 1 and room.cover.size.x > Plan.STRIDE, "Hall plan")
			continue
		if room.cap_mesh:
			manor += 1
			_check(room.cap_mesh.get_surface_count() == 1 and v._caps.has(room), "Missing cut surface")
			_check(not room.contains_feet(Vector3(2022, room.interior.position.y, 343)), "Outside manor")
		else:
			count += 1
		var slot: Vector4 = room.wall_mask()
		_check(slot.z == -room.cover.size.x and slot.w == -room.cover.size.z, "Atlas bounds")
		for code in room._mask:
			if code >= 128 and (code & 127) < 2:
				_check(false, "Indoor floor cut")
				break
	_check(manor == 2, "Expected both Tudor floors")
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
	# Reverse just after first contact. The first frame back outside must
	# restore from the current blend rather than from a full opening.
	actor.scripted_input = true
	actor.requested_run = true
	actor.requested_direction = Vector2.UP
	for i in 45:
		await physics_frame
		if viewer._roof_weight > .12:
			break
	var previous: float = viewer._roof_weight
	_check(previous > .1 and previous < .3, "Partial doorway crossing")
	actor.requested_direction = Vector2.DOWN
	var peak := previous
	for i in 33:
		await physics_frame
		var weight: float = viewer._roof_weight
		_check(absf(weight - previous) < .11, "Discontinuous fade")
		peak = maxf(peak, weight)
		previous = weight
	actor.requested_direction = Vector2.ZERO
	actor.scripted_input = false
	_check(peak < .99 and previous < .001 and actor.is_on_floor(), "Interrupted entry")
	# The indoor weight can already be zero while the facade still
	# screens the eaves. Verify the settled exterior after reversing.
	await _ticks(30)
	_check(v.facade.weight < .001 and v.indoor_weight() < .001 and v._drawn_caps.is_empty(),
			"House not restored after reversing")
	print("Door reversal peak ", peak, " end ", previous)
	print("EVERGREEN_ROOFS ", "FAIL" if failed else "PASS", " plans ", count)
	quit(1 if failed else 0)

extends "res://tests/test_evergreen_play.gd"
## Run --headless --fixed-fps 60 with the private EVR1 + EVR2 archives.
const Plan := preload("res://scenes/dev/evergreen/evergreen_roof.gd")
const STOPS := [Vector2(2049.5, 335.4), Vector2(2045.5, 335.4), Vector2(2045.5, 340.1),
		Vector2(2045.5, 335.4), Vector2(2049.5, 335.4), Vector2(2049.5, 339.5)]
const HEIGHTS := [23., 25., 27., 25., 23., 21.]


func _climb(run: bool) -> void:
	var actor = lab.player
	var v = lab.map_view
	await _key(KEY_M)
	await _key(KEY_J)
	await _ticks(45)
	_check(not paused and actor.position.distance_to(Vector3(2049.5, 21., 339.5)) < .1, "Tudor stairs shortcut")
	actor.scripted_input = true
	actor.requested_run = run
	var floors: Array[int] = []
	var uncovered := 0
	for i in STOPS.size():
		var target: Vector2 = STOPS[i]
		var pos: Vector3 = actor.position
		var heading := (target - Vector2(pos.x, pos.z)).normalized()
		actor.requested_direction = heading
		for k in 160:
			await physics_frame
			pos = actor.position
			var room = v._openings._contact_room
			var base := int(room.interior.position.y) if room else 0
			if floors.is_empty() or floors.back() != base:
				floors.append(base)
			if v.indoor_weight() < .999:
				uncovered += 1
			if (target - Vector2(pos.x, pos.z)).dot(heading) < (.17 if run else .09):
				break
		actor.requested_direction = Vector2.ZERO
		await _ticks(30)
		_check(Vector2(pos.x, pos.z).distance_to(target) < .38 and actor.is_on_floor() and
				absf(actor.position.y - HEIGHTS[i]) < .02, "Wrong stair landing %d" % i)
	actor.scripted_input = false
	print("Tudor run=", run, " floors=", floors, " uncovered=", uncovered)
	_check(floors == [21, 27, 21] and uncovered == 0, "Stair hand-off")


func _court() -> void:
	var actor = lab.player
	for z in [322, 323, 324]:
		for run in [false, true]:
			_check(lab.travel(Vector3(2027, 21, z)), "Court spawn")
			await _ticks(40)
			actor.scripted_input = true
			actor.requested_run = run
			actor.requested_direction = Vector2.RIGHT
			var low := 22.
			for i in 140:
				await physics_frame
				low = minf(low, actor.position.y)
			# Closed door plane at x=2031.8125 and 0.30 m capsule radius.
			_check(actor.position.x > 2031.45 and actor.position.x <= 2031.515 and
					lab.map_view.indoor_weight() < .001, "Blocked trim or missing door")
			actor.requested_direction = Vector2.LEFT
			for i in 140:
				await physics_frame
				low = minf(low, actor.position.y)
				if actor.position.x < 2027.65:
					break
			actor.requested_direction = Vector2.ZERO
			await _ticks(15)
			_check(low > 20.98 and actor.position.x < 2027.7, "West sill interrupted gait")
			actor.scripted_input = false


func _run() -> void:
	lab = load("res://scenes/dev/evergreen/EvergreenLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	await _ticks(45)
	var v = lab.map_view
	_check(v._caps.size() == 2, "Missing estate faces")
	for patch in v._caps.values():
		_check(not patch.visible and patch.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
				"Extra geometry outdoors")
	var malformed := Plan.new().load_district(v._root.path_join("roofs.evr"), [],
			lab.roof_reveal_regions, v._root.path_join("roofs.evr"))
	_check(malformed.size() == 67 and lab.roof_reveal_regions[2] in malformed, "Bad extension fallback")
	for run in [true, false]:
		await _climb(run)
	for point in [Vector3(2048, 21, 358), Vector3(2047, 27, 358), Vector3(2042, 21, 323),
			Vector3(2042, 27, 323), Vector3(2039, 21, 312), Vector3(2040, 28, 312)]:
		_check(lab.travel(point), "No landing")
		await _ticks(45)
		var room = v._openings._roof
		_check(v._caps.has(room) and v._caps[room].visible and v.indoor_weight() > .999,
				"No active interior at " + str(point))
		_check(absf(lab.player.position.y - point.y) < .05 and lab.player.is_on_floor(), "Wrong room")
		_check(v._materials[0].get_shader_parameter("room_sky").x > 0., "Dark room")
	await _key(KEY_F4)
	await _ticks(4)
	for patch in v._caps.values():
		_check(not patch.visible, "Cutaway left visible in flight")
	await _key(KEY_F4)
	await _ticks(40)
	_check(v.indoor_weight() > .999, "Roof did not reopen")
	_check(lab.travel(Vector3(2027, 21, 323)), "Courtyard")
	await _ticks(50)
	_check(v.indoor_weight() == 0., "Exterior approach opened the house")
	await _court()
	print("EVERGREEN_ESTATE ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)

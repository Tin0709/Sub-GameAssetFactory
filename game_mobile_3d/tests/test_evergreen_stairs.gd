extends "res://tests/test_evergreen_play.gd"
## Run with --headless --fixed-fps 60. Uses the private Evergreen archive.

func _flight(reverse: bool, walking: bool) -> void:
	var keys := ["move_backward", "move_left"] if reverse else ["move_forward", "move_right"]
	if walking:
		keys.append("sprint") # Shift is the slow study modifier in Original.
	var actor = lab.player
	var view = lab.map_view
	var airborne := 0
	var uncovered := 0
	var wrong_pose := 0
	var floors: Array[int] = []
	var crossed := false
	for action in keys:
		Input.action_press(action)
	for i in 420:
		await physics_frame
		if not actor.is_on_floor() and not actor.smooth_step_active:
			airborne += 1
		if actor._jump_stage != "":
			wrong_pose += 1
		if view.indoor_weight() < .999:
			uncovered += 1
		var floor_plan = view._openings._contact_room
		var base := int(floor_plan.interior.position.y) if floor_plan else 0
		if floors.is_empty() or floors.back() != base:
			floors.append(base)
		if (reverse and actor.position.z >= 32.45) or (not reverse and actor.position.z <= 23.65):
			crossed = true
			break
	for action in keys:
		Input.action_release(action)
	await _ticks(35)
	print("Stairs ", "walk" if walking else "run", " floors ", floors, " end ", actor.position,
			" unsupported ", airborne, " sky ", uncovered, " jumping ", wrong_pose)
	_check(crossed and actor.is_on_floor() and absf(actor.position.y - (11. if reverse else 17.)) < .02,
			"Did not reach landing")
	_check(floors == ([17, 11] if reverse else [11, 17]), "Flickering floor")
	_check(airborne == 0 and wrong_pose == 0 and uncovered == 0, "Lost step, pose or ceiling")


func _run() -> void:
	lab = load("res://scenes/dev/evergreen/EvergreenLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	await _ticks(35)
	var v = lab.map_view
	for walking in [false, true]:
		await _key(KEY_M)
		var index: int = v.SHORTCUTS.find("B")
		if walking:
			var event := InputEventMouseButton.new()
			event.button_index = MOUSE_BUTTON_LEFT
			event.pressed = true
			event.position = v._marker(index)
			v._map_input(event)
		else:
			await _key(KEY_B)
		await _ticks(45)
		_check(not v._map_panel.visible and lab.player.position.distance_to(Vector3(1505.5, 11, 32.5)) < .1,
				"Stair shortcut")
		await _flight(false, walking)
		await _flight(true, walking)
	await _key(KEY_F7)
	_check(lab.player._auto_step == lab._arena_step, "Arena step restore")
	await _key(KEY_F7)
	_check(lab.player._auto_step == lab._map_step and not lab._map_step.active, "Stale stair state")
	print("EVERGREEN_STAIRS ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)

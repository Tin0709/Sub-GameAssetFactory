extends "res://tests/test_evergreen_play.gd"
## Private EVG1 + EVC1 + EVD1. Godot Mobile, fixed 60 Hz.
const Doors := preload("res://scenes/dev/evergreen/evergreen_doors.gd")


func _settle() -> void:
	await _ticks(50)
	for i in 300:
		if lab.map_view.is_stream_ready():
			break
		await process_frame
	_check(lab.map_view.is_stream_ready(), "Sector not ready")


func _cross(z: int, slow: bool) -> void:
	var d = lab.map_view.doors
	var actor = lab.player
	_check(lab.travel(Vector3(2030, 21, z)), "Landing")
	await _settle()
	var leaf = d._nearby
	_check(leaf and leaf.at == Vector3i(2031, 21, z), "Wrong panel")
	if not leaf:
		return
	d._button.pressed.emit()
	await _ticks(23)
	_check(leaf.fraction == 1. and d.sight.w > .99, "Opening blocked")
	if slow:
		Input.action_press("sprint")
	for side in [1, -1]:
		var actions := ["move_backward", "move_right"] if side == 1 else ["move_forward", "move_left"]
		for action in actions:
			Input.action_press(action)
		var covered := 0
		var dark := 0
		for i in 140:
			await physics_frame
			if z == 322 and absf(actor.position.x - leaf.center.x) < .5:
				covered += 1
				if not lab.map_view._lamps._bounce.visible or (d.sight.w < .95 and lab.map_view.indoor_weight() < .95):
					dark += 1
			if (side == 1 and actor.position.x > 2033.65) or (side == -1 and actor.position.x < 2030.52):
				break
		for action in actions:
			Input.action_release(action)
		if z == 322:
			_check(covered > 0 and dark == 0, "Lost doorway view or light at threshold")
		await _ticks(23)
		var inside: bool = side == 1
		_check(actor.position.x > 2033.6 if inside else actor.position.x < 2030.6, "Caught at jamb")
		_check(absf(lab.map_view.indoor_weight() - float(inside)) < .01, "Threshold reveal")
		_check(absf(actor.position.y - 21.) < .01, "Lost floor")
	Input.action_release("sprint")
	await _key(KEY_F)
	await _ticks(24)
	_check(leaf.fraction == 0. and not leaf.panel and not d.sight.w, "Failed to close")
	print("West door ", z, " walking=", slow, " end=", actor.position)


func _obstruction() -> void:
	_check(lab.travel(Vector3(2030, 21, 322)), "West entrance")
	await _settle()
	var d = lab.map_view.doors
	var actor = lab.player
	var leaf = d._nearby
	d.request()
	await _ticks(25)
	actor.scripted_input = true
	actor.requested_run = false
	actor.requested_direction = Vector2.RIGHT
	await _ticks(38)
	actor.requested_direction = Vector2.ZERO
	await _ticks(5)
	var start: Vector3 = actor.position
	d.request()
	await _ticks(26)
	_check(leaf.fraction > 0. and not leaf.opening and d._warning > 0., "Door closed on player")
	_check(start.distance_to(actor.position) < .01, "Door pushed player")
	print("Swing halted at ", leaf.fraction, " player ", actor.position)
	d.request()
	await _ticks(24)
	_check(leaf.fraction == 1., "Cannot reverse obstructed leaf")
	actor.scripted_input = false


func _pursuit() -> void:
	_check(lab.travel(Vector3(2030, 21, 322)), "Pursuit start")
	await _settle()
	var actor = lab.player
	lab._spawn_zombie()
	await _ticks(5)
	var z = lab.get_node("Zombies").get_child(0)
	var collision = z._live_capsule
	z.global_position = Vector3(2034.5, 21.001, 322.5)
	z.reset_physics_interpolation()
	await _ticks(65)
	_check(z.position.x > 2032., "Passed a closed door")
	lab.map_view.doors.request()
	await _ticks(45)
	actor.scripted_input = true
	actor.requested_run = false
	actor.requested_direction = Vector2.LEFT
	await _ticks(96)
	actor.requested_direction = Vector2.ZERO
	await _ticks(66)
	actor.scripted_input = false
	_check(z.position.x < 2030. and z._live_capsule == collision, "Chase or clearance failed")
	print("Pursuit ", z.position, " radius ", z._live_capsule.radius)


func _run() -> void:
	lab = load("res://scenes/dev/evergreen/EvergreenLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	await _settle()
	var v = lab.map_view
	var d = v.doors
	_check(not Doors.new().load_index(v._root.path_join("estate.evr")), "Invalid format")
	await _key(KEY_M)
	await _key(KEY_U)
	await _settle()
	var leaf = d._nearby
	if not leaf or leaf.at != Vector3i(2031, 21, 322):
		push_error("Missing west door or EVD1")
		quit(1)
		return
	await _key(KEY_F)
	await _ticks(5)
	_check(leaf.fraction > 0. and leaf.fraction < 1., "Missing animation")
	await _key(KEY_F)
	await _ticks(18)
	_check(leaf.fraction == 0., "Could not reverse")
	lab._select_weapon(lab.Weapon.COPPER)
	await _ticks(45)
	lab._spawn_zombie()
	await _ticks(8)
	var mob = lab.get_node("Zombies").get_child(0)
	mob.set_physics_process(false)
	var actor = lab.player
	for mode in [0,1,2]:
		if mode != 0:
			await _key(KEY_F)
			await _ticks(23)
		mob.global_position = Vector3(2034.5, 21.001, 322.5)
		mob.health = 100
		await _ticks(4)
		var visible: bool = mob._sight_ray_clear(mob.global_position + Vector3.UP, actor.global_position + Vector3.UP)
		_check(is_equal_approx(v._lamps._entry, float(mode == 1)), "Light behind closed door or missing return")
		_check(v._lamps._bounce.visible == (mode == 1), "Doorway bounce visibility")
		var count: int = actor.rifle.shots
		await _key(KEY_E)
		await _ticks(4)
		_check(actor.rifle.shots == count + 1 and leaf.fraction == float(mode == 1), "E or F conflict")
		_check((mob.health < 100) == (mode == 1) and visible == (mode == 1), "Door cover")
		print("Cover ", mode, " sees=", visible, " hp=", mob.health)
		await _ticks(42)
	await _obstruction()
	await _pursuit()
	for z in [322,324]:
		for slow in [false,true]:
			await _cross(z, slow)
	await _key(KEY_F)
	await _ticks(23)
	_check(not d._moving.is_empty(), "Reopen")
	await _key(KEY_F7)
	_check(not lab.on_map and d._moving.is_empty() and not d._button.visible, "Arena leak")
	await _key(KEY_F7)
	await _settle()
	_check(d._nearby and d._nearby.fraction == 0., "Stale door on return")
	_check(lab.travel(Vector3(250, 11, 1094)), "Pinebrook")
	await _settle()
	_check(v._lamps._entry == 0., "Stale doorway light")
	_check(not d._near.has(leaf.at) and not leaf.sector, "Leaked panel after travel")
	print("EVERGREEN_DOORS ", "FAIL" if failed else "PASS")
	quit(int(failed))

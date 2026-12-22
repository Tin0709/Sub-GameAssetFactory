extends "res://tests/test_evergreen_play.gd"
## Run on the private archive at fixed 60 Hz. Test the live harbour encounter.


func _run() -> void:
	lab = load("res://scenes/dev/evergreen/EvergreenLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	await _ticks(50)
	var v = lab.map_view
	v.visit(7)
	await _ticks(60)
	var mobs = lab.get_node("Zombies")
	lab._spawn_zombie()
	await _ticks(6)
	if mobs.get_child_count() != 1:
		push_error("Harbour zombie unavailable")
		quit(1)
		return
	var batch: ShaderMaterial = mobs.health_bars._crowd_material
	_check(batch.get_shader_parameter("protected_player").z < 0., "Missing hero protection")
	mobs.player_cover_enabled = false
	await _ticks(2)
	_check(batch.get_shader_parameter("protected_player") == Vector3.ZERO, "Cover toggle")
	mobs.player_cover_enabled = true
	var z = mobs.get_child(0)
	z.process_mode = Node.PROCESS_MODE_DISABLED
	var start: Vector3 = lab.player.position
	z.position = start + Vector3(-4, 0, 0)
	z._target_visible = true
	z._elevated_sight_only = false
	await _ticks(18)
	var extent: Vector4 = v._materials[0].get_shader_parameter("combat_bounds")
	_check(extent.y > 3.8 and extent.x < 1.7 and extent.z > extent.w, "Screen orientation")
	_check(lab.player.position.distance_to(start) < .1, "View moved the actor")
	for state in ["blocked", "elevated", "above", "far", "dead"]:
		z._target_visible = state != "blocked"
		z._elevated_sight_only = state == "elevated"
		z.position = start + Vector3(-10 if state == "far" else -4, 3 if state == "above" else 0, 0)
		z.health = 0 if state == "dead" else 20
		await _ticks(36)
		_check(lab.combat_view.bounds == Vector4.ZERO, state)
	z.health = 20
	await _ticks(18)
	_check(lab.combat_view.bounds.y > 3.8, "No return")
	await _key(KEY_F4)
	_check(lab.combat_view.bounds == Vector4.ZERO, "Flight")
	await _key(KEY_F4)
	await _ticks(18)
	_check(lab.combat_view.bounds.y > 3.8, "No focus after flight")
	lab.combat_focus = false
	await _ticks(3)
	_check(batch.get_shader_parameter("protected_player") == Vector3.ZERO, "Combat A/B")
	lab.combat_focus = true
	await _ticks(12)
	lab.skyline = false
	_check(lab.combat_view.bounds == Vector4.ZERO, "Skyline off")
	lab.skyline = true
	await _ticks(18)
	v.visit(0)
	_check(lab.combat_view.bounds == Vector4.ZERO, "Stale focus on travel")
	await _ticks(4)
	_check(mobs.get_child_count() == 0, "Encounter retained")
	for i in 3:
		lab._spawn_zombie()
		await _ticks(4)
	_check(mobs.get_child_count() == 3 and mobs.health_bars.material_override == batch, "Small group bars")
	mobs.player_cover_enabled = false
	await _ticks(4)
	_check(mobs.health_bars.material_override != batch, "Small group cover disabled")
	mobs.player_cover_enabled = true
	await _key(KEY_F7)
	await _ticks(6)
	_check(batch.get_shader_parameter("protected_player") == Vector3.ZERO, "Arena bar leak")
	print("EVERGREEN_COMBAT_VIEW ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)

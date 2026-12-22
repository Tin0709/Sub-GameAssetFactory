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
	# Exercise both sides of the zoom threshold using actual camera-space
	# positions. A recent direct hit must agree with the damage-number layout.
	var bars = mobs.health_bars
	lab.camera.size = 4.5
	await _ticks(12)
	_check(bars.material_override == batch, "Small group lost protection at close zoom")
	var focus = bars._owners[0]
	var axis: Basis = lab.camera.global_basis
	var centre: Vector3 = lab.camera.get_camera_transform() * bars.protected_player
	for mob in mobs.get_children():
		mob.set_physics_process(false)
	focus.get_parent().global_position = centre + axis.z * 1.5 + axis.y * .4 - Vector3.UP * bars.BAR_HEIGHT
	bars.mark_direct_hit(focus)
	await _ticks(3)
	var layout: Vector3 = bars.positions_for_damage_layout()[focus.bar_slot]
	var shown: Vector3 = bars.to_global(bars.multimesh.get_instance_transform(bars._focused_draw_index).origin)
	_check(layout.distance_to(shown) < .001 and (shown - centre).dot(axis.y) > .94, "Focused bar covers face or stale label layout")
	var group_size: int = mobs.get_child_count()
	for i in range(group_size, 40):
		lab._spawn_zombie()
		mobs.get_child(-1).set_physics_process(false)
		if i % 5 == 0:
			await _ticks(1)
	_check(mobs.get_child_count() == 40, "Missing crowd")
	bars.mark_direct_hit(focus)
	for zoom in [4.5, 11.99, 12.01, 14.5, 6.5]:
		lab.camera.size = zoom
		await _ticks(12)
		_check(bars._compact_bars == (zoom <= 12.), "Lost compaction")
		_check(bars.material_override == batch, "Crowd lost protection at %s" % zoom)
		var submitted: int = bars.multimesh.visible_instance_count
		_check(submitted > 0 and (zoom > 4.5 or submitted < 40), "Culling")
		_check(bars._focused_draw_index == submitted - 1, "Focused bar must be drawn last")
		var drawn: Vector3 = bars.to_global(bars.multimesh.get_instance_transform(bars._focused_draw_index).origin)
		_check(drawn.distance_to(bars.positions_for_damage_layout()[focus.bar_slot]) < .001, "Reordered focus")
	# Check the actual fill, including the delayed channel, after a swap.
	bars.set_bar_health(focus.bar_slot, .35, .61)
	mobs.get_child(2).queue_free()
	await _ticks(4)
	var fill: Color = bars.multimesh.get_instance_custom_data(bars._focused_draw_index)
	_check(absf(fill.r - .35) < .001 and absf(fill.g - .61) < .001, "Compacted HP mismatch")
	bars.set_focus_only(true)
	await _ticks(3)
	_check(bars.multimesh.visible_instance_count == 1 and bars.focused_layout_index() == 0, "Solo bar")
	var solo: Vector3 = bars.to_global(bars.multimesh.get_instance_transform(0).origin)
	_check(solo.distance_to(bars.positions_for_damage_layout()[0]) < .001, "Solo layout")
	bars.set_focus_only(false)
	bars.mark_direct_hit(focus)
	await _ticks(87)
	_check(batch.get_shader_parameter("release_cover") > .9, "Opaque return across face")
	await _ticks(8)
	_check(bars._focused_draw_index == -1 and batch.get_shader_parameter("release_cover") == 0., "Stale hit")
	mobs.player_cover_enabled = false
	await _ticks(4)
	_check(bars.material_override != batch, "Close cover off")
	mobs.player_cover_enabled = true
	await _key(KEY_F7)
	await _ticks(6)
	_check(batch.get_shader_parameter("protected_player") == Vector3.ZERO, "Arena bar leak")
	print("EVERGREEN_COMBAT_VIEW ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)

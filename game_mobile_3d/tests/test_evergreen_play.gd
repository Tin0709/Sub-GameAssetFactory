extends SceneTree
## Run with --headless --fixed-fps 60 --script res://tests/test_evergreen_play.gd
## Requires the private Evergreen archive and the MechanicLab player assets.

var lab
var failed := false


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, context: String) -> void:
	if not ok:
		failed = true
		push_error(context)


func _ticks(count: int) -> void:
	for i in count:
		await physics_frame


func _key(code: Key) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = pressed
		root.push_input(event, true)
		await process_frame


func _run() -> void:
	lab = load("res://scenes/dev/evergreen/EvergreenLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	await _ticks(20)
	if not lab.on_map or not lab.player.get("primary_ready"):
		push_error("Missing local world or character")
		quit(1)
		return
	var actor: CharacterBody3D = lab.player
	var viewer = lab.map_view
	for code: Key in [KEY_P, KEY_V]:
		await _key(KEY_M)
		var stop: int = viewer.SHORTCUTS.find(String.chr(code))
		await _key(code)
		_check(not paused and stop >= 0 and actor.position.distance_to(viewer.LANDINGS[stop]) < 2.0, "Plant shortcut " + String.chr(code))
		await _ticks(15)
	for index in viewer.LANDINGS.size():
		viewer.visit(index)
		await _ticks(15)
		_check(actor.is_on_floor() and actor.position.distance_to(viewer.LANDINGS[index]) < 4,
			"Unreachable stop %d" % index)
	# The exposed collision shell under a house window has a false floor at
	# y=6. Reject it, while keeping legitimate rooms on both Manor levels.
	for hint in [Vector3(1572, 10, 39), Vector3(1573, 10, 19),
			Vector3(2044, 21, 361), Vector3(2044, 27, 361)]:
		_check(lab.travel(hint), "Landing rejected " + str(hint))
		await _ticks(18)
		_check(actor.is_on_floor() and absf(actor.position.y - hint.y) < .1 and
				actor.position.distance_to(hint + Vector3(.5, 0, .5)) < 1.5,
				"Landing inside terrain or wrong floor " + str(hint))
	# One full block on Tudor Manor's stone approach.
	lab.travel(Vector3(2015, 19, 397))
	await _ticks(10)
	actor.scripted_input = true
	actor.requested_run = true
	actor.requested_direction = Vector2.RIGHT
	await _ticks(25)
	_check(actor.position.x > 2016.5 and absf(actor.position.y - 19.0) < 0.05, "Step up")
	actor.scripted_input = false
	await _key(KEY_M)
	_check(paused and viewer._map_panel.visible, "Pause map")
	await _key(KEY_7)
	_check(not paused and actor.position.distance_to(viewer.LANDINGS[6]) < 2.0, "Market")
	await _ticks(10)
	var start := actor.position
	actor.scripted_input = true
	actor.requested_run = true
	actor.requested_direction = Vector2.RIGHT
	actor.requested_jump = true
	await _ticks(15)
	_check(actor.position.y > start.y + 1, "Jump")
	actor.requested_jump = false
	await _ticks(630)
	actor.scripted_input = false
	_check(actor.position.x > start.x + 64 and actor.is_on_floor(), "Streamed run")
	_check(viewer._failed.is_empty(), "Damaged visual sector")
	await _key(KEY_F4)
	_check(paused and root.get_camera_3d() == viewer._camera, "Fly")
	await _key(KEY_F4)
	_check(not paused and root.get_camera_3d() == lab.camera, "Follow")
	lab.reset_player()
	await _ticks(20)
	var picker: OptionButton = lab.get_node("HUD/PlayerSkin")
	for i in picker.item_count:
		picker.select(i)
		picker.item_selected.emit(i)
		_check(lab._selected_skin == picker.get_item_id(i), picker.get_item_text(i))
		await _ticks(2)
	var weapons: OptionButton = lab.get_node("HUD/Weapon")
	for i in weapons.item_count:
		weapons.select(i)
		weapons.item_selected.emit(i)
		_check(lab._equipped_weapon == i, weapons.get_item_text(i))
		await _ticks(3)
	lab._select_weapon(0)
	lab._spawn_zombie()
	lab._spawn_baby_zombie()
	lab._spawn_mossy()
	await _ticks(8)
	var mobs: Node = lab.get_node("Zombies")
	_check(mobs.get_child_count() == 3, "Spawn variants")
	for mob in mobs.get_children():
		_check(absf(mob.position.y - start.y) < 0.1, "Zombie ground")
	await _key(KEY_F7)
	await _ticks(10)
	_check(not lab.on_map and actor.is_on_floor() and mobs.get_child_count() == 0, "Arena")
	await _key(KEY_F7)
	await _ticks(10)
	_check(lab.on_map and actor.is_on_floor() and actor.position.distance_to(start) < 1, "Return")
	print("EVERGREEN_PLAY ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)

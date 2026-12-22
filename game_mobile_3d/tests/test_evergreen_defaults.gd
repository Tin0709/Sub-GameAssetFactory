extends "res://tests/test_evergreen_play.gd"
## Run with Godot Mobile --fixed-fps 60 and the private Evergreen archive.
## Fresh boot, legacy slots, explicit edits and reset. Use a unique private
## directory to exercise the HUD actions without touching a player's slots.
const Lab := preload("res://scenes/dev/evergreen/EvergreenLab.tscn")
const Actions := preload("res://scripts/mechanic_lab.gd").PresetAction


func _shift(code: Key) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.shift_pressed = true
		event.pressed = pressed
		root.push_input(event, true)
		await process_frame


func _verify(stage: String, enabled: bool) -> void:
	await _ticks(5)
	var v = lab.map_view
	print(stage, " ground=", v._ground_enabled, " vegetation=", v._grass.visible,
			" meadow=", v._grass.meadow_enabled, " trails=", v._trails_enabled, " night=", lab._night_balance, " wall=", v._wall_enabled)
	_check(lab.on_map and v._ground_ready and v._trails_ready and v._grass.planting != null,
			stage + " missing data")
	_check(v._ground_enabled == enabled and v._trails_enabled == enabled and
			v._grass.visible == enabled and v._grass.meadow_enabled == enabled, stage + " landscape")
	_check(v._wall_enabled == enabled, stage + " wall")
	_check(lab.combat_focus == enabled, stage + " combat focus")
	_check(lab.skyline == enabled and lab.camera.near == (lab.SKYLINE_NEAR if enabled else lab._arena_near), stage + " skyline")
	_check(v.room_light == enabled, stage + " room lighting")
	_check(v.tidy_rooms == enabled, stage + " tidy rooms")
	_check(v.trees.enabled == enabled, stage + " tree visibility")
	_check(v.indoor_focus == enabled, stage + " indoor focus")
	_check(lab.player.auto_step_enabled and lab.player._auto_step == lab._map_step, stage + " stairs")
	for m in v._materials:
		_check(m.get_shader_parameter("follow_player") and m.get_shader_parameter("roof_columns") != null,
				stage + " cutaway")
		_check(m.get_shader_parameter("high_foreground") == enabled, stage + " skyline shader")
		_check(m.get_shader_parameter("indoor_focus") == enabled, stage + " indoor shader")
	_check(lab._night_balance == enabled and (lab.showcase._lab_sky_profile == lab.climate) == enabled,
			stage + " sky")
	for i in [0, 2]:
		var m = v._materials[i]
		_check(m.get_shader_parameter("forest_ground") == enabled and
				m.get_shader_parameter("forest_grass") == enabled and
				(m.get_shader_parameter("trail_strength") > 0.) == enabled, stage + " shader")
	var count := 0
	var mismatch := false
	for chunk in v._live.values():
		var meadow = chunk.get_node_or_null("Meadow")
		if meadow:
			count += 1
			mismatch = mismatch or meadow.visible != enabled
	_check(not mismatch, stage + " meadow visibility")
	_check(count > 0 and v._failed.is_empty(), stage + " no streamed meadow")


func _action(id: int) -> void:
	lab.get_node("HUD/TuningPresets").get_popup().id_pressed.emit(id)


func _open_field(folder: String) -> void:
	lab = Lab.instantiate()
	lab.tuning_preset_directory = folder
	root.add_child(lab)
	current_scene = lab
	await _ticks(45)
	_check(lab.on_map and lab.map_view._ground_enabled and lab.map_view._grass.visible and
			lab.map_view._trails_enabled and lab._night_balance, "Boot")
	lab.travel(Vector3(250, 11, 1094))
	await _ticks(60)
	for i in 400:
		if lab.map_view.is_stream_ready():
			break
		await process_frame


func _run() -> void:
	var folder := "user://evergreen_default_test_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	await _open_field(folder)
	await _verify("boot", true)
	_check(not lab._apply_tuning({"evergreen_ground": "false", "md2_grass": false}), "Invalid setting")
	_check(not lab._apply_tuning({"evergreen_indoor_focus": 1}), "Invalid indoor setting")
	_check(not lab._apply_tuning({"evergreen_tidy_rooms": 1}), "Invalid section setting")
	_check(not lab._apply_tuning({"evergreen_trees": 1}), "Invalid tree setting")
	_check(not lab._apply_tuning({"evergreen_skyline": 1}), "Invalid skyline setting")
	_check(not lab._apply_tuning({"evergreen_combat_focus": 1}), "Invalid combat setting")
	await _verify("rejected", true)
	_check(lab._apply_tuning({"evergreen_meadow": false, "evergreen_night": false}), "Partial settings")
	var view = lab.map_view
	_check(view._ground_enabled and view._trails_enabled and view._grass.visible and
			not view._grass.meadow_enabled and not lab._night_balance, "Mixed preset")
	_action(Actions.DEFAULTS)
	await _verify("mixed reset", true)
	lab.showcase.set_hour(22.)
	lab.showcase.set_weather(1., 0.)
	await _shift(KEY_G)
	await _shift(KEY_K)
	await _key(KEY_K)
	await _shift(KEY_F6)
	await _shift(KEY_F3)
	await _shift(KEY_F2)
	await _shift(KEY_O)
	await _shift(KEY_F8)
	await _shift(KEY_F9)
	await _shift(KEY_Y)
	await _shift(KEY_L)
	await _key(KEY_G)
	await _verify("switches", false)
	_action(Actions.SAVE_A)
	var slot := folder.path_join("a.cfg")
	var digest := FileAccess.get_sha256(slot)
	_check(not digest.is_empty(), "Slot was not saved")
	_action(Actions.DEFAULTS)
	await _verify("reset", true)
	_check(lab.showcase.weather_target() == 1. and lab.showcase.hour == 22., "Reset changed time/weather")
	_action(Actions.LOAD_A)
	await _verify("explicit", false)
	_check(lab._apply_tuning({"md2_grass": true}), "Legacy settings rejected")
	await _verify("legacy", true)
	await _key(KEY_F7)
	await _ticks(6)
	_check(lab.camera.near == lab._arena_near, "Arena near plane")
	_check(not lab.on_map and lab.showcase._lab_sky_profile == null, "Arena sky leak")
	await _key(KEY_F7)
	await _ticks(50)
	await _verify("return", true)
	current_scene = null
	lab.queue_free()
	await process_frame
	await process_frame
	await _open_field(folder)
	await _verify("reopened", true)
	_check(FileAccess.get_sha256(slot) == digest, "Saved slot changed")
	DirAccess.remove_absolute(slot)
	DirAccess.remove_absolute(folder)
	print("EVERGREEN_DEFAULTS ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)

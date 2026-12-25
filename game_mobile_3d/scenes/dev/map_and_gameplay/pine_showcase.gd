extends "res://scripts/world_map_showcase.gd"

func _settings_hud()->CanvasLayer:return level.graphics_hud

func _preset_path(slot:int)->String:
	return "user://pine_valley_lighting_%d.cfg"%slot

func _setup_world_plants()->void:
	plants=level.cover
	plants.activate_world_light(level)

func _setup_world_audio()->void:
	audio_enabled=true

func set_audio_enabled(value:bool)->void:
	audio_enabled=value
	level.get_node("HUD/CombatAudioToggle").button_pressed=value

func _build_ui()->void:
	super._build_ui()
	_fps_label.hide()
	_hint.hide()
	_settings.gear.offset_top=74
	_settings.gear.offset_bottom=112
	_settings.gear.tooltip_text="Cài đặt đồ họa WorldMap"
	_settings.panel.visibility_changed.connect(level._graphics_changed)

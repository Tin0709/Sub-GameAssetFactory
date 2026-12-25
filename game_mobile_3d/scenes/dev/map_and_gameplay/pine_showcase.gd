extends "res://scripts/world_map_showcase.gd"

var tree_enabled:=true
var details:=preload("pine_details.gd").new()
var _switches:Dictionary={}
var _sync_skin:=false
var _scripted_before_search:=false

func _settings_hud()->CanvasLayer:return level.graphics_hud

func _preset_path(slot:int)->String:
	return "user://pine_valley_lighting_%d.cfg"%slot

func _setup_world_plants()->void:
	plants=level.cover
	plants.activate_world_light(level)

func _setup_world_audio()->void:
	audio_enabled=true

func set_source_terrain(enabled:bool)->bool:
	var result:=super.set_source_terrain(enabled)
	var ground:ShaderMaterial=level.land.surface
	ground.set_shader_parameter("ground_grade",1)
	ground.set_shader_parameter("path_blending",false)
	ground.set_shader_parameter("use_source_terrain",source_terrain_active)
	ground.set_shader_parameter("source_terrain_tiles",_source_terrain_tiles)
	if _source_terrain_tiles:
		var side:Texture2D=_source_terrain_tiles.get_meta(&"grass_side_clamped",null)
		ground.set_shader_parameter("source_grass_side",side)
		ground.set_shader_parameter("source_alternate_grass_side",_source_terrain_tiles.get_meta(&"alternate_grass_side",side))
		ground.set_shader_parameter("use_clamped_grass_side",side!=null)
	details.dirty=true
	return result

func set_audio_enabled(value:bool)->void:
	audio_enabled=value
	level.get_node("HUD/CombatAudioToggle").button_pressed=value

func _has_fixed_fixture()->bool:return true

func _canopy_ground_fill_available()->bool:
	# The valley supplies its own canopy field and terrain receiver.
	return details.field_ready and source_terrain_active and forest_active() and not _balanced_preview \
		and atmosphere_review=="combined" and _biome_profile.canopy_ground_fill.is_finite()

func _sync_forest_night_lights()->void:
	var lit:=forest_active() and atmosphere_review=="combined" and not _balanced_preview
	var moon:=moonlight_weight(hour) if lit else 0.
	var phase:=forest_replay.evening_weight(hour) if lit else 0.
	forest_replay.update(level,phase,_lighting_scale(&"forest_replay_emission"),
		_lighting_scale(&"forest_replay_placement")==1.,_lighting_scale(&"forest_replay_halo")*lerpf(1.,.67,_night_glare_weight()),
		_lamp_compression(),lit and keep_unlit_fixtures(_biome_profile))
	forest_replay.publish_bounce(_lighting_scale(&"forest_replay_bounce"))
	sculk_surface.update(level,moon,_lighting_scale(&"sculk_surface"))

func _add_level_controls(box:VBoxContainer)->void:
	for row in [
		["ForestSpruce","Forest · MD2 tall spruce (Ctrl+G)"],
		["ForestSpruceShadows","Forest · spruce shadows"],
		["Reveal","Forest · softer player reveal"],
		["SpruceGapCoverageToggle",""],
		["Terrace","Bậc thấp cạnh đường rừng"],
		["RoadStone","Cụm đá ven đường rừng"],
		["BasinStone","Hai cụm đá ở chân bậc"],
		["ForestLedgeMossToggle",""],["ForestUnderstoryToggle",""],["ForestWallVinesToggle",""],
		["ExteriorGroundToggle",""],["NorthernRidgelineToggle",""]]:
		var toggle:=CheckButton.new()
		toggle.name=row[0]
		toggle.text=row[1]
		toggle.focus_mode=Control.FOCUS_NONE
		toggle.button_pressed=true
		box.add_child(toggle)
		_switches[row[0]]=toggle
		toggle.toggled.connect(_toggle_detail.bind(row[0]))

func _toggle_detail(on:bool,key:String)->void:
	var terrain:ShaderMaterial=level.land.surface
	var canopy:ShaderMaterial=level.forest.canopy
	match key:
		"ForestSpruce":
			tree_enabled=on
			level._set_trees(on and level.get_node("HUD/MD2GrassToggle").button_pressed)
		"ForestSpruceShadows":
			for batch in level.forest.batches.values():
				batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if on else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		"Reveal":canopy.set_shader_parameter("soft_cut",on)
		"SpruceGapCoverageToggle":canopy.set_shader_parameter("fill_gaps",on)
		"ForestLedgeMossToggle":terrain.set_shader_parameter("moss",float(on))
		"ForestUnderstoryToggle":level.cover.set_shrubs(on)
		"ForestWallVinesToggle":terrain.set_shader_parameter("vines",float(on))
		"ExteriorGroundToggle":terrain.set_shader_parameter("exterior_enabled",on)
		"NorthernRidgelineToggle":terrain.set_shader_parameter("ridge_enabled",on)
		_:details.get_node(key).visible=on

func _build_ui()->void:
	level.add_child(details)
	details.setup(level)
	super._build_ui()
	_spruce_toggle=_switches.ForestSpruce
	_fps_label.hide()
	_hint.hide()
	var travel:=" · P đến thị trấn" if level.include_town else ""
	_settings._widgets["keys-help"].text="WASD di chuyển · Shift đi chậm · Space nhảy · F vũ khí%s\nG cây và cỏ · Ctrl+G cây thông · T thanh giờ · Shift+T tự chuyển giờ · F6 thời tiết\nB toàn cảnh · Tab sơ đồ · H ẩn HUD · Esc đóng · B trong Cài đặt để so sánh."%travel
	_settings.search.focus_entered.connect(_search_focus.bind(true))
	_settings.search.focus_exited.connect(_search_focus.bind(false))
	_settings._widgets["player-skin"].tooltip_text="Đồng bộ với trang phục trên thanh chiến đấu."
	_bind_local_controls()
	_settings.gear.offset_top=74
	_settings.gear.offset_bottom=112
	_settings._resize()
	_settings.gear.tooltip_text="Cài đặt đồ họa WorldMap"
	_settings.panel.visibility_changed.connect(level._graphics_changed)

func _bind_local_controls()->void:
	for keys in [details.TERRAIN_CONTROLS,details.FOREST_CONTROLS]:
		for id in keys:
			var slider:HSlider=_lighting_sliders.get(id)
			if slider:slider.editable=not _balanced_preview

func _refresh_lighting_mix(effect:StringName=&"")->void:
	super._refresh_lighting_mix(effect)
	details.dirty=true
	_bind_local_controls()

func _update_terrain_controls()->void:
	# The local terrain shader works independently of the WorldMap tile bake.
	for key in [&"day_grass_ground_tone",&"day_grass_sky_height"]:
		if _lighting_sliders.has(key):
			_lighting_sliders[key].editable=_grass_ground_tone_editable() if key==&"day_grass_ground_tone" else _grass_sky_height_editable()
	if details.dirty:_bind_local_controls()

func _refresh_terrain_shadow_sliders()->void:
	_bind_local_controls()

func _search_focus(focused:bool)->void:
	if not is_instance_valid(level.player):return
	if focused:
		_scripted_before_search=level.player.scripted_input
		level.player.release_inputs()
		level.player.requested_direction=Vector2.ZERO
	level.player.scripted_input=true if focused else _scripted_before_search

func _select_player_skin(index:int)->void:
	if _sync_skin:return
	_sync_skin=true
	var id:=int(_skin_picker.get_item_id(index))
	for item in level.CUSTOM_SKINS:
		if level.CUSTOM_SKINS[item]==_skin_picker.get_item_metadata(index):id=item
	if id==0 or level.CUSTOM_SKINS.has(id):
		if _active_skin!=0:super._select_player_skin(0)
		level._select_skin(id)
		var picker:OptionButton=level.get_node("HUD/PlayerSkin")
		picker.select(picker.get_item_index(level._selected_skin))
	else:
		level._select_skin(0)
		level.get_node("HUD/PlayerSkin").select(0)
		super._select_player_skin(index)
	_sync_skin=false

func toolbar_skin(id:int)->void:
	if _sync_skin or _skin_picker==null:return
	if _active_skin!=0:super._select_player_skin(0)
	_skin_picker.select(0)
	for index in range(2,_skin_picker.item_count):
		if level.CUSTOM_SKINS.get(id,"")==_skin_picker.get_item_metadata(index):
			_skin_picker.select(index)
			break

func _process(delta:float)->void:
	super._process(delta)
	_hint.hide()
	if not level.loaded:return
	level._follow_graphics_time()

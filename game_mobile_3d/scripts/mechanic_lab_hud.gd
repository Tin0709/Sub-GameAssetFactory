extends CanvasLayer
## Retain the existing Lab node paths and signal connections, including the preset controls.
const Duffel := preload("res://scripts/mechanic_lab_duffel.gd")
const MINT := Color("8ce8c8")
const PAGES := [
	[["ZOMBIE"], ["ZombieGait"], ["ZombieSight"], ["BaseZombieToggle"], ["CrowdComposition"],
	 ["CrowdSpawnCount", "SpawnCrowd"], ["SÂN THỬ"], ["ArenaLayout"], ["FloorSurface"], ["MD2GrassToggle"]],
	[["VA CHẠM"], ["ImpactFxButton"], ["CameraShake"], ["Hitstop"], ["RAGDOLL"],
	 ["RagdollTuning"], ["RagdollLifetime"], ["RagdollPhysicsButton"], ["DropMedium", "DropHigh"]],
	[["HIỂN THỊ"], ["RenderScale"], ["FrameRate"], ["ÂM THANH"], ["CombatAudioToggle"], ["AudioMixButton"],
	 ["CẤU HÌNH"], ["TuningPresets"]]
]
const EXTRAS := {"ImpactFxButton":"ImpactFxPanel", "AudioMixButton":"AudioMixPanel",
	"RagdollPhysicsButton":"RagdollPhysicsPanel"}
var _bag: MeshInstance3D
var _drawer: Panel
var _tabs: Array[Button] = []
var _items: Array[Control] = []
var _pages: Array[int] = []
var _heights: Array[float] = []
var _page := 0
# A level can supply its own world controls while sharing the combat and system tabs.
var world_rows: Array = PAGES[0]

func _box(color: Color, radius := 8, padding := 10) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	style.content_margin_left = padding
	style.content_margin_right = padding
	return style

func _place(control: Control, x: float, y: float, width: float, height: float) -> void:
	control.set_anchors_preset(Control.PRESET_TOP_LEFT)
	control.position = Vector2(x, y)
	control.size = Vector2(width, height)

func _back(name_: String, x: int, y: int, width: int, height: int) -> Panel:
	var panel := Panel.new()
	panel.name = name_
	var style := _box(Color("101c24ee"), 13)
	style.set_border_width_all(1)
	style.border_color = Color("ffffff23")
	style.shadow_size = 5
	style.shadow_color = Color("00000038")
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)
	move_child(panel, 0)
	_place(panel, x, y, width, height)
	return panel

func _style(button: Button, active := false) -> void:
	button.add_theme_font_size_override("font_size", 15)
	button.add_theme_stylebox_override("normal", _box(Color("255448") if active else Color("ffffff12")))
	button.add_theme_stylebox_override("hover", _box(Color("345a60")))
	button.add_theme_stylebox_override("pressed", _box(Color("246855")))
	button.add_theme_stylebox_override("hover_pressed", _box(Color("327564")))
	button.add_theme_color_override("font_color", MINT if active else Color("edf4f8"))
	button.add_theme_color_override("font_pressed_color", Color.WHITE)
	button.focus_mode = Control.FOCUS_NONE
	if button is OptionButton:
		button.fit_to_longest_item = false
		button.clip_text = true

func setup(ready_player: bool) -> void:
	_back("Toolbar", 14, 12, 1252, 62)
	$Title.text = "MechanicLab"
	$Title.add_theme_color_override("font_color", MINT)
	$Title.add_theme_font_size_override("font_size", 19)
	$Title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_place($Title, 32, 22, 138, 42)
	$SpawnZombie.text = "+ Zombie"
	$SpawnZombie.tooltip_text = "Thêm một zombie trưởng thành."
	$SpawnBabyZombie.text = "+ Baby"
	$SpawnBabyZombie.tooltip_text = "Thêm một zombie con."
	$PinkDuffel.disabled = not ready_player
	$PinkDuffel.toggled.connect(_wear)
	$Settings.toggled.connect(_toggle)
	var x := 176
	for pair in [[$Settings,107], [$Weapon,209], [$PlayerSkin,158], [$PinkDuffel,118],
			[$SpawnZombie,100], [$SpawnBabyZombie,80], [$SpawnMossy,90]]:
		var button: Button = pair[0]
		_style(button, button in [$SpawnZombie, $SpawnBabyZombie, $SpawnMossy])
		_place(button, x, 22, pair[1], 42)
		x += pair[1] + 8
	$PinkDuffel.add_theme_color_override("font_color", Color("ffbfd2"))
	$PinkDuffel.add_theme_stylebox_override("pressed", _box(Color("913e62")))
	$PinkDuffel.add_theme_stylebox_override("hover_pressed", _box(Color("aa5073")))
	_place($"../CombatHUD/PlayerHealth", 1086, 17, 160, 26)
	_place($TimeOfDay, 1086, 43, 160, 23)
	$TimeOfDay.add_theme_color_override("font_color", Color("c6d5dc"))
	_place($"../CombatHUD/CrossbowAmmo", 940, 79, 306, 32)
	$"../CombatHUD/CrossbowAmmo".horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_style($"../CombatHUD/ViewMode")
	$"../CombatHUD/ViewMode".add_theme_stylebox_override("normal", _box(Color("101c24cc")))
	_place($SpawnStatus, 436, 80, 488, 70)
	$SpawnStatus.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	$SpawnStatus.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place($Controls, 134, 657, 914, 48)
	$Controls.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	$Controls.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	$Controls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	$Controls.add_theme_stylebox_override("normal", _box(Color("101c24d9")))
	$RagdollTuning.add_theme_constant_override("separation", 6)
	for row in [$RagdollTuning/Launch, $RagdollTuning/Gravity, $Hitstop, $CameraShake, $RagdollLifetime]:
		row.get_node("Value").custom_minimum_size.x = 182
		row.get_node("Slider").size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_drawer = _back("SettingsCard", 14, 82, 406, 500)
	for label in ["Thế giới", "Combat", "Hệ thống"]:
		var tab := Button.new()
		tab.text = label
		tab.name = "Tab" + str(_tabs.size())
		tab.toggle_mode = true
		tab.pressed.connect(_select_tab.bind(_tabs.size()))
		add_child(tab)
		_style(tab)
		_place(tab, 30 + _tabs.size() * 126, 98, 122, 40)
		_tabs.append(tab)
	for page in PAGES.size():
		_build_page(page)
	for key: String in EXTRAS:
		var panel: PanelContainer = get_node(EXTRAS[key])
		_place(panel, 870, 120, 396, 1)
		var background := _box(Color("101c24fa"), 12, 16)
		background.content_margin_top = 14
		background.content_margin_bottom = 14
		panel.add_theme_stylebox_override("panel", background)
		for picker in panel.find_children("*", "OptionButton", true, false):
			_style(picker)
			picker.custom_minimum_size.y = 38
		move_child(panel, -1)
	_toggle(false)

func _build_page(page: int) -> void:
	var y := 148
	var rows: Array = world_rows if page == 0 else PAGES[page]
	for row: Array in rows:
		var heading: bool = row[0] == row[0].to_upper()
		var height := 27 if heading else (74 if row[0] == "RagdollTuning" else 40)
		var width := 374 if row.size() == 1 else 183
		for i in row.size():
			var item: Control
			if heading:
				var label := Label.new()
				label.text = row[0]
				label.add_theme_font_size_override("font_size", 13)
				label.add_theme_color_override("font_color", MINT)
				label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
				add_child(label)
				item = label
			else:
				item = get_node(row[i])
				if not item.visible:
					continue
				if item is Button:
					_style(item)
			_place(item, 30 + i * (width + 8), y, width, height)
			_items.append(item)
			_pages.append(page)
		y += height + 7
	_heights.append(y - 82 + 9)

func _toggle(open: bool) -> void:
	_drawer.visible = open
	$Settings.text = "Thu gọn  ▴" if open else "Tùy chỉnh  ▾"
	$Controls.visible = open
	for tab in _tabs:
		tab.visible = open
	_select_tab(_page)

func _select_tab(page: int) -> void:
	if page != _page or not _drawer.visible:
		for key: String in EXTRAS:
			get_node(key).button_pressed = false
	_page = page
	_drawer.size.y = _heights[page]
	for i in _tabs.size():
		_tabs[i].set_pressed_no_signal(i == page)
	for i in _items.size():
		_items[i].visible = _drawer.visible and _pages[i] == page

func _wear(enabled: bool) -> void:
	if enabled and _bag == null:
		var candidate := Duffel.new()
		if not candidate.setup(get_parent().player, get_parent()._combat_audio):
			candidate.free()
			$PinkDuffel.set_pressed_no_signal(false)
			$SpawnStatus.text = "Không tìm thấy bản xuất túi hồng hợp lệ trong Player Asset/MechanicLab."
			return
		_bag = candidate
	elif _bag != null:
		_bag.set_worn(enabled)
	$PinkDuffel.text = "Tháo túi hồng" if enabled else "Đeo túi hồng"

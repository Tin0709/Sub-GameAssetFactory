extends ColorRect
## Uses the combat picker as the source of names and existing item art.
signal chosen(slot:int)
signal dismissed

const GOLD := Color("ffce78")
const INK := Color("112128")
const PAPER := Color("f4f5e8")
var box := Panel.new()
var items:Dictionary = {}
var equipped:Label

func _style(fill:Color, border:Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(9)
	return style

func _caption(title:String, pt:Vector2, font_size:int, tint:Color) -> Label:
	var caption := Label.new()
	caption.text = title
	caption.position = pt
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption.add_theme_font_size_override("font_size",font_size)
	caption.add_theme_color_override("font_color",tint)
	box.add_child(caption)
	return caption

# The three blades are text-only in the original picker.
func _blade_icon(title:String) -> ImageTexture:
	var image := Image.create(24,24,false,Image.FORMAT_RGBA8)
	var width := 5 if title=="Curved Greatsword" else (2 if title=="Sabre" else 3)
	for i in 16:
		var curve := maxi(0,i-10)/2 if title!="Sword" else 0
		var edge := 5+i-curve
		for j in mini(width,16-i):
			image.set_pixel(edge+j,17-i,Color("fdf6d5") if j==0 else Color("8aafc1"))
	for i in 5:
		image.fill_rect(Rect2i(1+i,21-i,2,2),Color("b77951"))
	for i in 7:
		image.fill_rect(Rect2i(2+i,14+i,2,2),GOLD)
	return ImageTexture.create_from_image(image)

func setup(source:OptionButton, groups:Dictionary, shortcuts:Dictionary) -> void:
	hide()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color = Color("051117a8")
	add_child(box)
	box.size = Vector2(1052,520)
	box.add_theme_stylebox_override("panel",_style(INK, Color("52726d")))
	_caption("Kho vũ khí",Vector2(28,18),27,PAPER)
	_caption("RỪNG THÔNG    /    TẠM DỪNG",Vector2(30,58),12,Color("97c6b8"))
	var close := Button.new()
	close.text = "Đóng   ·   Esc"
	close.position = Vector2(890,26)
	close.size = Vector2(132,40)
	close.focus_mode = Control.FOCUS_NONE
	close.add_theme_stylebox_override("normal",_style(Color("253b41"),Color("3a5155")))
	close.pressed.connect(func():dismissed.emit())
	box.add_child(close)
	var column := 0
	for group:String in groups:
		var x := 28+column*252
		_caption(group,Vector2(x+2,93),14,GOLD)
		var row := 0
		for slot:int in groups[group]:
			var button := Button.new()
			button.position = Vector2(x,126+row*64)
			button.size = Vector2(240,56)
			button.toggle_mode = true
			button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			button.icon = source.get_item_icon(slot)
			button.add_theme_constant_override("icon_max_width",36)
			button.add_theme_constant_override("h_separation",9)
			var title := source.get_item_text(slot)
			if button.icon==null and title in ["Sabre","Sword","Curved Greatsword"]:
				button.icon = _blade_icon(title)
			button.text = title.replace("Prime Enchanter's Gauntlets","Prime Enchanter's\nGauntlets")
			button.tooltip_text = title
			button.add_theme_font_size_override("font_size",15)
			button.alignment = HORIZONTAL_ALIGNMENT_LEFT
			button.add_theme_color_override("font_color",PAPER)
			button.add_theme_color_override("font_pressed_color",INK)
			button.add_theme_color_override("font_hover_pressed_color",INK)
			var focus := _style(Color.TRANSPARENT,Color("a9d4c8"))
			focus.set_expand_margin_all(2.)
			button.add_theme_stylebox_override("focus",focus)
			var key:Variant = shortcuts.find_key(slot)
			if key!=null:
				var hint := Label.new()
				hint.text = OS.get_keycode_string(key)
				hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
				hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				hint.position = Vector2(204,15)
				hint.size = Vector2(27,26)
				hint.add_theme_font_size_override("font_size",14)
				hint.add_theme_stylebox_override("normal",_style(Color("15262b"),Color("557470")))
				button.add_child(hint)
			for state in ["normal","hover","pressed","hover_pressed"]:
				var active:bool = state.ends_with("pressed")
				var fill := GOLD if active else (Color("35544f") if state=="hover" else Color("20353b"))
				var style := _style(fill,GOLD if active else Color("345056"))
				style.content_margin_left = 12
				style.content_margin_right = 8
				button.add_theme_stylebox_override(state,style)
			button.pressed.connect(chosen.emit.bind(slot))
			box.add_child(button)
			items[slot] = button
			row+=1
		column+=1
	equipped = _caption("",Vector2(30,464),16,PAPER)
	_caption("X   Đổi về món trước      ·      1–0   Chọn nhanh      ·      F   Đóng",Vector2(560,466),14,Color("bdd2ca"))
	get_viewport().size_changed.connect(_fit)
	_fit()

func _fit() -> void:
	var viewport := get_viewport_rect().size
	box.scale = Vector2.ONE*minf(1.,minf((viewport.x-24.)/box.size.x,(viewport.y-24.)/box.size.y))
	box.position = ((viewport-box.size*box.scale)*.5).round()

func open(slot:int) -> void:
	for index:int in items:
		items[index].set_pressed_no_signal(slot==index)
	equipped.text = "Đang cầm    /    "+items[slot].tooltip_text
	show()
	items[slot].grab_focus()

func _gui_input(event:InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		if not box.get_global_rect().has_point(event.position):
			dismissed.emit()
		accept_event()

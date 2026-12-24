extends Control
signal changed(minutes:int)
const TRACK:=Rect2(22,51,320,7)
const GOLD:=Color("ffcf75")
const INK:=Color("10232bec")
const PAPER:=Color("fff4db")
const PRESETS:=[435,720,1035,1320]
const TITLES:=["Ban mai","Giữa trưa","Hoàng hôn","Đêm"]
var slider:=HSlider.new()
var ramp:=GradientTexture2D.new()
var buttons:Array[Button]=[]
var font:=ThemeDB.fallback_font

func _ready()->void:
	name="SunClock"
	mouse_filter=Control.MOUSE_FILTER_STOP
	mouse_force_pass_scroll_events=false
	size=Vector2(364,126)
	ramp.gradient=Gradient.new()
	ramp.gradient.offsets=PackedFloat32Array([0.,.19,.25,.31,.5,.72,.78,.84,1.])
	ramp.gradient.colors=PackedColorArray([Color("52669c"),Color("8592c6"),Color("f08760"),GOLD,Color("fff5c0"),Color("ffb259"),Color("e98073"),Color("766594"),Color("52669c")])
	ramp.width=320
	ramp.height=7
	slider.name="DaySlider"
	slider.max_value=1440
	slider.step=1
	slider.position=Vector2(13,39)
	slider.size=Vector2(338,31)
	slider.scrollable=false
	slider.focus_mode=Control.FOCUS_NONE
	slider.mouse_force_pass_scroll_events=false
	slider.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	slider.tooltip_text="Kéo để đổi giờ   ·   ← / →  từng phút"
	for style in ["slider","grabber_area","grabber_area_highlight"]:
		slider.add_theme_stylebox_override(style,StyleBoxEmpty.new())
	var knob:=GradientTexture2D.new()
	knob.width=18
	knob.height=18
	knob.fill=GradientTexture2D.FILL_RADIAL
	knob.fill_from=Vector2(.5,.5)
	knob.fill_to=Vector2(1.,.5)
	knob.gradient=Gradient.new()
	knob.gradient.offsets=PackedFloat32Array([0.,.4,.45,.69,.74,.94,1.])
	knob.gradient.colors=PackedColorArray([GOLD,GOLD,PAPER,PAPER,INK,INK,Color.TRANSPARENT])
	for key in ["grabber","grabber_highlight"]:slider.add_theme_icon_override(key,knob)
	add_child(slider)
	slider.value_changed.connect(_scrub)
	for i in 4:
		var b:=Button.new()
		b.text=TITLES[i]
		b.position=Vector2([13,90,180,277][i],86)
		b.size=Vector2([71,84,91,74][i],28)
		b.clip_text=true
		b.focus_mode=Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size",12)
		b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
		b.toggle_mode=true
		b.pressed.connect(select.bind(i))
		b.add_theme_stylebox_override("normal",_panel(Color("23383e")))
		b.add_theme_stylebox_override("hover",_panel(Color("395158")))
		b.add_theme_stylebox_override("pressed",_panel(GOLD))
		b.add_theme_stylebox_override("hover_pressed",_panel(PAPER))
		b.add_theme_color_override("font_pressed_color",INK)
		b.add_theme_color_override("font_hover_pressed_color",INK)
		add_child(b)
		buttons.append(b)
	get_viewport().size_changed.connect(_place)
	_place()

func _place()->void:
	var viewport:=get_viewport_rect().size
	scale=Vector2.ONE*clampf(minf(viewport.x/1200.,viewport.y/720.),.68,1.32)
	position=Vector2(viewport.x-(size.x+18.)*scale.x,18.*scale.y).round()

func _panel(color:Color)->StyleBoxFlat:
	var panel:=StyleBoxFlat.new()
	panel.bg_color=color
	panel.set_content_margin_all(1.)
	panel.set_corner_radius_all(5)
	return panel

func select(index:int)->void:
	slider.set_value_no_signal(PRESETS[index])
	_scrub(slider.value)

func _scrub(value:float)->void:
	for i in 4:buttons[i].set_pressed_no_signal(roundi(value)==PRESETS[i])
	changed.emit(roundi(value))
	queue_redraw()

func _draw()->void:
	draw_style_box(_panel(INK),Rect2(Vector2.ZERO,size))
	var m:=roundi(slider.value)
	draw_string(font,Vector2(18,31),"%02d:%02d"%[m/60,m%60],HORIZONTAL_ALIGNMENT_LEFT,-1,22,PAPER)
	draw_string(font,Vector2(147,29),"THỜI GIAN    ·    T  Ẩn",HORIZONTAL_ALIGNMENT_RIGHT,198,13,GOLD)
	draw_texture_rect(ramp,TRACK,false)
	for i in 5:
		var x:=TRACK.position.x+i*80.
		draw_string(font,Vector2(x-14,78),"%02d"%(6*i),HORIZONTAL_ALIGNMENT_CENTER,28,12,Color("bfced3"))

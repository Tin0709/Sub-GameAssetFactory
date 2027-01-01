extends PopupPanel
## This lab keeps its own preferences outside the game and research assets.
const PRESET="user://creek_meadow.cfg"
var level
var toggle:=CheckBox.new()
var slider:=HSlider.new()
var value:=Label.new()
var notice:=Label.new()
var paint:=HSlider.new()
var paint_value:=Label.new()
var sky:=HSlider.new()
var sky_value:=Label.new()
var gap:=HSlider.new()
var gap_value:=Label.new()
var lantern:=HSlider.new()
var lantern_value:=Label.new()
var defaults:Dictionary
var previous:Dictionary

func snapshot()->Dictionary:
	var strength=level.valley.mat.get_shader_parameter("painted_ground")
	return {"strength":level.grass_shade,"enabled":level.grass_shade_enabled,
		"intensity":float(strength) if strength!=null else 0.,
		"paving_clouds":float(level.street.plan.clay.get_shader_parameter("paving_clouds")) if level.street.plan.street_daylight else 0.,
		"opening":level.meadow_opening,"lantern_fill":level.look.grass_lamp_fill}

func control_row(column:VBoxContainer,caption:String,bar:HSlider,label:Label,tip:String,shown:bool):
	var header:=HBoxContainer.new()
	column.add_child(header)
	var title:=Label.new()
	title.text=caption
	title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	header.add_child(title)
	header.add_child(label)
	bar.max_value=1.
	bar.step=.01
	bar.tooltip_text=tip
	column.add_child(bar)
	header.visible=shown
	bar.visible=shown
	bar.value_changed.connect(func(_v):apply_controls())

func setup(world,blades:bool):
	level=world
	defaults=snapshot()
	add_theme_stylebox_override("panel",level.field())
	var column:=VBoxContainer.new()
	add_child(column)
	column.custom_minimum_size.x=322
	column.add_theme_constant_override("separation",8)
	control_row(column,"Họa tiết nền",paint,paint_value,
		"Họa tiết cỏ, đất, ruộng, đá và màu ở gốc cỏ. Kéo về 0% để xem nền cũ.",
		level.valley.mat.get_shader_parameter("ground_motifs")!=null)
	var fields_only=not preload("sky_drift.gd").shade_surfaces(level)
	control_row(column,"Bóng mây trên cây trồng" if fields_only else "Bóng mây trên phố và đồng",sky,sky_value,
		"Bóng mây trên lúa, ngô và rơm." if fields_only else "Bóng mây trên lúa, ngô, rơm, đường, cầu, sân và mái nhà. Giữ ánh đèn và nội thất.",
		level.street.plan.street_daylight)
	control_row(column,"Độ thưa của cỏ",gap,gap_value,
		"Tăng khoảng trống giữa các khóm để lộ hoa và nền đất. 0% giữ độ phủ ban đầu.",
		blades and level.valley.cover_profile!=null)
	control_row(column,"Ánh đèn trên ngọn cỏ",lantern,lantern_value,
		"Làm dịu các mảng tối trên ngọn cỏ dưới đèn của nhân vật. Dùng Y để bật hoặc tắt đèn.",
		blades and level.valley.cover_profile!=null)
	var title:=HBoxContainer.new()
	column.add_child(title)
	toggle.text="Bóng cỏ ban ngày"
	toggle.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	title.add_child(toggle)
	title.add_child(value)
	slider.min_value=0.
	slider.max_value=1.
	slider.step=.01
	slider.tooltip_text="Giảm nắng ở chân bụi, giữ sáng ngọn cỏ. Tắt để so sánh."
	column.add_child(slider)
	title.visible=blades
	slider.visible=blades
	notice.add_theme_font_size_override("font_size",13)
	notice.modulate=Color("c0dcd1")
	column.add_child(notice)
	var row:=HBoxContainer.new()
	column.add_child(row)
	for label in ["Hoàn tác","Mặc định","Tải","Lưu","Xong"]:
		var button:=Button.new()
		button.text=label
		row.add_child(button)
		button.pressed.connect(action.bind(label))
	toggle.toggled.connect(func(_on):apply_controls())
	slider.value_changed.connect(func(_v):apply_controls())
	if FileAccess.file_exists(PRESET):load_preset()

func open():
	if visible:
		hide()
		return
	previous=snapshot()
	display(previous)
	var box:=Vector2i(get_contents_minimum_size().ceil())
	popup(Rect2i(Vector2i(14,clampi(level.get_viewport().size.y-box.y-10,0,125)),box))

func display(state:Dictionary):
	lantern.set_value_no_signal(state.lantern_fill)
	sky.set_value_no_signal(state.paving_clouds)
	gap.set_value_no_signal(state.opening)
	paint.set_value_no_signal(state.intensity)
	toggle.set_pressed_no_signal(state.enabled)
	slider.set_value_no_signal(state.strength)
	apply_controls()

func apply_controls():
	if sky.visible:
		level.street.plan.clay.set_shader_parameter("paving_clouds",sky.value)
		level.look.drift.exterior_response(level)
		sky_value.text="%d%%"%roundi(sky.value*100.)
	if paint.visible:
		level.lots.paint(paint.value)
		for mat in [level.valley.mat,level.valley.park,level.street.plan.clay]:
			if mat.get_shader_parameter("ground_motifs"):
				mat.set_shader_parameter("painted_ground",paint.value)
		if level.valley.flora.viewer:
			level.valley.flora.viewer.set_root_pigment(paint.value)
		paint_value.text="%d%%"%roundi(paint.value*100.)
	if gap.visible:
		level.set_meadow_opening(gap.value)
		gap_value.text="%d%%"%roundi(gap.value*100.)
	if lantern.visible:
		level.look.grass_lamp_fill=lantern.value
		level.look.refresh_grass_lamp()
		lantern_value.text="%d%%"%roundi(lantern.value*100.)
	level.grass_shade=slider.value
	level.grass_shade_enabled=toggle.button_pressed
	slider.editable=toggle.button_pressed
	value.text="%d%%"%roundi(slider.value*100.) if toggle.button_pressed else "Tắt"
	if level.look.active:level.look.refresh_grass_shade()
	notice.text="Chân cỏ dịu hơn, ngọn vẫn bắt nắng."
	if not slider.visible:notice.text="Kéo về 0% để xem nền cũ."
	elif not level.look.enabled:notice.text="Chọn WorldMap hoặc Sương đêm + để xem."
	elif level.lighting.minutes<=360 or level.lighting.minutes>=1110:notice.text="Y bật hoặc tắt đèn khi đang chơi."

func save_preset(path:=PRESET)->Error:
	var config:=ConfigFile.new()
	if sky.visible:config.set_value("ground","paving_clouds",sky.value)
	if paint.visible:config.set_value("ground","intensity",paint.value)
	if level.valley.cover_profile:
		config.set_value("grass","opening",level.meadow_opening)
		config.set_value("grass","lantern_fill",level.look.grass_lamp_fill)
	config.set_value("grass","enabled",level.grass_shade_enabled)
	config.set_value("grass","strength",level.grass_shade)
	return config.save(path)

func load_preset(path:=PRESET)->Error:
	var config:=ConfigFile.new()
	var error:=config.load(path)
	if error!=OK:return error
	var state=defaults.duplicate()
	state.enabled=config.get_value("grass","enabled",null)
	if not state.enabled is bool or not config.has_section_key("grass","strength"):return ERR_INVALID_DATA
	for key in ["strength","intensity","opening","lantern_fill","paving_clouds"]:
		var scope="ground" if key in ["intensity","paving_clouds"] else "grass"
		var amount=config.get_value(scope,key,defaults[key])
		if not (amount is float or amount is int):return ERR_INVALID_DATA
		if not is_finite(amount) or amount<0. or amount>1.:return ERR_INVALID_DATA
		state[key]=float(amount)
	display(state)
	return OK

func action(label:String):
	match label:
		"Hoàn tác":display(previous)
		"Mặc định":display(defaults)
		"Tải":notice.text="Đã tải thiết lập." if load_preset()==OK else "Chưa có thiết lập hợp lệ."
		"Lưu":notice.text="Đã lưu cho lần mở The Creek sau." if save_preset()==OK else "Không lưu được thiết lập."
		"Xong":hide()

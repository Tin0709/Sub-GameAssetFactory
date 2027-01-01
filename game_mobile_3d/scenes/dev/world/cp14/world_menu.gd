extends Control
## CP14 only. The existing world owns every command, camera and destination.
const Gardens=preload("garden_sites.gd")
const Inspector=preload("catalog.gd")
const MINT=Color("99edc9")
const INK=Color("112525")
const PALE=Color("e9f2ee")
const MUTED=Color("abc5be")
const ICONS={
	"pin":"M12 22S4 14 4 9a8 8 0 1 1 16 0c0 5-8 13-8 13ZM15 9a3 3 0 1 1-6 0 3 3 0 1 1 6 0",
	"map":"M2 6l7-3 6 3 7-3v15l-7 3-6-3-7 3ZM9 3v15m6-12v15",
	"fly":"M2 10L22 2l-8 20-3-9ZM11 13L22 2",
	"clock":"M22 12a10 10 0 1 1-20 0 10 10 0 1 1 20 0M12 6v6l4 2",
	"tools":"M2 7h4m4 0h12M2 17h12m4 0h4M10 7a2 2 0 1 1-4 0 2 2 0 1 1 4 0M18 17a2 2 0 1 1-4 0 2 2 0 1 1 4 0",
	"lab":"M14 5l-7 7 7 7",
	"chair":"M5 12V7q0-3 3-3h8q3 0 3 3v5M6 19v2m12-2v2M6 14h12v-2a2 2 0 0 1 4 0v4q0 3-3 3H5q-3 0-3-3v-4a2 2 0 0 1 4 0Z",
	"close":"M6 6l12 12M18 6L6 18"}
var w
var bar
var panels=[]
var pages=[]
var tabs=[]
var tools_button
var time_button
var places_button
var find_box
var results
var results_scroll
var groups=[]
var category=0
var matches=[]
var options={}
var label_count
var icons={}

func skin(fill:Color,radius=7,pad=10):
	var box=StyleBoxFlat.new()
	box.bg_color=fill
	box.set_corner_radius_all(radius)
	box.content_margin_left=pad
	box.content_margin_right=pad
	box.content_margin_top=4
	box.content_margin_bottom=4
	return box

func frame(node):
	var box=skin(Color("112323fc"),13,6)
	box.content_margin_top=6
	box.content_margin_bottom=6
	box.set_border_width_all(1)
	box.border_color=Color("ffffff24")
	box.shadow_color=Color("030e1355")
	box.shadow_size=7
	box.shadow_offset=Vector2(0,3)
	node.add_theme_stylebox_override("panel",box)

func decorate(b,icon=""):
	b.add_theme_font_size_override("font_size",15)
	b.add_theme_stylebox_override("normal",skin(Color("243938")))
	b.add_theme_stylebox_override("hover",skin(Color("35514c")))
	b.add_theme_stylebox_override("pressed",skin(MINT))
	b.add_theme_stylebox_override("hover_pressed",skin(MINT))
	b.add_theme_stylebox_override("disabled",skin(Color("1d302f")))
	for prefix in ["font","icon"]:
		for suffix in ["","_hover","_pressed","_hover_pressed","_disabled"]:
			b.add_theme_color_override("icon_normal_color" if prefix=="icon" and suffix.is_empty() else prefix+suffix+"_color",INK if "pressed" in suffix else Color("88a29b") if suffix=="_disabled" else PALE)
	b.custom_minimum_size.y=35
	b.add_theme_constant_override("h_separation",7)
	if icon!="":
		if not icons.has(icon):
			var img=Image.new()
			img.load_svg_from_string('<svg xmlns="http://www.w3.org/2000/svg" width="18" height="18" viewBox="0 0 24 24"><path d="'+ICONS[icon]+'" stroke="white" stroke-width="2" fill="none" stroke-linecap="round" stroke-linejoin="round"/></svg>')
			icons[icon]=ImageTexture.create_from_image(img)
		b.icon=icons[icon]
	return b

func button(parent,caption,cb,icon="",tip=""):
	var b=w.tool(parent,Button.new())
	decorate(b,icon)
	b.text=caption
	b.tooltip_text=tip
	b.pressed.connect(cb)
	return b

func line(parent):
	var row=w.tool(parent,HBoxContainer.new())
	row.add_theme_constant_override("separation",5)
	return row

func caption(parent,title,tint=MUTED):
	var l=w.tool(parent,Label.new())
	l.text=title
	l.add_theme_font_size_override("font_size",14)
	l.add_theme_color_override("font_color",tint)
	return l

func fill(control):
	control.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	return control

func separator(parent):
	var divider=w.tool(parent,ColorRect.new())
	divider.custom_minimum_size=Vector2(1,20)
	divider.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	divider.color=Color("ffffff28")

func setup(world,terrain):
	w=world
	name="CP14Menu"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=MOUSE_FILTER_IGNORE
	var hud=w.hud
	bar=hud.get_parent()
	get_parent().move_child(bar,-1)
	frame(bar)
	hud.add_theme_constant_override("separation",5)
	var back=hud.get_child(0)
	decorate(back,"lab")
	back.text="Lab"
	back.tooltip_text="Quay lại Architecture Lab"
	var furniture=decorate(hud.get_node("CP14Furniture"),"chair")
	w.dropdown.hide()
	w.readout.hide()
	places_button=button(hud,"Địa điểm",toggle.bind(0),"pin")
	places_button.custom_minimum_size.x=181
	places_button.alignment=HORIZONTAL_ALIGNMENT_LEFT
	places_button.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	places_button.clip_text=true
	separator(hud)
	decorate(w.lens_menu)
	w.lens_menu.custom_minimum_size.x=143
	hud.move_child(w.lens_menu,-1)
	quick("MD2",KEY_C,"Khóa góc nhìn theo Jade")
	quick("Bay",KEY_F,"Bay tự do","fly")
	quick("Bản đồ",KEY_M,"Mở hoặc đóng bản đồ","map")
	separator(hud)
	hud.move_child(furniture,-1)
	time_button=button(hud,"00:00",toggle.bind(1,0),"clock","Thời gian và ánh sáng")
	time_button.custom_minimum_size.x=85
	time_button.add_theme_color_override("font_color",Color("ffe2ac"))
	tools_button=button(hud,"Công cụ",toggle.bind(1),"tools","Cài đặt, di chuyển và phím tắt")
	tools_button.add_theme_stylebox_override("normal",skin(MINT))
	for key in ["font_color","icon_normal_color"]:tools_button.add_theme_color_override(key,INK)
	build_places(drawer("Đến địa điểm"))
	build_tools(drawer("Công cụ"),terrain)
	for b in [places_button,tools_button]:b.toggle_mode=true
	w.lens_menu.pressed.connect(close)
	w.lens_menu.item_selected.connect(func(_i):refresh())
	refresh()

func drawer(title):
	var panel=w.tool(self,PanelContainer.new())
	frame(panel)
	panels.append(panel)
	panel.hide()
	var box=w.tool(panel,VBoxContainer.new())
	box.add_theme_constant_override("separation",8)
	box.custom_minimum_size.x=414
	var top=line(box)
	caption(top,"  "+title,PALE).add_theme_font_size_override("font_size",18)
	fill(w.tool(top,Control.new()))
	if panels.size()==1:label_count=caption(top,"",MINT)
	else:caption(top,"CP14  /  1,08 km²  ",MINT)
	button(top,"",close,"close","Đóng  ·  Esc")
	return box

func build_places(parent):
	find_box=LineEdit.new()
	parent.add_child(find_box)
	find_box.placeholder_text="Tìm tên, số nhà hoặc mã lô…"
	find_box.clear_button_enabled=true
	find_box.custom_minimum_size.y=38
	find_box.add_theme_font_size_override("font_size",15)
	find_box.add_theme_stylebox_override("normal",skin(Color("304544")))
	find_box.add_theme_color_override("caret_color",MINT)
	find_box.text_changed.connect(filter_places)
	find_box.text_submitted.connect(func(_q):
		if matches.size():travel(matches[0]))
	find_box.focus_entered.connect(func():w.street.player.set_physics_process(false))
	find_box.focus_exited.connect(func():w.street.player.set_physics_process(w.lens_id<2))
	var filters=line(parent)
	for title in ["Tất cả","Nhà dân","Công trình","Địa danh"]:
		var pick=fill(button(filters,title,select_group.bind(groups.size())))
		pick.toggle_mode=true
		groups.append(pick)
	results_scroll=w.tool(parent,ScrollContainer.new())
	results_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	results_scroll.custom_minimum_size.y=309
	results=fill(w.tool(results_scroll,VBoxContainer.new()))
	var by_title={}
	for b in w.valley.layout.buildings:by_title["%02d · %s"%[int(b.num),b.name]]=b.id
	for i in w.dropdown.item_count:
		var title=w.dropdown.get_item_text(i)
		var id=by_title.get(title,"")
		var home=Gardens.SITES.has(id)
		var row=line(results)
		var target=fill(button(row,title,travel.bind(i),"","Đưa Jade tới "+title))
		target.alignment=HORIZONTAL_ALIGNMENT_LEFT
		target.clip_text=true
		target.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		row.set_meta("search",fold(title+" "+id+(" "+Gardens.family(id) if home else "")))
		row.set_meta("group",3 if id=="" else 1 if home else 2)
		if id!="":
			caption(row,id).custom_minimum_size.x=66
			if home:button(row,"Sân riêng",yard.bind(id),"","Xem riêng nhà và sân trong Architecture Lab")
			button(row,"",inspect.bind(id),"chair","Nội thất và Studio · "+title)
	caption(parent,"  Chọn tên để đến nơi  ·  Biểu tượng ghế mở Studio")
	select_group(0)

func fold(value:String):
	var result=value.to_lower()
	for group in ["aáàảãạăắằẳẵặâấầẩẫậ","eéèẻẽẹêếềểễệ","iíìỉĩị","oóòỏõọôốồổỗộơớờởỡợ","uúùủũụưứừửữự","yýỳỷỹỵ","dđ"]:
		for c in group.substr(1):result=result.replace(c,group[0])
	return result.strip_edges()

func select_group(index):
	category=index
	for i in groups.size():groups[i].set_pressed_no_signal(i==index)
	filter_places(find_box.text)

func filter_places(query):
	var needle=fold(query)
	matches.clear()
	for row in results.get_children():
		row.visible=(category==0 or row.get_meta("group")==category) and (needle.is_empty() or needle in row.get_meta("search"))
		if row.visible:matches.append(row.get_index())
	label_count.text=("%d kết quả  "%matches.size()) if matches.size() else "Không tìm thấy  "
	results_scroll.scroll_vertical=0

func travel(slot):
	close()
	w.dropdown.select(slot)
	w.dropdown.item_selected.emit(slot)

func inspect(id):
	close()
	Inspector.open(w,id)

func yard(id):
	close()
	get_tree().set_meta("architecture_yard",id)
	w.back_to_lab()

func quick(title,code,tip,icon=""):
	var b=button(w.hud,title,run.bind(code),icon,tip+"  ·  "+OS.get_keycode_string(code))
	b.toggle_mode=true
	options[code]=b

func action(parent,code,title):
	var b=fill(button(parent,title,run.bind(code)))
	b.tooltip_text=OS.get_keycode_string(code)
	options[code]=b
	return b

func slider_style(slider,tint):
	slider.add_theme_stylebox_override("slider",skin(Color("425a55"),3,0))
	for part in ["grabber_area","grabber_area_highlight"]:
		slider.add_theme_stylebox_override(part,skin(tint,3,0))
	slider.scrollable=false

func build_tools(parent,terrain):
	var heading=line(parent)
	for title in ["Thế giới","Khám phá","Phím tắt"]:
		var pick=fill(button(heading,title,select_page.bind(tabs.size())))
		pick.toggle_mode=true
		tabs.append(pick)
		var page=w.tool(parent,VBoxContainer.new())
		page.add_theme_constant_override("separation",7)
		pages.append(page)
	var scene=pages[0]
	var dial=line(scene)
	w.hour_label.reparent(dial,false)
	decorate(w.hour_label)
	fill(w.hour_label)
	action(dial,KEY_T,"+ 90 phút")
	w.outbreak_button.reparent(dial,false)
	decorate(w.outbreak_button)
	w.outbreak_button.custom_minimum_size.x=93
	w.outbreak_button.tooltip_text="N · Đổi giữa 1996 và hậu dịch"
	w.clock.reparent(scene,false)
	w.clock.custom_minimum_size.y=28
	slider_style(w.clock,Color("f1ca88"))
	w.clock.tooltip_text="Kéo để đổi giờ trong ngày"
	if w.air_menu:
		var air_row=line(scene)
		w.air_menu.reparent(air_row,false)
		fill(decorate(w.air_menu))
		if w.grass_panel:
			action(air_row,KEY_F6,"Mặt đất")
	if w.daylight:
		var graphics=line(scene)
		action(graphics,KEY_F9,"Ánh sáng · CP15")
		action(graphics,KEY_F8,"F8    So CP16")
	var layer=line(scene)
	action(layer,KEY_V,"Thiên nhiên")
	action(layer,KEY_F7,"Mẫu ngô")
	var effects=line(scene)
	action(effects,KEY_U,"Gợn nước")
	action(effects,KEY_O,"Đom đóm")
	action(effects,KEY_K,"Vải")
	caption(scene,"  Nước và đom đóm khả dụng khi ở gần hiệu ứng.")
	var maps=line(scene)
	caption(maps,"  Chuyển map   ")
	terrain.reparent(maps,false)
	fill(decorate(terrain))
	var explore=pages[1]
	explore.add_child(w.speed_panel)
	slider_style(w.speed_slider,MINT)
	var lens=line(explore)
	action(lens,KEY_J,"Đưa Jade tới đây")
	action(lens,KEY_Y,"Đèn Jade")
	var scene_view=line(explore)
	action(scene_view,KEY_B,"Mái nhà")
	action(scene_view,KEY_P,"Thông số")
	var tools=line(explore)
	action(tools,KEY_R,"Đo khoảng cách")
	action(tools,KEY_X,"Xóa ghim")
	var map_regions=line(explore)
	var zones=fill(w.tool(map_regions,OptionButton.new()))
	decorate(zones)
	zones.add_item("Bản đồ · Chọn khu vực")
	for region in w.minimap.compact_map.chapters:zones.add_item(region[0])
	zones.item_selected.connect(func(index):
		if index>0:
			ensure_map()
			w.labels.chapter(index-1)
			zones.select(0)
			close())
	action(map_regions,KEY_HOME,"Toàn vùng")
	var atlas=line(explore)
	action(atlas,KEY_L,"Nhãn bản đồ")
	action(atlas,KEY_Q,"Đổi tuyến")
	caption(explore,"  Chọn khu, nhãn hoặc tuyến để mở bản đồ.")
	var help=pages[2]
	help.add_theme_constant_override("separation",2)
	for pair in [
		["WASD  /  Shift","Di chuyển  /  chạy"],
		["Chuột phải  /  lăn","Xoay  /  zoom hoặc tốc độ bay"],
		["Tab  /  C  /  F","Camera tiếp  /  MD2  /  bay"],
		["Space  /  Shift  /  Ctrl","Bay lên  /  xuống  /  tăng tốc"],
		["J  /  Esc","Đưa Jade tới đây  /  trở về"],
		["M  /  1–9  /  Home","Bản đồ  /  khu  /  toàn vùng"],
		["Nhấp  /  Shift + nhấp","Tới điểm  /  ghim trên bản đồ"],
		["Q  /  L  /  X  /  R","Tuyến  /  nhãn  /  xóa ghim  /  đo"],
		["T  /  G  /  N  /  I","+90 phút  /  trục  /  thời kỳ  /  sáng"],
		["B  /  Y  /  P  /  H","Mái  /  đèn  /  FPS  /  ẩn, hiện UI"],
		["V  /  F6  /  F7","Cây cỏ  /  mặt đất  /  ngô"],
		["U  /  O  /  K","Nước  /  đom đóm  /  vải"]]:
		var row=line(help)
		caption(row,"  "+pair[0],MINT).custom_minimum_size.x=157
		caption(row,pair[1],PALE)
	action(help,KEY_H,"Ẩn giao diện  ·  Nhấn H để hiện lại")
	select_page(0)

func ensure_map():
	if w.lens_id!=4:w.toggle_map()

func run(code):
	if code in [KEY_Q,KEY_L,KEY_HOME]:ensure_map()
	if code in [KEY_Q,KEY_L,KEY_HOME,KEY_F,KEY_C,KEY_M,KEY_J,KEY_F6,KEY_H,KEY_F7,KEY_P,KEY_R,KEY_F8]:close()
	w.command(code)
	refresh()

func select_page(index):
	for i in pages.size():
		tabs[i].set_pressed_no_signal(i==index)
		pages[i].visible=i==index
	if panels[1].visible:fit()

func typing():
	return find_box and find_box.has_focus()

func close():
	if typing():find_box.release_focus()
	for panel in panels:panel.hide()
	places_button.set_pressed_no_signal(false)
	tools_button.set_pressed_no_signal(false)
	mouse_filter=MOUSE_FILTER_IGNORE

func toggle(which,page=-1):
	var dismiss=panels[which].visible and (page<0 or pages[page].visible)
	close()
	if dismiss:return
	if page>=0:select_page(page)
	mouse_filter=MOUSE_FILTER_STOP
	panels[which].show()
	[places_button,tools_button][which].set_pressed_no_signal(true)
	refresh()
	fit()
	if which==0:
		find_box.clear()
		select_group(0)
		find_box.grab_focus()

func _gui_input(event):
	if event is InputEventMouseButton and event.pressed:
		if event.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:close()
		accept_event()

func _input(event):
	if mouse_filter==MOUSE_FILTER_STOP and event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()

func consume(event):
	if mouse_filter!=MOUSE_FILTER_STOP:return false
	if event is InputEventKey and event.pressed and event.keycode in [KEY_H,KEY_M,KEY_C,KEY_TAB,KEY_F,KEY_F6,KEY_J]:close()
	return event is InputEventMouse

func fit():
	var screen=get_viewport_rect().size
	bar.reset_size()
	var ratio=minf(1.,(screen.x-24.)/bar.size.x)
	bar.scale=Vector2.ONE*ratio
	bar.position=Vector2(roundf((screen.x-bar.size.x*ratio)*.5),10.)
	var bounds=bar.get_global_rect()
	w.readout.position=Vector2(bounds.position.x,bounds.end.y+7.)
	w.readout.scale=bar.scale
	for panel in panels:
		if not panel.visible:continue
		panel.reset_size()
		var factor=minf(1.,minf((screen.x-24.)/panel.size.x,(screen.y-bounds.end.y-22.)/panel.size.y))
		panel.scale=Vector2.ONE*factor
		panel.position=Vector2(bounds.position.x if panel==panels[0] else bounds.end.x-panel.size.x*factor,bounds.end.y+8.).round()

func refresh():
	var place=w.dropdown.text if w.dropdown.selected>=0 else "Địa điểm"
	places_button.text=place
	places_button.tooltip_text=place+"  ·  Tìm địa điểm hoặc mở sân riêng"
	options[KEY_C].set_pressed_no_signal(w.lens_id==0 and w.street.fixed_jade)
	options[KEY_F].set_pressed_no_signal(w.lens_id==2)
	options[KEY_M].set_pressed_no_signal(w.lens_id==4)
	if not panels[1].visible:return
	if options.has(KEY_F8):options[KEY_F8].disabled=w.lens_id!=0
	if options.has(KEY_F9):
		options[KEY_F9].disabled=w.lens_id!=0 or (w.look and w.look.phase and not w.look.enabled)
		options[KEY_F9].text="F9   ·   "+("CP16" if w.daylight.review and w.daylight.review.quality>=2 else ("CP15" if w.daylight.enabled else "CP14"))
	if w.air_menu:w.air_menu.disabled=w.lens_id>=3
	if options.has(KEY_F6):options[KEY_F6].disabled=w.lens_id>=3
	options[KEY_F7].disabled=w.lens_id>=3 or not w.valley.flora.corn_mat
	options[KEY_F7].text="Ngô · "+{"old":"Gốc","A":"A Khối","B":"B Kết hợp","C":"C Pixel"}[w.valley.flora.corn_style]
	options[KEY_V].disabled=w.lens_id==4
	options[KEY_V].text="Cây cỏ · "+["Đầy đủ","Chỉ cây","Ẩn"][w.valley.nature_layer]
	options[KEY_U].disabled=not w.wading.nearby
	options[KEY_O].disabled=not w.sparks.nearby
	options[KEY_U].text="Nước · "+["Bước","Nhẹ","Tắt"][w.wading.quality]
	options[KEY_O].text="Đom đóm · "+["Bật","Ít","Tắt"][w.sparks.quality]
	options[KEY_K].text="Vải · "+["Gió","Nhẹ","Tĩnh"][w.wash.quality]
	options[KEY_J].disabled=w.lens_id not in [2,3]
	options[KEY_Y].disabled=w.lens_id>=2
	options[KEY_Y].text="Đèn Jade · "+("Bật" if w.street.trail_light.enabled else "Tắt")
	options[KEY_B].text="Mái · "+("Hiện" if w.street.covered else "Ẩn")
	options[KEY_R].text="Đo khoảng cách" if w.marker==Vector3.INF else "Dừng đo"
	options[KEY_P].text="Tắt thông số" if w.stats else "Hiện thông số"
	options[KEY_L].text="Nhãn · "+["Tất cả","Địa danh","Ẩn"][w.labels.layer]

func status():
	if w.lens_id==2:return "Bay   ·   %.0f m/s    /    J  Đưa Jade tới đây"%(w.rate*(4. if Input.is_key_pressed(KEY_CTRL) else 1.))
	if w.lens_id==3:return "Từ trên    /    J  Đưa Jade tới đây"
	return ""

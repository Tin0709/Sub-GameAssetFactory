extends Control
## CP04.6 · One header across ArchitectureLab. All 3D actions still use native lab controllers.
const Route=preload("res://scenes/dev/architecture/review_route.gd")
const INK=Color("102322fa")
const EDGE=Color("3b514b")
const TEXT=Color("faf6e9")
const MUTED=Color("b0c6bf")
const MINT=Color("94e4bf")
const GOLD=Color("ffcf81")
const PATHS={
	"brand":"M2 10 12 2l10 8v11H2z M7 21V10h10v11 M12 10v11 M2 10h20",
	"stage":"m2 7 10-5 10 5-10 5z M2 12l10 5 10-5 M2 17l10 5 10-5",
	"dest":"M3 21V4h12v17 M15 10h6v11H2 M7 8h4 M7 12h4 M8 21v-5h3v5",
	"cam":"M2 7h5l2-3h6l2 3h5v13H2z M16 13a4 4 0 1 1-8 0 4 4 0 1 1 8 0",
	"tools":"M3 6h6m4 0h8M3 17h11m4 0h3 M9 3h4v6H9z M14 14h4v6h-4z",
	"sun":"M17 12a5 5 0 1 1-10 0 5 5 0 1 1 10 0 M12 2v2m0 16v2M2 12h2m16 0h2M5 5l1 1m12 12 1 1M5 19l1-1M18 6l1-1",
	"roof":"M2 12 12 3l10 9 M5 12v8h14v-8",
	"more":"M4 6h16M4 12h16M4 18h16",
	"pin":"M6 3h12v18l-6-4-6 4z",
	"close":"m6 6 12 12M6 18 18 6",
	"arrow":"m6 9 6 6 6-6",
	"small":"M4 6h16v12H4zM7 9h10",
	"flag":"M6 21V3m0 1h14l-3 5 3 5H6"}
var lab
var nav=Route.new()
var header
var tray
var restore_button
var shell
var sheet
var sheet_body
var scroller
var search
var memo
var rows
var slider
var hour
var roof
var level
var message
var perf
var icons={}
var tabs={}
var mode:=0
var menu:=""
var section:=""
var signature=[]
var snap_in_progress:=false
var frozen
var draft:=""
var expire:=0
var pause_motion:=false
var stats_tick:=0
var last_id:=""
var debug_shapes:=false
var sticky:=false
var session_path:String
var save_due:=0
var stored:=""
var panel_scroll:=0

func surface(bg:Color,r:=9,margin:=6,border:=false):
	var box=StyleBoxFlat.new()
	box.bg_color=bg
	box.set_corner_radius_all(r)
	box.set_content_margin_all(margin)
	if border:
		box.set_border_width_all(1)
		box.border_color=EDGE
		box.shadow_size=8
		box.shadow_offset=Vector2(0,3)
		box.shadow_color=Color("00000042")
	return box

func icon(key:String):
	if not icons.has(key):
		var img=Image.new()
		img.load_svg_from_string('<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24"><path fill="none" stroke="white" stroke-width="1.9" stroke-linejoin="round" stroke-linecap="round" d="'+PATHS[key]+'"/></svg>',1.5)
		img.generate_mipmaps()
		icons[key]=ImageTexture.create_from_image(img)
	return icons[key]

func panel(parent):
	var p=PanelContainer.new()
	p.add_theme_stylebox_override("panel",surface(INK,14,7,true))
	p.mouse_force_pass_scroll_events=false
	parent.add_child(p)
	return p

func stack(parent,vertical:=false,gap:=5):
	var box=VBoxContainer.new() if vertical else HBoxContainer.new()
	box.add_theme_constant_override("separation",gap)
	box.size_flags_horizontal=SIZE_EXPAND_FILL
	parent.add_child(box)
	return box

func label(parent,t:String,color:=MUTED,px:=14,wrap:=false):
	var l=Label.new()
	l.text=t
	l.add_theme_color_override("font_color",color)
	l.add_theme_font_size_override("font_size",px)
	if wrap:l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal=SIZE_EXPAND_FILL
	parent.add_child(l)
	return l

func button(parent,t:String,call:Callable,active:=false,symbol:="",tip:="",wide:=false):
	var b=Button.new()
	b.text=t
	b.tooltip_text=tip
	b.mouse_default_cursor_shape=CURSOR_POINTING_HAND
	b.focus_mode=FOCUS_NONE
	b.mouse_force_pass_scroll_events=false
	b.custom_minimum_size=Vector2(37,36)
	if wide:
		b.size_flags_horizontal=SIZE_EXPAND_FILL
		b.alignment=HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size",15)
	for state in ["normal","hover","pressed"]:
		var col=MINT if active else (Color("34514a") if state!="normal" else Color("1a3331"))
		var box=surface(col,8,5)
		box.content_margin_left=10
		box.content_margin_right=10
		b.add_theme_stylebox_override(state,box)
		var fg=INK if active else (TEXT if state=="normal" else MINT)
		b.add_theme_color_override("font_color" if state=="normal" else "font_"+state+"_color",fg)
		b.add_theme_color_override("icon_"+state+"_color",fg if active or symbol!="brand" else GOLD)
	if symbol!="":
		b.icon=icon(symbol)
		b.add_theme_constant_override("icon_max_width",18)
		b.add_theme_constant_override("h_separation",9)
	if call.is_valid():b.pressed.connect(call)
	parent.add_child(b)
	return b

func setup(owner):
	lab=owner
	nav.setup(lab)
	session_path=nav.directory.path_join("last.json")
	sticky=lab.has_meta("review_dir") or (not "--script" in OS.get_cmdline_args() and DisplayServer.get_name()!="headless")
	mouse_filter=MOUSE_FILTER_IGNORE
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	shell=Control.new()
	shell.mouse_filter=MOUSE_FILTER_IGNORE
	add_child(shell)
	header=panel(shell)
	var row=stack(header)
	var brand=button(row,"THE CREEK",reset_view,false,"brand","Đặt lại góc nhìn")
	brand.add_theme_stylebox_override("normal",surface(INK,8,7))
	brand.add_theme_color_override("font_color",GOLD)
	brand.add_theme_font_size_override("font_size",13)
	for key in ["stage","dest","cam","tools"]:
		var btn=button(row,"",toggle.bind(key),false,key,{"stage":"Mốc nội dung","dest":"Tìm công trình","cam":"Chọn góc nhìn","tools":"Công cụ và cài đặt"}[key])
		if key!="tools":
			var arrow=TextureRect.new()
			arrow.texture=icon("arrow")
			arrow.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
			arrow.modulate=MUTED
			arrow.mouse_filter=MOUSE_FILTER_IGNORE
			btn.add_child(arrow)
			arrow.set_anchors_and_offsets_preset(PRESET_CENTER_RIGHT)
			arrow.position-=Vector2(24,8)
			arrow.size=Vector2(16,16)
			for st in ["normal","hover","pressed"]:btn.get_theme_stylebox(st).content_margin_right=31
			btn.custom_minimum_size.x={"stage":140,"dest":216,"cam":168}[key]
			btn.alignment=HORIZONTAL_ALIGNMENT_LEFT
		else:
			btn.text="Công cụ"
			btn.add_theme_color_override("font_color",MINT)
		tabs[key]=btn
	tray=panel(shell)
	row=stack(tray,false,8)
	hour=button(row,"00:00",open_section.bind("light"),false,"sun","Ánh sáng và thời gian")
	hour.add_theme_color_override("font_color",GOLD)
	slider=HSlider.new()
	slider.max_value=1440
	slider.scrollable=false
	slider.mouse_force_pass_scroll_events=false
	slider.custom_minimum_size.x=212
	slider.tooltip_text="Kéo để đổi giờ trong ngày"
	slider.value_changed.connect(scrub)
	slider.add_theme_stylebox_override("slider",surface(EDGE,3,3))
	for style in ["grabber_area","grabber_area_highlight"]:slider.add_theme_stylebox_override(style,surface(GOLD,3,3))
	for sty in ["grabber","grabber_highlight"]:slider.add_theme_icon_override(sty,lab.panel.clock.get_theme_icon(sty))
	slider.focus_mode=FOCUS_NONE
	row.add_child(slider)
	roof=button(row,"",flip_roof,false,"roof","Bật hoặc ẩn mái")
	level=button(row,"",open_section.bind("roof"),false,"stage","Chọn tầng để xem mặt bằng")
	button(row,"",toggle.bind("tools"),false,"more","Thêm công cụ")
	restore_button=button(shell,"",focus_mode_set.bind(0),false,"brand","Mở giao diện  ·  H")
	restore_button.position=Vector2(16,16)
	message=label(shell,"",TEXT,15)
	message.add_theme_stylebox_override("normal",surface(INK,10,9,true))
	message.hide()
	get_viewport().size_changed.connect(place)
	var args=OS.get_cmdline_user_args()
	if sticky and not args.has("--homes") and not args.has("--fuel") and not args.has("--alder"):
		nav.load_view(session_path)
	sync()
	place()

func place():
	var vp=get_viewport_rect().size
	var ratio=clampf(minf(vp.x/1280.,vp.y/720.),.58,1.44)
	shell.scale=Vector2.ONE*ratio
	shell.size=vp/ratio
	for bar in [header,tray]:
		bar.reset_size()
		bar.position=Vector2(roundf((shell.size.x-bar.size.x)*.5),14 if bar==header else shell.size.y-bar.size.y-16)
	if message.visible:
		message.reset_size()
		message.position=Vector2((shell.size.x-message.size.x)*.5,tray.position.y-54.)
	if is_instance_valid(sheet):
		var tools=menu=="tools"
		var width=350 if tools else (332 if menu=="dest" else 294)
		var y=header.position.y+header.size.y+8
		var available=shell.size.y-y-16
		sheet.position=Vector2(shell.size.x-width-14 if tools else clampf(header.position.x+tabs[menu].position.x,12,shell.size.x-width-12),y)
		sheet.size=Vector2(width,available if tools else minf(available-60,{"stage":360,"cam":358,"dest":478}[menu]))

func scrub(value):
	lab.panel.scrub(value)
	if lab.street:lab.street.update_cover()

func flip_roof():
	if lab.street:lab.command("roof")
	elif lab.home:lab.command("plan")
	sync()

func reset_view():
	close()
	nav.go(nav.current())
	sync()

func toast(t):
	message.text=t
	message.show()
	expire=Time.get_ticks_msec()+2500
	place()


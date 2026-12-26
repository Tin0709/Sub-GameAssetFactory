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


func sync():
	var s=lab.street
	var h=lab.home
	var id=nav.current()
	var floor_id=nav.floor_number()
	var minutes=lab.lighting.minutes
	hour.text=lab.panel.timestamp(minutes)
	slider.set_value_no_signal(minutes)
	roof.visible=s!=null or (h!=null and not h.walking)
	if roof.visible:
		roof.text=("Mái tự mở" if s.covered and s.lens==3 else "Mái hiện" if s.covered else "Mái ẩn") if s else ("Mái ẩn" if h.plan else "Mái hiện")
	level.visible=s!=null and s.home()!=null and s.home().high_field!=null and not s.review.pair
	level.text="Tầng "+str(floor_id) if floor_id else "Chọn tầng"
	tabs.stage.text=nav.stage()
	tabs.dest.text=nav.entries()[id][1]
	tabs.cam.text=Route.CAMS[nav.lens()]
	if s and s.review.shot>=0:tabs.cam.text="Cận cảnh"
	if id!=last_id:
		last_id=id
		DisplayServer.window_set_title("Architecture Lab   /   "+tabs.dest.text)
	for key in tabs:
		tabs[key].get_theme_stylebox("normal").bg_color=Color("32594b") if key==menu else Color("1a3331")
	signature=key_state()
	place()
	call_deferred("place")

func key_state():
	var s=lab.street
	var h=lab.home
	return [nav.current(),nav.lens(),nav.floor_number(),s.covered if s else false,s.review.shot if s else -1,
		h.plan if h else false,lab.sample.is_empty(),lab.active_fps,lab.mode,lab.furniture.solo]

func _process(_dt):
	var now=Time.get_ticks_msec()
	if message.visible and now>=expire:message.hide()
	if lab.lighting.minutes!=int(slider.value):
		hour.text=lab.panel.timestamp(lab.lighting.minutes)
		slider.set_value_no_signal(lab.lighting.minutes)
	if signature!=key_state():
		sync()
		if menu=="tools":rebuild()
	if is_instance_valid(perf) and now>stats_tick:
		stats_tick=now+400
		var vp=get_viewport()
		perf.text="%d FPS   ·   %d lượt vẽ\n%d tam giác   ·   %.1f MiB video"%[Engine.get_frames_per_second(),vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME),RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)/1048576.]
	if debug_shapes:queue_redraw()
	if sticky and now>=save_due and not snap_in_progress:
		save_due=now+3500
		remember()

func remember():
	if not sticky or not lab.is_inside_tree():return
	var row=nav.snapshot()
	var token=JSON.stringify(row)
	if token!=stored and nav.save_view(session_path,row):stored=token

func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST and sticky:remember()

func focus_mode_set(value):
	close()
	mode=value
	header.visible=mode==0
	tray.visible=mode==0
	restore_button.visible=mode==1
	lab.panel.visible=mode==0
	message.hide()
	queue_redraw()

func close():
	if is_instance_valid(sheet):
		shell.remove_child(sheet)
		sheet.queue_free()
	sheet=null
	search=null
	perf=null
	menu=""
	section=""
	panel_scroll=0
	resume()
	if is_instance_valid(lab.panel):lab.panel.visible=mode==0
	sync()

func resume():
	if is_instance_valid(frozen):frozen.set_physics_process(true)
	frozen=null
	pause_motion=false

func freeze():
	pause_motion=true
	var scene=lab.street if lab.street else lab.home
	if scene and scene.player and scene.player.is_physics_processing():
		frozen=scene.player
		frozen.set_physics_process(false)

func route_input(event)->bool:
	if snap_in_progress:return true
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode==KEY_ESCAPE and menu!="":
			close()
			return true
		if event.keycode==KEY_F8:
			record(true)
			return true
		var typing=get_viewport().gui_get_focus_owner() is LineEdit
		if not typing and event.keycode==KEY_H:
			focus_mode_set(2 if mode==0 else 0)
			return true
		if not typing and event.ctrl_pressed and event.keycode==KEY_F:
			focus_mode_set(0)
			toggle("dest")
			return true
	if menu!="" and event is InputEventMouseButton and event.pressed and event.button_index in [1,2,3]:
		if not sheet.get_global_rect().has_point(event.position):
			var on_bar=header.get_global_rect().has_point(event.position) or tray.get_global_rect().has_point(event.position)
			if not on_bar:
				close()
				return true
	return false

func toggle(key):
	var old=menu
	close()
	if old==key:return
	menu=key
	lab.panel.hide()
	freeze()
	sheet=panel(shell)
	sheet_body=stack(sheet,true,7)
	if key=="tools":
		var row=stack(sheet_body)
		label(row,"  Công cụ",TEXT,18)
		button(row,"",focus_mode_set.bind(1),false,"small","Thu nhỏ giao diện")
		button(row,"",close,false,"close","Đóng  ·  Esc")
		row=stack(sheet_body)
		button(row,"Lưu góc",record.bind(false),false,"pin","Lưu góc camera kèm trạng thái",true)
		button(row,"Báo lỗi   F8",record.bind(true),false,"flag","Ảnh sạch kèm trạng thái và ghi chú",true)
	elif key=="dest":
		search=editor(sheet_body,"Tìm công trình…","")
		search.text_changed.connect(filter_list)
		search.text_submitted.connect(open_first)
	elif key=="stage":label(sheet_body,"  MỐC NỘI DUNG",GOLD,13)
	elif key=="cam":label(sheet_body,"  GÓC NHÌN",GOLD,13)
	scroller=ScrollContainer.new()
	scroller.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	scroller.size_flags_vertical=SIZE_EXPAND_FILL
	scroller.mouse_force_pass_scroll_events=false
	sheet_body.add_child(scroller)
	rows=stack(scroller,true,4)
	if key=="stage":
		for id in nav.presets():
			var go_layout=id=="layout"
			var selected=nav.stage()=={"layout":"Bố cục","town":"Mới nhất","district":"CP04","alder":"CP02","finch":"CP03","item0":"Công trình"}.get(id,"Nội thất")
			button(rows,nav.presets()[id],layouts if go_layout else navigate.bind(id),selected,"","Mở nội dung trong bản hiện tại",true)
		label(sheet_body,"Mở khu vực trong bản hiện tại. Không đổi phiên bản dự án.",MUTED,13,true)
	elif key=="cam":
		for id in nav.cameras():button(rows,Route.CAMS[id],viewpoint.bind(id),id==nav.lens(),"","",true)
		button(rows,"Đặt lại góc nhìn",reset_view,false,"","",true)
	elif key=="dest":
		filter_list("")
		search.grab_focus()
	else:rebuild()
	sync()

func editor(parent,placeholder:String,value:String):
	var edit=LineEdit.new()
	edit.text=value
	edit.placeholder_text=placeholder
	edit.clear_button_enabled=true
	edit.custom_minimum_size.y=39
	edit.add_theme_font_size_override("font_size",15)
	edit.add_theme_stylebox_override("normal",surface(Color("0b1d1d"),7,8))
	edit.add_theme_stylebox_override("focus",surface(Color("25423f"),7,8))
	edit.add_theme_color_override("font_color",TEXT)
	parent.add_child(edit)
	return edit

func clear_rows():
	for node in rows.get_children():
		rows.remove_child(node)
		node.queue_free()

func layouts():
	clear_rows()
	for i in 3:
		var id="layout"+str(i)
		button(rows,nav.entries()[id][1],navigate.bind(id),id==nav.current(),"","",true)

func folded(t:String):
	var result=t.to_lower()
	var forms=["aàáạảãâầấậẩẫăằắặẳẵ","eèéẹẻẽêềếệểễ","iìíịỉĩ","oòóọỏõôồốộổỗơờớợởỡ","uùúụủũưừứựửữ","yỳýỵỷỹ","dđ"]
	for group in forms:
		for ch in group:result=result.replace(ch,group[0])
	return result

var first_match=""
func filter_list(query:String):
	clear_rows()
	first_match=""
	var group=""
	var q=folded(query.strip_edges())
	var catalog=nav.entries()
	for id in catalog:
		var row=catalog[id]
		if not folded(row[1]+" "+row[0]).contains(q):continue
		if first_match=="":first_match=id
		if group!=row[0]:
			group=row[0]
			label(rows,"  "+group.to_upper(),GOLD,12).custom_minimum_size.y=26
		button(rows,row[1],navigate.bind(id),id==nav.current(),"","",true)
	if first_match=="":label(rows,"  Không tìm thấy công trình.")
	scroller.scroll_vertical=0

func open_first(_q):
	if first_match!="":navigate(first_match)

func navigate(id):
	close()
	nav.go(id)
	sync()

func viewpoint(id):
	close()
	nav.orient(id)
	sync()

func open_section(key):
	if menu!="tools":toggle("tools")
	section=key
	rebuild(true)


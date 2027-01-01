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
	"map":"M2 5l7-3 6 3 7-3v17l-7 3-6-3-7 3z M9 2v17 M15 5v17",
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
var inspector
var nav=Route.new()
var header
var tray
var restore_button
var shell
var sheet
var sheet_body
var scroller
var search
var county_only=false
var county_scope=""
var county_tabs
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
var drag_ui:=false
var stats_tick:=0
var last_id:=""
var debug_shapes:=false
var sticky:=false
var note_path:=""
var session_path:String
var save_due:=0
var stored:=""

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
	b.set_meta("chosen",active)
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
	var world_button=button(row,"World · 3 km² · CP13+",open_world,false,"map","Khám phá The Creek  ·  CP13+")
	world_button.add_theme_color_override("font_color",MINT)
	button(row,"Nội thất",inspect_furniture,false,"","Kiểm tra nội thất  ·  I")
	tray=panel(shell)
	row=stack(tray,false,8)
	hour=button(row,"00:00",open_section.bind("light"),false,"sun","Ánh sáng và thời gian")
	hour.add_theme_color_override("font_color",GOLD)
	slider=HSlider.new()
	slider.max_value=1440
	slider.scrollable=false
	slider.mouse_force_pass_scroll_events=false
	slider.custom_minimum_size.x=212
	slider.size_flags_vertical=SIZE_SHRINK_CENTER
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
	restore_button.hide()
	message=label(shell,"",TEXT,15)
	message.add_theme_stylebox_override("normal",surface(INK,10,9,true))
	message.hide()
	get_viewport().size_changed.connect(place)
	var args=OS.get_cmdline_user_args()
	if args.has("--cp14") and not get_tree().has_meta("cp14_consumed"):
		get_tree().set_meta("cp14_consumed",true)
		open_world.call_deferred("",true)
	if args.has("--furniture"):inspect_furniture.call_deferred()
	var explicit=Array(args).filter(func(v):return v.begins_with("--review-state="))
	if args.has("--rural") and nav.entries().has("rural"):nav.go("rural")
	elif args.has("--farm") and nav.entries().has("farm"):nav.go("farm")
	elif args.has("--church") and nav.entries().has("house8"):nav.go("house8")
	elif args.has("--shops") and nav.entries().has("row"):nav.go("row")
	elif args.has("--fire") and nav.entries().has("house4"):nav.go("house4")
	elif args.has("--pine") and nav.entries().has("house3"):nav.go("house3")
	elif explicit.size()>0:
		if not nav.load_view(explicit[0].trim_prefix("--review-state=")):toast("Không mở được góc đã lưu")
	elif sticky and not args.has("--homes") and not args.has("--fuel") and not args.has("--alder"):
		if not nav.load_view(session_path) and args.has("--creek"):nav.go("district")
	sync()
	place()

const CountyHomes=preload("../world/homestead.gd")
func yard_title(lot):
	return preload("../world/cp14/garden_sites.gd").family(lot)+"   ·   Sân vườn riêng"

func open_yard(lot):
	remember()
	get_tree().set_meta("architecture_yard",lot)
	get_tree().reload_current_scene()

func open_world(lot_id:="",compact:=false):
	get_tree().set_meta("cp14",compact)
	get_tree().set_meta("cp12_lot",lot_id)
	if lab.street and lab.street.use_valley_sky():
		get_tree().set_meta("cp12_clock",[lab.lighting.minutes,lab.lighting.east_west,lab.street.plan.market.aged])
	remember()
	var tree=get_tree()
	tree.remove_meta("survey")
	if tree.change_scene_to_file("res://scenes/dev/world/World.tscn")!=OK:
		toast("Không mở được The Creek")

func place():
	if not is_inside_tree():return
	var vp=get_viewport_rect().size
	var ratio=clampf(minf(vp.x/1280.,vp.y/720.),.58,1.44)
	shell.scale=Vector2.ONE*ratio
	shell.size=vp/ratio
	for bar in [header,tray]:
		bar.reset_size()
		bar.position=Vector2(roundf((shell.size.x-bar.size.x)*.5),14 if bar==header else shell.size.y-bar.size.y-16)
	if menu=="tools":
		tray.position.x=minf(tray.position.x,shell.size.x-tray.size.x-380)
	if message.visible:
		message.reset_size()
		message.position=Vector2((shell.size.x-message.size.x)*.5,tray.position.y-54.)
	if is_instance_valid(sheet):
		var tools=menu=="tools"
		var width=350 if tools else (438 if county_only else 397) if menu=="dest" else 294
		var y=header.position.y+header.size.y+8
		var available=shell.size.y-y-16
		sheet.position=Vector2(shell.size.x-width-14 if tools else clampf(header.position.x+tabs[menu].position.x,12,shell.size.x-width-12),y)
		sheet.size=Vector2(width,available if tools else minf(available-60,{"stage":390,"cam":minf(358,56+nav.cameras().size()*42+44),"dest":478}[menu]))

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


func details(box):
	var f=lab.furniture
	if f.group>=0 or lab.building:
		var row=f.SETS[f.group] if f.group>=0 else lab.Library.ENTRIES[lab.building]
		if row.get("note","")!="":label(box,row.note,MUTED,14,true)
	if not f.pair_row.is_empty():
		for j in 2:
			var piece=f.pieces[f.solo if j==0 else -1]
			var dims=(piece.basis*piece.mesh.get_aabb().size).abs()/piece.scale
			label(box,"%s   %.2f × %.2f × %.2f khối"%[f.collection_name() if j==0 else "MD2",dims.x,dims.z,dims.y],GOLD,14,true)
	elif lab.jade.visible:
		var d=lab.furniture_bounds.size
		label(box,"Rộng × sâu × cao\n%.2f × %.2f × %.2f m"%[d.x,d.z,d.y],GOLD)
	elif f.group>=0 or lab.building:
		var b=lab.bounds.size
		label(box,"%d tam giác\n%.2f × %.2f × %.2f khối"%[lab.ref_count,b.x,b.z,b.y],GOLD)
	else:label(box,"%d tam giác   ·   16 px / khối\n1 khối mẫu = 0,896 m"%lab.counts[lab.part],GOLD)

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
	level.visible=nav.has_upper()
	level.text="Tầng "+str(floor_id) if floor_id else "Chọn tầng"
	tabs.stage.text=nav.stage()
	tabs.dest.text=nav.entries()[id][1]
	tabs.cam.text=Route.CAMS[nav.lens()]
	if s and s.review.shot>=0:tabs.cam.text="Cận cảnh"
	if s and s.review.shot>=0:tabs.cam.tooltip_text=nav.shots()[s.review.shot][0]
	else:tabs.cam.tooltip_text="Chọn góc nhìn"
	if id!=last_id:
		nav.parked={}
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
	if inspector:return
	var now=Time.get_ticks_msec()
	if lab.street and lab.street.lens==3 and lab.street.plan.market and lab.street.player:nav.track_walker()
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
	if inspector or not sticky or not lab.is_inside_tree():return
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
	if note_path!="":draft=""
	note_path=""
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

func inspect_furniture():
	if inspector or snap_in_progress:return
	inspector=preload("furniture_inspector.gd").new()
	shell.add_child(inspector)
	inspector.setup(self)

func route_input(event)->bool:
	if inspector:return inspector.handle(event)
	if snap_in_progress:return true
	if menu!="" and preload("list_input.gd").handle(event,scroller):return true
	if event is InputEventMouseButton and event.button_index in [2,3]:
		drag_ui=event.pressed and (menu!="" or (mode==0 and (header.get_global_rect().has_point(event.position) or tray.get_global_rect().has_point(event.position))))
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode==KEY_ESCAPE and menu!="":
			close()
			return true
		if event.keycode==KEY_F8:
			record(true)
			return true
		var typing=get_viewport().gui_get_focus_owner() is LineEdit
		if not typing and lab.street and menu=="" and (event.keycode==KEY_G or (event.keycode==KEY_ESCAPE and not lab.street.flight_return.is_empty())):
			if lab.street.flight_return.is_empty():viewpoint("fly")
			else:
				lab.street.stop_flight(event.keycode==KEY_G)
				sync()
			return true
		if not typing and event.keycode==KEY_I and not event.ctrl_pressed:
			inspect_furniture()
			return true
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

func toggle(key,county:=false):
	# Activate the foreground budget immediately, including opens via keyboard.
	lab.active_until=Time.get_ticks_msec()+300
	lab.apply_budget()
	var old=menu
	close()
	if old==key:return
	menu=key
	county_only=county
	county_scope=""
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
		search=editor(sheet_body,"Tìm tên, địa chỉ hoặc loại công trình…" if county else "Tìm công trình…","")
		if county:
			county_tabs=GridContainer.new()
			county_tabs.columns=3
			sheet_body.add_child(county_tabs)
			fill_county_tabs()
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
		button(rows,"CP14   ·   Sân vườn riêng   /   %d căn"%lab.YARD_STUDIES.size(),browse_yards,false,"dest","Chọn nhà để xem riêng hoặc đến đúng lô trên map",true)
		if nav.entries().has("cp12:SV-T"):
			button(rows,"CP13   ·   Sycamore Valley",browse_valley,nav.current().begins_with("cp12:SV-"),"dest","Sycamore Valley Power Station",true)
		if nav.entries().has("cp12:Mill-M"):
			button(rows,"CP13   ·   Creek Clinic",navigate.bind("cp12:Mill-M"),nav.current()=="cp12:Mill-M","dest","Creek Community Clinic",true)
		if nav.entries().has("cp12:Mill-0"):
			button(rows,"CP12   ·   Công trình   /   Chờ duyệt",browse_homes,false,"dest","Chọn công trình để kiểm tra",true)
		button(rows,"CP14   ·   A Living Countryside   /   1,08 km²",open_world.bind("",true),false,"map","Khám phá Sycamore Fork 1996",true)
		button(rows,"CP13+   ·   The Creek   /   3 km²",open_world,false,"map","Mở World Exploration",true)
		for id in nav.presets():
			var go_layout=id=="layout"
			var selected=nav.stage()=={"layout":"Bố cục","town":"Mới nhất","district":"CP04","house3":"CP05","house4":"CP06","row":"CP07","house8":"CP08","farm":"CP09","rural":"CP10","alder":"CP02","finch":"CP03","item0":"Công trình"}.get(id,"Nội thất")
			button(rows,nav.presets()[id],layouts if go_layout else navigate.bind(id),selected,"","Mở nội dung trong bản hiện tại",true)
		label(sheet_body,"Mở khu vực trong bản hiện tại. Không đổi phiên bản dự án.",MUTED,13,true)
	elif key=="cam":
		for id in nav.cameras():button(rows,Route.CAMS[id],viewpoint.bind(id),id==nav.lens(),"","",true)
		button(rows,"Đặt lại góc nhìn",reset_view,false,"","",true)
	elif key=="dest":
		filter_list("")
		search.grab_focus()
	else:rebuild()
	if key!="tools":preload("list_input.gd").reveal(scroller)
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

func browse_valley():
	# Keep one registered address per building. The two extra stops use
	# the same inspector source and feedback IDs as their parent lot.
	clear_rows()
	label(rows,"  SYCAMORE VALLEY POWER STATION",GOLD,13)
	for lot in Route.VALLEY:
		var pair=stack(rows)
		var title="Điều hành" if lot=="SV-A" else Route.VALLEY[lot]
		button(pair,title,navigate.bind("cp12:"+lot),nav.current()=="cp12:"+lot,"",CountyHomes.recipe(lot)[0],true)
		button(pair,"World",open_world.bind(lot),false,"map","Đến công trình cùng Jade")
		if lot=="SV-T":
			pair=stack(rows)
			button(pair,"Phòng điều khiển",visit_station.bind(lot,6),false,"","Đưa Jade lên sàn 6 m",true)
			button(pair,"World",open_world.bind("SV-C"),false,"map","Đến phòng điều khiển")
		if lot=="SV-A":button(rows,"Nhà ăn ca",visit_station.bind(lot,4),false,"","Đến nhà ăn cùng Jade",true)
	button(rows,"Sân công nghiệp   ·   World",open_world.bind("SV-Y"),false,"map","Khám phá toàn khu",true)
	scroller.scroll_vertical=0

func visit_station(lot,stop):
	navigate("cp12:"+lot)
	lab.street.next_stop(stop)
	sync()

func browse_yards():
	toggle("dest")
	search.text="sân vườn riêng"
	search.select_all()
	filter_list(search.text)

func browse_homes():
	toggle("dest",true)

func choose_county(scope):
	county_scope=scope
	for child in county_tabs.get_children():
		county_tabs.remove_child(child)
		child.queue_free()
	fill_county_tabs()
	filter_list(search.text)
	search.grab_focus()
	search.caret_column=search.text.length()

func fill_county_tabs():
	var sizes={"":0}
	for key in Route.COUNTY_GROUPS:sizes[key]=0
	for lot in CountyHomes.CIVIC.keys()+CountyHomes.LOTS.keys():
		if lot=="Mill-M" and not CountyHomes.rebuilt():continue
		sizes[""]+=1
		sizes[Route.county_group(lot)]+=1
	for key in sizes:
		var title="Tất cả" if key=="" else key
		var chip=button(county_tabs,title+"  ·  "+str(sizes[key]),choose_county.bind(key),key==county_scope,"","Lọc theo nhóm",true)
		chip.alignment=HORIZONTAL_ALIGNMENT_CENTER
		chip.add_theme_font_size_override("font_size",14)
		chip.custom_minimum_size.y=31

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
	# These variants share an address with the unmodified Inspector sample.
	# Only the picker needs them. Keep saved camera and feedback IDs intact.
	var yards={}
	for lot in lab.YARD_STUDIES:
		yards["yard:"+lot]=["Sân vườn · Xem riêng",yard_title(lot)]
	yards.merge(catalog)
	catalog=yards
	for id in catalog:
		var row=catalog[id]
		var is_yard=id.begins_with("yard:")
		var lot=id.trim_prefix("cp12:").trim_prefix("yard:")
		var cp12=CountyHomes.LOTS.has(lot) or CountyHomes.CIVIC.has(lot)
		var style=CountyHomes.recipe(lot)[1] if cp12 else ""
		if is_yard:style+=" "+lot+(" Nông nghiệp" if lot=="SF-10" else " Nhà dân")
		if Route.VALLEY.has(lot):style+=" Nhà máy điện "+CountyHomes.recipe(lot)[0]
		if county_only and (not cp12 or (county_scope!="" and Route.county_group(lot)!=county_scope)):continue
		if q!="":
			var haystack=folded(row[1]+" "+row[0]+" "+style).replace("-"," ")
			var terms=q.replace("-"," ").split(" ",false)
			if not Array(terms).all(func(term):return haystack.contains(term)):continue
		if first_match=="":first_match=id
		if group!=row[0]:
			group=row[0]
			label(rows,"  "+group.to_upper(),GOLD,12).custom_minimum_size.y=26
		if is_yard:
			var pair=stack(rows)
			var dest=button(pair,row[1],open_yard.bind(lot),false,"dest",lot+" · Xem nhà và sân vườn trên nền trống",true)
			dest.clip_text=true
			dest.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
			button(pair,"CP14",open_world.bind(lot,true),false,"map","Đến "+lot+" cùng Jade trên map 1,08 km²")
		elif cp12:
			var pair=stack(rows)
			var dest=button(pair,row[1],navigate.bind(id),id==nav.current(),"",row[1]+" · "+style+" · Xem tại Lab",true)
			dest.clip_text=true
			dest.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
			button(pair,"World",open_world.bind(lot),false,"map","Đến công trình cùng Jade")
		else:button(rows,row[1],navigate.bind(id),id==nav.current(),"","",true)
	if first_match=="":label(rows,"  Không tìm thấy công trình.")
	fit_results.call_deferred()
	scroller.scroll_vertical=0

func fit_results():
	if not is_inside_tree() or menu!="dest":return
	await get_tree().process_frame
	if is_inside_tree() and menu=="dest":sheet.size.y=minf(478.,rows.get_combined_minimum_size().y+(144. if county_only else 66.))

func open_first(_q):
	if first_match.begins_with("yard:"):
		open_yard(first_match.trim_prefix("yard:"))
		return
	if first_match!="":navigate(first_match)

func navigate(id):
	close()
	var previous=nav.lens()
	nav.go(id)
	if previous in ["play","eyes"] and previous in nav.cameras() and (id in ["alder","finch","cottage"] or id.begins_with("house") or id.begins_with("cp12:") or id in nav.RURAL.LOOKS):
		nav.orient(previous)
	sync()

func viewpoint(id):
	close()
	nav.orient(id)
	if id=="fly":toast(lab.street.lab_flight.HINT)
	sync()

func open_section(key):
	if menu!="tools":toggle("tools")
	section=key
	rebuild(true)


func groups():
	var s=lab.street
	var h=lab.home
	var detailed=s!=null and s.plan.market!=null
	var all={}
	if h or (s and s.player) or (not s and (lab.furniture.group>=0 or not lab.building)):
		all.visit="Vị trí tham quan" if h or s else "Chọn món" if lab.furniture.group>=0 else "Bộ phận"
	all.light="Ánh sáng và thời gian"
	all.display="Hiển thị và kết xuất"
	if s or h:all.roof="Mái, tường và tầng"
	if detailed:all.age="Trước và sau dịch"
	if not s or detailed:all.finish="Vật liệu và cạnh vát"
	if detailed and s.plan.country:all.rural="Địa hình · Cây · Gió"
	if detailed:all.leaves="Thực vật"
	if detailed or h or (not s and lab.furniture.group in [lab.furniture.ORIGINAL,lab.furniture.HEARTH]):all.ab="So sánh A/B"
	all.debug="Kiểm tra hình học"
	all.perf="Hiệu năng"
	all.saved="Góc đã lưu và báo lỗi"
	all.help="Phím tắt"
	return all

func accordion(id):
	section=id if section!=id else ""
	rebuild(true)

func rebuild(jump:=false):
	if menu!="tools":return
	var y=scroller.scroll_vertical
	clear_rows()
	perf=null
	var items=groups()
	var focus_row
	for key in items:
		var title=button(rows,("−    " if key==section else "+    ")+items[key],accordion.bind(key),section==key,"","",true)
		if key==section:
			focus_row=title
			var block=stack(rows,true,5)
			contents(block)
			block.add_child(Control.new())
	if jump and focus_row:scroll_to.call_deferred(focus_row)
	else:scroller.set_deferred("scroll_vertical",y)

func scroll_to(node):
	await get_tree().process_frame
	if is_instance_valid(node) and node.is_inside_tree():scroller.scroll_vertical=int(node.position.y)

func action(key):
	var exit_menu=key.begins_with("visit") or key.begins_with("shot") or key.begins_with("stop") or key.begins_with("prop") or key.begins_with("part") or key.begins_with("level") or key=="plan"
	resume()
	if exit_menu:close()
	nav.angle=""
	if lab.street:
		if key.begins_with("visit"):lab.street.review.tab=lab.street.review.WALK
		if key.begins_with("shot"):lab.street.review.tab=lab.street.review.DETAIL
	if key.begins_with("r10"):lab.street.command(key)
	else:lab.command(key)
	if not exit_menu:
		freeze()
		rebuild()
	sync()

func choice(parent,title,key,selected:=false,tip:=""):
	return button(parent,title,action.bind(key),selected,"",tip,true)

func options(parent,names,prefix,idx):
	for i in names.size():
		choice(parent,names[i],prefix+str(i),i==idx)

func note(text):
	draft=text

func finish_note(text):
	if not note_path.is_empty():
		var row=JSON.parse_string(FileAccess.get_file_as_string(note_path))
		if row is Dictionary:
			row.note=text
			if not nav.save_view(note_path,row):toast("Không thể lưu ghi chú")
		note_path=""
	draft=""
	close()

func contents(box):
	var s=lab.street
	var h=lab.home
	var f=lab.furniture
	var m=s.plan.market if s else null
	match section:
		"rural":
			var prefs=s.plan.country.settings()
			label(box,"Địa hình",GOLD)
			options(box,["A  Bậc khối","B  Mặt dốc","C  Kết hợp"],"r100",prefs[0])
			label(box,"Hình lá",GOLD)
			options(box,["Tấm chéo","Thân và lá","Lá gấp"],"r101",prefs[1])
			label(box,"Mật độ",GOLD)
			options(box,["Nền","Thấp","Vừa","Cao"],"r102",prefs[2])
			options(box,["Lặng gió","Có gió"],"r103",int(prefs[3]))
		"visit":
			if s and s.vista!="":
				var looks=s.plan.country.LOOKS
				options(box,looks.values().map(func(a):return a[0]),"visit",looks.keys().find(s.vista))
			elif h:options(box,h.STOPS,"stop",h.stop if h.walking else -1)
			elif s and m:
				label(box,"Đưa Jade tới",GOLD)
				var names=s.home().stops.map(func(a):return a[0]) if s.home() else (s.FINCH_NAMES if s.at_finch else s.NAMES)
				options(box,names,"visit",s.point)
				label(box,"Xem cận cảnh",GOLD)
				options(box,nav.shots().map(func(a):return a[0]),"shot",s.review.shot)
			elif s:choice(box,"Tới điểm tham quan","stop")
			elif f.group>=0:
				var names=["Xem cả bộ"]
				for item in f.SETS[f.group].items:names.append(item.title)
				options(box,names,"prop",f.solo+1)
			else:options(box,lab.PARTS,"part",lab.part)
		"light":
			options(box,["07:00   Sáng","12:00   Trưa","16:30   Chiều","22:00   Đêm"],"time",lab.lighting.phase)
			if s and s.use_valley_sky():
				if s.walk_lighting():
					if s.street_finish and s.street_finish.look.phase:
						var sky=s.street_finish.choice
						choice(box,"Đồ họa   ·   "+["WorldMap","Sương đêm +","Creek cũ"][sky],"sky_mode",sky!=2,"So sánh ánh sáng và sương khi đi cùng Jade.")
					choice(box,"Đèn Jade   ·   Y","torch",s.trail_light.enabled)
				choice(box,"Hướng nắng   ·   "+("Đông → Tây" if lab.lighting.east_west else "WorldMap"),"sunpath",lab.lighting.east_west,"Đổi hướng mặt trời để so sánh bóng sáng và chiều. Giữ màu và độ cao.")
			if m:
				choice(box,"Mạch đèn   ·   "+s.CIRCUITS[s.circuit],"lamps",false,"Nhấn để đổi mạch. Dùng trước dịch lúc 22 giờ để xem đèn.")
				if m.aged:label(box,"Sau dịch, điện lưới đã tắt.",GOLD)
			if h:choice(box,"Đèn trong nhà","lamps",h.lamps_on)
		"display":
			if not s and not h:
				choice(box,"Nền cỏ","yard",lab.outdoors)
				if f.group<0 and not lab.building:choice(box,"Quay cánh quạt","motion",not lab.mill.paused)
				if f.group==f.HEARTH:choice(box,"Jade cạnh món đồ","jade",lab.jade.visible)
			button(box,"Thu nhỏ giao diện",focus_mode_set.bind(1),false,"small","",true)
			button(box,"Ẩn toàn bộ   ·   H",focus_mode_set.bind(2),false,"","Nhấn H để mở lại",true)
			button(box,"Đặt lại góc nhìn",reset_view,false,"","",true)
			button(box,"Đặt lại giao diện",reset_ui,false,"","Đóng bảng, bỏ lớp kiểm tra, giữ công trình",true)
		"roof":
			if s:
				choice(box,"Ẩn mái" if s.covered else "Hiện lại mái","roof")
				if s.home() and not s.review.pair:
					choice(box,"Mặt bằng tầng 1","level0",nav.floor_number()==1)
					if nav.has_upper():
						choice(box,"Sàn điều khiển  ·  6 m" if nav.current()=="cp12:SV-T" else "Mặt bằng tầng 2","level1",nav.floor_number()==2)
				if m:
					label(box,"Chuyển tiếp khi đi cùng Jade",GOLD)
					options(box,["A   Tan theo hạt","B   Mở theo vùng","C   Viền mềm"],"reveal",m.cover.mode)
			else:choice(box,"Xem toàn nhà" if h.plan else "Xem mặt bằng","plan")
		"age":
			choice(box,"Trước dịch","fresh",not m.aged)
			choice(box,"Sau dịch","aged",m.aged)
			if m.aged:
				choice(box,"Bụi và lá khô","wear",m.layers.wear.visible)
				choice(box,"Cây dại","greenery",m.layers.greenery.visible)
				choice(box,"Dấu vết sinh tồn","story",m.layers.story.visible)
		"finish":
			if m:options(box,["A   Điểm sáng gốc","B   Giảm một nửa","C   Theo vật liệu","D   Tắt điểm sáng"],"edges",m.finish_mode)
			elif h:choice(box,"Hoàn thiện cạnh và mối nối","finish",h.show_finish)
			else:
				options(box,lab.panel.MODES,"mode",lab.mode)
				label(box,"Đóng bảng và chọn một mặt để xem ô ảnh, UV và mật độ điểm ảnh.",MUTED,14,true)
		"leaves":options(box,["A   Lá phẳng","B   Tách thân và lá","C   Cây trang trí"],"leaves",m.plants.variant)
		"ab":
			if s:
				var pinned=s.review.saved.is_empty()
				choice(box,"Ghim A" if pinned else "Bỏ ghim A","pin",not pinned,"Ghi nhớ giờ, đèn, vật liệu, mái, cây và các lớp sau dịch")
				if not pinned:choice(box,"Xem B   ·   X" if s.review.showing_a else "Xem A   ·   X","swap")
				label(box,"Ghim A, đổi thiết lập rồi nhấn X để so sánh ở cùng góc nhìn.",MUTED,14,true)
			elif h:options(box,h.PROFILES.map(func(a):return a.title),"scale",h.profile)
			elif f.can_pair(f.solo if f.solo>=0 else (5 if f.group==f.HEARTH else 0)):
				choice(box,"Đặt cạnh mẫu tham chiếu","compare",not f.pair_row.is_empty())
				details(box)
			else:label(box,"Hãy chọn món có mẫu đối chiếu.")
		"debug":
			var camera=get_viewport().get_camera_3d()
			label(box,"Camera   "+str(camera.global_position.snapped(Vector3.ONE*.01)),GOLD,14,true)
			if s and s.home() is CountyHomes:
				var sample=s.home()
				label(box,"%s   ·   %.1f × %.1f m\n%d điểm đến   ·   %d góc chụp\n%d mục nội thất   ·   %d va chạm"%[sample.address,2.*sample.width,2.*sample.depth,sample.stops.size(),sample.shots.size(),sample.furniture_rows.size(),sample.solid.get_child_count()],MUTED,14,true)
			if s or h:
				button(box,"Khung va chạm gần tâm",debug_toggle,debug_shapes,"","Hiển thị khối hộp va chạm trong bán kính 16 m",true)
				var actor=s.player if s else h.player
				if actor:label(box,"Jade   "+str(actor.position.snapped(Vector3.ONE*.01)),MUTED,14,true)
			else:
				details(box)
				label(box,"Chọn một mặt trong cảnh để kiểm tra tam giác. Nhấn A để tô cùng ô ảnh.",MUTED,14,true)
				choice(box,"Lưới UV","mode3",lab.mode==3)
		"perf":
			perf=label(box,"Đang đo…",GOLD,15,true)
			choice(box,"Giới hạn   ·   %d FPS"%lab.active_fps,"fps",false,"Đổi giữa 60 và 120 FPS khi thao tác")
		"saved":
			memo=editor(box,"Tên góc hoặc ghi chú cho F8" if note_path=="" else "Ghi chú lỗi, Enter để lưu",draft)
			memo.text_changed.connect(note)
			if note_path!="":
				memo.text_submitted.connect(finish_note)
				memo.grab_focus()
				button(box,"Lưu ghi chú",func():finish_note(draft),false,"","",true)
			button(box,"Mở thư mục trên máy",open_folder,false,"","",true)
			var files=nav.recent()
			if files.is_empty():label(box,"Chưa có góc lưu.")
			for file in files:
				var row=JSON.parse_string(FileAccess.get_file_as_string(file))
				if not row is Dictionary or row.get("version")!=1:continue
				var name=row.title+" · "+lab.panel.timestamp(int(row.minutes))
				button(box,name,recall.bind(file),false,"flag" if row.get("issue") else "pin",file,true)
				if row.get("note","")!="":label(box,row.note,MUTED,13,true)
		"help":
			var lines="H   Ẩn / hiện    ·    F8   Báo lỗi\nCtrl + F   Tìm công trình\nChuột phải   Xoay    ·    Lăn   Zoom\nR   Đặt lại    ·    L   Giờ    ·    Z   FPS\n"
			if s:
				lines+="WASD   Di chuyển    ·    V   Góc nhìn\n1–4   Bố cục    ·    J   Điểm đến\nB   Mái    ·    M / Esc   Về thư viện"
				if m:lines+="\n5–7   Nhà    ·    U   Khu nhà\nQ   Khu thương mại    ·    K   Đổi tiệm\nF   Mắt Jade    ·    [ ]   Lùi / tới\nI   Nội thất    ·    Ctrl+I   Mạch đèn    ·    N   Trước / sau dịch\nE   Cạnh    ·    P   Lá    ·    O   Mở mái\nX   So sánh thiết lập đã ghim"
			elif h:lines+="WASD   Di chuyển    ·    J   Đi bộ\n1–8   Điểm đến    ·    V   Mắt Jade\nF1–F4   Tỉ lệ    ·    B   Mặt bằng\nK   Đèn    ·    T   Cạnh    ·    9   Rời nhà"
			else:lines+="Q / E   Đổi mẫu    ·    F   Thư viện\nM   Phố    ·    9   Nhà    ·    7 / 8   Bộ đồ\n1–4   Bộ phận hoặc góc nhìn\nChuột giữa   Dịch    ·    G   Nền\nT   Vật liệu    ·    A   Khớp ô ảnh\nP   Cánh quạt    ·    Ctrl+I   Tách món\nJ   Jade    ·    C   So sánh"
			label(box,lines,TEXT,14,true)

func reset_ui():
	debug_shapes=false
	draft=""
	lab.sample.clear()
	lab.match_tile=false
	if not lab.street and not lab.home:lab.refresh()
	focus_mode_set(0)

func debug_toggle():
	debug_shapes=not debug_shapes
	queue_redraw()
	rebuild()

func _draw():
	if not debug_shapes or mode!=0 or snap_in_progress:return
	var scene=lab.street if lab.street else lab.home
	if not scene:return
	var p=scene.target if lab.street else (scene.player.position if scene.walking else Vector3.ZERO)
	var cam=get_viewport().get_camera_3d()
	for node in scene.find_children("*","CollisionShape3D",true,false):
		if node.disabled or not node.shape is BoxShape3D or node.global_position.distance_squared_to(p)>256.:continue
		var a=node.shape.get_debug_mesh().get_aabb()
		var t=node.global_transform
		for i in 8:
			for mask in [1,2,4]:
				if i&mask:continue
				var v=t*a.get_endpoint(i)
				var w=t*a.get_endpoint(i|mask)
				if cam.is_position_behind(v) or cam.is_position_behind(w):continue
				draw_line(cam.unproject_position(v),cam.unproject_position(w),Color("89fbc9a0"),1.2,true)

func open_folder():
	DirAccess.make_dir_recursive_absolute(nav.directory)
	OS.shell_open(ProjectSettings.globalize_path(nav.directory))

func recall(file):
	close()
	if not nav.load_view(file):toast("Không thể khôi phục góc này")
	sync()

func clean_frame():
	await RenderingServer.frame_post_draw
	return preload("../world/review_color.gd").capture(get_viewport())

func record(issue:bool):
	if snap_in_progress:return
	snap_in_progress=true
	var row=nav.snapshot()
	row.note=draft
	row.issue=issue
	row.created=Time.get_datetime_string_from_system()
	var dir=nav.directory.path_join(row.created.replace(":","-")+"-"+str(Time.get_ticks_msec()))
	var ok=DirAccess.make_dir_recursive_absolute(dir)==OK
	if issue and ok:
		var ui=lab.get_node("Interface")
		ui.hide()
		queue_redraw()
		var img=await clean_frame()
		ok=img.save_png(dir.path_join("screenshot.png"))==OK
		ui.show()
	if ok:ok=nav.save_view(dir.path_join("camera_state.json"),row)
	snap_in_progress=false
	if ok:
		draft=""
		print("ARCH_REVIEW ",ProjectSettings.globalize_path(dir))
		if issue and mode==0 and row.note=="":
			if menu!="tools":toggle("tools")
			note_path=dir.path_join("camera_state.json")
			section="saved"
			rebuild(true)
		elif menu=="tools":rebuild()
	if mode==0:toast(("Đã lưu ảnh và góc báo lỗi" if issue else "Đã lưu góc nhìn") if ok else "Lưu thất bại · Kiểm tra thư mục")

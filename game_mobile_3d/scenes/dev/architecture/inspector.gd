extends Control
const INK:=Color("132721f5")
const GOLD:=Color("ffce78")
const WHITE:=Color("fff8e7")
const MUTED:=Color("bbcec3")
const ACCENT:=Color("89deba")
const MODES:=["Ánh sáng","Màu gốc","Khối","Lưới UV"]
const TRACK:=Rect2(42,502,182,8)
const THUMB:=16
var clock:=HSlider.new()
var gradient:=GradientTexture2D.new()
var lab
var targets:Dictionary={}
var active:=""
var ratio:=1.
var font:=ThemeDB.fallback_font

func _ready()->void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	gradient.width=int(TRACK.size.x)
	gradient.height=8
	gradient.gradient=Gradient.new()
	gradient.gradient.offsets=PackedFloat32Array([0.,.2,.29,.5,.69,.79,.9,1.])
	gradient.gradient.colors=PackedColorArray([Color("53619b"),Color("9486aa"),Color("ffb45e"),
		Color("fff3b2"),Color("f6c878"),Color("f58a5c"),Color("7b729f"),Color("53619b")])
	clock.name="DaySlider"
	clock.max_value=1440
	clock.step=1
	clock.scrollable=false
	clock.mouse_filter=Control.MOUSE_FILTER_STOP
	clock.mouse_force_pass_scroll_events=false
	clock.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	clock.tooltip_text="Kéo để đổi giờ  ·  ← / → chỉnh từng phút"
	for style in ["slider","grabber_area","grabber_area_highlight"]:
		clock.add_theme_stylebox_override(style,StyleBoxEmpty.new())
	var knob:=GradientTexture2D.new()
	knob.width=THUMB
	knob.height=THUMB
	knob.fill=GradientTexture2D.FILL_RADIAL
	knob.fill_from=Vector2(.5,.5)
	knob.fill_to=Vector2(1.,.5)
	knob.gradient=Gradient.new()
	knob.gradient.offsets=PackedFloat32Array([0.,.38,.42,.7,.74,.98,1.])
	knob.gradient.colors=PackedColorArray([GOLD,GOLD,WHITE,WHITE,INK,INK,Color.TRANSPARENT])
	clock.add_theme_icon_override("grabber",knob)
	clock.add_theme_icon_override("grabber_highlight",knob)
	clock.value_changed.connect(scrub)
	add_child(clock)
	get_viewport().size_changed.connect(layout_clock)
	layout_clock()

func layout_clock()->void:
	var viewport:=get_viewport_rect().size
	ratio=minf(viewport.x/1280.,viewport.y/720.)
	clock.position=Vector2(TRACK.position.x-THUMB*.5,TRACK.get_center().y-16.)*ratio
	clock.size=Vector2(TRACK.size.x+THUMB,32.)
	clock.scale=Vector2.ONE*ratio

func scrub(value:float)->void:
	lab.lighting.set_minutes(roundi(value))
	queue_redraw()

func timestamp(minutes:int)->String:
	return "%02d:%02d"%[minutes/60,minutes%60]

func timeline()->void:
	clock.set_value_no_signal(lab.lighting.minutes)
	panel(Rect2(22,448,222,151),INK)
	text(40,477,"ÁNH SÁNG    /    L",12,GOLD)
	text(169,480,timestamp(lab.lighting.minutes),19,WHITE)
	draw_texture_rect(gradient,TRACK,false)
	for i in 25:
		var x:=TRACK.position.x+TRACK.size.x*i/24.
		var major:=i%6==0
		draw_line(Vector2(x,513),Vector2(x,520 if major else 516),MUTED if major else Color("718679"))
		if major:text(x-7,534,"%02d"%i,12,MUTED)
	for i in lab.lighting.HOURS.size():
		var caption:=timestamp(roundi(lab.lighting.HOURS[i]*60.))
		button(Rect2(38+i*48,548,45,34),caption,"time"+str(i),lab.lighting.phase==i,13)
	if not lab.grass_ready:text(28,620,"Thiếu texture cỏ MD2",13,GOLD)
	elif not lab.lighting.active:text(28,620,"Ánh sáng dự phòng",13,GOLD)

func panel(rect:Rect2,color:Color,radius:int=12)->void:
	var style:=StyleBoxFlat.new()
	style.bg_color=color
	style.set_corner_radius_all(radius)
	draw_style_box(style,rect)

func text(x:float,y:float,s:String,px:int=14,color:=WHITE)->void:
	draw_string(font,Vector2(x,y),s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,color)

func button(rect:Rect2,caption:String,action:String,on:=false,px:=14)->void:
	targets[action]=rect
	panel(rect,GOLD if on else Color("466156") if active==action else Color("294038"),7)
	var shift:=(rect.size.y+font.get_ascent(px)-font.get_descent(px))*.5
	draw_string(font,rect.position+Vector2(0,shift),caption,HORIZONTAL_ALIGNMENT_CENTER,rect.size.x,px,INK if on else WHITE)

func _draw()->void:
	targets.clear()
	var viewport:=get_viewport_rect().size
	draw_set_transform(Vector2.ZERO,0.,Vector2.ONE*ratio)
	var w:=viewport.x/ratio
	var h:=viewport.y/ratio
	panel(Rect2(22,22,222,412),INK)
	text(40,52,"ARCHITECTURE    /    %02d"%[lab.building+1],13,ACCENT)
	text(39,90,lab.title(),25)
	text(40,114,"PlainsA1    ·    128 × 128 px",14,MUTED)
	draw_line(Vector2(40,132),Vector2(226,132),Color("41534b"))
	text(40,156,"CÔNG TRÌNH",12,GOLD)
	text(176,156,"Q  /  E",12,ACCENT)
	for i in lab.Library.ENTRIES.size():
		var item:Dictionary=lab.Library.ENTRIES[i]
		var rect:=Rect2(38,167+34*i,190,29)
		if lab.library.available[i]:
			button(rect,"%02d    %s"%[i+1,item.title],"item"+str(i),lab.building==i,13)
		else:text(42,rect.position.y+19,item.title+"  ·  thiếu tệp",12,MUTED)
	var total:int=lab.ref_count if lab.building else lab.counts[lab.part]
	text(40,396,"%d tam giác"%total,15)
	if lab.building:
		var b:Vector3=lab.bounds.size
		text(40,418,"%.1f × %.1f × %.1f block"%[b.x,b.z,b.y],13,MUTED)
	else:text(40,418,"16 px / block  ·  0,896 m",13,MUTED)
	if lab.sample.is_empty():
		var x:=w-266.
		var note:String=lab.Library.ENTRIES[lab.building].get("note","")
		panel(Rect2(x,22,244,141 if lab.building and note.is_empty() else 176),INK)
		text(x+16,50,"GÓC NHÌN" if lab.building else "BỘ PHẬN",12,GOLD)
		for i in 4:
			var caption:String=lab.VIEWS[i] if lab.building else lab.PARTS[i]
			button(Rect2(x+14+(i%2)*111,64+40*(i/2),105,34),str(i+1)+"  "+caption,"part"+str(i),lab.part==i,12)
		if lab.building==0:
			button(Rect2(x+14,145,216,35),"Quay cánh   P" if lab.mill.paused else "Dừng cánh   P","motion",false,13)
		elif not note.is_empty():text(x+16,178,note,14,MUTED)
	timeline()
	var start:=(w-776.)*.5
	panel(Rect2(start,h-99,776,56),INK)
	for i in 4:button(Rect2(start+10+104*i,h-89,99,36),MODES[i],"mode"+str(i),lab.mode==i)
	button(Rect2(start+432,h-89,137,36),"Ẩn cảnh   G" if lab.ground.visible else "Hiện cảnh   G","yard")
	button(Rect2(start+575,h-89,109,36),"Đặt lại   R","reset")
	button(Rect2(start+690,h-89,76,36),"Ẩn   H","hide")
	panel(Rect2(start+38,h-36,700,28),Color("10231edb"),7)
	text(start+57,h-17,"Trái  Chọn mặt      •      Phải  Xoay      •      Giữa  Dịch      •      Cuộn  Thu phóng      •      T  Vật liệu",14)
	if not lab.sample.is_empty():detail(w-306)

func detail(x:float)->void:
	var s:Dictionary=lab.sample
	panel(Rect2(x,22,284,518),INK)
	text(x+18,51,"UV0    /    "+(lab.title() if lab.building else lab.PARTS[s.index+1]),15,ACCENT)
	button(Rect2(x+222,33,46,26),"Esc","close",false,12)
	var origin:=Vector2(x+18,74)
	draw_texture_rect(lab.atlas,Rect2(origin,Vector2(248,248)),false)
	for i in range(1,8):
		draw_line(origin+Vector2(i*31,0),origin+Vector2(i*31,248),Color("13272155"))
		draw_line(origin+Vector2(0,i*31),origin+Vector2(248,i*31),Color("13272155"))
	var uv:PackedVector2Array=s.uv
	var offset:=((uv[0]+uv[1]+uv[2])/3.).floor()
	for j in 3:
		var a:Vector2=origin+(uv[j]-offset)*248.
		var b:Vector2=origin+(uv[(j+1)%3]-offset)*248.
		draw_line(a,b,Color("172420"),4.,true)
		draw_line(a,b,WHITE,1.5,true)
	var pixel:Vector2=s.pixel
	draw_circle(origin+(pixel+Vector2(.5,.5))*(248./128.),4.,INK)
	draw_circle(origin+(pixel+Vector2(.5,.5))*(248./128.),2.5,GOLD)
	draw_texture_rect_region(lab.atlas,Rect2(x+18,341,84,84),Rect2((pixel/16.).floor()*16.,Vector2(16.,16.)))
	text(x+118,361,"Mẫu 16 × 16",14,MUTED)
	text(x+118,387,"X %d    Y %d"%[pixel.x,pixel.y],16)
	text(x+118,414,"%.2f px / block"%s.density,14,GOLD)
	var label:String=s.piece.name if lab.building==0 else lab.title()
	text(x+18,454,"Tam giác %d    ·    %s"%[s.triangle+1,label],14)
	var uv_size:Vector2=(uv[0].max(uv[1]).max(uv[2])-uv[0].min(uv[1]).min(uv[2]))*128.
	text(x+18,477,"Khung UV    %s × %s px"%[snappedf(uv_size.x,.01),snappedf(uv_size.y,.01)],13,MUTED)
	button(Rect2(x+18,489,248,35),"Tô sáng cùng ô ảnh    A","match",lab.match_tile)
	var world:Vector3=s.piece.to_global(s.position)
	var point:Vector2=lab.camera.unproject_position(world)/ratio
	var triangle:=PackedVector2Array()
	for vertex:Vector3 in s.face:
		triangle.append(lab.camera.unproject_position(s.piece.to_global(vertex))/ratio)
	triangle.append(triangle[0])
	draw_polyline(triangle,INK,3.,true)
	draw_polyline(triangle,GOLD,1.4,true)
	draw_circle(point,7.,INK)
	draw_circle(point,5.,GOLD)
	draw_circle(point,2.,INK)

func at(p:Vector2)->String:
	for action in targets:
		if targets[action].has_point(p/ratio):return action
	return ""

func hover(p:Vector2)->void:
	var action:=at(p)
	if active!=action:
		active=action
		queue_redraw()

func press(p:Vector2)->bool:
	var action:=at(p)
	if not action.is_empty():
		lab.command(action)
		return true
	var w:=get_viewport_rect().size.x/ratio
	var short_panel:bool=lab.building!=0 and not lab.Library.ENTRIES[lab.building].has("note")
	var right:=Rect2(w-306,22,284,518) if not lab.sample.is_empty() else Rect2(w-266,22,244,141 if short_panel else 176)
	return Rect2(22,22,222,577).has_point(p/ratio) or right.has_point(p/ratio)

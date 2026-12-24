extends Control
const INK:=Color("132721f5")
const GOLD:=Color("ffce78")
const WHITE:=Color("fff8e7")
const MUTED:=Color("bbcec3")
const ACCENT:=Color("89deba")
const MODES:=["Ánh sáng","Màu gốc","Khối","Lưới UV"]
const TIMES:=["07:00","12:00","16:30","22:00"]
var lab
var targets:Dictionary={}
var active:=""
var ratio:=1.
var font:=ThemeDB.fallback_font

func _ready()->void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST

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
	ratio=minf(viewport.x/1280.,viewport.y/720.)
	draw_set_transform(Vector2.ZERO,0.,Vector2.ONE*ratio)
	var w:=viewport.x/ratio
	var h:=viewport.y/ratio
	panel(Rect2(22,22,222,412),INK)
	text(40,52,"ARCHITECTURE    /    01",13,ACCENT)
	text(39,90,"Cối xay gió",27)
	text(40,114,"PlainsA1    ·    128 × 128 px",14,MUTED)
	draw_line(Vector2(40,132),Vector2(226,132),Color("41534b"))
	text(40,156,"BỘ PHẬN",12,GOLD)
	for i in 4:
		var caption:String=lab.PARTS[i]
		button(Rect2(38,169+41*i,190,34),str(i+1)+"    "+caption,"part"+str(i),lab.part==i)
	text(40,354,"%d tam giác"%lab.counts[lab.part],15)
	text(40,377,"16 px / block  ·  0,896 m",13,MUTED)
	button(Rect2(38,390,190,30),"Quay cánh   P" if lab.mill.paused else "Dừng cánh   P","motion",false,13)
	panel(Rect2(22,448,222,103),INK)
	text(40,475,"ÁNH SÁNG    /    L",12,GOLD)
	for i in 4:button(Rect2(38+i*48,489,45,39),TIMES[i],"time"+str(i),lab.lighting.phase==i,13)
	if not lab.lighting.active or not lab.grass_ready:
		text(28,575,"Đang dùng cấu hình dự phòng",13,GOLD)
	var start:=(w-776.)*.5
	panel(Rect2(start,h-99,776,56),INK)
	for i in 4:button(Rect2(start+10+104*i,h-89,99,36),MODES[i],"mode"+str(i),lab.mode==i)
	button(Rect2(start+432,h-89,137,36),"Ẩn cảnh   G" if lab.outdoors and lab.part==0 else "Hiện cảnh   G","yard")
	button(Rect2(start+575,h-89,109,36),"Đặt lại   R","reset")
	button(Rect2(start+690,h-89,76,36),"Ẩn   H","hide")
	panel(Rect2(start+38,h-36,700,28),Color("10231edb"),7)
	text(start+57,h-17,"Trái  Chọn mặt      •      Phải  Xoay      •      Giữa  Dịch      •      Cuộn  Thu phóng      •      T  Vật liệu",14)
	if not lab.sample.is_empty():detail(w-306)

func detail(x:float)->void:
	var s:Dictionary=lab.sample
	panel(Rect2(x,22,284,518),INK)
	text(x+18,51,"UV0    /    "+lab.PARTS[s.index+1],15,ACCENT)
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
	text(x+18,454,"Tam giác %d    ·    %s"%[s.triangle+1,lab.mill.parts[s.index].name],14)
	var uv_size:Vector2=(uv[0].max(uv[1]).max(uv[2])-uv[0].min(uv[1]).min(uv[2]))*128.
	text(x+18,477,"Khung UV    %s × %s px"%[snappedf(uv_size.x,.01),snappedf(uv_size.y,.01)],13,MUTED)
	button(Rect2(x+18,489,248,35),"Tô sáng cùng ô ảnh    A","match",lab.match_tile)
	var world:Vector3=lab.mill.parts[s.index].to_global(s.position)
	var point:Vector2=lab.camera.unproject_position(world)/ratio
	var triangle:=PackedVector2Array()
	for vertex:Vector3 in s.face:
		triangle.append(lab.camera.unproject_position(lab.mill.parts[s.index].to_global(vertex))/ratio)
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
	return Rect2(22,22,222,529).has_point(p/ratio) or (not lab.sample.is_empty() and Rect2(get_viewport_rect().size.x/ratio-306,22,284,518).has_point(p/ratio))

extends Control
## Map and shortcuts share the same world coordinates as the model.
var lab
var hits:Array[Rect2]=[]
var hover:=-1
var pins:Array[Vector2]=[]
var scale_m:float
var corner:Vector2
const INK=Color("102426")
const GOLD=Color("ffd28b")
const PAPER=Color("fff4dd")

func at(x:float,z:float) -> Vector2:
	return corner+Vector2(x,z)*scale_m

func tile(r:Rect2,c:String) -> void:
	draw_rect(Rect2(at(r.position.x,r.position.y),r.size*scale_m),Color(c))

func label(t:String,p:Vector2,fs:int,col:Color,center:=false) -> void:
	var font:=ThemeDB.fallback_font
	if center:p.x-=font.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x*.5
	draw_string(font,p,t,HORIZONTAL_ALIGNMENT_LEFT,-1,fs,col)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("0a1a20"))
	scale_m=minf((size.x-354)/360.,(size.y-134)/256.)
	corner=Vector2(42,size.y*.5-96*scale_m)
	label("EASTGATE    /    GREYFORD",Vector2(40,48),23,GOLD)
	label("BẮC   ↑",Vector2(size.x-395,48),14,PAPER)
	label("Chọn điểm đến",Vector2(size.x-270,48),20,PAPER)
	tile(Rect2(0,149,360,87),"26373a")
	for rect in lab.mall.PAD:tile(rect,"456164")
	for x in [65.,215.]:
		for z in [35.,95.]:
			tile(Rect2(x,z,80,26),"927051")
			for i in 8:draw_line(at(x+10*i,z),at(x+10*i,z+26),INK,1.)
	tile(Rect2(145,0,70,61),"336f69")
	for rect in lab.mall.VOID_RECTS:tile(rect,"203f46")
	for rect in lab.mall.stair_slots:tile(rect.grow(1.),"ebb870")
	for a in [[32,45,"HUDSON"],[32,98,"HOME"],[327,45,"CINEMA"],[327,101,"OUTDOOR"],[180,16,"MARKET"],[180,120,"SẢNH NAM"],[180,192,"BÃI XE"]]:
		label(a[2],at(a[0],a[1]),13,PAPER,true)
	hits.clear()
	pins.clear()
	var stride:=minf((size.y-122)/12.,43.)
	for i in lab.ROUTES.size():
		var route:Array=lab.ROUTES[i]
		var pos:Vector3=route[1]
		var pin:=at(pos.x,pos.z)
		if i==7:
			var marker:=pin+Vector2(31,12)
			draw_line(pin,marker,Color("8bdbcc"),1.5)
			pin=marker
		pins.append(pin)
		var active:bool=i==hover
		var r:=Rect2(size.x-278,71+stride*i,246,stride-3.)
		hits.append(r)
		draw_rect(r,GOLD if active else Color("20383c"))
		var c:=GOLD if pos.y<4. else Color("8bdbcc")
		draw_circle(pin,14. if active else 11.,c)
		label(str(i+1),pin+Vector2(0,4),12,INK,true)
		var y:=r.get_center().y+5.
		label("%02d"%(i+1),Vector2(r.position.x+10,y),14,INK if active else c)
		label(route[0],Vector2(r.position.x+46,y),15,INK if active else PAPER)
		label("T2" if pos.y>4. else "T1",Vector2(r.end.x-31,y),13,INK if active else c)
	var p:Vector3=lab.player.position
	var cursor:=at(p.x,p.z)
	draw_arc(cursor,17.,0.,TAU,32,Color.WHITE,2.,true)
	draw_circle(cursor,3.,Color.WHITE)
	label("M / Esc    Đóng     ·     Vòng trắng    Mira     ·     Vạch vàng    Cầu thang",Vector2(40,size.y-23),15,PAPER)

func _gui_input(event:InputEvent) -> void:
	if event is InputEventMouseMotion:
		hover=-1
		for i in hits.size():
			if hits[i].has_point(event.position) or pins[i].distance_to(event.position)<13.:hover=i
		mouse_default_cursor_shape=CURSOR_POINTING_HAND if hover>=0 else CURSOR_ARROW
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		for i in hits.size():
			if hits[i].has_point(event.position) or pins[i].distance_to(event.position)<13.:
				accept_event()
				lab.travel(i)
				return

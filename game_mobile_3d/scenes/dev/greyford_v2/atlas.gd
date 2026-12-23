extends Control
var lab
var zones:Array[Rect2]=[]
var origin:Vector2
var ratio:float
func project(p:Vector2) -> Vector2:
	return origin+p*ratio
func pin(index:int) -> Vector2:
	var point:Array=lab.town.STOPS[index]
	var p:=project(Vector2(point[1],point[2]))
	if index==0:p+=Vector2(0,16)
	if index==1:p+=Vector2(-12,-8)
	if index==2:p+=Vector2(9,-8)
	if index==12:p+=Vector2(0,-14)
	return p
func _draw() -> void:
	var town=lab.town
	var font:=ThemeDB.fallback_font
	draw_rect(Rect2(Vector2.ZERO,size),Color("0e181bf7"))
	ratio=minf((size.x-320)/1200.,(size.y-90)/900.)
	origin=Vector2(size.x*.5-120,size.y*.5)
	draw_rect(Rect2(project(Vector2(-600,-450)),Vector2(1200,900)*ratio),Color("384d40"))
	for z in range(-450,450,3):
		draw_line(project(Vector2(town.river(z),z)),project(Vector2(town.river(z+3),z+3)),Color("60929b"),ratio*33)
	for route in town.trails:
		var line:=PackedVector2Array()
		for pt in route:line.append(project(pt))
		draw_polyline(line,Color("b49d6d"),1.6)
	for rect in town.highways:draw_rect(Rect2(project(rect.position),rect.size*ratio),Color("9c9c8f"))
	draw_dashed_line(project(Vector2(-425,270)),project(Vector2(425,270)),Color("c6b498"),2.,4.)
	for lot in town.sites+town.rooms:
		var b:AABB=lot.bounds
		draw_rect(Rect2(project(Vector2(b.position.x,b.position.z)),Vector2(b.size.x,b.size.z)*ratio),Color("e1c79f") if lot.get("kind")=="HOUSE" else Color("d7875e"))
	zones.clear()
	var left:=origin.x+600*ratio+29
	draw_string(font,Vector2(left,origin.y-249),"GREYFORD   /   1.08 km²",0,-1,17,Color("f9cf8d"))
	for i in town.STOPS.size():
		var point:Array=town.STOPS[i]
		var p:=pin(i)
		draw_line(p,project(Vector2(point[1],point[2])),Color("f8eacb"),1.4)
		var col:=Color("ffbd67") if i==lab.stage else Color("f8eacb")
		draw_circle(p,11,Color("18252b"))
		draw_string(font,p+Vector2(-11,5),str(i+1),HORIZONTAL_ALIGNMENT_CENTER,22,13,col)
		var r:=Rect2(left,origin.y-224+i*34,222,31)
		draw_rect(r,Color("375249") if lab.stage==i else Color("243539"))
		draw_string(font,r.position+Vector2(10,22),"%02d    %s"%[i+1,point[0]],0,-1,15,col)
		zones.append(r)
	var player:=project(Vector2(lab.player.position.x,lab.player.position.z))
	draw_circle(player,4,Color("83fbe4"))
	draw_string(font,Vector2(left,origin.y+250),"Chọn điểm đến  ·  M để đóng",0,-1,14,Color("83fbe4"))

func _gui_input(event:InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		for i in zones.size():
			if zones[i].has_point(event.position) or pin(i).distance_to(event.position)<12:
				lab.travel(i)
				accept_event()
				break

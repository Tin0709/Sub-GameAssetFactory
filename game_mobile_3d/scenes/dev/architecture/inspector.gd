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
	if not lab.grass_ready:text(28,673,"Thiếu texture cỏ MD2",13,GOLD)
	elif not lab.lighting.active:text(28,673,"Ánh sáng dự phòng",13,GOLD)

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

func tour(w:float,h:float)->void:
	var visit=lab.home
	var x:=w*.5-312.
	panel(Rect2(x,22,624,55),INK)
	for i in visit.PROFILES.size():
		var width:=187 if i==visit.DEFAULT_PROFILE else 134
		button(Rect2(x+10+i*139,32,width,34),"F%d   %s"%[i+1,visit.PROFILES[i].title],"scale"+str(i),visit.profile==i,13)
	panel(Rect2(w-208,82,186,107),INK)
	text(w-190,106,"SO TỈ LỆ VỚI JADE",12,ACCENT)
	for i in [6,7]:
		button(Rect2(w-198,114+(i-6)*33,166,29),str(i+1)+"    "+visit.STOPS[i],"stop"+str(i),visit.walking and visit.stop==i,13)
	panel(Rect2(22,22,222,421),INK)
	text(39,50,"NHÀ GỖ ĐỒNG QUÊ",15,GOLD)
	button(Rect2(36,66,194,38),"J    Dừng đi bộ" if visit.walking else "J    Đưa Jade vào nhà","walk",true)
	button(Rect2(36,112,194,32),"V    Góc thứ ba" if visit.first_person and visit.walking else "V    Góc thứ nhất" if visit.walking else "B    Hiện mái" if visit.plan else "B    Xem mặt bằng","eyes" if visit.walking else "plan")
	text(39,171,"ĐẾN TỪNG PHÒNG",12,ACCENT)
	for i in 6:
		button(Rect2(36,181+i*30,194,26),str(i+1)+"    "+visit.STOPS[i],"stop"+str(i),visit.walking and visit.stop==i,13)
	button(Rect2(36,368,194,31),"K    Tắt đèn" if visit.lamps_on else "K    Bật đèn","lamps",false,13)
	button(Rect2(36,403,194,30),"T    Bóng khe và viền  ·  "+("Bật" if visit.show_finish else "Tắt"),"finish",visit.show_finish,13)
	if visit.error!="":text(w-205,214,visit.error,13,GOLD)
	panel(Rect2(w-208,22,186,53),INK)
	button(Rect2(w-198,32,166,33),"Esc    Về thư viện","back",false,13)
	timeline()
	var help:="WASD  Di chuyển    ·    Shift  Chậm    ·    V  Góc nhìn    ·    B  Mặt bằng    ·    " if visit.walking else "J  Đưa Jade vào    ·    B  Mái nhà    ·    "
	help+="Chuột phải  Xoay    ·    Cuộn  Zoom    ·    R  Về sân    ·    H  Ẩn"
	var span:=font.get_string_size(help,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x
	panel(Rect2((w-span)*.5-18,h-57,span+36,38),INK)
	text((w-span)*.5,h-32,help,14)

func draw_street(w:float,h:float)->void:
	var visit=lab.street
	var x:=w*.5-496.
	panel(Rect2(x,16,992,58),INK)
	text(x+15,42,"THE CREEK",15,GOLD)
	text(x+15,60,"MAIN ST   /   03",11,ACCENT)
	for i in 4:
		button(Rect2(x+132+111*i,28,107,34),["A   Mill","B   Chapel","C   Sycamore","D   The Creek"][i],"layout"+str(i),visit.layout==i,13)
	for i in 4:
		button(Rect2(x+582+81*i,28,77,34),visit.VIEWS[i],"lens"+str(i),visit.lens==i,12)
	button(Rect2(x+913,28,67,34),"Thoát","back",false,13)
	if visit.plan.market:
		var m=visit.plan.market
		panel(Rect2(x,80,992,44),INK)
		button(Rect2(x+10,86,86,32),"E  Cạnh "+["A","B","C","D"][m.finish_mode],"edges",false,12)
		button(Rect2(x+102,86,84,32),"P  Lá "+["A","B","C"][m.plants.variant],"leaves",false,12)
		button(Rect2(x+808,86,172,32),"O   "+["Dither","Mở theo vùng","Mở mềm"][m.cover.mode],"reveal",false,13)
		button(Rect2(x+192,86,128,32),"F   Mắt Jade","pov",visit.eyes,13)
		button(Rect2(x+326,86,118,32),"N   Sau dịch","age",m.aged,13)
		for i in 3:
			var action:String=["wear","greenery","story"][i]
			button(Rect2(x+451+118*i,86,112,32),["Bụi & lá khô","Cây dại","Dấu vết"][i],action,m.layers[action].visible,13)
	panel(Rect2(x,h-64,992,48),INK)
	text(x+16,h-35,"WASD  Đi   ·   Chuột phải  Xoay   ·   Cuộn  Zoom   ·   H  Ẩn",12)
	if visit.plan.station:button(Rect2(x+376,h-56,124,32),"Q   Toàn phố","pair",false,13)
	if visit.plan.station:button(Rect2(x+506,h-56,137,32),"K   Alder Foods" if visit.at_finch else "K   Red Finch","fuel",true,13)
	button(Rect2(x+651,h-56,102,32),"J   "+["Trạm xăng","Nhà thờ","Cầu suối",(visit.FINCH_NAMES if visit.at_finch else visit.NAMES)[(visit.point+1)%visit.STOPS.size()]][visit.layout],"stop",false,12)
	button(Rect2(x+760,h-56,91,32),"B   Mái","roof",visit.covered,13)
	button(Rect2(x+858,h-56,120,32),"L   "+timestamp(lab.lighting.minutes),"light",false,13)
	if not visit.player:text(x,102,"Thiếu mẫu Jade cục bộ",15,GOLD)

func _draw()->void:
	targets.clear()
	var viewport:=get_viewport_rect().size
	draw_set_transform(Vector2.ZERO,0.,Vector2.ONE*ratio)
	var w:=viewport.x/ratio
	var h:=viewport.y/ratio
	if lab.street:
		draw_street(w,h)
		return
	panel(Rect2(22,605,222,49),INK)
	button(Rect2(35,613,196,33),"Z    Giới hạn    %d FPS"%lab.active_fps,"fps",lab.active_fps==120,13)
	if lab.home:
		tour(w,h)
		return
	panel(Rect2(w*.5-238,22,476,54),INK)
	button(Rect2(w*.5-228,32,219,34),"9    Nhà gỗ đồng quê    →","home",false,14)
	button(Rect2(w*.5,32,228,34),"M    The Creek · Main Street","street",true,14)
	if lab.home_error!="":text(w*.5-106,95,lab.home_error,13,GOLD)
	panel(Rect2(22,22,222,412),INK)
	var f=lab.furniture
	var props:bool=f.group>=0
	var catalog:Array=f.SETS if props else lab.Library.ENTRIES
	var enabled:Array=f.available if props else lab.library.available
	var selected:int=f.group if props else lab.building
	button(Rect2(35,34,95,31),"Công trình","category" if props else "stay",not props,13)
	button(Rect2(134,34,96,31),"Nội thất   F","stay" if props else "category",props,13)
	text(39,94,lab.title(),22)
	var region:String=catalog[selected].area if props else "PlainsA1"
	text(40,117,region+"    ·    128 × 128 px",13,MUTED)
	draw_line(Vector2(40,130),Vector2(226,130),Color("41534b"))
	text(40,156,"BỘ NỘI THẤT" if props else "CÔNG TRÌNH",12,GOLD)
	text(176,156,"Q  /  E",12,ACCENT)
	for i in catalog.size():
		var item:Dictionary=catalog[i]
		var rect:=Rect2(38,167+34*i,190,29)
		if props:rect=Rect2(38,161+27*i,190,24)
		if enabled[i]:
			button(rect,"%02d    %s"%[i+1,item.title],("set" if props else "item")+str(i),selected==i,13)
		else:text(42,rect.position.y+19,item.title+"  ·  thiếu tệp",12,MUTED)
	var total:int=lab.ref_count if props or lab.building else lab.counts[lab.part]
	if not f.pair_row.is_empty():
		for j in 2:
			var piece:MeshInstance3D=f.pieces[f.solo if j==0 else -1]
			var dims:Vector3=(piece.basis*piece.mesh.get_aabb().size).abs()/piece.scale
			text(40,396+22*j,"%.2f × %.2f × %.2f   %s"%[dims.x,dims.z,dims.y,f.collection_name() if j==0 else "MD2"],12,ACCENT if j==0 else GOLD)
	elif lab.jade.visible:
		var d:Vector3=lab.furniture_bounds.size
		text(40,396,"Rộng × sâu × cao",13,ACCENT)
		text(40,418,"%.2f × %.2f × %.2f m"%[d.x,d.z,d.y],14)
	else:
		text(40,396,"%d tam giác"%total,15)
		if props or lab.building:
			var b:Vector3=lab.bounds.size
			text(40,418,("%.2f × %.2f × %.2f block" if props else "%.1f × %.1f × %.1f block")%[b.x,b.z,b.y],13,MUTED)
		else:text(40,418,"16 px / block  ·  0,896 m",13,MUTED)
	if lab.sample.is_empty():
		var x:=w-266.
		var note:String=catalog[selected].get("note","")
		panel(Rect2(x,22,244,right_height()),INK)
		text(x+16,50,"GÓC NHÌN" if props or lab.building else "BỘ PHẬN",12,GOLD)
		for i in 4:
			var caption:String=lab.VIEWS[i] if props or lab.building else lab.PARTS[i]
			if props and i==3:caption="Từ trên"
			button(Rect2(x+14+(i%2)*111,64+40*(i/2),105,34),str(i+1)+"  "+caption,"part"+str(i),lab.part==i,12)
		if props:
			var count:int=f.SETS[selected].items.size()
			text(x+16,171,"TÁCH MÓN    /    %02d"%count,12,GOLD)
			var grid:bool=selected==f.HEARTH
			for j in range(count+1):
				var name_tag:String="Xem cả bộ" if j==0 else f.item(j-1).title
				var rect:=Rect2(x+14,184+j*34,216,29)
				if grid and j>0:rect=Rect2(x+14+((j-1)%2)*111,218+((j-1)/2)*34,105,29)
				button(rect,name_tag,"prop"+str(j),f.solo==j-1,13)
			if selected==f.ORIGINAL or grid:
				if grid:
					if lab.jade.attempted and not lab.jade.ready_to_show:
						text(x+15,549,"Thiếu mẫu Jade",13,MUTED)
					else:
						button(Rect2(x+14,528,216,31),"J    Ẩn Jade" if lab.jade.visible else "J    Xem cùng Jade","jade",lab.jade.visible,13)
				if f.can_pair(f.solo if f.solo>=0 else (5 if grid else 0)):
					var paired:bool=not f.pair_row.is_empty()
					button(Rect2(x+14,490 if grid else 184+(count+1)*34,216,31),"C    Tắt so sánh" if paired else "C    So với MD2", "compare",paired,13)
					if paired:note="MD2  ·  "+f.pair_row.title
					elif f.solo>=0:note=f.item(f.solo).title
				else:note="Chưa có mẫu đối chiếu"
			elif f.solo>=0:note=f.item(f.solo).file.get_file().get_basename()
			text(x+16,right_height(),note,13,MUTED)
		elif lab.building==0:
			button(Rect2(x+14,145,216,35),"Quay cánh   P" if lab.mill.paused else "Dừng cánh   P","motion",false,13)
		elif not note.is_empty():text(x+16,178,note,14,MUTED)
	if not f.pair_row.is_empty():
		panel(Rect2(w*.5-129,83,258,34),INK,9)
		text(w*.5-113,105,"Trái   "+f.collection_name(),14,ACCENT)
		text(w*.5+21,105,"Phải   MD2",14,GOLD)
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

func right_height()->float:
	if not lab.sample.is_empty():return 566. if lab.furniture.group>=0 else 518.
	var f=lab.furniture
	if f.group==f.HEARTH:return 584.
	if f.group>=0:return 220.+34.*(f.SETS[f.group].items.size()+1)+(36. if f.group==f.ORIGINAL else 0.)
	return 141. if lab.building!=0 and not lab.Library.ENTRIES[lab.building].has("note") else 176.

func detail(x:float)->void:
	var s:Dictionary=lab.sample
	var f=lab.furniture
	var props:bool=f.group>=0
	var label:String=f.item(s.index).title if props else (lab.title() if lab.building else lab.PARTS[s.index+1])
	panel(Rect2(x,22,284,right_height()),INK)
	text(x+18,51,"UV0    /    "+label,15,ACCENT)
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
	var cell:=String.chr(65+floori(pixel.x/16.))+str(1+floori(pixel.y/16.))
	text(x+118,361,"Ô "+cell+"   ·   16 × 16",14,MUTED)
	text(x+118,387,"X %d    Y %d"%[pixel.x,pixel.y],16)
	text(x+118,414,"%.2f px / block"%s.density,14,GOLD)
	if props:
		var idx:int=f.item(s.index).atlas
		var sheet:String=f.collection_name()+".png" if idx<0 else f.ATLAS_LIST[idx][0]
		text(x+18,452,sheet.get_file(),13,WHITE)
	else:text(x+18,454,"Tam giác %d    ·    %s"%[s.triangle+1,label],14)
	var uv_size:Vector2=(uv[0].max(uv[1]).max(uv[2])-uv[0].min(uv[1]).min(uv[2]))*128.
	text(x+18,477,"Khung UV    %s × %s px"%[snappedf(uv_size.x,.01),snappedf(uv_size.y,.01)],13,MUTED)
	button(Rect2(x+18,489,248,35),"Tô sáng cùng ô ảnh    A","match",lab.match_tile)
	if props:button(Rect2(x+18,534,248,36),"Tách món này    I" if f.solo<0 else "Xem cả bộ    I","isolate",false)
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
	var right:=Rect2(w-306,22,284,right_height()) if not lab.sample.is_empty() else Rect2(w-266,22,244,right_height())
	return Rect2(22,22,222,632).has_point(p/ratio) or right.has_point(p/ratio)

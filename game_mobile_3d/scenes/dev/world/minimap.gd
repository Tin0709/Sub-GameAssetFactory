extends Control
## North-up navigation. Static vector layers move over the shared terrain survey.
const SIZE=Vector2(216,170)
const INK=Color("102322")
const IVORY=Color("fff1cf")
const GOLD=Color("ffd07b")
const LAKE=Color("3997af")
const ZOOMS=[.5,1.,2.]
var world
var chart=ColorRect.new()
var streets=Node2D.new()
var overlay=Node2D.new()
var caption=Label.new()
var zoom=1
var location=Vector2.INF
var heading=Vector2.UP
var previous= -1
var jade=Vector2.INF

func setup(w):
	world=w
	var frame=Panel.new()
	add_child(frame)
	var bg=w.field()
	bg.bg_color=INK
	bg.set_border_width_all(1)
	bg.border_color=Color("709489")
	frame.add_theme_stylebox_override("panel",bg)
	frame.mouse_filter=MOUSE_FILTER_IGNORE
	frame.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	size=SIZE+Vector2(12,37)
	set_anchors_preset(PRESET_BOTTOM_RIGHT)
	position=get_viewport_rect().size-size-Vector2(18,18)
	mouse_default_cursor_shape=CURSOR_POINTING_HAND
	tooltip_text="Mở bản đồ  ·  M    /    Lăn chuột để thu phóng"
	mouse_force_pass_scroll_events=false
	add_child(chart)
	chart.mouse_filter=MOUSE_FILTER_IGNORE
	chart.position=Vector2(6,6)
	chart.size=SIZE
	chart.clip_contents=true
	var mat=ShaderMaterial.new()
	mat.shader=preload("minimap.gdshader")
	mat.set_shader_parameter("survey",w.valley.mat.get_shader_parameter("survey"))
	mat.set_shader_parameter("domain",w.valley.mat.get_shader_parameter("domain"))
	chart.material=mat
	chart.add_child(streets)
	streets.draw.connect(paint_streets)
	chart.add_child(overlay)
	overlay.draw.connect(paint_overlay)
	w.street.plan.outbreak.visibility_changed.connect(overlay.queue_redraw)
	add_child(caption)
	caption.position=Vector2(10,SIZE.y+9)
	caption.add_theme_font_size_override("font_size",13)
	caption.add_theme_color_override("font_color",IVORY)
	caption.mouse_filter=MOUSE_FILTER_IGNORE
	var key=Label.new()
	add_child(key)
	key.position=Vector2(SIZE.x-15,SIZE.y+9)
	key.text="M"
	key.add_theme_font_size_override("font_size",13)
	key.add_theme_color_override("font_color",GOLD)
	key.mouse_filter=MOUSE_FILTER_IGNORE
	apply_zoom()

func _gui_input(event):
	if event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_LEFT:world.toggle_map()
			MOUSE_BUTTON_WHEEL_UP:zoom=mini(zoom+1,ZOOMS.size()-1)
			MOUSE_BUTTON_WHEEL_DOWN:zoom=maxi(0,zoom-1)
			_:return
		accept_event()
		apply_zoom()

func apply_zoom():
	streets.scale=Vector2.ONE*ZOOMS[zoom]
	chart.material.set_shader_parameter("span_m",SIZE/ZOOMS[zoom])
	location=Vector2.INF

func track(point:Vector3,back:Vector3):
	var face=Vector2(-back.x,-back.z).normalized() if world.lens_id!=3 else Vector2.UP
	var p=Vector2(point.x,point.z)
	var actor=world.street.player.position
	var anchor=Vector2(actor.x,actor.z)
	if location==p and previous==world.lens_id and heading.is_equal_approx(face) and jade==anchor:return
	location=p
	heading=face
	jade=anchor
	previous=world.lens_id
	streets.position=SIZE*.5-location*ZOOMS[zoom]
	chart.material.set_shader_parameter("center_m",location)
	var label="Jade" if previous<2 else "Bay" if previous==2 else "Trên cao"
	var info="%s    X %d   Z %d"%[label,roundi(p.x),roundi(p.y)]
	if caption.text!=info:caption.text=info
	overlay.queue_redraw()

func roof(at,extent,angle=0.):
	streets.draw_set_transform(at,angle)
	streets.draw_rect(Rect2(-extent*.5,extent),Color("493d32"))
	streets.draw_rect(Rect2(-extent*.5,extent).grow(-1.),Color("c68558"))

static func paint_trail(canvas,survey,offset,scale_m):
	for key in ["bishop_trail","reed_trail"]:
		paint_route(canvas,survey.get(key,[]),offset,scale_m)

static func paint_route(canvas,route,offset,scale_m):
	if route.size()<2:return
	var points=PackedVector2Array()
	for pt in route:
		points.append(offset+Vector2(pt[0],pt[1])*scale_m)
	canvas.draw_polyline(points,Color("372c21d0"),3.,true)
	for i in range(1,points.size(),2):
		canvas.draw_line(points[i-1],points[i],GOLD,1.8,true)
	canvas.draw_circle(points[-1],3.4,INK,true,-1,true)
	canvas.draw_circle(points[-1],2.,IVORY,true,-1,true)

func paint_streets():
	var plan=world.street.plan
	var roads=plan.map_roads.duplicate()
	for path in plan.map_tracks:
		streets.draw_line(path[0],path[1],Color("dfc38b"),path[2])
	if not plan.trial:
		streets.draw_rect(Rect2(-100,55,200,14),Color("719559"))
		streets.draw_line(Vector2(-100,62),Vector2(100,62),Color("edd19a"),2.4)
		roads.append_array([[Vector2(-46,-203),Vector2(-46,-175),8],[Vector2(640,24),Vector2(668,24),8],[Vector2(214,-154),Vector2(214,-122),4]])
	roads.append([Vector2(116,24),Vector2(218,24),8])
	for pass_id in 2:
		for r in roads:
			streets.draw_line(r[0],r[1],INK if pass_id==0 else IVORY,r[2]+(1. if pass_id==0 else 0.))
	paint_trail(streets,world.valley.survey,Vector2.ZERO,1.)
	for r in plan.map_roofs:roof(r[0],r[1],r[2])
	for yard in plan.yards:
		var spec=preload("homestead.gd").recipe(yard[0])
		roof(yard[1],Vector2(spec[2],spec[3])*2.,-yard[2].rotation.y)
	# Symbolic widths for the detailed lots, tied to their actual transforms.
	var dimensions=[Vector2(13,10),Vector2(11,10),Vector2(11,9),Vector2(30,9),Vector2(21,14),
		Vector2(9,14),Vector2(9,14),Vector2(9,14),Vector2(11,15),Vector2(13,10),Vector2(17,18),Vector2(10,8),Vector2(14,13)]
	for i in plan.homes.size():
		var item=plan.homes[i]
		roof(Vector2(item.position.x,item.position.z),dimensions[i] if i<dimensions.size() else Vector2(12,10),-item.rotation.y)
	for item in [plan.market,plan.station]:
		roof(Vector2(item.position.x,item.position.z),Vector2(34,20) if item==plan.market else Vector2(19,10),-item.rotation.y)
	if plan.clinic:roof(Vector2(-150,-16),Vector2(37,26))

static func barrier(canvas,pt,angle,ratio):
	canvas.draw_set_transform(pt,angle,Vector2.ONE*ratio)
	canvas.draw_rect(Rect2(-10,-5,20,10),INK)
	canvas.draw_rect(Rect2(-8,-3,16,6),IVORY)
	for i in [-6,0,6]:
		canvas.draw_line(Vector2(i-1,3),Vector2(i+1,-3),Color("ec6029"),3.,true)
	canvas.draw_set_transform(Vector2.ZERO,0.)

const RoadGate=preload("road_gate.gd")

static func barriers(canvas,w,offset,scale_m,area,ratio):
	var rects=[]
	if w.mode!="World" or not w.street.plan.outbreak.visible:return rects
	for gate in w.street.plan.outbreak.get_children():
		if not gate is RoadGate:continue
		var pos=gate.global_position
		var pt=offset+Vector2(pos.x,pos.z)*scale_m
		if not area.has_point(pt):continue
		barrier(canvas,pt,-gate.rotation.y,ratio)
		rects.append(Rect2(pt-Vector2.ONE*10.*ratio,Vector2.ONE*20.*ratio))
	return rects

func paint_overlay():
	var font=ThemeDB.fallback_font
	var c=SIZE*.5
	barriers(overlay,world,c-location*ZOOMS[zoom],ZOOMS[zoom],Rect2(Vector2.ZERO,SIZE),.78)
	var rel=(jade-location)*ZOOMS[zoom]
	if previous>=2 and rel.length()>12.:
		var shrink=maxf(1.,maxf(absf(rel.x)/(c.x-7),absf(rel.y)/(c.y-7)))
		var mark=c+rel/shrink
		overlay.draw_circle(mark,6.,INK,true,-1,true)
		overlay.draw_circle(mark,4.,GOLD,true,-1,true)
	overlay.draw_circle(Vector2(16,16),12.,INK,true,-1,true)
	overlay.draw_string(font,Vector2(11,21),"N",HORIZONTAL_ALIGNMENT_LEFT,-1,13,IVORY)
	var length=roundi(40./ZOOMS[zoom])
	overlay.draw_rect(Rect2(5,SIZE.y-26,52,22),Color("102322dc"))
	overlay.draw_string(font,Vector2(5,SIZE.y-12),"%d m"%length,HORIZONTAL_ALIGNMENT_CENTER,52,12,IVORY)
	overlay.draw_line(Vector2(11,SIZE.y-8),Vector2(51,SIZE.y-8),IVORY,2.)
	overlay.draw_set_transform(c,heading.angle()+PI/2)
	overlay.draw_circle(Vector2.ZERO,12.,Color("132928be"),true,-1,true)
	var arrow=PackedVector2Array([Vector2(0,-10),Vector2(7,7),Vector2(0,4),Vector2(-7,7)])
	overlay.draw_colored_polygon(arrow,GOLD if previous<2 else Color("8fffe7"))

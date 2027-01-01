extends Control
## North-up navigation. Static vector layers move over the shared terrain survey.
const SIZE=Vector2(216,170)
const INK=Color("102322")
const IVORY=Color("fff1cf")
const GOLD=Color("ffd07b")
const LAKE=Color("3997af")
const ZOOMS=[.5,1.,2.]
const Lots=preload("homestead.gd")
const STACK=preload("station_stack.gd").HEARTH
const YARD=preload("station_switch.gd").CENTER
# Anchor each landmark on its approach, never on top of machinery. Atlas
# labels and vicinity readouts use the same destinations in county metres.
const LANDMARKS=[
	["Main Gate",-777.2,-43.,Rect2(-787,-51,27,14)],
	["Switch Yard",YARD.x-22.,-132.,Rect2(YARD.x-28.5,YARD.z-29.5,57,59)],
	["Brick Stack",STACK.x,STACK.z-10.,Rect2(STACK.x-10.,STACK.z-13.,20,20)],
	["Cooling Banks",-725.,-188.72,Rect2(-762,-215,86,32)],
	["Coal Yard",-835.,-126.,Rect2(-872,-178,55,88)]]
const PLANT_DRIVES=[
	[Vector2(-768,20),Vector2(-768,-75),12.],
	[Vector2(-768,-75),Vector2(-768,-98),8.],
	[Vector2(-847,-98),Vector2(-653,-98),8.],
	[Vector2(-729,-183),Vector2(-729,-98),8.],
	[Vector2(-729,-132),Vector2(-645,-132),8.],
	[Vector2(-809.5,-171),Vector2(-809.5,-98),8.],
	[Vector2(-809.5,-171),Vector2(-729,-171),7.],
	[Vector2(-768,-56),Vector2(-680,-56),7.]]
const SHORT_NAMES={"SV-T":"Turbine Hall","SV-B":"Boiler House","SV-W":"Machine Shop",
	"SV-A":"Shift House","SV-Y":"Station Yard","SV-C":"Control Room","Mill-M":"Community Clinic"}

static func has_station(plan):
	return not plan.trial and plan.yards.any(func(row):return row[0]=="SV-T")

static func has_clinic(plan):
	return plan.community!=null and Lots.rebuilt()

var camp_routes=[]
var ridge_routes={}
const Bridge=preload("swing.gd")

static func destination(title):
	if title.begins_with("Camp Hemlock · "):return title.get_slice(" · ",1)
	if title.begins_with("Camp-"):return title.get_slice(" · ",2)
	var key=title.get_slice(" · ",0)
	if key.is_valid_int() and title.contains(" · "):return title.trim_prefix(key+" · ")
	return SHORT_NAMES.get(key,key)

var world
var chart=ColorRect.new()
var streets=Node2D.new()
var overlay=Node2D.new()
var caption=Label.new()
var vicinity=Label.new()
var zoom=1
var location=Vector2.INF
var heading=Vector2.UP
var previous= -1
var jade=Vector2.INF
var compact_map

func setup(w):
	world=w
	if w.get("compact")==true:
		compact_map=preload("cp14/map.gd").new(w)
	elif w.mode=="World":
		camp_routes=preload("hemlock_path.gd").routes(w.valley)
		# Keep the switchbacks, but avoid hundreds of metre-long dashes
		# on every atlas pan. Both maps reuse these county coordinates.
		for key in ["lookout_trail","ledge_trail"]:
			var path=PackedVector2Array()
			for pt in w.valley.survey.get(key,[]):
				path.append(Vector2(pt[0],pt[1]))
			if path.size()>1:ridge_routes[key]=NavigationServer2D.simplify_path(path,.12)
		if ridge_routes.has("ledge_trail"):
			ridge_routes["footbridge"]=PackedVector2Array([Vector2(-569,-270),Vector2(-559,-285),ridge_routes.ledge_trail[0]])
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
	if w.mode=="World" and "plain_chart" not in w.args:
		var grove=w.valley.mat.get_shader_parameter("thicket")
		if grove and w.valley.mat.get_shader_parameter("sky_block")>0.:
			mat.set_shader_parameter("grove",grove)
			mat.set_shader_parameter("hillshade",true)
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
	add_child(vicinity)
	vicinity.mouse_filter=MOUSE_FILTER_IGNORE
	vicinity.position=Vector2(0,-31)
	vicinity.size=Vector2(size.x,28)
	vicinity.clip_text=true
	vicinity.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	vicinity.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	vicinity.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	vicinity.add_theme_font_size_override("font_size",13)
	vicinity.add_theme_stylebox_override("normal",bg)
	vicinity.hide()
	apply_zoom()

func route_changed():
	overlay.queue_redraw()
	area_name()

# A scenic flight can be looking across an unrelated building. Show
# the view's name while framed, then resume proximity labels on movement.
func flight_title():
	if previous!=2 or world.mode!="World":return ""
	for view in world.cameras if compact_map else world.VIEWS:
		var v=view[2]
		if v.size()!=6 or world.fly.distance_squared_to(Vector3(v[0],v[1],v[2]))>2.25:continue
		var direction=Vector2(v[3]-v[0],v[5]-v[2]).normalized()
		if heading.dot(direction)>.965:return view[0]
	return ""

func area_name():
	if not is_visible_in_tree() or location==Vector2.INF:return
	var title=flight_title() if world.waypoint==Vector2.INF else ""
	if world.waypoint!=Vector2.INF:
		var delta=world.waypoint-location
		var where=destination(world.waypoint_name)
		title="%s  ·  %d m   [X]"%[where,roundi(delta.length())]
	elif title=="" and compact_map:
		title=compact_map.vicinity(location)
	elif title=="":
		# Report local coordinates rather than the dropdown's last destination.
		var nearest=INF
		for row in world.street.plan.yards:
			var d=location.distance_squared_to(row[1])
			var large=SHORT_NAMES.has(row[0])
			if d>=nearest or (d>256. and not large):continue
			var b=row[2]
			var y=world.street.player.global_position.y if (large or row[0]=="Pine-T") and previous<2 else b.global_position.y
			var pt=b.to_local(Vector3(location.x,y,location.y))
			if large:
				var emergency=row[0]=="Mill-M" and Rect2(20.76,1.2,5.29,8.1).has_point(Vector2(pt.x,pt.z))
				if not emergency and (absf(pt.x)>b.width+1. or pt.z< -b.depth-1. or pt.z>b.depth+maxf(1.,b.spec[6][2])):continue
			elif absf(pt.x)>b.width+3.7 or pt.z< -b.depth-4. or pt.z>(13. if row[0]=="Pine-T" else 11.5):continue
			var room=b.room(pt) if previous<2 else "Sân"
			title=row[0]+"  ·  "+(SHORT_NAMES.get(row[0],b.spec[0]) if room=="Sân" else room)
			nearest=d
		if title=="" and world.mode=="World":
			if world.valley.redbud and Bridge.floor_at(location.x,location.y,-INF)>-INF:title="Cầu Redbud"
			var district=world.street.plan
			if district.clinic and not has_clinic(district):
				var relative=district.clinic.to_local(Vector3(location.x,0.,location.y))
				if district.clinic_footprint.has_point(Vector2(relative.x,relative.z)):title="Creek Clinic"
			if Rect2(-882,-223,310,243).has_point(location) and has_station(district):
				for landmark in LANDMARKS:
					if landmark[3].has_point(location):
						title="SV  ·  "+landmark[0]
						break
				if title=="" and (Rect2(-882,-199,237,146).has_point(location) or absf(location.x+768.)<6.):title="Sycamore Valley"
			if absf(location.y-24.)<5.:title="Cầu Mill" if absf(location.x-654.)<14. else "Mill Road"
			elif absf(location.x+46.)<4. and absf(location.y+189.)<14.:title="Cầu County 6"
			elif absf(location.y-62.)<3.4 and absf(location.x)<100.:title="Mill Green"
			elif absf(location.y-143.)<4. and location.x>=-323. and location.x<=119.:title="Elm Street"
			elif absf(location.y-84.)<4. and absf(location.x)<100.:title="Park Street"
			elif absf(location.y+49.)<4. and location.x>=-46. and location.x<=86.:title="Oak Lane"
			elif absf(location.x-14.)<4. and location.y>=-49. and location.y<24.:title="Maple Street"
		if title=="":
			for key in world.PLACES:
				if world.fronts.has(key):continue
				if key=="Creek Clinic" and has_clinic(world.street.plan):continue
				var v=world.PLACES[key]
				var d=location.distance_squared_to(Vector2(v[0],v[1]))
				if d<nearest and d<32.*32.:
					title=key
					nearest=d
		if title=="" and world.mode=="World":
			for view in world.VIEWS:
				var v=view[2]
				if v.size()==3 and location.distance_squared_to(Vector2(v[0],v[1]))<32.*32.:
					title=view[0]
					break
	vicinity.visible=title!=""
	if vicinity.text!=title:
		vicinity.add_theme_color_override("font_color",IVORY if world.waypoint==Vector2.INF else Color("ffb198"))
		vicinity.text=title

static func waypoint_icon(canvas,point):
	var verts=PackedVector2Array([point+Vector2.UP*9,point+Vector2.RIGHT*8,point+Vector2.DOWN*9,point+Vector2.LEFT*8])
	canvas.draw_colored_polygon(verts,INK)
	canvas.draw_circle(point,5.,Color("ff896a"),true,-1,true)
	canvas.draw_circle(point,2.,IVORY,true,-1,true)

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
	var refresh=not location.is_finite() or previous!=world.lens_id or location.distance_squared_to(p)>9.
	location=p
	heading=face
	jade=anchor
	previous=world.lens_id
	streets.position=SIZE*.5-location*ZOOMS[zoom]
	chart.material.set_shader_parameter("center_m",location)
	var label="Jade" if previous<2 else "Bay" if previous==2 else "Trên cao"
	var info="%s    X %d   Z %d"%[label,roundi(p.x),roundi(p.y)]
	if caption.text!=info:caption.text=info
	if refresh or world.waypoint.is_finite():area_name()
	overlay.queue_redraw()

func roof(at,extent,angle=0.):
	streets.draw_set_transform(at,angle)
	streets.draw_rect(Rect2(-extent*.5,extent),Color("493d32"))
	streets.draw_rect(Rect2(-extent*.5,extent).grow(-1.),Color("c68558"))

func paint_trail(canvas,offset,scale_m):
	if compact_map:
		compact_map.paint_trail(canvas,offset,scale_m)
		return
	var survey=world.valley.survey
	var project=Transform2D(0.,Vector2.ONE*scale_m,0.,offset)
	for path in camp_routes+ridge_routes.values():
		var points=project*path
		canvas.draw_polyline(points,Color("372c21d0"),3.,true)
		canvas.draw_polyline(points,GOLD,1.4,true)
	if camp_routes.size()==3:
		var approach=camp_routes.back()
		paint_crossing(canvas,project*approach[3],project*approach[4])
	if ridge_routes.has("footbridge"):
		var bridge=ridge_routes.footbridge
		paint_crossing(canvas,project*bridge[0],project*bridge[1])
	for packed in survey.get("lanes",[]):
		var xy=PackedVector2Array()
		for i in range(0,packed.size(),2):
			xy.append(offset+Vector2(packed[i],packed[i+1])*scale_m)
		canvas.draw_polyline(xy,Color("b78c56cd"),maxf(1.5,2.7*scale_m),true)
	for key in ["bishop_trail","reed_trail","glade_trail"]:
		paint_route(canvas,survey.get(key,[]),offset,scale_m)

static func paint_crossing(canvas,a,b):
	var normal=(b-a).normalized().orthogonal()*3.5
	canvas.draw_line(a,b,INK,5.,true)
	canvas.draw_line(a,b,IVORY,2.6,true)
	for pt in [a,b]:canvas.draw_line(pt-normal,pt+normal,IVORY,2.,true)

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

func paint_park():
	var home=preload("fork_field.gd").PLATE
	var track=PackedVector2Array([home])
	for i in 25:track.append(home+Vector2.UP.rotated((i-12)*PI/48.)*60.96)
	track.append(home)
	streets.draw_colored_polygon(track.slice(0,-1),Color("59904c"))
	streets.draw_polyline(track,Color("f4d989"),1.6,true)
	streets.draw_circle(home+Vector2.UP*14.,14.5,Color("bd814a"))
	var diamond=PackedVector2Array()
	for i in 4:diamond.append(home+Vector2.UP*12.93+Vector2.DOWN.rotated(i*PI/2.)*12.93)
	streets.draw_colored_polygon(diamond,Color("7eaa58"))
	for base in diamond:streets.draw_circle(base,1.65,IVORY)
	streets.draw_rect(Rect2(-104,-121,18,24),Color("827967"))

func paint_plant(roads):
	# Fan crowns and the transformer rows read at the middle zoom.
	# Retain the actual spaces between survey pads, roads and roofs.
	roads.append_array(PLANT_DRIVES)
	streets.draw_rect(Rect2(-778,-61,20,32),Color("827967"))
	streets.draw_rect(Rect2(-645,-173,57,59),Color("867f6e"))
	streets.draw_rect(Rect2(-645,-173,57,59),INK,false,1.2)
	streets.draw_line(Vector2(-645,-132),Vector2(-594,-132),Color("d1b991"),7.6)
	for x in [-18,0,18]:
		var center=Vector2(YARD.x+x,YARD.z)
		streets.draw_rect(Rect2(center-Vector2(5,4),Vector2(10,8)),INK)
		streets.draw_rect(Rect2(center-Vector2(4,3),Vector2(8,6)),Color("83a79a"))
		streets.draw_line(center+Vector2(-4,-15.61),center+Vector2(4,-15.61),INK,2.3)
	for row in [[-744.5,2],[-700.,3]]:
		streets.draw_rect(Rect2(row[0]-6.29*row[1],-209.91,12.58*row[1],14.42),Color("534638"))
		for j in row[1]:
			var cap=Vector2(row[0]+(j-(row[1]-1)*.5)*12.58,-202.7)
			streets.draw_circle(cap,5.,Color("cd9762"))
			streets.draw_circle(cap,3.7,INK)
	streets.draw_rect(Rect2(-872,-178,52,88),Color("877761"))
	for z in [-134.2,-108.]:
		streets.draw_rect(Rect2(-868,z-10.,21,20.),Color("423e3a"))
		streets.draw_rect(Rect2(-866,z-8.,15,13.),Color("59534d"))
	streets.draw_circle(Vector2(STACK.x,STACK.z),6.87,INK)
	streets.draw_circle(Vector2(STACK.x,STACK.z),5.2,Color("c68558"))
	streets.draw_circle(Vector2(STACK.x,STACK.z),2.6,INK)

func paint_clinic(roads):
	# Two entries from Mill Road and the rear delivery loop.
	streets.draw_rect(Rect2(-181.9,-49,64.9,63.57),Color("827967"))
	roads.append_array([
		[Vector2(-179.7,20),Vector2(-179.7,5),4.4],
		[Vector2(-121,20),Vector2(-121,5),8.],
		[Vector2(-179.7,5),Vector2(-121,5),6.1],
		[Vector2(-177,5),Vector2(-177,-46.6),5.5],
		[Vector2(-177,-46.6),Vector2(-121,-46.6),4.],
		[Vector2(-121,-46.6),Vector2(-121,5),5.5]])

func paint_streets():
	if compact_map:
		compact_map.paint_streets(self)
		return
	var plan=world.street.plan
	var roads=plan.map_roads.duplicate()
	for path in plan.map_tracks:
		streets.draw_line(path[0],path[1],Color("dfc38b"),path[2])
	if not plan.trial:
		paint_park()
		if has_station(plan):paint_plant(roads)
		if has_clinic(plan):paint_clinic(roads)
		streets.draw_rect(Rect2(-100,55,200,14),Color("719559"))
		streets.draw_line(Vector2(-100,62),Vector2(100,62),Color("edd19a"),2.4)
		roads.append_array([[Vector2(-46,-203),Vector2(-46,-175),8],[Vector2(640,24),Vector2(668,24),8],[Vector2(214,-154),Vector2(214,-122),4]])
	roads.append([Vector2(116,24),Vector2(218,24),8])
	for pass_id in 2:
		for r in roads:
			streets.draw_line(r[0],r[1],INK if pass_id==0 else IVORY,r[2]+(1. if pass_id==0 else 0.))
	paint_trail(streets,Vector2.ZERO,1.)
	for r in plan.map_roofs:roof(r[0],r[1],r[2])
	for yard in plan.yards:
		var spec=Lots.recipe(yard[0])
		var angle=-yard[2].rotation.y
		roof(yard[1],Vector2(spec[2],spec[3])*2.,angle)
		if yard[0]=="Mill-M":
			roof(yard[1]+Vector2(0,17.9).rotated(angle),Vector2(9.4,4.8),angle)
			roof(yard[1]+Vector2(23.425,5.25).rotated(angle),Vector2(5.25,8.1),angle)
			streets.draw_set_transform(yard[1],angle)
			streets.draw_circle(Vector2.ZERO,6.45,INK)
			streets.draw_rect(Rect2(-4.5,-1.5,9,3),IVORY)
			streets.draw_rect(Rect2(-1.5,-4.5,3,9),IVORY)
		if spec[7]=="car":
			var bay=Vector2(spec[2]+1.79,spec[3]-3.255)
			roof(yard[1]+bay.rotated(angle),Vector2(3.58,6.51),angle)
		if yard[0]=="Pond-F":
			streets.draw_rect(Rect2(-475.08,309.,2.16,11.55),Color("ba9067"))
			streets.draw_rect(Rect2(-476.79,320.55,5.58,2.8),Color("ba9067"))
		if yard[0]=="Farm-S":
			roof(yard[1]+Vector2(0,-6.31).rotated(angle),Vector2(5.62,5.62),angle)
		if yard[0]=="Six-W":
			roof(yard[1]+Vector2(0,-8.75).rotated(angle),Vector2(6.,6.),angle)
	# Project each actual cover, including offset footprints and pump canopy.
	for item in plan.homes+[plan.market,plan.station]:
		project_roof(item,item.cover.footprint)
	project_roof(plan.station,plan.station.canopy.footprint)
	if plan.clinic and not has_clinic(plan):project_roof(plan.clinic,plan.clinic_footprint)

func project_roof(item,footprint:Rect2):
	var center=footprint.get_center()
	var anchor=item.to_global(Vector3(center.x,0.,center.y))
	roof(Vector2(anchor.x,anchor.z),footprint.size,-item.rotation.y)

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
	if not location.is_finite():return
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
	if world.waypoint!=Vector2.INF:
		var delta=(world.waypoint-location)*ZOOMS[zoom]
		var divisor=maxf(1.,maxf(absf(delta.x)/(c.x-11.),absf(delta.y)/(c.y-11.)))
		var end=c+delta/divisor
		if end.x<32. and (end.y<31. or end.y>SIZE.y-31.):end.x=35.
		if end.x<65. and end.y>SIZE.y-31.:end.y=SIZE.y-36.
		if delta.length()>2.5*ZOOMS[zoom]:
			if delta.length()<19.:end=c+delta.normalized()*19.
			overlay.draw_dashed_line(c,end,Color("ffab84"),2.,4.,true,true)
			waypoint_icon(overlay,end)
		else:overlay.draw_arc(c,14.,0.,TAU,28,Color("ff896a"),2.,true)
	overlay.draw_set_transform(c,heading.angle()+PI/2)
	overlay.draw_circle(Vector2.ZERO,12.,Color("132928be"),true,-1,true)
	var arrow=PackedVector2Array([Vector2(0,-10),Vector2(7,7),Vector2(0,4),Vector2(-7,7)])
	overlay.draw_colored_polygon(arrow,GOLD if previous<2 else Color("8fffe7"))

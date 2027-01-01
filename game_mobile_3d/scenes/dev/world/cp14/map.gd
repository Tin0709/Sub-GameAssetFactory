extends RefCounted
## Plan 02 is in metres from the NW corner. Convert once and share vectors
## between the atlas and the minimap. Only PLACES supplies landing coordinates.
const DISTRICTS=[
	["Main Street","SF-06",7.],["Church Hill","SF-09",5.],["Elm & Park","Elm-8",5.],
	["Holloway","SF-11",4.5],["Pine Knob","Pine-R",3.5],["Slate Run","Slate-Q",3.5],
	["West Pond","Pond-F",3.5],["Briar Run","SV-T",4.],["Hemlock","Camp-S",4.5]]
const ANCHORS={
	"SF-06":"Main Street","SF-09":"Church Hill","Pine-T":"Pine Knob","SF-11":"Holloway",
	"SV-T":"Power Station","Slate-Q":"Slate Run","Camp-S":"Camp Hemlock","Pond-F":"West Pond",
	"Gap-R":"Winding Gap","Farm-P":"Price Meadow","Farm-F":"Finley","Farm-H":"Hyde",
	"SF-13":"Mercer","Ridge-4":"Oakes","Mill-M":"Clinic","SF-15":"Red Finch"}
var chapters=[]
var routes=[]
var selected=-1
var parcels={}
var numbers={}
var spots=[]
var fields=[]
var sections=[]
var lanes=[]
var tracks=[]
var streets=[]
var bridges=[]
var origin:Vector2
var mill_z:float

func path(points):
	var line=PackedVector2Array()
	for p in points:line.append(Vector2(p[0],p[1])+origin)
	return line

func _init(w):
	origin=Vector2(w.valley.offset)
	var plan=w.valley.layout
	for b in plan.buildings:
		var at=Vector2(b.x,b.z)+origin
		var angle=-deg_to_rad(b.yaw)
		var size=Vector2(b.w,b.d)
		var bounds=Rect2(-size*.5,size).grow(2.)
		parcels[b.id]=[at,size,angle]
		numbers[int(b.num)]=b
		spots.append([at,bounds,angle,"%02d · %s"%[int(b.num),b.name]])
	for row in DISTRICTS:
		var at=parcels[row[1]][0]
		chapters.append([row[0],at.x,at.y,row[2]])
	for i in plan.fields.size():
		var field=plan.fields[i]
		var line=path(field[1].coordinates[0])
		if line[0]==line[-1]:line.resize(line.size()-1)
		var crop=plan.crops[field[0]]
		var dye=Color(crop[1]).lerp(Color(crop[2]),.33)
		var plot=plan.plots[plan.fieldsOrder[i]]
		var box=plot.extent
		var rect=Rect2(origin+Vector2(box[0],box[1]),Vector2(box[2]-box[0],box[3]-box[1]))
		fields.append([line,dye,rect,plan.regions[plot.zone][0]+" · "+crop[0]])
	for entry in plan.entries:sections.append([path(entry),2.])
	for row in plan.marginTracks+plan.fieldPaths:sections.append([path(row.coordinates),1.84])
	for row in plan.fieldEntrances:sections.append([path(row.coordinates),2.8])
	for row in plan.roads.gravel:lanes.append([path(row.points),row.width])
	for row in plan.roads.trail:tracks.append(path(row.points))
	for row in plan.roads.asphalt:streets.append([path(row.points),row.width])
	mill_z=streets[0][0][0].y
	for row in plan.roads.bridge:bridges.append([path(row.points),row.width])
	for row in plan.routes:
		var line=PackedVector2Array()
		for pair in row[2].split(" ",false):
			var p=pair.split_floats(",")
			line.append(Vector2(p[0],p[1])+origin)
		routes.append([line,Color(row[1]),"%s   ·   %d m"%[row[0],int(row[3])]])

func vicinity(p):
	for spot in spots:
		if spot[1].has_point((p-spot[0]).rotated(-spot[2])):return spot[3]
	for field in fields:
		if field[2].has_point(p) and Geometry2D.is_point_in_polygon(p,field[0]):return field[3]
	if absf(p.y-mill_z)<4.:return "Mill Road"
	return ""

func pins(w,layer):
	var groups=[[],[],[],[]]
	if layer==2:return []
	var close=w.atlas_zoom>=1.8
	for key in w.PLACES:
		var point=w.PLACES[key]
		var prefix=key.get_slice(" · ",0)
		var b=numbers.get(int(prefix)) if prefix.is_valid_int() else null
		var title=key
		var group=0
		if b==null:
			if not close:continue
			group=3
		elif not close:
			if not ANCHORS.has(b.id):continue
			title=ANCHORS[b.id]
		else:
			if b.cat=="house":
				if layer!=0 or w.atlas_zoom<3.5:continue
				group=2
			elif not ANCHORS.has(b.id):
				if layer!=0 and b.cat not in ["retail","civic"]:continue
				group=1
			title=b.name
			if title.begins_with("Camp Hemlock · "):title=title.get_slice(" · ",1)
		groups[group].append([key,point[0],point[1],title,group])
	var buildings=groups[0]+groups[1]+groups[2]
	# A town bookmark can be a few metres from a shop entrance.
	# Preserve the actual building target in a shared hit area.
	for pin in groups[3]:
		var p=Vector2(pin[1],pin[2])
		if not buildings.any(func(b):return p.distance_squared_to(Vector2(b[1],b[2]))<36.):
			buildings.append(pin)
	return buildings

func paint_trail(canvas,base,scale_m):
	var projection=Transform2D(0.,Vector2.ONE*scale_m,0.,base)
	for line in tracks:
		var pts=projection*line
		canvas.draw_polyline(pts,Color("372c21c0"),2.8,true)
		canvas.draw_polyline(pts,Color("ffd07b"),1.3,true)

func paint_route(canvas,base,scale_m):
	if selected<0:return
	var route=routes[selected]
	var pts=Transform2D(0.,Vector2.ONE*scale_m,0.,base)*route[0]
	canvas.draw_polyline(pts,Color("102322"),5.,true)
	canvas.draw_polyline(pts,route[1],2.7,true)
	for p in [pts[0],pts[-1]]:
		canvas.draw_circle(p,5.,Color("102322"))
		canvas.draw_circle(p,3.,route[1])

func paint_streets(mini):
	var c=mini.streets
	for field in fields:c.draw_colored_polygon(field[0],field[1])
	for row in sections:c.draw_polyline(row[0],Color("d7bc87"),row[1])
	for row in lanes:c.draw_polyline(row[0],Color("c29156"),row[1])
	paint_trail(c,Vector2.ZERO,1.)
	for outline in [true,false]:
		for row in streets+bridges:
			c.draw_polyline(row[0],mini.INK if outline else mini.IVORY,row[1]+(1. if outline else 0.))
	for plot in parcels.values():mini.roof(plot[0],plot[1],plot[2])
	var station=mini.world.street.plan.station
	mini.project_roof(station,station.canopy.footprint)
	c.draw_set_transform(Vector2.ZERO,0.)
	paint_route(c,Vector2.ZERO,1.)

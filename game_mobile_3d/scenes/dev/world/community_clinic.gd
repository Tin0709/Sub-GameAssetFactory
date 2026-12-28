extends "homestead.gd"
## Mill Road, Sycamore Fork. A '60s county clinic with a later treatment
## wing and a raised glazed intake bay. +Z faces the public forecourt.
const Rooms=preload("clinic_rooms.gd")
const SOURCE="../../world/community_clinic.gd::"
const BONE="e1d5b6"
const LIME="bcb298"
const COPPER="427572"
const DEEP="235155"
const PORT="913931"
const PALE="b4cdc2"
const STEEL="6a7879"
const PAVING="a49d8e"
const SOFFIT=2.966
const FRONT=[-18.4,-13.4,-5.7,5.4,15.6]
const CARE=[-18.4,-13.65,-8.9,-4.15,5.1,14.6]
const SUPPORT=[-16.4,-10.55,-7.4,-4.15,5.45,12.1,17.95]
const DOOR_ROUTES=[
	[[0.,20.9],[0.,-18.3]],
	[[-19.,5.25],[26.15,5.25]],
	[[-19.,-5.925],[19.,-5.925]],
	[[5.1,5.25],[5.1,-5.925]],
	[[14.6,5.25],[14.6,-5.925]],
	[[5.1,-.3],[14.6,-.3]],
	[[-5.7,10.3],[0.,10.3],[1.22,10.3]]]

var dayshift=[]
var nightshift=[]

static func walk_routes()->Array:
	var paths=DOOR_ROUTES.duplicate(true)
	for x in FRONT:paths.append([[x,5.25],[x,10.3]])
	for x in CARE.slice(0,4):paths.append([[x,5.25],[x,-.3]])
	for x in SUPPORT:paths.append([[x,-5.925],[x,-10.6]])
	var routes=[]
	for path in paths:
		var start=Vector2(path[0][0],path[0][1])
		var line=[start]
		for j in range(1,path.size()):
			var end=Vector2(path[j][0],path[j][1])
			var steps=ceili(start.distance_to(end)/4.6)
			for step in range(1,steps+1):line.append(start.lerp(end,float(step)/steps))
			start=end
		routes.append(line)
	return routes

func build_lot(id:String,defer_fit:=false):
	super.build_lot(id,defer_fit)
	stops=[["Đón bệnh nhân",0.,20.8],["Sảnh",.18,12.9],["Phòng chờ",-5.7,10.32],
		["Tiếp nhận",5.4,9.2],["Phòng khám 2",-8.9,1.34],["Điều dưỡng",5.1,.46],
		["Cấp cứu",14.6,1.2],["Theo dõi",15.6,9.21],["Xét nghiệm",5.45,-9.4],
		["X-quang",17.95,-9.4],["Nhân viên",-16.4,-9.4],["Giao nhận",0.,-17.96],["Nhà xe cấp cứu",24.,5.25]]
	yaw_stops=[0.,0.,76.,-72.,16.,-42.,-45.,160.,-22.,-27.,25.,180.,90.]
	shots=[["Mill Road",24.,8.,41.,0.,2.,6.],["Từ vỉa hè",-14.,1.57,27.,-.91,2.39,15.5],
		["Hiên kính",2.86,1.61,20.46,-.41,1.46,12.5],["Cấp cứu",32.1,2.14,11.23,20.87,1.93,4.11],
		["Khối khám",-31.,3.48,-12.61,-19.,1.52,3.5],["Nhận hàng",-11.,2.32,-25.4,-1.,1.74,-15.4],
		["Mái",29.,35.,-29.,0.,2.,-2.],["Phòng chờ",-.75,1.57,10.85,-8.5,1.39,11.06],
		["Tiếp nhận",.12,1.61,12.8,4.16,1.27,10.5],["Hồ sơ",-13.39,1.51,7.89,-14.58,1.17,13.65],
		["Bác sĩ",-18.37,1.51,2.91,-18.88,1.19,-2.33],["Khám 2",-8.71,1.58,2.88,-8.86,1.07,-2.06],
		["Điều dưỡng",5.2,1.54,2.98,3.6,1.3,-.72],["Điều trị",14.54,1.61,3.26,17.37,1.12,-1.77],
		["Theo dõi",15.62,1.55,7.45,16.57,1.22,13.2],["Dãy giường",12.15,1.47,10.37,17.44,1.16,13.5],
		["Xét nghiệm",5.42,1.55,-9.,6.26,1.21,-14.15],["Kho",12.1,1.5,-7.65,12.6,1.44,-13.82],
		["Chẩn đoán",17.86,1.53,-8.41,17.75,1.27,-13.4],["Nhà ăn",-17.31,1.52,-8.42,-15.312,1.111,-12.476],
		["Tủ đồ",-10.5,1.54,-8.,-11.,1.13,-13.19],["Cửa sau",-.32,1.62,-6.15,.08,1.63,-16.51]]

func stream(nearby:bool):
	super.stream(nearby)
	layers.text.visible=nearby
	sync_shifts()

func condition(value:bool)->void:
	super.condition(value)
	sync_shifts()

func finish_furniture():
	super.finish_furniture()
	sync_shifts()

func sync_shifts():
	if not layers.has("before_shift"):return
	layers.before_shift.visible=active and not aged
	layers.after_shift.visible=active and aged
	for shape in dayshift:shape.disabled=aged
	for shape in nightshift:shape.disabled=not aged

func under_roof(f:Vector3)->bool:
	var extra=.46 if cover.inside else 0.
	if super.under_roof(f):return true
	var q=Vector2(f.x,f.z)
	cover.inside=Rect2(20.76,1.2,5.29,8.1).grow(extra).has_point(q) or Rect2(-2.3,-17.5,4.6,2.02).grow(extra).has_point(q)
	return cover.inside

func illumination(x:float,z:float,_level:int)->Color:
	var side=width-absf(x)
	var end=depth-absf(z)
	var edge=minf(side,end)
	var flux=.0
	if z>15.:
		flux=.62*exp(-.064*x*x-.23*(z-16.95)*(z-16.95))
	elif z< -15.:
		flux=.39*exp(-.31*x*x-.44*(z+16.)*(z+16.))
	elif x>20.:
		flux=.72*exp(-.13*(z-5.25)*(z-5.25)-.25*(x-22.)*(x-22.))
	if edge<-.51:return Color(1,0.,flux,0.)
	# The broad low bays light the waiting room, clerestory dims more
	# gently across the spine than the high privacy windows in exam rooms.
	var sky=.13+.44*exp(-.61*maxf(edge,0.))
	if absf(x)<1.79:sky+=.105
	if z>6.9 and x> -11. and x<10.6:sky+=.125*exp(-.085*maxf(0.,end))
	var fill=.29
	var pt=Vector2(x,z)
	for bulb in lamps_at[0]:
		var d=pt.distance_squared_to(bulb)
		if d<36.:fill+=.73/(1.+.375*d)
	return Color(sky,minf(1.,fill),flux,smoothstep(-.12,.26,edge))

func build_plan():
	joint_span=54
	joint_origin=Vector3(27,1,27)
	style=0
	trim=BONE
	paper="e0dbc9"
	accent=DEEP
	layer="walls"
	at(0,0,0)
	box(0,-.176,0,41.96,.334,31.36,"8e8676",BLOCK,.012)
	box(0,.006,0,41.5,.036,30.94,"cecab5",TILE)
	# Window and door centres are in local wall coordinates. The east
	# return has its own drive, visually tied to the red emergency stripe.
	elevation(0,depth,0.,width,[[-18.4,2.73,1.79],[-13.4,2.91,1.42],[-8.29,3.85,.64],
		[-4.39,2.8,.64],[-2.078,1.32,.21],[0.,2.52],[2.078,1.32,.21],[4.39,2.8,.64],
		[8.01,3.36,.64],[12.62,2.93,1.29],[15.96,2.56,1.29],[18.98,2.27,1.29]])
	elevation(0,-depth,180.,width,[[-13.41,1.63,1.76],[-5.11,3.43,1.41],[0.,2.24],
		[4.18,2.21,1.71],[14.53,3.37,.97],[18.42,2.86,.97]])
	elevation(-width,0,-90.,depth,[[-12.2,3.73,.99],[-5.93,1.88,1.02],[-.72,3.85,1.18],[5.25,2.38,.53],[12.57,2.35,1.72]])
	elevation(width,0,90.,depth,[[-12.93,2.74,1.36],[-9.73,2.34,1.36],[-7.61,1.,.43],
		[-5.25,2.72],[-2.98,1.,.43],[.45,2.89,1.61],[5.93,2.18,1.11],[13.67,1.39,1.91]])
	at(0,0,0)
	for s in [-1,1]:
		for t in [-1,1]:base(s*width,1.5,t*depth,.41,3.,.41,paint,BRICK,.011)
	hall_lines()
	rooms_and_lights()
	at(0,0,0)

func elevation(x,z,yaw,half,holes):
	at(x,0,z,yaw)
	var start=-half+.205
	for i in holes.size()+1:
		var aperture=holes[i] if i<holes.size() else [half-.205,0.]
		var center=aperture[0]
		var span=aperture[1]
		var wall=center-span*.5-start
		var mid=start+wall*.5
		assert(wall>0.)
		box(mid,1.5,0.,wall,3.,.31,paint,BRICK)
		box(mid,1.505,-.174,wall,2.995,.038,paper,CLOTH)
		hit(mid,1.5,0.,wall,3.,.347)
		if i==holes.size():break
		var door=aperture.size()==2
		var sill=0. if door else aperture[2]
		var top=2.44 if door else 2.39
		box(center,(3.+top)*.5,0.,span,3.-top,.31,paint,BRICK)
		box(center,(3.+top)*.5,-.174,span,3.-top,.038,paper,CLOTH)
		for s in [-1,1]:
			box(center+s*(span*.5+.06),(sill+top)*.5,0.,.156,top-sill,.403,DEEP,METAL,.008)
		if door:
			box(center,2.577,.06,span+.54,.274,.497,DEEP,METAL,.014)
			box(center,2.466,.321,span+.38,.038,.036,SILVER,METAL)
			for s in [-1,1]:
				# Recessed sliding leaves clear the stretcher path.
				box(center+s*(span*.5+.032),1.218,.233,.237,2.399,.092,STEEL,METAL,.012)
				box(center+s*(span*.5+.032),1.053,.301,.053,.372,.064,SILVER,METAL,.009)
			box(center,.025,.03,span,.019,.334,STEEL,METAL)
		else:
			hit(center,1.51,0.,span,3.,.303)
			box(center,sill*.5,0.,span,sill,.31,paint,BRICK)
			box(center,sill*.5,-.174,span,sill,.038,paper,CLOTH)
			box(center,top+.03,0.,span+.33,.14,.379,DEEP,METAL,.01)
			box(center,sill,0.,span+.34,.126,.526,BONE,STONE,.012)
			pane(center,(top+sill)*.5,0.,span,top-sill)
			var lights=ceili(span/1.16)
			for j in range(1,lights):box(center+span*(float(j)/lights-.5),(top+sill)*.5,0.,.078,top-sill,.163,COPPER,METAL)
			if sill<1.4:box(center,1.951,0.,span,.068,.136,DEEP,METAL)
		start=center+span*.5

# Each corridor doubles as a sightline to an outside window or a door.
# Keep internal clear widths full even where both jambs meet a bumper.
func hall_lines():
	walls_z(6.9,-20.607,-1.8,[[-18.4,1.64,"WC"],[-13.4,1.64,"FILES"],[-5.7,4.16,"WAITING"]],180.)
	walls_z(6.9,1.8,20.607,[[5.4,2.51,"OFFICE"],[15.6,2.39,"OBSERVATION"]],180.)
	walls_z(3.6,-20.607,-1.8,[[-18.4,1.64,"DOCTOR"],[-13.65,1.84,"01"],[-8.9,1.84,"02"],[-4.15,1.84,"03"]],0.)
	walls_z(3.6,1.8,20.607,[[5.1,2.21,"NURSE"],[14.6,2.49,"TREATMENT"]],0.,PORT)
	walls_z(-4.6,-20.607,-1.8,[],180.)
	walls_z(-4.6,1.8,20.607,[[5.1,1.86,"NURSE"],[14.6,2.31,"TREATMENT"]],180.)
	walls_z(-7.25,-20.607,-1.8,[[-16.4,1.88,"BREAK"],[-10.55,1.65,"STAFF"],[-7.4,1.46,"WASTE"],[-4.15,1.64,"WC"]],0.)
	walls_z(-7.25,1.8,20.607,[[5.45,1.87,"LAB"],[12.1,2.01,"SUPPLIES"],[17.95,2.19,"X-RAY"]],0.)
	for x in [-15.9,-11.,10.6]:divider(x,6.981,15.307)
	for x in [-16.,-11.27,-6.52,-1.8,1.8]:divider(x,-4.519,3.519)
	for x in [-12.1,-9.02,-5.93,-1.8,1.8,9.1,15.1]:divider(x,-15.307,-7.331)
	divider(8.4,-4.519,-1.53)
	divider(8.4,.93,3.519)
	divider(1.8,6.981,8.218)
	divider(1.8,14.08,15.307)
	at(0,0,0)
	# Flush bands run between the wing thresholds, stopping short of
	# door tracks. No stacked flooring at the two intersections.
	for side in [-1,1]:
		for pos in [[-11.36,7.33],[-.46,7.81],[11.166,8.344]]:
			box(1.393*side,.027,pos[0],.112,.006,pos[1],COPPER,TILE)
		for z in [5.25,-5.925]:
			box(0,.027,z+side*(1.34 if z>0 else 1.1),41.14,.006,.138,COPPER if z<0 else PORT,TILE)
			if side<0:box(-14.72,.027,z,1.03,.006,.933,"9ebcb3",TILE)
	# Observation transfer and front reception stay directly accessible.
	box(8.4,2.73,-.3,.17,.47,2.46,paper,CLOTH)
	box(8.4,2.42,-.3,.297,.183,2.694,DEEP,METAL,.012)

func divider(x,a,b):
	at(x,0.,(a+b)*.5,90.)
	panel(0,b-a)

func panel(x,span):
	base(x,SOFFIT*.5,0.,span,SOFFIT,.162,paper,CLOTH,0.)
	for side in [-1,1]:
		box(x,.109,side*.098,span,.17,.034,STEEL,METAL)
		box(x,.912,side*.106,span,.127,.05,"77958d",PLASTIC,.009)

func walls_z(z,a,b,doors,yaw,c=DEEP):
	at(0.,0.,z)
	var start=a
	for door in doors:
		var x=door[0]
		var span=door[1]
		var end=x-span*.5
		panel((start+end)*.5,end-start)
		for s in [-1,1]:
			box(x+s*(span*.5+.067),1.159,0,.156,2.318,.258,c,METAL,.011,0.,true)
		box(x,2.379,0.,span+.459,.174,.293,c,METAL,.012)
		box(x,2.715,0.,span,.501,.162,paper,CLOTH)
		var face=frame
		frame=frame.translated_local(Vector3(x,0.,0.)).rotated_local(Vector3.UP,deg_to_rad(yaw))
		box(0.,2.632,.104,maxf(1.13,door[2].length()*.175+.237),.332,.062,c,PLASTIC,.011)
		# Lettering has its own small, range-limited layer. It must not
		# force a card mesh into the far geometry-only shell.
		layer="text"
		word(door[2],0.,2.629,.149,.026,CREAM,0.)
		layer="walls"
		frame=face
		start=x+span*.5
	panel((start+b)*.5,b-start)

func rooms_and_lights():
	var groups=[
		[-20.61,-15.9,6.9,15.31,"Vệ sinh công cộng"],[-15.9,-11.,6.9,15.31,"Hồ sơ"],[-11.,-1.8,6.9,15.31,"Phòng chờ"],
		[1.8,10.6,6.9,15.31,"Quầy tiếp nhận"],[10.6,20.61,6.9,15.31,"Theo dõi"],
		[-20.61,-16.,-4.6,3.6,"Bác sĩ"],[-16.,-11.27,-4.6,3.6,"Phòng khám 1"],[-11.27,-6.52,-4.6,3.6,"Phòng khám 2"],
		[-6.52,-1.8,-4.6,3.6,"Phòng khám 3"],[1.8,8.4,-4.6,3.6,"Điều dưỡng"],[8.4,20.61,-4.6,3.6,"Điều trị cấp cứu"],
		[-20.61,-12.1,-15.31,-7.25,"Phòng nghỉ"],[-12.1,-9.02,-15.31,-7.25,"Tủ nhân viên"],
		[-9.02,-5.93,-15.31,-7.25,"Tạp vụ"],[-5.93,-1.8,-15.31,-7.25,"Vệ sinh nhân viên"],
		[1.8,9.1,-15.31,-7.25,"Xét nghiệm"],[9.1,15.1,-15.31,-7.25,"Kho vật tư"],[15.1,20.61,-15.31,-7.25,"X-quang"],
		[-20.8,20.8,3.6,6.9,"Hành lang khám"],[-20.8,20.8,-7.25,-4.6,"Hành lang nhân viên"],[-1.8,1.8,-15.5,15.5,"Sảnh chính"]]
	layer="roof"
	for row in groups:
		var size=Vector2(row[1]-row[0],row[3]-row[2])
		var start=Vector2(row[0],row[2])
		rooms.append([Rect2(start,size),0,row[4]])
		# Twin-tube diffusers, longitudinal in the narrow rooms.
		var n=maxi(1,roundi(size.x/5.24))
		var m=maxi(1,roundi(size.y/5.24))
		for i in n:
			for j in m:
				var pt=start+size*Vector2((i+.5)/n,(j+.5)/m)
				lamps_at[0].append(pt)
				at(pt.x,0.,pt.y,90. if size.x<size.y else 0.)
				tag_item("clinic_batten","Đèn tuýp","light",str(row[4],"_",i,"_",j),"twin",SOURCE+"rooms_and_lights",row[4])
				box(0.,2.927,0.,1.417,.082,.426,STEEL,METAL)
				box(0.,2.875,0.,1.312,.054,.334,"f4f1df",CHINA,.009,1.23)
				end_item()
				emitter(0.,2.38,0.,4.5,1.12,1)
	layer="walls"

func build_roofs():
	layer="roof"
	at(0,0,0)
	box(0.,3.018,0.,41.96,.104,31.39,"e0daca",CLOTH)
	# Three construction phases. A lower original west bar, an intake
	# lantern over the new lobby, and a raised emergency addition.
	deck(-21.03,-11.04,3.28,paint,STEEL)
	deck(-11.04,10.58,3.59,"c2b599",COPPER)
	deck(10.58,21.03,4.12,"aa5945",DEEP)
	at(0,0,11.05)
	box(0,4.216,0.,9.67,1.264,9.4,DEEP,RIB)
	for s in [-1,1]:
		box(0.,4.51,s*4.729,9.43,.639,.09,"638486",GLAZE,0.,.14)
		box(s*4.858,4.51,0.,.09,.639,9.29,"608183",GLAZE,0.,.12)
		for i in range(-4,5):
			box(i*1.112,4.53,s*4.801,.093,.716,.088,BONE,METAL)
			box(s*4.922,4.53,i*1.067,.088,.716,.093,BONE,METAL)
	box(0.,4.91,0.,10.254,.193,9.956,BONE,STONE,.018)
	box(0.,5.051,0.,10.417,.094,10.137,COPPER,METAL,.011)
	box(0.,5.121,0.,10.,.047,9.739,spec[12],TAR)
	air_handler(-16.4,3.28,-7.4,90.,2)
	air_handler(-5.21,3.59,-1.33,0.,2)
	air_handler(15.17,4.12,-2.12,-90.,3)
	at(6.82,3.59,-10.32)
	box(0.,.239,0.,2.476,.477,1.715,STEEL,RIB,.014)
	box(0.,.51,0.,2.615,.106,1.86,"9faaa4",METAL,.021)
	for z in [-.59,.59]:box(1.298,.427,z,.11,.227,.18,IRON,METAL)
	# A pair of small flues, a return duct and chases across the roof.
	for r in [[-18.7,3.28,9.69],[-17.42,3.28,9.69],[-6.5,3.59,-12.6],[18.42,4.12,-10.01]]:
		at(r[0],r[1],r[2])
		box(0,.067,0,.97,.138,.95,IRON,METAL)
		box(0,.44,0,.491,.765,.486,STEEL,RIB)
		box(0,.875,0,.614,.123,.61,INK,METAL)
		box(0,.984,0,.746,.117,.737,SILVER,METAL,.013)
	at(14.21,4.12,2.662)
	box(0,.352,0,.938,.528,5.87,"93a098",METAL,.018)
	for j in 4:box(0,.352,-2.581+1.645*j,1.003,.661,.102,STEEL,METAL)
	box(0,.331,2.8,1.113,.695,1.08,STEEL,RIB,.027)

func deck(left,right,y,belt,cap_color):
	var w=right-left
	at((left+right)*.5,0.,0.)
	box(0.,(3.07+y)*.5,0.,w,y-3.07,31.414,belt,BRICK if belt!= "c2b599" else BLOCK)
	box(0.,y-.046,0.,w-.28,.098,31.28,spec[12],TAR)
	for s in [-1,1]:
		box(0.,3.078,15.756*s,w,.16,.398,BONE,STONE)
		box(0.,y+.143,15.566*s,w,.31,.316,belt,BLOCK)
		box(0.,y+.351,15.596*s,w,.116,.553,cap_color,METAL,.013)
		box((w*.5-.139)*s,y+.141,0.,.281,.297,30.84,belt,BLOCK)
		box((w*.5-.143)*s,y+.34,0.,.317,.11,30.841,cap_color,METAL,.009)

func air_handler(x,pad,z,yaw,n):
	at(x,pad,z,yaw)
	var span=1.423*n
	box(0.,.137,0.,span+.246,.274,1.988,IRON,METAL)
	box(0.,.753,0.,span,1.029,1.786,"afafa2",RIB,.023)
	box(0.,1.298,0.,span+.117,.117,1.916,"d1cfbc",METAL,.017)
	for j in n:
		var u=(j-(n-1)*.5)*1.423
		box(u,.742,.906,1.247,.706,.052,IRON,METAL)
		for i in 5:box(u,.46+.14*i,.945,1.194,.052,.099,STEEL,METAL)
		# Square inset with a stepped rotor under a coarse grille.
		box(u,1.366,0.,1.214,.034,1.214,STEEL,METAL)
		box(u,1.396,0.,1.045,.057,1.042,INK,METAL)
		for i in 4:
			var old=frame
			frame=old.translated_local(Vector3(u,1.433,0.)).rotated_local(Vector3.UP,.44+i*PI*.5)
			box(.113,0.,.284,.224,.029,.347,STEEL,METAL)
			frame=old
		box(u,1.454,0.,.313,.055,.308,SILVER,METAL)
		for i in range(-2,3):box(u+.201*i,1.506,0.,.047,.04,1.127,IRON,METAL)

func build_entry():
	at(0.,0.,depth)
	canopy(9.4,4.8,4.2,3.178,DEEP,"CREEK COMMUNITY CLINIC",.059)
	at(width,0.,5.25,90.)
	canopy(8.1,5.25,3.558,3.92,PORT,"EMERGENCY",.089)
	at(0.,0.,-depth,180.)
	layer="roof"
	box(0.,2.888,1.04,4.6,.221,2.075,COPPER,RIB,.012)
	box(0.,2.807,2.074,4.68,.342,.167,DEEP,METAL,.012)
	layer="outside"
	for s in [-1,1]:
		box(1.924*s,2.629,1.,.157,.327,2.014,STEEL,METAL,.012)
		box(1.891*s,1.931,.284,.353,.693,.327,STEEL,METAL,.009)
		box(1.891*s,1.939,.467,.253,.486,.098,BULB,CHINA,.021,1.32)
	box(0.,2.736,.417,2.342,.485,.158,DEEP,METAL,.015)
	layer="text"
	word("SERVICE",0.,2.748,.507,.045,CREAM,.093)
	emitter(0.,2.421,1.09,4.81,1.19,3)
	at(0.,0.,0.)

func canopy(w,d,post,y,c,banner,pixel):
	layer="roof"
	box(0.,y,.5*d,w,.252,d,BONE,STONE,.018)
	box(0.,y+.166,.5*d,w+.128,.097,d+.103,c,RIB,.008)
	box(0.,y+.032,d,w+.172,.993,.317,c,METAL,.014)
	for i in [-1,1]:
		box(.5*w*i,y+.08,d*.5,.21,.793,d,c,METAL,.011)
		box(0.,y+.032+i*.433,d+.168,w+.219,.064,.089,BONE,METAL,.009)
		box(i*post,y-.205,d*.5,.37,.37,d-.06,STEEL,METAL,.009)
		box(i*2.03,y-.16,d*.511,1.796,.095,.629,"f9f1d3",CHINA,.018,1.3)
	word(banner,0.,y+.024,d+.176,pixel,"fff1d2",.51)
	var anchor=2.62 if c==PORT else d-.8
	if c==PORT:
		# The wing cantilevers over the north–south stretcher aisle.
		# Stepped corbels belong to the moving roof, not the footpath.
		for s in [-1,1]:
			for j in 3:
				box(s*post,y-.482+.082*j,anchor+.25+.18*j,.378,.093,.892+.35*j,STEEL,METAL)
	layer="outside"
	for s in [-1,1]:
		var x=s*post
		box(x,y*.5,anchor,.414,y,.474,c,METAL,.021)
		hit(x,.46,anchor,.817,.92,.898)
		hit(x,(y+.92)*.5,anchor,.414,y-.92,.474)
		box(x,.417,anchor,.725,.838,.817,paint,BRICK,.019)
		box(x,.862,anchor,.817,.117,.898,BONE,STONE,.011)
		box(x,y-.518,anchor,.701,.267,.809,BONE,STONE,.014)
		box(x,1.88,anchor+.258,.164,1.53,.067,BONE,METAL)
	emitter(0.,y-.773,d*.61,6.77,2.08,3)

func build_wing():
	layer="outside"
	# Brick buttresses break up the west wing. Slender pale fins identify
	# the waiting bay. The 1980s east addition uses a continuous stripe.
	at(0.,0.,depth)
	for x in [-20.34,-15.92,-11.,-6.122,6.01,10.384,14.348,17.452,20.366]:
		var fin=absf(x)<11.
		var h=3.051 if x<10.5 else 3.91
		box(x,h*.5,.296,.343 if fin else .458,h,.524,BONE if fin else paint,STONE if fin else BRICK,.016)
		box(x,.282,.311,.532,.536,.568,LIME,STONE,.014)
		box(x,h-.191,.321,.548,.138,.615,BONE,STONE,.014)
	box(15.77,2.729,.248,10.503,.211,.194,PORT,METAL,.011)
	for x in [-8.176,-4.388,4.388,8.01]:
		var w=3.82 if x< -6. else 3.336 if x>6. else 2.786
		box(x,.35,.2,w,.394,.188,COPPER,RIB,.008)
		box(x,2.709,.367,w,.151,.598,COPPER,METAL,.008)
	# Small teal beacon above the wall return. A pale four-point flower,
	# like the dogwood on this valley's patient files, ties both entries.
	badge(-11.,1.81,.614)
	badge(10.384,1.81,.614)
	for s in [-1,1]:
		at(s*width,0.,0.,s*90.)
		if s==1:
			box(0.,3.457,.291,31.23,.432,.322,PORT,METAL)
			for y in [3.121,3.786]:box(0.,y,.301,31.292,.114,.359,BONE,STONE)
			for z in [-14.78,-11.229,-1.762,3.12,9.34,15.04]:
				box(z,1.494,.275,.437,3.004,.388,paint,BRICK,.013)
				box(z,.265,.273,.557,.524,.469,LIME,STONE,.014)
			# Paired ambulance lane markers.
			for side in [-1,1]:
				box(-5.25+side*1.76,2.683,.21,.759,.234,.209,PORT,METAL,.014)
				box(-5.25+side*1.76,2.661,.327,.629,.135,.064,BULB,CHINA,.009,1.14)
		else:
			for u in [-15.,-9.125,-3.45,2.512,8.764,15.]:
				box(u,1.482,.262,.54,2.95,.45,paint,BRICK,.011)
				box(u,.283,.261,.633,.56,.616,LIME,STONE,.014)
				box(u,2.782,.264,.683,.141,.597,BONE,STONE,.013)
			for u in [-12.2,-.72,5.25]:
				box(u,2.674,.565,4.477,.181,.911,DEEP,METAL,.012)
				for j in 5:box(u+(j-2)*.84,2.546,.609,.089,.211,.941,COPPER,METAL)
		for u in [-8.412,8.363] if s<0 else [-1.11,11.61]:drain(u)
	at(0.,0.,-depth,180.)
	for u in [-19.33,-10.41,-2.681,3.11,19.9]:drain(u)
	for x in [-18.32,-16.74,-8.37,12.51]:
		box(x,1.433,.309,1.243,1.981,.393,STEEL,RIB,.016)
		box(x,1.444,.534,1.153,1.879,.097,"a3a291",METAL,.016)
		for j in 4:box(x,2.211-.079*j,.589,.875,.046,.026,IRON,METAL)
		box(x-.376,1.354,.601,.096,.262,.07,INK,METAL,.006)
		box(x-.311,1.354,.643,.194,.053,.045,SILVER,METAL)
		box(x,1.731,.594,.327,.22,.029,"dfac46",PACK)
		box(x,.247,.312,.382,.496,.277,STEEL,RIB)
	generator()
	at(0.,0.,0.)

func badge(x,y,z):
	box(x,y,z,1.298,1.298,.199,BONE,STONE,.017)
	box(x,y,z+.115,1.195,1.195,.064,DEEP,METAL,.015)
	for s in [-1,1]:
		box(x+.292*s,y,z+.184,.35,.294,.079,PALE,CHINA,.021)
		box(x,y+.292*s,z+.184,.294,.35,.079,PALE,CHINA,.021)
	box(x,y,z+.229,.251,.251,.065,"f0bd54",CHINA,.021,.381)

func drain(x):
	box(x,1.669,.263,.122,2.864,.153,"8c7661",METAL,.008)
	for y in [.512,2.319]:box(x,y,.244,.193,.088,.236,IRON,METAL)
	box(x,.222,.377,.149,.161,.362,STEEL,METAL,.011)

func generator():
	at(-9.15,0.,-17.121,180.)
	box(0.,.071,0.,4.072,.151,2.712,PAVING,STONE,.018)
	base(0.,.947,0.,3.511,1.604,1.767,"6a7360",RIB)
	box(0.,1.774,0.,3.669,.148,1.921,"8b9281",METAL,.021)
	box(0.,.312,0.,3.58,.205,1.86,IRON,METAL)
	box(-.912,1.066,.914,1.408,1.132,.092,INK,METAL)
	for i in 7:box(-.912,.618+.151*i,1.,1.423,.08,.162,STEEL,METAL)
	for u in [.259,1.108]:
		box(u,1.066,.934,.78,1.165,.126,"889781",METAL,.017)
		box(u+.254,1.112,1.042,.081,.221,.098,INK,PLASTIC,.009)
	box(1.097,1.464,1.024,.396,.181,.042,"e0c98a",PACK)
	for s in [-1,1]:
		box(s*1.819,1.02,0.,.179,1.218,1.241,STEEL,RIB)
		for i in 5:box(s*1.929,.632+.191*i,0.,.092,.089,1.061,INK,METAL)
	box(-1.271,2.082,-.466,.294,.574,.284,IRON,METAL,.009)
	box(-1.271,2.389,-.466,.414,.109,.428,STEEL,METAL,.016)
	box(.903,1.022,-1.242,.419,.26,.897,STEEL,RIB)

func age_lot():
	# Leave all three entries open. Evacuation diverted patients from
	# registration to the ambulance bay. The public desk still has tags.
	layer="wear"
	at(-8.29,0.,depth+.333)
	for j in 3:box(0.,.923+.424*j,0.,3.936,.256,.135,CEDAR if j==1 else HONEY,WOOD,.011)
	at(-width,0.,-.72,-90.)
	for i in 3:box(.0,1.354+.339*i,.318,4.261,.224,.149,WALNUT,WOOD,.013)
	layer="greenery"
	at(-18.46,0.,depth+.541)
	for i in 11:
		var h=.421+.313*sin(i*.742)
		box(-1.453+i*.284,h*.5,.139*cos(i),.36,h,.454,"557043" if i%3 else "829556",CLOTH)
	layer="story"
	at(2.86,0.,depth+.83,0.)
	box(0.,.981,0.,1.754,1.177,.128,WALNUT,WOOD,.013)
	for s in [-1,1]:
		box(.611*s,.251,0.,.123,.527,.112,CEDAR,WOOD)
		box(.611*s,.048,0.,.152,.096,.772,OAK,WOOD)
	box(0.,.968,.084,1.623,1.054,.061,"ddcfa4",PACK)
	word("RELIEF",0.,1.198,.126,.037,PORT,.0)
	word("EXIT",-.28,.799,.128,.029,DEEP,.0)
	box(.444,.792,.129,.455,.075,.023,PORT,PACK)
	for s in [-1,1]:
		for j in 3:box(.611-.051*j,.792+s*(j+1)*.049,.129,.084,.061,.026,PORT,PACK)
	at(0.,0.,0.)

func wayfinding():
	# The dogwood from both entry pylons reappears in coloured terrazzo.
	# Even when a lintel dissolves for Jade the threshold stays readable.
	at(0.,0.,0.)
	for p in [[14.6,5.25,PORT],[14.6,-5.925,PORT],[5.1,4.66,DEEP],[15.6,7.49,COPPER],
			[5.45,-7.96,DEEP],[17.95,-7.96,"455b76"]]:
		var x=p[0]
		var z=p[1]
		box(x,.028,z,1.01,.008,.93,p[2],TILE)
		box(x,.036,z,.197,.008,.617,CREAM,TILE)
		for s in [-1,1]:box(x+.215*s,.036,z,.228,.008,.197,CREAM,TILE)
	# Side markings along the gurney route lead from the ambulance door
	# to the red treatment bay, leaving the main hall unobstructed.
	for j in 3:
		for s in [-1,1]:box(16.13+j*1.638,.029,5.25+.413*s,1.193,.01,.096,PORT,TILE)
	# A painted exit panel on the inner lintel, with inset corner markers
	# that still catch skylight after the rest of the clinic loses power.
	at(0.,0.,-depth)
	box(0.,2.693,.237,1.532,.428,.096,CREAM,METAL,.012)
	box(0.,2.693,.296,1.433,.344,.032,"1f4e45",PLASTIC)
	word("EXIT",0.,2.691,.321,.041,"fffada",.59)
	for s in [-1,1]:
		box(1.199*s,.438,.213,.144,.816,.035,DEEP,METAL)
		for j in 2:box(1.199*s,.226+.193*j,.237,.139,.073,.024,"ffe395",PLASTIC)
	at(0.,0.,0.)

func fit():
	fitted=true
	layer="decor"
	wayfinding()
	Rooms.new().furnish(self)
	at(0.,0.,0.)

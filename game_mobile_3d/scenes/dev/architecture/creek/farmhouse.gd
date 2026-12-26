extends "res://scenes/dev/architecture/creek/residential.gd"
# The Holloways share the county's two-storey stair core, with a service ell.
const FILE="farmhouse.gd::"
const yaw_stops=[0.,93.,-14.,115.,0.,117.,88.,-87.]
func build(_index:int):
	super.build(2)
	name="Holloway House"
	cover.footprint=Rect2(-5.61,-5.68,11.22,14.02)
	param("farmstead",true)
	stops[0]=["Hiên",0.,9.11]
	stops[7]=["Buồng gác",2.94,2.44,H]
	for room_row in rooms:
		if room_row[2]=="Thiên văn":room_row[2]="Phòng khách trọ"
		if room_row[2]=="Thư phòng":room_row[2]="Phòng tắm trên"
	shots[0]=["Hiên nhà",10.37,1.68,20.63,0,3.151,3.38]
	shots[6]=["Tắm trên",3.226,4.78,-4.416,4.093,4.16,-1.893]
	shots[7]=["Phòng khách trọ",2.974,4.86,4.633,4.193,4.102,1.36]
	shots.append_array([["Hiên võng",1.227,1.343,7.796,3.681,1.121,6.974],
		["Bếp mùa đông",-2.29,1.491,3.866,-4.964,1.031,2.238],
		["Gian sau",.04,1.609,-5.996,-1.62,1.033,-7.825],
		["Tủ đồ khô",-.541,1.478,-7.41,1.99,1.14,-7.654],
		["Vườn bếp",-11.425,1.32,2.316,-7.907,.51,-2.41],
		["Cửa sau",-6.131,1.79,-16.977,0,2.64,-5.13],
		["Bàn ăn",1.72,1.614,4.895,4.,1.04,1.99],
		["Giặt đồ",-2.065,1.56,-4.797,-4.037,.928,-1.72],
		["Lối vào",.168,1.526,11.29,0,1.509,5.36]])

func envelope(front:Array,rear:Array,left:Array,right:Array)->void:
	paint="eee1bb"
	accent="275445"
	paper="f4e2bc"
	if floor_y==0:
		rear[1]=[0.,1.632]
		front[0]=[-3.276,1.457,1.372]
	left[1][0]=4.012
	super.envelope(front,rear,left,right)

func planting(f,stage:int)->void:
	for side in [-1,1]:
		for j in 8:
			f.shrub(Vector3(side*(2.125+j*.49),.014,8.612+.109*sin(j)),.514+.103*sin(7*j),j%2==0)
			if stage:f.shrub(Vector3(side*(1.1+j*.69),.014,9.192+.286*sin(j)),.542,true)

func front_porch():
	layer="walls"
	at(0,0,0)
	box(0,-.089,6.992,11.47,.205,2.652,"976442",WOOD)
	for s in [-1.,1.]:
		for x in [1.45,5.43]:
			base(x*s,1.359,8.008,.28,2.71,.281,trim,WOOD)
			box(x*s,.244,8.008,.389,.47,.39,"98917d",STONE)
			box(x*s,2.502,8.008,.44,.171,.445,trim,WOOD)
		for y in [.229,.935]:box(s*3.44,y,8.008,3.708,.116,.134,trim,WOOD)
		for j in 11:box(s*(1.79+j*.33),.569,8.008,.088,.65,.093,trim,WOOD)
		box(s*5.43,2.647,6.905,.232,.251,2.353,trim,WOOD)
	box(0,2.666,8.008,11.26,.251,.314,trim,WOOD)
	layer="roof"
	for j in 6:box(0,3.134-.065*j,5.929+.46*j,11.696,.229,.46,"435052",METAL)
	box(0,2.707,8.421,11.792,.171,.149,trim,WOOD)
	# The hanger belongs to the porch, even with the top sheets removed.
	layer="outside"
	for j in [-1.,1.]:
		box(3.41+j*1.11,2.664,6.794,.157,.199,2.114,trim,WOOD)
		box(3.41+j*.902,2.64575,6.851,.036,.2355,.04,IRON,METAL)
	box(3.41,2.864,6.851,2.389,.201,.16,HONEY,WOOD)
	layer="roof"
	box(0,2.856,7.239,.41,.219,.397,BULB,CHINA,.026,1.22)
	emitter(0,2.364,7.246,4.77,1.42,3)
	layer="outside"
	at(3.41,0,6.851)
	tag_item("swing","Ghế đu hiên","living","east","oak",FILE+"front_porch")
	hit(0,.661,0,2.034,1.229,.756)
	box(0,.516,0,2.114,.177,.741,CEDAR,WOOD)
	for j in 4:box(0,.73+j*.155,-.312,2.045,.126,.093,HONEY,WOOD)
	for s in [-1,1]:
		box(.902*s,1.523,0,.059,2.01,.071,IRON,METAL)
		box(.888*s,.838,-.366,.093,.677,.076,CEDAR,WOOD)
		box(.947*s,.847,0,.153,.11,.75,HONEY,WOOD)
	box(0,.643,.06,1.715,.139,.53,MOSS,CLOTH,.05)
	end_item()
	at(-4.994,0,1.98,-90)
	tag_item("hearth","Lò sưởi gạch","living","parlor","coal",FILE+"front_porch")
	base(0,.626,0,1.783,1.243,.675,"995241",BRICK)
	box(0,.551,-.351,1.097,.873,.056,"29201c",METAL)
	box(0,1.264,-.035,2.055,.161,.751,WALNUT,WOOD,.019)
	for j in 3:box(0,.141+.134*j,-.445,.826-j*.13,.126,.158,CEDAR,WOOD)
	end_item()
	# Outside stack on the west gable. Break with the eave for roof cutaway.
	at(-5.961,0,1.98)
	base(0,1.546,0,.731,3.091,1.045,"9c503d",BRICK)
	layer="up"
	box(0,4.705,0,.731,3.228,1.045,"9c503d",BRICK)
	layer="roof"
	box(0,7.898,0,.731,3.158,1.045,"9c503d",BRICK)
	box(0,9.534,0,.932,.181,1.26,"aaaa92",STONE)
	box(0,9.726,0,.472,.214,.581,IRON,METAL)
	service()

func service():
	layer="walls"
	at(0,0,-7.397)
	box(0,-.036,0,4.797,.084,3.49,HONEY,WOOD)
	for s in [-1.,1.]:
		base(2.301*s,1.449,0,.232,2.898,3.442,paint,WOOD)
		base(1.609*s,1.415,-1.668,1.581,2.83,.249,paint,WOOD)
		box(.815*s,1.174,-1.67,.158,2.357,.319,trim,WOOD)
	box(0,2.59,-1.67,1.677,.481,.261,accent,WOOD)
	at(.814,0,-9.193,90)
	base(.708,1.161,0,1.411,2.312,.074,accent,WOOD)
	box(.705,1.521,.054,1.221,1.363,.051,trim,369*32+METAL)
	at(0,0,-7.398)
	layer="roof"
	for i in 7:
		var z:=1.485-i*.555
		var y:=3.18-.063*i
		box(0,y,z,5.065,.194,.555,"3c4c4f",METAL)
		var rise:=y-.097-2.898
		if rise>0.:
			for s in [-1.,1.]:
				box(2.301*s,2.898+.5*rise,z,.232,rise,.555,paint,WOOD)
	box(0,2.819,0,.261,.169,.314,BULB,CHINA,.025,.914)
	emitter(0,2.627,0,3.54,1.12,1)
	layer="decor"
	rooms.append([Rect2(-2.319,-9.166,4.62,3.622),0,"Phòng thay đồ"])
	at(-1.834,0,-7.435,90)
	tag_item("bootrack","Bốt và áo lao động","utility","boots","pine",FILE+"service")
	base(0,.318,-.195,1.948,.636,.257,CEDAR,WOOD)
	box(0,1.73,-.263,1.966,.151,.179,HONEY,WOOD)
	for x in [-.43,.32]:
		sculpt(Form.COAT,x,1.21,-.091,.686,1.037,.19,DENIM if x<0 else MOSS,print_face(95,CLOTH,Faces.PAIR))
		for s in [-1,1]:boot(x+.109*s,0,.179,.174,.431,.387,WARD_BOOT)
	end_item()
	at(1.924,0,-7.647,-90)
	tag_item("preserves","Kệ rau củ đóng lọ","kitchen","pantry","pickles",FILE+"service")
	hit(0,.915,0,1.712,1.831,.462)
	for s in [-1,1]:box(s*.811,.919,0,.104,1.838,.446,CEDAR,WOOD)
	for j in 5:
		box(0,.113+j*.431,0,1.529,.077,.438,HONEY,WOOD)
		if j<4:box(0,.325+j*.431,0,1.47,.351,.347,MOSS,368*32+WOOD)
	end_item()
const WARD_BOOT="543426"

func lounge_axis()->float:return -3.022
func porch_surface(z:float,y:float)->float:return .0135 if z<8.13 else y
func supply_x()->float:return -4.45

func upper_east():
	var start=furniture_rows.size()
	furnishing_slot="loft"
	at(3.89,H,-2.757)
	box(0,.005,0,2.84,.018,5.335,"bfb9a5",TILE)
	at(3.888,H,-1.234,180)
	washroom(true)
	at(4.86,H,-3.244,-90)
	tub()
	for i in range(start,furniture_rows.size()):furniture_rows[i].slot="up-"+str(furniture_rows[i].slot)
	furnishing_slot="guest"
	at(4.184,H,1.434)
	bed(MOSS,1.344)
	at(2.994,H,.721)
	chest(.779,2)
	lamp(.691)
	at(4.868,H,4.34,-90)
	wardrobe()

func observe(loc:Vector3,follow:bool,force:bool,inspect_lower:bool,dist:float,close:bool,eye:Vector3)->void:
	var f=to_local(loc)
	var back=absf(f.x)<2.54 and f.z< -5.4 and f.z> -9.48
	super.observe(loc,follow,force or (follow and back),inspect_lower or (follow and back),dist,close,eye)
	if back and follow and not low:
		low=true
		set_process(true)

func illumination(x:float,z:float,level:int)->Color:
	if not level and absf(x)<2.27 and z< -5.46 and z> -9.086:
		return Color(.29,.246+.528*exp(-.68*Vector2(x,z+7.39).length_squared()),0.,1.)
	return super.illumination(x,z,level)

func garden():
	layer="walls"
	at(0,0,0)
	for s in [-1,1]:
		hit(3.44*s,.48,8.012,4.21,.96,.23)
		hit(5.41*s,1.22,8.008,.305,2.46,.31)
		hit(1.45*s,1.22,8.008,.305,2.46,.31)

func mementos():
	layer="decor"
	at(-1.84,1.659,.1225)
	box(0,0,0,.669,.54,.083,WALNUT,WOOD)
	box(0,0,.056,.599,.46,.03,LINEN,366*32+CLOTH)
	at(4.9625,1.724,-.951,-90)
	box(0,0,-.345,.719,.866,.054,LINEN,347*32+CLOTH)
	at(-4.977,1.28,-.431,90)
	box(0,0,-.332,.33,.461,.051,LINEN,367*32+CLOTH)
	layer="wear"
	at(3.31,1.53,5.782)
	frame=frame.rotated_local(Vector3.BACK,.188)
	box(0,0,0,2.429,.239,.071,HONEY,WOOD)
	layer="story"
	at(-2.613,0,7.036)
	box(0,.269,0,.912,.541,.422,"773427",CLOTH,.057)
	box(0,.578,0,.354,.094,.074,IRON,METAL)

func yards():
	layer="yard"
	at(-9.,0,-1.)
	for j in 4:
		box(0,-.018,-j*1.309,5.757,.125,1.115,"644027",STONE)
		for k in 9:
			box((k-4)*.578,.151,-j*1.309,.503,.213,.461,MOSS,370*32+CLOTH)
			box((k-4)*.578,.293,-j*1.309,.309,.126,.318,["dd7638","aaba56","718642","b74325"][j],CLOTH)
	at(0,-.096,-14.)
	for s in [-1,1]:base(3.84*s,1.132,0,.109,2.264,.122,HONEY,WOOD)
	box(0,2.153,0,7.715,.024,.024,IRON,METAL)
	for j in 5:box(-2.91+j*1.239,1.62,0,1.004,1.087,.042,[LINEN,RED,BOARD_C,DENIM,LINEN][j],CLOTH)
const BOARD_C="c6b494"

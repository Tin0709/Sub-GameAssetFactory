extends RefCounted
## Sycamore Valley • the 1996 night desk overlooking the generator floor.
## The instrument prints are pictorial, fictional and deliberately static.
const Staff=preload("staff_props.gd")
const SRC="../../world/station_control.gd::"
const TEAL="436e70"
const JADE="6b9083"
const ENAMEL="d8d5b9"
const STEEL="9ba8a1"
const INK="25363d"
const CAST="354c51"
const BAKELITE="342c28"
const AMBER="dea132"
const LIGHTS=["eea832","9ebf6f","c24d35"]
const FLOOR=6.
const RAIL=9.312

# Two open kneehole desks. Clear space along z=11.6 and a 2.4m central
# walkway allow the camera to advance right up to the gallery windows.
static func fit(k):
	var old=k.frame
	var prior=k.furnishing_slot
	for side in [-1,1]:
		var unit=1 if side<0 else 2
		var x=side*3.65
		k.at(x,FLOOR,RAIL)
		_desk(k,unit)
		k.at(x,FLOOR+.842,RAIL)
		_comms(k,unit)
		k.at(x-1.595,FLOOR,10.359,7.*side)
		_seat(k,unit,"watch")
		k.at(x+.244,FLOOR,10.358,-11.*side)
		_seat(k,unit,"log")
		k.at(4.61*side,FLOOR,14.093,180.)
		_gallery(k,unit)
		k.at(2.202*side,FLOOR,14.09,180.)
		k.furnishing_slot="turbine_log_%d"%unit
		k.cabinet(0,0)
	k.at(0,FLOOR,14.6,180.)
	Staff.rota(k)
	k.tag_item("sv_wall_clock","Đồng hồ giao ca","decor","gallery","cream",SRC+"fit")
	k.frame=k.frame.translated_local(Vector3(0,2.643,.066)).rotated_local(Vector3.RIGHT,PI*.5)
	k.sculpt(k.Form.ROLL,0,0,0,.513,.128,.513,BAKELITE,k.print_face(5,k.PLASTIC,10))
	k.end_item()
	k.frame=old
	k.furnishing_slot=prior

static func _desk(k,unit):
	var tint=TEAL if unit==1 else JADE
	var name="TG-%02d"%unit
	k.tag_item("sv_console","Bàn trực tổ máy","office",name,tint,SRC+"_desk","Phòng điều khiển")
	k.hit(0,.422,0,4.887,.844,1.11)
	k.part_name="Khung bàn"
	k.box(0,.456,-.435,4.802,.612,.139,CAST,k.METAL)
	k.box(0,.721,.023,4.786,.132,1.002,CAST,k.METAL)
	for x in [-2.197,-.821,1.019,2.197]:
		k.box(x,.069,-.046,.389,.138,.81,INK,k.METAL)
		k.box(x,.407,-.017,.466,.583,.881,tint,k.METAL,.031)
		k.box(x,.287,.43,.362,.211,.022,CAST,k.print_face(22,k.METAL,9))
		k.box(x,.543,.435,.393,.158,.041,STEEL,k.METAL)
		k.box(x,.569,.473,.211,.039,.062,INK,k.PLASTIC)
	k.box(0,.796,0,4.887,.092,1.11,ENAMEL,k.PLASTIC,.036)
	k.box(0,.764,.555,4.767,.038,.023,"886344",k.WOOD)
	var desk=k.frame
	# Sloped castings are real angled sections, keeping foreground knobs
	# low enough that the machines are visible behind the operator's hands.
	for side in [-1,1]:
		k.part_name="Đồng hồ kim"
		var cx=1.629*side
		k.box(cx,1.046,-.373,1.573,.449,.337,tint,k.METAL,.034)
		k.frame=desk.translated_local(Vector3(cx,1.077,-.219)).rotated_local(Vector3.RIGHT,-.339)
		k.box(0,0,0,1.531,.466,.171,CAST,k.METAL,.032)
		k.box(-.545,0,.094,.39,.366,.032,STEEL,k.print_face(18,k.METAL,9))
		k.box(-.02,0,.094,.602,.38,.037,STEEL,k.print_face(21,k.METAL,9))
		k.box(.526,0,.094,.405,.288,.036,STEEL,k.print_face(16 if unit==1 else 17,k.METAL,9))
		k.part_name="Cần gạt và đèn báo"
		k.frame=desk.translated_local(Vector3(cx,.885,.057)).rotated_local(Vector3.RIGHT,.167)
		k.box(0,0,0,1.511,.105,.467,tint,k.METAL,.028)
		for j in 3:
			var x=-.57+.191*j
			k.box(x,.061,-.046,.144,.026,.28,INK,k.PLASTIC)
			k.box(x,.086,-.108,.088,.032,.086,LIGHTS[(unit+j)%3],k.CHINA,0.,.49 if j==unit else .08)
			k.box(x,.121,.024,.074,.095,.063,ENAMEL,k.PLASTIC)
		k.box(.074,.057,0,.272,.021,.293,CAST,k.print_face(21,k.METAL,10))
		for x in [.364,.568]:
			k.sculpt(k.Form.ROLL,x,.074,0,.175,.059,.177,ENAMEL,k.METAL)
			k.sculpt(k.Form.ROLL,x,.126,0,.132,.079,.132,BAKELITE,k.PLASTIC)
			k.box(x,.168,.031,.017,.013,.054,k.MILK,k.PLASTIC)
		k.frame=desk
	k.end_item()

static func _comms(k,unit):
	var slot="TG-%02d"%unit
	var base=k.frame
	k.tag_item("sv_terminal","Màn hình CRT trực ca","office",slot,"cream",SRC+"_comms","Phòng điều khiển")
	# Same shell, keyboard and green phosphor display as the town offices.
	k.frame=base.translated_local(Vector3(-.089,0,-.018))
	k.computer_parts(1,false)
	k.end_item()
	if unit==1:
		k.frame=base.translated_local(Vector3(-.618,0,-.047)).rotated_local(Vector3.UP,.229)
		k.tag_item("sv_phone","Điện thoại bàn điều độ","office",slot,"red",SRC+"_comms","Phòng điều khiển")
		k.land_set(.304,"a74934",BAKELITE,true)
		k.end_item()
		k.frame=base.translated_local(Vector3(.586,0,-.343)).rotated_local(Vector3.UP,-.211)
		_radio(k)
	else:
		k.frame=base.translated_local(Vector3(.529,0,-.234))
		k.tag_item("sv_archive","Sổ bảo trì đóng gáy","office",slot,"blue",SRC+"_comms","Phòng điều khiển")
		k.box(0,.028,0,.485,.056,.343,CAST,k.PLASTIC)
		k.box(0,.192,0,.453,.31,.31,ENAMEL,k.print_face(10,k.PACK,9))
		k.end_item()
		k.frame=base.translated_local(Vector3(-.642,0,-.388)).rotated_local(Vector3.UP,.261)
		k.tag_item("sv_snapshot","Ảnh lưu niệm của gia đình","decor",slot,"valley",SRC+"_comms","Phòng điều khiển")
		k.box(0,.033,0,.308,.066,.125,BAKELITE,k.WOOD)
		k.box(0,.144,0,.322,.195,.056,k.HONEY,k.WOOD)
		k.box(0,.144,.029,.275,.156,.002,"ffffff",k.SCENERY)
		k.end_item()
	k.frame=base.translated_local(Vector3(-.621,0,.348)).rotated_local(Vector3.UP,-.137*unit)
	k.tag_item("sv_watch_notes","Sổ trực và bút chì","office",slot,"cream",SRC+"_comms","Phòng điều khiển")
	k.box(0,.017,0,.371,.034,.304,CAST if unit==1 else k.WINE,k.CLOTH)
	k.box(.012,.046,0,.348,.029,.279,k.MILK,k.print_face(13,k.PACK,10))
	k.box(-.107,.069,.019,.018,.017,.219,AMBER,k.WOOD)
	k.box(-.107,.069,.135,.019,.018,.029,k.WINE,k.PLASTIC)
	k.end_item()
	k.frame=base.translated_local(Vector3(1.888,0,.433))
	k.furnishing_slot="galley_"+slot
	k.mug(0,0,0,k.WINE if unit==1 else TEAL)
	k.frame=base

static func _radio(k):
	k.tag_item("sv_radio","Máy vô tuyến điều độ","utility","daylight","tan",SRC+"_radio","Phòng điều khiển")
	k.box(0,.14,0,.408,.28,.191,CAST,k.METAL,.033)
	k.box(.003,.137,.104,.362,.211,.032,BAKELITE,k.PLASTIC)
	k.box(-.077,.141,.123,.172,.151,.022,CAST,k.print_face(22,k.METAL,9))
	k.box(.092,.191,.128,.132,.058,.019,AMBER,k.GLAZE,0.,.29)
	k.box(.104,.191,.14,.009,.047,.009,k.WINE,k.PLASTIC)
	for x in [.055,.132]:k.box(x,.103,.147,.055,.065,.068,STEEL,k.METAL)
	k.box(-.121,.474,-.053,.017,.399,.017,STEEL,k.METAL)
	k.box(-.121,.681,-.053,.031,.044,.031,INK,k.PLASTIC)
	k.end_item()

static func _seat(k,unit,role):
	var upholstery="85503c" if unit==1 else "48716f"
	k.tag_item("sv_operator_seat","Ghế xoay phòng điều khiển","office","%d_%s"%[unit,role],upholstery,SRC+"_seat","Phòng điều khiển")
	k.hit(0,.562,0,.672,1.124,.638)
	k.sculpt(k.Form.ROLL,0,.263,0,.124,.369,.126,STEEL,k.METAL)
	var center=k.frame
	for n in 2:
		k.frame=center.rotated_local(Vector3.UP,PI*(.25+.5*n))
		k.box(0,.131,0,.082,.071,.75,CAST,k.METAL)
		for s in [-1,1]:k.box(0,.056,.323*s,.095,.112,.098,INK,k.PLASTIC,.033)
	k.frame=center
	k.box(0,.427,0,.47,.113,.464,INK,k.METAL)
	k.box(0,.519,0,.601,.124,.553,upholstery,k.CLOTH,.048)
	k.box(0,.717,.294,.137,.623,.076,STEEL,k.METAL)
	k.box(0,.908,.246,.553,.417,.124,upholstery,k.CLOTH,.051)
	for s in [-1,1]:
		k.box(.294*s,.607,.024,.055,.303,.081,CAST,k.METAL)
		k.box(.294*s,.766,0,.083,.074,.396,BAKELITE,k.PLASTIC,.029)
	k.end_item()

static func _gallery(k,unit):
	# Full-depth relay cupboards retained after a later terminal refit.
	# The two generations share the same panel pitch, with different hoods.
	var tint=TEAL if unit==1 else JADE
	k.tag_item("sv_panel_wall","Dãy tủ đồng hồ ca trực","utility","TG-%02d"%unit,tint,SRC+"_gallery","Phòng điều khiển")
	k.hit(0,1.184,0,3.572,2.368,.949)
	k.box(0,.063,0,3.433,.126,.713,INK,k.METAL)
	k.box(0,1.209,-.112,3.521,2.206,.608,tint,k.METAL,.033)
	k.box(0,2.343,-.023,3.617,.124,.813,CAST,k.METAL,.031)
	k.box(0,2.275,.309,3.272,.033,.131,k.BULB,k.CHINA,0.,.324)
	k.box(0,.736,.321,3.557,.099,.347,CAST,k.METAL)
	k.box(0,.791,.361,3.539,.056,.293,ENAMEL,k.PLASTIC)
	for i in 3:
		var x=(i-1)*1.158
		k.part_name="Ngăn %d"%(i+1)
		k.box(x,.398,.211,1.138,.561,.079,tint,k.METAL)
		k.box(x,.382,.261,.766,.331,.031,CAST,k.print_face(22,k.METAL,9))
		k.box(x,1.523,.203,1.113,1.389,.061,CAST,k.METAL)
		k.box(x,2.026,.252,.971,.269,.079,tint,k.METAL)
		for j in 4:
			k.box(x-.347+.23*j,2.038,.298,.172,.106,.032,LIGHTS[(j+unit+i)%3],k.CHINA,0.,.32 if j==i else .023)
		if i==1:
			k.box(x,1.513,.247,.681,.621,.069,STEEL,k.print_face(18,k.METAL,9))
			k.box(x,1.016,.26,.478,.312,.087,CAST,k.print_face(15+unit,k.METAL,9))
		else:
			k.box(x,1.54,.251,.921,.653,.072,STEEL,k.print_face(21,k.METAL,9))
			for j in 3:
				k.box(x+(j-1)*.304,1.016,.263,.251,.203,.078,"708680",k.print_face(21,k.METAL,9))
	k.end_item()

# Called by the host in age_lot(), separate from deferred furniture and
# its inspector records. Do not bake the interruption into the 1996 desk.
static func story(k):
	var old=k.frame
	k.at(0,FLOOR,14.6,180.)
	k.box(-.721,1.42,.184,1.224,.73,.016,k.PAPERWHITE,k.PACK)
	k.word("SHELTER",-.72,1.597,.199,.023,k.WINE,0.)
	k.word("CHURCH",-.72,1.362,.199,.024,CAST,0.)
	k.box(-.702,1.764,.201,.133,.034,.014,AMBER,k.PACK)
	k.at(3.65,FLOOR+.842,RAIL)
	k.box(-.68,.045,-.091,.112,.09,.22,"8b5344",k.WOOD)
	k.box(-.68,.133,-.091,.091,.109,.204,k.PAPERWHITE,k.CLOTH)
	for i in 3:
		k.at(1.51+.429*i,FLOOR+.007,10.77+.209*sin(3.*i),-19.+31.*i)
		k.box(0,0,0,.299,.012,.364,k.LINEN,k.print_face(13,k.PACK,10))
	k.frame=old

static func shots():
	return [
		["Bàn trực",-5.92,7.66,11.568,-2.19,7.21,9.13],
		["Ca đêm",2.291,7.434,10.643,3.508,7.172,9.13],
		["Bảng đồng hồ",5.967,7.59,11.167,.54,7.38,14.211],
		["Từ phòng điều khiển",0.,7.52,10.451,.1,5.12,-1.07]]

static func walk_routes():
	return [
		[Vector2(-6.925,11.6),Vector2(6.925,11.6)],
		[Vector2(0,14.),Vector2(0,9.1)],
		[Vector2(4.998,11.6),Vector2(4.998,10.39)],
		[Vector2(-4.552,11.6),Vector2(-4.552,13.024),Vector2(4.552,13.024)]]

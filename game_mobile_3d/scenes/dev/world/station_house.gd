extends "homestead.gd"
## Sycamore Valley • Shift House. A 1958 red-brick office block with a
## high north-light dining room and a straight through route to the yard.
const Staff=preload("staff_props.gd")
const Med=preload("medical_kit.gd")
const SOURCE="../../world/station_house.gd::"
const PETROL="214e52"
const COLLAR="396464"
const CAP="ddd2b6"
const CORNICE="b9ac96"
const OCHRE="d3a046"
const PAVING="9c9788"
const DECK=.024

func build_lot(id:String,defer_fit:=false):
	super.build_lot(id,defer_fit)
	stops=[["Sảnh vào ca",0.,11.5],["Quầy tiếp đón",0.,5.4],["Họp giao ca",-11.42,3.29],
		["Quản đốc",-6.52,4.01],["Nhà ăn ca",9.46,5.88],["Tủ đồ",-5.2,-4.52],
		["Phòng tắm",-12.64,-5.14],["Sơ cứu",10.37,-4.56],["Hồ sơ",3.96,-7.69],
		["Cửa ra xưởng",0.,-11.18]]
	yaw_stops=[0.,66.,13.,0.,-72.,84.,0.,-118.,25.,180.]
	shots=[["Shift House",21.,7.1,29.,1.,2.6,4.3],["Mặt sân ca",-26.,6.,-19.,-2.,1.87,0.],
		["Giờ vào ca",.46,1.58,8.37,-2.29,1.25,5.19],["Họp ca",-10.49,1.74,2.37,-14.12,1.16,7.21],
		["Quản đốc",-4.57,1.57,2.12,-7.32,1.13,7.73],["Nhà ăn",4.96,1.67,8.81,12.72,1.65,4.68],
		["Ánh sáng trần",14.89,1.42,3.48,5.62,3.9,8.67],["Bếp ca",8.96,1.67,5.32,6.61,1.16,2.03],
		["Tủ đồ",-5.28,1.66,-2.18,-7.1,1.17,-8.27],["Buồng tắm",-12.68,1.62,-2.47,-14.32,1.12,-8.48],
		["Sơ cứu",9.27,1.52,-2.51,13.23,1.38,-7.84],["Lưu trữ",2.18,1.61,-6.42,6.52,1.06,-9.14],
		["Mái nhà ăn",19.,12.,-9.,6.52,4.,5.8]]

func build_plan():
	# The shell and its loading edges extend beyond the cottage contact grid.
	joint_span=36
	joint_origin=Vector3(18,1,17)
	trim=CAP
	accent=PETROL
	paper="e5ddc6"
	layer="walls"
	at(0,0,0)
	box(0,-.173,0,32.39,.30,20.39,"827c72",BLOCK)
	box(0,-.017,0,31.78,.072,19.78,"c6c0ab",TILE)
	for s in [-1,1]:
		for t in [-1,1]:box(16.*s,1.5,10.*t,.381,3.,.381,CORNICE,STONE,.011)
	_elevation(0.,10.,0.,16.,[[-12.68,4.28,.976],[-6.51,4.12,.976],[-2.26,1.16,.52],[0.,2.5],[2.26,1.16,.52],[5.58,2.905,.722],[9.74,3.43,.722],[13.75,3.062,.722]])
	_elevation(0.,-10.,180.,16.,[[-13.78,2.97,1.675],[-9.91,2.77,1.675],[-4.531,2.98,1.836],[0.,2.30],[4.355,3.344,1.882],[8.49,3.196,1.882],[13.55,2.989,1.982]])
	_elevation(-16.,0.,-90.,10.,[[-7.36,3.416,1.941],[-3.074,1.891,1.941],[0.,2.08],[3.744,2.789,1.07],[7.608,2.967,1.07]])
	_elevation(16.,0.,90.,10.,[[-7.713,3.114,.722],[-3.721,3.044,.722],[.0,1.777,1.1],[3.676,2.568,1.477],[7.759,2.941,1.477]])
	# A two-metre spine separates the day rooms from dirty work clothes.
	# Through-hall x=0, cross-hall z=0. Every doorway is approached head-on.
	wall_run(-9.629,1.45,0.,12.258,[-3.051,3.109])
	wall_run(9.629,1.45,0.,12.258,[1.041])
	for x in [-9.5,-3.42,3.42]:partition(x,5.653,90.,8.244)
	wall_run(-8.8,-1.45,0.,13.916,[3.6])
	wall_run(8.8,-1.45,0.,13.916,[-5.68,-2.84,1.57])
	partition(-1.76,-5.653,90.,8.244)
	partition(-11.56,-5.653,90.,8.244,-.513)
	partition(1.76,-5.653,90.,8.244,2.037)
	partition(7.4,-5.653,90.,8.244)
	partition(4.58,-5.62,0.,5.478)
	partition(4.58,-3.535,90.,4.008)
	# Height of finished floor is identical throughout. Edge keys keep the
	# vestibule tile legible when standing in the cross passage.
	at(0,0,0)
	box(0,.019,0,31.63,.01,2.654,"b6ac98",TILE)
	for s in [-1,1]:
		box(s*1.137,.021,5.62,.152,.006,8.54,PETROL,TILE)
		box(s*1.137,.021,-5.62,.152,.006,8.54,PETROL,TILE)
		box(s*8.53,.026,1.089,14.32,.006,.144,PETROL,TILE)
		box(s*8.53,.026,-1.089,14.32,.006,.144,PETROL,TILE)
	box(9.58,.019,5.633,12.129,.01,8.19,"bcaa8c",TILE)
	box(-8.811,.019,-5.633,13.82,.01,8.19,"9ea79b",TILE)
	box(11.63,.019,-5.633,8.21,.01,8.19,"c6cbbe",TILE)
	rooms=[
		[Rect2(-16,1.45,6.5,8.55),0,"Phòng họp ca"],
		[Rect2(-9.5,1.45,6.08,8.55),0,"Văn phòng quản đốc"],
		[Rect2(-3.42,1.45,6.84,8.55),0,"Quầy tiếp đón"],
		[Rect2(3.42,1.45,12.58,8.55),0,"Nhà ăn ca"],
		[Rect2(-16,-1.45,32,2.9),0,"Hành lang giao ca"],
		[Rect2(-16,-10,4.44,8.55),0,"Buồng tắm"],
		[Rect2(-11.56,-10,9.8,8.55),0,"Phòng thay đồ"],
		[Rect2(-1.76,-10,3.52,8.55),0,"Cửa ra xưởng"],
		[Rect2(1.76,-10,5.64,4.38),0,"Lưu trữ"],
		[Rect2(1.76,-5.62,2.82,4.17),0,"Vệ sinh A"],
		[Rect2(4.58,-5.62,2.82,4.17),0,"Vệ sinh B"],
		[Rect2(7.4,-10,8.6,8.55),0,"Sơ cứu"]]

# Broad metal sections, deep stone sills, concrete spandrels and industrial
# transoms in place of cottage shutters. Partition ends land on solid piers.
func _elevation(x,z,yaw,half_span,holes):
	at(x,0,z,yaw)
	var start=-half_span+.1905
	for i in holes.size()+1:
		var limit=holes[i][0]-holes[i][1]*.5 if i<holes.size() else half_span-.1905
		var span=limit-start
		var center=(start+limit)*.5
		assert(span>.0)
		base(center,1.5,0,span,3.,.31,paint,BRICK,0.)
		box(center,1.5,-.176,span,3.,.042,paper,CLOTH)
		box(center,.207,.172,span,.414,.088,CORNICE,STONE)
		if i==holes.size():break
		var u=holes[i][0]
		var w=holes[i][1]
		var start_y=holes[i][2] if holes[i].size()==3 else 0.
		var opening=2.554-start_y
		box(u,2.777,0,w,.446,.31,paint,BRICK)
		box(u,2.711,0,w+.336,.248,.441,CAP,STONE,.015)
		for s in [-1,1]:box(u+s*(w*.5-.052),start_y+opening*.5,0,.104,opening,.29,PETROL,METAL,.011)
		box(u,2.571,0,w,.083,.31,PETROL,METAL)
		if start_y>0:
			base(u,start_y*.5,0,w,start_y,.31,paint,BRICK,0.)
			hit(u,start_y+opening*.5,0,w,opening,.198)
			box(u,start_y*.5,-.176,w,start_y,.042,paper,CLOTH)
			box(u,.207,.172,w,.414,.088,CORNICE,STONE)
			box(u,start_y,.028,w+.252,.138,.478,CAP,STONE,.016)
			pane(u,start_y+opening*.5,0,w-.114,opening)
			var panes=clampi(roundi(w/.882),1,5)
			for j in range(1,panes):box(u+w*(float(j)/panes-.5),start_y+opening*.5,0,.061,opening,.126,PETROL,METAL)
			if opening>.862:box(u,2.143,0,w-.187,.074,.142,PETROL,METAL)
		else:
			# Folding leaves stowed against the jamb, protected by the canopy.
			for s in [-1,1]:
				var jamb=u+s*(w*.5-.1605)
				base(jamb,1.191,.295,.113,2.38,.61,COLLAR,METAL)
				box(jamb,1.693,.342,.137,.91,.393,"628687",GLAZE)
				box(jamb-.087*s,1.005,.379,.069,.089,.394,STEEL_COLOR,METAL)
			box(u,2.458,0,w,.17,.251,COLLAR,METAL)
		start=u+w*.5

const STEEL_COLOR="9aa9a7"

func _process(dt:float)->void:
	super._process(dt)
	glass_above.visible=cover.amount<.48 and layers.glass.visible

func stream(nearby:bool):
	super.stream(nearby)
	glass_above.visible=cover.amount<.48 and layers.glass.visible

func light_windows()->void:
	super.light_windows()
	glass_above.visible=cover.amount<.48 and layers.glass.visible

func under_roof(f:Vector3)->bool:
	var hidden=super.under_roof(f)
	if (absf(f.x)<2.06 and f.z< -10. and f.z> -11.626) or (absf(f.z)<1.95 and f.x< -16. and f.x> -17.31):
		cover.inside=true
		return true
	return hidden

func illumination(x:float,z:float,level:int)->Color:
	var value=super.illumination(x,z,level)
	if x>3.42 and z>1.45 and x<16. and z<10.:
		var clear=minf(16.-x,10.-z)
		value.r=minf(.88,value.r+.123+.105*exp(-.38*clear))
	return value

func build_roofs():
	layer="roof"
	at(0,0,0)
	# The low wing actually stops at the dining room. Light passes through
	# the two bands of high windows instead of meeting a hidden ceiling.
	box(-6.39,3.078,0,19.62,.226,20.4,"d5d0bd",STONE)
	box(9.81,3.078,-4.375,12.78,.226,11.65,"d5d0bd",STONE)
	box(-6.39,3.664,0,19.62,.954,20.4,paint,BRICK)
	box(9.81,3.664,-4.375,12.78,.954,11.65,paint,BRICK)
	box(-6.39,4.182,0,19.63,.084,20.404,spec[12],TAR)
	box(9.81,4.182,-4.375,12.78,.084,11.65,spec[12],TAR)
	box(-6.39,4.29,10.086,19.63,.194,.267,CAP,STONE,.014)
	box(0,4.29,-10.086,32.47,.194,.267,CAP,STONE,.014)
	box(-16.132,4.29,0,.202,.194,19.91,CAP,STONE,.014)
	box(16.132,4.29,-4.28,.202,.194,11.339,CAP,STONE,.014)
	# Clerestory uses the same glass shader in a separate removable group.
	for data in [[9.75,10.,0.,12.44,3.57],[16.,5.721,90.,8.172,3.57],
			[9.757,1.45,180.,12.546,4.39],[3.42,5.721,-90.,8.36,4.39]]:
		at(data[0],0,data[1],data[2])
		var span=data[3]
		var bottom=data[4]
		box(0,(bottom+3.)*.5,0,span,bottom-3.,.314,paint,BRICK)
		box(0,bottom,0,span+.064,.14,.36,CAP,STONE)
		box(0,5.47,0,span,.508,.35,PETROL,RIB)
		pane(0,(bottom+5.23)*.5,0,span,5.23-bottom)
		layers.glass.get_child(-1).reparent(glass_above,false)
		for j in 1+roundi(span/1.):
			var px=span*(float(j)/roundi(span)-.5)
			box(px,(bottom+5.23)*.5,0,.083,5.23-bottom,.166,COLLAR,METAL)
		if bottom<4.:box(0,4.612,0,span,.092,.131,COLLAR,METAL)
	batch_glass(glass_above)
	at(0,0,0)
	for x in [3.42,16.]:
		for z in [1.45,10.]:box(x,4.345,z,.396,2.69,.397,CORNICE,STONE,.018)
	at(9.741,0,5.76)
	box(0,5.777,0,13.22,.219,9.351,CORNICE,STONE,.014)
	box(0,5.94,0,12.97,.13,9.127,"424e53",TAR)
	trim_loop(6.557,4.62,6.016,.194,.157,CAP,STONE)
	for x in [-6.322,-2.071,2.071,6.261]:
		for z in [-4.237,4.194]:box(x,4.372,z,.286,2.756,.324,CORNICE,STONE,.017)
		box(x,5.2,0,.135,.46,8.434,PETROL,METAL)
		for level in [4.954,5.448]:box(x,level,0,.308,.078,8.44,COLLAR,METAL)
	# Low screened service vent and a pair of return housings.
	for i in 2:
		at(-10.8+3.71*i,4.224,-5.86)
		box(0,.139,0,3.179,.278,2.417,"60665f",TAR)
		box(0,.772,0,2.967,.994,2.164,"9b9d8e",METAL,.043)
		box(0,1.297,0,3.095,.13,2.266,"bec1af",METAL,.019)
		for s in [-1,1]:
			box(s*.716,1.375,0,1.227,.076,1.478,IRON,print_face(17,METAL,Faces.TOP))
			box(0,.797,1.088*s,2.47,.716,.048,SLATE_COLOR,RIB)
	at(-5.57,4.224,-5.84)
	box(0,.613,0,2.173,.682,1.149,"89938d",METAL)
	box(1.178,.464,0,.61,.95,1.226,"a8b2aa",METAL)
	_canopy()
	_fluorescents()

const SLATE_COLOR="455860"

func _canopy():
	at(0,0,10.)
	box(0,3.24,1.393,7.18,.355,2.787,PETROL,METAL,.026)
	box(0,3.131,2.782,7.21,.08,.083,OCHRE,METAL)
	box(0,3.45,1.373,7.19,.08,2.799,"48575a",TAR)
	# Original 1958 limestone name pier set against the brick office.
	box(0,4.023,-.736,6.263,1.28,2.986,CAP,STONE,.021)
	box(0,4.692,-.736,6.466,.188,3.175,PETROL,METAL,.022)
	box(0,4.017,.792,5.704,.848,.107,PETROL,METAL,.015)
	word("SHIFT HOUSE",0,4.043,.861,.074,"fff3cd",.095)
	for s in [-1,1]:
		box(s*2.96,3.85,1.467,.202,.77,.182,CORNICE,STONE)
		box(s*2.96,4.232,1.052,.202,.165,1.007,CORNICE,STONE)
	at(0,0,-10.,180.)
	box(0,2.901,.831,4.112,.187,1.584,COLLAR,METAL,.015)
	box(0,2.904,1.599,4.134,.077,.073,OCHRE,METAL)
	at(-16.,0,0,-90.)
	box(0,2.922,.684,3.645,.179,1.246,COLLAR,METAL,.019)

func _fluorescents():
	# Linear prismatic fittings, no per-fixture dynamic light.
	var flags=[
		[-12.68,3.78],[-12.68,7.65],[-6.48,5.83],[0.,4.32],[0.,7.93],
		[6.22,3.83],[6.22,7.79],[9.788,3.83],[9.788,7.79],[13.81,3.83],[13.81,7.79],
		[-13.72,0.],[-7.29,0.],[0.,0.],[6.12,0.],[12.88,0.],
		[-13.69,-5.73],[-8.74,-4.08],[-4.44,-4.08],[-8.74,-7.09],[-4.44,-7.09],
		[0.,-4.16],[0.,-8.29],[3.12,-3.29],[5.96,-3.29],[4.7,-7.68],
		[9.99,-3.72],[13.71,-3.72],[9.99,-7.91],[13.71,-7.91]]
	for pt in flags:
		var high=pt[0]>3.42 and pt[1]>1.45
		lamps_at[0].append(Vector2(pt[0],pt[1]))
		at(pt[0],4.065 if high else 2.9655,pt[1])
		if high:
			for s in [-1,1]:box(.491*s,.802,0,.039,1.604,.043,IRON,METAL)
		box(0,-.051,0,1.491,.102,.375,STEEL_COLOR,METAL)
		box(0,-.141,0,1.372,.086,.308,"fff6d6",CHINA,.018,1.29)

func build_entry():
	layer="outside"
	at(0,0,10.)
	box(0,-.071,1.46,7.167,.177,2.806,CORNICE,STONE)
	for s in [-1,1]:
		var u=s*3.07
		base(u,1.54,2.117,.468,3.049,.483,paint,BRICK)
		box(u,.287,2.117,.588,.534,.602,CAP,STONE,.019)
		box(u,2.928,2.117,.597,.263,.611,CAP,STONE,.019)
		box(u,1.986,2.391,.314,.562,.086,PETROL,METAL)
		box(u,1.992,2.464,.205,.418,.094,BULB,CHINA,.02,1.49)
		box(s*3.42,1.501,.217,.474,3.03,.352,CAP,STONE,.019)
	emitter(0,2.471,1.163,5.39,1.7,3)
	for ref in [[0,-10.,180.,1.62],[-16.,0,-90.,1.31]]:
		at(ref[0],0,ref[1],ref[2])
		box(0,-.074,ref[3]*.5,3.64,.179,ref[3],PAVING,STONE)
		for s in [-1,1]:
			box(1.459*s,2.039,.187,.237,.477,.183,IRON,METAL)
			box(1.459*s,2.039,.301,.154,.344,.079,BULB,CHINA,.019,1.37)
		emitter(0,2.271,.86,4.2,1.02,3)

func build_wing():
	layer="outside"
	at(0,0,10.)
	for x in [-15.478,-9.589,7.58,11.759,15.74]:
		box(x,1.5,.214,.396,3.,.298,paint,BRICK,.011)
		box(x,.236,.232,.48,.472,.353,CORNICE,STONE)
		box(x,2.84,.212,.463,.31,.341,CAP,STONE)
	for x in [-15.73,15.7]:
		at(x,0,-10.,180.)
		box(0,1.524,.273,.14,3.045,.152,STEEL_COLOR,METAL)
		for y in [.51,2.419]:box(0,y,.267,.211,.116,.24,IRON,METAL)
		box(0,.142,.43,.151,.237,.43,IRON,METAL)
	at(-16.,0,-4.879,-90.)
	for i in 2:
		box(i*.714,1.23,.281,.672,.858,.276,STEEL_COLOR,METAL,.031)
		box(i*.714,1.238,.434,.592,.751,.057,SLATE_COLOR,print_face(93,METAL))
		box(i*.714,.426,.253,.079,.852,.092,STEEL_COLOR,METAL)
	at(0,0,0)

func age_lot():
	layer="wear"
	at(-12.68,0,10.313)
	for j in range(3):box(0,1.206+.407*j,.062,4.788,.233,.12,CEDAR,WOOD,.009)
	# A shift register converted to a reunion point. Deliberately keep
	# both doors and the stock room passable after the evacuation.
	layer="story"
	at(1.691,0,-5.118,-90.)
	box(0,1.55,.061,1.919,1.39,.084,OAK,WOOD,.014)
	box(0,1.56,.116,1.788,1.245,.048,LINEN,PACK)
	word("MISSING",0,1.987,.15,.034,WINE,0.)
	for i in 4:box((i-1.5)*.4,1.414,.152,.344,.47,.018,"ffedce",print_face(13,PACK,9))
	at(-.988,.042,-4.307,18.)
	for i in 4:box(i*.205,.004,.382*sin(i*2.),.169,.008,.251,LINEN,print_face(13,PACK,10))
	layer="greenery"
	at(0,0,-10.)
	for j in 6:box(-6.46+.389*j,.132,-.614,.432,.264+.124*cos(j*3.),.364,"657244",CLOTH)
	at(0,0,0)

func fit():
	fitted=true
	layer="decor"
	_day_rooms()
	_mess()
	_changing()
	_archive()
	_aid()
	# Hall signs are attached to the plaster, beside the doors so they
	# remain visible from the central aisle with the roof off.
	for row in [[-11.07,1.365,180.,"STAFF"],[-4.913,1.365,180.,"OFFICE"],
			[9.04,1.365,180.,"BREAK"],[-3.491,-1.365,0.,"STAFF"],
			[4.522,-1.365,0.,"WC"],[12.19,-1.365,0.,"FIRST AID"]]:
		at(row[0],0,row[1],row[2])
		var wide=row[3]=="FIRST AID"
		box(0,1.658,.024,1.562 if wide else .982,.322,.048,WINE if wide else PETROL,METAL)
		word(row[3],0,1.656,.054,.026,MILK,0.)
	at(0,0,0)

func _day_rooms():
	furnishing_slot="reception"
	Med.desk(self,-2.11,5.41,180.)
	at(-2.29,DECK,4.275,180.)
	chair(0,0)
	Med.waiting(self,2.88,5.51,-90.)
	Med.water(self,2.841,3.576,-90.)
	Med.clock(self,3.339,5.51,-90.)
	at(-2.751,DECK,8.985)
	planter(0,0,0,false)
	at(-1.679,DECK,-4.22,90.)
	Staff.punch(self)
	at(-8.855,DECK,6.23,90.)
	desk()
	for i in 2:
		furnishing_slot="guest%d"%i
		at(-4.374,DECK,5.59+1.44*i,90.)
		chair(0,0)
	at(-3.544,1.764,6.13,-90.)
	landscape()
	at(-12.754,DECK,6.165,90.)
	furnishing_slot="meeting"
	table(3.49,1.07,.804)
	mug(1.16,.804,.128,WINE)
	tag_item("shift_logs","Nhật ký vận hành","office","meeting","1996",SOURCE+"_day_rooms")
	box(.32,.836,-.145,.417,.064,.324,LINEN,print_face(13,PACK,10))
	box(-.697,.889,.147,.502,.171,.316,HONEY,print_face(22,CLOTH,Faces.STACK))
	end_item()
	for side in [-1,1]:
		for j in [-1,0,1]:
			furnishing_slot="brief_%d_%d"%[side,j]
			at(-12.754+1.02*side,DECK,6.165+j*1.074,90.*side)
			chair(0,0)
	at(-9.583,DECK,6.164,-90.)
	Staff.rota(self)
	furnishing_slot="briefing"
	at(-14.812,DECK,2.017)
	cabinet(0,0)

func _mess():
	furnishing_slot="kitchen"
	at(6.81,DECK,2.029)
	kitchen("6c887a",1.,.498)
	at(6.758,DECK,4.524)
	Staff.servery(self)
	at(4.078,DECK,5.283,90.)
	Staff.vendor(self)
	Med.clock(self,3.501,7.564,90.)
	at(4.090,DECK,8.946)
	planter(0,0,0)
	for j in 4:
		at(11.04+(j%2)*3.211,DECK,4.036+floorf(j*.5)*3.756)
		Staff.dining_set(self,str(j),[2,0,0,1][j])

func _changing():
	for i in 3:
		at(-9.851+3.148*i,DECK,-9.384)
		Staff.lockers(self,"north%d"%i,4,1 if i==1 else -1)
	at(-8.616,DECK,-1.97,180.)
	Staff.lockers(self,"south_w",6,4)
	at(-3.075,DECK,-1.97,180.)
	Staff.lockers(self,"south_e",3,-1)
	for side in [-1,1]:
		at(-5.777+2.189*side,DECK,-6.944)
		Staff.boots(self,str(side),side>0)
	at(-14.674,DECK,-8.965)
	Staff.shower(self,"west","6a9896")
	at(-12.772,DECK,-8.965)
	Staff.shower(self,"east","9fb6ac")
	at(-13.706,DECK,-1.99,180.)
	Staff.boots(self,"wash",false)
	at(-15.306,DECK,-3.666,90.)
	furnishing_slot="linens"
	laundry()
	Med.sink(self,-15.457,-6.636,90.)
	for i in 2:
		var first=furniture_rows.size()
		at(3.17+2.82*i,DECK,-4.385)
		washroom(true,0.,.001)
		for j in range(first,furniture_rows.size()):furniture_rows[j].slot="wash_%d"%i

func _archive():
	for j in 5:
		furnishing_slot="log%d"%j
		at(2.599+j*1.026,DECK,-9.295)
		cabinet(0,0)
	furnishing_slot="archives"
	at(5.198,DECK,-6.235,180.)
	table(2.118,.912,.811)
	tag_item("shift_files","Hồ sơ nhân viên","office","archive","annual",SOURCE+"_archive")
	box(-.561,.983,-.144,.8,.344,.451,Staff.SEA,print_face(10,PACK,9))
	box(.438,.89,.081,.542,.157,.393,LINEN,print_face(22,CLOTH,Faces.STACK))
	end_item()

func _aid():
	furnishing_slot="aid"
	Med.bed(self,8.646,-7.349)
	Med.lamp(self,13.372,-7.731)
	Med.sink(self,8.517,-1.967,180.)
	Med.cabinet(self,15.493,-7.349,-90.)
	Med.exam(self,14.246,-7.731)
	Med.desk(self,13.622,-2.111,180.)
	at(13.622,DECK,-3.208,180.)
	chair(0,0)
	Med.curtain(self,11.834,-7.293,90.)
	Med.poster(self,7.481,-4.32,90.,0)
	Med.trolley(self,15.272,-5.494,-90.)
	Med.clock(self,7.481,-4.32,90.)

# Authored test paths connect yard, staff and office doors to usable aisles.
static func walk_routes():
	return [
		[Vector2(0,13.),Vector2(0,0),Vector2(0,-12.)],
		[Vector2(-17.65,0),Vector2(14.,0)],
		[Vector2(-12.68,0),Vector2(-12.68,3.289),Vector2(-10.65,3.289),Vector2(-10.65,8.881)],
		[Vector2(-6.52,0),Vector2(-6.52,4.01),Vector2(-6.52,8.61)],
		[Vector2(10.67,0),Vector2(10.67,2.262),Vector2(9.308,2.262),Vector2(9.308,5.88),Vector2(12.64,5.88),Vector2(12.64,8.58)],
		[Vector2(9.308,3.23),Vector2(5.719,3.23)],
		[Vector2(-5.2,0),Vector2(-5.2,-5.14),Vector2(-13.718,-5.14),Vector2(-14.674,-5.14),Vector2(-14.674,-8.74)],
		[Vector2(-5.2,-5.14),Vector2(-5.2,-8.165)],
		[Vector2(0,-7.69),Vector2(6.267,-7.69)],
		[Vector2(3.12,0),Vector2(3.12,-3.61)],
		[Vector2(5.96,0),Vector2(5.96,-3.61)],
		[Vector2(10.37,0),Vector2(10.37,-7.3)],
		[Vector2(10.37,-4.621),Vector2(13.,-4.621),Vector2(13.,-6.33)]]

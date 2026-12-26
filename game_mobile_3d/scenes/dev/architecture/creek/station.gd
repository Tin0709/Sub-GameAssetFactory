extends "res://scenes/dev/architecture/creek/forecourt.gd"
## Sycamore Fork • Red Finch #06. Independent shop and forecourt.
var canopy:=preload("res://scenes/dev/architecture/creek/cover.gd").new()
var canopy_open:=false
static var field:Image
static var irradiance:ImageTexture

func _process(dt:float)->void:
	super._process(dt)
	canopy.advance(canopy_open,dt)

static func sample_light(x:float,z:float)->Color:
	var room:=smoothstep(-.15,.21,minf(7.91-absf(x),4.-absf(z)))
	var aperture:=1.-smoothstep(5.4,7.15,absf(x))
	var sky:=.069+.86*aperture*exp(-maxf(4.-z,0.)*.41)
	var lamp:=.79+.121*cos(x*PI*.55)+.063*cos((z+2.05)*1.62)
	var glass:=aperture*(.7+.3*exp(-x*x))*(1.-smoothstep(4.,10.6,z))*smoothstep(3.81,4.54,z)
	var pool:=0.
	for px in ISLANDS:
		for dz in [14.43,19.56]:
			pool+=.57*exp(-Vector2((x-px)*.344,(z-dz)*.339).length_squared())
	return Color(sky,lamp,glass+pool,room)

func build()->void:
	name="RedFinch"
	begin()
	paving()
	store()
	equipment()
	local_details()
	inside()
	stamp=false
	remnants()
	finish()
	plants.planting=plant_beds
	plants.setup(self)
	if not field:
		field=ambient.bake(sample_light)
		irradiance=ImageTexture.create_from_image(field)
	mat.set_shader_parameter("irradiance",irradiance)
	mat.set_shader_parameter("use_zones",true)
	mat.set_shader_parameter("use_spill",true)
	mat.set_shader_parameter("envelope",Vector2(7.87,3.87))
	mat.set_shader_parameter("fuel_apron",true)
	mat.set_shader_parameter("spill_start",3.81)
	cover.footprint=Rect2(-8.68,-4.76,17.36,11.47)
	cover.setup(mat,[layers.roof,layers.crown,layers.ceiling,layers.sign])
	canopy.channel="canopy_reveal"
	canopy.footprint=Rect2(-10.,11.5,20.,11.1)
	canopy.setup(mat,[layers.canopy])
	condition(false)
	print("FINCH modules=",count," batches=",find_children("*","MultiMeshInstance3D",true,false).size()," colliders=",solid.get_child_count())

func plant_beds(f,stage:int)->void:
	for s in [-1,1]:
		if stage==0:
			for i in 7:
				for j in [-1,1]:
					var x:float=9*s+(i-3)*.548
					f.shrub(Vector3(x,.163,24.3+j*.527),.39+.18*sin(i*.86+3*j),i%3==0)
		else:
			for i in 13:
				f.shrub(Vector3(7.72*s+.22*cos(i*2.),.03,6.19+i*.343),.36+.25*sin(i*1.23),false)
			for i in 5:f.shrub(Vector3(s*6.6+.54,.189,16.+i*.358),.47+.12*sin(i),false)

func store()->void:
	layer="shell"
	at(0,0,0)
	box(0,-.057,0,16.01,.181,8.11,"e2d4b7",TILE)
	base(0,1.92,-3.87,15.49,3.84,.301,"c5b799",BLOCK)
	for s in [-1,1]:
		at(s*7.87,0,0,s*90.)
		base(0,1.92,0,8.05,3.84,.299,"deccaa",BLOCK)
		box(0,1.857,.21,8.08,3.742,.169,"a14a39",BRICK)
		box(0,.399,.304,8.111,.798,.057,"774034",BRICK)
		box(0,.845,.299,8.147,.114,.117,WHITE,STONE,.012)
		for x in [-3.83,3.83]:box(x,1.843,.294,.396,3.747,.279,"914330",BRICK,.018)
		if s<0:frame=frame.translated_local(Vector3(-.52,0,0))
		box(0,2.38,.319,4.606,1.22,.157,NAVY,METAL,.029)
		word("RED FINCH",0,2.48,.429,.071,WHITE,.2)
		box(0,1.967,.411,4.59,.119,.047,GOLD,METAL)
	at(0,0,4.)
	for s in [-1,1]:
		base(s*7.025,1.695,0,1.873,3.318,.366,CLAY,BRICK,.023)
		box(s*6.98,.302,.207,1.927,.559,.138,"884434",BRICK)
		at(s*7.84,0,5.586)
		base(0,1.754,0,.351,3.51,.358,NAVY,METAL,.022)
		box(0,.457,0,.595,.943,.599,CLAY,BRICK,.026)
		box(0,.95,0,.672,.134,.652,WHITE,STONE,.021)
		at(0,0,4.)
	store_window(-6.13,-1.49)
	store_window(1.49,6.13)
	sliding_entry(0.)
	for s in [-1,1]:
		box(s*1.37,1.32,.196,.258,2.521,.087,NAVY,METAL,.011)
		for i in range(2):bollard(s*(1.88+i*3.98),1.739)
	layer="crown"
	box(0,3.411,0,15.531,.645,.386,CLAY,BRICK)
	box(0,2.834,.253,2.879,.531,.127,NAVY,METAL,.019)
	word("WELCOME",0,2.85,.332,.045,BULB,.57)
	layer="ceiling"
	at(0,0,0)
	box(0,3.37,.907,16.8,.205,10.15,WHITE,RIB,.022)
	for x in [-6.,-3.,0.,3.,6.]:
		for z in [-2.26,1.489,5.12]:
			tag_item("strip","Đèn tuýp","light",str("row",int(x/3),"-",[-2.26,1.489,5.12].find(z)),"finch","station.gd::store")
			box(x,3.244,z,1.71,.094,.422,IRON,METAL,.017)
			box(x,3.177,z,1.612,.068,.349,BULB,0,.016,1.12)
			end_item()
	for x in [-3.,3.]:emitter(x,2.9,1.489,4.2,.86,1)
	layer="roof"
	for i in 6:
		var w:=17.266-i*.582
		var d:=10.942-i*.608
		box(0,3.559+i*.213,.847,w,.239,d,NAVY if i%2==0 else "254a58",RIB,.022)
		box(0,3.64+i*.213,.847,w+.053,.057,d+.05,"426270",METAL,.012)
	box(0,4.761,.848,14.133,.092,7.69,"70695f",TAR,.019)
	at(-3.324,4.799,.41,180.)
	condenser()
	for x in [1.26,4.89]:
		at(x,4.782,-1.74)
		box(0,.316,0,.862,.682,.782,SILVER,RIB,.02)
		box(0,.704,0,1.102,.127,1.037,IRON,METAL,.024)
		for j in 4:box(0,.249+j*.095,.412,.61,.038,.06,INK)
	layer="sign"
	at(0,4.024,6.352)
	box(0,0,0,8.74,1.413,.228,WHITE,METAL,.058,.234)
	box(0,0,.115,8.489,1.22,.052,BIRD,METAL,.019,.166)
	word("FINCH MART",0,.054,.189,.124,WHITE,.92)
	box(0,-.517,.156,8.294,.079,.047,GOLD,0,0.,.54)
	for x in [-3.38,3.38]:box(x,.09,-.477,.163,.881,.985,IRON,METAL,.016)

func equipment()->void:
	layer="yard"
	at(-6.792,.075,4.858)
	tag_item("soda","Máy bán nước","shop","entry","finch","station.gd::equipment","Sân trước")
	base(0,1.034,0,1.227,2.062,1.106,BIRD,METAL,.052)
	box(0,1.104,.561,1.093,1.676,.067,INK,PLASTIC,.021)
	box(-.153,1.288,.602,.729,1.212,.044,"873127",METAL,.011)
	word("POP",-.152,1.695,.64,.036,WHITE,.68)
	for i in 5:
		box(-.152,1.432-.154*i,.645,.557,.116,.063,[GOLD,WHITE,SKY,RED,TEA][i],PLASTIC,.018,.339)
		box(.039,1.432-.154*i,.678,.078,.065,.027,WHITE,0,.008)
	box(.359,1.336,.613,.293,.587,.069,IRON,METAL,.018)
	box(.349,1.471,.654,.149,.044,.023,INK)
	box(.349,1.255,.665,.085,.136,.043,RED,PLASTIC,.01)
	box(-.089,.491,.611,.765,.229,.053,BLACK,RIB,.021)
	box(-.089,.608,.662,.787,.043,.149,SILVER,METAL,.009)
	for i in 4:box(0,.087+i*.046,.554,1.069,.021,.035,NAVY)
	end_item()
	at(6.517,.074,4.832)
	tag_item("ice","Tủ đá","gas","entry","base","station.gd::equipment","Sân trước")
	base(0,.726,0,1.793,1.419,1.053,WHITE,METAL,.045)
	box(0,1.494,0,1.909,.165,1.137,BIRD,METAL,.025)
	for i in [-1,1]:
		box(i*.419,.674,.541,.784,.917,.084,SKY,METAL,.03)
		box(i*.419,.674,.583,.701,.829,.057,COOL,METAL,.026)
		box(i*.126,.758,.631,.075,.261,.074,IRON,METAL,.013)
		for h in [.403,.951]:box(i*.79,h,.602,.164,.076,.046,SILVER,METAL,.011)
	word("ICE",0,1.288,.55,.037,NAVY,0.)
	end_item()
	at(8.841,0,2.19,90)
	tag_item("air","Máy bơm hơi","gas","east","base","station.gd::equipment","Sân trước")
	base(0,.405,0,.239,.881,.24,NAVY,METAL)
	box(0,1.122,0,.855,.807,.527,BIRD,METAL,.047)
	word("AIR",0,1.294,.286,.035,WHITE,.14)
	box(0,1.041,.285,.448,.207,.069,WHITE,0,.019)
	box(.12,1.047,.33,.071,.094,.048,BLACK)
	for i in 19:
		var a:=TAU*i/18.
		line(Vector3(.484,.737+.4*sin(a),.299*cos(a)),Vector3(.484,.737+.4*sin(a+.35),.299*cos(a+.35)),.067,BLACK)
	end_item()
	for s in [-1,1]:
		at(s*7.319,0,-4.142,180.)
		box(0,1.782,0,.164,3.579,.157,SILVER,METAL,.024)
		for y in [.345,2.94]:box(0,y,0,.235,.123,.224,IRON,METAL,.016)
		box(0,.112,.175,.188,.19,.478,IRON,METAL,.019)
	at(3.103,0,-4.143,180.)
	tag_item("meter","Đồng hồ điện","utility","rear","base","station.gd::equipment","Sân sau")
	for x in [-.75,0.,.75]:
		box(x,1.497,.01,.639,1.05,.366,IRON,METAL,.034)
		box(x,1.492,.197,.533,.938,.09,SILVER,METAL,.019)
		box(x,1.672,.25,.259,.223,.053,WHITE,0,.023)
		box(x,.521,.045,.094,1.12,.091,IRON,METAL)
		for j in 3:box(x,1.118+j*.072,.249,.357,.029,.04,IRON,METAL)
	end_item()
	at(-4.98,0,-5.856,180.)
	tag_item("bin","Thùng rác","utility","rear","base","station.gd::equipment","Sân sau")
	base(0,.692,0,2.741,1.32,1.588,TEA,METAL,.061)
	for x in [-.689,.689]:
		box(x,1.409,0,1.354,.171,1.739,BLACK,RIB,.038)
		for j in 5:box(x-.482+j*.24,1.492,0,.076,.051,1.608,IRON,METAL,.01)
		box(x,.966,.81,1.27,.093,.127,DARK,METAL)
		box(x,.535,.802,.858,.417,.036,WHITE,METAL)
		word("WASTE",x,.541,.841,.024,NAVY,0.)
	end_item()
	at(0,0,0)
	base(-5.,.887,-7.143,4.75,1.832,.15,OAK,WOOD)
	for i in 19:box(-7.25+i*.25,.9,-7.238,.236,1.846,.109,"926044",WOOD,.013,0.,true)

func inside()->void:
	layer="fit"
	at(-1.855,.04,-3.056)
	cold_wall(4,1.571,["SODA","MILK","JUICE","BEER"])
	at(-6.812,.04,-3.12)
	tag_item("shelf","Kệ áp tường","shop","west","short","station.gd::inside")
	rack(1.54,4,5,true)
	end_item()
	for x in [-4.175,-1.686]:
		tag_item("double","Kệ hàng đôi","gas","west" if x<-3 else "east","base","station.gd::inside")
		for facing in [0,180]:
			at(x,.033,.378-.43*signf(facing-.5),facing)
			rack(2.067,3,1 if facing==0 else 3,false)
		at(x,0,.378)
		base(0,.698,0,2.09,1.353,.398,PAINT,METAL,.013)
		for s in [-1,1]:
			box(s*1.048,.708,0,.114,1.397,1.361,OAK,WOOD,.014,0.,true)
		box(0,1.425,0,2.223,.102,1.393,"976540",WOOD,.016)
		hit(0,.706,0,2.17,1.41,1.306)
		end_item()
	at(0,0,0)
	# Left-hand WC entrance. The queue, coffee users and staff routes are separate.
	const DOOR:=5.786
	const CLEAR:=1.478
	const SPLIT:=4.62
	const FRONT:=-.634
	base(SPLIT,1.643,-2.227,.178,3.219,2.985,PAINT,BLOCK)
	for side in [-1,1]:
		var end:float=4.531 if side<0 else 7.7205
		var edge:float=DOOR+side*CLEAR*.5
		base((end+edge)*.5,1.643,FRONT,absf(end-edge),3.219,.2,PAINT,BLOCK,0.)
		box(edge,1.228,FRONT,.137,2.39,.267,NAVY,METAL,.009)
	base(DOOR,2.817,FRONT,CLEAR,.87,.2,PAINT,BLOCK,0.)
	box(DOOR,2.468,-.506,1.671,.391,.121,NAVY,METAL,.013)
	word("RESTROOM",DOOR,2.47,-.43,.026,WHITE)
	at(6.207,.036,-2.592)
	emitter(0,2.85,.42,3.56,1.42,1)
	washroom()
	at(3.27,.034,-3.07)
	furnishing_slot="store"
	tag_item("shelf","Kệ áp tường","shop","east","medium","station.gd::inside")
	rack(2.316,4,2,true)
	end_item()
	at(2.831,.035,-.278)
	tag_item("checkout","Quầy thanh toán","gas",furnishing_slot,"base","station.gd::inside")
	base(0,.517,0,3.749,.912,.973,TEA,RIB,.037)
	box(0,.097,0,3.598,.181,.872,INK)
	box(0,1.015,0,3.886,B_TOP,1.052,OAK,WOOD,.024)
	word("PAY HERE",-.301,.726,.507,.048,WHITE,.26)
	for i in [-1,0,1]:
		box(i*.991,.331,-.501,.918,.207,.048,NAVY,METAL,.011)
		box(i*.991,.33,-.551,.293,.062,.088,SILVER,METAL,.012)
	box(.768,1.231,0,.747,.352,.599,"b4a28a",PLASTIC,.036)
	box(.766,1.55,0,.682,.378,.496,WHITE,PLASTIC,.031)
	box(.772,1.549,-.258,.557,.237,.048,INK,GLAZE,.009)
	at(3.603,1.59,-.576,180)
	word("CASH",0,.0,.085,.014,LCD,.32)
	at(2.831,.035,-.278)
	box(.775,1.573,.25,.533,.206,.055,BLACK,GLAZE,.018)
	word("2.49",.778,1.58,.288,.021,LCD,.74)
	box(.746,1.237,-.372,.66,.113,.296,IRON,METAL,.016)
	for j in 4:
		for i in 7:box(.501+i*.081,1.312,-.312-j*.059,.061,.043,.045,BIRD if i==0 else WHITE if i<4 else BLACK,PLASTIC,.008)
	box(1.432,1.221,.028,.407,.307,.521,SILVER,PLASTIC,.018)
	box(1.43,1.38,-.038,.315,.021,.071,INK)
	box(1.431,1.477,-.04,.24,.188,.018,WHITE,CLOTH)
	box(-1.367,1.354,.305,.127,.586,.132,SILVER,METAL)
	box(-1.366,1.729,.305,.924,.335,.135,BIRD,METAL,.024)
	word("LOTTO",-1.36,1.734,.391,.024,WHITE)
	layer="fresh"
	for i in 4:
		box(-1.682+i*.224,1.146,.234,.197,.159,.272,TINS[i],PACK,.012)
		box(-1.682+i*.224,1.175,.375,.109,.052,.016,WHITE)
	end_item()
	layer="staff"
	at(7.153,.034,2.087,-90.)
	tag_item("coffee","Quầy cà phê","gas",furnishing_slot,"base","station.gd::inside")
	base(0,.511,0,2.947,.981,.995,NAVY,RIB,.026)
	box(0,1.029,0,3.04,B_TOP,1.041,WHITE,STONE,.023)
	for x in [-1.031,-.237,.557]:
		box(x,1.163,0,.702,.151,.836,IRON,METAL,.026)
		box(x,1.537,-.283,.65,.822,.219,INK,METAL,.019)
		box(x,1.948,-.066,.698,.303,.718,RED if x<-.5 else TEA if x<0. else NAVY,METAL,.033)
		box(x,1.765,.161,.156,.108,.157,SILVER,METAL,.019)
		box(x,1.423,.117,.365,.335,.379,"562e21",GLAZE,.049)
		box(x,1.623,.117,.38,.078,.385,IRON,METAL,.021)
		box(x+.218,1.431,.184,.123,.215,.129,BLACK,PLASTIC,.021)
		word("HOUSE" if x<-.5 else "DECAF" if x<0. else "DARK",x,1.963,.315,.019,WHITE,.19)
	for j in 2:
		var z:float=j*.356-.172
		box(1.166,1.257,z,.261,.351,.256,RED,PLASTIC,.021)
		for i in range(6-j*2):box(1.166,1.439+i*.04,z,.288,.024,.28,WHITE,0,.005)
		box(1.166,1.646-j*.08,z,.213,.019,.203,"9b886b")
	box(0,2.434,-.425,2.759,.461,.15,OAK,WOOD,.034)
	word("FRESH COFFEE",0,2.436,-.332,.031,WHITE,.45)
	end_item()

func remnants()->void:
	layer="wear"
	at(0,0,0)
	for i in 46:
		var z:=rng.randf_range(7.21,20.82)
		at(rng.randf_range(-9.41,9.41),.026 if z>11.9 else .003,z,rng.randf_range(-72.,72.))
		box(0,0,0,.226,.011,.142,["b99349","947346","927856","76624a"][i%4],CLOTH)
	layer="story"
	at(0,0,4.4)
	box(2.745,1.814,0,1.789,.839,.108,"713620",WOOD,.024)
	word("NO FUEL",2.745,1.827,.086,.036,WHITE,0.)
	for i in 3:
		at(-3.87,1.063+i*.494,4.329)
		frame=frame.rotated_local(Vector3.BACK,.14 if i==1 else -.131)
		box(0,0,0,4.43,.281,.106,OAK,WOOD,.011)
		for x in [-2.,2.]:box(x,0,.061,.041,.046,.033,IRON,METAL)
	at(4.989,.072,4.886)
	pallet(0,0,0)
	for i in 2:carton(.216*i, .19+i*.533,0,.823,.535,.804)
	# An improvised radio watch. Batteries, folded route map and a pencil.
	at(2.3,1.102,-.224)
	box(0,.214,0,.674,.424,.298,"444937",METAL,.029)
	box(-.123,.228,.159,.34,.295,.049,INK,RIB,.014)
	for i in 5:box(-.122,.133+i*.047,.19,.302,.016,.014,IRON)
	box(.175,.305,.166,.166,.093,.05,CREAM,PLASTIC,.008)
	for x in [.111,.236]:box(x,.142,.177,.084,.093,.064,SILVER,METAL,.011)
	line(Vector3(.23,.423,0.),Vector3(.49,.864,0.),.019,SILVER)
	for x in [.61,.77]:
		box(x,.102,.205,.108,.21,.101,BLACK,PLASTIC,.012)
		box(x,.178,.205,.111,.061,.102,SUN,METAL,.006)
		box(x,.219,.205,.054,.024,.051,IRON)
	frame=frame.translated_local(Vector3(.039,0,-.185))
	for i in 3:
		box(-.534-.211*i,.011+.006*i,0,.211,.019,.668,"b1b291" if i==1 else "d1c5a2",CLOTH)
		box(-.534-.211*i,.025+.006*i,.203-i*.049,.209,.008,.046,SKY)
	box(-.708,.045,-.22,.428,.016,.026,RED,WOOD)

func local_details()->void:
	# Timber service canopy, vent stacks and a locked delivery door.
	layer="shell"
	at(-.33,0,-4.046,180.)
	box(0,1.199,0,1.536,2.486,.119,INK,METAL,.018)
	box(0,1.176,.067,1.341,2.354,.108,SKY,METAL,.016)
	for x in [-.757,.757]:
		box(x,1.237,.046,.157,2.574,.183,NAVY,METAL,.014)
		box(x,2.854,.367,.116,.119,.801,OAK,WOOD,.013)
		box(x,2.659,.052,.126,.246,.101,IRON,METAL,.009)
		line(Vector3(x,2.666,.061),Vector3(x,2.836,.54),.064,IRON)
	box(0,2.991,.373,2.122,.176,1.14,NAVY,RIB,.019)
	emitter(0,2.398,.756,4.16,1.69,3)
	box(0,2.857,.431,.602,.118,.289,BULB,0,.019,.61)
	box(.538,1.113,.173,.09,.26,.106,IRON,METAL,.017)
	box(.464,1.146,.235,.225,.047,.046,SILVER,METAL,.011)
	box(0,1.709,.132,.827,.375,.05,WHITE,0,.008)
	word("STAFF",0,1.711,.1635,.021,RED,0.)
	box(0,.197,.129,1.281,.341,.038,SILVER,METAL,.007)
	box(0,.009,.505,1.944,.132,1.024,"c2bda7",STONE,.013)
	for i in 3:
		var x:float= -5.813+i*.423
		var h:float=4.44+i*.184
		base(x,h*.5,1.017,.155,h,.164,IRON,METAL,.021)
		box(x,h,1.016,.262,.222,.261,SILVER,METAL,.027)
		box(x,h+.096,1.016,.318,.083,.327,NAVY,METAL,.012)
		for y in [.766,2.581]:box(x,y,1.014,.212,.161,.205,BIRD,METAL,.021)
	# Public payphone on the west brick return. Quarter tray, keypad and looped cord.
	layer="yard"
	at(-8.109,.023,2.848,-90)
	tag_item("phone","Điện thoại công cộng","gas","west","base","station.gd::local_details","Sân trước")
	box(0,1.651,.139,1.186,2.15,.19,SKY,METAL,.032)
	box(0,2.744,.449,1.269,.152,1.013,NAVY,METAL,.023)
	for x in [-.558,.558]:box(x,1.95,.477,.101,1.553,.688,NAVY,METAL,.017)
	box(0,2.542,.818,1.168,.311,.11,WHITE,PLASTIC,.013,.46)
	word("PHONE",0,2.542,.885,.031,NAVY,0.)
	base(0,1.603,.324,.723,1.279,.413,BLACK,METAL,.038)
	box(0,1.775,.533,.655,.797,.055,SILVER,METAL,.018)
	for i in 12:box(.067+i%3*.077,1.838-i/3*.087,.575,.059,.052,.041,INK,PLASTIC,.009)
	box(.124,2.048,.568,.173,.063,.037,INK)
	box(-.198,1.786,.636,.105,.526,.113,NAVY,PLASTIC,.028)
	for y in [1.523,2.071]:box(-.197,y,.634,.197,.166,.169,NAVY,PLASTIC,.033)
	hose([Vector2(-.202,1.49),Vector2(-.319,1.279),Vector2(-.284,.892),Vector2(-.133,.835),Vector2(-.032,.923),Vector2(.004,1.034)],.634,.039)
	box(.15,1.188,.535,.238,.196,.072,IRON,METAL,.014)
	box(.15,1.219,.577,.182,.081,.026,BLACK)
	end_item()
	# Hand-painted local trout notice on the inside of the window.
	layer="fit"
	at(-4.941,1.838,3.826,180.)
	tag_item("bait","Bảng câu cá","decor","window","base","station.gd::local_details")
	for x in [-.601,.601]:box(x,.587,0,.031,.197,.033,IRON,METAL)
	box(0,0,0,1.497,1.059,.088,OAK,WOOD,.022)
	box(0,0,.057,1.351,.937,.061,"e1cd92",CLOTH,.009)
	word("CREEK",0,.328,.102,.031,NAVY,0.)
	word("TROUT DERBY",0,-.298,.103,.019,BIRD,0.)
	for i in range(-2,3):
		box(.049,i*.063,.11,.81-abs(i)*.209,.063,.023,TEA)
		box(-.404,i*.063,.11,.179+.049*abs(i),.061,.026,TEA)
	box(.326,.052,.128,.057,.057,.023,WHITE)
	box(.086,-.019,.13,.592,.046,.018,"e39c56")
	for x in [-.612,.612]:box(x,.389,.11,.043,.037,.039,RED)
	frame=frame.rotated_local(Vector3.UP,PI)
	box(0,0,.053,1.372,.939,.044,NAVY,METAL,.012)
	word("LIVE",0,.179,.097,.033,GOLD,0.)
	word("BAIT",0,-.147,.09,.039,WHITE,0.)
	end_item()

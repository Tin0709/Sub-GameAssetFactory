extends "homestead.gd"
## South-facing laying shed in the Holloway stock pen. One dry aisle from
## the yard gate to the egg bench. A separate west exit serves the run.
const SOURCE="../../world/henhouse.gd::"
const WHITEWASH="dfd6b9"
const COOP_RED="9d4435"
const PINE_STAIN="9e673b"
const HAY="d9ac5a"
const TIN="7e9190"
const PAIL="98a8aa"
const EDGE="385a52"

func build_lot(id:String,defer_fit:=false):
	super.build_lot(id,defer_fit)
	stops=[["Sân nuôi",2.5,5.4],["Thu trứng",2.36,-.81],["Ổ rơm",-1.7,-.38],["Cầu đậu",-1.08,.21],["Cửa thả",-5.97,-.28]]
	yaw_stops=[0.,0.,0.,90.,-90.]
	shots=[["Trại gà",-8.6,3.84,12.41,-.51,1.45,0.],["Thu trứng",1.49,1.49,.15,2.51,.98,-1.92],
		["Ổ rơm",.153,1.39,-.52,-1.35,.974,-2.19],["Cầu đậu",1.16,1.616,.44,-3.,.82,.29],
		["Cửa thả",-5.89,1.19,-1.66,-3.86,.61,1.22],["Nước",-.44,1.26,.025,-.42,.316,1.886],
		["Dãy cửa",-3.4,1.53,-1.09,.191,1.43,2.67],["Phía sau",5.8,4.8,-9.,0,1.,-.83]]

func build_plan():
	layer="walls"
	at(0,0,0)
	box(0,-.112,0,8.32,.254,5.46,"907f6a",STONE,.018)
	box(0,.014,0,7.85,.017,5.09,"b78e5d",WOOD)
	for j in 12:box(0,.025,-2.135+j*.389,7.72,.008,.018,"856444",WOOD)
	for s in [-1,1]:
		for k in [-1,1]:
			var h=2.66+.491*k
			base(s*width,h*.5,k*depth,.233,h,.237,trim,WOOD,.014)
			box(s*width,.181,k*depth,.296,.362,.292,"968368",STONE,.015)
	# South sash band and the taller door at the gate end.
	at(0,0,depth)
	base(-1.143,.39,0,5.505,.78,.208,COOP_RED,WOOD,.012)
	base(-1.143,2.696,0,5.505,.857,.208,WHITEWASH,WOOD,.011)
	base(3.651,1.553,0,.489,3.106,.208,WHITEWASH,WOOD,.012)
	box(2.5,2.726,0,1.805,.769,.21,WHITEWASH,WOOD,.012)
	for i in 3:
		var x=-2.959+i*1.816
		pane(x,1.516,0,1.762,1.526)
		hit(x,1.522,0,1.801,1.498,.114)
		for j in [-1,1]:box(x+.287*j,1.527,.012,.043,1.509,.093,trim,WOOD,.005)
		box(x,1.538,.02,1.761,.063,.132,trim,WOOD,.006)
		for dx in [-.865,.865]:box(x+dx,1.529,0,.091,1.514,.257,EDGE,WOOD,.009)
		box(x,2.686,.105,1.528,.486,.07,"362e22",WOOD,.008)
		for j in 4:box(x,2.521+.109*j,.17,1.524,.075,.133,"7e7057",WOOD,.009)
	for y in [.769,2.267]:box(-1.147,y,.055,5.58,.129,.343,EDGE,WOOD,.014)
	at(0,0,-depth,180.)
	base(0,1.054,0,7.779,2.108,.201,WHITEWASH,WOOD,.009)
	box(0,.195,.104,7.787,.356,.089,COOP_RED,WOOD,.011)
	for j in range(-6,7):box(j*.591,1.218,.106,.061,1.703,.093,trim,WOOD,.007)
	for s in [-1,1]:
		at(width*s,0,0,90.*s)
		hit(0,1.147,0,4.98,2.264,.198)
		for j in 14:
			var x=(j-6.5)*.354
			var h=2.672-x*.19*s
			var lo=.849 if s==-1 and j in [9,10] else 0.
			box(x,(h+lo)*.5,0,.354,h-lo,.193,WHITEWASH,WOOD,.006)
			box(x,h-.016,0,.353,.152,.146,WHITEWASH,WOOD)
			if lo==0.:box(x,.194,.101,.354,.349,.07,COOP_RED,WOOD,.006)
		box(0,1.867,-.103,5.04,.115,.112,PINE_STAIN,WOOD,.011)
	rooms.append([Rect2(-width,-depth,2.*width,2.*depth),0,"Nhà gà"])
	for x in [-1.94,1.94]:
		at(x,0,0)
		lamps_at[0].append(Vector2(x,0.))
		tag_item("hen_light","Đèn chụp trại","light",x,"enamel",SOURCE+"build_plan")
		box(0,2.37,0,.047,.486,.05,IRON,METAL)
		box(0,2.113,0,.361,.094,.349,EDGE,METAL,.021)
		box(0,2.041,0,.147,.117,.148,BULB,CHINA,.024,1.24)
		emitter(0,1.946,0,4.3,1.21,1)
		end_item()

func build_roofs():
	layer="roof"
	at(0,2.676,0)
	frame.basis=Basis(Vector3.RIGHT,-atan(.19))
	box(0,.033,0,8.731,.164,6.287,EDGE,METAL,.017)
	box(0,.122,0,8.827,.062,6.344,TIN,METAL,.009)
	for j in range(-10,11):box(.425*j,.169,0,.043,.057,6.323,"647a79",METAL,.005)
	for s in [-1,1]:
		box(4.331*s,.016,0,.154,.245,6.35,EDGE,METAL,.012)
		box(0,.013,s*3.077,8.564,.227,.155,EDGE,WOOD,.012)
	for j in range(-5,6):
		box(j*.752,-.118,0,.12,.163,6.064,"846045",WOOD,.01)
	box(0,-.209,-3.098,8.731,.135,.177,PAIL,METAL,.013)
	layer="walls"
	at(width+.215,0,-depth-.413)
	box(0,.971,0,.113,1.811,.123,TIN,METAL,.011)
	box(0,.112,-.141,.147,.135,.381,PAIL,METAL,.012)
	box(0,1.905,-.052,.147,.22,.232,TIN,METAL,.014)
	for h in [.312,1.47]:box(0,h,.143,.144,.077,.436,EDGE,METAL)

func build_entry():
	layer="outside"
	at(entrance,0,depth)
	for s in [-1,1]:
		base(s*.897,1.189,.061,.166,2.378,.296,COOP_RED,WOOD,.013)
	box(0,2.351,.106,2.081,.171,.346,COOP_RED,WOOD,.012)
	box(0,.012,.53,1.862,.061,.922,"aea18a",STONE,.016)
	box(0,2.789,.141,2.291,.527,.13,EDGE,WOOD,.019)
	word("EGGS",0,2.792,.217,.06,trim,0.)
	for s in [-1,1]:
		box(.888*s,2.767,.221,.129,.189,.048,"f5d7aa",CHINA,.018)
	# Open service door against the eastern return.
	at(3.309,0,2.403,-90.)
	base(-.745,1.141,0,1.482,2.194,.102,COOP_RED,WOOD,.011)
	for y in [.251,1.972]:box(-.745,y,.053,1.413,.135,.077,"b96747",WOOD,.01)
	box(-1.332,1.119,.084,.087,.255,.122,IRON,METAL,.013)

func build_wing():
	layer="outside"
	at(-width,0,1.062,-90.)
	tag_item("hen_hatch","Cửa thả gà","utility","run","lift",SOURCE+"build_wing")
	for s in [-1,1]:
		box(s*.417,.837,.118,.091,1.674,.104,EDGE,WOOD,.009)
	box(0,1.247,.125,.728,.793,.124,COOP_RED,WOOD,.011)
	box(0,.849,.176,.821,.089,.108,PINE_STAIN,WOOD,.007)
	box(0,1.62,.198,.203,.062,.099,IRON,METAL)
	box(0,.197,0,.733,.386,.261,PINE_STAIN,WOOD,.009)
	frame=frame.translated_local(Vector3(0,.202,.69)).rotated_local(Vector3.RIGHT,.291)
	# The first 80 mm of the ramp are let into the sill. The wall
	# already covers the joint. Keep the same toe and visible tread.
	box(0,0,0,.581,.057,1.36,"9f8057",WOOD,.008)
	hit(0,0,.04,.581,.057,1.28)
	for i in 6:box(0,.047,.217*i-.57,.647,.052,.061,"c49a64",WOOD,.007)
	end_item()
	for j in [-1,1]:
		at(-6.397,0,2.324*j)
		for dx in [-2.22,0.]:base(dx,.66,0,.147,1.367,.156,"96714c",WOOD,.012)
		chicken_wire()
	at(-8.617,0,0,-90.)
	chicken_wire()
	at(-6.547,0,.024)
	box(0,.003,0,3.75,.021,3.955,"b0925d",STONE)
	for j in 13:box(-1.39+fmod(j*1.791,2.69),.02,1.51*cos(j*1.3),.581,.024,.304,"a28354",STONE)

func chicken_wire():
	hit(0,.606,0,4.543,1.176,.106)
	for y in [.118,1.224]:box(0,y,0,4.571,.116,.097,"87664a",WOOD,.008)
	for j in 6:box(0,.269+.163*j,0,4.533,.025,.024,TIN,METAL)
	for j in range(-9,10):box(j*.231,.679,0,.023,1.031,.027,TIN,METAL)

func age_lot():
	layer="story"
	at(entrance,0,depth+.312)
	box(0,2.807,0,1.919,.45,.054,"c19b6a",WOOD,.011)
	word("SOLD OUT",0,2.808,.04,.033,"6f3727",0.)
	at(2.74,.025,depth+.821,18.)
	for j in 3:
		box((j-1)*.196,.024,.21*cos(j*3.),.298,.024,.217,"b79d6c",PACK,.005)
	layer="wear"
	at(-2.951,0,depth+.231)
	for y in [1.28,1.79]:
		frame.basis=Basis(Vector3.BACK,(y-1.46)*.53)
		box(0,y,0,2.117,.164,.078,PINE_STAIN,WOOD,.009)
	layer="greenery"
	at(-3.923,0,depth+.424)
	for j in 8:box(.346*j,.122,.11*cos(j*3.1),.395,.293+.18*sin(j*1.61),.521,MOSS,CLOTH,.021)

func fit():
	fitted=true
	layer="decor"
	at(-1.146,0,-2.066)
	tag_item("hen_nests","Dãy ổ trứng","utility","lay","pine",SOURCE+"fit")
	hit(0,.708,.077,3.731,1.43,1.036)
	box(0,.893,-.296,3.764,1.136,.09,"5c3c27",WOOD,.007)
	for s in [-1,1]:
		for z in [-.228,.283]:box(1.731*s,.192,z,.112,.364,.112,PINE_STAIN,WOOD,.009)
	for i in 7:box((i-3)*.61,.886,.053,.073,1.148,.694,"b27a46",WOOD,.008)
	for y in [.326,.887]:
		box(0,y,.056,3.767,.087,.74,OAK,WOOD,.009)
		box(0,y+.093,.41,3.702,.15,.076,PINE_STAIN,WOOD,.012)
		box(0,y-.03,.604,3.77,.083,.116,OAK,WOOD,.009)
		for j in range(-2,3,2):box(j*.789,y-.075,.388,.069,.066,.517,WALNUT,WOOD,.007)
		for j in 6:
			var x=(j-2.5)*.61
			box(x,y+.103,.075,.522,.117,.529,HAY,CLOTH,.019)
			for i in 4:box(x+.169*cos(i*2+j),y+.142,.116+.179*sin(i*2+j),.148,.073,.096,"ebc372",WOOD,.009)
			if j%3!=1:
				for s in [-1,1]:egg(x+s*.072,y+.189,.231+.034*s)
	box(0,1.477,.055,3.901,.143,.833,OAK,WOOD,.017)
	end_item()
	at(-3.261,0,-.31,90.)
	tag_item("hen_roost","Giàn đậu","utility","roost","ash",SOURCE+"fit")
	hit(0,.441,0,1.853,.891,1.166)
	for s in [-1,1]:
		box(s*.724,.523,-.418,.102,1.038,.111,WALNUT,WOOD,.011)
		var saved=frame
		frame=frame.translated_local(Vector3(.724*s,.628,.052)).rotated_local(Vector3.RIGHT,.657)
		box(0,0,0,.093,.133,1.251,OAK,WOOD,.009)
		frame=saved
		box(s*.724,.159,.499,.109,.322,.109,WALNUT,WOOD,.009)
	for i in 3:box(0,1.041-i*.322,-.381+i*.414,1.794,.101,.113,PINE_STAIN,WOOD,.021)
	end_item()
	at(2.166,0,-1.962)
	grading()
	# Keep the grading record separate so Studio can show both objects.
	at(1.744,1.693,-depth+.147)
	tag_item("hen_record","Sổ giao trứng","decor","tally","1996",SOURCE+"fit")
	box(0,0,0,.73,.81,.073,PINE_STAIN,WOOD,.014)
	box(0,-.027,.054,.664,.691,.035,"eae1c2",PACK,.006)
	box(0,.327,.079,.296,.107,.058,IRON,METAL,.008)
	word("JUN",0,.211,.082,.024,COOP_RED,0.)
	for i in 6:
		var y=.087-.07*i
		box(0,y,.076,.578,.012,.012,"819084",PACK)
		for k in 2:box(-.195+.236*k,y+.024,.084,.12+.053*cos(i+2*k),.019,.012,EDGE,PACK)
		if i<4:box(.226,y+.026,.084,.069,.024,.012,COOP_RED,PACK)
	end_item()
	at(-1.41,0,-.939)
	for j in 23:
		var px=1.58*cos(j*1.763)
		var pz=.138+.224*sin(j*4.56)
		at(px-1.41,.03,pz-.939,j*67.)
		box(0,0,0,.128+(.035*(j%3)),.012,.036,HAY if j%3 else "a7743d",WOOD)
	at(-.42,0,1.779)
	tag_item("hen_bell","Bình nước úp","utility","drink","enamel",SOURCE+"fit")
	hit(0,.414,0,.606,.787,.606)
	plate(.091,.126,.32,COOP_RED)
	plate(.153,.03,.281,"749695")
	plate(.39,.531,.198,PAIL)
	plate(.651,.06,.216,"687779")
	plate(.699,.063,.166,PAIL)
	for s in [-1,1]:box(s*.103,.769,0,.026,.126,.028,IRON,METAL)
	box(0,.836,0,.234,.027,.031,IRON,METAL)
	end_item()
	at(-2.295,0,1.894)
	tag_item("hen_feed","Máng ngũ cốc","utility","grain","zinc",SOURCE+"fit")
	hit(0,.253,0,1.587,.472,.384)
	for s in [-1,1]:
		box(s*.743,.223,0,.082,.414,.439,EDGE,WOOD,.009)
		box(0,.176,s*.173,1.465,.173,.047,TIN,METAL,.007)
	box(0,.154,0,1.454,.089,.341,HAY,CLOTH)
	box(0,.422,0,1.521,.067,.073,PINE_STAIN,WOOD,.008)
	end_item()

func egg(x,y,z):
	box(x,y,z,.082,.102,.077,"fae4bd",CHINA,.023)
	box(x,y+.043,z,.059,.043,.058,"ffe9c5",CHINA,.013)

func grading():
	tag_item("hen_grade","Bàn phân trứng","utility","gather","cedar",SOURCE+"grading")
	hit(0,.48,0,2.443,.944,.851)
	for s in [-1,1]:
		for z in [-.314,.314]:box(1.063*s,.458,z,.139,.878,.13,PINE_STAIN,WOOD,.011)
		box(0,.778,.301*s,2.243,.146,.115,OAK,WOOD,.009)
	box(0,.908,0,2.415,.112,.839,OAK,WOOD,.013)
	box(0,.289,0,2.217,.089,.607,OAK,WOOD,.01)
	for j in 3:
		var x=j*.726-.727
		box(x,.531,0,.66,.376,.486,"987048",WOOD,.009)
		for k in 3:box(x,.404+k*.122,.238,.651,.098,.066,"c4955e",WOOD,.009)
		box(x,.554,.281,.219,.087,.023,trim,PACK)
	for i in 2:
		var x=-.734+i*.77
		box(x,.994,.126,.673,.061,.373,"b7ab83",PACK,.019)
		for j in 5:
			for k in 2:
				if i==0 or j+k<2:egg(x+(j-2)*.121,1.062,.066+.129*k)
				else:box(x+(j-2)*.121,1.033,.066+.129*k,.079,.02,.082,"948465",PACK,.007)
		box(x,1.133,-.081,.67,.295,.06,"dfce9b",PACK,.009)
		box(x,1.146,-.046,.403,.097,.023,"ac5a39",PACK,.006)
	box(.849,1.104,0,.419,.283,.371,EDGE,METAL,.021)
	box(.849,1.316,0,.117,.181,.141,IRON,METAL,.011)
	box(.849,1.436,0,.457,.072,.389,PAIL,METAL,.016)
	egg(.857,1.518,.104)
	box(.849,1.116,.187,.272,.188,.027,WHITEWASH,CHINA,.021)
	var bench=frame
	frame=bench.translated_local(Vector3(.867,1.141,.204)).rotated_local(Vector3.BACK,-.49)
	box(0.,0.,0.,.021,.102,.017,COOP_RED,METAL)
	frame=bench
	box(.849,1.105,.213,.038,.036,.021,WALNUT,METAL,.005)
	for j in range(-3,4):box(.849+j*.029,1.172-.003*j*j,.205,.011,.027,.012,IRON,METAL)
	end_item()

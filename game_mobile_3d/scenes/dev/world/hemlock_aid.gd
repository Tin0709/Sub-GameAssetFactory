extends "homestead.gd"
## Juniper • the walk-in summer infirmary. After the evacuation, the
## bunkhouse takes overflow patients and intake moves to the porch.
const AidTools=preload("medical_kit.gd")
const JUNIPER="295749"
const OXIDE="8b4035"
const SYRUP="ac754b"
const AID_SRC="../../world/hemlock_aid.gd::"

func build_lot(id:String,defer_fit:=false):
	super.build_lot(id,defer_fit)
	stops=[["Hiên",0.,6.5],["Tiếp nhận",2.,0.],["Phòng khám",-1.85,-1.35],["Bồn rửa",-2.48,1.51]]
	yaw_stops=[0.,0.,90.,90.]
	shots=[["Juniper",0.,10.,4.3,0.,.4,0.],["Phòng trực",0.,1.61,2.64,0.,1.,-2.],["Bàn khám",-1.68,1.51,.28,-2.94,.81,-1.42],["Túi cứu hộ",1.82,1.38,-.193,2.43,.954,-1.18],["Bảng trực",1.23,1.64,-1.79,1.84,1.67,-3.],["Hiên",.7,1.67,7.8,0.,1.95,3.4]]

func build_plan():
	trim=JUNIPER
	paper="dfd5b7"
	accent=OXIDE
	envelope([[-2.855,1.42,1.11],[0.,1.82],[2.74,1.59,1.04]],[[2.9,1.51,1.45]], [[-1.34,1.47,1.62]], [[1.13,2.25,1.24]])
	cap()
	zone(-2.59,0.,3.42,6.5,"Phòng khám")
	zone(1.71,0.,5.18,6.5,"Tiếp nhận")
	layer="walls"
	at(0,0,0)
	# Roll flooring on the wet side of the room, including the sink bay.
	box(-2.492,.013,0,3.186,.022,6.073,"9aa99a",PLASTIC)
	box(-.858,.013,0,.082,.023,6.073,"af9167",METAL)

func build_roofs():
	gable(0.,0.,4.82,3.76,3.237,1.92,OXIDE,9)
	for s in [-1,1]:
		at(s*4.405,0,0,90.*s)
		box(0,3.837,0,1.073,.661,.114,JUNIPER,WOOD,.014)
		for i in 4:box(0,3.614+i*.151,.084,.919,.071,.119,"cba376",WOOD,.009)
	# Shallow corrugated shed canopy, with a raised sign on the fascia.
	at(0,0,0)
	for i in 4:
		box(0,2.924-i*.088,3.529+.443*i,4.82,.159,.444,JUNIPER,RIB,.009)
	box(0,2.569,5.035,4.88,.169,.157,"654533",WOOD,.012)
	box(0,2.666,5.159,3.68,.641,.126,JUNIPER,WOOD,.014)
	box(0,2.666,5.244,3.56,.536,.056,"f5e5bb",WOOD,.01)
	word("FIRST AID",.24,2.666,5.284,.051,JUNIPER,0.)
	# Old camp emblem: a white fir on green.
	box(-1.407,2.666,5.289,.43,.433,.037,JUNIPER,WOOD)
	for i in 3:box(-1.407,2.585+i*.102,5.319,.314-i*.102,.108,.024,CREAM,WOOD)

func build_entry():
	layer="outside"
	at(0,0,0)
	box(0,-.121,4.193,4.604,.266,1.466,"9d917c",STONE,.013)
	for s in [-1,1]:
		base(2.077*s,1.264,4.78,.224,2.506,.227,JUNIPER,WOOD,.011)
		box(2.077*s,.254,4.78,.324,.496,.333,"85735c",BLOCK,.01)
		box(2.077*s,2.514,4.18,.228,.156,1.606,"654533",WOOD)
		box(2.076*s,2.326,4.78,.301,.185,.298,"dfbb86",WOOD,.009)
		# Board and batten shutters flank the outer windows.
		at(s*3.947,0,depth+.229)
		box(0,1.762,0,.268,1.56,.069,JUNIPER,WOOD,.009)
		for y in [1.17,2.36]:box(0,y,.054,.265,.099,.042,"577760",WOOD)
		at(0,0,0)
	box(0,2.653,4.145,.516,.184,.294,IRON,METAL,.012)
	box(0,2.505,4.145,.411,.117,.21,BULB,CHINA,.022,1.45)
	emitter(0,2.337,4.39,4.13,1.28,3)
	box(0,.021,3.946,1.504,.018,.747,"564738",RIB)
	# Emergency litter kept off the ground by two steel brackets.
	at(1.429,0,3.589)
	tag_item("juniper_litter","Cáng cứu hộ gấp","utility","porch","canvas",AID_SRC+"build_entry")
	for x in [-.168,.168]:
		box(x,1.167,0,.069,2.236,.072,SYRUP,WOOD,.01,0.,true)
	box(0,1.164,0,.281,1.726,.111,"83815a",CLOTH,.018)
	for y in [.62,1.74]:
		box(0,y,-.082,.55,.073,.221,IRON,METAL)
		box(0,y,.065,.419,.086,.038,"573f2a",CLOTH)
		box(.084,y,.089,.105,.105,.023,"d59b4d",METAL)
	end_item()

func build_wing():
	layer="outside"
	at(0,0,-depth,180.)
	box(0,3.,.558,9.68,.146,.144,"65645d",METAL)
	for x in [-4.06,4.06]:
		box(x,1.492,.56,.135,2.94,.135,"716d63",METAL)
		for y in [.436,2.51]:box(x,y,.369,.153,.096,.441,IRON,METAL)
		box(x,.132,.792,.144,.135,.578,"716d63",METAL)
	# Sink drain drops beside the rear inspection hatch.
	box(2.76,.611,.235,.117,1.16,.148,"676052",METAL)
	box(2.76,1.343,.273,.57,.749,.272,"657572",METAL,.021)
	box(2.76,1.343,.419,.492,.676,.047,"97a09a",METAL,.01)
	for i in 4:box(2.76,1.54-i*.053,.453,.321,.023,.035,IRON,METAL)

func age_lot():
	layer="story"
	at(2.74,0,depth+.355)
	for y in [1.212,1.91]:
		box(0,y,0,2.339,.226,.098,SYRUP,WOOD,.013)
		for x in [-1.057,1.057]:box(x,y,.056,.041,.041,.018,IRON,METAL)
	box(.33,1.558,.106,1.663,.73,.118,OXIDE,WOOD,.011)
	word("BEDS",.33,1.678,.18,.036,CREAM,0.)
	word("LAUREL",.33,1.422,.18,.028,CREAM,0.)
	at(-1.527,0,4.078)
	box(0,.211,0,.773,.391,.624,"91704b",WOOD,.013)
	box(0,.438,0,.815,.079,.662,"b29163",WOOD,.009)
	box(0,.232,.321,.529,.174,.023,CREAM,CLOTH)
	word("GAUZE",0,.234,.345,.016,JUNIPER,0.)

func fit():
	fitted=true
	layer="decor"
	at(0,0,0)
	AidTools.exam(self,-2.94,-1.42,0.,JUNIPER)
	AidTools.curtain(self,-.746,-1.844,90.,"89b5a0")
	AidTools.trolley(self,-3.716,.444,90.)
	AidTools.sink(self,-3.741,1.79,90.)
	AidTools.cabinet(self,-1.518,2.699,180.)
	AidTools.waiting(self,3.706,1.187,-90.,"965338")
	AidTools.water(self,3.628,2.688,-90.)
	intake()
	duty()

func intake():
	at(2.17,.003,-1.179)
	tag_item("juniper_intake","Bàn ghi sổ","office","intake","oak",AID_SRC+"intake")
	hit(0,.388,0,1.984,.776,.836)
	for x in [-.887,.887]:
		for z in [-.32,.32]:box(x,.356,z,.107,.711,.107,"68442b",WOOD,.009,0.,true)
	box(0,.494,.302,1.721,.366,.066,JUNIPER,WOOD)
	box(0,.74,0,1.985,.086,.838,SYRUP,WOOD,.019)
	box(-.412,.805,0,.403,.043,.578,"643f2b",WOOD,.006)
	box(-.412,.836,0,.352,.024,.536,"e2d8ba",CLOTH)
	for i in 6:box(-.417,.851,-.163+i*.061,.266,.009,.011,JUNIPER,WOOD)
	box(-.152,.798,.038,.023,.027,.344,OXIDE,WOOD)
	end_item()
	at(2.615,.786,-1.189)
	tag_item("juniper_kit","Túi cứu hộ đường rừng","utility","intake","canvas",AID_SRC+"intake")
	box(0,.147,0,.551,.293,.32,OXIDE,CLOTH,.039)
	box(0,.144,.174,.374,.204,.084,"b85639",CLOTH,.019)
	for s in [-1,1]:
		box(s*.211,.152,0,.042,.309,.333,"604132",CLOTH)
		box(s*.114,.329,0,.048,.097,.052,IRON,PLASTIC)
	box(0,.385,0,.269,.039,.052,IRON,PLASTIC,.008)
	word("AID",0,.141,.229,.017,CREAM,0.)
	end_item()
	at(2.03,.003,-2.112)
	tag_item("juniper_chair","Ghế trực","office","intake","oak",AID_SRC+"intake")
	hit(0,.376,0,.501,.752,.511)
	for x in [-.204,.204]:
		for z in [-.211,.211]:
			var h=.879 if z<0. else .43
			box(x,.5*h,z,.061,h,.062,"68442b",WOOD,.006)
	box(0,.44,0,.518,.092,.512,SYRUP,WOOD,.013)
	box(0,.804,-.211,.493,.201,.078,SYRUP,WOOD,.009)
	end_item()

func duty():
	at(1.813,1.678,-3.022)
	tag_item("juniper_duty","Lịch trực và thẻ y tế","office","wall","july",AID_SRC+"duty")
	box(0,0,0,2.219,1.269,.129,SYRUP,WOOD,.016)
	box(0,0,.078,2.11,1.165,.054,JUNIPER,WOOD)
	word("JULY 1996",0,.367,.118,.032,CREAM,0.)
	for i in 4:
		var x=(i-1.5)*.479
		box(x,-.144,.124,.387,.554,.026,["f4dfb9","e1c48a","d3dfc4","d3e7e6"][i],CLOTH)
		for j in 4:box(x,-.017-j*.078,.145,.269-((i+j)%3)*.051,.026,.013,JUNIPER,CLOTH)
		box(x,.093,.157,.044,.048,.042,OXIDE,METAL)
	end_item()

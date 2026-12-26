extends "homestead.gd"
## The two walk-up counters share a staff hall but keep food and gear apart.
const SOURCE="../../world/clubhouse.gd::"
const FIR="255449"
const STRIPE="ac3e2b"
const IVORY="f1e4bf"
const MUSTARD="eeb346"

func build_lot(id:String,defer_fit:=false):
	super.build_lot(id,defer_fit)
	stops=[["Hiên",0.,4.68],["Kho gậy",-2.43,.16],["Bếp",2.63,.18],["Quầy vé",-2.7,1.46]]
	yaw_stops=[0.,0.,0.,180.]
	shots=[["Sân bóng",11,4,17,0,2,2],["Thuê gậy",-3.65,1.56,6.,-2.73,1.37,2.75],["Bếp",1.4,1.6,-1.29,3.,1.17,2.26],["Dụng cụ",-1.56,1.57,1.42,-3.5,1.3,-2.5]]

func build_plan():
	trim=IVORY
	accent=FIR
	paper="d9c595"
	envelope([],[[2.6,1.57,1.54]],[[1.57,1.27,1.35]],[[.61,2.43,1.13]])
	for side in [-1,1]:
		wall_run(side*1.12,0,90,depth*2-.332,[-.18])
	cap()
	zone(-3.09,0,3.94,6.26,"Kho gậy")
	zone(0,0,2.24,6.26,"Hành lang")
	zone(3.09,0,3.94,6.26,"Bếp")

func facade(x,z,yaw:float,half:float,holes:Array)->void:
	if yaw!=0.:
		super.facade(x,z,yaw,half,holes)
		return
	at(0,0,depth)
	cladding(0,2.36,3.05,1.68)
	box(0,2.448,0,1.998,.183,.46,IVORY,WOOD,.016)
	for side in [-1,1]:
		var cx=side*2.94
		for span in [[.84,1.59],[4.29,width-.188]]:
			var center=side*(span[0]+span[1])*.5
			cladding(center,0,3.05,span[1]-span[0])
			hit(center,1.5,0,span[1]-span[0],3.,.29)
		box(side*.931,1.182,0,.182,2.36,.429,IVORY,WOOD,.016)
		cladding(cx,0,.96,2.7)
		cladding(cx,2.17,3.05,2.7)
		hit(cx,1.5,0,2.7,3.,.29)
		for edge in [-1,1]:
			box(cx+edge*1.426,1.562,0,.157,1.252,.403,IVORY,WOOD,.013)
		box(cx,2.268,0,3.112,.213,.524,FIR,METAL,.017)
		box(cx,.992,.129,3.11,.118,.922,OAK,WOOD,.012)
		box(cx,1.023,.59,3.137,.081,.066,MUSTARD,METAL,.007)
		hit(cx,.91,.392,3.11,.266,.414)
		for j in 3:box(cx,2.148-.058*j,.126,2.69,.051,.068,"a2a9a4",METAL,.006)

func build_entry():
	layer="roof"
	at(0,0,depth)
	for j in 5:
		box(0,3.142-.064*j,.25+.5*j,10.79,.136,.5,FIR,RIB,.008)
	layer="outside"
	box(0,-.04,1.15,10.69,.117,2.31,"bfb7a4",STONE,.009)
	box(0,2.632,2.338,10.795,.502,.258,FIR,WOOD,.012)
	box(0,2.366,2.368,10.827,.072,.297,MUSTARD,METAL,.008)
	for x in [-5.,-1.177,1.177,5.]:
		base(x,1.193,2.27,.225,2.386,.236,IVORY,WOOD)
		box(x,.385,2.27,.339,.77,.343,FIR,WOOD,.014)
		box(x,.807,2.27,.394,.09,.402,MUSTARD,WOOD,.009)
	for side in [-1,1]:
		var x=side*3.06
		word("BAT RENTAL" if side<0 else "HOT DOGS",x,2.641,2.482,.042,IVORY,0.)
		box(x,2.8,1.24,1.026,.123,.366,IRON,METAL,.013)
		box(x,2.716,1.24,.954,.084,.299,BULB,CHINA,.017,1.28)
		emitter(x,2.36,1.24,3.82,1.12,3)
	box(0,3.048,2.516,2.99,1.167,.164,IVORY,WOOD,.026)
	box(0,3.048,2.612,2.845,1.036,.063,STRIPE,WOOD,.013)
	word("FORK",0,3.254,2.658,.063,IVORY,0.)
	word("BALL CLUB",0,2.812,2.66,.041,MUSTARD,0.)

func build_wing():
	layer="outside"
	at(7.73,0,1.37,90.)
	preload("backyard.gd").picnic(self)
	at(width+.191,1.55,1.76,90.)
	tag_item("ball_menu","Bảng giá giải đấu","utility","lunch","chalk",SOURCE+"build_wing","Sân sau")
	box(0,0,0,1.84,1.47,.099,OAK,WOOD,.016)
	box(0,0,.063,1.711,1.331,.045,FIR,WOOD,.007)
	word("SPECIALS",0,.476,.097,.029,MUSTARD,0.)
	box(0,.306,.095,1.42,.03,.015,IVORY,WOOD)
	for j in 3:
		word(["DOG   1.00","SODA   .50","COMBO 1.25"][j],0,.136-.302*j,.103,.022,IVORY,0.)
	end_item()
	at(0,1.51,-depth-.193,180.)
	box(0,0,0,2.94,1.712,.108,FIR,WOOD,.014)
	for h in [-.827,.827]:box(0,h,.068,3.013,.104,.046,MUSTARD,WOOD,.009)
	word("COUNTY",0,.417,.077,.058,IVORY,0.)
	word("CHAMPS",0,-.004,.077,.046,IVORY,0.)
	word("1989  1993",0,-.49,.078,.036,MUSTARD,0.)

func age_lot():
	layer="story"
	at(0,0,depth)
	for s in [-1,1]:
		for j in 3:box(s*2.94,1.232+j*.325,.248,3.114,.265,.107,["946142",WALNUT,OAK][j],WOOD,.015)
	box(2.94,1.547,.334,1.89,.476,.051,"d7c698",CLOTH,.004)
	word("CLOSED",2.94,1.547,.375,.041,STRIPE,0.)

func fit():
	fitted=true
	layer="decor"
	at(0.,1.59,-2.914)
	tag_item("club_schedule","Lịch thi đấu","utility","notice","season",SOURCE+"fit")
	box(0,0,0,1.664,1.257,.078,WALNUT,WOOD,.013)
	box(0,0,.043,1.522,1.133,.035,"a97443",WOOD)
	for j in 3:
		var x=.475*(j-1)
		var h=.27 if j==1 else .314
		box(x,h,.076,.417,.428,.014,IVORY,CLOTH)
		word(["JUN","JUL","AUG"][j],x,h+.128,.092,.013,STRIPE,0.)
		for r in 4:box(x,h+.052-r*.062,.091,.297-(j+r)%3*.029,.023,.012,IRON,METAL)
	box(-.23,-.257,.089,.896,.372,.023,FIR,CLOTH)
	word("AWAY",-.23,-.257,.114,.027,IVORY,0.)
	box(.471,-.243,.086,.383,.444,.018,STRIPE,CLOTH)
	word("96",.471,-.251,.114,.025,IVORY,0.)
	end_item()
	at(-3.,0,-2.615)
	rack()
	at(-4.521,0,.07,90.)
	lockers()
	at(-2.91,0,2.392,180.)
	counter(false)
	at(2.91,0,2.392,180.)
	counter(true)
	at(3.086,0,-2.461)
	prep()

func rack():
	tag_item("club_bats","Giá gậy bóng chày","utility","wall","oak",SOURCE+"rack")
	base(0,.093,0,3.12,.186,.484,FIR,WOOD)
	for side in [-1,1]:box(side*1.484,.6,0,.152,.89,.36,OAK,WOOD,.01)
	for i in 11:
		var x=(i-5)*.254
		if i in [3,9]:continue
		var c=[OAK,"dda663","c57243"][i%3]
		box(x,.424,0,.087,.476,.085,c,WOOD,.013)
		box(x,.677,0,.067,.038,.066,c,WOOD,.009)
		box(x,.811,0,.046,.232,.046,IRON if i%2 else STRIPE,CLOTH,.006)
		box(x,.943,0,.073,.039,.073,c,WOOD,.006)
		box(x,.35,.044,.054,.108,.008,IVORY,CLOTH)
	box(0,.688,.126,3.077,.103,.082,OAK,WOOD,.013)
	box(0,1.097,0,3.128,.119,.493,OAK,WOOD,.016)
	for i in 5:
		at_helmet((i-2)*.554,FIR if i<3 else STRIPE)
	hit(0,.816,0,3.12,1.261,.484)
	end_item()

func at_helmet(x,c):
	box(x,1.252,0,.32,.19,.341,c,METAL,.041)
	box(x,1.366,0,.25,.084,.259,c,METAL,.026)
	box(x,1.231,.196,.359,.043,.16,c,METAL,.013)
	box(x,1.306,.172,.064,.079,.012,IVORY,METAL)
	box(x+.16,1.221,.012,.046,.128,.149,c,METAL,.009)

func lockers():
	tag_item("club_lockers","Tủ đội bóng","utility","club","home",SOURCE+"lockers")
	base(0,1.,0,2.76,2.,.55,"273e3d",METAL)
	for j in 5:
		var x=(j-2)*.546
		box(x,1.,.3,.52,1.911,.062,"538073",METAL,.013)
		for i in 4:box(x,1.771-i*.07,.337,.327,.035,.02,FIR,METAL)
		box(x+.16,.977,.354,.056,.187,.067,IRON,METAL,.01)
		box(x,1.343,.34,.235,.15,.018,IVORY,METAL,.005)
		word(str(10+j),x,1.341,.359,.014,FIR,0.)
	end_item()

func counter(food:bool):
	tag_item("club_grill" if food else "club_till","Lò xúc xích" if food else "Quầy cho thuê","utility","staff","base",SOURCE+"counter")
	base(0,.458,0,2.99,.916,.791,FIR if not food else STRIPE,WOOD)
	box(0,.941,0,3.056,.071,.803,"b7b4a6",METAL,.012)
	for i in 4:
		var x=(i-1.5)*.731
		box(x,.477,.405,.693,.737,.039,"406256" if not food else "913322",WOOD,.01)
		box(x,.778,.447,.211,.048,.06,IVORY,METAL,.008)
	if food:
		box(-.51,1.071,0,1.21,.189,.648,IRON,METAL,.021)
		for i in 7:
			var z=(i-3)*.085
			box(-.51,1.19,z,1.093,.075,.075,"bec4bc",METAL,.023)
			if i<5:
				for j in 3:box(-.51+(j-1)*.329,1.249,z+.043,.3,.078,.072,"aa522b",CLOTH,.021)
		for s in [-1,1]:
			box(-.51+s*.567,1.395,-.26,.052,.559,.056,IRON,METAL)
			box(.7+s*.116,1.11,0,.142,.265,.143,STRIPE if s<0 else MUSTARD,CHINA,.021)
			box(.7+s*.116,1.276,0,.068,.068,.071,IVORY,CHINA,.011)
		box(-.51,1.668,0,1.24,.109,.681,STRIPE,METAL,.021)
		word("HOT",-.51,1.667,.352,.013,IVORY,0.)
	else:
		box(.46,1.073,0,.675,.193,.522,"d6bf9f",METAL,.011)
		box(.46,1.263,-.123,.675,.195,.229,"b4ab92",METAL,.014)
		box(.46,1.268,0,.51,.113,.02,INK,METAL)
		word("1.00",.46,1.267,.015,.012,"90cb83",0.)
		for j in 6:
			for i in 3:box(.21+j*.1,1.192,.044+i*.081,.074,.043,.064,STRIPE if j==5 else IRON,METAL,.005)
		for j in 3:box(-.62,1.008+.06*j,.011,.493,.057,.331,IVORY if j!=1 else MUSTARD,CLOTH,.005)
	end_item()

func prep():
	tag_item("club_prep","Chậu rửa và quầy nước","utility","sink","base",SOURCE+"prep")
	base(0,.438,0,3.167,.876,.793,"c8bc9f",METAL)
	box(0,.927,0,3.238,.114,.87,"a4a49b",METAL,.017)
	box(-.74,.99,0,1.167,.023,.629,IRON,METAL,.009)
	box(-.74,1.218,-.306,.07,.469,.077,IRON,METAL,.009)
	box(-.74,1.434,-.147,.07,.074,.393,IRON,METAL,.009)
	for j in 4:
		var x=(j-1.5)*.767
		box(x,.469,.418,.742,.714,.056,IVORY,METAL,.014)
		box(x,.741,.466,.178,.071,.056,IRON,METAL,.006)
	box(.71,1.036,0,1.227,.103,.692,IRON,METAL,.012)
	box(.71,1.415,-.233,1.181,.71,.191,STRIPE,METAL,.014)
	box(.71,1.726,.022,1.232,.365,.619,FIR,METAL,.016)
	for i in 4:
		var x=.281+i*.285
		box(x,1.716,.344,.248,.269,.033,[MUSTARD,STRIPE,"457385","aaa661"][i],METAL,.01)
		box(x,1.486,.142,.093,.129,.099,IRON,METAL,.01)
		box(x,1.331,.072,.039,.232,.032,"c7b9a4",METAL)
	end_item()

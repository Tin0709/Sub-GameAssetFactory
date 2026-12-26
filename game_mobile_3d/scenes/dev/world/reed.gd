extends "homestead.gd"
## East landing. The rod rack, live wells and ice doors face different queues.
const SOURCE="../../world/reed.gd::"
const BLUE="244d54"
const RUST_RED="ae4932"
const WHITE="f3e6bd"
const GOLDEN="ecad42"

func build_lot(id:String,defer_fit:=false):
	super.build_lot(id,defer_fit)
	stops=[["Hiên",0.,5.],["Giá cần",-2.32,.36],["Quầy",.05,-.16],["Bể mồi",2.5,1.32]]
	yaw_stops=[0.,90.,0.,-90.]
	shots=[["Mill Road",10,4,20,0,2,2],["Cần câu",-.95,1.54,2.5,-4.22,1.2,.18],["Quầy",-.33,1.59,.92,.14,1.36,-1.8],["Bể mồi",1.6,1.59,1.76,4.02,.84,.71],["Tủ đá",-1.59,1.58,5.54,-3.,1.,4.41]]

func build_plan():
	trim=WHITE
	accent=BLUE
	paper="c49863"
	envelope([[-2.76,2.39,1.25],[0.,1.68],[2.81,2.44,.89]],[[2.63,1.87,1.19]],
		[[-2.47,1.22,1.29]], [[-1.83,1.89,1.26],[1.42,2.32,1.23]])
	cap()
	zone(-2.32,0.,4.64,7.6,"Đồ câu")
	zone(2.32,0.,4.64,7.6,"Mồi sống")

func build_entry():
	super.build_entry()
	layer="outside"
	at(0,0,depth+2.272)
	for x in [-2.61,2.61]:
		box(x,2.97,-.173,.159,1.25,.193,WALNUT,WOOD,.011)
	box(0,3.131,0,6.68,1.198,.179,WHITE,WOOD,.026)
	box(0,3.131,.098,6.5,1.047,.053,BLUE,WOOD,.012)
	word("REEDS",.875,3.364,.145,.081,WHITE,0.)
	word("BAIT  ICE",.887,2.917,.143,.056,GOLDEN,0.)
	at(-1.898,3.134,depth+2.42)
	trout()
	for x in [-3.,3.]:
		at(x,0,depth+1.26)
		box(0,2.541,0,1.03,.136,.302,BLUE,METAL,.011)
		box(0,2.441,0,.908,.083,.235,BULB,CHINA,.014,1.52)
		emitter(0,2.21,0,4.37,1.28,3)

func trout():
	for j in 9:
		var length=[.58,.34,.18,.33,.51,.61,.57,.48,.28][j]
		var x=(j-4)*.222
		box(x,0,0,.223,length,.088,["619998","84ae98"][j%2],WOOD)
		box(x,-length*.38,.054,.223,length*.238,.037,WHITE,WOOD)
		box(x,length*.428,.054,.223,length*.14,.037,GOLDEN,WOOD)
	for s in [-1,1]:
		box(.049,.292*s,0,.39,.182,.071,RUST_RED,WOOD,.015)
	box(.668,.062,.052,.091,.09,.047,INK,METAL)
	box(.897,-.037,.052,.2,.033,.043,BLUE,WOOD)

func build_wing():
	layer="outside"
	at(-2.79,.016,4.58)
	tag_item("ice_locker","Tủ đá cây","utility","porch","twin",SOURCE+"build_wing","Hiên")
	hit(0,.888,0,2.09,1.776,.866)
	box(0,.844,0,2.09,1.626,.846,"e7ddbe",METAL,.039)
	box(0,1.695,0,2.18,.139,.95,RUST_RED,METAL,.021)
	box(0,1.426,.43,1.84,.321,.022,BLUE,METAL)
	word("ICE",0,1.424,.46,.047,WHITE,0.)
	for s in [-1,1]:
		var x=s*.492
		box(x,.736,.429,.934,.97,.06,IRON,METAL,.019)
		box(x,.736,.47,.877,.916,.067,"ddd9c4",METAL,.022)
		for y in [.414,1.071]:box(x+s*.398,y,.517,.167,.061,.061,"9b9987",METAL,.007)
		box(x-s*.317,.792,.546,.063,.258,.093,BLUE,METAL,.009)
		for j in 8:box(x-.35+j*.1,.148,.429,.045,.108,.032,IRON,METAL)
	end_item()

func fit():
	fitted=true
	layer="decor"
	at(.46,0,-1.479)
	tag_item("bait_till","Quầy vé câu","utility","shop","till",SOURCE+"fit")
	hit(0,.48,0,3.83,.96,.817)
	box(0,.454,0,3.727,.889,.759,BLUE,WOOD,.015)
	box(0,.94,0,3.86,.109,.843,OAK,WOOD,.013)
	for j in 3:
		box((j-1)*1.194,.458,.399,1.092,.693,.056,"45706a",WOOD,.01)
	box(-.94,1.097,0,.675,.204,.545,"ccc6ac",METAL,.014)
	box(-.94,1.28,-.146,.625,.192,.203,IRON,METAL,.012)
	box(-.94,1.281,-.038,.487,.116,.019,INK,METAL)
	word("495",-.94,1.282,-.019,.015,"90db90",0.)
	for j in 6:
		for i in 3:box(-1.19+j*.1,1.217,.021+i*.083,.074,.038,.063,RUST_RED if j==5 else IRON,METAL,.005)
	for i in 3:box(.92,1.021+i*.055,0,.429,.054,.301,WHITE if i!=2 else GOLDEN,CLOTH,.004)
	end_item()
	at(-3.99,0,.38,90.)
	rods()
	at(3.95,0,.48,-90.)
	wells()
	at(.68,0,-3.451)
	lures()
	at(3.22,0,-3.451)
	rates()
	at(-3.76,0,-2.87)
	chest(1.23,2)
	at(3.22,0,-3.21)
	furnishing_slot="spools"
	chest(1.716,2)
	at(3.22,.691,-3.078)
	tag_item("line_spools","Cuộn dây câu","utility","stock","nylon",SOURCE+"fit")
	for j in 4:
		var x=(j-1.5)*.375
		for i in range(1+j%2):
			var y=i*.173
			box(x,y+.086,0,.223,.131,.223,["72988c","72988c","ac8e5d","b76345"][j],CLOTH,.028)
			for lip in [.011,.162]:box(x,y+lip,0,.277,.022,.277,BLUE,METAL,.01)
			box(x,y+.086,.11,.131,.074,.016,WHITE,CLOTH)
	end_item()

func lures():
	tag_item("fly_board","Bảng phao và mồi giả","utility","shop","flies",SOURCE+"lures")
	box(0,1.478,0,2.138,1.44,.132,WALNUT,WOOD,.011)
	box(0,1.458,.062,2.024,1.287,.061,"bb9057",WOOD,.006)
	box(0,2.006,.109,2.006,.257,.034,BLUE,WOOD)
	word("TACKLE",0,2.009,.134,.028,WHITE,0.)
	for row in 2:
		for j in 6:
			if j==2+2*row:continue
			var x=(j-2.5)*.315
			var y=1.173+.456*row
			box(x,y+.126,.131,.033,.033,.096,IRON,METAL)
			box(x,y,.164,.208,.319,.026,WHITE,CLOTH,.004)
			box(x,y+.091,.182,.207,.065,.014,RUST_RED if j%2 else BLUE,METAL)
			box(x,y-.031,.196,.034,.168,.026,WALNUT,WOOD)
			box(x,y-.013,.21,.082,.095,.042,[RUST_RED,GOLDEN,BLUE][(j+row)%3],CHINA,.016)
	box(0,.727,.118,2.169,.109,.354,HONEY,WOOD,.009)
	end_item()

func rates():
	tag_item("bait_rates","Bảng giá viết tay","utility","shop","slate",SOURCE+"rates")
	box(0,1.627,0,1.693,1.159,.141,HONEY,WOOD,.011)
	box(0,1.627,.076,1.548,1.008,.049,"243633",WOOD)
	word("LIVE BAIT",0,1.963,.113,.025,GOLDEN,0.)
	word("WORMS  99",0,1.692,.113,.023,WHITE,0.)
	word("SHAD  159",0,1.465,.113,.023,WHITE,0.)
	word("ICE    75",0,1.251,.113,.023,WHITE,0.)
	box(0,1.054,.118,1.68,.063,.202,WALNUT,WOOD,.006)
	box(-.47,1.103,.146,.161,.036,.037,WHITE,CHINA,.006)
	end_item()

func rods():
	tag_item("rod_rack","Giá cần câu","utility","shop","six",SOURCE+"rods")
	hit(0,1.08,0,2.55,2.16,.627)
	for s in [-1,1]:box(s*1.15,.718,-.13,.105,1.436,.233,OAK,WOOD,.009)
	box(0,.095,0,2.56,.19,.623,WALNUT,WOOD,.014)
	box(0,1.363,-.052,2.49,.143,.173,HONEY,WOOD,.011)
	for j in 6:
		var x=(j-2.5)*.385
		var h=1.3+.171*(j%3)
		box(x,.456,.077,.085,.538,.087,HONEY,WOOD,.014)
		box(x,.725+h*.5,.077,.037,h,.041,RUST_RED if j%2 else BLUE,METAL)
		box(x,.629,.18,.061,.051,.129,IRON,METAL)
		box(x,.596,.258,.159,.145,.137,BLUE,METAL,.019)
		box(x,.596,.336,.131,.126,.049,GOLDEN,METAL,.019)
		for y in [.998,1.655,h+.687]:box(x,y,.112,.049,.031,.05,WHITE,METAL)
	end_item()

func wells():
	tag_item("minnow_wells","Bể mồi sống","utility","shop","pair",SOURCE+"wells")
	hit(0,.487,0,2.924,.974,1.013)
	box(0,.138,0,2.914,.276,1.013,BLUE,METAL,.018)
	for s in [-1,1]:
		box(0,.607,s*.459,2.917,.682,.093,"88a59b",METAL,.009)
		box(0,.963,s*.459,2.978,.089,.147,WHITE,METAL,.014)
	for x in [-1.403,0.,1.403]:
		box(x,.598,0,.092,.68,.828,BLUE,METAL)
		box(x,.961,0,.132,.09,.771,WHITE,METAL,.013)
	for s in [-1,1]:
		box(s*.701,.796,0,1.312,.055,.829,"3f8183",GLAZE)
		for j in 4:
			box(s*.701+.263*sin(j*3.6),.829,j*.16-.268,.182,.017,.028,"97c8b5",GLAZE)
		box(s*.704,1.06,-.458,.057,.338,.057,IRON,METAL,.007)
		box(s*.704,1.218,-.247,.057,.056,.426,IRON,METAL,.007)
		box(s*.704,1.158,-.065,.057,.087,.054,IRON,METAL,.005)
	end_item()

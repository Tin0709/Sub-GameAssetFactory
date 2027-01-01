extends "homestead.gd"
## Winding Gap, county forestry and fire dispatch repeater, 1974.
const SRC_RELAY="../../world/county_relay.gd::fit"

func build_lot(id:String,defer_fit:=false):
	super.build_lot(id,defer_fit)
	stops=[["Sân trạm",1.6,6.],["Trực ban",1.6,1.2],["Phòng máy",-1.4,0.],["Vô tuyến",2.,-1.4]]
	yaw_stops=[0.,0.,90.,0.]
	shots=[["Nhà trạm",9.,4.9,15.,0.,1.45,.7],["Tủ máy",-.82,1.67,1.35,-4.,1.25,-.55],["Trực ban",.47,1.55,.93,2.5,1.2,-2.84],["Ống gió",-8.,2.78,6.,-4.36,1.7,1.],["Bàn phát",1.61,1.58,-1.68,1.65,1.1,-3.]]

func build_plan():
	trim="405762"
	paper="d4ceb8"
	accent="a2442a"
	layer="walls"
	facade(0,depth,360.,width,[[1.6,1.62],[3.81,1.81,1.02]])
	facade(0,-depth,180.,width,[[2.42,1.6,1.72]])
	facade(-width,0,-90.,depth,[])
	facade(width,0,90.,depth,[[.42,2.37,1.05]])
	at(0,0,0)
	for s in [-1,1]:
		for t in [-1,1]:box(s*width,1.52,t*depth,.362,3.04,.362,"935b48",BLOCK,.009)
	box(0,-.139,0,10.86,.258,7.69,"6e6b61",BLOCK)
	box(0,-.034,0,10.12,.093,6.97,"ada891",TILE)
	partition(-.25,0.,90.,6.96,0.)
	cap()
	zone(-2.725,0.,4.95,7.2,"Phòng máy")
	zone(2.475,0.,5.45,7.2,"Trực ban")

func cladding(x:float,lo:float,hi:float,w:float)->void:
	if w<.001:return
	var h=hi-lo
	box(x,lo+h*.5,0,w,h,.274,paint,BLOCK)
	box(x,lo+h*.5,-.152,w,h,.03,paper,CLOTH)
	if lo==0.:
		box(x,.19,.147,w,.38,.058,"81786b",BLOCK)
		box(x,.427,.148,w,.094,.097,"ac9278",BLOCK)

func build_roofs():
	layer="roof"
	at(0,0,0)
	box(0,3.166,0,10.97,.214,7.79,"494843",BLOCK)
	for s in [-1,1]:
		box(0,3.295,3.86*s,11.1,.285,.205,trim,METAL,.012)
		box(5.46*s,3.295,0,.18,.285,7.51,trim,METAL,.012)
		box(0,3.117,3.894*s,11.067,.068,.179,"d1b886",METAL)
	# Exhaust outlets above the transmitters, cable tray to the west parapet.
	for z in [-1.84,1.84]:
		box(-3.39,3.353,z,1.46,.173,1.32,"716c63",METAL,.018)
		box(-3.39,3.603,z,1.155,.463,1.009,"777e77",METAL,.027)
		for j in 4:box(-3.39,3.494+j*.084,z+.512,.973,.047,.073,IRON,METAL)
		box(-3.39,3.86,z,1.239,.082,1.146,"acaca1",METAL,.014)
	box(-4.42,3.42,0,2.25,.262,.484,"746f62",METAL,.011)
	for j in 5:box(-3.48-.456*j,3.438,0,.058,.287,.521,IRON,METAL)
	box(1.6,2.76,4.44,3.18,.19,1.536,trim,RIB,.012)
	box(1.6,2.701,5.218,3.253,.177,.099,"cd922e",METAL,.009)

func build_entry():
	layer="outside"
	at(0,0,0)
	box(1.6,-.038,3.624,1.637,.132,.384,"84786b",METAL,.009)
	for k in 3:box(1.6,.031,3.516+.104*k,1.56,.011,.02,IRON,METAL)
	for i in 3:box(1.6,-.062,4.33+i*1.13,3.07,.164,1.12,"aa9b86",BLOCK,.009)
	for x in [.24,2.96]:base(x,1.313,5.,.132,2.641,.132,trim,METAL,.008)
	box(1.6,2.582,4.36,.772,.17,.318,IRON,METAL,.018)
	box(1.6,2.487,4.36,.681,.057,.23,BULB,CHINA,.009,.8)
	emitter(1.6,2.38,4.31,3.81,.82,3)
	at(-2.49,0,depth+.19)
	box(0,1.93,0,3.78,1.07,.101,trim,METAL,.023)
	box(0,1.93,.06,3.6,.916,.036,"293e44",METAL)
	word("WINDING GAP",0,2.106,.089,.046,CREAM,0.)
	word("COUNTY RADIO",0,1.723,.089,.031,"f6bf5d",0.)
	for x in [-1.767,1.767]:
		for y in [1.528,2.336]:box(x,y,.084,.05,.05,.026,SILVER,METAL)

func build_wing():
	layer="outside"
	at(-width,0,0,-90.)
	for z in [-2.,2.]:
		box(z,1.51,.197,1.449,1.32,.167,trim,METAL,.014)
		for i in 9:box(z,1.003+.126*i,.312,1.305,.068,.169,"818982",METAL,.007)
	at(0,0,-depth,180.)
	for x in [-4.75,4.75]:
		box(x,1.574,.299,.148,3.15,.148,trim,METAL)
		for y in [.49,2.63]:box(x,y,.219,.179,.112,.31,IRON,METAL)
	box(-1.28,1.41,.289,.779,1.05,.286,"6d7a77",METAL,.016)
	for x in [-1.54,-1.34]:box(x,.45,.265,.078,.932,.078,IRON,METAL)
	box(-1.28,1.51,.464,.545,.48,.096,"abaf9f",METAL,.014)
	box(-1.28,1.51,.521,.328,.267,.036,INK,METAL)

func age_lot():
	layer="story"
	at(-2.49,0,depth+.228)
	box(0,1.053,0,1.956,.392,.084,accent,WOOD,.01)
	word("NO SIGNAL",0,1.054,.052,.031,CREAM,0.)

func walk_routes():
	return [[Vector2(1.6,6.),Vector2(1.6,1.23),Vector2(1.6,0.),Vector2(-1.42,0.),Vector2(-1.42,1.63),Vector2(-1.42,-1.42),Vector2(-1.42,0.),Vector2(1.6,0.),Vector2(1.6,-1.41),Vector2(1.6,6.)]]

func fit():
	fitted=true
	layer="decor"
	preload("radio_racks.gd").fit(self)
	layer="decor"
	furnishing_slot="relay"
	at(2.14,0,-2.888)
	table(3.54,.96,.796)
	at(3.19,0,-1.92)
	chair(0.,0.)
	at(2.1,0,-3.421)
	tag_item("relay_sector","Bản đồ phủ sóng","utility","dispatch","map",SRC_RELAY,"Trực ban")
	box(0,1.986,0,2.76,1.47,.106,"774f35",WOOD,.014)
	box(0,1.986,.064,2.626,1.346,.034,"decca7",CLOTH)
	for j in 20:
		var x=(j-9.5)*.125
		var ridge=roundi(2.4*sin(.47*j))*.066
		box(x,2.248+ridge,.089,.125,.36,.014,"97a270" if j%5 else "8a9561",CLOTH)
		box(x,2.06+ridge,.096,.125,.077,.012,"577f8a",CLOTH)
		if j in [3,9,16]:box(x,2.21+ridge,.119,.071,.079,.041,WINE,METAL)
	box(0,1.824,.092,2.45,.029,.014,IRON,CLOTH)
	box(.412,1.746,.106,.036,.562,.015,IRON,CLOTH)
	word("SECTOR 4",-.677,1.56,.103,.021,trim,0.)
	end_item()
	at(1.63,.796,-2.893)
	tag_item("relay_base","Máy trực ban","utility","dispatch","steel",SRC_RELAY,"Trực ban")
	box(0,.262,0,1.219,.524,.566,trim,METAL,.027)
	box(0,.254,.288,1.128,.444,.038,"222d32",METAL,.011)
	for i in 8:box(-.321,.102+.044*i,.318,.328,.019,.022,"5b6661",METAL)
	for x in [.019,.302]:
		box(x,.349,.323,.239,.134,.033,"e8bf69",CHINA,.006,.28)
		box(x,.327,.347,.018,.08,.015,INK,METAL)
	for i in 4:box(-.067+.158*i,.151,.355,.089,.083,.09,SILVER,METAL,.014)
	box(-.738,.037,.238,.216,.074,.238,INK,METAL,.01)
	box(-.738,.209,.238,.04,.271,.039,SILVER,METAL)
	box(-.738,.386,.238,.143,.161,.12,IRON,METAL,.021)
	end_item()
	at(2.85,.796,-2.78)
	books(0.,0.,0.,5)
	mug(.74,0.,.12,CREAM)
	at(4.48,0,2.52,-90.)
	chest(1.43,3)
	at(4.39,0,-2.56,-90.)
	wardrobe()

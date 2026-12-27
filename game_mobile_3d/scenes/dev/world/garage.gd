extends "homestead.gd"
## A one-storey parts office beside a taller double service bay.
const SOURCE="../../world/garage.gd::"
const MARINE="255464"
const OXIDE="ad422d"
const GOLDEN="f3b643"
const LIMEWASH="d8cbb2"
const RUBBER="262a2e"
const AXLES=[-.53,6.25]

func build_lot(id:String,defer_fit:=false):
	super.build_lot(id,defer_fit)
	stops=[["Tiếp nhận",-7.,8.98],["Phòng chờ",-6.44,3.29],["Cầu nâng",-.53,3.7],["Vá lốp",6.25,-2.85],["Sân sau",3.,-7.89]]
	yaw_stops=[0.,0.,0.,0.,180.]
	shots=[["Mill Road",13,6,26,0,2,2],["Tiếp nhận",-6.71,1.57,5.67,-9.,1.4,1.38],["Khoang máy",1.73,1.78,5.73,-.55,1.5,-1.],["Lốp xe",4.12,1.62,-2.14,9.86,1.,-3.36]]

func build_plan():
	trim=LIMEWASH
	accent=MARINE
	paper="d5c9ad"
	layer="walls"
	facade(-7.22,depth,0.,3.21,[[-1.777,2.4,.82],[.22,1.467],[1.94,1.275,1.24]])
	facade(0,-depth,180.,width,[[-6.,3.36,1.38],[-3.,1.42],[.33,3.17,1.38],[7.1,2.57,1.31]])
	facade(-width,0,-90.,depth,[[-2.96,2.83,1.14],[2.82,2.41,1.08]])
	facade(width,0,90.,depth,[[-3.72,2.34,1.29],[.55,3.25,1.27],[4.17,1.48,1.3]])
	at(0,0,0)
	for s in [-1,1]:
		for j in [-1,1]:base(s*width,1.53,j*depth,.376,3.06,.376,LIMEWASH,BLOCK)
	box(0,-.137,0,21.21,.28,13.81,"8e877a",BLOCK,.01)
	box(-7.28,.009,0,5.96,.015,13.03,"b4b5a8",TILE)
	partition(-4.14,0,90.,13.06,-3.3)
	partition(-7.24,-1.69,0,6.04,1.58)
	at(0,0,0)
	for segment in [[-3.46,1.53],[2.86,2.42],[9.48,1.5]]:
		var x=segment[0]
		base(x,2.17,depth,segment[1],4.34,.33,LIMEWASH,BLOCK)
		box(x,.579,depth+.177,segment[1],1.143,.056,MARINE,RIB)
		box(x,1.28,depth+.177,segment[1],.123,.056,OXIDE,METAL)
	for i in 2:
		var x=AXLES[i]
		base(x,3.92,depth,4.35,.84,.34,LIMEWASH,BLOCK)
		for s in [-1,1]:
			box(x+s*2.14,1.78,depth,.191,3.56,.527,MARINE,METAL,.018)
			box(x+s*1.69,.021,1.87,.102,.026,9.26,"d7ae53",ROAD)
			layer="roof"
			box(x+s*2.055,3.596,3.36,.094,.112,6.34,SILVER,METAL,.007)
			layer="walls"
		box(x,3.56,depth+.154,4.39,.186,.284,MARINE,METAL,.011)
		box(x,3.897,depth+.21,.56,.56,.09,OXIDE,METAL,.012)
		word(str(i+1),x,3.9,depth+.266,.048,MILK,0.)
		layer="roof"
		for j in 7:box(x,3.519,depth-.319-j*.478,4.03,.083,.457,"acb4ae",RIB,.005)
		layer="walls"
	# Upper blockwork over the service hall.
	for seg in [[3.14,3.695,-depth,14.52,.3],[width,3.695,0,.32,13.71],[-4.14,3.695,0,.24,13.55]]:
		base(seg[0],seg[1],seg[2],seg[3],1.29,seg[4],LIMEWASH,BLOCK)
	zone(-7.17,2.54,6.04,8.18,"Tiếp nhận")
	zone(-7.17,-4.15,6.04,4.8,"Phụ tùng")
	layer="roof"
	at(0,0,0)
	for i in 2:
		var x=AXLES[i]
		rooms.append([Rect2(-4.1+i*7.24,-6.68,7.24,13.36),0,"Khoang "+str(i+1)])
		for j in [-1,1]:
			var z=j*2.82
			lamps_at[0].append(Vector2(x,z))
			tag_item("shop_light","Đèn xưởng đôi","light",str(i,"_",j),"tube",SOURCE+"fluorescent")
			box(x,4.195,z,2.37,.247,.464,MARINE,METAL,.011)
			for s in [-1,1]:box(x,4.037,z+s*.103,2.19,.085,.132,BULB,CHINA,.012,1.62)
			emitter(x,3.29,z,6.2,1.77,1)
			end_item()

func build_roofs():
	var args=OS.get_cmdline_user_args()
	var legacy="old_mill_block" in args or "old_east" in args
	layer="roof"
	at(0,0,0)
	box(-7.34,3.102,0,6.57,.273,13.96,"494846",TAR,.012)
	box(3.18,4.47,0,14.89,.295,14.04,"534e48",TAR,.011)
	for s in [-1,1]:
		box(3.18,4.76,6.99*s,15.13,.819,.365,MARINE,RIB,.018)
		box(3.18,4.91,7.188*s,15.22,.126,.062,GOLDEN,METAL,.008)
		box(-7.37,3.404,s*6.97,6.62,.517,.316,OXIDE,METAL,.014)
		box(3.18+s*7.43,4.76,0,.269,.819,13.61,MARINE,RIB)
		box(3.18+s*7.43,5.216,0,.393,.1,14.27,SILVER,METAL,.008)
		box(3.18,5.216,s*6.993,14.47,.1,.412,SILVER,METAL,.008)
		if legacy:
			for j in 2:
				var x=3.15+s*4.21
				var z=-3.27+6.54*j
				box(x,4.72,z,1.16,.248,1.16,RUBBER,TAR)
				box(x,5.032,z,.733,.44,.733,SILVER,RIB,.012)
				box(x,5.281,z,.951,.105,.951,IRON,METAL,.014)
	if not legacy:preload("pike_roof.gd").build(self)
	box(-10.53,3.41,0,.29,.54,13.64,OXIDE,METAL,.014)
	word("AUTO SERVICE",3.21,4.58,7.187,.074,CREAM,.78)
	at(-7.21,0,depth)
	box(0,2.822,.926,6.86,.213,2.02,MARINE,METAL,.018)
	box(0,3.202,1.852,6.88,.857,.247,OXIDE,METAL,.022)
	word("PIKE  TIRE",0,3.219,2.,.094,MILK,1.05)
	for x in [-1.89,1.89]:
		box(x,2.673,.954,.611,.09,.313,BULB,CHINA,.011,1.2)
		emitter(x,2.44,1.116,4.32,1.38,3)

func build_entry():
	layer="outside"
	at(0,0,0)
	box(-7.23,-.069,7.76,6.69,.16,2.233,"b6ad98",STONE,.009)
	for x in AXLES:
		box(x,4.294,depth+.437,1.448,.174,.635,MARINE,METAL,.013)
		box(x,4.183,depth+.493,1.34,.061,.413,BULB,CHINA,.009,1.35)
		emitter(x,3.811,depth+.72,5.65,2.13,3)
	for x in [-10.26,-4.36]:
		base(x,1.368,8.43,.152,2.718,.152,MARINE,METAL)
	for x in [-3.17,2.86,9.04]:
		base(x,.568,7.06,.217,1.141,.217,GOLDEN,METAL,.024)
		box(x,.868,7.06,.225,.158,.225,RUBBER,METAL,.008)
	for i in 2:
		var x=AXLES[i]
		box(x,-.084,7.951,4.241,.176,2.586,"b6ad98",STONE,.011)
		box(x,.014,8.685,4.211,.023,.24,IRON,METAL)
		for j in 21:box(x-2.+j*.20,.031,8.685,.059,.017,.216,RUBBER,METAL)

func illumination(x:float,z:float,level:int)->Color:
	var light=super.illumination(x,z,level)
	for bay in AXLES:
		var dx=x-bay
		var dz=z-depth
		var aperture=exp(-dx*dx*.24)
		light.r=maxf(light.r,.86*aperture*exp(-.037*dz*dz))
		light.b=maxf(light.b,.94*aperture*exp(-.217*dz*dz))
	return light

func build_wing():
	layer="outside"
	at(3,0,-depth,180.)
	box(0,-.078,.943,2.39,.179,1.92,"a4a193",BLOCK,.008)
	box(0,2.64,.691,2.59,.18,1.44,OXIDE,RIB,.017)

func age_lot():
	layer="wear"
	at(-8.97,0,depth+.42)
	for i in 3:box(-.055,1.22+i*.355,0,2.56,.22,.108,CEDAR,WOOD,.013)
	layer="greenery"
	at(0,0,0)
	for j in 12:box(-3.12+.22*sin(j),.162,7.51+j*.256,.318,.32+.25*sin(j*.78),.368,MOSS,CLOTH)
	layer="story"
	at(6.25,0,3.81)
	box(0,.087,0,1.31,.174,2.398,OXIDE,METAL,.016)
	box(0,.37,-.71,1.224,.394,.94,OAK,WOOD,.014)
	word("TOOLS",0,.394,-.218,.032,CREAM,0.)

func fit():
	fitted=true
	layer="decor"
	at(-8.146,.015,-1.045)
	furnishing_slot="orders"
	desk()
	at(-9.582,.016,3.91,90.)
	furnishing_slot="wait"
	sofa("926a4c",2)
	at(-9.21,.016,-5.87)
	furnishing_slot="parts"
	cabinet(0,0)
	at(-6.61,.016,-5.79)
	furnishing_slot="paperwork"
	table(2.67,1.041,.911)
	tag_item("filters","Lọc dầu đóng hộp","utility","parts","boxes",SOURCE+"filters")
	for j in 3:box(.62-j*.392,.995,0,.362,.142,.392,"b68752",PACK,.012)
	end_item()
	at(-4.245,0,1.033,-90.)
	tag_item("service_rates","Bảng dịch vụ","decor","desk","navy",SOURCE+"rates")
	box(0,1.762,0,1.786,1.327,.068,MARINE,METAL,.013)
	for j in 3:word(["OIL 15","TIRE 38","AIR"][j],0,2.137-.36*j,.046,.034,CREAM,0.)
	end_item()
	at(-.53,.006,.25)
	tag_item("hydraulic_lift","Cầu nâng hai trụ","utility","bay1","marine",SOURCE+"lift")
	for sign in [-1,1]:
		var x=sign*1.562
		hit(x,1.723,0,.57,3.446,.728)
		box(x,.097,0,.659,.194,.759,IRON,METAL,.018)
		box(x,1.817,0,.367,3.262,.464,MARINE,RIB,.018)
		box(x,1.76,.241,.173,2.94,.049,RUBBER,METAL,.007)
		box(x,1.74,.268,.07,2.781,.042,SILVER,METAL,.006)
		box(x,.469,0,.474,.48,.591,GOLDEN,METAL,.015)
		box(x,1.404,.311,.335,.621,.162,IRON,METAL,.02)
		for j in 2:box(x,1.299+.191*j,.402,.113,.094,.029,RED if j else GREEN,METAL,.008)
		for s in [-1,1]:
			box(x,.259,s*.778,.248,.196,1.141,GOLDEN,METAL,.015)
			box(x,.363,s*1.241,.337,.07,.326,RUBBER,PLASTIC,.012)
			hit(x,.19,s*.856,.349,.38,.97)
	box(0,3.473,0,3.562,.26,.421,MARINE,METAL,.017)
	box(0,3.48,.224,1.079,.166,.045,GOLDEN,METAL,.01)
	end_item()
	at(-.94,.003,-5.854)
	tag_item("tool_chest","Tủ dụng cụ và bảng khóa","utility","bench","oxide",SOURCE+"chest")
	hit(0,.65,0,3.651,1.3,1.034)
	for x in [-1.55,1.55]:
		for z in [-.318,.318]:box(x,.106,z,.171,.213,.139,RUBBER,PLASTIC,.018)
	box(0,.591,0,3.52,.846,.922,OXIDE,METAL,.013)
	for section in [-1,1]:
		for j in 4:
			box(section*.864,.292+.196*j,.479,1.638,.178,.081,"bd5136",METAL,.012)
			box(section*.864,.342+.196*j,.539,1.49,.039,.047,SILVER,METAL,.006)
	box(0,1.063,0,3.659,.118,1.057,OAK,WOOD,.016)
	box(0,1.867,-.381,3.43,1.503,.119,IRON,RIB,.012)
	for i in 8:
		var x=-1.28+.354*i
		var size=.39+.062*i
		box(x,2.24-size*.5,-.271,.07,size,.067,SILVER,METAL,.009)
		box(x,2.246,-.271,.164,.116,.081,SILVER,METAL,.011)
		for side in [-1,1]:box(x+.062*side,2.318,-.271,.042,.095,.08,SILVER,METAL,.006)
		box(x,2.25-size,-.271,.101,.235,.093,OXIDE,PLASTIC,.014)
	end_item()
	at(9.727,.005,-2.41,-90.)
	tag_item("tire_rack","Kệ lốp dự phòng","utility","bay2","rubber",SOURCE+"rubber")
	hit(0,1.11,0,3.37,2.22,.984)
	for x in [-1.566,1.566]:
		for z in [-.398,.398]:box(x,1.093,z,.112,2.186,.108,MARINE,METAL,.01)
	for level in 2:
		var y=.205+level*1.01
		box(0,y,0,3.288,.128,.914,GOLDEN,METAL,.012)
		for i in 7:
			var center=frame
			frame=center.translated_local(Vector3((i-3)*.404,y+.456,0))
			for j in 8:
				frame=frame.rotated_local(Vector3.RIGHT,PI*.25)
				box(0,.309,0,.337,.172,.289,RUBBER if (j+i)%2 else "333434",PLASTIC,.019)
			frame=center
	end_item()
	at(6.76,.006,-5.796)
	tag_item("air_tank","Máy nén khí","utility","air","red",SOURCE+"tank")
	hit(0,.74,0,1.963,1.48,.896)
	for j in [-1,1]:
		box(j*.703,.113,0,.169,.22,.571,IRON,METAL,.014)
		box(j*.928,.577,0,.114,.592,.59,OXIDE,METAL,.045)
	box(0,.581,0,1.829,.784,.79,"b74b36",METAL,.072)
	box(0,1.018,0,1.419,.107,.522,IRON,METAL,.012)
	for i in 6:box(-.606+i*.132,1.233,0,.098,.398,.468,MARINE,RIB,.009)
	box(.41,1.188,0,.146,.302,.181,SILVER,METAL,.008)
	box(.41,1.418,.031,.353,.348,.185,IRON,METAL,.03)
	box(.41,1.418,.131,.277,.276,.034,MILK,CHINA,.015)
	box(.465,1.419,.153,.124,.022,.022,RED,METAL)
	end_item()

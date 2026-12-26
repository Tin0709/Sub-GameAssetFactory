extends "homestead.gd"
## June Diner, Mill Road. Neon fin, pie bar and a short-order kitchen.
const SOURCE="../../world/diner.gd::"
const JADEITE="417c79"
const VINYL="ab3935"
const ALLOY="bfc9c4"
const EGGSHELL="f1ddba"

func build_lot(id:String,defer_fit:=false):
	super.build_lot(id,defer_fit)
	stops=[["Mái đón",0.,8.],["Bàn cửa sổ",-4.86,1.75],["Quầy ăn",3.71,1.99],["Bếp",.11,-2.31],["Nhận hàng",1.41,-6.75]]
	yaw_stops=[0.,-80.,80.,0.,180.]
	shots=[["Mill Road",10,5,23,0,2,3],["Bàn đôi",-.87,1.6,3.9,-6.8,1.1,1.85],["Quầy bánh",.82,1.6,2.6,5.,1.,.1],["Bếp",1.,1.6,-1.71,6.,1.,-4.]]

func build_plan():
	trim=EGGSHELL
	accent=JADEITE
	paper="efe2c6"
	envelope([[-5.81,2.84,.83],[-2.91,2.09,.83],[0.,1.74],[3.,2.32,.83],[5.98,2.57,.83]],
		[[-4.84,2.76,1.45],[-1.41,1.53],[3.14,1.97,1.33]],
		[[-3.38,1.84,1.63],[.71,2.27,.86],[3.25,1.83,.86]],
		[[-2.61,2.91,.83],[.35,1.89,.83]])
	at(0,0,0)
	layer="walls"
	box(0,.009,0,15.48,.012,9.69,"dad0b7",TILE)
	for side in [-1,1]:
		box(0,.017,1.94+side*2.49,15.39,.009,.088,JADEITE,TILE)
	partition(-3.68,-1.,0,8.11,-2.48)
	partition(-4.58,-2.91,90.,3.68)
	# Kitchen service hatch and staff passage.
	at(0,0,0)
	base(4.825,.567,-1.,5.75,1.134,.179,JADEITE,WOOD)
	base(4.825,2.53,-1.,5.75,.86,.179,paper,WOOD)
	box(4.825,1.165,-1.,5.91,.095,.53,ALLOY,METAL,.016)
	for x in [2.06,4.62,7.56]:base(x,1.621,-1.,.178,1.01,.174,trim,WOOD)
	at(0,0,0)
	for x in [-5.64,-2.18,1.89,5.73]:zone(x,1.91,3.84,5.81,"Bàn "+str(roundi(x+6.)))
	zone(-6.15,-2.93,3.06,3.78,"Vệ sinh")
	zone(-2.02,-2.93,4.91,3.77,"Sơ chế")
	zone(4.14,-2.93,7.15,3.77,"Bếp nóng")
	cap()

func build_roofs():
	at(0,0,0)
	layer="roof"
	box(0,3.18,0,16.82,.23,10.96,"464748",TAR,.03)
	for sign in [-1,1]:
		box(0,3.35,sign*5.49,16.92,.59,.38,JADEITE,RIB,.019)
		box(sign*8.32,3.35,0,.266,.59,10.61,JADEITE,RIB,.019)
		for y in [3.118,3.578]:
			box(0,y,sign*5.69,16.99,.074,.063,ALLOY,METAL,.009)
			box(sign*8.469,y,0,.052,.074,11.32,ALLOY,METAL,.008)
		box(0,3.374,sign*5.69,16.98,.075,.06,"ffa667",METAL,.01,1.28)
	for x in [-3.23,4.5]:
		box(x,3.411,-3.84,1.53,.26,1.38,INK,TAR,.014)
		box(x,3.84,-3.84,1.32,.62,1.1,ALLOY,RIB,.016)
		for j in 4:box(x,3.61+.132*j,-3.278,1.14,.068,.052,IRON,METAL,.007)
		box(x,4.209,-3.84,1.56,.12,1.31,IRON,METAL,.015)

func build_entry():
	at(0,0,0)
	layer="outside"
	box(0,-.066,6.38,16.23,.151,2.59,"beb39e",STONE,.009)
	for s in [-1,1]:
		box(4.47*s,.479,5.182,6.41,.379,.117,JADEITE,RIB,.012)
		box(4.47*s,.314,5.252,6.432,.084,.05,ALLOY,METAL,.01)
		base(s*1.566,1.41,7.12,.168,2.82,.18,ALLOY,METAL)
		for h in [.227,2.48]:box(s*1.566,h,7.12,.246,.212,.246,JADEITE,METAL,.014)
	layer="roof"
	box(0,2.857,6.38,3.74,.21,2.77,VINYL,METAL,.023)
	box(0,2.851,7.78,3.75,.076,.044,CREAM,CHINA,.008,1.5)
	box(0,2.728,6.59,.87,.079,.316,BULB,CHINA,.009,1.75)
	emitter(0,2.41,6.59,4.,1.6,3)
	for x in [-2.34,2.34]:box(x,3.865,5.311,.149,1.08,.346,IRON,METAL,.01)
	box(0,3.94,5.66,6.55,1.41,.392,ALLOY,METAL,.028)
	box(0,3.94,5.873,6.33,1.23,.124,VINYL,METAL,.025)
	word("JUNE DINER",0,3.94,5.961,.091,"ffedb6",1.45)
	for s in [-1,1]:
		for j in 3:
			box(s*(3.806+.22*j),4.3-.34*j,5.6,1.09+.44*j,.139,.33,ALLOY,METAL,.019)
			box(s*(3.806+.22*j),4.3-.34*j,5.78,1.02+.44*j,.073,.043,"f5bc67",CHINA,.009,1.23)

func build_wing():
	layer="outside"
	at(1.41,0,-depth,180)
	box(0,-.061,1.29,3.12,.14,2.62,"a7a495",BLOCK,.01)
	box(0,2.72,1.16,3.04,.164,2.26,JADEITE,RIB,.015)
	for x in [-1.37,1.37]:base(x,1.31,2.09,.138,2.62,.137,IRON,METAL)

func age_lot():
	layer="wear"
	at(-5.81,0,depth+.37)
	for j in 3:box(0,1.17+.391*j,0,3.33,.214,.094,CEDAR,WOOD,.012)
	layer="greenery"
	for j in 9:box(j*.364,.19+.082*cos(j),2.63,.38,.48+.19*cos(j),.31,MOSS,CLOTH)
	layer="story"
	at(-2.72,0,3.28)
	for j in 2:box(.56*j,.237,0,.517,.474,.45,"aa8355",PACK,.015)
	box(.28,.764,0,.916,.589,.53,OAK,WOOD,.018)
	word("FOOD",.28,.801,.29,.027,MILK,0.)

func fit():
	fitted=true
	layer="decor"
	at(-6.18,.014,-depth+1.33)
	washroom(true)
	furnishing_slot="line"
	at(4.96,.014,-4.33)
	kitchen(JADEITE,1.31)
	at(-2.,.014,-4.3)
	furnishing_slot="prep"
	table(3.32,1.04,.91)
	at(-3.9,.014,-1.67,180)
	furnishing_slot="pantry"
	cabinet(0,0)
	# Two street booths and one across the aisle. Leave a full turning
	# space at the west end for the restroom and jukebox.
	for col in 2:
		at(-6.04+3.48*col,.016,3.57,90.)
		booth("pair1"+str(col))
	at(-2.56,.016,.242,90.)
	booth("pair01")
	jukebox()
	pie_case()
	at(5.02,.015,.646)
	tag_item("pie_counter","Quầy Formica","kitchen","line","mint",SOURCE+"counter")
	base(0,.524,0,5.04,1.046,.865,JADEITE,RIB)
	box(0,1.081,0,5.16,.108,1.028,EGGSHELL,STONE,.019)
	box(0,1.068,.512,5.16,.052,.036,ALLOY,METAL,.006)
	box(0,.241,.587,4.86,.066,.065,ALLOY,METAL,.008)
	for i in 4:box(-2.18+i*1.45,.24,.514,.065,.068,.174,IRON,METAL,.007)
	end_item()
	for i in 5:
		var x=-1.98+i*.99
		tag_item("soda_stool","Ghế quầy chân mạ","living","stool"+str(i),"red",SOURCE+"stool")
		hit(x,.39,1.153,.486,.78,.48)
		box(x,.05,1.153,.447,.094,.452,IRON,METAL,.023)
		box(x,.393,1.153,.135,.631,.135,ALLOY,METAL,.02)
		box(x,.702,1.153,.445,.112,.444,ALLOY,METAL,.019)
		box(x,.8,1.153,.509,.139,.502,VINYL,CLOTH,.045)
		end_item()
	at(5.52,0,-.885)
	tag_item("griddle_menu","Bảng món trong ngày","decor","pass","chalk",SOURCE+"board")
	box(0,2.498,0,3.71,.72,.121,WALNUT,WOOD,.014)
	box(0,2.498,.067,3.54,.594,.038,INK,METAL,.006)
	word("PIE    95",0,2.63,.092,.029,EGGSHELL,0.)
	word("COFFEE 55",0,2.364,.092,.029,EGGSHELL,0.)
	end_item()
	at(6.78,1.153,.65)
	tag_item("drip_coffee","Máy pha cà phê","kitchen","brew","chrome",SOURCE+"coffee")
	box(0,.062,0,.757,.12,.55,INK,METAL,.012)
	box(0,.414,-.195,.718,.611,.15,ALLOY,METAL,.012)
	box(0,.748,0,.757,.2,.588,ALLOY,METAL,.018)
	for s in [-1,1]:
		box(.178*s,.278,0,.232,.295,.243,"4e3026",GLAZE,.029)
		box(.178*s,.448,0,.24,.054,.246,VINYL,PLASTIC,.008)
		box(.301*s,.33,0,.052,.187,.044,INK,PLASTIC,.006)
		box(.178*s,.594,0,.134,.117,.131,INK,METAL,.007)
		box(.178*s,.752,.301,.093,.083,.033,SUN,PLASTIC,.007,.39)
	end_item()
	at(3.41,1.15,.71)
	mug(0,0,0,EGGSHELL)

func booth(slot):
	tag_item("diner_pair","Bàn đôi đệm da","living",slot,"cherry",SOURCE+"booth")
	for s in [-1,1]:
		hit(0,.561,s*.992,1.99,1.122,.687)
		box(0,.198,s*1.022,1.868,.382,.542,WALNUT,WOOD,.021)
		box(0,.44,s*.98,2.017,.195,.684,VINYL,CLOTH,.041)
		box(0,.8,s*1.23,2.016,.736,.205,VINYL,CLOTH,.032)
		box(0,1.158,s*1.23,2.041,.079,.231,EGGSHELL,CLOTH,.024)
		for i in 5:box((i-2)*.376,.843,s*1.108,.354,.541,.088,"bc493e",CLOTH,.024)
	base(0,.765,0,1.931,.114,.851,"f4dbad",STONE,.021)
	box(0,.747,0,1.943,.048,.864,ALLOY,METAL,.01)
	for s in [-1,1]:
		box(s*.653,.364,0,.163,.712,.177,ALLOY,METAL,.012)
		box(s*.653,.034,0,.36,.068,.602,IRON,METAL,.009)
	for i in 2:
		var x=-.782+.129*i
		box(x,.938,0,.101,.231,.101,VINYL if i else SUN,PLASTIC,.013)
		box(x,1.091,0,.048,.078,.049,CREAM,PLASTIC,.008)
	end_item()

func jukebox():
	at(-7.3,.016,.652,90)
	tag_item("jukebox","Máy hát đĩa","living","west","walnut",SOURCE+"jukebox")
	base(0,.764,0,1.108,1.528,.674,WALNUT,WOOD,.038)
	for i in 3:box(0,1.55+i*.098,0,1.028-.185*i,.118,.634,VINYL,METAL,.024)
	box(0,.668,.357,.79,.877,.081,INK,METAL,.014)
	for i in 7:box((i-3)*.103,.68,.411,.034,.749,.027,HONEY,WOOD,.006)
	box(0,1.289,.36,.909,.342,.079,JADEITE,GLAZE,.018)
	for i in 6:
		for j in 2:box((i-2.5)*.132,1.221+j*.128,.408,.118,.088,.017,MILK,PACK)
	for side in [-1,1]:
		box(side*.479,.896,.356,.102,1.303,.097,"ffa558",CHINA,.022,.92)
		for j in 3:box(side*(.4-j*.09),1.54+j*.085,.349,.139,.118,.077,"ffa558",CHINA,.016,.92)
	for j in 8:box((j-3.5)*.102,1.05,.462,.085,.063,.122,RED if j%2 else EGGSHELL,PLASTIC,.009)
	box(0,1.691,.346,.414,.09,.069,BULB,CHINA,.011,.92)
	end_item()

func pie_case():
	at(4.61,1.15,.635)
	tag_item("pie_rack","Khay bánh nướng","kitchen","pie","chrome",SOURCE+"pastry")
	for side in [-1,1]:
		for back in [-1,1]:box(.718*side,.371,.297*back,.042,.728,.047,ALLOY,METAL,.005)
	for level in 3:
		var y=.031+level*.361
		box(0,y,0,1.54,.053,.67,JADEITE if level==2 else ALLOY,METAL,.01)
		if level==2:break
		for side in [-1,1]:
			var x=side*.361
			box(x,y+.05,0,.579,.051,.493,MILK,CHINA,.015)
			box(x,y+.146,0,.499,.159,.421,"b96635" if level else "753d29",PACK,.029)
			box(x,y+.231,0,.474,.04,.405,"efb96a" if level else "e8d4b8",PACK,.015)
			for j in 3:box(x+(j-1)*.121,y+.255,0,.038,.012,.28,"ba6332" if level else VINYL,PACK,.004)
	end_item()

extends "res://scenes/dev/architecture/creek/shop.gd"
## Red Finch Petroleum • freestanding signage, pump hardware and canopy.
const NAVY:="203f51"
const BIRD:="c53625"
const WHITE:="f4e9cc"
const GOLD:="ffb328"
const SKY:="548298"
const LCD:="c7dfaf"
const BLACK:="24272a"
const PUMP_Z:=18.
const ISLANDS:=[-6.6,0.,6.6]

# Forward flying finch with a split tail and gold throat. Horizontal pixel runs.
func finch(x,y,z,k:float,glow:=.4)->void:
	var old:=stamp
	stamp=false
	for row in [[1,5],[2,7],[3,9],[4,12],[0,12],[2,11],[5,10],[7,9]]:
		var lo:int=row[0]
		var hi:int=row[1]
		box(x+((lo+hi)*.5-6)*k,y,z,(hi-lo)*k,k,k*.6,BIRD,0,0.,glow)
		y-=k
	box(x+4.5*k,y+4*k,z+k*.34,.73*k,.73*k,k*.19,INK)
	box(x+6.5*k,y+4*k,z,k,k,k*.6,GOLD,0,0.,glow)
	box(x+.5*k,y+2*k,z+k*.38,2.87*k,k*.89,k*.21,GOLD,0,0.,glow)
	stamp=old

func fascia_fuel()->void:
	layer="canopy"
	at(0,0,17)
	box(0,4.66,0,18.8,.31,8.74,WHITE,RIB,.042)
	box(0,5.17,0,18.65,.78,8.62,"948a74",TAR)
	trim_loop(9.506,4.506,5.18,1.2,.212,NAVY,METAL)
	trim_loop(9.545,4.545,5.78,.083,.252,SILVER,METAL)
	trim_loop(9.53,4.53,4.76,.29,.024,BIRD,METAL,.18)
	trim_loop(9.535,4.535,4.963,.109,.029,GOLD,METAL,.27)
	trim_loop(9.527,4.527,4.568,.082,.15,WHITE,METAL)
	for s in [-1,1]:
		for coord in [[0.,s*4.4,90.-s*90.,19.], [s*9.4,0.,s*90.,8.59]]:
			at(coord[0],0,17.+coord[1],coord[2])
			var w:float=coord[3]
			var cx:float= -w*.5+3.5 if w>10 else 0.
			box(cx,5.32,.147,5.96,1.015,.13,NAVY,METAL,.035)
			box(cx-2.19,5.32,.218,1.409,.955,.061,WHITE,0,.02,.39)
			finch(cx-2.22,5.64,.275,.092)
			word("RED FINCH",cx+.71,5.35,.243,.076,WHITE,.94)
	at(0,0,0)
	# Shallow standing seams, perimeter flashing and paired drain covers.
	for i in range(-6,7):
		box(i*1.374,5.574,17,.044,.046,8.583,"a99f8c",METAL,.008)
	for sign_x in [-1,1]:
		box(9.176*sign_x,5.598,17,.239,.082,8.563,IRON,METAL,.015)
		for dz in [-3.81,3.81]:
			box(sign_x*8.762,5.601,17.+dz,.436,.107,.44,SILVER,METAL,.014)
			for j in 4:box(sign_x*8.762+.087*j-.137,5.658,17.+dz,.049,.018,.29,INK)
	for x in ISLANDS:
		box(x,4.386,17,.57,.26,8.4,WHITE,METAL,.025)
		for dx in [-1.13,1.13]:
			for z in [14.43,19.56]:
				tag_item("flood","Đèn mái trạm","light",str(ISLANDS.find(x),"-",int(sign(dx)),"-",int(z>17)),"base","forecourt.gd::fascia_fuel","Sân bơm")
				box(x+dx,4.472,z,.95,.119,1.31,IRON,METAL,.025)
				box(x+dx,4.402,z,.823,.081,1.18,BULB,0,.018,1.68)
				end_item()
		light(x,3.96,17,6.6,.84)

func line(a:Vector3,b:Vector3,d:float,c:String,kind:=METAL)->void:
	var save:=frame
	var v:=b-a
	frame=frame.translated_local((a+b)*.5)
	frame.basis=frame.basis*Basis(Quaternion(Vector3.UP,v.normalized()))
	box(0,0,0,d,v.length()+d*.48,d,c,kind,d*.19)
	frame=save

func hose(route:Array,depth:float,d:float)->void:
	var old:=stamp
	stamp=false
	for i in range(1,route.size()):
		var a:Vector2=route[i-1]
		var b:Vector2=route[i]
		line(Vector3(a.x,a.y,depth),Vector3(b.x,b.y,depth),d,BLACK,PLASTIC)
	stamp=old

func nozzle()->void:
	hose([Vector2(.583,1.896),Vector2(.798,1.88),Vector2(.897,1.74),Vector2(.955,1.42),Vector2(.957,.69),Vector2(.906,.408),Vector2(.817,.302),Vector2(.703,.294),Vector2(.626,.38),Vector2(.595,.575),Vector2(.636,.935)],.194,.051)
	box(.563,1.884,.192,.227,.127,.14,IRON,METAL,.023)
	box(.545,1.207,.184,.15,.467,.148,BLACK,PLASTIC,.021)
	line(Vector3(.642,.886,.199),Vector3(.691,1.21,.199),.092,RED)
	line(Vector3(.7,1.228,.199),Vector3(.532,1.373,.199),.11,BIRD)
	line(Vector3(.52,1.375,.199),Vector3(.43,1.425,.199),.061,SILVER)
	box(.623,.926,.201,.111,.076,.107,IRON,METAL,.013)
	box(.756,1.118,.187,.025,.186,.034,IRON,METAL)
	line(Vector3(.75,1.03,.187),Vector3(.68,1.,.187),.029,IRON)

func dispenser()->void:
	base(0,.365,0,1.14,.71,.69,NAVY,METAL,.037)
	box(0,.091,0,1.226,.178,.746,BLACK,RIB,.019)
	box(0,1.259,0,1.046,1.16,.643,WHITE,METAL,.044)
	box(0,1.865,0,1.213,.226,.761,BIRD,METAL,.038)
	box(0,1.998,0,1.19,.075,.75,WHITE,METAL,.017)
	box(0,1.753,0,1.21,.064,.764,GOLD,METAL,.009)
	box(0,.69,0,1.164,.082,.708,SILVER,METAL,.01)
	var saved:=frame
	for side in 2:
		frame=saved.rotated_local(Vector3.UP,side*PI)
		box(0,.41,.351,.872,.389,.045,WHITE,PLASTIC,.02,.18)
		finch(-.249,.525,.385,.026)
		word("FINCH",.189,.417,.383,.016,NAVY,0.)
		word("SELF",0,1.885,.395,.021,WHITE,.32)
		box(0,1.252,.326,.93,.94,.067,INK,PLASTIC,.028)
		box(-.133,1.462,.362,.524,.354,.024,LCD,0,.009,.31)
		for j in 2:
			word("12.43" if j==0 else "10.44",-.113,1.543-.155*j,.384,.014,BLACK,0.)
			box(-.361,1.543-.155*j,.385,.028,.052,.016,DARK)
		box(.286,1.536,.371,.231,.057,.054,SILVER,METAL,.008)
		box(.285,1.538,.402,.193,.022,.016,INK)
		for k in 12:box(.21+k%3*.071,1.445-k/3*.048,.377,.054,.033,.026,RED if k==11 else SILVER,PLASTIC,.006)
		for j in 3:
			var x:float=(j-1)*.279
			box(x,1.169,.379,.243,.097,.036,LCD,0,.005,.29)
			word(["119","129","139"][j],x,1.168,.405,.01,BLACK,0.)
			box(x,.963,.389,.235,.207,.068,[GOLD,"da7841","87ae89"][j],PLASTIC,.024)
			word(["87","89","93"][j],x,.968,.431,.015,BLACK,0.)
		nozzle()
	frame=saved

func island(x:float,index:int)->void:
	layer="island"
	at(x,0,17)
	hit(0,.114,0,1.494,.241,5.6)
	box(0,.079,0,1.57,.176,5.74,GOLD,METAL,.052)
	box(0,.186,0,1.531,.084,5.68,"baaf99",STONE,.025)
	base(0,2.26,-.45,.487,4.12,.531,WHITE,METAL,.039)
	box(0,.653,-.45,.602,.924,.629,NAVY,METAL,.033)
	for h in [1.088,3.711]:box(0,h,-.45,.617,.128,.65,BIRD,METAL,.017)
	for side in [-1,1]:
		at(x+side*.298,0,16.55,side*90.)
		box(0,2.943,0,.738,.774,.154,NAVY,METAL,.023)
		word(str(index*2+(1 if side<0 else 2)),0,2.94,.102,.075,WHITE,.66)
		at(x,0,17+side*2.565)
		for dx in [-.53,.53]:bollard(dx,0)
		box(0,.609,0,1.055,.128,.129,GOLD,METAL,.025)
	at(x,.228,PUMP_Z,90.)
	tag_item("pump","Trụ bơm xăng","gas",index,"base","forecourt.gd::island","Sân bơm")
	dispenser()
	end_item()
	at(x,.228,15.29)
	tag_item("squeegee","Bộ lau kính","gas",index,"base","forecourt.gd::island","Sân bơm")
	box(0,.406,0,.81,.806,.66,NAVY,RIB,.052)
	box(0,.863,0,.874,.161,.734,SILVER,METAL,.025)
	box(0,.947,0,.59,.021,.46,INK,TAR)
	box(0,.658,-.399,.382,.41,.203,BLACK,PLASTIC,.02)
	line(Vector3(0,.79,-.41),Vector3(.155,1.21,-.41),.05,IRON)
	box(.15,1.21,-.41,.347,.058,.08,SUN,PLASTIC,.012)
	end_item()

func price_sign()->void:
	layer="pylon"
	at(-9.,0,24.3,-16)
	base(0,1.273,0,.56,2.555,.55,NAVY,METAL,.036)
	box(0,.391,0,.882,.78,.833,"9d9588",STONE,.035)
	for h in [1.02,1.24]:box(0,h,0,.59,.109,.574,GOLD,METAL,.012)
	box(0,4.45,0,3.52,4.01,.433,NAVY,METAL,.057)
	box(0,6.47,0,3.61,.119,.51,SILVER,METAL,.025)
	var start:=frame
	for side in 2:
		frame=start.rotated_local(Vector3.UP,side*PI)
		box(0,5.75,.235,3.33,1.186,.072,WHITE,0,.018,.45)
		finch(-.906,6.075,.315,.096)
		word("RED",.613,5.988,.297,.062,BIRD,.11)
		word("FINCH",.615,5.495,.291,.057,NAVY,.06)
		box(0,5.036,.22,3.58,.164,.093,BIRD,METAL,.011,.34)
		for i in 3:
			var h:float=4.58-.646*i
			box(0,h,.234,3.302,.586,.081,WHITE,PLASTIC,.011,.43)
			box(-.924,h,.286,1.357,.563,.043,[BIRD,NAVY,"356950"][i])
			word(["REG","PLUS","SUPER"][i],-.927,h,.332,.037,WHITE,.57)
			word(["1.19","1.29","1.39"][i],.54,h,.305,.059,NAVY,0.)
			word("9",1.372,h+.106,.296,.026,NAVY,0.)
			word("10",1.37,h-.123,.299,.022,NAVY,0.)
			box(1.376,h-.009,.297,.247,.019,.023,NAVY)
		word("OPEN  24 HRS",0,2.744,.252,.044,GOLD,.67)

func paving()->void:
	layer="yard"
	at(0,0,0)
	box(0,-.126,4.8,22.89,.216,25.06,"847f71",ROAD)
	box(0,-.122,23.19,22.89,.208,11.72,"827f74",ROAD)
	box(0,.018,5.01,17.86,.111,2.12,"d4c8b2",STONE,.026)
	for i in range(-4,5):
		box(i*1.92,.076,5.05,.022,.009,2.004,"918775")
	for s in [-1,1]:
		box(s*5.139,.048,6.043,7.48,.107,.118,GOLD,METAL,.011)
		for i in range(3):box(s*(1.38+i*2.92),.001,8.66,.096,.022,5.13,WHITE)
		for x in [2.84,5.76]:
			box(s*x,.099,6.997,1.715,.21,.254,"c3baa3",STONE,.034)
			for dx in [-.657,.657]:box(s*x+dx,.184,6.998,.218,.065,.265,SUN,METAL,.011)
	for i in 5:
		for j in 3:box((i-2)*4.385,-.051,13.56+j*3.47,4.353,.13,3.439,"baaf98" if (i+j)%3 else "b5aa95",STONE,.014)
	for x in [-3.31,3.31]:
		box(x,.001,24.47,.252,.019,1.839,WHITE)
		for s in [-1,1]:
			at(x+s*.311,0,23.857,s*38)
			box(0,.005,0,.219,.016,.909,WHITE)
		at(0,0,0)
	for x in [-9.,9.]:
		box(x,.065,24.3,4.43,.17,2.13,"c4bca7",STONE,.054)
		box(x,.135,24.3,4.103,.066,1.82,"765839",TAR)
	for s in [-1,1]:
		for j in range(4):
			box(s*10.9,.041,-6.35+j*2.78,.26,.114,2.73,"b8b09f",STONE,.021)
		box(s*8.76,.012,11.,1.02,.077,.515,IRON,METAL,.012)
		for j in 11:box(s*8.76+(j-5)*.084,.054,11.,.044,.015,.404,INK)
	box(-3.87,-.013,26.76,3.767,.026,1.298,"59564d",TAR,.006)
	for x in [-5.,-3.87,-2.74]:
		box(x,.003,26.76,.677,.057,.693,IRON,METAL,.018)
		box(x,.036,26.76,.494,.031,.492,"a99d80",RIB,.008)
		box(x,.056,26.76,.185,.018,.192,BIRD,METAL,.005)
	price_sign()
	fascia_fuel()
	for i in 3:island(ISLANDS[i],i)

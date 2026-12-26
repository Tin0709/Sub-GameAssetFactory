extends "res://scenes/dev/architecture/creek/residential.gd"
## Pine Hollow, 1961 court with a 1988 wash annex. +Z faces old Mill Road.
const PINE="23514c"
const SEA="42837a"
const RUSSET="bd5034"
const CHALK="ffe3ac"
const SLATE="324849"
const BAY=4.6
const LEFT=-15.5
const BREAK=7.5
const FRONT=4.2
const BAY_SRC="pine_hollow.gd::guest"
const DESK_SRC="pine_hollow.gd::reception"
const LOT_SRC="pine_hollow.gd::court"
const ROOMS=["101","102","103","104","105"]
const QUILTS=["bc6539","4a8084","9e4540","57785e","bd853b"]

func build(index:int)->void:
	name="Pine Hollow"
	style=index
	width=15.5
	depth=FRONT
	entrance=11.05
	cover.footprint=Rect2(-16.,-4.78,32.,11.95)
	joint_span=36
	joint_origin=Vector3(18,1,10)
	begin()
	add_child(glass_above)
	exterior()
	for i in ROOMS.size():guest(i,5.2-i*BAY)
	reception()
	court()
	memories()
	batch_glass(layers.glass)
	finish()
	for node in batch_nodes.values():
		if node.multimesh.mesh==chamfer:bevel_batches.append(node.multimesh)
	plants.planting=planting
	plants.setup(self)
	field=SunMap.bake(illumination.bind(0))
	use_light(mat,field)
	cover.setup(mat,[layers.roof])
	condition(false)
	stops=[["Nhận phòng",11.05,7.5],["Sổ khách",10.9,3.03],["Phòng 101",4.18,2.24],["Phòng 103",-5.1,1.59],["Phòng tắm",-5.13,-2.05],["Giặt ủi",13.8,-1.25],["Biển đường",8.,11.],["Hiên",-11.,5.22]]
	shots=[["Sân xe",18.5,2.24,20.5,2,2.64,4],["Lễ tân",10.182,1.592,3.78,9.1,1.254,1.42],["Phòng 101",4.028,1.561,2.92,6.11,1.072,.52],["Bàn viết",-4.5,1.57,.05,-3.1,1.05,3.59],["Phòng tắm",-5.12,1.59,-1.585,-3.76,1.088,-3.72],["Giặt ủi",15.04,1.59,-1.125,13.33,1.035,-3.46],["Biển hiệu",11.24,1.52,22.61,5.5,4.42,15.44],["Dãy hiên",-13.,1.57,5.64,1.,1.47,5.26],
		["Văn phòng",11.377,1.58,-1.015,9.45,1.067,-3.409],["Chuyến đi câu",.516,1.58,1.913,1.831,1.319,3.445],
		["Phòng 102",.51,1.68,8.526,1.35,1.43,4.22],["Đá lạnh",13.655,1.486,7.091,13.619,.971,5.11],
		["Mặt sau",-11.35,1.73,-6.274,-6.97,1.861,-4.25]]

func illumination(x:float,z:float,_level:int)->Color:
	var edge:=minf(width-absf(x),depth-absf(z))
	var sky:=.12+.44*exp(-maxf(0.,FRONT-z)*.61)+.16*exp(-absf(z+FRONT))
	var fill:=.14
	if edge>-.35:
		for p:Vector2 in lamps_at[0]:fill+=.72/(1.+.58*p.distance_squared_to(Vector2(x,z)))
	var door:=entrance if x>BREAK else 3.95-BAY*clampf(roundf((3.95-x)/BAY),0.,4.)
	var spill:=.61*exp(-.26*(z-5.0)**2-.63*(x-door)**2)
	spill+=.95*exp(-.17*(z-6.77)**2-.146*(x-11.17)**2)
	spill+=.69*exp(-.18*(z-15.65)**2-.22*(x-5.5)**2)
	return Color(sky,minf(.99,fill),spill,smoothstep(-.08,.22,edge))

func planting(f,stage:int)->void:
	for j in 11:
		var x:=2.95+j*.51
		if stage==0:f.shrub(Vector3(x,.18,15.49+.34*sin(j*3.)),.39+.21*cos(j*1.7),j%2==0)
		else:f.shrub(Vector3(-14.5+j*.75,.02,7.13+.37*sin(j*2.)),.32,j%4==0)
	for j in 8:f.shrub(Vector3(-16.33,.015,stage*6.-4.+j*.83),.59,j%3==0)

func pier(x,z):
	box(x,1.50,z,.376,3.,.376,CORD,WOOD,.012,0.,true)
	hit(x,1.5,z,.34,3.,.34)

# Each span owns its two ends. The interior and exterior faces meet at the jamb.
func run_panel(a:float,b:float,lo:=0.,hi:=3.):
	var w:=b-a
	if w<.001:return
	var y:=(lo+hi)*.5
	var x:=(a+b)*.5
	box(x,y,0,w,hi-lo,.254,"e0b976",WOOD)
	box(x,y,-.142,w,hi-lo,.03,"f0d6aa",CLOTH)
	if lo==0.:
		box(x,.326,.151,w,.652,.048,"99503c",BRICK)
		box(x,.69,.16,w,.076,.072,CHALK,STONE)
		box(x,.096,-.175,w,.192,.036,CEDAR,WOOD)
	hit(x,y,0,w,hi-lo,.314)

func portal(x:float,caption:String):
	run_panel(x-.91,x+.91,2.52,3.)
	for s in [-1,1]:
		box(x+s*.78,1.13,0,.26,2.26,.376,PINE,WOOD,.012,0.,true)
		hit(x+s*.78,1.13,0,.26,2.26,.36)
	box(x,2.39,0,1.82,.26,.397,PINE,WOOD,.012)
	# Open panel parked against the inside face on the left.
	box(x-.542,1.116,-.804,.104,2.232,1.268,RUSSET,ink(23,WOOD),.014,0.,true)
	box(x-.457,1.051,-1.305,.085,.137,.126,SUN,METAL,.012)
	hit(x-.542,1.116,-.804,.104,2.232,1.268)
	box(x,2.416,.219,1.06,.251,.056,SLATE,METAL,.012)
	if caption.is_valid_int():
		for i in 3:word(caption[i],x+(i-1)*.164,2.416,.25,.027,BULB,1.41)
	else:word(caption,x,2.416,.25,.023,BULB,1.25)
	box(x,2.69,.221,.428,.166,.25,CORD,WOOD,.018)
	box(x,2.558,.24,.358,.103,.197,BULB,CHINA,.023,1.1)
	emitter(x,2.37,.63,3.72,1.28,3)

func casement(x:float,w:float,curtain:String):
	run_panel(x-w*.5,x+w*.5,0.,.93)
	run_panel(x-w*.5,x+w*.5,2.39,3.)
	hit(x,1.66,0,w,1.46,.16)
	for side in [-1,1]:
		box(x+side*(w*.5-.078),1.66,0,.156,1.46,.371,PINE,WOOD,.012,0.,true)
		box(x,1.66+side*.649,0,w-.312,.162,.371,PINE,WOOD,.011)
		box(x+side*(w*.5-.365),1.653,-.246,.49,1.526,.145,curtain,ink(45,CLOTH),.024)
	box(x,1.66,0,.081,1.136,.156,CHALK,WOOD)
	box(x,1.81,0,w-.312,.065,.125,CHALK,WOOD)
	box(x,.88,.203,w+.113,.105,.177,CHALK,WOOD,.012)
	pane(x,1.66,0,w-.315,1.135)

func partition(x,z,w,angle,door:=INF):
	at(x,0,z,angle)
	var a:float=-w*.5
	if door!=INF:
		var l:float=door-.83
		base((l+a)*.5,1.5,0,l-a,3.,.18,"eacda4",CLOTH,0.)
		for side in [-1,1]:
			base(door+side*.728,1.134,0,.204,2.268,.264,WALNUT,WOOD,.009)
		box(door,2.386,0,1.66,.236,.288,WALNUT,WOOD)
		box(door,2.752,0,1.66,.496,.18,"eacda4",CLOTH)
		a=door+.83
	base((a+w*.5)*.5,1.5,0,w*.5-a,3.,.18,"eacda4",CLOTH,0.)


func exterior():
	layer="walls"
	at(0,0,0)
	for side in [-1,1]:
		for k in [-1,1]:pier(side*width,k*FRONT)
	base(0,-.086,0,31.31,.16,8.714,"8f7865",STONE,0.)
	at(0,0,-FRONT,180.)
	run_panel(-15.312,15.312)
	# Common service run and capped vents above each bath.
	for i in 5:
		var center:float=-5.2+i*BAY
		box(center,2.427,.18,.694,.491,.151,SLATE,ink(56,METAL))
		box(center,2.705,.229,.816,.072,.228,PINE,METAL)
	for x in [-14.98,-7.5,6.3,14.98]:
		box(x,1.536,.455,.144,3.072,.145,IRON,METAL)
		box(x,3.086,.573,.144,.164,.379,IRON,METAL)
		for y in [.441,2.79]:box(x,y,.326,.217,.076,.44,PINE,METAL)
	box(0,3.114,.621,31.89,.15,.164,PINE,METAL)
	at(LEFT,0,0,-90.)
	run_panel(-4.012,4.012)
	at(width,0,0,90.)
	run_panel(-4.012,.29)
	portal(1.2,"LAUNDRY")
	run_panel(2.11,4.012)
	for j in 5:
		var x:float=5.2-BAY*j
		at(x,0,FRONT)
		run_panel(-2.112 if j==4 else -2.3,-2.16 if j!=4 else -2.07)
		portal(-1.25 if j!=4 else -1.16,ROOMS[j])
		run_panel(-.34 if j!=4 else -.25,-.19)
		casement(.91,2.2,"dba15b" if j%2==0 else "7b9a87")
		run_panel(2.01,2.3)
		partition(x+2.3,0.,8.086,90.)
		partition(x,-1.42,4.42,0.,-1.18)
	at(0,0,FRONT)
	run_panel(BREAK,7.85)
	casement(9.,2.3,"ba5e38")
	portal(11.06,"OFFICE")
	run_panel(11.97,15.312)
	partition(11.5,-.55,7.686,0.,-.56)
	partition(11.8,-2.341,3.402,90.)
	at(0,0,0)
	box(11.456,-.002,0.,7.774,.016,8.086,"d7b880",TILE)
	# Continuous porch and rhythm of brick pier bases.
	layer="court"
	box(0,-.051,5.634,31.8,.116,2.555,"c6ae8b",STONE)
	layer="yard"
	for j in 6:
		var x:float=LEFT+j*BAY
		base(x,.396,6.48,.578,.778,.558,"a95c42",BRICK)
		box(x,.837,6.48,.618,.104,.60,CHALK,STONE,.014)
		base(x,1.817,6.48,C_POST,1.856,C_POST,SEA,WOOD,.016)
		box(x,2.68,6.48,.602,.13,.385,PINE,WOOD,.013)
	for x in [12.16,15.5]:
		base(x,1.376,6.48,.34,2.738,.34,PINE,WOOD)
	layer="roof"
	at(0,0,0)
	box(0,2.8975,6.48,31.82,C_LINTEL,.367,CORD,WOOD,.012)
	box(0,3.083,1.07,31.9,.166,11.66,"f1ce92",WOOD)
	# 1961 standing-seam main ridge and gabled reception cross wing.
	for j in 10:
		var d:float=11.92-j*1.16
		# The main ridge terminates inside the cross wing, clear of its eaves.
		box(0 if j==0 else -2.275,3.277+j*.222,1.07,32.04 if j==0 else 27.49,.222,d,SLATE if j==0 else PINE,RIB)
	box(-2.308,5.427,1.07,27.554,.082,.68,"568876",METAL,.011)
	box(-4.66,3.257,7.058,22.81,.182,.103,SEA,METAL)
	box(-4.66,3.173,7.074,22.81,.041,.139,SUN,METAL)
	for j in 8:
		var w:float=9.48-j*1.126
		box(11.47,3.5485+j*.321,1.2175,w,.321,12.515,RUSSET if j==0 else "914032",RIB)
		box(11.47,3.5485+j*.321,7.503,w-.432,.321,.056,"bb7946",WOOD)
		for side in [-1,1]:box(11.47+side*(w*.5-.108),3.5485+j*.321,7.503,.216,.321,.056,CHALK,WOOD)
	box(11.47,6.037,1.216,.49,.162,12.68,RUSSET,METAL)
	box(11.47,4.355,7.58,4.36,.978,.133,PINE,WOOD,.023)
	word("PINE HOLLOW",11.47,4.36,7.651,.06,BULB,.42)
	box(11.47,3.151,7.231,9.45,.462,.66,CORD,WOOD)
	for x in [10.57,12.37]:
		box(x,5.041,7.678,.527,.113,.365,CORD,METAL,.012)
		box(x,4.943,7.717,.411,.084,.217,BULB,CHINA,.014,1.23)
	emitter(11.47,3.74,8.3,4.75,1.6,3)
	for x in [-11.5,-2.3,4.7]:
		box(x,4.85,-.45,.44,1.08,.435,IRON,METAL)
		box(x,5.417,-.45,.58,.104,.551,SILVER,METAL,.013)


func guest(i:int,x:float):
	var code:String=ROOMS[i]
	var title:="Phòng "+code
	layer="floor"
	furnishing_slot=code
	at(x,0,0)
	box(0,0,1.356,4.42,.012,5.373,["947353","957259","826044","926549","ac7450"][i],CLOTH)
	box(0,0,-2.776,4.419,.012,2.532,"e3cfaa",TILE)
	layer="decor"
	zone(x,1.31,4.6,5.46,title)
	zone(x,-2.8,4.6,2.76,"Tắm "+code)
	at(x+1.05,.006,.98,-90.)
	bed(QUILTS[i],1.81)
	at(x+1.87,.006,-.495,-90.)
	chest(.777,2)
	lamp(.691,LINEN if i%2 else "edaa61")
	at(x+2.17,1.952,.998,-90.)
	landscape()
	at(x-1.879,.006,1.003,90.)
	var start:=furniture_rows.size()
	crt()
	for j in range(start,furniture_rows.size()):furniture_rows[j].slot=code+"-tv"
	furnishing_slot=code
	at(x+.899,.006,3.47,180.)
	table(1.966,.739,.754)
	at(x+1.286,.006,2.735,180.)
	chair(0,0)
	at(x+.257,.76,3.513,180.)
	telephone(code)
	at(x+1.197,.006,-3.055)
	tag_item("wc","Bồn cầu","bath",code,"base","fixtures.gd::wc_parts")
	hit(-.801,.35,-.045,.636,.708,1.185)
	frame=frame.translated_local(Vector3(-.801,0.,-.145))
	tagged.recipe=["wc_parts"]
	wc_parts(1)
	end_item()
	at(x-1.112,.006,-3.604)
	tub()
	tag_item("shower_rail","Rèm và sen tắm","bath",code,"pine",BAY_SRC)
	box(0,1.449,-.417,1.944,1.72,.044,"9ac1b3",TILE)
	box(0,2.264,.463,1.94,.048,.049,SILVER,METAL)
	for side in [-1,1]:box(side*.946,2.264,.023,.046,.047,.846,SILVER,METAL)
	for j in 4:
		box(-.847+.118*j,1.491,.456+.037*(j%2),.119,1.526,.066,SEA if j%2 else PINE,CLOTH)
	box(.62,2.09,-.235,.066,.063,.336,SILVER,METAL)
	box(.62,2.005,-.112,.177,.111,.169,IRON,METAL,.022)
	end_item()
	at(x+1.588,.006,-3.72)
	tag_item("vanity","Chậu rửa","bath",code,"pine",BAY_SRC)
	base(0,.416,0,.924,.832,.61,SEA,ink(23,WOOD))
	box(0,.877,.023,1.054,.09,.695,MILK,CHINA,.02)
	box(0,.924,.072,.69,.018,.401,"90acac",GLAZE)
	box(0,1.036,-.168,.069,.234,.072,IRON,METAL)
	box(0,1.149,-.076,.067,.065,.184,SILVER,METAL)
	box(0,1.821,-.29,.892,1.046,.08,WALNUT,WOOD,.021)
	box(0,1.821,-.24,.752,.898,.027,"81a5ac",GLAZE)
	end_item()
	at(x+.915,.008,4.514)
	layer="walls"
	tag_item("ptac","Điều hòa xuyên tường","utility",code,"sage",BAY_SRC,"Hiên "+code)
	base(0,.385,0,1.39,.523,.676,"d8c8ac",ink(56,METAL),.032)
	box(0,.673,0,1.465,.056,.714,CREAM,METAL,.011)
	end_item()
	layer="decor"
	if i==0 or i==3:
		at(x+.742,.76,3.474,180.)
		mug(0,0,0,WINE if i==0 else PINE)
	if i==1 or i==4:
		at(x+.911,.76,3.479,180.)
		suitcase(code)
	if i==1:
		# The fishing tournament handbill is pinned beside the desk.
		at(x+2.192,1.594,3.276,-90.)
		tag_item("derby","Áp phích giải câu cá","decor",code,"creek",BAY_SRC)
		box(0,0,0,.794,.594,.038,MILK,ink(48,CLOTH))
		end_item()
	if i==3:
		at(x+1.73,.76,3.624,180.)
		books(0,0,0,5)
	if i==2:
		at(x+1.24,.76,3.41,173.)
		tag_item("post","Thư gửi về nhà","office",code,"postcard",BAY_SRC)
		box(0,.012,0,.412,.024,.274,MILK,ink(47,CLOTH))
		box(-.326,.012,0,.202,.024,.157,MILK,ink(55,CLOTH))
		box(.116,.034,0,.023,.022,.221,RED,WOOD)
		end_item()

func telephone(code):
	tag_item("dial","Điện thoại bàn","office",code,"ivory",BAY_SRC)
	box(0,.067,0,.339,.134,.247,LINEN,ink(57,PLASTIC),.019)
	box(0,.167,-.081,.39,.067,.085,CORD,PLASTIC,.02)
	for s in [-1,1]:box(s*.138,.133,-.081,.088,.104,.117,CORD,PLASTIC)
	end_item()

func suitcase(code):
	tag_item("case","Va li da","decor",code,"brass",BAY_SRC)
	box(0,.172,0,.526,.344,.258,CEDAR,ink(59,WOOD),.014)
	for s in [-1,1]:box(s*.093,.373,0,.032,.058,.044,SUN,METAL)
	box(0,.418,0,.218,.032,.044,CORD,WOOD)
	end_item()

func reception():
	layer="decor"
	zone(11.5,1.77,8.,4.75,"Lễ tân")
	zone(9.65,-2.38,4.3,3.65,"Văn phòng")
	zone(13.65,-2.38,3.7,3.65,"Giặt ủi")
	at(9.085,.006,1.603)
	tag_item("checkin","Quầy nhận phòng","shop","desk","pine",DESK_SRC)
	hit(0,.531,0,2.758,1.055,.863)
	box(0,.068,0,2.516,.136,.69,CORD,WOOD)
	box(0,.536,0,2.681,.81,.748,PINE,WOOD)
	for side in [-1,1]:
		box(side*1.237,.536,.392,.097,.81,.036,CORD,WOOD)
		box(0,.536+side*.32,.39,2.38,.036,.029,SUN,METAL)
	box(0,.996,0,2.758,.112,.863,HONEY,WOOD,.024)
	box(0,.522,.389,.671,.502,.043,PINE,ink(55,METAL))
	box(.626,1.085,0,.638,.066,.442,CORD,WOOD)
	box(.626,1.133,0,.588,.031,.406,MILK,ink(47,CLOTH))
	box(-.123,1.087,.197,.217,.07,.203,CORD,METAL)
	box(-.123,1.164,.197,.165,.085,.17,SUN,METAL,.038)
	box(-.123,1.228,.197,.052,.047,.053,SILVER,METAL)
	end_item()
	at(7.627,1.774,1.994,90.)
	furnishing_slot="lobby"
	landscape()
	at(8.155,1.058,1.557,180.)
	telephone("desk")
	at(9.012,1.756,-.381)
	tag_item("keys","Bảng chìa khóa","office","desk","5",DESK_SRC)
	box(0,0,0,1.713,1.142,.158,CORD,ink(58,WOOD))
	end_item()
	at(13.83,.006,2.006,-90.)
	furnishing_slot="lobby"
	sofa(MOSS,2)
	at(14.795,.006,3.57)
	planter(0,0,0)
	at(9.09,.006,-3.394)
	furnishing_slot="manager"
	table(2.45,1.098,.788)
	computer(-.177,.788,0.)
	at(9.589,.794,-3.599)
	books(0,0,0,4)
	at(9.391,2.13,-4.007)
	landscape()
	at(9.05,.006,-2.224)
	chair(0,0)
	at(11.13,.006,-3.498)
	cabinet(0,0)
	for i in 2:
		furnishing_slot="wash"+str(i)
		at(12.523+i*.911,.006,-3.664)
		laundry()
	at(14.625,.006,-3.628)
	tag_item("linen","Kệ khăn dự phòng","utility","wash","oak",DESK_SRC)
	hit(0,.952,0,1.267,1.904,.706)
	for s in [-1,1]:box(s*.577,.935,0,.111,1.87,.703,WALNUT,WOOD,0.,0.,true)
	for j in 4:
		var y:=.218+j*.539
		box(0,y,0,1.05,.084,.692,HONEY,WOOD)
		if j<3:
			for n in 3:box(.069*(j-1),y+.102+n*.12,0,.85,.12,.605,MILK if j!=1 else MOSS,ink(24,CLOTH),.029 if n==2 else 0.)
	end_item()
	at(12.013,1.474,-1.573,90.)
	tag_item("breaker","Tủ cầu dao","utility","wash","pine",DESK_SRC)
	box(0,0,0,.874,1.1,.246,"607574",ink(33,METAL))
	box(0,-.875,0,.081,.65,.077,IRON,METAL)
	end_item()


func court():
	at(0,0,0)
	layer="court"
	# Drop the approach below the diagonal asphalt and above its shoulder.
	box(-2.61,-.064,11.02,27.06,.108,8.2,"968c7d",ROAD)
	box(13.53,-.064,8.539,5.22,.108,3.238,"968c7d",ROAD)
	box(11.91,-.086,12.58,10.,.10,5.02,"968c7d",ROAD)
	box(-5.1,-.085,19.11,6.832,.10,8.98,"968c7d",ROAD)
	for i in 2:
		var edge:float=-8.587+i*6.974
		box(edge,.036,18.685-i*.974,.142,.167,7.13-i*1.948,CREAM,STONE)
	box(17.46,-.072,3.379,2.64,.116,19.7,"aca695",ROAD)
	box(.95,-.046,-7.334,24.08,.106,1.683,"788249",CLOTH)
	for x in [-11.,12.9]:box(x,.034,-7.33,.18,.193,1.697,"b7aa92",STONE)
	box(.95,.034,-6.53,24.08,.193,.097,"b7aa92",STONE)
	box(0,-.08,-5.309,32.28,.12,1.864,"a29d86",ROAD)
	for i in 9:
		var x:float=-14.1+i*3.06
		box(x,-.005,9.281,.091,.012,4.625,"e9cb84",METAL)
		if i<8:
			box(x+1.53,.073,7.429,1.981,.166,.208,"d5c6a5",STONE,.025)
	box(-15.8,.07,9.04,.176,.16,4.42,CREAM,STONE)
	for j in 6:box(-13.46+j*5.02,.013,5.6,.033,.014,2.47,"7e6853",STONE)
	at(5.5,0,15.29,32.)
	tag_item("pine_sign","Biển Pine Hollow","shop","approach","sunset",LOT_SRC,"Lối xe vào")
	base(0,.179,0,2.05,.411,.73,"974433",BRICK)
	box(0,.419,0,2.266,.069,.805,CHALK,STONE)
	for side in [-1,1]:base(side*.678,2.273,0,.22,3.681,.22,PINE,METAL)
	box(0,5.037,0,5.345,1.871,.436,RUSSET,METAL,.045)
	box(0,6.66,0,2.032,1.431,.353,PINE,METAL,.042)
	box(0,3.576,0,2.146,.656,.316,SLATE,METAL,.021)
	var root:=frame
	for side in [0,1]:
		frame=root.rotated_local(Vector3.UP,side*PI)
		box(0,6.664,.181,1.882,1.398,.044,PINE,ink(55,METAL),0.,.59)
		box(0,5.033,.239,5.176,1.69,.074,PINE,METAL,.017)
		word("PINE HOLLOW",0,5.493,.282,.071,BULB,1.18)
		word("MOTEL",0,4.742,.284,.097,"ffba5b",1.53)
		for s in [-1,1]:
			for k in 3:box(s*(1.796+k*.099),4.739-k*.112,.282,.46+.136*k,.052,.033,SUN,METAL,0.,.91)
		word("VACANCY",0,3.578,.165,.042,"ff7f51",1.25)
	frame=root
	emitter(0,4.11,1.,5.,1.37,3)
	end_item()
	at(14.457,.007,4.962)
	tag_item("ice","Tủ đá","gas","porch","lodge",LOT_SRC,"Hiên")
	base(0,.719,0,1.693,1.438,1.061,MILK,METAL,.043)
	box(0,1.516,0,1.751,.156,1.099,SEA,METAL,.022)
	for s in [-1,1]:
		box(s*.39,.637,.55,.725,.916,.083,SKY,METAL,.032)
		box(s*.102,.622,.633,.064,.301,.083,IRON,METAL)
	word("ICE",0,1.272,.54,.029,PINE,0.)
	end_item()
	at(12.851,.007,4.966)
	tag_item("soda","Máy bán nước","shop","porch","pine",LOT_SRC,"Hiên")
	base(0,1.042,0,1.208,2.084,1.051,RUSSET,METAL,.051)
	box(0,1.691,.546,1.052,.546,.067,CHALK,METAL,.015,.45)
	word("POP",0,1.697,.585,.049,RUSSET,0.)
	box(-.137,.991,.545,.581,.78,.062,RED,ink(32,PLASTIC),0.,.26)
	box(.361,.991,.553,.278,.68,.092,INK,ink(34,METAL))
	box(0,.362,.532,.795,.211,.041,INK)
	end_item()

func memories():
	layer="wear"
	for i in 18:
		at(-14.+fmod(7.82*i,27.),.006,7.86+fmod(3.31*i,6.24),i*73.)
		box(0,0,0,.11+.043*(i%4),.014,.297,"a58454",CLOTH)
	layer="story"
	at(.6,0,4.55)
	for i in 2:
		frame=Transform3D(Basis(Vector3.BACK,.088 if i==0 else -.125),Vector3(.6+.91,1.31+.482*i,4.418))
		box(0,0,0,2.654,.241,.064,CEDAR,WOOD,.015)
	at(10.484,1.058,1.975)
	# A small handwritten closure left beside the register.
	box(-.562,.208,0,.724,.416,.071,CORD,WOOD)
	word("CLOSED",-.562,.208,.04,.018,MILK,0.)

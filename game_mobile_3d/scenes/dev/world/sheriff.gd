extends "homestead.gd"
## Mill Road satellite office. Public intake, dispatch, paper records and
## a rear staff entrance. No holding cells in this small branch.
const SOURCE="../../world/sheriff.gd::"
const SLATE="31445a"
const FINISH="d8c9a6"
const BADGE="e6af4d"
const STONEWORK="baaa92"
const ENAMEL="6c7975"
const PATINA="417678"
const ROSE="984237"

func build_lot(id:String,defer_fit:=false):
	super.build_lot(id,defer_fit)
	stops=[["Lối vào",2.29,8.03],["Tiếp dân",-1.21,3.59],["Trực ban",-1.52,.23],["Hồ sơ",-1.55,-4.31],["Vệ sinh",2.4,-3.92],["Cửa sau",0.,-7.33]]
	yaw_stops=[0.,0.,90.,0.,0.,180.]
	shots=[["Mill Road",7.95,3.2,19.33,0.,2.69,4.1],["Phù hiệu",-4.53,2.1,11.15,.35,3.09,7.2],
		["Tiếp dân",2.58,1.61,5.25,-1.136,1.235,2.07],["Trực ban",1.57,1.61,-1.375,-2.22,1.32,.22],
		["Bộ đàm",-1.92,1.546,.593,-3.55,1.12,-.215],["Ghế chờ",-1.51,1.632,3.02,-.66,1.065,5.9],
		["Hồ sơ",.595,1.59,-3.43,-2.71,1.25,-5.17],["Vệ sinh",2.38,1.62,-2.48,2.46,1.05,-5.838],
		["Biên nhận",-1.933,1.615,.832,-1.002,1.27,2.23],["Ăng ten",-5.25,7.68,-14.6,-.71,3.39,-4.5],
		["Bản đồ",.224,1.72,1.184,-2.214,1.54,-2.35],["Thông báo",-.917,1.628,4.85,-3.578,1.437,4.041]]

func build_plan():
	style=0
	trim=FINISH
	paper="d8d4be"
	accent=SLATE
	envelope([[-1.162,3.99,1.21],[2.29,1.678]],[[0.,1.59], [2.517,1.716,1.68]],
		[[-4.336,1.48,1.816],[.61,1.794,1.64]],[[-4.242,1.561,1.26],[.18,2.145,1.21]])
	# The return of the counter runs up to the fixed post, not the passage.
	at(0,0,0)
	for x in [-3.612,.971]:base(x,1.477,2.02,.495,2.954,.256,FINISH,WOOD)
	base(3.736,1.477,2.02,.342,2.954,.256,FINISH,WOOD)
	box(0.,2.692,2.02,7.831,.552,.248,SLATE,WOOD,.011)
	word("PUBLIC SERVICE",-1.344,2.692,2.161,.043,FINISH,0.)
	wall_run(0.,-2.55,0.,width*2.-.331,[0.,2.36])
	wall_run(1.05,-4.33275,90.,3.4035,[],0,1)
	zone(0.,4.082,2.*width,4.155,"Tiếp dân")
	zone(0.,-.263,2.*width,4.55,"Trực ban")
	zone(-1.51,-4.373,5.13,3.65,"Hồ sơ")
	zone(2.558,-4.373,3.02,3.65,"Vệ sinh")
	cap()

func build_roofs():
	layer="roof"
	at(0.,0.,0.)
	box(0.,3.113,0.,9.18,.151,13.538,FINISH,WOOD,.016)
	box(0.,3.264,0.,9.286,.207,13.598,SLATE,RIB,.014)
	for i in 11:
		box(0,3.431+.131*i,0,8.996-.797*i,.142,13.341-.797*i,spec[12],RIB,.007)
	box(0.,4.831,0.,.609,.155,5.066,"576971",RIB,.017)
	# A single radio aerial rises from the rear roof, with overlapping sockets.
	at(-1.05,0,-4.176)
	box(0,4.24,0,.667,.671,.69,SLATE,METAL,.013)
	box(0,4.583,0,.752,.114,.759,STONEWORK,METAL,.012)
	for i in 3:
		var r=.151-i*.04
		box(0.,5.16+i*1.147,0.,r,1.212,r,ENAMEL,METAL,.007)
		box(0.,5.59+i*1.147,0.,r+.069,.085,r+.069,IRON,METAL,.006)
	for i in 3:
		box(.626,6.949+.393*i,0.,1.315,.068,.074,SILVER,METAL,.008)
		box(1.25,6.949+.393*i,0.,.123,.111,.105,SLATE,METAL,.007)

func build_entry():
	layer="roof"
	at(0.,0.,depth)
	box(0.,2.927,1.189,8.725,.256,2.292,FINISH,WOOD,.018)
	box(0.,3.176,1.974,8.82,.579,.796,SLATE,RIB,.014)
	box(0.,3.352,1.195,8.82,.207,2.322,SLATE,RIB,.012)
	box(0.,3.491,1.94,8.924,.088,1.001,BADGE,METAL,.009)
	word("SHERIFF",1.83,3.187,2.411,.074,FINISH,.27)
	word("COUNTY",-1.286,3.182,2.409,.051,BADGE,.13)
	for x in [-2.557,2.298]:
		box(x,2.746,1.134,1.32,.126,.412,SLATE,METAL,.016)
		box(x,2.682,1.136,1.174,.085,.313,"ffc984",GLAZE,.017,.67)
		emitter(x,2.38,1.198,4.52,.688,3)
	layer="outside"
	for x in [-3.746,.851,3.758]:
		base(x,.417,1.958,.576,.994,.598,paint,BRICK)
		box(x,.937,1.958,.71,.147,.695,FINISH,STONE,.014)
		base(x,1.901,1.958,.327,1.821,.328,SLATE,METAL)
		for h in [1.104,2.72]:box(x,h,1.958,.424,.099,.416,BADGE,METAL,.008)
	box(0.,-.049,1.075,8.77,.122,2.392,"c9bfa9",STONE,.011)
	at(0.,0.,-depth,180.)
	box(0.,-.05,.862,2.24,.12,1.898,STONEWORK,STONE,.011)
	box(0.,2.731,.58,2.389,.129,1.557,SLATE,RIB,.012)
	box(0.,2.63,.523,.653,.084,.256,LINEN,GLAZE,.012,.48)
	emitter(0,2.41,.677,3.746,.67,3)

func build_wing():
	layer="roof"
	at(-3.12,3.179,depth+2.406)
	shield()
	layer="outside"
	# Volunteers maintain the flower boxes in front of the intake window.
	at(-1.348,0.,depth+.685)
	tag_item("sheriff_planter","Bồn hoa trước quầy","decor","porch","yellow",SOURCE+"build_wing","Hiên")
	hit(0.,.387,0.,3.184,.775,.644)
	box(0.,.251,0.,3.101,.49,.58,STONEWORK,STONE,.016)
	box(0.,.486,0.,3.152,.111,.628,trim,STONE,.012)
	box(0.,.547,0.,3.022,.012,.543,WALNUT,WOOD)
	for i in 5:
		var x=(i-2)*.565
		var top=.793+.069*sin(i*2.13)
		box(x,.639,0.,.573,.206,.42,MOSS,CLOTH)
		box(x+.069,top-.057,.051,.39,.212,.352,"64813d",CLOTH)
		preload("front_garden.gd").blooms(self,x,top,.01,"f0c35b" if i%2 else "eee2ba",i)
	end_item()
	# The emergency phone can be reached from the porch after hours.
	at(3.585,0.,depth+.239)
	tag_item("after_hours","Điện thoại ngoài giờ","office","porch","red",SOURCE+"build_wing","Hiên")
	box(.0,1.536,0.,.436,.718,.226,ROSE,METAL,.014)
	box(.0,1.481,.118,.373,.483,.059,SLATE,METAL,.008)
	box(.0,1.929,.04,.491,.071,.394,ROSE,METAL,.011)
	word("CALL",.0,1.809,.125,.015,FINISH,.12)
	box(-.078,1.465,.195,.064,.312,.075,ROSE,METAL,.008)
	for s in [-1,1]:box(-.078,1.465+.133*s,.175,.117,.075,.116,ROSE,METAL,.007)
	for i in 3:
		for j in 3:box(.048+.044*i,1.477+.048*j,.163,.03,.032,.032,SILVER,METAL)
	end_item()
	for s in [-1,1]:
		at(s*width,0.,0.,s*90.)
		for x in [-5.66,2.49,5.66]:
			box(x,1.541,.191,.428,3.079,.263,paint,BRICK,.011)
			box(x,.383,.194,.502,.817,.339,STONEWORK,STONE,.009)
			box(x,2.946,.185,.527,.171,.374,FINISH,STONE,.014)
		box(0.,.301,.194,12.035,.571,.157,STONEWORK,BLOCK)
		box(0.,.601,.187,12.044,.094,.223,FINISH,STONE,.008)
	at(-3.472,0.,-depth,180.)
	box(0.,1.445,.221,.489,.691,.274,ENAMEL,METAL,.012)
	box(0.,1.51,.372,.252,.208,.063,SLATE,GLAZE,.012)
	box(0.,.519,.224,.108,1.217,.119,IRON,METAL,.011)
	box(0.,2.427,.219,.108,1.298,.119,IRON,METAL,.011)

func shield():
	var pivot=frame
	for i in 8:
		var span=.891-.087*maxi(0,i-2)
		box(0.,.36-i*.103,0.,span,.105,.145,SLATE,METAL)
		box(0.,.36-i*.103,.077,span-.077,.105,.045,BADGE,METAL)
		if i>0 and i<7:box(0.,.36-i*.103,.105,span-.18,.105,.033,SLATE,METAL)
	for i in 6:
		frame=pivot.rotated_local(Vector3.BACK,i*TAU/6.)
		box(0.,.094,.133,.094,.201,.047,BADGE,METAL,.004,.207)
		box(0.,.2,.133,.074,.074,.056,FINISH,METAL,.009)
	frame=pivot

func age_lot():
	layer="wear"
	at(-1.16,0.,depth+.291)
	for i in 3:box(.0,1.363+i*.32,0.,4.343,.207,.083,"a47751",WOOD,.012)
	layer="story"
	at(-1.404,0.,2.449)
	for j in 4:box(.58*j,.036,1.05+.47*cos(j*3.41),.234,.011,.306,"eadabc",PACK)
	box(.0,1.64,0.,2.01,.527,.117,ROSE,METAL,.016)
	word("RELIEF",0.,1.655,.07,.072,LINEN,0.)
	for x in [-.85,.85]:box(x,1.987,0.,.051,.862,.051,IRON,METAL)
	layer="greenery"
	for i in 11:box(4.43+.089*cos(i),.084,-5.489+i*.221,.362,.264+.223*sin(i),.359,MOSS,CLOTH)

func fit():
	fitted=true
	layer="decor"
	at(0,0,0)
	box(0.,.013,0.,7.823,.019,12.058,"aaa591",TILE)
	at(2.453,.024,-4.85)
	washroom(true,0.,.031)

	at(-1.323,.023,2.02)
	intake()
	at(-1.127,.023,5.575,180.)
	waiting()
	at(-3.855,.023,4.213,90.)
	bulletins()
	at(-3.398,.023,-.126,90.)
	dispatch()
	at(-2.377,.023,-.281,-90.)
	swivel()
	at(-2.335,.023,-2.426)
	sector_map()
	at(3.819,.023,.155,-90.)
	shift_rack()
	for i in 2:
		at(-3.47,.023,-4.995+i*1.227,90.)
		archive(i)
	at(-1.912,.023,-5.564)
	evidence()

func intake():
	tag_item("report_counter","Quầy tiếp nhận","office","lobby","oak",SOURCE+"intake","Tiếp dân")
	hit(0.,.556,0.,4.129,1.129,.755)
	box(0.,.536,0.,4.119,.978,.536,WALNUT,WOOD)
	box(0.,.083,0.,4.106,.143,.611,SLATE,METAL,.007)
	box(0.,1.055,0.,4.219,.122,.746,HONEY,WOOD,.017)
	for i in 5:
		var x=.789*(i-2)
		box(x,.533,.291,.708,.73,.053,CEDAR,WOOD,.011)
		box(x,.535,.331,.616,.626,.031,WALNUT,WOOD,.008)
		for h in [.354,.755]:
			box(x,h,-.29,.745,.365,.067,HONEY,WOOD,.007)
			box(x,h+.038,-.332,.19,.038,.057,IRON,METAL,.006)
	var home=frame
	frame=home.translated_local(Vector3(0.,.559,.362)).scaled_local(Vector3.ONE*.79)
	shield()
	frame=home
	end_item()
	at(-2.741,1.139,2.053)
	tag_item("call_slips","Phiếu báo tin và chuông bàn","office","visitor","brass",SOURCE+"intake","Tiếp dân")
	for i in 2:
		box(.0,.037+i*.119,0.,.503,.074,.402,SLATE,METAL,.011)
		box(.0,.1+i*.119,.04,.407,.052,.361,LINEN,PACK)
		box(.0,.095+i*.119,-.171,.503,.074,.053,SLATE,METAL)
	box(.577,.028,0.,.245,.056,.236,IRON,METAL,.015)
	box(.577,.09,0.,.208,.084,.192,BADGE,METAL,.027)
	box(.577,.147,0.,.043,.073,.047,SILVER,METAL,.008)
	box(.577,.186,0.,.077,.013,.073,SILVER,METAL,.005)
	end_item()

func waiting():
	tag_item("county_wait","Ghế chờ lưng uốn","office","lobby","vinyl",SOURCE+"waiting","Tiếp dân")
	hit(0.,.468,0.,2.42,.931,.73)
	for s in [-1,1]:
		box(s*.933,.046,0.,.164,.083,.691,SLATE,METAL,.013)
		box(s*.933,.217,0.,.12,.34,.153,SLATE,METAL,.015)
	box(0.,.355,0.,2.331,.119,.373,ENAMEL,METAL,.012)
	for i in 3:
		var x=(i-1)*.8
		box(x,.459,.038,.759,.104,.592,PATINA,CLOTH,.024)
		box(x,.709,-.246,.758,.511,.132,PATINA,CLOTH,.017)
		box(x,.951,-.257,.761,.071,.141,ENAMEL,METAL,.009)
		for j in 5:box(x+(j-2)*.122,.748,-.174,.026,.225,.019,"34605c",CLOTH)
		box(x,.588,-.328,.117,.469,.052,SLATE,METAL)
	for s in [-1,1]:
		box(s*1.217,.494,0.,.052,.263,.081,ENAMEL,METAL)
		box(s*1.216,.636,.012,.092,.065,.557,HONEY,WOOD,.014)
	end_item()

func bulletins():
	tag_item("bulletins","Bảng tin tìm đồ thất lạc","office","visitors","paper",SOURCE+"bulletins","Tiếp dân")
	box(0.,1.552,.001,2.353,1.581,.106,WALNUT,WOOD,.019)
	box(0.,1.551,.062,2.199,1.463,.041,"9f7853",CLOTH)
	box(0.,2.107,.093,2.1,.27,.054,SLATE,METAL,.007)
	word("FOUND",0.,2.112,.14,.031,FINISH,0.)
	for i in 3:
		var x=(i-1)*.682
		box(x,1.449,.1,.534,.792,.017,[LINEN,"bdc7b3","dfc180"][i],PACK)
		box(x,1.823,.121,.046,.047,.035,ROSE,METAL,.006)
		box(x,1.587,.124,.39,.303,.013,PATINA,PACK)
		for j in 3:box(x,1.327-.076*j,.121,.427-.027*j,.023,.014,SLATE,PACK)
	# A house key, a missing dog, a pair of glasses.
	box(-.742,1.601,.146,.127,.127,.021,BADGE,METAL,.009)
	box(-.744,1.601,.159,.062,.063,.008,PATINA,PACK)
	box(-.616,1.601,.145,.158,.039,.024,BADGE,METAL)
	box(-.561,1.563,.145,.038,.047,.024,BADGE,METAL)
	box(0.,1.578,.146,.18,.211,.016,LINEN,PACK)
	for s in [-1,1]:
		box(s*.093,1.633,.147,.059,.145,.019,WALNUT,PACK)
		box(s*.046,1.602,.157,.035,.027,.011,SLATE,PACK)
		box(.682+s*.082,1.59,.145,.139,.094,.022,SLATE,PACK)
		box(.682+s*.082,1.59,.159,.099,.054,.011,LINEN,PACK)
	box(0.,1.536,.157,.047,.031,.012,IRON,PACK)
	box(.682,1.603,.146,.067,.021,.017,SLATE,PACK)
	end_item()

func dispatch():
	tag_item("desk_radio","Bàn trực và nhật ký ca","office","dispatch","green",SOURCE+"dispatch","Trực ban")
	hit(0.,.42,0.,2.989,.839,.991)
	box(0.,.795,0.,2.967,.101,.975,ENAMEL,METAL,.018)
	box(0.,.849,0.,2.891,.016,.923,"596c5e",CLOTH)
	box(0.,.483,-.415,2.63,.473,.087,ENAMEL,METAL,.008)
	for s in [-1,1]:
		var x=s*1.064
		box(x,.407,0.,.642,.71,.837,ENAMEL,METAL,.014)
		for i in 3:
			box(x,.202+i*.209,.427,.597,.19,.059,"879183",METAL,.008)
			box(x,.246+i*.209,.471,.203,.044,.038,SLATE,METAL,.005)
	box(.85,.872,.204,.544,.027,.387,WALNUT,WOOD,.01)
	for i in 2:
		var x=.72+.257*i
		box(x,.899,.204,.248,.029,.354,LINEN,PACK)
		for j in 6:box(x,.916,.085+.041*j,.178,.006,.015,SLATE,PACK)
	cup(-1.206,.857,.265,.129,.155,FINISH)
	end_item()
	var table_frame=frame
	frame=table_frame.translated_local(Vector3(0.,.858,0.))
	tag_item("dispatch_radio","Máy liên lạc bàn và micro","office","dispatch","vhf",SOURCE+"dispatch","Trực ban")
	for i in 2:
		var y=.133+.241*i
		box(0.,y,-.123,1.038,.229,.527,IRON,METAL,.014)
		box(0.,y,.147,.962,.182,.043,SLATE,METAL,.009)
		for j in 5:box(-.308,y+.026*(j-2),.172,.223,.012,.024,ENAMEL,METAL)
		box(.0,y,.175,.279,.109,.023,"152d2c",GLAZE,.004)
		word("0"+str(3+i),0.,y,.198,.011,"95d67f",.26)
		for j in 3:box(.224+.089*j,y,.192,.057,.058,.057,[SILVER,BADGE,ROSE][j],METAL,.008)
	box(.0,.032,.339,.199,.061,.166,SLATE,METAL,.011)
	box(.0,.136,.34,.042,.196,.041,IRON,METAL,.004)
	box(.0,.268,.341,.118,.137,.081,IRON,METAL,.013)
	for i in 3:box(.0,.238+.029*i,.385,.084,.013,.011,SILVER,METAL)
	box(-.845,.086,-.124,.389,.159,.344,FINISH,METAL,.024)
	box(-.844,.184,-.221,.467,.082,.104,SLATE,METAL,.011)
	for s in [-1,1]:box(-.845+s*.18,.147,-.221,.116,.109,.131,SLATE,METAL,.017)
	for i in 3:
		for j in 3:box(-.844+.071*(i-1),.174,-.099+.06*j,.048,.022,.039,ENAMEL,METAL)
	end_item()
	frame=table_frame

func swivel():
	tag_item("office_swivel","Ghế xoay trực ban","office","radio","fabric",SOURCE+"swivel","Trực ban")
	hit(0.,.49,.0,.721,.987,.72)
	for i in 2:
		var r=.584 if i==0 else .084
		box(0.,.096,0.,r,.073,.668-r,IRON,METAL)
		for s in [-1,1]:box(.248*s*(1-i),.046,.248*s*i,.087,.084,.088,SLATE,METAL,.012)
	box(.0,.273,0.,.104,.341,.119,ENAMEL,METAL)
	box(.0,.46,0.,.648,.134,.592,SLATE,CLOTH,.029)
	box(.0,.631,-.323,.156,.432,.069,ENAMEL,METAL,.008)
	box(.0,.851,-.266,.643,.388,.119,SLATE,CLOTH,.024)
	end_item()

func sector_map():
	tag_item("dispatch_map","Sơ đồ khu vực trực ban","office","shift","1996",SOURCE+"sector_map","Trực ban")
	box(0.,1.596,0.,2.468,1.622,.109,WALNUT,WOOD,.018)
	box(0.,1.591,.061,2.335,1.467,.031,"d9cdaa",PACK)
	for i in 16:
		var x=(i-7.5)*.143
		var y=2.064-.039*i+.126*sin(i*.587)
		box(x,y,.086,.151,.078,.014,"497883",PACK)
		if i in [1,2,4,12,13,14]:
			box(x,1.221,.087,.135,.323+.088*cos(2*i),.011,MOSS,CLOTH)
	for y in [1.403,1.674,1.975]:
		box(-.221,y,.105,1.851,.029,.016,"a06a50",PACK)
	for x in [-.73,-.21,.122,.51]:box(x,1.637,.12,.027,1.266,.017,"a06a50",PACK)
	for x in [-.73,.122,.51]:box(x,1.672,.158,.066,.069,.057,ROSE,PLASTIC,.007)
	box(.813,1.155,.129,.596,.243,.033,SLATE,PACK)
	word("MILL",.816,1.156,.161,.022,FINISH,0.)
	end_item()

func shift_rack():
	tag_item("shift_lockers","Tủ trực ca","office","east","enamel",SOURCE+"shift_rack","Trực ban")
	hit(0.,.985,.258,2.186,1.971,.655)
	box(0.,.984,.273,2.18,1.775,.608,SLATE,METAL,.012)
	for s in [-1,1]:box(.994*s,.069,.282,.123,.166,.559,IRON,METAL)
	for i in 4:
		var x=(i-1.5)*.534
		box(x,.979,.582,.512,1.723,.058,ENAMEL,METAL,.011)
		for j in 4:
			for y in [.245,1.628]:box(x,y+j*.047,.611,.284,.024,.023,SLATE,METAL,.003)
		box(x-.136,.954,.624,.052,.213,.053,SILVER,METAL,.007)
		box(x,1.38,.622,.252,.134,.032,SLATE,METAL,.006)
		word("0"+str(i+1),x,1.381,.654,.015,LINEN,.0)
	end_item()

func archive(i):
	tag_item("incident_files","Tủ hồ sơ theo năm","office",str(i),"green",SOURCE+"archive","Hồ sơ")
	hit(0.,.783,.0,1.18,1.569,.833)
	box(0.,.787,0.,1.155,1.562,.762,ENAMEL,METAL,.021)
	for s in [-1,1]:
		var x=s*.283
		for j in 4:
			var y=.236+j*.366
			box(x,y,.385,.539,.341,.044,"879182",METAL,.009)
			box(x,y+.048,.416,.263,.099,.025,SLATE,METAL,.007)
			box(x,y+.048,.431,.233,.08,.015,LINEN,PACK)
			word(str(1981+i*8+j*2+(1 if s>0 else 0)),x,y+.047,.445,.009,IRON,0.)
			box(x,y-.063,.438,.19,.036,.067,SLATE,METAL,.006)
	end_item()

func evidence():
	tag_item("case_cartons","Hộp lưu sổ trực","office","rack","kraft",SOURCE+"evidence","Hồ sơ")
	hit(0.,1.024,.0,1.876,2.045,.753)
	for s in [-1,1]:
		for t in [-1,1]:box(s*.875,1.027,t*.318,.081,2.066,.072,ENAMEL,METAL,.005)
	for i in 4:
		var y=.144+.537*i
		box(0.,y,0.,1.833,.072,.691,SLATE,METAL,.007)
		for j in 3:
			var x=.532*(j-1)
			if (i==3 and j!=0) or (j==0 and i==1):continue
			box(x,y+.213,.0,.481,.354,.518,"b78857",PACK,.009)
			box(x,y+.388,.0,.514,.084,.552,"d5b37a",PACK,.009)
			box(x,y+.274,.26,.162,.047,.014,IRON,PACK)
			box(x,y+.156,.26,.214,.114,.014,LINEN,PACK)
	end_item()

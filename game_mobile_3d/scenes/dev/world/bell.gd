extends "homestead.gd"
## Bell's two-chair shop sits between the old square and the firehouse.
## The wash room, towel stock and rear service door share the wet wall.
const SOURCE="../../world/bell.gd::"
const PORCELAIN="f4e6c8"
const OXBLOOD="963c34"
const INK_BLUE="224754"
const TEAL="4e8b89"
const CHROME="bcc1b5"
const GLINT="e5ae53"
const SILL=.576
const SERVICE=-2.06

func build_lot(id:String,defer_fit:=false):
	super.build_lot(id,defer_fit)
	stops=[["Mill Road",0.,6.612],["Ghế cắt",.11,1.86],["Chỗ chờ",1.54,3.42],["Khăn sạch",-.08,-3.51],["Vệ sinh",2.15,-2.91]]
	yaw_stops=[0.,90.,-90.,90.,-90.]
	shots=[["Mặt tiền",7.85,3.8,15.,0.,2.21,4.9],["Biển hiệu",-4.44,1.85,8.27,1.21,2.12,5.26],
		["Hai ghế",1.78,1.57,3.954,-2.17,1.143,.96],["Tay vịn",-.138,1.13,3.21,-1.577,.86,1.65],
		["Bàn gương",-.367,1.56,.633,-3.151,1.433,1.9],["Chờ",-2.05,1.58,.494,2.71,1.164,2.849],
		["Lối ra",.022,1.623,-1.37,-.13,1.57,4.68],["Đồ vải",.54,1.64,-2.85,-2.92,1.25,-3.911],
		["Vệ sinh",2.24,1.49,-1.618,2.32,1.,-4.47],["Lối sau",-2.415,2.92,-12.1,.346,1.77,-4.8]]

func build_plan():
	trim=PORCELAIN
	paper="ded5b6"
	accent=INK_BLUE
	envelope([],[[0.,1.54],[2.46,1.16,1.71]],[[-3.45,1.11,1.62]],[[-2.99,1.73,1.11]])
	layer="walls"
	at(0.,0.,0.)
	wall_run(0.,SERVICE,0.,width*2.-.331,[0.,2.279])
	var rear=-depth+.1655
	wall_run(1.086,(rear+SERVICE-.081)*.5,90,SERVICE-.081-rear,[],0,1)
	zone(0.,1.47,2.*width,depth-SERVICE,"Cắt tóc")
	zone(-1.238,-3.534,width+1.086,depth+SERVICE,"Đồ vải")
	zone(2.32,-3.534,width-1.086,depth+SERVICE,"Vệ sinh")
	cap()

func facade(x,z,yaw:float,half:float,holes:Array)->void:
	if yaw!=0.:
		super.facade(x,z,yaw,half,holes)
		return
	at(0.,0.,depth)
	# Plate glass, one clerestory band and a single out-swinging leaf.
	for s in [-1,1]:
		var center=s*2.124
		hit(s*2.102,1.46,0.,2.626,2.92,.267)
		box(center,SILL*.5,0.,2.49,SILL,.285,INK_BLUE,WOOD)
		box(center,SILL,.02,2.66,.105,.447,trim,STONE,.013)
		box(center,.326,.155,2.19,.282,.058,TEAL,WOOD,.012)
		pane(center,1.482,.0,2.296,1.716)
		for a in [.862,3.333]:
			box(s*a,1.392,0.,.179,2.777,.326,INK_BLUE,WOOD,.017)
			box(s*a,1.392,.164,.061,2.671,.029,GLINT,METAL,.005)
		box(center,2.519,0.,2.367,.311,.207,TEAL,GLAZE)
		for i in 6:box(center+(i-2.5)*.387,2.512,.11,.315,.217,.061,"98b6a2",GLAZE,.01)
		var lettering="CUTS" if s<0 else "SHAVE"
		word(lettering,center+.021,1.55,.039,.052,INK_BLUE,0.)
		word(lettering,center,1.571,.078,.052,PORCELAIN,.086)
		box(center,1.274,.041,1.063,.031,.028,GLINT,METAL,.0,.1)
	box(0.,2.363,0.,6.768,.116,.381,INK_BLUE,WOOD,.014)
	box(0.,2.751,0.,6.757,.174,.362,INK_BLUE,WOOD,.009)
	box(0.,2.545,0.,1.551,.281,.183,INK_BLUE,WOOD)
	word("BELL",0.,2.54,.122,.026,GLINT,0.)
	at(-.688,0.,depth,-90.)
	base(.739,1.167,0.,1.478,2.315,.119,INK_BLUE,WOOD)
	for s in [-1.,1.]:
		box(.742,1.492,.071*s,1.226,1.293,.049,TEAL,GLAZE,.01)
		box(.742,.43,.081*s,1.198,.591,.044,"38606b",WOOD,.009)
		box(1.36,1.067,.128*s,.065,.374,.143,GLINT,METAL,.019)

func build_roofs():
	layer="roof"
	at(0.,0.,0.)
	box(0.,3.136,0.,7.339,.144,10.24,"4a4440",TAR,.011)
	for s in [-1,1]:
		box(3.49*s,3.349,-.153,.351,.562,9.997,paint,BRICK,.009)
		box(3.49*s,3.659,-.153,.456,.119,10.027,PORCELAIN,STONE,.011)
		for i in 3:
			var z=4.394-.758*i
			box(3.49*s,3.628+.173*(2-i),z,.359,.614*(3-i),.758,paint,BRICK)
			box(3.49*s,3.628+.173*(2-i)+.307*(3-i),z,.44,.107,.786,trim,STONE,.012)
	box(0.,3.412,-5.,6.65,.481,.319,paint,BRICK)
	box(0.,3.663,-5.,6.661,.11,.41,trim,STONE,.009)
	box(0.,3.975,depth,7.4,1.87,.454,paint,BRICK)
	for i in 3:
		box(0.,4.963+i*.132,depth,7.553-3.12*i,.141,.59,trim,STONE,.013)
	box(0.,4.076,depth+.252,6.963,1.431,.174,trim,METAL,.021)
	box(0.,4.092,depth+.355,6.81,1.288,.095,INK_BLUE,METAL,.018)
	word("BELL",0.,4.258,depth+.424,.101,PORCELAIN,.33)
	word("BARBER SHOP",0.,3.722,depth+.429,.048,GLINT,.32)
	for s in [-1,1]:
		for i in 3:box(s*2.292,4.157+.147*i,depth+.431,1.39-i*.247,.06,.071,GLINT,METAL,.007)
	for i in 3:
		box(-2.24,3.252,-1.42-i*.924,.841,.157,.835,IRON,TAR,.017)
		box(-2.24,3.463,-1.42-i*.924,.481,.326,.476,SILVER,METAL,.017)
		box(-2.24,3.677,-1.42-i*.924,.644,.139,.648,INK_BLUE,METAL,.013)

func build_entry():
	layer="roof"
	at(0.,0.,depth)
	var flat=frame
	frame=flat.translated_local(Vector3(0.,2.985,.874)).rotated_local(Vector3.RIGHT,.333)
	for i in 23:
		var x=.321*(i-11)
		var cloth=OXBLOOD if i%2==0 else PORCELAIN
		box(x,0.,0.,.321,.083,1.514,cloth,CLOTH)
		frame=flat
		box(x,2.683,1.564,.321,.213,.119,cloth,CLOTH)
		box(x,2.562,1.565,.289,.073,.104,cloth,CLOTH,.015)
		frame=flat.translated_local(Vector3(0.,2.985,.874)).rotated_local(Vector3.RIGHT,.333)
	frame=flat
	box(0.,2.592,.595,1.263,.094,.256,BULB,CHINA,.017,1.27)
	emitter(0,2.36,.667,3.96,.836,3)
	layer="outside"
	box(0.,-.048,.821,7.531,.12,1.987,"cbb99c",STONE,.013)
	at(0.,0.,-depth,180.)
	box(0.,-.048,.923,2.118,.12,2.008,"9b9382",STONE,.013)
	box(0.,2.662,.54,2.446,.171,1.525,INK_BLUE,RIB,.017)

func build_wing():
	layer="outside"
	at(-width,0.,1.022,-90.)
	# Old painted panel facing the side street, left in place after the refit.
	box(0.,1.851,.157,4.863,1.772,.026,"753b34",BRICK)
	word("BELL",.0,2.119,.187,.129,"e4be8a",.0)
	word("SINCE 1957",0.,1.409,.187,.057,"c2996b",.0)
	for s in [-1,1]:
		box(s*1.923,2.116,.191,.437,.109,.041,"c79767",BRICK)
		box(0.,1.842+s*.814,.18,4.76,.063,.024,"cba073",BRICK)
	# Scuppers drain onto a pair of splash blocks clear of the towel door.
	for s in [-1,1]:
		at(s*3.132,0.,-depth,180.)
		box(0.,1.708,.267,.136,3.119,.155,CHROME,METAL,.011)
		box(0.,3.25,.215,.378,.382,.407,"80776c",METAL,.021)
		box(0.,3.468,.217,.448,.106,.432,INK_BLUE,METAL,.014)
		for y in [.563,2.241]:box(0.,y,.226,.179,.078,.29,IRON,METAL,.007)
		box(0.,.177,.376,.138,.157,.371,CHROME,METAL,.013)
		box(0.,.008,.639,.489,.108,.823,"918777",STONE,.012)
	at(-1.578,0.,-depth,180.)
	box(0.,1.72,.212,.081,3.147,.091,IRON,METAL,.009)
	box(0.,1.467,.286,.439,.594,.237,"788179",METAL,.012)
	box(0.,1.49,.422,.283,.292,.092,"405556",GLAZE,.02)
	box(0.,1.478,.476,.157,.081,.023,LINEN,PACK)
	at(3.546,0.,depth+.63)
	tag_item("barber_pole","Cột xoắn tiệm tóc","decor","jamb","bell",SOURCE+"build_wing","Mặt tiền")
	for s in [-1,1]:
		var y=1.613+.507*s
		box(0.,y,-.256,.132,.101,.52,INK_BLUE,METAL,.011)
		box(0.,y,-.388,.216,.284,.134,INK_BLUE,METAL,.012)
		box(0.,y,0.,.438,.121,.439,CHROME,METAL,.029)
		box(0.,y+.098*s,0.,.352,.084,.352,INK_BLUE,METAL,.017)
	for i in 16:
		for side in 4:
			var prev=frame
			frame=prev.rotated_local(Vector3.UP,side*PI*.5)
			var n=0
			while n<6:
				var stripe=posmod(6*side+n+i,12)
				var c=OXBLOOD if stripe<3 else "295780" if stripe>=6 and stripe<9 else PORCELAIN
				var span=mini(3-stripe%3,6-n)
				box((n+span*.5-3.)*.056,1.613+(i-7.5)*.056,.168,span*.056,.056,.018,c,METAL,0.,.187)
				n+=span
			frame=prev
	box(0.,2.357,0.,.289,.268,.289,BULB,CHINA,.059,1.26)
	end_item()

func age_lot():
	layer="wear"
	at(-2.13,0.,depth+.289)
	for i in 3:box(0.,.967+.403*i,.0,2.643,.215,.079,"946747",WOOD,.009)
	layer="story"
	at(0,0,0)
	for i in 5:box(.61+i*.303,.049,2.41+sin(3.42*i),.273,.016,.174,LINEN,PACK)
	layer="greenery"
	for i in 6:box(-2.954+i*.204,.131,-5.351+sin(i)*.092,.239,.418+.205*cos(i),.273,MOSS,CLOTH)

func fit():
	fitted=true
	layer="decor"
	at(0.,0.,0.)
	box(0.,.012,0.,6.79,.019,9.697,"dfd1b3",TILE)
	for i in 13:
		for j in 13:
			if (i+j)%2==0:box((i-6)*.51,.024,1.394+(j-6)*.51,.51,.008,.51,"87453b",TILE)
	at(2.196,.023,-3.65)
	washroom(true,0.,.031)

	for i in 2:
		var z=1.984-i*2.443
		at(-1.582,.031,z,-90.)
		throne(i)
		at(-3.041,.031,z,90.)
		worktop(i)
	at(2.889,.031,3.065,-90.)
	waiting()
	at(2.794,.031,.002,-90.)
	cash()
	linen()
	at(-2.182,0.,SERVICE+.143)
	prices()
	at(3.314,1.93,.02,-90.)
	home_team()
	at(-3.049,.025,-3.22,90.)
	basket()

func throne(i):
	tag_item("barber_chair","Ghế cắt tóc thủy lực","shop","chair"+str(i),"cordovan",SOURCE+"throne","Cắt tóc")
	hit(0.,.572,.024,.944,1.155,.976)
	hit(0.,.233,.646,.593,.478,.419)
	var leather="873731" if i==0 else "953e32"
	var frame0=frame
	for row in [[.048,.821,.092,IRON],[.112,.709,.053,CHROME],[.211,.408,.164,PORCELAIN],[.311,.332,.063,CHROME],[.399,.192,.143,IRON]]:
		sculpt(Form.ROLL,0,row[0],0,row[1],row[2],row[1],row[3],METAL)
	# Hydraulic pump, rubber pad and concealed swivel.
	box(.0,.205,-.421,.071,.058,.466,CHROME,METAL,.009)
	box(.0,.207,-.617,.239,.068,.123,IRON,METAL,.013)
	box(0.,.493,0.,.88,.121,.749,PORCELAIN,METAL,.027)
	box(0.,.554,.018,.782,.06,.761,CHROME,METAL,.012)
	box(0.,.636,.048,.719,.158,.716,leather,CLOTH,.051)
	for s in [-1,1]:
		box(s*.411,.658,.008,.108,.334,.658,PORCELAIN,METAL,.022)
		box(s*.471,.714,-.095,.024,.081,.209,CHROME,METAL,.008)
		box(s*.427,.847,.058,.166,.068,.736,CHROME,METAL,.017)
		box(s*.43,.909,.059,.152,.088,.686,leather,CLOTH,.021)
		box(s*.271,.351,.589,.062,.297,.074,CHROME,METAL,.009)
		box(s*.271,.467,.442,.062,.083,.327,CHROME,METAL,.01)
	box(0.,.459,.447,.636,.289,.141,leather,CLOTH,.03)
	box(0.,.215,.728,.661,.07,.402,CHROME,METAL,.016)
	for j in 5:box(0.,.257,.58+.069*j,.593,.025,.044,IRON,METAL,.005)
	frame=frame0.translated_local(Vector3(0.,1.041,-.347)).rotated_local(Vector3.RIGHT,-.144)
	box(0.,0.,-.042,.834,.748,.112,PORCELAIN,METAL,.032)
	box(0.,0.,.028,.802,.692,.104,CHROME,METAL,.029)
	for j in 4:box((j-1.5)*.189,0.,.082,.188,.664,.156,leather,CLOTH,.023)
	for s in [-1,1]:
		box(.353*s,-.09,-.112,.066,.582,.073,CHROME,METAL,.011)
		box(.112*s,.416,-.051,.052,.255,.069,IRON,METAL,.01)
	box(0.,.565,.024,.467,.198,.219,leather,CLOTH,.039)
	if i==0:
		box(0.,.659,.021,.34,.021,.213,LINEN,CLOTH)
		box(0.,.597,.137,.34,.131,.023,LINEN,CLOTH)
	frame=frame0
	end_item()

func worktop(i):
	tag_item("barber_station","Bàn gương thợ tóc","utility","station"+str(i),"oak",SOURCE+"worktop","Cắt tóc")
	hit(0.,.486,0.,2.204,.965,.667)
	box(0.,.091,0.,2.095,.147,.53,CORD,WOOD,.013)
	box(0.,.521,0.,2.193,.743,.599,WALNUT,WOOD,.021)
	for s in [-1,1]:
		for j in 3:drawer(s*.812,.279+.23*j,.321,.497,.217,HONEY)
		box(s*.251,.519,.32,.468,.671,.086,CEDAR,WOOD,.012)
		box(s*.103,.607,.385,.053,.182,.054,GLINT,METAL,.007)
	box(0.,.916,.0,2.283,.079,.726,INK_BLUE,METAL,.013)
	box(0.,.975,0.,2.31,.078,.736,PORCELAIN,STONE,.012)
	box(0.,1.832,-.268,2.223,1.648,.161,CEDAR,WOOD,.024)
	box(0.,1.821,-.176,2.09,1.433,.067,GLINT,METAL,.014)
	box(0.,1.821,-.135,2.033,1.37,.039,"92a6ad",GLAZE,.009)
	var original=frame
	for j in 2:
		frame=original.translated_local(Vector3(.441+.167*j,1.87,-.112)).rotated_local(Vector3.BACK,-.377)
		box(0.,0.,0.,.127 if j==0 else .044,1.162,.007,"b1bfbf",GLAZE)
	frame=original
	box(0.,2.673,-.175,2.132,.104,.294,INK_BLUE,METAL,.013)
	for j in 6:box((j-2.5)*.352,2.643,-.031,.152,.153,.168,BULB,CHINA,.032,1.21)
	# Bottles, blue disinfectant jar, combs and shears on a washable tray.
	for j in 3:
		var x=-.936+j*.192
		var tall=.208+(j+i)%3*.053
		box(x,1.014+tall*.5,.056,.137,tall,.147,[TEAL,OXBLOOD,GLINT][j],GLAZE,.019)
		box(x,1.068+tall,.057,.078,.11,.081,CHROME,METAL,.01)
		box(x,1.149,.135,.114,.102,.021,PORCELAIN,PACK)
	sculpt(Form.ROLL,.887,1.229,.09,.252,.432,.252,"37697a",GLAZE)
	for y in [1.042,1.453]:sculpt(Form.ROLL,.887,y,.09,.283,.051,.283,CHROME,METAL)
	box(.887,1.503,.09,.086,.055,.088,IRON,METAL,.009)
	box(.021,1.036,.051,.877,.041,.437,INK_BLUE,METAL,.009)
	box(.013,1.076,.162,.47,.034,.034,LINEN,PLASTIC)
	for j in 11:box(-.18+j*.035,1.075,.099,.013,.021,.109,LINEN,PLASTIC)
	var rest=frame
	for s in [-1,1]:
		frame=rest.translated_local(Vector3(.026,1.083+.012*s,-.047)).rotated_local(Vector3.UP,.187*s)
		box(0.,0.,0.,.382,.016,.023,CHROME,METAL)
		box(-.187,0.,0.,.079,.023,.056,IRON,METAL,.004)
	frame=rest
	end_item()

func waiting():
	tag_item("bell_bench","Băng ghế chờ bọc da","shop","window","three",SOURCE+"waiting","Chờ")
	hit(0.,.488,0.,2.76,.962,.82)
	box(0.,.307,0.,2.669,.088,.344,IRON,METAL,.013)
	for s in [-1,1]:
		box(s*.93,.175,0.,.092,.313,.134,CHROME,METAL,.012)
		box(s*.93,.038,0.,.136,.075,.674,INK_BLUE,METAL,.011)
	for j in 3:
		var x=.853*(j-1)
		box(x,.389,.047,.766,.118,.669,CHROME,METAL,.026)
		box(x,.486,.048,.758,.138,.648,TEAL,CLOTH,.034)
		box(x,.757,-.269,.74,.549,.138,TEAL,CLOTH,.029)
		box(x,.954,-.194,.708,.054,.017,INK_BLUE,CLOTH)
		for s in [-1,1]:box(x+s*.294,.671,-.346,.055,.615,.071,CHROME,METAL,.007)
	for j in 4:
		var x=.854*(j-1.5)
		box(x,.486,-.011,.048,.355,.072,CHROME,METAL,.008)
		box(x,.676,.001,.108,.061,.564,WALNUT,WOOD,.014)
	# Local ball club program left open on the window seat.
	for s in [-1.,1.]:
		box(.823+s*.116,.574,.042,.224,.036,.293,LINEN,PACK)
		box(.82+s*.115,.597,.049,.159,.013,.183,DENIM if s>0 else OXBLOOD,PACK)
	end_item()

func cash():
	tag_item("bell_desk","Quầy hẹn và thu tiền","shop","cash","brass",SOURCE+"cash","Chờ")
	base(0.,.461,0.,1.577,.913,.729,CORD,WOOD)
	for j in 7:box((j-3)*.211,.489,.378,.187,.677,.057,CEDAR,WOOD,.009,0.,true)
	box(0.,.942,0.,1.684,.107,.875,HONEY,WOOD,.021)
	box(0.,.863,.424,1.653,.056,.057,GLINT,METAL,.009)
	box(-.347,1.068,-.023,.633,.144,.532,IRON,METAL,.017)
	box(-.347,1.067,.245,.533,.093,.025,CHROME,METAL,.006)
	box(-.347,1.201,-.072,.592,.124,.393,PORCELAIN,PLASTIC,.017)
	box(-.347,1.32,-.215,.546,.243,.123,TEAL,METAL,.018)
	box(-.294,1.344,-.144,.3,.118,.051,INK_BLUE,GLAZE)
	for j in 4:box(-.413+j*.08,1.339,-.114,.053,.058,.012,"80bc8e",PLASTIC,0.,.29)
	for i in 3:
		for j in 6:box(-.567+j*.087,1.272,-.083+.086*i,.065,.029,.062,OXBLOOD if j==5 else INK_BLUE,PLASTIC)
	var old=frame
	frame=old.translated_local(Vector3(.448,.996,-.174))
	land_set(.411,INK_BLUE,IRON)
	frame=old
	box(.398,1.013,.221,.478,.031,.254,"d6ab60",PACK)
	for j in 3:box(.346,1.033,.164+j*.053,.274,.012,.024,CORD,PACK)
	end_item()

func prices():
	tag_item("bell_prices","Bảng giá và đồng hồ","decor","rates","1996",SOURCE+"prices","Cắt tóc")
	box(0.,1.753,0.,1.599,1.84,.123,WALNUT,WOOD,.021)
	box(0.,1.753,.069,1.478,1.714,.042,INK_BLUE,RIB,.009)
	for row in [["BELL",2.352,.045,GLINT],["CUT   7",1.995,.028,LINEN],["KIDS  5",1.707,.028,LINEN],["SHAVE 4",1.421,.028,LINEN],["8 TO 5",1.127,.026,GLINT]]:
		word(row[0],0.,row[1],.105,row[2],row[3],0.)
	box(2.277,2.625,0.,.557,.572,.135,OXBLOOD,METAL,.043)
	box(2.277,2.625,.074,.473,.484,.052,PORCELAIN,CHINA,.024)
	for i in 12:
		var rad=i*PI/6.
		box(2.277+.183*sin(rad),2.625+.187*cos(rad),.108,.032,.033,.021,INK_BLUE,PLASTIC)
	box(2.218,2.625,.12,.143,.027,.013,INK_BLUE,METAL)
	box(2.277,2.548,.122,.024,.167,.018,INK_BLUE,METAL)
	end_item()

func linen():
	at(-2.787,.023,-4.422)
	furnishing_slot="linen"
	laundry()
	at(-1.647,.023,-4.436)
	tag_item("bell_wash","Chậu giặt và khăn nóng","utility","sink","iron",SOURCE+"linen","Đồ vải")
	hit(0.,.491,0.,1.191,.98,.761)
	for s in [-1,1]:
		box(.48*s,.406,0.,.109,.813,.615,TEAL,METAL,.01)
		box(.48*s,.079,0.,.152,.111,.677,IRON,METAL,.013)
	basin_top(0,0,1.22,.768,.989,.277,0,.076,.861,.46,true)
	tap(0,.989,-.259)
	box(0.,.341,.0,.11,.681,.097,IRON,METAL)
	box(0.,.663,0.,.193,.141,.153,CHROME,METAL,.012)
	for i in 2:
		var y=1.58+i*.588
		box(0.,y,-.16,1.49,.07,.476,CEDAR,WOOD,.011)
		for s in [-1,1]:
			box(s*.528,y-.154,-.352,.076,.26,.073,IRON,METAL)
			for j in 3-i:
				box(s*.33,y+.104+j*.132,-.131,.574,.132,.369,LINEN if i!=0 else PORCELAIN,CLOTH,.025)
				box(s*.33,y+.104+j*.132,.058,.555,.035,.016,TEAL if s<0 else OXBLOOD,CLOTH)
	end_item()

# Fork Field's second pennant. Bell keeps the pinstripes from the '93 season.
func home_team():
	tag_item("bell_jersey","Áo đấu Fork Field 1993","decor","ballclub","home14",SOURCE+"home_team","Chờ")
	box(0.,0.,0.,1.369,1.539,.135,CORD,WOOD,.014)
	box(0.,0.,.069,1.234,1.406,.045,GLINT,METAL,.005)
	box(0.,0.,.092,1.188,1.35,.037,INK_BLUE,CLOTH)
	box(0.,-.032,.124,.679,.829,.042,PORCELAIN,CLOTH,.018)
	for s in [-1.,1.]:
		box(.42*s,.19,.121,.168,.328,.045,PORCELAIN,CLOTH,.011)
		box(.527*s,.191,.122,.064,.31,.046,OXBLOOD,CLOTH,.009)
		box(.081*s,.342,.15,.162,.079,.019,OXBLOOD,CLOTH)
	word("FORK",0.,.169,.159,.021,OXBLOOD,0.)
	word("14",0.,-.149,.157,.046,OXBLOOD,0.)
	word("1993",0.,-.549,.132,.019,GLINT,0.)
	end_item()

func basket():
	tag_item("bell_hamper","Giỏ khăn có bánh xe","utility","hamper","clean",SOURCE+"basket","Đồ vải")
	hit(0.,.431,0.,.821,.856,.628)
	for s in [-1.,1.]:
		for v in [-1.,1.]:
			box(s*.334,.073,v*.212,.075,.141,.142,IRON,METAL,.021)
			box(s*.377,.484,v*.272,.054,.743,.054,CHROME,METAL,.007)
		box(0.,.812,s*.274,.808,.067,.073,CHROME,METAL,.009)
		box(s*.379,.818,0.,.069,.079,.613,CHROME,METAL,.011)
	box(0.,.484,0.,.742,.662,.531,TEAL,CLOTH,.036)
	for i in 4:
		box(.156*(i-1.5),.845+sin(i)*.049,.01,.204,.133,.441,PORCELAIN if i!=2 else "afc4d1",CLOTH,.041)
	box(-.136,.654,.294,.296,.401,.067,LINEN,CLOTH,.019)
	box(-.137,.499,.329,.297,.034,.017,OXBLOOD,CLOTH)
	end_item()

extends RefCounted
## Hemlock mess hall. The five stations face +Z. A clear staff aisle runs
## east to west at z=-3.50 and opens into the hall at both ends of the pass.
const SOURCE="../../world/supper_kitchen.gd::"
const FIR="315b50"
const MINT="719488"
const MAPLE="b47e48"
const HONEY="d4a362"
const WALNUT="66402a"
const ENAMEL="e9dfc6"
const APRON="a33e2b"
const CHROME="b8c4c1"
const STEEL="7d8c8c"
const BLACK="293137"
const GOLD="eab955"
const BLUE="466c7c"
const ROOM="Bếp trại"
const REAR=-4.56
const LINE=-2.75

static func furnish(b):
	var save=b.frame
	var layer=b.layer
	var slot=b.furnishing_slot
	b.layer="decor"
	b.furnishing_slot="cold"
	b.at(-5.87,0.,REAR)
	fridge(b)
	b.furnishing_slot="sink"
	b.at(-3.26,0.,REAR)
	sink(b)
	b.furnishing_slot="stove"
	b.at(0.,0.,REAR)
	cookline(b)
	b.furnishing_slot="prep"
	b.at(2.98,0.,REAR)
	prep(b)
	b.furnishing_slot="dry"
	b.at(5.55,0.,REAR)
	pantry(b)
	b.furnishing_slot="pass"
	b.at(0.,0.,LINE)
	counter(b)
	b.furnishing_slot="menu"
	b.at(-3.635,1.669,LINE)
	menu(b)
	b.furnishing_slot="stack"
	b.at(-2.19,1.02,LINE)
	trays(b)
	b.furnishing_slot="tea"
	b.at(3.63,1.02,LINE)
	tea(b)
	b.frame=save
	b.layer=layer
	b.furnishing_slot=slot

static func fridge(b):
	b.tag_item("supper_fridge","Tủ lạnh hai cánh","kitchen",b.furnishing_slot,"cream",SOURCE+"fridge",ROOM)
	b.hit(0,1.102,0,1.638,2.204,.816)
	b.box(0,.068,-.04,1.505,.136,.652,BLACK,b.METAL)
	b.box(0,1.17,-.056,1.638,2.068,.719,STEEL,b.METAL,.038)
	b.box(0,1.003,.305,1.604,1.705,.037,BLACK,b.METAL)
	for s in [-1,1]:
		b.box(s*.398,1.004,.344,.78,1.678,.068,ENAMEL,b.METAL,.029)
		b.box(s*.088,1.114,.408,.065,.487,.064,CHROME,b.METAL,.009)
		for y in [.402,1.656]:b.box(s*.789,y,.341,.058,.112,.071,b.IRON,b.METAL)
	b.box(0,2.016,.331,1.613,.299,.082,ENAMEL,b.METAL,.016)
	b.box(-.167,2.016,.375,1.113,.207,.019,BLACK,b.METAL)
	for j in 3:b.box(-.167,1.949+j*.067,.39,1.096,.026,.014,STEEL,b.METAL)
	b.box(.559,2.016,.376,.276,.166,.022,FIR,b.METAL)
	b.word("COLD",.559,2.016,.39,.01,ENAMEL,0.)
	# Duty sheet held up with two red magnets.
	b.box(-.456,1.401,.383,.331,.434,.013,b.LINEN,b.CLOTH)
	for s in [-1,1]:b.box(-.456+s*.123,1.584,.402,.052,.052,.031,APRON,b.PLASTIC,.006)
	for j in 4:b.box(-.468,1.496-.074*j,.394,.235 if j!=3 else .119,.022,.011,BLUE,b.CLOTH)
	b.end_item()

static func sink(b):
	b.tag_item("supper_sink","Bồn rửa đôi và bàn ráo nước","kitchen",b.furnishing_slot,"steel",SOURCE+"sink",ROOM)
	b.hit(0,.466,0,3.408,.932,.82)
	for x in [-1.592,.643,1.592]:
		for z in [-.294,.294]:b.box(x,.435,z,.086,.87,.086,STEEL,b.METAL)
	b.box(0,.178,-.014,3.318,.079,.691,STEEL,b.RIB)
	b.box(0,1.072,-.378,3.408,.376,.064,CHROME,b.METAL)
	# Two open wells share a splashback. Neither has a solid top.
	for x in [-1.125,.033]:
		b.surround(x,.899,0,1.158,.071,.82,CHROME,b.METAL,x,.022,.966,.567)
		b.surround(x,.729,.022,1.061,.269,.647,STEEL,b.METAL,x,.022,.966,.567)
		b.box(x,.577,.022,1.062,.039,.65,b.IRON,b.METAL)
		b.sculpt(b.Form.ROLL,x,.602,.029,.128,.016,.128,BLACK,b.METAL)
		b.box(x,.389,.022,.13,.346,.134,STEEL,b.METAL)
		b.box(x,1.206,-.297,.069,.558,.069,b.IRON,b.METAL)
		b.box(x,1.465,-.112,.067,.066,.439,CHROME,b.METAL)
		b.box(x,1.399,.074,.069,.105,.067,STEEL,b.METAL)
		for s in [-1,1]:
			b.box(x+.162*s,1.043,-.298,.116,.081,.127,APRON if s<0 else BLUE,b.METAL,.01)
	b.box(1.158,.899,0,1.092,.071,.82,CHROME,b.METAL)
	for i in 7:b.box(.717+i*.147,.946,.011,.052,.025,.573,STEEL,b.METAL)
	b.box(1.43,1.098,-.14,.181,.282,.132,FIR,b.PLASTIC,.032)
	b.box(1.43,1.273,-.14,.084,.074,.094,GOLD,b.PLASTIC)
	b.word("SOAP",1.43,1.1,-.07,.006,ENAMEL,0.)
	b.end_item()

static func cookline(b):
	b.tag_item("supper_range","Bếp công nghiệp và nồi súp","kitchen",b.furnishing_slot,"twin",SOURCE+"cookline",ROOM)
	b.hit(0,.473,0,3.024,.946,.807)
	b.box(0,.066,0,2.862,.132,.636,BLACK,b.METAL)
	b.box(0,.492,-.029,3.024,.72,.748,STEEL,b.METAL,.033)
	b.box(0,.893,0,3.038,.082,.814,BLACK,b.METAL,.013)
	b.box(0,1.492,-.389,3.03,1.125,.055,"d1ccbb",b.TILE)
	for side in [-1,1]:
		var x=.747*side
		b.box(x,.402,.354,1.421,.486,.069,BLACK,b.METAL)
		b.box(x,.374,.394,1.321,.309,.019,b.IRON,b.GLAZE)
		b.box(x,.606,.418,1.226,.064,.055,CHROME,b.METAL,.009)
		b.box(x,.756,.364,1.428,.154,.065,ENAMEL,b.METAL)
		for i in 4:b.box(x+(i-1.5)*.319,.752,.418,.102,.108,.063,APRON if i==0 else BLACK,b.METAL,.01)
		for dx in [-.366,.366]:
			var burner=x+dx
			b.sculpt(b.Form.ROLL,burner,.95,0,.539,.032,.539,b.IRON,b.METAL)
			for s in [-1,1]:b.box(burner+.148*s,.982,0,.065,.032,.559,BLACK,b.METAL)
	# The large blue enamel pot and the small tomato pot sit on opposite grates.
	for i in 2:
		var x=[-1.113,.381][i]
		var h=[.455,.298][i]
		var w=[.499,.417][i]
		var lid=.998+h
		b.sculpt(b.Form.ROLL,x,.998+h*.5,0,w,h,w,BLUE if i==0 else APRON,b.METAL)
		for s in [-1,1]:b.box(x+s*(w*.5+.049),lid-.117,0,.125,.063,.151,BLACK,b.METAL,.01)
		b.sculpt(b.Form.ROLL,x,lid+.018,0,w+.033,.042,w+.033,ENAMEL,b.METAL)
		b.box(x,lid+.079,0,.116,.083,.102,BLACK,b.METAL,.029)
	# Stepped steel hood, grille and central grease duct.
	b.box(0,2.79,.11,.752,.742,.584,STEEL,b.RIB)
	b.box(0,2.309,-.121,2.769,.249,.582,STEEL,b.METAL,.031)
	b.box(0,2.086,0,3.075,.201,.836,CHROME,b.METAL,.03)
	b.box(0,2.086,.415,2.632,.107,.025,b.IRON,b.RIB)
	for x in [-.785,.785]:b.box(x,1.97,.218,.829,.034,.114,b.BULB,b.CHINA,.002,.42)
	b.end_item()

static func prep(b):
	b.tag_item("supper_prep","Bàn sơ chế và kệ gia vị","kitchen",b.furnishing_slot,"maple",SOURCE+"prep",ROOM)
	b.hit(0,.47,0,2.782,.94,.82)
	b.box(0,.061,-.029,2.624,.122,.636,WALNUT,b.WOOD)
	b.box(0,.468,-.028,2.724,.70,.715,FIR,b.WOOD)
	for i in 4:
		var x=(i-1.5)*.673
		b.box(x,.47,.344,.642,.653,.053,MINT,b.WOOD,.012,0.,true)
		b.box(x,.698,.393,.189,.047,.069,CHROME,b.METAL)
	b.box(0,.877,0,2.782,.126,.82,HONEY,b.WOOD,.03)
	b.box(.132,.967,.017,.889,.056,.517,MAPLE,b.WOOD,.013)
	for i in 4:
		var x=-.153+.198*i
		b.box(x,1.066,.057,.172,.146,.189,APRON if i!=1 else "ce6c34",b.PLASTIC,.039)
		b.box(x,1.143,.057,.067,.019,.072,FIR,b.WOOD)
	# Towel folded over the front rail.
	b.box(-.989,.967,.052,.382,.058,.668,"e9d6ac",b.CLOTH,.013)
	b.box(-.989,.727,.411,.378,.529,.054,ENAMEL,b.CLOTH,.014)
	b.box(-.989,.519,.442,.381,.062,.015,APRON,b.CLOTH)
	for x in [-1.073,1.073]:
		b.box(x,1.79,-.38,.116,.537,.074,WALNUT,b.WOOD,.008,0.,true)
		b.box(x,1.705,-.197,.114,.09,.294,WALNUT,b.WOOD)
	b.box(0,1.798,-.226,2.528,.099,.376,MAPLE,b.WOOD,.01)
	for i in 5:
		var x=(i-2)*.432
		var h=.303 if i<3 else .243
		b.sculpt(b.Form.ROLL,x,1.847+h*.5,-.212,.241,h,.241,["b06536","b94a32","8d9c51","988355","ad7150"][i],b.GLAZE)
		b.sculpt(b.Form.ROLL,x,1.866+h,-.212,.251,.04,.251,ENAMEL,b.METAL)
		b.box(x,1.985,-.088,.155,.09,.015,b.LINEN,b.CLOTH)
	b.end_item()

static func pantry(b):
	b.tag_item("supper_pantry","Kệ lương thực trại hè","kitchen",b.furnishing_slot,"pine",SOURCE+"pantry",ROOM)
	b.hit(0,1.072,0,2.174,2.144,.762)
	for s in [-1,1]:
		for z in [-.32,.32]:b.box(1.027*s,1.072,z,.119,2.144,.119,WALNUT,b.WOOD,.014,0.,true)
	for i in 4:
		var y=.157+i*.617
		b.box(0,y,0,1.946,.099,.745,MAPLE,b.WOOD,.013)
		b.box(0,y,.379,1.944,.069,.042,HONEY,b.WOOD)
		if i==3:continue
		for s in [-1,1]:
			var x=.468*s
			var tint=[HONEY,"b68c62","caa774"][i]
			b.box(x,y+.252,0,.823,.407,.584,tint,b.PACK,.029)
			b.box(x,y+.446,0,.872,.083,.619,tint,b.PACK,.01)
			b.box(x,y+.248,.299,.535,.166,.019,ENAMEL,b.CLOTH)
			b.word(["GRAIN","SOUP","TEA"][i],x,y+.248,.313,.014,FIR,0.)
	b.end_item()

static func counter(b):
	b.tag_item("supper_counter","Quầy phát suất ăn","kitchen",b.furnishing_slot,"fir",SOURCE+"counter",ROOM)
	b.hit(0,.51,0,9.184,1.02,.422)
	b.box(0,.065,0,9.021,.13,.307,WALNUT,b.WOOD)
	b.box(0,.518,0,9.099,.782,.345,FIR,b.WOOD)
	for j in 8:
		var x=(j-3.5)*1.125
		b.box(x,.517,.172,1.031,.599,.043,MINT,b.WOOD,.01,0.,true)
		b.box(x,.517,.197,.946,.506,.022,FIR,b.WOOD,0.,0.,true)
	b.box(0,.965,0,9.184,.11,.422,ENAMEL,b.STONE,.028)
	b.box(0,.934,.206,9.12,.043,.022,HONEY,b.WOOD)
	# Continuous tray ledge. Only the narrow uprights reach the lintel.
	for s in [-1,1]:
		for x in [2.76*s,4.51*s]:
			b.base(x,1.665,0,.146,1.29,.165,MAPLE,b.WOOD,.011)
			b.box(x,1.096,0,.168,.152,.183,WALNUT,b.WOOD)
			b.box(x,2.259,0,.246,.102,.219,HONEY,b.WOOD,.009)
	b.box(0,2.494,0,9.197,.37,.236,WALNUT,b.WOOD,.014)
	b.box(0,2.494,.123,9.016,.293,.043,FIR,b.WOOD)
	b.box(0,2.707,0,9.248,.068,.308,HONEY,b.WOOD,.012)
	b.word("CAMP",-1.007,2.494,.151,.034,GOLD,0.)
	b.word("KITCHEN",.456,2.494,.151,.034,ENAMEL,0.)
	for s in [-1,1]:
		for i in 3:b.box(s*1.527,2.415+.079*i,.154,.417-i*.156,.059,.024,GOLD,b.WOOD)
	b.end_item()

static func menu(b):
	b.tag_item("supper_menu","Bảng phấn thực đơn tối","decor",b.furnishing_slot,"chalk",SOURCE+"menu",ROOM)
	b.hit(0,0,0,1.61,1.119,.115)
	b.box(0,0,0,1.616,1.121,.115,HONEY,b.WOOD,.019)
	b.box(0,0,.061,1.478,.994,.049,"263e36",b.METAL)
	b.word("DINNER",0,.328,.092,.033,GOLD,0.)
	b.box(0,.156,.094,1.289,.025,.011,ENAMEL,b.CLOTH)
	for i in 3:
		var y=.021-.175*i
		b.box(-.566,y,.094,.073,.072,.011,[APRON,GOLD,MINT][i],b.CLOTH)
		b.word(["SOUP","PEACHES","MILK"][i],-.061,y,.093,.02,ENAMEL,0.)
	b.box(0,-.526,.122,1.589,.059,.143,WALNUT,b.WOOD,.008)
	b.box(.46,-.476,.126,.181,.044,.047,ENAMEL,b.CHINA)
	b.end_item()

static func trays(b):
	b.tag_item("supper_trays","Khay ăn và hộp dao thìa","kitchen",b.furnishing_slot,"stack",SOURCE+"trays",ROOM)
	for j in 5:
		var y=.023+j*.043
		var c=BLUE if j%2 else MINT
		b.box(0,y,0,.565,.046,.375,c,b.PLASTIC,.011)
	b.surround(0,.231,0,.565,.034,.375,MINT,b.PLASTIC,0.,0.,.51,.329)
	b.box(-.028,.231,0,.029,.034,.329,MINT,b.PLASTIC)
	b.box(.122,.231,.023,.268,.034,.029,MINT,b.PLASTIC)
	b.box(.539,.113,0,.293,.226,.24,APRON,b.PLASTIC,.008)
	for i in 4:
		var x=.444+.062*i
		b.box(x,.315,.043*cos(i),.035,.213+.047*sin(i),.046,CHROME,b.METAL)
	b.end_item()

static func tea(b):
	b.tag_item("supper_tea","Bình trà và cốc tráng men","kitchen",b.furnishing_slot,"orange",SOURCE+"tea",ROOM)
	b.box(.29,.049,0,.47,.098,.323,BLACK,b.METAL,.011)
	b.sculpt(b.Form.ROLL,.29,.416,-.037,.334,.639,.334,"cd602d",b.PLASTIC)
	for h in [.189,.731]:b.sculpt(b.Form.ROLL,.29,h,-.037,.35,.068,.35,ENAMEL,b.PLASTIC)
	b.box(.29,.476,.13,.273,.161,.027,FIR,b.METAL)
	b.word("TEA",.29,.477,.149,.013,ENAMEL,0.)
	b.box(.29,.222,.146,.083,.125,.096,BLACK,b.METAL)
	b.box(.29,.292,.145,.126,.04,.083,APRON,b.PLASTIC)
	for i in 3:
		var x=-.542+i*.214
		b.sculpt(b.Form.ROLL,x,.101,.027,.157,.202,.157,BLUE if i==0 else ENAMEL,b.CHINA)
		b.sculpt(b.Form.ROLL,x,.205,.027,.143,.013,.143,"71432a",b.GLAZE)
		b.box(x,.097,.125,.068,.093,.073,ENAMEL,b.CHINA,.013)
	b.end_item()

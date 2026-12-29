extends RefCounted
## Pine Knob night watch, July 1996. The south door and four views stay clear.
const SRC="../../world/lookout_watch.gd::"
const FLOOR_Y=10.5
const ROOM="Phòng quan sát"
const FIR="355851"
const CEDAR="905432"
const BRASS="d7a453"
const BONE="ecd9ab"
const DARK="343d3d"

static func fit(p):
	var base=p.frame
	p.fitted=true
	p.layer="decor"
	finder(p)
	desk(p)
	cot(p)
	chart(p)
	p.frame=base

# The sight line pivots over a contour plate. Draw the perimeter as
# sixteen brass flats, leaving the map visible through the low yoke.
static func finder(p):
	p.at(0,FLOOR_Y,0)
	p.tag_item("knob_finder","Bàn ngắm hướng cháy","utility","bearing","brass",SRC+"finder",ROOM)
	p.hit(0,.583,0,.954,1.166,.954)
	p.box(0,.051,0,.583,.102,.583,DARK,p.METAL,.035)
	p.box(0,.123,0,.364,.066,.364,FIR,p.METAL)
	p.box(0,.563,0,.244,.824,.244,FIR,p.METAL,.029)
	for y in [.251,.873]:p.box(0,y,0,.286,.066,.286,DARK,p.METAL)
	p.box(0,.979,0,.508,.096,.508,DARK,p.METAL,.029)
	p.box(0,1.034,0,.723,.067,.723,CEDAR,p.WOOD)
	p.box(0,1.076,0,.684,.02,.684,BONE,p.CLOTH)
	for i in 8:
		var x=(i-3.5)*.08
		var z=[-.08,-.08,-.16,-.08,0.,.08,.08,.16][i]
		p.box(x,1.09,z,.08,.01,.276,"92a160",p.CLOTH)
		p.box(x,1.099,z+.019,.08,.009,.087,"668e98",p.CLOTH)
	var root=p.frame
	for i in 16:
		p.frame=root*Transform3D(Basis(Vector3.UP,i*TAU/16.),Vector3.ZERO)
		var lift=.003*(i%2)
		p.box(0,1.046+lift,.43,.201,.097,.14,FIR,p.METAL)
		p.box(0,1.103+lift,.43,.198,.02,.137,BRASS,p.METAL)
		p.box(0,1.117+lift,.432,.019,.009,.096 if i%4==0 else .05,p.INK,p.METAL)
	# Offset the telescopic rule from the north index and give the two
	# uprights different shapes so the sight direction reads in silhouette.
	p.frame=root*Transform3D(Basis(Vector3.UP,.51),Vector3.ZERO)
	p.box(0,1.146,0,.101,.061,1.034,DARK,p.METAL)
	p.box(0,1.201,0,.137,.059,.137,BRASS,p.METAL)
	p.box(0,1.264,.459,.111,.218,.067,FIR,p.METAL)
	p.box(0,1.372,.459,.156,.047,.093,BRASS,p.METAL)
	p.box(0,1.374,.508,.043,.021,.008,p.INK,p.METAL)
	for s in [-1,1]:p.box(.086*s,1.292,-.454,.035,.263,.049,DARK,p.METAL)
	p.box(0,1.435,-.454,.211,.036,.065,BRASS,p.METAL)
	p.box(0,1.292,-.454,.012,.258,.02,p.RED,p.METAL)
	p.frame=root
	p.end_item()

static func desk(p):
	p.at(.12,FLOOR_Y,-2.08)
	p.tag_item("knob_desk","Bàn trực đài","office","north","cedar",SRC+"desk",ROOM)
	p.hit(0,.394,0,2.44,.788,.8)
	p.box(0,.739,0,2.44,.098,.8,p.OAK,p.WOOD,.029)
	for s in [-1,1]:
		for t in [-1,1]:p.box(1.097*s,.345,.309*t,.118,.69,.115,CEDAR,p.WOOD,.009,0.,true)
		p.box(1.096*s,.161,0,.101,.093,.617,CEDAR,p.WOOD)
	p.box(0,.515,-.308,2.099,.217,.091,CEDAR,p.WOOD)
	p.box(.74,.539,0,.581,.299,.664,CEDAR,p.WOOD)
	for i in 2:
		p.box(.74,.468+i*.143,.349,.542,.127,.052,p.OAK,p.WOOD)
		p.box(.74,.468+i*.143,.391,.164,.036,.053,DARK,p.METAL)
	p.end_item()
	p.at(-.527,FLOOR_Y+.788,-2.089)
	p.tag_item("knob_radio","Đài vô tuyến kiểm lâm","utility","dispatch","olive",SRC+"desk",ROOM)
	p.box(0,.182,0,.873,.364,.416,FIR,p.METAL,.031)
	p.box(0,.18,.217,.813,.303,.034,DARK,p.METAL)
	for i in 6:p.box(-.226,.08+i*.04,.242,.262,.016,.016,"757d70",p.METAL)
	p.box(.163,.248,.244,.354,.102,.027,"e3b858",p.CHINA)
	for j in 5:p.box(.05+.057*j,.272,.261,.012,.041,.012,DARK,p.METAL)
	p.box(.106,.241,.268,.018,.083,.013,p.RED,p.PLASTIC)
	for j in 3:p.box(.021+j*.133,.108,.266,.081,.081,.067,BRASS if j==2 else p.SILVER,p.METAL)
	p.box(-.337,.647,-.128,.025,.57,.025,p.INK,p.METAL)
	p.box(.49,.177,.126,.132,.231,.142,p.INK,p.PLASTIC,.029)
	for i in 4:p.box(.49,.188+.022*i,.201,.091,.011,.014,p.IRON,p.METAL)
	p.end_item()
	p.at(.524,FLOOR_Y+.788,-1.974,-9.)
	p.tag_item("knob_log","Nhật ký trực và ca men","office","north","day",SRC+"desk",ROOM)
	p.box(0,.026,0,.529,.052,.362,FIR,p.CLOTH)
	p.box(0,.058,0,.489,.017,.336,BONE,p.CLOTH)
	for s in [-1,1]:
		for i in 4:p.box(.122*s,.069,-.109+i*.056,.164 if i!=3 else .093,.007,.012,"776549",p.CLOTH)
	p.box(.306,.012,0,.022,.024,.278,p.SUN,p.WOOD)
	p.box(.441,.092,-.09,.172,.184,.172,p.CREAM,p.CHINA,.027)
	p.box(.441,.185,-.09,.169,.025,.17,FIR,p.METAL)
	p.box(.441,.2,-.09,.131,.012,.127,"623924",p.CHINA)
	p.box(.567,.094,-.09,.027,.105,.036,p.CREAM,p.CHINA)
	for y in [.041,.146]:p.box(.544,y,-.09,.061,.027,.036,p.CREAM,p.CHINA)
	p.end_item()

static func cot(p):
	p.at(-1.93,FLOOR_Y,0)
	p.tag_item("knob_cot","Giường xếp ca đêm","bedroom","west","wool",SRC+"cot",ROOM)
	p.hit(0,.289,0,.933,.578,2.019)
	for s in [-1,1]:
		p.box(.435*s,.391,0,.062,.078,2.047,DARK,p.METAL)
		for t in [-1,1]:
			p.box(.393*s,.19,.807*t,.073,.38,.09,FIR,p.METAL)
			p.box(.393*s,.039,.807*t,.093,.078,.114,DARK,p.METAL)
		p.box(0,.363,.81*s,.851,.073,.096,FIR,p.METAL)
	p.box(0,.466,0,.868,.163,1.971,"cbb78c",p.CLOTH,.035)
	p.box(0,.627,-.706,.697,.162,.411,p.CREAM,p.CLOTH,.051)
	p.box(0,.574,.316,.91,.103,1.402,"98503a",p.CLOTH,.032)
	p.box(0,.646,-.269,.92,.075,.231,"b5754c",p.CLOTH,.026)
	for z in [.641,.802]:p.box(0,.622,z,.896,.025,.073,BONE,p.CLOTH)
	p.end_item()

static func chart(p):
	p.at(2.02,FLOOR_Y,-.15,-90.)
	p.tag_item("knob_chart","Tủ bản đồ địa hình","office","east","sectors",SRC+"chart",ROOM)
	p.hit(0,.389,0,1.573,.778,.786)
	p.box(0,.392,0,1.534,.765,.724,FIR,p.METAL,.029)
	p.box(0,.069,0,1.574,.138,.776,DARK,p.METAL)
	for i in 4:
		var y=.211+i*.151
		p.box(0,y,.367,1.478,.139,.049,"59706a",p.METAL)
		for s in [-1,1]:p.box(.508*s,y,.405,.191,.036,.057,DARK,p.METAL)
		p.box(0,y,.395,.211,.059,.015,BONE,p.CLOTH)
	p.box(0,.785,0,1.622,.063,.824,CEDAR,p.WOOD)
	p.box(-.136,.826,0,1.034,.019,.662,BONE,p.CLOTH)
	for i in 10:
		var x=-.589+i*.101
		var z=roundi(1.6*sin(i*.78))*.067
		p.box(x,.841,z,.101,.013,.311,"93985d",p.CLOTH)
		p.box(x,.853,z,.101,.011,.071,"68888e",p.CLOTH)
		if i in [2,7]:p.box(x,.872,z+.073,.04,.04,.04,p.RED,p.METAL)
	for j in 2:p.box(.509+j*.126,.877,0,.111,.121,.746,"e0c392",p.CLOTH,.038)
	p.end_item()

extends RefCounted
## County relay room, field service bay. Local +Z is the operator side.
const ROOM="Phòng máy"
const SRC="../../world/radio_racks.gd::"
const ENAMEL="537071"
const SLATE="304247"
const ALLOY="bcc0ae"
const AMBER="e8ad4d"
const PAPER="efdcb2"
const MINT="99d7a1"

static func fit(p):
	var base=p.frame
	var old_layer=p.layer
	p.layer="decor"
	racks(p)
	console(p)
	bank(p)
	bench(p)
	p.frame=base
	p.layer=old_layer

# Short coloured jumper leads sit proud of the jack field. Each bend is
# built from overlapping insulated sections so there are no ribbon backs.
static func lead(p,points,color):
	var root=p.frame
	for i in range(1,points.size()):
		var a=points[i-1]
		var b=points[i]
		p.frame=root*Transform3D(Basis(Vector3.BACK,(b-a).angle()),Vector3((a.x+b.x)*.5,(a.y+b.y)*.5,.524))
		p.box(0,0,0,a.distance_to(b)+.012,.025,.025,color,p.PLASTIC)
	p.frame=root

static func dial(p,x,y,z,needle):
	p.box(x,y,z,.203,.133,.038,p.INK,p.PLASTIC)
	p.box(x,y,z+.023,.171,.094,.014,PAPER,p.CHINA)
	p.box(x+.047,y+.027,z+.032,.047,.015,.008,p.RED,p.PLASTIC)
	var root=p.frame
	p.frame=root*Transform3D(Basis(Vector3.BACK,needle),Vector3(x,y-.008,z+.038))
	p.box(0,0,0,.014,.074,.009,p.INK,p.METAL)
	p.frame=root

static func racks(p):
	p.at(-4.1,0,0,90.)
	p.tag_item("relay_row","Dãy máy tiếp sóng và bảng đấu dây","utility","west","county",SRC+"racks",ROOM)
	p.hit(0,1.088,.02,2.095,2.176,.94)
	p.box(0,.084,0,2.089,.168,.848,p.INK,p.METAL)
	for i in 3:
		var x=(i-1)*.698
		p.box(x,1.144,0,.677,2.014,.803,SLATE,p.METAL,.034)
		for s in [-1,1]:p.box(x+.309*s,1.156,.409,.043,1.971,.057,ALLOY,p.METAL)
		p.box(x,2.027,.407,.48,.102,.03,ENAMEL,p.METAL)
		p.box(x,2.031,.424,.238,.066,.015,PAPER,p.PLASTIC)
		p.box(x-.058,2.031,.434,.031+i*.034,.029,.007,p.INK,p.PLASTIC)
		p.box(x,.508,.409,.548,.561,.05,ENAMEL,p.METAL)
		for j in 5:p.box(x,.341+.079*j,.439,.436,.03,.014,SLATE,p.METAL)
		if i==1:continue
		for j in 3:
			var y=.998+j*.373
			p.box(x,y,.419,.547,.348,.069,ALLOY if j==2 else ENAMEL,p.METAL)
			p.box(x-.087,y+.053,.457,.302,.09,.021,p.INK,p.PLASTIC)
			p.box(x-.13,y+.053,.47,.179,.032,.009,MINT if i==2 else AMBER,p.CHINA,0.,.32)
			p.box(x+.151,y-.018,.483,.126,.126,.089,p.INK,p.PLASTIC,.03)
			p.box(x+.155,y+.014,.529,.016,.046,.009,PAPER,p.PLASTIC)
			for k in 3:p.box(x-.203+k*.091,y-.068,.469,.044,.037,.04,p.RED if k==2 else p.SILVER,p.METAL)
	p.box(0,1.401,.413,.55,1.106,.057,p.INK,p.METAL)
	for j in 4:
		var y=1.186+.212*j
		p.box(0,y,.447,.509,.142,.039,ENAMEL,p.METAL)
		for k in 4:p.box(-.18+k*.12,y,.47,.068,.068,.049,ALLOY,p.METAL)
	for pin in [[-.18,1.822],[.18,1.61],[.06,1.398],[-.06,1.186]]:
		p.box(pin[0],pin[1],.504,.045,.045,.06,p.INK,p.METAL)
	lead(p,[Vector2(-.18,1.822),Vector2(-.156,1.52),Vector2(-.06,1.431),Vector2(.112,1.469),Vector2(.18,1.61)],AMBER)
	lead(p,[Vector2(.06,1.398),Vector2(.117,1.06),Vector2(.045,.975),Vector2(-.072,1.003),Vector2(-.06,1.186)],"cb5337")
	p.end_item()

static func console(p):
	p.at(-4.1,0,-1.75,90.)
	p.tag_item("relay_meter","Bàn kiểm tra tín hiệu","utility","northwest","vu",SRC+"console",ROOM)
	p.hit(0,.58,.057,1.147,1.16,1.003)
	p.box(0,.086,0,1.086,.172,.738,SLATE,p.METAL)
	p.box(0,.484,0,1.118,.701,.79,ENAMEL,p.METAL,.033)
	for s in [-1,1]:
		p.box(.27*s,.468,.401,.509,.555,.056,SLATE,p.METAL)
		p.box(.106*s,.591,.447,.041,.122,.051,ALLOY,p.METAL)
	p.box(0,.873,.056,1.147,.098,1.001,ALLOY,p.METAL,.03)
	p.box(0,1.116,-.154,1.086,.391,.535,SLATE,p.METAL,.034)
	for s in [-1,1]:dial(p,.14*s,1.146,.128,s*.39)
	for i in 4:p.box(-.147+.096*i,.997,.129,.046,.044,.043,AMBER if i==1 else p.INK,p.PLASTIC)
	for s in [-1,1]:
		p.box(s*.398,1.113,.148,.136,.141,.111,p.INK,p.PLASTIC,.032)
		p.box(s*.398,1.113,.206,.074,.077,.013,ALLOY,p.METAL)
	p.frame=p.frame*Transform3D(Basis(Vector3.RIGHT,.22),Vector3(0,.983,.323))
	p.box(0,0,0,1.049,.096,.383,ENAMEL,p.METAL)
	for i in 6:
		var x=-.407+.16*i
		p.box(x,.056,0,.084,.026,.233,SLATE,p.METAL)
		p.box(x,.086,.065*sin(i*1.54),.104,.052,.076,AMBER if i==5 else PAPER,p.PLASTIC)
	p.end_item()

static func bank(p):
	p.at(-3.15,0,-2.84)
	p.tag_item("relay_cells","Giá ắc quy dự phòng","utility","north","reserve",SRC+"bank",ROOM)
	p.hit(0,.619,0,2.138,1.238,.704)
	for side in [-1,1]:
		for back in [-1,1]:p.box(side*1.032,.623,back*.309,.072,1.246,.074,SLATE,p.METAL)
	for j in 2:
		var y=.136+.562*j
		p.box(0,y,0,2.138,.081,.712,ENAMEL,p.METAL)
		for i in 3:
			var x=(i-1)*.64
			p.box(x,y+.215,0,.579,.349,.532,"56534a",p.PLASTIC,.034)
			p.box(x,y+.402,0,.606,.066,.561,p.INK,p.PLASTIC)
			p.box(x,y+.233,.267,.314,.158,.026,PAPER,p.PLASTIC)
			p.box(x,y+.266,.283,.306,.047,.009,AMBER,p.PLASTIC)
			for s in [-1,1]:
				p.box(x+s*.198,y+.47,.134,.086,.087,.092,p.RED if s==1 else ALLOY,p.METAL)
			if i!=2:p.box(x+.32,y+.513,.134,.262,.042,.057,SLATE,p.METAL)
	p.end_item()

static func bench(p):
	p.at(-3.28,0,2.71,180.)
	p.tag_item("relay_bench","Bàn sửa máy vô tuyến","utility","south","oak",SRC+"bench",ROOM)
	p.hit(0,.446,0,2.419,.892,.895)
	p.box(0,.831,0,2.419,.122,.895,p.OAK,p.WOOD,.03)
	for s in [-1,1]:
		for t in [-1,1]:p.box(s*1.09,.385,t*.327,.103,.77,.104,SLATE,p.METAL)
		p.box(s*1.09,.146,0,.101,.102,.678,SLATE,p.METAL)
	p.box(0,.603,-.329,2.132,.214,.07,ENAMEL,p.METAL)
	p.box(-.778,.498,0,.592,.548,.713,SLATE,p.METAL)
	for i in 3:
		p.box(-.778,.32+.168*i,.353,.563,.148,.054,ENAMEL,p.METAL)
		p.box(-.778,.32+.168*i,.399,.204,.038,.054,ALLOY,p.METAL)
	p.end_item()
	p.at(-2.576,.892,2.746,180.)
	p.tag_item("relay_scope","Máy hiện sóng","utility","south","crt",SRC+"bench",ROOM)
	p.box(0,.247,0,.847,.494,.537,"cabf9e",p.PLASTIC,.042)
	p.box(-.145,.25,.275,.494,.364,.072,SLATE,p.METAL)
	p.box(-.145,.25,.313,.428,.294,.023,"234644",p.CHINA)
	var trace=[0,1,2,2,1,0,-1,-2,-2,-1,0,1,2]
	for i in trace.size():
		p.box(-.325+i*.03,.25+trace[i]*.028,.329,.03,.033,.012,MINT,p.CHINA,0.,.39)
	for i in 3:
		for j in 2:p.box(.191+j*.124,.127+i*.119,.3,.082,.082,.078,SLATE if j==0 else ENAMEL,p.PLASTIC,.03)
	p.end_item()
	p.at(-3.747,.892,2.681,180.)
	p.tag_item("relay_service","Bo mạch và dụng cụ sửa chữa","utility","south","bench",SRC+"bench",ROOM)
	p.box(0,.014,0,1.132,.028,.683,SLATE,p.CLOTH)
	p.box(-.178,.048,.024,.616,.043,.401,"397755",p.PLASTIC)
	for i in 3:
		p.box(-.37+i*.164,.097,.041,.107,.056,.166,p.INK,p.PLASTIC)
		p.box(-.37+i*.164,.089,-.109,.086,.039,.051,AMBER,p.METAL)
	p.box(-.174,.074,.207,.537,.03,.041,"d7b063",p.METAL)
	for s in [-1,1]:p.box(.357+s*.091,.062,.151,.068,.066,.242,p.RED if s==1 else AMBER,p.PLASTIC)
	for s in [-1,1]:p.box(.357+s*.091,.062,-.104,.032,.03,.269,ALLOY,p.METAL)
	p.end_item()

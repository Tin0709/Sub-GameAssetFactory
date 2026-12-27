extends RefCounted
## Oak dispatch. The long canvas face with the route pocket looks down +Z.
const BLUE="25455f"
const STEEL="929f9e"
const IRON="48545b"
const RUBBER="242931"
const CANVAS="ba9f74"
const BINDING="866645"
const LABEL="f0e3c2"
const RED="b44032"

static func build(p):
	p.wall(0,.526,0,1.12,1.052,.676)
	p.shade(0,0,1.024,.58,.291,.71)
	for side in [-1,1]:
		for end in [-1,1]:caster(p,.44*end,.248*side,side)
	p.box(0,.233,0,1.14,.066,.684,BLUE)
	# Canvas stretches between the uprights. The top binding surrounds
	# the opening, leaving the contents supported by the steel deck.
	for side in [-1,1]:
		for end in [-1,1]:
			p.box(.52*end,.512,.292*side,.072,.492,.072,STEEL)
		p.box(0,.512,.288*side,.968,.492,.042,CANVAS)
		p.box(.516*side,.512,0,.042,.492,.512,"a78b61")
		p.box(0,.793,.292*side,1.134,.07,.082,BLUE)
		p.box(.52*side,.793,0,.084,.07,.502,IRON)
		for x in [-.344,.344]:
			p.box(x,.512,.32*side,.061,.492,.022,BINDING)
			p.box(x,.719,.34*side,.077,.053,.018,STEEL)
		p.box(.52,.903,.208*side,.054,.15,.054,STEEL)
	p.box(.52,1.009,0,.068,.062,.49,RUBBER)
	# Stitched pocket, dispatch slip and a red routing tab.
	p.box(0,.542,.32,.352,.219,.022,BLUE)
	p.box(0,.561,.338,.283,.135,.014,LABEL)
	p.box(-.044,.586,.351,.148,.03,.012,BLUE)
	p.box(-.067,.534,.351,.102,.018,.012,IRON)
	p.box(.087,.569,.351,.055,.067,.012,RED)
	sack(p,-.25,-.126,1.035,"d9c7a0",RED)
	sack(p,-.238,.119,.919,"b2b5a0",BLUE)
	# Heavy carton below two paper-wrapped packages.
	p.box(.216,.426,0,.434,.32,.437,"a76c43")
	parcel(p,.216,.586,.231,.412,.414,"c28750")
	parcel(p,.192,.833,.207,.361,.326,"d7a36c")
	p.box(.279,1.048,.077,.106,.016,.077,LABEL)
	p.box(.309,1.062,.093,.031,.012,.028,RED)

static func caster(p,x,z,side):
	p.shade(x,z,.118,.074,.177,1.)
	# Stepped rubber with a flat bearing patch and an outboard fork.
	p.box(x,.074,z,.154,.092,.074,RUBBER)
	for y in [.014,.134]:p.box(x,y,z,.098,.028,.074,RUBBER)
	p.box(x,.174,z,.085,.052,.074,IRON)
	p.box(x,.132,z+.05*side,.079,.136,.026,STEEL)
	p.box(x,.082,z+.073*side,.042,.042,.02,IRON)

static func sack(p,x,z,shoulder,cloth,tag):
	# Full gusset, gathered shoulder and uneven ears above the drawcord.
	p.box(x,(.266+shoulder)*.5,z,.387,shoulder-.266,.217,cloth)
	p.box(x,shoulder+.038,z,.289,.076,.181,cloth)
	p.box(x-.022,shoulder+.107,z,.173,.062,.136,cloth)
	p.box(x-.022,shoulder+.16,z,.184,.044,.149,BINDING)
	p.box(x-.083,shoulder+.218,z,.122,.072,.13,cloth)
	p.box(x+.028,shoulder+.232,z,.1,.1,.107,cloth)
	p.box(x+.022,shoulder+.139,z+.0845,.052,.08,.02,tag)

static func parcel(p,x,bottom,h,w,d,paper):
	p.box(x,bottom+h*.5,0,w,h,d,paper)
	# Continue the string down all four faces and cross it over the top.
	for side in [-1,1]:
		p.box(x,bottom+h*.5,(d*.5+.008)*side,.024,h,.016,LABEL)
		p.box(x+(w*.5+.008)*side,bottom+h*.5,0,.016,h,.024,LABEL)
	p.box(x,bottom+h+.008,0,.024,.016,d+.032,LABEL)
	for side in [-1,1]:p.box(x+(w*.25+.014)*side,bottom+h+.008,0,w*.5+.004,.016,.024,LABEL)

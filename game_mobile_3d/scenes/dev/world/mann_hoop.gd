extends RefCounted
## Mann driveway. The post sits at the local origin and the basket faces +Z.
const ZINC="899593"
const IRON="4c585a"
const OXIDE="965a3c"
const BOARD="e6e4ce"
const PAINT="b34b3b"
const RIM="d24c29"
const CORD="e1d9be"
const CENTRE=Vector3(0,2.87,1.085)

static func build(p):
	var home=p.frame
	p.wall(0,1.62,0,.60,3.24,.64)
	p.shade(0,0,.724,.756,.33,.86)
	# Cast ballast, anchor plate, sleeve and four rusted nuts.
	p.box(0,.078,0,.724,.156,.756,"888579")
	p.box(0,.185,0,.642,.058,.674,"aaa594")
	p.box(0,.238,0,.388,.048,.416,IRON)
	p.box(0,.374,0,.198,.229,.198,IRON)
	p.box(0,.49,0,.205,.038,.205,OXIDE)
	for x in [-.148,.148]:
		for z in [-.156,.156]:
			p.box(x,.283,z,.051,.044,.051,OXIDE)
	p.box(0,1.886,0,.149,2.797,.149,ZINC)
	p.box(0,3.294,0,.17,.044,.17,IRON)
	p.box(0,2.433,0,.188,.139,.19,IRON)
	p.box(0,3.204,.301,.119,.108,.596,ZINC)
	# Back rails carry both diagonal braces and the central cantilever.
	p.box(0,3.205,.558,1.328,.086,.091,IRON)
	for s in [-1.,1.]:
		p.box(s*.548,3.181,.564,.071,.867,.072,ZINC)
		span(p,Vector3(s*.053,2.44,.056),Vector3(s*.548,3.196,.529),.066,ZINC)
		p.box(s*.548,3.205,.505,.117,.136,.042,IRON)
	backboard(p)
	basket(p)
	p.frame=home

static func backboard(p):
	p.box(0,3.178,.642,1.716,1.004,.1,BOARD)
	for s in [-1.,1.]:
		p.box(s*.824,3.178,.694,.051,.986,.021,PAINT)
		p.box(0,3.178+s*.467,.695,1.597,.052,.022,PAINT)
		p.box(s*.303,3.109,.696,.046,.426,.021,PAINT)
		p.box(0,3.109+s*.213,.697,.559,.047,.021,PAINT)
		p.box(s*.548,3.205,.698,.047,.047,.034,IRON)
	# Remnants of the old lower edging, rubbed through near one corner.
	p.box(-.617,2.711,.707,.138,.033,.012,"d1c8ac")
	p.box(-.47,2.72,.707,.051,.03,.012,"d1c8ac")
	p.box(.824,3.481,.707,.034,.082,.012,"d1c8ac")
	p.box(0,2.817,.719,.209,.203,.046,IRON)
	p.box(0,2.854,.802,.164,.06,.158,RIM)
	span(p,Vector3(0,2.735,.737),Vector3(0,2.843,.85),.048,PAINT)

static func basket(p):
	for i in 12:
		span(p,knot(i*TAU/12.,.245,0),knot((i+1)*TAU/12.,.245,0),.041,RIM)
	# Stagger the middle knots half a step. Two courses of open diamonds
	# taper to a smaller, hollow hem below the iron.
	for i in 8:
		var angle=i*TAU/8.
		var top=knot(angle,.24,.01)
		var hem=knot(angle,.149,.445)
		for side in [-1.,1.]:
			var mid=knot(angle+side*TAU/16.,.189,.225)
			span(p,top,mid,.017,CORD)
			span(p,mid,hem,.016,"c9c6b3")
		span(p,hem,knot(angle+TAU/8.,.149,.445),.019,CORD)

static func knot(angle,radius,drop):
	return CENTRE+Vector3(sin(angle)*radius,-drop,cos(angle)*radius)

static func span(p,a,b,gauge,color):
	var home=p.frame
	p.frame=home*Transform3D(Basis.looking_at(b-a),(a+b)*.5)
	p.box(0,0,0,gauge,gauge,a.distance_to(b)+gauge*.55,color)
	p.frame=home

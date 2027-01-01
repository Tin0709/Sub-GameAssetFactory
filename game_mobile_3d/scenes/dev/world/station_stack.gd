extends RefCounted
## Sycamore Valley • 78 m brick landmark from the station terrace.
## The banding is part of the masonry profile rather than a distant overlay.
## Everything including the boiler collar shares street cell (-25, 0, -6).
const HEARTH=Vector3(-781.,1.50,-179.)
const STONE="938773"
const DRIP="bbb09a"
const SLATE="465153"
const IRON="333b3d"
const LINER="202629"
const ZINC="95998e"
const RAIL="d7a342"
const PAINT="e1d6ba"
const RUSSET="9d523a"
const SOOT="664237"
const TAN="b16a4d"
const BRICK="a95d42"
const HALF_WIDTH=.414214

# Height of the top of each course, perpendicular face radius and fired tint.
# The steps tighten near the crown. Return to a full dark coping above the
# three chalk bands to retain a graphic silhouette in the fog.
const COURSE=[
	[.205,6.868,"726e61"],[.531,6.612,STONE],[.737,6.323,DRIP],
	[2.844,5.969,"958a77"],[3.022,6.031,"796e5d"],[3.253,6.126,DRIP],
	[4.373,5.718,"7e4434"],[5.43,5.484,"90513e"],
	[6.221,5.186,RUSSET],[6.494,5.252,"bd7856"],
	[10.191,5.047,BRICK],[13.684,4.894,"a65b40"],[17.093,4.738,RUSSET],
	[22.011,4.556,"a5553a"],[25.976,4.387,BRICK],[29.943,4.201,"a2583f"],
	[33.909,4.031,"ab5e41"],[37.907,3.871,BRICK],[41.882,3.694,"a75c42"],
	[45.879,3.552,"a25b42"],[49.841,3.401,"aa5c3f"],
	[53.866,3.232,"cfc6ac"],[57.831,3.108,"9e4934"],
	[61.859,2.986,PAINT],[65.819,2.859,"a34a32"],
	[69.825,2.727,"d8cdb3"],[73.735,2.611,"944431"],
	[74.73,2.565,SOOT],[75.023,2.685,"503933"],[75.365,2.768,IRON]]

static func build(p):
	p.frame=Transform3D(Basis.IDENTITY,HEARTH)
	var lo=-.068
	for band in COURSE:
		_course(p,lo,band[0],band[1],band[2])
		lo=band[0]
	# A stepped, octagonal collision footprint. At normal eye height
	# the toe projects just below the first rolled coping.
	_course(p,.722,5.968,6.065,STONE,true)
	_foot(p)
	_gallery(p,15.189,4.738,5.961)
	_gallery(p,61.751,2.986,4.278)
	_crown(p)
	_flue(p)
	p.frame=Transform3D.IDENTITY

# Four crossed prisms form a regular eight-sided course using the exact
# tangent at 22.5 degrees. Small offsets keep upper and lower caps distinct.
static func _course(p,lo,hi,r,c,solid:=false):
	var home=p.frame
	for i in 4:
		p.frame=home.rotated_local(Vector3.UP,i*PI*.25)
		var w=2.*r*HALF_WIDTH
		if solid:
			p.wall(0,(lo+hi)*.5,0,w,hi-lo,2.*r)
		else:
			p.box(0,(lo+hi)*.5,0,w+.009,hi-lo+.003*i,2.*r,c)
	p.frame=home

static func _foot(p):
	var home=p.frame
	# The north-side maintenance hatch is bolted into a poured recess.
	p.frame=home.rotated_local(Vector3.UP,PI)
	p.box(0,1.765,5.992,2.643,2.195,.301,"776f64")
	p.box(0,1.764,6.151,2.361,1.986,.123,IRON)
	p.box(0,1.722,6.213,2.144,1.817,.106,"4e5c59")
	p.box(0,.825,6.301,2.723,.202,1.155,DRIP)
	for s in [-1.,1.]:
		p.box(s*.824,1.729,6.297,.107,1.655,.109,SLATE)
		for y in [1.114,2.337]:
			p.box(s*.824,y,6.362,.159,.142,.079,"8d8976")
	p.box(0,1.727,6.276,.857,.386,.091,PAINT)
	p.box(0,1.788,6.334,.778,.141,.046,"a64429")
	p.box(0,1.636,6.332,.412,.056,.041,IRON)
	p.box(0,2.798,6.277,1.073,.178,.534,SLATE)
	p.box(0,2.696,6.391,.736,.093,.269,Color(1.,.93,.78,.79))
	# Iron straps above radial buttresses pick up the weight of the shaft.
	for i in 8:
		p.frame=home.rotated_local(Vector3.UP,(i+.5)*PI*.25)
		p.box(0,1.818,6.313,1.167,2.261,.666,"877c6a")
		p.box(0,2.944,6.288,1.308,.239,.816,DRIP)
		p.box(0,4.146,6.045,.817,2.204,.473,"8e4d36")
		p.box(0,5.236,5.984,.936,.207,.653,TAN)
	# Fixed access ladder up the east side. The lower rungs start above the plinth.
	p.frame=home.rotated_local(Vector3.UP,PI*.5)
	for s in [-1.,1.]:
		p.box(s*.392,8.947,6.319,.099,14.727,.107,SLATE)
		for y in [2.117,5.961,9.585,12.779,15.08]:
			p.box(s*.392,y,5.431,.093,.089,1.872,IRON)
	for j in 42:
		p.box(0,1.782+j*.348,6.291,.727,.071,.098,"aa8c56")
	p.frame=home

static func _gallery(p,y,r,outer):
	var home=p.frame
	_course(p,y-.279,y-.082,outer,SLATE)
	_course(p,y-.093,y,outer-.085,"747970")
	for i in 8:
		p.frame=home.rotated_local(Vector3.UP,i*PI*.25)
		# Small height changes at scarf joints eliminate flat intersections.
		var a=.006*(i%2)
		p.box(0,y+.039,outer-.094,outer*.826,.21+a,.126,"a06d2d")
		for s in [-1.,1.]:
			p.box(s*outer*.204,y+.467,outer-.127,.097,1.16,.101,IRON)
		for t in [.532,1.047]:
			p.box(0,y+t,outer-.129,(outer-.129)*.83+.039,.085+a,.09,RAIL)
		var run=outer-r
		p.frame=p.frame.translated_local(Vector3(0,y-.831,r+run*.462)).rotated_local(Vector3.RIGHT,-.745)
		p.box(0,0,0,.214,.211,run*1.477,IRON)
	p.frame=home

static func _crown(p):
	var home=p.frame
	# A recessed black throat. The opening is readable from higher fly views.
	_course(p,75.358,75.421,2.632,"14191c")
	for i in 8:
		p.frame=home.rotated_local(Vector3.UP,i*PI*.25)
		var a=(i%2)*.012
		p.box(0,76.123,2.328,2.216,1.538+a,.572,"54403a")
		p.box(0,76.077,2.024,1.841,1.437+a,.166,LINER)
		p.box(0,76.912,2.353,2.288,.312+a,.758,SLATE)
	for i in [1,5]:
		p.frame=home.rotated_local(Vector3.UP,i*PI*.25)
		p.box(0,77.182,2.373,.643,.25,.62,IRON)
		p.box(0,77.329,2.373,.494,.157,.472,"923b29")
		p.box(0,77.644,2.373,.397,.522,.404,Color(1.,.182,.051,.79))
		p.box(0,77.935,2.373,.449,.13,.456,"873d30")
	p.frame=home

static func _flue(p):
	# Mates to SV-B's north port, local (-13,19.8,-13.252). The span hangs
	# clear of the service lane, with a short bracket at the stack end.
	p.box(0,19.8,4.658,4.932,5.24,1.663,"684a3d")
	p.box(0,19.8,5.412,4.633,4.986,.461,IRON)
	p.box(0,19.8,8.838,3.643,3.754,7.878,"889085")
	p.box(0,17.917,8.822,3.694,.172,7.692,SLATE)
	for z in [5.836,8.014,10.223,12.47]:
		p.box(0,19.8,z,3.804,3.888,.181,SLATE)
		p.box(0,19.8,z+.119,3.781,3.826,.078,ZINC)
	p.box(0,19.8,12.637,3.867,3.98,.165,IRON)
	p.box(0,17.698,5.896,4.717,.352,2.959,IRON)
	var home=p.frame
	for s in [-1.,1.]:
		p.frame=home.translated_local(Vector3(1.891*s,16.841,5.652)).rotated_local(Vector3.RIGHT,-.631)
		p.box(0,0,0,.276,.297,3.069,SLATE)
	p.frame=home

static func shots()->Array:
	return [
		["Tháp gạch",-834.,41.,-244.,-781.,40.,-179.],
		["Vành tháp",-767.3,83.3,-185.1,-781.,72.,-179.],
		["Sàn treo",-761.3,23.7,-178.8,-781.,20.4,-172.7],
		["Chân tháp",-784.1,3.11,-189.6,-781.,4.73,-185.],
		["Thung lũng",-670.,63.,-253.,-767.,26.,-161.]]

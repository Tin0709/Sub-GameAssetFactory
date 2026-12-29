extends RefCounted
## Bowen cottage, local south is the gate. Same furnishing for the Lab and CP14.
const Garden=preload("../world/cp14/garden.gd")
const Beds=preload("../world/cp14/yards.gd")
const Picket=preload("../world/cp14/oak_fronts.gd")
const Stone=["c3b498","b8ab93","c3b398","baad92","cabb9e"]
const W=Garden.IVORY
const P="ed8195"
const V=Garden.VIOLET
const Y="ffd561"
const C=Garden.CORAL
var g=preload("bowen_privet.gd").new()
var b=Beds.new()
var f=Picket.new()
var p
var rng=RandomNumberGenerator.new()

var on_street=false

func plant(kit,trees,in_world=false,house_half=Vector2.ZERO):
	on_street=in_world
	if in_world:
		g.by_parcel=true
		g.surfaces=kit.plan.garden_surfaces
	p=kit
	rng.seed=1973
	b.p=p
	b.g=g
	f.p=p
	_paths()
	_fence()
	_welcome()
	_porch()
	_garden()
	var grove=preload("bowen_trees.gd").new()
	grove.surfaces=g.surfaces
	grove.house_half=house_half
	grove.tree(p,trees,-8.38,6.2,7.5)
	# On this side the woodshed roof projects past the main wall.
	grove.house_half.x+=2.64
	grove.tree(p,trees,9.,-7.34,5.52)
	grove.house_half=house_half
	grove.tree(p,trees,-6.72,-11.61 if on_street else -11.97,5.)
	grove.finish(p)
	if on_street:_seed_exchange()
	g.finish(p)

func _flags(a:Vector2,z:Vector2,w:float,n:int,breaks=.034):
	var along=abs(a.y-z.y)>abs(a.x-z.x)
	var size=a.distance_to(z)/n
	for i in n:
		var q=a.lerp(z,(i+.5)/n)
		var d=size-breaks
		var width=w-rng.randf_range(.01,.065)
		p.patch(q.x,q.y,width if along else d,d if along else width,Stone[rng.randi_range(0,4)],.018)

func _paths():
	# Gate, footway and the original four flags ending at z=11.
	_flags(Vector2(.22,11.),Vector2(.22,13.72),1.8,4)
	if not on_street:_flags(Vector2(-11.95,14.53),Vector2(11.95,14.53),1.62,16,.02)
	_flags(Vector2(1.14,9.21),Vector2(6.77,9.21),1.18,6,.065)
	# Double concrete wheel strips meet a worn gravel forecourt.
	p.patch(8.01,5.44,4.04,6.75,"99886c",.004)
	for i in 64:
		p.patch(rng.randf_range(6.15,9.86),rng.randf_range(2.26,8.62),rng.randf_range(.072,.24),.093,"87795e" if i%3 else "baa489",.007+i*.000035)
	for x in [7.21,8.81]:
		_flags(Vector2(x,5.95),Vector2(x,12.38),.96,5)
	_flags(Vector2(6.05,13.),Vector2(9.97,13.),1.34,3)
	p.frame=Transform3D(Basis.IDENTITY,Vector3(8.01,.024,5.36))
	preload("../world/mill_cars.gd").wagon(p,"3c7774",true)
	p.frame=Transform3D.IDENTITY
	_flags(Vector2(7.29,2.),Vector2(7.29,-1.25),1.19,5,.084)
	# Path around the west side to the garden and potting table.
	_flags(Vector2(-.71,10.83),Vector2(-6.99,10.83),1.03,8,.128)
	_flags(Vector2(-7.47,11.3),Vector2(-7.47,-6.5),1.05,23,.135)
	_flags(Vector2(-7.99,-6.93),Vector2(-.52,-6.93),1.02,10,.111)
	_flags(Vector2(-6.67,-7.5),Vector2(-6.67,-10.74),.96,5,.095)
	_flags(Vector2(-.05,-6.42),Vector2(-.05,-11.66),1.04,7,.14)
	_flags(Vector2(.48,-11.17),Vector2(4.68,-11.17),.94,6,.15)
	for j in 4:
		for i in 5:p.patch(-5.72+.742*i,-10.49+.759*j,.733,.75,Stone[(i+3*j)%5],.014)

func _fence():
	f._pickets(-11.36,-.98,13.15)
	f._pickets(1.42,5.46,13.15)
	f._pickets(10.35,11.36,13.15)
	# The white pickets wrap only the public edge, transitioning to a
	# timber rail where the side path and service gate begin.
	for x in [-11.36,11.36]:
		p.frame=Transform3D(Basis(Vector3.UP,-PI*.5),Vector3(x,0,0))
		f._pickets(5.55,12.89,0.)
		b._rail(-12.06 if on_street else -12.66,5.27,0.)
	p.frame=Transform3D.IDENTITY
	b._rail(-11.13,-1.07,-12.32 if on_street else -12.97)
	b._rail(.99,11.13,-12.32 if on_street else -12.97)
	p.frame=Transform3D(Basis(Vector3.UP,-PI*.5),Vector3(-.98,0.,12.92))
	f._pickets(-1.7,0.,0.)
	p.frame=Transform3D.IDENTITY
	# Small red flag and address plate facing the street.
	var x=5.56
	var z=21.42 if on_street else 13.42
	p.wall(x,.66,z,.34,1.31,.38)
	p.box(x,.51,z,.146,1.02,.146,"866341")
	p.box(x-.11,.97,z,.51,.089,.52,"ac8052")
	p.box(x-.154,1.135,z,.393,.286,.592,"255056")
	p.box(x-.154,1.306,z,.31,.065,.574,"366269")
	p.box(x-.154,1.129,z+.31,.32,.221,.039,"183841")
	p.box(x-.153,1.22,z+.343,.109,.027,.043,"dac799")
	p.box(x+.06,1.292,z,.038,.284,.038,"bc4832")
	p.box(x+.06,1.405,z+.063,.038,.092,.14,"cb5136")
	p.box(x-.43,.76,z,.825,.306,.11,"594232")
	preload("../world/slate_gate.gd").letter(p,"124",Vector3(x-.507,.76,z+.059),.005,"f8ebc8")

func _welcome():
	# Layered beds, palest flowers at the gate and a coral pocket by
	# the bay window. Preserve sight lines from the entrance to the walk.
	for row in [[-9.05,3.74,W],[-4.87,4.38,P],[-1.82,1.17,W],[3.18,3.,C]]:
		b._border(row[0],13.53,row[1],row[2])
	b._hedge(-8.88,12.37,4.37,.75)
	b._hedge(3.61,12.38,3.05,.57,W)
	b._bush(-5.89,12.15,W,1.17)
	b._bush(-4.51,12.33,P,.87)
	b._bush(-3.54,12.41,"",.68)
	b._spire(10.76,12.1,1.66)
	b._hedge(10.8,8.57,5.1,.77,"",true)
	b._spire(-5.72,6.33,2.16)
	b._drift(-3.88,7.46,W)
	b._bush(-2.39,7.73,P,.86)
	g.fern(p,-1.42,8.09)
	b._border(3.77,8.24,3.55,P)
	b._spire(5.4,7.29,1.69)
	g.fern(p,5.1,6.46)
	b._drift(3.52,10.92,V)
	b._bush(-9.85,9.08,V,.98)
	g.fern(p,-8.89,9.83)
	b._hedge(-10.7,3.66,8.,1.18,W,true)
	# Keep the stone shelf parallel to the side walk and the bench.
	p.patch(-9.49,5.65,1.24,2.28,"796049",.015)
	p.box(-9.46,.19,5.66,.86,.38,1.03,"8a8572")
	g.fern(p,-9.98,4.93)
	g.fern(p,-8.98,6.51)
	b._bush(-9.46,4.8,V,1.08)
	b._bush(-8.84,5.46,"",.7)
	b._nest(-9.74,1.49)
	b._hedge(-6.36,2.8,3.89,.71,"",true)
	b._border(-3.45,9.62,3.79,Y)
	# Slatted seat set into the shaded west border, facing the lawn.
	p.frame=Transform3D(Basis(Vector3.UP,PI*.5),Vector3(-9.65,.017,3.3))
	p.patch(0,.23,2.35,1.37,"b3a68c",0.)
	preload("../world/mill_sidewalk.gd").bench(p)
	p.frame=Transform3D.IDENTITY

func _porch():
	# A clematis trained along the west pier and a pair of hanging pots
	# on the occupied end of the porch. Keep the middle bay clear.
	for k in 19:
		var i=min(k,12)
		var x=-1.67+.12*sin(k*.74)+max(0,k-12)*.19
		var y=.34+i*.178+.06*sin(k*1.91)
		p.box(x,y,7.79,.096,.27,.083,"567330" if k>4 else "745234")
		g._root(p,x,7.84,y)
		for sign_x in [-1.,1.]:
			g._card(Vector3.ZERO,Vector3(sign_x,0,.4).normalized(),sin(k)*.5,2,"7eab3d" if k%2 else "608834")
		if k in [3,6,7,10,13,14,17]:
			g._blossom(Vector3(.97 if k%2 else -1.2,0.,.96),Vector3.BACK,"bd8cea" if k%2 else "8c71cb")
	for x in [2.03,3.99]:
		p.box(x,2.31,7.57,.029,.239,.029,"534636")
		for side in [-1.,1.]:
			p.frame=Transform3D(Basis(Vector3.BACK,side*.42),Vector3(x+.093*side,2.,7.57))
			p.box(0,0,0,.024,.465,.025,"604932")
		p.frame=Transform3D.IDENTITY
		p.box(x,1.687,7.57,.36,.18,.36,"9f462e")
		p.box(x,1.77,7.57,.436,.087,.424,"cd7042")
		g.shrub(p,x,7.57,.61,.31,P if x<3 else W,1.786)
	for i in 2:
		p.box(.22,.023+i*.011,6.29,1.23-.115*i,.011,.68-.12*i,"7b4630" if i==0 else "ba8547")
	# Back wall. A hose at the tap, a small tool trellis by the table.
	for x in [-2.99,-2.22,-1.45]:
		p.box(x,1.04,-5.83,.071,2.08,.072,"885636")
	for k in 7:
		p.box(-2.22,.25+k*.267,-5.89,1.85,.067,.064,"a9784a")
	for i in 3:
		var x=-2.86+i*.62
		g.shrub(p,x,-6.1,.67,.48,"",.012)
		for j in (9 if i!=1 else 5):
			g._root(p,x+sin(j+i)*.11,-5.98,.39+j*.19)
			g._card(Vector3.ZERO,Vector3(-1. if j%2 else 1.,0,-.49).normalized(),.37,3,"86a639")
			if (i+j)%3==1:g._blossom(Vector3(0.,0.,-1.),Vector3.FORWARD,C)
	p.box(2.,.99,-5.83,.42,.089,.42,"51584b")
	for j in 3:
		for i in 14:
			var a=i*TAU/14.
			p.frame=Transform3D(Basis(Vector3.BACK,a),Vector3(2.+cos(a)*.289,.81+sin(a)*.39,-5.905-.066*j))
			p.box(0,0,0,.067,.194,.066,"29625a" if j%2 else "40745b")
	p.frame=Transform3D.IDENTITY
	p.box(2.58,.83,-5.81,.067,.069,.35,"a68850")
	p.box(2.58,.93,-5.95,.18,.043,.089,"ad4024")
	p.box(2.58,.86,-5.95,.039,.148,.039,"98784a")
	p.box(2.58,.52,-5.95,.072,.598,.072,"29625a")
	p.box(2.37,.24,-5.95,.49,.071,.071,"29625a")
	p.box(2.148,.345,-5.95,.074,.274,.07,"29625a")

func _garden():
	b._hedge(-10.67,-6.7,10.84,1.36,"",true)
	b._hedge(10.72,-1.23,11.06,1.06,W,true)
	b._hedge(-3.4,-11.83 if on_street else -12.37,4.17,.75,P)
	b._drift(-9.03,-10.87,W)
	b._box(-9.03,-3.01,1.58,Y)
	b._box(-9.03,-4.65,1.58,P)
	b._bush(-1.56,-10.69,V,1.08)
	b._spire(-1.54,-9.35,1.49)
	g.fern(p,-1.6,-8.24)
	b._drift(8.58,-8.24,W)
	b._nest(9.83,-11.16)
	b._border(4.42,-11.86 if on_street else -12.46,5.51,Y)
	b._hedge(9.87,-4.36,4.49,.7,"",true)
	b._bush(9.12,.13,C,1.16)
	g.fern(p,8.74,1.25)
	# The original kennel occupies the middle of this run. Leave a
	# broad, unfenced play lawn in front of it.
	p.patch(2.93,-10.05,.86,.52,"9c8261",.008)
	for x in [2.7,3.15]:
		p.box(x,.073,-10.05,.368,.146,.364,"829699")
		p.box(x,.149,-10.05,.278,.019,.274,"415b62")
		p.box(x,.161,-10.05,.222,.01,.218,"84b8c7" if x<3. else "92623c")
# The Bowens give away seedlings from the potting shed. A neighbour can
# collect a start from the sidewalk without opening the white garden gate.
func _seed_exchange():
	for x in [7.21,8.81]:
		_flags(Vector2(x,13.67),Vector2(x,21.),.96,6)
	_flags(Vector2(-.64,20.74),Vector2(-4.7,20.74),1.1,5)
	b._border(-6.41,19.5,3.6,V)
	b._border(-3.32,18.95,2.53,W)
	b._bush(-7.99,18.67,W,1.23)
	b._bush(-8.7,19.9,"",.85)
	b._bush(-7.9,20.74,P,.72)
	g.fern(p,-6.7,18.64)
	g.fern(p,-5.05,19.97)
	b._hedge(4.81,17.15,4.,.48,"",true)
	b._drift(3.78,19.53,C)
	p.frame=Transform3D(Basis.IDENTITY,Vector3(-3.33,0,19.93))
	p.wall(0,.41,0,1.93,.82,.73)
	p.shade(0,0,1.94,.75,.5,.65)
	for side in [-1,1]:
		for z in [-.25,.25]:p.box(.83*side,.37,z,.11,.74,.11,"895943")
		p.box(0,.25,side*.27,1.74,.1,.062,"98633a")
	for j in 3:p.box(0,.77,(j-1)*.24,1.98,.097,.224,["c49561","b77b48","ab7244"][j])
	p.box(0,.621,.368,1.3,.26,.04,"2e5646")
	preload("../world/slate_gate.gd").letter(p,"FREE PLANTS",Vector3(0,.625,.393),.0036,"fff3ca")
	for i in 4:
		var x=-.69+i*.454
		var tone="ad512d" if i%2 else "b9754a"
		p.box(x,.939,0,.269,.245,.27,tone)
		p.box(x,1.037,0,.317,.078,.317,"d18a52")
		p.box(x,1.08,0,.259,.017,.259,"533521")
		if i!=2:g.shrub(p,x,0,.41,.316,"",1.087)
	p.frame=Transform3D.IDENTITY

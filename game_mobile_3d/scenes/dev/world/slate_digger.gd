extends RefCounted
## Retired quarry hydraulic shovel. Local west is the cutting edge.
## Points below are in the vertical plane through the stick, above grade.
const WEB_COLOR="704531"
const PIGMENT="c28c36"
const SUN="d8a353"
const FADED="ab7533"
const BLOOM="90502d"
const PIN="625040"
const STEEL="42413d"
const TREAD="343431"
const SEAL="2b302e"
const RAM="bdb7a5"
const GLASS="3a5559"
const ROOT=Vector3(711.,2.,-180.)

static func build(p):
	var saved=p.frame
	var pad=Transform3D(Basis.IDENTITY,ROOT)
	p.frame=pad
	for side in [-1,1]:
		crawler(p,side)
	p.box(0,.564,0,2.476,.45,2.104,STEEL)
	p.box(0,.914,0,2.134,.34,1.953,SEAL)
	p.box(0,1.098,0,2.227,.102,2.04,PIN)
	p.box(.294,1.26,0,4.152,.308,2.647,STEEL)
	p.box(.31,1.425,0,4.132,.079,2.675,FADED)
	p.wall(.236,1.22,0,4.161,.456,2.653)
	engine(p)
	cab(p)
	# The offset boom leaves the near side of the cab clear.
	var plane=pad.translated_local(Vector3(0,0,-.244))
	var heel=Vector2(-1.057,1.667)
	var shoulder=Vector2(-2.87,4.025)
	var elbow=Vector2(-5.437,4.485)
	var wrist=Vector2(-6.461,1.071)
	var lug=Vector2(-5.225,5.191)
	p.frame=plane
	p.box(-1.042,1.614,0,.833,.603,.818,FADED)
	link(p,plane,heel,shoulder,.578,.482,PIGMENT,true)
	link(p,plane,shoulder,elbow,.499,.482,SUN,true)
	link(p,plane,lug,wrist,.402,.391,PIGMENT,true)
	# Paired lift cylinders with exposed polished rods and packed glands.
	for s in [-1,1]:
		var side=plane.translated_local(Vector3(0,0,s*.355))
		ram(p,side,Vector2(-1.633,1.541),heel.lerp(shoulder,.82),.168)
		link(p,plane.translated_local(Vector3(0,0,s*.245)),shoulder.lerp(elbow,.098),shoulder.lerp(elbow,.478),.097,.021,BLOOM,false)
	ram(p,plane,shoulder+Vector2(.015,.215),lug,.201)
	ram(p,plane,Vector2(-5.97,3.333),Vector2(-6.952,1.302),.154)
	link(p,plane,Vector2(-5.854,3.093),Vector2(-5.97,3.333),.128,.247,FADED,false)
	link(p,plane,Vector2(-6.952,1.302),wrist,.13,.218,PIN,false)
	link(p,plane,Vector2(-6.952,1.302),Vector2(-6.96,.722),.139,.183,STEEL,false)
	p.frame=plane
	for point in [heel,shoulder,elbow,lug,wrist]:
		p.box(point.x,point.y,0,.314,.312,.548,PIN)
		p.box(point.x,point.y,0,.183,.192,.593,"888170")
	bucket(p,plane)
	p.frame=saved

static func crawler(p,s):
	var z=s*1.061
	p.box(0,.443,z,3.959,.634,.617,TREAD)
	p.box(0,.845,z,3.694,.179,.67,STEEL)
	# Dust ridges, oil-stained rock and compacted shale outlasted the
	# shutdown. Sink the lower track shoes into the pile by 3 cm.
	p.box(0,.087,z,3.729,.232,.688,STEEL)
	p.box(.04,-.016,z,3.94,.091,.885,"4d473e")
	for q in [[-1.53,.83,.19,.084],[-.55,.94,.27,.04],[.545,.89,.165,.046],[1.26,.58,.21,.07]]:
		p.box(q[0],0,z+s*.405,q[1],q[3],q[2],"6c5944" if q[1]>.86 else "807361",s*q[0]*.093)
	for i in 4:
		p.box(2.1+.31*i,.002,z,.153,.038,.67-i*.047,"8b7a63" if i<2 else "968975",.035*s)

	p.box(0,.443,z+s*.303,3.515,.376,.084,SEAL)
	for end in [-1,1]:
		p.box(end*1.954,.477,z,.256,.457,.653,PIN)
		p.box(end*1.677,.49,z+s*.334,.534,.536,.079,PIN)
		p.box(end*1.677,.49,z+s*.388,.286,.292,.038,FADED)
		p.box(end*1.677,.49,z+s*.422,.153,.151,.046,STEEL)
	for j in 5:
		p.box((j-2)*.565,.351,z+s*.346,.274,.286,.073,"625747")
	for j in 13:
		var x=(j-6)*.284
		p.box(x,.943,z,.094,.054,.681,PIN if (j+s)%4==0 else TREAD)
		p.box(x,.094,z+s*.349,.104,.139,.043,PIN if j%3 else TREAD)
	p.wall(0,.487,z,4.019,.966,.713)

static func engine(p):
	p.box(1.311,1.976,0,2.045,1.031,2.541,PIGMENT)
	p.box(2.297,1.911,0,.436,.873,2.396,FADED)
	p.box(2.523,1.705,0,.042,.172,2.226,STEEL)
	p.box(1.204,2.539,0,1.853,.137,2.456,SUN)
	p.box(1.354,2.642,-.493,1.218,.097,.963,FADED)
	p.box(.601,2.878,-.872,.181,.631,.184,STEEL)
	p.box(.627,3.197,-.872,.257,.094,.198,SEAL)
	p.box(-.534,1.789,-1.048,1.502,.778,.526,FADED)
	for side in [-1,1]:
		p.box(1.278,1.726,1.28*side,2.014,.175,.059,STEEL)
		p.box(1.543,2.151,1.281*side,1.15,.538,.072,SEAL)
		for j in 4:
			p.box(1.538,1.975+j*.119,1.333*side,1.081,.046,.062,"64635a")
		p.box(2.363,1.918,1.21*side,.135,.174,.078,"963826")
		p.box(.612,2.158,side*1.279,.099,.252,.043,PIN)
	p.box(2.031,1.541,1.282,.349,.118,.031,BLOOM)
	p.wall(1.32,1.962,0,2.272,1.14,2.553)

static func cab(p):
	p.box(-.638,1.713,.808,1.745,.568,1.012,PIGMENT)
	p.box(-.64,2.589,.807,1.728,1.265,1.008,GLASS)
	p.box(-.64,1.996,.806,1.806,.09,1.078,SEAL)
	for z in [.304,1.31]:
		for x in [-1.47,-.451,.183]:
			p.box(x,2.589,z,.082,1.262,.083,STEEL)
		p.box(-.945,2.283,z,.975,.058,.076,STEEL)
	p.box(-.947,2.939,1.313,.936,.211,.015,"557073")
	p.box(-.64,3.238,.813,1.836,.112,1.146,SEAL)
	p.box(-.664,3.323,.813,1.901,.107,1.183,"d5ba84")
	p.box(-.708,3.391,.777,.871,.046,.726,"98856b")
	p.box(-1.551,3.109,.804,.127,.169,.266,STEEL)
	p.box(-1.624,3.109,.804,.025,.117,.217,"d7c8a4")
	p.box(-.617,1.862,1.335,.226,.064,.053,SEAL)
	# A replacement door from another machine, split grab rail and
	# missing paint on the bottom of the sill.
	p.box(-1.064,1.721,1.325,.781,.438,.036,FADED)
	for y in [1.57,1.84]:
		p.box(-1.345,y,1.397,.045,.044,.134,STEEL)
	p.box(-1.345,1.705,1.452,.046,.306,.045,"a9a48c")
	p.box(-.972,1.527,1.349,.32,.058,.018,WEB_COLOR)
	p.box(-.853,1.572,1.349,.116,.033,.018,BLOOM)

	p.box(-.99,1.129,1.411,.756,.107,.237,PIN)
	p.wall(-.643,2.396,.821,1.812,1.938,1.101)

static func bucket(p,plane):
	# Lip and worn teeth lie on the hardstand, open to the chassis.
	link(p,plane,Vector2(-6.503,1.076),Vector2(-7.025,.726),.207,.729,WEB_COLOR,false)
	link(p,plane,Vector2(-7.025,.731),Vector2(-6.843,.134),.164,1.167,BLOOM,false)
	p.frame=plane
	p.box(-6.314,.085,0,1.204,.23,1.173,PIN)
	p.box(-6.34,-.034,0,1.46,.11,1.28,"655443")
	for i in 3:
		p.box(-5.89+.14*i,.034,.632,.211,.103-i*.018,.194,"827160",.53*i)

	for s in [-1,1]:
		p.box(-6.602,.479,s*.545,.677,.674,.126,WEB_COLOR)
		p.box(-6.143,.291,s*.545,.349,.318,.126,BLOOM)
		p.box(-6.48,.816,s*.205,.296,.469,.129,PIN)
	for j in 5:
		p.box(-5.649,.072,(j-2)*.244,.313,.139,.132,"837362")
	p.wall(-6.298,.473,0,1.563,.964,1.192)

static func link(p,plane,a:Vector2,b:Vector2,height,width,color,solid):
	var mid=(a+b)*.5
	p.frame=plane*Transform3D(Basis(Vector3.BACK,(b-a).angle()),Vector3(mid.x,mid.y,0))
	p.box(0,0,0,a.distance_to(b)+.06,height,width,color)
	if solid:p.wall(0,0,0,a.distance_to(b),height,width)

static func ram(p,plane,a:Vector2,b:Vector2,bore):
	var sleeve=a.lerp(b,.57)
	link(p,plane,a,sleeve,bore,bore,BLOOM,false)
	link(p,plane,sleeve,b,bore*.56,bore*.56,RAM,false)
	link(p,plane,a.lerp(b,.53),sleeve,bore*1.18,bore*1.18,STEEL,false)

extends RefCounted
## Reeves porch. A child's steel tricycle with direct-drive pedals.
## Local +Z faces the large front wheel.
const RED="bb352a"
const LIP="dc5140"
const SEAM="822d28"
const CREAM="f1deae"
const IRON="46494c"
const RUBBER="29282c"
const BRIGHT="b1b9b7"

static func build(p):
	var home=p.frame
	p.wall(0,.196,.016,.451,.392,.856)
	p.patch(0,-.153,.29,.411,"a69986",.001)
	p.box(0,.099,-.316,.384,.037,.037,IRON)
	for s in [-1.,1.]:
		wheel(p,s*.182,-.316,.099,.049)
		p.box(s*.21,.099,-.316,.019,.069,.069,RED)
		p.box(s*.223,.099,-.316,.019,.041,.041,BRIGHT)
		p.box(s*.12,.128,-.316,.036,.098,.062,SEAM)
	# Pressed running board and pale non-slip ribs between the rear tyres.
	p.box(0,.181,-.316,.299,.04,.161,RED)
	for z in [-.369,-.339]:
		p.box(0,.203,z,.26,.011,.014,CREAM)
	frame_and_seat(p)
	wheel(p,0,.306,.161,.061)
	fork(p)
	bars(p)
	p.frame=home

static func wheel(p,x,z,r,w):
	var home=p.frame
	var axle=home.translated_local(Vector3(x,r,z))
	# Reeves is outside the 224 m town contact atlas.
	p.patch(x,z,w*2.17,r*1.29,"918575",.0018)
	p.patch(x,z,w*1.23,r*1.07,"665c51",.0031)
	# Octagonal rubber and inset enamel rims, with a flat contact patch.
	for i in 4:
		p.frame=axle.rotated_local(Vector3.RIGHT,i*PI*.25)
		p.box(0,0,0,w-i*.002,2.*r,.827*r,RUBBER)
	for i in 4:
		p.frame=axle.rotated_local(Vector3.RIGHT,i*PI*.25)
		p.box(0,0,0,w+.012-i*.002,1.21*r,.5*r,CREAM)
	p.frame=home

static func frame_and_seat(p):
	tube(p,Vector3(0,.184,-.319),Vector3(0,.258,-.106),.063,RED)
	tube(p,Vector3(0,.258,-.106),Vector3(0,.414,.245),.073,RED)
	tube(p,Vector3(0,.308,-.089),Vector3(0,.447,.224),.015,CREAM)
	p.box(0,.313,-.12,.049,.14,.055,BRIGHT)
	p.box(0,.273,-.12,.076,.047,.082,SEAM)
	# Piped saddle with a narrower nose and a raised heel.
	p.box(0,.379,-.139,.153,.028,.161,CREAM)
	p.box(0,.404,-.153,.171,.042,.144,"56342c")
	p.box(0,.398,-.051,.087,.042,.068,"56342c")
	p.box(0,.425,-.217,.154,.037,.035,"704333")

static func fork(p):
	p.box(0,.161,.306,.184,.032,.032,BRIGHT)
	for s in [-1.,1.]:
		tube(p,Vector3(s*.053,.16,.306),Vector3(s*.053,.365,.255),.026,RED)
		p.box(s*.052,.161,.306,.033,.058,.058,SEAM)
		# Two opposite cranks. Even the lower pedal clears the boards.
		p.box(s*.086,.161+s*.043,.306,.023,.107,.024,BRIGHT)
		p.box(s*.121,.161+s*.086,.306,.078,.029,.056,RUBBER)
		p.box(s*.162,.161+s*.086,.306,.011,.017,.038,"dc9a3b")
	p.box(0,.366,.254,.136,.033,.049,RED)
	# Short curved mudguard above the front tyre.
	for i in range(-2,3):
		var home=p.frame
		p.frame=home.translated_local(Vector3(0,.161,.306)).rotated_local(Vector3.RIGHT,i*.379)
		p.box(0,.184,0,.086-.002*absi(i),.016,.075,LIP)
		p.frame=home

static func bars(p):
	tube(p,Vector3(0,.368,.254),Vector3(0,.5,.221),.066,RED)
	tube(p,Vector3(0,.496,.222),Vector3(0,.602,.196),.034,BRIGHT)
	p.box(0,.506,.22,.071,.021,.072,SEAM)
	p.box(0,.599,.196,.215,.027,.028,BRIGHT)
	p.box(0,.601,.196,.052,.046,.046,IRON)
	for s in [-1.,1.]:
		tube(p,Vector3(s*.096,.598,.196),Vector3(s*.157,.655,.149),.026,BRIGHT)
		p.box(s*.191,.655,.149,.092,.037,.041,RUBBER)
		p.box(s*.15,.655,.149,.016,.047,.048,CREAM)
	# Brass bell and thumb lever.
	p.box(-.076,.622,.194,.038,.034,.036,IRON)
	p.box(-.076,.649,.194,.056,.029,.056,"c78b36")
	p.box(-.076,.666,.194,.036,.01,.036,"edc06a")
	p.box(-.106,.636,.173,.034,.013,.026,IRON)

static func tube(p,a,b,gauge,color):
	var home=p.frame
	p.frame=home*Transform3D(Basis.looking_at(b-a),(a+b)*.5)
	p.box(0,0,0,gauge,gauge,a.distance_to(b)+.009,color)
	p.frame=home

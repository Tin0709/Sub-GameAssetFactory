extends RefCounted
## A canvas day bag with the morning paper tucked into the outer pocket.
## The caller supplies the bench frame and owns the outbreak batch.
const CANVAS="446184"
const SEAM="293c58"
const LEATHER="935234"
const EDGE="be774c"
const BRASS="d3a15a"
const PAPER="ede3c8"
const PRINT="3e4548"

static func build(p):
	var saved:Transform3D=p.frame
	# The binding bridges the gaps in the seat boards at y=.500. Turn the
	# pocket towards the walk, leaving the planter end of the bench free.
	p.frame=saved.translated_local(Vector3(-.684,.5,.068)).rotated_local(Vector3.UP,-.19)
	p.box(0,.008,0,.432,.016,.217,"52352d")
	p.box(0,.031,0,.448,.03,.214,LEATHER)
	p.box(0,.16,0,.404,.228,.184,CANVAS)
	for side in [-1,1]:
		p.box(.214*side,.148,0,.024,.204,.151,SEAM)
		handle(p,side)
	# Narrow zipped crown, with a brass slider and leather pull.
	p.box(0,.284,0,.386,.02,.149,SEAM)
	p.box(0,.302,0,.357,.016,.023,"aa8960")
	p.box(.115,.319,0,.047,.018,.034,BRASS)
	p.box(.115,.315,-.049,.024,.01,.064,EDGE)
	pocket(p)
	p.frame=saved

static func handle(p,side):
	var z=side*.105
	for x in [-.148,.148]:
		p.box(x,.14,z,.036,.188,.026,LEATHER)
		p.box(x,.212,side*.124,.018,.018,.012,BRASS)
		p.box(x,.318,z,.026,.168,.021,EDGE)
		# Short shoulders step in towards the darker wrapped grip.
		p.box(x*.875,.415,z,.063,.026,.021,EDGE)
	p.box(0,.415,z,.196,.035,.032,LEATHER)

static func pocket(p):
	# Open gussets and a folded lip. The paper's lower edge rests on the
	# pocket floor and its upper edge leans back between the handle roots.
	p.box(0,.056,.131,.246,.02,.078,SEAM)
	for side in [-1,1]:p.box(.115*side,.118,.122,.016,.104,.06,SEAM)
	p.box(0,.105,.161,.246,.078,.018,"54749b")
	p.box(0,.157,.161,.246,.026,.018,"d9bd89")
	var saved:Transform3D=p.frame
	var lean=.13
	p.frame=saved.translated_local(Vector3(.004,.066+.01*sin(lean),.14)).rotated_local(Vector3.RIGHT,-lean)
	p.box(0,.137,0,.2,.274,.02,PAPER)
	p.box(-.104,.137,0,.008,.274,.018,"b2a993")
	# County masthead, a two-tone photograph and short columns of print.
	p.box(0,.245,.015,.174,.028,.01,"a33829")
	p.box(0,.216,.015,.174,.008,.01,PRINT)
	p.box(-.043,.169,.015,.088,.064,.01,"718998")
	p.box(-.051,.154,.024,.072,.026,.008,PRINT)
	for i in 4:
		p.box(.049,.196-i*.019,.015,.073 if i<3 else .046,.009,.01,PRINT)
	p.frame=saved

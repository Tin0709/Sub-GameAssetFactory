extends RefCounted
## Fork School's short conventional. Asphalt at y=0, grille at +Z.
## The two axles and bumpers are measured from the centre of the parking bay.
const Pickup=preload("mill_pickup.gd")
const AXLES=[-1.940,2.816]
const YELLOW="efad24"
const LIGHT="ffc745"
const OCHRE="c2821b"
const INK="252932"
const STEEL="596268"
const RIM="acb2aa"
const SKY="628395"
const RED="bb372b"
const AMBER="eb7623"
const IVORY="f6e5b9"

static func build(p):
	var home=p.frame
	# Keep the walk-up edge flush with the step, clear of the high mirrors.
	p.wall(0,1.49,-.79,2.38,2.98,5.98)
	p.wall(0,.767,2.99,2.30,1.534,1.58)
	p.shade(0,0,1.98,7.04,.58,.83)
	chassis(p)
	saloon(p)
	door(p)
	windshield(p)
	bonnet(p)
	exit_panel(p)
	paddle(p)
	p.frame=home

static func chassis(p):
	var home=p.frame
	p.box(0,.583,0,1.54,.499,7.34,INK)
	p.box(0,.871,-.705,1.77,.152,5.778,STEEL)
	# Lower skirt in two pieces, with the rear wheel well cut all the way through.
	for section in [[-3.60,-2.49],[-1.39,2.17]]:
		var z=(section[0]+section[1])*.5
		var length=section[1]-section[0]
		p.box(0,.673,z,2.304,.566,length,YELLOW)
		for s in [-1.,1.]:
			var stop=1.14 if s<0 and section[1]>0 else section[1]
			p.box(s*1.167,.493,(section[0]+stop)*.5,.044,.081,stop-section[0]-.022,INK)
	for s in [-1.,1.]:
		p.box(s*1.159,.937,-1.94,.058,.101,1.142,INK)
		for edge in [-.535,.535]:
			p.box(s*1.163,.685,-1.94+edge,.051,.528,.069,INK)
		for axle in AXLES:
			p.shade(s*.946,axle,.345,.515,.26,1.)
			var hub=home.translated_local(Vector3(s*.946,.445,axle))
			for i in 4:
				p.frame=hub.rotated_local(Vector3.RIGHT,i*PI*.25)
				p.box(0,0,0,.337-.005*i,.89,.368,Pickup.RUBBER)
			p.frame=home
			p.box(s*1.119,.445,axle,.04,.469,.469,RIM)
			p.box(s*1.143,.445,axle,.027,.362,.362,STEEL)
			p.box(s*1.164,.445,axle,.032,.189,.189,RIM)
			p.box(s*.954,.323,axle-.535,.361,.385,.048,INK)

static func saloon(p):
	# Leave an uninterrupted band between the rails for the district name.
	p.box(0,1.26,-.71,2.306,.628,5.82,YELLOW)
	p.box(0,2.003,-.71,2.264,.941,5.784,INK)
	for s in [-1.,1.]:
		var rail_end=1.14 if s<0 else 2.17
		for y in [1.014,1.456]:
			p.box(s*1.167,y,(rail_end-3.59)*.5,.046,.091,3.59+rail_end,INK)
			p.box(s*1.179,y+.052,(rail_end-3.59)*.5,.021,.017,3.58+rail_end,STEEL)
		p.box(s*1.152,1.989,-3.526,.056,.988,.177,YELLOW)
		p.box(s*1.16,.64,-3.397,.032,.079,.151,RED)
		# Five drop-sash bays per side. Partial reflections sit under the lintel.
		p.box(s*1.137,1.998,-1.182,.037,.843,4.50,Pickup.GLASS)
		p.box(s*1.158,2.297,-1.182,.016,.096,4.495,SKY)
		for i in 5:
			p.box(s*1.151,2.002,-2.542+.907*i,.048,.951,.074,YELLOW)
		p.box(s*1.161,2.024,-1.182,.018,.048,4.485,RIM)
		p.box(s*1.164,1.551,-1.182,.042,.051,4.524,INK)
		p.box(s*1.156,2.458,-.714,.063,.062,5.816,OCHRE)
		p.box(s*1.162,2.812,-.716,.052,.047,5.873,LIGHT)
		p.box(s*1.16,2.677,-3.405,.031,.083,.153,RED)
		p.box(s*1.16,2.677,1.972,.031,.083,.153,AMBER)
	# Driver's sliding glass.
	p.box(1.14,2.001,1.59,.035,.851,.896,Pickup.GLASS)
	p.box(1.16,2.298,1.591,.019,.093,.884,SKY)
	p.box(1.16,2.001,1.658,.023,.865,.044,RIM)
	# Pressed roof steps inward above the gutter.
	p.box(0,2.64,-.71,2.301,.352,5.82,YELLOW)
	p.box(0,2.875,-.712,2.252,.134,5.776,LIGHT)
	p.box(0,2.979,-.712,2.021,.086,5.642,LIGHT)
	for x in [-.661,0.,.661]:
		p.box(x,3.028,-.697,.051,.022,5.427,"ffda73")
	p.box(0,3.037,-.884,.737,.048,.822,OCHRE)
	p.box(0,3.066,-.884,.775,.035,.851,IVORY)
	var home=p.frame
	for s in [-1.,1.]:
		p.frame=home.translated_local(Vector3(0,2.643,2.20 if s>0 else -3.62)).rotated_local(Vector3.UP,0. if s>0 else PI)
		header(p)
	p.frame=home

static func door(p):
	# Paired black folding leaves, each with a low kerb-view pane.
	p.box(-1.15,1.443,1.65,.042,2.028,1.003,INK)
	for z in [1.414,1.886]:
		p.box(-1.176,1.904,z,.016,.942,.374,Pickup.GLASS)
		p.box(-1.176,.924,z,.017,.735,.369,"354856")
		p.box(-1.185,2.286,z,.01,.076,.356,SKY)
		p.box(-1.179,1.368,z,.021,.04,.399,STEEL)
	p.box(-1.177,1.428,1.65,.026,1.95,.049,STEEL)
	p.box(-1.053,.356,1.65,.253,.105,1.014,INK)
	p.box(-1.117,.411,1.65,.134,.033,.998,RIM)
	p.box(-1.183,.389,1.65,.014,.036,.911,LIGHT)

static func windshield(p):
	var home=p.frame
	p.box(0,1.985,2.171,2.197,.984,.076,INK)
	p.box(0,1.975,2.206,2.057,.875,.038,"426378")
	p.box(0,2.302,2.227,2.042,.104,.017,SKY)
	p.box(0,1.975,2.231,.054,.904,.038,INK)
	for s in [-1.,1.]:
		p.box(s*1.099,1.988,2.123,.149,.971,.184,YELLOW)
		p.frame=home.translated_local(Vector3(s*.514,1.648,2.237)).rotated_local(Vector3.BACK,-s*.183)
		p.box(0,0,0,.712,.041,.028,INK)
		p.frame=home
		# Two stays hold a tall side mirror with a small convex lower pane.
		for y in [1.875,2.256]:
			p.box(s*1.228,y,2.188,.287,.042,.057,INK)
		p.box(s*1.321,2.057,2.247,.158,.532,.102,INK)
		p.box(s*1.322,2.132,2.193,.121,.311,.026,RIM)
		p.box(s*1.322,1.889,2.193,.118,.104,.027,SKY)

static func bonnet(p):
	p.box(0,1.089,2.887,1.278,.769,1.443,YELLOW)
	p.box(0,1.486,2.876,1.161,.069,1.411,LIGHT)
	p.box(0,1.526,2.854,.093,.021,1.353,YELLOW)
	p.box(0,1.076,3.608,1.152,.727,.072,INK)
	for i in 5:
		p.box(0,.825+.123*i,3.646,1.078,.036,.039,RIM)
	p.box(0,1.086,3.668,.19,.143,.034,STEEL)
	p.box(0,1.086,3.689,.113,.081,.017,LIGHT)
	p.box(0,.559,3.666,2.288,.253,.204,INK)
	p.box(0,.682,3.7,2.278,.029,.127,STEEL)
	p.box(0,.552,3.767,.338,.141,.026,IVORY)
	for s in [-1.,1.]:
		# Broad fenders step down either side of the radiator shell.
		p.box(s*.879,1.065,2.885,.541,.243,1.398,YELLOW)
		p.box(s*.86,1.202,2.863,.479,.054,1.342,LIGHT)
		p.box(s*.89,.771,3.478,.505,.432,.288,YELLOW)
		p.box(s*.898,.762,2.224,.511,.412,.129,OCHRE)
		p.box(s*1.15,.965,2.816,.031,.069,1.102,INK)
		p.box(s*.868,1.009,3.609,.414,.304,.092,INK)
		p.box(s*.868,1.019,3.658,.311,.191,.046,IVORY)
		p.box(s*.899,1.267,3.357,.208,.102,.132,AMBER)

static func exit_panel(p):
	# Emergency door with a second window below the level of the bench backs.
	p.box(0,1.405,-3.628,.95,2.044,.059,INK)
	p.box(0,1.408,-3.663,.846,1.949,.042,YELLOW)
	p.box(0,.938,-3.687,.712,.597,.034,Pickup.GLASS)
	p.box(0,1.947,-3.687,.713,.729,.034,Pickup.GLASS)
	p.box(0,2.201,-3.708,.682,.084,.014,SKY)
	p.box(-.291,1.394,-3.704,.21,.057,.048,INK)
	p.box(0,.428,-3.675,2.357,.208,.21,INK)
	p.box(0,.528,-3.691,2.345,.034,.168,STEEL)
	p.box(.76,.653,-3.621,.326,.147,.052,IVORY)
	for y in [.72,1.41,2.15]:p.box(.451,y,-3.671,.136,.065,.052,STEEL)
	for s in [-1.,1.]:
		p.box(s*.804,1.99,-3.607,.576,.805,.044,Pickup.GLASS)
		p.box(s*.804,2.27,-3.633,.524,.069,.014,SKY)
		p.box(s*.818,1.14,-3.632,.498,.532,.061,INK)
		for j in 2:
			var x=s*(.71+.211*j)
			p.box(x,1.254,-3.674,.168,.173,.052,RED if j else AMBER)
			p.box(x,1.026,-3.674,.168,.173,.052,RED if j else IVORY)

static func paddle(p):
	# The hinge is on the forward edge. A painted octagon lies flat in transit.
	var home=p.frame
	var sign_frame=home.translated_local(Vector3(1.214,1.309,.731)).rotated_local(Vector3.UP,PI*.5)
	p.frame=sign_frame
	p.box(-.281,0,-.021,.101,.34,.093,STEEL)
	for i in 4:
		p.frame=sign_frame.rotated_local(Vector3.BACK,PI*.25*i)
		p.box(0,0,-.013,.242,.59-.003*i,.051-.003*i,IVORY)
		p.box(0,0,.018,.219,.532-.003*i,.029-.003*i,RED)
	p.frame=sign_frame
	print_word(p,"STOP",.027,.031,.036,IVORY)
	p.frame=home

static func header(p):
	for s in [-1.,1.]:
		p.box(s*.896,0,.021,.46,.295,.062,INK)
		p.box(s*.789,0,.062,.158,.172,.054,AMBER)
		p.box(s*1.002,0,.062,.158,.172,.054,RED)
		p.box(s*.896,.128,.068,.468,.044,.103,INK)
	for x in [-.174,0.,.174]:p.box(x,.219,-.012,.11,.061,.072,AMBER)
	print_word(p,"SCHOOL BUS",.032,.041,.006,INK)

# Condensed three-by-five strokes, painted in the same batch as the metal.
const TYPE={
	"S":[[0,0,3,1],[0,1,1,1],[0,2,3,1],[2,3,1,1],[0,4,3,1]],
	"C":[[0,0,1,5],[1,0,2,1],[1,4,2,1]],
	"H":[[0,0,1,5],[2,0,1,5],[1,2,1,1]],
	"O":[[0,0,1,5],[2,0,1,5],[1,0,1,1],[1,4,1,1]],
	"L":[[0,0,1,5],[1,4,2,1]],
	"B":[[0,0,1,5],[1,0,1.5,1],[1,2,1.5,1],[1,4,1.5,1],[2,1,1,1],[2,3,1,1]],
	"U":[[0,0,1,5],[2,0,1,5],[1,4,1,1]],
	"T":[[0,0,3,1],[1,1,1,4]],
	"P":[[0,0,1,5],[1,0,2,1],[2,1,1,1],[1,2,2,1]]
}

static func print_word(p,word,dx,dy,z,ink):
	var centre=(word.length()*4-1)*.5
	for i in word.length():
		for r in TYPE.get(word[i],[]):
			p.box((4*i+r[0]+r[2]*.5-centre)*dx,(2.5-r[1]-r[3]*.5)*dy,z,r[2]*dx,r[3]*dy,.014,ink)

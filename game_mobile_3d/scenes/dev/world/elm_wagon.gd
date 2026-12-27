extends RefCounted
## A child's pressed-steel wagon. Local +Z is the steering end.
const RED="bb352a"
const LIP="dc5140"
const SEAM="822d28"
const CREAM="f1deae"
const IRON="46494c"
const RUBBER="29282c"
const BRIGHT="b1b9b7"
const BEECH="e6b572"

static func build(p):
	var home=p.frame
	p.wall(0,.191,0,.466,.382,.944)
	p.shade(0,0,.406,.854,.206,.7)
	for end in [-1.,1.]:
		var z=end*.314
		p.box(0,.098,z,.388,.041,.043,IRON)
		p.box(0,.155,z,.256,.052,.089,IRON)
		p.box(0,.201,z,.174,.048,.112,SEAM)
		for side in [-1.,1.]:
			p.box(side*.119,.124,z,.036,.095,.069,IRON)
			wheel(p,side,z)
	tray(p)
	handle(p)
	p.frame=home.translated_local(Vector3(-.082,.25,-.192)).rotated_local(Vector3.UP,.24)
	letter_block(p,true)
	p.frame=home.translated_local(Vector3(.076,.25,.026)).rotated_local(Vector3.UP,-.39)
	letter_block(p,false)
	p.frame=home

static func wheel(p,side,z):
	var x=side*.182
	p.shade(x,z,.067,.113,.129,1.)
	p.box(x,.098,z,.063,.116,.196,RUBBER)
	for y in [.02,.176]:
		p.box(x,y,z,.063,.04,.121,RUBBER)
	p.box(side*.214,.098,z,.017,.106,.106,CREAM)
	p.box(side*.223,.098,z,.012,.066,.066,RED)
	p.box(side*.231,.098,z,.012,.034,.034,BRIGHT)

static func tray(p):
	# Recessed pan and rolled lip. The blocks sit on the rib crests.
	p.box(0,.232,0,.414,.026,.896,SEAM)
	for x in [-.154,-.077,0.,.077,.154]:
		p.box(x,.246,0,.036,.008,.816,RED)
	for s in [-1.,1.]:
		p.box(s*.207,.311,0,.026,.146,.869,RED)
		p.box(0,.311,s*.447,.432,.146,.025,RED)
		p.box(s*.217,.384,0,.033,.029,.948,LIP)
		p.box(0,.384,s*.456,.401,.029,.036,LIP)
		p.box(s*.22,.255,0,.011,.018,.838,SEAM)
		# Cream speed lines and a pair of carriage bolts on each flank.
		p.box(s*.221,.333,0,.009,.022,.505,CREAM)
		p.box(s*.221,.301,.068,.009,.013,.369,CREAM)
		for z in [-.373,.373]:
			p.box(s*.221,.321,z,.016,.023,.023,BRIGHT)

static func handle(p):
	# Tongue and pivot below the pan, leaving the front lip clear.
	p.box(0,.148,.418,.086,.045,.232,IRON)
	p.box(0,.146,.521,.113,.064,.062,RUBBER)
	p.box(0,.146,.521,.129,.029,.028,BRIGHT)
	var home=p.frame
	p.frame=home.translated_local(Vector3(0,.146,.521)).rotated_local(Vector3.RIGHT,.237)
	p.box(0,.304,0,.034,.623,.032,IRON)
	p.box(0,.607,0,.153,.027,.032,RUBBER)
	for side in [-1.,1.]:
		p.box(side*.068,.655,0,.025,.094,.03,RUBBER)
	p.box(0,.707,0,.159,.036,.044,RUBBER)
	p.frame=home

static func letter_block(p,first):
	p.box(0,.066,0,.132,.132,.132,BEECH)
	p.box(0,.133,0,.112,.006,.112,"31617a" if first else "69813f")
	# Stamped capitals on the upper faces, seen from the handle end.
	p.box(-.029,.137,0,.017,.004,.078,CREAM)
	p.box(0,.137,0,.041,.004,.014,CREAM)
	if first:
		p.box(.029,.137,0,.017,.004,.078,CREAM)
		p.box(0,.137,-.036,.041,.004,.015,CREAM)
	else:
		for s in [-1.,1.]:
			p.box(0,.137,s*.033,.041,.004,.013,CREAM)
			p.box(.027,.137,s*.016,.013,.004,.023,CREAM)

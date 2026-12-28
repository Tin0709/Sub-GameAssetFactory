extends RefCounted
## Mill-L, county unit 17. The shared sedan owns the sole collider,
## wheel contacts and running gear. Nose toward local +Z at tyre level.
const Cars=preload("mill_cars.gd")
const NAVY="263d54"
const SLATE="31445a"
const IVORY="ebdfbe"
const GOLD="e6af4d"
const TRIM="272f36"

static func build(p):
	var home=p.frame
	Cars.wagon(p,NAVY,false)
	for s in [-1.,1.]:
		# Two ivory doors, stopping short of the B-pillar joint. The
		# existing chrome handles remain proud of the colour panels.
		p.box(s*.906,.652,-.581,.038,.496,.804,IVORY)
		p.box(s*.906,.652,.409,.038,.496,1.092,IVORY)
		for z in [-1.57,1.57]:
			p.box(s*.902,.758,z,.024,.06,1.19,GOLD)
		p.box(s*.925,.491,-.58,.012,.052,.791,SLATE)
		p.box(s*.925,.491,.414,.012,.052,1.074,SLATE)
		shield(p,s)
		# Bumper pads and the two feet of the rotator light bridge.
		p.box(s*.348,.574,2.311,.094,.544,.145,TRIM)
		p.box(s*.51,1.511,-.191,.142,.075,.251,TRIM)
	p.box(0,.689,2.353,.676,.063,.058,"48535b")
	lightbar(p)
	# Ivory unit stencil on the rear half of the roof, read from the boot.
	p.box(.219,1.495,-.746,.082,.016,.387,IVORY)
	p.box(.296,1.495,-.588,.072,.016,.071,IVORY)
	p.box(-.161,1.495,-.588,.317,.016,.075,IVORY)
	p.box(-.278,1.495,-.784,.081,.016,.317,IVORY)
	# A spring-loaded VHF whip, tilted slightly away from the glass.
	p.box(-.508,.981,-1.97,.124,.065,.13,TRIM)
	p.box(-.508,1.055,-1.97,.057,.104,.06,"919496")
	p.frame=home.translated_local(Vector3(-.508,1.085,-1.97)).rotated_local(Vector3.RIGHT,-.19)
	p.box(0,.421,0,.022,.853,.021,TRIM)
	p.frame=home

static func shield(p,s):
	# Echo the six-point badge over the sheriff's front desk. Stagger
	# the three crossing bars in X to avoid coplanar faces at the pin.
	var home=p.frame
	p.box(s*.931,.715,.411,.024,.294,.393,SLATE)
	p.box(s*.931,.529,.411,.024,.078,.302,SLATE)
	p.box(s*.931,.466,.411,.024,.048,.165,SLATE)
	p.box(s*.945,.828,.411,.012,.03,.334,GOLD)
	for i in 3:
		p.frame=home.translated_local(Vector3(s*.945,.662,.411)).rotated_local(Vector3.RIGHT,i*PI/3.)
		p.box(s*.003*i,0,0,.021,.257,.044,GOLD)
		for end in [-1.,1.]:
			p.box(s*.009,end*.128,0,.023,.041,.041,"fbe09b")
	p.frame=home
	p.box(s*.966,.662,.411,.015,.063,.067,"fff2cc")

static func lightbar(p):
	# Low-profile red and blue lenses flanking a central siren grille.
	# All lenses are shaded paint, including the small bevel glints.
	p.box(0,1.559,-.191,1.474,.047,.286,TRIM)
	p.box(0,1.642,-.191,.36,.137,.275,"647077")
	for y in [1.613,1.662]:
		p.box(0,y,-.191,.302,.023,.29,TRIM)
	for s in [-1.,1.]:
		var lens="97342e" if s<0 else "265991"
		var glint="d66549" if s<0 else "5081ac"
		p.box(s*.452,1.64,-.191,.548,.119,.257,lens)
		p.box(s*.451,1.703,-.191,.505,.028,.215,glint)
		p.box(s*.456,1.64,-.191,.04,.134,.272,TRIM)

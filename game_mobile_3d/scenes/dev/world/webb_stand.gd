extends RefCounted
## The Webbs sell their kitchen-garden surplus on Elm. The +Z side faces
## the customer. The gardener can refill both trays from the open back.
const SHADE="59402d"
const OAK="88603c"
const HONEY="b5824c"
const PINE="cea36a"
const CLOTH="efe2be"
const GREEN="356c54"
const INK="293834"
const TIN="b8beb2"
const DECK=.79

static func build(p):
	var saved:Transform3D=p.frame
	p.wall(0,.53,0,2.32,1.06,1.056)
	p.shade(0,0,2.3,1.07,.41,.79)
	counter(p)
	awning(p)
	p.frame=saved.translated_local(Vector3(-.574,DECK,.061))
	crate(p,.85,.708)
	var first=p.frame
	p.frame=saved.translated_local(Vector3(.228,DECK,-.055))
	# Set the second crate on two blocks and a board so its crop shows
	# above the front edge even from the far side of the road.
	for side in [-1,1]:p.box(.228*side,.058,0,.101,.116,.65,OAK)
	p.box(0,.14,0,.66,.048,.704,SHADE)
	p.frame=p.frame.translated_local(Vector3.UP*.164)
	crate(p,.652,.704)
	var second=p.frame
	p.frame=saved.translated_local(Vector3(.807,DECK,.235))
	honor_box(p)
	preload("street_stock.gd").fresh(p,"Webb harvest",70.,harvest.bind(p,first,second))
	p.frame=saved
	price(p)

static func counter(p):
	# Elm is beyond the downtown contact atlas. Use dark runners, shadow
	# lines under the boards and a worn pale edge on the customer side.
	for side in [-1,1]:
		p.box(1.1*side,.044,0,.164,.088,1.086,SHADE)
		p.box(0,.655,.437*side,2.08,.146,.116,OAK)
	p.box(0,.268,-.435,2.08,.083,.093,SHADE)
	p.box(0,.759,0,2.08,.062,1.056,HONEY)
	p.box(0,.775,.536,2.08,.03,.016,"dbb47a")

static func awning(p):
	var saved:Transform3D=p.frame
	var pitch=atan(.16)
	var roof=saved.translated_local(Vector3.UP*2.15).rotated_local(Vector3.RIGHT,pitch)
	for z in [-.435,.435]:
		# Post tops meet the high edge of the pitched header's underside.
		var top=2.15-.16*(z-.06)-.146/cos(pitch)
		p.frame=saved
		for side in [-1,1]:
			p.box(1.1*side,(top+.088)*.5,z,.12,top-.088,.12,OAK)
			p.box(1.1*side,.657,z+signf(z)*.07,.058,.056,.02,TIN)
		p.frame=roof
		p.box(0,-.086,(z+.086*sin(pitch))/cos(pitch),2.39,.12,.18,SHADE)
	# Sewn canvas widths with short stepped tabs on the free edge.
	for i in 9:
		var x=(i-4)*.274
		var tint=CLOTH if i%2 else GREEN
		p.box(x,0,0,.274,.052,1.534,tint)
		p.box(x,-.095,.742,.274,.138,.05,tint)
		if i%2==0:p.box(x,-.181,.742,.215,.034,.05,"28553f")
	p.frame=saved

static func crate(p,w,d):
	p.box(0,.024,0,w,.048,d,"875938")
	for s in [-1,1]:
		p.box(s*(w*.5-.022),.107,0,.044,.118,d,HONEY)
		p.box(0,.075,s*(d*.5-.018),w-.088,.054,.036,PINE)
		p.box(0,.146,s*(d*.5-.018),w-.088,.04,.036,"dcb47a")

static func tomatoes(p):
	# Stepped shoulders, a calyx and the odd fruit still turning orange.
	var colors=["c73e29","a9341f","d85926","bc281b","e18936"]
	var ripeness=[1,0,2,0,3,4,1,2,0,3,0,1]
	for row in 3:
		for col in 4:
			var x=(col-1.5)*.183
			var z=(row-1)*.202
			var n=row*4+col
			var h=.122+.009*(n%3)
			var c=colors[ripeness[n]]
			p.box(x,.048+h*.5,z,.154,h,.159,c)
			p.box(x,.06+h,z,.115,.024,.113,c)
			p.box(x,.081+h,z,.076,.018,.037,"4b6b32",n*.74)

static func squash(p):
	var saved:Transform3D=p.frame
	for row in 2:
		for col in 3:
			var n=row*3+col
			var gold=["e6a42a","f2c842","d98a22"][n%3]
			var pivot=Vector3((col-1)*.181,0.,(row-.5)*.307)
			p.frame=saved.translated_local(pivot).rotated_local(Vector3.UP,.115 if n%2 else -.127)
			p.box(0,.116,.053,.139,.136,.17,gold)
			p.box(.019,.137,-.076,.084,.087,.088,"f2c954")
			p.box(.031,.151,-.134,.041,.04,.028,"70743b")
	p.frame=saved

static func honor_box(p):
	# Open cash tin, hinged at the back. The folded note rests inside the
	# well, with room for a hand between the raised lid and front clasp.
	p.box(0,.019,0,.36,.038,.334,INK)
	for side in [-1,1]:
		p.box(.163*side,.099,0,.034,.122,.334,GREEN)
		p.box(0,.099,.15*side,.292,.122,.034,GREEN)
	p.box(0,.18,-.15,.342,.04,.045,TIN)
	p.box(0,.337,-.15,.359,.274,.032,GREEN)
	p.box(0,.138,.179,.072,.072,.024,TIN)
	p.box(0,.142,.196,.028,.024,.01,INK)
	# Hand-painted dollar on the inside of the lid.
	for r in [[1,-1,1],[0,0,3],[0,1,1],[0,2,3],[2,3,1],[0,4,3],[1,5,1]]:
		p.box((r[0]+r[2]*.5-1.5)*.04,.337+(2-r[1])*.035,-.126,r[2]*.04,.035,.016,CLOTH)

static func harvest(p,first,second):
	p.box(-.026,.049,.018,.161,.022,.073,"9fb37d",-.23)
	p.box(.088,.045,.049,.039,.014,.039,"c79557")
	p.frame=first
	tomatoes(p)
	p.frame=second
	squash(p)

static func price(p):
	# A single price for either tray. Pixel runs read 25¢ across the apron.
	p.box(-.222,.585,.516,.755,.286,.042,"eac369")
	for x in [-.555,.111]:p.box(x,.662,.545,.026,.026,.016,SHADE)
	for r in [[0,0,3],[2,1,1],[0,2,3],[0,3,1],[0,4,3],
			[4,0,3],[4,1,1],[4,2,3],[6,3,1],[4,4,3],
			[9,0,1],[8,1,3],[8,2,1],[8,3,3],[9,4,1]]:
		p.box(-.222+(r[0]+r[2]*.5-5.5)*.049,.585+(2-r[1])*.042,.545,r[2]*.049,.042,.016,INK)

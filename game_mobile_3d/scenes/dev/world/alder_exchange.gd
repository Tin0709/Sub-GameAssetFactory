extends RefCounted
## Alder Foods bus stop. Both fixtures face the pavement (+Z).
const BLUE="285987"
const NAVY="1e3857"
const RUBBER="22252a"
const ALLOY="b4bdb8"
const PAPER="f1e6c8"
const WOOD="855335"
const TACK="ab3929"
const SKY="91b9c9"

static func build(p):
	var saved=p.frame
	p.frame=Transform3D(Basis.IDENTITY,Vector3(-15.1,-.05,13.54))
	telephone(p)
	p.frame=Transform3D(Basis.IDENTITY,Vector3(-12.5,-.05,13.75))
	board(p)
	p.frame=saved

static func telephone(p):
	p.shade(0,-.12,.59,.53,.38,.96)
	p.wall(0,.477,-.12,.55,.954,.51)
	p.wall(0,1.503,-.066,.922,1.098,.586)
	p.box(0,.06,-.12,.55,.12,.51,"a29b88")
	p.box(0,.49,-.12,.284,.74,.268,NAVY)
	# Folded canopy with a projecting brow and an open lower return.
	p.box(0,.907,-.058,.936,.094,.65,BLUE)
	p.box(0,1.487,-.302,.92,1.066,.156,ALLOY)
	for side in [-1,1]:
		p.box(side*.42,1.487,.006,.08,1.066,.46,BLUE)
		p.box(side*.42,1.874,.315,.08,.292,.158,NAVY)
	p.box(0,2.084,.02,.994,.128,.864,BLUE)
	p.box(0,1.906,.353,.76,.228,.082,PAPER)
	# A quarter per call. The price is drawn as contiguous pixel strokes.
	for strip in [[0,0,3,1],[2,1,1,1],[0,2,3,1],[0,3,1,1],[0,4,3,1],
			[4,0,3,1],[4,1,1,1],[4,2,3,1],[6,3,1,1],[4,4,3,1],
			[9,0,1,1],[8,1,3,1],[8,2,1,1],[8,3,3,1],[9,4,1,1]]:
		var x=(strip[0]+strip[2]*.5-5.5)*.036
		var y=(2.5-strip[1]-strip[3]*.5)*.032
		p.box(x,1.906+y,.401,strip[2]*.036,strip[3]*.032,.014,NAVY)
	p.box(0,1.358,-.071,.62,.808,.306,RUBBER)
	p.box(0,1.442,.104,.56,.564,.044,ALLOY)
	p.box(.111,1.604,.139,.256,.134,.026,PAPER)
	p.box(.111,1.62,.16,.158,.035,.016,RUBBER)
	p.box(.112,1.34,.14,.252,.302,.028,NAVY)
	for row in 4:
		for col in 3:p.box(.112+(col-1)*.074,1.439-row*.066,.17,.052,.044,.032,ALLOY)
	p.box(.109,1.056,.104,.214,.14,.044,ALLOY)
	p.box(.109,1.071,.137,.163,.056,.022,RUBBER)
	# The grip stands clear of the face. The two earpieces touch their
	# cradle, and the armoured cord hangs over the front lip of the shelf.
	for y in [1.242,1.636]:
		p.box(-.158,y,.161,.164,.104,.07,NAVY)
		p.box(-.158,y,.261,.153,.122,.13,RUBBER)
	p.box(-.158,1.439,.286,.081,.272,.08,RUBBER)
	p.box(-.158,.937,.302,.034,.488,.034,RUBBER)
	p.box(-.068,.676,.302,.214,.034,.034,RUBBER)
	p.box(.022,.7595,.302,.034,.133,.034,RUBBER)
	p.box(.022,.843,.181,.034,.034,.276,RUBBER)

static func board(p):
	# Keep the space beneath the cork open between the two posts.
	p.wall(0,1.34,0,2.3,1.14,.228)
	for x in [-1.06,1.06]:
		p.wall(x,.385,0,.18,.77,.218)
		p.shade(x,0,.27,.28,.32,.96)
		p.box(x,.073,0,.247,.146,.284,"696861")
		p.box(x,1.028,0,.18,1.764,.218,WOOD)
		for y in [.85,1.829]:p.box(x,y,.124,.051,.051,.03,ALLOY)
	for y in [.85,1.83]:p.box(0,y,0,1.94,.16,.196,"a56c3f")
	p.box(0,1.34,0,1.94,.82,.112,"ab8254")
	p.box(0,1.955,0,2.488,.09,.38,"4d3b30")
	p.box(0,2.024,0,2.532,.048,.417,"33615a")
	# Trout derby, with the local creek's fork-tailed fish.
	p.box(-.618,1.349,.066,.526,.666,.02,"edc26d")
	p.box(-.618,1.611,.087,.046,.046,.022,TACK)
	p.box(-.618,1.526,.084,.407,.062,.016,NAVY)
	p.box(-.57,1.326,.084,.26,.128,.016,"356e66")
	p.box(-.591,1.414,.084,.092,.048,.016,"356e66")
	p.box(-.771,1.326,.084,.056,.153,.016,"356e66")
	for y in [1.273,1.379]:p.box(-.816,y,.084,.034,.046,.016,"356e66")
	p.box(-.7215,1.326,.084,.043,.056,.016,"356e66")
	p.box(-.485,1.349,.1,.032,.032,.016,PAPER)
	p.box(-.618,1.139,.084,.326,.034,.016,WOOD)
	# Yard sale card, striped market awning and two lines of type.
	p.box(.552,1.285,.066,.634,.422,.02,PAPER)
	p.box(.552,1.453,.087,.044,.044,.022,NAVY)
	for i in 4:p.box(.342+i*.14,1.36,.085,.07,.094,.018,TACK)
	p.box(.552,1.286,.085,.49,.054,.018,TACK)
	for i in 2:p.box(.552,1.208-i*.067,.085,.423-.136*i,.028,.018,WOOD)
	# The pin and two torn edges remain when the music flyer is ripped away.
	p.box(-.07,1.628,.066,.39,.096,.02,SKY)
	p.box(-.19,1.551,.066,.15,.058,.02,SKY)
	p.box(-.07,1.634,.087,.046,.046,.022,TACK)
	music_flyer(p)

static func music_flyer(p):
	# Only the removable portion needs a separate draw. The minimap treats
	# direct children of outbreak as barriers, so keep this with the district.
	var parts=[
		[.005,1.551,.066,.24,.058,.02,SKY],[-.07,1.26,.066,.39,.524,.02,SKY],
		[-.07,1.455,.085,.318,.046,.018,NAVY],[.006,1.31,.085,.047,.182,.018,NAVY],
		[-.03,1.181,.085,.119,.076,.018,NAVY],[.064,1.369,.085,.069,.064,.018,NAVY],
		[-.07,1.064,.085,.23,.035,.018,PAPER]]
	var batch=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.use_colors=true
	batch.mesh=BoxMesh.new()
	batch.mesh.material=p.clay
	batch.instance_count=parts.size()
	for i in parts.size():
		var a=parts[i]
		batch.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3(a[3],a[4],a[5])),Vector3(a[0],a[1],a[2])))
		batch.set_instance_color(i,Color(a[6]).srgb_to_linear())
	var flyer=MultiMeshInstance3D.new()
	flyer.name="Alder event flyer"
	flyer.transform=p.frame
	flyer.multimesh=batch
	p.add_child(flyer)
	flyer.visible=not p.outbreak.visible
	p.outbreak.visibility_changed.connect(func():flyer.visible=not p.outbreak.visible)

extends RefCounted
## Creek Clinic drop-off. Local +Z faces the arriving cars. Concrete is y=0.
const Boards=preload("park_seat.gd")
const TEAL="326f70"
const ENAMEL="63a398"
const CAST="264d4c"
const BOLT="b9b797"
const SHADE="817e72"
const POT=.964

static func build(p):
	var saved:Transform3D=p.frame
	p.wall(0,.49,-.016,2.62,.98,.732)
	p.frame=saved.translated_local(Vector3(-.368,0,0))
	for side in [-1,1]:support(p,.776*side)
	for i in 4:
		p.box(0,.457,-.14+i*.136,1.884,.086,.124,Boards.SLATS[i])
	p.box(0,.489,.337,1.884,.022,.014,"ca8d54")
	back(p)
	p.frame=saved
	# Two brackets run from the right seat bearer to the planter.
	for z in [-.164,.164]:
		p.box(.5625,.365,z,.189,.054,.086,CAST)
	p.frame=saved.translated_local(Vector3(POT,0,0))
	planter(p)
	p.frame=saved

static func support(p,x):
	# The clinic is beyond the contact atlas. Keep the small dark marks
	# directly beneath the bolted feet, clear of the aisle between them.
	for side in [-1,1]:
		var z=.218*side
		p.box(x,.003,z,.202,.006,.196,SHADE)
		p.box(x,.033,z,.166,.054,.149,CAST)
		p.box(x,.193,z,.098,.266,.095,TEAL)
		p.box(x,.072,z+.06*side,.031,.024,.025,BOLT)
	p.box(x,.175,0,.066,.054,.341,CAST)
	p.box(x,.37,.01,.12,.088,.646,TEAL)
	# A broad handhold with its return on the forward seat board.
	p.box(x,.576,.265,.072,.152,.068,TEAL)
	p.box(x,.684,.022,.108,.064,.582,ENAMEL)
	p.box(x,.697,.323,.101,.031,.02,"92b7a4")
	p.box(x+signf(x)*.06,.667,.23,.012,.016,.108,"427775")

static func back(p):
	var saved:Transform3D=p.frame
	# Share the rake between the boards, steel uprights and carriage bolts.
	# Leave the arm ends in the first gap so the boards stay uninterrupted.
	p.frame=saved.translated_local(Vector3(0,.408,-.262)).rotated_local(Vector3.RIGHT,-.135)
	for x in [-.776,.776]:
		p.box(x,.317,0,.096,.634,.08,TEAL)
		p.box(x,.64,0,.104,.012,.088,ENAMEL)
	for i in 3:
		var y=[.17,.38,.541][i]
		p.box(0,y,.076,1.884,.117+.01*i,.072,Boards.SLATS[2-i])
		for x in [-.776,.776]:p.box(x,y,.121,.042,.042,.018,BOLT)
	p.frame=saved

static func planter(p):
	# A terracotta liner in a steel collar. Exposed soil is below the lip.
	p.box(0,.003,0,.602,.006,.604,SHADE)
	p.box(0,.038,0,.551,.064,.554,"765039")
	p.box(0,.2365,0,.614,.333,.614,"a96040")
	p.box(0,.4325,0,.564,.059,.564,"503d2f")
	for side in [-1,1]:
		p.box(0,.435,.314*side,.692,.064,.064,TEAL)
		p.box(.314*side,.435,0,.064,.064,.564,TEAL)
		p.box(0,.501,.314*side,.692,.068,.064,"cd9063")
		p.box(.314*side,.501,0,.064,.068,.564,"cd9063")
	# Three gold and two cream heads at different stages above the foliage.
	var saved:Transform3D=p.frame
	for row in [[-.162,-.109,.326,-.51],[.062,-.148,.283,.19],
			[.174,.086,.238,.46],[-.093,.147,.211,-.18],[.013,.024,.343,.27]]:
		p.frame=saved.translated_local(Vector3(row[0],.462,row[1])).rotated_local(Vector3.UP,row[3])
		daisy(p,row[2],row[2]<.22 or row[2]>.34)
	p.frame=saved

static func daisy(p,h,cream):
	p.box(0,h*.5,0,.026,h,.027,"486135")
	for side in [-1,1]:
		var y=.091+.024*side
		p.box(.055*side,y,0,.084,.065,.084,"5d7b40" if side<0 else "799040")
	p.frame=p.frame.translated_local(Vector3(0,h,0)).rotated_local(Vector3.RIGHT,-.79)
	var petals="ead8ae" if cream else "e6a337"
	p.box(0,0,0,.149,.067,.037,petals)
	for side in [-1,1]:p.box(0,.054*side,0,.071,.041,.037,petals)
	p.box(0,0,.032,.054,.054,.027,"9f6928" if cream else "714425")

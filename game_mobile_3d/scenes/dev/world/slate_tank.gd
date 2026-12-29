extends RefCounted
## Slate Run water wagon. The donor chassis faces +Z. Keep the two broad
## flats at x = ±1.08 clear between the rolled straps for the fleet mark.
const IRON="434744"
const RUST="925537"
const STRAP="586866"
const BRASS="c08a43"
const STONE="d6c7a3"
const TANK_Z=-1.54
# Height, width and enamel. Adjacent courses share an edge, not a face
# on the visible ends. The lowest courses have picked up red clay.
const SHELL=[
	[.12,1.04,"a49271"],[.17,1.61,"baaa88"],[.21,1.96,"c8b990"],
	[.72,2.16,STONE],
	[.21,1.96,"dbccab"],[.17,1.61,"deceab"],[.12,1.04,"e3d4b4"]]

static func build(p):
	# Short saddle rails bear directly on the chassis above the tandem.
	for side in [-1.,1.]:
		p.box(side*.47,1.134,TANK_Z,.181,.192,4.305,IRON)
		p.box(side*.951,1.128,-2.292,.477,.114,2.476,STRAP)
		p.box(side*1.164,1.111,-2.292,.044,.132,2.483,RUST)
		p.box(side*.953,.702,-3.511,.456,.721,.068,"393737")
	for z in [-2.978,-.102]:
		p.box(0,1.197,z,1.839,.104,.248,IRON)
		for side in [-1.,1.]:
			p.box(side*.713,1.294,z,.335,.147,.199,RUST)
	var bottom=1.23
	for course in SHELL:
		var y=bottom+course[0]*.5
		# Split the barrel at both bands so paint cannot flicker through
		# the horizontal faces of the straps on the stepped shoulders.
		p.box(0,y,TANK_Z,course[1],course[0],2.741,course[2])
		for side in [-1.,1.]:
			p.box(0,y,TANK_Z+side*1.438,course[1]+.066,course[0],.135,STRAP)
			p.box(0,y,TANK_Z+side*1.76275,course[1],course[0],.5145,course[2])
		bottom+=course[0]
	# Top and lower strap returns, end seam and streaks under the clasps.
	for z in [-2.978,-.102]:
		p.box(0,2.967,z,1.106,.034,.135,STRAP)
		for side in [-1.,1.]:
			p.box(side*1.124,1.854,z,.055,.149,.191,IRON)
			p.box(side*1.083,1.771,z+.145,.013,.082,.154,RUST)
			p.box(side*.984,1.633,z+.132,.015,.197,.068,"a86a45")
	for z in [-3.566,.486]:
		p.box(0,2.09,z,1.893,.687,.027,"bdad8e")
		p.box(0,2.09,z,1.396,1.197,.041,"cebe99")
	# Dished filler neck with a hinged lid and a folded grab handle.
	p.box(0,3.01,-1.17,.627,.12,.623,RUST)
	p.box(0,3.104,-1.17,.713,.072,.693,STRAP)
	p.box(0,3.146,-1.17,.562,.023,.54,"899081")
	p.box(.346,3.085,-1.17,.108,.139,.224,IRON)
	for x in [-.114,.114]:p.box(x,3.192,-1.17,.044,.072,.047,IRON)
	p.box(0,3.244,-1.17,.272,.032,.047,IRON)
	# Rear crossmember, lamp guards and the vertical gravity feed.
	p.box(0,.948,-3.71,2.305,.252,.148,IRON)
	for side in [-1.,1.]:
		p.box(side*.903,.952,-3.798,.373,.172,.048,"332f2a")
		p.box(side*.966,.952,-3.836,.185,.119,.047,"ad3829")
		p.box(side*.803,.952,-3.836,.1,.119,.047,"cb792f")
		p.box(side*.671,.63,-3.699,.069,.467,.074,STRAP)
	p.box(0,1.588,-3.592,.369,.353,.142,IRON)
	p.box(0,1.588,-3.737,.196,.198,.197,STRAP)
	p.box(0,1.016,-3.766,.123,1.071,.123,STRAP)
	p.box(0,1.303,-3.766,.215,.194,.202,BRASS)
	p.box(-.162,1.303,-3.814,.402,.048,.049,"a13d29")
	p.box(0,.458,-3.754,2.146,.118,.124,IRON)
	for j in 6:
		var x=(j-2.5)*.39
		p.box(x,.386,-3.754,.074,.086,.073,BRASS)
		p.box(x,.333,-3.78,.128,.045,.126,"806349")

extends RefCounted
## June's morning delivery. Short bonnet, insulated panels and low ribbed
## steel roof. Local +Z is forward, origin midway between the axles.
const Pickup=preload("mill_pickup.gd")
const CREAM="ebdfbd"
const MILK="fff4d6"
const TEAL="357f7b"
const DEEP="245859"
const SILL="a5a28b"
const SKY="648396"
const INK="303b40"

static func build(p):
	var home=p.frame
	p.wall(0,1.12,0.,1.946,2.24,5.30)
	p.shade(0.,0.,1.73,4.94,.61,.94)
	running_gear(p)
	panels(p)
	cab(p)
	grille(p)
	rear(p)
	p.frame=home

static func running_gear(p):
	p.box(0,.48,0,1.421,.44,4.962,Pickup.GASKET)
	p.box(0,.547,0,1.909,.397,2.164,TEAL)
	p.box(0,.949,0,1.934,.412,5.,TEAL)
	var home=p.frame
	for s in [-1.,1.]:
		p.box(0,.547,s*2.218,1.909,.397,.55,TEAL)
		p.box(s*.951,.419,0,.038,.138,2.157,DEEP)
		p.box(s*.954,.336,.32,.142,.077,1.425,Pickup.STEEL)
		p.box(s*1.004,.369,.32,.06,.029,1.324,Pickup.BRIGHT)
		# Same stamped rims as the shop truck, on a wider track.
		p.frame=home.translated_local(Vector3(s*.055,0,0))
		for z in [-1.525,1.525]:Pickup.wheel(p,s,z)
		p.frame=home
		for z in [-1.525,1.525]:
			p.box(s*.966,.762,z,.057,.069,.956,DEEP)
			for edge in [-.438,.438]:
				p.box(s*.962,.568,z+edge,.047,.326,.057,DEEP)

static func panels(p):
	p.box(0,1.587,-.93,1.912,.868,3.124,CREAM)
	for s in [-1.,1.]:
		p.box(s*.962,1.145,-.196,.031,.049,4.589,MILK)
		p.box(s*.973,.917,-.315,.025,.079,4.301,DEEP)
		p.box(s*.97,1.415,.581,.042,1.211,.029,SILL)
		p.box(s*.978,.989,.806,.051,.078,.221,INK)
		p.box(s*1.006,1.001,.806,.023,.039,.152,Pickup.BRIGHT)
		pasture(p,s)
	# Curbside sliding door. Its recessed runner continues behind the logo.
	p.box(-.972,1.384,-.401,.038,1.214,.026,SILL)
	p.box(-.991,.944,-1.421,.028,.056,2.04,Pickup.STEEL)
	p.box(-.982,1.027,.355,.041,.095,.244,INK)
	p.box(-1.008,1.038,.355,.022,.043,.178,Pickup.BRIGHT)
	p.box(-.971,1.208,-2.38,.047,.097,.146,Pickup.AMBER)
	# Rolled gutter, two shoulders and pressed longitudinal ribs.
	p.box(0,2.034,-.425,1.968,.057,4.206,SILL)
	p.box(0,2.122,-.447,1.889,.15,4.094,CREAM)
	p.box(0,2.211,-.442,1.702,.074,3.958,CREAM)
	for j in range(-2,3):p.box(j*.307,2.251,-.667,.057,.026,3.233,MILK)

static func pasture(p,s):
	# Two stepped hills, a butter-yellow sun and a white glass bottle.
	# Each colour sits a few millimetres proud of the previous layer.
	p.box(s*.971,1.532,-1.427,.04,.617,1.897,DEEP)
	p.box(s*.972,1.885,-1.427,.04,.096,1.592,DEEP)
	p.box(s*.998,1.673,-1.971,.026,.212,.224,"f1bd56")
	for i in 5:
		var h=[.231,.309,.229,.16,.246][i]
		p.box(s*.998,1.224+h*.5,-2.184+.378*i,.029,h,.378,"92ab63")
	for i in 3:
		var h=[.091,.166,.124][i]
		p.box(s*1.016,1.227+h*.5,-1.477+.397*i,.024,h,.397,"529377")
	p.box(s*1.018,1.474,-1.381,.063,.425,.354,MILK)
	p.box(s*1.017,1.72,-1.381,.062,.08,.264,MILK)
	p.box(s*1.016,1.809,-1.381,.062,.102,.156,MILK)
	p.box(s*1.02,1.88,-1.381,.064,.067,.224,"b35439")
	p.box(s*1.053,1.468,-1.499,.016,.324,.045,"c6d8ca")

static func cab(p):
	p.box(0,1.587,1.103,1.814,.868,.942,Pickup.GLASS)
	for s in [-1.,1.]:
		p.box(s*.928,1.587,.643,.092,.876,.127,CREAM)
		p.box(s*.916,1.583,1.378,.041,.854,.046,INK)
		p.box(s*.917,1.868,1.013,.026,.096,.603,SKY)
		p.box(s*.935,1.176,1.389,.104,.059,1.449,DEEP)
		p.box(s*.989,1.296,1.643,.224,.066,.077,INK)
		p.box(s*1.052,1.413,1.63,.134,.296,.162,Pickup.GASKET)
		p.box(s*1.052,1.425,1.547,.105,.225,.022,Pickup.BRIGHT)
	# Fill the triangular ends behind one raked pane.
	for i in 6:
		var d=(5.5-i)*.097
		p.box(0,1.153+(i+.5)*.868/6.,1.574+d*.5,1.798,.868/6.,d,Pickup.GLASS)
	var home=p.frame
	p.frame=home.translated_local(Vector3(0,1.587,1.865)).rotated_local(Vector3.RIGHT,atan2(-.582,.868))
	p.box(0,0,0,1.825,1.047,.088,"43657a")
	p.box(0,.389,.052,1.707,.101,.023,SKY)
	for s in [-1.,1.]:
		p.box(s*.922,0,0,.115,1.071,.119,CREAM)
		p.box(s*.433,-.418,.057,.721,.041,.039,INK)
	p.frame=home

static func grille(p):
	p.box(0,1.181,2.318,1.918,.092,.448,CREAM)
	p.box(0,.89,2.509,1.884,.461,.073,INK)
	p.box(0,.887,2.554,.967,.34,.054,Pickup.RUBBER)
	for y in [.796,.887,.978]:p.box(0,y,2.585,.92,.035,.033,Pickup.STEEL)
	p.box(0,.888,2.609,.169,.116,.027,Pickup.BRIGHT)
	for s in [-1.,1.]:
		p.box(s*.674,.927,2.558,.303,.219,.054,MILK)
		p.box(s*.88,.901,2.554,.095,.257,.059,Pickup.AMBER)
		p.box(s*.966,.914,2.416,.029,.122,.125,Pickup.AMBER)
	p.box(0,.487,2.548,1.966,.235,.176,Pickup.GASKET)
	p.box(0,.611,2.581,1.944,.046,.135,Pickup.BRIGHT)
	for s in [-1.,1.]:p.box(s*.603,.485,2.633,.647,.096,.077,Pickup.RUBBER)
	var home=p.frame
	p.frame=home.translated_local(Vector3(0,0,.273))
	Pickup.plate(p,1.)
	p.frame=home

static func rear(p):
	p.box(0,1.302,-2.51,1.612,1.443,.066,DEEP)
	for s in [-1.,1.]:
		p.box(s*.399,1.548,-2.554,.752,.873,.048,CREAM)
		p.box(s*.399,.857,-2.552,.749,.496,.047,TEAL)
		p.box(s*.399,1.608,-2.585,.626,.539,.028,SILL)
		p.box(s*.399,1.608,-2.604,.563,.476,.022,CREAM)
		for h in [.774,1.849]:p.box(s*.794,h,-2.555,.125,.074,.113,Pickup.STEEL)
		p.box(s*.882,.912,-2.516,.151,.569,.081,INK)
		p.box(s*.882,1.071,-2.562,.112,.173,.049,Pickup.STOP)
		p.box(s*.882,.901,-2.563,.112,.103,.051,Pickup.AMBER)
		p.box(s*.882,.761,-2.561,.112,.096,.048,MILK)
	p.box(.153,1.067,-2.593,.211,.079,.052,INK)
	p.box(.144,1.078,-2.628,.153,.04,.034,Pickup.BRIGHT)
	p.box(0,.459,-2.566,1.968,.171,.236,Pickup.GASKET)
	p.box(0,.551,-2.603,1.627,.039,.18,Pickup.STEEL)
	var home=p.frame
	p.frame=home.translated_local(Vector3(-.399,.345,-.214))
	Pickup.plate(p,-1.)
	p.frame=home

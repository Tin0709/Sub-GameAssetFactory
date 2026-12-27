extends RefCounted
## Pike's short-wheelbase wrecker, with a stowed crossbar and a single
## hydraulic recovery boom. Ground frame, cab forward along local +Z.
const Pickup=preload("mill_pickup.gd")
const PAINT="ac4231"
const CREAM="e9d6aa"
const PANEL="933929"
const STEEL="565e61"
const IRON="2f383c"
const CHROME="b2bab5"
const GOLD="efae36"
const LENS="ec8624"
const AXLES=[-1.49,2.05]

static func build(p):
	var home=p.frame
	# The narrow fourth box covers the wheel lift behind the tail panel.
	p.wall(0,.618,-1.197,2.115,1.236,2.736)
	p.wall(0,.947,.992,1.986,1.894,1.646)
	p.wall(0,.625,2.452,1.974,1.25,1.274)
	p.wall(0,.39,-2.815,1.798,.78,.506)
	p.shade(0,.18,1.903,5.209,.66,.79)
	p.box(0,.518,.217,1.428,.398,5.288,IRON)
	for side in [-1.,1.]:
		for axle in AXLES:
			p.frame=home.translated_local(Vector3(0,0,axle)).scaled_local(Vector3.ONE*1.124)
			Pickup.wheel(p,side,0.)
	p.frame=home
	cab(p)
	lockers(p)
	lift(p)

static func cab(p):
	# A heavier version of the familiar Mill cab. Change the frame
	# around the glass and grille only, keeping tyre contact at y=0.
	var home=p.frame
	p.frame=home.translated_local(Vector3(0,.073,.703)).scaled_local(Vector3(1.10,1.08,1.))
	Pickup.cab(p,CREAM)
	Pickup.nose(p,PAINT)
	p.frame=home
	p.box(0,.61,.996,1.97,.423,1.222,PAINT)
	p.box(0,.61,2.78,1.97,.423,.365,PAINT)
	p.box(0,.931,1.69,2.009,.177,2.5,PAINT)
	for s in [-1.,1.]:
		p.box(s*1.003,.844,1.689,.041,.068,2.518,PANEL)
		p.box(s*.978,.398,1.002,.193,.093,1.108,STEEL)
		p.box(s*1.039,.445,1.002,.067,.02,1.067,CHROME)
		p.box(s*1.001,.713,.465,.043,.657,.032,IRON)
		p.box(s*.991,.689,.981,.023,.194,.493,CREAM)
		p.box(s*1.005,.689,.981,.01,.079,.345,"255464")

static func lockers(p):
	# Twin tool chests form the fenders. Leave the centre well open
	# between the tail and the winch for the telescoping arm.
	p.box(0,.754,-1.17,1.94,.139,2.681,STEEL)
	p.box(0,.842,-1.156,1.101,.045,2.592,IRON)
	p.box(0,.647,-2.417,2.066,.489,.254,PAINT)
	p.box(0,.422,-2.535,2.137,.13,.154,STEEL)
	for s in [-1.,1.]:
		p.box(s*.781,1.016,-1.175,.569,.39,2.636,PAINT)
		p.box(s*.778,1.218,-1.169,.571,.053,2.651,CHROME)
		p.box(s*1.063,1.09,-1.165,.022,.091,2.629,CREAM)
		p.box(s*.882,.601,-.391,.366,.445,1.061,PAINT)
		p.box(s*.882,.605,-2.16,.365,.451,.489,PAINT)
		p.box(s*1.066,.741,-.39,.017,.591,.995,PANEL)
		p.box(s*1.076,.743,-.39,.019,.54,.943,"b54b36")
		p.box(s*1.099,.891,-.39,.041,.091,.247,IRON)
		p.box(s*1.124,.907,-.39,.014,.037,.182,CHROME)
		p.box(s*.812,.727,-2.55,.35,.206,.043,IRON)
		p.box(s*.861,.727,-2.583,.177,.14,.036,"d33929")
		p.box(s*.706,.727,-2.582,.091,.138,.039,CREAM)
		# Uprights are bolted through the chest lids on both sides.
		p.box(s*.718,1.659,-.057,.127,.91,.145,PANEL)
		p.box(s*.718,1.274,-.057,.23,.073,.264,STEEL)
		p.box(s*.718,2.039,-.163,.203,.164,.103,"e6debb")
	p.box(0,2.102,-.057,1.845,.105,.34,IRON)
	p.box(0,2.245,-.057,1.803,.197,.279,LENS)
	p.box(0,2.346,-.057,1.753,.026,.252,GOLD)
	p.box(0,2.235,-.057,.384,.175,.291,CREAM)
	for s in [-1.,1.]:
		p.box(s*.527,2.233,-.057,.067,.195,.296,STEEL)
		p.box(s*.716,2.239,-.057,.174,.118,.294,"ffcb58")

# Centred links in the YZ plane. Overlap the pins slightly at each end.
static func link(p,a:Vector2,b:Vector2,width,height,color):
	var home=p.frame
	var v=b-a
	p.frame=home.translated_local(Vector3(0,(a.x+b.x)*.5,(a.y+b.y)*.5)).rotated_local(Vector3.RIGHT,atan2(-v.x,v.y))
	p.box(0,0,0,width,height,v.length()+.017,color)
	p.frame=home

static func lift(p):
	# Pivot and winch on a steel tower behind the cab. Y,Z pairs for
	# the ram, the telescoping boom, and the taut line over the sheave.
	p.box(0,1.084,-.303,.619,.467,.43,PANEL)
	p.box(0,1.263,-.31,.736,.151,.198,CHROME)
	p.box(0,1.503,-.314,.473,.215,.222,IRON)
	for s in [-1.,1.]:
		p.box(s*.258,1.487,-.31,.06,.284,.302,STEEL)
		p.box(s*.26,1.361,-.31,.119,.236,.213,PAINT)
	link(p,Vector2(1.261,-.31),Vector2(1.856,-1.894),.362,.293,PAINT)
	link(p,Vector2(1.445,-.802),Vector2(1.718,-1.53),.373,.073,CREAM)
	link(p,Vector2(1.823,-1.809),Vector2(1.858,-1.9),.394,.321,IRON)
	link(p,Vector2(1.839,-1.856),Vector2(2.191,-2.793),.238,.208,STEEL)
	link(p,Vector2(.852,-.892),Vector2(1.218,-1.298),.175,.194,PANEL)
	link(p,Vector2(1.212,-1.292),Vector2(1.612,-1.738),.113,.103,CHROME)
	p.box(0,2.176,-2.784,.349,.262,.261,PAINT)
	p.box(0,2.176,-2.785,.404,.121,.126,CHROME)
	link(p,Vector2(1.599,-.311),Vector2(2.316,-2.783),.04,.042,IRON)
	link(p,Vector2(2.316,-2.783),Vector2(2.212,-2.886),.043,.042,IRON)
	p.box(0,1.493,-2.886,.046,1.443,.046,IRON)
	p.box(0,.895,-2.886,.139,.214,.137,GOLD)
	p.box(0,.721,-2.886,.089,.162,.093,CHROME)
	# Crossbar receiver and folded wheel cradles, tucked up for travel.
	p.box(0,.504,-2.644,.318,.266,.635,IRON)
	p.box(0,.552,-2.886,1.802,.201,.171,GOLD)
	for s in [-1.,1.]:
		p.box(s*.842,.565,-2.917,.147,.247,.344,STEEL)
		p.box(s*.649,.48,-3.047,.511,.097,.091,CHROME)
		p.box(s*.627,.559,-2.98,.135,.164,.031,IRON)

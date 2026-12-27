extends RefCounted
## Fork Derby weigh-in at Reed's. The shop supplies the lettering style
## and the road-facing +Z plane carries both the slate and the trout.
const TYPE=preload("../architecture/creek/kit.gd").TYPE
const NAVY="244453"
const SLATE="253e40"
const CHALK="f3e6bd"
const RED="ae4932"
const GOLD="ecad42"
const OAK="a56c42"
const CUT="d6a16a"
const JOINT="62402f"
const BRASS="c99147"
const STEEL="485457"

static func build(p):
	var home=p.frame
	p.wall(0,1.002,0,2.295,2.004,.756)
	p.box(0,1.956,0,2.406,.135,.199,OAK)
	p.box(0,2.019,0,2.401,.03,.204,CUT)
	for side in [-1.,1.]:
		p.box(side*1.071,.036,0,.159,.072,.802,JOINT)
		p.box(side*1.071,.107,0,.142,.073,.776,OAK)
		p.box(side*1.071,.434,0,.081,.087,.413,JOINT)
		p.box(side*1.166,1.954,0,.087,.16,.163,STEEL)
		p.box(side*1.202,1.954,0,.038,.074,.074,BRASS)
		for end in [-1.,1.]:
			p.box(side*1.071,.0045,end*.285,.195,.007,.269,"695644")
			p.frame=lean(home,end)
			p.box(side*1.071,1.013,0,.119,1.823,.104,OAK)
			p.box(side*1.071,.446,end*.059,.052,.052,.032,BRASS)
			p.frame=home
	p.frame=lean(home,1.)
	face(p)
	preload("street_stock.gd").season(p,"Derby rain streaks",32.,rain.bind(p),true)
	p.frame=home
	scale_dial(p)

static func lean(home,end):
	return home.translated_local(Vector3(0,1.943,0)).rotated_local(Vector3.RIGHT,-end*.118).translated_local(Vector3(0,-1.943,0))

static func face(p):
	# Top rail bridges the open scale bay. Recess the slate behind its sill.
	p.box(0,1.721,.079,2.274,.387,.091,JOINT)
	p.box(0,1.731,.127,2.222,.337,.028,NAVY)
	p.box(0,1.564,.139,2.214,.044,.027,RED)
	paint(p,"FORK DERBY",0,1.74,.148,.034,CHALK)
	p.box(-.279,1.022,.052,1.613,1.056,.093,JOINT)
	p.box(-.279,1.027,.098,1.536,.959,.032,SLATE)
	p.box(.526,1.02,.104,.088,1.064,.087,OAK)
	p.box(-.279,.511,.117,1.694,.092,.177,OAK)
	p.box(-.279,.554,.185,1.692,.023,.037,CUT)
	p.box(-.747,.576,.164,.146,.027,.033,CHALK)
	for x in [-1.069,.526]:
		p.box(x,.513,.207,.047,.047,.022,BRASS)
	trout(p)
	paint(p,"1996",.155,1.318,.122,.021,GOLD)
	p.box(-.281,1.115,.12,1.413,.021,.018,RED)
	paint(p,"LEE  4.2 LB",-.281,.973,.122,.021,CHALK)
	paint(p,"JO   3.6 LB",-.281,.728,.122,.021,"e1dab9")

static func trout(p):
	# Speckled brook trout, red fins, pale belly and a forked tail.
	p.box(-.552,1.326,.123,.496,.205,.026,"629592")
	p.box(-.374,1.323,.124,.333,.147,.029,"85ab94")
	p.box(-.53,1.251,.14,.521,.044,.019,CHALK)
	p.box(-.564,1.419,.138,.387,.037,.018,GOLD)
	p.box(-.54,1.463,.127,.151,.061,.026,RED)
	p.box(-.489,1.206,.124,.121,.069,.026,RED)
	p.box(-.839,1.327,.127,.11,.082,.029,"84ae98")
	for side in [-1.,1.]:
		p.box(-.912,1.327+side*.056,.128,.092,.081,.029,"84ae98")
		p.box(-.963,1.327+side*.094,.128,.04,.086,.028,GOLD)
	p.box(-.285,1.349,.144,.044,.047,.018,NAVY)
	p.box(-.243,1.293,.144,.083,.019,.018,NAVY)
	for i in 3:p.box(-.717+.097*i,1.326+.032*(i%2),.144,.036,.032,.017,RED)

static func scale_dial(p):
	# Plumb below the timber header, independent of the leaning face.
	p.box(.797,1.611,.029,.061,.631,.062,STEEL)
	p.box(.797,1.409,.029,.116,.077,.095,BRASS)
	p.box(.797,1.169,.029,.365,.257,.118,RED)
	p.box(.797,1.169,.03,.261,.363,.116,RED)
	p.box(.797,1.169,.095,.278,.279,.041,CHALK)
	for i in range(-2,3):
		var home=p.frame
		p.frame=home.translated_local(Vector3(.797,1.169,.122)).rotated_local(Vector3.BACK,i*.642)
		p.box(0,.105,0,.018,.036,.019,STEEL)
		p.frame=home
	p.box(.797,1.209,.139,.018,.101,.021,RED)
	p.box(.797,1.169,.148,.049,.048,.025,BRASS)
	p.box(.797,.955,.03,.092,.091,.084,STEEL)
	p.box(.797,.833,.03,.039,.175,.044,BRASS)
	p.box(.851,.751,.03,.142,.039,.045,BRASS)
	p.box(.908,.789,.03,.035,.094,.04,BRASS)

static func paint(p,text,x,y,z,pixel,color):
	# Merge identical rows as well as horizontal strokes. All lettering
	# receives the street lighting and goes dark with the board at night.
	var start=x-(text.length()*6-1)*pixel*.5
	for i in text.length():
		var rows=TYPE.get(text[i],[])
		var j=0
		while j<rows.size():
			var next=j+1
			while next<rows.size() and rows[next]==rows[j]:next+=1
			var run=0
			for col in 6:
				if col<5 and (rows[j] & (16>>col)):
					run+=1
				elif run:
					p.box(start+(6*i+col-run*.5)*pixel,y+(3.5-(j+next)*.5)*pixel,z,
						run*pixel,(next-j)*pixel,.019,color)
					run=0
			j=next

static func rain(p):
	# The second tally has started to wash away. A loose repair strip
	# hangs from the lower right pin, leaving its pale joint exposed.
	p.box(-.49,.723,.135,.666,.029,.012,"47605a")
	p.box(-.59,.685,.135,.388,.022,.012,"536963")
	p.box(.007,.964,.135,.327,.026,.012,"516661")
	p.box(-.079,.704,.135,.047,.13,.013,"435a58")
	p.box(.526,.638,.145,.07,.138,.025,CUT)
	var home=p.frame
	p.frame=home.translated_local(Vector3(.526,.513,.231)).rotated_local(Vector3.BACK,.38)
	p.box(0,-.112,0,.074,.293,.031,RED)
	p.box(0,0,.02,.047,.047,.024,BRASS)
	p.frame=home

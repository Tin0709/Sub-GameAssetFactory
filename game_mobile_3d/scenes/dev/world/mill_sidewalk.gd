extends RefCounted
## Fixed sidewalk fittings. The merchant stoops and the newer parking walk
## have different finished grades. Local +Z faces the person using each piece.
const STOOP:=-.0025
const WALK:=.003
const INK:="27363d"
const PAPER:="eae3c9"
const STEEL:="afbab6"
const Seat=preload("park_seat.gd")

static func build(p):
	var saved=p.frame
	# Between slab joints and out of the uninterrupted z=29.5–31 walking lane.
	for x in [-46.44,-45.56]:
		p.frame=Transform3D(Basis.IDENTITY,Vector3(x,STOOP,29.15))
		newsrack(p,x< -46.)
	p.frame=Transform3D(Basis.IDENTITY,Vector3(-36.48,STOOP,29.16))
	hydrant(p)
	p.frame=Transform3D(Basis(Vector3.UP,-PI*.5),Vector3(-59.49,WALK,39.))
	bench(p)
	p.frame=saved

static func newsrack(p,paid:bool):
	# A coin-operated daily and a lower free shopper. The door pulls out
	# towards the storefront, with the single display copy behind its glass.
	var paint="305e88" if paid else "d79428"
	var band="e5cc80" if paid else "8f3829"
	var bottom=.49 if paid else .38
	p.wall(0,(bottom+.66)*.5,0,.64,bottom+.66,.45)
	p.shade(0,0,.52,.37,.29,.88)
	p.box(0,.045,0,.58,.09,.42,INK)
	p.box(0,(bottom+.09)*.5,0,.28 if paid else .45,bottom-.09,.305,paint)
	p.box(0,bottom+.29,0,.61,.58,.38,paint)
	p.box(0,bottom+.62,0,.66,.08,.435,paint)
	# Route placard faces the street while the hinged page faces the walk.
	p.box(0,bottom+.516,-.2,.54,.054,.02,band)
	p.box(0,bottom+.284,-.202,.43,.291,.024,PAPER)
	p.box(0,bottom+.365,-.222,.373,.061,.02,band if not paid else INK)
	for i in 2:p.box(-.031,bottom+.276-.063*i,-.222,.307,.031,.02,paint)
	for side in [-1,1]:
		p.box(.315*side,bottom+.516,0,.02,.054,.38,band)
	# The inset page reads as a masthead, a lead photograph and news columns.
	p.box(0,bottom+.278,.204,.528,.454,.028,INK)
	p.box(-.02,bottom+.278,.223,.4,.382,.01,PAPER)
	p.box(-.02,bottom+.402,.233,.344,.059,.01,"354047" if paid else band)
	p.box(-.109,bottom+.245,.233,.163,.161,.01,"677779" if paid else "b5613d")
	for i in 4:
		p.box(.072,bottom+.316-.047*i,.233,.147 if i<3 else .105,.021,.01,"807c6f")
	p.box(-.02,bottom+.124,.233,.342,.02,.01,"77786e")
	for h in [.186,.37]:p.box(.223,bottom+h,.232,.043,.042,.028,STEEL)
	p.box(.223,bottom+.278,.256,.043,.226,.02,STEEL)
	if paid:
		p.box(.155,bottom+.742,-.015,.238,.164,.32,INK)
		p.box(.155,bottom+.742,.159,.195,.119,.028,STEEL)
		p.box(.155,bottom+.752,.18,.111,.031,.014,INK)

static func hydrant(p):
	# Two hose outlets and the larger capped connection on the road side.
	const RED="bd3829"
	const CAST="822b23"
	p.wall(0,.444,-.023,.544,.888,.41)
	p.shade(0,0,.35,.35,.29,.92)
	p.box(0,.05,0,.39,.1,.39,CAST)
	p.box(0,.368,0,.274,.536,.274,RED)
	p.box(0,.678,0,.385,.084,.385,CAST)
	p.box(0,.76,0,.34,.08,.34,"dc4930")
	p.box(0,.842,0,.238,.084,.238,RED)
	p.box(0,.918,0,.094,.068,.094,STEEL)
	for side in [-1,1]:
		p.box(.178*side,.489,0,.082,.143,.143,CAST)
		p.box(.253*side,.489,0,.068,.201,.201,"e35335")
		p.box(.309*side,.489,0,.044,.074,.074,STEEL)
	p.box(0,.389,-.18,.227,.227,.086,CAST)
	p.box(0,.389,-.24,.173,.173,.034,RED)

static func bench(p):
	# Compact version of the Mill Green boards, tucked against Moonlight's
	# west wall. Feet sit on the same central slab of the parking walk.
	p.wall(0,.485,0,1.88,.97,.56)
	p.shade(0,0,1.67,.37,.31,.57)
	for x in [-.736,.736]:
		p.shade(x,0,.19,.47,.19,.96)
		p.box(x,.036,0,.162,.072,.478,Seat.FRAME)
		p.box(x,.205,0,.117,.266,.158,Seat.FRAME)
		p.box(x,.378,0,.133,.08,.542,Seat.FRAME)
		p.box(x,.705,-.226,.107,.574,.09,Seat.FRAME)
	for i in 3:
		p.box(0,.464,-.106+.153*i,1.88,.092,.142,Seat.SLATS[i])
	for i in 2:
		p.box(0,.705+.208*i,-.139,1.88,.174,.084,Seat.SLATS[2-i])
		for x in [-.736,.736]:p.box(x,.705+.208*i,-.088,.046,.046,.018,"b99e72")

extends RefCounted
## Room 102. A spruce estate with the bow pointed toward the room.
## Pine Hollow's court surface is 10 mm below datum.
const Cars=preload("mill_cars.gd")
const STRAP="282d33"
const ALLOY="b2b6a8"
const RUB="805035"
const HULL="ad4334"
const BILGE="c6583f"
const KEEL="dc8155"

static func build(p):
	var home=p.frame
	p.place(81.33,-32.75,0.)
	p.frame.origin.y=-.01
	# The motel owns its paving material. Tuck a contact core under the
	# chassis in addition to the district wheel marks from the estate.
	p.box(0,.0035,0,1.364,.005,3.339,"706051")
	p.box(0,.0065,0,1.13,.005,2.924,"524b44")
	for z in [-1.361,1.361]:
		p.box(0,.316,z,1.434,.124,.126,STRAP)
		for x in [-.775,.775]:
			p.box(x,.005,z,.277,.006,.346,"493f38")
	Cars.wagon(p,"39635c",true)
	for z in [-.924,.317]:lash(p,z)
	p.frame=p.frame.translated_local(Vector3(0,0,-.126))
	canoe(p)
	p.frame=home

static func canoe(p):
	# Inverted hull. Each station gives the end of a run, half beam,
	# gunwale height and bottom height. The ends sweep below the racks.
	section(p,0.,1.752,.47,1.736,2.112)
	p.box(0,2.126,0,.083,.036,2.229,KEEL)
	for end in [-1.,1.]:
		var start=.876
		for station in [[1.128,.433,1.731,2.112],[1.374,.382,1.714,2.098],
				[1.595,.321,1.69,2.08],[1.784,.255,1.659,2.054],
				[1.941,.188,1.625,2.023],[2.065,.119,1.583,1.981],
				[2.151,.057,1.544,1.926]]:
			var run=station[0]-start
			section(p,end*(start+run*.5),run,station[1],station[2],station[3])
			start=station[0]
		p.box(0,1.728,end*2.154,.071,.367,.026,RUB)

static func section(p,z,run,beam,low,high):
	# Varnished gunwale, deep red topside and the narrower sun-faded belly.
	p.box(0,low+.025,z,beam*2.+.018,.05,run,RUB)
	p.box(0,(low+high-.044)*.5,z,beam*2.,high-low-.144,run,HULL)
	p.box(0,high-.047,z,beam*1.38,.094,run,BILGE)

static func lash(p,z):
	# Crossbar ends sit directly on the two existing longitudinal rails.
	p.box(0,1.659,z,1.514,.067,.091,ALLOY)
	for s in [-1.,1.]:
		p.box(s*.735,1.659,z,.07,.084,.107,STRAP)
		p.box(s*.41,1.714,z,.152,.052,.134,STRAP)
		# Each webbing loop returns around the bar outside the hull.
		p.box(s*.49,1.861,z,.034,.394,.069,STRAP)
		p.box(s*.514,1.842,z,.033,.082,.079,ALLOY)
		var home=p.frame
		p.frame=home.translated_local(Vector3(s*.403,2.091,z)).rotated_local(Vector3.BACK,-s*.606)
		p.box(0,0,0,.235,.03,.069,STRAP)
		p.frame=home
	p.box(0,2.154,z,.644,.027,.069,STRAP)

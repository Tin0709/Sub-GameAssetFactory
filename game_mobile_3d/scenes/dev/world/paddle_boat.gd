extends RefCounted
## Camp tandem, moored. Waterline is local Y=0, bow points east.
const RED="a64530"
const KEEL="6d3329"
const ASH="c8955e"
const RAIL="77472c"
const SAND="dcb986"
const METAL="77776a"

static func build(p):
	var saved=p.frame
	# The inner floor stays above the water shader. The lower shell and
	# stem shoes continue beneath it so there is no daylight at the chine.
	p.box(0,-.038,0,1.5,.193,.959,KEEL)
	p.box(0,.069,0,1.5,.037,.912,"816046")
	for s in [-1,1]:
		p.box(0,.124,.459*s,1.5,.332,.078,RED)
		p.box(0,.254,.501*s,1.5,.029,.016,SAND)
		p.box(0,.312,.458*s,1.51,.057,.101,RAIL)
		var end=saved.rotated_local(Vector3.UP,PI if s<0 else 0.)
		p.frame=end
		for j in 7:
			var w=[.898,.852,.779,.681,.567,.395,.228][j]
			p.box(.85+.2*j,-.026,0,.2,.184,w,KEEL)
			p.box(.85+.2*j,.074,0,.2,.029,w-.053,"87654c")
		for side in [-1,1]:
			# Three successive changes of rake replace a rounded hull.
			for segment in [[.75,.459,1.32,.373,.363],[1.32,.373,1.81,.205,.412],[1.81,.205,2.117,.049,.469]]:
				var dx=segment[2]-segment[0]
				var dz=(segment[3]-segment[1])*side
				var length=Vector2(dx,dz).length()+.024
				var h=segment[4]
				var joint=Vector3((segment[0]+segment[2])*.5,0,(segment[1]+segment[3])*.5*side)
				p.frame=end*Transform3D(Basis(Vector3.UP,-atan2(dz,dx)),joint)
				p.box(0,h*.5-.054,0,length,h+.044,.086,RED)
				p.box(0,h-.067,.045*side,length,.029,.014,SAND)
				p.box(0,h-.01,0,length+.01,.059,.103,RAIL)
		p.frame=end
		p.box(2.122,.197,0,.122,.582,.152,KEEL)
		p.box(2.114,.492,0,.142,.049,.159,RAIL)
		# Sealed flotation tank, deck cap and bow grab loop.
		p.box(1.71,.209,0,.411,.332,.367,"86543a")
		p.box(1.739,.387,0,.375,.051,.362,ASH)
		p.box(1.973,.224,0,.209,.391,.161,RED)
		p.box(1.853,.438,0,.036,.071,.132,METAL)
		p.box(1.777,.436,0,.032,.068,.121,METAL)
		p.box(1.815,.467,0,.102,.027,.104,"afa18a")
		# Ash frames with three inset bands of faded cane.
		for x in [.874,1.147]:
			p.box(x,.245,0,.074,.066,.818,ASH)
		for z in [-.286,.286]:
			p.box(1.01,.245,z,.248,.064,.061,RAIL)
		for j in 3:
			p.box(1.01,.25,.17*(j-1),.219,.045,.157,SAND if j!=1 else "b78955")
		p.box(.507,.104,0,.066,.049,.881,RAIL)
		p.frame=saved
	# Portage yoke and paddle lying across the yoke and the bow seat.
	p.box(0,.245,0,.101,.066,.9,ASH)
	p.box(0,.249,0,.167,.065,.304,ASH)
	p.frame=saved*Transform3D(Basis(Vector3.UP,-.202),Vector3(.524,.306,-.008))
	p.box(.154,0,0,1.197,.054,.053,"ba8245")
	p.box(.743,0,0,.058,.062,.137,RAIL)
	p.box(-.466,0,0,.161,.049,.104,ASH)
	p.box(-.674,0,0,.272,.049,.184,ASH)
	p.box(-.846,0,0,.076,.047,.144,RAIL)
	p.box(-.662,.026,0,.161,.008,.053,"d7ad70")
	p.frame=saved

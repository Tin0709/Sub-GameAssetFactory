extends RefCounted
## North side of Mill. Continue the Alder paving in the same street sectors
## and keep the surveyed y=0 floor continuous through the driveway cuts.
const Paving=preload("main_paving.gd")

static func build(p):
	var saved=p.frame
	p.frame=Transform3D.IDENTITY
	var paving=Paving.new()
	paving.p=p
	# Alder already spans both sides of its drive and ends at x=10.60.
	# Both side streets have stop bars ending at z=18.0085.
	crossing(p,14.,6.8,18.07,19.31)
	paving.walk(17.4,19.06,17.8,19.70)
	paving.walk(19.06,29.8,17.8,19.18)
	paving.channel(19.06,29.8,-1)
	paving.inlet(24.65,-1)
	# A full-width dropped curb at the existing Mill zebra opposite church.
	paving.walk(29.8,32.2,17.8,19.18)
	paving.cut(29.8,32.2,-1)
	paving.walk(32.2,33.555,17.8,19.70)
	shop_return(paving)
	forecourt(paving)
	crossing(p,60.,6.,18.11,19.59)
	paving.walk(63.,65.35,17.8,19.70)
	# Two customer bays. Line the joint up with the divider at x=68.09.
	# The loading bays farther east keep their original full-depth apron.
	paving.june_drive(65.35,68.09,71.076,66.72,69.46)
	paving.walk(71.076,72.924,17.45,19.18)
	paving.cut(71.076,72.924,-1)
	p.frame=saved

static func crossing(p,x,width,north,south):
	var count=roundi(width/.85)
	for i in count:
		var center=x+((i+.5)/count-.5)*width
		p.box(center,-.006,(north+south)*.5,.34,.016,south-north,Paving.PAINT)

static func shop_return(paving):
	# Between the maple at (31,13) and Finch's west boundary. The rear
	# court walk of Town Hall runs north from z=-7.655, at y=-.027.
	# The open Town Hall door reaches x=33.03. A sheltered bypass
	# on the station side leaves a clear 1.52 m outside the swing.
	paving.walk(31.875,33.555,-7.655,-4.83,true)
	paving.walk(33.555,34.72,-16.51,-6.41,true)
	paving.slab(34.72,34.90,-16.51,-6.41,Paving.CURB,.057)
	for z in [-7.47,-9.49,-11.51,-13.53,-15.55]:
		paving.p.box(34.133,.007,z,.914,.008,.038,"b9ad94")
	paving.walk(31.875,33.555,-4.83,-3.15,true)
	paving.walk(31.875,33.555,-3.15,17.8,true)
	# Rise from the walk (+3 mm) to the shop stoop (+73.5 mm). Stop at
	# its west face, clear of the payphone, canopy pier and parking paint.
	var axes=Basis(Vector3(2.515,.0705,0.),Vector3.UP*.12,Vector3.BACK*1.68)
	paving.p.batch(Transform3D(axes,Vector3(34.8125,-.02175,-3.99)),Color("c9bda6"))

static func forecourt(paving):
	# Flush centre cut between the yellow rails and the two parking
	# stripes. Match the shop walk at +73.5 mm and the tar at -18 mm.
	var slope=Basis(Vector3.RIGHT*2.34,Vector3.UP*.12,Vector3(0.,-.0915,1.32))
	var concrete=Color("c8bda8")
	concrete.a=232./255.
	paving.p.batch(Transform3D(slope,Vector3(45.,-.03225,-2.27)),concrete)
	for side in [-1.,1.]:
		for i in 4:
			var mark=Basis(Vector3.RIGHT*.096,Vector3.UP*.008,Vector3(0.,-.0915*.185,.2442))
			var t=(i+.5)*.25
			paving.p.batch(Transform3D(mark,Vector3(45.+side*1.07,.072-.0915*t,-2.93+t*1.32)),Color("deb14c"))
		# Flank the pedestrian corridor with paint on the tar only.
		# Leave the centre and the cross-aisle by the pumps unmarked.
		for i in 6:
			paving.p.box(45.+side*.97,-.018,-1.21+i*.605,.11,.008,.688,"d3a345",side*.89)
	# Finch asphalt is at -.018, above the town's normal joint bedding.
	# Let that asphalt show between pours. Flare beside the two planters,
	# south of the STOP footing (z=17.8685) and the fill ports (18.409).
	for ends in [[33.555,38.215,17.8],[51.785,57.,18.08]]:
		var step=(ends[1]-ends[0])/3.
		for i in 3:
			var x=ends[0]+step*i
			paving.slab(x+.016,x+step-.016,ends[2],19.70,Paving.CONCRETE[i],.003)
	# The two bays stay open. A pair of cream margins and the darker
	# wheel paths carry the walk through the drive below the turn arrows.
	for z in [18.46,19.58]:
		paving.slab(38.215,51.785,z,z+.12,Paving.PAINT,.003)
	for side in [-1,1]:
		var lane=45.+side*3.31
		var left=38.215 if side<0 else 45.022
		var right=44.978 if side<0 else 51.785
		paving.slab(left,right,18.58,19.58,"afa899" if side<0 else "b7ae9b",.003)
		for wheel in [-1,1]:
			var x=lane+wheel*.775
			paving.p.box(x,.007,19.08+side*wheel*.064,.238,.014,.72,"9c9689" if side<0 else "a69d8c")

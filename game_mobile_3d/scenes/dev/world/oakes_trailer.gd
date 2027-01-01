extends RefCounted
## Single-axle market wagon. Deck top .85 m, customer aisle toward +Z.
const FRAME="49463e"
const RAIL="913e2e"
const CHROME="a8a99c"
const AXLE=-.184

static func build(k):
	var root=k.frame
	var boards=["a74433","b25038","a84b34","b96246","994330","b2553b","a94e34","b75b42"]
	for i in 8:
		k.box(0.,.816,(i-3.5)*.19,3.4,.068,.187,boards[i],k.WOOD,.005)
	k.box(AXLE,.332,0.,.11,.108,1.8,FRAME,k.METAL)
	for s in [-1.,1.]:
		k.box(0.,.685,s*.535,3.31,.194,.105,FRAME,k.METAL,.009)
		k.box(0.,.702,s*.712,3.4,.16,.096,RAIL,k.WOOD,.008)
		k.box(s*1.65,.702,0.,.1,.16,1.328,"9e4934",k.WOOD,.007)
		for x in [-1.61,1.61]:
			k.box(x,.703,s*.768,.111,.169,.022,"5d5548",k.METAL,.004)
			k.box(x,.716,s*.784,.032,.032,.014,CHROME,k.METAL)
		# Recessed rear brake lamps, amber side reflectors.
		k.box(-1.727,.688,s*.548,.056,.149,.204,FRAME,k.METAL,.013)
		k.box(-1.761,.691,s*.548,.022,.097,.162,"cd3325",k.PLASTIC,.008)
		k.box(1.42,.711,s*.769,.112,.064,.023,"ed962d",k.PLASTIC,.008)
		# Leaf springs and the pair of hangers above the axle.
		for x in [AXLE-.386,AXLE+.386]:
			k.box(x,.528,s*.535,.083,.212,.13,FRAME,k.METAL)
		k.box(AXLE,.414,s*.535,.89,.059,.121,"5c5447",k.METAL)
		k.box(AXLE,.38,s*.535,.49,.044,.126,FRAME,k.METAL)
		# Stepped tire silhouette. Inset the outer bands to avoid coplanar faces.
		k.box(AXLE,.332,s*.886,.282,.664,.212,k.INK,k.TAR)
		k.box(AXLE,.332,s*.886,.534,.534,.206,"262c2b",k.TAR)
		k.box(AXLE,.332,s*.886,.664,.282,.201,k.INK,k.TAR)
		k.box(AXLE,.332,s*.998,.354,.354,.026,"ddbc83",k.METAL,.013)
		k.box(AXLE,.332,s*1.016,.274,.274,.02,"ad865a",k.METAL,.009)
		k.box(AXLE,.332,s*1.037,.146,.146,.036,"eed5a4",k.METAL,.01)
		k.box(AXLE,.735,s*.906,.71,.058,.328,"b0543a",k.METAL,.009)
		for end in [-1.,1.]:
			k.frame=root*Transform3D(Basis(Vector3.BACK,-end*.69),Vector3(AXLE+end*.419,.676,s*.906))
			k.box(0.,0.,0.,.202,.057,.322,RAIL,k.METAL,.007)
		# Drawbar converges at the tongue just behind the ball socket.
		k.frame=root*Transform3D(Basis(Vector3.UP,s*.46),Vector3(2.043,.581,s*.25))
		k.box(0.,0.,0.,1.095,.119,.101,FRAME,k.METAL,.008)
		k.frame=root
		k.hit(AXLE,.377,s*.892,.777,.754,.328)
	k.box(2.54,.581,0.,.382,.133,.153,"6e726b",k.METAL,.01)
	k.box(2.744,.567,0.,.204,.112,.171,CHROME,k.METAL,.014)
	k.box(2.686,.658,0.,.057,.084,.07,FRAME,k.METAL)
	k.box(2.627,.711,0.,.189,.036,.077,CHROME,k.METAL,.006)
	# Crank jack stands on a salvaged wooden pad, carrying the tongue load.
	k.box(2.277,.034,0.,.376,.068,.311,"987244",k.WOOD,.008)
	k.box(2.277,.09,0.,.225,.045,.202,FRAME,k.METAL)
	k.box(2.277,.265,0.,.079,.323,.078,CHROME,k.METAL)
	k.box(2.277,.591,0.,.126,.46,.124,RAIL,k.METAL,.009)
	k.box(2.277,.586,0.,.142,.144,.367,FRAME,k.METAL,.008)
	k.box(2.277,.848,0.,.051,.069,.05,CHROME,k.METAL)
	k.box(2.277,.893,.095,.047,.039,.236,CHROME,k.METAL)
	k.box(2.277,.96,.195,.063,.135,.067,k.INK,k.TAR,.009)
	k.hit(0.,.683,0.,3.4,.334,1.52)
	k.hit(2.262,.49,0.,1.124,.487,.492)

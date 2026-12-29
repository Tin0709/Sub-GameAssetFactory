extends RefCounted
## A two-wheel picking cart. The deck is at Y .54, clear of the slats and corner straps.
static func build(k):
	var root=k.frame
	for i in 4:
		k.box((i-1.5)*.212,.511,0.,.209,.058,1.32,["ab794c","bf8a57","b88653","9d6943"][i],k.WOOD,.006)
	k.box(0.,.29,.144,1.12,.072,.072,"533c31",k.METAL)
	for s in [-1.,1.]:
		k.box(s*.294,.432,0.,.079,.1,1.31,"77452d",k.WOOD,.009)
		k.box(s*.294,.341,.144,.101,.131,.15,k.IRON,k.METAL,.008)
		# The rear stand holds the tray level while the fruit is loaded.
		k.box(s*.294,.202,-.535,.061,.384,.067,"714136",k.METAL)
		k.box(s*.294,.022,-.535,.119,.044,.117,k.IRON,k.METAL,.006)
		for j in 3:
			var shade=["9d4230","b55236","c26340"][j]
			k.box(s*.405,.585+.114*j,0.,.049,.09,1.32,shade,k.WOOD,.006)
			k.box(0.,.585+.114*j,s*.637,.762,.09,.044,shade,k.WOOD,.005)
		for end in [-1.,1.]:
			k.box(s*.443,.674,end*.573,.029,.379,.06,"4d4840",k.METAL,.005)
			for level in [.583,.811]:
				k.box(s*.461,level,end*.573,.014,.024,.024,"b6a48a",k.METAL)
		# Stepped rubber tread and a pressed steel rim with a contrasting dust cap.
		var x=s*.518
		k.box(x,.29,.144,.106,.58,.236,k.INK,k.TAR)
		k.box(x,.29,.144,.104,.468,.464,k.INK,k.TAR)
		k.box(x,.29,.144,.102,.236,.58,k.INK,k.TAR)
		k.box(s*.574,.29,.144,.02,.306,.306,"c4a679",k.METAL,.008)
		k.box(s*.589,.29,.144,.019,.222,.222,"934532",k.METAL,.006)
		k.box(s*.601,.29,.144,.018,.092,.092,k.IRON,k.METAL,.005)
		k.frame=root*Transform3D(Basis(Vector3.RIGHT,.225),Vector3(s*.294,.43,-.584))
		k.box(0.,0.,-.446,.064,.073,.926,"9e6840",k.WOOD,.01)
		k.box(0.,0.,-.807,.076,.085,.212,"4c3a2d",k.TAR,.014)
		k.frame=root
	k.box(0.,.152,-.535,.58,.047,.044,"875344",k.METAL)
	k.hit(0.,.509,0.,.866,.706,1.32)
	k.hit(0.,.29,.144,1.15,.58,.473)
	k.hit(0.,.538,-1.048,.646,.215,.778)

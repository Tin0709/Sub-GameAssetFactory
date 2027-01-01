extends RefCounted
## Oakes wheat field. Local +Z looks out over the cart track.
const DENIM="364e6a"
const FADED="506d88"
const HEM="263d54"
const TWINE="ae8143"
const STRAW="e0b558"
const RED="b6452e"
const SEAM="443428"

static func build(k):
	var root=k.frame
	k.box(0.,.78,-.07,.124,1.92,.117,"765035",k.WOOD,.009,0.,true)
	k.hit(0.,.86,-.07,.16,1.76,.16)
	k.box(0.,1.39,-.03,1.98,.084,.082,"976542",k.WOOD,.006)
	# The shirt hangs from the rail. A flour sack patch covers the worn seam.
	k.box(0.,1.17,0.,.456,.567,.304,DENIM,k.CLOTH,.025)
	k.box(0.,1.433,0.,.535,.175,.319,FADED,k.CLOTH,.021)
	k.box(.011,.885,.009,.486,.099,.332,HEM,k.CLOTH,.013)
	k.box(-.119,.984,.158,.153,.169,.019,"998267",k.CLOTH)
	for side in [-1.,1.]:
		k.box(-.119+.051*side,.99,.17,.012,.124,.008,"cfb689",k.CLOTH)
	k.box(.127,1.264,.161,.132,.136,.026,FADED,k.CLOTH)
	k.box(.127,1.313,.18,.146,.044,.018,HEM,k.CLOTH)
	k.box(.008,1.115,.157,.035,.455,.022,HEM,k.CLOTH)
	for y in [.965,1.107,1.249]:
		k.box(.008,y,.172,.023,.023,.014,"c9ac73",k.METAL)
	for side in [-1.,1.]:
		k.box(.38*side,1.383,-.012,.284,.234,.253,DENIM,k.CLOTH,.02)
		k.box(.634*side,1.376,-.022,.25,.181,.211,FADED,k.CLOTH,.015)
		k.box(.742*side,1.379,-.021,.066,.191,.218,TWINE,k.CLOTH)
		k.box(.747*side,1.267,.059,.031,.09,.04,TWINE,k.CLOTH)
		k.box(.799*side,1.377,-.021,.064,.176,.19,HEM,k.CLOTH)
		k.box(.881*side,1.406,.04,.157,.081,.045,STRAW,k.WOOD)
		k.box(.909*side,1.36,-.078,.184,.043,.055,"c49846",k.WOOD)
		k.box(.864*side,1.332,.021,.109,.046,.061,"efcf74",k.WOOD)
		# Tufts emerging below the gathered hem.
		k.box(.105*side,.8,.027,.121,.156,.161,TWINE,k.WOOD,0.,0.,true)
		k.box(.127*side,.775,.113,.049,.17,.03,STRAW,k.WOOD,0.,0.,true)
	# Red cotton tied on the left, with a loose tail visible from the rear.
	k.box(0.,1.526,.01,.374,.124,.359,RED,k.CLOTH,.015)
	k.box(.013,1.457,.189,.254,.092,.04,"983226",k.CLOTH)
	k.box(.035,1.394,.19,.128,.057,.036,RED,k.CLOTH)
	k.box(-.202,1.546,-.091,.108,.105,.118,"913124",k.CLOTH,.012)
	k.box(-.296,1.572,-.124,.155,.077,.078,RED,k.CLOTH)
	k.box(-.387,1.601,-.127,.068,.057,.069,"d05230",k.CLOTH)
	# Sack face with mismatched button eyes and a short stitched smile.
	k.box(0.,1.761,.014,.363,.38,.327,"d3ab70",k.CLOTH,.027)
	for side in [-1.,1.]:
		k.box(.083*side,1.782,.183,.044,.05,.021,SEAM,k.CLOTH)
		k.box(.072*side,1.677,.182,.023,.027,.017,SEAM,k.CLOTH)
	k.box(.008,1.731,.194,.048,.049,.049,"ac6632",k.CLOTH)
	k.box(0.,1.658,.182,.129,.016,.016,SEAM,k.CLOTH)
	k.box(.089,1.79,.195,.012,.012,.008,"ae9460",k.CLOTH)
	# A crooked brim and a sun-bleached crown.
	k.frame=root*Transform3D(Basis(Vector3.FORWARD,.095),Vector3(0.,1.921,.008))
	k.box(0.,0.,0.,.704,.063,.51,STRAW,k.WOOD,.011)
	for side in [-1.,1.]:
		k.box(0.,-.008,.281*side,.51,.051,.06,"c89b4c",k.WOOD)
	k.box(0.,.114,0.,.403,.179,.384,"d4a552",k.WOOD,.018)
	k.box(0.,.217,0.,.341,.053,.319,"ebc36e",k.WOOD,.01)
	k.box(0.,.076,0.,.421,.069,.398,"814427",k.CLOTH,.007)
	k.frame=root

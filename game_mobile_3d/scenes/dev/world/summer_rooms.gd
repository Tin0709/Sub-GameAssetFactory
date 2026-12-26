extends RefCounted
## Oakes family enclosed the western end of the porch. Their front door
## still opens directly to the original walk, beside a wide cased return.
const ROOM=Rect2(-7.76,4.72,6.2,4.4)
const Joinery=preload("joinery.gd")

static func sash(k,span,n):
	k.base(0,.382,0,span,.724,.185,k.paint,k.WOOD)
	k.box(0,.772,0,span,.114,.235,k.trim,k.WOOD,.009)
	k.box(0,2.823,0,span,.297,.207,k.trim,k.WOOD,.01)
	k.box(0,2.211,0,span,.101,.142,k.trim,k.WOOD,.009)
	k.hit(0,1.733,0,span,1.942,.148)
	var pitch=span/n
	for i in n:
		k.pane((i+.5-n*.5)*pitch,1.749,0,pitch-.044,1.876)
		if i>0:k.box((i-n*.5)*pitch,1.731,0,.107,1.881,.159,k.trim,k.WOOD,.008)

static func glaze(k):
	k.glazed_return=ROOM
	k.zone(-4.66,6.92,6.2,4.4,"Hiên kính")
	k.at(-4.66,0,6.92)
	k.layer="outside"
	k.box(0,-.062,0,6.18,.168,4.4,k.HONEY,k.WOOD,.01)
	k.layer="roof"
	k.box(0,3.016,0,6.2,.101,4.4,k.trim,k.WOOD,.01)
	k.gable(-4.66,6.89,2.58,3.42,3.17,1.76,k.spec[12],9,0.,90.)
	k.at(-4.66,0,9.421)
	k.box(0,3.55,0,1.262,.845,.148,k.trim,k.WOOD,.011)
	for j in 5:k.box(0,3.261+.14*j,.086,1.052,.093,.096,k.accent,k.WOOD,.007)
	k.layer="walls"
	for x in [-7.625,-1.696]:
		k.at(x,0,8.985)
		k.base(0,1.484,0,.27,2.968,.27,k.accent,k.WOOD)
	k.at(-4.66,0,8.985)
	sash(k,5.66,5)
	k.at(-7.625,0,6.846,-90.)
	sash(k,4.008,4)
	k.at(-1.696,0,7.96,90.)
	sash(k,1.78,2)
	k.base(1.004,1.475,0,.214,2.95,.242,k.accent,k.WOOD)
	k.box(2.13,2.69,0,2.04,.551,.198,k.paint,k.WOOD,.011)
	k.at(0,0,0)

static func tea(k):
	k.furnishing_slot="sunroom"
	k.at(-5.47,.009,6.96)
	k.quilt(0,0,3.16,2.46,k.MOSS,k.LINEN)
	k.at(-6.98,.009,6.9,90.)
	k.sofa(k.LINEN,2)
	k.at(-5.61,.009,6.94,90.)
	k.table(1.27,.72,.474)
	k.mug(.273,.475,.072,k.WINE)
	k.furnishing_slot="sunroom_armchair"
	k.at(-3.98,.009,7.7,-126.)
	k.sofa(k.MOSS,1)

static func canopy(k):
	if k.address=="Oak-5":
		k.gable(-.31,6.31,1.73,1.994,3.251,1.27,k.spec[12],6,0.,90.)
		k.at(-.31,0,7.994)
		k.box(0,3.146,0,3.524,.181,.173,k.trim,k.WOOD,.011)
		for side in [-1,1]:Joinery.beam(k,0,4.16,1.44*side,3.157,.049,.134,k.trim)
		k.box(0,3.644,.064,.187,1.026,.193,k.trim,k.WOOD,.011)
	elif k.address=="Elm-5":
		# Raised half-hip above the screened end. The ridge runs
		# along the street and terminates inside the top course.
		k.layer="roof"
		k.at(-3.942,0,6.61)
		for i in 6:
			var width=6.31-.64*i
			var run=3.76-.562*i
			var y=3.013+i*.214
			k.box(0,y,0,width,.221,run,k.spec[12],k.TAR,.011)
			k.box(0,y-.073,run*.5,width+.016,.077,.083,"825e53",k.TAR,.007)
		k.box(0,4.241,0,2.808,.182,.362,k.accent,k.TAR,.011)
		k.box(0,2.818,1.761,6.286,.211,.201,k.trim,k.WOOD,.014)
		for s in [-1,1]:k.box(s*3.04,2.821,0,.162,.188,3.423,k.trim,k.WOOD,.013)
	k.at(0,0,0)

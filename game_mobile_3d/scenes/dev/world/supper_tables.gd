extends RefCounted
## Camp Hemlock, six campers to a trestle. The cabin colours correspond
## to the four locker groups in Laurel. Local +Z runs along the planks.
const SOURCE="../../world/supper_tables.gd::"
const GROUPS=["birch","fox","heron","bee"]
const ENAMEL=["52796e","aa5440","4f7492","c48b37"]
const OAK=["b58050","ac7244","bc8959","a66b40"]
const BEAM="805031"
const PEWTER="aab0a9"
const TOP=.806
const SEAT=.482
const ROOM="Nhà ăn trại"

static func furnish(b):
	var save=b.frame
	var section=b.layer
	var slot=b.furnishing_slot
	b.layer="decor"
	for i in 4:
		b.at(-3.96 if i%2==0 else 3.96,0.,-.66 if i<2 else 3.04)
		b.furnishing_slot="supper_"+GROUPS[i]
		trestle(b,i)
		service(b,i)
	b.frame=save
	b.layer=section
	b.furnishing_slot=slot

static func trestle(b,i):
	b.tag_item("hemlock_trestle","Bàn dài và hai ghế băng","living",b.furnishing_slot,GROUPS[i],SOURCE+"trestle",ROOM)
	b.hit(0,TOP*.5,0,1.164,TOP,2.646)
	var root=b.frame
	for side in [-1,1]:
		var x=.988*side
		b.hit(x,SEAT*.5,0,.448,SEAT,2.61)
		b.box(x,.347,0,.137,.11,2.298,BEAM,b.WOOD,.01)
		for strip in [-1,1]:
			b.box(x+strip*.103,.436,0,.198,.092,2.596,OAK[(i+strip+1)%4],b.WOOD,.029)
		for end in [-1,1]:
			b.box(x,.481,.901*end,.033,.008,.039,"544938",b.METAL)
	for end in [-1,1]:
		var z=.901*end
		b.box(0,.321,z,2.348,.131,.165,BEAM,b.WOOD,.014)
		b.box(0,.655,z,1.076,.139,.163,b.CEDAR,b.WOOD,.012)
		for side in [-1,1]:
			# Both legs splay out under the bench, tied by the through beam.
			b.frame=root.translated_local(Vector3(side*.574,.354,z)).rotated_local(Vector3.BACK,side*.561)
			b.box(0,0,0,.138,.803,.156,b.WALNUT,b.WOOD,.012,0.,true)
			b.frame=root
			b.box(side*.585,.322,z+end*.086,.062,.062,.025,PEWTER,b.METAL,.006)
	b.box(0,.338,0,.127,.159,2.127,b.WALNUT,b.WOOD,.013)
	for j in 4:
		b.box((j-1.5)*.288,TOP-.052,0,.281,.104,2.638,OAK[(j+i)%4],b.WOOD,.029)
	# Pigmented end cleats identify the assigned cabin even after cleanup.
	for s in [-1,1]:
		b.box(0,.676,s*1.25,1.094,.082,.11,ENAMEL[i],b.WOOD,.009)
	b.end_item()

static func service(b,i):
	b.tag_item("hemlock_enamel","Bộ bát đĩa tráng men","kitchen",b.furnishing_slot,GROUPS[i],SOURCE+"service",ROOM)
	var root=b.frame
	# Mirror complete settings rather than the mug alone so that the
	# handle, utensil and napkin stay on the camper's right.
	for side in [-1,1]:
		b.frame=root.rotated_local(Vector3.UP,PI if side<0 else 0.)
		for j in 3:
			var z=(j-1)*.816+.016*((i+j)%3-1)
			var tone=ENAMEL[i] if (i+j+side+2)%3 else b.MILK
			b.sculpt(b.Form.PLATE,.341,TOP+.028,z,.331,.056,.331,b.MILK,b.print_face(36,b.CHINA,b.Faces.COVER))
			b.box(.341,TOP+.007,z-.242,.246,.014,.116,tone,b.CLOTH,.004)
			b.box(.365,TOP+.021,z-.244,.157,.014,.023,PEWTER,b.METAL)
			b.box(.262,TOP+.025,z-.244,.062,.022,.047,PEWTER,b.METAL,.007)
			b.cup(.209,TOP,z+.211,.135,.134,tone)
	b.frame=root
	b.end_item()
	b.tag_item("hemlock_mess","Đồ dùng chung bàn ăn","kitchen",b.furnishing_slot,GROUPS[i],SOURCE+"mess",ROOM)
	# Leave the front row partly cleared. Keep the shared service in the
	# narrow middle strip so that no dish crosses a place setting.
	if i<2:
		b.box(0,TOP+.117,-.398,.231,.234,.222,ENAMEL[i],b.METAL,.035)
		b.box(0,TOP+.251,-.398,.239,.036,.229,b.MILK,b.METAL,.009)
		b.box(0,TOP+.29,-.398,.075,.048,.073,b.IRON,b.PLASTIC,.008)
		b.box(0,TOP+.181,-.537,.051,.052,.091,PEWTER,b.METAL)
		b.box(0,TOP+.123,-.58,.049,.148,.045,PEWTER,b.METAL)
	else:
		for j in (2 if i==2 else 3):
			b.box(0,TOP+.024+j*.046,-.394,.209,.048,.294,b.LINEN if j%2==0 else ENAMEL[i],b.CLOTH,.013)
	b.box(0,TOP+.021,.401,.186,.042,.281,BEAM,b.WOOD,.007)
	for s in [-1,1]:
		b.box(0,TOP+.104,.401+.063*s,.094,.128,.098,b.MILK if s<0 else "895b43",b.CHINA,.018)
		b.box(0,TOP+.178,.401+.063*s,.096,.028,.098,PEWTER,b.METAL,.005)
	b.end_item()

# Called from age_lot, before the shell is committed. A deferred furniture
# build must never create another story group over the existing one.
static func after(b):
	var save=b.frame
	var section=b.layer
	b.layer="story"
	# Field aid box left at the end of the bench, paper roll call slipped
	# underneath. Keep the transit aisles and all dining settings unchanged.
	b.at(-2.971,SEAT,.082)
	b.tag_item("hemlock_relief","Hộp sơ cứu bỏ lại","utility","supper_birch","aid",SOURCE+"after",ROOM)
	b.box(0,.116,0,.317,.232,.465,"667659",b.METAL,.028)
	b.box(0,.245,0,.328,.052,.477,"475941",b.METAL,.012)
	b.box(0,.274,0,.196,.011,.191,b.MILK,b.CLOTH)
	b.box(0,.282,0,.047,.008,.149,b.WINE,b.CLOTH)
	for s in [-1,1]:
		b.box(.049*s,.282,0,.051,.008,.047,b.WINE,b.CLOTH)
		b.box(.165,.189,.134*s,.026,.106,.054,PEWTER,b.METAL)
	b.end_item()
	b.at(-3.216,.001,.487,-16.)
	b.tag_item("hemlock_rollcall","Phiếu điểm danh thất lạc","decor","supper_birch","paper",SOURCE+"after",ROOM)
	b.box(0,.006,0,.236,.012,.301,b.LINEN,b.CLOTH)
	for j in 5:
		b.box(.019,.014,-.083+j*.043,.121,.006,.012,b.IRON,b.CLOTH)
		if j<3:b.box(-.078,.014,-.083+j*.043,.021,.006,.018,b.WINE,b.CLOTH)
	b.end_item()
	b.frame=save
	b.layer=section

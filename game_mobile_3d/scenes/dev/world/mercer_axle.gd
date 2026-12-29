extends RefCounted

const RED := "85372c"
const SHADE := "512923"
const IRON := "443f39"

static func build(b) -> void:
	var root:Transform3D=b.frame
	for side in [-1,1]:
		b.box(.58*side,.852,0,.154,.176,3.84,RED,b.METAL)
		b.box(.58*side,.782,0,.181,.034,3.82,SHADE,b.METAL)
	for z in [-1.23,1.23]:
		b.box(0,.45,z,1.96,.153,.166,IRON,b.METAL)
		b.box(0,.68,z,1.457,.17,.223,RED,b.METAL)
		for side in [-1,1]:
			b.box(.58*side,.558,z,.172,.112,.331,SHADE,b.METAL)
			b.frame=root.translated_local(Vector3(.97*side,.45,z))
			wheel(b,side)
			b.frame=root
		b.hit(0,.45,z,2.24,.9,.81)
	b.hit(0,.853,0,1.37,.174,3.84)

	# Two drawbars meet at a pinned clevis, with a jack under the coupling.
	for side in [-1,1]:
		b.frame=root.translated_local(Vector3(.29*side,.534,2.215)).rotated_local(Vector3.UP,-side*atan2(.58,1.65))
		b.box(0,0,0,.094,.111,1.749,RED,b.METAL)
	b.frame=root
	b.box(0,.534,3.069,.18,.144,.318,SHADE,b.METAL)
	for y in [.479,.589]:b.box(0,y,3.351,.145,.036,.298,IRON,b.METAL)
	b.box(0,.541,3.411,.051,.217,.051,"928470",b.METAL)
	b.box(0,.667,3.411,.091,.035,.075,"bc9657",b.METAL)
	b.box(.127,.469,3.016,.08,.529,.089,RED,b.METAL)
	b.box(.127,.13,3.016,.059,.224,.06,"a69a83",b.METAL)
	b.box(.127,.019,3.016,.225,.038,.189,IRON,b.METAL)
	b.hit(0,.484,2.658,.435,.365,1.684)

static func wheel(b,side:int) -> void:
	# Five stepped tyre courses meet at their edges. The tread reaches y=0.
	b.box(0,0,0,.32,.36,.9,"27272a",b.TAR)
	for sign_y in [-1,1]:
		b.box(0,.255*sign_y,0,.308,.15,.758,"242428",b.TAR)
		b.box(0,.39*sign_y,0,.293,.12,.493,"28282a",b.TAR)
		b.box(.167*side,.175*sign_y,0,.036,.115,.314,"cebd93",b.METAL)
	b.box(.167*side,0,0,.036,.235,.454,"e0d1a9",b.METAL)
	b.box(.19*side,0,0,.025,.202,.205,"655541",b.METAL)
	b.box(.222*side,0,0,.069,.126,.126,RED,b.METAL)
	for i in 4:
		b.box(.194*side,.14*sin(i*PI*.5),.14*cos(i*PI*.5),.028,.035,.035,IRON,b.METAL)

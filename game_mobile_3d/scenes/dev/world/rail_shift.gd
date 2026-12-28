extends RefCounted
## Six-1, Cobb. The short return shared with the reading room keeps the
## west window and the path from the hall to the foot of the bed clear.
const Form=preload("../architecture/creek/profiles.gd")
const BRASS="d9a452"
const INDIGO="304960"

static func dress(b):
	var home=b.frame
	# 162 mm partition. Fit to the bedroom side, looking towards -Z.
	b.at(-3.071,0,b.split_z()-.081,180.)
	b.tag_item("rail_shift","Giá đồ ca trực đường sắt","bedroom","master","cobb","../../world/rail_shift.gd::dress","Phòng ngủ")
	b.part_name="Kệ gỗ và móc đồng"
	b.hit(0,1.419,.121,1.364,1.146,.242)
	b.box(0,1.832,.04,1.361,.208,.082,b.WALNUT,b.WOOD,.03)
	b.box(0,1.963,.136,1.427,.075,.274,b.HONEY,b.WOOD,.03)
	for s in [-1.,1.]:
		b.box(s*.613,1.845,.116,.071,.166,.154,b.CEDAR,b.WOOD)
		b.box(s*.613,1.828,.197,.029,.029,.016,b.IRON,b.METAL)
	for x in [-.392,.184]:
		b.box(x,1.823,.082,.088,.132,.031,b.CORD,b.METAL)
		b.box(x,1.791 if x<0 else 1.804,.151,.039,.043,.132,BRASS,b.METAL)
		b.box(x,1.824,.216,.051,.076,.042,BRASS,b.METAL)
	b.part_name="Áo khoác denim"
	# The loop spans the V of the printed collar and rests on the peg.
	b.sculpt(Form.HANDLE,.184,1.8,.139,.161,.153,.035,INDIGO,b.CLOTH)
	b.sculpt(Form.COAT,.184,1.283,.115,.697,.965,.135,b.DENIM,b.print_face(95,b.CLOTH,b.Faces.PAIR))
	b.part_name="Mũ công nhân đường sắt"
	b.sculpt(Form.CAP,.209,2.076,.126,.245,.154,.208,INDIGO,b.CLOTH)
	b.box(.209,2.019,.232,.197,.029,.125,b.INK,b.CLOTH)
	b.box(.209,2.061,.229,.118,.014,.012,BRASS,b.METAL)
	b.box(.209,2.065,.236,.04,.038,.015,BRASS,b.METAL)
	b.part_name="Đèn tín hiệu cầm tay"
	# Unlit signal lantern. The bail's inner lip is at the peg height.
	var x0=-.392
	b.sculpt(Form.HANDLE,x0,1.769,.152,.235,.303,.032,b.IRON,b.METAL)
	b.sculpt(Form.CAP,x0,1.582,.152,.271,.115,.232,b.IRON,b.METAL)
	b.sculpt(Form.ROLL,x0,1.526,.152,.275,.037,.236,b.INK,b.METAL)
	b.sculpt(Form.ROLL,x0,1.431,.152,.18,.188,.169,"af3c2b",b.GLAZE)
	b.sculpt(Form.ROLL,x0,1.456,.152,.193,.047,.18,"d15a34",b.GLAZE)
	b.sculpt(Form.ROLL,x0,1.328,.152,.266,.053,.229,b.IRON,b.METAL)
	b.sculpt(Form.ROLL,x0,1.286,.152,.233,.064,.202,b.INK,b.METAL)
	for side in [-1.,1.]:
		b.box(x0+side*.111,1.43,.152,.028,.181,.037,b.IRON,b.METAL)
	b.end_item()
	b.frame=home

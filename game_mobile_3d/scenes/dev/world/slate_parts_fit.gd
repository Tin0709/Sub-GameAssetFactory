extends RefCounted
## Slate Run Stone • west rack for drive parts, east bench for fitting.
## The clear strip down the middle takes a pickup even with stock staged.
const SOURCE="../../world/slate_parts_fit.gd::"
const IRON="43494a"
const OIL="292e2e"
const OXIDE="924e31"
const GREEN="4d6a62"
const PAINT="c7923e"
const ZINC="acada2"
const INK="313737"
const WEST="Kho phụ tùng"
const EAST="Bàn nguội"

static func furnish(b):
	var old=b.frame
	var previous=b.furnishing_slot
	var section=b.layer
	b.layer="decor"
	b.at(-4.191,0,-3.064)
	rack(b)
	b.at(-5.673,0,-.574,90.)
	hoses(b)
	b.at(-3.488,0,1.015)
	idlers(b)
	b.furnishing_slot="slate_bench"
	b.at(5.354,0,.04,-90.)
	b.table(3.273,1.043,.916)
	b.at(5.021,.916,.942,-90.)
	vise(b)
	b.at(5.46,.916,-.522,-90.)
	gauges(b)
	b.at(4.397,0,-3.041)
	cart(b)
	if "bare_press" not in OS.get_cmdline_user_args():
		b.at(2.816,0,-3.069,-55.)
		press(b)
	b.frame=old
	b.layer=section
	b.furnishing_slot=previous

# Flat facets remain legible on a dark belt or a bright machined rim.
static func hoop(b,x,y,z,r,t,d,finish,material):
	var saved=b.frame
	var center=saved.translated_local(Vector3(x,y,z))
	var span=2.*(r+t*.5)*tan(PI/8.)
	for i in 8:
		b.frame=center.rotated_local(Vector3.BACK,i*PI*.25)
		b.box(0,r,0,span,t,d+.003*(i%2),finish,material)
	b.frame=saved

static func rack(b):
	b.tag_item("slate_journal_rack","Kệ gối đỡ trục","utility","bearing_wall","twin",SOURCE+"rack",WEST)
	b.hit(0,.824,0,3.123,1.648,.861)
	for x in [-1.476,0.,1.476]:
		for z in [-.367,.367]:
			b.box(x,.823,z,.083,1.636,.09,GREEN,b.METAL,.012)
			b.box(x,.041,z,.162,.082,.167,IRON,b.METAL,.009)
	for y in [.166,.89,1.59]:
		b.box(0,y,0,3.109,.098,.819,"745638",b.WOOD,.031)
		b.box(0,y,.419,3.124,.092,.028,PAINT,b.METAL)
		for x in [-.73,.73]:b.box(x,y,.438,.28,.064,.013,b.LINEN,b.CLOTH)
	# Split pillow blocks, foot flanges and empty shaft bores.
	for i in 4:
		var x=[-1.064,-.413,.413,1.064][i]
		var shell=GREEN if i<2 else OXIDE
		b.box(x,1.003,0,.61,.128,.451,shell,b.METAL,.028)
		b.box(x,1.093,0,.407,.106,.309,shell,b.METAL)
		hoop(b,x,1.287,.008,.183,.086,.314,shell,b.METAL)
		hoop(b,x,1.287,.178,.151,.039,.041,ZINC,b.METAL)
		for s in [-1,1]:b.box(x+s*.259,1.09,.063,.064,.052,.095,IRON,b.METAL)
	for i in 3:
		var x=[-1.023,-.411,.732][i]
		var width=.536 if i<2 else 1.175
		b.box(x,.431,0,width,.433,.591,"a88356",b.PACK,.012)
		b.box(x,.643,0,width+.031,.066,.609,"c59e6c",b.PACK,.009)
		b.box(x,.463,.301,.277,.162,.016,b.LINEN,b.CLOTH)
		b.box(x,.488,.314,.203,.033,.012,OXIDE,b.CLOTH)
		b.box(x,.421,.314,.109,.017,.012,IRON,b.CLOTH)
	b.end_item()

static func hoses(b):
	b.tag_item("slate_pressure_hose","Giá ống thủy lực","utility","hose_reel","pressure",SOURCE+"hoses",WEST)
	b.hit(0,.762,.019,1.966,1.542,.593)
	for s in [-1,1]:
		b.box(s*.894,.058,0,.166,.116,.618,IRON,b.METAL,.009)
		b.box(s*.894,.797,-.179,.09,1.527,.103,GREEN,b.METAL)
	b.box(0,1.499,-.174,1.953,.134,.137,PAINT,b.METAL,.028)
	b.box(0,.273,-.179,1.857,.115,.117,GREEN,b.METAL)
	for s in [-1,1]:
		var x=s*.432
		b.box(x,1.31,.012,.111,.138,.493,IRON,b.METAL)
		b.box(x,1.407,-.175,.122,.165,.114,IRON,b.METAL)
		for j in 2:hoop(b,x,1.018,.039+j*.102,.318,.092,.093,OIL if j==0 else "41413a",b.PLASTIC)
		b.box(x+.32,.828,.144,.094,.464,.098,OIL,b.PLASTIC)
		b.box(x+.32,.559,.144,.125,.159,.118,"b39260",b.METAL,.015)
		b.box(x+.32,.459,.144,.076,.065,.075,ZINC,b.METAL)
		b.box(x-.319,1.021,.095,.108,.127,.221,OXIDE,b.CLOTH)
	b.end_item()

static func idlers(b):
	b.tag_item("slate_idlers","Pallet con lăn băng tải","utility","roller_skid","three",SOURCE+"idlers",WEST)
	b.hit(0,.346,0,2.087,.692,1.234)
	for x in [-.867,0.,.867]:b.box(x,.077,0,.159,.154,1.211,b.WALNUT,b.WOOD,.014)
	for j in 5:b.box(0,.204,(j-2)*.248,2.073,.103,.217,b.OAK,b.WOOD,.012)
	var origin=b.frame
	for i in 3:
		var z=(i-1)*.39
		for side in [-1,1]:
			b.box(side*.574,.292,z,.147,.075,.356,"85613d",b.WOOD)
		b.frame=origin.rotated_local(Vector3.UP,PI*.5)
		b.box(-z,.478,0,.121,.119,1.99,"8f8a75",b.METAL)
		hoop(b,-z,.478,0,.127,.075,1.603,[IRON,OXIDE,GREEN][i],b.METAL)
		for side in [-1,1]:
			b.box(-z,.478,side*.803,.223,.223,.034,INK,b.METAL,.01)
			b.box(-z,.478,side*.852,.149,.151,.077,ZINC,b.METAL,.011)
		b.frame=origin
	b.end_item()

static func vise(b):
	b.tag_item("slate_bench_vise","Ê tô chân xoay","utility","iron_jaws","cast",SOURCE+"vise",EAST)
	b.box(0,.039,-.076,.462,.078,.423,INK,b.METAL,.013)
	b.box(0,.121,-.109,.294,.133,.317,GREEN,b.METAL,.029)
	b.box(0,.183,.067,.214,.126,.683,IRON,b.METAL,.022)
	b.box(0,.27,-.129,.314,.216,.24,GREEN,b.METAL,.032)
	b.box(0,.27,.274,.313,.212,.172,GREEN,b.METAL,.03)
	for z in [-.009,.19]:
		b.box(0,.389,z,.386,.091,.082,ZINC,b.METAL,.013)
	b.box(0,.181,.438,.147,.147,.115,GREEN,b.METAL,.029)
	var saved=b.frame
	b.frame=saved.translated_local(Vector3(0,.181,.454)).rotated_local(Vector3.BACK,-.598)
	b.box(.029,0,0,.623,.037,.037,ZINC,b.METAL,.006)
	for x in [-.283,.339]:b.box(x,0,0,.066,.078,.074,IRON,b.METAL,.011)
	b.frame=saved
	b.end_item()

static func gauges(b):
	b.tag_item("slate_mechanic_tray","Khay dụng cụ và bình dầu","utility","bench_tools","red",SOURCE+"gauges",EAST)
	b.box(0,.028,0,.843,.056,.485,OXIDE,b.METAL,.011)
	for s in [-1,1]:
		b.box(0,.092,s*.223,.843,.113,.039,OXIDE,b.METAL)
		b.box(s*.403,.092,0,.037,.113,.408,OXIDE,b.METAL)
		b.box(s*.358,.22,0,.056,.379,.048,INK,b.METAL)
	b.box(0,.386,0,.749,.061,.051,IRON,b.METAL)
	b.box(0,.386,0,.312,.084,.077,b.CEDAR,b.WOOD,.011)
	for i in 4:
		b.box(-.213+i*.133,.134,-.111,.091,.158,.093,ZINC,b.METAL)
		b.box(-.213+i*.133,.212,-.111,.054,.009,.055,INK,b.METAL)
	b.box(.016,.107,.095,.578,.087,.061,PAINT,b.WOOD,.01)
	b.box(-.211,.127,.097,.112,.12,.19,IRON,b.METAL,.018)
	b.box(-.657,.112,.053,.244,.223,.217,PAINT,b.METAL,.028)
	b.box(-.657,.247,.053,.154,.073,.152,OXIDE,b.METAL)
	b.box(-.657,.355,.053,.043,.176,.04,ZINC,b.METAL)
	b.end_item()

static func cart(b):
	b.tag_item("slate_service_trolley","Tủ dụng cụ bánh xe","utility","trolley","four",SOURCE+"cart",EAST)
	b.hit(0,.589,0,1.507,1.178,.735)
	for x in [-.503,.503]:
		for z in [-.244,.244]:
			b.box(x,.094,z,.176,.188,.106,INK,b.PLASTIC,.034)
			b.box(x,.194,z,.087,.092,.131,ZINC,b.METAL)
	b.box(0,.671,0,1.354,.897,.678,"743b2c",b.METAL,.033)
	for j in 4:
		b.box(0,.359+j*.214,.357,1.26,.186,.063,OXIDE,b.METAL,.011)
		b.box(0,.405+j*.214,.412,.873,.046,.058,ZINC,b.METAL,.005)
	b.box(0,1.138,0,1.406,.093,.714,INK,b.PLASTIC,.015)
	for z in [-.235,.235]:b.box(.758,1.021,z,.193,.054,.054,IRON,b.METAL)
	b.box(.848,1.021,0,.071,.071,.547,IRON,b.METAL,.007)
	b.end_item()

# Floor drill for the conveyor bearing straps. Front of the machine +Z.
static func press(b):
	b.tag_item("slate_column_drill","Máy khoan đứng","utility","column_drill","belt",SOURCE+"press",EAST)
	var origin=b.frame
	b.hit(0,.92,.024,.738,1.84,.983)
	# Foot casting, anchor bolts, column and rack.
	b.box(0,.029,.052,.652,.036,.889,"313b35",b.METAL)
	b.box(0,.092,.052,.64,.108,.887,GREEN,b.METAL,.035)
	b.box(0,.162,-.145,.334,.126,.319,IRON,b.METAL,.022)
	for side in [-1,1]:
		for end in [-1,1]:
			b.box(side*.254,.155,.052+.347*end,.053,.029,.06,ZINC,b.METAL)
		b.box(.129*side,.149,.254,.043,.009,.387,OIL,b.METAL)
	b.box(0,.898,-.145,.151,1.364,.15,"808889",b.METAL,.023)
	b.box(-.077,.815,-.146,.032,1.096,.041,IRON,b.METAL)
	# Adjustable collar, ribs under the slotted work surface.
	b.box(0,.756,-.145,.249,.197,.248,GREEN,b.METAL,.02)
	b.box(0,.769,.065,.153,.127,.361,GREEN,b.METAL,.011)
	b.box(0,.803,.302,.261,.085,.225,IRON,b.METAL)
	b.box(0,.879,.302,.603,.093,.485,"666e6a",b.METAL,.016)
	for x in [-.18,.18]:
		b.box(x,.927,.302,.032,.006,.441,INK,b.METAL)
		b.box(x+.02,.928,.427,.011,.007,.157,ZINC,b.METAL)
		b.box(x-.02,.928,.177,.011,.007,.078,ZINC,b.METAL)
	# A replacement strap under the spindle with a punched eye at one end.
	b.surround(0,.9485,.294,.421,.046,.114,OXIDE,b.METAL,-.146,.294,.054,.056)
	b.box(.102,.984,.294,.047,.025,.17,IRON,b.METAL)
	b.box(.102,.993,.206,.033,.078,.038,ZINC,b.METAL)
	b.box(.102,.906,.146,.037,.041,.168,IRON,b.METAL)
	# Rear motor, spindle head and ochre sheet-metal belt guard.
	b.box(0,1.51,.068,.352,.319,.679,GREEN,b.METAL,.039)
	b.box(0,1.49,-.346,.274,.326,.207,IRON,b.METAL,.026)
	for j in 4:b.box(0,1.393+j*.061,-.35,.301,.029,.23,INK,b.METAL)
	b.box(0,1.69,.01,.458,.077,.973,INK,b.METAL,.015)
	b.box(0,1.804,.01,.469,.178,.994,PAINT,b.METAL,.037)
	b.box(0,1.773,.508,.214,.061,.009,INK,b.METAL)
	b.box(0,1.773,.516,.134,.018,.011,b.LINEN,b.METAL)
	b.box(0,1.32,.294,.19,.144,.183,ZINC,b.METAL,.023)
	b.box(0,1.212,.294,.146,.113,.139,INK,b.METAL,.018)
	b.box(0,1.151,.294,.096,.047,.095,IRON,b.METAL)
	b.box(0,1.088,.294,.035,.09,.035,"3d4a51",b.METAL)
	b.box(0,1.032,.294,.022,.025,.022,"394149",b.METAL)
	for side in [-1,1]:
		for i in 3:b.box(.236*side,1.794,-.357+i*.056,.008,.073,.024,"7b522e",b.METAL)
	# Stop button and three manual feed levers. Preserve their silhouette
	# from the central lane as well as the service door.
	b.box(-.079,1.507,.414,.131,.181,.05,INK,b.METAL,.012)
	b.box(-.079,1.531,.452,.083,.077,.039,"c24c2f",b.METAL)
	b.box(-.079,1.449,.447,.071,.035,.029,ZINC,b.METAL)
	b.box(.241,1.493,.185,.174,.135,.139,IRON,b.METAL,.016)
	var hub=origin.translated_local(Vector3(.308,1.493,.185))
	for i in 3:
		b.frame=hub.rotated_local(Vector3.RIGHT,.94+i*TAU/3.)
		b.box(0,.138,0,.03,.278,.03,ZINC,b.METAL)
		b.box(0,.298,0,.071,.104,.07,"713b26",b.WOOD,.026)
	b.frame=origin
	b.end_item()

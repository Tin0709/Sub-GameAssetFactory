extends RefCounted
## Local axes follow the top of the 1193 x 639 mm lounge table.
## Standalone arrangements so old mug and table feedback stays attached.
const SOURCE="../../world/parlour.gd::"
const EVENING={"Mill-1":0,"Oak-2":1,"Six-2":2,"Laurel-0":3}
const RENTALS={"Mill-2":0,"Elm-2":1,"Park-1":2,"Six-1":3,"Ridge-6":4}
const PATCHES={"Mill-0":"a84736","Laurel-2":"5b758e","Elm-7":"5d8057"}
const Form=preload("../architecture/creek/profiles.gd")

# A left-handed seat rotates the whole place setting, not the table.
# X and Z are cup coordinates before rotation. The clear rim stays on the wood.
const SEATS={
	"Mill-1":[false,.317,.036],"Oak-2":[true,.223,-.071],
	"Six-2":[true,.313,.139],"Laurel-0":[false,.276,-.136],
	"Mill-2":[true,.257,.123],"Elm-2":[false,.263,-.114],
	"Park-1":[true,.326,.004],"Six-1":[false,.296,.133],"Ridge-6":[false,.182,-.124],
	"Mill-0":[false,.248,.025],"Laurel-2":[true,.189,-.121],"Elm-7":[false,.289,.148]}

static func table(k):
	k.table(1.193,.639,.474)
	var id=k.address
	if id not in SEATS or "empty_tray" in OS.get_cmdline_user_args():
		k.mug(.171,.475,0,k.LINEN)
		return
	var original=k.frame
	var seat=SEATS[id]
	if seat[0]:k.frame=original.rotated_local(Vector3.UP,PI)
	var base=k.frame
	k.mug(seat[1],.474,seat[2],k.LINEN)
	if id in EVENING:
		var move=EVENING[id]
		k.frame=base.translated_local(Vector3(-.205,.474,0)).rotated_local(Vector3.UP,[.038,-.11,.107,-.06][move])
		draughts(k,move)
	elif id in RENTALS:
		var rental=RENTALS[id]
		k.frame=base.translated_local(Vector3(-.204,.474,.01)).rotated_local(Vector3.UP,[.14,-.09,.23,-.175,.04][rental])
		video(k,rental)
	elif id in PATCHES:
		k.frame=base.translated_local(Vector3(-.171,.474,.01)).rotated_local(Vector3.UP,.156 if id=="Elm-7" else -.096)
		mending(k,PATCHES[id])
	k.frame=original

static func draughts(k,move):
	k.tag_item("checkers","Cờ đam","living","lounge",move,SOURCE+"draughts")
	k.box(0,.014,0,.458,.028,.458,"7b4424",k.WOOD)
	k.box(0,.031,0,.416,.006,.416,k.CREAM,k.print_face(108,k.WOOD,k.Faces.TOP))
	var ends=[
		[[10,19,28,37,46],[49,51,33,44,62]],
		[[17,26,30,35,53],[58,44,51,19,55]],
		[[1,3,12,23,24,28,33],[56,53,46,40,37,60]],
		[[14,17,35,44],[53,60,39,42]]]
	for side in 2:
		var color="cf4933" if side==0 else "293237"
		for n in ends[move][side]:
			assert((n%8+n/8)%2==1)
			k.sculpt(Form.ROLL,(n%8-3.5)*.052,.044,(n/8-3.5)*.052,.042,.02,.042,color,k.PLASTIC)
		for j in range(side+1):
			k.sculpt(Form.ROLL,.308,.01+j*.02,.161-.322*side,.042,.02,.042,color,k.PLASTIC)
	k.end_item()

static func video(k,take):
	k.tag_item("movie_night","Băng thuê Moonlight Video","living","lounge",take,SOURCE+"video")
	var c=[k.RED,k.DENIM,k.MOSS,k.IRON,k.WINE][take]
	k.box(-.109,.023,0,.187,.046,.282,c,k.PLASTIC)
	k.box(-.109,.049,0,.171,.006,.256,k.INK,k.print_face(110,k.PLASTIC,k.Faces.TOP))
	k.box(-.109,.024,.142,.151,.025,.004,k.INK,k.PLASTIC)
	var root=k.frame
	k.frame=root.translated_local(Vector3(.135,0,-.031)).rotated_local(Vector3.UP,-.29 if take%2 else .192)
	k.box(0,.017,0,.233,.034,.135,k.INK,k.print_face(109,k.PLASTIC,k.Faces.TOP))
	k.frame=root
	k.box(.131,.007,.137,.205,.014,.095,k.PAPERWHITE,k.CLOTH)
	k.box(.064,.015,.137,.032,.003,.083,k.RED,k.CLOTH)
	k.box(.145,.015,.125,.095,.003,.011,k.IRON,k.CLOTH)
	k.box(.13,.015,.149,.065,.003,.009,k.IRON,k.CLOTH)
	k.end_item()

static func mending(k,color):
	k.tag_item("patch_basket","Hộp chỉ và vải ghép","living","lounge",color,SOURCE+"mending")
	k.box(-.05,.011,.055,.359,.022,.303,color,k.CLOTH)
	k.box(-.049,.03,.052,.351,.016,.289,k.LINEN,k.print_face(111,k.CLOTH,k.Faces.TOP))
	k.box(-.05,.04,-.138,.336,.08,.121,k.CEDAR,k.WOOD)
	k.box(-.05,.084,-.138,.299,.008,.092,"503327",k.WOOD)
	k.box(-.05,.061,-.071,.061,.034,.016,k.SUN,k.METAL)
	for i in 3:
		var x=-.14+i*.09
		var h=[.071,.094,.082][i]
		k.sculpt(Form.ROLL,x,.088+h*.5,-.138,.061,h,.061,[k.LINEN,color,k.DENIM][i],k.CLOTH)
		k.sculpt(Form.ROLL,x,.094+h,-.138,.072,.012,.072,k.BIRCH,k.WOOD)
		k.sculpt(Form.ROLL,x,.101+h,-.138,.026,.003,.026,k.CEDAR,k.WOOD)
	k.end_item()

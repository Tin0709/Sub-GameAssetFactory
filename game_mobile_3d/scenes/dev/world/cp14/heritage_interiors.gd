extends RefCounted
## Extra fittings for the four original CP14 addresses. The stock
## ArchitectureLab models keep their own arrangement and records.
const Elm=preload("elm_interiors.gd")
const H=preload("household.gd")
const SOURCE="../../world/cp14/heritage_interiors.gd::"

static func enabled():
	return "--prior-heir" not in OS.get_cmdline_user_args()

static func places(k,family):
	if not enabled() or family=="Laurel":return
	var here=k.frame
	var s=preload("laurel_interiors.gd")
	var room="Bếp" if family=="Miller" else "Phòng ăn"
	s.add_place(k,family,"966646" if family=="Holloway" else "556975",k.LINEN,"seat-c",room)
	if family=="Holloway":
		k.frame=here.rotated_local(Vector3.UP,PI)
		s.add_place(k,family,"966646",k.WINE,"seat-d",room)
	k.frame=here

static func fit(k,family):
	if not enabled():return
	var old=k.frame
	var layer=k.layer
	k.layer="decor"
	match family:
		"Miller":_miller(k)
		"Laurel":_laurel(k)
		"Hawkins":_hawkins(k)
		"Holloway":_holloway(k)
	k.layer=layer
	k.frame=old

static func _miller(k):
	# The model in the child's room is built from the same red and
	# cream timber as the family's boat in the carport.
	k.at(-2.876,0.,.166)
	k.tag_item("model_sloop","Thuyền buồm mô hình","living","pond","miller",SOURCE+"_miller","Phòng trẻ")
	k.hit(0,.356,.23,1.359,.708,.437)
	Elm._trestle(k,1.367,.435,.616,k.CEDAR)
	for s in [-1.,1.]:k.box(.321*s,.769,.244,.092,.135,.218,k.WALNUT,k.WOOD)
	k.box(0,.874,.248,.832,.124,.212,"9f3a28",k.WOOD,.013)
	k.box(0,.965,.248,1.069,.077,.234,"ae5235",k.WOOD)
	k.box(0,1.017,.248,1.179,.048,.241,k.LINEN,k.WOOD)
	k.box(-.061,1.502,.248,.051,.939,.055,k.CEDAR,k.WOOD)
	for i in 6:
		var w=(6-i)*.071
		k.box(-.083-w*.5,1.159+i*.122,.25,w,.122,.034,"f7deb2" if i!=1 else "487b89",k.CLOTH)
		k.box(-.043+w*.5,1.159+i*.122,.25,w,.122,.034,"fff1cd",k.CLOTH)
	k.box(.04,1.923,.249,.184,.102,.031,"af3326",k.CLOTH)
	k.end_item()
	k.at(1.341,0.,-2.843,90.)
	H.ledge(k,1.132,1.577,.218)
	H.field_guides(k,-.452,1.577,["b76a3f","284659","596854","974735"])
	k.box(.24,1.746,.112,.376,.338,.184,"567065",k.CHINA,.017)
	k.box(.24,1.927,.113,.389,.047,.202,k.HONEY,k.WOOD)

static func _laurel(k):
	# Room for folding wash between the washer and the weatherboards.
	# The laundry slab is five millimetres below the main house datum.
	k.at(-4.579,-.005,-6.619,90.)
	k.tag_item("linen_bin","Giỏ khăn mới giặt","utility","fold","laurel",SOURCE+"_laurel","Nhà giặt")
	k.hit(0,.376,.33,.873,.749,.578)
	k.box(0,.348,.329,.81,.694,.524,"ae713e",k.WOOD,.03)
	for i in 5:k.box(0,.091+i*.143,.33,.837,.067,.551,"d09a5a",k.WOOD,.012)
	for x in [-.28,.28]:k.box(x,.377,.614,.074,.684,.034,k.CEDAR,k.WOOD)
	k.box(0,.706,.33,.871,.075,.587,k.HONEY,k.WOOD,.014)
	for i in 3:
		var y=.801+i*.125
		k.box(.021*i,y,.326,.709,.128,.46,[k.LINEN,"54948a","f9d89b"][i],k.CLOTH,.024)
		k.box(.211+.021*i,y,.559,.063,.114,.012,"af633f",k.CLOTH)
	k.end_item()
	# A fan of thread spools hangs beside the workroom window.
	k.at(4.9845,0.,1.122,-90.)
	H.ledge(k,0.876,1.471,.179)
	for i in 6:
		var x=(i-2.5)*.15
		k.box(x,1.58,.095,.102,.222,.106,[k.WINE,k.BIRCH,k.MOSS,k.LINEN,k.DENIM,k.HONEY][i],k.CLOTH)
		k.box(x,1.694,.095,.127,.027,.127,k.CEDAR,k.WOOD)

static func _hawkins(k):
	# A portable 8 mm projector stored beside the programmes from
	# the garden stage. Leave the kitchen runner and stair passage free.
	k.at(5.247,0.,.187,-90.)
	k.tag_item("cine_reels","Máy chiếu phim gia đình","living","cine","hawkins",SOURCE+"_hawkins","Phòng ăn")
	k.hit(0,.423,.302,1.347,.845,.561)
	Elm._trestle(k,1.352,.554,.753,"605c51")
	k.box(0,.275,.296,1.207,.07,.449,k.CEDAR,k.WOOD)
	for i in 3:
		k.box(.12,.362+.101*i,.294,.632,.104,.398,["556864","ab593e",k.LINEN][i],k.METAL,.021)
	k.box(.04,1.013,.282,.674,.351,.283,"305459",k.METAL,.028)
	k.box(.403,1.063,.282,.235,.15,.154,k.IRON,k.METAL)
	k.box(.531,1.063,.282,.054,.188,.181,k.SILVER,k.METAL)
	for s in [-1.,1.]:
		var x=.232*s
		k.box(x,1.254,.283,.082,.274,.094,k.IRON,k.METAL)
		k.box(x,1.411,.34,.397,.263,.105,"8c948d",k.METAL,.032)
		k.box(x,1.411,.34,.259,.389,.104,"828e88",k.METAL,.032)
		k.box(x,1.411,.4,.071,.071,.044,k.IRON,k.METAL)
		for j in [-1.,1.]:
			for h in [-1.,1.]:k.box(x+j*.091,1.411+h*.091,.394,.063,.063,.012,"37403b",k.METAL)
	k.end_item()

static func _holloway(k):
	# Pie dough, flour bin, big ceramic mixing bowl and a wooden pin
	# opposite the pantry. Leave the corridor on the stair side open.
	k.at(5.247,0.,.259,-90.)
	k.tag_item("pie_board","Bàn cán bột","kitchen","bake","holloway",SOURCE+"_holloway","Bếp")
	k.hit(0,.468,.325,1.539,.927,.594)
	Elm._trestle(k,1.544,.598,.839,"477065")
	k.box(0,.236,.319,1.393,.077,.475,"477065",k.WOOD)
	k.box(-.113,.512,.299,.81,.487,.417,"d7c49d",k.CLOTH,.039)
	k.box(-.113,.521,.508,.488,.226,.022,"935641",k.CLOTH)
	k.box(.269,.961,.327,.872,.075,.502,k.BIRCH,k.WOOD,.009)
	k.box(.277,1.012,.316,.461,.037,.358,"edbb75",k.CHINA,.016)
	k.box(.277,1.012,.316,.567,.038,.23,"edbb75",k.CHINA,.014)
	k.box(.251,1.081,.328,.571,.115,.125,k.CEDAR,k.WOOD,.023)
	k.box(.251,1.081,.328,.854,.062,.063,k.HONEY,k.WOOD,.009)
	k.box(-.46,1.046,.314,.366,.25,.341,"51867b",k.CHINA,.044)
	k.box(-.46,1.197,.314,.425,.084,.398,k.LINEN,k.CHINA,.021)
	k.box(-.46,1.238,.314,.329,.014,.302,"d5a363",k.CHINA)
	k.end_item()
	k.layer="decor_up"
	k.at(-4.324,k.H,-.081,180.)
	H.frame(k,0,1.878,1.381,.947,"6896a0")
	H.motif(k,0,1.878,.076,["..............","...ww......y..","..wwww........",".......bb.....","......brrb....",".....brrrrb...",".....rrwwrr...","..w..rrwwrr.w.","gggggggggggggg","gggggggggggggg"],{"w":"fcf1cd","b":"503e35","y":"efb94a","r":"b64028","g":"719549"})

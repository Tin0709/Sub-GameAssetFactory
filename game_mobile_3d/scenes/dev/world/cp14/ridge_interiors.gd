extends RefCounted
## The families along the ridge use the produce and materials seen
## outside their windows. Units match the existing house kit.
const H=preload("household.gd")
const Elm=preload("elm_interiors.gd")
const SOURCE="../../world/cp14/ridge_interiors.gd::"
const FAMILY={"Ridge-1":Vector3(3.759,0,-1.833),"Ridge-2":Vector3(3.801,0,-2.121),"Ridge-4":Vector3(4.499,0,-1.793)}

static func enabled():
	return "--prior-ridge" not in OS.get_cmdline_user_args()

static func fit(k):
	if not enabled():return
	var old=k.frame
	var layer=k.layer
	k.layer="decor"
	match k.address:
		"Ridge-0":_hyde(k)
		"Ridge-1":_finley(k)
		"Ridge-2":_justice(k)
		"Ridge-3":_tate(k)
	k.frame=old
	k.layer=layer

static func _hyde(k):
	# Offcuts tagged for customers, kept below the survey map.
	k.at(-2.971,0.,k.split_z()+.122)
	k.tag_item("sample_rack","Giá mẫu gỗ","office","grain","hyde",SOURCE+"_hyde","Thư phòng")
	k.hit(0,.505,.242,1.352,1.01,.45)
	k.box(0,.083,.238,1.337,.164,.447,k.WALNUT,k.WOOD)
	for s in [-1.,1.]:k.box(s*.62,.402,.239,.097,.636,.445,"365050",k.METAL)
	for i in 5:
		var x=(i-2)*.224
		var h=[.617,.857,.813,.719,.935][i]
		var c=[k.CEDAR,k.HONEY,"bd9875","824c37","d8af77"][i]
		k.box(x,.164+h*.5,.226,.191,h,.25,c,k.WOOD,.009,0.,true)
		k.box(x,h+.098,.352,.123,.087,.018,k.LINEN,k.CLOTH)
		k.box(x,h+.111,.365,.038,.038,.012,k.CORD,k.METAL)
	for z in [.049,.403]:k.box(0,.49,z,1.292,.097,.112,"385456",k.METAL)
	k.end_item()
	Elm._pier(k)
	H.frame(k,0,1.691,1.318,.826,"49685a")
	H.motif(k,0,1.691,.076,["....w.........w....","...www.......www...","..wwwww.....wwwww..","...www...w...www...","..wwwww.www.wwwww..",".wwwwwwwwwwwwwwwww.","....t....t....t....","....t....t....t....","ttttttttttttttttttt"],{"w":"d6deab","t":"c49b65"})
	Elm._ledge(k,"526b59","eed0ac")
	Elm._bath(k,"416353","cdc78c")

static func _finley(k):
	# Banjo on a grounded wooden rest. Three stepped courses form its
	# circular rim. The instrument is separate from the veranda piano.
	Elm._pier(k)
	k.tag_item("music_case","Đàn băng cầm và giá đỡ","living","strings","finley",SOURCE+"_finley","Hành lang")
	k.hit(0,.449,.271,.772,.898,.491)
	for s in [-1.,1.]:
		k.box(s*.22,.077,.277,.099,.152,.462,k.CEDAR,k.WOOD)
		k.box(s*.22,.172,.42,.097,.167,.074,k.HONEY,k.WOOD)
	k.box(0,.091,.154,.501,.097,.114,k.WALNUT,k.WOOD)
	k.box(0,.523,.109,.088,.923,.094,k.CEDAR,k.WOOD)
	k.box(0,.897,.182,.217,.085,.131,k.WALNUT,k.WOOD)
	for i in 5:
		var w=[.334,.562,.673,.562,.334][i]
		k.box(0,.213+.13*i,.277,w,.13,.187,k.WALNUT,k.WOOD)
		k.box(0,.213+.13*i,.375,w-.077,.121 if i in [0,4] else .13,.022,"edd5a3",k.CLOTH)
	k.box(0,1.176,.291,.121,.893,.141,k.CEDAR,k.WOOD)
	k.box(0,1.658,.292,.178,.169,.143,k.WALNUT,k.WOOD)
	for i in 6:k.box(0,.901+i*.106,.369,.13,.022,.021,"d6b463",k.METAL)
	k.box(0,.358,.396,.206,.054,.042,k.CEDAR,k.WOOD)
	for s in [-1.,1.]:
		k.box(s*.028,.986,.39,.015,1.257,.033,"a89065",k.METAL)
		for j in 2:k.box(s*.099,1.619+j*.087,.298,.073,.04,.054,k.MILK,k.METAL)
	k.end_item()
	H.cloth(k,-.275,3.49,1.275,.814,"77514a","e9c280")
	Elm._bath(k,"537887","f9ce85",true)

static func _justice(k):
	# The grading scale is on the orchard side of the kitchen.
	k.at(4.324,0.,.264-k.depth)
	k.tag_item("fruit_scale","Cân táo","kitchen","orchard","justice",SOURCE+"_justice","Bếp")
	k.hit(0,.471,.307,1.728,.941,.572)
	Elm._trestle(k,1.728,.55,.846,k.HONEY)
	k.box(-.347,.985,.298,.603,.103,.385,"355348",k.METAL,.013)
	k.box(-.347,1.216,.278,.467,.381,.309,"4a7562",k.METAL,.033)
	k.box(-.347,1.222,.439,.334,.317,.023,k.LINEN,k.METAL,.036)
	for i in 3:k.box(-.435+.066*i,1.297-.051*i,.455,.069,.052,.018,k.WINE,k.METAL)
	k.box(-.347,1.43,.276,.712,.066,.473,k.SILVER,k.METAL)
	k.box(.431,1.048,.327,.612,.235,.433,k.CEDAR,k.WOOD,.015)
	k.box(.431,1.037,.551,.283,.148,.026,k.LINEN,k.CLOTH)
	for i in 6:
		var x=-.503+i*.217 if i<3 else .226+(i-3)*.197
		var y=1.554 if i<3 else 1.259
		k.box(x,y,.289+.061*(i%2),.189,.189,.191,"a64031" if i!=1 else "89994c",k.PLASTIC,.032)
		k.box(x,y+.111,.304,.04,.087,.036,k.WALNUT,k.WOOD)
	k.end_item()
	Elm._pier(k)
	H.frame(k,0,1.611,1.077,.911,"f4d794")
	H.motif(k,0,1.611,.076,[".......tt.gg..","........tggg..","........t.....","...rrrrrrrr...","..rwrrrrrrrr..","..rwrrrrrrrr..","..rrrrrrrrrr..","..rrrrrrrrrr..","...rrrrrrrr...","....rr..rr...."],{"t":"563827","w":"ffce81","g":"526d3d","r":"b5392b"})
	Elm._bath(k,"ad4937","f5d9a4",true)

static func _tate(k):
	# The skein on the swift is the same gold as the dye run out back.
	k.at(-2.757,0.,k.split_z()+.153)
	k.tag_item("yarn_reel","Guồng cuốn len","living","warp","tate",SOURCE+"_tate","Phòng may")
	k.hit(0,.509,.428,1.022,1.018,.818)
	k.box(0,.073,.43,.765,.145,.511,k.CEDAR,k.WOOD,.018)
	k.box(0,.733,.428,.092,1.236,.098,k.HONEY,k.WOOD)
	k.box(-.128,1.347,.428,.347,.076,.096,k.WALNUT,k.WOOD)
	k.box(-.249,1.448,.428,.091,.186,.096,k.CEDAR,k.WOOD,.011)
	for y in [.636,1.142]:
		k.box(0,y,.428,.954,.082,.094,k.CEDAR,k.WOOD)
		k.box(0,y,.428,.09,.082,.794,k.CEDAR,k.WOOD)
	for s in [-1.,1.]:
		k.box(s*.432,.886,.428,.074,.657,.078,k.HONEY,k.WOOD)
		k.box(0,.886,.428+s*.35,.074,.657,.078,k.HONEY,k.WOOD)
	for j in 4:
		var y=.783+.077*j
		var c=["97454b","bc634c","dd9a3e","efbb65"][j]
		for s in [-1.,1.]:
			k.box(0,y,.428+s*.396,.977,.068,.052,c,k.CLOTH)
			k.box(s*.474,y,.428,.058,.068,.766,c,k.CLOTH)
	k.end_item()
	Elm._pier(k)
	H.ledge(k,1.239,1.716,.26)
	for j in 5:
		var x=(j-2)*.212
		k.box(x,1.852,.128,.19,.274,.211,["b9553c","d58f46","61784c","44767b","75567c"][j],k.CLOTH,.021)
		k.box(x,1.836,.239,.192,.071,.024,k.LINEN,k.CLOTH)
	Elm._ledge(k,"a47a5c","f7efe0")
	Elm._bath(k,"89547a","e3b04d")

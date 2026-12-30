extends RefCounted
## CP14 back-to-back homes. Each fixture goes on its own lot, in the
## same layer and catalog as the rooms, with local coordinates in metres.
const H=preload("household.gd")
const Elm=preload("elm_interiors.gd")
const M=preload("mill_keepsakes.gd")
const SOURCE="../../world/cp14/park_interiors.gd::"
const CHILDREN=["Park-1","Six-2"]

static func enabled():
	return "--prior-park" not in OS.get_cmdline_user_args()

static func fit(k):
	if not enabled():return
	var old=k.frame
	var layer=k.layer
	k.layer="decor"
	match k.address:
		"Park-1":_vaughn(k)
		"Park-2":_mays(k)
		"Park-3":_ellison(k)
		"Park-4":_foster(k)
	k.frame=old
	k.layer=layer

static func _vaughn(k):
	# Children build the fort indoors before taking the buckets outside.
	k.at(-3.086,0.,.279-k.depth)
	k.tag_item("sand_bench","Bàn chơi xây lâu đài","living","shore","vaughn",SOURCE+"_vaughn","Phòng trẻ")
	k.hit(0,.311,.325,1.344,.62,.564)
	Elm._trestle(k,1.334,.55,.524,"395464")
	k.box(0,.624,.3,1.264,.028,.483,"516e82",k.CLOTH)
	for i in 3:
		var x=(i-1)*.281-.087
		var y=.844 if i!=1 else .745
		k.box(x,(.638+y)*.5,.314,.271,y-.638,.249,k.HONEY,k.WOOD)
		for s in [-1,1]:k.box(x+s*.091,y+.042,.314,.089,.084,.235,"e7c175",k.WOOD)
		if i!=1:k.box(x,y+.142,.314,.261,.116,.243,k.WINE,k.WOOD)
	k.box(.478,.774,.259,.226,.271,.277,"568485",k.METAL)
	k.box(.478,.911,.259,.263,.053,.305,"d8bd75",k.METAL)
	k.box(.478,1.022,.259,.054,.178,.053,k.CEDAR,k.WOOD)
	k.box(.478,1.12,.259,.153,.052,.075,k.WINE,k.WOOD)
	k.end_item()
	Elm._pier(k)
	H.frame(k,0,1.56,1.14,.914,"709bb0")
	H.motif(k,0,1.56,.076,[".......prrr....",".......p.......","..y.y..p..y.y..","..yyy.....yyy..","..yyyyyyyyyyy..","..ybyyyyyyyby..","..yyyybbbyyyy..","..yyyybbbyyyy..","yyyyyyyyyyyyyyy",".....wwwww.....","wwwww.....wwwww"],{"p":"754429","r":"c34436","y":"e7b568","w":"f9edca","b":"3f444d"})
	H.cloth(k,.062,3.908,1.246,1.255,"375666","d3b986")
	Elm._bath(k,"da8e45","486d84",true)

static func _mays(k):
	# Roll of brown paper, twine and three loose stems for the front stall.
	Elm._pier(k)
	k.tag_item("flower_wrap","Bàn bó hoa","living","stall","mays",SOURCE+"_mays","Hành lang")
	k.hit(0,.481,.319,1.283,.962,.573)
	Elm._trestle(k,1.278,.546,.874,k.WALNUT)
	k.box(-.17,.975,.333,.761,.023,.457,"deaf79",k.CLOTH)
	for s in [-1.,1.]:
		k.box(-.17+s*.422,1.062,.109,.069,.215,.085,k.IRON,k.METAL)
	k.box(-.17,1.101,.109,.879,.047,.047,k.IRON,k.METAL)
	k.box(-.17,1.101,.109,.735,.177,.178,"cb9060",k.CLOTH,.024)
	for i in 3:
		var z=.278+.092*i
		k.box(-.131,.998,z,.473,.023,.033,"49703a",k.CLOTH)
		k.box(-.38+.046*(i%2),1.028,z,.119,.085,.089,[k.WINE,k.MILK,"e89366"][i],k.CLOTH)
	k.box(.42,1.077,.33,.278,.237,.272,"426572",k.CHINA,.027)
	k.box(.42,1.196,.33,.301,.039,.299,k.LINEN,k.CHINA)
	for i in 3:_daisy(k,.417+(i-1)*.105,1.209,.313+.083*(i%2),.268+.124*(i%2),["f1b451","ede0b4","be5040"][i])
	k.box(0,.227,.293,1.198,.067,.428,k.CEDAR,k.WOOD)
	for i in 3:
		k.box((i-1)*.32,.414,.301,.291,.306,.353,["62764a","a95c4a","4e7d80"][i],k.CLOTH)
		k.box((i-1)*.32,.483,.483,.143,.064,.019,k.LINEN,k.CLOTH)
	k.end_item()
	k.at(-3.117,0.,k.split_z()-.081,180.)
	H.frame(k,0,1.598,1.436,.892,"324b45")
	H.motif(k,0,1.598,.076,["..........r.........","...y.....rrr....w...","..yyy.....r....www..","...y......g.....w...","...g.g..g.g.....g.g.","...gg....gg...g.gg..","...g.....gg....gg...","...g......g.....g..."],{"r":"ec9982","g":"85aa60","y":"ffce74","w":"fff0cc"})
	Elm._ledge(k,"997585","e5b988")
	Elm._bath(k,"6f8680","f4d9a8")

static func _daisy(k,x,y,z,h,c):
	k.box(x,y+h*.5,z,.035,h,.035,"496438",k.CLOTH)
	k.box(x-.049,y+h*.56,z,.081,.054,.041,"799945",k.CLOTH)
	k.box(x,y+h,z,.191,.063,.062,c,k.CLOTH)
	k.box(x,y+h,z,.066,.184,.056,c,k.CLOTH)
	k.box(x,y+h,z+.027,.064,.063,.051,"d18933",k.CLOTH)

static func _ellison(k):
	# A folding rack for the quilt maker. The squares use the same dye
	# order and centres as the large sample hanging in the garden.
	Elm._pier(k)
	k.tag_item("quilt_ladder","Thang treo chăn","living","patterns","ellison",SOURCE+"_ellison","Hành lang")
	k.hit(0,.971,.211,1.201,1.942,.411)
	for s in [-1.,1.]:
		k.box(s*.536,1.,.156,.095,2.,.115,k.WALNUT,k.WOOD,.012)
		k.box(s*.536,.073,.208,.118,.146,.408,k.CEDAR,k.WOOD)
		k.box(s*.536,1.843,.081,.055,.047,.161,k.IRON,k.METAL)
	for i in 3:
		var y=1.838-i*.522
		k.box(0,y,.167,1.024,.069,.089,k.HONEY,k.WOOD)
		k.box(0,y-.182,.193,.896,.464,.132,"385862",k.CLOTH,.014)
		for j in 4:
			var x=(j-1.5)*.205
			k.box(x,y-.144,.265,.186,.192,.018,["ecb15e","e5d7b5","a64737"][(i+j)%3],k.CLOTH)
			k.box(x,y-.144,.276,.079,.079,.01,"446775",k.CLOTH)
		k.box(0,y-.344,.265,.89,.041,.013,"e5d7b5",k.CLOTH)
	k.end_item()
	k.at(-3.316,0.,k.split_z()-.081,180.)
	H.ledge(k,1.284,1.638,.227)
	H.field_guides(k,-.478,1.638,[k.WINE,k.DENIM,"ac8541"])
	for i in 3:k.box(.267,1.685+.091*i,.116,.487,.092,.202,[k.MOSS,k.LINEN,k.WINE][i],k.CLOTH,.014)
	Elm._bath(k,"844b40","f5ce7f")

static func _foster(k):
	# A cart beside the fridge, away from the dining room cased opening.
	k.at(2.279,0.,.257-k.depth)
	k.tag_item("grill_cart","Xe dụng cụ nướng","kitchen","smoker","foster",SOURCE+"_foster","Bếp")
	k.hit(0,.481,.32,1.407,.962,.587)
	for s in [-1.,1.]:
		for z in [.122,.522]:
			k.box(s*.587,.085,z,.142,.171,.108,k.IRON,k.METAL,.028)
			k.box(s*.587,.512,z,.076,.808,.076,"38636b",k.METAL)
	for y in [.238,.856]:
		k.box(0,y,.316,1.331,.079,.548,"39666f",k.METAL)
	k.box(0,.929,.316,1.389,.089,.586,k.HONEY,k.WOOD,.012)
	k.box(-.24,.994,.296,.711,.049,.414,k.CEDAR,k.WOOD,.014)
	k.box(-.36,1.032,.317,.397,.031,.091,k.SILVER,k.METAL)
	k.box(-.05,1.038,.317,.226,.052,.086,k.WALNUT,k.WOOD)
	for i in 2:
		k.box(.293+.181*i,1.058,.419,.141,.169,.14,"e7d6aa" if i else k.WINE,k.CHINA)
		k.box(.293+.181*i,1.157,.419,.112,.039,.116,k.IRON,k.METAL)
		k.box((i-.5)*.543,.506,.333,.518,.456,.378,["774632","424747"][i],k.CLOTH,.017)
		k.box((i-.5)*.543,.519,.526,.32,.165,.017,k.LINEN,k.CLOTH)
		k.box((i-.5)*.543,.522,.539,.146,.092,.013,k.WINE,k.CLOTH)
	k.end_item()
	Elm._pier(k)
	H.hooks(k,1.011,1.894)
	k.box(0,1.872,.109,.06,.069,.087,k.IRON,k.METAL)
	k.box(0,1.67,.159,.341,.419,.061,k.DENIM,k.CLOTH)
	k.box(0,1.132,.162,.647,.712,.061,k.DENIM,k.CLOTH)
	k.box(0,1.127,.203,.414,.209,.032,"8eabbd",k.CLOTH)
	k.box(0,.857,.199,.644,.037,.024,"d0b47b",k.CLOTH)
	Elm._ledge(k,"467274","ad8359")
	Elm._bath(k,"405465","e5d7b5")

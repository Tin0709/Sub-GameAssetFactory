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
		"Six-1":_cobb(k)
		"Six-2":_dunbar(k)
		"Six-3":_barton(k)
		"Six-4":_rowe(k)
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

static func _cobb(k):
	# Dividers for the old conductor's date stamp, route cards and ticket stock.
	k.at(-2.976,0.,k.split_z()+.081)
	k.tag_item("ticket_case","Tủ vé tàu cũ","office","station","cobb",SOURCE+"_cobb","Thư phòng")
	k.hit(0,.785,.225,1.243,1.571,.443)
	k.box(0,.081,.211,1.132,.159,.376,k.WALNUT,k.WOOD)
	k.box(0,.837,.082,1.152,1.442,.138,"523528",k.WOOD)
	for s in [-1.,1.]:k.box(.568*s,.824,.216,.081,1.376,.408,k.CEDAR,k.WOOD)
	k.box(0,1.546,.229,1.26,.081,.458,k.HONEY,k.WOOD,.012)
	for j in 2:
		k.box(0,.318+j*.334,.298,1.028,.317,.268,"4c6869",k.WOOD)
		k.box(0,.318+j*.334,.445,.229,.069,.035,"dba35c",k.METAL)
	for i in 3:
		k.box(0,.842+.218*i,.248,1.072,.044,.334,k.HONEY,k.WOOD)
		for j in 4:
			var x=(j-1.5)*.262
			if j<3:k.box(x+.131,.956+i*.218,.249,.035,.184,.305,k.CEDAR,k.WOOD)
			if (i+2*j)%5==1:continue
			var h=.037+.032*((i*3+j)%4)
			k.box(x,.865+i*.218+h*.5,.278,.201,h,.239,[k.LINEN,"b69d7b","73907e"][i],k.CLOTH)
	k.box(-.293,1.618,.216,.246,.064,.161,k.IRON,k.METAL)
	k.box(-.293,1.715,.216,.091,.141,.08,k.WALNUT,k.WOOD)
	k.box(-.293,1.799,.216,.148,.058,.143,k.WINE,k.WOOD,.013)
	k.end_item()
	k.at(-2.976,0.,k.split_z()+.081)
	H.frame(k,0,2.264,1.257,.653,"334853")
	H.motif(k,0,2.264,.076,["............ww...","..........yyww...","........yy.......",".wwyyyywwyyyyyww.",".ww....ww.....ww.",".......y.........",".......rr........",".......rr........"],{"w":"eddbad","r":"cf6b47","y":"c5964c"})
	Elm._bath(k,"557187","f0c371")

static func _dunbar(k):
	Elm._pier(k)
	k.tag_item("chalk_desk","Bảng phấn và hộc đồ chơi","living","scores","dunbar",SOURCE+"_dunbar","Hành lang")
	k.hit(0,.281,.276,1.282,.555,.549)
	k.box(0,.071,.271,1.144,.14,.414,"764230",k.WOOD)
	k.box(0,.311,.242,1.21,.403,.452,"586b72",k.WOOD)
	for s in [-1.,1.]:
		k.box(s*.297,.306,.478,.566,.31,.058,"c36c40" if s<0 else "a9984d",k.WOOD)
		k.box(s*.297,.333,.517,.158,.072,.032,k.IRON,k.METAL)
	k.box(0,.537,.276,1.287,.079,.544,k.HONEY,k.WOOD,.012)
	k.part_name="Trò ô nhảy"
	k.box(0,1.367,.053,1.214,1.329,.109,k.CEDAR,k.WOOD)
	k.box(0,1.367,.114,1.104,1.221,.024,"2e4742",k.CLOTH)
	H.motif(k,0,1.371,.13,[".....wwww....",".....w..w....",".....w..w....","...wwwwwwww..","...w..wy..w..","...w..w...w..","...wwwwwwww..",".....w..w....",".....w..w....","...wwwwwwww..","...w..w...w..","...w..w...w..","...wwwwwwww..",".....w..w....",".....w..w....",".....wwww...."],{"w":"d5d6bd","y":"e6af60"})
	k.box(.321,.624,.294,.357,.101,.231,k.WINE,k.WOOD)
	for i in 3:k.box(.321,.701,.226+i*.067,.293-i*.023,.055,.051,[k.LINEN,"98b9c7","f2c963"][i],k.CLOTH)
	k.box(-.302,.63,.264,.28,.111,.149,k.WALNUT,k.WOOD)
	k.box(-.302,.7,.264,.285,.037,.158,k.INK,k.CLOTH)
	k.end_item()
	H.cloth(k,.016,3.808,1.418,1.058,"ab5a3d","e4ad64")
	Elm._ledge(k,"61767d","d37b53")
	Elm._bath(k,"bf644d","6e9698",true)

static func _barton(k):
	# Removable boards and brass corner screws on a pressed leaf specimen.
	k.at(-3.479,0.,k.depth-.274,180.)
	k.tag_item("plant_press","Bàn ép tiêu bản","living","herbarium","barton",SOURCE+"_barton","Phòng may")
	k.hit(0,.402,.321,1.612,.803,.618)
	Elm._trestle(k,1.606,.608,.717,"50685a")
	k.box(0,.264,.318,1.518,.093,.441,k.CEDAR,k.WOOD)
	for i in 3:k.box(.116,.356+.089*i,.318,1.119,.089,.373,[k.WINE,k.MOSS,k.DENIM][i],k.CLOTH)
	for j in 2:k.box(.269,.843+.206*j,.319,.911,.079,.541,k.WALNUT,k.WOOD,.008)
	for j in 3:k.box(.271,.904+.043*j,.315,.766,.043,.415,[k.LINEN,k.HONEY,k.LINEN][j],k.CLOTH)
	for s in [-1.,1.]:
		for t in [-1.,1.]:
			k.box(.269+.395*s,1.015,.319+t*.208,.041,.393,.041,k.IRON,k.METAL)
			k.box(.269+.395*s,1.112,.319+t*.208,.095,.053,.081,"d39b56",k.METAL)
	k.box(-.494,.948,.304,.293,.294,.262,"b96646",k.CHINA,.018)
	for i in 3:_daisy(k,-.493+(i-1)*.091,1.09,.26+.083*(i%2),.291+.139*(i%2),"b487bb")
	k.end_item()
	Elm._pier(k)
	for i in 2:
		var x=(i-.5)*.589
		H.frame(k,x,1.62,.461,.805,"e3cc9d")
		H.motif(k,x,1.62,.076,["...g...","..ggg..","...g...","gg.g...","gagg.gg",".ggggaa","...ggg.",".ggg...",".gag...","...g..."],{"g":"54774c" if i else "83603f","a":"be873a"})
	Elm._bath(k,"74628d","ddbf8e")

static func _rowe(k):
	# Analog recorder and paper logbook near the back door. No wires
	# crossing the stairs. The wind rose upstairs faces the writing table.
	k.at(4.628,0.,-.081,180.)
	k.tag_item("weather_desk","Máy ghi khí áp","office","records","rowe",SOURCE+"_rowe","Bếp")
	k.hit(0,.462,.307,1.878,.924,.592)
	Elm._trestle(k,1.866,.576,.841,"485a56")
	k.box(-.353,.97,.304,.961,.095,.514,k.WALNUT,k.WOOD,.012)
	k.box(-.353,1.482,.304,.953,.071,.518,k.WALNUT,k.WOOD,.012)
	for i in [-1,1]:
		for j in [-1,1]:k.box(-.353+.421*i,1.234,.304+.204*j,.057,.451,.052,k.HONEY,k.WOOD)
	k.box(-.355,1.232,.132,.828,.439,.061,"3c4b4a",k.METAL)
	k.box(-.461,1.238,.309,.431,.441,.352,k.LINEN,k.CLOTH,.026)
	for i in 7:k.box(-.631+.056*i,1.284-.046*[1,0,1,1,2,3,2][i],.491,.057,.066,.017,"a34533",k.CLOTH)
	k.box(-.126,1.195,.317,.056,.366,.073,k.IRON,k.METAL)
	k.box(-.229,1.19,.509,.262,.024,.036,k.IRON,k.METAL)
	k.box(-.121,1.19,.416,.04,.023,.201,k.IRON,k.METAL)
	k.box(.526,.956,.338,.627,.064,.369,"4b756b",k.CLOTH)
	for s in [-1.,1.]:
		k.box(.529+s*.147,.999,.338,.281,.026,.334,k.LINEN,k.CLOTH)
		for i in 3:k.box(.526+s*.147,1.016,.251+i*.073,.18,.009,.019,"796853",k.CLOTH)
	k.end_item()
	k.layer="decor_up"
	k.at(4.257,k.H,-.081,180.)
	H.frame(k,0,1.907,1.287,1.086,"375262")
	H.motif(k,0,1.907,.076,["........r........","........r........",".......rrr.......",".......rrr.......","......rrrrr......",".....wrrrrrw.....","....wwwrrrwww....",".wwwwwwwywwwwwww.","....wwwwwwwww....",".....wwwwwww.....","......wwwww......",".......www.......",".......www.......","........w........","........w........"],{"r":"d07143","y":"e7b358","w":"ede3c2"})
	k.at(-3.889,k.H,-.081,180.)
	H.frame(k,0,1.798,1.486,.752,"6991a0")
	H.motif(k,0,1.798,.076,["....yyy..............","...yyyyy....wwww.....","....yyy....wwwwww....",".........wwwwwwwwww..","......wwwwwwwwwwwwww.","..wwwwwwwwwwwwwwwwww.","..........b..b..b....",".........b..b..b....."],{"y":"f3c568","w":"e0e1ce","b":"365766"})

extends RefCounted
## Elm Street. Rooms are authored in the local frame of each household.
## Ground pieces belong to the furniture catalog. The small wall hangings
## and textiles share the interior layer and follow its cutaway and streaming.
const H=preload("household.gd")
const M=preload("mill_keepsakes.gd")
const SOURCE="../../world/cp14/elm_interiors.gd::"
const FAMILY=["Elm-0","Elm-3","Elm-5","Elm-8"]

static func enabled():
	return "--prior-elm-interior" not in OS.get_cmdline_user_args()

static func set_table(k):
	# New end chair faces away from the service aisle. A full setting
	# moves as one with its dishes, collision and inspector anchors.
	match k.address:
		"Elm-0":k.frame.origin=Vector3(3.344,0,2.998)
		"Elm-3":k.frame.origin=Vector3(4.253,0,-1.713)
		"Elm-5":k.frame.origin=Vector3(3.559,0,-1.721)
		"Elm-8":k.frame.origin=Vector3(3.36,0,-1.486)

static func fit(k):
	if not enabled():return
	var prev=k.frame
	var layer=k.layer
	k.layer="decor"
	match k.address:
		"Elm-0":_ellis(k)
		"Elm-1":_wells(k)
		"Elm-2":_pearce(k)
		"Elm-3":_sloan(k)
		"Elm-4":_gibson(k)
		"Elm-5":_mann(k)
		"Elm-6":_webb(k)
		"Elm-7":_boyd(k)
		"Elm-8":_reeves(k)
		"Elm-9":_kerr(k)
	k.frame=prev
	k.layer=layer

static func _pier(k):
	k.at(-1.879,0.,(k.bedroom_door()+k.flex_door())*.5,90.)

static func _bath(k,cloth,hem,double=false):
	k.at(1.179,0.,1.896-k.depth,-90.)
	M._rail(k,1.239 if double else .914)
	M._towel(k,-.257 if double else -.023,.541,.693,cloth,hem)
	if double:M._towel(k,.306,.357,.494,hem,cloth)

static func _ledge(k,color,soap):
	k.at(-1.879,0.,1.691-k.depth,90.)
	H.ledge(k,1.166,1.471,.23)
	M._bottle(k,-.394,1.471,.345,color)
	M._bottle(k,-.185,1.471,.264,k.MILK)
	k.box(.228,1.499,.119,.407,.056,.214,k.MILK,k.CHINA,.012)
	k.box(.248,1.563,.119,.224,.072,.147,soap,k.CLOTH,.014)

static func _trestle(k,w,d,h,c):
	for s in [-1.,1.]:
		for z in [.109,d-.073]:
			k.box(s*(w*.5-.079),h*.5+.002,z,.108,h,.104,c,k.WOOD,.011,0.,true)
	k.box(0,h+.044,d*.5+.02,w,.084,d,k.HONEY,k.WOOD,.014)

static func _ellis(k):
	# The children take these paint pots outside to the red picnic table.
	_pier(k)
	k.tag_item("art_bins","Kệ đồ vẽ","living","picnic","ellis",SOURCE+"_ellis","Hành lang")
	k.hit(0,.446,.302,1.53,.888,.518)
	k.box(0,.062,.28,1.345,.12,.45,k.WALNUT,k.WOOD)
	k.box(0,.493,.085,1.419,.742,.071,"375763",k.WOOD)
	for x in [-.701,0.,.701]:k.box(x,.455,.302,.071,.728,.471,"436e75",k.WOOD)
	for y in [.147,.486]:k.box(0,y,.301,1.349,.063,.458,"436e75",k.WOOD)
	k.box(0,.862,.299,1.535,.086,.523,k.HONEY,k.WOOD,.016)
	for i in 4:
		var x=-.351+i%2*.702
		var y=.179+floori(i*.5)*.339
		k.box(x,y+.127,.346,.55,.253,.391,[k.WINE,k.DENIM,k.MOSS,"d6913b"][i],k.CLOTH,.013)
		k.box(x,y+.166,.546,.193,.052,.013,k.CORD,k.CLOTH)
	k.part_name="Hộp màu và giấy"
	k.box(-.322,.937,.299,.626,.066,.404,k.LINEN,k.CLOTH)
	k.box(-.29,.983,.298,.627,.026,.408,k.MILK,k.CLOTH)
	for j in 3:
		var x=.197+j*.19
		k.box(x,1.003,.281,.164,.196,.164,[k.WINE,"e1ae46",k.DENIM][j],k.PLASTIC,.011)
		k.box(x,1.121,.281,.169,.04,.17,k.LINEN,k.PLASTIC)
	k.end_item()
	H.frame(k,0,1.914,1.41,.911,"98bdc4")
	H.motif(k,0,1.914,.076,["..........yy......",".........yyyy.....","..........yy......","....rrr......g....","...rrrrr....ggg...",".rrrrrrrrr.ggggg..","..wwwwwww....d....","..wwbdwbb....d....","..wwbdwww....d....","gggggggggggggggggg"],{"r":"a04232","w":"fff2cd","b":"366885","g":"71934e","d":"744329","y":"ffdc78"})
	# Two paper silhouettes in the parents' room face the foot of the bed.
	k.at(-3.279,0.,k.split_z()-.081,180.)
	for s in [-1.,1.]:
		var x=.38*s
		H.frame(k,x,1.737,.512,.661,"e7c69d")
		H.motif(k,x,1.742,.076,["..bbb..",".bbbbb.",".bbbb..",".bbbbb.","..bb...","..bb...",".bbbb..","bbbbbb."],{"b":"5a3940" if s>0 else "38515f"})
	_bath(k,k.DENIM,"ffcd70",true)
	H.cloth(k,-.348,3.123,1.342,2.18,"47686b","f6d294")

static func _wells(k):
	# A half-pinned summer dress in daylight, across from the sewing machine.
	k.at(-2.946,0.,3.924,180.)
	k.tag_item("dress_form","Ma-nơ-canh may","living","linen","wells",SOURCE+"_wells","Phòng may")
	k.hit(0,.916,0,.745,1.828,.57)
	k.box(0,.052,0,.718,.1,.164,k.WALNUT,k.WOOD,.012)
	for s in [-1.,1.]:k.box(0,.052,.18*s,.157,.1,.198,k.WALNUT,k.WOOD)
	k.box(0,.339,0,.096,.474,.103,k.HONEY,k.WOOD)
	k.box(0,1.123,0,.348,1.114,.227,"ebc993",k.CLOTH)
	k.box(0,1.746,0,.176,.156,.185,k.HONEY,k.WOOD,.018)
	k.box(0,1.866,0,.113,.084,.124,k.WALNUT,k.WOOD,.014)
	k.part_name="Váy đang ghim"
	for row in [[.643,.181,.694,.413],[.826,.187,.598,.371],[1.02,.201,.49,.323],[1.208,.195,.414,.297],[1.408,.205,.511,.341],[1.569,.129,.653,.309]]:
		k.box(0,row[0],0,row[2],row[1],row[3],"357472",k.CLOTH,.016)
	k.box(0,.613,0,.701,.044,.421,k.LINEN,k.CLOTH)
	k.box(0,1.118,0,.496,.064,.335,"dca254",k.CLOTH)
	for i in 4:k.box(0,1.237+.08*i,.174,.036,.039,.019,k.LINEN,k.PLASTIC)
	for x in [-.171,.171]:
		k.box(x,1.633,.015,.077,.038,.312,"f3cc68",k.CLOTH)
		k.box(x,1.302,.196,.074,.681,.032,"f3cc68",k.CLOTH)
		for j in 6:k.box(x,1.053+.097*j,.215,.041,.016,.009,k.CORD,k.CLOTH)
	k.end_item()
	k.at(-3.569,0.,k.split_z()-.081,180.)
	k.box(0,2.263,.072,1.853,.07,.144,k.WALNUT,k.WOOD)
	k.box(0,1.679,.126,1.478,1.235,.04,"537a71",k.CLOTH)
	for i in 3:
		for j in 2:
			var color=["db965c",k.LINEN,"c9694d"][(i+j)%3]
			H.motif(k,(i-1)*.444,1.919-j*.499,.15,[".o..o.","oooooo",".oooo.",".oooo.","oooooo",".o..o."],{"o":color})
	_ledge(k,"758899","dbad88")
	_pier(k)
	H.hooks(k,1.243,1.946)
	for i in 3:
		var x=(i-1)*.458
		k.box(x,1.947,.119,.076,.089,.216,k.HONEY,k.WOOD)
		if i==1:continue
		k.box(x,1.487,.211,.182,.972,.053,"a4493b" if i==0 else "618998",k.CLOTH)
		k.box(x,1.073,.242,.182,.065,.012,k.LINEN,k.CLOTH)

static func _pearce(k):
	# Small chest of joiner's tools beside the account books. The sawing
	# and chopping stay outside. A low body keeps the west sill usable.
	k.at(-5.619,0.,2.124,90.)
	k.tag_item("toolbox","Hòm đồ mộc","office","saws","pearce",SOURCE+"_pearce","Thư phòng")
	k.hit(0,.362,.312,1.461,.721,.521)
	k.box(0,.073,.291,1.301,.142,.419,k.WALNUT,k.WOOD)
	k.box(0,.379,.306,1.416,.496,.51,"985938",k.WOOD)
	for side in [-1,1]:
		k.box(.533*side,.38,.568,.061,.49,.02,k.IRON,k.METAL)
	for i in 2:
		k.box(0,.252+i*.201,.579,.954,.181,.042,k.HONEY,k.WOOD)
		k.box(0,.246+i*.201,.624,.278,.051,.066,k.IRON,k.METAL)
	k.box(0,.665,.319,1.493,.086,.571,k.CEDAR,k.WOOD,.015)
	k.part_name="Bào và thước vuông"
	k.box(-.312,.753,.279,.552,.089,.213,k.IRON,k.METAL)
	k.box(-.395,.834,.279,.176,.078,.194,k.HONEY,k.WOOD)
	k.box(-.503,.873,.279,.071,.145,.164,k.HONEY,k.WOOD)
	k.box(-.168,.851,.279,.102,.112,.128,k.WALNUT,k.WOOD,.022)
	k.box(.201,.744,.309,.104,.072,.403,k.WALNUT,k.WOOD)
	k.box(.451,.726,.149,.402,.036,.071,k.SILVER,k.METAL)
	k.end_item()
	_pier(k)
	# A marked timber rule and the peg board mirror the workshop.
	k.box(0,1.666,.049,1.541,.916,.094,"81502f",k.WOOD)
	k.box(0,1.909,.118,1.392,.116,.047,"dfac59",k.WOOD)
	for i in 13:k.box((i-6)*.094,1.924,.145,.019,.044 if i%3 else .083,.008,k.WALNUT,k.WOOD)
	for i in 3:
		var x=-.379+.375*i
		k.box(x,1.511,.138,.071,.474,.076,k.HONEY,k.WOOD)
		k.box(x,1.713,.161,.284-.047*i,.089,.127,k.IRON,k.METAL)
		k.box(x,1.626,.141,.159,.033,.102,k.WALNUT,k.WOOD)
	# A relief of the blue ridge, using strips of offcuts by the bedside.
	k.at(-2.041,0.,-4.186,-90.)
	H.frame(k,0,1.794,1.21,.873,"e4b871")
	H.motif(k,0,1.794,.076,["............oo....","....g......oooo...","...ggg......oo....","..ggggg..a........",".gggggggaaa...a...","gggggggaaaaa.aaa..","ggggggaaaaaaaaaaa.","aaabbbbbaaaaaaaabb","abbbbbbbbbbaabbbbb","bbbbbbbbbbbbbbbbbb"],{"o":"ffdea6","g":"769083","a":"446259","b":"364654"})
	_bath(k,"a75c42","eccf85")
	H.cloth(k,.126,1.133,1.428,2.642,"66544e","cc915e")

static func _sloan(k):
	# Drying beach towels by the gate to the paddling pool.
	k.at(-1.879,0.,4.097,90.)
	k.tag_item("pool_basket","Giỏ đồ bơi","living","swim","sloan",SOURCE+"_sloan","Sảnh")
	k.hit(0,.404,.328,.964,.807,.552)
	k.box(0,.325,.328,.879,.645,.475,k.CEDAR,k.WOOD)
	for j in 8:
		k.box((j-3.5)*.108,.332,.574,.094,.606,.033,"d29958",k.WOOD,.0,0.,true)
	for h in [.056,.311,.596]:k.box(0,h,.328,.917,.063,.536,k.HONEY,k.WOOD)
	k.box(0,.664,.329,.957,.073,.564,k.HONEY,k.WOOD,.012)
	for i in 2:
		var c=["edbd5e","488b9a"][i]
		k.box(-.089+i*.046,.749+i*.096,.328,.641,.093,.449,c,k.CLOTH,.018)
		k.box(-.273+i*.043,.75+i*.096,.553,.065,.075,.008,k.LINEN,k.CLOTH)
	k.end_item()
	H.hooks(k,.971,1.875)
	k.box(-.073,1.832,.126,.068,.151,.209,k.WALNUT,k.WOOD)
	k.box(-.073,1.489,.179,.46,.806,.077,"426b87",k.CLOTH)
	for j in 3:k.box(-.073,1.203+j*.251,.225,.46,.063,.015,k.MILK,k.CLOTH)
	k.at(-3.344,0.,k.split_z()-.081,180.)
	H.frame(k,0,1.657,.968,.781,"88becb")
	H.motif(k,0,1.648,.076,["......d......",".....wd......","....wwdr.....","...wwwdrr....","..wwwwdrrr...","......d......","rrrrrrrrrrrrr",".ddddddddddd.","...bbbbbbb...","bbbbbbbbbbbbb"],{"d":"503832","r":"b84f39","w":"fff3cf","b":"326888"})
	_bath(k,"e4a148","3e8096",true)
	_ledge(k,"589dab","dda55b")

static func _gibson(k):
	# Shallow canning cupboard. The top stays below the east sash.
	k.at(5.738,0.,-2.341,-90.)
	k.tag_item("canning","Chạn ớt ngâm","kitchen","preserves","gibson",SOURCE+"_gibson","Bếp")
	k.hit(0,.644,.276,1.59,1.285,.489)
	k.box(0,.056,.28,1.396,.108,.396,k.WALNUT,k.WOOD)
	k.box(0,.655,.081,1.459,1.145,.068,"613e34",k.WOOD)
	for s in [-1.,1.]:k.box(.744*s,.646,.281,.076,1.176,.459,"526254",k.WOOD)
	for y in [.131,.673,1.231]:k.box(0,y,.28,1.494,.081,.449,"62785e",k.WOOD)
	k.box(0,1.277,.309,1.625,.07,.529,k.HONEY,k.WOOD,.011)
	k.part_name="Lọ ngâm và nhãn giấy"
	for j in 2:
		for i in 5:
			if j==1 and i==3:continue
			var x=(i-2)*.271
			var y=.172+j*.542
			var h=.333+.045*((i+1+j)%2)
			var c=["99412d","c4732c","8a3928","66814a","735337"][(i+2*j)%5]
			k.box(x,y+h*.5,.29,.222,h,.221,c,k.GLAZE,.019)
			k.box(x,y+h+.031,.29,.213,.061,.212,"cca359",k.METAL,.009)
			k.box(x,y+.145,.405,.182,.126,.012,k.LINEN,k.CLOTH)
			k.box(x,y+.145,.414,.093,.032,.007,c,k.CLOTH)
	k.end_item()
	# Peppers from the screen porch, hung beyond the working triangle.
	k.at(1.341,0.,-3.527,90.)
	H.hooks(k,1.549,2.158)
	for i in 4:
		var x=(i-1.5)*.351
		k.box(x,2.109,.136,.052,.125,.128,k.HONEY,k.WOOD)
		for j in 3+i%2:
			var color=["963727","b74827","c75e2c"][(j+2*i)%3]
			var dx=x+(.048 if j%2 else -.048)
			var y=1.974-j*.184
			k.box(x,y+.032,.149,.078,.157,.093,"7d8242",k.CLOTH)
			k.box(dx,y-.067,.179,.159,.157,.122,color,k.CLOTH)
			k.box(dx,y-.192,.18,.076,.105,.098,color,k.CLOTH)
	_bath(k,"748443","d39649")
	_pier(k)
	H.frame(k,0,1.649,1.089,1.209,"f1d997")
	H.motif(k,0,1.655,.076,["......ggggg...","....gg...gg...",".ggggggggg....","..rrrrrrr.....","..rrrhrrr.....","..rrrhrrr.....","..rrrhrr......","..rrrrrr......","...rrrrr......","...rrrr.......","....rrrr......",".....rrrr.....","......rrrr....","........rrr..."],{"g":"586942","r":"ac3826","h":"f59349"})

static func _mann(k):
	# The flower train in the front yard has a small wooden twin indoors.
	# Keep the low table on the solid wall between the bed and doorway.
	k.at(-3.061,0.,k.split_z()-.089,180.)
	k.tag_item("rail_table","Bàn tàu gỗ","living","branch","mann",SOURCE+"_mann","Phòng trẻ")
	k.hit(0,.303,.491,1.677,.602,.855)
	_trestle(k,1.66,.879,.516,"805130")
	k.box(0,.608,.466,1.535,.016,.754,"71864e",k.CLOTH)
	for z in [.277,.636]:
		for s in [-1.,1.]:k.box(0,.627,z+s*.062,1.206,.023,.035,k.WALNUT,k.WOOD)
	for side in [-1.,1.]:
		k.box(side*.628,.627,.453,.101,.023,.527,k.WALNUT,k.WOOD)
		k.box(side*.622,.64,.461,.043,.006,.417,k.HONEY,k.WOOD)
	k.part_name="Đường nhánh và đoàn tàu"
	for i in 3:
		var x=(i-1)*.336
		for s in [-1,1]:
			for t in [-1,1]:k.box(x+s*.088,.678,.636+t*.062,.073,.081,.053,k.IRON,k.METAL)
		k.box(x,.763,.636,.286,.106,.176,[k.DENIM,"b64334","ddb648"][i],k.WOOD)
		if i==2:
			k.box(x-.063,.903,.636,.132,.18,.161,"c84432",k.WOOD)
			k.box(x-.062,1.008,.636,.175,.032,.222,k.IRON,k.METAL)
			k.box(x+.085,.88,.636,.068,.133,.075,k.IRON,k.METAL)
		else:
			for n in [-1.,1.]:k.box(x+n*.062,.862,.636,.089,.099,.132,k.LINEN,k.WOOD)
	k.box(0,.729,.257,.344,.226,.216,k.CEDAR,k.WOOD)
	k.box(0,.877,.257,.452,.069,.304,k.WINE,k.WOOD)
	k.box(-.06,.715,.376,.081,.192,.026,k.LINEN,k.WOOD)
	k.end_item()
	_pier(k)
	H.frame(k,0,1.683,1.473,.882,"34535c")
	H.motif(k,0,1.674,.076,["..............ww..",".....yyyy....ww...","......rwr...dd....","......rwr...dd....","yyyy..rrrrrrrrr...","rrrr..rrrrrrrrrr..","rrrr..yyyyyyyyyy..","ddddddddddddddddd.",".oo....ooo...oo...",".oo....ooo...oo...","=================="],{"r":"be5335","y":"ffc759","d":"2f2926","o":"ecd69b","=":"bc925d","w":"f2e2c9"})
	_bath(k,k.WINE,"f8b956",true)
	H.cloth(k,0.,3.664,1.252,1.93,"b87845","644637")

static func _webb(k):
	# Cuttings in labelled pots. The tray is low enough to work from
	# both sides and sits beyond the typewriter chair's pulling arc.
	k.at(-2.762,0.,k.split_z()+.086)
	k.tag_item("seed_frame","Giá giâm cành","living","cuttings","webb",SOURCE+"_webb","Thư phòng")
	k.hit(0,.847,.366,1.213,1.69,.616)
	_trestle(k,1.198,.636,.784,"3b6262")
	k.box(0,.228,.339,1.058,.065,.569,k.CEDAR,k.WOOD)
	for j in 3:
		var x=(j-1)*.303
		k.box(x,.325,.328,.216,.129,.262,"a7704a",k.CLOTH,.014)
		k.box(x,.41,.328,.245,.043,.293,"c88956",k.CLOTH)
	k.box(0,.914,.331,1.112,.092,.568,"365357",k.METAL)
	k.part_name="Bầu ươm dưới đèn"
	for j in 4:
		var x=(j-1.5)*.251
		var y=1.266+(j%3)*.059
		k.box(x,1.041,.377,.181,.162,.224,"a35739",k.CHINA,.011)
		k.box(x,1.131,.377,.212,.038,.254,"c77349",k.CHINA)
		k.box(x,1.153,.377,.172,.01,.208,k.CORD,k.CLOTH)
		k.box(x,(y+1.158)*.5,.377,.039,y-1.158,.042,"507138",k.CLOTH)
		for s in [-1.,1.]:
			k.box(x+s*.046,y+s*.015,.377,.09,.043,.107,"789343" if s<0. else "598046",k.CLOTH)
			k.box(x+s*.083,y+.032+s*.015,.377,.046,.046,.093,"95ac54",k.CLOTH)
		k.box(x,1.045,.494,.089,.056,.011,k.LINEN,k.CLOTH)
	for s in [-1.,1.]:k.box(s*.553,1.249,.142,.041,.762,.042,k.IRON,k.METAL)
	k.box(0,1.655,.267,1.192,.083,.363,"587478",k.METAL)
	k.box(0,1.601,.369,1.019,.032,.103,"ffedbf",k.GLAZE,.007,.19)
	k.end_item()
	_pier(k)
	for j in 3:
		var x=(j-1)*.512
		H.frame(k,x,1.668+(j%2)*.134,.352,.822,"eddab3")
		H.motif(k,x,1.666+(j%2)*.134,.076,["..o..",".ooo.","..o..","..g..","g.g.g",".ggg.","..g..","..g.."],{"g":"466244","o":["984d56","e59532","866281"][j]})
	_bath(k,"668763","f8cd77")

static func _boyd(k):
	# Fabric bolts from the delivery lane. The old sewing machine on the
	# other side of the room remains the customer's fitting station.
	k.at(-3.381,0.,k.split_z()+.081)
	k.tag_item("fabric_shop","Tủ vải","office","cutting","boyd",SOURCE+"_boyd","Phòng may")
	k.hit(0,.888,.281,1.759,1.773,.503)
	k.box(0,.07,.245,1.619,.136,.412,k.CEDAR,k.WOOD)
	k.box(0,.921,.081,1.634,1.646,.056,"593c34",k.WOOD)
	for s in [-1,1]:k.box(.811*s,.935,.272,.097,1.624,.474,k.HONEY,k.WOOD,.011,0.,true)
	for y in [.161,1.144,1.762]:k.box(0,y,.277,1.752,.077,.505,k.HONEY,k.WOOD,.011)
	k.part_name="Vải cuộn và mẫu khách đặt"
	for i in 7:
		var x=(i-3)*.211
		var h=.748+(i%3)*.065
		var c=["813f42","44746c","f3cf83","315063","925a75","b87955","59846c"][i]
		k.box(x,.2+h*.5,.313,.193,h,.329,c,k.CLOTH,.031)
		k.box(x,.223+h,.313,.072,.046,.123,k.LINEN,k.CLOTH)
		k.box(x,.416,.48,.187,.118,.011,k.LINEN,k.CLOTH)
		k.box(x,.425,.489,.107,.043,.01,"75543e",k.CLOTH)
	for i in 2:
		for j in 3+i:
			k.box(-.382+.757*i,1.24+.115*j,.304,.623,.114,.387,[k.DENIM,k.WINE,k.LINEN,"658267"][(i+j)%4],k.print_face(43,k.CLOTH,k.Faces.COVER),.019)
	k.end_item()
	# Work tickets and thread swatches beside the front door.
	_pier(k)
	k.box(0,1.793,.045,1.394,.944,.087,k.WALNUT,k.WOOD)
	k.box(0,1.798,.093,1.248,.809,.014,"ac7553",k.CLOTH)
	for j in 3:
		var x=(j-1)*.381
		k.box(x,1.841,.117,.31,.509,.021,k.LINEN,k.CLOTH)
		k.box(x,2.062,.144,.062,.064,.05,"a4402b",k.METAL)
		k.box(x,1.727,.131,.228,.177,.01,[k.DENIM,k.WINE,k.MOSS][j],k.CLOTH)
		for i in 2:k.box(x,1.967-i*.083,.134,.19-i*.052,.031,.016,k.WALNUT,k.CLOTH)
	k.at(-3.656,0.,k.split_z()-.081,180.)
	H.frame(k,0,1.682,1.477,.933,"455963")
	for s in [-1.,0.,1.]:
		H.motif(k,.424*s,1.674,.076,["..y..",".ywy.","yywyy",".ywy.","..y..",".ygy.","g.g.g","..g..","..g.."],{"y":"da9561","w":"f7d390","g":"9aab7c"})
	_ledge(k,"b4786a","98a26e")
	_bath(k,"986358","f2d9a0")

static func _reeves(k):
	# Fairground paint, reclaimed trunk, hand-made pinwheel. A small
	# indoor version of the spinner on the corner lot.
	_pier(k)
	k.tag_item("fair_chest","Hòm đồ hội chợ","living","parade","reeves",SOURCE+"_reeves","Hành lang")
	k.hit(0,.386,.341,1.556,.768,.589)
	k.box(0,.077,.342,1.392,.15,.48,k.WALNUT,k.WOOD)
	k.box(0,.381,.349,1.491,.494,.514,"457279",k.WOOD)
	k.box(0,.676,.343,1.542,.113,.569,k.CEDAR,k.WOOD,.014)
	for x in [-.545,.545]:
		k.box(x,.434,.613,.101,.612,.032,"ce9243",k.METAL)
		k.box(x,.729,.34,.101,.027,.557,"ce9243",k.METAL)
		k.box(x,.477,.643,.168,.153,.035,"95512d",k.WOOD)
	k.box(0,.572,.637,.229,.183,.052,k.IRON,k.METAL)
	k.box(0,.607,.674,.094,.058,.028,"caa859",k.METAL)
	k.part_name="Chong chóng gỗ sơn"
	k.box(-.247,.781,.287,.407,.097,.263,k.WALNUT,k.WOOD)
	k.box(-.247,1.203,.287,.081,.801,.073,k.HONEY,k.WOOD)
	k.box(-.247,1.468,.373,.11,.117,.157,k.CEDAR,k.WOOD)
	for i in 4:
		var center=k.frame
		k.frame=center.translated_local(Vector3(-.247,1.468,.422)).rotated_local(Vector3.BACK,i*PI*.5)
		k.box(.087,.168,0,.157,.294,.059,["b93d34","5388a8","e9b332","63814e"][i],k.WOOD)
		k.box(.195,.246,0,.072,.142,.061,k.LINEN,k.WOOD)
		k.frame=center
	k.box(-.247,1.468,.468,.122,.122,.052,"ffde77",k.METAL)
	for i in 2:
		k.box(.148+.195*i,.839,.362,.15,.213,.163,[k.WINE,k.DENIM][i],k.METAL)
		k.box(.148+.195*i,.966,.362,.164,.041,.174,k.MILK,k.METAL)
	k.end_item()
	H.cloth(k,-.355,1.221,1.114,2.517,"9b5741","efbd73")
	k.at(-2.041,0.,4.142,-90.)
	for i in 3:
		var x=(i-1)*.218
		var y=2.065-.091*(i%2)
		k.box(x,y,.059,.182,.271,.118,["4e7097","ab4334","ddb144"][i],k.CLOTH)
		k.box(x,y-.171,.065,.114,.074,.125,k.LINEN,k.CLOTH)
		k.box(x,y+.153,.042,.071,.069,.081,k.IRON,k.METAL)
	_bath(k,"486781","b54431",true)

static func _kerr(k):
	# Worn dog bolster in the hall, next to the door to the exercise run.
	_pier(k)
	k.tag_item("dog_cot","Ổ nằm của chó","living","sleep","kerr",SOURCE+"_kerr","Hành lang")
	k.hit(0,.188,.434,1.434,.371,.799)
	k.box(0,.076,.437,1.411,.148,.761,"4e4141",k.CLOTH,.035)
	k.box(0,.182,.447,1.223,.125,.558,"c6935c",k.CLOTH,.04)
	k.box(0,.263,.128,1.411,.247,.176,"8f493a",k.CLOTH,.037)
	for s in [-1.,1.]:
		k.box(.617*s,.241,.522,.197,.217,.604,"8f493a",k.CLOTH,.041)
		k.box(.617*s,.261,.819,.183,.051,.027,k.LINEN,k.CLOTH)
	k.part_name="Đồ gặm"
	k.box(.218,.281,.507,.344,.076,.078,k.MILK,k.CLOTH,.008)
	for x in [.057,.379]:
		for z in [.449,.565]:k.box(x,.302,z,.113,.115,.113,k.MILK,k.CLOTH,.014)
	k.end_item()
	H.frame(k,0,1.646,1.315,1.06,"326067")
	H.motif(k,0,1.627,.076,["..bbb......bbb..",".bbbbbbbbbbbbbb.","bbbaaaaaaaaaabbb","bbbabbaaaabbabbb","bbbaaaaaaaaaabbb",".bbaawwwwwwaabb.","...awwddddwwa...","....wwddddww....","....wwwwwwww....",".....arrrra.....","....rrrrrrrr....","...aaaaYYaaaa...","..aaaaaYYaaaaa.."],{"a":"d59b62","b":"65413a","w":"ffe5bf","d":"2b2521","r":"a33530","Y":"ffda61"})
	k.at(-1.879,0.,4.191,90.)
	H.hooks(k,1.03,1.842)
	for s in [-1.,1.]:
		var h=.638 if s<0 else .914
		var x=.237*s
		var c="567b88" if s<0 else "a33930"
		k.box(x,1.852,.142,.112,.081,.173,k.HONEY,k.WOOD)
		for dx in [-.064,.064]:k.box(x+dx,1.829-h*.5,.182,.052,h,.045,c,k.CLOTH)
		k.box(x,1.849,.182,.178,.07,.046,c,k.CLOTH)
		k.box(x,1.84-h,.182,.178,.073,.046,c,k.CLOTH)
		k.box(x,1.764-h,.182,.067,.091,.038,k.SILVER,k.METAL)
	_ledge(k,"6497a1","e6ac69")

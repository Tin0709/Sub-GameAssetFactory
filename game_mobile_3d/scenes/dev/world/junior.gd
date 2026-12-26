extends RefCounted
## Beds are located relative to the outside sash or the private partition.
## The door is always at the east wall. Keep its landing free.
const SOURCE="../../world/junior.gd::"
# Layout, bedspread, toy, fabric accent, width of reading table.
const ROOMS={
	"Mill-1":["alcove","517e91","orbit","cf7950",1.48],
	"Mill-3":["side","a45538","train","628070",1.41],
	"Laurel-0":["end","517562","bear","daac5c",1.76],
	"Laurel-4":["head","b97451","barn","577588",1.66],
	"Elm-0":["alcove","a74437","train","557185",1.62],
	"Elm-3":["end","687991","orbit","966553",1.81],
	"Elm-5":["head","af814c","bear","57837b",1.77],
	"Elm-8":["side","528383","bear","c58354",1.53],
	"Ridge-1":["end","735b75","train","b98247",1.39],
	"Ridge-2":["alcove","6f8a51","barn","ab5332",1.95],
	"Ridge-4":["head","4d6284","orbit","a44c3b",2.01],
	"Oak-2":["side","7e6145","barn","7b9148",1.84],
	"Oak-6":["end","a65038","orbit","d5a85c",1.71],
	"Park-1":["alcove","427575","bear","b05643",1.55],
	"Six-2":["side","b98643","train","42756f",1.63]}

static func dress(k,side):
	var r=ROOMS[k.address]
	var left=-k.width
	var v=k.split_z()
	var end=k.depth*side
	var turn=0. if side>0 else 180.
	var wide=r[0] in ["alcove","end"]
	var far=r[0] in ["alcove","side"]
	var anchor=end if far else v
	var dir=-side if far else side
	var yaw=180. if dir<0 else 0.
	if wide:k.at(left+1.51,0,anchor+dir*1.051,90.)
	else:k.at(left+1.065,0,anchor+dir*1.529,yaw)
	k.bed(r[1],1.244)
	var desk=v if far else end
	var span=r[4]
	k.at(left+.49+span*.5,0,desk-dir*.661,180.-yaw)
	k.table(span,.777,.743)
	k.chair(.062,.884)
	k.books(-span*.5+.089,.745,-.166,4)
	var top=k.frame
	k.frame=top.translated_local(Vector3(.043,.745,.056))
	homework(k,r)
	k.frame=top.translated_local(Vector3(span*.5-.251,0,-.108))
	k.lamp(.744)
	if wide:
		k.at(left+.567,0,anchor+dir*2.377,90.)
	else:
		k.at(left+2.497,0,anchor+dir*.715,yaw)
	k.chest(1.052)
	k.frame=k.frame.translated_local(Vector3(0,.934,0))
	match r[2]:
		"bear":bear(k,r)
		"train":train(k,r)
		"orbit":orbit(k,r)
		"barn":farm(k,r)
	k.at(left+(2.41 if wide else 2.25),0,(end+v)*.5)
	k.quilt(0,0,1.87,1.74,r[3],k.LINEN)
	k.at(left+1.72,0,v+side*.086,turn)
	if r[2]=="train":pennant(k,r)
	else:print_board(k,r)

static func print_board(k,r):
	k.tag_item("school_art","Tranh học sinh","decor","drawing",r[2],SOURCE+"print_board")
	if r[2]=="orbit":
		k.box(0,1.924,.042,1.406,1.173,.058,"23304b",k.CLOTH)
		k.box(.188,1.963,.087,.536,.541,.066,r[3],k.CLOTH,.128)
		for j in 6:k.box(-.326+j*.2,1.867+j*.041,.14,.204,.069,.021,k.LINEN)
		for pair in [[-.475,2.32],[-.357,1.59],[.286,1.516],[.516,2.288],[-.267,2.108]]:
			k.box(pair[0],pair[1],.086,.051,.054,.031,k.LINEN)
	else:
		k.box(0,1.936,.029,1.344,.993,.052,"925838",k.WOOD,.014)
		k.box(0,1.936,.065,1.23,.873,.021,k.LINEN,k.CLOTH)
		k.box(-.432,2.183,.084,.173,.175,.013,"dd9f36")
		k.box(0,1.67,.09,1.123,.218,.017,k.MOSS)
		if r[2]=="barn":
			k.box(.119,1.865,.102,.541,.312,.014,k.WINE)
			for i in 4:k.box(.12,2.035+i*.046,.102,.697-.164*i,.048,.014,r[1])
			k.box(.119,1.814,.116,.144,.21,.016,k.LINEN)
			k.box(-.377,1.861,.11,.053,.291,.014,k.CORD)
			k.box(-.377,1.984,.124,.167,.146,.016,r[3])
		else:
			for i in 5:
				var x=(i-2)*.209
				var y=1.974-.113*abs(i-2)
				k.box(x,(y+1.672)*.5,.114,.032,y-1.672,.024,"46704d")
				k.box(x,y,.115,.143,.061,.019,k.WINE if i%2 else r[3])
				k.box(x,y,.116,.06,.143,.026,k.WINE if i%2 else r[3])
				k.box(x,y,.14,.047,.047,.025,k.LINEN)
	for s in [-1,1]:k.box(s*.537,2.306,.105,.031,.032,.048,k.IRON,k.METAL)
	k.end_item()

static func homework(k,r):
	k.tag_item("homework","Vở bài tập","decor","reading",r[2],SOURCE+"homework")
	k.box(-.064,.021,0,.494,.042,.347,r[3],k.CLOTH,.006)
	k.box(-.061,.051,0,.456,.02,.329,k.LINEN,k.CLOTH)
	k.box(-.064,.062,0,.014,.004,.326,k.CORD)
	for j in 4:k.box(-.18,.065,j*.038-.081,.148,.006,.008,k.IRON)
	k.box(.214,.011,0,.023,.022,.305,"efb34d",k.WOOD)
	k.box(.214,.011,.161,.026,.022,.041,k.WINE)
	k.end_item()

static func pennant(k,r):
	k.tag_item("pennant","Cờ vải","decor","team",r[3],SOURCE+"pennant")
	k.box(-.68,2.,.049,.083,.783,.067,k.HONEY,k.WOOD,.009)
	for i in 8:k.box(-.552+i*.15,2.,.049,.15,.612-i*.072,.038,r[3],k.CLOTH)
	k.word({"Mill-3":"03","Elm-0":"10","Ridge-1":"21","Six-2":"96"}[k.address],-.308,2.,.084,.033,k.LINEN,0.)
	k.end_item()

static func bear(k,r):
	k.tag_item("teddy","Gấu vải","decor","keepsake",r[3],SOURCE+"bear")
	k.box(0,.204,0,.366,.397,.282,"ad7245",k.CLOTH,.069)
	k.box(0,.525,0,.419,.353,.332,"be8759",k.CLOTH,.076)
	for s in [-1,1]:
		k.box(s*.177,.697,-.039,.148,.147,.119,k.CORD,k.CLOTH,.036)
		k.box(s*.224,.262,.033,.149,.274,.15,"ae7748",k.CLOTH,.044)
		k.box(s*.141,.094,.14,.16,.185,.257,k.BIRCH,k.CLOTH,.05)
		k.box(s*.105,.561,.17,.047,.052,.03,k.INK,k.PLASTIC,.009)
	k.box(0,.452,.177,.18,.123,.097,k.LINEN,k.CLOTH,.026)
	k.box(0,.486,.229,.071,.046,.023,k.CORD)
	k.box(0,.361,0,.383,.062,.315,r[3],k.CLOTH,.012)
	k.end_item()

static func train(k,r):
	k.tag_item("toy_train","Đầu máy và toa gỗ","decor","keepsake",r[3],SOURCE+"train")
	for i in 2:
		var x=-.201+.431*i
		k.box(x,.122,0,.408,.078,.219,k.HONEY,k.WOOD,.009)
		for s in [-1,1]:
			for j in [-1,1]:
				k.box(x+s*.126,.072,j*.122,.145,.144,.052,k.INK,k.WOOD,.031)
				k.box(x+s*.126,.072,j*.15,.062,.06,.017,k.BIRCH,k.METAL)
	k.box(-.253,.25,0,.334,.208,.194,r[3],k.WOOD,.038)
	k.box(-.334,.418,0,.072,.154,.075,k.INK,k.METAL)
	k.box(-.334,.487,0,.108,.056,.107,k.IRON,k.METAL)
	k.box(-.086,.316,0,.189,.329,.219,k.WINE,k.WOOD,.011)
	k.box(-.086,.402,.114,.101,.098,.014,k.SKY)
	k.box(-.086,.485,0,.243,.05,.272,k.CORD,k.WOOD)
	k.box(.231,.236,0,.341,.162,.191,k.MOSS,k.WOOD,.013)
	for j in 3:k.box(.129+j*.102,.238,.101,.052,.087,.014,k.LINEN)
	k.end_item()

static func orbit(k,r):
	k.tag_item("rocket","Tên lửa mô hình","decor","keepsake",r[3],SOURCE+"orbit")
	k.box(0,.042,0,.581,.084,.418,k.IRON,k.METAL,.009)
	k.box(0,.391,0,.183,.577,.184,k.LINEN,k.METAL,.037)
	for s in [-1,1]:
		k.box(s*.124,.197,0,.106,.223,.149,r[3],k.METAL,.018)
		k.box(s*.146,.141,0,.118,.111,.152,r[3],k.METAL,.014)
	k.box(0,.537,.094,.093,.106,.017,k.DENIM,k.CHINA,.016)
	for j in 3:k.box(0,.697+.058*j,0,.181-j*.065,.062,.18-j*.065,k.WINE,k.METAL)
	k.end_item()

static func farm(k,r):
	k.tag_item("toy_barn","Trang trại gỗ","decor","keepsake",r[3],SOURCE+"farm")
	k.box(0,.025,0,.89,.05,.491,r[3],k.WOOD,.009)
	k.box(-.14,.202,0,.411,.321,.347,"ad4530",k.WOOD)
	k.box(-.14,.168,.176,.207,.217,.02,k.CORD,k.WOOD)
	for s in [-1,1]:k.box(-.14+s*.118,.179,.192,.029,.249,.028,k.LINEN)
	k.box(-.14,.294,.19,.272,.03,.031,k.LINEN)
	for i in 4:k.box(-.14,.378+i*.047,0,.492-.112*i,.048,.391,k.IRON,k.WOOD)
	k.box(.232,.255,0,.173,.429,.17,k.SILVER,k.METAL,.029)
	k.box(.232,.487,0,.205,.087,.202,k.CORD,k.WOOD,.028)
	k.end_item()

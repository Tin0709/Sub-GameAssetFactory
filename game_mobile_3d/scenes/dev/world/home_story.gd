extends RefCounted
## Address-by-address outbreak layer. Stories are physical set dressing only.
const SAFE={"Mill-0":-1,"Elm-2":1,"Ridge-6":-1,"Six-4":-1,"Laurel-1":1,
	"Laurel-4":-1,"Elm-7":1,"Park-4":-1,"Oak-4":1,"Ridge-0":-1}
const DEPARTED=["Elm-0","Elm-3","Mill-1","Oak-2","Ridge-2","Six-2","Park-1","Elm-8"]
const WATER=["Elm-4","Ridge-7","Ridge-1","Laurel-3","Mill-3","Park-2","Oak-3"]
const APPEALS={"Elm-5":1,"Oak-1":-1,"Six-3":1,"Mill-4":-1,"Park-3":-1,"Laurel-0":1}
const OVERGROWN=["Oak-5","Oak-6","Elm-9","Laurel-2","Elm-1","Ridge-3","Ridge-5"]
const SOURCE="../../world/home_story.gd::"

static func build(k):
	var first=k.solid.get_child_count()
	var id=k.address
	var item=k.spec[6]
	var gap=k.depth+item[2]
	if id=="Mill-B":
		k.layer="story"
		k.at(2.15,0,gap+.65,12.)
		cache(k)
		k.at(-2.86,0,gap+.71,-11.)
		barrel(k)
		k.at(0.,0,gap+.123)
		k.box(0,2.265,0,2.186,.369,.051,"7b3426",k.WOOD,.008)
		k.word("NO ICE",0,2.261,.039,.043,"eddcaa",0.)
		for x in [-.87,.87]:k.box(x,2.506,0,.035,.195,.036,k.IRON,k.METAL)
	elif id=="Six-W":
		k.layer="story"
		k.at(-2.54,0,gap+.21)
		barrel(k)
		k.at(0,0,k.depth+1.79)
		k.box(0,2.382,0,2.226,.392,.044,"953e28",k.METAL)
		k.word("BOIL WATER",0,2.391,.035,.032,"fff2b2",0.)
	elif id=="Pond-F":
		k.layer="story"
		k.at(2.12,0,gap+.57,-9.)
		cache(k)
		k.at(-2.76,0,gap+.61)
		barrel(k)
		k.at(0.,0,gap+.08)
		k.box(0,2.16,0,1.93,.329,.048,"843829",k.WOOD,.009)
		k.word("NO SWIM",0,2.158,.031,.039,"ffecb4",0.)
		for s in [-1,1]:k.box(.737*s,2.35,0,.03,.259,.03,k.IRON,k.METAL)
	elif id=="Pine-R":
		k.layer="story"
		k.at(-2.86,0,gap+.62,-8.)
		cache(k)
	elif SAFE.has(id):
		k.layer="wear"
		shutter(k,SAFE[id])
		k.layer="story"
		k.at(k.entrance-2.02,0,gap+.692,9.)
		cache(k)
	elif id in DEPARTED:
		k.layer="story"
		k.at(k.entrance-1.88,0,gap+.72,-16.)
		suitcase(k)
	elif id in WATER:
		k.layer="story"
		k.at(-item[0]-.671,0,gap+.527)
		barrel(k)
	elif APPEALS.has(id):
		k.layer="story"
		message(k,APPEALS[id])
	if id in OVERGROWN or id in WATER or SAFE.has(id):
		k.layer="greenery"
		var sign_side=-1 if id in OVERGROWN else 1
		k.at((k.width-.164)*sign_side,0,k.depth+.316)
		var count=18 if id in OVERGROWN else 8
		for j in count:
			var x=.154*sin(j*1.43)+.069
			k.box(x,.1+j*.139,0,.297,.225,.233,[k.MOSS,"495d2a","747a36"][j%3],k.CLOTH,.036)
			if j%3==0:k.box(x-.179,.14+j*.139,.057,.24,.177,.193,"52672c",k.CLOTH,.023)
	for i in range(first,k.solid.get_child_count()):
		k.storm_shapes.append(k.solid.get_child(i))
	k.at(0,0,0)

static func shutter(k,side):
	var slot=k.window_spans[side]
	k.at(slot[0],0,slot[2]+.046)
	var saved=k.frame
	for i in 3:
		var tilt=([.037,-.118,-.012] if side<0 else [-.11,.027,.069])[i]
		k.frame=saved.translated_local(Vector3(0,1.288+i*.41,0.)).rotated_local(Vector3.BACK,tilt)
		k.box(0,0,0,slot[1]+.086,.23,.091,[k.CEDAR,k.OAK,k.WALNUT][i],k.WOOD,.012)
		for s in [-1,1]:
			k.box(s*(slot[1]*.5-.109),.017,.05,.036,.036,.019,k.IRON,k.METAL,.005)
	k.frame=saved

static func cache(k):
	k.tag_item("field_supplies","Thùng tiếp tế","utility","porch","ration",SOURCE+"cache","Hiên")
	k.hit(0,.26,0,.824,.52,.59)
	for s in [-1,1]:
		for j in 3:
			k.box(0,.092+.161*j,.267*s,.824,.132,.054,k.HONEY,k.WOOD,.009)
			k.box(.382*s,.092+.161*j,0,.061,.133,.482,k.CEDAR,k.WOOD,.009)
		for r in [-1,1]:k.box(s*.306,.255,r*.187,.084,.498,.091,k.WALNUT,k.WOOD,.007)
	k.box(0,.24,0,.741,.433,.481,"594633",k.WOOD,.008)
	for i in 3:
		var x=(i-1)*.21
		k.box(x,.568,0,.182,.291,.232,[k.MOSS,k.WINE,k.DENIM][i],k.METAL,.022)
		k.box(x,.722,0,.184,.021,.233,"b5aca1",k.METAL,.01)
	k.box(-.137,.27,.299,.228,.233,.018,k.LINEN,k.CLOTH,.005)
	for s in [-1,1]:k.box(-.137,.27,.316,.112+.057*s,.112-.057*s,.013,k.WINE,k.METAL)
	k.end_item()

static func suitcase(k):
	k.tag_item("packed_case","Va li bỏ lại","utility","porch","travel",SOURCE+"suitcase","Hiên")
	k.base(0,.274,0,.819,.54,.355,"824c31",k.WOOD,.044)
	for s in [-1,1]:
		k.box(.253*s,.275,0,.075,.548,.363,k.WALNUT,k.WOOD,.015)
		k.box(.253*s,.39,.187,.102,.109,.024,k.HONEY,k.METAL,.006)
		k.box(.119*s,.588,0,.041,.105,.056,k.IRON,k.METAL,.006)
	k.box(0,.641,0,.267,.051,.069,k.WALNUT,k.WOOD,.012)
	k.box(0,.261,.186,.198,.104,.016,k.LINEN,k.CLOTH,.006)
	k.box(-.457,.016,.31,.273,.026,.19,k.LINEN,k.CLOTH)
	k.end_item()

static func barrel(k):
	k.tag_item("rain_storage","Thùng trữ nước","utility","eaves","water",SOURCE+"barrel","Hiên")
	k.base(0,.503,0,.701,1.,.701,"3e676d",k.METAL,.056)
	for y in [.109,.493,.929]:k.box(0,y,0,.721,.071,.72,k.IRON,k.METAL,.021)
	k.box(0,1.022,0,.741,.087,.741,"394c4c",k.METAL,.032)
	k.box(-.184,1.084,.162,.131,.062,.131,"b59a69",k.METAL,.013)
	k.box(.09,.264,.423,.097,.084,.168,k.IRON,k.METAL,.01)
	k.box(.09,.314,.453,.157,.027,.069,k.WINE,k.METAL,.005)
	k.end_item()

static func message(k,side):
	var slot=k.window_spans[side]
	k.at(slot[0]+slot[4],1.436,slot[3]+.024)
	k.box(0,0,0,.62,.484,.018,"f1d7a3",k.CLOTH,.004)
	for s in [-1,1]:
		k.box(s*.206,.21,.014,.124,.084,.01,"c5bb97",k.CLOTH)
	for i in 3:k.box(-.065,.114-i*.076,.016,.358-.033*i,.026,.009,k.WALNUT)
	k.box(.126,-.128,.016,.23,.032,.012,k.WINE)
	for s in [-1,1]:k.box(.218,-.128+s*.044,.016,.054,.056,.012,k.WINE)

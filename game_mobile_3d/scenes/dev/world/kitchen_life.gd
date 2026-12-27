extends RefCounted
## The work triangle stays usable. Fixtures are built in the range's own frame
## during furniture streaming, never in the shell or the shared CP10 houses.
const SOURCE="../../world/kitchen_life.gd::"
const RED="a84837"
const ENAMEL="e8d7b7"
const OLIVE="63714a"
const WATER="456974"
const INK="293136"
const CHROME="aaafab"
const GOLD="d49b3e"
const WALNUT="674632"
const HONEY="ab7043"
# Cupboard profile, countertop task and accent. Families deliberately share
# each appliance definition. No ID depends on the order of loaded neighbours.
# Bottom and freezer plates are independent. Household marks are part
# of the existing enamel, not new selectable props or feedback keys.
const NOTES={
	"Mill-0":[104,105],"Mill-1":[103,107],"Mill-2":[102,106],"Mill-3":[103,105],"Mill-4":[38,106],
	"Laurel-0":[103,39],"Laurel-1":[104,107],"Laurel-2":[102,105],"Laurel-3":[38,107],"Laurel-4":[104,106],
	"Elm-0":[104,39],"Elm-1":[102,107],"Elm-2":[38,105],"Elm-3":[102,106],"Elm-4":[104,105],
	"Elm-5":[103,106],"Elm-6":[38,107],"Elm-7":[104,39],"Elm-8":[103,107],"Elm-9":[102,105],
	"Ridge-0":[102,106],"Ridge-1":[103,39],"Ridge-2":[103,105],"Ridge-3":[104,107],"Ridge-4":[103,106],
	"Ridge-5":[38,105],"Ridge-6":[104,106],"Ridge-7":[103,107],
	"Oak-1":[102,39],"Oak-2":[103,106],"Oak-3":[104,107],"Oak-4":[102,105],"Oak-5":[38,106],"Oak-6":[103,107],
	"Park-1":[103,105],"Park-2":[38,107],"Park-3":[104,39],"Park-4":[102,106],
	"Six-1":[102,107],"Six-2":[103,39],"Six-3":[38,106],"Six-4":[104,105]}
const HOMES={
	"Mill-0":[2,"coffee",WATER],"Mill-1":[3,"toast",GOLD],"Mill-2":[1,"coffee",RED],
	"Mill-3":[0,"pots",OLIVE],"Mill-4":[3,"tea",RED],
	"Laurel-0":[0,"radio",WATER],"Laurel-1":[2,"toast",OLIVE],"Laurel-2":[3,"pots",GOLD],
	"Laurel-3":[1,"radio",WALNUT],"Laurel-4":[2,"tea",RED],
	"Elm-0":[1,"toast",WATER],"Elm-1":[0,"tea",GOLD],"Elm-2":[2,"coffee",INK],
	"Elm-3":[3,"radio",OLIVE],"Elm-4":[1,"tea",WATER],"Elm-5":[2,"pots",RED],
	"Elm-6":[0,"coffee",WALNUT],"Elm-7":[3,"toast",RED],"Elm-8":[2,"tea",GOLD],
	"Elm-9":[1,"radio",WATER],"Ridge-0":[0,"coffee",RED],"Ridge-1":[0,"toast",WATER],
	"Ridge-2":[1,"pots",RED],"Ridge-3":[3,"tea",OLIVE],"Ridge-4":[2,"tea",WATER],
	"Ridge-5":[0,"pots",GOLD],"Ridge-6":[2,"radio",WALNUT],"Ridge-7":[1,"radio",INK],
	"Oak-1":[0,"pots",WATER],"Oak-2":[2,"toast",GOLD],"Oak-3":[3,"coffee",WATER],
	"Oak-4":[1,"tea",RED],"Oak-5":[0,"radio",WALNUT],"Oak-6":[2,"pots",OLIVE],
	"Park-1":[3,"tea",WATER],"Park-2":[0,"radio",GOLD],"Park-3":[2,"coffee",OLIVE],
	"Park-4":[1,"toast",INK],"Six-1":[0,"tea",RED],"Six-2":[2,"toast",WATER],
	"Six-3":[3,"pots",RED],"Six-4":[1,"coffee",GOLD]}

static func dress(k,c,fit,back):
	var data=HOMES[k.address]
	var saved=k.frame
	k.frame=saved.scaled_local(Vector3(fit,1.,1.))
	k.part_name=""
	wall_set(k,data[0],data[2],c,back)
	# The enamel pot lives on the front ring. The other items leave the hob free.
	var tea=data[1]=="tea"
	k.frame=k.frame.translated_local(Vector3(-.881,.981,.198) if tea else Vector3(1.065,.944,-.054))
	match data[1]:
		"coffee":brew(k,data[2])
		"toast":toaster(k,data[2])
		"tea":kettle(k,data[2])
		"radio":radio(k,data[2])
		"pots":jars(k,data[2])
	k.frame=saved

static func wall_set(k,profile,tint,paint,back):
	var cabinet=[HONEY,paint,WALNUT,ENAMEL][profile]
	var width=1.804 if profile in [1,3] else .869
	var x=-.648-width*.5
	k.tag_item("stove_cupboard","Tủ trên bếp","kitchen","hood",str(profile,":",cabinet),SOURCE+"wall_set")
	var d=back+.045
	var lo=1.907
	var h=.52 if profile!=3 else .673
	k.box(x,lo+h*.5,.045-d*.5,width,h,d,cabinet,k.WOOD,.013)
	k.box(x,lo+h,.076,width+.052,.068,.144,cabinet,k.WOOD,.009)
	var doors=4 if width>1. else 2
	for j in doors:
		var w=width/doors
		var u=x+w*(j+.5-doors*.5)
		k.box(u,lo+h*.5,.071,w-.016,h-.047,.058,Color(cabinet).lightened(.073),k.WOOD,.012)
		k.box(u,lo+h*.5,.106,w-.121,h-.142,.021,cabinet if profile!=2 else WATER,k.WOOD if profile!=2 else k.GLAZE,.005)
		k.box(u+(.132 if j%2==0 else -.132),lo+.132,.136,.046,.124,.055,CHROME,k.METAL,.011)
	k.end_item()
	if profile in [2,3]:
		k.tag_item("sink_valance","Diềm vải cửa bếp","decor","sink",str(tint,profile),SOURCE+"wall_set")
		k.box(.226,2.637,-.228,1.643,.046,.051,k.CORD,k.WOOD,.01)
		for s in [-1,1]:
			k.box(.226+s*.742,2.637,-.318,.069,.077,.276,tint,k.METAL,.009)
		for j in 11:
			var u=.226+(j-5)*.14
			var f=j%2
			var color=tint if profile==3 or f else ENAMEL
			k.box(u,2.486,-.172-f*.044,.14,.317,.066,color,k.CLOTH,.009)
			k.box(u,2.346,-.172-f*.044,.14,.035,.081,ENAMEL if profile==3 else tint,k.CLOTH)
		k.end_item()

static func brew(k,tint):
	k.tag_item("filter_pot","Máy cà phê gia đình","kitchen","counter",tint,SOURCE+"brew")
	k.box(0,.036,0,.402,.072,.396,INK,k.PLASTIC,.016)
	k.box(0,.274,-.127,.391,.414,.12,tint,k.PLASTIC,.011)
	k.box(0,.487,0,.407,.13,.413,tint,k.PLASTIC,.02)
	k.box(0,.557,0,.394,.021,.401,INK,k.PLASTIC,.007)
	k.box(0,.402,.059,.281,.061,.271,INK,k.PLASTIC,.009)
	k.box(0,.355,.059,.166,.049,.174,INK,k.PLASTIC,.008)
	k.box(0,.344,.146,.067,.041,.023,CHROME,k.METAL)
	k.box(0,.081,.059,.269,.026,.26,CHROME,k.METAL,.009)
	k.box(-.021,.189,.061,.219,.183,.218,"513527",k.GLAZE,.03)
	k.box(-.021,.281,.061,.202,.039,.202,"807066",k.GLAZE,.01)
	k.box(-.021,.313,.061,.242,.028,.231,INK,k.PLASTIC,.008)
	k.box(.149,.237,.061,.124,.037,.052,INK,k.PLASTIC,.007)
	k.box(.19,.184,.061,.048,.131,.052,INK,k.PLASTIC,.008)
	k.box(.144,.133,.061,.092,.033,.049,INK,k.PLASTIC,.007)
	k.box(.111,.485,.215,.081,.049,.03,INK,k.PLASTIC,.005)
	k.box(.118,.485,.234,.046,.031,.015,RED,k.PLASTIC,.004)
	for i in 3:k.box(-.083,.163+i*.037,.172,.041,.01,.01,ENAMEL,k.CHINA)
	k.end_item()

static func toaster(k,tint):
	k.tag_item("slot_toaster","Máy nướng bánh","kitchen","counter",tint,SOURCE+"toaster")
	k.box(0,.036,0,.47,.072,.314,INK,k.PLASTIC,.013)
	k.box(0,.148,0,.51,.192,.349,tint,k.METAL,.029)
	k.box(0,.249,0,.471,.026,.317,INK,k.METAL,.008)
	# Two open slots, divided by a bridge. No cap over either mouth.
	for s in [-1,1]:
		k.box(0,.286,.136*s,.466,.05,.058,CHROME,k.METAL,.009)
		k.box(.203*s,.286,0,.059,.05,.214,CHROME,k.METAL,.006)
	k.box(0,.286,0,.352,.054,.05,CHROME,k.METAL,.006)
	k.box(.259,.152,.014,.019,.134,.039,INK,k.PLASTIC,.004)
	k.box(.302,.196,.014,.097,.047,.089,INK,k.PLASTIC,.009)
	k.box(.137,.144,.181,.083,.083,.044,CHROME,k.METAL,.016)
	k.box(.14,.164,.207,.012,.031,.009,INK)
	k.box(-.108,.135,.178,.123,.046,.018,ENAMEL,k.PLASTIC,.008)
	k.end_item()

static func kettle(k,tint):
	k.tag_item("whistle_kettle","Ấm đun nước tráng men","kitchen","range",tint,SOURCE+"kettle")
	k.box(0,.023,0,.276,.046,.276,CHROME,k.METAL,.012)
	k.box(0,.127,0,.346,.186,.341,tint,k.CHINA,.038)
	k.box(0,.229,0,.285,.048,.279,tint,k.CHINA,.015)
	k.box(0,.266,0,.239,.029,.231,CHROME,k.METAL,.009)
	k.box(0,.299,0,.079,.056,.077,INK,k.PLASTIC,.014)
	for s in [-1,1]:
		k.box(.126*s,.268,0,.031,.138,.058,INK,k.METAL,.008)
		k.box(.108*s,.367,0,.04,.114,.061,INK,k.METAL,.009)
	k.box(0,.421,0,.27,.066,.081,INK,k.PLASTIC,.015)
	var saved=k.frame
	k.frame=saved.translated_local(Vector3(.174,.145,.088)).rotated_local(Vector3.BACK,.77)
	k.box(.046,0,0,.239,.093,.093,CHROME,k.METAL,.011)
	k.box(.176,0,0,.043,.129,.124,INK,k.PLASTIC,.007)
	k.frame=saved
	k.end_item()

static func radio(k,tint):
	k.tag_item("kitchen_radio","Radio AM/FM","kitchen","counter",tint,SOURCE+"radio")
	k.box(0,.162,0,.561,.324,.194,tint,k.PLASTIC,.018)
	k.box(0,.167,.106,.512,.285,.036,INK,k.PLASTIC,.006)
	for i in 8:k.box(-.104,.058+i*.031,.131,.257,.018,.021,CHROME,k.RIB,.003)
	k.box(.142,.232,.13,.172,.061,.021,ENAMEL,k.GLAZE,.005)
	k.box(.106,.232,.143,.014,.062,.011,RED,k.METAL)
	for x in [.099,.193]:k.box(x,.099,.151,.075,.076,.066,CHROME,k.METAL,.014)
	for s in [-1,1]:k.box(.195*s,.369,.0,.037,.121,.049,INK,k.PLASTIC,.006)
	k.box(0,.439,.0,.422,.042,.056,INK,k.PLASTIC,.009)
	k.end_item()

static func jars(k,tint):
	k.tag_item("pantry_set","Bộ hũ đựng gia vị","kitchen","counter",tint,SOURCE+"jars")
	k.box(0,.023,0,.754,.046,.343,HONEY,k.WOOD,.013)
	for i in 3:
		var x=(i-1)*.234
		var h=.314-i*.048
		k.box(x,.046+h*.5,0,.208,h,.207,ENAMEL,k.CHINA,.027)
		k.box(x,.046+.5*h,.105,.127,.074,.013,tint,k.CHINA,.006)
		k.box(x,.061+h,0,.228,.041,.226,tint,k.CHINA,.012)
		k.box(x,.107+h,0,.081,.057,.081,tint,k.CHINA,.013)
	k.end_item()

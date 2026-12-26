extends RefCounted
## Keep work surfaces independent of the house envelope. "Archive" is an
## open reading alcove, the other rooms can close off from the central hall.
const SOURCE="../../world/study.gd::"
# desk orientation, job, cabinet contents, accent, offset along wall
const ROOMS={
	"Mill-2":["sash","computer","records","28626a",1.61],
	"Laurel-1":["front","computer","telephone","963f33",2.47],
	"Laurel-3":["board","writer","ledger","746947",1.83],
	"Elm-2":["front","computer","ledger","a06b39",1.87],
	"Elm-6":["sash","writer","telephone","367463",2.86],
	"Elm-9":["board","computer","records","6c5572",2.04],
	"Ridge-0":["sash","accounts","telephone","99412d",3.44],
	"Ridge-6":["board","survey","ledger","5a7053",2.34],
	"Park-4":["front","accounts","records","8b613a",2.74],
	"Oak-1":["archive","writer","library","7e5643",1.63],
	"Oak-5":["archive","survey","records","407675",1.99],
	"Park-2":["archive","accounts","library","934934",1.79],
	"Six-1":["archive","writer","records","47657b",1.52]}

static func dress(k):
	var r=ROOMS[k.address]
	var l=-k.width
	var back=k.split_z()
	var front=k.depth
	var open=r[0]=="archive"
	if open:
		k.at(-3.25,0,front-1.68,180.)
		k.quilt(0,0,2.46,2.14,r[3],k.LINEN)
		k.at(-3.124,0,front-.84,180.)
		k.sofa(r[3],1 if r[2]=="records" else 2)
	elif r[2]=="records":
		k.at(l+2.51,0,k.flex_door())
		k.quilt(0,0,2.84,2.151,r[3],k.LINEN)
	if r[0]=="front":k.at(l+r[4],0,front-.764,180.)
	elif r[0]=="board":k.at(l+r[4],0,back+.69)
	else:k.at(l+.731,0,back+r[4],90.)
	k.table(2.192,.922,.79)
	k.chair(.018,1.077)
	var top=k.frame
	k.frame=top.translated_local(Vector3(.811,0,-.139))
	k.lamp(.79)
	k.frame=top
	k.books(-.971,.79,-.227,5)
	k.frame=top.translated_local(Vector3(0,.79,.015))
	match r[1]:
		"computer":k.computer(0,0,0,true)
		"writer":typewriter(k,r)
		"accounts":accounts(k,r)
		"survey":survey(k,r)
	# Cabinet sits by the chair, clear of the inward path from the hallway.
	if r[0]=="front":k.at(l+1.73,0,back+.56)
	elif r[0]=="board":k.at(l+.558,0,front-1.271,90.)
	elif open:k.at(l+.973,0,front-.66,180.)
	else:k.at(l+2.561,0,front-.637,180.)
	k.chest(1.381 if open else 1.63)
	k.frame=k.frame.translated_local(Vector3(0,.934,0))
	match r[2]:
		"library","ledger":files(k,r)
		"records":turntable(k,r)
		"telephone":
			k.tag_item("dial","Điện thoại bàn","office","extension","ivory",SOURCE+"dress")
			k.land_set(.391,k.LINEN,k.CORD)
			k.end_item()
			k.furnishing_slot="telephone"
			k.books(-.694,0,-.064,4)
			k.furnishing_slot=k.spec[10]
	if r[1]=="survey" or r[1]=="accounts":
		k.at(l+1.91,1.93,back+.092)
		map_board(k,r)
	else:
		k.at(l+1.813,1.932,back+.119)
		k.landscape()

static func typewriter(k,r):
	k.tag_item("portable_type","Máy đánh chữ","office","portable",r[3],SOURCE+"typewriter")
	k.box(0,.078,0,.762,.156,.551,r[3],k.METAL,.033)
	k.box(0,.203,-.106,.719,.147,.282,r[3],k.METAL,.026)
	k.box(0,.281,-.143,.831,.097,.114,k.INK,k.METAL,.021)
	k.box(0,.457,-.165,.48,.456,.023,k.LINEN,k.CLOTH)
	for i in 4:k.box(-.028,.621-i*.038,-.148,.309 if i<3 else .165,.012,.013,k.IRON)
	for s in [-1,1]:k.box(s*.426,.283,-.144,.062,.12,.116,k.IRON,k.PLASTIC,.02)
	for i in 3:
		for j in 9:k.box((j-4)*.06-i*.007,.189-i*.007,.068+.069*i,.055,.051,.055,k.CORD,k.PLASTIC,.006)
	k.box(0,.159,.266,.318,.038,.054,k.INK,k.PLASTIC)
	k.end_item()

static func accounts(k,r):
	k.tag_item("farm_ledger","Sổ thu chi và máy tính","office","accounts",r[3],SOURCE+"accounts")
	k.box(-.141,.039,0,.657,.078,.494,r[3],k.CLOTH,.007)
	for s in [-1,1]:
		var x=-.141+s*.16
		k.box(x,.086,0,.305,.043,.463,k.LINEN,k.CLOTH)
		for i in 6:k.box(x,.111,(i-2.5)*.051,.233,.006,.009,k.IRON)
	k.box(.397,.046,.137,.244,.092,.344,k.CORD,k.PLASTIC,.013)
	k.box(.397,.104,.012,.188,.036,.074,k.INK,k.PLASTIC)
	for j in 4:
		for i in 3:k.box(.339+i*.058,.098,.091+j*.056,.045,.022,.042,k.LINEN if i<2 else k.WINE,k.PLASTIC)
	k.end_item()

static func survey(k,r):
	k.tag_item("field_glasses","Ống nhòm và sổ đi rừng","office","field",r[3],SOURCE+"survey")
	k.box(-.006,.054,0,.724,.108,.489,r[3],k.CLOTH,.018)
	for s in [-1,1]:
		k.box(s*.131,.239,0,.225,.253,.42,k.IRON,k.METAL,.049)
		k.box(s*.131,.239,.19,.243,.271,.069,k.INK,k.METAL,.051)
		k.box(s*.131,.239,.229,.166,.176,.037,k.DENIM,k.CHINA,.033)
		k.box(s*.131,.239,-.246,.144,.155,.116,k.INK,k.METAL,.039)
	k.box(0,.244,0,.089,.069,.198,k.CORD,k.METAL)
	k.end_item()

static func map_board(k,r):
	k.tag_item("creek_sheet","Sơ đồ vùng suối","office","folded",r[3],SOURCE+"map_board")
	k.box(0,0,.045,2.034,1.271,.081,k.CORD,k.WOOD,.016)
	k.box(0,0,.096,1.91,1.171,.038,k.LINEN,k.CLOTH)
	for i in 16:
		var x=(i-7.5)*.109
		var y=roundi(sin(.58*i)*2.)*.077
		k.box(x,y,.124,.109,.635,.015,k.MOSS if i%4 else "8d944f",k.CLOTH)
		k.box(x,y,.136,.109,.113,.015,k.DENIM)
		if i%4==1:k.box(x,y+.162,.15,.059,.062,.027,k.WINE)
	k.end_item()

static func files(k,r):
	k.tag_item("binders","Hộp hồ sơ","office","filing",r[3],SOURCE+"files")
	for i in 5:
		var x=(i-2)*.198
		k.box(x,.238,0,.182,.476,.343,r[3] if i<3 else k.CORD,k.CLOTH,.009)
		k.box(x,.352,.178,.113,.146,.018,k.LINEN,k.CLOTH)
		k.box(x,.122,.18,.063,.059,.018,k.INK,k.METAL,.009)
	k.end_item()

static func turntable(k,r):
	k.tag_item("turntable","Máy hát đĩa","living","vinyl",r[3],SOURCE+"turntable")
	k.box(.102,.083,0,.735,.156,.489,k.WALNUT,k.WOOD,.014)
	k.box(.102,.166,0,.683,.026,.453,k.IRON,k.METAL)
	for j in 3:k.box(.049,.19+j*.002,0,.395-j*.084,.034,.228+j*.084,k.INK,k.PLASTIC)
	k.box(.049,.217,0,.111,.019,.104,r[3],k.CLOTH,.018)
	k.box(.378,.207,-.134,.107,.092,.114,k.SILVER,k.METAL,.016)
	k.box(.327,.25,.007,.046,.036,.329,k.SILVER,k.METAL)
	k.box(.285,.243,.147,.123,.054,.072,k.CORD,k.PLASTIC)
	k.box(-.449,.061,0,.307,.122,.371,k.HONEY,k.WOOD)
	for j in 5:k.box(-.446,.238,.12-j*.061,.299,.297,.052,[r[3],k.WINE,k.LINEN,k.DENIM,k.IRON][j],k.CLOTH)
	k.end_item()

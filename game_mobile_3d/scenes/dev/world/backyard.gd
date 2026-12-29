extends RefCounted
## Garden-facing side is local -Z. Preserve the 1.47 m utility opening
## and the line to the lane. Slots stay local to their inspector address.
const SOURCE="../../world/backyard.gd::"
# Local x, offset from rear sill, yaw. Kept separate from the generator
# so placing an object never perturbs a neighbour.
const LINES={
	"Elm-1":[-2.,3.4,7.,["e4d5af","9f4433","52708c"]],
	"Elm-7":[1.92,2.84,0.,["56797c","ceb691","f0e0ca"]],
	"Mill-3":[-1.4,3.81,-12.,["cc9354","6c7885","e7dcb5"]],
	"Ridge-3":[2.38,3.63,4.,["747847","e9ddbc","a75245"]],
	"Park-3":[-1.63,2.53,-6.,["d6e0cd","e6ad64","435b6d"]],
	"Laurel-2":[1.81,3.71,8.,["eedab1","a85b47","649c97"]]}
const GARDENS={
	"Laurel-3":[-2.46,3.61,0.,2],"Ridge-1":[-2.07,3.49,-7.,2],
	"Ridge-5":[-2.88,3.26,0.,2],"Elm-4":[-3.07,2.32,6.,1],
	"Elm-6":[1.6,3.42,0.,2],"Mill-0":[-2.21,2.82,0.,1],
	"Park-2":[-1.46,2.48,-8.,1],"Six-4":[-3.22,2.65,1.,1]}
const PICNIC={
	"Mill-2":[-1.7,3.41,8.],"Laurel-1":[3.04,3.21,90.],"Elm-2":[-2.6,3.58,-8.],
	"Elm-8":[1.36,3.91,17.],"Ridge-2":[-2.54,3.64,90.],"Ridge-4":[2.92,3.14,7.],
	"Oak-5":[-1.53,2.87,-9.],"Park-4":[1.52,3.12,0.],"Six-1":[-.65,2.88,90.],
	"Oak-4":[-3.38,3.06,3.]}
const SWINGS={
	"Elm-0":[2.71,3.92,2.],"Elm-5":[-3.11,3.73,-7.],"Laurel-0":[-2.47,3.82,0.],
	"Ridge-7":[3.76,3.48,4.],"Mill-1":[-1.32,3.92,7.],
	"Oak-2":[1.41,3.77,-6.],"Park-1":[-2.7,2.88,0.]}
const WAGONS={
	"Elm-0":[-2.19,1.61,14.],"Elm-3":[2.14,2.99,-24.],"Mill-3":[3.9,1.88,43.],
	"Ridge-1":[2.63,1.85,22.],"Elm-8":[-3.2,2.25,-16.],"Oak-6":[-.61,1.59,-14.],
	"Six-2":[-1.62,2.1,11.],"Laurel-4":[-3.61,2.12,19.]}
const KENNELS={
	"Ridge-6":[-3.88,2.95,-16.],"Ridge-0":[3.62,3.62,17.],"Oak-1":[2.68,2.58,13.],
	"Elm-9":[-3.37,2.31,-7.],"Mill-2":[3.29,2.65,6.]}
const POTTING={
	"Oak-3":[2.04,1.04,180.],"Mill-4":[-2.35,1.12,180.],"Six-3":[2.39,1.12,180.],
	"Elm-6":[-3.51,1.24,180.],"Laurel-3":[2.66,1.11,180.],"Ridge-5":[3.07,1.29,180.]}
static func dress(k):
	k.layer="outside"
	for prop in [[PICNIC,picnic],[SWINGS,swing],[WAGONS,wagon],[KENNELS,kennel],[POTTING,potting]]:
		if not prop[0].has(k.address):continue
		var spot=prop[0][k.address]
		k.at(spot[0],0,-k.depth-spot[1],spot[2])
		prop[1].call(k)
	if LINES.has(k.address):
		var args=LINES[k.address]
		k.at(args[0],0,-k.depth-args[1],args[2])
		laundry(k,args[3])
	if GARDENS.has(k.address):
		var args=GARDENS[k.address]
		k.at(args[0],0,-k.depth-args[1],args[2])
		kitchen_garden(k,args[3])
	k.at(0,0,0)
	if k.address in k.GALLEYS and not k.address in ["Oak-4","Ridge-7","Six-4"]:
		for i in 5:
			k.box(2.18,-.047,-k.depth-.33-i*.651,1.75,.128,.628,"ab9881",k.STONE,.012)
		k.box(2.18,2.632,-k.depth-.41,2.21,.12,.891,k.accent,k.RIB,.015)
		for s in [-1,1]:
			k.box(2.18+s*.99,2.39,-k.depth-.45,.084,.348,.084,k.WALNUT,k.WOOD,.01)
			k.box(2.18+s*.99,2.183,-k.depth-.343,.11,.082,.351,k.WALNUT,k.WOOD,.011)
	k.at(0,0,0)

# Body, length and palette slot. Denim, tees, bath towels and tea towels.
# Keep the same two ropes, post clearance and stable inspector slot.
const WASH={
	"Elm-1":["t0","d2","s1","b0","t2"],
	"Elm-7":["b1","t0","b2","t2","s0"],
	"Mill-3":["d1","t2","t0","s2","d1"],
	"Ridge-3":["t2","s1","d0","b1","s2"],
	"Park-3":["s1","b0","s2","t1","t0"],
	"Laurel-2":["b0","s1","t2","d2","b1"]}
const CUT={"d":Vector2(.526,1.04),"t":Vector2(.492,.734),"s":Vector2(.364,.528),"b":Vector2(.702,.982)}
const PEG_X=[-1.57,-.56,.0,1.14,1.43]
const CLIP=1.948
static func fold(address,i):
	return CLIP-CUT[WASH[address][i][0]].y*.47

static func laundry(k,cloth):
	k.tag_item("washline","Dây phơi sau nhà","utility","linen",cloth[0],SOURCE+"laundry","Sân sau")
	for s in [-1,1]:
		k.base(s*2.18,1.069,0,.162,2.138,.162,k.CEDAR,k.WOOD,.014)
		k.box(s*2.18,1.997,0,.196,.144,1.119,k.HONEY,k.WOOD,.01)
		k.box(s*2.18,.136,0,.263,.275,.265,"8a8279",k.STONE,.013)
		k.box(0,1.948,s*.38,4.45,.023,.023,k.CORD,k.CLOTH)
	for i in 5:
		var pattern=WASH[k.address][i]
		var style=pattern[0]
		var x=PEG_X[i]
		var z=.38 if i%2 else -.38
		var c=Color(cloth[int(pattern[1])])
		var width=CUT[style].x
		var joint=fold(k.address,i)
		var hem=CLIP-CUT[style].y
		var trim=c.lerp(Color("fff1ce"),.58) if c.v<.79 else c.darkened(.29)
		var shirt=style=="t" or style=="s"
		var denim=style=="d"
		# Overlap the hinge by a few mm. A stepped change of thickness
		# prevents coplanar faces in still mode and hides the pivot in gusts.
		k.box(x,(CLIP+joint)*.5,z,width,CLIP-joint+.012,.059,c,k.CLOTH)
		for side in [-1,1]:
			k.box(x+side*(width*.5-.061),1.953,z,.043,.144,.142,k.HONEY,k.WOOD,.007)
		if shirt:
			var sleeve=.107 if style=="s" else .139
			k.box(x,CLIP-.038,z,width*.44,.089,.075,trim,k.CLOTH)
			for side in [-1,1]:
				k.box(x+side*(width*.5+sleeve*.5-.005),CLIP-.107,z,sleeve,.207,.051,c,k.CLOTH)
				k.box(x+side*(width*.5+sleeve*.5-.005),CLIP-.195,z,sleeve,.04,.063,trim,k.CLOTH)
		elif denim:
			k.box(x,CLIP-.046,z,width+.007,.074,.074,c.darkened(.22),k.CLOTH)
			for side in [-1,1]:
				k.box(x+side*.133,CLIP-.19,z-.032,.156,.155,.018,c.darkened(.15),k.CLOTH)
		else:
			k.box(x,CLIP-.066,z,width+.01,.146,.078,c.darkened(.115),k.CLOTH)
		for side in ([-1,1] if denim else [0]):
			var panel=width*.435 if denim else width-.006
			var cx=x+side*.141
			k.box(cx,(joint+hem)*.5,z,panel,joint-hem+.012,.053,c,k.CLOTH)
			k.box(cx,hem+.014,z,panel+.006,.053,.068,trim,k.CLOTH)
			if style=="b":
				k.box(cx,hem+.142,z,panel,.053,.062,trim,k.CLOTH)
				k.box(cx,hem+.211,z,panel,.024,.062,trim,k.CLOTH)
	k.end_item()

static func kitchen_garden(k,count):
	k.tag_item("tomato_bed","Luống rau và giàn cà chua","utility","kitchen",str(count),SOURCE+"kitchen_garden","Sân sau")
	for row in count:
		var z=(row-(count-1)*.5)*1.758
		k.hit(0,.267,z,3.334,.534,.974)
		k.box(0,.102,z,3.21,.218,.828,"5b412e",k.BLOCK,.018)
		for side in [-1,1]:
			k.box(0,.136,z+.46*side,3.38,.252,.09,k.CEDAR,k.WOOD,.012)
			k.box(1.65*side,.136,z,.095,.252,.823,k.HONEY,k.WOOD,.013)
			if row==0:k.box(1.425*side,.79,z,.083,1.604,.09,k.OAK,k.WOOD,.009)
		if row==0:
			for j in 3:k.box(0,.65+j*.413,z,2.946,.049,.046,k.HONEY,k.WOOD,.007)
		for j in 5:
			var x=(j-2)*.585
			if row==0:
				k.box(x,.764,z,.082,1.14,.079,"526332",k.WOOD)
				for n in 4:
					var s=-1 if n%2 else 1
					var y=.449+n*.25+.059*sin(j+n)
					k.box(x+s*.088,y,z,.309,.147,.301,["749248","4d7438","608643"][(j+n)%3],k.CLOTH,.037)
					if (j+n)%3:
						k.box(x+s*.097,y-.083,z+s*.143,.143,.144,.141,"b43e25" if j%2 else "ce7436",k.CLOTH,.038)
			else:
				k.box(x,.341,z,.381,.29,.44,"59783c",k.CLOTH,.061)
				k.box(x,.496,z,.293,.114,.311,"84994c",k.CLOTH,.044)
	k.end_item()

static func picnic(k):
	k.tag_item("picnic_set","Bàn ăn ngoài trời","living","yard","slats",SOURCE+"picnic","Sân sau")
	var anchor=k.frame
	k.hit(0,.385,0,2.21,.77,1.866)
	for i in 5:k.box(0,.781,(i-2)*.194,2.28,.093,.185,k.HONEY,k.WOOD,.012)
	for s in [-1,1]:
		k.box(0,.47,.804*s,2.28,.093,.33,k.OAK,k.WOOD,.014)
		k.box(.784*s,.362,0,.154,.141,1.916,k.WALNUT,k.WOOD,.012)
		k.box(.784*s,.664,0,.135,.144,.938,k.CEDAR,k.WOOD,.008)
		for side in [-1,1]:
			k.frame=anchor.translated_local(Vector3(.784*s,.36,.436*side)).rotated_local(Vector3.RIGHT,-side*.538)
			k.box(0,0,0,.105,.776,.16,k.CEDAR,k.WOOD,.011)
			k.frame=anchor
			k.box(s*.868,.366,.441*side,.023,.059,.062,k.IRON,k.METAL,.006)
	k.box(.31,.84,0,.448,.024,.966,k.WINE,k.CLOTH,.006)
	for s in [-1,1]:
		k.box(.31,.764,.492*s,.448,.193,.026,k.WINE,k.CLOTH,.006)
		k.box(.31,.855,.344*s,.446,.009,.057,k.LINEN,k.CLOTH)
	k.end_item()

static func swing(k):
	k.tag_item("swing_frame","Xích đu đôi","utility","play","painted",SOURCE+"swing","Sân sau")
	var anchor=k.frame
	for s in [-1,1]:
		for j in [-1,1]:
			k.frame=anchor.translated_local(Vector3(s*1.69,1.157,j*.482)).rotated_local(Vector3.RIGHT,-j*.384)
			k.base(0,0,0,.137,2.468,.146,"486455",k.METAL,.018)
			k.frame=anchor
			k.box(s*1.69,.09,j*.919,.231,.171,.238,"8c8173",k.STONE,.016)
		k.box(s*1.69,1.064,0,.112,.103,1.129,"c55033",k.METAL,.01)
		k.box(s*1.69,2.31,0,.282,.261,.249,"c55033",k.METAL,.023)
		k.base(s*.761,.537,0,.734,.089,.343,k.HONEY,k.WOOD,.017)
		for j in [-1,1]:
			var x=s*.761+j*.298
			k.box(x,1.414,0,.041,1.777,.041,k.IRON,k.METAL,.006)
			k.box(x,2.233,0,.089,.172,.131,k.WALNUT,k.METAL,.01)
			k.box(x,.59,0,.082,.033,.077,k.IRON,k.METAL)
	k.box(0,2.329,0,3.581,.168,.167,"43584a",k.METAL,.015)
	k.end_item()

static func wagon(k):
	k.tag_item("pull_wagon","Xe kéo đồ chơi","utility","play","apple",SOURCE+"wagon","Sân sau")
	var anchor=k.frame
	k.hit(0,.19,0,1.043,.38,.647)
	k.box(0,.248,0,1.027,.079,.572,"9d3029",k.METAL,.017)
	for s in [-1,1]:
		k.box(.481*s,.339,0,.059,.155,.552,"bd4031",k.METAL,.014)
		k.box(0,.343,.275*s,1.011,.161,.051,"b63424",k.METAL,.014)
		k.box(0,.353,.303*s,.478,.036,.01,k.LINEN,k.METAL)
		k.box(.337*s,.122,0,.073,.068,.646,k.IRON,k.METAL)
		for j in [-1,1]:
			k.box(s*.336,.126,j*.294,.25,.25,.097,k.INK,k.METAL,.042)
			k.box(s*.336,.126,j*.348,.15,.15,.023,k.LINEN,k.METAL,.011)
			k.box(s*.336,.126,j*.365,.063,.063,.027,k.WINE,k.METAL,.009)
	k.frame=anchor.translated_local(Vector3(.741,.426,0)).rotated_local(Vector3.BACK,-.684)
	k.box(0,0,0,.051,.747,.056,k.IRON,k.METAL)
	k.box(0,.381,0,.088,.078,.312,k.INK,k.METAL,.014)
	k.frame=anchor
	k.end_item()

static func kennel(k):
	k.tag_item("dog_house","Nhà chó và bát nước","utility","pet",k.accent,SOURCE+"kennel","Sân sau")
	k.hit(0,.489,0,1.31,.979,1.347)
	k.box(0,.095,0,1.364,.185,1.41,k.WALNUT,k.WOOD,.016)
	k.box(0,.531,.59,1.2,.773,.113,k.CEDAR,k.WOOD,.008)
	k.box(0,.213,0,1.105,.084,1.131,k.WINE,k.CLOTH,.021)
	k.box(0,.888,-.62,1.201,.181,.143,k.CEDAR,k.WOOD,.013)
	for s in [-1,1]:
		k.box(.589*s,.54,0,.12,.817,1.237,k.CEDAR,k.WOOD,.01)
		k.box(.473*s,.537,-.612,.318,.797,.116,k.CEDAR,k.WOOD,.01)
		k.box(.336*s,.512,-.684,.078,.639,.084,k.LINEN,k.WOOD,.009)
	k.box(0,.829,-.682,.806,.092,.086,k.LINEN,k.WOOD,.009)
	for i in 5:k.box(0,.959+i*.092,0,1.516-i*.286,.107,1.677,k.accent,k.RIB,.008)
	k.box(1.022,.088,-.257,.394,.176,.369,"858982",k.METAL,.034)
	k.box(1.022,.178,-.257,.289,.012,.266,"496969",k.CHINA,.004)
	k.end_item()

static func potting(k):
	k.tag_item("potting_bench","Bàn ươm cây","utility","nursery","clay",SOURCE+"potting","Sân sau")
	k.hit(0,.45,0,2.141,.916,.876)
	for s in [-1,1]:
		for t in [-1,1]:
			k.box(.945*s,.432,t*.303,.122,.863,.119,k.WALNUT,k.WOOD,.009)
		k.box(.944*s,.214,0,.15,.108,.79,k.OAK,k.WOOD,.01)
	for j in 4:
		k.box(0,.877,(j-1.5)*.214,2.144,.088,.201,k.HONEY,k.WOOD,.009)
		k.box(0,.295,(j-1.5)*.142,1.741,.063,.134,k.CEDAR,k.WOOD,.008)
	for j in 6:
		var x=.391*(j%3)-.772 if j<3 else .242*(j-3)+.195
		var y=.923 if j<3 else .327
		var z=.109*sin(j*2.6)
		for level in 3:
			var size=.184+level*.039
			k.box(x,y+.044+.084*level,z,size,.089,size,"b6613b" if level<2 else "d28a54",k.BRICK,.008)
		k.box(x,y+.261,z,.194,.017,.194,"483426",k.BLOCK,.003)
		if j<2:
			k.box(x,y+.348,z,.054,.175,.063,k.MOSS,k.CLOTH)
			for s in [-1,1]:k.box(x+s*.073,y+.41+.032*s,z,.119,.093,.142,"7b953a",k.CLOTH,.017)
	for j in 3:
		k.box(.542,.958+j*.072,.07,.616,.066,.366,["62784a","cfad63","795633"][j],k.CLOTH,.023)
	k.end_item()

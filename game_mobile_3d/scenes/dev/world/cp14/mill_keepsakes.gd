extends RefCounted
## Mill Road, from the farm stand to the cut flower garden.
## Small wall pieces use the streamed decoration batches. Nothing permanently
## changes a furniture recipe, the inspector indices or the door swing.
const H=preload("household.gd")

static func fit(k):
	if "--prior-mill-interior" in OS.get_cmdline_user_args():return
	var old=k.frame
	var layer=k.layer
	k.layer="decor"
	match k.address:
		"Mill-0":_baker(k)
		"Mill-1":_pruitt(k)
		"Mill-2":_raines(k)
		"Mill-3":_dalton(k)
		"Mill-4":_wyatt(k)
	k.layer=layer
	k.frame=old

static func _pier(k):
	k.at(-1.879,0.,(k.bedroom_door()+k.flex_door())*.5,90.)

static func _baker(k):
	# The price slate comes in through the kitchen door after the stand closes.
	k.at(1.341,0.,-2.852,90.)
	H.frame(k,0,1.697,1.75,1.0625,"274748")
	H.motif(k,-.463,1.705,.076,["......g....","..g..gg..g.","...gggggg..",".rrrgggrrr.","rhhrgrrgrrr","rhrrrrrrrrr","rrrrrrrrrrr","rrrrrrrrrrr","rrrrrrrrrrr",".rrrrrrrrr.","..rrrrrrr.."],{"g":"b2cb72","h":"ffc899","r":"de5033"})
	H.motif(k,.397,1.701,.076,["###.###.....","..#.#.....#.","..#.###..###","###...#.#.#.","#.....#.#.#.","#.....#..###","###.###...#."],{"#":"ffedb7"})
	k.box(0,1.062,.103,1.875,.072,.206,k.CEDAR,k.WOOD)
	k.box(.404,1.122,.137,.237,.048,.05,k.LINEN,k.CLOTH)
	# A pocket apron sewn in the workroom, at the end of the counter.
	k.at(k.width-.1655,0.,.431,-90.)
	H.hooks(k,.836,2.047)
	for s in [-1.,1.]:
		k.box(s*.138,2.045,.109,.068,.062,.087,k.HONEY,k.WOOD)
		k.box(s*.138,1.93,.156,.063,.244,.032,k.LINEN,k.CLOTH)
	k.box(0,1.639,.158,.446,.351,.034,"396577",k.CLOTH)
	k.box(0,1.124,.158,.725,.68,.034,"396577",k.CLOTH)
	k.box(0,1.461,.18,.74,.067,.013,k.LINEN,k.CLOTH)
	k.box(0,1.225,.188,.413,.186,.028,"bd6749",k.CLOTH)
	for y in [.851,.916]:k.box(0,y,.18,.723,.04,.012,k.LINEN,k.CLOTH)
	k.at(1.179,0.,1.813-k.depth,-90.)
	_rail(k,.81)
	_towel(k,0,.55,.671,"527386",k.LINEN)
	H.cloth(k,2.18,-3.73,1.39,.704,"974032","e8ac6a")

static func _pruitt(k):
	# Pencil strokes by the child's door get higher over the years.
	k.at(-2.041,0.,-2.985,-90.)
	k.box(-.53,1.133,.031,.303,1.88,.062,k.HONEY,k.WOOD)
	for i in 18:
		var w=.164 if i%5==0 else .069
		k.box(-.386-w*.5,.274+i*.1,.066,w,.018,.009,k.WALNUT,k.CLOTH)
	for i in 4:
		k.box(-.601,[.90,1.06,1.23,1.38][i],.066,.136,.028,.009,k.WINE,k.CLOTH)
	# Two drawings of the playhouse on the way from the yard to the table.
	for i in 2:
		var x=.068+i*.522
		var y=1.63-i*.21
		k.box(x,y,.012,.466,.616,.024,k.LINEN,k.CLOTH)
		k.box(x,y+.269,.045,.071,.062,.042,k.DENIM,k.PLASTIC)
		var roof=["...r...","..rrr..",".rrrrr.","..yyy..","..ygy..","..ygy..","ggggggg"]
		var sun=["..yyy..",".yyyyy.",".yyyyy.","..yyy..",".......","...g..g","ggggggg"]
		H.motif(k,x,y-.026,.028,roof if i==0 else sun,{"r":"bf542f","g":"53705b","y":"ffb742"})
	# A shelf of family games between the fridge and the sitting room.
	k.at(3.958,0.,.081)
	H.ledge(k,1.36,1.525,.332)
	for i in 3:
		var w=[.844,.783,.649][i]
		k.box(-.141,1.595+i*.14,.168,w,.14,.308,["9c4134","df973c","345469"][i],k.CLOTH)
		k.box(-.19,1.595+i*.14,.327,w*.51,.067,.01,k.LINEN,k.CLOTH)
		k.box(.431,1.587+i*.124,.145,.194,.124,.194,["b24030","407463","d78536"][i],k.WOOD,.009)
	# A bath toy drying on the soap shelf, safely above the bath tap.
	k.at(-1.879,0.,1.88-k.depth,90.)
	H.ledge(k,1.155,1.326,.207)
	_bottle(k,.299,1.326,.297,"739990")
	k.box(-.171,1.368,.109,.345,.084,.15,k.WINE,k.PLASTIC)
	k.box(-.171,1.518,.109,.028,.253,.031,k.HONEY,k.WOOD)
	for i in 3:
		var w=.054*(3-i)
		k.box(-.161+w*.5,1.456+i*.067,.106,w,.067,.027,"eeb341",k.PLASTIC)
	H.cloth(k,-.027,3.877,1.62,1.54,"476977","dfa550")

static func _raines(k):
	# Two dog leads. Leave the front door landing and den approach open.
	_pier(k)
	H.hooks(k,1.231,1.861)
	for i in 2:
		var x=(i-.5)*.507
		var h=[.826,.63][i]
		var c=["9d4529","2c646c"][i]
		k.box(x,1.863,.142,.087,.087,.16,k.HONEY,k.WOOD)
		for s in [-1.,1.]:
			k.box(x+s*.094,1.846-h*.5,.16,.051,h,.051,c,k.CLOTH)
			k.box(x+s*.067,1.869,.16,.094,.046,.051,c,k.CLOTH)
		k.box(x,1.914,.16,.148,.05,.051,c,k.CLOTH)
		k.box(x,1.823-h,.16,.232,.056,.051,c,k.CLOTH)
		k.box(x-.094,1.746-h,.16,.066,.108,.06,k.SILVER,k.METAL)
		k.box(x-.069,1.689-h,.16,.112,.032,.043,k.SILVER,k.METAL)
		k.box(x-.027,1.714-h,.16,.028,.055,.046,k.SILVER,k.METAL)
	k.at(1.179,0.,1.801-k.depth,-90.)
	H.ledge(k,.963,1.74,.202)
	_bottle(k,-.24,1.74,.204,k.LINEN)
	_bottle(k,-.042,1.74,.305,"376460")
	_rail(k,.925)
	_towel(k,.196,.324,.504,"985740","ffc99e")
	H.cloth(k,.005,3.827,1.321,1.503,"805041","b98653")
	# Agility award beside a portrait on the dining room partition.
	k.at(5.272,0.,-.081,180.)
	H.frame(k,-.146,1.725,.797,.848,"d8bb89")
	H.motif(k,-.146,1.737,.076,[".aa....aa...",".aaa..aaa...",".aaaaaaaa...",".aaabbaaa...",".acabbaca...",".aaabbbaa...","..abbbbbbb..","..abbbbbba..","..daabbb....","..dddda.....","..aaaab.....",".aaaaabb...."],{"a":"52332b","b":"f7ecd5","c":"efaf5d","d":"9e4434"})
	for x in [.385,.518]:k.box(x,1.551,.027,.127,.431,.054,"395c97",k.CLOTH)
	k.box(.451,1.829,.042,.263,.303,.084,"426db6",k.CLOTH,.042)
	k.box(.451,1.829,.099,.191,.191,.036,"f4bc57",k.METAL,.014)

static func _dalton(k):
	# Fresh washing goes here on the way in from the side yard.
	k.at(1.341,0.,-4.146,90.)
	H.ledge(k,1.757,1.658,.334)
	for i in 5:
		var x=-.412 if i<3 else .408
		var h=1.723+(i%3)*.13
		k.box(x,h,.166,.697,.13,.302,["efe2c4","b3b597","6a8c8d","b4684f","ddb470"][i],k.CLOTH,.013)
		k.box(x+.217,h,.321,.063,.123,.008,"ffeecf",k.CLOTH)
	k.at(1.179,0.,1.849-k.depth,-90.)
	_rail(k,1.287)
	_towel(k,-.279,.498,.722,"648581",k.LINEN)
	_towel(k,.259,.415,.533,"cb8149","f8d67c")
	H.cloth(k,2.18,-4.981,1.442,.837,"5e705b","dbae77")
	# Parent and child oilskins by the kitchen on the way to the woodshed.
	k.at(k.width-.1655,0.,.139,-90.)
	for i in 2:
		var c=["395460","e8972f"][i]
		var top=2.02-.428*i
		var x=-.476+i*1.043
		var w=.654-i*.142
		var h=.965-i*.216
		k.box(x,top,.078,.081,.077,.156,k.CEDAR,k.WOOD)
		k.box(x,top-.058,.17,.229,.194,.049,c,k.CLOTH)
		k.box(x,top-.142-h*.5,.136,w,h,.124,c,k.CLOTH,.016)
		for s in [-1.,1.]:
			k.box(x+s*(w*.5+.069),top-.146-h*.308,.135,.138,.614*h,.107,c,k.CLOTH,.013)
		k.box(x,top-.399-h*.5,.201,w-.139,.046,.009,"ceaa69",k.CLOTH)
		k.box(x,top-.142-h*.5,.205,.046,h,.014,k.WALNUT,k.CLOTH)
		for j in 3:k.box(x,top-.254-j*.214,.219,.069,.063,.015,k.HONEY,k.METAL)

static func _wyatt(k):
	# Three bunches tied upside down out of direct sunlight.
	k.at(6.276,0.,-.081,180.)
	H.hooks(k,1.662,2.13)
	for i in 3:
		var x=(i-1)*.544
		var y=[1.653,1.488,1.586][i]
		k.box(x,2.132,.125,.065,.068,.128,k.HONEY,k.WOOD)
		k.box(x,(2.138+y)*.5,.158,.073,2.138-y,.067,"6d7940",k.CLOTH)
		k.box(x,2.009,.158,.117,.079,.105,k.LINEN,k.CLOTH)
		for j in 3:
			var dx=(j-1)*.122
			k.box(x+dx*.5,y+.128,.154,.174,.078,.078,"769246",k.CLOTH)
			k.box(x+dx,y+.052,.155,.055,.218,.058,"637239",k.CLOTH)
			k.box(x+dx,y-.077-(j%2)*.052,.164+(j%2)*.055,.141,.162,.147,["c08eaf","e3ad47","c96b46"][i],k.CLOTH,.013)
	# Pressed asters with sample slips for the cutting beds outside.
	k.at(1.341,0.,-2.678,90.)
	H.frame(k,0,1.665,1.122,1.309,"ebd9b1")
	H.motif(k,0,1.765,.076,["...bb.......","..bbbb......",".bbyybb.....","..bbbb..aa..","...bb..aaaa.","...g..aayyaa","...g...aaaa.","gg.gg...aa..",".gg.g...g...","..gggg.g..gg","....gggg.gg.",".....ggggg..","......gg....",".......g...."],{"g":"536942","b":"845070","a":"aa472d","y":"e89d39"})
	k.box(0,1.161,.08,.494,.11,.016,"b49b74",k.CLOTH)
	k.at(-1.879,0.,1.583-k.depth,90.)
	H.ledge(k,1.208,1.413,.221)
	_bottle(k,-.386,1.413,.342,"426d68")
	_bottle(k,-.178,1.413,.271,"b78c9a")
	k.box(.238,1.442,.123,.379,.058,.192,"7c9683",k.CHINA,.014)
	k.box(.245,1.519,.123,.253,.096,.138,"f6dbb5",k.CHINA,.021)
	H.cloth(k,-.47,1.952,1.251,2.66,"6c7770","dec095")

# The inner face of the wet wall is 1.179. Fixtures stay off the door leaf,
# the vanity's 0.42 m worktop overhang and the route to the bath.
static func _bottle(k,x,y,h,color):
	k.box(x,y+h*.5,.103,.154,h,.144,color,k.PLASTIC,.012)
	k.box(x,y+h+.032,.103,.093,.064,.084,k.IRON,k.PLASTIC)
	k.box(x,y+h*.455,.179,.104,.082,.009,"f1dcab",k.CLOTH)

static func _rail(k,w):
	for s in [-1.,1.]:
		k.box(s*(w*.5-.041),1.421,.066,.062,.077,.132,k.HONEY,k.METAL)
	k.box(0,1.421,.147,w,.049,.044,k.SILVER,k.METAL)

static func _towel(k,x,w,h,color,hem):
	k.box(x,1.431,.146,w,.074,.107,color,k.CLOTH,.008)
	k.box(x,1.398-h*.5,.178,w,h,.047,color,k.CLOTH)
	k.box(x,1.398-h*.24,.113,w,h*.48,.041,color,k.CLOTH)
	k.box(x,1.478-h,.206,w,.046,.01,hem,k.CLOTH)

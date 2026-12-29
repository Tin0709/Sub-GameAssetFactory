extends RefCounted
## Laurel cabin. Four pairs sleep heads out, ladders to the central walk.
## The long trunks sit under the porch windows and against the back wall.
const SOURCE="../../world/laurel_bunks.gd::"
const TICKS=["516e65","a85741","537289","ac803b"]
const BANDS=["e0b96e","dfc898","b9c8af","ece1ba"]
const GROUPS=["birch","fox","heron","bee"]
const PINE="935e37"
const CAP="b3814f"
const BARK="63422e"
const LOCK="504a40"

static func furnish(b):
	var save=b.frame
	var section=b.layer
	var old=b.furnishing_slot
	b.layer="decor"
	for i in 4:
		var side=-1 if i%2==0 else 1
		var row=-1 if i<2 else 1
		var angle=0. if row<0 else 180.
		b.furnishing_slot="laurel_"+GROUPS[i]
		b.at(side*4.543,0,row*2.153,angle)
		pair(b,i,side*row)
		b.at(side*2.808,0,row*2.896,angle)
		trunk(b,i)
		if row<0:
			b.at(side*2.808,0,-3.233)
			pegs(b,i)
		elif side<0:
			b.at(-2.822,.492,2.856,165.)
			journal(b)
		else:
			b.at(2.884,.492,2.873,171.)
			light(b)
	b.frame=save
	b.layer=section
	b.furnishing_slot=old

static func pair(b,i,s):
	b.tag_item("laurel_bunks","Giường tầng gỗ thông","bedroom",b.furnishing_slot,GROUPS[i],SOURCE+"pair","Giường trại")
	b.hit(0,1.089,0,1.226,2.178,2.298)
	b.hit(s*.686,1.077,.607,.149,2.154,.624)
	for x in [-.536,.536]:
		for z in [-1.062,1.062]:
			b.box(x,1.117,z,.146,2.234,.146,PINE,b.WOOD,.028,0.,true)
			b.box(x,2.241,z,.133,.027,.133,CAP,b.END)
	for level in 2:
		var deck=.348+1.189*level
		var tone=TICKS[i] if level==0 else TICKS[(i+1)%4]
		var band=BANDS[i] if level==0 else BANDS[(i+1)%4]
		b.box(0,deck-.079,0,1.161,.158,2.043,BARK,b.WOOD,.017)
		for edge in [-1,1]:
			b.box(0,deck+.223,edge*1.062,.934,.167,.131,CAP,b.WOOD,.016)
		b.box(0,deck+.093,0,1.066,.188,1.976,b.LINEN,b.CLOTH,.038)
		b.box(.016*s,deck+.272,-.714,.79,.179,.413,b.MILK,12*32+b.CLOTH,.048)
		# Woven field, turned-down edge and a broad squad-colour stripe.
		b.box(0,deck+.19,.315,1.091,.122,1.338,tone,10*32+b.CLOTH,.035)
		b.box(0,deck+.247,-.329,1.074,.055,.134,band,b.CLOTH,.016)
		b.box(0,deck+.245,.699,1.095,.027,.103,band,b.CLOTH,.005)
		if level==0 and i==1:
			b.box(0,deck+.323,.349,.798,.15,.338,"667d66",b.CLOTH,.036)
	# Outer guard spans the whole mattress. Inner rail ends at the ladder.
	b.box(-s*.537,2.036,0,.099,.155,2.054,CAP,b.WOOD,.017)
	b.box(s*.548,2.036,-.316,.111,.155,1.405,CAP,b.WOOD,.017)
	for z in [.361,.853]:
		b.box(s*.657,1.09,z,.105,2.18,.111,CAP,b.WOOD,.014,0.,true)
		for y in [.266,1.456]:
			b.box(s*.63,y,z,.218,.085,.09,LOCK,b.METAL,.008)
	for j in 6:
		b.box(s*.674,.271+.287*j,.607,.134,.079,.412,"b78a56",b.WOOD,.009)
	b.end_item()

static func trunk(b,i):
	b.tag_item("laurel_footlocker","Rương đồ trại sinh","bedroom",b.furnishing_slot,GROUPS[i],SOURCE+"trunk","Giường trại")
	b.hit(0,.249,0,1.174,.498,.625)
	b.box(0,.049,0,1.087,.098,.508,BARK,b.WOOD)
	b.box(0,.23,0,1.141,.314,.557,TICKS[i],b.METAL,.028)
	b.box(0,.383,0,1.16,.032,.579,LOCK,b.METAL)
	b.box(0,.445,0,1.167,.094,.588,TICKS[i],b.METAL,.029)
	for s in [-1,1]:
		b.box(s*.412,.266,.288,.073,.371,.037,BARK,b.WOOD,.006)
		b.box(s*.412,.348,.317,.104,.116,.029,"bb995e",b.METAL,.007)
	b.box(0,.226,.308,.267,.074,.074,LOCK,b.METAL,.009)
	b.box(.192,.339,.286,.167,.078,.018,b.LINEN,b.CLOTH)
	b.end_item()

static func pegs(b,i):
	# Freestanding rack rising from the back of each trunk.
	b.tag_item("laurel_peg_bar","Móc treo và khăn tắm","utility",b.furnishing_slot,GROUPS[i],SOURCE+"pegs","Giường trại")
	for x in [-.494,.494]:
		b.box(x,.925,0,.091,1.85,.123,BARK,b.WOOD,.008,0.,true)
	b.box(0,1.762,.071,1.227,.187,.099,PINE,b.WOOD,.015)
	for x in [-.388,0.,.388]:
		b.box(x,1.77,.174,.059,.071,.13,CAP,b.WOOD,.006)
	var at_x=-.388 if i==0 else .388
	b.box(at_x,1.418,.193,.31,.746,.088,BANDS[i],b.CLOTH,.028)
	b.box(at_x,1.112,.241,.307,.066,.026,TICKS[i],b.CLOTH)
	b.box(at_x+.073,1.517,.238,.107,.542,.035,"ebd4aa",b.CLOTH,.011)
	b.end_item()

static func journal(b):
	b.tag_item("laurel_press","Sổ ép lá trại hè","decor",b.furnishing_slot,"fern",SOURCE+"journal","Giường trại")
	b.box(0,.029,0,.543,.058,.328,"854334",b.CLOTH,.009)
	b.box(0,.063,0,.517,.018,.303,b.LINEN,b.CLOTH)
	b.box(0,.075,0,.019,.014,.305,BARK,b.CLOTH)
	for j in 3:b.box(-.126,.075,.06*j-.088,.164,.008,.016,"766551",b.CLOTH)
	b.box(.133,.076,0,.017,.009,.239,"66783a",b.CLOTH)
	for j in 4:
		var side=1 if j%2 else -1
		b.box(.133+side*.034,.082,-.088+.052*j,.074,.009,.042,"798a48",b.CLOTH)
	b.end_item()

static func light(b):
	b.tag_item("laurel_torch","Đèn pin và khăn quàng","utility",b.furnishing_slot,"camp",SOURCE+"light","Giường trại")
	b.box(.149,.048,-.041,.407,.096,.317,"b36b36",b.CLOTH,.03)
	b.box(.183,.112,-.041,.325,.053,.301,"d69846",b.CLOTH,.019)
	b.box(-.223,.062,0,.103,.117,.285,"324941",b.PLASTIC,.028)
	b.box(-.223,.074,.144,.153,.148,.086,"bd8142",b.PLASTIC,.032)
	b.box(-.223,.074,.192,.107,.109,.017,b.SILVER,b.CHINA,.008)
	b.box(-.223,.124,-.016,.043,.027,.066,LOCK,b.PLASTIC,.005)
	b.end_item()

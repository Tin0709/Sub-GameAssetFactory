extends "homestead.gd"
## Service apron opens west, next to the feed truck loop. The tank stays
## sealed; the bay houses a gravity chute, a beam scale and bag storage.
const SOURCE="../../world/feed_mill.gd::"
const ENAMEL="e8d9b7"
const SLATE="425458"
const ZINC="939c97"
const BAND="8f392b"
const TANK=-6.31

func build_lot(id:String,defer_fit:=false):
	super.build_lot(id,defer_fit)
	stops=[["Sân",0.,9.72],["Cân",1.87,.37],["Bao thức ăn",-1.72,-.43],["Phễu rót",0.,-.62],["Chân silo",4.56,-6.5]]
	yaw_stops=[0.,-90.,90.,0.,90.]
	shots=[["Silo",15.,8.72,23.,0,5.84,-2.],["Máy cân",1.19,1.57,.87,3.44,1.,-.61],["Gian chứa",-.79,1.6,2.13,-3.67,.81,-1.5],["Nóc và ống nạp",7.7,17.,4.51,0,13.5,TANK]]

func build_plan():
	trim=ENAMEL
	accent=SLATE
	paper="b7956b"
	layer="walls"
	at(0,0,0)
	box(0,-.083,0,9.08,.183,5.911,"9d907d",STONE,.011)
	for side in [-1,1]:
		facade(side*width,0,90.*side,depth,[[.0,2.05,1.31]])
		at(0,0,0)
		for z in [-depth,depth]:base(side*width,1.525,z,.361,3.05,.352,trim,WOOD)
		base(side*3.134,1.53,depth,2.249,3.06,.194,paint,WOOD)
		for i in 6:box(side*(2.14+.354*i),1.49,depth+.119,.082,2.932,.082,BAND,WOOD)
		base(side*1.918,1.473,depth,.187,2.943,.306,trim,WOOD)
	base(0,1.51,-depth,8.56,3.022,.216,paper,WOOD)
	box(0,2.875,depth,8.871,.312,.337,trim,WOOD,.017)
	cap()
	zone(-2.18,0,4.36,5.66,"Kho bao")
	zone(2.18,0,4.36,5.66,"Gian cân")

func build_entry():
	layer="roof"
	at(0,0,depth)
	for j in 4:box(0,2.966-j*.063,.177+j*.353,7.84,.126,.361,SLATE,RIB,.009)
	box(0,2.714,1.381,7.89,.188,.159,ENAMEL,WOOD,.018)
	box(0,3.291,1.357,4.968,.983,.18,BAND,WOOD,.018)
	for s in [-1,1]:
		box(s*1.761,3.24,.809,.184,1.185,.189,WALNUT,WOOD)
		box(s*1.761,3.552,1.065,.18,.13,.541,WALNUT,WOOD)
	word("HOLLOWAY",0,3.441,1.468,.072,ENAMEL,0.)
	word("FEED MILL",0,3.039,1.468,.036,ENAMEL,0.)
	box(0,2.669,.71,.517,.197,.338,BULB,CHINA,.034,1.091)
	emitter(0,2.356,1.17,5.18,1.56,3)
	layer="outside"
	for side in [-1,1]:
		base(3.54*side,1.332,1.19,.186,2.664,.199,WALNUT,WOOD,.013)
		box(3.54*side,.211,1.19,.39,.431,.39,ZINC,STONE,.016)
		box(2.987*side,1.355,.226,1.894,2.582,.136,BAND,WOOD,.013)
		for i in 6:box((2.209+i*.311)*side,1.341,.317,.289,2.483,.069,paint,WOOD)
		for y in [.173,2.53]:box(2.983*side,y,.379,1.861,.138,.088,ENAMEL,WOOD,.008)
		box(2.172*side,1.193,.432,.086,.412,.087,IRON,METAL,.01)
	box(0,-.076,1.273,6.57,.159,2.559,"aa9779",STONE,.006)

func build_wing():
	at(0,0,TANK)
	layer="outside"
	plate(.105,.45,2.991,"867d6c")
	# Convex strips approximate the circular toe without blocking the corners.
	hit(0,1.87,0,2.88,3.74,5.932)
	hit(0,1.87,0,5.932,3.74,2.88)
	hit(0,1.87,0,4.586,3.74,4.586)
	plate(1.455,2.25,2.81,"a5a494")
	layer="roof"
	for j in 7:
		plate(3.32+1.48*j,1.48,2.81,"bab5a5" if j%2 else "b4b2a5")
	for i in 10:plate(.615+i*1.335,.094,2.866,SLATE)
	plate(13.09,.3,2.899,BAND)
	plate(13.59,.7,2.81,ENAMEL)
	plate(14.079,.278,2.899,BAND)
	for i in 7:
		plate(14.37+.316*i,.316,3.033-.349*i,SLATE if i<6 else ZINC)
	plate(16.51,.237,.551,SLATE)
	box(0,16.886,0,.68,.554,.681,ZINC,METAL,.027)
	box(0,17.216,0,.812,.176,.829,SLATE,METAL,.013)
	for i in 4:
		at(0,0,TANK,90.*i)
		if i!=2:word("HF",0,11.916,2.849,.149,BAND,.0)
	at(0,0,TANK)
	for side in [-1,1]:
		box(side*.327,7.845,-3.07,.08,13.373,.083,SLATE,METAL,.009)
		for y in [1.56,7.,11.87,14.12]:box(side*.327,y,-2.899,.085,.112,.462,SLATE,METAL)
	for i in 37:box(0,1.296+i*.356,-3.08,.628,.058,.061,ZINC,METAL)
	box(-2.994,7.25,0,.352,14.62,.382,SLATE,RIB,.012)
	for j in 6:box(-2.89,1.42+j*2.242,0,.63,.148,.513,ZINC,METAL,.009)
	for j in 8:box(-2.944+.388*j,14.574+.287*j,0,.552,.413,.394,ZINC,METAL,.011)

func fit():
	fitted=true
	layer="decor"
	at(0,0,-2.09)
	tag_item("feed_hopper","Phễu đong cám","utility","chute","gravity",SOURCE+"fit","Kho bao")
	base(0,.147,0,1.54,.294,1.123,SLATE,METAL,.012)
	for s in [-1,1]:
		box(.648*s,1.37,0,.122,2.342,.135,BAND,METAL)
		box(.67*s,2.433,-.338,.146,.128,.653,IRON,METAL)
	for j in 5:
		box(0,1.61+j*.19,0,.399+j*.271,.195,.376+j*.194,ZINC,METAL,.009)
	box(0,2.545,0,1.659,.117,1.296,SLATE,METAL,.012)
	box(0,2.722,-.318,.539,.269,.664,SLATE,RIB,.01)
	box(0,1.401,0,.377,.276,.377,IRON,METAL,.011)
	box(.344,1.472,.174,.611,.069,.05,BAND,METAL)
	box(.619,1.472,.186,.106,.142,.102,BAND,PLASTIC,.01)
	box(0,.716,0,.704,.851,.567,LINEN,CLOTH,.039)
	box(0,1.158,0,.451,.128,.432,CORD,CLOTH,.017)
	box(0,1.225,0,.467,.042,.441,LINEN,CLOTH)
	end_item()
	at(3.58,0,0,-90.)
	tag_item("beam_scale","Cân bàn","utility","scale","lb",SOURCE+"fit","Gian cân")
	base(0,.143,0,1.476,.286,1.158,"3a6159",METAL,.018)
	box(0,.342,0,1.408,.133,1.082,ZINC,RIB,.014)
	box(0,.893,-.503,.198,1.548,.159,SLATE,METAL,.013)
	box(0,1.661,-.489,1.298,.312,.233,"376456",METAL,.013)
	box(0,1.694,-.364,1.153,.119,.042,ENAMEL,METAL)
	for i in 12:box(-.49+i*.09,1.668,-.337,.018,.066,.023,CORD,METAL)
	box(-.17,1.672,-.327,.13,.211,.093,BAND,METAL,.009)
	end_item()
	at(-3.425,0,-.788,90.)
	tag_item("feed_sacks","Bao thức ăn trên pallet","utility","pallet","oats",SOURCE+"fit","Kho bao")
	hit(0,.661,0,2.72,1.322,1.296)
	for x in [-1.22,0.,1.22]:box(x,.064,0,.149,.128,1.35,CEDAR,WOOD)
	for j in 6:box(0,.175,-.536+j*.214,2.771,.103,.192,HONEY,WOOD)
	for j in 4:
		for i in 3:
			if i==2 and j>=2:continue
			var x=(i-1)*.878
			var y=.355+j*.261
			box(x,y,0,.862,.263,1.226,LINEN if j%2 else "bf9e69",CLOTH,.046)
			box(x,y,.603,.477,.127,.046,BAND,CLOTH,.012)
			box(x,y,.628,.311,.068,.011,ENAMEL,CLOTH)
	end_item()

func age_lot():
	layer="story"
	at(0,0,depth+.42)
	for s in [-1,1]:
		box(s*2.984,1.544,0,1.42,.517,.087,WALNUT,WOOD,.012)
		word("EMPTY",s*2.984,1.544,.06,.036,ENAMEL,0.)
	layer="greenery"
	for j in 5:box(-4.19+j*.235,.129,.164,.34,.303+.151*sin(j),.364,MOSS,CLOTH)
	layer="wear"
	for j in 4:box(2.72+.1*j,.824+j*.15,-.041,.379,.091,.036,WALNUT,WOOD)

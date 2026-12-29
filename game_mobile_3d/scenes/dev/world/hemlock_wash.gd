extends "homestead.gd"
## Willow washhouse. Frosted high lights, paired showers and cedar drying benches.
const SRC_WILLOW="../../world/hemlock_wash.gd::"
const MALLARD="365d56"
const WILLOW="b6c8b8"
const PINE_TAR="5c4536"

func build_lot(id:String,defer_fit:=false):
	super.build_lot(id,defer_fit)
	stops=[["Hiên",0.,6.],["Phòng thay đồ",0.,.35],["Vòi sen",-3.11,-1.71],["Bồn rửa",-2.64,1.39],["Khăn tắm",2.29,1.35]]
	yaw_stops=[0.,0.,0.,180.,180.]
	shots=[["Willow",0.,10.,4.3,0.,.4,0.],["Hai dãy",0.,1.6,2.76,0.,1.28,-2.34],["Buồng tắm",-2.69,1.57,.43,-3.14,1.25,-2.52],["Bồn rửa",-1.65,1.48,.99,-2.69,1.16,2.86],["Khăn tắm",1.49,1.51,.64,2.69,1.19,2.81],["Vệ sinh",3.01,1.64,-.25,3.11,.86,-2.21]]

func build_plan():
	trim="c99358"
	paper="d3dcc9"
	accent=MALLARD
	var high=[[-1.6,1.63,1.975],[1.6,1.63,1.975]]
	envelope([[0.,1.74]],[[0.,1.12,2.031]],high,high)
	at(0,0,0)
	box(0,.011,0,8.353,.016,6.147,"a8b8ac",TILE)
	for s in [-1,1]:
		box(s*2.64,.47,3.042,2.99,.941,.067,WILLOW,TILE)
		box(s*2.64,.995,3.041,2.99,.111,.071,MALLARD,TILE)
	zone(-2.175,-1.625,4.35,3.25,"Vòi sen")
	zone(2.175,-1.625,4.35,3.25,"Buồng vệ sinh")
	zone(0,1.625,8.7,3.25,"Phòng thay đồ")
	cap()

func cladding(x:float,lo:float,hi:float,w:float)->void:
	if w<.001:return
	box(x,(hi+lo)*.5,0,w,hi-lo,.274,paint,WOOD,0.,0.,true)
	box(x,(hi+lo)*.5,-.152,w,hi-lo,.03,paper,BLOCK)
	if lo==0.:
		box(x,.459,.155,w,.918,.107,"827868",BLOCK)
		box(x,.949,.167,w,.107,.148,MALLARD,WOOD,.01)
	var bays=maxi(1,roundi(w/.386))
	var low=maxf(1.,lo)
	for j in bays:
		box(x+w*((.5+j)/bays-.5),(low+hi)*.5,.16,.059,hi-low,.061,"755036",WOOD,0.,0.,true)

func build_roofs():
	gable(0,0,4.87,3.802,3.225,1.6,MALLARD,8)
	for s in [-1,1]:
		at(s*4.46,0,0,s*90.)
		box(0,3.68,0,1.35,.721,.123,PINE_TAR,WOOD)
		for j in 4:box(0,3.406+j*.169,.097,1.394,.093,.143,trim,WOOD,.011)
	at(0,0,0)
	# Shallow tin sun hood braced off the entry posts.
	for i in 4:box(0,2.944-i*.089,3.59+i*.37,3.56,.166,.372,MALLARD,RIB,.012)
	box(0,2.603,4.938,3.611,.202,.128,trim,WOOD,.013)

func build_entry():
	layer="outside"
	at(0,0,0)
	box(0,-.056,3.895,3.4,.145,1.277,"948e7f",BLOCK,.013)
	for s in [-1,1]:
		at(0,0,0)
		base(s*1.51,1.302,4.413,.182,2.604,.183,PINE_TAR,WOOD,.012)
		box(s*1.51,.182,4.413,.288,.377,.284,"786d61",STONE,.01)
		box(s*1.51,2.57,4.093,.2,.196,1.549,trim,WOOD,.011)
		at(s*2.89,0,3.47)
		box(0,1.761,-.043,2.145,.87,.148,trim,WOOD,.017)
		box(0,1.761,.049,2.02,.747,.072,MALLARD,WOOD)
		word("WILLOW" if s<0 else "WASH",0,1.767,.098,.049,CREAM,0.)
		box(0,2.493,-.021,.439,.222,.241,IRON,METAL,.018)
		box(0,2.478,.131,.329,.149,.093,BULB,CHINA,.016,1.29)
	at(0,0,0)
	emitter(0,2.34,4.21,4.,1.,3)

func build_wing():
	layer="outside"
	at(0,0,-depth,180.)
	box(0,2.947,.536,9.74,.145,.151,IRON,METAL)
	for s in [-1,1]:
		box(4.*s,1.513,.551,.134,2.875,.14,IRON,METAL)
		box(4.*s,.13,.734,.155,.16,.481,IRON,METAL)
		for y in [.57,2.514]:box(4.*s,y,.382,.181,.084,.427,PINE_TAR,METAL)
	# Service manifold tucked under the shower line.
	box(2.11,1.05,.273,1.691,1.245,.232,MALLARD,METAL,.026)
	for s in [-1,1]:
		box(2.11+.395*s,1.05,.411,.756,1.133,.066,WILLOW,METAL,.015)
		box(2.11+.103*s,1.05,.479,.046,.233,.077,IRON,METAL)
		box(2.11+.51*s,.222,.311,.084,.46,.09,IRON,METAL)

func age_lot():
	layer="story"
	at(2.89,1.23,3.451)
	box(0,0,0,1.883,.454,.116,"8f432c",WOOD,.01)
	word("NO WATER",0,0,.073,.031,CREAM,0.)
	for x in [-.77,.77]:box(x,.24,0,.054,.168,.06,IRON,METAL)

func fit():
	fitted=true
	layer="decor"
	for i in 2:
		var x=1.21+i*1.9
		at(-x,.019,-2.227)
		preload("staff_props.gd").shower(self,"willow"+str(i),["528781","648097"][i])
		at(x,.019,-2.199)
		tag_item("willow_wc","Buồng vệ sinh","bath","stall"+str(i),"pine",SRC_WILLOW+"fit")
		hit(0,.362,-.172,.631,.724,1.11)
		wc_047()
		for s in [-1,1]:
			base(s*.862,1.063,.296,.087,2.126,2.257,MALLARD,METAL,.012)
			box(s*.862,2.118,.296,.122,.087,2.31,trim,WOOD,.011)
		box(.745,.91,.128,.16,.248,.224,IRON,METAL,.019)
		box(.63,.88,.128,.169,.203,.213,CREAM,CLOTH,.025)
		# Offset the opening away from the porch sightline.
		var side=-1. if i==0 else 1.
		var folds=7 if i==0 else 4
		for k in folds:box(side*(.793-k*.114),1.072,1.444+.039*(k%2),.116,1.804,.071,"79a199",METAL,.011)
		box(side*(.793-(folds-1)*.114),1.095,1.515,.047,.212,.089,IRON,METAL)
		hit(side*(.85-folds*.057),1.072,1.464,folds*.114,1.804,.11)
		box(0,2.112,1.436,1.806,.088,.109,IRON,METAL)
		end_item()
		at(-2.01-i*1.337,.019,2.65,180.)
		tag_item("willow_sink","Bồn rửa","bath","tap"+str(i),"porcelain",SRC_WILLOW+"fit")
		hit(0,.451,0,1.22,.902,.69)
		basin_top(0,0,1.257,.68,.897,.196,0.,.039,.661,.428)
		tap(0,.897,-.239)
		for s in [-1,1]:
			box(s*.459,.411,0,.091,.82,.118,MALLARD,METAL)
			box(s*.459,.722,0,.093,.114,.536,MALLARD,METAL)
		box(0,.364,.053,.087,.694,.087,SILVER,METAL)
		box(0,1.525,-.354,.914,.938,.111,trim,WOOD,.015)
		box(0,1.526,-.289,.795,.822,.047,"95b0b4",GLAZE)
		box(-.484,.944,.126,.158,.095,.109,CREAM,CHINA,.019)
		end_item()
	at(2.61,.019,2.583,180.)
	tag_item("willow_bench","Ghế thay đồ và dép","utility","changing","cedar",SRC_WILLOW+"fit")
	hit(0,.24,0,2.394,.48,.55)
	for x in [-.9,.9]:
		box(x,.225,0,.131,.439,.375,MALLARD,METAL,.011)
		box(x,.044,0,.201,.088,.531,MALLARD,METAL,.008)
	for j in [-1,0,1]:box(0,.444,.178*j,2.394,.09,.162,trim,WOOD,.015)
	for s in [-1,1]:
		box(.506+s*.11,.035,.257,.163,.069,.312,"39636c",PLASTIC,.022)
		box(.506+s*.11,.081,.289,.168,.068,.112,"d3984a",PLASTIC,.014)
	for i in 3:box(-.688,.534+.09*i,0,.573,.09,.387,CREAM if i!=1 else WILLOW,CLOTH,.024)
	end_item()
	at(2.61,.019,2.933,180.)
	tag_item("willow_towels","Móc treo khăn","bath","hooks","stripes",SRC_WILLOW+"fit")
	box(0,1.744,-.067,2.404,.146,.13,PINE_TAR,WOOD,.011)
	for i in 4:
		var x=-.889+i*.589
		box(x,1.753,.041,.066,.105,.144,SILVER,METAL)
		if i==1:continue
		var cloth=["d89944","","55888b","b45439"][i]
		box(x,1.323,.107,.411,.916,.068,cloth,CLOTH,.022)
		for j in 2:box(x,.947+j*.083,.147,.404,.038,.017,CREAM,CLOTH)
	end_item()

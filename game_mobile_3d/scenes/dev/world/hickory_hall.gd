extends "homestead.gd"
## Hickory Hall, east porch facing the camp council ring.
const COPPER="914632"
const CHOC="613d28"
const SPRUCE="295045"

func build_lot(id:String,defer_fit:=false):
	super.build_lot(id,defer_fit)
	stops=[["Hiên",0.,9.5],["Chuông",-2.7,8.6],["Phòng ăn",0.,1.25],["Bếp",1.83,-3.48]]
	yaw_stops=[0.,0.,0.,-75.]
	shots=[["Sơ đồ bàn",-.32,12.9,5.1,0.,.75,.2],["Hai dãy",0.,1.7,4.84,0.,1.12,-1.],["Quầy ăn",.75,1.56,2.73,0.,1.41,-3.15],["Bếp trại",-2.04,1.60,-3.46,.12,1.21,-4.57],["Thực đơn",-2.8,1.61,-.82,-3.63,1.66,-2.75],["Chuông",-1.5,1.44,9.53,-2.58,1.73,7.32],["Bữa trưa",-1.5,1.89,1.5,-3.96,.82,3.04]]

func build_plan():
	trim="deb778"
	accent=SPRUCE
	paper="ce9e69"
	var ends=[[-.62,2.29,1.01],[2.93,2.16,1.01]]
	envelope([[-4.26,3.63,.92],[0.,2.08],[4.26,3.63,.92]],[],ends,[[-2.93,2.16,1.01],[.62,2.29,1.01]])
	cap()
	zone(0,1.35,15.,7.7,"Phòng ăn")
	zone(0,-3.85,15.,2.7,"Bếp trại")
	for s in [-1,1]:
		for z in [-.66,3.04]:
			at(s*3.96,0,z)
			box(0,2.826,0,.074,.294,.074,IRON,METAL)
			box(0,2.655,0,.55,.112,.39,SPRUCE,METAL,.024)
			box(0,2.556,0,.404,.094,.266,BULB,CHINA,.016,1.6)
			emitter(0,2.43,0,4.6,.96,3)
	at(0,0,0)
	emitter(0,2.45,-3.44,6.,1.24,3)

func build_roofs():
	gable(0,0,8.07,5.82,3.24,2.71,COPPER,12)
	at(0,0,0)
	for i in 6:
		box(0,2.982-.068*i,5.613+.403*i,15.49,.177,.403,"783f32",RIB,.009)
	box(0,2.566,7.892,15.6,.206,.14,trim,WOOD,.012)
	# Square ventilator over the dining aisle, terracotta stepped cap.
	box(0,5.934,0,2.25,1.56,1.99,trim,WOOD)
	for j in 4:
		at(0,0,0,j*90.)
		var d=1. if j%2==0 else 1.13
		for k in 4:box(0,6.048+.146*k,d,1.56,.112,.187,SPRUCE,WOOD,.009)
	for k in 5:box(0,6.734+k*.169,0,2.97-k*.56,.199,2.89-k*.54,COPPER,TAR,.015)
	at(0,0,0)
	box(0,7.646,0,.106,.443,.106,IRON,METAL)
	box(0,7.886,0,.178,.164,.178,SUN,METAL,.015)
	# Galvanised range flue on western slope.
	box(0,4.015,-4.45,.812,1.77,.71,IRON,RIB,.024)
	box(0,4.91,-4.45,.971,.142,.867,SILVER,METAL,.013)
	for x in [-.32,.32]:box(x,5.073,-4.45,.076,.214,.539,INK,METAL)
	box(0,5.203,-4.45,1.058,.112,.929,IRON,METAL,.016)
	for s in [-1,1]:
		at(s*7.62,0,0,90.*s)
		box(0,4.048,0,1.741,1.243,.117,trim,WOOD)
		for i in 6:box(0,3.621+i*.17,.088,1.492,.14,.151,SPRUCE,WOOD,.012)

func build_entry():
	layer="outside"
	at(0,0,0)
	for i in 10:box(0,-.045,5.559+i*.222,15.052,.124,.219,"93603d" if i%3 else "996843",WOOD,.004)
	box(0,2.403,7.381,15.35,.241,.289,CHOC,WOOD,.017)
	for s in [-1,1]:
		for v in [1.73,4.71,7.22]:
			base(v*s,1.16,7.38,.247,2.322,.247,CHOC,WOOD,.014)
			box(v*s,.268,7.38,.385,.538,.385,"856e5e",STONE,.014)
			box(v*s,2.232,7.38,.418,.157,.42,trim,WOOD,.013)
		for span in [[3.22,2.731,7],[5.965,2.26,6]]:
			box(s*span[0],.879,7.38,span[1],.128,.171,trim,WOOD,.009)
			hit(s*span[0],.458,7.38,span[1],.916,.16)
			for i in span[2]:box(s*(span[0]+span[1]*((i+.5)/span[2]-.5)),.41,7.38,.103,.819,.103,CHOC,WOOD)
		box(1.744*s,1.916,7.585,.224,.351,.19,BULB,CHINA,.015,1.42)
		for y in [1.715,2.111]:box(1.744*s,y,7.585,.29,.075,.257,IRON,METAL,.012)
	emitter(0,2.07,6.98,5.,1.33,3)
	box(0,2.509,7.993,4.296,.673,.132,trim,WOOD,.018)
	box(0,2.509,8.076,4.142,.531,.068,SPRUCE,WOOD)
	word("HICKORY HALL",0,2.51,8.124,.05,CREAM,0.)

func build_wing():
	layer="outside"
	at(0,0,-depth,180.)
	for x in [-6.94,6.94]:
		box(x,1.5,.689,.159,3.,.149,IRON,METAL)
		for y in [.48,2.7]:box(x,y,.409,.191,.106,.633,IRON,METAL)
	box(0,3.015,.684,15.98,.141,.164,IRON,METAL)
	for x in [-3.,3.]:
		box(x,1.883,.18,1.649,.94,.144,CHOC,WOOD)
		for j in 6:box(x,1.545+.134*j,.312,1.51,.096,.141,IRON,METAL,.01)

	# Twin exchange cylinders behind the kitchen. The roof shelters
	# the regulator while the cage stays outside the preparation area.
	at(0,0,-depth,180.)
	base(0,.063,.831,2.187,.154,1.205,"92887a",BLOCK,.013)
	hit(0,.85,.843,2.,1.65,1.02)
	for s in [-1,1]:
		var x=s*.427
		box(x,.72,.794,.603,1.16,.62,"c1b9a1",METAL,.063)
		for y in [.27,1.147]:box(x,y,.794,.641,.069,.663,SILVER,METAL,.015)
		box(x,1.357,.794,.432,.128,.43,"b6b09d",METAL,.023)
		box(x,1.466,.794,.145,.113,.148,IRON,METAL,.01)
		box(x,1.549,.794,.22,.063,.223,RED,METAL,.009)
		for z in [.34,1.284]:box(.974*s,.889,z,.072,1.513,.072,IRON,METAL)
		for j in 5:box(s*(.157+j*.175),.91,1.274,.034,1.488,.042,IRON,METAL)
	for y in [.204,1.628]:box(0,y,1.284,2.02,.082,.089,IRON,METAL)
	box(0,1.711,.825,2.199,.113,1.263,SPRUCE,RIB,.017)
	box(0,1.047,1.341,.979,.352,.047,"873b25",METAL,.01)
	word("LP GAS",0,1.05,1.379,.026,CREAM,0.)
	box(0,1.479,.79,.859,.064,.064,IRON,METAL)
	box(0,1.479,.46,.069,.069,.734,IRON,METAL)

func age_lot():
	layer="story"
	preload("supper_tables.gd").after(self)
	at(4.26,0,depth+.329)
	for j in 3:box(0,1.139+.418*j,0,4.232,.223,.093,"956740",WOOD,.012)
	box(0,1.616,.103,2.466,.548,.128,"87412a",WOOD,.013)
	word("RATION LINE",0,1.625,.183,.032,CREAM,0.)

func fit():
	fitted=true
	preload("supper_tables.gd").furnish(self)
	preload("supper_kitchen.gd").furnish(self)
	layer="decor"
	at(-2.68,0,7.38)
	tag_item("hickory_bell","Chuông báo bữa","utility","porch","bell","../../world/hickory_hall.gd::bell")
	box(0,2.16,0,.081,.321,.084,IRON,METAL)
	for j in 4:box(0,2.02-.086*j,0,.198+.076*j,.092,.187+.074*j,"bb8938",METAL,.012)
	box(0,1.702,0,.556,.088,.529,"dfb052",METAL,.012)
	box(0,1.621,0,.11,.094,.108,IRON,METAL)
	box(0,1.32,0,.031,.531,.032,CREAM,CLOTH)
	box(0,1.062,0,.096,.109,.09,RED,CLOTH,.016)
	end_item()

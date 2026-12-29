extends "homestead.gd"
## The summer games and woodcraft shelter faces the picnic clearing.
const FIR_BEAM="6b4026"
const SUNWOOD="c89458"
const FOREST="264d44"
const CAMP_FLAGS=["c05239","e7b14e","467672","d9d3ad"]

func build_lot(id:String,defer_fit:=false):
	super.build_lot(id,defer_fit)
	stops=[["Sân",0.,6.5],["Bóng bàn",-1.56,1.2],["Góc mộc",1.66,.8],["Tỉ số",0.,-1.94]]
	yaw_stops=[0.,90.,-90.,0.]
	shots=[["Sơ đồ",0.,10.9,4.,0.,.7,0.],["Sân chung",.27,1.57,8.67,0.,1.32,-1.],["Bóng bàn",-1.32,1.81,2.42,-3.18,.73,0.],["Vợt",-2.39,1.19,1.61,-3.04,.825,.68],["Tỉ số",.2,1.61,-1.45,0.,1.49,-3.74],["Góc mộc",3.09,1.68,2.03,3.78,1.01,.35],["Giá đồ",3.24,1.14,-.37,3.78,.54,-2.16]]

func build_plan():
	layer="walls"
	at(0,0,0)
	box(0,-.143,0,12.45,.284,8.45,"868074",BLOCK,.012)
	for i in 32:
		box(0,-.036,-3.875+i*.25,12.12,.099,.248,["a16d44","a9754e","9b6845","a77148"][i%4],WOOD,.003)
	# North wind screen doubles as the camp games archive.
	box(0,1.48,-3.91,11.965,2.96,.135,FIR_BEAM,WOOD)
	for i in 40:
		box(-5.85+i*.30,1.48,-3.91,.298,2.96,.167,"99613d" if i%3 else "925a37",WOOD,0.,0.,true)
	hit(0,1.49,-3.91,12.,2.98,.17)
	for y in [.19,2.68]:
		box(0,y,-4.039,12.,.19,.122,FIR_BEAM,WOOD,.014)
		box(0,y,-3.781,12.,.19,.117,FIR_BEAM,WOOD,.014)
	zone(-3.55,0,4.9,8.,"Bóng bàn")
	zone(0,0,2.2,8.,"Nhà sinh hoạt")
	zone(3.55,0,4.9,8.,"Góc mộc")
	for x in [-5.84,-1.84,1.84,5.84]:
		for z in [-3.88,3.88]:
			base(x,1.438,z,.31,2.875,.31,FIR_BEAM,WOOD,.018)
			box(x,.238,z,.49,.483,.49,"8a7b68",STONE,.018)
			box(x,.536,z,.337,.121,.336,IRON,METAL,.01)
			box(x,2.721,z,.436,.194,.437,SUNWOOD,WOOD,.012)
			for side in [-1,1]:
				if x*side>5.:continue
				frame=Transform3D(Basis(Vector3.BACK,-.7854*side),Vector3(x+side*.501,2.437,z))
				box(0,0,0,.159,1.15,.193,"965d37",WOOD,.011,0.,true)
			at(0,0,0)
	for s in [-1,1]:
		box(0,2.957,s*3.88,12.66,.29,.335,FIR_BEAM,WOOD,.014)
		box(s*5.84,2.957,0,.314,.289,7.414,FIR_BEAM,WOOD,.014)
		# Leave the midpoint of the west bay clear for the access trail.
		for side in [-1,1]:
			var x=5.84*s
			var z=2.58*side
			base(x,.52,z,.152,1.02,2.194,"935832",WOOD,.01)
			box(x,1.046,z,.276,.111,2.3,SUNWOOD,WOOD,.014)
			for j in 7:box(x,.566,z-.91+.304*j,.18,.761,.038,FIR_BEAM,WOOD)
			box(x,.559,side*1.471,.251,1.113,.251,FIR_BEAM,WOOD,.014)
		box(3.84*s,.905,3.88,3.69,.14,.171,SUNWOOD,WOOD,.012)
		hit(3.84*s,.478,3.88,3.69,.956,.171)
		for j in 9:box((2.24+.4*j)*s,.428,3.88,.112,.85,.112,FIR_BEAM,WOOD,.006)
		emitter(3.18*s,2.57,0,5.29,1.21,3)

func build_roofs():
	layer="roof"
	at(0,0,0)
	# The rafters support a low hipped roof with an open underside.
	for i in 12:
		var a=6.72-i*.29
		var d=4.69-i*.39
		var y=3.185+i*.209
		for side in [-1,1]:
			box(0,y,side*(d-.195),a*2.,.29,.39,"42665b",RIB,.009)
			box(side*(a-.145),y,0,.29,.29,2.*d-.78,"3c6058",RIB,.009)
	box(0,5.59,0,6.68,.172,.294,FOREST,METAL,.018)
	for s in [-1,1]:
		box(0,3.068,4.71*s,13.49,.188,.105,SUNWOOD,WOOD,.014)
		box(6.742*s,3.068,0,.104,.188,9.34,SUNWOOD,WOOD,.014)
	for x in [-5.84,-3.18,0.,3.18,5.84]:
		box(x,3.163,0,.192,.177,8.372,"996541",WOOD,.012)
		if absf(x)>5.:continue
		for s in [-1,1]:
			frame=Transform3D(Basis(Vector3.RIGHT,.487*s),Vector3(x,4.163,s*2.087))
			box(0,0,0,.16,.172,4.715,FIR_BEAM,WOOD,.009)
		at(x,0,0)
		if absf(x)<5.:
			box(0,4.133,0,.174,1.851,.178,FIR_BEAM,WOOD,.012)
			box(0,2.94,0,.055,.373,.055,IRON,METAL)
			box(0,2.745,0,.459,.111,.459,FOREST,METAL,.015)
			box(0,2.616,0,.321,.156,.32,BULB,CHINA,.025,1.51)
		at(0,0,0)

func build_entry():
	layer="outside"
	at(0,0,0)
	for x in [-1.34,1.34]:
		box(x,2.94,4.429,.128,.133,.817,FIR_BEAM,WOOD,.011)
	box(0,2.873,4.848,3.528,.698,.145,SUNWOOD,WOOD,.02)
	box(0,2.873,4.939,3.398,.568,.052,FOREST,WOOD)
	word("SYCAMORE",0,2.878,4.98,.058,CREAM,0.)
	for s in [-1,1]:
		var last=Vector3(s*1.96,2.817,4.078)
		for i in 7:
			var x=s*(2.285+i*.52)
			var y=2.752-.232*sin(i*PI/6.)
			var flag=Vector3(x,y,4.078)
			var delta=flag-last
			frame=Transform3D(Basis(Vector3.BACK,atan2(delta.y,delta.x)),(flag+last)*.5)
			box(0,0,0,delta.length()+.017,.029,.024,"d4b783",CLOTH)
			at(0,0,0)
			last=flag
			if i==6:box(s*5.58,2.752,4.078,.37,.029,.024,"d4b783",CLOTH)
			for k in 3:box(x,y-.072-.112*k,4.083,.355-.105*k,.114,.038,CAMP_FLAGS[(i+s+2)%4],CLOTH)

func build_wing():
	layer="outside"
	at(0,0,-4.099,180)
	for s in [-1,1]:
		for j in 3:
			var x=s*(2.36+.931*j)
			box(x,1.787,-.091,.525,.714,.148,FIR_BEAM,WOOD)
			box(x,1.787,0,.773,.941,.076,SUNWOOD,WOOD,.009)
			box(x,1.787,.059,.684,.846,.062,CAMP_FLAGS[(j+s+2)%4],WOOD)
			word(str(1991+j+(3 if s==1 else 0)),x,1.529,.099,.022,FOREST if (j+s+2)%4 in [1,3] else CREAM,0.)
			for k in 3:box(x,1.769+.106*k,.099,.41-k*.126,.114,.033,FOREST,WOOD)

func age_lot():
	layer="story"
	at(0,1.48,-3.47)
	box(0,0,0,2.54,.632,.092,"88372c",WOOD,.012)
	word("ROLL CALL",0,0,.063,.038,CREAM,0.)
	for x in [-1.13,1.13]:
		box(x,.196,.057,.035,.035,.022,IRON,METAL)
		box(x,0,-.12,.107,.436,.165,FIR_BEAM,WOOD)

func fit():
	fitted=true
	layer="decor"
	at(0,1.527,-3.716)
	tag_item("camp_scores","Bảng điểm trại hè","utility","games","score","../../world/sycamore_pavilion.gd::scores")
	box(0,0,0,2.94,1.65,.177,SUNWOOD,WOOD,.016)
	box(0,0,.093,2.787,1.514,.057,"244440",WOOD)
	word("JULY 1996",0,.517,.136,.036,CREAM,0.)
	for s in [-1,1]:
		box(.672*s,-.178,.147,1.114,.83,.053,"1e3433",WOOD)
		word("FOX" if s<0 else "BEE",.672*s,.061,.19,.039,SUN,0.)
		word("09" if s<0 else "11",.672*s,-.343,.19,.058,CREAM,0.)
	box(0,-.776,.149,2.884,.094,.246,FIR_BEAM,WOOD,.009)
	box(-.95,-.71,.181,.118,.032,.033,CREAM,CHINA)
	end_item()
	preload("sycamore_play.gd").furnish(self)
	preload("sycamore_crafts.gd").furnish(self)

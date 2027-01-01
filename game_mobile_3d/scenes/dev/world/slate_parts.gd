extends "slate_site.gd"
## Conveyor spares and hydraulic repairs, open to the north machine court.
const PANEL_RED="88402f"
const RAIL_GREEN="364743"
const LANE_YELLOW="d59c42"

func build_lot(id:String,defer_fit:=false):
	super.build_lot(id,defer_fit)
	if defer_fit:mat.set_shader_parameter("bay_inner",Vector2(width-.28,depth-.37))
	stops=[["Sân giao hàng",0.,7.5],["Giữa kho",0.,1.74],["Con lăn",-1.509,1.061],["Gối đỡ",-3.427,-1.39],["Ống",-3.508,-.48],["Ê tô",3.674,.826],["Tủ đồ",3.76,-1.672],["Máy khoan",2.69,-1.58]]
	yaw_stops=[0.,0.,90.,0.,90.,-90.,-25.,0.]
	shots=[["Sân máy",-10.,5.,17.,0.,2.,1.],["Kho",.15,1.81,3.25,-2.,.83,-1.5],["Con lăn",-1.68,1.58,2.163,-3.655,.371,.876],["Gối đỡ",-2.199,1.479,-.571,-4.214,1.019,-3.064],["Ê tô",3.566,1.549,1.978,5.167,1.107,.45],["Ống",-3.705,1.479,.111,-5.55,.832,-.6],["Máy khoan",3.04,1.46,-.908,2.74,1.031,-3.036],["Góc sửa máy",-.52,1.62,2.11,3.612,1.,-2.52]]

func cladding(x:float,lo:float,hi:float,w:float)->void:
	if w<.001:return
	box(x,(lo+hi)*.5,0,w,hi-lo,.274,paint,RIB)
	box(x,(lo+hi)*.5,-.15,w,hi-lo,.028,paper,BLOCK)
	if lo==0.:
		box(x,.37,.146,w,.74,.078,"807663",BLOCK)
		box(x,.765,.16,w,.06,.096,"593c30",METAL)

func build_plan():
	trim="d6b982"
	accent=RAIL_GREEN
	paper="ab9d82"
	layer="walls"
	facade(-4.181,depth,360.,2.319,[[0.,2.77,1.32]])
	facade(4.181,depth,360.,2.319,[[.339,1.58]])
	facade(0,-depth,180.,width,[[3.6,2.1,1.8]])
	for s in [-1,1]:facade(s*width,0,s*90.,depth,[[-1.33,1.95,1.65],[1.42,1.95,1.65]])
	at(0,0,0)
	box(0,-.117,0,13.47,.26,8.48,"878274",BLOCK)
	for s in [-1,1]:
		for j in [-1,1]:
			base(s*width,2.12,j*depth,.376,4.24,.376,RAIL_GREEN,METAL,.014)
		base(s*width,3.62,0,.307,1.2,7.624,paint,RIB)
		base(s*4.181,3.62,4.,4.262,1.2,.304,paint,RIB)
		base(s*2.138,1.768,4.058,.196,3.536,.495,RAIL_GREEN,METAL,.01)
		for j in 4:box(s*2.138,.18+j*.34,4.316,.194,.168,.03,LANE_YELLOW,METAL)
		box(s*1.79,.022,.64,.086,.016,6.92,"cda051",ROAD)
	base(0,3.62,-4.,12.624,1.2,.307,paint,RIB)
	base(0,3.87,4.,4.1,.7,.324,RAIL_GREEN,METAL)
	# Tool outline rail left behind when the mill closed.
	box(.31,1.641,-3.782,3.747,1.246,.094,"64523d",WOOD,.011)
	for side in [-1,1]:box(.31,1.641+side*.594,-3.724,3.78,.077,.087,RAIL_GREEN,METAL)
	for i in 6:
		var x=-1.071+i*.545
		var length=.61-i*.039
		var c="42392e" if i in [1,2,5] else "a8a293"
		box(x,1.873-length*.5,-3.702,.087,length,.061,c,METAL)
		for s in [-1,1]:
			box(x,1.873-length*.5+s*length*.5,-3.7,.211,.094,.064,c,METAL)
			for t in [-1,1]:box(x+t*.081,1.873-length*.5+s*(length*.5+.064),-3.7,.051,.083,.064,c,METAL)
	rooms.append([Rect2(-width,-depth,13.,8.),0,"Kho phụ tùng"])
	layer="roof"
	for x in [-3.82,3.82]:
		for z in [-1.89,1.89]:
			lamps_at[0].append(Vector2(x,z))
			tag_item("shop_light","Đèn kho","light",str(x,"_",z),"tube","../../world/slate_parts.gd::tube")
			box(x,4.038,z,2.18,.343,.44,RAIL_GREEN,METAL,.01)
			for s in [-1,1]:box(x,3.823,z+s*.094,2.,.093,.124,BULB,CHINA,.01,1.45)
			emitter(x,3.31,z,6.2,1.63,1)
			end_item()

func build_roofs():
	layer="roof"
	at(0,0,0)
	# North-light monitor above two low iron slopes.
	for s in [-1,1]:
		for j in 4:
			var z=s*(4.025-j*.85)
			var y=4.29+.176*j
			box(0,(4.18+y)*.5,z,13.35,y-4.18,.85,"694636",BLOCK)
			box(0,y,z,14.04,.152,.85,"526461",RIB,.008)
			for e in [-1,1]:box(e*7.03,y-.052,z,.082,.225,.85,trim,METAL)
		box(0,4.229,s*4.47,14.12,.231,.134,RAIL_GREEN,METAL)
		for x in [-5.2,5.2]:box(x,4.529,0,2.95,.71,2.1,PANEL_RED,RIB)
		box(s*5.38,4.813,0,3.34,.151,2.13,"526461",RIB)
		box(0,5.14,s*1.056,7.39,.621,.079,"657979",METAL)
		for j in 9:box(-3.64+j*.91,5.14,s*1.104,.092,.62,.076,trim,METAL)
	box(0,4.818,0,7.45,1.27,2.06,RAIL_GREEN,RIB)
	box(0,5.497,0,7.94,.174,2.62,"405451",RIB,.013)
	box(0,5.594,0,7.79,.076,.245,"84826c",METAL)
	# Transverse chain block parked well clear of the delivery envelope.
	for y in [3.63,3.934]:box(0,y,-2.26,12.77,.07,.284,LANE_YELLOW,METAL)
	box(0,3.78,-2.26,12.76,.25,.095,"965929",METAL)
	for x in [-6.16,6.16]:box(x,3.404,-2.26,.397,.397,.421,RAIL_GREEN,METAL)
	box(4.68,3.568,-2.26,.529,.349,.447,RAIL_GREEN,METAL,.017)
	for x in [4.58,4.78]:box(x,3.,-2.26,.048,.884,.063,IRON,METAL)
	box(4.68,2.558,-2.26,.307,.293,.226,LANE_YELLOW,METAL,.016)
	box(4.68,2.329,-2.26,.067,.194,.088,IRON,METAL)
	box(4.612,2.246,-2.26,.202,.069,.088,IRON,METAL)
	box(4.538,2.296,-2.26,.061,.116,.088,IRON,METAL)
	for j in 7:box(0,3.614,3.72-j*.479,4.03,.099,.464,"938f7a",RIB)
	for s in [-1,1]:box(s*2.01,3.601,2.19,.105,.158,3.65,IRON,METAL)
	for x in [-2.47,2.47]:box(x,3.88,4.37,.115,.438,.49,RAIL_GREEN,METAL)
	box(0,3.867,4.642,5.43,.719,.19,trim,METAL,.018)
	box(0,3.867,4.752,5.246,.615,.041,RAIL_GREEN,METAL)
	word("PARTS",0,3.867,4.799,.069,CREAM,0.)

func build_entry():
	layer="outside"
	at(0,0,0)
	for i in 3:
		for j in 3:box(-1.75+i*1.75,-.061,4.733+j*.979,1.739,.166,.97,"998e78",BLOCK,.009)
		box(4.522,-.061,4.733+i*.979,2.13,.166,.97,"928776",BLOCK,.009)
	for s in [-1,1]:
		box(s*1.79,.029,5.693,.086,.014,2.91,"cc9d47",ROAD)
		base(s*2.42,.485,4.66,.182,.984,.182,LANE_YELLOW,METAL,.019)
		box(s*2.42,.766,4.66,.193,.117,.193,RAIL_GREEN,METAL)
	layer="roof"
	box(4.52,2.857,4.759,2.82,.146,1.579,RAIL_GREEN,RIB,.012)
	for s in [-1,1]:
		box(4.52+s*1.11,2.69,4.56,.107,.198,1.12,trim,WOOD)
	box(4.52,2.649,4.531,.64,.176,.279,IRON,METAL)
	box(4.52,2.546,4.531,.485,.068,.216,BULB,CHINA,.008,.64)
	emitter(4.52,2.43,4.531,3.62,.72,3)

func build_wing():
	layer="outside"
	at(0,0,-depth,180.)
	box(0,4.121,.469,13.78,.158,.183,"766352",METAL)
	for x in [-6.1,6.1]:
		box(x,2.027,.449,.145,4.054,.139,"736451",METAL)
		for y in [.45,2.13,3.86]:box(x,y,.338,.194,.116,.425,RAIL_GREEN,METAL)
		box(x,.114,.694,.172,.179,.529,RAIL_GREEN,METAL)
	box(-3.82,2.61,.31,1.264,.922,.359,RAIL_GREEN,METAL,.017)
	for i in 6:box(-3.82,2.318+i*.12,.512,1.147,.061,.141,"948e76",METAL)
	for x in [-4.18,-4.04]:box(x,1.085,.246,.071,2.17,.073,IRON,METAL)
	at(-4.14,0,4.207)
	box(0,2.89,0,3.326,.488,.101,"5c3125",METAL)
	word("SLATE RUN",0,2.89,.074,.046,"edcf8f",0.)

func age_lot():
	layer="story"
	at(-4.181,0,4.362)
	for j in 2:box(0,1.54+j*.551,0,3.236,.242,.082,"855635",WOOD,.008)
	box(0,1.844,.087,1.787,.542,.104,RAIL_GREEN,WOOD,.01)
	word("REPAIRS",0,1.844,.157,.035,CREAM,0.)

func fit():
	fitted=true
	preload("slate_parts_fit.gd").furnish(self)

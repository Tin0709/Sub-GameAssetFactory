extends "homestead.gd"
## Slate Run Stone • dispatch window overlooks the old scale.
func build_lot(id:String,defer_fit:=false):
	disconnected=defer_fit
	super.build_lot(id,defer_fit)
	if disconnected:emitters.clear()
	stops=[["Hiên",0.,5.45],["Lối giữa",0.,1.65],["Bàn cân",-1.18,.21],["Sổ cân",-3.44,-.849],["Góc nghỉ",1.42,.82],["Tủ ca",3.32,-1.287]]
	yaw_stops=[0.,0.,105.,180.,-90.,0.]
	shots=[["Nhà cân",8.,4.2,16.,0.,1.55,.82],["Bàn cân",-2.20,1.61,-.541,-3.4,.97,1.26],["Phiếu cân",-3.14,1.44,.398,-3.33,.92,1.14],["Góc nghỉ",1.04,1.62,2.31,3.217,1.,-.36],["Chậu rửa",1.156,1.572,-.508,3.25,1.,-2.56]]

# The last utility bill dates to 1989. Test the installed lamps in
# ArchitectureLab, but keep the abandoned world building disconnected.
var disconnected:=false
func condition(value:bool)->void:
	super.condition(value)
	if disconnected:mat.set_shader_parameter("power",false)

func light_windows()->void:
	super.light_windows()
	if disconnected:glass_mat.set_shader_parameter("room_glow",0.)

func build_plan():
	trim="475e58"
	accent="90492d"
	paper="d4c9a9"
	# Industrial sash without residential shutters and curtains.
	layer="walls"
	facade(0,depth,360.,width,[[-3.18,3.67,1.04],[0.,1.69],[3.23,2.59,1.14]])
	facade(0,-depth,180.,width,[[1.84,1.57,1.63]])
	facade(-width,0,-90.,depth,[[-1.51,1.75,1.37],[1.09,1.93,1.04]])
	facade(width,0,90.,depth,[[-1.29,1.78,1.14]])
	at(0,0,0)
	for side in [-1,1]:
		for end in [-1,1]:box(side*width,1.54,end*depth,.376,3.08,.376,trim,METAL,.013)
	box(0,-.125,0,12.19,.22,6.91,"776e60",BLOCK)
	box(0,-.022,0,11.65,.068,6.35,"978876",TILE)
	cap()
	zone(-2.95,0.,5.9,6.5,"Trực cân")
	zone(2.95,0.,5.9,6.5,"Phòng nghỉ")

func cladding(x:float,lo:float,hi:float,w:float)->void:
	if w<.001:return
	var h=hi-lo
	box(x,lo+h*.5,0,w,h,.274,paint,BLOCK)
	box(x,lo+h*.5,-.152,w,h,.03,paper,CLOTH)
	if lo==0.:
		box(x,.227,.156,w,.454,.066,"766b57",BLOCK)
		box(x,.48,.167,w,.052,.081,"786046",METAL)

func build_roofs():
	layer="roof"
	at(0,0,0)
	# Asymmetric stepped metal roof. A raised seam marks each sheet.
	for j in 8:
		var z=-3.325+j*.95
		var h=3.225+.126*j
		box(0,(3.03+h)*.5,z,12.15,h-3.03,.95,"716955",BLOCK)
		box(0,h,z,12.87,.183,.95,"405a57" if j!=4 else "526865",RIB,.009)
		for side in [-1,1]:box(side*6.438,h-.05,z,.074,.261,.95,"a3957a",METAL,.008)
	for s in [-1,1]:
		box(0,3.175 if s<0 else 4.03,s*3.817,12.921,.254,.105,"d3b887",WOOD,.011)
	# Vented stack above the sink and rain collector behind the clerk.
	box(2.33,3.47,-2.12,.766,.138,.754,"633e31",METAL,.013)
	box(2.33,3.822,-2.12,.427,.64,.397,IRON,METAL,.019)
	for j in 3:box(2.33,4.059+j*.093,-2.12,.542,.054,.517,"968f77",METAL)
	box(2.33,4.355,-2.12,.624,.093,.59,trim,METAL,.011)

func build_entry():
	at(0,0,0)
	layer="outside"
	# Longitudinal joint beside the canopy and transverse pours leading to
	# the dispatch counter. Retain a gap at the weighbridge rail.
	for j in 3:
		box(0,-.053,3.976+j*1.025,2.93,.16,1.018,"a1957d",BLOCK,.008)
		box(-3.34,-.053,3.976+j*1.025,3.733,.16,1.018,"998d75",BLOCK,.008)
	for j in 3:
		box(-3.54,-.059,6.887+j*.679,1.791,.16,.671,"988c78",BLOCK,.008)
	for x in [-1.56,1.56]:
		base(x,1.387,4.824,.167,2.78,.167,trim,METAL,.009)
		box(x,.206,4.824,.298,.421,.298,"75695a",BLOCK,.014)
		box(x,2.622,4.222,.19,.173,1.49,trim,METAL)
	box(-3.176,1.022,3.685,3.995,.123,.324,"774939",WOOD,.012)
	for x in [-4.72,-1.64]:box(x,.856,3.522,.108,.22,.297,IRON,METAL)
	layer="roof"
	box(0,2.828,4.321,3.722,.155,1.853,"6c4435",RIB,.017)
	box(0,2.714,5.154,3.764,.231,.108,"a36442",METAL)
	box(0,3.427,3.898,6.49,.876,.203,"683d31",WOOD,.017)
	box(0,3.427,4.019,6.293,.713,.061,"303f3b",METAL)
	word("SLATE RUN STONE",0,3.447,4.075,.061,"e7c58a",0.)
	box(-3.487,2.742,3.436,2.916,.312,.127,trim,METAL)
	word("SCALE OFFICE",-3.487,2.742,3.523,.03,CREAM,0.)
	box(0,2.677,4.,.544,.138,.277,IRON,METAL,.009)
	box(0,2.587,4.,.421,.06,.206,BULB,CHINA,.013,.66)
	emitter(0,2.45,4.,3.5,.7,3)

func build_wing():
	layer="outside"
	at(0,0,-depth,180.)
	box(0,3.027,.556,12.63,.156,.215,"654e3f",METAL,.008)
	for x in [-5.41,5.41]:
		box(x,1.521,.489,.132,3.04,.128,"645040",METAL)
		for y in [.51,2.63]:box(x,y,.33,.195,.108,.472,IRON,METAL)
	box(-2.81,1.446,.31,.72,.809,.312,"687572",METAL,.021)
	box(-2.81,1.446,.482,.591,.685,.056,"52625e",METAL)
	box(-2.596,1.416,.524,.06,.254,.045,IRON,METAL)
	for x in [-2.95,-2.73]:box(x,.571,.309,.065,1.14,.071,IRON,METAL)
	box(-2.81,1.979,.306,.068,.313,.072,IRON,METAL)
	# Exterior lockout notice survives both periods.
	at(5.217,0,depth+.164)
	box(0,1.512,0,.72,.59,.064,"76382b",METAL)
	word("1989",0,1.407,.049,.027,CREAM,0.)
	word("CLOSED",0,1.632,.049,.02,CREAM,0.)

func age_lot():
	layer="story"
	at(2.913,0,depth+.364)
	for i in 2:
		frame=Transform3D(Basis(Vector3.BACK,.105 if i else -.079),Vector3(3.23,1.396+i*.51,depth+.368))
		box(0,0,0,3.376,.194,.084,"855637" if i else "996844",WOOD,.012)
		for x in [-1.49,1.49]:box(x,0,.048,.033,.035,.015,IRON,METAL)
	at(-3.18,0,3.534)
	for x in [-.79,.79]:box(x,.84,0,.061,.309,.028,IRON,METAL)
	box(0,.697,.034,2.14,.41,.054,"47605d",WOOD,.009)
	word("WASH WATER",0,.697,.079,.029,CREAM,0.)

func fit():
	fitted=true
	preload("slate_office_fit.gd").furnish(self)

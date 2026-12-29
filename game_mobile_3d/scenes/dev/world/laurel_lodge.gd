extends "homestead.gd"
## Laurel, the eight-place trail crew bunkhouse above the council meadow.
const SOURCE="../../world/laurel_lodge.gd::"
const PITCH="304f43"
const CAMP_GOLD="eab858"
const CEDAR_SHADE="62432e"

func build_lot(id:String,defer_fit:=false):
	super.build_lot(id,defer_fit)
	stops=[["Hiên",0.,7.5],["Giữa nhà",0.,0.],["Giường bên trái",-2.68,-1.38],["Đèn pin",2.39,1.74],["Sổ ép lá",-2.687,1.86]]
	yaw_stops=[0.,0.,90.,-160.,180.]
	shots=[["Laurel",9.,5.41,16.,0.,2.,1.5],["Hai dãy",0.,1.63,2.887,0.,1.16,-2.7],["Giường tầng",-1.41,1.48,.237,-4.54,1.14,-2.136],["Sổ ép lá",-2.327,1.128,2.114,-2.833,.562,2.916],["Đèn pin",1.935,1.38,1.992,2.877,.536,2.888],["Lịch trực",0.,1.57,-1.68,0.,1.326,-3.5]]

func build_plan():
	trim="c79357"
	accent=PITCH
	paper="be915e"
	envelope([[-3.15,1.91,1.05],[0.,1.76],[3.15,1.91,1.05]],[[0.,1.96,1.812]],[[0.,1.64,1.25]],[[0.,1.64,1.25]])
	cap()
	zone(-2.7,0.,5.4,7.2,"Dãy bắc")
	zone(2.7,0.,5.4,7.2,"Dãy nam")

func cladding(x:float,lo:float,hi:float,w:float)->void:
	if w<.001:return
	var h=hi-lo
	box(x,lo+.5*h,0,w,h,.274,paint,WOOD,0.,0.,true)
	box(x,lo+.5*h,-.153,w,h,.034,paper,WOOD)
	var count_bays=maxi(1,roundi(w/.415))
	for j in count_bays:
		box(x+w*((j+.5)/count_bays-.5),lo+.5*h,.158,.052,h,.055,"72442b",WOOD,0.,0.,true)
	if lo==0.:
		box(x,.181,.179,w,.362,.082,"615449",BLOCK)
		box(x,.377,.177,w,.086,.119,trim,WOOD)
		box(x,.088,-.186,w,.176,.052,CEDAR_SHADE,WOOD)

func build_roofs():
	gable(0,0,5.99,4.155,3.238,2.285,PITCH,10)
	# Paired gable louvres, pitched brow over the central porch.
	for s in [-1,1]:
		at(s*5.51,0,0,90.*s)
		box(0,4.018,0,1.159,.796,.143,trim,WOOD,.018)
		box(0,4.018,.092,1.004,.671,.071,CEDAR_SHADE,WOOD)
		for j in 4:box(0,3.771+j*.164,.158,.988,.077,.123,PITCH,WOOD,.008)
		box(0,3.58,.071,1.327,.122,.286,trim,WOOD,.015)
	at(0,0,0)
	for i in 7:
		var x=(6.5-i)*.616
		var y=2.858+i*.211
		for s in [-1,1]:
			box(x*s,y,4.871,.616,.265,3.267,"365e53",TAR,.012)
			box(x*s,y-.041,6.52,.616,.238,.104,trim,WOOD,.011)
			if i>0:box(x*s,(y+2.69)*.5,6.114,.616,y-2.69,.128,"755037",WOOD)
	box(0,4.238,4.861,.248,.159,3.43,PITCH,METAL,.014)
	box(0,2.841,6.186,8.012,.261,.231,CEDAR_SHADE,WOOD,.014)
	box(0,3.302,6.252,3.147,.738,.156,trim,WOOD,.018)
	box(0,3.302,6.348,2.983,.597,.085,PITCH,WOOD,.009)
	word("LAUREL",0,3.304,6.402,.067,"ffe4a6",0.)
	for s in [-1,1]:box(1.347*s,3.3,6.41,.092,.091,.047,CAMP_GOLD,METAL)
	box(0,3.946,6.229,.172,.257,.079,trim,WOOD)
	for i in 3:box(0,3.806+i*.127,6.281,.707-i*.23,.129,.058,CAMP_GOLD,WOOD)

func build_entry():
	layer="outside"
	at(0,0,0)
	for i in 10:
		box(0,-.059,3.92+i*.244,8.276,.158,.24,"99673f" if i%3 else "a67349",WOOD,.004)
	for s in [-1,1]:
		for x in [1.465*s,3.888*s]:
			base(x,1.39,5.966,.221,2.784,.221,CEDAR_SHADE,WOOD,.013)
			box(x,.21,5.966,.342,.422,.356,"857362",BLOCK,.014)
			box(x,2.584,5.966,.303,.243,.323,trim,WOOD,.009)
		box(2.676*s,.883,5.966,2.306,.135,.179,trim,WOOD,.011)
		hit(2.676*s,.476,5.966,2.304,.952,.166)
		for i in 6:box((1.803+i*.35)*s,.442,5.966,.083,.813,.087,CEDAR_SHADE,WOOD,.006)
		box(s*3.87,2.628,4.913,.189,.173,2.462,CEDAR_SHADE,WOOD)
		box(1.46*s,2.323,4.012,.073,.096,.483,IRON,METAL)
		box(1.46*s,2.063,4.213,.228,.339,.206,BULB,CHINA,.018,1.37)
		for y in [1.867,2.266]:box(1.46*s,y,4.213,.316,.096,.294,IRON,METAL,.011)
	emitter(0,2.03,4.66,4.52,1.12,3)
	# Low boot stand and three pairs of rubber boots.
	at(2.72,0,4.365)
	tag_item("laurel_boot_rack","Kệ ủng đi rừng","utility","porch","boots",SOURCE+"porch")
	hit(0,.294,0,1.659,.568,.466)
	for x in [-.745,.745]:box(x,.263,0,.119,.514,.447,CEDAR_SHADE,WOOD,.01)
	for y in [.118,.531]:box(0,y,0,1.689,.081,.49,trim,WOOD,.013)
	for i in 3:
		for s in [-1,1]:
			var x=(i-1)*.514+s*.094
			var tint=[PITCH,"824336","4a5051"][i]
			box(x,.218,.026,.137,.106,.313,tint,PLASTIC,.021)
			box(x,.348,-.051,.132,.195,.156,tint,PLASTIC,.009)
			box(x,.447,-.051,.106,.018,.117,"392e25",PLASTIC)
	end_item()

func build_wing():
	layer="outside"
	at(0,0,-depth,180)
	box(0,3.043,.538,11.85,.109,.175,"524b40",METAL)
	for x in [-4.91,4.91]:
		box(x,1.476,.517,.124,2.98,.121,"665e51",METAL)
		for y in [.384,2.688]:box(x,y,.364,.164,.096,.409,IRON,METAL)
		box(x,.137,.738,.146,.145,.48,"665e51",METAL)
	at(-1.41,0,depth+.203)
	box(0,1.593,0,.593,.388,.084,PITCH,METAL,.012)
	word("08",-0.,1.594,.059,.041,CREAM,0.)

func age_lot():
	layer="story"
	at(-3.15,0,depth+.392)
	for i in 2:
		box(0,1.36+i*.594,0,2.386,.208,.086,"8c623e",WOOD,.012)
		for x in [-1.,1.]:box(x,1.36+i*.594,.051,.032,.031,.019,IRON,METAL)
	box(0,1.681,.062,1.58,.538,.077,"903d2a",WOOD,.011)
	word("FIRST AID",0,1.683,.113,.026,CREAM,0.)

func fit():
	fitted=true
	preload("laurel_bunks.gd").furnish(self)
	layer="decor"
	at(0,.54,-3.361)
	tag_item("laurel_trail_board","Bảng phân ca","utility","duty","roster",SOURCE+"trail_board")
	box(0,.786,0,1.714,.706,.112,CEDAR_SHADE,WOOD,.016)
	box(0,.786,.069,1.609,.612,.052,PITCH,WOOD)
	word("TRAIL CREW",0,.94,.113,.022,CREAM,0.)
	for j in 3:
		var x=(j-1)*.463
		box(x,.667,.113,.374,.269,.021,"dec598",CLOTH)
		for k in 3:box(x,.713-k*.058,.128,.179+.044*((j+k)%3),.017,.012,CEDAR_SHADE,CLOTH)
		box(x,.776,.131,.048,.044,.017,"9b422d",METAL)
	end_item()

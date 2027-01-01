extends RefCounted
## Beltless field pump on a welded sled. Local -Z faces the road.
const FRAME="343a38"
const RUST="704133"
const RED="ab4533"
const IRON="516363"
const STEEL="939b8f"
const BLACK="262929"
const BRASS="c39855"

static func build(k)->void:
	var root:Transform3D=k.frame
	# Runners, transverse beds, socketed hoops and rubber grip sleeves.
	for s in [-1.,1.]:
		k.box(s*.718,.043,0,.084,.086,1.1,FRAME,k.METAL)
		k.box(0,.079,s*.193,1.365,.088,.108,"434640",k.METAL)
		k.box(s*.718,1.145,0,.07,.07,1.014,FRAME,k.METAL)
		k.box(0,1.145,s*.472,1.383,.066,.066,FRAME,k.METAL)
		k.box(s*.718,1.145,0,.08,.082,.385,BLACK,k.TAR)
		for t in [-1.,1.]:
			k.box(s*.718,.598,t*.472,.067,1.033,.067,FRAME,k.METAL)
			k.box(s*.718,.141,t*.472,.078,.12,.079,RUST,k.METAL)
	# A dark oil pan, red crankcase and finned cylinder below the saddle tank.
	k.box(-.317,.168,0,.643,.096,.52,"493d34",k.METAL)
	k.box(-.329,.407,0,.568,.394,.527,"843629",k.METAL,.025)
	k.box(-.301,.681,.008,.339,.193,.363,BLACK,k.METAL)
	for row in 4:
		k.box(-.301,.625+.044*row,.008,.411,.023,.42,"72726a",k.METAL)
	k.box(-.286,.883,.019,.67,.236,.61,RED,k.METAL,.038)
	k.box(-.286,.853,.019,.681,.028,.622,"ce6742",k.METAL)
	k.box(-.395,1.01,.057,.134,.04,.134,"858277",k.METAL)
	k.box(-.395,1.041,.057,.147,.043,.144,BLACK,k.PLASTIC)
	k.box(-.316,.926,-.289,.388,.062,.012,"e0bf85",k.METAL)
	k.box(-.452,.926,-.297,.076,.044,.009,"763b2d",k.METAL)
	# Rear muffler with a heat shield and a turned-down dark tail.
	k.box(-.532,.579,.294,.091,.191,.185,"64473b",k.METAL)
	k.box(-.355,.597,.382,.517,.192,.147,FRAME,k.METAL,.025)
	for j in 5:
		k.box(-.54+j*.091,.6,.461,.046,.109,.016,"74716a",k.METAL)
	k.box(-.147,.465,.382,.084,.167,.084,BLACK,k.METAL)
	# Octagonal starter shroud and the recessed louvered face.
	k.frame=root.translated_local(Vector3(-.33,.437,-.325))
	k.box(0,0,0,.481,.481,.145,RED,k.METAL,.032)
	k.frame=k.frame.rotated_local(Vector3.BACK,PI*.25)
	k.box(0,0,0,.398,.398,.131,"973d2d",k.METAL)
	k.frame=root.translated_local(Vector3(-.33,.437,-.325))
	k.box(0,0,-.081,.383,.385,.044,"6d3127",k.METAL,.013)
	for i in range(-2,3):
		k.box(0,.069*i,-.106,.352-.044*absf(i),.039,.017,BLACK,k.METAL)
	k.box(0,0,-.126,.129,.132,.042,"bd5235",k.METAL,.012)
	k.box(0,0,-.151,.063,.063,.016,"edd198",k.METAL)
	k.box(.195,.271,.005,.052,.112,.059,"774232",k.METAL)
	k.box(.195,.339,.005,.164,.047,.071,BLACK,k.PLASTIC)
	k.frame=root
	# Coupler and split cast-iron volute. A separate priming plug sits on top.
	k.box(.041,.431,0,.225,.179,.184,BLACK,k.METAL)
	for x in [-.027,.115]:
		k.box(x,.431,0,.058,.235,.249,STEEL,k.METAL)
	k.box(.391,.173,0,.491,.107,.495,FRAME,k.METAL)
	k.box(.387,.433,0,.541,.482,.404,IRON,k.METAL,.041)
	k.box(.388,.449,.021,.414,.547,.36,"617270",k.METAL,.028)
	k.box(.404,.43,-.215,.425,.396,.073,"3d504f",k.METAL,.022)
	k.box(.404,.43,-.265,.311,.285,.056,"76807a",k.METAL,.017)
	for x in [.233,.574]:
		for y in [.282,.578]:
			k.box(x,y,-.263,.041,.041,.036,STEEL,k.METAL)
	k.box(.43,.763,.02,.215,.299,.229,IRON,k.METAL,.024)
	k.box(.43,.931,.02,.139,.054,.142,BRASS,k.METAL)
	k.box(.43,.977,.02,.083,.045,.085,"89633b",k.METAL)
	# Concentric stepped ferrules. Last faces mate to both 170 mm hoses.
	for s in [-1.,1.]:
		var y=.43 if s>0. else .84
		k.box(.43,y,s*.241,.19,.19,.399,IRON,k.METAL,.021)
		k.box(.43,y,s*.351,.279,.28,.054,FRAME,k.METAL,.015)
		k.box(.43,y,s*.394,.257,.257,.038,STEEL,k.METAL)
		k.box(.43,y,s*.49,.17,.17,.12,BRASS,k.METAL)
		k.box(.43,y,s*.487,.206,.206,.031,"987348",k.METAL)

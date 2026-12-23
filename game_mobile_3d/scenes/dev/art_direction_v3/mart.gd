extends "res://scenes/dev/art_direction_v3/house.gd"

const Pane=preload("res://scenes/dev/art_direction_v3/pane.gdshader")
const PUMPKIN:="e6612d"
const JADE_GREEN:="205644"
const DAIRY=["d75439","d9b24b","689773","468492","e8d1a6","b16f41"]
var glass:Node3D

func signboard() -> void:
	box(17,3.59,.178,8.244,1.434,.287,PUMPKIN,.05)
	box(17,3.717,.349,8.004,1.178,.113,JADE_GREEN,.025)
	var symbols={
		"Q":[14,17,17,17,21,18,13],"U":[17,17,17,17,17,17,14],
		"I":[7,2,2,2,2,2,7],"C":[15,16,16,16,16,16,15],
		"K":[17,18,20,24,20,18,17],"M":[17,27,21,21,17,17,17],
		"A":[14,17,17,31,17,17,17],"R":[30,17,17,30,20,18,17],
		"T":[31,4,4,4,4,4,4]}
	var step:=.114
	var cursor:=14.49
	for ch in "QUICK MART":
		if ch==" ":
			cursor+=step*2.3
			continue
		var w:int=3 if ch=="I" else 5
		for i in w:
			for j in 7:
				if symbols[ch][j] & (1<<(w-1-i)):
					box(cursor+step*i,4.59-j*step,.461,step,step,.116,"fff1c6")
		cursor+=step*(w+1.35)
	for i in 3:
		block(Vector3(13.419+.245*i,4.30,.474),Vector3(.218,.763,.121),Color([IVORY,PUMPKIN,PUMPKIN][i]),Basis(Vector3.BACK,-.45),.01)

func facade() -> void:
	for i in 5:
		for x in [10.52,23.48]:
			box(x,.005+i*.619,0,1.044,.612,.264,shade(Color(IVORY),rng.randf_range(.89,1.03)),.012)
	for i in 3:
		var y:float=[3.096,3.523,3.974][i]
		var h:float=[.427,.451,.66][i]
		for j in 14:box(10.5+j,y,0,.998,h,.265,[PUMPKIN,JADE_GREEN,IVORY][i],.009)
	for side in [-1,1]:
		var x:float=17+side*3.576
		box(x,0,0,4.83,.764,.259,IVORY,.023)
		box(x,.726,.033,4.85,.109,.39,"cfb393",.018)
		for j in 5:box(17+side*(1.185+j*1.195),.8,0,.086,2.297,.173,FRAME,.014)
		for y in [.804,2.414,3.042]:box(x,y,.008,4.822,.09,.169,FRAME)
		box(17+side*1.175,0,.036,.155,3.079,.236,FRAME,.021)
		box(17+side*2.448,2.786,.238,.983,.272,.407,FRAME,.024)
		box(17+side*2.448,2.752,.276,.856,.19,.382,GLOW,.022)
	box(17,2.469,0,2.338,.632,.18,FRAME)
	box(17,2.622,.093,2.18,.353,.036,"7a8982")
	signboard()

func glazing() -> void:
	var regular=mat
	glass=start("ShopfrontGlass")
	mat.shader=Pane
	mat.set_shader_parameter("fade",1.)
	for side in [-1,1]:box(17+side*3.576,.82,0,4.78,2.235,.034,"b7c4c3")
	flush()
	mat=regular
	for side in [-1,1]:
		var panel:=start("Slider")
		doors.append(panel)
		var x:float=17+side*.566
		for i in [-1,1]:box(x+.52*i,0,.09,.084,2.46,.108,FRAME,.015)
		for y in [.012,2.346]:box(x,y,.09,1.128,.12,.105,FRAME,.018)
		box(17+.143*side,1.03,.179,.079,.426,.106,"d2bda0",.015)
		var frame_mat=mat
		start("SlidingPane")
		mat.shader=Pane
		mat.set_shader_parameter("fade",1.)
		box(x,.1,.09,1.04,2.289,.018,"bbded5")
		flush()
		group.reparent(panel,false)
		mat=frame_mat

func products(x:float,z:float,n:int,levels:int) -> void:
	var w:float=n*.231+.105
	var high:float=.102+.374*levels
	hit(x,0,z,w,high,.785)
	box(x,.032,z,w,.113,.787,FRAME)
	for side in [-1,1]:box(x+side*(w*.5-.029),.057,z,.064,high,.757,"9c816d",.018)
	for i in levels:
		var y:=.151+i*.374
		box(x,y-.083,z,w,.083,.796,"d3b88e",.01)
		for side in [-1,1]:
			for j in n:
				if rng.randf()<.18:continue
				var dx:=x+(j-(n-1)*.5)*.231
				var h:=rng.randf_range(.176,.314)
				var color:String=DAIRY[(i*3+int(j/3.)+n)%6]
				box(dx,y,z+.199*side,.201,h,.281,color,.012)
				box(dx,y+h*.42,z+.341*side,.164,.064,.013,"fff3ce")
				if j%3==1:box(dx,y-.069,z+.401*side,.11,.049,.009,IVORY)
	box(x,high,z,w,.057,.799,"bca78e",.016)

func shop_inside() -> void:
	start("Groceries")
	for j in 10:
		for i in 17:box(10.35+i*.83,-.029,-.4-j*.8,.822,.036,.793,["d9c9af","d5c2a6"][(i+j)%2],.008)
	for x in [13.64,20.85]:
		for z in [-2.45,-4.625]:products(x,z,15,4)
	for i in 4:
		var x:=14.721+i*2.034
		barrier(x,0,-7.218,2.02,2.254,.926,"405352")
		box(x,1.914,-6.736,1.88,.245,.076,["50817a","c16035"][i%2])
		box(x,.199,-6.744,1.854,1.644,.035,"263234")
		for j in 4:
			box(x,.291+j*.377,-6.667,1.847,.041,.124,"bbbdad")
			for q in 8:
				if q%4==i:continue
				box(x-.781+.219*q,.334+j*.377,-6.682,.161,.239,.092,DAIRY[(i+j)%6],.011)
		for side in [-1,1]:box(x+.061*side,.225,-6.601,.057,1.578,.053,STEEL)
	dresser(12.574,-1.137,2.96,1.064,4,JADE_GREEN)
	box(12.57,1.064,-1.137,3.01,.067,.71,FRAME,.012)
	box(12.216,1.13,-1.137,.514,.179,.412,"a99c84",.022)
	box(12.216,1.303,-1.184,.526,.301,.07,FRAME,.018)
	box(12.216,1.351,-1.14,.445,.209,.022,"679998")
	carton(11.04,0,-7.21,.89)
	carton(11.031,.722,-7.187,.697,true)
	carton(12.09,0,-7.347,.747)

func ceiling_lights() -> void:
	for x in [12.,17.,22.]:
		for z in [-1.91,-5.88]:
			box(x,4.234,z,1.895,.101,.476,FRAME)
			box(x,4.198,z,1.776,.084,.341,GLOW)

func soda(x,z) -> void:
	barrier(x,.012,z,1.24,2.19,.925,"bc402b")
	box(x,1.973,z+.47,1.086,.135,.071,"dd6540",.018)
	box(x-.11,.637,z+.473,.849,1.277,.047,FRAME,.019)
	for j in 3:
		box(x-.11,.69+j*.389,z+.509,.775,.047,.077,"d4b78b")
		for i in 3:
			box(x-.361+i*.251,.74+j*.389,z+.508,.188,.274,.092,DAIRY[(i+2*j)%6],.013)
			box(x-.361+i*.251,1.015+j*.389,z+.505,.106,.04,.09,IVORY)
	box(x+.456,.891,z+.485,.185,.739,.077,FRAME,.013)
	box(x+.456,1.437,z+.536,.124,.115,.041,GLOW)
	for i in 3:box(x+.456,1.01+i*.13,z+.536,.096,.072,.041,"cbc5b7")
	box(x-.11,.199,z+.474,.774,.323,.05,"542e27")
	box(x-.11,.219,z+.513,.719,.179,.049,BLACK)

func trolley(x,z) -> void:
	for side in [-1,1]:
		var a:float=x+side*.326
		for v in [-1,1]:tube(Vector3(a-.047,.119,z+.379*v),Vector3(a+.047,.119,z+.379*v),.113,Color(FRAME))
		box(a,.214,z,.057,.066,.99,STEEL)
		rod(Vector3(a,.235,z+.38),Vector3(a,1.154,z+.581),.049,Color(STEEL))
		for j in 7:box(a,.481,z-.526+j*.146,.026,.436,.026,"b9b8aa")
		for y in [.459,.678,.917]:
			box(a,y,z-.087,.044,.042,.941,STEEL)
			box(x,y,z-.089+side*.456,.69,.041,.044,STEEL)
		for i in 5:box(x-.222+i*.111,.476,z-.089+side*.455,.025,.455,.026,"b9b8aa")
	box(x,.461,z-.071,.612,.034,.887,STEEL)
	box(x,1.137,z+.577,.765,.09,.094,"bf4329",.019)
	hit(x,0,z,.716,1.,1.042)

func forecourt() -> void:
	start("Kerbside")
	box(17,-.048,5.789,17.51,.059,7.62,"686161")
	box(17,-.042,11.803,17.51,.054,4.414,"686161")
	for x in [8.273,25.727]:
		for j in 11:box(x,.012,3.+j, .204,.095,.994,"bbaa91",.018)
	for x in [11.42,22.58]:box(x,.012,13.94,6.53,.104,.244,"bbaa91",.016)
	for i in 18:
		for j in 2:box(8.5+i,.001,.49+j, .991,.062,.988,shade(Color("d9bea3"),rng.randf_range(.91,1.06)),.016)
		box(8.5+i,0,2.074,.994,.065,.163,"c6a777",.018)
	for i in 7:
		box(8.985+i*2.668,.012,5.425,.106,.012,5.821,"f3e0bd")
		if i<6:box(10.321+i*2.668,.013,2.733,1.489,.157,.227,"ceb99a",.032)
	box(17,.063,.719,2.014,.027,.843,"735749",.019)
	soda(22.063,.677)
	for x in [11.077,11.939]:
		var c:="557055" if x>11.5 else "92846f"
		barrier(x,.061,.645,.764,1.061,.666,c)
		box(x,1.094,.645,.813,.266,.716,c,.066)
		box(x,1.136,1.007,.543,.156,.025,BLACK)
		box(x,.656,.992,.245,.2,.026,IVORY)
	for x in [14.14,15.337,18.663,19.86]:
		barrier(x,.064,1.628,.157,.923,.157,"f4ae24")
		box(x,.868,1.628,.163,.068,.163,"ffe095")
	furnish(Vector3(12.226,0,4.374),-.47,trolley.bind(0.,0.))
	for x in [9.644,20.967]:
		barrier(x,.064,.61,.806,.48,.818,"ad8b68")
		for i in 13:
			box(x+rng.randf_range(-.268,.268),.527,.61+rng.randf_range(-.268,.268),.221,rng.randf_range(.15,.468),.223,LEAF[i%4],.02)
	for j in 16:
		grass_patch(24.23+.27*sin(j*1.9),-.44-j*.452,.66,j%5==1)
	for i in 7:
		var a:=Vector3(rng.randf_range(9,24),.017,rng.randf_range(3.6,8.7))
		for j in 5:
			var b:=a+Vector3(rng.randf_range(-.32,.32),0,.249)
			rod(a,b,.032,Color("514947"),.012)
			a=b
		if i%3==0:grass_patch(a.x,a.z,.55,false)

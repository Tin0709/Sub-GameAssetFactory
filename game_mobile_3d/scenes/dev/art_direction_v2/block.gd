extends "res://scenes/dev/art_direction_v2/interiors.gd"

func street() -> void:
	super.street()
	mat.shader=Paint
	mat.set_shader_parameter("fade",1.)
	mat.set_shader_parameter("power",1.)

func front() -> void:
	super.front()
	for i in range(2,16,3):
		var x:float=-6.78+(i+.5)*6.74/16.
		block(Vector3(x,3.577,5.106),Vector3(.416,.015,1.27),Color("e6aa80"),Basis(Vector3.RIGHT,.31))
		box(x,3.14,5.724,.416,.226,.014,"bd8162")
	for i in 4:box(-.16-i*.122,3.02+.034*(i%3),5.69,.113,.14,.072,"973737")
	box(-3.47,3.68,5.126,4.045,.99,.046,"472829")
	box(-3.47,3.766,5.155,3.86,.805,.044,"eeba81")
	letters("OAK MART",-3.47,3.91,5.201,.103,"49252c")
	box(3,2.85,5.448,1.79,.14,.31,"633835")
	box(3,2.76,5.49,1.57,.137,.254,HONEY)

func storefront_detail() -> void:
	super.storefront_detail()
	# A stepped hole in the one pane without boards, with a thin chipped edge.
	for j in 8:
		var width:float=[.22,.42,.55,.74,.57,.63,.39,.15][j]
		var x:float=-3.83+.051*sin(j*3.)
		box(x,1.36+j*.116,4.746,width+.095,.121,.018,"8ca7ad")
		box(x,1.361+j*.116,4.76,width,.117,.021,"101927")
	for item in [[-6.85,15],[-6.39,6],[-5.85,3],[-.16,5],[.28,3],[6.32,6],[6.78,17]]:
		ivy(Vector3(item[0],4.0,4.96),item[1],.91)

func extra_roof() -> void:
	super.extra_roof()
	for i in 34:
		var x:= -7.+i*.42
		if sin(i*.74)+cos(i*1.02)>.45 or i in [0,32,33]:
			box(x,5.082,4.59,.43,.06,.53,LEAF[i%3])
			ivy(Vector3(x,5.,4.82),rng.randi_range(1,4),.87)
	for i in 19:
		var z:= -4.1+i*.46
		if sin(i*.61)<.36:continue
		box(7.1,5.08,z,.48,.065,.48,LEAF[i%3])
		for j in 2+i%4:box(7.31,4.98-j*.23,z,.27,.265,.4,LEAF[(i+j)%3])
	for i in 24:
		var a:=rng.randf_range(-5.3,5.3)
		var b:=rng.randf_range(-3.6,3.7)
		for j in 4:
			box(a+.145*cos(j*2.),4.262,b+.13*sin(j*2.),.16,.018,.155,"975029" if i%4 else "607039")

func details() -> void:
	generator(-.34,5.62)
	carton(-1.75,0,5.54,.78)
	carton(5.43,0,5.32,.92,true)
	hit(5.43,0,5.32,.86,.66,.79)
	hit(-1.75,0,5.54,.72,.64,.73)
	block(Vector3(4.86,.118,6.28),Vector3(.34,.21,.21),Color("ae3222"),Basis(UP,-.3),.043)
	for i in [-1,1]:box(4.86+i*.16,.04,6.28+i*.05,.03,.16,.179,"d3c7aa")

func verge() -> void:
	super.verge()
	for q in [Vector2(-3.7,11.85),Vector2(3.78,11.31),Vector2(12,12.3),Vector2(-15,6.2),Vector2(19.2,15.7)]:
		for j in range(-4,5):
			var span:=roundi(sqrt(19.-j*j)*2.)+rng.randi_range(-2,1)
			for i in range(-span,span):
				var tint:String=["345776","416487","385876","375474"][rng.randi()%4]
				if i==span-1 or (i+j)%11==4:tint="598399"
				box(q.x+i*.22,-.131,q.y+j*.196,.22,.007,.196,tint)
	for i in 95:
		var x:=rng.randf_range(-8.,16.)
		var z:=rng.randf_range(10.1,11.35)
		for j in 3:box(x+.091*cos(j*2.),-.118,z+.06*sin(j*2.),.119,.012,.088,["88422a","be7237","d99a48"][i%3])

func outdoor() -> void:
	super.outdoor()
	start("Lantern")
	for x in [-6.,8.5]:
		var z:float=8.5 if x<0 else 7.8
		for i in 12:
			var base:=Vector3(x+sin(i*8.12)*1.38,.23,z+cos(i*5.5)*.57)
			var elbow:=base+Vector3(.15*sin(i),.64+.17*sin(i*2.),0)
			var tip:=elbow+Vector3(.23*sin(i),.58+.36*cos(i*2.5),.11)
			rod(base,elbow,.14,"466b32",.099)
			rod(elbow,tip,.123,"88a837",.096)
			if i%3==0:
				for k in 3:box(tip.x+.07*sin(k*3.9),tip.y+k*.112,tip.z,.122,.123,.11,"e8ae46")
	for i in 6:
		var z:=10.93+.195*i
		box(3.09+cos(i)*.132,-.112,z,.21+.086*sin(i),.008,.19,"977053" if i%2 else "e8ac59")
	rod(Vector3(-8.95,4.,5.86),Vector3(-9.07,5.,7.44),.124,"523433")
	box(-9.07,4.89,7.5,.72,.21,.527,INK)
	box(-9.07,4.749,7.5,.54,.144,.37,HONEY)

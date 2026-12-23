extends "res://scenes/dev/art_direction/market.gd"
## All dimensions in metres. Reuse Oak Mart B's geometry, joints and visibility groups.
const Patina = preload("res://scenes/dev/greyford/patina.gdshader")
var rooms: Array[Dictionary] = []
var poles: Array = []
var pines: Array = []

func street() -> void:
	# The raised pavement ends at z=10, Main St runs east to west.
	mat.shader = Patina
	mat.set_shader_parameter("fade",1.)
	box(0,-.62,0,160,.43,146,"54604a")
	box(0,-.2,14,158,.04,8.1,"595860")
	box(-15,-.19,-27,7.6,.031,74,"54575b")
	box(-15,-.19,45,7.6,.031,54,"54575b")
	hit(0,-1,0,95,.84,75)
	for s in [-1,1]:
		if s<0:
			hit(8,-.28,10.28,38.,.2,.65,.265)
			hit(-26,-.28,10.28,14.,.2,.65,.265)
		else:hit(0,-.28,17.72,65.,.2,.65,-.265)
		hit(-15+s*3.74,-.28,-8,.64,.2,35.)
		world.get_node("Solids").get_child(-1).rotation.z=s*.26
	for band in [[8.,-11.,38.,42.],[-26.,-11.,14.,42.],[0.,26.,76.,16.]]:
		var x: float = band[0]
		var z: float = band[1]
		var w: float = band[2]
		var d: float = band[3]
		box(x,-.28,z,w,.272,d,"505a42")
		hit(x,-.2,z,w,.2,d)
		for i in int(w):
			box(x-w*.5+i+.5,-.16,9.87 if z<0 else 18.13,.99,.18,.26,"978f81",.035)
	# Spalled concrete sidewalk with an apron and rear lane.
	for i in range(-11,27):
		for j in range(-8,10):
			if absi(i)<6 and absi(j)<4:continue
			var c := Color("9f9d91" if j>=5 else "797973")
			if i>11 and i<24 and j<6:c=Color("686967")
			box(i+.5,-.009,j+.5,.988,.01,.988,shade(c,rng.randf_range(.82,1.06)))
	for i in range(-9,10):
		if i in [-4,-3]:continue
		for k in [13.88,14.12]:
			box(i*4.5,-.158,k,4.48,.006,.103,"ceb06b")
	for i in range(-5,6):
		if i<2 or i>3:box(-15,-.157,i*6.,.13,.008,3.2,"dac073")
	for i in 9:box(-8.1,-.155,10.52+i*.86,2.77,.008,.38,"dcd5bc")
	for z in [10.57,17.43]:
		box(10,-.159,z,32,.005,.1,"c4bca1")
	for i in range(-4,6):
		for z in [10.28,17.72]:
			var x := 6.*i+.5
			box(x,-.151,z,.71,.01,.32,DARK)
			for j in 6:box(x-.27+j*.11,-.14,z,.035,.01,.3,STEEL)
	for i in 58:
		var p := Vector3(rng.randf_range(-24.,30.),-.144,rng.randf_range(10.,18.))
		for j in 6:
			var to := p+Vector3(rng.randf_range(-.21,.29),0,rng.randf_range(.08,.33))
			if to.z>=18.:break
			rod(p,to,.024,BLACK)
			p=to
	for s in [-1,1]:
		hit(30.*s,-1,0,.6,12.,62.)
		hit(0,-1,s*26.,62.,12.,.6)

func shelf(x: float,z: float,wide: float,rows: int,cold := false) -> void:
	# Looted aisles, a few cans left in separated groups.
	var c := "485654" if cold else "816044"
	box(x,.42,z-.34,wide,rows*.42+.23,.08,c)
	for s in [-1,1]:box(x+s*(wide*.5-.045),.42,z,.09,.23+rows*.42,.8,c)
	for i in rows+1:
		var y := .54+i*.42
		box(x,y,z,wide,.067,.8,c,.015)
		if i==rows:break
		for j in 9:
			if rng.randf()>.23:continue
			var px := x+(j-4)*.23
			post(px,y+.067,z+.09,.085,.225,[RED,STEEL,WOOD,GREEN][rng.randi()%4])
			post(px,y+.15,z+.09,.087,.071,PAINT)
	hit(x,.42,z,wide,rows*.42+.22,.8)

func storefront_detail() -> void:
	super.storefront_detail()
	for i in [0,1,3,4,5]:
		var x: float = -5.93+1.05*i
		for j in 2:
			block(Vector3(x,1.54+j*.57,4.84+j*.06),Vector3(1.13,.205,.059),Color("986846" if i%2 else "815136"),Basis(Vector3.BACK,.24*sin(i*5+j)))
		for k in [-1,1]:post(x+.42*k,1.4,4.87,.023,.05,DARK)
	for i in 16:
		var x := rng.randf_range(-6.7,-.5)
		var n := rng.randi_range(1,6)
		for j in n:
			box(x+.06*sin(i+j),4.78-.145*j,4.82,.21,.19,.12,["3f5538","687044","515c32"][j%3])
	# An old closure notice taped over OPEN.
	block(Vector3(5.76,1.92,4.81),Vector3(.97,.4,.025),Color("cdb78a"),Basis(Vector3.BACK,-.08))
	letters("SHUT",5.76,1.79,4.84,.05,"752d26")

func details() -> void:
	post(.72,0,5.37,.32,.79,"364541")
	post(.72,.79,5.37,.35,.07,STEEL)
	post(.72,.862,5.37,.29,.01,BLACK)
	hit(.72,0,5.37,.6,.88,.6)
	for i in 2:
		var x := -.77-i*.75
		box(x,0,5.29,.69,.16,.65,WOOD)
		for s in [-1,1]:
			box(x+.31*s,0,5.29,.06,.51,.69,"72412c")
			for j in 3:box(x,.11+.136*j,5.29+s*.31,.68,.1,.044,"ab7548")
	hit(-1.12,0,5.29,1.5,.52,.72)

func outdoor() -> void:
	# The first three Oak Mart planters sit against the two tree beds.
	super.outdoor()
	start("Roadside")
	for x in [-24.,-10.,9.,25.]:
		var node := start("Utility")
		var next: float = {-24.: -10.,-10.:9.,9.:25.,25.:45.}[x]
		poles.append([node,Vector3(x,0,9.23),next-x])
		post(x,0,9.23,.163,9.1,"563b2a",.125)
		hit(x,0,9.23,.31,6.7,.31)
		box(x,8.68,9.23,.16,.15,2.13,"705439")
		for s in [-1,0,1]:
			var z: float = 9.23+.83*s
			post(x,8.78,z,.072,.3,DARK)
			post(x,9.04,z,.106,.1,STEEL)
			for j in 12:
				var a := j/12.
				var b := (j+1)/12.
				rod(Vector3(lerpf(x,next,a),9.1-sin(a*PI)*.81,z),Vector3(lerpf(x,next,b),9.1-sin(b*PI)*.81,z),.032,BLACK)
		if x==9.:
			rod(Vector3(x,5.1,9.23),Vector3(x,5.65,10.63),.1,STEEL)
			box(x,5.58,10.64,.55,.19,.96,DARK,.07)
			box(x,5.54,10.64,.44,.065,.86,GOLD)
	start("Neglect")
	for i in 280:
		var x := rng.randf_range(-11.,26.)
		var z := rng.randf_range(4.87,10.)
		if i%3==0:z=rng.randf_range(9.4,9.92)
		if i%5==0:z=rng.randf_range(-7.,-5.)
		var paper := i%12==1
		block(Vector3(x,.02,z),Vector3(.28 if paper else .125,.012,.19 if paper else .06),Color(["946039","634132","c28c4a","774b25"][i%4] if not paper else "cabda1"),Basis(UP,i))
	for i in 1120:
		var x := rng.randf_range(-30.,30.)
		var z := rng.randf_range(-26.,26.)
		if z>=9.8 and z<=18. or (x>-19 and x< -11):continue
		if z<10. and (x> -11 and x<27 and z> -8. or z< -11. and z> -22. or x< -19 and z> -7. and z<6.):continue
		tuft(x,z,rng.randf_range(.25,.74))
	for i in 165:
		var x := rng.randf_range(-10.9,25.)
		var z := 9.66 if i%2==0 else 4.78
		if absf(x-3)<1.91 or absf(x-17.9)<5:continue
		tuft(x,z,rng.randf_range(.17,.52))
	for i in 34:
		var s := rng.randf_range(.32,1.09)
		shrub(-6.68+.19*sin(i*3.),.35+i*.101,4.96,s,"4a6134")
		shrub(7.47,.15+i*.099,-3.94+.19*sin(i),s,"425931")
	for i in 15:
		shrub(rng.randf_range(-8.,9.),.02,rng.randf_range(18.5,20.),1.3,"546033")
	for x in [-9.,10.,27.]:
		box(x,0,18.75,3.,.24,.67,"747567",.1)
		box(x,.24,18.75,3.,.54,.39,"858476",.065)
		for j in 7:
			block(Vector3(x-1.22+j*.4,.54,18.531),Vector3(.2,.39,.026),Color("c0893a"),Basis(Vector3.BACK,-.37))
		hit(x,0,18.75,3.,.78,.66)
	verge()
	garage()
	cottage(-25.,0.,"777d72")
	cottage(-4.,-17.,"6b7872")
	cottage(9.,-17.,"875d46")
	cottage(22.,-17.,"7a8078")
	cottage(-25.,-17.,"805740",true)
	woodland()

func verge() -> void:
	# Broken timber fences and a trodden path to each front porch.
	for x in [-25.,-4.,9.,22.]:
		for j in 16:
			var z := -11.8+j*.25
			var px: float = x+sin(j*.25)*.35
			box(px,.002,z,rng.randf_range(1.43,2.12),.009,.249,shade(Color("827058"),rng.randf_range(.84,1.)))
			for s in [-1,1]:tuft(px+s*rng.randf_range(1.,1.5),z,.28)
		for side in [-1,1]:
			var fx: float=x+side*3.31
			for k in [-1,1]:box(fx+k*1.68,0,-10.,.15,1.14,.16,"594639")
			for h in [.29,.75]:box(fx,h,-10.,3.42,.095,.087,"795946")
			for i in 12:
				var px := fx-1.54+i*.275
				if rng.randf()<.15:continue
				var height_pick := rng.randf_range(.85,1.23)
				block(Vector3(px,height_pick*.5,-9.91),Vector3(.216,height_pick,.067),shade(Color("8d745a"),rng.randf_range(.67,1.1)),Basis(Vector3.BACK,rng.randf_range(-.1,.1)))
				tuft(px,-9.61,rng.randf_range(.24,.48))
			hit(fx,0,-10.,3.51,1.01,.16)
	# Windrows caught in the gutter. Leave clear strips along the traffic lanes.
	for cluster in 37:
		var x := rng.randf_range(-10.5,26.)
		var z := 10.18 if cluster%2==0 else 17.76
		for i in 24:
			var p := Vector3(x+rng.randfn(0.,.53),-.122,z+rng.randfn(0.,.19))
			if p.z<10. or p.z>18.:continue
			block(p,Vector3(.115,.014,.076),Color(["946039","533429","c3904a","795530"][i%4]),Basis(UP,i*.7))
	# Sunken utility covers.
	for p in [Vector2(-3.,12.),Vector2(17.4,16.),Vector2(-15.,-2.)]:
		post(p.x,-.156,p.y,.55,.019,DARK)
		post(p.x,-.137,p.y,.48,.019,"4a4c48")
		for j in 7:box(p.x,-.118,p.y+.1*(j-3),.78-.064*absi(j-3),.013,.04,DARK)
	# Abandoned pickup, oriented along the south curb.
	start("Breakdown")
	var cx := -3.1
	var cz := 16.33
	var blue := "48666e"
	box(cx,.16,cz,4.73,.49,1.92,blue,.12)
	box(cx+1.71,.61,cz,1.33,.37,1.87,"536e76",.1)
	box(cx-.03,.64,cz,2.04,1.05,1.78,"273d45",.14)
	box(cx-.04,1.62,cz,2.22,.15,1.95,blue,.073)
	box(cx-1.68,.63,cz,1.33,.05,1.62,"524136")
	box(cx-2.31,.61,cz,.15,.47,1.92,blue,.045)
	for s in [-1,1]:
		var z: float=cz+s*.93
		box(cx-1.68,.63,z,1.36,.46,.13,blue,.04)
		box(cx-.06,.61,z,2.12,.39,.07,blue)
		for j in [-1,1]:
			box(cx+j*.99,.9,z,.113,.8,.08,blue)
			var x: float=cx+j*1.56
			tube(Vector3(x,.245,z-.19),Vector3(x,.245,z+.19),.438,BLACK,-1.,12)
			tube(Vector3(x,.245,z-.21),Vector3(x,.245,z+.21),.24,"786658")
		box(cx+2.38,.58,z-s*.28,.04,.23,.38,"c8bfa6")
		box(cx-2.39,.72,z-s*.09,.05,.26,.19,"ad4735")
		for j in 10:box(cx+rng.randf_range(-2.,2.2),rng.randf_range(.33,.61),z+s*.036,.17,.09,.048,"804c37")
	box(cx+2.39,.22,cz,.16,.19,1.98,"666461")
	for i in 4:box(cx+2.39,.51+i*.097,cz,.04,.055,.74,DARK)
	hit(cx,-.16,cz,4.91,1.27,2.04)
	hit(cx,1.,cz,2.17,.77,1.88)

func tuft(x: float,z: float,h: float) -> void:
	for i in 7:
		var a := Vector3(x+rng.randf_range(-.17,.17),0,z+rng.randf_range(-.17,.17))
		var b := a+Vector3(.49,rng.randf_range(.48,1.1),0).rotated(UP,i*2.36+x)*h
		rod(a,b,.048,["647234","839048","727e3d","475432","a29451"][i%5],.082)

func shrub(x,y,z,s,c) -> void:
	if z< -20. and absf(x+15.)<5.:return
	super.shrub(x,y,z,s,c)

func tree(x: float,z: float,h: float,pine: bool) -> void:
	# Keep the street trees. Replace the comparison lab's square perimeter.
	if absf(x)<12. and absf(z)<10.:super.tree(x,z,h,pine)

func woodland() -> void:
	# Share distant pine geometry. Keep separate fade parameters near paths.
	for i in 3:
		super.tree(-28.+i*6.,23.+sin(i),7.+i*1.37,true)
		pines.append(trees.back())
	flush()
	for i in 174:
		var src: Array = pines[i%3]
		var x := rng.randf_range(-50.,50.)
		var z := rng.randf_range(-46.,46.)
		if i%2==0:
			x=signf(x)*rng.randf_range(32.,48.)
		else:z=signf(z)*rng.randf_range(28.,46.)
		if absf(z-14.)<4.6 or absf(x+15.)<4.:continue
		var clone: Node3D = src[0].duplicate()
		clone.position = Vector3(x,0,z)-src[1]
		world.add_child(clone)
		clone.get_child(0).material_override=mat.duplicate()
	for pos in [Vector2(-20.,-10.),Vector2(-5.,-10.),Vector2(3.,-13.),Vector2(26.,-8.),Vector2(27.,7.),Vector2(-23.,8.),Vector2(16.,22.),Vector2(2.,24.),Vector2(-4.,21.),Vector2(25.,24.),Vector2(-11.,23.),Vector2(-27.,-24.)]:
		super.tree(pos.x,pos.y,rng.randf_range(6.8,9.1),true)

func barrier(x,y,z,w,h,d,c) -> void:
	box(x,y,z,w,h,d,c,.034)
	hit(x,y,z,w,h,d)

func room(x: float,z: float,w: float,d: float,h: float) -> void:
	rooms.append({"bounds":AABB(Vector3(x-w/2.,0,z-d/2.),Vector3(w,h,d)),"walls":[],"roof":null})
	start("Interior")
	box(x,-.01,z,w,.05,d,"736252")
	for s in [-1,1]:
		box(x+s*(w*.5-.1),0,z,.2,.25,d,"675f53")
	box(x,0,z-d*.5,w,.27,.2,"615d52")

func wall(label: String) -> void:
	rooms.back().walls.append(start(label))

func garage() -> void:
	room(18,0,12,9,5.6)
	box(18,.04,0,11.9,.01,8.94,"6b7171")
	# Lift, two service trenches, rim racks, tools and a disassembled engine.
	for x in [14.1,17.1]:
		barrier(x,0,0,.32,3.16,.46,"9d4731")
		box(x,.09,0,.58,.16,.71,BLACK)
		box(x,.58,0,.46,.51,.54,STEEL)
		for s in [-1,1]:
			box(x,.47,s*.76,.23,.18,1.53,"a67436")
			post(x,.65,s*1.4,.135,.07,DARK)
	for x in [15.6,20.6]:
		box(x,.055,0,1.22,.012,4.4,DARK)
		for i in 16:box(x,.07,-2.+i*.26,1.18,.03,.077,STEEL)
	for i in 3:
		barrier(13.66+i*1.98,0,-3.74,1.86,.94,.86,"714335")
		box(13.66+i*1.98,.95,-3.74,1.98,.12,.94,WOOD)
		for j in 4:
			box(13.66+i*1.98,.17+.18*j,-3.28,1.53,.148,.03,"a4472e")
			box(13.66+i*1.98,.23+.18*j,-3.24,.54,.035,.04,STEEL)
			post(13.1+i*1.98+j*.29,1.07,-3.87,.092,.26+j*.047,[STEEL,RED,GREEN,DARK][j])
	for i in 3:
		for j in range(2+i):
			post(23.,.05+j*.26,-2+i*1.18,.49,.247,BLACK)
			post(23.,.3+j*.26,-2+i*1.18,.27,.012,DARK)
	hit(23.,0,-.82,1.,1.,3.42)
	for s in [-1,1]:
		wall("GarageSide")
		barrier(18+s*5.92,0,0,.19,4.6,9.,"7b8485")
		for i in 22:box(18+s*6.04,.35,i*.4-4.22,.074,3.9,.047,"535e63")
		for z in [-4,0,4]:box(18+s*6.085,0,z,.21,4.64,.19,"47565d")
	wall("GarageRear")
	barrier(18,0,-4.42,12.,4.6,.2,"8b8b7f")
	for i in 12:
		box(12.5+i,2.64,-4.28,.93,1.34,.09,"49636b")
	wall("GarageFront")
	for x in [12.45,18.,23.55]:
		barrier(x,0,4.42,.9,4.6,.25,"884835")
		for i in 13:box(x,.34*i,4.57,.87,.025,.034,"b48366")
	for x in [15.225,20.775]:
		box(x,3.45,4.42,4.72,1.15,.31,"536162")
		var n := 4 if x<18 else 20
		for i in n:box(x,3.5-i*.176,4.59,4.6,.169,.13,"626c68" if i%3 else "757f78")
		if x>18:hit(x,0,4.42,4.61,3.6,.25)
		for s in [-1,1]:box(x+s*2.29,0,4.65,.116,3.56,.25,STEEL)
	box(18,3.72,4.69,8.7,1.23,.36,"263937",.07)
	box(18,3.76,4.9,8.53,.06,.043,"d89a52")
	letters("RUSTLINE AUTO",18,3.95,4.9,.144,"f4d6a2")
	box(15.22,3.54,4.87,2.2,.077,.19,GOLD)
	rooms.back().roof=start("GarageRoof")
	box(18,4.6,0,12.56,.27,9.7,"414949")
	for i in 24:box(12.25+i*.5,4.87,0,.056,.081,9.71,"626a65")
	for x in [14.,21.]:
		post(x,4.82,-2.6,.53,.62,STEEL)
		post(x,5.43,-2.6,.67,.25,DARK,.42)

func cottage(x: float,z: float,c: String,safe:=false) -> void:
	room(x,z,9.,7.,6.4)
	for i in 16:box(x,.041,z-3.19+i*.42,8.77,.012,.41,shade(Color("906448"),rng.randf_range(.78,1.03)))
	barrier(x-1.2,0,z-2.16,.15,2.72,2.55,"9a876e")
	barrier(x-3.,0,z-1.9,1.83,.55,2.59,WOOD)
	box(x-3.,.55,z-1.88,1.83,.22,2.52,"777f62",.08)
	box(x-3.,.77,z-2.78,1.59,.19,.57,PAINT,.095)
	barrier(x+2.,0,z-2.9,3.4,1.,.8,GREEN)
	box(x+2.,1.,z-2.9,3.54,.11,.92,"aa865d")
	for i in 5:post(x+.77+i*.28,1.11,z-2.85,.105,.3,[STEEL,RED,GREEN][i%3])
	barrier(x+2.67,0,z+.8,1.83,.84,1.05,"68402d")
	box(x+2.67,.84,z+.8,1.91,.12,1.15,WOOD)
	box(x+2.67,.96,z+.8,.6,.026,.4,TRIM)
	for s in [-1,1]:
		wall("HouseSide")
		barrier(x+s*4.42,0,z,.18,3.5,7.,c)
		for j in 12:box(x+s*4.535,.28*j,z,.096,.045,7.02,c)
	wall("HouseRear")
	barrier(x,0,z-3.42,9.,3.5,.18,c)
	wall("Porch")
	for s in [-1,1]:
		barrier(x+s*2.65,0,z+3.41,3.7,3.5,.19,c)
		for j in 12:box(x+s*2.65,.28*j,z+3.53,3.72,.035,.08,c)
		window_frame(x+s*2.58,.94,z+3.6,1.75,1.52)
		if not safe:
			for j in 2:
				block(Vector3(x+s*2.57,1.39+j*.48,z+3.78),Vector3(2.07,.19,.068),Color("835538"),Basis(Vector3.BACK,.23*s*(1-2*j)))
		box(x+s*.82,0,z+3.55,.11,2.56,.27,TRIM)
		box(x+s*1.75,0,z+4.76,.16,2.8,.16,WOOD)
		hit(x+s*1.75,0,z+4.76,.16,2.8,.16)
	box(x,2.49,z+3.41,1.6,1.01,.25,c)
	box(x,2.76,z+4.25,4.,.15,1.87,DARK)
	box(x,.012,z+4.25,3.92,.038,1.87,"76533b")
	hit(x,-.05,z+4.25,3.92,.1,1.87)
	hit(x,-.056,z+5.33,3.92,.08,.34,.16)
	hit(x,-.056,z+3.16,3.92,.08,.34,-.16)
	if safe:
		box(x,2.93,z+4.96,3.94,.81,.18,GREEN)
		letters("OUTPOST",x,3.06,z+5.07,.1,TRIM)
		box(x,2.57,z+4.79,.44,.18,.35,GOLD)
	rooms.back().roof=start("Gable")
	for s in [-1,1]:
		var b := Basis(Vector3.RIGHT,.515*s)
		block(Vector3(x,4.51,z+s*1.98),Vector3(9.85,.23,4.65),Color("423f3d"),b)
		for i in 14:
			block(Vector3(x,4.66,z+s*1.98)+b.z*(i-6.5)*.33,Vector3(9.84,.055,.313),shade(Color("554d46"),rng.randf_range(.84,1.13)),b)
		for j in 13:box(x+s*4.42,3.5+j*.158,z,.19,.17,7.-j*.53,c)
	box(x+3.1,3.6,z-.88,.67,2.66,.69,"764836")
	box(x+3.1,6.22,z-.88,.82,.16,.85,DARK)

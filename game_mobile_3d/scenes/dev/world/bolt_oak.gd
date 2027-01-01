extends RefCounted
## Strike split the upper leader, peeling two long ribbons of bark.
const BARK="533a2c"
const RIDGE="694936"
const SHADE="392d27"
const CHAR="271f20"
const SAP="b5814e"
const SPLIT="d8ad72"

static func build(b) -> void:
	var base:Transform3D=b.frame
	# Buttresses stop inside a two-metre circle. Only the bole blocks Jade.
	for i in 7:
		var r:float=[1.78,1.46,1.88,1.6,1.76,1.83,1.52][i]
		var h:float=[.72,.47,1.14,.86,.54,1.21,.68][i]
		b.frame=base.rotated_local(Vector3.UP,i*TAU/7.+.13)
		b.box(0,.079,(r+.48)*.5,.301,.173,r-.48,SHADE,b.WOOD)
		b.box(0,.214,.91,.337,.294,(r-.87)*.88,BARK,b.WOOD)
		b.box(0,h*.5,.704,.385,h,.428,RIDGE if i%3==0 else BARK,b.WOOD,0.,0.,true)
	b.frame=base
	b.box(0,1.95,0,1.334,3.91,1.067,BARK,b.WOOD,0.,0.,true)
	b.box(.012,1.896,.007,1.068,3.81,1.365,BARK,b.WOOD,0.,0.,true)
	b.hit(0,1.91,0,1.35,3.82,1.38)
	for s in [-1.,1.]:
		b.box(s*.65,1.647,s*.229,.142,3.31,.326,RIDGE,b.WOOD,0.,0.,true)
		b.box(s*.674,2.144,-s*.252,.088,2.859,.189,SHADE,b.WOOD,0.,0.,true)
		b.box(-s*.408,2.177,s*.669,.152,3.262,.141,RIDGE,b.WOOD,0.,0.,true)
		b.box(s*.465,1.28,s*.666,.119,2.57,.153,SHADE,b.WOOD,0.,0.,true)
		for j in 6:
			var x:float=s*[.2,.087,-.035,.037,.176,.085][j]
			var y:=.426+.61*j
			var z:float=s*(.689+.006*(j%2))
			b.box(x,y,z,.36,.635,.082,CHAR,b.WOOD,0.,0.,true)
			var width:float=[.062,.116,.181,.092,.169,.079][j]
			var shift:float=[.019,-.03,-.008,.025,-.015,-.055][j]
			b.box(x+shift*s,y,z+.049*s,width,.615,.035,SAP if j<3 else SPLIT,b.WOOD,0.,0.,true)
		# A narrow fork strips away the outside bark below the crotch.
		for j in 5:
			var x=s*(.117+.067*j)
			var y=2.751-.128*j
			b.box(x,y,s*.728,.171,.196,.04,CHAR,b.WOOD)
			b.box(x,y,s*.759,.076-.007*j,.161,.029,SAP,b.WOOD)
	# Keep the high fork open against the sky from either trail approach.
	var crotch:=Vector3(.02,3.55,0)
	var elbow:=Vector3(-.94,5.85,-.14)
	var head:=Vector3(-.72,8.,-.19)
	_limb(b,base,crotch,elbow,.94,BARK)
	_limb(b,base,elbow,head,.735,SHADE)
	_limb(b,base,Vector3(.14,3.62,.396),Vector3(-.77,5.77,.274),.226,CHAR)
	_limb(b,base,Vector3(-.77,5.77,.274),Vector3(-.59,7.98,.118),.164,SAP)
	for row in [[-.264,.62,.07,RIDGE],[-.098,1.07,-.07,SPLIT],[.061,.46,.16,SAP],[.231,.756,-.08,CHAR]]:
		b.box(head.x+row[0],7.95+row[1]*.5,head.z+row[2],.168,row[1],.334,row[3],b.WOOD,0.,0.,true)
	var shoulder:=Vector3(1.54,4.7,.13)
	var stump:=Vector3(2.2,6.25,.29)
	_limb(b,base,crotch,shoulder,.816,RIDGE)
	_limb(b,base,shoulder,stump,.587,BARK)
	_limb(b,base,stump,Vector3(2.32,6.58,.31),.329,SAP)
	_limb(b,base,Vector3(2.06,6.22,.425),Vector3(2.2,6.91,.49),.148,SPLIT)
	_limb(b,base,Vector3(1.82,5.29,.22),Vector3(3.18,5.62,.13),.354,SHADE)
	_limb(b,base,Vector3(3.1,5.62,.13),Vector3(3.43,6.28,.09),.18,BARK)
	_limb(b,base,Vector3(3.18,5.62,.13),Vector3(3.62,5.59,.08),.135,SAP)
	# A lower snapped scaffold and two receding spurs give the crown depth.
	_limb(b,base,Vector3(-.59,5.23,-.1),Vector3(-2.17,5.64,.24),.516,BARK)
	_limb(b,base,Vector3(-2.09,5.6,.23),Vector3(-2.87,6.64,.47),.293,RIDGE)
	_limb(b,base,Vector3(-2.85,6.62,.47),Vector3(-2.97,6.83,.5),.17,SPLIT)
	_limb(b,base,Vector3(-2.12,5.61,.25),Vector3(-3.09,5.53,.415),.224,SHADE)
	_limb(b,base,Vector3(.071,3.03,-.27),Vector3(.65,3.54,-1.57),.429,SHADE)
	_limb(b,base,Vector3(.65,3.54,-1.57),Vector3(.62,4.16,-2.19),.25,BARK)
	_limb(b,base,Vector3(-.82,6.47,-.14),Vector3(-1.25,7.08,1.12),.298,RIDGE)
	_limb(b,base,Vector3(-1.25,7.08,1.12),Vector3(-1.13,7.57,1.36),.138,SAP)
	b.frame=base

static func _limb(b,base:Transform3D,a:Vector3,c:Vector3,w:float,tint:String) -> void:
	var y:=(c-a).normalized()
	var x:=y.cross(Vector3.BACK).normalized()
	b.frame=base*Transform3D(Basis(x,y,x.cross(y)),(a+c)*.5)
	b.box(0,0,0,w,a.distance_to(c)+w*.42,w*.92,tint,b.WOOD,0.,0.,true)
	b.frame=base

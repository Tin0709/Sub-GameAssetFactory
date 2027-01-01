extends RefCounted
## Pine Knob switchbacks. Each flight and its arrival landing can be
## use the building shader cutaway. Keep all ramps visible ahead of Jade.
const RUN=5.5
const RISE=3.5
const STEPS=20
const OAK="95603c"
const CORE="674633"
const RAIL="c59859"
const PINE="36554a"
const TREAD=["ac7846","b37e4b","a66f43","ac7846","b7814f"]

static func build(p):
	var old_layer=p.layer
	var old_frame=p.frame
	for i in 3:
		p.layer="outside"
		var x=1. if i==1 else -1.
		var y=RISE*i
		flight(p,x,y)
		if i==2:
			landing(p,-1.,10.5,4.5,2.,1.)
			guard(p,-2.,10.5,4.5,1.,false)
			guard(p,0.,10.5,4.5,1.,false)
			guard(p,1.,10.5,4.,2.,true)
		else:
			var z=4.2 if i==0 else 11.3
			landing(p,0.,y+RISE,z,4.,1.6)
			guard(p,0.,y+RISE,z+.8*x,4.,true)
			for s in [-1.,1.]:guard(p,s*2.,y+RISE,z,1.6,false)
		trestles(p,i)
	p.frame=old_frame
	p.layer=old_layer

static func flight(p,x,y):
	# First and third climb north. The middle flight turns back south.
	var angle=-x*atan2(RISE,RUN)
	var length=Vector2(RISE,RUN).length()
	var pitch=Basis(Vector3.RIGHT,angle)
	var mid=Vector3(x,y+RISE*.5,7.75)
	p.frame=Transform3D(pitch,mid)
	p.hit(0,-.084,0,1.89,.168,length)
	for s in [-1.,1.]:
		# The centre spindles of the two flights need separate lanes.
		var edge=s*.914
		p.hit(edge,.43,x*.274,.131,.944,length)
		p.box(edge,-.133,0,.144,.241,length,CORE,p.WOOD,.014)
		for lift in [.475,1.029]:
			p.frame=Transform3D(pitch,mid+Vector3.UP*lift)
			p.box(edge,0,0,.116,.107,length+.077,RAIL if lift>.5 else OAK,p.WOOD,.011)
		p.frame=Transform3D(pitch,mid)
	p.at(0,0,0)
	for j in STEPS:
		var top=y+(j+1.)*RISE/STEPS
		var z=7.75+x*((j+.5)/STEPS-.5)*RUN
		p.box(x,top-.052,z,1.805,.104,.284,TREAD[j%5],p.WOOD,.009)
		if j==0 or j==STEPS-1:
			p.box(x,top-.024,z-x*.15,1.783,.048,.021,"d2a74e",p.METAL)
	for j in 6:
		var t=j*.2
		var base=y+t*RISE
		var z=7.75+x*(t-.5)*RUN
		for s in [-1.,1.]:
			p.box(x+s*.914,base+.456,z,.113,1.191,.116,OAK,p.WOOD,.009,0.,true)
			p.box(x+s*.914,base+.939,z,.128,.074,.132,PINE,p.METAL)

static func landing(p,x,y,z,w,d):
	p.at(x,y,z)
	p.hit(0,-.109,0,w,.218,d)
	var n=roundi(d/.2)
	for j in n:p.box(0,-.06,(j+.5)*.2-d*.5,w,.12,.196,TREAD[j%5],p.WOOD,.007)
	for s in [-1.,1.]:
		p.box(0,-.211,s*(d*.5-.109),w,.182,.196,CORE,p.WOOD,.01)

static func guard(p,x,y,z,length,across):
	p.at(x,y,z,90. if across else 0.)
	p.hit(0,.511,0,.137,1.064,length)
	p.box(0,1.026,0,.125,.113,length,RAIL,p.WOOD,.012)
	p.box(0,.475,0,.105,.098,length,OAK,p.WOOD,.009)
	var bays=ceili(length/1.1)
	for j in bays+1:
		var u=(length-.11)*(float(j)/bays-.5)
		p.box(0,.513,u,.117,1.074,.112,OAK,p.WOOD,.009,0.,true)

static func trestles(p,i):
	# Grounded piers outside the walking lanes, with through-bolted
	# diagonal braces on the two open faces. No truss across the entry.
	p.at(0,0,0)
	for s in [-1.,1.]:
		for z in [4.91,10.61,12.]:
			if i==2 and (z!=4.91 or s>0.):continue
			var foot=RISE*i-.12
			if i==0:
				p.base(2.05*s,.176,z,.39,.406,.383,"837d6c",p.BLOCK,.017)
				foot=.36
			var high=RISE*(i+1)-.12
			p.base(2.05*s,(foot+high)*.5,z,.219,high-foot,.22,CORE,p.WOOD,.012)
			p.box(2.05*s,high-.239,z,.245,.206,.246,PINE,p.METAL,.008)
			p.box(2.185*s,high-.239,z,.047,.061,.061,"b3ac93",p.METAL)
		if i==0:
			p.base(2.05*s,.176,3.53,.39,.406,.383,"837d6c",p.BLOCK,.017)
			p.base(2.05*s,1.87,3.53,.219,3.02,.22,CORE,p.WOOD,.012)
		if i==2:continue
		var theta=atan2(3.,5.7)*(1. if i==0 else -1.)
		p.frame=Transform3D(Basis(Vector3.RIGHT,theta),Vector3(2.229*s,RISE*(i+.5),7.76))
		p.box(0,0,0,.147,.175,6.579,OAK,p.WOOD,.012)
		p.at(0,0,0)

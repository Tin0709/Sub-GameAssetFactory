extends RefCounted
## Sycamore Valley • East yard. Decorative 1996 silhouettes, county metres.
## A single street-kit pass, no private shader, textures or light nodes.
const MATTE="425358"
const CAST_COLOR="4a585b"
const IRON="364448"
const FRAME="81918e"
const SEA="426c68"
const PALE="b6bcb0"
const OCHRE="dda437"
const WIRE="302f2c"
const PORCELAIN="9abaaa"
const CENTER=Vector3(-616.5,1.5,-143.5)
const PITCH=18.

static func build(p):
	p.frame=Transform3D(Basis.IDENTITY,CENTER)
	var yard=p.frame
	p.reserve(0,0,57.,59.,.25)
	# Screened aggregate changes to dark chipseal at the deliveries strip.
	# The large turnaround is offset so the yard has its own sight line.
	p.patch(0,0,57.,59.,Color(Color("9c927e"),235./255.),.018)
	p.patch(-11.25,11.5,34.5,8.,p.ROAD,.031)
	p.patch(16.5,14.95,21.,19.7,p.ROAD,.031)
	for s in [-1,1]:
		p.box(-12.27,.036,11.5+s*3.598,31.67,.014,.105,"d2b77a")
		p.box(26.18,.036,14.91+s*4.716,.105,.014,8.94,"d2b77a")
		p.box(24.707,.036,14.91+s*9.18,3.041,.014,.105,"d2b77a")
	for j in 5:
		p.patch(2.5,16.959+2.326*j,2.417,2.308,"b2ab97",.043)
	p.patch(2.5,28.467,2.417,.848,"b2ab97",.043)
	_fence(p)
	for j in [-1,0,1]:
		p.frame=yard.translated_local(Vector3(j*PITCH,0,0))
		_tank(p,j)
		_bay(p,j)
	p.frame=yard
	_porch(p,-7.309,10.427)
	_porch(p,-24.76,12.391)
	_spans(p)
	_service(p)
	p.frame=Transform3D.IDENTITY

# Raked braces and curved conductors share the same sector-batched solid
# cube. Only actual cable spans receive the existing camera wire flag.
static func _bar(p,a:Vector3,b:Vector3,d,c):
	var axis=Basis.looking_at(b-a).scaled_local(Vector3(d,d,a.distance_to(b)+.017))
	p.batch(p.frame*Transform3D(axis,(a+b)*.5),Color(c))

static func _curve(p,a:Vector3,b:Vector3,dip:float,gauge:=.072):
	var last=a
	for j in range(1,5):
		var t=j*.25
		var v=a.lerp(b,t)-Vector3.UP*(4*t*(1.-t)*dip)
		_bar(p,last,v,gauge,Color(Color(WIRE),.945))
		last=v

static func _fence(p):
	var yard=p.frame
	# Three straight edges and two gates. Anchors are set back from the
	# surveyed limits, leaving clear widths of 8.4m and 2.5m respectively.
	for row in [[0.,-29.1,56.2,0.],[28.1,0.,58.2,90.],
			[-28.1,-10.978,36.244,90.],[-28.1,22.478,13.244,90.],
			[-13.504,29.1,29.192,0.],[16.004,29.1,24.192,0.]]:
		p.frame=yard*Transform3D(Basis(Vector3.UP,deg_to_rad(row[3])),Vector3(row[0],0,row[1]))
		var w=row[2]
		var n=ceili(w/3.65)
		p.wall(0,1.19,0,w,2.38,.173)
		for y in [.285,1.156,2.086,2.31]:
			var thin=y==1.156 or y==2.31
			p.box(0,y,0,w,.049 if thin else .091,.06 if thin else .104,MATTE)
		for j in n:
			var x=w*(float(j)/n-.5)
			if j:p.box(x,1.225,0,.157,2.419,.157,FRAME)
			if j%4==0:
				_bar(p,Vector3(x,.224,0),Vector3(x+w/n,2.105,0),.079,MATTE)
			for r in [1,2,3]:p.box(x+r*.25*w/n,1.179,0,.043,1.786,.047,"59625f")
	p.frame=yard
	for s in [-1,1]:
		for edge in [-1,1]:p.box(28.1*edge,1.253,s*29.1,.21,2.484,.21,FRAME)
		p.box(2.5+s*1.408,1.267,29.1,.274,2.522,.276,IRON)
		var z=11.5+s*4.356
		p.box(-28.1,1.291,z,.312,2.583,.312,IRON)
		p.box(-28.1,2.615,z,.39,.101,.39,FRAME)
		p.box(-28.1,2.748,z,.273,.184,.268,Color(1.,.793,.506,.79))
		p.box(-28.1,2.879,z,.347,.099,.34,IRON)
		p.box(-27.92,.202,z+s*.18,.681,.404,.692,"968774")
		# Sliding leaves parked inside the line, off the travel surface.
		p.box(-27.833,1.217,z+2.138*s,.092,1.786,4.17,SEA)
		for h in [.365,2.083]:p.box(-27.807,h,z+2.136*s,.212,.113,4.233,IRON)
		for j in 5:p.box(-27.926,1.231,z+(.122+j*.977)*s,.142,1.788,.072,FRAME)
		p.box(-28.175,1.535,z+1.371*s,.157,.207,1.149,IRON)
		p.box(-28.258,1.535,z+1.371*s,.069,.804,1.183,IRON)
		p.box(-28.307,1.541,z+1.371*s,.041,.731,1.098,OCHRE)
		for i in 3:p.box(-28.336,1.722-.177*i,z+1.371*s,.024,.088,.856-.126*i,IRON)

static func _tank(p,unit):
	# Flanged housings with a pale enamel conservator. Three paint eras
	# and a single repair panel make the third unit a later replacement.
	var tint=["68817b","577375","72878a"][unit+1]
	p.patch(0,0,10.26,7.43,"ada592",.074)
	p.box(0,.082,0,8.149,.022,5.423,"696458")
	p.wall(0,1.894,0,7.726,3.788,4.908)
	p.box(0,.274,0,7.73,.375,4.922,"847e70")
	p.box(0,.55,0,7.34,.243,4.48,IRON)
	p.box(0,2.187,0,6.674,3.201,3.918,tint)
	p.box(0,3.841,0,7.151,.231,4.234,MATTE)
	p.box(0,3.989,0,7.227,.092,4.316,PALE)
	for s in [-1,1]:
		p.box(3.337*s,2.154,0,.985,2.819,4.162,CAST_COLOR)
		for j in 8:p.box(3.514*s,2.15,-1.804+j*.514,.939,2.666,.234,tint)
		p.box(2.451*s,2.073,2.051,1.054,2.724,.489,tint)
		for j in 6:p.box(2.451*s,1.039+j*.407,2.311,1.159,.196,.324,MATTE)
		p.box(2.293*s,4.282,1.29,.23,.543,.511,IRON)
		p.box(2.293*s,4.79,1.29,.174,1.087,1.109,IRON)
		p.box(2.736*s,.128,3.229,1.491,.106,.247,OCHRE)
	p.box(0,4.79,1.29,5.426,1.031,.787,PALE)
	p.box(0,4.79,1.29,5.41,.683,1.014,"9aaca7")
	p.box(-.617,2.174,2.08,1.951,1.97,.344,MATTE)
	p.box(-.617,2.175,2.289,1.819,1.856,.101,tint if unit!=1 else "849397")
	p.box(-.623,2.607,2.354,1.377,.521,.037,IRON)
	for i in 3:p.box(-1.112+.489*i,2.607,2.38,.307,.299,.053,PALE if i!=2 else OCHRE)
	p.box(.074,1.851,2.378,.092,.451,.133,PALE)
	p.box(1.352,2.865,2.027,.729,.557,.164,OCHRE)
	p.box(1.351,2.897,2.131,.525,.101,.064,IRON)
	for j in [-1,0,1]:_ceramic(p,2.027*j,4.035,-.91,1.942,.797,j==0)

static func _ceramic(p,x,y,z,h,width,dark=false):
	var tint="91553b" if dark else PORCELAIN
	var stem="583932" if dark else "456260"
	p.box(x,y+h*.5,z,width*.365,h,width*.365,stem)
	for i in 5:
		var d=width*(.996-i*.065)
		p.box(x,y+(.147+.159*i)*h,z,d,.084*h,d,tint,PI*.25)
	for t in [.05,.943]:p.box(x,y+h*t,z,.52*width,h*.102,.52*width,MATTE)

static func _bay(p,unit):
	p.patch(0,-15.61,10.26,3.479,"aba28d",.086)
	p.box(0,.189,-15.61,9.723,.22,2.573,"817c6c")
	p.wall(0,1.037,-15.61,9.72,2.046,2.571)
	for x in [-4.063,0.,4.063]:p.box(x,1.161,-15.61,.366,1.729,1.235,FRAME)
	p.box(0,2.04,-15.61,9.16,.241,1.505,MATTE)
	for s in [-1,0,1]:
		var x=3.523*s
		p.box(x,2.309,-15.61,1.664,.338,1.377,FRAME)
		_ceramic(p,x,2.478,-15.61,2.751,1.061,unit!=0)
		_bar(p,Vector3(x,5.154,-15.61),Vector3(x+.792,5.749,-15.61),.203,PALE)
	p.box(.021,1.324,-14.729,1.621,1.408,.611,SEA)
	p.box(.021,1.333,-14.411,1.452,1.279,.077,FRAME)
	for j in 4:p.box(.032,1.076+j*.15,-14.366,1.157,.084,.033,MATTE)

static func _porch(p,z,height):
	# Open trusses preserve the valley view along the north fence.
	for x in [-25.16,-9.,9.,25.16]:
		p.box(x,.189,z,1.776,.363,1.711,"a9a18e")
		p.box(x,.467,z,1.199,.278,1.127,IRON)
		p.wall(x,height*.5,z,1.681,height,1.627)
		for s in [-1,1]:
			p.box(x+.407*s,height*.5+.291,z,.205,height-.574,.456,FRAME)
			_bar(p,Vector3(x+.394*s,height-2.41,z),Vector3(x+2.15*s,height-.096,z),.196,MATTE)
		for j in 3:
			var rise=(height-1.02)/3.
			var side=1. if j%2 else -1.
			_bar(p,Vector3(x+.406*side,.722+j*rise,z),Vector3(x-.406*side,.722+(j+1)*rise,z),.134,MATTE)
	p.box(0,height-.046,z,54.973,.219,.61,MATTE)
	p.box(0,height+1.269,z,54.973,.202,.608,FRAME)
	for j in 28:
		var x=-27.3+1.95*j
		var y=height-.041
		_bar(p,Vector3(x,y+1.316*(j%2),z),Vector3(x+1.95,y+1.316*(1-j%2),z),.148,FRAME)
	for s in [-1,1]:
		p.box(27.304*s,height+.619,z,.188,1.361,.414,MATTE)
		p.box(25.16*s,height+1.524,z,.358,.319,.351,IRON)
		p.box(25.16*s,height+1.777,z,.293,.197,.286,Color(1.,.79,.38,.79))
	for section in [-1,0,1]:
		for j in [-1,0,1]:
			var x=section*PITCH+3.523*j
			_ceramic(p,x,height-1.816,z,1.713,.709,false)

static func _spans(p):
	for section in [-1,0,1]:
		for j in [-1,0,1]:
			var x=section*PITCH+3.523*j
			var a=Vector3(section*PITCH+j*2.027,5.929,-.91)
			var b=Vector3(x,8.678,-7.309)
			var c=Vector3(x,10.619,-24.76)
			_curve(p,a,b,.821)
			_curve(p,b,c,1.214)
			_curve(p,Vector3(x+.779,5.735,-15.61),b,.674,.064)
	# A single high silhouette at the east edge gives the valley skyline
	# a distinctive end. Keep all spans within the authored backdrop.
	var mast=25.134
	p.box(mast,.26,-15.611,2.57,.51,2.421,"ada997")
	p.box(mast,7.663,-15.611,.632,14.891,.682,FRAME)
	p.wall(mast,1.5,-15.611,2.463,3.,2.361)
	for s in [-1,1]:
		_bar(p,Vector3(mast,10.582,-15.611),Vector3(mast,13.923,-15.611+s*3.817),.247,MATTE)
	p.box(mast,13.974,-15.611,1.367,.372,9.228,MATTE)
	for j in [-1,0,1]:
		var z=-15.611+3.731*j
		_ceramic(p,mast,14.16,z,1.814,.845,true)
		_curve(p,Vector3(PITCH+3.523*j,10.619,-24.76),Vector3(mast,15.942,z),1.303)

static func _service(p):
	# Sheltered spares face the loading strip. Caps and split doors vary
	# in size, with a dark slot recessed into the outer side of each.
	for i in 3:
		var x=-21.599+5.934*i
		var height=[2.644,3.13,2.83][i]
		p.patch(x,22.165,5.276,6.918,"a49d8c",.062)
		p.wall(x,height*.5,22.165,4.418,height,4.372)
		p.box(x,.206,22.165,4.811,.302,4.732,"706e62")
		p.box(x,height*.5+.158,22.165,4.445,height-.325,4.364,SEA if i==2 else FRAME)
		p.box(x,height,22.165,4.71,.177,4.638,PALE)
		p.box(x,height-.143,19.96,4.505,.117,.249,MATTE)
		for s in [-1,1]:
			p.box(x+.994*s,height*.465,19.958,1.927,height*.688,.13,MATTE)
			p.box(x+.994*s,height*.465,19.877,1.851,height*.652,.088,FRAME if i==2 else SEA)
			p.box(x+.281*s,height*.49,19.812,.121,.382,.078,PALE)
			for j in 4:p.box(x+1.117*s,height*.272+j*.126,19.818,1.169,.064,.043,MATTE)
			p.box(x+2.159*s,.588,19.103,.257,1.095,.268,OCHRE)
			p.box(x+2.159*s,.958,19.103,.278,.134,.285,IRON)
		p.box(x+1.369,height*.682,19.797,.739,.385,.092,OCHRE)

static func shots():
	return [
		["Trạm phân phối",-579.,26.,-107.,-619.,6.,-148.],
		["Lối xe vào",-649.,3.16,-132.,-625.,5.37,-143.],
		["Dãy máy biến áp",-628.,3.162,-134.29,-616.5,5.613,-144.39],
		["Giàn thép",-610.,3.12,-164.,-634.5,6.819,-149.]]

static func walk_routes():
	return [
		[Vector2(-646.,-132.),Vector2(-593.,-132.),Vector2(-593.,-121.),Vector2(-614.,-121.),Vector2(-614.,-113.)],
		[Vector2(-614.,-121.),Vector2(-614.,-138.),Vector2(-623.,-138.),Vector2(-623.,-164.),Vector2(-637.,-164.)],
		[Vector2(-623.,-154.),Vector2(-593.,-154.)]]

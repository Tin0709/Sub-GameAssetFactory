extends RefCounted
## Sycamore Valley • the two stock bays and mill scales occupy the lower yard.
## All heights below are local to the station terrace. The belt projects through
## SV-B's dark transfer collar. Its angled skin and rails are scenic, not stairs.
const Signs=preload("derby_board.gd")
const Rust="984e34"
const Shade="293237"
const Steel="49585a"
const Edge="8d9890"
const Ochre="dea137"
const Enamel="436e68"
const Green="31514e"
const Milk="e6dbb8"
const Gravel="78736a"
const Lamp=Color(1.,.93,.79,.79)
const PORT_Z=-156.5
const SILL=1.5
const FEED=Vector2(-855.6,6.34)
const PORT=Vector2(-790.47,21.)
const COAL=["282c32","33373c","2e3038","353940","2b2f33","393b40"]
const CINDERS=["333537","41434a","2b2d32","43484b"]
const PARK=Vector3(-842.,.031,-113.9)
const PAINT="bd692f"
const OXIDE="81452c"
const RUBBER="202127"
const CHROME="bcbcae"

static func build(p):
	p.frame=Transform3D(Basis.IDENTITY,Vector3(0,SILL,0))
	yard(p)
	bay(p,-134.2,11,0)
	bay(p,-108.,7,1)
	spillage(p)
	hauler(p)
	house(p)
	trestle(p)
	scale_house(p)
	preload("street_stock.gd").season(p,"Valley • closed scales",74.,closed.bind(p),true)
	p.frame=Transform3D.IDENTITY

static func yard(p):
	# Forklift cut, concrete scale cradle and two return aprons share edges.
	# The east side stays open to the station's service lane at both ends.
	p.patch(-843.,-173.,58.,10.,Gravel,.029)
	p.patch(-843.,-160.,58.,16.,"928b7b",.033)
	p.patch(-858.,-124.,28.,56.,"6c6862",.027)
	p.patch(-835.,-124.,18.,56.,"696867",.031)
	p.patch(-820.,-124.,12.,56.,"8e8778",.028)
	p.patch(-843.,-93.,58.,6.,Gravel,.024)
	for i in 5:
		p.box(-835.,.038,-150.+i*11.9,.117,.014,4.85,"d3ac5b")
	for z in [-166.,-161.4,-156.8]:
		p.box(-833.,.038,z,37.5,.01,.038,"5d5d58")
	for x in [-850.3,-841.,-831.7,-822.4]:
		p.box(x,.041,-160.,.044,.016,15.962,"636158")
	# Twin tire paths fade into clean paving at each end. The track on
	# the weighbridge is already part of the deck, so stop at its lip.
	for side in [-1.,1.]:
		var x=PARK.x+side*.983
		wear(p,Vector2(x,-98.),Vector2(x,-104.6),.218,"656463")
		wear(p,Vector2(x,-104.6),Vector2(x,-110.9),.245,"615f5e")
		wear(p,Vector2(x,-110.9),Vector2(x,-117.),.262,"5c5b5a")
		wear(p,Vector2(x,-117.),Vector2(x,-122.2),.274,"605f5e")
		wear(p,Vector2(x,-122.2),Vector2(x,-126.2),.229,"656463")
		x=-827.9+side*1.008
		wear(p,Vector2(x,-97.),Vector2(x,-104.05),.275,"605f5e")
		wear(p,Vector2(x,-123.95),Vector2(x,-131.2),.274,"5f5e5d")
		wear(p,Vector2(x,-131.2),Vector2(x,-137.6),.219,"656463")
	# Pale mill rails on the outside of the property. Leave a gate on the
	# south at the scales and a vehicle escape to the north-east.
	fence(p,-871.4,-134.,87.,90.)
	fence(p,-850.65,-177.5,41.5,0.)
	fence(p,-861.2,-90.5,20.4,0.)

static func wear(p,a:Vector2,b:Vector2,width:float,tint:String,top:=.035,lap:=0.,concrete:=false):
	# Keep the asphalt or concrete pixel print across the tire pigment.
	# It lies only 4–6 mm above the apron, with no free-standing sides.
	var ink=Color(tint)
	if p.street_daylight:ink.a=(232. if concrete else 231.)/255.
	var center=(a+b)*.5
	p.box(center.x,(top+.024)*.5,center.y,width,top-.024,a.distance_to(b)+lap,ink,atan2(b.x-a.x,b.y-a.y))

static func spillage(p):
	# Loader scoops fan outward from the two faces. Break the footprint
	# into successive scrapes and let the asphalt show between them.
	for lip in [Vector2(-847.26,-133.96),Vector2(-851.27,-109.314)]:
		for i in 8:
			var run=1.27+.68*cos(i*1.83)+.56*sin(i*2.56)
			var z=lip.y+(i-3.5)*1.04
			p.box(lip.x+run*.5,.027,z,run,.009,1.033,"464447" if i%3 else "4f4d4d")
			p.box(lip.x+run+.343,.026,z+.163,.696,.008,.442,"575455")
			if i%3!=0:
				p.box(lip.x+run+.72,.064,z+.14,.191,.082,.134,CINDERS[i%4],i*.317)
	# Follow concentric arcs, overlapping each chord out to the outside
	# of the bend. Alternating heights keep those joins off the same plane.
	var pivot=Vector2(-847.,-142.)
	var arc=PI/24.
	var tones=["474647","4c4b4c","545353","595858","5b5a59","5e5d5d",
		"605f5f","626160","61605f","636261","656463","676665"]
	for side in [-1.,1.]:
		var radius=9.+side*1.069
		var previous=pivot+Vector2.DOWN*radius
		for i in tones.size():
			var next=pivot+Vector2.DOWN.rotated(-arc*(i+1))*radius
			var width=.303-.007*i
			var concrete=next.x< -844.
			var top=(.033 if concrete else .036)+.0015*(i%2)
			wear(p,previous,next,width,tones[i],top,width*tan(arc*.5)+.008,concrete)
			previous=next

static func hauler(p):
	# Tandem dump, waiting nose out in the west pull-off. Neither mirror
	# nor hull enters the live outbound lane. Datum is the finished bay.
	var home=p.frame
	p.frame=home.translated_local(PARK)
	tandem(p)
	p.frame=home

static func tandem(p,tanker:=false):
	var enamel="943d2b" if tanker else PAINT
	p.wall(0,1.35,-1.495,2.433,2.7,4.872)
	p.wall(0,1.475,1.78,2.312,2.95,1.664)
	p.wall(0,.939,3.22,2.246,1.878,1.216)
	p.box(0,.004,-.14,2.059,.012,7.414,"4b4847")
	p.box(0,.014,-.12,1.734,.017,6.98,"383636")
	p.box(0,.744,-.009,1.483,.588,7.389,"303338")
	for axle in [-2.908,-1.675,2.997]:
		p.box(0,.016,axle,2.319,.027,.732,"2f2e2d")
		for s in [-1.,1.]:tire(p,s,axle)
	if tanker:
		preload("slate_tank.gd").build(p)
	else:
		dump_body(p)
	for s in [-1.,1.]:
		p.box(s*.939,.682,-.199,.491,.609,1.578,"777874")
		for z in [-.739,.361]:p.box(s*.963,.679,z,.492,.634,.108,Shade)
		p.box(s*1.002,1.068,.688,.31,1.421,.276,Shade)
		p.box(s*1.003,2.477,.691,.142,1.526,.142,Edge)
	# Squared bonnet, split windshield and cream roof over a faded cab.
	p.box(0,1.406,1.773,2.276,1.199,1.527,enamel)
	p.box(0,2.407,1.761,2.178,.829,1.408,"354d56")
	p.box(0,2.892,1.787,2.358,.177,1.635,Milk)
	p.box(0,2.417,2.484,.061,.817,.069,Shade)
	p.box(0,1.61,3.119,1.425,.986,1.251,enamel)
	p.box(0,2.107,3.157,1.294,.091,1.188,"af5536" if tanker else "cf823e")
	p.box(0,1.483,3.761,1.249,1.104,.107,CHROME)
	p.box(0,1.482,3.822,1.132,.987,.042,RUBBER)
	for i in 5:p.box(0,1.132+i*.17,3.846,1.12,.053,.038,Edge)
	p.box(0,.723,3.801,2.439,.375,.237,CHROME)
	p.box(0,.753,3.927,.385,.167,.022,"4a5557")
	for i in range(-2,3):p.box(i*.427,2.991,2.501,.109,.083,.149,Ochre)
	for s in [-1.,1.]:
		for z in [1.102,2.423]:p.box(s*1.059,2.404,z,.138,.84,.157,enamel)
		p.box(s*1.138,1.822,1.779,.038,.095,1.491,Milk)
		p.box(s*1.158,1.649,1.259,.052,.068,.244,Shade)
		p.box(s*1.255,2.157,2.32,.349,.069,.073,Steel)
		p.box(s*1.417,2.379,2.319,.148,.539,.203,Shade)
		p.box(s*.515,2.069,2.475,.837,.046,.046,Shade)
		p.box(s*1.011,1.241,3.109,.622,.307,1.372,OXIDE)
		p.box(s*.957,1.42,3.122,.561,.183,1.304,enamel)
		p.box(s*.966,1.243,3.811,.397,.177,.059,Milk)
		p.box(s*1.203,1.39,3.79,.119,.137,.06,"eb922f")
		for i in 2:p.box(s*(1.158-i*.099),.489+i*.244,1.532,.312,.087,.986,Edge)

static func dump_body(p):
	# Empty high-side steel body. The dark liner is open and the gate
	# hangs below a pair of trunnions at the back of the two side rails.
	p.box(0,1.175,-1.49,2.337,.228,4.862,Shade)
	p.box(0,1.291,-1.49,2.13,.057,4.668,"403d3d")
	for j in 4:p.box(-.58+j*.39,1.331,-2.15+.322*j,.186,.027,2.241,"534b43")
	p.box(0,2.253,.842,2.349,2.004,.151,Green)
	p.box(0,3.282,1.138,2.483,.125,.864,Steel)
	p.box(0,2.031,-3.848,2.257,1.494,.179,Green)
	p.box(0,1.351,-3.973,2.457,.16,.143,Steel)
	for i in [-1.,0.,1.]:p.box(i*.506,2.071,-3.945,.116,1.317,.085,Enamel)
	for s in [-1.,1.]:
		p.box(s*1.131,2.021,-1.485,.153,1.508,4.618,Green)
		p.box(s*1.149,2.791,-1.487,.232,.122,4.817,"5c7770")
		p.box(s*1.163,1.339,-1.489,.196,.161,4.844,Steel)
		for i in 6:p.box(s*1.211,2.073,-3.786+i*.913,.096,1.332,.133,Enamel)
		for i in 3:p.box(s*1.266,1.338,-3.393+i*1.834,.027,.073,.537,Milk)
		p.box(s*1.094,2.715,-3.928,.272,.231,.203,Edge)
		p.box(s*.998,.656,-3.589,.5,1.039,.083,RUBBER)
		p.box(s*.948,1.126,-3.903,.424,.186,.111,"aa3524")

static func tire(p,s,axle):
	var home=p.frame
	var width=.362 if axle>0. else .562
	var hub=home.translated_local(Vector3(s*(1.201-width*.5),.515,axle))
	for i in 4:
		p.frame=hub.rotated_local(Vector3.RIGHT,i*PI*.25)
		p.box(0,0,0,width-i*.004,1.03,.426,RUBBER)
	p.frame=home
	p.box(s*1.209,.515,axle,.062,.555,.555,Edge)
	p.box(s*1.248,.515,axle,.049,.436,.436,Steel)
	p.box(s*1.281,.515,axle,.056,.243,.243,CHROME)

static func fence(p,x,z,w,yaw):
	var yard_frame=p.frame
	p.frame=yard_frame.translated_local(Vector3(x,0,z)).rotated_local(Vector3.UP,deg_to_rad(yaw))
	p.wall(0,1.,0,w,2.,.134)
	var n=ceili(w/4.41)
	var span=w/n
	for i in n+1:
		var u=-w*.5+span*i
		if i>0 or yaw==90.:
			p.box(u,.218,0,.275,.42,.302,"878276")
			p.box(u,1.233,0,.121,1.938,.115,Steel)
		if i==0 or i==n:
			var home=p.frame
			p.frame=home.translated_local(Vector3(u+(.891 if i==0 else -.891),1.,0)).rotated_local(Vector3.BACK,-.756 if i==0 else .756)
			p.box(0,0,0,2.561,.107,.114,Steel)
			p.frame=home
	var cut=.0 if yaw==90. else .096
	for y in [.484,1.293,1.994]:p.box(cut*.5,y,.049,w-cut,.076,.072,Edge)
	p.frame=yard_frame

static func bay(p,z,tiers,id):
	# Three closed edges and one open scraper face. Each course contracts
	# in broad shoulders toward a displaced crown, not a cone of square rings.
	var home=p.frame
	p.frame=home.translated_local(Vector3(-857.,0,z))
	for side in [-1.,1.]:
		p.wall(-.461,1.03,side*10.57,22.346,2.06,.491)
		p.box(-.461,.933,side*10.57,22.346,1.823,.491,"857d71")
		p.box(-.461,1.93,side*10.57,22.445,.217,.562,"a8a18c")
		for x in [-10.92,-5.63,-.328,4.968,10.26]:
			p.box(x,.966,side*10.815,.61,1.925,.507,"726d64")
			p.box(x,2.014,side*10.818,.729,.175,.61,"938f83")
		p.box(10.715,1.011,side*10.57,.083,1.142,.443,Ochre)
		for j in 2:p.box(10.768,.754+j*.429,side*10.57,.045,.172,.461,Shade)
	p.box(-11.376,.927,0,.544,1.836,20.654,"847966")
	p.wall(-11.376,1.,0,.544,2.,20.654)
	p.box(-11.376,1.94,0,.61,.228,20.587,"aaa08c")
	var size=20.57 if id==0 else 16.2
	var cx=-.65 if id==0 else -2.251
	var cz=.24 if id==0 else -1.314
	var dep=19.49 if id==0 else 16.97
	var h=tiers*.63
	p.box(cx,.036,cz,size+.43,.03,dep+.479,"434043")
	# Match the broad break of the pile with two simpler collision prisms.
	p.wall(cx,h*.41,cz,size*.949,h*.82,dep*.64)
	p.wall(cx-.34,h*.31,cz,size*.676,h*.62,dep*.972)
	for i in tiers:
		var t=float(i)/tiers
		var width=size*(1.-t*.871)
		var depth=dep*(1.-t*.844)
		var x=cx-t*1.071+.28*sin(1.2*i)
		var center=cz+t*(2.31 if id==1 else -1.07)
		var y=.046+.63*i
		var mid=depth*(.573+.054*cos(i*.94))
		p.box(x,y+.315,center,width,.63,mid,COAL[(i+id)%6])
		for s in [-1.,1.]:
			var wing=(depth-mid)*.5
			var length=width*(.689+.021*sin(i+s))
			var zp=center+s*(mid+wing)*.5
			p.box(x-.421,y+.315,zp,length,.63,wing,COAL[(i+3-id)%6])
			# Coarse broken facets pick up sunlight at the cut face.
			var f=.23+.09*cos(i*2.71+s)
			p.box(x+width*.5-.297,y+.63+f*.5,center+s*mid*.274,.463,f,.74+.092*cos(i),CINDERS[i%4])
			if i%2==0 and wing>.78:
				p.box(x+length*.228*s,y+.769,zp+s*(wing*.5-.351),.733,.298,.61,CINDERS[(i+1)%4])
	for j in 13:
		var x=cx+size*.5+.741*sin(j*.767)-.014
		var rise=.119+.061*sin(j*1.67)
		p.box(x,.023+rise*.5,cz-6.+j,.194+.051*sin(j),rise,.363,CINDERS[j%4],j*.427)
	p.frame=home

static func house(p):
	# The older masonry receiving tower frames a shuttered hopper mouth.
	var home=p.frame
	p.frame=home.translated_local(Vector3(-859.25,0,PORT_Z))
	p.wall(0,5.43,0,8.926,10.86,9.82)
	p.box(0,.279,0,9.161,.512,9.993,"787365")
	p.box(0,2.893,0,8.782,4.766,9.678,Rust)
	p.box(0,5.247,0,9.141,.276,9.968,"a39882")
	p.box(0,7.491,0,8.864,4.276,9.715,Green)
	p.box(0,9.823,0,9.41,.413,10.38,Steel)
	p.box(0,10.107,0,9.726,.192,10.695,Edge)
	p.box(0,10.774,0,4.871,1.185,6.466,Enamel)
	p.box(0,11.408,0,5.181,.161,6.782,Steel)
	for s in [-1.,1.]:
		for x in [-4.147,-1.613,1.613,4.147]:
			p.box(x,2.699,4.898*s,.434,5.291,.493,"87513e")
			p.box(x,7.463,4.863*s,.258,4.124,.197,Edge)
		p.box(0,7.999,4.894*s,7.744,1.412,.112,"688182")
		p.box(0,8.001,4.963*s,7.768,.089,.06,Shade)
		for i in range(-3,4):p.box(i*1.111,7.998,4.972*s,.072,1.43,.07,Steel)
		for j in 4:p.box(0,10.483+j*.19,3.239*s,4.227,.109,.122,Shade)
		p.box(0,2.14,4.853*s,2.829,3.814,.134,Shade)
		for i in 8:p.box(0,.515+i*.453,4.936*s,2.704,.411,.067,Steel)
		p.box(0,4.215,5.297*s,3.753,.211,1.046,Green)
		p.box(0,4.071,5.512*s,1.03,.114,.241,Lamp)
	p.box(0,6.252,4.961,5.032,1.132,.191,Milk)
	p.box(0,6.252,5.071,4.914,1.012,.072,Green)
	Signs.paint(p,"NO. 2",0.,6.257,5.114,.104,Milk)
	p.box(4.415,6.437,0,.373,4.479,4.844,Shade)
	p.box(4.491,4.302,0,.581,.289,5.658,Ochre)
	# Sunken grate suggested by inset tones. It remains flush and traversable.
	p.box(0,.033,7.561,7.756,.029,3.194,Shade)
	for i in range(-9,10):p.box(i*.399,.054,7.561,.177,.019,3.121,Steel)
	for s in [-1.,1.]:p.box(3.951*s,.052,7.56,.153,.028,3.214,Ochre)
	p.frame=home

static func trestle(p):
	var home=p.frame
	var rise=PORT-FEED
	var span=rise.length()
	var stations=14
	var pitch=span/stations
	var slant=home.translated_local(Vector3(FEED.x,FEED.y,PORT_Z)).rotated_local(Vector3.BACK,rise.angle())
	p.frame=slant
	# Solid stepped steel edge, visible dark return belt and folded covers.
	# The deepest skin remains inside the 4.10 m opening in SV-B.
	p.box(.5*span,-1.599,0,span,.411,3.774,Steel)
	p.box(.5*span,-1.318,0,span,.182,3.921,"716951")
	p.box(.5*span,-.833,-.37,span,.649,2.004,Shade)
	p.box(.5*span,-.438,-.37,span,.144,2.13,"191d21")
	p.box(.5*span,1.478,0,span,.293,4.144,Enamel)
	for side in [-1.,1.]:
		var z=1.919*side
		p.box(.5*span,-1.493,z,span,.497,.177,Green)
		p.box(.5*span,-1.762,z,span,.095,.233,Shade)
		p.box(.5*span,1.284,z,span,.316,.18,Steel)
		p.box(.5*span,1.594,2.079*side,span,.11,.147,Edge)
		p.box(.5*span,.915,1.806*side,span,.715,.082,Green)
		for y in [-1.121,-.671,-.202]:
			p.box(.5*span,y,1.754*side,span,.086 if y> -1. else .173,.095,Ochre)
		for j in stations:
			var x=(j+.5)*pitch
			var sign_dir=1. if j%2==0 else -1.
			p.frame=slant.translated_local(Vector3(x,-.064,z)).rotated_local(Vector3.BACK,sign_dir*atan2(2.829,pitch))
			p.box(0,0,0,Vector2(pitch,2.829).length()-.083,.173,.142,"627574")
			p.frame=slant
			p.box(x,-.684,1.747*side,.086,1.122,.094,Ochre)
			if j%3==1:
				p.box(x,.914,1.868*side,pitch-.254,.707,.062,"687d74" if j%2 else "866451")
		for j in stations+1:
			var x=j*pitch
			p.box(x,-.112,z,.183,2.901,.201,Steel)
			p.box(x,-1.435,z*1.053,.397,.461,.079,Edge)
	for j in stations:
		var x=(j+.5)*pitch
		p.box(x,1.65,0,.102,.086,4.096,Edge)
		if j%3==0:
			p.box(x,-1.88,0,.241,.156,2.279,Shade)
			p.box(x,-1.976,0,.204,.076,1.83,Lamp)
	p.frame=home
	for x in [-840.4,-817.7]:
		var height=FEED.y+(x-FEED.x)*rise.y/rise.x-1.78
		p.frame=home.translated_local(Vector3(x,0,PORT_Z))
		bent(p,height)
	p.frame=home

static func bent(p,h):
	# Pier pairs under alternate joints. The double Warren bracing sits
	# above the pedestrian opening, not across the service road.
	var home=p.frame
	for s in [-1.,1.]:
		var z=s*2.101
		p.wall(0,h*.5,z,1.368,h,1.298)
		p.box(0,.396,z,1.453,.74,1.356,"837c69")
		p.box(0,.841,z,1.524,.208,1.44,"ada48e")
		p.box(0,1.036,z,1.08,.227,1.049,Shade)
		p.box(0,h*.5+.516,z,.457,h-1.049,.644,Steel)
		for i in [-1.,1.]:
			p.box(i*.263,h*.5+.539,z,.084,h-1.105,.799,"627070")
			p.box(i*.478,.986,z+s*.364,.097,.206,.096,Edge)
		p.box(0,1.336,z,.691,.399,.841,Ochre)
		p.box(0,1.83,z,.659,.32,.842,Ochre)
		p.box(0,h-.691,z,.782,.558,.966,Rust)
	p.box(0,h-.261,0,1.236,.591,5.444,Steel)
	p.box(0,h-.539,0,1.407,.111,5.571,Shade)
	var panels=ceili((h-3.3)/4.6)
	var dy=(h-3.3)/panels
	for j in panels:
		p.box(0,3.+j*dy,0,.37,.234,4.171,Steel)
		for s in [-1.,1.]:
			p.frame=home.translated_local(Vector3(.123*s,3.+dy*(j+.5),0.)).rotated_local(Vector3.RIGHT,s*atan2(4.179,dy))
			p.box(0,0,0,.159,Vector2(4.179,dy).length(),.216,Steel if s<0 else Edge)
			p.frame=home

static func scale_house(p):
	# A ticket window on the inbound side of a period mechanical scale.
	# Ground pads are paint only, leaving an uninterrupted northbound run.
	var home=p.frame
	p.frame=home.translated_local(Vector3(-827.9,0,-114.))
	p.box(0,.036,0,5.366,.029,19.892,Shade)
	for j in 5:p.box(0,.052,(j-2)*3.927,4.657,.024,3.853,"857e70" if j%2 else "8f8878")
	for s in [-1.,1.]:
		p.box(s*1.008,.071,0,.342,.015,18.427,"6d665b")
		p.box(s*2.461,.1,0,.291,.112,19.546,Steel)
		for j in 7:p.box(s*2.46,.165,(j-3)*2.9,.245,.033,1.231,Ochre)
	p.box(0,.048,11.236,5.186,.029,.271,Milk)
	p.frame=home.translated_local(Vector3(-821.21,0,-118.11)).rotated_local(Vector3.UP,-PI*.5)
	p.wall(0,1.755,0,5.253,3.51,4.167)
	p.box(0,.21,0,5.527,.391,4.478,"777265")
	p.box(0,1.066,0,5.217,1.347,4.108,Rust)
	p.box(0,1.772,0,5.39,.162,4.231,"c2b598")
	p.box(0,2.433,0,5.092,1.211,3.972,"496368")
	for s in [-1.,1.]:
		for x in [-2.514,-1.326,0.,1.326,2.514]:
			p.box(x,2.442,1.988*s,.129,1.345,.123,Green)
		for z in [-1.,0.,1.]:p.box(2.538*s,2.442,z,.112,1.345,.112,Green)
	p.box(0,3.179,0,5.821,.313,4.785,Enamel)
	p.box(0,3.368,0,5.893,.083,4.878,Milk)
	p.box(0,3.467,0,5.324,.139,4.318,Steel)
	p.box(0,1.765,2.237,2.748,.111,.616,Steel)
	p.box(0,2.981,2.49,3.031,.124,1.165,Green)
	for x in [-1.287,1.287]:
		p.box(x,2.347,2.091,.09,1.149,.12,Shade)
		p.box(x,2.872,2.591,.083,.11,.952,Steel)
	# Enamel shade and recessed tube over the ticket ledge.
	p.box(0,2.876,2.828,1.017,.107,.368,Steel)
	p.box(0,2.793,2.826,.834,.062,.213,Lamp)
	for x in [-.452,.452]:p.box(x,2.785,2.824,.082,.091,.297,Green)
	if "--old-lamps" not in OS.get_cmdline_user_args():
		var lamp=SpotLight3D.new()
		lamp.name="Valley ticket hood"
		lamp.visible=false
		lamp.light_color=Color("ffd391")
		lamp.spot_range=4.19
		lamp.spot_angle=65.
		lamp.spot_attenuation=.81
		lamp.spot_angle_attenuation=.48
		lamp.distance_fade_enabled=true
		lamp.distance_fade_begin=26.
		lamp.distance_fade_length=12.
		lamp.transform=p.frame.translated_local(Vector3(0,2.722,2.826)).rotated_local(Vector3.RIGHT,-PI*.5)
		p.add_child(lamp)
	# Narrow sliding pane and the three-sided brass ticket tray.
	p.box(-.651,2.552,2.041,1.219,.072,.087,Green)
	p.box(-.652,1.845,2.329,.526,.049,.351,"b49658")
	for s in [-1.,1.]:p.box(-.652+s*.245,1.913,2.33,.039,.091,.348,"89673d")
	p.box(0,1.152,2.082,2.894,.769,.129,Milk)
	p.box(0,1.152,2.166,2.79,.684,.073,Green)
	Signs.paint(p,"SCALE",0.,1.149,2.211,.073,Milk)
	p.box(-2.595,1.54,.524,.19,2.427,1.155,Green)
	p.box(-2.694,2.064,.524,.038,.829,.827,"5f777a")
	p.box(-2.718,1.402,.896,.092,.298,.072,Edge)
	p.box(-2.976,.203,.521,.746,.367,1.45,"968e7e")
	p.wall(-2.976,.203,.521,.746,.367,1.45)
	p.box(.889,3.846,-.773,1.281,.641,1.071,"9a9c8c")
	for i in 4:p.box(.889,3.668+i*.122,-.222,1.121,.068,.062,Steel)
	p.frame=home

static func closed(p):
	# Last shift: a shutter across the scale hatch, one faded tally and
	# self-sown shoots at the empty end of the short stockpile.
	var home=p.frame
	p.frame=home.translated_local(Vector3(-821.21,0,-118.11)).rotated_local(Vector3.UP,-PI*.5)
	p.box(0,2.782,2.826,.89,.103,.258,"524c40")
	for i in 4:p.box(0,1.974+i*.259,2.108,2.567,.246,.047,"766047" if i%2 else "917451")
	for x in [-.891,.891]:p.box(x,2.361,2.152,.093,1.049,.053,"604630")
	p.box(.616,2.344,2.141,.479,.641,.022,Milk)
	p.box(.616,2.498,2.158,.374,.089,.016,Rust)
	for j in 3:p.box(.573,2.332-.077*j,2.156,.294,.036,.014,Steel)
	p.frame=home
	# Last ticket wedged behind the driver wiper and brush around
	# the parked rear bogie. Same parked hull across both eras.
	p.frame=home.translated_local(PARK)
	p.box(.578,2.173,2.473,.255,.245,.027,"c9b48a")
	for i in 7:
		var h=.181+.217*absf(cos(i*1.9))
		p.box(1.295+.163*sin(i),h*.5,-3.73+.318*i,.119,h,.149,"81834a" if i%3 else "9b904d")
	p.frame=home
	for i in 19:
		var h=.167+.362*absf(sin(1.213*i))
		p.box(-865.4+i*.821,.026+h*.5,-98.153+.459*sin(i),.177,h,.146,"748443" if i%2 else "958853")

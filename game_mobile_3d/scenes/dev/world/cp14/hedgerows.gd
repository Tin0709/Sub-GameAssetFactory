extends RefCounted
## Red maples along old property lines, shade oaks retained behind the
## commercial strip, and remnants of field windbreaks. Plan metres.
var v
var p
var clearances=[]
var wood_count=0
var town_walk="--original-town-walk" not in OS.get_cmdline_user_args() and "--original-main-street" not in OS.get_cmdline_user_args()

func build(plan,terrain):
	p=plan
	v=terrain
	var saved=p.frame
	p.frame=Transform3D.IDENTITY
	for b in v.layout.buildings:
		var dim=Vector2(b.w,b.d)
		if b.front in ["W","E"]:dim=Vector2(dim.y,dim.x)
		clearances.append(Rect2(Vector2(b.x-600.,b.z-450.)-dim*.5,dim).grow(2.1))
	for b in v.layout.buildings:
		var n=int(b.num)
		if n<22 or n>58:continue
		if plan.settlement.garden_enabled(b.id) and b.id!="Oak-1":continue
		var tr=p.settlement.at[b.id].transform
		var side=b.lotW*.5-1.4
		var verge=b.frontReach-4.8
		var point=tr*Vector3(-side,0,verge)
		plant(point.x,point.z,7.6+(n%6)*.78,3 if n%7 else 5)
		# The new gardens own the rear trees and side boundary.
		if plan.settlement.garden_enabled(b.id):continue
		if n%3!=0:
			point=tr*Vector3(side,0,-b.back+1.86)
			plant(point.x,point.z,8.3+(n%7)*.68,2 if n%4 else 4)
		if n%4==0:
			point=tr*Vector3(-side,0,-b.back+3.18)
			plant(point.x,point.z,6.5,4)
		if n%3!=2:
			var a=tr*Vector3(-side-.77,0,-b.back+1.1)
			var b2=tr*Vector3(-side-.77,0,verge-3.)
			rail(a.x,a.z,b2.x,b2.z,n%3==1)
	# Keep the shopfront view, the petrol pump circulation lanes, the school
	# drop-off and the fire apron open. Heights vary by block and lot age.
	for spec in [
		[-360,-14,-358,-64],[-314,-20,-313,-53],[-285,-33,-259,-32],
		[-252,-11,-251,-56],[-188,-13,-188,-54],[-168,-38,-150,-40],[-101,-56,-77,-53],
		[-265,11,-264,48],[-191,13,-192,60],[-86,15,-85,64],[-69,14,-70,59],
		[32,14,32,65],[60,16,60,55],[92,15,91,60],
		[-142,-84,-69,-86],[-169,-130,-71,-129],[-46,-128,59,-127],
		[-290,-129,-224,-129],[-298,-155,-70,-159],[-36,-167,15,-164],
		[-348,56,-255,58],[-324,90,-328,156],[-214,153,-71,152],[-152,-60,-148,-45],[-104,-40,-93,-42],
		[-131,-56,-119,-59],[-262,-84,-209,-82],
		[88,-33,88,-118],[98,-46,126,-49],[-48,151,63,149],
		[-490,45,-384,46],[-394,-16,-486,-15],[-529,-21,-526,-142],
		[253,-13,257,-75],[273,-78,299,-78],[294,-54,300,-20],
		[312,-23,365,-20],[398,-31,459,-34],[450,-82,481,-115],
		[-325,184,-244,172],[-220,295,-155,287],[-413,141,-365,171],
		[133,146,222,174],[94,211,57,276],[160,349,248,345]
	]:
		var a=Vector2(spec[0],spec[1])
		var b=Vector2(spec[2],spec[3])
		var count=ceili(a.distance_to(b)/10.)
		for j in count+1:
			var bits=absi(hash(Vector2i(a)+Vector2i(19*j,67)))
			if bits%10<2:continue
			var q=a.lerp(b,float(j)/count)+Vector2.from_angle(bits*.001)*1.9
			plant(q.x,q.y,7.2+.68*(bits%8),[2,3,4,2,3,2,4,5,3][bits%9])
	for spec in [[244,-7,281,-7],[310,-7,374,-7],[398,-7,455,-7],[-467,-7,-396,-7],
		[-438,68,-400,68],[-232,207,-231,244 if "--original-yards" in OS.get_cmdline_user_args() else 219],[286,-50,288,-19],[315,-24,357,-24],
		[94,318,136,317],[148,320,176,329],[445,67,477,69]]:
		rail(spec[0],spec[1],spec[2],spec[3],false)
	for site in [[370,-73,11],[372,-49,9],[400,-70,10],[405,-47,8],[379,-79,7],[397,-76,8],
		[284,-64,9],[291,-85,11],[325,-98,9],[340,-98,8],[356,-103,7],[337,-151,9],
		[319,-149,8],[351,-168,10],[396,-168,9],[410,-171,7],[445,-172,10],[458,-169,7],
		[-205,215,10],[-220,240,9],[-182,223,11],[-249,235,8],[-247,210,10],
		[-148,-48,10],[-116,-50,8],[-134,-39,8],[-105,-45,10],[-106,-60,7],[-117,-61,8]]:
		plant(site[0],site[1],site[2],2+int(abs(site[0]))%3)
	rail(367,-42,379,-42,true)
	rail(399,-42,407,-42,true)
	rail(406,-44,406,-73,true)
	rail(298,-115,298,-142,false)
	rail(-210,215,-210,236,false)
	p.frame=saved
	print("CP14 border trees ",wood_count)

func plant(x,z,h,species):
	x=floorf(x)+.5
	z=floorf(z)+.5
	var xy=Vector2(x,z)
	if v.kind(x,z) not in [0,1,2,13,19]:return
	for axis in [Vector2.RIGHT,Vector2.LEFT,Vector2.UP,Vector2.DOWN]:
		if v.kind(x+axis.x*2,z+axis.y*2) in [9,10,11,12,14]:return
	# Library parking spaces and the approach to the town hall.
	if town_walk:
		if Rect2(-81.,-95.,16.,19.).has_point(xy) or Rect2(-136.,-88.,26.,6.).has_point(xy):return
	if Rect2(-266.,-131.,62.,48.).has_point(xy):return
	if Rect2(-141.,-52.,32.,16.).has_point(xy):return
	if absf(z+52.)<13. and minf(absf(x+138.),absf(x+112.))<1.7:return
	for r in clearances:
		if r.has_point(xy):return
	for pole in p.pole_positions:
		if pole.distance_squared_to(xy)<19.:return
	var key=Vector2i((xy/50.).floor())*50
	for s in v.flora.stands[key]:
		if xy.distance_squared_to(Vector2(s.origin.x,s.origin.z))<22.:return
	var root=Vector3(x,v.ground(x,z)-.08,z)
	v.flora.street_tree(root,h,.94,false,species)
	v.flora.stands[key].append(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*clampf(h*.095,.56,1.1)),root))
	wood_count+=1

func rail(x,z,u,t,white):
	var a=Vector2(x,z)
	var b=Vector2(u,t)
	var dir=a.direction_to(b)
	var n=ceili(a.distance_to(b)/2.72)
	var pitch=a.distance_to(b)/n
	var prev=null
	var prev_y=0.
	var axis=Basis(Vector3.UP,-dir.angle())
	for j in n+1:
		var xy=a+dir*j*pitch
		if v.kind(xy.x,xy.y) not in [0,1,2,13,19]:
			prev=null
			continue
		var y=v.ground(xy.x,xy.y)
		p.frame=Transform3D(axis,Vector3(xy.x,y,xy.y))
		p.box(0,.536,0,.155,1.22,.155,"b7b09a" if white else "76502d")
		p.box(0,1.165,0,.168,.054,.168,"e0dabc" if white else "ab7743")
		if prev!=null and absf(prev_y-y)<=.5:
			var level=(prev_y-y)*.5
			for h in [.445,.883]:
				p.box(-pitch*.5,h+level,0,pitch,.151,.085,"c9c6b1" if white else "986634")
			p.wall(-pitch*.5,.51+level,0,pitch,.99,.133)
		prev=xy
		prev_y=y
	p.frame=Transform3D.IDENTITY

extends RefCounted
## County forestry crossing. Pair of weathered steel pony trusses on stone seats.
const CENTER=Vector3(-564.,.19,-277.5)
const ALONG=Vector3(2.,0.,-3.)
const PLANKS=["947051","825e43","956d4c","805d47","876248","9e7756"]
const PATH=[[-569.,-270.],[-559.,-285.],[-558.25,-286.14],[-559.,-287.],[-560.,-289.]]
static func floor_at(x,z,ground):
	var d=Vector3(x,0,z)-CENTER
	var u=ALONG.normalized()
	var along=d.dot(u)
	if absf(along)<=10.28 and absf(d.dot(u.cross(Vector3.UP)))<=1.06:
		return maxf(ground,CENTER.y+maxf(0.,absf(along)-9.)/1.28*(.54 if along>0 else -.255))
	return ground

static func build(p):
	var old=p.frame
	var base=Transform3D(Basis(Vector3.UP,atan2(3.,2.)),CENTER)
	p.frame=base
	p.wall(0,-.113,0,18.,.226,2.12)
	for j in 72:
		var x=(j-35.5)*.25
		var tint="bb935f" if j in [13,14,49] else PLANKS[(j*5+j/7)%6]
		p.box(x,-.064,0,.243,.128,2.12,tint)
		if j%3==1:
			var offset=.15*(j%7-3)
			p.box(x+.052,.002,offset,.029,.006,.47+.06*(j%5),Color(tint).darkened(.16))
		if j%4==0:p.box(x-.058,.002,.62-.18*(j%8),.043,.006,.307,Color(tint).lightened(.11))
	for side in [-1,1]:
		var z=.975*side
		p.wall(0,.551,z,17.85,1.102,.129)
		p.box(0,-.273,z,18.,.315,.187,"57352c")
		p.box(0,.066,z,18.,.132,.166,"844930")
		p.box(0,1.083,z,17.94,.149,.154,"994c31")
		p.box(0,1.168,z,17.962,.04,.179,"bc7452")
		for i in 9:
			var x=(i-4)*2.21
			p.box(x,.206,z,.171,.268,.134,"482b25")
			p.box(x,.493,z,.116,1.173,.118,"69362c")
			for y in [.135,1.008]:
				p.box(x,y,z,.299,.232,.147,"873e29")
				p.box(x,y,z,.063,.063,.187,"44312b")
			if i==8:continue
			p.frame=base.translated_local(Vector3(x+1.105,.57,z)).rotated_local(Vector3.BACK,(1 if i<4 else -1)*.431)
			p.box(0,0,0,2.359,.104,.112,"87422c")
			p.frame=base
		for i in 2:p.box(8.84*side,.66,(.975 if i else -.975),.146,.276,.153,"e4b75d")
		for row in 5:
			p.box(7.95*side,-.644-row*.424,0,1.035,.411,2.55+row*.106,["756f63","888374","656460"][row%3])
		p.box(7.95*side,-.292,0,1.2,.28,2.72,"aca18a")
	for i in 9:
		p.box((i-4)*2.21,-.22,0,.12,.173,2.24,"603833")
		var mid=base*Vector3((i-4)*2.,0,0)
		p.terrain.spans.append(AABB(mid-Vector3(1.28,.37,1.28),Vector3(2.56,.37,2.56)))
	for side in [-1,1]:
		var rise=.54 if side>0 else -.255
		var length=Vector2(1.28,rise).length()
		p.frame=base*Transform3D(Basis(Vector3.BACK,side*atan2(rise,1.28)),Vector3(side*9.64,rise*.5,0.))
		p.wall(0,-.104,0,length,.208,2.12)
		for j in 5:p.box((j-2)*length/5.,-.064,0,length/5.-.005,.128,2.12,PLANKS[j])
	# Ranger rest halfway up the grade. Ends are pale split oak, feet sit
	# on the 26 m shelf, the stone and tread remain untouched underfoot.
	p.place(-609.34,-378.51,0)
	p.frame.origin.y=26.
	for s in [-1,1]:
		p.box(s*.761,.13,0,.277,.354,.535,"533a2a")
		p.box(s*1.18,.377,0,.027,.224,.436,"bc9265")
		p.box(s*1.196,.359,0,.011,.107,.272,"916642")
	p.box(0,.376,0,2.34,.241,.458,"674630")
	p.box(0,.493,0,2.35,.041,.441,"a47a54")
	p.box(-.6,.516,.05,1.111,.01,.025,"775236")
	p.wall(0,.25,0,2.4,.5,.46)
	p.frame=old

# After seeding, so removing a waterside tree does not shuffle the next grove.
static func clear_path(map,groups,trunks):
	for i in range(trunks.size()-1,-1,-1):
		var t=trunks[i]
		var pos=Vector2(t.origin.x,t.origin.z)
		var nearest=Geometry2D.get_closest_point_to_segment(pos,Vector2(-571,-267),Vector2(-558,-287))
		var clear=nearest.distance_squared_to(pos)<12.25
		if absf(pos.x+609.34)<2.3 and absf(pos.y+378.51)<1.55:clear=true
		if not clear and pos.y< -287. and pos.y> -488.:
			for offset in [Vector2.ZERO,Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
				if map.kind(pos.x+offset.x,pos.y+offset.y)==9:
					clear=true
					break
		if clear:
			for trees in groups.values():trees.erase(t)
			trunks.remove_at(i)
	for id in groups.keys():
		if groups[id].is_empty():groups.erase(id)

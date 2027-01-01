extends RefCounted
## Two landings, one half-block drop. West end stays clear of midstream.
const DECK=[
	AABB(Vector3(702.5,-3.25,454.5),Vector3(2.78,.28,2.)),
	AABB(Vector3(698.,-3.78,454.5),Vector3(4.5,.28,2.)),
	AABB(Vector3(695.,-3.78,453.5),Vector3(3.,.28,4.))]
const OAK=["956345","ab7951","a47049","906342","996c50"]
const PILE="674936"
const WATER=-4.05
const HULL=Vector3(700.37,WATER,457.38)

static func floor_at(x,z,ground):
	for slab in DECK:
		if x>=slab.position.x and x<=slab.end.x and z>=slab.position.z and z<=slab.end.z:
			return maxf(ground,slab.end.y)
	return ground

static func build(p):
	var old=p.frame
	p.frame=Transform3D.IDENTITY
	for j in DECK.size():
		var slab=DECK[j]
		var c=slab.get_center()
		var s=slab.size
		p.terrain.spans.append(slab)
		if j==0:
			# Continuous walk surface over the single exposed timber riser.
			var slope=Basis(Vector3.BACK,atan2(.53,1.68))
			p.frame=Transform3D(slope,Vector3(702.5,-3.235,455.5))
			p.wall(0,-.148,0,Vector2(1.68,.53).length(),.296,2.)
			p.frame=Transform3D.IDENTITY
			p.wall(704.27,-3.117,455.5,1.86,.294,2.)
		else:p.wall(c.x,c.y,c.z,s.x,s.y,s.z)
		var count=roundi(s.x/.24)
		var pitch=s.x/count
		var y=slab.end.y
		for i in count:
			var x=slab.position.x+(i+.5)*pitch
			p.box(x,y-.058,c.z,pitch-.007,.116,s.z,OAK[(i*3+j+i/4)%5])
			for side in [-1,1]:
				p.box(x,y+.004,c.z+side*(s.z*.5-.174),.033,.009,.038,"584838")
		for side in [-1,1]:
			p.box(c.x,y-.207,c.z+side*(s.z*.5-.174),s.x,.182,.162,PILE)
	# Pairs of piles are on opposite sides of the joint, clear of the hull.
	for pair in [[695.24,1.87],[697.78,1.87],[698.41,.91],[701.92,.91],[703.62,.91]]:
		var x=pair[0]
		for side in [-1,1]:
			var z=455.5+side*pair[1]
			var low=p.terrain.ground(x,z)-.25
			var high=-2.06 if x>700 else -3.185
			p.box(x,(high+low)*.5,z,.186,high-low,.186,PILE)
			p.wall(x,high-.55,z,.19,1.1,.19)
			p.box(x,high+.018,z,.196,.036,.196,"c29466")
			p.box(x,high-.128,z,.206,.07,.206,"51493e")
			if low<WATER:p.box(x,WATER,z,.203,.158,.203,"433f30")
	for side in [-1,1]:
		var z=455.5+side*.91
		p.box(702.77,-2.207,z,1.914,.125,.133,"b48254")
		p.box(702.77,-2.685,z,1.772,.088,.094,PILE)
		p.wall(702.77,-2.62,z,1.71,.99,.129)
	# Fixed rescue ring facing uphill. Two white straps and dark eyelets.
	p.box(697.78,-2.61,454.,.11,1.79,.131,PILE)
	p.wall(697.78,-2.61,454.,.116,1.79,.144)
	p.box(697.78,-1.805,454.,.144,.125,.96,PILE)
	for i in 16:
		var a=i*TAU/16.
		p.frame=Transform3D(Basis(Vector3.RIGHT,a),Vector3(697.931,-2.326,454.))
		p.box(0,.326,0,.163,.137,.153,"ede1bc" if i%4==0 else "d35a2c")
	for surface in [p.terrain.mat,p.terrain.park]:
		if surface.shader.code.contains("#define HOMESTEAD"):
			surface.set_shader_parameter("mooring",Vector3(HULL.x,HULL.z,1.))
	p.frame=Transform3D(Basis.IDENTITY,HULL)
	preload("paddle_boat.gd").build(p)
	# Bow painter falls towards the water before it rises to the post.
	var start=HULL+Vector3(1.815,.473,0.)
	var knot=Vector3(701.92,-3.29,456.41)
	var prev=start
	for i in range(1,6):
		var t=i*.2
		var tip=start.lerp(knot,t)-Vector3.UP*(t*(1.-t)*.56)
		var axis=tip-prev
		p.frame=Transform3D(Basis(Quaternion(Vector3.FORWARD,axis.normalized())),(tip+prev)*.5)
		p.box(0,0,0,.041,.041,axis.length()+.009,"d1b977")
		prev=tip
	p.frame=Transform3D.IDENTITY
	for i in 2:p.box(knot.x,knot.y-.042*i,knot.z,.221,.036,.221,"d1b977")
	p.frame=old

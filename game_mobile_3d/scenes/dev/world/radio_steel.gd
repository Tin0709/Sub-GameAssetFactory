extends RefCounted
## 1996 county repeater. Altitude is relative to the shared gravel bench.
const RED="c44730"
const BONE="f3e7cb"
const ZINC="7d898a"
const DARK="37414a"
const BOLT="b2b5a9"

# A single, opaque lens. Sample the local grid, including dusk and power
# switching, without introducing another shadow light or transparent halo.
class Beacon extends MeshInstance3D:
	var grid:ShaderMaterial
	var lens:=StandardMaterial3D.new()
	var delay:=0.
	var watts:=-1.
	func setup(material:ShaderMaterial):
		name="County repeater obstruction lamp"
		grid=material
		mesh=BoxMesh.new()
		mesh.size=Vector3(.49,.56,.49)
		cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lens.albedo_color=Color("952314")
		lens.emission_enabled=true
		lens.emission=Color("ff3415")
		lens.emission_energy_multiplier=0.
		mesh.material=lens
	func _process(delta):
		delay-=delta
		if delay>0.:return
		delay=.12
		var level=grid.get_shader_parameter("lamp_power")
		if level==null or level==watts:return
		watts=level
		lens.emission_energy_multiplier=watts*5.5

static func build(p,x:float,z:float):
	var prev=p.frame
	var foot=Transform3D(Basis.IDENTITY,Vector3(x,p.terrain.ground(x,z),z))
	p.frame=foot
	for sx in [-1,1]:
		for sz in [-1,1]:
			var u=sx*3.3
			var v=sz*3.3
			p.box(u,.115,v,1.12,.49,1.12,"807a6c")
			p.box(u,.393,v,.883,.223,.883,"aba38f")
			p.box(u,.538,v,.685,.096,.685,DARK)
			p.box(u,.708,v,.45,.258,.45,RED)
			for i in [-1,1]:
				for j in [-1,1]:p.box(u+.268*i,.611,v+.268*j,.071,.09,.071,BOLT)
			p.wall(u,1.18,v,1.04,2.54,1.04)
	# Each face contributes its left leg. The diagonal joins the opposite
	# corner on the next, narrower ring. Flipped second brace sits inboard.
	for stage in 7:
		var y=.72+stage*5.
		var a=3.3-.39*stage
		var b=a-.39
		var paint=RED if stage%2==0 else BONE
		var thick=.284-.016*stage
		for side in 4:
			p.frame=foot*Transform3D(Basis(Vector3.UP,side*PI*.5),Vector3.ZERO)
			beam(p,Vector3(-a,y,a),Vector3(-b,y+5,b),thick,paint)
			# The open base permits a lineman to walk to the inner ladder.
			var h=2.62 if stage==0 else 0.
			var r=a-.078*h
			p.box(0,y+h,r,2.*r,.149,.139,paint)
			for s in [-1,1]:
				var inset=.079*s
				beam(p,Vector3(-s*r,y+h,r+inset),Vector3(s*b,y+5.,b+inset),.107,paint)
			p.box(-b,y+5.,b,thick+.082,.283,thick+.084,paint)
			if stage==6:p.box(0,y+5.,b,2.*b,.165,.189,paint)
	p.frame=foot
	ladder(p)
	platform(p,25.72,1.75)
	platform(p,35.72,1.24)
	# Two differently sized microwave links on independent azimuths.
	p.frame=foot*Transform3D(Basis(Vector3.UP,.64),Vector3(0,27.84,0))
	dish(p,2.26,1.)
	p.frame=foot*Transform3D(Basis(Vector3.UP,-1.61),Vector3(0,22.97,0))
	dish(p,2.24,.72)
	p.frame=foot
	p.box(0,38.54,0,.246,5.75,.246,RED)
	for side in 4:
		p.frame=foot*Transform3D(Basis(Vector3.UP,side*PI*.5),Vector3.ZERO)
		for y in [37.68,39.3]:
			p.box(0,y,.719,.136,.111,1.45,ZINC)
			p.box(0,y,1.397,.207,.168,.192,DARK)
		p.box(0,38.562,1.526,.324,2.245,.238,BONE)
		p.box(0,37.427,1.526,.333,.071,.243,ZINC)
		p.box(0,40.1,1.407,.074,1.6+side*.225,.076,ZINC)
	p.frame=foot
	p.box(0,41.386,0,.625,.152,.62,DARK)
	p.box(0,42.064,0,.536,.085,.54,DARK)
	var beacon=Beacon.new()
	beacon.setup(p.clay)
	beacon.position=foot.origin+Vector3.UP*41.742
	p.add_child(beacon)
	p.frame=prev

static func beam(p,a:Vector3,b:Vector3,width:float,paint:String):
	var axis=(b-a).normalized()
	var x=axis.cross(Vector3.BACK).normalized()
	var z=x.cross(axis)
	var basis=Basis(x,axis,z).scaled_local(Vector3(width,a.distance_to(b),width))
	p.batch(p.frame*Transform3D(basis,(a+b)*.5),Color(paint))

static func platform(p,y,r):
	p.box(0,y,0,r*2.,.171,r*2.,DARK)
	var start=p.frame
	for s in 4:
		p.frame=start*Transform3D(Basis(Vector3.UP,PI*.5*s),Vector3.ZERO)
		p.box(-r,y+.558,r,.084,1.11,.086,ZINC)
		p.box(0,y+.58,r,r*2.,.064,.066,ZINC)
		p.box(0,y+1.119,r,r*2.,.087,.088,BOLT)
	p.frame=start

static func dish(p,distance,scale_factor):
	var start=p.frame
	p.box(0,0,distance*.5,.267,.249,distance,DARK)
	# Stepped octagonal weather cover and dark mounting drum.
	p.frame=start*Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*scale_factor),Vector3(0,0,distance))
	p.box(0,0,0,.699,.623,.638,ZINC)
	for i in 7:
		var span=[1.06,1.72,2.016,2.016,2.016,1.72,1.06][i]
		var y=(i-3)*.287
		p.box(0,y,.394,span,.287,.329,ZINC)
		p.box(0,y,.565,span-.117,.287,.074,BONE)
	p.box(0,0,.612,.265,.233,.054,"d2c5ac")
	p.frame=start

static func ladder(p):
	# Steel cross ties brace the ladder and carry the dish support riser.
	for stage in range(1,7):
		var half_span=3.3-.39*stage
		p.box(0,.72+5.*stage,0,2.*half_span,.123,.177,ZINC)
	p.box(0,25.72,0,.138,10.,.131,DARK)
	# Only the rails cross long sight lines. Cull the closely spaced rungs
	# before they shimmer, with one shared material and no collision per step.
	for s in [-1,1]:p.box(.293*s,17.9,0,.082,35.91,.094,ZINC)
	p.wall(0,1.55,0,.681,3.14,.108)
	p.box(0,1.32,.099,.738,2.53,.106,"56605e")
	p.box(0,2.07,.17,.547,.341,.044,BONE)
	p.box(0,2.146,.203,.501,.109,.031,RED)
	for y in [2.016,1.952]:p.box(0,y,.201,.331,.03,.03,DARK)
	p.box(.343,1.125,.17,.209,.093,.129,DARK)
	p.box(.348,1.056,.24,.101,.124,.056,"d79c3c")
	var m=MultiMesh.new()
	m.mesh=BoxMesh.new()
	m.mesh.material=p.clay
	m.transform_format=MultiMesh.TRANSFORM_3D
	m.use_colors=true
	m.instance_count=100
	for i in m.instance_count:
		m.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3(.56,.054,.063)),Vector3(0,2.74+.329*i,0)))
		m.set_instance_color(i,Color(BOLT).srgb_to_linear())
	var rack=MultiMeshInstance3D.new()
	rack.name="Repeater ladder rungs"
	rack.multimesh=m
	rack.transform=p.frame
	rack.visibility_range_end=102.
	rack.visibility_range_end_margin=5.
	rack.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(rack)

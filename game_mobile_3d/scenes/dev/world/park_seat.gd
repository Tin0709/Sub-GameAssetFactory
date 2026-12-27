extends "../architecture/creek/kit.gd"
## Mill Green, standard park board bench. The front of the seat faces +Z.
## Reuse a single set of slats and its contact field along the promenade.
const GARDENS=[[0,3],[1,2],[2,0],[3,1],[0,1],[1,0]]
const SLATS=["ac6739","b97543","a46337","b7703d"]
const FRAME="28423f"
const STONE_CAP="c2ad88"
const STEP_Y=-.027

func build(plan,x,z,direction,index,other):
	position=Vector3(x,STEP_Y,z)
	rotation.y=PI if direction>0 else 0.
	joint_span=6
	joint_origin=Vector3(3.,1.,3.)
	if other:reuse_static_geometry(other)
	begin()
	mat.set_shader_parameter("contact_origin",joint_origin)
	mat.set_shader_parameter("contact_scale",Vector3(1./6.,1./12.,1./6.))
	layer="park"
	# Continuous seat and posts allow the player to slide along the front.
	plan.shade(x,z,2.04,.395,.615,.63)
	hit(0,.51,-.042,2.31,1.04,.676)
	for i in 4:
		box(0,.465,-.203+.139*i,2.306,.086,.13,SLATS[i],WOOD,.016)
	for s in [-1,1]:
		var leg=.884*s
		# Enamel supports bolted through two cast feet.
		box(leg,.381,0,.138,.083,.59,FRAME,METAL,.014)
		for end in [-1,1]:
			box(leg,.039,.185*end,.193,.078,.168,"364544",METAL,.01)
			box(leg,.21,.185*end,.104,.265,.104,FRAME,METAL,.013)
		box(leg,.18,0,.064,.085,.31,FRAME,METAL,.008)
		box(leg,.546,-.274,.106,.34,.102,FRAME,METAL,.01)
		box(leg,.582,.204,.079,.171,.072,FRAME,METAL,.013)
		box(leg,.681,-.01,.105,.071,.548,"36514a",METAL,.019)
		plan.shade(x+leg,z,.164,.48,.48,.94)
	frame=Transform3D(Basis(Vector3.RIGHT,-.151),Vector3(0,.617,-.268))
	for i in 3:
		box(0,.076+i*.158,.049,2.306,.139,.084,SLATS[2-i],WOOD,.013)
	for s in [-1,1]:
		box(.884*s,.237,-.034,.109,.486,.079,FRAME,METAL,.011)
		for i in [0,2]:
			box(.884*s,.076+i*.158,.097,.046,.046,.019,"ad966b",METAL,.006)
	at(0,0,0)
	for s in [-1,1]:
		var pot=1.938*s
		planter(pot)
		var point=transform*Vector3(pot,.522,0.)
		plan.shade(point.x,point.z,.731,.724,.56,.92)
		arrange(plan.terrain.flora.borders.cells,point,index,s)
	finish()
	for node in batch_nodes.values():node.visibility_range_end=143.

func planter(x):
	hit(x,.307,0,.903,.621,.903)
	box(x,.055,0,.749,.11,.743,"695144",STONE,.018)
	box(x,.283,0,.802,.364,.801,"965338",BRICK,.021)
	box(x,.449,0,.838,.059,.844,"83472d",STONE,.008)
	box(x,.49,0,.75,.067,.743,"422e25",TAR,.005)
	for side in [-1,1]:
		box(x,.537,.403*side,.899,.125,.096,STONE_CAP,STONE,.013)
		box(x+.402*side,.537,0,.094,.125,.705,STONE_CAP,STONE,.013)

func arrange(pages,point,index,side):
	var variety=GARDENS[index][int(side==1)]
	var seed_id=hash(Vector2i(int(point.x*10.),int(point.z*10.)))
	var turn=float(seed_id&255)*.02454
	for j in 8:
		var a=turn+j*TAU/5.
		var radius=.214 if j<5 else .147 if j!=6 else 0.
		var pos=point+Vector3(cos(a)*radius,0,sin(a)*radius)
		var cell=Vector2i(floori(pos.x*.02),floori(pos.z*.02))*50
		if not pages.has(cell):pages[cell]=[]
		var role=-1 if j<5 else variety
		var scale=.335+.059*sin(2.*a) if j<5 else .531+.084*cos(a)
		pages[cell].append([pos,role,scale,a])

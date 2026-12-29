extends "../architecture/creek/kit.gd"
## A pair of hewn logs across the feeder to West Pond. The east ford
## stays open downstream. No edits to the channel or water heights.
const CENTER=Vector3(-434.,-.78,316.)
const HALF=.82
const PATH=[[-441.,282.],[-440.5,286.5],[-438.5,290.5],[-439.5,295.5],
	[-437.5,300.5],[-437.5,303.5],[-434.5,307.5],[-434.,311.],[-434.,321.],
	[-432.5,323.5],[-431.5,326.5],[-432.5,331.5],[-436.5,334.5],[-442.5,333.5],
	[-446.5,331.5],[-450.5,332.5],[-456.5,335.5],[-460.5,335.5]]
const BARK="64402d"
const HEWN="a7794d"

static func tread(v):
	for i in range(1,PATH.size()):
		if i==8:continue
		var a=Vector2(PATH[i-1][0],PATH[i-1][1])
		var b=Vector2(PATH[i][0],PATH[i][1])
		for z in range(floori(a.y)-4,ceili(b.y)+4):
			for x in range(floori(minf(a.x,b.x))-2,ceili(maxf(a.x,b.x))+2):
				var pos=Vector2(x+.5,z+.5)
				var width=.99 if i<10 else .77
				if pos.distance_squared_to(Geometry2D.get_closest_point_to_segment(pos,a,b))>width*width:continue
				var idx=v.index(x,z)*3
				if v.land[idx]>2:continue
				v.land[idx]=9
				v.land[idx+1]=0
				v.land[idx+2]=0

static func floor_at(x,z,ground):
	if absf(x-CENTER.x)<=HALF and absf(z-CENTER.z)<=5.5:return maxf(ground,CENTER.y)
	if absf(x-CENTER.x)<=HALF and z>321.5 and z<=322.5:
		return maxf(ground,CENTER.y-(z-321.5)*.47)
	return ground

func install(plan):
	name="Willow split crossing"
	plan.add_child(self)
	position=CENTER
	joint_span=10
	joint_origin=Vector3(5,3,5)
	begin()
	mat.set_shader_parameter("contact_origin",joint_origin)
	mat.set_shader_parameter("contact_scale",Vector3(.1,1./12.,.1))
	at(0,0,0)
	layer="walls"
	hit(0,-.17,0,2.*HALF,.34,11.)
	# The averaged collision grid falls below the half-block lip on the
	# southern bank. A buried bevel meets the walking surface without a step.
	frame=Transform3D(Basis(Vector3.RIGHT,atan(.47)),Vector3(0,-.235,6.))
	hit(0,-.08,0,2.*HALF,.16,Vector2(1.,.47).length())
	at(0,0,0)
	plan.terrain.spans.append(AABB(CENTER-Vector3(HALF,.34,5.5),Vector3(2.*HALF,.34,11.)))
	for s in [-1,1]:
		# Level flagstone landing with a buried toe on both banks.
		for j in 3:
			var d=s*(4.25+.5*j)
			for side in [-1,1]:
				var foot=plan.terrain.ground(CENTER.x+.46*side,CENTER.z+d)-CENTER.y
				var depth=maxf(.12,.05-foot)
				box(.46*side,-depth*.5,d,.916,depth,.497,["897f6a","a0967e","938970"][(j+side+3)%3],STONE,.012)
		box(0,-.256,3.89*s,1.98,.272,.196,"423226",WOOD)
		var x=s*.413
		box(x,-.077,0,.808,.154,8.,HEWN if s<0 else "997048",WOOD,.018)
		box(x,-.23,0,.726,.156,7.98,BARK,WOOD)
		box(x,-.349,0,.53,.086,7.97,"4d3426",WOOD)
		for end in [-1,1]:
			box(x,-.178,end*3.996,.69,.217,.017,"845834",END)
		# The two bark skirts retain their waney edges.
		for j in 8:
			box(s*.781,-.162,j-3.5,.093,.134+.028*(j%3),.994,"68432b" if j%2 else "774b2e",WOOD)
		# Timber sills rest on the two gravel shoulders.
		box(0,-.44,s*3.5,2.118,.179,.375,"513929",WOOD,.01)
		for i in [-1,1]:
			var y=plan.terrain.ground(CENTER.x+i*.87,CENTER.z+s*3.5)-CENTER.y
			box(i*.87,(y-.42)*.5,s*3.5,.35,maxf(.15,-y-.39),.43,"726653",STONE)
	# A single upstream handrail keeps the pond side open to fishing.
	for i in range(-3,4,2):
		box(.791,.284,i,.128,1.216,.146,"795438",WOOD,.009)
		box(.791,.9,i,.13,.022,.15,"b48a62",END)
		box(.862,-.16,i,.018,.063,.064,"4c3b31",METAL)
	box(.78,.808,0,.142,.106,6.46,"ab7e52",WOOD,.012)
	hit(.79,.43,0,.148,.86,6.45)
	# Keep both bands in the span batch. Otherwise the sign mesh bounds
	# reach across the channel and draw even when the sign is behind Jade.
	for z in [-3.,3.]:box(.791,.658,z,.133,.085,.151,"e5ab54",WOOD)
	layer="reserve"
	# Repairs straddle the split. No extra collision for iron dogs.
	for z in [-3.52,-.64,3.52]:
		box(0,.008,z,.54,.018,.072,"523b2c",METAL)
		for i in [-1,1]:box(.22*i,.021,z,.047,.015,.046,"826248",METAL)
	for s in [-1,1]:
		box(.76*s,.004,.0,.059,.009,7.88,"744a32",WOOD)
		for j in 5:
			box((.28+.081*(j%2))*s,.005,-3.1+1.54*j,.029,.012,1.11+.14*(j%3),"865a3b",WOOD)
	for i in 19:
		var x=.13+posmod(i*23,54)*.01
		var z=-3.62+i*.392
		box(x if i%2 else -x,.002,z,.042,.006,.137+.1*(i%4),"c19060" if i%3 else "785339",WOOD)
	# Local wayfinding. The pond side remains unmarked on the minimap.
	layer="yard"
	at(-5.5,plan.terrain.ground(-439.5,300.5)-CENTER.y,-15.5,165.)
	box(0,.596,0,.166,1.216,.149,"795138",WOOD,.013,0.,true)
	box(0,1.212,0,.16,.023,.144,"b0926b",END)
	hit(0,.59,0,.17,1.2,.15)
	box(0,.89,.115,.68,.41,.094,"543c2d",WOOD,.018)
	box(0,.89,.166,.613,.342,.016,"335e53",METAL)
	for line in [[-.038,.89,.371],[-.037,.938,.293],[-.026,.842,.262],[.182,.938,.059],[.182,.842,.059],[.157,.89,.052]]:
		box(line[0],line[1],.178,line[2],.048,.012,"efd49c",METAL)
	box(-.139,.904,.186,.029,.031,.008,"433733",METAL)
	box(0,.57,0,.171,.085,.156,"e5ab54",WOOD)
	finish()
	for group in ["walls","reserve","yard"]:
		for node in layers[group].get_children():node.visibility_range_end=146. if group=="walls" else 42.

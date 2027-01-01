extends "../architecture/creek/kit.gd"
## The west entrance ends in a turn pocket beside the field wagon.
const CENTER=Vector2(238.5,-304.5)
const HUB=Vector2(237.85,-303.95)
const RADIUS=4.35
const BIN_RED="a43f2c"
const BIN_OXIDE="783129"
const BIN_BAND="efce8c"
const BIN_STEEL="4b4641"

static func clearance(v):
	for z in range(-312,-289):
		for x in range(227,250):
			var q=Vector2(x+.5,z+.5)
			var d=q.distance_to(CENTER)
			var bay=q.distance_to(Geometry2D.get_closest_point_to_segment(q,Vector2(246.,-307.),Vector2(246.,-302.)))
			var throat=q.distance_to(Geometry2D.get_closest_point_to_segment(q,Vector2(238.,-299.),Vector2(246.,-302.)))
			var verge=.55*sin(q.x*1.36+q.y*.39)+.27*cos(q.y*1.82)
			# Flare the west shoulder into the turn, where the rear wheels cut in.
			var apron=q.distance_to(Geometry2D.get_closest_point_to_segment(q,Vector2(230.,-291.),Vector2(233.7,-300.4)))
			if d>7.22+verge and bay>3.+verge*.45 and throat>2.44 and apron>2.49:continue
			var i=v.index(x,z)*3
			if v.land[i] not in [7,9,10]:continue
			v.land[i]=10 if d>6.31 and x<243 and d<6.85 else 9
			v.land[i+1]=0
			v.land[i+2]=0

func install(p):
	name="Mercer grain wagon"
	p.add_child(self)
	position=Vector3(246.5,-.5,-305.5)
	joint_span=8
	joint_origin=Vector3(4,1,4)
	begin()
	mat.set_shader_parameter("contact_origin",joint_origin)
	mat.set_shader_parameter("contact_scale",Vector3(.125,1./12.,.125))
	layer="walls"
	at(0,0,0)
	preload("mercer_axle.gd").build(self)
	var root=frame
	# Stepped hopper, deep left discharge throat, open rolled rim.
	for i in 6:
		var w=1.41+.15*i
		var length=2.38+.26*i
		box(-.34+i*.068,.998+i*.114,0,w,.114,length,BIN_OXIDE if i<2 else BIN_RED,METAL)
	box(0,1.63,0,2.24,.086,3.83,BIN_OXIDE,METAL)
	hit(0,1.283,0,2.1,.69,3.56)
	hit(0,2.02,0,2.29,.79,3.86)
	for s in [-1.,1.]:
		box(1.11*s,2.,0,.08,.757,3.85,BIN_RED,METAL)
		box(1.111*s,2.39,0,.134,.084,3.97,BIN_OXIDE,METAL,.012)
		box(1.154*s,2.205,0,.012,.088,3.81,BIN_BAND,METAL)
		box(0,2.,1.89*s,2.15,.747,.08,BIN_RED,METAL)
		box(0,2.39,1.893*s,2.11,.084,.127,BIN_OXIDE,METAL)
		box(0,2.205,1.936*s,2.15,.088,.014,BIN_BAND,METAL)
		for z in [-1.86,-.77,.77,1.86]:
			box(1.169*s,1.993,z,.074,.748,.079,BIN_OXIDE,METAL)
			box(1.214*s,1.795,z,.022,.041,.041,"ba9d7e",METAL)
		for x in [-.956,.956]:
			box(x,1.984,s*1.955,.098,.752,.075,BIN_OXIDE,METAL)
			box(x,1.833,s*2.,.106,.159,.02,"dc9730",METAL)
	# Faded triangular slow-vehicle reflector facing following traffic.
	for i in 5:
		box(0,1.861+.074*i,-1.948,.51-.097*i,.074,.027,"86261c",METAL)
		if i in [1,2,3]:
			box(0,1.861+.074*i,-1.966,.422-.097*i,.074,.014,"ef742a",METAL)
	# Slide gate, crank and chute between the wheels.
	box(-1.106,1.332,0,.127,.73,1.04,BIN_STEEL,METAL)
	for s in [-1.,1.]:
		box(-1.171,1.363,.498*s,.099,.819,.089,"928572",METAL)
		box(-1.373,1.03,.464*s,.455,.196,.046,BIN_OXIDE,METAL)
	frame=root.translated_local(Vector3(-1.366,.95,0)).rotated_local(Vector3.BACK,.22)
	box(0,0,0,.526,.063,.968,"988877",METAL)
	frame=root
	hit(-1.313,1.164,0,.551,.511,1.02)
	box(-1.25,1.705,0,.247,.078,.077,BIN_STEEL,METAL)
	for i in 8:
		frame=root.translated_local(Vector3(-1.387,1.705,0)).rotated_local(Vector3.RIGHT,i*PI/4.)
		box(0,.209,0,.042,.042,.174,"d6b582",METAL)
		if i%2==0:box(0,.103,0,.036,.207,.032,"b19a77",METAL)
	frame=root
	# Access ladder on the front corner.
	for x in [.301,.795]:box(x,1.702,2.034,.048,1.51,.064,BIN_STEEL,METAL)
	for i in 5:box(.55,1.064+i*.319,2.039,.528,.05,.067,"b3a48c",METAL)
	for x in [.301,.795]:
		for y in [1.719,2.303]:box(x,y,1.979,.053,.055,.13,BIN_STEEL,METAL)
	layer="packed"
	box(-1.197,1.27,0,.052,.601,.882,BIN_RED,METAL)
	box(0,1.889,0,2.147,.457,3.694,"bd812d",STONE)
	# Two uneven piles from separate passes under the auger.
	mound(-.08,2.118,-.74,1.956,2.14,5)
	mound(.158,2.119,.896,1.793,1.781,4)
	layer="story"
	box(-1.197,1.481,0,.052,.322,.882,BIN_RED,METAL)
	mound(-1.805,.0,.051,.934,1.039,3)
	mound(-2.201,.001,.297,.454,.685,2)
	for i in 12:
		box(-2.17-.47*sin(i*1.67),.014+i*.0004,.88*cos(i*1.11),.082,.029,.063,"d19b40",STONE)
		box(-.84+.16*cos(i*1.9),1.684+i*.002,.4*sin(i),.26,.061,.12,"c3913e",STONE)
	layer="reserve"
	# Broken arcs of compacted earth along the actual tractor sweep.
	for side in [-1.,1.]:
		for i in 31:
			if i in [0,1,9,10,11,21,22,23,24,25,30] or (side>0 and i in [5,6,19,28]):continue
			var t=i*TAU/31.
			var r=RADIUS+.866*side
			frame=root.translated_local(Vector3(HUB.x-position.x+cos(t)*r,.003,HUB.y-position.z-sin(t)*r)).rotated_local(Vector3.UP,t)
			var tone=["704d30","604127","785432","68472a"][posmod(i+int(side),4)]
			box(.039*cos(i*1.5),-.001,0,.182+.053*cos(i*2.),.009,r*(.142+.049*sin(i*5.+side)),tone,TAR)
			if i%2:box(.072,-.002,r*.088,.094,.009,.084,"714e2f",TAR)
	frame=root
	finish()
	for node in find_children("*","GeometryInstance3D",true,false):node.visibility_range_end=104.
	p.outbreak.visibility_changed.connect(refresh.bind(p.outbreak))
	refresh(p.outbreak)

func refresh(event):
	layers.story.visible=event.visible
	layers.packed.visible=not event.visible

func mound(x,y,z,w,d,n):
	var origin=frame
	for i in n:
		var step=1.-.161*i
		var cx=x+.023*i
		var cz=z+.039*i
		frame=origin.translated_local(Vector3(cx,y+.041*i,cz)).rotated_local(Vector3.UP,.047*sin(i*2.))
		box(0,.019,0,w*step,.047,d*step*.77,"d59c39",STONE)
		box(-.029,.018,0,w*step*.74,.052,d*step,"d9a33f",STONE)
		for k in 4:
			var angle=k*1.57+i*.73
			box(w*step*.409*sin(angle),.048,d*step*.414*cos(angle),.078,.025,.067,["ecbf60","bd802c","f1c65c","cd8b32"][k],STONE)
	frame=origin

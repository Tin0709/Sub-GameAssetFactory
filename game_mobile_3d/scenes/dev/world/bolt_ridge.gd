extends "../architecture/creek/kit.gd"
## Lightning Oak. A faint foot trail from the corn headland, without a map pin.
const SITE=Vector2(451.5,-581.5)
const PATH=[
	[331.5,-406.5],[339.5,-412.5],[348.5,-414.5],[355.5,-422.5],
	[357.5,-434.5],[369.5,-439.5],[382.5,-437.5],[397.5,-443.5],
	[410.5,-454.5],[415.5,-467.5],[407.5,-479.5],[410.5,-486.5],
	[429.5,-491.5],[439.5,-501.5],[434.5,-514.5],[425.5,-519.5],
	[426.5,-529.5],[443.5,-536.5],[453.5,-546.5],[450.5,-554.5],
	[441.5,-560.5],[441.5,-568.5],[449.5,-575.5],[451.5,-577.5]]

static func path_dist(q:Vector2)->float:
	var best:=INF
	for i in range(1,PATH.size()):
		var a=Vector2(PATH[i-1][0],PATH[i-1][1])
		var b=Vector2(PATH[i][0],PATH[i][1])
		if q.distance_squared_to(a)>484.:continue
		best=minf(best,q.distance_squared_to(Geometry2D.get_closest_point_to_segment(q,a,b)))
	return sqrt(best)

static func tread(v):
	for i in range(1,PATH.size()):
		var a=Vector2(PATH[i-1][0],PATH[i-1][1])
		var b=Vector2(PATH[i][0],PATH[i][1])
		for x in range(floori(minf(a.x,b.x))-2,ceili(maxf(a.x,b.x))+2):
			for z in range(floori(minf(a.y,b.y))-2,ceili(maxf(a.y,b.y))+2):
				var q=Vector2(x+.5,z+.5)
				var edge=.82+.19*sin(x*.64+z*.43)
				if q.distance_to(Geometry2D.get_closest_point_to_segment(q,a,b))>edge:continue
				earth(v,x,z)
	if "bare_flint" not in OS.get_cmdline_user_args():
		for mark in MARKS:earth(v,floori(mark[0]),floori(mark[1]))
		earth(v,440,-501) # Worn shoulder at the east switchback.
	for z in range(-585,-575):
		for x in range(447,456):
			var d=Vector2(x+.5,z+.5)-SITE
			var limb=d.distance_to(Geometry2D.get_closest_point_to_segment(d,Vector2(1.5,.3),Vector2(2.8,2.3)))
			if limb<1.05 or d.length()<2.6+.44*sin(x*2.+z) or (absf(d.x)<.85 and d.y>0.):earth(v,x,z)

static func earth(v,x,z):
	var k=3*v.index(x,z)
	if v.land[k]>2:return
	v.land[k]=9
	v.land[k+1]=0
	v.land[k+2]=0

static func open_view(groups,trunks):
	for i in range(trunks.size()-1,-1,-1):
		var t=trunks[i]
		var q=Vector2(t.origin.x,t.origin.z)
		var d=q-SITE
		var trail=path_dist(q)
		var near=d.length()<9.3+sin(q.x*.61)*1.3
		# Windthrow exposes a notch on the steeper south shoulder.
		var drop=q.y+536.5
		var window=drop>0. and drop<60. and absf(q.x-443.5+.46*drop)<4.+.161*drop
		if window and drop<14.:near=true
		if d.y>0. and d.y<25. and absf(d.x+.07*d.y)<5.7:near=true
		var keep=trail>1.66 and not near
		var cap=1.
		if window:cap=.24+.006*drop
		if trail<3.3:cap=minf(cap,.53+trail*.048)
		if keep and cap==1.:continue
		for row in groups.values():
			var slot=row.find(t)
			if slot<0:continue
			if keep:
				t.basis=t.basis.orthonormalized().scaled(Vector3.ONE*minf(t.basis.y.length(),cap))
				row[slot]=t
				trunks[i]=t
			else:
				row.remove_at(slot)
				trunks.remove_at(i)
			break
	for id in groups.keys():
		if groups[id].is_empty():groups.erase(id)

func install(p):
	if "bare_flint" not in OS.get_cmdline_user_args():waystones(p)
	name="Lightning Oak"
	p.add_child(self)
	p.lightning_oak=self
	position=Vector3(SITE.x,p.terrain.ground(SITE.x,SITE.y),SITE.y)
	joint_span=10
	joint_origin=Vector3(5.,1.,5.)
	begin()
	mat.set_shader_parameter("contact_origin",joint_origin)
	mat.set_shader_parameter("contact_scale",Vector3(.1,1./12.,.1))
	mat.set_shader_parameter("player_edge",.43)
	layer="walls"
	at(0,0,0,27.)
	preload("bolt_oak.gd").build(self)
	# Sheared limb just off the east side of the footpath.
	at(2.08,0,1.22,33.)
	box(0,.156,0,.321,.344,2.217,"483026",WOOD)
	box(.131,.22,-.116,.117,.184,1.606,"352720",WOOD)
	box(.024,.164,1.125,.254,.268,.07,"b58451",END)
	box(.085,.211,1.238,.084,.145,.245,"d1a066",WOOD)
	box(-.065,.092,1.21,.108,.097,.176,"93623a",WOOD)
	var trunk=frame
	frame=trunk.translated_local(Vector3(.354,.13,-.53)).rotated_local(Vector3.UP,-.86)
	box(0,0,0,.157,.195,1.022,"50352a",WOOD)
	frame=trunk
	for j in 5:
		box(.42+.11*sin(j*3.),.015,.12+.255*j,.082,.041,.137,"986640" if j%2 else "684530",WOOD)
	finish()
	for node in find_children("*","GeometryInstance3D",true,false):node.visibility_range_end=168.

var tracking=false
func observe(point,eye,follow):
	var near=follow and point.distance_squared_to(position)<400.
	if tracking!=near:
		tracking=near
		mat.set_shader_parameter("cutaway",tracking)
	if tracking:
		mat.set_shader_parameter("walk_height",point.y-position.y)
		mat.set_shader_parameter("eye_distance",point.distance_to(eye))

# Fieldstone trail marks at blind turns. Small enough to step across.
# Hand-laid shale and a single pale quartz chip, shared with street batches.
const MARKS=[[416.57,-467.5,.18],[440.61,-501.5,-.58],[424.42,-519.5,.46]]
static func waystones(p):
	var prior=p.frame
	for i in MARKS.size():
		var q=MARKS[i]
		p.frame=Transform3D(Basis(Vector3.UP,q[2]),Vector3(q[0],p.terrain.ground(q[0],q[1]),q[1]))
		p.box(0,.061,0,.58,.15,.421,"56584e")
		p.box(-.178,.136,.12,.224,.064,.196,"73794e")
		p.box(.081,.207,-.021,.412,.148,.292,"817665",-.2)
		p.box(.162,.211,.139,.086,.039,.043,"a49b7a",-.2)
		p.box(-.015,.335,.015,.32,.114,.222,"777572" if i==1 else "57595a",.51-.37*i)
		var y=.392
		if i==2:
			p.box(-.044,.428,.023,.293,.078,.204,"a48564",.43)
			y=.467
		elif i==1:
			p.box(-.037,.449,.011,.26,.12,.185,"938f80",-.47)
			y=.509
		p.box(.014,y+.064,.022,.185,.131,.134,"e7d3a4" if i!=1 else "ecdcb9",-.28)
		p.box(-.09,y+.039,.016,.078,.083,.11,"bbaa89",-.28)
		p.box(-.316,.036,-.141,.192,.103,.154,"707059",.34)
		if i==1:p.box(.29,.045,.18,.157,.105,.177,"888474",-.19)
	p.frame=prior

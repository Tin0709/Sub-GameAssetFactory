extends "../architecture/creek/kit.gd"
## Fern Hollow. A pair of hikers stopped on the small shelf above the hayfields.
const SITE=Vector3(115.,9.,-384.)
const FIRE=Vector2(1.47,.74)
const CANVAS="b35730"
const HEM="673423"
const FIR="294942"

static func open_ground(v):
	for z in range(-387,-380):
		for x in range(112,124):
			var q=Vector2(x+.5,z+.5)
			var camp=q.distance_to(Vector2(114.,-384.8))<1.87 or q.distance_to(Vector2(116.37,-383.03))<1.74
			if x in [116,117] and z in [-386,-385]:camp=true
			if x in [113,114,115] and z in [-383,-382]:camp=true
			var entry=x>=117 and absf(z+383.+(x-117)*.34)<.73
			if not (camp or entry):continue
			var i=v.index(x,z)*3
			if v.land[i]>2:continue
			v.land[i]=9
			v.land[i+1]=0
			v.land[i+2]=0

static func thin(groups,trunks):
	for i in range(trunks.size()-1,-1,-1):
		var t=trunks[i]
		var q=Vector2(t.origin.x,t.origin.z)
		# Regrowth on the uphill edge. Keep the roots and thin only the tall
		# crowns across the sightline from the northbound bend.
		var along=q-Vector2(115.,-384.)
		var run=along.dot(Vector2(.59,-.807))
		if run>7. and run<22. and absf(along.dot(Vector2(.807,.59)))<6.3:
			var young=t
			young.basis=young.basis.orthonormalized().scaled(Vector3.ONE*minf(t.basis.y.length(),.31+.016*(run-7.)))
			for row in groups.values():
				var slot=row.find(t)
				if slot>=0:row[slot]=young
			trunks[i]=young
			t=young
		var keep=q.distance_squared_to(Vector2(115.,-384.))>54.
		if keep and q.distance_to(Geometry2D.get_closest_point_to_segment(q,Vector2(117.,-382.5),Vector2(123.,-385.)))>1.61:continue
		for row in groups.values():row.erase(t)
		trunks.remove_at(i)
	for id in groups.keys():
		if groups[id].is_empty():groups.erase(id)

func install(p):
	name="Fern Hollow"
	p.add_child(self)
	position=SITE
	joint_span=6
	joint_origin=Vector3(3.,1.,3.)
	begin()
	mat.set_shader_parameter("contact_origin",joint_origin)
	mat.set_shader_parameter("contact_scale",Vector3(1./6.,1./12.,1./6.))
	layer="walls"
	at(-1.1,0,-.92,90.)
	shelter()
	at(FIRE.x,0,FIRE.y)
	preload("fern_hearth.gd").build(self)
	hit(0,.26,0,1.15,.52,1.13)
	at(-.73,0,1.66,-12.)
	# A split log used as a seat. Show end grain only on the cuts.
	box(0,.01,0,1.89,.038,.474,"513b28",TAR)
	box(0,.209,0,1.84,.384,.417,"523928",WOOD,.055)
	box(0,.421,0,1.836,.072,.365,"b4814d",WOOD,.013)
	for side in [-1.,1.]:
		box(.921*side,.213,0,.017,.282,.306,"ae7744",END)
		box(.934*side,.218,.011,.012,.127,.15,"8b552f",END)
	hit(0,.226,0,1.867,.452,.414)
	at(1.78,0,-1.38,-22.)
	trail_cooler()
	at(0,0,0)
	finish()
	for part in find_children("*","GeometryInstance3D",true,false):
		part.visibility_range_end=74.
	p.outbreak.visibility_changed.connect(refresh.bind(p.outbreak))
	refresh(p.outbreak)

func shelter():
	var anchor=frame
	box(0,.008,0,2.136,.046,2.58,"4b4133",TAR)
	box(0,.043,0,2.06,.11,2.51,FIR,CLOTH)
	hit(0,.587,0,1.98,1.174,2.454)
	for side in [-1.,1.]:
		box(side*.959,.163,0,.085,.221,2.48,HEM,CLOTH)
		var slope=Basis(Vector3.BACK,side*atan2(.999,1.39))
		frame=anchor*Transform3D(slope,Vector3(side*.5,.924,0))
		box(0,0,0,.054,1.735,2.591,CANVAS,CLOTH)
		box(side*.034,-.628,0,.024,.113,2.586,"d99a49",CLOTH)
		for end in [-1.,1.]:
			box(0,0,end*1.283,.076,1.772,.054,HEM,CLOTH)
		frame=anchor
		for end in [-1.,1.]:
			box(side*1.083,.088,end*1.233,.071,.192,.069,IRON,METAL)
			box(side*1.019,.111,end*1.233,.184,.03,.049,"b69d6e",CLOTH)
	# The back wall follows the pitched canvas in pixel steps.
	for i in 13:
		box(0,.163+i*.111,-1.226,2.018-i*.151,.111,.044,"713925",CLOTH)
	box(0,1.604,0,.098,.098,2.773,HEM,WOOD,.012)
	box(0,1.521,1.31,.379,.128,.133,"d99950",CLOTH,.028)
	for side in [-1.,1.]:
		box(side*.107,1.522,1.31,.064,.157,.16,FIR,CLOTH)
		box(side*.45,.143,-.058,.754,.088,2.02,"38483c",CLOTH,.031)
		box(side*.45,.235,-.851,.636,.139,.314,"c9b794",CLOTH,.038)
		if side<0:
			layer="packed"
		box(side*.45,.21,.205,.709,.117,1.389,"657055" if side>0 else "3d615e",CLOTH,.042)
		box(side*.45,.277,-.392,.701,.048,.203,"93845b",CLOTH,.015)

		if side<0:
			layer="story"
			frame=anchor.translated_local(Vector3(-.41,.189,.42)).rotated_local(Vector3.UP,.21)
			box(0,.022,0,.616,.113,1.216,"355855",CLOTH,.034)
			box(.082,.104,.424,.534,.084,.451,"7c8159",CLOTH,.022)
			box(-.052,.112,.239,.597,.119,.158,"315951",CLOTH,.028)
			frame=anchor
			layer="walls"

func trail_cooler():
	box(0,.006,0,.728,.031,.474,"614732",TAR)
	box(0,.222,0,.661,.46,.433,"913429",PLASTIC,.029)
	hit(0,.262,0,.681,.524,.451)
	box(0,.441,0,.565,.027,.331,"472a23",PLASTIC)
	for s in [-1.,1.]:
		box(s*.34,.281,0,.042,.094,.237,CREAM,PLASTIC)
		box(s*.306,.467,0,.046,.04,.416,CREAM,PLASTIC)
		box(0,.467,.189*s,.584,.04,.039,CREAM,PLASTIC)
	var anchor=frame
	layer="packed"
	box(0,.529,0,.69,.094,.47,"eadfc3",PLASTIC,.021)
	layer="story"
	frame=anchor*Transform3D(Basis(Vector3.RIGHT,.98),Vector3(0,.665,-.355))
	box(0,0,0,.69,.094,.47,"b5ac92",PLASTIC,.021)
	frame=anchor
	for i in 3:
		box(-.17+.154*i,.487,.061,.101,.131,.099,["a38749","57705c","a45132"][i],METAL)
		box(-.17+.154*i,.558,.061,.104,.018,.102,SILVER,METAL)

func refresh(event):
	layers.story.visible=event.visible
	layers.packed.visible=not event.visible

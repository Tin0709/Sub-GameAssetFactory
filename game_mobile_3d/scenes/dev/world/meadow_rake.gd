extends "../architecture/creek/kit.gd"
## Retired before 1996. A missing tine and the short splintered tongue
## distinguish it from working equipment. The camp ribbon is much newer.
const OXIDE="843927"
const AXLE="493b37"
const PAINT="b44827"

func install(plan):
	name="High Meadow dump rake"
	plan.add_child(self)
	position=Vector3(550.,plan.terrain.ground(550.,436.),436.)
	# Rotate the whole tool so the kit can stamp axial contact shadows.
	rotation_degrees.y=16.
	joint_span=5
	joint_origin=Vector3(2.5,1,3.)
	begin()
	mat.set_shader_parameter("contact_origin",joint_origin)
	mat.set_shader_parameter("contact_scale",Vector3(.2,1./12.,.2))
	layer="walls"
	at(0,0,0)
	var base=frame
	preload("rake_wheels.gd").build(self)
	box(0,.71,0,3.1,.095,.095,AXLE,METAL)
	box(0,.85,.122,2.89,.143,.152,PAINT,METAL,.016)
	for s in [-1,1]:
		box(s*1.31,.76,.087,.137,.27,.211,OXIDE,METAL,.014)
		box(s*.36,.704,-.31,.107,.14,.99,OXIDE,METAL,.01)
		hit(s*1.54,.7,0,.12,1.36,1.22)
	box(0,.7,-.697,1.29,.168,.154,PAINT,METAL,.01)
	hit(0,.57,.175,2.99,.8,.93)
	# Oak shafts once attached to the harness, one broken off at the socket.
	for s in [-1,1]:
		var length=1.92 if s==1 else 1.07
		frame=base.translated_local(Vector3(.48*s,.69,-.63)).rotated_local(Vector3.RIGHT,-.341)
		box(0,0,-length*.5,.126,.11,length,"896345",WOOD,.008)
		box(0,0,-.195,.16,.143,.294,AXLE,METAL)
		if s<0:
			box(-.035,.018,-length,.043,.068,.218,"b78e59",WOOD)
			box(.022,-.029,-length,.064,.043,.093,"b09063",WOOD)
		else:
			box(0,0,-length+.094,.141,.126,.075,AXLE,METAL)
			box(0,0,-length,.121,.105,.011,"a68765",END)
		hit(0,0,-length*.5,.135,.122,length)
	frame=base
	# Seat mount, foot rests and pedal bracket. Chipped paint follows
	# the exposed front arris, leaving the broad faces quiet.
	for s in [-1,1]:
		box(.292*s,.808,-.78,.199,.034,.178,AXLE,METAL)
		box(.292*s,.84,-.86,.199,.048,.032,OXIDE,METAL)
		box(.292*s,.757,-.71,.088,.123,.101,AXLE,METAL)
		box(1.075*s,.903,.035,.21,.032,.034,OXIDE,METAL)
	for x in [-.553,-.112,.116,.551]:
		box(x,.7,-.779,.045,.043,.017,"745542",METAL)
	box(.386,.72,-.24,.141,.164,.134,AXLE,METAL)
	box(0,.78,-.093,.255,.137,.256,OXIDE,METAL)
	box(0,1.,-.116,.091,.683,.126,AXLE,METAL)
	box(0,1.29,-.147,.445,.082,.36,OXIDE,METAL,.026)
	box(0,1.357,.01,.409,.11,.072,"a74e2c",METAL,.014)
	for s in [-1,1]:
		box(s*.198,1.34,-.14,.057,.075,.265,PAINT,METAL)
	box(0,1.34,.053,.153,.026,.012,"d2995a",METAL)
	frame=base.translated_local(Vector3(.386,.73,-.24)).rotated_local(Vector3.RIGHT,-.38)
	box(0,.405,0,.05,.849,.055,AXLE,METAL)
	box(0,.85,0,.072,.172,.079,"ac7946",WOOD,.012)
	layer="reserve"
	# Bent spring teeth, drawn in three broad strokes. No individual bodies.
	for i in 17:
		if i==4:continue
		var x=(i-8)*.164
		frame=base.translated_local(Vector3(x,.83,.159))
		box(0,.004,0,.073,.165,.165,OXIDE if i%3 else AXLE,METAL)
		var root=frame
		var tint=["584137","6c4331","4a3732"][i%3]
		for pair in [[.42,.37],[1.34,.38],[2.11,.371 if i!=14 else .187]]:
			frame=root.rotated_local(Vector3.RIGHT,pair[0])
			box(0,0,pair[1]*.5,.039,.04,pair[1]+.015,tint,METAL)
			root=frame.translated_local(Vector3(0,0,pair[1]))
	layer="story"
	frame=base.translated_local(Vector3(-1.54,1.38,.06))
	box(0,0,0,.14,.122,.145,"d99a30",CLOTH)
	frame=frame.rotated_local(Vector3.RIGHT,-.44)
	box(-.079,-.16,0,.028,.37,.103,"edab39",CLOTH)
	box(-.08,-.29,0,.033,.054,.104,"f3deb1",CLOTH)
	finish()
	for node in layers.reserve.get_children():
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for key in ["walls","story"]:
		for node in layers[key].get_children():node.visibility_range_end=112. if key=="walls" else 48.
	plan.outbreak.visibility_changed.connect(phase.bind(plan.outbreak))
	phase(plan.outbreak)

func phase(outbreak):
	layers.story.visible=outbreak.visible

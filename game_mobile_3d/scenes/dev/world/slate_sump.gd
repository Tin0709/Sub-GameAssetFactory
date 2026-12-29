extends "../architecture/creek/kit.gd"
## Stranded dewatering skid. The discharge line went for scrap before the flood.
func install(plan):
	name="Slate Run sump"
	plan.add_child(self)
	position=Vector3(704.68,-1.,-286.5)
	joint_span=8
	joint_origin=Vector3(3.,2.,4.)
	begin()
	mat.set_shader_parameter("contact_origin",joint_origin)
	mat.set_shader_parameter("contact_scale",Vector3(.125,1./12.,.125))
	layer="reserve"
	for s in [-1,1]:
		box(-.451,.073,.476*s,2.68,.166,.19,"623f31",METAL,.012)
		box(-.451,.191,.476*s,2.71,.09,.222,"935538",METAL,.008)
	for x in [-1.53,-.57,.34]:
		box(x,.195,0,.22,.09,.844,IRON,METAL)
	preload("sump_motor.gd").build(self)
	hit(-1.,.652,0,1.45,1.3,1.12)
	hit(.18,.622,0,.9,1.26,1.04)
	# Petrol green cast housing and square inspection plate.
	box(.122,.316,0,.72,.16,1.09,"39423f",METAL,.022)
	box(.105,.656,0,.579,.733,.767,"356057",METAL,.084)
	box(-.25,.64,0,.164,.436,.44,"614637",METAL,.034)
	box(.42,.646,0,.107,.57,.57,"497269",METAL,.05)
	box(.12,.659,.404,.339,.248,.05,"cec6a6",METAL,.01)
	layer="text"
	word("03",.12,.659,.432,.024,"392c26",0.)
	layer="reserve"
	# Vertical riser, blank flange and red gate wheel.
	box(.054,1.248,0,.256,.542,.262,"754333",METAL,.032)
	for y in [1.09,1.424]:
		box(.054,y,0,.401,.074,.403,"a56743",METAL,.024)
	box(.054,1.288,.276,.083,.083,.434,IRON,METAL)
	for i in 8:
		frame=Transform3D(Basis(Vector3.BACK,i*TAU/8.),Vector3(.054,1.288,.483))
		box(0,.221,0,.228,.053,.059,"bb3820",METAL,.009)
		if i%2==0:box(0,.118,0,.032,.18,.029,"8d392b",METAL)
	frame=Transform3D()
	# Suction line to a submerged foot valve on the two-metre bed.
	box(1.928,.64,0,2.94,.244,.245,"593f32",METAL,.043)
	for x in [.59,.71,2.56,3.28]:
		box(x,.64,0,.088,.35,.35,"986044",METAL,.031)
	box(3.40,-.136,0,.256,1.79,.248,"6d4630",METAL,.032)
	box(3.40,.64,0,.303,.302,.299,"845138",METAL,.04)
	box(3.40,-.476,0,.268,.239,.266,"373630",METAL,.033)
	box(3.40,-.769,0,.322,.102,.318,IRON,METAL,.018)
	box(.999,.104,0,.266,.252,1.29,"604433",WOOD,.012)
	for s in [-1,1]:
		box(.999,.361,s*.244,.23,.296,.184,"784e30",WOOD,.01)
	box(.999,.47,0,.242,.103,.663,"835e43",WOOD)
	hit(1.1,.624,0,1.016,.265,.275)
	hit(.999,.243,0,.266,.499,1.25)
	# Shallow oil stain in the sand, flaked enamel at the wet end.
	box(-.86,.002,.176,1.78,.013,.966,"846944",STONE)
	box(-1.28,.003,.613,.725,.014,.302,"987c52",STONE)
	box(-.59,.005,.389,.652,.014,.549,"6f553a",STONE)
	box(.999,.003,0,.39,.012,1.32,"816445",STONE)
	box(-.65,.135,.576,.236,.045,.008,"472f21",METAL)
	box(.295,.473,.391,.106,.074,.018,"794729",METAL)
	box(.212,.455,.389,.074,.035,.016,"a3693d",METAL)
	box(-1.468,1.124,.382,.233,.043,.01,"854525",METAL)
	box(-1.56,1.082,.362,.062,.055,.015,"995935",METAL)
	# Only the bright service battery disappears after evacuation.
	layer="goods"
	box(-.394,.424,.453,.35,.37,.252,"282c30",PLASTIC,.01)
	box(-.394,.61,.453,.364,.064,.26,"ac5233",PLASTIC)
	for x in [-.51,-.28]:box(x,.658,.453,.046,.049,.056,IRON,METAL)
	finish()
	for node in layers.reserve.get_children():
		if node.multimesh.mesh==chamfer:node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	plan.outbreak.visibility_changed.connect(sync_phase.bind(plan.outbreak))
	sync_phase(plan.outbreak)

func sync_phase(outbreak):
	layers.goods.visible=not outbreak.visible

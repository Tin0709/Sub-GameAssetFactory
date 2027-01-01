extends "../architecture/creek/kit.gd"
## County rescue board on the dry shoulder, outside the old truck tracks.
func install(plan):
	name="Slate Run rescue point"
	plan.add_child(self)
	position=Vector3(719.8,-1.,-324.55)
	rotation.y=deg_to_rad(166.)
	joint_span=4
	joint_origin=Vector3(2.,1.,2.)
	begin()
	mat.set_shader_parameter("contact_origin",joint_origin)
	mat.set_shader_parameter("contact_scale",Vector3(.25,1./12.,.25))
	layer="reserve"
	for s in [-1,1]:
		box(.478*s,.063,0,.32,.18,.34,"887e6c",STONE,.015)
		box(.478*s,1.,0,.132,1.922,.138,"674937",WOOD,.008,0.,true)
		box(.478*s,.245,0,.151,.193,.153,"4a453d",METAL)
	for j in 6:
		box(0,.69+j*.189,.109,1.15,.185,.088,["334d48","3f584d","37524c"][j%3],WOOD,.004)
	box(0,1.811,.113,1.205,.372,.101,"91392b",WOOD,.009)
	box(0,2.024,.087,1.29,.062,.285,"76583e",WOOD,.006)
	for s in [-1,1]:
		box(.549*s,1.81,.173,.036,.036,.019,"bdab83",METAL)
		box(.225*s,1.411,.247,.052,.05,.207,"383332",METAL)
		box(.225*s,1.431,.351,.052,.089,.041,"524d43",METAL)
	hit(0,1.,.094,1.137,2.,.353)
	layer="text"
	word("DEEP WATER",0,1.81,.17,.017,"ffe7b4",0.)
	# Dark paint protected from the sun by the missing buoy. Follow the
	# existing board seams and keep the faded print out of the shadow pass.
	stamp=false
	for j in 6:
		for row in 5:
			var y=.69+j*.189+(row-2)*.037
			var h=absf(y-1.121)
			if h>=.408:continue
			var outer=sqrt(.408*.408-h*h)
			var inner=sqrt(maxf(0.,.274*.274-h*h))
			for side in [-1,1]:
				box(side*(outer+inner)*.5,y,.155,outer-inner,.037,.004,["203630","223c36","1a302d"][j%3],WOOD)
	# A thrown line is missing along with the ring after evacuation.
	layer="goods"
	for i in 12:
		frame=Transform3D(Basis(Vector3.BACK,i*TAU/12.),Vector3(0,1.121,.251))
		box(0,.341,0,.218,.137,.13,"f3dcb1" if i%3==0 else "de5728",PLASTIC,.021)
		box(0,.446,0,.243,.022,.027,"d2ac73",CLOTH)
		if i%3==0:box(0,.42,0,.045,.068,.043,"d3b483",CLOTH)
	finish()
	for node in layers.reserve.get_children():
		if node.multimesh.mesh==chamfer:node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for node in layers.text.get_children():node.visibility_range_end=31.
	plan.outbreak.visibility_changed.connect(sync_phase.bind(plan.outbreak))
	sync_phase(plan.outbreak)

func sync_phase(outbreak):
	layers.goods.visible=not outbreak.visible

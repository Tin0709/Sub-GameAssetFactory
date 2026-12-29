extends "../architecture/creek/kit.gd"
## East approach to Hemlock's canoe trail. Both seasons share the post and paddles.
const PINE="285349"
const HONEY="efc367"
const OXIDE="b4442a"

static func build(p):
	new().install(p)

func install(p):
	name="Hemlock canoe sign"
	p.add_child(self)
	position=Vector3(820.5,p.terrain.ground(820.5,500.5),500.5)
	rotation.y=PI*.5
	joint_span=4
	joint_origin=Vector3(2.,1.,2.)
	begin()
	mat.set_shader_parameter("contact_origin",joint_origin)
	mat.set_shader_parameter("contact_scale",Vector3(.25,1./12.,.25))
	layer="walls"
	box(0,.102,0,.376,.298,.369,"837465",BLOCK,.023)
	box(0,1.208,0,.226,1.958,.218,"79492f",WOOD,.015,0.,true)
	box(0,.289,0,.247,.094,.245,IRON,METAL,.006)
	hit(0,1.096,0,.253,2.192,.253)
	box(0,1.775,.159,1.58,.85,.109,"b17843",WOOD,.014)
	box(0,1.775,.225,1.491,.766,.036,PINE,WOOD,.007)
	box(0,2.236,.095,1.645,.087,.371,"633e2e",WOOD,.014)
	hit(0,1.805,.163,1.58,.91,.215)
	if "old_hemlock_route" not in OS.get_cmdline_user_args():
		# A shorter hood than the lodge markers, shining back onto the paddle badge.
		box(0,2.321,.344,.118,.112,.748,IRON,METAL,.011)
		box(0,2.273,.645,.422,.104,.291,IRON,METAL,.013)
		box(0,2.197,.645,.337,.074,.222,"ffe3a1",CHINA,.012)
		preload("hemlock_way.gd").lamp(p,position+Vector3(.72,2.14,0))
	word("CANOE",0,1.956,.254,.042,CREAM,0.)
	for side in [-1,1]:
		box(.681*side,1.958,.253,.048,.048,.029,HONEY,METAL)
		paddle(side)
	# A leather keeper wraps both shafts where they cross the post.
	box(0,.863,.175,.208,.123,.183,"57382a",CLOTH,.009)
	for side in [-1,1]:
		box(.068*side,.863,.271,.028,.028,.019,HONEY,METAL)
	# A walker facing the board looks west (-X). Straight ahead is up.
	layer="normal"
	box(0,1.516,.251,.092,.155,.021,HONEY,WOOD)
	for i in 3:
		box(0,1.616+.048*i,.251,.333-.108*i,.048,.021,HONEY,WOOD)
	for side in [-1,1]:
		box(.443*side,1.581,.251,.323,.033,.021,HONEY,WOOD)
	layer="story"
	frame=Transform3D(Basis(Vector3.BACK,-.044),Vector3(0,1.583,.268))
	box(0,0,0,1.402,.323,.055,OXIDE,WOOD,.006)
	word("CLOSED",0,0,.034,.032,CREAM,0.)
	for side in [-1,1]:
		box(.634*side,.043*side,.034,.043,.043,.023,SILVER,METAL)
	at(0,0,0)
	finish()
	p.outbreak.visibility_changed.connect(refresh_sign.bind(p.outbreak))
	refresh_sign(p.outbreak)

func paddle(side):
	# Stagger the two ash shafts in depth. The red dip stops below a cream band.
	frame=Transform3D(Basis(Vector3.BACK,.77*side),Vector3(0,.863,.173+.032*side))
	box(0,.107,0,.063,.859,.059,"ce9253",WOOD,.008,0.,true)
	box(0,.544,0,.175,.069,.068,HONEY,WOOD,.011)
	box(0,-.336,0,.133,.104,.054,"e1af67",WOOD,.006,0.,true)
	box(0,-.514,0,.212,.263,.052,HONEY,WOOD,.007,0.,true)
	box(0,-.669,0,.213,.048,.053,CREAM,WOOD)
	box(0,-.749,0,.211,.112,.052,OXIDE,WOOD,.008,0.,true)
	box(0,-.823,0,.147,.041,.049,OXIDE,WOOD,.006)
	hit(0,-.59,0,.201,.5,.062)
	hit(0,.11,0,.065,.885,.062)
	at(0,0,0)

func refresh_sign(outbreak):
	layers.normal.visible=not outbreak.visible
	layers.story.visible=outbreak.visible

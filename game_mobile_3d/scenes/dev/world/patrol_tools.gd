extends "../architecture/creek/kit.gd"
## County forestry hand-tool cache on the level bench above Deerlick.
const FIR="315345"
const PAINT="ad412e"
const ASH="c78948"
const STEEL="59636a"

func install(p):
	name="Deerlick fire tools"
	p.add_child(self)
	position=Vector3(-456.5,p.terrain.ground(-456.5,-480.5),-480.5)
	rotation.y=.42
	joint_span=4
	joint_origin=Vector3(2.,1.,2.)
	begin()
	mat.set_shader_parameter("contact_origin",joint_origin)
	mat.set_shader_parameter("contact_scale",Vector3(.25,1./12.,.25))
	layer="walls"
	for s in [-1,1]:
		box(s*.78,-.021,0,.361,.116,.551,"504539",BLOCK,.012)
		box(s*.78,.079,0,.32,.122,.51,"80776b",BLOCK,.014)
		box(s*.78,1.032,0,.164,1.799,.202,"79492f",WOOD,.014,0.,true)
		box(s*.78,.239,0,.18,.136,.219,STEEL,METAL,.01)
		box(s*.686,1.,0,.059,1.39,.507,FIR,WOOD,.007)
	for j in 8:
		box(0,.402+j*.172,-.218,1.32,.169,.068,["354c40","35493d"][j%2],WOOD)
	box(0,.302,0,1.756,.105,.583,FIR,WOOD,.009)
	box(0,1.812,0,1.756,.28,.493,PAINT,WOOD,.012)
	word("FIRE TOOLS",0,1.808,.257,.026,CREAM,0.)
	for s in [-1,1]:box(s*.77,1.815,.253,.035,.035,.023,SILVER,METAL)
	for j in 3:
		box(0,2.037-.041*j,-.235+j*.282,2.04,.077,.305,FIR,METAL,.009)
	hit(0,.965,0,1.73,1.93,.536)
	box(0,1.325,-.13,1.336,.127,.079,"805137",WOOD,.007)
	for side in [-1,1]:
		for x in [.153,.459]:
			box(side*x,1.331,-.048,.133,.064,.148,IRON,METAL,.007)
			box(side*x,1.34,.039,.116,.084,.038,STEEL,METAL,.008)
	spade(-.459)
	axe(.459)
	layer="normal"
	spade(-.153)
	axe(.153)
	layer="story"
	# Two tools checked out. A torn dispatch note is pinned to the empty rack.
	frame=Transform3D(Basis(Vector3.BACK,.13),Vector3(0,1.119,.082))
	box(0,0,0,.313,.429,.022,"ded0a0",CLOTH)
	box(0,.182,.019,.043,.043,.022,PAINT,METAL)
	for i in 4:box(-.021,.091-.054*i,.013,.192 if i!=2 else .123,.017,.006,"765740",CLOTH)
	at(0,0,0)
	finish()
	for piece in find_children("*","GeometryInstance3D",true,false):
		piece.visibility_range_end=76.
	p.outbreak.visibility_changed.connect(set_state.bind(p.outbreak))
	set_state(p.outbreak)

func set_state(event):
	layers.normal.visible=not event.visible
	layers.story.visible=event.visible

func spade(x):
	box(x,1.061,-.028,.058,.982,.064,ASH,WOOD,.006,0.,true)
	box(x,1.538,-.028,.166,.069,.074,PAINT,WOOD,.007)
	box(x,.536,-.034,.212,.253,.053,STEEL,METAL,.013)
	box(x,.387,-.034,.143,.058,.048,SILVER,METAL,.008)
	box(x,.657,.002,.076,.197,.063,IRON,METAL,.008)

func axe(x):
	box(x,.955,-.028,.058,1.05,.068,ASH,WOOD,.006,0.,true)
	box(x,.483,-.028,.067,.158,.076,PAINT,WOOD,.005)
	box(x,1.464,-.028,.222,.131,.094,PAINT,METAL,.01)
	box(x+.111,1.451,-.028,.052,.176,.086,SILVER,METAL,.005)

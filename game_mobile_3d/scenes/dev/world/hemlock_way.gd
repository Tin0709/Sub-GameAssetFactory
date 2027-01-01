extends "../architecture/creek/kit.gd"
## Two junctions share the fir-green and honey paint of the old gate.
const PAINT="285349"
const BLAZE="efc367"
const TIMBER="885535"
const MARKS=[[792,495],[777,485],[763,473],[746,477],[726,466],[716,462]]

static func install(plan):
	new().post(plan,838.5,466.5,true)
	new().post(plan,835.5,507.5,false)
	var old=plan.frame
	for xy in MARKS:
		var x=xy[0]+.5
		var z=xy[1]+.5
		plan.frame=Transform3D(Basis.IDENTITY,Vector3(x,plan.terrain.ground(x,z),z))
		plan.box(0,.51,0,.178,1.15,.178,TIMBER)
		plan.box(0,1.017,0,.183,.084,.183,BLAZE)
		plan.box(0,1.09,0,.187,.092,.187,BLAZE)
		plan.wall(0,.54,0,.16,1.1,.16)
		for side in [-1,1]:
			plan.box(.09*side,.817,0,.017,.291,.156,PAINT)
			plan.box(.103*side,.817,0,.012,.203,.093,BLAZE)
	plan.frame=old

func post(plan,x,z,upper):
	name="Hemlock lodge fork" if upper else "Hemlock supper fork"
	plan.add_child(self)
	position=Vector3(x,plan.terrain.ground(x,z),z)
	rotation.y=PI
	joint_span=4
	joint_origin=Vector3(2.,1.,2.)
	begin()
	mat.set_shader_parameter("contact_origin",joint_origin)
	mat.set_shader_parameter("contact_scale",Vector3(.25,1./12.,.25))
	layer="walls"
	hit(0,1.36,0,.225,2.72,.225)
	box(0,.135,0,.368,.34,.368,"897a68",BLOCK,.021)
	box(0,1.516,0,.212,2.51,.213,TIMBER,WOOD,.014,0.,true)
	for y in [.314,2.49]:
		box(0,y,0,.24,.097,.24,IRON,METAL,.008)
	# Walking south, east is to the left and west to the right.
	if upper:
		board("BUNKS",2.123,-1)
		board("WASH",1.643,1)
		board("CANOE",1.163,0)
	else:
		board("HALL",1.994,1)
		board("CANOE",1.514,1)
	at(0,0,0,180.)
	board("GATE",1.754,0)
	at(0,0,0)
	hit(0,1.67,0,1.82,1.42 if upper else 1.01,.46)
	box(0,2.694,.335,.148,.13,.91,TIMBER,WOOD,.01)
	box(0,2.596,.654,.343,.117,.342,IRON,METAL,.01)
	box(0,2.525,.654,.445,.058,.445,"514538",METAL,.008)
	box(0,2.423,.654,.222,.163,.222,"ffdaa1",CHINA,.014)
	box(0,2.326,.654,.256,.043,.256,IRON,METAL,.006)
	for a in [-.114,.114]:
		for b in [-.114,.114]:box(a,2.419,.654+b,.029,.188,.029,IRON,METAL)
	# The rescue crew reused the dining hall as a muster point.
	layer="story"
	if upper:
		box(0,1.163,.291,1.766,.395,.05,"91432b",WOOD,.007)
		word("ASSEMBLY",.151,1.163,.333,.027,CREAM,0.)
		box(-.657,1.125,.331,.067,.094,.021,CREAM,WOOD)
		for i in 3:box(-.657,1.197+.044*i,.331,.226-.082*i,.044,.021,CREAM,WOOD)
	else:
		box(0,1.514,.291,1.774,.399,.05,"91432b",WOOD,.007)
		word("DOCK SHUT",0,1.514,.333,.028,CREAM,0.)
		for s in [-1,1]:box(s*.812,1.515,.331,.04,.04,.021,IRON,METAL)
	finish()
	plan.outbreak.visibility_changed.connect(change_era.bind(plan.outbreak))
	change_era(plan.outbreak)
	lamp(plan,position+Vector3(0,2.39,-.715))

func change_era(outbreak):
	layers.story.visible=outbreak.visible

static func lamp(plan,point):
	var bulb=OmniLight3D.new()
	plan.add_child(bulb)
	bulb.position=point
	bulb.light_color=Color("ffc27b")
	bulb.omni_range=5.8
	bulb.omni_attenuation=1.14
	bulb.distance_fade_enabled=true
	bulb.distance_fade_begin=26.
	bulb.distance_fade_length=12.
	bulb.visible=false
	plan.camp_lamps.append(bulb)

func board(label,y,side):
	box(0,y,.16,1.818,.438,.107,"b67f49",WOOD,.013)
	box(0,y,.221,1.754,.385,.033,PAINT,WOOD)
	word(label,-.158*side if side else .158,y,.254,.034,CREAM,0.)
	var a=.657*side if side else -.657
	for i in 3:
		var run=.247-.087*i
		if side:box(a+side*(i-1)*.06,y,.254,.06,run,.021,BLAZE,WOOD)
		else:box(a,y+(i-1)*.06,.254,run,.06,.021,BLAZE,WOOD)
	if side:box(a-.168*side,y,.254,.171,.066,.021,BLAZE,WOOD)
	else:box(a,y-.13,.254,.067,.094,.021,BLAZE,WOOD)

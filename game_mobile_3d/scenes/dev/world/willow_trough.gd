extends "../architecture/creek/kit.gd"
## A frost-free hydrant beside the old watering branch. No map marker.
const SITE:=Vector2(-391.,219.)
const TURN:=-14.
const CAST="a93622"
const PIPE="575c59"
const LIP="d4cbb6"

func install(plan):
	name="Willow stock water"
	plan.add_child(self)
	position=Vector3(SITE.x,plan.terrain.ground(SITE.x,SITE.y),SITE.y)
	rotation_degrees.y=TURN
	var axis:=Vector2.from_angle(deg_to_rad(-TURN))
	for surface in [plan.terrain.mat,plan.terrain.park]:
		surface.set_shader_parameter("watering",Vector4(SITE.x,SITE.y,axis.x,axis.y))
	joint_span=4
	joint_origin=Vector3(2.,1.,2.)
	begin()
	mat.set_shader_parameter("contact_origin",joint_origin)
	mat.set_shader_parameter("contact_scale",Vector3(.25,1./12.,.25))
	at(0,0,0)
	layer="walls"
	# Cast base, old mineral line and a lighter bullnose.
	box(0,.065,0,2.56,.14,1.02,"6b6857",STONE,.015)
	box(0,.161,0,2.44,.064,.93,"817962",STONE)
	surround(0,.323,0,2.44,.38,.93,"aaa38e",STONE,0,0,2.22,.71)
	surround(0,.438,0,2.227,.064,.719,"757c61",STONE,0,0,2.2,.695)
	for side in [-1,1]:
		box(0,.54,.418*side,2.48,.084,.133,LIP,STONE,.013)
		box(1.175*side,.54,0,.13,.084,.706,LIP,STONE,.012)
		for face in [-1,1]:box(.862*side,.315,.477*face,.126,.357,.057,"938f80",STONE,.008)
	hit(0,.29,0,2.52,.58,1.)
	# Standpipe, red cast head, pivot and lever returned to closed.
	box(1.45,.477,0,.093,.955,.093,"929488",METAL,.009)
	box(1.45,.074,0,.265,.148,.244,PIPE,METAL,.018)
	box(1.45,.855,0,.134,.067,.135,PIPE,METAL)
	box(1.45,.979,0,.189,.212,.158,CAST,METAL,.019)
	box(1.254,.98,0,.363,.112,.115,CAST,METAL,.011)
	box(1.068,.936,0,.109,.184,.107,PIPE,METAL,.009)
	box(1.068,.85,0,.133,.05,.13,"ba904f",METAL,.007)
	box(1.45,1.095,0,.074,.131,.106,PIPE,METAL)
	box(1.45,1.124,0,.075,.075,.178,"bdb49b",METAL,.01)
	box(1.599,1.167,0,.361,.059,.077,CAST,METAL,.009)
	box(1.76,1.104,0,.064,.109,.08,CAST,METAL,.01)
	box(1.634,1.057,0,.289,.052,.08,CAST,METAL,.008)
	hit(1.44,.59,0,.36,1.18,.24)
	layer="fresh"
	box(0,.476,0,2.221,.038,.716,"517b79",GLAZE)
	for ripple in [[-.77,.154,.41],[-.566,.102,.18],[.12,-.2,.46],[.83,.078,.227],[.91,.034,.13]]:
		box(ripple[0],.496,ripple[1],ripple[2],.004,.023,"a4c1ad",GLAZE)
	layer="story"
	# Only rainwater and windblown leaves remain after the supply stops.
	box(0,.195,0,2.223,.034,.717,"4b5944",GLAZE)
	for leaf in [[-.84,.21],[-.71,.19],[-.78,.11],[.47,-.18],[.84,.06]]:
		box(leaf[0],.217,leaf[1],.097,.013,.055,"bf893f",CLOTH)
	finish()
	for group in ["walls","fresh","story"]:
		for node in layers[group].get_children():node.visibility_range_end=78. if group=="walls" else 47.
	plan.outbreak.visibility_changed.connect(phase.bind(plan.outbreak))
	phase(plan.outbreak)

func phase(outbreak):
	layers.story.visible=outbreak.visible
	layers.fresh.visible=not outbreak.visible

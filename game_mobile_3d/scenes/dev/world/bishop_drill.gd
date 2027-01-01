extends "../architecture/creek/kit.gd"
## A steel-wheel grain drill left on the strip above the valley.
## The footboard faces the field. Hitch and jack stay off the farm drive.
const ENAMEL="367672"
const SHADE="285754"
const RUST="84432b"
const DARK_AXLE="443939"
const STRIPE="f2c270"

func install(plan):
	name="Bishop Hill seed drill"
	plan.add_child(self)
	position=Vector3(-253.,plan.terrain.ground(-253.,-314.),-314.)
	rotation_degrees.y=-90.
	joint_span=6
	joint_origin=Vector3(3,1,3.)
	begin()
	mat.set_shader_parameter("contact_origin",joint_origin)
	mat.set_shader_parameter("contact_scale",Vector3(1./6.,1./12.,1./6.))
	layer="walls"
	at(0,0,0)
	var root:=frame
	# The wheel stands on the flat of a twelve-sided rim.
	frame=root.translated_local(Vector3(0,.72*cos(PI/12.)-.71,0))
	preload("rake_wheels.gd").build(self)
	frame=root
	for side in [-1,1]:
		# Two low oak chocks against the downhill facets.
		box(side*1.54,.06,.34,.263,.12,.159,"634329",WOOD,.01)
		box(side*1.54,.026,.231,.252,.052,.066,"493225",WOOD)
	box(0,.71,0,3.11,.094,.094,DARK_AXLE,METAL)
	for side in [-1,1]:
		box(0,.77,.32*side,2.85,.12,.105,SHADE,METAL,.01)
		box(side*1.33,.71,0,.11,.22,.88,RUST,METAL)
		hit(side*1.54,.71,0,.115,1.39,1.2)
		# Drawbar braced back to both rails.
		frame=root.translated_local(Vector3(side*.508,.64,-1.09)).rotated_local(Vector3.UP,side*.535).rotated_local(Vector3.RIGHT,-.121)
		box(0,0,0,.093,.12,1.98,SHADE,METAL,.009)
		frame=root
	box(0,.52,-2.08,.138,.105,.48,RUST,METAL)
	for dy in [-.063,.063]:
		box(0,.52+dy,-2.401,.183,.038,.244,DARK_AXLE,METAL,.008)
	box(0,.52,-2.45,.055,.241,.055,"837565",METAL)
	box(0,.643,-2.45,.091,.037,.09,STRIPE,METAL,.007)
	box(0,.28,-1.87,.084,.56,.084,DARK_AXLE,METAL)
	box(0,.03,-1.87,.243,.06,.194,RUST,METAL)
	hit(0,.44,-1.37,.44,.62,1.94)
	# Tapered hopper with a raised lip and a two-piece faded lid.
	box(0,.881,0,2.55,.164,.335,DARK_AXLE,METAL)
	for side in [-1,1]:
		frame=root.translated_local(Vector3(0,1.082,side*.238)).rotated_local(Vector3.RIGHT,side*.411)
		box(0,0,0,2.59,.5,.061,ENAMEL,METAL)
		box(0,.087,side*.032,2.58,.045,.008,STRIPE,METAL)
		for x in [-1.195,-.52,.52,1.195]:
			box(x,0,.05*side,.049,.484,.044,SHADE,METAL)
		frame=root
		box(side*1.295,1.082,0,.061,.459,.424,ENAMEL,METAL)
		box(side*1.295,1.196,0,.064,.233,.578,ENAMEL,METAL)
		box(side*.67,1.38,0,1.327,.083,.76,"55908a",METAL,.016)
		box(side*.68,1.43,.26,.24,.034,.054,DARK_AXLE,METAL)
		box(side*1.1,.46,.393,.072,.072,1.,DARK_AXLE,METAL)
	box(0,1.325,0,2.69,.062,.742,SHADE,METAL)
	box(0,.551,.743,2.47,.112,.29,"99704a",WOOD,.012)
	hit(0,.806,.192,2.75,1.24,1.32)
	layer="reserve"
	frame=root.translated_local(Vector3(0,1.082,.238)).rotated_local(Vector3.RIGHT,.411)
	word("BISHOP",0,-.056,.035,.022,"fff0bf",0.)
	frame=root
	# Each metering shoe is linked to the hopper by a short feed tube.
	for i in 12:
		var x:=(i-5.5)*.202
		box(x,.774,.135,.154,.171,.17,RUST,METAL)
		frame=root.translated_local(Vector3(x,.485,.257)).rotated_local(Vector3.RIGHT,-.421)
		box(0,0,0,.07,.559,.069,"766657",METAL)
		frame=root
		box(x,.176,.36,.079,.186,.26,DARK_AXLE,METAL,.018)
		box(x,.128,.46,.055,.148,.2,RUST,METAL)
	# Feed lever and a worn replacement board.
	box(-1.196,1.241,.424,.052,.671,.049,DARK_AXLE,METAL)
	box(-1.196,1.571,.424,.084,.126,.085,RUST,METAL,.014)
	box(-1.196,.873,.341,.09,.102,.241,RUST,METAL)
	box(.456,.609,.713,.491,.009,.064,"c29768",WOOD)
	layer="story"
	# A strip of red survey cloth tied around the lever after evacuation.
	box(-1.196,1.478,.424,.097,.077,.101,"ae3525",CLOTH)
	frame=root.translated_local(Vector3(-1.196,1.471,.452)).rotated_local(Vector3.FORWARD,.67)
	box(-.01,-.204,.026,.104,.437,.019,"d04e30",CLOTH)
	box(-.009,-.364,.037,.103,.048,.007,"f8ce86",CLOTH)
	frame=root
	finish()
	for group in ["walls","reserve","story"]:
		for node in layers[group].get_children():
			node.visibility_range_end=108. if group=="walls" else 48.
	plan.outbreak.visibility_changed.connect(phase.bind(plan.outbreak))
	phase(plan.outbreak)

func phase(outbreak):
	layers.story.visible=outbreak.visible

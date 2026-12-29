extends "../architecture/creek/kit.gd"
## Ridge-7. A homemade waiting seat between the walk and the car entrance.
func install(p):
	name="County 6 morning pickup"
	p.add_child(self)
	position=Vector3(-53.75,0.,-573.48)
	rotation.y=PI*.5
	joint_span=4
	joint_origin=Vector3(2.,1.,2.)
	begin()
	# Use local contact coordinates instead of the supermarket volume.
	mat.set_shader_parameter("residence",true)
	mat.set_shader_parameter("contact_origin",joint_origin)
	mat.set_shader_parameter("contact_scale",Vector3(.25,1./12.,.25))
	layer="walls"
	# Foot traffic comes from the concrete walk. Contiguous strips avoid
	# overlap at grazing angles, with compacted soil under the timber feet.
	for row in [[-1.47,.69,.45],[-1.23,.633,.743],[-.99,.659,.603],[-.75,.577,.879],[-.51,.62,.802],[-.27,.603,.69],[-.03,.65,.822],[.21,.624,.704],[.45,.598,.809],[.69,.566,.79],[.93,.59,.362]]:
		box(row[0],-.029,row[1],.24,.081,row[2],"897448" if row[0]<-.27 else "80693f",STONE)
	for side in [-1,1]:
		box(side*.728,-.025,0,.444,.086,.904,"645738",STONE)
		box(side*.728,.008,-.031,.338,.03,.814,"50492f",STONE)
	box(-1.23,-.033,-.134,.342,.093,.286,"70613e",STONE)
	for spot in [[-.41,.473,.18],[.28,.52,.29],[-1.17,.749,.217],[.687,.784,.118],[-.85,.986,.152],[.02,1.163,.189]]:
		box(spot[0],-.014,spot[1],spot[2],.061,.087,"826843",STONE)
	var pine="8b603e"
	var trim="395950"
	var yellow="dfa331"
	at(0,0,0)
	for side in [-1,1]:
		var x=.728*side
		box(x,.046,0,.263,.117,.764,"85796a",STONE,.016)
		box(x,.51,-.213,.121,.875,.119,trim,WOOD,.009)
		box(x,.224,.196,.121,.283,.119,trim,WOOD,.009)
		box(x,.355,.041,.144,.104,.646,pine,WOOD,.009)
		for y in [.633,.827]:
			box(x,y,-.044,.033,.034,.019,IRON,METAL)
	for i in 3:
		box(0,.442,.043+i*.179-.179,1.842,.074,.171,["926040","b48251","a0744b"][i],WOOD,.009)
	for y in [.633,.827]:box(0,y,-.105,1.854,.182,.09,trim,WOOD,.01)
	# Exposed timber peeks through the worn green paint at the board ends.
	for chip in [[-.83,.89,.146],[-.712,.88,.056],[.799,.577,.18],[-.31,.548,.124]]:
		box(chip[0],chip[1],-.055,chip[2],.019,.014,"a78355",WOOD)
	for x in [-.728,.728]:
		for z in [-.136,.222]:box(x,.481,z,.031,.008,.031,IRON,METAL)
	box(0,.237,-.178,1.39,.098,.086,pine,WOOD)
	hit(0,.468,-.006,1.834,.928,.56)
	# Route board cut like the side profile of the yellow county bus.
	at(-1.23,0.,-.134,0.)
	box(0,.896,0,.144,1.83,.153,pine,WOOD,.01)
	box(0,1.834,0,.18,.066,.184,"776e5c",METAL,.008)
	hit(0,.898,0,.193,1.803,.211)
	box(0,1.454,.12,.896,.298,.097,yellow,WOOD,.011)
	box(-.082,1.677,.119,.732,.164,.092,yellow,WOOD,.009)
	for i in 5:box(-.361+i*.139,1.67,.168,.11,.118,.017,"293e40",METAL)
	for x in [-.29,.292]:
		box(x,1.316,.166,.149,.135,.059,"312d29",METAL,.022)
		box(x,1.316,.203,.064,.066,.023,"989686",METAL,.01)
	word("BUS 6",0.,1.469,.175,.026,"382f22",0.)
	box(.409,1.522,.173,.055,.06,.016,CREAM)
	# A child's schoolbag was left on the seat during evacuation.
	layer="story"
	at(.505,.479,.048,-9.)
	box(0,.006,0,.36,.018,.245,"61382a",BLOCK,.006)
	box(0,.206,0,.334,.412,.226,"81342a",BLOCK,.023)
	box(0,.314,0,.351,.126,.242,"ad4932",BLOCK,.018)
	box(0,.125,.144,.277,.189,.105,"a4422d",BLOCK,.019)
	box(0,.155,.198,.247,.021,.012,"633b2b")
	box(.061,.103,.199,.074,.046,.012,CREAM)
	for s in [-1,1]:
		box(s*.07,.441,0,.036,.076,.042,pine)
		box(s*.127,.303,.124,.036,.142,.016,"ca9047")
	box(0,.47,0,.165,.03,.042,pine)
	at(0,0,0)
	finish()
	for piece in find_children("*","GeometryInstance3D",true,false):
		piece.visibility_range_end=59.
	p.outbreak.visibility_changed.connect(refresh.bind(p.outbreak))
	refresh(p.outbreak)

func refresh(event):
	layers.story.visible=event.visible

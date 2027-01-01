extends "../architecture/creek/kit.gd"
## A volunteer gauge reader's station at the end of the west bank path.
func install(p):
	name="Fork gauge"
	p.add_child(self)
	position=Vector3(-145.35,-.5,-167.55)
	joint_span=10
	joint_origin=Vector3(5.,2.,8.)
	begin()
	mat.set_shader_parameter("contact_origin",joint_origin)
	mat.set_shader_parameter("contact_scale",Vector3(.1,1./12.,.1))
	layer="walls"
	at(0.,0.,0.,-46.)
	var cedar="815337"
	box(0.,.88,0.,.186,2.18,.187,cedar,WOOD,.012,0.,true)
	hit(0.,.91,0.,.29,1.98,.28)
	box(0.,1.971,0.,.236,.061,.24,IRON,METAL,.012)
	# A pair of historic crest plates on the upstream face.
	for row in [[1.716,"1985"],[1.425,"1972"]]:
		var y=row[0]
		box(0.,y,.112,.528,.198,.044,"8c3726",METAL,.009)
		box(-.177,y,.139,.137,.027,.012,CREAM,METAL)
		word(row[1],.051,y,.14,.014,CREAM,0.)
		for side in [-1.,1.]:box(side*.227,y-.058,.141,.022,.022,.019,IRON,METAL)
	# Rain hood, green enamel enclosure and paper log in a sliding brass channel.
	box(0.,.935,.189,.53,.621,.248,"31564c",METAL,.017)
	box(0.,1.277,.214,.642,.063,.431,"526f68",METAL,.014)
	box(0.,.948,.319,.458,.518,.023,"223733",METAL)
	box(0.,.69,.352,.508,.044,.111,"b18b4c",METAL,.007)
	box(0.,.949,.34,.34,.418,.014,"e3c788",BLOCK)
	box(-.04,1.102,.349,.208,.031,.007,IRON)
	for i in 5:
		box(0.,1.028-.06*i,.349,.284,.01,.006,"967949")
	box(.062,.932,.349,.009,.328,.005,"967949")
	for j in 3:box(-.124+.027*j,.95,.357,.013,.08,.008,IRON)
	layer="story"
	box(.023,.913,.365,.397,.254,.009,"b34529")
	word("EVAC",.023,.913,.374,.014,CREAM,0.)
	layer="walls"
	at(.88,-2.05,-5.94,-12.)
	preload("flood_staff.gd").build(self)
	at(0,0,0)
	finish()
	for piece in find_children("*","GeometryInstance3D",true,false):
		piece.visibility_range_end=68.
	p.outbreak.visibility_changed.connect(refresh.bind(p.outbreak))
	refresh(p.outbreak)

func refresh(event):
	layers.story.visible=event.visible

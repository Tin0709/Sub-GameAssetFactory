extends "../architecture/creek/kit.gd"
## The old east bank walking entrance. The timber frame predates the
## newer painted panels. Refugees use the reverse of the check-in board.
const GREENBOARD="285349"
const HONEY="efc367"
const POST_OAK="79492f"
const TIMBER_EDGE="b17843"
const CAMP_RED="a1442d"

func install(plan):
	name="Hemlock foot gate"
	plan.add_child(self)
	position=Vector3(845.5,4.,442.5)
	rotation.y=PI
	joint_span=8
	joint_origin=Vector3(4.,1.,4.)
	begin()
	mat.set_shader_parameter("contact_origin",joint_origin)
	mat.set_shader_parameter("contact_scale",Vector3(.125,1./12.,.125))
	layer="walls"
	for s in [-1,1]:
		var x=2.26*s
		hit(x,2.,0,.47,4.,.47)
		box(x,.234,0,.626,.549,.619,"887767",BLOCK,.034)
		box(x,2.298,0,.391,3.656,.389,POST_OAK,WOOD,.022,0.,true)
		for y in [.584,3.419,3.888]:
			box(x,y,0,.425,.108,.427,"493d32",METAL,.009)
			box(x,y,.229,.053,.053,.043,SILVER,METAL)
		frame=Transform3D(Basis(Vector3.BACK,s*.788),Vector3(x-s*.426,3.108,0))
		box(0,0,0,.185,1.248,.234,TIMBER_EDGE,WOOD,.011,0.,true)
		at(0,0,0)
		box(x,4.133,0,.475,.126,.482,TIMBER_EDGE,WOOD,.015)
		# Pair of split rails turning toward the trees.
		for y in [.484,.937]:
			box(3.162*s,y,-.115,1.64,.149,.139,"926139",WOOD,.012)
		box(3.899*s,.543,0,.216,1.177,.226,POST_OAK,WOOD,.014,0.,true)
		hit(3.17*s,.525,0,1.677,1.05,.228)
	box(0,3.696,0,5.68,.362,.341,POST_OAK,WOOD,.018)
	box(0,3.921,0,5.84,.123,.462,"573f31",WOOD,.016)
	box(0,3.628,.253,4.23,.902,.156,TIMBER_EDGE,WOOD,.023)
	box(0,3.636,.348,4.103,.782,.058,GREENBOARD,WOOD,.011)
	word("CAMP HEMLOCK",0,3.637,.397,.048,"ffe3a6",0.)
	for s in [-1,1]:
		box(s*1.887,3.636,.39,.143,.143,.031,HONEY,METAL,.009)
	# Stepped evergreen badge against a pale sun.
	box(0,4.226,.211,1.254,.756,.192,GREENBOARD,WOOD,.023)
	box(0,4.617,.211,1.352,.084,.265,TIMBER_EDGE,WOOD,.012)
	box(.174,4.333,.328,.35,.349,.025,HONEY,METAL)
	for i in 4:box(-.127,4.061+.122*i,.355,.65-.172*i,.124,.038,"8ea574",WOOD)
	box(-.127,3.973,.341,.095,.081,.035,CREAM,WOOD)
	at(0,0,0,180)
	word("SAFE TRAVELS",0,3.688,.193,.038,CREAM,0.)
	at(0,0,0)
	# Keep both eras attached to the same frame and collider.
	box(3.06,1.441,.093,1.474,.739,.131,POST_OAK,WOOD,.017)
	box(3.06,1.473,.017,1.447,.098,.081,IRON,METAL)
	box(3.641,1.041,0,.146,.983,.141,TIMBER_EDGE,WOOD,.012)
	hit(3.06,1.396,.066,1.475,.776,.19)
	layer="normal"
	box(3.06,1.453,.183,1.37,.607,.052,GREENBOARD,WOOD)
	word("CHECK IN",3.06,1.59,.224,.024,CREAM,0.)
	word("JUL 1996",3.06,1.332,.224,.021,HONEY,0.)
	layer="story"
	box(3.06,1.453,.183,1.37,.607,.052,CAMP_RED,WOOD)
	word("SHELTER",3.06,1.579,.224,.027,CREAM,0.)
	word("AHEAD",3.06,1.314,.224,.021,CREAM,0.)
	finish()
	plan.outbreak.visibility_changed.connect(refresh_sign.bind(plan.outbreak))
	refresh_sign(plan.outbreak)

func refresh_sign(outbreak):
	layers.normal.visible=not outbreak.visible
	layers.story.visible=outbreak.visible

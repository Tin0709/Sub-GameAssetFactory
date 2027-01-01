extends RefCounted
## Mill Road approach, looking north. Both leaves park behind the posts.
## Only the three lettering runs are outside the normal street-sector batch.
static func build(p):
	var previous=p.frame
	var entrance=Transform3D(Basis.IDENTITY,Vector3(741.,0.,8.))
	p.frame=entrance
	for side in [-1,1]:
		var x=side*3.92
		p.box(x,.082,0,.48,.31,.48,"827b6d")
		p.box(x,.839,0,.244,1.59,.244,"514740")
		p.box(x,1.666,0,.281,.082,.281,"846049")
		p.box(x,1.714,0,.242,.024,.242,"a07d58")
		p.box(x,1.365,.126,.175,.131,.019,"dbaf58")
		p.wall(x,.85,0,.32,1.76,.32)
		for y in [.385,1.19]:
			p.box(x,y,0,.27,.114,.27,"302f2d")
			p.box(x,y,-.167,.096,.148,.14,"996747")
		# Uprights, diagonal stay, rubbed metal and patches of primer.
		var hinge=entrance*Transform3D(Basis(Vector3.UP,-side*.115),Vector3(x,0,-.186))
		p.frame=hinge
		for y in [.385,.785,1.19]:
			p.box(0,y,-1.827,.079,.084,3.66,"90533a" if y>.5 else "734533")
		for z in [-.076,-1.836,-3.598]:
			p.box(0,.786,z,.089,1.016,.089,"644234")
		p.frame=hinge*Transform3D(Basis(Vector3.RIGHT,.222),Vector3(0,.787,-1.838))
		p.box(0,0,0,.049,.064,3.607,"ab7351")
		p.frame=hinge
		p.box(0,.78,-3.598,.108,.197,.127,"434242")
		p.box(0,1.191,-3.236,.085,.089,.395,"c29968")
		p.wall(0,.729,-1.834,.134,1.161,3.66)
		p.frame=entrance
	# Hand-painted ridge and two seams of slate on the faded timber face.
	p.frame=entrance.translated_local(Vector3(6.43,0,.08))
	for x in [-1.47,1.47]:
		p.box(x,.055,0,.361,.211,.351,"837968")
		p.box(x,1.016,0,.209,2.094,.214,"654733")
		p.box(x,2.069,0,.238,.064,.244,"927253")
		p.wall(x,1.,0,.251,2.075,.251)
	for j in 4:
		p.box(0,1.053+j*.243,.158,3.374,.239,.112,["3e4c45","40524d","40534c","455952"][j])
	p.box(0,1.956,.157,3.49,.107,.197,"7a583e")
	p.box(0,2.018,.16,3.539,.031,.226,"ab865c")
	p.box(0,.904,.156,3.399,.064,.14,"503b2b")
	p.wall(0,1.422,.159,3.388,1.105,.13)
	for side in [-1,1]:
		for y in [1.047,1.782]:
			p.box(1.47*side,y,.222,.039,.039,.024,"b9a887")
	for j in 10:
		var h=[1,2,3,4,5,4,3,4,3,2][j]*.079
		p.box(-1.345+j*.087,1.203+h*.5,.221,.087,h,.019,"bf9960" if j<6 else "897a54")
	for y in [1.091,1.156]:
		p.box(-.951,y,.219,.866,.03,.015,"c2ae88")
	letter(p,"SLATE RUN",Vector3(.46,1.582,.237),.0083,"f1dfac")
	letter(p,"S T O N E",Vector3(.46,1.218,.237),.0058,"dac698")
	for x in [-.81,.81]:
		p.box(x,.785,.153,.067,.254,.044,"443f35")
	p.box(0,.53,.165,2.039,.426,.067,"6c382b")
	p.box(0,.53,.205,1.965,.364,.022,"994f3b")
	letter(p,"CLOSED 1989",Vector3(0,.53,.227),.0056,"f3dcba")
	p.frame=previous

static func letter(p,words,local_pos,size,tint):
	var label=Label3D.new()
	label.text=words
	label.pixel_size=size
	label.font_size=39
	label.outline_size=0
	label.shaded=true
	label.modulate=Color(tint)
	label.visibility_range_end=58.
	label.transform=p.frame.translated_local(local_pos)
	p.add_child(label)

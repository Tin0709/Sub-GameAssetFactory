extends "../architecture/creek/kit.gd"
## Local +Z looks back at the approaching car. Preserve the opposing lane.
const POSTS=[
	[648.,.039,26.05,-90.,"ONE LANE"],
	[-44.22,.039,-181.,0.,"STOP"],
	[100.,-.022,21.96,90.,"SLOW"],
	[-233.,-.015,26.04,-90.,"DETOUR"],
	[38.81,-.015,203.,0.,"STOP"]]

func build(post):
	position=Vector3(post[0],post[1],post[2])
	rotation.y=deg_to_rad(post[3])
	joint_span=4
	joint_origin=Vector3(2.,1.,2.)
	begin()
	mat.set_shader_parameter("contact_origin",joint_origin)
	mat.set_shader_parameter("contact_scale",Vector3(.25,1./12.,.25))
	layer="barricade"
	hit(0,.541,0,2.486,1.11,.602)
	for s in [-1,1]:
		box(s*.929,.059,0,.219,.117,.801,IRON,METAL,.015)
		box(s*.929,.581,0,.116,1.083,.131,OAK,WOOD,.009)
		box(s*.929,1.159,0,.203,.12,.163,IRON,METAL,.013)
		box(s*.929,1.307,0,.176,.187,.138,"df8b25",PLASTIC,.027,.115)
		for y in [.444,.965]:
			box(s*.929,y,.156,.046,.041,.032,SILVER,METAL,.006)
		for j in [-1,1]:
			frame=Transform3D(Basis(Vector3.RIGHT,-j*.799),Vector3(s*.929,.241,j*.148))
			box(0,0,0,.082,.441,.084,IRON,METAL,.009)
			at(0,0,0)
	for y in [.444,.965]:
		box(0,y,.104,2.476,.236,.078,CREAM,WOOD,.009)
		for j in 8:
			for step in 3:
				box(-1.121+.305*j+step*.053,y-.074+step*.074,.146,.146,.074,.009,"d55b2a",METAL)
	box(0,.809,.184,1.499,.521,.064,INK,METAL,.013)
	box(0,.809,.221,1.448,.465,.023,"e8dfbd",METAL,.006)
	word(post[4],0,.809,.247,.0275,"7b2519" if post[4]=="STOP" else INK,0.)
	finish()
	get_parent().visibility_changed.connect(update_collision)
	update_collision()

func update_collision():
	solid.collision_layer=1 if get_parent().visible else 0

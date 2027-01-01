extends "../architecture/creek/kit.gd"
## Someone is drawing stock water again. Only the emergency kit changes.
func install(plan,site):
	name="Willow draw"
	plan.add_child(self)
	position=site
	joint_span=6
	joint_origin=Vector3(3.,1.,1.)
	begin()
	mat.set_shader_parameter("contact_origin",joint_origin)
	mat.set_shader_parameter("contact_scale",Vector3(1./6.,1./12.,1./6.))
	layer="reserve"
	at(1.24,0,0,90)
	for x in [-1.1,1.1]:box(x,1.162,-.185,.065,.169,.374,IRON,METAL)
	box(0,1.162,0,2.337,.296,.064,"62432c",WOOD,.01)
	word("BOIL FIRST",0,1.167,.046,.029,"f1dfae",0.)
	at(1.698,0,1.234,70)
	for x in [-.384,.384]:box(x,.065,0,.122,.158,.688,"764936",WOOD)
	for j in 4:box(0,.187,j*.162-.243,.931,.086,.158,"92613e",WOOD)
	hit(0,.371,0,.912,.745,.651)
	for i in 2:
		at(1.698,0,1.234,70)
		box(-.203+.409*i,.478,0,.324,.494,.276,"837949" if i else "a3462d",METAL,.034)
		box(-.31+.409*i,.738,0,.077,.055,.086,IRON,METAL,.007)
		for s in [-.032,.109]:box(-.203+.409*i+s,.772,0,.036,.116,.048,IRON,METAL)
		box(-.164+.409*i,.83,0,.177,.036,.048,IRON,METAL)
	finish()
	plan.outbreak.visibility_changed.connect(sync_phase.bind(plan.outbreak))
	sync_phase(plan.outbreak)

func sync_phase(outbreak):
	visible=outbreak.visible
	solid.collision_layer=1 if visible else 0

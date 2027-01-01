extends "../architecture/creek/kit.gd"
## Evacuees salvaged a tote for washing at the former weigh station.
## The traffic gate registry is reserved for the five actual road closures.
func install(plan):
	name="Slate Run wash water"
	plan.add_child(self)
	position=Vector3(686.,2.,-182.)
	rotation.y=.41
	joint_span=6
	joint_origin=Vector3(3.,1.,3.)
	begin()
	mat.set_shader_parameter("contact_origin",joint_origin)
	mat.set_shader_parameter("contact_scale",Vector3(1./6.,1./12.,1./6.))
	layer="reserve"
	# Reused sleepers form a low crib with a recessed tap over the pail.
	for tier in 3:
		at(0,.09+.178*tier,0,90 if tier==1 else 0)
		for s in [-1,1]:
			box(0,0,s*.48,1.39,.178,.196,"77503a" if s==1 else "956340",WOOD,.009)
	at(0,0,0)
	for i in 6:box(-.575+i*.23,.575,0,.224,.082,1.27,"ab8054",WOOD,.009)
	hit(0,.84,0,1.37,1.7,1.26)
	box(0,.665,0,1.31,.096,1.14,"4c5150",METAL,.014)
	box(0,1.192,0,1.17,.97,1.008,"c6c5a1",PLASTIC,.069)
	box(0,1.728,-.09,.37,.119,.36,"833f30",PLASTIC,.024)
	for y in [.802,1.18,1.57]:
		for s in [-1,1]:
			box(0,y,s*.523,1.248,.038,.034,"737774",METAL)
			box(s*.603,y,0,.034,.038,1.039,"787c79",METAL)
	for s in [-1,1]:
		for i in [-2,-1,0,1,2]:
			box(i*.294,1.188,s*.509,.029,.973,.024,"666d69",METAL)
			if i%2==0:box(s*.593,1.186,i*.241,.022,.965,.034,"69706d",METAL)
	box(0,1.31,.57,1.067,.326,.054,"304955",METAL,.012)
	word("WASH ONLY",0,1.31,.608,.017,CREAM,0.)
	box(0,.845,.717,.082,.083,.402,"696660",METAL,.009)
	box(0,.788,.892,.082,.14,.081,"474643",METAL)
	box(0,.911,.735,.212,.052,.058,"af4930",METAL)
	box(0,.168,.921,.346,.335,.341,"688493",METAL,.024)
	box(0,.341,.921,.366,.036,.369,SILVER,METAL)
	box(0,.361,.921,.302,.012,.312,"284450",METAL)
	# One can left at the spout, two on the return pallet.
	at(1.468,0,-.153,-8)
	for x in [-.43,.43]:box(x,.059,0,.11,.118,.856,"694731",WOOD)
	for i in 5:box(0,.149,-.34+i*.17,1.16,.062,.16,"ae8257",WOOD)
	hit(0,.33,0,1.16,.66,.88)
	can(1.255,.18,-.21,78,"566344")
	can(1.71,.18,-.13,66,"876036")
	can(-.794,0,.815,-29,"526646")
	finish()
	# The shared reserve preset turns every shadow off. Restore only
	# the main chamfered batch so lettering never casts dozens of strokes.
	for node in layers.reserve.get_children():
		if node.multimesh.mesh==chamfer:
			node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	plan.outbreak.visibility_changed.connect(sync_phase.bind(plan.outbreak))
	sync_phase(plan.outbreak)

func can(x,y,z,yaw,tint):
	at(x,y,z,yaw)
	box(0,.202,0,.339,.41,.211,tint,METAL,.031)
	box(-.119,.427,0,.071,.053,.089,INK,METAL,.008)
	for u in [-.048,.126]:box(u,.435,0,.032,.085,.067,tint,METAL)
	box(.04,.483,0,.206,.032,.067,tint,METAL)
	for s in [-1,1]:
		frame=frame*Transform3D(Basis(Vector3.BACK,s*.84),Vector3(0,.21,.106))
		box(0,0,0,.305,.029,.016,"434634",METAL)
		at(x,y,z,yaw)

func sync_phase(outbreak):
	visible=outbreak.visible
	solid.collision_layer=1 if visible else 0

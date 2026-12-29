extends "../architecture/creek/kit.gd"
## Holloway north bank. Portable pump on timber skids feeds a buried riser.
const SITE=Vector3(274.5,0.,73.95)
const HOSE="364940"
const CAST_COLOR="59605a"
const FITTING_COLOR="bb9050"

func install(p):
	name="Holloway Intake"
	p.add_child(self)
	position=SITE
	joint_span=6
	joint_origin=Vector3(3.,1.,3.)
	begin()
	mat.set_shader_parameter("contact_origin",joint_origin)
	mat.set_shader_parameter("contact_scale",Vector3(1./6.,1./12.,1./6.))
	layer="walls"
	for s in [-1,1]:
		box(s*.62,.053,0,.162,.142,1.45,"58422d",WOOD)
		for z in [-.728,.728]:box(s*.62,.055,z,.153,.124,.012,"876039",END)
	for i in 6:
		box(0,.157,(i-2.5)*.211,1.886,.071,.203,["836141","886a47","886243"][i%3],WOOD,.006)
	hit(0,.653,0,1.714,1.322,1.19)
	at(0,.192,0)
	preload("holloway_motor.gd").build(self)
	at(0,0,0)
	# Intake strainer beneath the waterline. Slight slack over each half step.
	var route=[Vector3(.43,.622,.54),Vector3(.43,.622,.95),Vector3(.40,.273,1.64),Vector3(.385,.163,2.05),
		Vector3(.31,-.314,2.7),Vector3(.29,-.39,3.85),Vector3(.43,-.848,4.82),
		Vector3(.51,-1.302,5.6),Vector3(.55,-1.805,6.47),Vector3(.53,-2.31,7.57)]
	for i in range(1,route.size()):tube_run(route[i-1],route[i],.149,HOSE)
	at(.4,0,1.94)
	box(0,.059,0,.526,.123,.173,"645239",WOOD)
	# Ribbed hose protector bears on the timber at the first drop.
	frame=Transform3D(Basis.looking_at(Vector3(-.07,-.43,1.)),Vector3(.386,.177,2.018))
	box(0,0,0,.18,.171,.194,"40504a",RIB,.009)
	for t in [-1,1]:box(0,0,t*.074,.187,.18,.029,"8c8a6d",METAL,.006)
	at(.43,.622,.631)
	box(0,0,0,.201,.201,.138,FITTING_COLOR,METAL,.018)
	box(0,0,.118,.171,.171,.046,"979885",METAL)
	at(.53,-2.31,7.57)
	box(0,0,0,.246,.251,.412,"484c46",RIB)
	for s in [-1,1]:box(0,0,.196*s,.265,.265,.045,CAST_COLOR,METAL)
	# Riser and red wheel are left in place when the delivery hose is removed.
	at(.43,0,-1.37)
	box(0,.478,0,.145,1.066,.145,CAST_COLOR,METAL,.012)
	box(0,.102,0,.221,.253,.217,"564532",METAL)
	box(0,1.032,0,.217,.199,.214,"737e74",METAL,.021)
	box(0,1.19,0,.073,.232,.073,FITTING_COLOR,METAL)
	box(0,1.284,0,.417,.035,.042,"6a2f22",METAL)
	for i in 8:
		at(.43,1.302,-1.37,45*i)
		box(0,0,.21,.185,.049,.051,"af4330",METAL,.008)
	at(.43,1.032,-1.37)
	box(0,0,.172,.178,.18,.208,FITTING_COLOR,METAL)
	box(0,0,.274,.121,.121,.013,"272322",TAR)
	hit(0,-.39,0,.326,1.33,.33)
	layer="packed"
	box(0,0,.54,.153,.153,.58,"46675b",RIB,.014)
	for offset in [.32,.736]:box(0,0,offset,.186,.186,.063,"a09e86",METAL,.012)
	layer="story"
	# Abandoned coupling rings and a wrench left by the disconnected line.
	at(-.956,0,-1.03,21.)
	box(0,.029,0,.056,.049,.45,"694c36",METAL)
	box(0,.031,.22,.154,.058,.069,"88705b",METAL)
	for s in [-1.,1.]:
		box(.059*s,.03,.258,.038,.061,.081,"88705b",METAL)
		box(s*.24,.101,-.115,.186,.201,.105,"926b45",METAL,.018)
		box(s*.24,.101,-.171,.127,.133,.011,"362e27",TAR)
	at(0,0,0)
	finish()
	for part in find_children("*","GeometryInstance3D",true,false):part.visibility_range_end=84.
	p.outbreak.visibility_changed.connect(refresh.bind(p.outbreak))
	refresh(p.outbreak)
	contact_skids()

func tube_run(a:Vector3,b:Vector3,d:float,c):
	frame=Transform3D(Basis.looking_at(b-a),(a+b)*.5)
	box(0,0,0,d,d,a.distance_to(b)+.087,c,PLASTIC,.016)

func refresh(event):
	layers.packed.visible=not event.visible
	layers.story.visible=event.visible

# Only the flat shelf receives contact, with 3 cm of spare ground on its east edge.
# Four feathered strips share one small surface, culled outside inspection range.
func contact_skids():
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in [[-.62,0.,.081,.72,.17],[.62,0.,.081,.72,.17],[.43,-1.37,.11,.11,.12],[0.,0.,.68,.44,.24]]:
		var p=Vector3(row[0],.009,row[1])
		var u=Vector3.RIGHT*row[2]
		var v=Vector3.BACK*row[3]
		var a=.21 if row[2]>.5 else .47
		for i in [0,1,2,0,2,3]:
			st.set_color(Color(.082,.054,.032,a))
			st.add_vertex(p+[-u-v,u-v,u+v,-u+v][i])
		for j in 4:
			var corner=[-u-v,u-v,u+v,-u+v]
			for i in [0,1,2,0,2,3]:
				var d:Vector3=corner[(j+int(i in [1,2]))%4]
				st.set_color(Color(.082,.054,.032,a if i<2 else 0.))
				st.add_vertex(p+d+(d.sign()*row[4] if i>=2 else Vector3.ZERO))
	var shade=StandardMaterial3D.new()
	shade.vertex_color_use_as_albedo=true
	shade.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	shade.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	shade.cull_mode=BaseMaterial3D.CULL_DISABLED
	var bed=MeshInstance3D.new()
	bed.mesh=st.commit()
	bed.material_override=shade
	bed.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bed.visibility_range_end=36.
	add_child(bed)

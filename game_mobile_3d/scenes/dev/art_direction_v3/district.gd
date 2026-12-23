extends "res://scenes/dev/art_direction_v3/mart.gd"

const Surface=preload("res://scenes/dev/art_direction_v3/surface.gdshader")

func build(k:int) -> Node3D:
	style=k
	world=Node3D.new()
	world.name="OrchardLane"
	var solids:=StaticBody3D.new()
	solids.name="Solids"
	world.add_child(solids)
	mat=ShaderMaterial.new()
	mat.shader=Surface
	mat.set_shader_parameter("fade",1.)
	rng.seed=350017
	batch("Common")
	box(0,-.46,-4,98,.46,92,"91ac48")
	hit(0,-.46,-4,66,.46,38)
	for side in [-1,1]:
		hit(32.9*side,0,-4,.15,6,38)
		hit(0,0,-4+18.9*side,66,6,.15)
	landscape()
	# Keep the selected canopy silhouette independent of scattering passes.
	rng.state=7007985776352744523
	oak(-21,0,1.,.87)
	for p in [Vector3(-30,.62,-19),Vector3(-11,.79,-16),
			Vector3(-31,.65,12),Vector3(3,.92,-19),Vector3(7,.71,-4),Vector3(29.01,.78,-5.21),Vector3(15,1.11,-16)]:
		oak(p.x,p.z,p.y,rng.randf_range(0,6.))
	home_interior()
	shell(false)
	shop_inside()
	shell(true)
	glazing()
	forecourt()
	flush()
	window_glass()
	preload("res://scenes/dev/art_direction_v3/ground_contact.gd").bake(world,Surface)
	return world

func shell(retail:bool) -> void:
	var x:=17. if retail else -1.
	var z:=-4. if retail else -10.5
	var w:=14. if retail else 12.
	var d:=8. if retail else 9.
	var h:=4.635 if retail else 3.09
	var bounds:=AABB(Vector3(x-w/2,0,z-d/2),Vector3(w,h,d))
	var sides:Array[Node3D]=[]
	for sign_x in [-1,1]:
		var sx:float=x+sign_x*(w/2.-.11)
		sides.append(start("Gable"))
		if retail:
			for j in 9:
				for i in 9:
					var lo:float=maxf(-8.,-8+i-.5*(j%2))
					var hi:float=minf(0.,-7+i-.5*(j%2))
					if hi>lo:box(sx,j*.515,(lo+hi)*.5,.233,.514,hi-lo-.002,shade(Color(IVORY),rng.randf_range(.93,1.04)),.011)
			box(sx,3.096,z,.251,.427,d,PUMPKIN)
			box(sx,3.523,z,.251,.451,d,JADE_GREEN)
			box(sx+sign_x*.165,0,-.662,.147,h,.14,FRAME,.016)
			for i in 4:box(sx+sign_x*.166,.37+i*1.193,-.662,.191,.096,.194,"796a5c")
			box(sx+sign_x*.141,0,-4.5,.062,2.45,1.45,FRAME)
			box(sx+sign_x*.176,.018,-4.5,.058,2.312,1.295,"70625b")
			box(sx+sign_x*.253,1.13,-4,.124,.065,.2,STEEL)
			box(sx+sign_x*.178,2.62,-4.5,.274,.226,.799,FRAME)
			box(sx+sign_x*.235,2.624,-4.5,.238,.137,.699,GLOW)
			for i in 6:box(sx+sign_x*.126,2.597+i*.082,-6.48,.1,.041,1.021,FRAME)
			for i in 15:
				var dz:float=rng.randf_range(.14,2.26)
				box(sx+sign_x*.129,0,-dz,.035,rng.randf_range(.19,.88),.22,LEAF[i%2])
		elif sign_x==1:
			daylight_wall(Vector3(sx,0,z),d,true)
			box(sx,.009,z,.29,.15,d,WALNUT)
		else:
			box(sx,0,z,.22,h,d,"f0cca4")
			box(sx,.009,z,.29,.15,d,WALNUT)
			for i in 3:
				if sign_x==-1 and i<2:continue
				box(sx-sign_x*.132,1.482,-12.6+i*1.077,.085,.942,.821,PINE)
				box(sx-sign_x*.173,1.56,-12.6+i*1.077,.042,.787,.686,["84a16e","ca784c","64928a"][i])
				box(sx-sign_x*.201,1.986,-12.6+i*1.077,.023,.198,.213,CREAM)
		hit(sx,0,z,.23,h,d)
	sides.append(start("Rear"))
	var back:=z-d*.5
	barrier(x,0,back,w,h,.175,"efd3ae")
	if not retail:
		for dx in [2.78]:
			box(dx,1.309,back+.112,1.643,1.458,.09,WALNUT)
			box(dx,1.396,back+.164,1.508,1.28,.04,"aec7b5")
			for dy in [1.396,2.061,2.698]:box(dx,dy,back+.187,1.586,.054,.06,IVORY)
			box(dx,1.396,back+.19,.06,1.314,.056,IVORY)
	sides.append(start("Front"))
	var entry_z:=z+d*.5
	if retail:
		facade()
		for side in [-1,1]:hit(x+side*4.05,0,entry_z,5.9,h,.231)
		hit(x,2.475,entry_z,2.2,h-2.475,.18)
	else:
		for side in [-1,1]:
			var mid:float=x+side*3.51
			daylight_wall(Vector3(mid,0,entry_z),4.98,false)
			hit(mid,0,entry_z,4.98,h,.2)
			box(x+side*1.029,0,entry_z,.183,2.511,.285,PINE)
		barrier(x,2.431,entry_z,2.124,h-2.431,.223,PINE)
	var lid:=start("Cap")
	box(x,h-.313,z,w,.23,d,"796960")
	for s in [-1,1]:
		box(x+s*(w/2.-.072),h-.16,z,.32,.241,d+.182,"c1aa91",.027)
		box(x,h-.159,z+s*(d/2.-.055),w-.462,.242,.29,"c1aa91",.028)
	if retail:
		ceiling_lights()
		for mid in [14.2,17.519]:
			box(mid,h-.089,-5.52,1.673,.371,1.35,FRAME,.018)
			box(mid,h+.161,-5.52,1.993,1.028,1.493,"bca895",.052)
			box(mid,h+1.19,-5.52,1.466,.046,1.135,STEEL,.016)
			box(mid,h+.271,-4.769,1.247,.82,.035,FRAME)
			for j in 6:box(mid,h+.302+j*.133,-4.715,1.263,.055,.096,"927d68")
		box(15.866,h+.512,-5.39,1.501,.211,.316,"96816e",.03)
		for i in 14:
			box(10.27+i%3*.27,h-.084,-.57-rng.randf_range(.002,1.41),.342,.062,.469,LEAF[i%3])
	rooms.append({"bounds":bounds,"roof":lid,"walls":sides})

# The glass is an independent non-caster, so the frame casts a stable
# shadow even when a foreground wall has faded for the cutaway view.
func daylight_wall(center:Vector3,span:float,east:bool) -> void:
	var wall_group:=group
	var rot:=Basis(UP,PI*.5 if east else 0.)
	var origin:=center+rot.x*(1.56 if east else 0.)
	var w:=2.64
	for side in [-1.,1.]:
		var rim:Vector3=center+rot.x*span*.5*side
		var jamb:Vector3=origin+rot.x*w*.5*side
		block((rim+jamb)*.5+UP*1.545,Vector3(rim.distance_to(jamb),3.09,.22),Color("ead4ac"),rot)
	block(origin+UP*.529,Vector3(w,1.058,.22),Color("ead4ac"),rot)
	block(origin+UP*2.86,Vector3(w,.46,.22),Color("ead4ac"),rot)
	for j in 4:
		block(origin+rot.x*(j-1.5)*.88+UP*1.844,Vector3(.08,1.574,.263),Color(IVORY),rot,.012)
	for y in [1.074,2.154,2.613]:
		block(origin+UP*y,Vector3(2.731,.077,.275),Color(IVORY),rot,.01)
	block(origin+UP*1.018,Vector3(2.854,.112,.445),Color(PINE),rot,.02)
	# Delay attachment until the frame is committed, so its mesh stays first.
	window_slots.append([wall_group,Transform3D(rot,origin+UP*1.844),w])

var window_slots:Array=[]

func window_glass() -> void:
	for slot in window_slots:
		var holder:=Node3D.new()
		holder.name="SashGlass"
		slot[0].add_child(holder,true)
		var pane:=MeshInstance3D.new()
		var shape:=BoxMesh.new()
		shape.size=Vector3(slot[2],1.572,.015)
		pane.mesh=shape
		pane.transform=slot[1]
		pane.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var pane_mat:=ShaderMaterial.new()
		pane_mat.shader=Pane
		pane_mat.set_shader_parameter("fade",1.)
		pane.material_override=pane_mat
		holder.add_child(pane)

func landscape() -> void:
	for i in 39:
		var t:=i/38.
		var x:float=-21.+37.*t
		var z:float=3.18+sin(t*TAU+.47)*1.22
		for j in 3:
			box(x,.001,z+j*.653-.649,1.023,.006+j*.001,.693,["c69c62","d0ae72","c1a065"][j])
	for j in 14:
		box(-1,-.006,-5.524+j*.789,1.96,.037,.756,"d2b38e",.018)
	for i in 770:
		var x:=rng.randf_range(-32,32)
		var z:=rng.randf_range(-22,14)
		if (x> -7.6 and x<5.61 and z< -5.53 and z> -15.5) or (x>8. and x<26. and z> -8.2 and z<14.2):continue
		if absf(x+1.)<1.41 and z<5. and z> -6.:continue
		if x> -22. and x<10. and absf(z-3.18-sin((x+21.)/37.*TAU+.47)*1.22)<1.2:continue
		if i%4==0:
			box(x,.001,z,.477,.068,.447,"a6b84c",.016)
			box(x-.181,.001,z+.13,.416,.089,.425,"99b045")
		grass_patch(x,z,rng.randf_range(.54,1.29),i%6==0)
	for i in 58:
		var a:=i*2.409
		var r:=rng.randf_range(1.,2.18)
		var x:float=-21+cos(a)*r
		var z:=sin(a)*r
		if i%3==0:
			box(x,0,z,.4,.133,.373,"a29976",.039)
		else:grass_patch(x,z,.94,i%4==1)
	for i in 16:
		var x:float=-31.7+i*1.516
		box(x,0,-6,.145,1.061,.139,WALNUT,.027)
		if i<15:
			for y in [.329,.782]:box(x+.758,y,-6,1.53,.152,.074,PINE,.012)
		for j in 6:
			box(x+rng.randf_range(-.73,.735),0,-6.49+rng.randf_range(-.25,.25),.59,rng.randf_range(.31,1.28),.68,LEAF[j%3],.045)
	hit(-20.314,0,-6.261,22.918,1.,.681)
	# Continue the footpath in an arc to the tree instead of a rectangular stop.
	for i in 13:
		var t:=float(i)/12.
		var r:=1.04-t*.78
		for j in 3:
			var x:float=-21.58-2.27*sin(t*1.67)+(j-1)*r*.485
			var z:float=3.749-1.53*t*t+(j-1)*r*.49
			box(x,.001,z,r,.011+j*.001+t*.005,r,"caa56f")
	for j in 74:
		var x:=rng.randf_range(-31.,-11.)
		var z:=rng.randf_range(-19.,-7.)
		box(x,.002,z,rng.randf_range(.52,2.2),.006+j*.00005,rng.randf_range(.21,.82),["879d48","869f47","9aad53"][j%3])

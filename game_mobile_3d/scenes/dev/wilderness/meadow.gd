extends "res://scenes/dev/art_direction_v3/tree.gd"
const SOIL=preload("res://scenes/dev/wilderness/pasture.gdshader")
const GRAIN=preload("res://scenes/dev/wilderness/hearth.gdshader")
const LIMIT:=60
const BRUSH:=Vector3(5.2,0.,13.2)
# Native crafting_table spans one GLB unit. Match the standing model, not
# the 1.8-block collision box. JadeBody is ~1.68 m sole to crown, without hair.
const BLOCK:=1.68/1.875
const MILL:=Vector3(-25.,0.,1.)
var has_mill:=false
const RIDGE:=Vector3(30.,0.,0.)
const SITE:=RIDGE+Vector3(5.5,0.,-3.)*BLOCK
const GATE:=Vector2(SITE.x,SITE.z)+Vector2(11.5,13.5)*BLOCK
const BEND:=GATE+Vector2(-7.,.5)
var summer_house:=false
var noise:=FastNoiseLite.new()

func plot_edge(x:float,z:float)->float:
	return maxf(absf(x-SITE.x)-20.5*BLOCK,absf(z-SITE.z)-16.*BLOCK)

func rise(x:float,z:float)->float:
	var r:=Vector2(x,z).length()
	var y:float=smoothstep(12.,37.,r)*(.81*sin(x*.174+z*.074)+.72*cos(z*.19)+.52*sin((x+z)*.23)+.6)
	if has_mill:y*=smoothstep(10.,17.,Vector2(x-MILL.x,z-MILL.z).length())
	# Share a level root plane across the stepped leaf clusters by the bend.
	y*=smoothstep(3.7,6.2,Vector2(x-BRUSH.x,z-BRUSH.z).length())
	if summer_house and r<65.:
		# Leave the original lawn, lower slabs and pond surface exposed.
		var bed:=-.115*BLOCK
		var local:=Vector2(x-SITE.x,z-SITE.z)/BLOCK
		if local.x>=-10. and local.x<=0. and local.y>=-12.5 and local.y<=-6.5:bed=-.95*BLOCK
		y=lerpf(bed,y,smoothstep(1.,7.,plot_edge(x,z)))
		# A broad, gently rising observation hill behind the level comparison strip.
		var clearing:=smoothstep(12.,19.,z)*(1.-smoothstep(50.,57.,z))*(1.-smoothstep(18.,29.,absf(x-15.)))
		y=lerpf(y,3.65*smoothstep(28.,36.,z)*smoothstep(5.,12.,x)*(1.-smoothstep(18.,25.,x)),clearing)
	if r<=65:return y
	# A distant second ridge behind the near wooded foothills.
	var n:=noise.get_noise_2d(x,z)
	var angle:=atan2(z,x)
	var shoulder:=exp(-pow((r-119.)/39.,2.))
	var range_line:=exp(-pow((r-222.)/49.,2.))
	return y+smoothstep(65.,91.,r)*(maxf(0.,shoulder*(18.+n*15.+9.*sin(angle*6.))+range_line*(79.+n*30.+14.*cos(7.*angle)+9.*sin(12.*angle))+5.5*n))

func track(x:float,z:float)->float:
	var old:=absf(x-(10.7-.83*z+2.26*sin(z*.29)))*.81+maxf(0.,-z)
	if has_mill:
		var lane:=absf(z-(4.+14.*smoothstep(-20.,-6.,x)))*.8+maxf(0.,maxf(-32.-x,x+5.))
		old=minf(old,lane)
	if not summer_house:return old
	# Match pasture.gdshader. Bend into the opening in the front fence.
	var branch:=absf(z-lerpf(6.,BEND.y+7.,smoothstep(8.,29.,x))-1.2*sin((x-8.)*TAU/(BEND.x-8.)))+maxf(0.,8.-x)
	if x>BEND.x:branch=absf((Vector2(x,z)-BEND).length()-7.)+maxf(0.,BEND.y-z)
	return minf(old,branch)

func vacant(p:Vector2,_clearance:float)->bool:
	if has_mill:
		var mill:=(p-Vector2(MILL.x,MILL.z))/BLOCK
		if absf(mill.x)<2.15 and absf(mill.y)<2.1:return false
		if absf(mill.x)<3.6 and mill.y>1.28 and mill.y<4.65:return false
		if absf(mill.x-1.55)<.65 and absf(mill.y-5.35)<.65:return false
		if absf(mill.x+1.)<6. and mill.y< -3.4 and mill.y> -6.6:return false
	if summer_house and plot_edge(p.x,p.y)<.12:return false
	if p.length_squared()>75.*75.:return false
	if absf(p.x)<6.03 and absf(p.y)<4.3:return false
	if p.x>5.4 and p.x<11.3 and absf(p.y)<1.4:return false
	return track(p.x,p.y)>1.04

func build_meadow()->Node3D:
	noise.seed=510
	noise.frequency=.0165
	noise.fractal_octaves=5
	rng.seed=18697
	world=Node3D.new()
	world.name="Hollow"
	var solids:=StaticBody3D.new()
	solids.name="Solids"
	world.add_child(solids)
	land()
	var timber:=ShaderMaterial.new()
	timber.shader=GRAIN
	mat=timber
	batch("Wildflowers")
	for j in 157:
		var cx:=rng.randf_range(-28.,28.)
		var cz:=rng.randf_range(-21.,31.)
		var hue:String=["f4ecd6","edc148","faf2dd","f2b42e","ddd1f9"][j%5]
		if absf(cx)<5.9 and absf(cz)<4.65:continue
		for i in rng.randi_range(3,11):
			var x:=cx+rng.randfn(0.,.6)
			var z:=cz+rng.randfn(0.,.48)
			if not vacant(Vector2(x,z),.1):continue
			var y:=rise(x,z)
			var h:=rng.randf_range(.29,.55)
			box(x,y-.044,z,.032,h+.044,.033,"537829")
			for s in [-1.,1.]:
				block(Vector3(x+s*.06,y+h*.54,z),Vector3(.155,.045,.06),Color("789533"),Basis(Vector3.BACK,.45*s))
				box(x+s*.056,y+h,z,.05,.068,.07,hue)
				box(x,y+h,z+s*.058,.07,.072,.047,hue)
			box(x,y+h+.03,z,.073,.057,.073,"df9c35")
	for i in 315:
		var z:=rng.randf_range(0.,40.)
		var x:=10.7-.83*z+2.26*sin(z*.29)+rng.randfn(0.,.8)
		var k:=rng.randf_range(.045,.203)
		if absf(x)<5.8 and z<5.2:continue
		box(x,rise(x,z)-.022,z,k,.03+k*.136,k*.67,["997049","b79a76","997d62","bea67f"][i%4],.025)
	for i in [-1.,1.]:
		hit(0,-4.,(LIMIT+.4)*i,121,16,.45)
		hit((LIMIT+.4)*i,-4.,0,.45,16,121)
	flush()
	for pos in [Vector3(-13.3,1.22,-3.),Vector3(13.,1.05,8.5),Vector3(19.,1.32,-14.),Vector3(-21.,1.53,14.),Vector3(8.,1.2,23.),Vector3(-9.,1.49,-21.)]:
		if has_mill and pos.x==-21.:pos=Vector3(-18.,1.53,21.)
		if summer_house and pos.x>0.:
			if pos.z<0.:pos=Vector3(11.,1.32,-17.)
			elif pos.z<15.:pos=Vector3(13.3,1.05,-6.5)
			else:pos=Vector3(-9.,1.2,30.)
		mat=timber
		oak(pos.x,pos.z,pos.y,pos.x)
		var dy:=rise(pos.x,pos.z)
		groves.back().wood.position.y=dy
		groves.back().leaves.position.y=dy
		solids.get_child(-1).position.y+=dy
	mat=timber
	forest()
	return world

func land()->void:
	var coords:=PackedFloat32Array()
	for i in range(-300,-66,3):coords.append(i)
	for i in range(-66,67):coords.append(i)
	for i in range(69,301,3):coords.append(i)
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n:=coords.size()
	var heights:=PackedFloat32Array()
	for j in n:
		var z:=coords[j]
		for i in n:
			var x:=coords[i]
			var y:=rise(x,z)
			st.add_vertex(Vector3(x,y,z))
			if absf(x)<=62 and absf(z)<=62:heights.append(y)
			if i>0 and j>0:
				var v:=i+j*n
				for id in [v-n-1,v-n,v,v-n-1,v,v-1]:st.add_index(id)
	st.generate_normals()
	var terrain:=MeshInstance3D.new()
	terrain.mesh=st.commit()
	var soil:=ShaderMaterial.new()
	soil.shader=SOIL
	soil.set_shader_parameter("summer_house",summer_house)
	soil.set_shader_parameter("has_mill",has_mill)
	soil.set_shader_parameter("mill",Vector3(MILL.x,MILL.z,BLOCK))
	soil.set_shader_parameter("bend",BEND)
	terrain.material_override=soil
	terrain.name="Meadow"
	world.add_child(terrain)
	var body:=StaticBody3D.new()
	body.name="Ground"
	var col:=CollisionShape3D.new()
	col.name="Collision"
	var field:=HeightMapShape3D.new()
	field.map_width=125
	field.map_depth=125
	field.map_data=heights
	col.shape=field
	body.add_child(col)
	world.add_child(body)

func forest()->void:
	# Nearest firs have branches with stepped silhouettes. Share meshes on distant slopes.
	for family in 5:
		batch("Fir")
		var detail:=family<3
		var layers:=10 if detail else 7
		box(0,-.6,0,.46,9.7,.46,"4d3930")
		for i in layers:
			var t:=float(i)/layers
			var w:float=(1.-t)*3.05+.33
			var col:=Color(["23433a","2f5238","344732","193d34","2b4739"][family]).lerp(Color("7e9c50"),.42*t)
			var y:=1.77+8.22*t
			var a:=Basis(UP, .41*i if detail else .27)
			block(Vector3(0,y,0),Vector3(w,.83 if detail else 1.36,w*.76),col,a)
			if detail:
				for k in 5:
					var rot:=Basis(UP,TAU/5.*k+i*.8)
					block(rot.z*w*.435+UP*(y-.29),Vector3(w*.39,.52,w*.58),shade(col,rng.randf_range(.78,1.17)),rot)
		flush()
		var m:MeshInstance3D=group.get_child(0)
		var cloud:=MultiMesh.new()
		cloud.transform_format=MultiMesh.TRANSFORM_3D
		cloud.mesh=m.mesh
		m.free()
		var poses:Array[Transform3D]=[]
		for j in (230 if detail else 5300):
			var a:=rng.randf_range(0.,TAU)
			var r:=rng.randf_range(31.,86.) if detail else rng.randf_range(80.,240.)
			var x:=cos(a)*r
			var z:=sin(a)*r
			var y:=rise(x,z)
			if y>50. or (r<57. and track(x,z)<3.) or (r<64. and sin(4.*a+r*.012)>.12 or r<53. and z<0. and x> -19. and x<39.):continue
			if r<55. and z>0. and x<0.:continue
			var s:=rng.randf_range(.52,1.35)
			var b:=Basis(UP,a).scaled(Vector3(s*rng.randf_range(.7,1.),s,s))
			if has_mill and Vector2(x-MILL.x,z-MILL.z).length()<12.:continue
			if summer_house and x> -7. and x<59. and z> -23. and z<56.:continue
			poses.append(Transform3D(b,Vector3(x,y-.25 if detail else y-1.34,z)))
			if r<63.:hit(x,y-.39,z,.54*s,6.*s,.54*s)
		cloud.instance_count=poses.size()
		for j in poses.size():cloud.set_instance_transform(j,poses[j])
		var firs:=MultiMeshInstance3D.new()
		firs.multimesh=cloud
		firs.material_override=mat
		if not detail:firs.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		group.add_child(firs)

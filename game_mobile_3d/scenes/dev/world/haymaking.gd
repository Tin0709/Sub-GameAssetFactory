extends RefCounted
## Price is feeding the baler from west to east. Tate has already drawn the
## rolls into two loading runs, leaving a 7 m wagon aisle between them.
const PRICE=[
	[395,449,507],[427,469,530],[417,458,509],[403,477,532],[392,468,511],
	[429,455,533],[416,474,514],[404,463,536],[392,452,515],[429,471,538],
	[417,461,518],[405,479,540],[392,468,519]]
var rolls={}
var profile=[]
var straw:Material
var drum:Mesh
var solid:Shape3D

func survey(g):
	if g.map.mode!="World":return
	# Read the same CP09 twelve-sided roll, twine and cloth print as Holloway.
	# Only its three draw records and one collision shape survive this setup.
	var source=preload("../architecture/creek/farm_kit.gd").new()
	g.add_child(source)
	source.add_child(source.glass_above)
	source.add_child(source.solid)
	source.layer="machine"
	source.bale("hayfield",true)
	profile=source.batches.wheels.values().front()
	straw=ShaderMaterial.new()
	straw.shader=preload("rolled_straw.gdshader")
	straw.set_shader_parameter("fibre",g.mat.get_shader_parameter("fleck"))
	straw.set_shader_parameter("coil",rolled_end())
	drum=source.shape(5)
	solid=source.solid.get_child(0).shape
	source.free()
	for i in PRICE.size():
		for z in PRICE[i]:
			store(g.map,117.5+9*i,z+.5,PI*.5+.11*sin(z*1.35))
	for j in 2:
		for i in (8 if j==0 else 6):
			store(g.map,850.5+i*1.48,112.5+9*j+.07*cos(i),PI*.5+(i-3)*.008)

func rolled_end():
	var end=Image.create_empty(32,32,false,Image.FORMAT_R8)
	for j in 32:
		for i in 32:
			var v=Vector2(i-15.5,j-15.5)
			var r=v.length()
			var fleck=(hash(Vector2i(i,j))&255)/255.
			var course=fposmod(r/3.77+v.angle()/TAU+fleck*.125,1.)
			var mark=.43 if course<.21 else .81 if course<.49 else .64
			if r>14.75:mark=.39 if r<15.46 else .82
			if r<2.:mark=.19
			end.set_pixel(i,j,Color(mark+.26*(fleck-.5),0.,0.))
	end.generate_mipmaps()
	return ImageTexture.create_from_image(end)

# A raked swath has overlapping slumped shoulders, not upright grass blades.
static func windrow(material):
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sections=[Vector2(-.41,-.045),Vector2(-.21,.21),Vector2(.06,.274),
		Vector2(.23,.17),Vector2(.4,-.044)]
	var rings=[]
	for i in 4:
		var ring=[]
		for j in 5:
			var v=sections[j]
			var x=[-.534,-.235,.147,.534][i]
			var height=[.67,1.,.86,.62][i] if v.y>0. else 1.
			ring.append(Vector3(x,v.y*height,v.x*(.92+.14*sin(i*4.+j))+.038*cos(i*3.)))
		rings.append(ring)
	for i in 3:
		for j in 4:
			# Clockwise from above. Keep the same corner order in distant_row.
			for k in [0,1,2,2,1,3]:
				var side=j+k/2
				var v=rings[i+k%2][side]
				st.set_color(Color("e7bc63").srgb_to_linear()*(.64+1.97*maxf(0.,v.y)))
				st.set_normal(Vector3(0,2.45,side-2).normalized())
				st.set_uv(Vector2(.3125,0.))
				st.add_vertex(v)
	# Visible ends at changes in elevation. Avoid open triangles on the terrace.
	for sign in [-1,1]:
		var cap=[0,1,2,0,2,4,2,3,4]
		if sign>0:cap.reverse()
		for index in cap:
			var v=rings[0 if sign==-1 else 3][index]
			st.set_color(Color("bf9345").srgb_to_linear())
			st.set_normal(Vector3(sign,.43,0).normalized())
			st.set_uv(Vector2(.3125,0.))
			st.add_vertex(v)
		for i in 4:
			var point=Vector3(-.36+i*.24,.126,.23*sign)
			st.set_color(Color("ecc874" if i%2==0 else "cb9b52").srgb_to_linear())
			# A loose wisp rests on the sloped shoulder. Give both the same
			# light response instead of a bright tooth on every shadowed face.
			st.set_normal(Vector3(0,2.45,sign*1.37).normalized())
			var whisker=[Vector3(-.06,0.,0.),Vector3(.067,0.,0.),
				Vector3(.12-.05*(i%3),-.076+.034*cos(i*2.),sign*(.123+.039*sin(i*4.)))]
			if sign<0:whisker.reverse()
			for delta in whisker:
				st.add_vertex(point+delta)
	st.index()
	var data=st.commit_to_arrays()
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data,[],{.059:distant_row(data[Mesh.ARRAY_INDEX])})
	mesh.surface_set_material(0,material)
	return mesh

static func distant_row(triangles):
	# Keep both sealed ends but span the ridge in one interval.
	var far=PackedInt32Array()
	for i in 4:
		for k in [0,1,2,3,4,5]:
			var end_vertex=k in [1,4,5]
			far.append(triangles[6*i+k+(48 if end_vertex else 0)])
	for j in [72,93]:far.append_array(triangles.slice(j,j+9))
	return far

func store(map,x,z,angle):
	var y=map.ground(x,z)
	for u in range(-1,2):
		for v in range(-1,2):
			if map.kind(x+u,z+v)!=8 or map.ground(x+u,z+v)!=y:return
	var key=Vector2i(floori(x/50.)*50,floori(z/50.)*50)
	if not rolls.has(key):rolls[key]=[]
	rolls[key].append(Transform3D(Basis(Vector3.UP,angle),Vector3(x,y,z)))

func render(key,parent):
	if not rolls.has(key):return
	var mm=MultiMesh.new()
	mm.mesh=drum
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_colors=true
	mm.use_custom_data=true
	mm.instance_count=rolls[key].size()*(profile.size()/3)
	var index=0
	for tx in rolls[key]:
		for j in range(0,profile.size(),3):
			mm.set_instance_transform(index,tx*profile[j])
			mm.set_instance_color(index,profile[j+1])
			mm.set_instance_custom_data(index,profile[j+2])
			index+=1
	var node=MultiMeshInstance3D.new()
	node.name="RoundBales"
	node.multimesh=mm
	node.material_override=straw
	node.visibility_range_end=312.
	node.visibility_range_end_margin=20.
	parent.add_child(node)

func collision(key,parent):
	for tx in rolls.get(key,[]):
		var hit=CollisionShape3D.new()
		hit.shape=solid
		hit.transform=tx.translated_local(Vector3.UP*.658)
		parent.add_child(hit)

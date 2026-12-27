extends "../map_and_gameplay/grass.gd"
## Local study: use the existing project's private viewer in memory. Never
## serialize references, textures or meshes into the world or its cell cache.
const Pines=preload("../first_morning/forest.gd")
var forest=Pines.new()
var batches_by_tree={}
var last_eye=Vector2.INF
var pine_ok=false
var blades=false

func open(body):
	add_child(forest)
	var source=preload("../wilderness/windmill.gd").private_source().root
	if not FileAccess.file_exists(source.path_join("godot_lab/overworld_fidelity_v001/bundle.private.json")):return false
	var args=OS.get_cmdline_user_args()
	if "noherb" not in args:blades=grow(body)
	if "nopine" not in args:
		var loader=Pines.Grove.new()
		pine_ok=forest._read(source,loader) and forest.meshes.size()==5
		loader.free()
	if pine_ok:
		var atlas=forest.canopy.get_shader_parameter("atlas")
		forest.canopy.shader=preload("field_spruce.gdshader")
		forest.canopy.set_shader_parameter("atlas",atlas)
	print("Creek local viewer · ground ",blades," · spruce ",pine_ok)
	return blades or pine_ok

# Only the local viewer's tinted fans receive the terrain wash. Preserve
# the wind field, interaction data, textures and original flower shaders.
var blade_shadows=false
func link_ground(wash):
	var args=OS.get_cmdline_user_args()
	blade_shadows="blade_shadows" in args
	if "flat_blades" in args:return
	var variants={}
	for mat in _plants:
		if mat.get_shader_parameter("tinted_grass")!=true:continue
		var base=mat.shader
		if not variants.has(base):
			var src:String=base.code
			var marker="height_fraction=u;"
			var albedo="ALBEDO=color;"
			if not src.contains(marker) or not src.contains(albedo):continue
			var shade=Shader.new()
			src=src.replace("varying float height_fraction;", """uniform sampler2D creek_wash : filter_linear_mipmap,repeat_enable;
varying float creek_tone;
varying float height_fraction;""")
			src=src.replace(marker,marker+"""
	creek_tone=0.;
	if(!IN_SHADOW_PASS){
		vec2 field_xz=MODEL_MATRIX[3].xz;
		float cool=textureLod(creek_wash,field_xz*(.104/128.),0.).r-.5;
		float warm=textureLod(creek_wash,field_xz*(.55/128.),0.).r-.5;
		creek_tone=clamp(.92*cool+.64*warm,-.59,.59);
	}""")
			shade.code=src.replace(albedo,"""color*=vec3(.91,.977,1.02)+creek_tone*vec3(.52,.29,-.27);
	ALBEDO=color;""")
			variants[base]=shade
		var values={}
		for u in base.get_shader_uniform_list():
			var value=mat.get_shader_parameter(u.name)
			if value!=null:values[u.name]=value
		mat.shader=variants[base]
		for key in values:mat.set_shader_parameter(key,values[key])
		mat.set_shader_parameter("creek_wash",wash)

func sync_camera(_camera,pos,follow):
	if pine_ok:
		forest.canopy.set_shader_parameter("walker",pos)
		forest.canopy.set_shader_parameter("follow",follow)

func light_at(light):
	var hour=light.minutes/60.
	var day=smoothstep(5.25,7.6,hour)*(1.-smoothstep(16.85,20.4,hour))
	if pine_ok:
		var tint=Forest.canopy_tint(hour,.32*day)
		forest.canopy.set_shader_parameter("sky_gain",Vector3.ONE.lerp(tint,.74))
	if blades:
		var tip=Forest.grass_blade_gain(hour,.46*day)
		for plant in _plants:
			if plant.get_shader_parameter("tinted_grass")==true:
				plant.set_shader_parameter("grass_blade_gain",tip*Vector3(1.+.45*day,1.+.48*day,.91+.12*day))
				plant.set_shader_parameter("study_grass_root_palette",Vector2(0.,.34*day))

# Use the same number of stable transform buckets as the distant trees.
func track(batch,points,key,id):
	var species=posmod(hash(key)+id*3,5)
	batches_by_tree[batch]=[batch.multimesh,points,Vector2(key)+Vector2(25,25),species]
	batch.tree_exiting.connect(forget_stand.bind(batch),CONNECT_ONE_SHOT)

func forget_stand(batch):
	batches_by_tree.erase(batch)

func trees(eye,force):
	if not pine_ok or (not force and last_eye.distance_squared_to(eye)<36.):return
	last_eye=eye
	for batch in batches_by_tree:
		var entry=batches_by_tree[batch]
		var distance=eye.distance_squared_to(entry[2])
		if batch.material_override:
			if distance>79.*79.:
				batch.multimesh=entry[0]
				batch.material_override=null
			continue
		if distance>67.*67.:continue
		var idx=entry[3]
		var mesh=forest.meshes[idx]
		var shift=forest.offsets[idx]
		var bounds=shift*mesh.get_aabb()
		var size=12.1/bounds.size.y
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_custom_data=true
		mm.mesh=mesh
		mm.instance_count=entry[1].size()
		for i in mm.instance_count:
			var point=entry[1][i]
			var root=point.origin
			var basis=point.basis.scaled(Vector3.ONE*size)
			mm.set_instance_transform(i,Transform3D(basis,root)*shift)
			mm.set_instance_custom_data(i,Color(root.x,root.y,root.z,basis.y.length()*bounds.size.y))
		batch.multimesh=mm
		batch.material_override=forest.canopy

# Preserve the CP12 root sites and RNG stream. Flowers form colonies across
# cell edges. Native fans use their asymmetric ground pivots.
func tuft(groups:Dictionary,k:int,p:Vector3,s:float,yaw:float,rim:bool):
	var bits=hash(Vector2i(floori(p.x),floori(p.z)))
	var kind=3+posmod(bits,6)
	var scale=clampf(s,.75,1.14)
	if k==1:
		if fern_index>=0 and bits%13==0:kind=fern_index
		elif (bits&15)<5:kind=(bits>>8)&1
		scale*=.81
	elif k==4:scale*=.81
	elif k==14:scale*=.97
	var extent:Vector3=_bounds[kind].size
	var width:=maxf(extent.x,extent.z)*.96
	var h:float=extent.y*scale
	var phase:=float((bits>>12)&255)*.02454
	var spread=.97
	if rim:
		# Only slopes encoded with a neighbouring terrace need a narrower
		# footprint. Keep the card roots inside this block even at 45 degrees.
		p.x=floor(p.x)+.5+(p.x-floor(p.x)-.5)*.22
		p.z=floor(p.z)+.5+(p.z-floor(p.z)-.5)*.22
		spread=.73
		width*=.74
	var root=p-Vector3.UP*(.034 if rim else .012)
	if not groups.has(kind):groups[kind]=PackedFloat32Array()
	if kind>=3 and kind<=8:
		# Fan pivots are already at soil height. Upload the rigid transform
		# directly in MultiMesh row order, without two basis multiplies per tuft.
		var c=cos(yaw)*spread
		var d=sin(yaw)*spread
		groups[kind].append_array(PackedFloat32Array([c,0.,d,root.x,0.,scale,0.,root.y,-d,0.,c,root.z,phase,0.,0.,1.]))
	else:
		_layout._add_patch(groups[kind],_bounds[kind],root,yaw,Vector2(width,h),phase,0.)
	if k in [4,0,2,14]:
		var wave=belt.get_noise_2d(p.x,p.z)
		if wave>.13 and (bits&255)<smoothstep(.13,.38,wave)*189.:
			var tone=drift.get_noise_2d(p.x,p.z)+float((bits>>9)&31)*.007-.11
			var bloom=FIRST_FLOWER+(1 if tone<-.12 else 2 if tone>.25 else 3 if tone>.08 else 0)
			var b=_bounds[bloom]
			h=(.72 if bloom<FIRST_FLOWER+2 else .59)*scale
			if not groups.has(bloom):groups[bloom]=PackedFloat32Array()
			_layout._add_patch(groups[bloom],b,p,yaw,Vector2(h*maxf(b.size.x,b.size.z)/b.size.y,h),phase,0.)

func attach_cover(cell,buf):
	for kind in buf:
		var node=_batch(_meshes[kind],buf[kind],blade_shadows and kind<FIRST_FLOWER)
		node.visibility_range_end=95.
		node.visibility_range_end_margin=10.
		cell.add_child(node)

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
		forest.canopy.shader=preload("../map_and_gameplay/pine.gdshader")
		forest.canopy.set_shader_parameter("atlas",atlas)
		forest.canopy.set_shader_parameter("receive_mist",false)
		forest.canopy.set_shader_parameter("pine_atmosphere",Vector3(0.,.83,0.))
	print("Creek local viewer · ground ",blades," · spruce ",pine_ok)
	return blades or pine_ok

func sync_camera(camera,pos,follow):
	if pine_ok:
		forest.canopy.set_shader_parameter("focus",pos+Vector3.UP)
		forest.canopy.set_shader_parameter("view_ray",camera.global_basis.z if follow else Vector3.ZERO)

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
			if distance>108.*108.:
				batch.multimesh=entry[0]
				batch.material_override=null
			continue
		if distance>94.*94.:continue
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
func tuft(groups:Dictionary,k:int,p:Vector3,s:float,yaw:float):
	var bits=hash(Vector2i(floori(p.x),floori(p.z)))
	var kind=3+posmod(bits,6)
	var scale=clampf(s,.75,1.14)
	if k==1:
		if fern_index>=0 and bits%13==0:kind=fern_index
		elif (bits&15)<5:kind=(bits>>8)&1
		scale*=.84
	elif k==4:scale*=.84
	elif k==14:scale*=1.12
	var extent=_bounds[kind].size
	var width:=maxf(extent.x,extent.z)*.96
	var h:float=extent.y*scale
	var phase:=float((bits>>12)&255)*.02454
	var root=p-Vector3.UP*.012
	var pivot=_bounds[kind].get_center()
	if kind>=3 and kind<=8:root+=Basis(Vector3.UP,yaw)*Vector3(pivot.x,0.,pivot.z)
	if not groups.has(kind):groups[kind]=PackedFloat32Array()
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
		var node=_batch(_meshes[kind],buf[kind],false)
		node.visibility_range_end=95.
		node.visibility_range_end_margin=10.
		cell.add_child(node)

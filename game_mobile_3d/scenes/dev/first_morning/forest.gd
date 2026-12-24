extends Node3D
const Grove=preload("res://scripts/world_map_grove.gd")
const Valley=preload("valley.gd")
var count:=0
var meshes:Array[Mesh]=[]
var widths:Array[float]=[]
var offsets:Array[Transform3D]=[]
var canopy:=ShaderMaterial.new()

func _read(root:String,loader:Grove)->bool:
	var path:=root.path_join(Grove.SPRUCE_MANIFEST)
	if not OS.has_feature("editor") or not FileAccess.file_exists(path) or FileAccess.get_sha256(path)!=Grove.SPRUCE_MANIFEST_SHA:return false
	var manifest:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(path))
	var png:=loader._checked_source_path(root,manifest.atlas,"png")
	if png.is_empty():return false
	var atlas:=Image.load_from_file(png)
	atlas.generate_mipmaps()
	canopy.shader=preload("spruce.gdshader")
	canopy.set_shader_parameter("atlas",ImageTexture.create_from_image(atlas))
	for row:Dictionary in manifest.meshes:
		var asset:=loader._load_source_tree(loader._checked_source_path(root,row,"glb"))
		if not asset:return false
		var visual:MeshInstance3D=asset.find_children("*","MeshInstance3D",true,false)[0]
		var width:=float(row.trunk_width_m)
		var local:=visual.transform
		local.origin+=Vector3(width*.5,0.,width*.5)
		meshes.append(visual.mesh)
		widths.append(width)
		offsets.append(local)
		asset.free()
	return not meshes.is_empty()

func grow(land:Valley,root:String)->bool:
	var loader:=Grove.new()
	var ok:=_read(root,loader)
	loader.free()
	if not ok:return false
	var rng:=RandomNumberGenerator.new()
	rng.seed=1337
	var groups:={}
	var trunks:={}
	# Stratified sites with drifts of open forest and occasional meadow sentinels.
	for j in 96:
		for i in 96:
			var x:=Valley.START.x+i*8.+rng.randf_range(1.4,6.6)
			var z:=Valley.START.y+j*8.+rng.randf_range(1.4,6.6)
			var k:=land.offset(x,z)
			var meadow:=land.field[k+2]/255.
			var shade:=land.field[k+3]/255.
			if rng.randf()>lerpf(.59+.44*shade,.041,meadow):continue
			if Vector2(x,z).length()<9.5 or (z<2. and z> -198. and absf(x-land.trail(-z))<5.4):continue
			var size:=rng.randf_range(.66,1.08) if meadow<.5 else rng.randf_range(.49,.87)
			var id:=rng.randi_range(0,meshes.size()-1)
			_plant(land,groups,trunks,id,x,z,size,rng.randi()%4)
	for tree in [[-6.,-6.,.83],[10.,-1.,.57],[3.,-10.,.62],[-8.,4.,.72],[4.,9.,.8],[-3.,9.,.88]]:
		_plant(land,groups,trunks,0,tree[0],tree[1],tree[2],0)
	for key:Vector3i in groups:
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=meshes[key.z]
		mm.instance_count=groups[key].size()
		for i in mm.instance_count:mm.set_instance_transform(i,groups[key][i])
		var batch:=MultiMeshInstance3D.new()
		batch.multimesh=mm
		batch.material_override=canopy
		batch.visibility_range_end=154.
		batch.visibility_range_end_margin=8.
		add_child(batch)
	return true

func _plant(land:Valley,groups:Dictionary,trunks:Dictionary,id:int,x:float,z:float,size:float,turn:int)->void:
	var cell:=Vector2i(floori(x/48.),floori(z/48.))
	var key:=Vector3i(cell.x,cell.y,id)
	if not groups.has(key):groups[key]=[]
	var scale_m:=size*Valley.B
	var pos:=land.point(x,z)
	var width:=widths[id]*scale_m
	var tf:=Transform3D(Basis(Vector3.UP,turn*PI*.5).scaled(Vector3.ONE*scale_m),pos-Vector3.UP*.29)
	groups[key].append(tf*offsets[id])
	if not trunks.has(cell):
		var body:=StaticBody3D.new()
		add_child(body)
		trunks[cell]=body
	var trunk:=CollisionShape3D.new()
	var box:=BoxShape3D.new()
	box.size=Vector3(width,7.,width)
	trunk.shape=box
	trunk.position=pos+Vector3.UP*3.
	trunks[cell].add_child(trunk)
	count+=1

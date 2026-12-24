extends Node3D
const Grove=preload("res://scripts/world_map_grove.gd")
const Valley=preload("valley.gd")
var count:=0
var meshes:Array[Mesh]=[]
var widths:Array[float]=[]
var offsets:Array[Transform3D]=[]
var canopy:=ShaderMaterial.new()
var layered:=ShaderMaterial.new()
var crowns:Array[Mesh]=[]
var silhouettes:Array[Mesh]=[]
var observer:=Vector2.INF
var close_sites:={}
const CELL:=48.
var sites:={}
var batches:={}
var use_layers:=true
var shade_map:=PackedByteArray()

func set_layers(enabled:bool)->void:
	use_layers=enabled
	for key:Vector3i in batches:
		var batch:MultiMeshInstance3D=batches[key]
		var mm:=batch.multimesh
		mm.mesh=(crowns[key.z] if close_sites.has(key) else silhouettes[key.z]) if enabled else meshes[key.z]
		batch.material_override=layered if enabled else canopy
		for i in mm.instance_count:
			var tf:Transform3D=sites[key][i]
			mm.set_instance_transform(i,tf if enabled else tf*offsets[key.z])

func update_detail(at:Vector3)->void:
	var point:=Vector2(at.x,at.z)
	if observer.distance_squared_to(point)<36.:return
	observer=point
	# Distance to each batch's nearest cell edge. A separate release
	# distance avoids repeated mesh changes while walking along a boundary.
	var half_extent:=Vector2.ONE*(CELL*Valley.B*.5)
	for key:Vector3i in batches:
		var center:=Vector2(key.x,key.y)*CELL*Valley.B+half_extent
		var dist:=((center-point).abs()-half_extent).max(Vector2.ZERO).length_squared()
		var was_near:=close_sites.has(key)
		var near_cell:=dist<(66.*66. if was_near else 54.*54.)
		if was_near==near_cell:continue
		if near_cell:close_sites[key]=true
		else:close_sites.erase(key)
		if use_layers:
			batches[key].multimesh.mesh=crowns[key.z] if near_cell else silhouettes[key.z]

func lighting(param:StringName,value:Variant)->void:
	layered.set_shader_parameter(param,value)
	canopy.set_shader_parameter(param,value)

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
	var groups:=sites
	shade_map.resize(Valley.SIDE*Valley.SIDE)
	layered.shader=preload("boughs.gdshader")
	for id in meshes.size():
		crowns.append(preload("boughs.gd").new().grow(id,widths[id]))
		silhouettes.append(preload("boughs.gd").new().grow(id,widths[id],true))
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
			var turn:=rng.randi()%4
			# A sunlit break in the east bank of the first bend. Keep the
			# sequence for every other site independent of this small clearing.
			var gap:=Vector2((x-26.)/14.,(z+17.)/13.).length()
			if Vector2((x-42.)/13.,(z+23.)/11.).length()<1.:continue
			if gap<.81 or (gap<1.26 and x>18. and turn!=0):continue
			if gap<1.28:size*=.72
			_plant(land,groups,trunks,id,x,z,size,turn)
	for tree in [[22.,-9.8,.97],[-6.,-6.,.83],[10.,-1.,.51],[3.,-10.,.62],[-8.,4.,.72],[4.,9.,.8],[-3.,9.,.88]]:
		_plant(land,groups,trunks,0,tree[0],tree[1],tree[2],0)
	for key:Vector3i in groups:
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.instance_count=groups[key].size()
		var batch:=MultiMeshInstance3D.new()
		batch.multimesh=mm
		batches[key]=batch
		batch.visibility_range_end=154.
		batch.visibility_range_end_margin=8.
		add_child(batch)
	set_layers(true)
	var map:=Image.create_from_data(Valley.SIDE,Valley.SIDE,false,Image.FORMAT_R8,shade_map)
	land.surface.set_shader_parameter("tree_cover",ImageTexture.create_from_image(map))
	shade_map.clear()
	return true

func _plant(land:Valley,groups:Dictionary,trunks:Dictionary,id:int,x:float,z:float,size:float,turn:int)->void:
	var cell:=Vector2i(floori(x/CELL),floori(z/CELL))
	var key:=Vector3i(cell.x,cell.y,id)
	if not groups.has(key):groups[key]=[]
	var scale_m:=size*Valley.B
	var pos:=land.point(x,z)
	var width:=widths[id]*scale_m
	var tf:=Transform3D(Basis(Vector3.UP,turn*PI*.5).scaled(Vector3.ONE*scale_m),pos-Vector3.UP*.29)
	groups[key].append(tf)
	# Bake soft contact and canopy shelter once. No extra lights per tree.
	for j in range(-5,6):
		for i in range(-5,6):
			var d:=Vector2(floorf(x)+i+.5-x,floorf(z)+j+.5-z).length()/size
			if d>5.:continue
			var k:=Valley.offset(x+i,z+j)>>2
			var shade:=.57*(1.-smoothstep(.25,2.25,d))+.43*(1.-smoothstep(.6,5.,d))
			shade_map[k]=maxi(shade_map[k],roundi(255.*shade))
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

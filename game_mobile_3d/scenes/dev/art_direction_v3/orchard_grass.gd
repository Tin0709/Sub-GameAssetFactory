extends "res://scenes/dev/evergreen/evergreen_grass.gd"
## Local ForestA1 instancing. Reuse Evergreen's moving interaction field,
## without loading a Minecraft map or copying the private atlas into res://.
const MeadowPlants=preload("res://scenes/dev/actions_stuff_research/overworld_fidelity_v001/world_map_plants.gd")
var totals:=PackedInt32Array([0,0,0,0])
var _bounds:Array[AABB]=[]
var _batches:=[PackedFloat32Array(),PackedFloat32Array(),PackedFloat32Array(),PackedFloat32Array()]
var _random:=RandomNumberGenerator.new()
var _layout:=Planting.new()

# Let a scene register its own plants before binding the common wind and spring field.
func _plant_local_species(_bundle:Bundle)->void:
	pass

func grow(actor:CharacterBody3D, patches:Array[Vector3]) -> bool:
	var source:=Bundle.new()
	var path:=Bundle.default_path()
	var root:=OS.get_environment("MD2_RESEARCH_ROOT")
	if not root.is_empty():path=root.path_join("godot_lab/overworld_fidelity_v001/bundle.private.json")
	if source.read(path).is_empty():
		push_warning(source.error)
		return false
	var grass:=Bundle.new()
	grass.root=source.root
	grass.data=source.data
	if Cover.load_into(grass).is_empty():return false
	for i in 3:
		var mesh:Mesh=grass.meshes.get(NAMES[i])
		if not mesh:return false
		_meshes.append(mesh)
		_bounds.append(mesh.get_aabb())
	# The same four-card tuft used in WorldMap, assembled in memory.
	var meadow_source:=MeadowPlants.new()
	meadow_source.bundle=source
	meadow_source.grass_splay=MeadowPlants.GRASS_SPLAY.new()
	meadow_source.grass_splay.setup(source)
	if meadow_source.grass_splay_active():
		meadow_source._build_native_patches()
		var fan:Mesh=source.meshes[meadow_source._patch_name(0)]
		var fan_mat:=fan.surface_get_material(0) as ShaderMaterial
		fan_mat.set_shader_parameter("splayed_rest_motion",true)
		grass.materials.append(fan_mat)
		_meshes.append(fan)
		_bounds.append(fan.get_aabb())
	meadow_source.free()
	_plant_local_species(grass)
	_actor=actor
	_plants=grass.materials
	_material=_plants[0]
	for mat in _plants:
		mat.set_shader_parameter("ground_atlas",source.textures[source.data.materials[GROUND].texture])
		mat.set_shader_parameter("ground_uv",source.grass_top_uv())
	_lighting.setup(self,grass)
	_lighting.apply(_plants,true,get_viewport().msaa_3d!=Viewport.MSAA_DISABLED,Forest)
	for mat in _plants:
		mat.set_shader_parameter("study_grass_root_palette",Vector2(0.,.43))
		mat.set_shader_parameter("grass_blade_gain",Vector3(1.37,1.96,1.23) if mat==_material else Vector3(1.19,1.33,1.05))
		mat.set_shader_parameter("study_grass_shadow_height",.82)
	var wind:=Wind.new()
	wind.setup(grass)
	wind.apply(_plants,true)
	_field=Field.new(34.,true)
	_field.reuse_previous_upload=true
	for mat in _plants:mat.set_shader_parameter("field_extent",_field.extent)
	_bind_field()
	_random.seed=36471
	for pt in patches:
		if pt.x>8. and pt.x<26. and pt.z>2.:
			# Only the deliberately planted asphalt cracks.
			_scatter(pt.x,pt.z,.24,false)
		else:
			_scatter(pt.x,pt.z,.47*pt.y,false)
	# Feather short blades into the lawn. Long shoots grow in drifts along
	# the split rail and around the wooded edge, away from foot traffic.
	for i in 8920:
		var x:=_random.randf_range(-40.,40.)
		var z:=_random.randf_range(-32.,20.)
		if not meadow(x,z):continue
		var drift:=.5+.23*sin(x*1.27+sin(z*1.8))+.18*cos(z*1.76+.8*sin(x))+.12*sin(x*.52+z*.68)
		var verge:=x< -9. and (absf(z+6.)<1.3 or z< -9. or x< -28.)
		if _random.randf()>drift*(1.3 if verge else .83):continue
		var size:=_random.randf_range(.16,.31)+.11*drift
		_scatter(x,z,size,verge and drift>.52 and _random.randf()<.32)
	for i in _meshes.size():
		var buf:PackedFloat32Array=_batches[i]
		totals[i]=buf.size()/16
		var batch:=_batch(_meshes[i],buf,true)
		batch.name=NAMES[i if i<3 else Flora.FAN].get_slice(" | ",1)
		add_child(batch)
	_batches.clear()
	print("V3_FOREST ",totals," lit=",_lighting.active)
	return true

func meadow(x:float,z:float) -> bool:
	if x> -7.55 and x<5.55 and z> -15.5 and z< -5.52:return false
	if x>7.9 and x<26.1 and z> -8.45 and z<14.34:return false
	if absf(x+1.)<1.37 and z> -6. and z<5.:return false
	if x> -21.87 and x<9. and absf(z-3.18-sin((x+21.)/37.*TAU+.47)*1.22)<1.37:return false
	if x< -21. and Vector2(x+22.74,z-3.17).length()<1.72:return false
	return true

func _scatter(x:float,z:float,h:float,tall:bool) -> void:
	var angle:=_random.randf_range(0.,TAU)
	var first:=_random.randi_range(0,1)
	var root:=Vector3(x,-.008,z)
	for j in (3 if h>.377 else 2):
		var kind:=(first+j)%2
		if _meshes.size()>3 and (j==0 or (not tall and angle<3.8)):kind=3
		var yaw:=angle+j*2.17
		var at:=root+Basis(Vector3.UP,yaw).x*h*.244
		var size:=Vector2(h*1.58,h*(1.12-.13*j))
		if kind==3:size=Vector2(h*2.07,h*(1.29-.18*j))
		_layout._add_patch(_batches[kind],_bounds[kind],at,yaw,size,_random.randf_range(0.,TAU),0. if kind==3 else .28)
	if tall:
		_layout._add_patch(_batches[2],_bounds[2],root,angle,Vector2(.81,h*2.6),angle,.14)

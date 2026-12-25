extends "res://scenes/dev/first_morning/understory.gd"
## Keep the WorldMap short / medium fan assemblies at their authored scale.
## The 16 m streaming tiles own whole root cells even across negative X/Z.
const FANS := 6
const BLOOMS := ["SM_TulipPink_A","SM_CornflowerBlue_A","SM_OxeyeDaisy_A","SM_Dandelion_A"]
const FIRST_FLOWER := 3+FANS
var belt := FastNoiseLite.new()
var drift := FastNoiseLite.new()
var grass_enabled := true

func set_grass_enabled(enabled:bool)->void:
	grass_enabled=enabled
	for tile:Node3D in live.values():
		for batch:MultiMeshInstance3D in tile.get_children():
			if _meshes.find(batch.multimesh.mesh)<FIRST_FLOWER:
				batch.visible=enabled

func grow(actor:CharacterBody3D)->bool:
	var bundle:=Bundle.new()
	var root:=preload("res://scenes/dev/wilderness/windmill.gd").private_source().root
	if bundle.read(root.path_join("godot_lab/overworld_fidelity_v001/bundle.private.json")).is_empty():
		return false
	var species:=Cover.load_into(bundle)
	if species.size()!=3:return false
	var carpet:=MeadowPlants.new()
	carpet.bundle=bundle
	carpet.grass_splay=MeadowPlants.GRASS_SPLAY.new()
	carpet.grass_splay.setup(bundle)
	carpet._build_native_patches()
	for i in FANS:species.append(carpet._patch_name(i))
	carpet.free()
	var flowers:=Plains.load_species(bundle,PackedStringArray(BLOOMS))
	for asset in BLOOMS:
		if not flowers.has(asset):return false
		species.append(flowers[asset])
	for asset in species:
		var mesh:Mesh=bundle.meshes[asset]
		_meshes.append(mesh)
		_bounds.append(mesh.get_aabb())
		_batches.append(PackedFloat32Array())
		var mat:=mesh.surface_get_material(0) as ShaderMaterial
		if not _plants.has(mat):_plants.append(mat)
	_actor=actor
	_material=_plants[0]
	_lighting.setup(self,bundle)
	_lighting.apply(_plants,true,get_viewport().msaa_3d!=Viewport.MSAA_DISABLED,Forest)
	var wind:=Wind.new()
	wind.setup(bundle)
	wind.apply(_plants,true)
	_field=Field.new(34.,true)
	_field.reuse_previous_upload=true
	for mat in _plants:
		mat.set_shader_parameter("ground_atlas",bundle.textures[bundle.data.materials[GROUND].texture])
		mat.set_shader_parameter("ground_uv",bundle.grass_top_uv())
		mat.set_shader_parameter("field_extent",_field.extent)
		mat.set_shader_parameter("cell_limited_motion",false)
		if mat.get_shader_parameter("tinted_grass")==true:
			mat.set_shader_parameter("splayed_rest_motion",mat.get_shader_parameter("native_grass_albedo")!=true)
			mat.set_shader_parameter("grass_blade_gain",Vector3(.86,1.,.94))
			mat.set_shader_parameter("study_grass_root_palette",Vector2(0.,Forest.source_grass_root_contact_ev))
			mat.set_shader_parameter("study_grass_ground_tone",Forest.grass_ground_tone)
			mat.set_shader_parameter("study_grass_sky_height",Forest.grass_sky_height)
			mat.set_shader_parameter("study_grass_shadow_height",.50)
			mat.set_shader_parameter("study_grass_shadow_footprint",1.-Forest.day_grass_shadow_footprint_reduction)
			mat.set_shader_parameter("study_grass_shadow_wind",1.-Forest.day_grass_shadow_wind_reduction)
			mat.set_shader_parameter("study_grass_sunlight_stability",Forest.day_grass_sunlight_stability)
	_bind_field()
	belt.seed=183
	belt.frequency=.074
	belt.fractal_octaves=2
	drift.seed=209
	drift.frequency=.127
	drift.fractal_octaves=2
	return true

func seed_cell(cell:Vector2i)->void:
	var node:=Node3D.new()
	add_child(node)
	live[cell]=node
	_random.seed=hash(cell)+2781
	for i in _batches.size():_batches[i]=PackedFloat32Array()
	var first:=Vector2i((Vector2(cell)*16./Valley.B-Vector2.ONE*.5).ceil())
	var last:=Vector2i((Vector2(cell+Vector2i.ONE)*16./Valley.B-Vector2.ONE*.5).ceil())
	for bz in range(first.y,last.y):
		for bx in range(first.x,last.x):
			var k:=Valley.offset(bx,bz)
			if land.field[k]>86 or land.field[k]<80 or land.field[k+1]>_random.randf_range(60.,144.):
				continue
			var p:=land.point(bx+.5,bz+.5)
			var wave:=belt.get_noise_2d(p.x,p.z)
			var detail:=drift.get_noise_2d(p.x,p.z)
			var angle:=_random.randf_range(0.,TAU)
			var phase:=_random.randf_range(0.,TAU)
			var kind:=3+_random.randi_range(0,FANS-1)
			var height:=.88+.12*wave+_random.randf_range(-.08,.06)
			var width:=1.04
			if _random.randf() < (.028 if wave>.08 else .007) and p.length()>3.:
				kind=mini(_random.randi_range(0,11)/5,2)
				width=.68
				height=.66 if kind==2 else .65
			p.x+=_random.randf_range(-.085,.085)
			p.z+=_random.randf_range(-.085,.085)
			p.y-=.012
			_layout._add_patch(_batches[kind],_bounds[kind],p,angle,Vector2(width*maxf(_bounds[kind].size.x,_bounds[kind].size.z),height*_bounds[kind].size.y),phase,0.)
			if land.field[k+1]>44 or p.y>0.:continue
			# Drifts span tile borders and mix at the edge of a colony.
			var glade:=1.-smoothstep(1.8,5.6,Vector2(p.x-3.,p.z+4.7).length())
			var bloom:=maxf(wave+.23*detail,glade*.55)
			if bloom>.125 and _random.randf()<smoothstep(.125,.39,bloom)*.89:
				var flower:=FIRST_FLOWER
				var tint:=detail*(1.-.72*glade)+_random.randf_range(-.22,.20)-.07*glade
				if tint<-.125:flower+=1
				elif tint>.42 and _random.randf()<.52:flower+=2
				elif tint>.32 and _random.randf()<.45:flower+=3
				var bounds:=_bounds[flower]
				var h:=_random.randf_range(.68,.84) if flower<FIRST_FLOWER+2 else _random.randf_range(.54,.70)
				_layout._add_patch(_batches[flower],bounds,p,angle,Vector2(h*maxf(bounds.size.x,bounds.size.z)/bounds.size.y,h),phase,0.)
	for i in _meshes.size():
		if not _batches[i].is_empty():
			var batch:=_batch(_meshes[i],_batches[i],i<3)
			batch.visible=grass_enabled or i>=FIRST_FLOWER
			node.add_child(batch)

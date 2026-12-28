extends "res://scenes/dev/first_morning/understory.gd"
## Keep the WorldMap short / medium fan assemblies at their authored scale.
## The 16 m streaming tiles own whole root cells even across negative X/Z.
const FANS := 6
const BLOOMS := ["SM_TulipPink_A","SM_CornflowerBlue_A","SM_OxeyeDaisy_A","SM_Dandelion_A"]
const FIRST_FLOWER := 3+FANS
var grass_light:=_lighting
var materials:Array[ShaderMaterial]=[]
var grass_lighting_enabled:=true
var grass_edge_sampling_enabled:=true
var grass_splay_enabled:=true
var recovered_wind_enabled:=true
var dense_grass_review:=true
var forest_cover_enabled:=true
var forest_cover_species:=[0,1,2]
var wind_enabled:=true
var interactions_enabled:=true:
	set(value):
		interactions_enabled=value
		reset()
		for mat in _plants:
			mat.set_shader_parameter("interaction_center",_origin if value else Vector2(10000.,10000.))
var gusts:=Wind.new()
var fern_index:=-1
var shrub_start:=-1
var shrubs_enabled:=true
var forest_fern_enabled:=true
var belt := FastNoiseLite.new()
var drift := FastNoiseLite.new()

# Optional extensions are appended after the fixed indices. They share
# the same verified bundle, wind, atlas and material setup as the base list.
func extra_blooms()->PackedStringArray:
	return PackedStringArray()

func extend_planting(_bundle, _species, _flowers):
	pass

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
	var flowers:=Plains.load_species(bundle,PackedStringArray(BLOOMS)+extra_blooms())
	for asset in BLOOMS:
		if not flowers.has(asset):return false
		species.append(flowers[asset])
	var fern:=Cover.load_forest_fern(bundle)
	if not fern.is_empty():
		fern_index=species.size()
		species.append(fern)
		var shrubs:=Plains.load_species(bundle,PackedStringArray(["SM_PlainsBush_02","SM_PlainsBush_03"]))
		if shrubs.size()==2:
			shrub_start=species.size()
			species.append(shrubs["SM_PlainsBush_02"])
			species.append(shrubs["SM_PlainsBush_03"])
	extend_planting(bundle,species,flowers)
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
	gusts.setup(bundle)
	gusts.apply(_plants,true)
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
			if land.field[k]>86 or land.field[k]<80:continue
			var trail:=int(land.field[k+1])
			var fringe:=trail>_random.randf_range(60.,144.)
			if trail>=183:continue
			var p:=land.point(bx+.5,bz+.5)
			if land.on_paving(Vector2(p.x,p.z)):continue
			var wave:=belt.get_noise_2d(p.x,p.z)
			var detail:=drift.get_noise_2d(p.x,p.z)
			# Use a separate stable seed along the verge. Keep the tread clear and
			# don't move existing flowers, ferns or shrubs as tiles stream in.
			if fringe:
				var seed_id:=hash(Vector2i(bx,bz))
				var amount:=1.-smoothstep(84.,183.,trail)
				if (seed_id&255)<255.*amount:
					var edge_kind:=3+posmod(seed_id>>8,FANS)
					var extent:=_bounds[edge_kind].size
					var yaw:=TAU*float((seed_id>>16)&255)/256.
					var size:=Vector2(maxf(extent.x,extent.z)*(.61+.31*amount),extent.y*(.40+.49*amount))
					_layout._add_patch(_batches[edge_kind],_bounds[edge_kind],p,yaw,size,2.*yaw,0.)
				continue
			var angle:=_random.randf_range(0.,TAU)
			var phase:=_random.randf_range(0.,TAU)
			var kind:=3+_random.randi_range(0,FANS-1)
			var height:=1.01+.055*wave+_random.randf_range(-.045,.035)
			var width:=1.
			if _random.randf() < (.028 if wave>.08 else .007) and p.length()>3.:
				kind=mini(_random.randi_range(0,11)/5,2)
				width=.96
				height=.76 if kind==2 else .97
			p.x+=_random.randf_range(-.085,.085)
			p.z+=_random.randf_range(-.085,.085)
			p.y-=.012
			# Preserve WorldMap's root pivot on asymmetrical native fans.
			var root:=p
			if kind>=3:
				var pivot:=_bounds[kind].get_center()
				root+=Basis(Vector3.UP,angle)*Vector3(pivot.x,0.,pivot.z)
			_layout._add_patch(_batches[kind],_bounds[kind],root,angle,Vector2(width*maxf(_bounds[kind].size.x,_bounds[kind].size.z),height*_bounds[kind].size.y),phase,0.)
			# Shorter tufts in sheltered pockets share a fan batch. Offset the
			# second root inside this block so it can't float across a step.
			if trail<42 and p.y<0. and detail+wave*.48>.16 and (hash(Vector2i(bx,bz))&3)==0:
				var under:=3+(kind+2)%FANS
				var extent:=_bounds[under].size
				var side:=Vector3(cos(angle),0.,sin(angle))*.31
				var size:=Vector2(maxf(extent.x,extent.z)*.82,extent.y*.78)
				_layout._add_patch(_batches[under],_bounds[under],p+side,angle+1.43,size,phase+1.9,0.)
			if fern_index>=0 and detail<-.12 and wave<-.07 and posmod(hash(Vector2i(bx,bz)),10)==0:
				_layout._add_patch(_batches[fern_index],_bounds[fern_index],p,angle,Vector2(1.1,.93),phase,0.)
			if land.field[k+1]>44 or p.y>0.:continue
			# Short clusters stay off the trail. Leave line of fire and collision unchanged.
			if shrub_start>=0 and (not land.include_town or p.x<75.):
				var seed_id:=posmod(hash(Vector2i(bx,bz)),157)
				var glade_shrub:=Vector2i(bx,bz) in [Vector2i(-4,-5),Vector2i(4,-7),Vector2i(-9,-1),Vector2i(8,1)]
				if glade_shrub or (p.length()>11. and seed_id<2 and detail<.12):
					var shrub:=shrub_start+seed_id%2
					var bounds:=_bounds[shrub]
					var size:=Vector2(maxf(bounds.size.x,bounds.size.z),bounds.size.y)*Valley.B
					_layout._add_patch(_batches[shrub],bounds,p,(seed_id%4)*PI*.5,size,phase,0.)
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
			var plant:=_batch(_meshes[i],_batches[i],false)
			var mat:=_meshes[i].surface_get_material(0) as ShaderMaterial
			plant.set_meta("plant_shadow",mat.get_shader_parameter("tinted_grass")==true or mat.get_meta("plains_shrub",false))
			plant.set_meta("kind",i)
			node.add_child(plant)
	_configure_batches(node)

func activate_world_light(world:Node3D)->void:
	materials=_plants
	_lighting.world=world
	set_grass_lighting(true)

func set_grass_lighting(value:bool)->void:
	grass_lighting_enabled=value
	_lighting.apply(_plants,value,grass_edge_sampling_enabled and get_viewport().msaa_3d!=Viewport.MSAA_DISABLED)
	for node in live.values():_configure_batches(node)

func set_grass_edge_sampling(value:bool)->void:
	grass_edge_sampling_enabled=value
	set_grass_lighting(grass_lighting_enabled)

func set_grass_splay(value:bool)->void:
	grass_splay_enabled=value
	for mat in _plants:
		if mat.get_shader_parameter("tinted_grass"):
			mat.set_shader_parameter("splayed_rest_motion",value)

func set_recovered_wind(value:bool)->void:
	recovered_wind_enabled=value
	gusts.apply(_plants,value)

func _configure_batches(node:Node)->void:
	for plant in node.get_children():
		var kind:int=plant.get_meta("kind")
		var cast:bool=_lighting.active and plant.get_meta("plant_shadow")
		plant.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		plant.visible=forest_cover_enabled if kind<3 else (dense_grass_review or kind>=FIRST_FLOWER)
		if kind==fern_index:plant.visible=forest_fern_enabled
		if shrub_start>=0 and kind>=shrub_start:plant.visible=shrubs_enabled

func set_shrubs(value:bool)->void:
	shrubs_enabled=value
	for node in live.values():_configure_batches(node)

func set_dense_review(value:bool)->void:
	dense_grass_review=value
	for node in live.values():_configure_batches(node)

func set_forest_cover(value:bool)->void:
	forest_cover_enabled=value
	for node in live.values():_configure_batches(node)

func has_forest_ferns()->bool:return fern_index>=0

func set_forest_fern(value:bool)->void:
	forest_fern_enabled=value
	for node in live.values():_configure_batches(node)

func reset()->void:
	if _field:_field.reset()

func _physics_process(delta:float)->void:
	if interactions_enabled:super._physics_process(delta)
	elif wind_enabled:_clock+=delta

func _process(delta:float)->void:
	super._process(delta)
	if not _field:return
	if not wind_enabled or not interactions_enabled:
		for mat in _plants:
			if not wind_enabled:mat.set_shader_parameter("wind_time",0.)
			if not interactions_enabled:mat.set_shader_parameter("interaction_center",Vector2(10000.,10000.))
			else:mat.set_shader_parameter("interaction_center",_origin)
	if _lighting.world!=self:_lighting.sync()

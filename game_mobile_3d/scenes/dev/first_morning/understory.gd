extends "res://scenes/dev/evergreen/evergreen_grass.gd"
const MeadowPlants=preload("res://scenes/dev/actions_stuff_research/overworld_fidelity_v001/world_map_plants.gd")
const CELLS:=2
var live:Dictionary={}
var pending:Array[Vector2i]=[]
var center:=Vector2i(999,999)
var _bounds:Array[AABB]=[]
var _batches:Array[PackedFloat32Array]=[]
var _random:=RandomNumberGenerator.new()
var _layout:=Planting.new()
const Valley=preload("valley.gd")
var land:Valley

func grow(actor:CharacterBody3D)->bool:
	var source:=Bundle.new()
	var root:=preload("res://scenes/dev/wilderness/windmill.gd").private_source().root
	if source.read(root.path_join("godot_lab/overworld_fidelity_v001/bundle.private.json")).is_empty():return false
	var grass:=Bundle.new()
	grass.root=source.root
	grass.data=source.data
	if Cover.load_into(grass).is_empty():return false
	var meadow:=MeadowPlants.new()
	meadow.bundle=source
	meadow.grass_splay=MeadowPlants.GRASS_SPLAY.new()
	meadow.grass_splay.setup(source)
	if meadow.grass_splay_active():meadow._build_native_patches()
	meadow.free()
	Flora.load_into(grass,source)
	for i in NAMES.size():
		var mesh:Mesh=grass.meshes.get(NAMES[i])
		if not mesh and i<3:return false
		_meshes.append(mesh)
		_bounds.append(mesh.get_aabb() if mesh else AABB())
	_actor=actor
	_plants=grass.materials
	_material=_plants[0]
	_lighting.setup(self,grass)
	_lighting.apply(_plants,true,get_viewport().msaa_3d!=Viewport.MSAA_DISABLED,Forest)
	var wind:=Wind.new()
	wind.setup(grass)
	wind.apply(_plants,true)
	_field=Field.new(34.,true)
	_field.reuse_previous_upload=true
	for mat in _plants:
		mat.set_shader_parameter("ground_atlas",source.textures[source.data.materials[GROUND].texture])
		mat.set_shader_parameter("ground_uv",source.grass_top_uv())
		mat.set_shader_parameter("study_grass_root_palette",Vector2(0.,.52))
		mat.set_shader_parameter("grass_blade_gain",Vector3(1.21,1.56,1.18) if mat==_material else Vector3(1.12,1.27,1.06))
		mat.set_shader_parameter("field_extent",_field.extent)
	_bind_field()
	return true

func refresh(pos:Vector3,immediate:bool)->void:
	if not _field:return
	var at:=Vector2i(floori(pos.x/16.),floori(pos.z/16.))
	if at!=center:
		center=at
		for cell:Vector2i in live.keys():
			if maxi(absi(cell.x-at.x),absi(cell.y-at.y))>CELLS:
				live[cell].queue_free()
				live.erase(cell)
		pending.clear()
		for x in range(-CELLS,CELLS+1):
			for z in range(-CELLS,CELLS+1):
				var key:=center+Vector2i(x,z)
				if not live.has(key):pending.append(key)
		pending.sort_custom(func(a:Vector2i,b:Vector2i):return a.distance_squared_to(center)<b.distance_squared_to(center))
	for i in mini(9 if immediate else 1,pending.size()):
		seed_cell(pending.pop_front())

func seed_cell(cell:Vector2i)->void:
	var node:=Node3D.new()
	add_child(node)
	live[cell]=node
	_random.seed=hash(cell)+731
	_batches.clear()
	for i in _meshes.size():_batches.append(PackedFloat32Array())
	for j in 810:
		var x:=cell.x*16.+_random.randf()*16.
		var z:=cell.y*16.+_random.randf()*16.
		var bx:=x/Valley.B
		var bz:=z/Valley.B
		if not Valley.inside(bx,bz):continue
		var k:=Valley.offset(bx,bz)
		if land.field[k+1]>_random.randf_range(42.,134.):continue
		var sun:=land.field[k+2]/255.
		var density:=.55+.18*sun+.18*sin(x*.65+sin(z*1.31))+.24*cos(z*.93+.8*sin(x))
		if _random.randf()>density:continue
		var h:=_random.randf_range(.17,.31)+.16*density
		var p:=land.point(bx,bz)-Vector3.UP*.012
		var angle:=_random.randf_range(0.,TAU)
		var fan:=_meshes[Flora.FAN]!=null
		var kind:=Flora.FAN if fan and _random.randf()<.68 else _random.randi_range(0,1)
		_layout._add_patch(_batches[kind],_bounds[kind],p,angle,Vector2(h*2.15,h*1.29),angle,.08)
		var wave:=sin(.37*x+.7*sin(z*.4))+cos(z*.76+sin(x*.45))
		if _random.randf()<.17+.12*sun:
			_layout._add_patch(_batches[2],_bounds[2],p,angle,Vector2(.77,h*2.38),angle,.14)
		
		var species:=0
		if wave>1.14 and _random.randf()<.32+.39*sun:
			species=[3,4,5,6,10][posmod(floori((x+z)*.09),5)]
		elif sun<.4 and wave< -1.05 and _random.randf()<.36:species=11 if j%4 else 12
		if Vector2(x,z).length()<6.4 and j%3==1:species=4 if j%5 else 3
		if species and _meshes[species]:
			var s:=species
			var high:=h*(1.51 if s<12 else 2.18)
			var bounds:=_bounds[s]
			_layout._add_patch(_batches[s],bounds,p,angle,Vector2(high*maxf(bounds.size.x,bounds.size.z)/bounds.size.y,high),angle,.03)
	for i in _meshes.size():
		var buf:PackedFloat32Array=_batches[i]
		if not buf.is_empty():node.add_child(_batch(_meshes[i],buf,false))

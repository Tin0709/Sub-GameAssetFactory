extends "res://scenes/dev/greyford_v2/cover.gd"
const Valley=preload("valley.gd")
var land:Valley

func _plant_local_species(grass:Bundle)->void:
	# Keep the orchard's four-card grass fan. Resolve flower and fern cards
	# in their native palette without adding them to the parent scatterer.
	var source:=Bundle.new()
	if source.read(grass.root.path_join("godot_lab/overworld_fidelity_v001/bundle.private.json")).is_empty():return
	Flora.load_into(grass,source)
	for i in range(3,13):
		var mesh:Mesh=grass.meshes.get(NAMES[i])
		_meshes.append(mesh)
		_bounds.append(mesh.get_aabb() if mesh else AABB())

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
		var fan:=_meshes.size()==14
		var kind:=3 if fan and _random.randf()<.68 else _random.randi_range(0,1)
		_layout._add_patch(_batches[kind],_bounds[kind],p,angle,Vector2(h*2.15,h*1.29),angle,.08)
		var wave:=sin(.37*x+.7*sin(z*.4))+cos(z*.76+sin(x*.45))
		if _random.randf()<.17+.12*sun:
			_layout._add_patch(_batches[2],_bounds[2],p,angle,Vector2(.77,h*2.38),angle,.14)
		if not fan:continue
		var species:=0
		if wave>1.14 and _random.randf()<.32+.39*sun:
			species=[3,4,5,6,10][posmod(floori((x+z)*.09),5)]
		elif sun<.4 and wave< -1.05 and _random.randf()<.36:species=11 if j%4 else 12
		if Vector2(x,z).length()<6.4 and j%3==1:species=4 if j%5 else 3
		if species and _meshes[species+1]:
			var s:=species+1
			var high:=h*(1.51 if s<12 else 2.18)
			var bounds:=_bounds[s]
			_layout._add_patch(_batches[s],bounds,p,angle,Vector2(high*maxf(bounds.size.x,bounds.size.z)/bounds.size.y,high),angle,.03)
	for i in _meshes.size():
		var buf:PackedFloat32Array=_batches[i]
		if not buf.is_empty():node.add_child(_batch(_meshes[i],buf,false))

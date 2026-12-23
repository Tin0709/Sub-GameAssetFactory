extends "res://scenes/dev/art_direction_v3/orchard_grass.gd"
## Stream local ground cover. Stable seed per 16 m square, one spring field.
const CELLS:=2
var live:Dictionary={}
var pending:Array[Vector2i]=[]
var center:=Vector2i(999,999)
var town

func meadow(_x:float,_z:float) -> bool:
	return false

func refresh(pos:Vector3,immediate:bool) -> void:
	if not _field:return
	var at:=Vector2i(floori(pos.x/16),floori(pos.z/16))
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
	for i in (pending.size() if immediate else mini(1,pending.size())):
		seed_cell(pending.pop_front())

func seed_cell(cell:Vector2i) -> void:
	var node:=Node3D.new()
	add_child(node)
	live[cell]=node
	_random.seed=hash(cell)
	_batches.clear()
	for i in _meshes.size():_batches.append(PackedFloat32Array())
	for j in 592:
		var x:=cell.x*16.+_random.randf()*16.
		var z:=cell.y*16.+_random.randf()*16.
		if not town.vacant(Vector2(x,z),.16):continue
		var density:=.52+.27*sin(x*.68+sin(z*1.6))+.24*cos(z*.94+.8*sin(x))
		if _random.randf()>density:continue
		var h:=_random.randf_range(.18,.34)+.16*density
		_scatter(x,z,h,density>.71 and _random.randf()<.23)
	for i in _meshes.size():
		var buf:PackedFloat32Array=_batches[i]
		if buf.is_empty():continue
		for j in range(7,buf.size(),16):
			buf[j]+=town.rise(buf[j-4],buf[j+4])
		node.add_child(_batch(_meshes[i],buf,true))

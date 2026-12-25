extends "res://scenes/dev/first_morning/understory.gd"
## Use the original Forest cover meshes at two blade heights. Keep the
## Evergreen wind and interaction field, streaming only nearby 16 m cells.
func seed_cell(cell:Vector2i)->void:
	var node:=Node3D.new()
	add_child(node)
	live[cell]=node
	_random.seed=hash(cell)+2781
	_batches.clear()
	for i in 4:
		_batches.append(PackedFloat32Array())
	for i in 940:
		var x:=cell.x*16.+_random.randf()*16.
		var z:=cell.y*16.+_random.randf()*16.
		var bx:=x/Valley.B
		var bz:=z/Valley.B
		var k:=Valley.offset(bx,bz)
		if land.field[k]>86 or land.field[k]<80 or land.field[k+1]>_random.randf_range(20.,134.):
			continue
		var wave:=.5+.21*sin(.84*x+.85*sin(z*1.25))+.24*cos(.73*z+.62*sin(.45*x))
		if _random.randf()>.47+.64*wave:
			continue
		var kind:=_random.randi_range(0,1)
		var h:=_random.randf_range(.2,.33)+.12*wave
		if _meshes[Flora.FAN] and _random.randf()<.7:
			kind=3
		if wave>.54 and _random.randf()<.34 and x*x+z*z>36.:
			kind=2
			h*=1.48
		var p:=land.point(bx,bz)-Vector3.UP*.012
		var angle:=_random.randf_range(0.,TAU)
		_layout._add_patch(_batches[kind],_bounds[kind],p,angle,Vector2(h*(1.65 if kind==3 else 1.12),h*1.42),angle,.1)
	for i in 4:
		if not _batches[i].is_empty():
			node.add_child(_batch(_meshes[Flora.FAN if i==3 else i],_batches[i],i==2))

extends RefCounted
## The flooded pit and the north fork. Retain the collision-bearing
## outcrops. Only dry, loose grit and cobbles use alternate batches.
const PAINT := &"cp16_quarry"
const PIT := Rect2(302.,-425.,298.,240.)
const FORK := Rect2(-211.,-450.,85.,86.)
const GRIT := 15
const CHIP := 12
var _terrain
var _materials: Array[ShaderMaterial] = []
var _original := {}
var _scree := true
var _strength := 1.
var _field := FastNoiseLite.new()
var _pages := {}
var _ledges

func bind(w) -> void:
	clear()
	if not w.compact or w.mode!="World" or "--cp16-old-quarry" in w.args:return
	_terrain=w.valley
	_scree="--cp16-no-scree" not in w.args
	_strength=.68 if "--cp16-soft-quarry" in w.args else 1.
	for mat in [_terrain.mat,_terrain.park]:
		if mat is ShaderMaterial and mat.shader and mat.shader.code.contains("#define REFINED_SOIL") and mat not in _materials:
			_materials.append(mat)
	_field.seed=1827
	_field.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_field.frequency=.234
	_field.fractal_type=FastNoiseLite.FRACTAL_NONE
	if _scree and "--cp16-no-ledges" not in w.args:
		_ledges=preload("quarry_ledges.gd").new()
		_ledges.setup(_terrain,w.args)

func set_bedding(enabled:bool,rooted:bool=false) -> void:
	if _ledges:_ledges.set_bedding(enabled,rooted)

func set_enabled(on:bool) -> void:
	if not _terrain or on==(not _original.is_empty()):return
	if on:
		for mat in _materials:
			_original[mat]=mat.get_shader_parameter(PAINT)
			mat.set_shader_parameter(PAINT,_strength)
		return
	for mat in _original:
		mat.set_shader_parameter(PAINT,_original[mat])
	_original.clear()
	if _ledges:_ledges.clear()
	for page in _pages.values():
		for pair in page[2]:
			if is_instance_valid(pair[0]) and pair[0].multimesh==pair[2]:
				pair[0].multimesh=pair[1]
	_pages.clear()

func frame(w) -> void:
	if _original.is_empty() or not _scree:return
	for key in _pages.keys():
		if not is_instance_valid(_pages[key][0]):_pages.erase(key)
	for key in _terrain.near:
		if _pages.has(key) and _pages[key][1]==null:continue
		var area:=Rect2(Vector2(key),Vector2(50.,50.))
		if not PIT.intersects(area) and not FORK.intersects(area):continue
		var node=_terrain.near[key]
		if _terrain.pending.has(key):
			# Borrow the original transforms only until the streamer has
			# filled the page. A preloaded page can predate this switch.
			if not _pages.has(key):_pages[key]=[node,_terrain.pending[key][0],[]]
			continue
		var page:Array=_pages.get(key,[node,{},[]])
		if page[1]==null:continue
		_install(node,page[1],page[2])
		page[1]=null
		_pages[key]=page
	if _ledges:_ledges.frame(w)

func _install(tile,props:Dictionary,out:Array) -> void:
	for node in tile.get_children():
		if not node is MultiMeshInstance3D or not node.multimesh:continue
		var source:MultiMesh=node.multimesh
		var kind:int=_terrain.flora.herbs.find(source.mesh)
		if kind not in [GRIT,CHIP]:continue
		var rows:Array=props.get(kind,[])
		var buffer:Array[Transform3D]=[]
		var changed:=false
		for i in source.instance_count:
			var tr:Transform3D=rows[i] if rows.size()==source.instance_count else source.get_instance_transform(i)
			var pos:=Vector2(tr.origin.x,tr.origin.z)
			if PIT.has_point(pos) or FORK.has_point(pos):
				var index:int=_terrain.index(pos.x,pos.y)
				if _terrain.land[3*index] in [5,15] and is_nan(_terrain.deck[index]):
					_settle(buffer,kind,pos,index)
					changed=true
					continue
			buffer.append(tr)
		if not changed:continue
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=source.mesh
		mm.instance_count=buffer.size()
		for i in buffer.size():mm.set_instance_transform(i,buffer[i])
		out.append([node,source,mm])
		node.multimesh=mm

func _settle(rows:Array[Transform3D],kind:int,pos:Vector2,index:int) -> void:
	# Leave broad bare intervals. A higher neighbour collects a short
	# tongue of fragments at its foot. Never cross the supporting cell.
	var p:=pos.floor()+Vector2(.5,.5)
	var level:float=_terrain.top[index]
	var side:=Vector2.ZERO
	for dir in [Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT,Vector2.UP]:
		if _terrain.ground(p.x+dir.x,p.y+dir.y)>level+.31:
			side=dir
			break
	var group:=_field.get_noise_2d(p.x,p.y)
	var toe:=side!=Vector2.ZERO
	var bed:=.13 if _terrain.land[3*index]==5 else .03
	var dice:=posmod(hash(Vector2i(p.floor())),65536)
	var force:=group+(.16 if toe else 0.)+.13*(float(dice&255)/255.-.5)
	if force<bed:return
	var small:=kind==GRIT
	var scale:=.59+.37*float((dice>>8)&63)/63.
	var yaw:=float(dice>>14)*PI*.5
	var rotation:=Basis(Vector3.UP,yaw)
	var base:=p+side*(.23 if small else .10)
	var at:=Vector3(base.x,level,base.y)
	rows.append(Transform3D(rotation.scaled_local(Vector3(scale,.81*scale,scale)),at))
	if small and force>.34:
		var tangent:=Vector2(-side.y,side.x) if toe else Vector2(1.,0.)
		var second:=p+tangent*(.31 if dice&16 else -.31)-side*.12
		var other:=Vector3(second.x,level,second.y)
		rows.append(Transform3D(rotation.scaled_local(Vector3(.54,.43,.56)),other))

func clear() -> void:
	set_enabled(false)
	_ledges=null
	_materials.clear()
	_terrain=null

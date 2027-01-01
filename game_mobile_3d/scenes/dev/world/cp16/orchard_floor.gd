extends RefCounted
## Root collars sit on the surveyed half-metre centres. Leaves, grass
## tufts and windfalls use their own cells on a terraced orchard floor.
const LOAM := ["65532f","735e39","6e6334","63592f","776b36","60552e","657033"]
const LEAVES := ["b19d43","8a9338","b29043","728234","ac8134"]
var land
var _collar: Mesh
var _fruit: Mesh

func build(terrain) -> void:
	land = terrain
	_collar = _ground()
	_fruit = _fallen()

func beds(roots: Array) -> Array:
	var collars := []
	var herbs := []
	var drops := []
	var rng := RandomNumberGenerator.new()
	for r: Vector3 in roots:
		rng.seed = hash(Vector2i(floori(r.x),floori(r.z)))
		var field: int = land.plot_index[land.index(r.x,r.z)]
		var parcel: String = land.layout.fieldsOrder[field-1]
		var pear: bool = land.layout.plots[parcel].crop=="pear"
		var turn := rng.randi_range(0,3)
		var reach := rng.randf_range(.85,1.05)
		var soil := Color(.84,.92,.76) if pear else Color.WHITE
		collars.append([_pose(r,turn,reach,1.),soil*rng.randf_range(.81,1.07)])
		# One or two loose outward sprays, always inside the planted row.
		# The centre of every trolley aisle stays open.
		var direction := rng.randf_range(0.,TAU)
		var amount := rng.randi_range(2,6)
		for i in amount:
			var angle := direction+rng.randf_range(-.55,.55)+(PI if i%3==2 else 0.)
			var p := Vector2(r.x,r.z)+Vector2.from_angle(angle)*rng.randf_range(.55,1.66)
			var at := _bed(p,field)
			if not at.is_finite(): continue
			var span := rng.randf_range(.35,.66)
			var h := rng.randf_range(.32,.59)
			var tint := Color(.87,.98,.74) if i%2==1 else Color(1.30,1.04,.81)
			herbs.append([_pose(at,rng.randi_range(0,3),span,h),tint])
		if rng.randf()<.62:
			var handful := 2 if rng.randf()<.23 else 1
			for i in handful:
				var reach_m := rng.randf_range(.88,1.5)
				var p := Vector2(r.x,r.z)+Vector2.from_angle(direction+1.04+i*.43)*reach_m
				var at := _bed(p,field)
				if not at.is_finite(): continue
				var hue := Color(1.03,2.3,1.42) if pear else Color.WHITE
				drops.append([_pose(at,(turn+i)%4,.91,1.13 if pear else .92),hue])
	return [_batch(_collar,collars),_batch(land.flora.herbs[4],herbs),_batch(_fruit,drops)]

func _bed(point: Vector2, field: int) -> Vector3:
	var cell := point.floor()
	var p := cell+(point-cell).clamp(Vector2(.26,.26),Vector2(.74,.74))
	var index: int = land.index(p.x,p.y)
	if land.plot_index[index]!=field or land.kind(p.x,p.y)!=16: return Vector3.INF
	return Vector3(p.x,land.top[index],p.y)

func _pose(p: Vector3,turn: int,span: float,h: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP,turn*PI*.5).scaled_local(Vector3(span,h,span)),p)

func _batch(mesh: Mesh, rows: Array) -> MultiMesh:
	if rows.is_empty(): return null
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.use_colors = true
	mm.instance_count = rows.size()
	for i in rows.size():
		mm.set_instance_transform(i,rows[i][0])
		mm.set_instance_color(i,rows[i][1])
	return mm

func _begin() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(land.flora.mat)
	st.set_uv(Vector2(.3125,0.))
	return st

func _mark(st: SurfaceTool, x: int,z: int,w: int,d: int,y: float,ink: Color) -> void:
	st.set_color(ink.srgb_to_linear())
	st.set_normal(Vector3.UP)
	for v in [Vector2i.ZERO,Vector2i.RIGHT,Vector2i.ONE,Vector2i.ONE,Vector2i.DOWN,Vector2i.ZERO]:
		st.add_vertex(Vector3((x+v.x*w)*.0625,y,(z+v.y*d)*.0625))

func _ground() -> ArrayMesh:
	var st := _begin()
	for i in 7:
		var start: int = [-3,-6,-5,-7,-6,-6,-2][i]
		var end: int = [3,5,7,6,7,4,3][i]
		_mark(st,start,2*i-7,end-start,2,.009,Color(LOAM[i]))
	for i in 5:
		var p: Vector2i = [Vector2i(-6,4),Vector2i(5,1),Vector2i(2,-6),Vector2i(-5,-3),Vector2i(3,4)][i]
		_mark(st,p.x,p.y,2,1,.016,Color(LEAVES[i]))
	st.index()
	return st.commit()

func _fallen() -> ArrayMesh:
	var st := _begin()
	_mark(st,-2,-1,4,2,.008,Color("505127"))
	_mark(st,-1,-2,2,4,.008,Color("505127"))
	var box := BoxMesh.new().get_mesh_arrays()
	for i in box[Mesh.ARRAY_INDEX]:
		var n: Vector3 = box[Mesh.ARRAY_NORMAL][i]
		var p: Vector3 = box[Mesh.ARRAY_VERTEX][i]
		st.set_normal(n)
		st.set_color(Color("bf4220").srgb_to_linear()*(.92+.27*n.y))
		st.add_vertex(p*Vector3(.17,.152,.17)+Vector3.UP*.076)
	_mark(st,0,-1,2,1,.153,Color("748139"))
	st.index()
	return st.commit()

extends Node3D

const Layout = preload("res://scenes/maps/the_creek/creek_layout.gd")
const Terrain = preload("res://scenes/maps/the_creek/creek_terrain.gd")
const TREE_SPACING := 4.4
const TREE_CELL := 18.

var tree_count := 0
var _world: Node3D
var _terrain: Terrain
var _lamp_data: Array[Dictionary] = []
var _hour := 12.


func build(world: Node3D) -> void:
	_world = world
	_terrain = world.terrain
	_water()
	_road_paint()
	_places()
	_access_ramps()
	_plant_oaks()


func _places() -> void:
	for item: Array in Layout.PROPS:
		place("kit", item[1], item[0], Vector2(item[2],item[3]), float(item[4]))
	for x in range(-63,-47,3):
		for z in range(-45,-34,3):
			place("kit", "headstone_a" if (x + z) % 2 == 0 else "headstone_b",
				"ChurchHill", Vector2(x,z), 0.)
	for x in [-78.,-61.,-46.,-26.,-9.,11.,24.,43.,62.,81.]:
		var point := Vector2(x,-8.55)
		var pole := place("kit","lamppost","Town",point,0.)
		if pole != null:
			var light := OmniLight3D.new()
			light.position = Vector3(.08,2.69,0.)
			light.light_color = Color("ffc47c")
			light.light_energy = .0
			light.omni_range = 6.8
			light.shadow_enabled = false
			light.visible = false
			pole.add_child(light)
			_lamp_data.append({"light":light, "point":point})
	for row: Array in [
		["Farms","farm_tractor",25.,24.,-34.], ["Farms","farm_well",48.,30.,0.],
		["Farms","farm_water_tower",-36.,19.,0.], ["Farms","pasture_shelter",62.,13.,0.],
		["Neighborhood","house_garage",59.,-19.,0.],
	]:
		place("buildings", row[1], row[0], Vector2(row[2], row[3]), row[4])
	_fence("Neighborhood", [Vector2(-49,-30), Vector2(-49,-38), Vector2(-4,-38), Vector2(-4,-30)])
	_fence("Neighborhood", [Vector2(48,-11), Vector2(46,-11), Vector2(46,-24),
		Vector2(62,-24), Vector2(62,-11), Vector2(58,-11)])
	_fence("Neighborhood", [Vector2(72,-11), Vector2(67,-11), Vector2(67,-24),
		Vector2(85,-24), Vector2(85,-11), Vector2(81,-11)])
	_fence("ChurchHill", [Vector2(-65,-35), Vector2(-48,-35), Vector2(-48,-47), Vector2(-64,-47)])
	_fence("Farms", [Vector2(-32,16), Vector2(-32,25), Vector2(-27,28), Vector2(-8,26),
		Vector2(-5,22), Vector2(-7,15), Vector2(-17,15)])
	_fence("Farms", [Vector2(46,17),Vector2(43,14),Vector2(49,9),Vector2(65,9),
		Vector2(72,13),Vector2(71,18),Vector2(66,20),Vector2(52,18)])
	_fence("Farms", [Vector2(11,34), Vector2(6,39), Vector2(7,51), Vector2(57,51),
		Vector2(62,34), Vector2(45,34)])


func _access_ramps() -> void:
	# Low sloped collision follows the visible thresholds and treads. This keeps
	# the existing character controller and the approved stepped silhouettes.
	_ramp("Town", -69.445, 1.07, -12.38, -.01, -12.77, .054, -13.05)
	_ramp("Town", -17.84, 2.15, -9.31, -.01, -10.42, .490, -10.92)
	_ramp("ChurchHill", -69.52, 2.83, -23.85, -.01, -33.0, 4.515)
	_ramp("ChurchHill", -68.58, 1.84, -34.79, 4.49, -35.75, 4.895, -36.44)
	_ramp("Farms", 10.887, 1.05, 26.30, -.01, 25.53, .218, 25.15)
	_ramp("Farms", 30.955, 2.54, 24.04, -.01, 23.34, .113)
	_ramp("Farms", 55.965, 1.78, 28.22, -.01, 27.58, .146)
	_ramp("Farms", -24.995, .88, 25.3, -.01, 24.37, .176)


func _ramp(district: String, x: float, width: float, low_z: float, low: float,
		high_z: float, high: float, landing_z := INF) -> void:
	var a := Vector3(x-width*.5,low,low_z)
	var b := Vector3(x+width*.5,low,low_z)
	var c := Vector3(x+width*.5,high,high_z)
	var d := Vector3(x-width*.5,high,high_z)
	var shape := ConcavePolygonShape3D.new()
	var faces := PackedVector3Array([a,c,b,a,d,c])
	if is_finite(landing_z):
		var e := Vector3(c.x,high,landing_z)
		var f := Vector3(d.x,high,landing_z)
		faces.append_array(PackedVector3Array([d,e,c,d,f,e]))
	shape.set_faces(faces)
	shape.backface_collision = true
	var hitbox := CollisionShape3D.new()
	hitbox.shape = shape
	var body := StaticBody3D.new()
	body.name = "WalkableThreshold"
	body.collision_mask = 0
	body.add_child(hitbox)
	_world.district(district).add_child(body)


func place(folder: String, id: String, district: String, p: Vector2, yaw: float) -> Node3D:
	var model: Node3D = _world.sources.model(folder,id)
	if model == null:
		return null
	var y := _terrain.height_at(p.x,p.y)
	if id == "footbridge":
		var left := _terrain.height_at(p.x,p.y - 2.7)
		var right := _terrain.height_at(p.x,p.y + 2.7)
		y = minf(left,right) - .16
	if not is_finite(y):
		model.free()
		return null
	model.position = Vector3(p.x,y,p.y)
	model.rotation_degrees.y = yaw
	_world.district(district).add_child(model)
	if id in ["footbridge", "slide", "picnic", "swing", "culvert"]:
		for mesh: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
			if mesh.mesh != null:
				mesh.create_trimesh_collision()
	return model


func _fence(district: String, points: Array[Vector2]) -> void:
	var prefab: Node3D = _world.sources.model("kit","fence")
	if prefab == null:
		return
	var view := prefab.find_child("*", true, false)
	var mesh: Mesh
	if view is MeshInstance3D:
		mesh = view.mesh
	for child: MeshInstance3D in prefab.find_children("*","MeshInstance3D",true,false):
		mesh = child.mesh
		break
	if prefab is MeshInstance3D:
		mesh = prefab.mesh
	prefab.free()
	if mesh == null:
		return
	var positions: Array[Transform3D] = []
	for j in range(points.size()-1):
		var delta := points[j+1] - points[j]
		var count := maxi(1,roundi(delta.length()/2.37))
		var length := delta.length()/float(count)
		var angle := -delta.angle()
		var basis := Basis(Vector3.UP,angle).scaled_local(Vector3(length/2.37,1.,1.))
		for i in range(count):
			var point := points[j] + delta * (float(i) + .5) / float(count)
			var ground := _terrain.height_at(point.x,point.y)
			if is_finite(ground):
				positions.append(Transform3D(basis,Vector3(point.x,ground,point.y)))
	var batch := _multimesh(mesh,positions)
	batch.name = "FieldFence"
	_world.district(district).add_child(batch)


func _multimesh(mesh: Mesh, transforms: Array[Transform3D]) -> MultiMeshInstance3D:
	var grouped := MultiMesh.new()
	grouped.transform_format = MultiMesh.TRANSFORM_3D
	grouped.mesh = mesh
	grouped.instance_count = transforms.size()
	for i in transforms.size():
		grouped.set_instance_transform(i, transforms[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = grouped
	return node


func _water() -> void:
	var material: ShaderMaterial = _world.sources.water_material()
	for start_z in range(Terrain.Z_MIN,Terrain.Z_MAX+1,24):
		for start_x in range(Terrain.X_MIN,Terrain.X_MAX,24):
			var surface := SurfaceTool.new()
			surface.begin(Mesh.PRIMITIVE_TRIANGLES)
			var count := 0
			for z in range(start_z,mini(start_z+24,Terrain.Z_MAX+1)):
				for x in range(start_x,mini(start_x+24,Terrain.X_MAX)):
					var y := _terrain.water_height_at(x+.5,z)
					if not is_finite(y):
						continue
					var near_z := maxf(float(z)-.5,Terrain.Z_MIN)
					var far_z := minf(float(z)+.5,Terrain.Z_MAX)
					var a := Vector3(x,y,near_z)
					var b := Vector3(x+1,y,near_z)
					var c := Vector3(x+1,y,far_z)
					var d := Vector3(x,y,far_z)
					var left := not is_finite(_terrain.water_height_at(x-.5,z))
					var right := not is_finite(_terrain.water_height_at(x+1.5,z))
					var near := not is_finite(_terrain.water_height_at(x+.5,z-1))
					var far := not is_finite(_terrain.water_height_at(x+.5,z+1))
					_quad(surface, a,b,c,d, Vector3.UP,
						Vector4(float(left or near),float(right or near),float(right or far),float(left or far)))
					var next_z := _terrain.water_height_at(x+.5,z+1)
					if is_finite(next_z) and absf(next_z-y)>.06:
						_quad(surface,d,c,Vector3(c.x,next_z,c.z),Vector3(d.x,next_z,d.z),Vector3.BACK,Vector4.ONE)
					var next_x := _terrain.water_height_at(x+1.5,z)
					if is_finite(next_x) and absf(next_x-y)>.06:
						_quad(surface,b,c,Vector3(c.x,next_x,c.z),Vector3(b.x,next_x,b.z),Vector3.RIGHT,Vector4.ONE)
					count+=1
			if count > 0:
				var patch := MeshInstance3D.new()
				patch.name = "CreekWater"
				patch.mesh = surface.commit()
				patch.material_override = material
				patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(patch)


func _quad(s: SurfaceTool, a: Vector3,b: Vector3,c: Vector3,d: Vector3,n: Vector3,col: Vector4) -> void:
	var corners := [a,b,c,d]
	for i: int in [0,1,2,0,2,3]:
		s.set_normal(n)
		s.set_color(Color(col[i],0.,0.))
		s.set_uv(Vector2(corners[i].x,corners[i].z))
		s.add_vertex(corners[i])


func _paint(s: SurfaceTool, x: float,z: float,w: float,d: float,color: Color) -> void:
	for pair: Vector2 in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),
			Vector2(-1,-1),Vector2(1,1),Vector2(-1,1)]:
		var xx := x + w * pair.x * .5
		var zz := z + d * pair.y * .5
		s.set_normal(Vector3.UP)
		s.set_color(color)
		s.add_vertex(Vector3(xx,.008,zz))


func _road_paint() -> void:
	var batch := SurfaceTool.new()
	batch.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x in range(-85,87,4):
		if abs(x + 55) > 2 and abs(x + 24) > 2:
			_paint(batch, x, Terrain.ROAD_Z, 1.72, .105, Color("daac3d"))
	for x in [-55.,-24.]:
		for i in range(11):
			_paint(batch,x,Terrain.ROAD_Z - 3.15 + i*.63, 1.85,.20, Color("d4cdbb"))
	for x in range(22,41,3):
		_paint(batch,x,-8.68,.07,1.32,Color("d4cdbb"))
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = .94
	var paint := MeshInstance3D.new()
	paint.name = "StreetAndParkingPaint"
	paint.mesh = batch.commit()
	paint.material_override = material
	paint.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(paint)


func _plant_oaks() -> void:
	var variants: Array[Array] = _world.sources.source_oaks()
	if variants.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 2418311
	var anchors: Array[Vector2] = []
	for p: Vector2 in Layout.TREE_ANCHORS:
		if _plantable(p):
			anchors.append(p)
	for z in range(-53,54,5):
		for x in range(-86,87,5):
			var p := Vector2(x+rng.randf_range(-1.72,1.72),z+rng.randf_range(-1.72,1.72))
			if not Layout.planting_allowed(p) or not _plantable(p) or rng.randf() > .56:
				continue
			var crowded := false
			for other: Vector2 in anchors:
				if other.distance_squared_to(p) < TREE_SPACING*TREE_SPACING:
					crowded = true
					break
			if not crowded:
				anchors.append(p)
	tree_count = anchors.size()
	var batches := {}
	var bodies := {}
	var trunk := CylinderShape3D.new()
	trunk.radius = .44
	trunk.height = 2.6
	for p: Vector2 in anchors:
		var cell := Vector2i((p/TREE_CELL).floor())
		var index := rng.randi_range(0,variants.size()-1)
		var y := _terrain.height_at(p.x,p.y)
		var transform := Transform3D(Basis(Vector3.UP, rng.randf_range(0.,TAU)), Vector3(p.x,y,p.y))
		var key := Vector3i(cell.x,cell.y,index)
		if not batches.has(key):
			batches[key] = [] as Array[Transform3D]
		batches[key].append(transform)
		if not bodies.has(cell):
			var body := StaticBody3D.new()
			body.name = "OakTrunks"
			body.collision_mask = 0
			add_child(body)
			bodies[cell] = body
		var collision := CollisionShape3D.new()
		collision.shape = trunk
		collision.position = Vector3(p.x,y+1.30,p.y)
		bodies[cell].add_child(collision)
	for key: Vector3i in batches:
		for part: Dictionary in variants[key.z]:
			var transforms: Array[Transform3D] = []
			for base: Transform3D in batches[key]:
				transforms.append(base * part.transform)
			var tree := _multimesh(part.mesh,transforms)
			tree.material_override = part.material
			tree.name = "MD2OakBatch"
			add_child(tree)


func _plantable(p: Vector2) -> bool:
	if not Layout.building_clearance(p) or _terrain.surface_at(p.x,p.y) != &"grass":
		return false
	for offset in [Vector2(1.,0.),Vector2(-1.,0.),Vector2(0.,1.),Vector2(0.,-1.)]:
		if is_finite(_terrain.water_height_at(p.x+offset.x,p.y+offset.y)):
			return false
	return true


func set_hour(value: float) -> void:
	_hour = value


func update_access(spot: Vector2) -> void:
	var night := smoothstep(17.2,19.,_hour) if _hour > 12. else 1. - smoothstep(5.0,7.1,_hour)
	for lamp: Dictionary in _lamp_data:
		var light: OmniLight3D = lamp.light
		light.visible = night > .02 and spot.distance_squared_to(lamp.point) < 400.
		light.light_energy = night * .63

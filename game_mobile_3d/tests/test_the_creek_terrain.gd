extends SceneTree

const Terrain = preload("res://scenes/maps/the_creek/creek_terrain.gd")

var failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _check(value: bool, message: String) -> void:
	if not value:
		failures.append(message)


func _run() -> void:
	var terrain := Terrain.new()
	root.add_child(terrain)

	for x: int in range(-88, 88):
		for z: float in [-7.49, -4.0, -0.51]:
			_check(is_zero_approx(terrain.height_at(x + 0.5, z)), "Main Street must remain flat through the full map")
			_check(terrain.surface_at(x + 0.5, z) == &"road", "Main Street must be 7 m wide and straight")
		for z: float in [-9.49, -7.51, -0.49, 1.49]:
			_check(terrain.surface_at(x + 0.5, z) == &"sidewalk", "Continuous sidewalks on both sides")

	for landmark: Vector3 in [
		Vector3(-70.0, 4.5, -40.0), Vector3(-29.0, 0.50, -33.0),
		Vector3(-47.0, 0.0, -18.0), Vector3(25.0, 0.0, 22.0), Vector3(-23.0, 0.0, 23.0),
	]:
		_check(is_equal_approx(terrain.height_at(landmark.x, landmark.z), landmark.y), "Building lot grade at %s" % landmark)
	for edge: Vector3 in [
		Vector3(-47.05, .5, -35.95), Vector3(-5.79, .5, -35.95),
		Vector3(-5.79, .5, -30.05), Vector3(-74.65, 4.5, -35.31),
		Vector3(-28.15, 0.0, 18.85),
	]:
		_check(is_equal_approx(terrain.height_at(edge.x, edge.z), edge.y), "Foundation grade extends to footprint edge %s" % edge)
	for z: int in range(-36, -24):
		var rise: float = terrain.height_at(-69.5, z) - terrain.height_at(-69.5, z + 1)
		_check(rise >= 0.0 and rise <= 0.51, "The church stair should ascend in walkable risers")
	_check(terrain.height_at(53, -37) >= 5.0, "The northeastern cliffs need visible relief")

	var crowns := 0
	var fragments := 0
	for x: int in range(42, 72):
		for z: int in range(-47, -26):
			var summit: float = terrain.height_at(x + 0.5, z)
			if terrain.surface_at(x + 0.5, z) != &"rock" or summit < 2.0:
				continue
			crowns += 1
			if summit - terrain.height_at(x + 0.5, z + 1.0) >= 1.25:
				fragments += 1
	_check(crowns >= 120 and fragments >= 25, "Cliffs have staggered high and exposed rock faces")
	var rim := PackedVector2Array([Vector2(61, -21), Vector2(70, -24), Vector2(76, -30),
		Vector2(77, -40), Vector2(73, -46), Vector2(64, -48)])
	for i: int in range(1, rim.size()):
		var grades: Array[float] = []
		for step: int in 25:
			var point := rim[i - 1].lerp(rim[i], step / 24.0)
			grades.append(terrain.height_at(point.x, point.y))
		for step: int in range(1, grades.size()):
			_check(absf(grades[step] - grades[step - 1]) <= 0.5, "Eastern cliff path must remain walkable")
	var furrow_samples: Array[Vector2] = []
	for center_x: float in [20.5, 46.5]:
		var field_rises := 0
		var passes: Dictionary = {}
		for sample_z: int in range(340, 510):
			var z := sample_z / 10.0
			var height: float = terrain.height_at(center_x, z)
			_check(height >= 0.0 and height <= 0.16, "A field row stays within walkable cultivation relief")
			passes[terrain.surface_at(center_x, z)] = true
			if height >= 0.11:
				field_rises += 1
				if field_rises == 1:
					furrow_samples.append(Vector2(center_x, z))
		_check(field_rises >= 20 and passes.has(&"dirt") and passes.has(&"farmland"), "Each field needs shallow raised bands in two soil tones")
	var pool_positions: Array[Vector2] = [Vector2(-80, -4), Vector2(-63, 11), Vector2(-48, 25), Vector2(-23, 31), Vector2(-13, 43), Vector2(3.5, 54.5)]
	var last_water_height := 0.0
	for point: Vector2 in pool_positions:
		var water_y: float = terrain.water_height_at(point.x, point.y)
		_check(terrain.water_kind_at(point.x, point.y) == &"creek", "Continuous creek at %s" % point)
		_check(water_y < last_water_height, "All creek pools descend from upstream to downstream")
		last_water_height = water_y
	_check(terrain.water_kind_at(74, 43) == &"pond", "A distinct pond occupies the southeastern basin")
	_check(terrain.height_at(74, 43) < terrain.water_height_at(74, 43), "Pond bed stays below water")
	_check(is_nan(terrain.water_height_at(0, -4)), "City road stays dry outside the crossing")

	var road_material := StandardMaterial3D.new()
	terrain.build({&"road": road_material}, {&"road": 0.5})
	var meshes := terrain.find_children("*", "MeshInstance3D", true, false)
	var bodies := terrain.find_children("*", "StaticBody3D", true, false)
	_check(meshes.size() >= 25 and meshes.size() == bodies.size(), "Terrain must create lean render/collision chunks")
	var triangles := 0
	for mesh_instance: MeshInstance3D in meshes:
		var array_mesh := mesh_instance.mesh as ArrayMesh
		_check(array_mesh != null and array_mesh.get_surface_count() > 0, "Every chunk has geometry")
		for surface_index: int in array_mesh.get_surface_count():
			var arrays := array_mesh.surface_get_arrays(surface_index)
			triangles += (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
			if array_mesh.surface_get_name(surface_index) == "road":
				_check(array_mesh.surface_get_material(surface_index) == road_material, "Injected surface materials are reused across chunks")
				var positions := arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array
				var uvs := arrays[Mesh.ARRAY_TEX_UV] as PackedVector2Array
				for index: int in positions.size():
					var point := mesh_instance.position + positions[index]
					_check(uvs[index].is_equal_approx(Vector2(point.x, point.z) * 0.5), "Street UVs stay continuous at chunk borders")
	_check(triangles < 40000, "Greedy surface merging should save triangles")
	await physics_frame
	await physics_frame
	var space := terrain.get_world_3d().direct_space_state
	for sample: Vector3 in [Vector3(-80.25, 0.0, -3.85), Vector3(-56.2, 0.0, -4.25), Vector3(-70.2, 4.5, -40.2), Vector3(22.3, 0.0, 19.2)]:
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(sample + Vector3.UP * 2, sample - Vector3.UP * 3, 1))
		_check(not hit.is_empty() and absf(hit.position.y - sample.y) <= 0.02 and hit.normal.y > 0.99, "Walkable triangle collision at %s" % sample)
	for point: Vector2 in furrow_samples:
		var origin := Vector3(point.x, 1.0, point.y)
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(origin, origin - Vector3.UP * 2, 1))
		_check(not hit.is_empty() and absf(hit.position.y - terrain.height_at(point.x, point.y)) < 0.014, "Furrows have consistent geometry and exact collision")
	var under_deck := Vector3(-80.25, -0.65, -3.85)
	var bed := space.intersect_ray(PhysicsRayQueryParameters3D.create(under_deck, under_deck - Vector3.UP * 4, 1))
	_check(not bed.is_empty() and bed.position.y < -1.0, "The creek crossing keeps its excavated channel under the collision deck")
	var deck_underside := space.intersect_ray(PhysicsRayQueryParameters3D.create(under_deck, under_deck + Vector3.UP, 1))
	_check(not deck_underside.is_empty() and deck_underside.normal.y < -0.99, "The creek crossing has a solid deck underside")
	print("THE_CREEK_TERRAIN triangles=", triangles, " chunks=", meshes.size(), " failures=", failures)
	quit(0 if failures.is_empty() else 1)

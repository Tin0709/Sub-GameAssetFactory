extends SceneTree

const Terrain = preload("res://scenes/maps/the_creek/creek_terrain.gd")

var failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _check(value: bool, message: String) -> void:
	if not value:
		failures.append(message)


func _site(x: float, z: float) -> Vector2:
	# Independent expected transform anchors Main Street at -4 world metres.
	return Vector2(x * 108.0 / 88.0, -4.0 + (z + 4.0) * 1.2)


func _height(terrain: Terrain, old_x: float, old_z: float) -> float:
	var world := _site(old_x, old_z)
	return terrain.height_at(world.x, world.y)


func _run() -> void:
	var terrain := Terrain.new()
	root.add_child(terrain)

	_check((Terrain.X_MAX-Terrain.X_MIN)*(Terrain.Z_MAX-Terrain.Z_MIN) > 2*216*132,
		"Playable land must more than double in area")
	_check((Terrain.X_MAX-Terrain.X_MIN) == 352 and Terrain.Z_MAX-Terrain.Z_MIN == 192,
		"East expansion adds 32 metres of playable land")
	_check(terrain.surface_at(Terrain.X_MIN+.5,Terrain.Z_MIN+.1) == &"grass"
		and is_finite(terrain.height_at(Terrain.X_MAX-.5,Terrain.Z_MAX-.1)),
		"Both corners have playable terrain")
	_check(is_nan(terrain.height_at(Terrain.X_MIN-.1, 0.0)) and is_nan(terrain.height_at(0.0,Terrain.Z_MAX)),
		"Queries outside the playable map are empty")
	for reference: Vector2 in [Vector2(-120,13),Vector2(41,-66),Vector2(117,25),Vector2(-48,68)]:
		var spot := _site(reference.x,reference.y)
		_check(terrain.surface_at(spot.x,spot.y) == &"dirt" and is_zero_approx(terrain.height_at(spot.x,spot.y)),
			"Extension trails must stay walkable at %s" % reference)
	_check(terrain.water_kind_at(-159.5,_site(0,-29).y) == &"creek" and terrain.water_kind_at(_site(-1,0).x,95.4) == &"creek",
		"The creek reaches both new map borders")
	var check_point := _site(-23.0, 31.0)
	_check(Terrain.FOOTBRIDGE_CENTER.is_equal_approx(check_point), "Reported bridge center matches the authored review coordinates")
	_check(terrain.site_to_world(Vector2(-23, 31)).is_equal_approx(check_point), "Site-to-world transform agrees with layout")
	_check(terrain.world_to_site(check_point).is_equal_approx(Vector2(-23, 31)), "World-to-site transform inverts layout exactly")
	var off_grid: Array[Vector3] = []
	for z in range(Terrain.Z_MIN,Terrain.Z_MAX+1):
		for x in range(Terrain.X_MIN,Terrain.X_MAX):
			# Sample at the cell edge, beyond any shallow cultivation furrows.
			var sample_z := minf(z+0.49,Terrain.Z_MAX-.1)
			var height := terrain.height_at(x+0.5,sample_z)
			if not is_equal_approx(height,roundf(height)) and off_grid.size() < 10:
				off_grid.append(Vector3(x+0.5,height,sample_z))
	_check(off_grid.is_empty(), "Terrain elevations must obey the one-metre block grid: %s" % [off_grid])

	for x: int in range(Terrain.X_MIN,Terrain.X_MAX):
		for z: float in [-7.49, -4.0, -0.51]:
			_check(is_zero_approx(terrain.height_at(x + 0.5, z)), "Main Street must remain flat through the full map")
			_check(terrain.surface_at(x + 0.5, z) == &"road", "Main Street must be 7 m wide and straight")
		for z: float in [-9.49, -7.51, -0.49, 1.49]:
			var driveway := z < -4.0 and ((x >= -71 and x <= -67) or (x >= 49 and x <= 54)
				or (x >= 6 and x <= 11) or (x >= 172 and x <= 177))
			var expected: StringName = &"road" if driveway else &"sidewalk"
			_check(terrain.surface_at(x + 0.5, z) == expected,
				"Main Street sidewalk or its marked crossing at (%s, %s)" % [x + 0.5,z])

	for landing: Vector2 in [
		Vector2(-52.4,-10.5), Vector2(-52.4,-13.9), Vector2(-59.3,-11.65),
		Vector2(-52.4,1.25), Vector2(-24.0,1.25),
	]:
		var world := _site(landing.x,landing.y)
		_check(is_zero_approx(terrain.height_at(world.x,world.y))
				and terrain.surface_at(world.x,world.y) == &"sidewalk",
			"A level landing should join the walking route at %s" % landing)

	var side_street := _site(-56.0,-11.65)
	for i: int in range(-3,4):
		var stripe_x := side_street.x + i * .68
		_check(terrain.surface_at(stripe_x,side_street.y) == &"road",
			"Each side street crossing stripe should be on asphalt")

	for landmark: Vector3 in [
		Vector3(-70.0, 5.0, -40.0), Vector3(-29.0, 1.0, -33.0),
		Vector3(-47.0, 0.0, -18.0), Vector3(25.0, 0.0, 22.0), Vector3(-23.0, 0.0, 23.0),
		Vector3(-46.1, 1.0, -35.4), Vector3(-6.7, 1.0, -35.4), Vector3(-6.7, 1.0, -30.6),
		Vector3(-73.5, 5.0, -36.2), Vector3(-27.55, 0.0, 19.4),
	]:
		_check(is_equal_approx(_height(terrain, landmark.x, landmark.z), landmark.y), "Building foundation grade at %s" % landmark)
	var stair_x := _site(-69.5, -35.0).x
	var risers := 0
	for z: int in range(-45, -27):
		var rise: float = terrain.height_at(stair_x, z) - terrain.height_at(stair_x, z + 1)
		_check(is_zero_approx(rise) or is_equal_approx(rise,1.0), "The church hillside rises one block at each terrain step")
		risers += int(is_equal_approx(rise,1.0))
	_check(risers == 5, "The church platform is five terrain blocks above the street")
	for point: Vector2 in [
		Vector2(-59.3,-9.0),Vector2(-59.3,-12.25),Vector2(-60.6,-15.9),
		Vector2(-64.25,-18.6),Vector2(-67.8,-21.0),Vector2(-69.52,-23.35),
		Vector2(-68.15,-34.9),Vector2(-64.8,-35.15),Vector2(-60.0,-38.45),
	]:
		var spot := _site(point.x,point.y)
		var expected := 0.0 if point.y > -24.0 else 5.0
		_check(terrain.surface_at(spot.x,spot.y) == &"sidewalk" and is_equal_approx(terrain.height_at(spot.x,spot.y),expected),
			"The church promenade must remain connected across its landings at %s" % point)
	_check(_height(terrain, 58.5, -42.5) >= 8.0, "The main outcrop retains a high summit")

	var crowns := 0
	var fragments := 0
	var soil_caps := 0
	for x: int in range(floori(_site(42, 0).x), ceili(_site(72, 0).x)):
		for z: int in range(floori(_site(0, -47).y), ceili(_site(0, -26).y)):
			var summit: float = terrain.height_at(x + 0.5, z)
			var material: StringName = terrain.surface_at(x + 0.5, z)
			soil_caps += int(material == &"grass" and summit >= 4.0)
			if material != &"ridge_stone" or summit < 2.0:
				continue
			crowns += 1
			if summit - terrain.height_at(x + 0.5, z + 1.0) >= 1.25:
				fragments += 1
	_check(crowns >= 135 and fragments >= 12, "The ridge retains extensive stone with staggered rock faces")
	_check(soil_caps >= 35, "The high shelves should retain separate pockets of turf")
	for z: int in range(-54,-37):
		var straight_wall := 0
		for x: int in range(54,87):
			var rise: float = terrain.height_at(x+0.5,z) - terrain.height_at(x+0.5,z+1)
			straight_wall = straight_wall + 1 if rise >= 2.0 else 0
			_check(straight_wall < 9, "Tall exposed stone faces break into shifting buttresses")
	var rim := PackedVector2Array([Vector2(64.2,-8.0),Vector2(63.8,-17.0),Vector2(63.5,-22.0),
		Vector2(67.3,-25.5),Vector2(71.5,-29.2),Vector2(73.9,-34.3),Vector2(74.8,-40.2),
		Vector2(72.5,-45.5),Vector2(68.0,-48.7),Vector2(62.7,-49.8)])
	var worn_samples := 0
	var samples := 0
	for i: int in range(1, rim.size()):
		var grades: Array[float] = []
		for step: int in 30:
			var point := rim[i - 1].lerp(rim[i], step / 29.0)
			grades.append(_height(terrain, point.x, point.y))
			var world := _site(point.x,point.y)
			samples += 1
			worn_samples += int(terrain.surface_at(world.x,world.y) == &"ridge_path")
		for step: int in range(1, grades.size()):
			_check(absf(grades[step] - grades[step - 1]) <= 0.5, "Eastern cliff path must remain walkable")
	_check(worn_samples >= samples-7, "The continuous footpath leads from Main Street around the ridge")
	for reference: Vector2 in [
		Vector2(-7.45,-10.0), Vector2(-7.45,-13.8), Vector2(-7.75,-16.8),
		Vector2(-7.75,-23.85), Vector2(-25.2,-23.5), Vector2(-29.6,-25.65),
	]:
		var spot := _site(reference.x,reference.y)
		_check(terrain.surface_at(spot.x,spot.y) == &"sidewalk" and is_zero_approx(terrain.height_at(spot.x,spot.y)),
			"The civic and park connections require continuous level paving at %s" % reference)
	var furrow_samples: Array[Vector2] = []
	for reference: Vector2 in [Vector2(20.5,0.0),Vector2(46.5,1.0)]:
		var center_x := _site(reference.x,0.0).x
		var soil: StringName = &"farmland" if is_zero_approx(reference.y) else &"harvest"
		var field_rises := 0
		var passes: Dictionary = {}
		for sample_z: int in range(ceili(_site(0,34.65).y * 10.0),floori(_site(0,50.35).y * 10.0)):
			var z := sample_z / 10.0
			var height: float = terrain.height_at(center_x, z)
			_check(height >= 0.0 and height <= 0.16, "A field row stays within walkable cultivation relief")
			passes[terrain.surface_at(center_x, z)] = true
			if height >= 0.065:
				field_rises += 1
				if field_rises == 1:
					furrow_samples.append(Vector2(center_x, z))
		_check(field_rises >= 25 and passes.size() == 1 and passes.has(soil),
			"Each field has shallow furrows with continuous soil across the crest and trough")
	for reference: Vector2 in [
		Vector2(34.1,34.0),Vector2(34.1,43.5),Vector2(34.1,49.0),
		Vector2(69.0,35.5),Vector2(78.0,36.65),Vector2(82.8,37.35),
		Vector2(84.55,43.0),Vector2(84.6,47.05),Vector2(81.0,50.9),
	]:
		var spot := _site(reference.x,reference.y)
		_check(terrain.surface_at(spot.x,spot.y) == &"farm_track" and is_zero_approx(terrain.height_at(spot.x,spot.y)),
			"The field lane and pond approach must remain on level packed dirt at %s" % reference)
	var wetness := terrain.shoreline_image()
	_check(wetness.get_size() == Vector2i(Terrain.X_MAX-Terrain.X_MIN,Terrain.Z_MAX-Terrain.Z_MIN+1) and wetness.get_format() == Image.FORMAT_RG8,
		"Wetness must fit the playable metre grid in two channels")
	var dry_center := wetness.get_pixel(-Terrain.X_MIN,-4-Terrain.Z_MIN)
	_check(is_zero_approx(dry_center.r), "The dry town center should have no shoreline treatment")
	for point: Vector2 in [_site(-48.0,25.0),_site(-13.0,43.0),Terrain.POND_CENTER]:
		var pixel := wetness.get_pixel(floori(point.x)-Terrain.X_MIN,roundi(point.y)-Terrain.Z_MIN)
		var expected := terrain.water_height_at(point.x,point.y)
		_check(pixel.r > .99 and absf(pixel.g*16.0-8.0-expected) <= .04,
			"Wet cells must carry their local river or pond level at %s" % point)

	var pool_positions: Array[Vector2] = [
		_site(-80, -4), _site(-63, 11), _site(-48, 25), check_point, _site(-13, 43), _site(3.0, 54.0),
	]
	var last_water_height := 0.0
	for point: Vector2 in pool_positions:
		var water_y: float = terrain.water_height_at(point.x, point.y)
		_check(terrain.water_kind_at(point.x, point.y) == &"creek", "Continuous creek at %s" % point)
		_check(water_y < last_water_height, "All creek pools descend from upstream to downstream")
		last_water_height = water_y
	var pond := _site(74, 43)
	_check(Terrain.POND_CENTER.is_equal_approx(pond), "Reported pond center matches expanded layout")
	_check(terrain.water_kind_at(pond.x, pond.y) == &"pond", "A distinct pond occupies the southeastern basin")
	_check(terrain.height_at(pond.x, pond.y) < terrain.water_height_at(pond.x, pond.y), "Pond bed stays below water")
	_check(is_equal_approx(terrain.height_at(91.5,_site(0.0,36.65).y),-1.0), "The culvert has a shallow wetted sill under the crossing")
	_check(terrain.water_kind_at(91.5,_site(0.0,37.38).y) == &"pond", "The ditch continues through the culvert")
	_check(is_nan(terrain.water_height_at(0, -4)), "City road stays dry outside the crossing")
	for x_offset: float in [-1.0, 0.0, 1.0]:
		var bridge_x := check_point.x + x_offset
		var wet_cells := 0
		for z: int in range(roundi(check_point.y) - 4, roundi(check_point.y) + 5):
			if terrain.water_kind_at(bridge_x, z) == &"creek":
				wet_cells += 1
		_check(wet_cells >= 3 and wet_cells <= 4, "The unscaled 5.13 m bridge spans the constricted creek")
		for sign_z: float in [-1, 1]:
			var bank_z := check_point.y + sign_z * 2.7
			_check(is_nan(terrain.water_height_at(bridge_x, bank_z)) and is_zero_approx(terrain.height_at(bridge_x, bank_z)), "Both dry footbridge landings remain at grade")

	for step: int in range(19):
		var reference := Vector2(11.75,26.0).lerp(Vector2(24.0,27.25),step / 18.0)
		var spot := _site(reference.x,reference.y)
		_check(terrain.surface_at(spot.x,spot.y) == &"farm_court"
			and is_zero_approx(terrain.height_at(spot.x,spot.y)),
			"The Farmhouse and Barn must share a continuous level gravel court at %s" % reference)

	var neighborhood_ground: Array[Array] = [
		[Vector2(-70, -10), &"sidewalk"], [Vector2(-69.45, -12.85), &"sidewalk"],
		[Vector2(-75, -11.5), &"road"],
		[Vector2(-37, -9.5), &"sidewalk"], [Vector2(-16.5, -10.5), &"sidewalk"],
		[Vector2(0, -10.6), &"road"], [Vector2(14, -10.6), &"sidewalk"],
		[Vector2(32, -9.5), &"road"], [Vector2(54, -10.5), &"sidewalk"],
		[Vector2(-32, -19), &"sidewalk"], [Vector2(-37, -22.7), &"dirt"],
		[Vector2(-26.8, -16.5), &"sidewalk"], [Vector2(-24, 4.5), &"dirt"],
		[Vector2(-38, 12), &"gravel"], [Vector2(-28, 39), &"gravel"],
		[Vector2(11, 26), &"farm_court"], [Vector2(30, 26), &"farm_court"],
		[Vector2(45, 27), &"grass"], [Vector2(56, 28), &"farm_court"],
	]
	for entry: Array in neighborhood_ground:
		var expected_point := entry[0] as Vector2
		var point := _site(expected_point.x, expected_point.y)
		_check(terrain.surface_at(point.x, point.y) == entry[1], "Town or farm paving by function at %s" % expected_point)

	var road_material := StandardMaterial3D.new()
	terrain.build({&"road": road_material}, {&"road": 0.5})
	var meshes := terrain.find_children("*", "MeshInstance3D", true, false)
	var bodies := terrain.find_children("*", "StaticBody3D", true, false)
	var columns := ceili(float(Terrain.X_MAX-Terrain.X_MIN)/Terrain.CHUNK_SIZE)
	var rows := ceili(float(Terrain.Z_MAX-Terrain.Z_MIN+1)/Terrain.CHUNK_SIZE)
	_check(meshes.size() == columns*rows and meshes.size() == bodies.size(), "Playable terrain retains 16 m render/collision chunks")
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
	_check(triangles < 50000, "The expansion stays below 50,000 terrain triangles")
	await physics_frame
	await physics_frame
	var space := terrain.get_world_3d().direct_space_state
	for anchor: Vector3 in [
		Vector3(-80.25, 0.0, -3.85), Vector3(-56.2, 0.0, -4.25), Vector3(-70.2, 5.0, -40.2), Vector3(22.3, 0.0, 19.2),
	]:
		var coord := _site(anchor.x, anchor.z)
		var sample := Vector3(coord.x, anchor.y, coord.y)
		_check_floor(space, sample)
	_check_floor(space, Vector3(-107.35, 0.0, -3.8))
	_check_floor(space, Vector3(107.35, 0.0, -3.8))
	_check_floor(space, Vector3(-159.35,0.0,-3.8))
	_check_floor(space, Vector3(159.35,0.0,-3.8))
	for sign_z: float in [-1, 1]:
		_check_floor(space, Vector3(check_point.x, 0.0, check_point.y + sign_z * 2.7))
	for point: Vector2 in furrow_samples:
		var origin := Vector3(point.x, 1.0, point.y)
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(origin, origin - Vector3.UP * 2, 1))
		_check(not hit.is_empty() and absf(hit.position.y - terrain.height_at(point.x, point.y)) < 0.014, "Furrows have consistent geometry and exact collision")
	var crossing := _site(-80.25, -3.85)
	var under_deck := Vector3(crossing.x, -0.65, crossing.y)
	var bed := space.intersect_ray(PhysicsRayQueryParameters3D.create(under_deck, under_deck - Vector3.UP * 4, 1))
	_check(not bed.is_empty() and bed.position.y < -1.0, "The creek crossing keeps its excavated channel under the collision deck")
	var deck_underside := space.intersect_ray(PhysicsRayQueryParameters3D.create(under_deck, under_deck + Vector3.UP, 1))
	_check(not deck_underside.is_empty() and deck_underside.normal.y < -0.99, "The creek crossing has a solid deck underside")
	print("THE_CREEK_TERRAIN triangles=", triangles, " chunks=", meshes.size(), " failures=", failures)
	quit(0 if failures.is_empty() else 1)


func _check_floor(space: PhysicsDirectSpaceState3D, sample: Vector3) -> void:
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(sample + Vector3.UP * 2, sample - Vector3.UP * 3, 1))
	_check(not hit.is_empty() and absf(hit.position.y - sample.y) <= 0.02 and hit.normal.y > 0.99, "Walkable triangle collision at %s" % sample)

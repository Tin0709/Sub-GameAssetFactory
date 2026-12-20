extends SceneTree
## Reuse one packed house without storing world-space copies in the map.
const House = preload("res://scripts/building_reveal.gd")
const Region = preload("res://scripts/roof_reveal_region.gd")
const Geometry = preload("res://scripts/world_map_geometry.gd")
var failures: Array[String] = []
var cases := 0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, what: String) -> void:
	cases += 1
	if not ok:
		failures.append(what)


func build_house() -> PackedScene:
	var building := House.new()
	building.name = "House"
	var wall := MeshInstance3D.new()
	wall.name = "Door"
	wall.mesh = BoxMesh.new()
	var material := ShaderMaterial.new()
	material.shader = preload("res://materials/world_map_shell_fade.gdshader")
	wall.material_override = material
	building.add_child(wall)
	wall.owner = building
	var room := Region.new()
	room.interior = AABB(Vector3(1, 0, 1), Vector3(3, 3, 3))
	room.cover = AABB(Vector3(0, 3, 0), Vector3(6, 3, 5))
	room.interior_extensions_xz = [Rect2(4, 1, 1, 1)]
	room.reveal_whole_section = true
	room.exterior_wall_width = 1.
	room.exterior_wall_xz = Rect2(0, 0, 5, 5)
	room.exterior_pieces_xz = [Rect2(5, 0, 1, 1)]
	room.exterior_piece_drop = .5
	room.stair_opening_xz = Rect2(1, 2, 2, 1)
	room.exterior_mesh_paths = [^"Door"]
	room.wing_pair = &"sides"
	var wing := Region.new()
	wing.interior = AABB(Vector3(7, 0, 1), Vector3(2, 3, 2))
	wing.cover = AABB(Vector3(6, 3, 0), Vector3(4, 3, 4))
	wing.wing_pair = room.wing_pair
	wing.reveal_whole_section = true
	wing.exterior_wall_width = 1.
	var upper := Region.new()
	upper.interior = AABB(Vector3(1, 4, 1), Vector3(3, 2, 3))
	upper.cover = AABB(Vector3(0, 6, 0), Vector3(5, 2, 5))
	upper.reveal_whole_section = true
	upper.interior_mesh_paths = [^"Door"]
	building.floors = [room, wing, upper]
	var packed := PackedScene.new()
	check(packed.pack(building) == OK, "pack")
	building.free()
	return packed


func check_storeys() -> void:
	var map := Node3D.new()
	root.add_child(map)
	var building := build_house().instantiate() as House
	map.add_child(building)
	var lower := building.floors[0]
	var upper := building.floors[2]
	var middle := lower.duplicate(true) as Region
	middle.interior.position.y = 4.
	middle.cover.position.y = 7.
	upper.interior.position.y = 8.
	upper.cover.position.y = 10.
	building.floors = [upper, lower, middle]
	var group := Node3D.new()
	group.name = "Roof"
	building.add_child(group)
	var door := building.get_node("Door") as MeshInstance3D
	var tile := door.duplicate() as MeshInstance3D
	tile.name = "Tile"
	group.add_child(tile)
	var cap := door.duplicate() as MeshInstance3D
	cap.name = "Backing"
	cap.material_override = cap.material_override.duplicate()
	cap.material_override.set_shader_parameter("interior_cap", true)
	group.add_child(cap)
	var nested := House.new()
	group.add_child(nested)
	nested.add_child(door.duplicate())
	var local := door.duplicate() as MeshInstance3D
	local.name = "Ladder"
	group.add_child(local)
	upper.exterior_mesh_paths = [^"Roof/Tile"]
	lower.interior_mesh_paths = [^"Roof/Ladder"]
	lower.exterior_mesh_paths.clear()
	var rooms := House.collect(map, [])
	check(rooms[1].exterior_mesh_paths.is_empty(), "Existing templates stay explicit")
	building.include_mesh_children = true
	upper.exterior_mesh_paths = [^"Roof", ^"Roof/Tile"]
	rooms = House.collect(map, [])
	check(rooms[0].exterior_mesh_paths.size() == 3 and rooms[1].exterior_mesh_paths.is_empty(),
		"Selecting a branch alone does not enable upper-storey inheritance")
	building.hide_upper_storeys = true
	rooms = House.collect(map, [])
	var roof := map.get_path_to(tile)
	var panel := map.get_path_to(door)
	var stairs := map.get_path_to(local)
	check(rooms[0].exterior_mesh_paths.size() == 3 and rooms[0].exterior_mesh_paths.has(map.get_path_to(cap)),
		"Expand a branch once and stop at nested buildings")
	check(rooms[1].exterior_mesh_paths.size() == 2 and rooms[1].exterior_mesh_paths.has(roof)
		and rooms[1].exterior_mesh_paths.has(panel), "Hide upper doors and roof, protect backing and local ladder")
	check(rooms[2].exterior_mesh_paths.size() == 3 and rooms[2].exterior_mesh_paths.has(roof)
		and rooms[2].exterior_mesh_paths.has(stairs) and rooms[2].exterior_mesh_paths.has(panel),
		"Shared floor mesh appears once, independent of floor order")
	check(lower.exterior_mesh_paths.is_empty() and upper.exterior_mesh_paths == [^"Roof", ^"Roof/Tile"],
		"Resolved paths do not mutate the building template")
	# Save a placed house, then instantiate it with a different elevation and yaw.
	for node in [group, tile, cap, local]:
		node.owner = building
	var saved := PackedScene.new()
	check(saved.pack(building) == OK, "Pack grouped house")
	var copy := saved.instantiate() as House
	copy.name = "Neighbour"
	copy.position = Vector3(15., 4., -10.)
	copy.rotation_degrees.y = 90.
	map.add_child(copy)
	rooms = House.collect(map, [])
	check(copy.include_mesh_children and copy.hide_upper_storeys and rooms.size() == 6,
		"Group switches persist in a packed scene")
	var sibling := copy.get_node("Roof/Tile")
	check(rooms[4].exterior_mesh_paths.size() == 2 and rooms[4].exterior_mesh_paths.has(map.get_path_to(sibling))
		and not rooms[4].exterior_mesh_paths.has(roof) and not rooms[1].exterior_mesh_paths.has(map.get_path_to(sibling)),
		"Repeated floors stay local after rotation and instancing")
	upper.reveal_whole_section = false
	rooms = House.collect(map, [])
	check(not rooms[1].exterior_mesh_paths.has(roof), "Local ceiling openings never become whole-storey masks")
	map.free()


func run() -> void:
	check_storeys()
	var packed := build_house()
	var map := Node3D.new()
	root.add_child(map)
	var grid := Geometry.new()
	map.add_child(grid)
	var foreign := packed.instantiate()
	root.add_child(foreign)
	var buildings: Array[House] = []
	for i in 4:
		var block := Node3D.new()
		map.add_child(block)
		block.position = Vector3(20 * i, 2, -13)
		block.rotation_degrees.y = i * 90.
		var building := packed.instantiate() as House
		block.add_child(building)
		building.position = Vector3(1, 1, 2)
		buildings.append(building)
	var original := Region.new()
	var explicit: Array[Region] = [original]
	grid.roof_regions = House.collect(map, explicit)
	check(explicit.size() == 1 and grid.roof_regions.size() == 13 and grid.roof_regions[0] == original, "map isolation and precedence")
	check(House.collect(map, explicit).size() == 13, "repeat collection")
	check(not House.compatible(Basis(Vector3.UP, .3)) and not House.compatible(Basis(Vector3.RIGHT, PI / 2.)) \
		and not House.compatible(Basis.from_scale(Vector3(1, 2, 1))) and not House.compatible(Basis.FLIP_X), "unsupported transform")
	grid._pair_wings()
	check(grid._partners.size() == 8, "independent wing pairs")
	for i in buildings.size():
		var house := buildings[i]
		var room: Region = grid.roof_regions[1 + i * 3]
		var wing: Region = grid.roof_regions[2 + i * 3]
		var upper: Region = grid.roof_regions[3 + i * 3]
		var door := house.get_node("Door") as MeshInstance3D
		check(room != house.floors[0] and house.floors[0].exterior_mesh_paths == [^"Door"] \
			and house.floors[0].cover.position == Vector3(0, 3, 0), "mutated template %d" % i)
		check(grid._partners.get(room) == wing and wing.exterior_wall_xz == Rect2(), "pair %d" % i)
		check(map.get_node(room.exterior_mesh_paths[0]) == door and room.exterior_mesh_paths == upper.interior_mesh_paths, "paths %d" % i)
		check(room.contains_feet(house.to_global(Vector3(4.5, 0, 1.5))) and not room.contains_feet(house.to_global(Vector3(4.5, 0, 2.5))), "porch %d" % i)
		check(room.cap_height(house.to_global(Vector3(5.5, 0, .5))) == 2.5 and room.cap_height(house.to_global(Vector3(2, 0, 2.5))) == 7. \
			and room.cap_height(house.to_global(Vector3(4.5, 0, 3.5))) == 3., "column masks %d" % i)
		check(room.cover.position == room.cover.position.round() and room.cover.end == room.cover.end.round(), "grid drift %d" % i)
		var landing := Region.new()
		landing.interior = upper.interior
		landing.cover = room.cover
		landing.building_id = house.get_instance_id()
		check(grid._linked_storeys(room, landing), "connected floors %d" % i)
		landing.building_id = buildings[(i + 1) % buildings.size()].get_instance_id()
		check(not grid._linked_storeys(room, landing), "overhanging neighbour %d" % i)
		if RenderingServer.get_current_rendering_method() == "gl_compatibility" or DisplayServer.get_name() == "headless":
			continue
		grid.shell_meshes.bind(map, grid.roof_regions)
		for local in [Vector3(7.5, 0, 1.5), Vector3(2, 4, 2), Vector3(2.5, 4, 2), Vector3(2, 0, 2), Vector3(2, 10, 2)]:
			var feet: Vector3 = house.to_global(local)
			grid.update_cutaway(feet, feet + Vector3(12, 15, 16))
			for other in buildings:
				var panel := other.get_node("Door") as MeshInstance3D
				var amount = panel.get_instance_shader_parameter(&"building_opening")
				var focus = panel.get_instance_shader_parameter(&"interior_sightline")
				check((amount if amount != null else 0.) == float(other == house and local.y == 0.), "exterior %d %s" % [i, local])
				var expected := Vector4(feet.x, feet.y + .9, feet.z, 1.) if other == house and local.y == 4. else Vector4.ZERO
				check((focus if focus != null else Vector4.ZERO) == expected, "partition %d %s" % [i, local])
	grid.shell_meshes.clear()
	map.free()
	foreign.free()
	print("BUILDING_REVEAL cases=", cases, " failures=", failures)
	quit(int(not failures.is_empty()))

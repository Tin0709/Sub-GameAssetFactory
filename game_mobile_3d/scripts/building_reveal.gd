extends Node3D
## Place one of these at the root of each static building scene.
## Author the regions and mesh paths in this node's local coordinates.
## The map resolves them once before building terrain, never per frame.
const Region = preload("res://scripts/roof_reveal_region.gd")
const GROUP := &"gaf_building_reveal"

@export var floors: Array[Region] = []
## Let floor mesh paths select a branch, e.g. an imported door hinge.
## Nested buildings still own their own meshes.
@export var include_mesh_children := false
## For whole-house reveals, fade the meshes of all higher floors too.
## Keep separate buildings under separate BuildingReveal nodes.
@export var hide_upper_storeys := false
## Static walkable mesh surfaces can return the player's lamp in Full.
## Disable for collision-only helpers. Interior floors use the room tint.
@export var reflect_player_lamp := true
@export_color_no_alpha var exterior_lamp_reflectance := Color(.88, .86, .83)


func lamp_patch(point: Vector3) -> Dictionary:
	if not reflect_player_lamp or floors.is_empty():
		return {}
	var local := to_local(point)
	var tint := exterior_lamp_reflectance
	for room in floors:
		if room != null and room.near_interior(local, .025):
			tint = room.interior_reflectance
			break
	if not Vector3(tint.r, tint.g, tint.b).is_finite() or tint.v <= 0.:
		return {}
	var linear := tint.clamp().srgb_to_linear()
	return {"position": point, "surface": "building", "lamp_tint": Vector3(linear.r, linear.g, linear.b)}


func _enter_tree() -> void:
	add_to_group(GROUP)


static func collect(map: Node3D, explicit: Array[Region]) -> Array[Region]:
	var result := explicit.duplicate()
	for building in map.get_tree().get_nodes_in_group(GROUP):
		if map.is_ancestor_of(building):
			building.append_floors(map, result)
	return result


# Block masks are axis-aligned. Reject arbitrary yaw, tilt and scale instead
# of enlarging the boxes across adjacent rooms. Snap quarter-turn trig noise.
static func grid_basis(source: Basis) -> Basis:
	return Basis(source.x.round(), source.y.round(), source.z.round())


static func compatible(source: Basis) -> bool:
	if not source.is_finite():
		return false
	var snapped := grid_basis(source)
	return source.is_equal_approx(snapped) and snapped.y == Vector3.UP \
		and snapped.is_conformal() and snapped.determinant() == 1.


func append_floors(map: Node3D, result: Array[Region]) -> void:
	if floors.is_empty():
		return
	var placement := global_transform
	if not placement.is_finite() or not compatible(placement.basis):
		push_warning("Skipped building '%s'. Use unit scale and multiples of 90 degrees about Y." % get_path())
		return
	placement.basis = grid_basis(placement.basis)
	var first := result.size()
	for source in floors:
		if source == null:
			continue
		if not source.interior.is_finite() or not source.interior.has_volume() \
				or not source.cover.is_finite() or not source.cover.has_volume():
			push_warning("Skipped invalid floor on '%s'. Check Interior and Cover." % get_path())
			continue
		var room := source.duplicate() as Region
		room.building_id = get_instance_id()
		room.interior = placement * source.interior
		room.cover = placement * source.cover
		room.interior_extensions_xz = _rects(placement, source.interior_extensions_xz)
		room.exterior_wall_xz = _rect(placement, source.exterior_wall_xz)
		room.exterior_pieces_xz = _rects(placement, source.exterior_pieces_xz)
		room.stair_opening_xz = _rect(placement, source.stair_opening_xz)
		room.exterior_mesh_paths = _paths(map, source.exterior_mesh_paths)
		room.interior_mesh_paths = _paths(map, source.interior_mesh_paths)
		result.append(room)
	if hide_upper_storeys and result.size() > first + 1:
		_connect_storeys(map, result.slice(first))


func _connect_storeys(map: Node3D, rooms: Array[Region]) -> void:
	# Snapshot each floor before merging. An explicit local partition takes
	# precedence over inherited paths, regardless of the order in Floors.
	var above := {}
	for room in rooms:
		if not room.reveal_whole_section:
			continue
		var parts := {}
		for path in room.exterior_mesh_paths + room.interior_mesh_paths:
			var mesh := map.get_node(path) as MeshInstance3D
			if not _is_backing(mesh):
				parts[path] = true
		above[room] = parts
	for lower: Region in above:
		var paths := {}
		for path in lower.exterior_mesh_paths:
			paths[path] = true
		for upper: Region in above:
			if upper.interior.position.y >= lower.interior.end.y:
				paths.merge(above[upper])
		for path in lower.interior_mesh_paths:
			if not lower.exterior_mesh_paths.has(path):
				paths.erase(path)
		lower.exterior_mesh_paths.assign(paths.keys())


static func _is_backing(mesh: MeshInstance3D) -> bool:
	# Floor caps use inverse coverage. Inheriting them would reveal the
	# upper landing precisely when looking through it from downstairs.
	if mesh.mesh != null:
		for i in mesh.mesh.get_surface_count():
			var mat := mesh.get_active_material(i) as ShaderMaterial
			if mat != null and mat.get_shader_parameter("interior_cap") == true:
				return true
	return false


static func _rect(placement: Transform3D, rect: Rect2) -> Rect2:
	# In particular, leave the empty wall footprint as the default sentinel.
	if not rect.is_finite() or not rect.has_area():
		return rect
	var bounds := placement * AABB(Vector3(rect.position.x, 0., rect.position.y),
		Vector3(rect.size.x, 1., rect.size.y))
	return Rect2(bounds.position.x, bounds.position.z, bounds.size.x, bounds.size.z)


static func _rects(placement: Transform3D, rects: Array[Rect2]) -> Array[Rect2]:
	var result: Array[Rect2] = []
	for rect in rects:
		result.append(_rect(placement, rect))
	return result


func _paths(map: Node3D, paths: Array[NodePath]) -> Array[NodePath]:
	var meshes := {}
	for path in paths:
		var target: Node
		if not path.is_empty() and not path.is_absolute() and path.get_subname_count() == 0:
			target = get_node_or_null(path)
		if target == null or not is_ancestor_of(target) or (not include_mesh_children and not target is MeshInstance3D):
			push_warning("Skipped '%s' outside building '%s' or missing a mesh." % [path, get_path()])
			continue
		if not include_mesh_children and not hide_upper_storeys:
			meshes[target] = true
			continue
		var owner_node := target
		while owner_node != self and not owner_node.is_in_group(GROUP):
			owner_node = owner_node.get_parent()
		if owner_node != self:
			push_warning("Skipped '%s' owned by nested building '%s'." % [path, owner_node.get_path()])
			continue
		_collect_meshes(target, meshes)
	var result: Array[NodePath] = []
	for mesh: MeshInstance3D in meshes:
		result.append(map.get_path_to(mesh))
	return result


func _collect_meshes(node: Node, meshes: Dictionary) -> void:
	if node is MeshInstance3D:
		meshes[node] = true
	if include_mesh_children:
		for child in node.get_children():
			if not child.is_in_group(GROUP):
				_collect_meshes(child, meshes)

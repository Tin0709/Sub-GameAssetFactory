extends RefCounted
## Independent meshes keep their hierarchy, animation, visibility and colliders.
## Membership is resolved once, before a hinge can move outside the building.
const Region = preload("res://scripts/roof_reveal_region.gd")
const OPENING := &"building_opening"
const SIGHTLINE := &"building_sightline"

var materials: Array[ShaderMaterial] = []
var _members: Dictionary[Region, Array] = {}
var _supports_sightline: Dictionary[int, bool] = {}
var _focused: Region
var _focus := Vector4.ZERO
var _secondary: Region
var _other_focus := Vector4.ZERO
var _last: Dictionary[int, float] = {}


func _write_focus(room: Region, focus: Vector4) -> void:
	if room == null:
		return
	for id: int in _members[room]:
		if _supports_sightline.has(id) and is_instance_id_valid(id):
			instance_from_id(id).set_instance_shader_parameter(SIGHTLINE, focus)


func follow_sightline(room: Region, focus: Vector4, other: Region = null, other_focus := Vector4.ZERO) -> void:
	if _supports_sightline.is_empty():
		return
	if not _members.has(room):
		room = null
		focus = Vector4.ZERO
	if not _members.has(other):
		other = null
		other_focus = Vector4.ZERO
	if room == _focused and focus == _focus and other == _secondary and other_focus == _other_focus:
		return
	if _focused != room and _focused != other:
		_write_focus(_focused, Vector4.ZERO)
	if _secondary != room and _secondary != other:
		_write_focus(_secondary, Vector4.ZERO)
	_focused = room
	_focus = focus
	_secondary = other
	_other_focus = other_focus
	# A shared attachment takes the stronger opening, regardless of order.
	if focus.w >= other_focus.w:
		_write_focus(other, other_focus)
		_write_focus(room, focus)
	else:
		_write_focus(room, focus)
		_write_focus(other, other_focus)


func clear() -> void:
	follow_sightline(null, Vector4.ZERO)
	for id in _last:
		if is_instance_id_valid(id):
			instance_from_id(id).set_instance_shader_parameter(OPENING, 0.)
	_last.clear()
	_members.clear()
	_supports_sightline.clear()
	materials.clear()


func bind(map: Node3D, regions: Array[Region]) -> void:
	clear()
	for room in regions:
		if room == null or room.exterior_mesh_paths.is_empty():
			continue
		var ids: Array[int] = []
		for path in room.exterior_mesh_paths:
			var node := map.get_node_or_null(path) if not path.is_empty() and not path.is_absolute() and path.get_subname_count() == 0 else null
			if not node is MeshInstance3D or not map.is_ancestor_of(node) or not _compatible(node):
				push_warning("Skipped exterior mesh '%s'. Select a map mesh with building_opening on every surface." % path)
				continue
			var id := node.get_instance_id()
			if not ids.has(id):
				ids.append(id)
		if not ids.is_empty():
			_members[room] = ids


func _compatible(mesh: MeshInstance3D) -> bool:
	if mesh.mesh == null or mesh.mesh.get_surface_count() == 0 or mesh.material_overlay != null:
		return false
	var sources: Array[ShaderMaterial] = []
	for i in mesh.mesh.get_surface_count():
		var source := mesh.get_active_material(i) as ShaderMaterial
		if source == null or source.shader == null or source.next_pass != null:
			return false
		# Godot exposes the union of instance parameters on a mesh. For a
		# multi-surface asset require the same shader on every surface.
		if not sources.is_empty() and source.shader != sources[0].shader:
			return false
		sources.append(source)
	# Query the render instance directly. The Inspector property may be stale
	# immediately after a rig replaces the mesh's material during loading.
	var uniforms := RenderingServer.instance_geometry_get_shader_parameter_list(mesh.get_instance())
	if not uniforms.any(func(p: Dictionary) -> bool: return p.name == OPENING and p.type == TYPE_FLOAT):
		return false
	# Legacy custom materials may opt into the whole-room fade only.
	if uniforms.any(func(p: Dictionary) -> bool: return p.name == SIGHTLINE and p.type == TYPE_VECTOR4):
		_supports_sightline[mesh.get_instance_id()] = true
	for source in sources:
		if not materials.has(source):
			materials.append(source)
	return true


func sync(rooms: Array[Region], weights: Array[float]) -> void:
	if _members.is_empty():
		return
	# Sum before writing. Shared doors must stay open throughout a floor handoff.
	var next: Dictionary[int, float] = {}
	for i in rooms.size():
		var room := rooms[i]
		if not room.reveal_whole_section or not _members.has(room):
			continue
		for id: int in _members[room]:
			next[id] = minf(1., next.get(id, 0.) + weights[i])
	for id in _last:
		if not next.has(id) and is_instance_id_valid(id):
			instance_from_id(id).set_instance_shader_parameter(OPENING, 0.)
	for id in next:
		if next[id] != _last.get(id, 0.) and is_instance_id_valid(id):
			instance_from_id(id).set_instance_shader_parameter(OPENING, next[id])
	_last = next

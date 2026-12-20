extends RefCounted
## Independent meshes keep their hierarchy, animation, visibility and colliders.
## Membership is resolved once, before a hinge can move outside the building.
const Region = preload("res://scripts/roof_reveal_region.gd")
const OPENING := &"building_opening"
const SIGHTLINE := &"building_sightline"

var materials: Array[ShaderMaterial] = []
var _members: Dictionary[Region, Array] = {}
var _supports_sightline: Dictionary[int, bool] = {}
var _last: Dictionary[int, float] = {}
var _focus: Dictionary[int, Vector4] = {}
var _pending: Dictionary[int, Vector4] = {}


func follow_sightlines(strengths: Dictionary, start: Vector3) -> void:
	if _supports_sightline.is_empty():
		return
	# A shared door keeps the strongest view across all its floors.
	# Resolve by instance before writing, so clearing one room never
	# clears another room's hinge or uploads an intermediate value.
	_pending.clear()
	for room: Region in strengths:
		if not _members.has(room):
			continue
		var amount: float = strengths[room]
		for id: int in _members[room]:
			if _supports_sightline.has(id) and amount > _pending.get(id, Vector4.ZERO).w:
				_pending[id] = Vector4(start.x, start.y, start.z, amount)
	for id in _focus:
		if not _pending.has(id) and is_instance_id_valid(id):
			instance_from_id(id).set_instance_shader_parameter(SIGHTLINE, Vector4.ZERO)
	for id in _pending:
		if _focus.get(id, Vector4.ZERO) != _pending[id] and is_instance_id_valid(id):
			instance_from_id(id).set_instance_shader_parameter(SIGHTLINE, _pending[id])
	var previous := _focus
	_focus = _pending
	_pending = previous


func clear() -> void:
	follow_sightlines({}, Vector3.ZERO)
	_pending.clear()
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


func sync(rooms: Array[Region], weights: Array[float], partners: Dictionary = {}) -> void:
	if _members.is_empty():
		return
	# Sum before writing. Shared doors must stay open throughout a floor handoff.
	var next: Dictionary[int, float] = {}
	for i in rooms.size():
		var room := rooms[i]
		if not room.reveal_whole_section:
			continue
		var ids: Array = _members.get(room, [])
		for id: int in ids:
			next[id] = minf(1., next.get(id, 0.) + weights[i])
		if partners.has(room) and _members.has(partners[room]):
			for id: int in _members[partners[room]]:
				if not ids.has(id):
					next[id] = minf(1., next.get(id, 0.) + weights[i])
	for id in _last:
		if not next.has(id) and is_instance_id_valid(id):
			instance_from_id(id).set_instance_shader_parameter(OPENING, 0.)
	for id in next:
		if next[id] != _last.get(id, 0.) and is_instance_id_valid(id):
			instance_from_id(id).set_instance_shader_parameter(OPENING, next[id])
	_last = next

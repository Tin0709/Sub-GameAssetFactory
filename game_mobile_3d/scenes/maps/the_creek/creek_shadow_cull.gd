extends RefCounted
## Skip building casters only when their entire swept bounds miss the gameplay view.

const SCREEN_MARGIN := 2.5
# Below the playable and scenic terrain, including the bottom of the creek.
const LOWEST_RECEIVER := -12.


class CasterGroup:
	var bounds: AABB
	var meshes: Array[MeshInstance3D] = []
	var shadow_modes := PackedInt32Array()
	var enabled := true

	func set_enabled(active: bool) -> void:
		if active == enabled:
			return
		enabled = active
		for index: int in meshes.size():
			meshes[index].cast_shadow = shadow_modes[index] if enabled else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


var _groups: Array[CasterGroup] = []
var _classified := false
var _last_view: Transform3D
var _last_half_size: Vector2
var _last_light_ray: Vector3


func add_building(building: Node3D) -> void:
	var group := CasterGroup.new()
	for mesh: MeshInstance3D in building.find_children("*", "MeshInstance3D", true, false):
		# Hinged doors and overhead shutters retain their own moving shadows.
		if mesh.mesh == null or str(mesh.name).begins_with("Door_") or mesh.get_parent() is AnimatableBody3D:
			continue
		if mesh.cast_shadow not in [GeometryInstance3D.SHADOW_CASTING_SETTING_ON,
				GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED]:
			continue
		var local_bounds := mesh.custom_aabb if mesh.custom_aabb.has_volume() else mesh.get_aabb()
		var bounds := mesh.global_transform * local_bounds.grow(mesh.extra_cull_margin)
		group.bounds = bounds if group.meshes.is_empty() else group.bounds.merge(bounds)
		group.meshes.append(mesh)
		group.shadow_modes.append(mesh.cast_shadow)
	if not group.meshes.is_empty():
		_groups.append(group)


func restore() -> void:
	if not _classified:
		return
	for group: CasterGroup in _groups:
		group.set_enabled(true)
	_classified = false


func update(camera: Camera3D, sun: DirectionalLight3D) -> void:
	var screen := camera.get_viewport().get_visible_rect().size
	var light_ray := -sun.global_basis.z.normalized()
	if camera.projection != Camera3D.PROJECTION_ORTHOGONAL or not sun.shadow_enabled \
			or light_ray.y >= -.10 or screen.x < 1. or screen.y < 1.:
		restore()
		return
	var half_size := Vector2.ONE * camera.size * .5
	var aspect := screen.x / screen.y
	if camera.keep_aspect == Camera3D.KEEP_HEIGHT:
		half_size.x *= aspect
	else:
		half_size.y /= aspect
	half_size += Vector2.ONE * SCREEN_MARGIN
	var view := camera.get_camera_transform()
	if _classified and view == _last_view and half_size == _last_half_size and light_ray == _last_light_ray:
		return
	_last_view = view
	_last_half_size = half_size
	_last_light_ray = light_ray
	_classified = true
	for group: CasterGroup in _groups:
		# The highest corner needs the longest ray to reach the receiver floor.
		var travel := maxf(0., (group.bounds.end.y - LOWEST_RECEIVER) / -light_ray.y)
		var delta := light_ray * travel
		var center := group.bounds.get_center() - view.origin
		var half_extent := group.bounds.size * .5
		var outside := _outside_view(center, half_extent, delta, view.basis.x, half_size.x) \
				or _outside_view(center, half_extent, delta, view.basis.y, half_size.y)
		group.set_enabled(not outside)


static func _outside_view(center: Vector3, half_extent: Vector3, delta: Vector3,
		axis: Vector3, limit: float) -> bool:
	var mapped := center.dot(axis)
	var radius := axis.abs().dot(half_extent)
	var offset := axis.dot(delta)
	return (mapped-radius+minf(0.,offset) > limit
		or mapped+radius+maxf(0.,offset) < -limit)

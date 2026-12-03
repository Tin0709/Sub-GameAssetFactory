extends RefCounted


static func orthographic_height(camera: Camera3D, world_height: float) -> float:
	if camera == null or camera.projection != Camera3D.PROJECTION_ORTHOGONAL:
		return 0.0
	var basis := camera.global_basis
	var start := camera.global_position - basis.z * (camera.near + 1.0)
	var end := start + basis.y * world_height
	var span := camera.unproject_position(end) - camera.unproject_position(start)
	# Camera projections use logical viewport coordinates under canvas stretching.
	return camera.get_viewport().get_final_transform().basis_xform(span).length()

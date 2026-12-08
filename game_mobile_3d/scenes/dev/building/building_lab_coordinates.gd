extends PanelContainer

@onready var position_label: Label = $Margin/Readout/Position
@onready var aim_label: Label = $Margin/Readout/Aim
@onready var object_label: Label = $Margin/Readout/Object

func update_readout(camera: Camera3D, screen_point: Vector2, reviewer: CollisionObject3D) -> Dictionary:
	position_label.text = "Đứng     " + _format_position(reviewer.global_position)
	var hit := _trace_visible(camera, screen_point, reviewer)
	var prefix := "Ngắm     " if camera.projection == Camera3D.PROJECTION_PERSPECTIVE else "Con trỏ  "
	if hit.is_empty():
		aim_label.text = prefix + "—"
		object_label.text = ""
	else:
		aim_label.text = prefix + _format_position(hit["position"])
		object_label.text = hit["name"]
	return hit

func _trace_visible(camera: Camera3D, screen_point: Vector2, reviewer: CollisionObject3D) -> Dictionary:
	var origin := camera.project_ray_origin(screen_point)
	var direction := camera.project_ray_normal(screen_point)
	var query := PhysicsRayQueryParameters3D.create(origin, origin + direction * camera.far, 3)
	var excluded: Array[RID] = [reviewer.get_rid()]
	var space := reviewer.get_world_3d().direct_space_state
	while true:
		query.exclude = excluded
		var hit := space.intersect_ray(query)
		if hit.is_empty():
			return {}
		var object := hit["collider"] as Node3D
		if object != null and object.is_visible_in_tree():
			var mesh := object.get_parent() as GeometryInstance3D
			var object_name := String(mesh.name) if mesh != null else "Mặt đất"
			return {"position": hit["position"], "name": object_name, "object": object}
		excluded.append(hit["rid"])
	return {}

func _format_position(point: Vector3) -> String:
	return "X %.2f   Y %.2f   Z %.2f" % [snappedf(point.x, .01), snappedf(point.y, .01), snappedf(point.z, .01)]


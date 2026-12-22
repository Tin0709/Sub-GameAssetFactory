extends "res://scripts/mechanic_lab_step_up.gd"
## Evergreen has paired half-block risers. A 0.6 m capsule can stand
## on one 0.5 m tread with its round heel overhanging the previous step.
## Keep the normal Lab tests for ledges, furniture and full-block steps.
const TREAD := .5
const INSET := .145
var _stair := false


func _tread(space: PhysicsDirectSpaceState3D, edge: Vector3, normal: Vector3,
		margin: float, mask: int, exclude: Array[RID]) -> bool:
	var tangent := Vector3(-normal.z, 0., normal.x)
	for side in [0., -margin, margin]:
		var at := edge + tangent * float(side)
		for d in [.04, .44, .58]:
			var point := at - normal * float(d)
			if d > TREAD:
				point.y += TREAD
			var ray := _ray(space, point + Vector3.UP * .05, point - Vector3.UP * .05, mask, exclude)
			if ray.is_empty() or ray.normal.y < .99 or absf(ray.position.y - point.y) > .006:
				return false
	return true


func _probe(body: CharacterBody3D, direction: Vector3, delta: float, minimum: float, maximum: float) -> float:
	_stair = false
	var rise := super._probe(body, direction, delta, minimum, maximum)
	if rise > 0. or minimum > TREAD or maximum < TREAD:
		return rise
	var collision := body.get_node_or_null(_shape_path) as CollisionShape3D
	if not collision or collision.disabled or not collision.shape is CapsuleShape3D:
		return 0.
	var capsule := collision.shape as CapsuleShape3D
	if capsule.radius + INSET > TREAD - .01:
		return 0.
	var space := body.get_world_3d().direct_space_state
	var mask := body.collision_mask & 1
	var exclude: Array[RID] = [body.get_rid()]
	var feet := collision.global_position - Vector3.UP * capsule.height * .5
	var low := feet + Vector3.UP * .1
	var reach := capsule.radius + _approach_reach + .08 + body.velocity.length() * delta
	var hit := _ray(space, low, low + direction * (reach / .7), mask, exclude)
	if hit.is_empty() or hit.normal.y != 0. or hit.normal.dot(direction) > -.7:
		return 0.
	var normal: Vector3 = hit.normal
	var edge: Vector3 = hit.position
	var gap := (low - edge).dot(normal)
	if gap > reach:
		return 0.
	edge.y = snappedf(feet.y, TREAD) + TREAD
	rise = edge.y - feet.y
	if absf(rise - TREAD) > .015 or not _tread(space, edge, normal, capsule.radius, mask, exclude):
		return 0.
	var start := collision.global_transform
	start.origin += Vector3.UP * .021 + normal * .004
	if not _clear_sweep(space, capsule, start, Vector3.UP * rise, mask, exclude):
		return 0.
	start.origin += Vector3.UP * rise
	var across := direction * ((gap + INSET + .004) / -direction.dot(normal))
	if not _clear_sweep(space, capsule, start, across, mask, exclude):
		return 0.
	_stair = true
	_front_normal = normal
	_front_point = edge
	_support_y = edge.y
	_capsule_radius = capsule.radius
	_diagonal_landing = false
	return rise


func _still_supported(body: CharacterBody3D) -> bool:
	if not _stair:
		return super._still_supported(body)
	var p := body.global_position
	p.y = _support_y
	p -= _front_normal * (p - _front_point).dot(_front_normal)
	var exclude: Array[RID] = [body.get_rid()]
	_duration = .16
	return _tread(body.get_world_3d().direct_space_state, p, _front_normal, _capsule_radius * .5, body.collision_mask & 1, exclude)

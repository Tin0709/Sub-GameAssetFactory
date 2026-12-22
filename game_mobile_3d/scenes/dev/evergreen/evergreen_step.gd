extends "res://scripts/mechanic_lab_step_up.gd"
## Evergreen has paired half-block risers. A 0.6 m capsule can stand
## on one 0.5 m tread with its round heel overhanging the previous step.
## Keep the normal Lab tests for ledges, furniture and full-block steps.
const TREAD := .5
const INSET := .145
var doors: RefCounted
var _stair := false
var _down := Vector3.ZERO
var _lip := Vector3.ZERO
var _heel := 0.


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
	if hit.is_empty() or absf(hit.normal.y) > .01 or hit.normal.dot(direction) > -.7:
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
	# Limit the entire vector while rising. Otherwise the tangential
	# component keeps running against each riser and walks off the side.
	_diagonal_landing = true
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


# When running down a flight, follow the line tangent to the rounded foot
# at each lip. CharacterBody still performs the entire motion and collision.
# Require two half drops before entering. Never snap onto an arbitrary cliff.
func reset() -> void:
	_down = Vector3.ZERO
	super.reset()


func _support(space: PhysicsDirectSpaceState3D, at: Vector3, mask: int, exclude: Array[RID]) -> bool:
	var hit := _ray(space, at + Vector3.UP * .05, at - Vector3.UP * .05, mask, exclude)
	return not hit.is_empty() and hit.normal.y > .99 and absf(hit.position.y - at.y) < .008


# Keep the next foot position above the measured tread at all times.
func _descent(body: CharacterBody3D, heading: Vector3, delta: float) -> bool:
	var space := body.get_world_3d().direct_space_state
	var mask := body.collision_mask & 1
	var exclude: Array[RID] = [body.get_rid()]
	var feet := body.global_position
	if _down == Vector3.ZERO:
		var collision := body.get_node_or_null(_shape_path) as CollisionShape3D
		if not collision or collision.disabled or not collision.shape is CapsuleShape3D:
			return false
		var probe := feet + heading * .23
		if not _support(space, probe - Vector3.UP * TREAD, mask, exclude):
			return false
		var low := probe - Vector3.UP * .25
		var side := _ray(space, low, low - heading * .65, mask, exclude)
		if side.is_empty() or side.normal.dot(heading) < .7 or absf(side.normal.y) > .01:
			return false
		var edge: Vector3 = side.position
		edge.y = snappedf(feet.y, TREAD)
		if not _support(space, edge + side.normal * .72 - Vector3.UP, mask, exclude):
			return false
		_heel = (sqrt(2.) - 1.) * collision.shape.radius + .012
		_lip = edge
		_down = side.normal
	if heading.dot(_down) < .65 or body.velocity.dot(_down) <= .02:
		return false
	var planar := Vector3(body.velocity.x, 0., body.velocity.z).limit_length(4.75)
	var next := feet + planar * delta
	var run := (next - _lip).dot(_down)
	var depth := maxf(0., run - _heel)
	var row := floorf(depth / TREAD)
	var sample := next + _down * (row * TREAD + .24 - run)
	sample.y = _lip.y - (row + 1.) * TREAD
	var y := _lip.y - depth
	if not _support(space, sample, mask, exclude):
		# The landing continues at the height of the last tread.
		if row < 1. or not _support(space, sample + Vector3.UP * TREAD, mask, exclude):
			return false
		y = sample.y + TREAD
	if absf(y - feet.y) > .22 or run < -.3:
		return false
	body.velocity = planar
	body.velocity.y = minf(0., (y - feet.y) / delta)
	active = true
	return true


func before_move(body: CharacterBody3D, intent: Vector3, delta: float, enabled: bool,
		minimum: float, maximum: float, duration: float) -> bool:
	if doors and enabled and not active and body.is_on_floor() and not intent.is_zero_approx():
		doors.guide(body, intent)
	var descending := _down != Vector3.ZERO
	if enabled and delta > 0. and intent.length_squared() >= MIN_ENTRY_INPUT * MIN_ENTRY_INPUT \
			and body.velocity.y <= 0. and (descending or (not active and body.is_on_floor())):
		if _descent(body, intent.normalized(), delta):
			return true
	if _down != Vector3.ZERO:
		reset()
	return super.before_move(body, intent, delta, enabled, minimum, maximum, duration)


func after_move(body: CharacterBody3D, snap_to_top := false) -> void:
	if _down == Vector3.ZERO:
		super.after_move(body, snap_to_top)
	elif body.is_on_floor() and (_lip.y - body.global_position.y) > .9:
		reset()

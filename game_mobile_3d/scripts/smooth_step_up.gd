extends RefCounted
## Collision-probed, controlled ascent. Never writes the root transform or a pose.
const APPROACH_RELEASE_PROGRESS := 0.66
const MAX_STEP_TRANSFER_SECONDS := 1.25
const MIN_STEP_TRANSFER_SPEED := 0.08
const MIN_DIAGONAL_ENTRY_CLEARANCE := 0.025

var active := false
var _elapsed := 0.0
var _duration := 0.32
var _start_y := 0.0
var _target_y := 0.0
var _entry_direction := Vector3.ZERO
var _front_normal := Vector3.ZERO
var _front_point := Vector3.ZERO
var _support_y := 0.0
var _capsule_radius := 0.3
var _grounded_frames := 0
var _has_last_position := false
var _last_position := Vector3.ZERO
var _shape_path: NodePath
var _continuation_radius_scale: float
var _approach_reach: float
var _entry_clearance := 0.0
var _allow_diagonal_landing: bool
var _diagonal_landing := false

func _init(shape_path := ^"CollisionShape3D", continuation_radius_scale := 1.0, approach_reach := 0.0, allow_diagonal_landing := false) -> void:
	_shape_path = shape_path
	_continuation_radius_scale = continuation_radius_scale
	_approach_reach = approach_reach
	_allow_diagonal_landing = allow_diagonal_landing

func reset() -> void:
	active = false
	_elapsed = 0.0
	_grounded_frames = 0
	_has_last_position = false

func _cancel(body: CharacterBody3D) -> void:
	if active: body.velocity.y = minf(0.0, body.velocity.y)
	reset()

func before_move(body: CharacterBody3D, intent: Vector3, delta: float, enabled: bool, minimum: float, maximum: float, duration: float) -> bool:
	if _has_last_position and body.global_position.distance_to(_last_position) > maxf(0.5, body.velocity.length() * delta * 3.0):
		_cancel(body)
	if not enabled or intent.is_zero_approx():
		_cancel(body)
		return false
	# The landing corridor was validated for entry direction. A substantial turn
	# ends that ascent immediately instead of lifting over an unvalidated edge.
	if active and intent.normalized().dot(_entry_direction) < 0.9:
		_cancel(body)
		return false
	if active and _elapsed > _duration + 0.5:
		# A slow analog approach can take longer to put the capsule centre
		# over the lip. Extend only while the centre is still moving in.
		var transferring := _approach_reach > 0.0 and _elapsed < MAX_STEP_TRANSFER_SECONDS \
			and body.global_position.y >= _target_y - 0.02 \
			and body.get_real_velocity().dot(_front_normal) < -MIN_STEP_TRANSFER_SPEED
		if not transferring:
			_cancel(body)
			return false
	if body.is_on_floor(): _grounded_frames += 1
	else: _grounded_frames = 0
	if not active:
		if _grounded_frames < 2: return false
		var movement := Vector3(body.velocity.x, 0.0, body.velocity.z)
		if movement.length() < 0.05: return false
		var rise := _probe(body, movement.normalized(), delta, minimum, maximum)
		if rise <= 0.0: return false
		active = true
		_elapsed = 0.0
		_start_y = body.global_position.y
		_target_y = _start_y + rise
		_entry_direction = movement.normalized()
		_duration = clampf(duration, 0.16, 0.6)
		var entry_distance := (body.global_position - _front_point).dot(_front_normal)
		_entry_clearance = maxf(0.0, entry_distance - _capsule_radius - body.safe_margin * 2.0)
	if not _still_supported(body):
		_cancel(body)
		return false
	_elapsed += delta
	var progress := clampf(_elapsed / _duration, 0.0, 1.0)
	var desired_y := lerpf(_start_y, _target_y, smoothstep(0.0, 1.0, progress))
	var maximum_speed := (_target_y - _start_y) * 1.5 / _duration
	body.velocity.y = clampf((desired_y - body.global_position.y) / maxf(delta, 0.001), 0.0, maximum_speed)
	if _approach_reach > 0.0 and _entry_clearance > 0.001:
		_limit_approach(body, progress, delta)
	return true

func _limit_approach(body: CharacterBody3D, progress: float, delta: float) -> void:
	var remaining_height := _target_y - (body.global_position.y + body.velocity.y * delta)
	if remaining_height <= 0.002:
		return
	# Hold some room for forward travel while lifting. Once the rounded
	# base reaches the lip, its shrinking cross section frees that room.
	var rounded_height := clampf(_capsule_radius - remaining_height, 0.0, _capsule_radius)
	var rim := sqrt(maxf(0.0, _capsule_radius * _capsule_radius - rounded_height * rounded_height))
	var remaining := 1.0 - minf(1.0, progress / APPROACH_RELEASE_PROGRESS)
	var reserve := _entry_clearance * remaining * (0.5 + remaining * 0.5)
	var distance := (body.global_position - _front_point).dot(_front_normal)
	var max_inward_speed := maxf(0.0, distance - rim - reserve - body.safe_margin * 2.0) / delta
	var inward_speed := -body.velocity.dot(_front_normal)
	if _diagonal_landing and inward_speed > max_inward_speed:
		# Slowing only the normal component can carry a diagonal run off the
		# side of a block before the capsule has risen past its front face.
		var fraction := max_inward_speed / inward_speed
		body.velocity.x *= fraction
		body.velocity.z *= fraction
		return
	body.velocity += maxf(0.0, inward_speed - max_inward_speed) * _front_normal

func after_move(body: CharacterBody3D, snap_to_top := false) -> void:
	if active and body.global_position.y >= _target_y - 0.02:
		# Wait for the capsule centre to cross the riser before snapping.
		# Snapping to the rounded capsule contact at the lip creates a
		# false ramp, which can launch the body upward on the next move.
		if not snap_to_top or (body.global_position - _front_point).dot(_front_normal) <= -0.01:
			if snap_to_top:
				body.apply_floor_snap()
			if body.is_on_floor():
				reset()
	_last_position = body.global_position
	_has_last_position = true

func _ray(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3, mask: int, exclude: Array[RID]) -> Dictionary:
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, mask, exclude))

func _clear_sweep(space: PhysicsDirectSpaceState3D, shape: Shape3D, transform: Transform3D, motion: Vector3, mask: int, exclude: Array[RID]) -> bool:
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = transform
	query.motion = motion
	query.collision_mask = mask
	query.exclude = exclude
	query.margin = 0.001
	if not space.intersect_shape(query, 1).is_empty(): return false
	if motion.is_zero_approx(): return true
	var fraction := space.cast_motion(query)
	return fraction.size() == 2 and fraction[0] >= 0.999

func _supported(space: PhysicsDirectSpaceState3D, point: Vector3, direction: Vector3, radius: float, minimum_normal_y: float, mask: int, exclude: Array[RID]) -> bool:
	var side := Vector3(-direction.z, 0.0, direction.x)
	var offsets: Array[Vector3] = [Vector3.ZERO]
	for index in 8:
		var angle := float(index) * TAU / 8.0
		offsets.append((direction * cos(angle) + side * sin(angle)) * (radius + 0.025))
	for offset in offsets:
		var sample := point + offset
		var support := _ray(space, sample + Vector3.UP * 0.06, sample - Vector3.UP * 0.06, mask, exclude)
		if support.is_empty() or support.normal.y < minimum_normal_y or absf(support.position.y - point.y) > 0.04:
			return false
	return true

func _still_supported(body: CharacterBody3D) -> bool:
	# Revalidate the footprint directly above the current XZ position. While the
	# body is outside the face, project it just far enough into the accepted top.
	# This detects small analog steering and glancing drift before continuing rise.
	var candidate := Vector3(body.global_position.x, _support_y, body.global_position.z)
	var signed_distance := (candidate - _front_point).dot(_front_normal)
	var inset := _capsule_radius + 0.06
	if signed_distance > -inset:
		var inside := signed_distance + inset
		if _diagonal_landing:
			candidate += _entry_direction * (inside / -_entry_direction.dot(_front_normal))
		else:
			candidate -= _front_normal * inside
	var exclude: Array[RID] = [body.get_rid()]
	# The full landing area is checked at entry. A smaller central footprint
	# tolerates rounding the corner of a block while transferring to its top.
	var radius := _capsule_radius * _continuation_radius_scale
	return _supported(body.get_world_3d().direct_space_state, candidate, _entry_direction, radius, cos(body.floor_max_angle), body.collision_mask & 1, exclude)

func _probe(body: CharacterBody3D, direction: Vector3, delta: float, minimum: float, maximum: float) -> float:
	var collision := body.get_node_or_null(_shape_path) as CollisionShape3D
	if collision == null or collision.disabled or maximum < minimum: return 0.0
	var capsule := collision.shape as CapsuleShape3D
	if capsule == null: return 0.0
	var space := body.get_world_3d().direct_space_state
	var mask := body.collision_mask & 1 # Static world only; enemies are not steps.
	var exclude: Array[RID] = [body.get_rid()]
	var feet := collision.global_position - Vector3.UP * capsule.height * 0.5
	var speed := Vector2(body.velocity.x, body.velocity.z).length()
	# A center ray needs a longer reach on diagonal/glancing approaches. Gate the
	# result by distance to its plane so this never starts a climb at a distance.
	var reach := (capsule.radius + _approach_reach) / 0.25 + speed * delta + 0.08
	var low := feet + Vector3.UP * maxf(0.04, minimum * 0.5)
	var front := _ray(space, low, low + direction * reach, mask, exclude)
	if front.is_empty() or absf(front.normal.y) > 0.2 or front.normal.dot(direction) > -0.25: return 0.0
	var approach: float = -front.normal.dot(direction)
	var distance_to_plane: float = absf((front.position - low).dot(front.normal))
	if distance_to_plane > capsule.radius + speed * delta * approach + 0.08 + _approach_reach: return 0.0
	var inset := capsule.radius + 0.06
	var landing: Vector3 = front.position - front.normal * inset
	var floor_normal_minimum := cos(body.floor_max_angle)
	var rise := _landing_rise(space, landing, feet.y, direction, capsule.radius, minimum, maximum, floor_normal_minimum, mask, exclude)
	var diagonal := rise == 0.0 and _allow_diagonal_landing and approach < 0.999 \
		and distance_to_plane > capsule.radius + MIN_DIAGONAL_ENTRY_CLEARANCE
	if diagonal:
		# The normal inset can miss the standing area when entering near a
		# corner. Test the point the player's current heading actually reaches.
		landing = front.position + direction * (inset / approach)
		rise = _landing_rise(space, landing, feet.y, direction, capsule.radius, minimum, maximum, floor_normal_minimum, mask, exclude)
	if rise <= 0.0: return 0.0
	landing.y = feet.y + rise
	# Full capsule headroom in the current rise and across the top. A tiny backward
	# query offset avoids treating existing wall contact as headroom obstruction.
	var start := collision.global_transform
	start.origin += Vector3.UP * 0.025 - direction * 0.003
	if not _clear_sweep(space, capsule, start, Vector3.UP * rise, mask, exclude): return 0.0
	var high := collision.global_transform
	high.origin += Vector3.UP * (rise + 0.025)
	var across := Vector3(landing.x - feet.x, 0.0, landing.z - feet.z)
	if not _clear_sweep(space, capsule, high, across, mask, exclude): return 0.0
	var finish := collision.global_transform
	finish.origin += landing - feet + Vector3.UP * 0.025
	if not _clear_sweep(space, capsule, finish, Vector3.ZERO, mask, exclude): return 0.0
	_front_normal = Vector3(front.normal.x, 0.0, front.normal.z).normalized()
	_front_point = front.position
	_support_y = landing.y
	_capsule_radius = capsule.radius
	_diagonal_landing = diagonal
	return rise

func _landing_rise(space: PhysicsDirectSpaceState3D, landing: Vector3, feet_y: float,
		direction: Vector3, radius: float, minimum: float, maximum: float,
		floor_normal_minimum: float, mask: int, exclude: Array[RID]) -> float:
	var top := _ray(space, Vector3(landing.x, feet_y + maximum + 0.04, landing.z),
		Vector3(landing.x, feet_y + minimum - 0.01, landing.z), mask, exclude)
	if top.is_empty() or top.normal.y < floor_normal_minimum: return 0.0
	var rise: float = top.position.y - feet_y
	if rise < minimum - 0.002 or rise > maximum: return 0.0
	landing.y = top.position.y
	if not _supported(space, landing, direction, radius, floor_normal_minimum, mask, exclude): return 0.0
	return rise

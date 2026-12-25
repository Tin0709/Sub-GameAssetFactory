extends "res://scripts/mechanic_lab_step_up.gd"
## Pine Valley. Reuse the lab's clearance sweeps, footprint tests and step limit.
## Only ordinary, supported ledge transfers stay on the ground gait.
var _down := false
var _eligible := false
var _lip_y := -INF
var _max_drop := 0.0
var _fall_speed := 0.0
var _fall_age := 0.0
var _approach_speed := 0.0

func reset() -> void:
	super.reset()
	_down = false
	_fall_speed = 0.0
	_fall_age = 0.0

func before_move(body: CharacterBody3D, intent: Vector3, delta: float, enabled: bool,
		minimum: float, maximum: float, duration: float) -> bool:
	_max_drop = maximum
	_eligible = body._jump_stage.is_empty() and not body.combo.active() and body.has_ground_support()
	if _down:
		# A released direction may stop horizontal travel, not the descent.
		if not body._jump_stage.is_empty() or body.combo.active() or body.velocity.y > 0.0:
			reset()
			return false
		# The actor normally restores end-of-tick velocity after its midpoint
		# sweep, but deliberately skips that correction for controlled steps.
		var dv: float = body.gravity * delta
		body.velocity.y = -(_fall_speed + dv * 0.5)
		_fall_speed += dv
		_fall_age += delta
		return true
	if not active:
		_approach_speed = Vector2(body.velocity.x, body.velocity.z).length()
		# Start early enough to travel forward during the lift instead of
		# braking against the vertical face and restarting at the very top.
		_approach_reach = clampf(_approach_speed * 0.125 - 0.18, 0.075, 0.68)
	var was_lifting := active
	var lifting := super.before_move(body, intent, delta, enabled, minimum, maximum, duration)
	# Releasing or reversing input can interrupt a rise before the heel
	# clears the face. Return to the floor using the same short drop rule.
	if was_lifting and not lifting and body._jump_stage.is_empty() and not body.combo.active():
		_eligible = true
		_lip_y = body.global_position.y
		return false
	if _eligible and (body.get_floor_normal().y > 0.999 or not is_finite(_lip_y)):
		_lip_y = body.global_position.y
	return lifting

func _probe(body: CharacterBody3D, direction: Vector3, delta: float, minimum: float, maximum: float) -> float:
	var rise := super._probe(body, direction, delta, minimum, maximum)
	if rise <= 0.0:
		return 0.0
	# A low curb needs less lead than a full block, especially at a glancing angle.
	var inward := maxf(0.0, -body.velocity.dot(_front_normal))
	var lead := inward * (delta + lerpf(0.045, 0.105, smoothstep(0.18, 0.9, rise)))
	if (body.global_position - _front_point).dot(_front_normal) > _capsule_radius + 0.08 + lead:
		return 0.0
	return rise

func _supported(space: PhysicsDirectSpaceState3D, point: Vector3, direction: Vector3,
		radius: float, minimum_normal_y: float, mask: int, exclude: Array[RID]) -> bool:
	if super._supported(space, point, direction, radius, minimum_normal_y, mask, exclude):
		return true
	# At a convex edge the outer heel can overhang a perfectly solid block.
	# Validate an entire footprint just inside the same cell. A narrow post
	# cannot pass. Keep the actual capsule and its swept path unchanged.
	var block := preload("basin.gd").B
	var pad := radius + 0.032
	var origin := Vector2(point.x, point.z)
	var center := ((origin / block).floor() + Vector2.ONE * 0.5) * block
	var inset := Vector2.ONE * (block * 0.5 - pad)
	var inside := origin.clamp(center - inset, center + inset)
	if inside.distance_squared_to(origin) > pad * pad + 0.0001:
		return false
	return super._supported(space, Vector3(inside.x, point.y, inside.y), direction,
			radius, minimum_normal_y, mask, exclude)

func _still_supported(body: CharacterBody3D) -> bool:
	if _elapsed == 0.0:
		var scale := smoothstep(0.18, 1.0, _target_y - _start_y)
		_duration = lerpf(0.115, 0.235, scale) + 0.035 * (1.0 - smoothstep(2.0, 7.0, _approach_speed))
	return super._still_supported(body)

func _limit_approach(body: CharacterBody3D, progress: float, delta: float) -> void:
	# Reserve the last part of the approach for when the heel clears the lip.
	# Slow both axes together at a corner so the validated heading stays valid.
	var distance := (body.global_position - _front_point).dot(_front_normal)
	var remaining := maxf(0.0, _target_y - body.global_position.y - body.velocity.y * delta)
	if remaining <= 0.002:
		return
	var heel := maxf(0.0, _capsule_radius - remaining)
	var rim := sqrt(maxf(0.0, _capsule_radius * _capsule_radius - heel * heel))
	var reserve := _entry_clearance * maxf(0.0, 1.0 - progress / 0.78)
	var limit := maxf(0.0, distance - rim - reserve - body.safe_margin * 2.0) / delta
	var inward := -body.velocity.dot(_front_normal)
	if inward <= limit:
		return
	if _diagonal_landing:
		body.velocity.x *= limit / inward
		body.velocity.z *= limit / inward
	else:
		body.velocity += (inward - limit) * _front_normal

func after_move(body: CharacterBody3D, snap_to_top := false) -> void:
	if not _down:
		super.after_move(body, snap_to_top)
		if active or not _eligible:
			return
	if body.is_on_floor():
		if _down:
			reset()
		return
	# Probe only on loss of support and during the short transfer. Checking
	# from the original lip prevents a cliff from becoming a series of drops.
	if body.velocity.y > 0.0 or _fall_age > 0.30 or not _has_tread(body):
		reset()
		return
	active = true
	_down = true
	body.velocity.y = -_fall_speed

func _has_tread(body: CharacterBody3D) -> bool:
	if not is_finite(_lip_y):
		return false
	var feet := body.global_position
	var end := Vector3(feet.x, _lip_y - _max_drop, feet.z)
	if feet.y <= end.y:
		return false
	var hit := _ray(body.get_world_3d().direct_space_state, feet + Vector3.UP * 0.025,
		end, body.collision_mask & 1, [body.get_rid()])
	return not hit.is_empty() and hit.normal.y >= cos(body.floor_max_angle)

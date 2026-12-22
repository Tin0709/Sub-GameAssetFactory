extends "res://scripts/mechanic_lab_zombie.gd"
## Benchmark only. Measure the original decision functions and leave the
## physics, animation, contact order and crowd retry schedule untouched.

const RETRY_TYPES := [&"no_peer", &"single", &"pair", &"multiple"]
static var living_us := 0
static var corpse_us := 0
static var sight_us := 0
static var steering_us := 0
static var detour_us := 0
static var collision_us := 0
static var pose_us := 0
static var retry_us := 0
static var sight_samples := 0
static var path_samples := 0
static var held := 0
static var packed_saved := 0
# Count contact sets created this phase, including those never reused.
# Successful deferrals are a lower bound on full checks of secondary peers.
static var pack_phase := 0
static var pack_uses := PackedInt64Array([0, 0, 0, 0, 0, 0, 0, 0])
var _pack_phase := -1
var _pack_uses := 0
static var attempts := PackedInt64Array([0, 0, 0, 0])
static var stationary := PackedInt64Array([0, 0, 0, 0])
static var forward := PackedInt64Array([0, 0, 0, 0])
static var released := PackedInt64Array([0, 0, 0, 0])
static var retry_motion_us := PackedInt64Array([0, 0, 0, 0])
static var pinned_motion_us := PackedInt64Array([0, 0, 0, 0])
static var tick_retries := Vector3i.ZERO # attempts, movement Âµs, still blocked under 1 mm Âµs
static var movement_steps := 0
static var movement_us := 0
static var slide_limit_steps := 0
static var slide_limit_us := 0
static var blocker_us := 0
static var floor_recovery_us := 0
static var rebound_us := 0
var _retry_type := -1
var _retry_heading := Vector3.ZERO
var _retry_motion_us := 0

static func reset_tick() -> void:
	living_us = 0
	corpse_us = 0
	sight_us = 0
	steering_us = 0
	detour_us = 0
	collision_us = 0
	pose_us = 0
	retry_us = 0
	tick_retries = Vector3i.ZERO

static func reset_phase() -> void:
	reset_tick()
	movement_steps = 0
	movement_us = 0
	slide_limit_steps = 0
	slide_limit_us = 0
	blocker_us = 0
	floor_recovery_us = 0
	rebound_us = 0
	sight_samples = 0
	path_samples = 0
	held = 0
	packed_saved = 0
	pack_phase += 1
	pack_uses.fill(0)
	attempts.fill(0)
	stationary.fill(0)
	forward.fill(0)
	released.fill(0)
	retry_motion_us.fill(0)
	pinned_motion_us.fill(0)

static func retry_counts() -> Dictionary:
	var counts := {}
	for i in RETRY_TYPES.size():
		counts[RETRY_TYPES[i]] = {
			"attempts": attempts[i], "under_1mm": stationary[i],
			"forward_1mm": forward[i], "no_longer_blocked": released[i],
			"motion_us": retry_motion_us[i], "still_blocked_under_1mm_us": pinned_motion_us[i],
		}
	counts.multiple["sets_by_deferrals_0_to_7plus"] = Array(pack_uses)
	return counts

func _update_target_sight(delta: float, sample_ai: bool, position_now: Vector3, current_clip: StringName) -> void:
	var start := Time.get_ticks_usec()
	super._update_target_sight(delta, sample_ai, position_now, current_clip)
	sight_us += Time.get_ticks_usec() - start
	sight_samples += 1

func _chase_velocity(delta: float, in_lab: bool, sample_ai: bool,
		position_now: Vector3, current_clip: StringName) -> Vector3:
	var start := Time.get_ticks_usec()
	var travel := super._chase_velocity(delta, in_lab, sample_ai, position_now, current_clip)
	steering_us += Time.get_ticks_usec() - start
	return travel

func _chase_detour_velocity(offset: Vector3, target_distance: float, stop_distance: float,
		delta: float, sample_ai: bool) -> Vector3:
	var start := Time.get_ticks_usec()
	var travel := super._chase_detour_velocity(offset, target_distance, stop_distance, delta, sample_ai)
	detour_us += Time.get_ticks_usec() - start
	path_samples += 1
	return travel

func _wait_for_walk_retry(destination: Vector3) -> bool:
	var start := Time.get_ticks_usec()
	var wait := super._wait_for_walk_retry(destination)
	retry_us += Time.get_ticks_usec() - start
	if wait:
		held += 1
		if _pack_phase == pack_phase:
			_record_pack_wait()
		if _packed_repeats >= 2:
			var stride := maxi(1, roundi(Engine.physics_ticks_per_second / PACKED_WALK_RETRY_HZ))
			if Engine.get_physics_frames() % stride == _crowd_slot % stride:
				packed_saved += 1
		return true
	_retry_heading = velocity.slide(Vector3.UP).normalized()
	if _blocking_zombie_id == 0:
		_retry_type = 0
	elif not _other_walk_blockers.is_empty():
		_retry_type = 3
	elif _blocking_peer_id != 0:
		_retry_type = 2
	else:
		_retry_type = 1
	return false

func _physics_process(delta: float) -> void:
	_retry_type = -1
	_retry_motion_us = 0
	var dead_at_entry := health <= 0
	var started := Time.get_ticks_usec()
	super._physics_process(delta)
	if dead_at_entry:
		corpse_us += Time.get_ticks_usec() - started
	else:
		living_us += Time.get_ticks_usec() - started
	if _retry_type >= 0:
		record_retry(_retry_type, _retry_motion_us, get_position_delta().slide(Vector3.UP), _retry_heading, _blocked_walk)

# Charge the native movement and contact bookkeeping to the group that
# triggered this retry, even if this step released it or found a new peer.
static func record_retry(kind: int, elapsed: int, motion: Vector3, heading: Vector3, blocked: bool) -> void:
	var short := motion.length_squared() < 0.001 * 0.001
	var pinned := elapsed if short and blocked else 0
	attempts[kind] += 1
	stationary[kind] += int(short)
	forward[kind] += int(motion.dot(heading) >= 0.001)
	released[kind] += int(not blocked)
	retry_motion_us[kind] += elapsed
	pinned_motion_us[kind] += pinned
	tick_retries += Vector3i(1, elapsed, pinned)

static func movement_counts() -> Dictionary:
	# The slide-limit subset includes the same helpers as the total. The
	# remainder includes move_and_slide, dispatch and other step logic.
	return {
		"steps": movement_steps, "total_us": movement_us,
		"at_slide_limit": slide_limit_steps, "at_slide_limit_us": slide_limit_us,
		"blocker_us": blocker_us, "floor_recovery_us": floor_recovery_us, "rebound_us": rebound_us,
		"remaining_us": movement_us - blocker_us - floor_recovery_us - rebound_us,
	}

func _update_walk_blocker(destination: Vector3) -> void:
	var start := Time.get_ticks_usec()
	super._update_walk_blocker(destination)
	blocker_us += Time.get_ticks_usec() - start
	_pack_phase = -1
	if _blocking_zombie_id != 0 and not _other_walk_blockers.is_empty():
		_start_pack_sample()

func _start_pack_sample() -> void:
	_pack_phase = pack_phase
	_pack_uses = 0
	pack_uses[0] += 1

func _record_pack_wait() -> void:
	if _pack_uses < 7:
		pack_uses[_pack_uses] -= 1
		_pack_uses += 1
		pack_uses[_pack_uses] += 1

func _recover_crowd_floor(planted: bool) -> void:
	var start := Time.get_ticks_usec()
	super._recover_crowd_floor(planted)
	floor_recovery_us += Time.get_ticks_usec() - start

func _limit_peer_rebound(position_now: Vector3, travel: Vector3, delta: float) -> void:
	var start := Time.get_ticks_usec()
	super._limit_peer_rebound(position_now, travel, delta)
	rebound_us += Time.get_ticks_usec() - start

func _resolve_live_step(position_now: Vector3, travel: Vector3, delta: float, walking: bool,
		crowd: bool, in_lab: bool, crowd_walking: bool, destination: Vector3) -> void:
	var start := Time.get_ticks_usec()
	super._resolve_live_step(position_now, travel, delta, walking, crowd, in_lab, crowd_walking, destination)
	_retry_motion_us = Time.get_ticks_usec() - start
	collision_us += _retry_motion_us
	movement_steps += 1
	movement_us += _retry_motion_us
	if get_slide_collision_count() >= max_slides:
		slide_limit_steps += 1
		slide_limit_us += _retry_motion_us

func _advance_live_pose(delta: float, travel: Vector3, in_lab: bool, crowd: bool,
		was_grounded: bool, pushed: bool) -> void:
	var start := Time.get_ticks_usec()
	super._advance_live_pose(delta, travel, in_lab, crowd, was_grounded, pushed)
	pose_us += Time.get_ticks_usec() - start

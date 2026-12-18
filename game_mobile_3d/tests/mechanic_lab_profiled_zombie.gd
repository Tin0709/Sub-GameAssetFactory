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
static var attempts := PackedInt64Array([0, 0, 0, 0])
static var stationary := PackedInt64Array([0, 0, 0, 0])
static var forward := PackedInt64Array([0, 0, 0, 0])
static var released := PackedInt64Array([0, 0, 0, 0])
var _retry_type := -1
var _retry_heading := Vector3.ZERO

static func reset_tick() -> void:
	living_us = 0
	corpse_us = 0
	sight_us = 0
	steering_us = 0
	detour_us = 0
	collision_us = 0
	pose_us = 0
	retry_us = 0

static func reset_phase() -> void:
	reset_tick()
	sight_samples = 0
	path_samples = 0
	held = 0
	packed_saved = 0
	attempts.fill(0)
	stationary.fill(0)
	forward.fill(0)
	released.fill(0)

static func retry_counts() -> Dictionary:
	var counts := {}
	for i in RETRY_TYPES.size():
		counts[RETRY_TYPES[i]] = {
			"attempts": attempts[i], "under_1mm": stationary[i],
			"forward_1mm": forward[i], "no_longer_blocked": released[i],
		}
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
	var dead_at_entry := health <= 0
	var started := Time.get_ticks_usec()
	super._physics_process(delta)
	if dead_at_entry:
		corpse_us += Time.get_ticks_usec() - started
	else:
		living_us += Time.get_ticks_usec() - started
	if _retry_type >= 0:
		attempts[_retry_type] += 1
		var motion := get_position_delta().slide(Vector3.UP)
		stationary[_retry_type] += int(motion.length_squared() < 0.001 * 0.001)
		forward[_retry_type] += int(motion.dot(_retry_heading) >= 0.001)
		released[_retry_type] += int(not _blocked_walk)

func _resolve_live_step(position_now: Vector3, travel: Vector3, delta: float, walking: bool,
		crowd: bool, in_lab: bool, crowd_walking: bool, destination: Vector3) -> void:
	var start := Time.get_ticks_usec()
	super._resolve_live_step(position_now, travel, delta, walking, crowd, in_lab, crowd_walking, destination)
	collision_us += Time.get_ticks_usec() - start

func _advance_live_pose(delta: float, travel: Vector3, in_lab: bool, crowd: bool,
		was_grounded: bool, pushed: bool) -> void:
	var start := Time.get_ticks_usec()
	super._advance_live_pose(delta, travel, in_lab, crowd, was_grounded, pushed)
	pose_us += Time.get_ticks_usec() - start

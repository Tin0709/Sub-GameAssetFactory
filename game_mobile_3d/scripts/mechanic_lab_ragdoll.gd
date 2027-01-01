extends "res://scenes/dev/zombie_death_physics/ragdoll.gd"

enum StaggerRollContact { FORECAST, ARM, HEAD }

# A packed rig has one bone order and bind pose. Keep only values here:
# bodies, modifier state and animated poses always belong to one actor.
class SkinBinding:
	var names: Array[String] = []
	var bone_ids: Array[int] = []
	var body_to_bone: Array[Transform3D] = []

	func bind(bodies: Dictionary) -> void:
		names.assign(bodies.keys())
		names.sort_custom(func(a: String, b: String):
			return bodies[a].get_bone_id() < bodies[b].get_bone_id())
		for name in names:
			var body: PhysicalBone3D = bodies[name]
			bone_ids.append(body.get_bone_id())
			body_to_bone.append(body.body_offset.affine_inverse())
		names.make_read_only()
		bone_ids.make_read_only()
		body_to_bone.make_read_only()

class CorpseSkinInterpolation extends SkeletonModifier3D:
	var bodies: Array[PhysicalBone3D] = []
	var bone_ids: Array[int]
	var body_to_bone: Array[Transform3D]

	func _process_modification_with_delta(_delta: float) -> void:
		if Engine.is_in_physics_frame():
			return
		var skeleton := get_skeleton()
		var local_from_world := skeleton.global_transform.affine_inverse()
		for i in bodies.size():
			var pose := local_from_world * bodies[i].get_global_transform_interpolated() * body_to_bone[i]
			skeleton.set_bone_global_pose(bone_ids[i], pose)

const DEEP_CONTACT_LIFT_START := 0.10
const DEEP_CONTACT_LIFT_FULL := 0.112
const DEEP_CONTACT_SHARED_LIFT := 0.065
const EARLY_FLOOR_LIFT_START := 0.065
const EARLY_FLOOR_LIFT_FULL := 0.095
const EARLY_FLOOR_SHARED_LIFT := 0.045
const EARLY_FLOOR_LIFT_BLEND_END := 0.16
const HEAD_ROLL_LIFT_BLEND_START := 0.28
const HEAD_ROLL_LIFT_BLEND_END := 0.65
const LOCAL_FLOOR_LIFT_START := 0.057
const LOCAL_FLOOR_LIFT_FULL := 0.066
const LOCAL_FLOOR_SHARED_LIFT := 0.033
const FLOOR_CONTACT_GAP_DEPTH := 0.10
const EARLY_FLOOR_WALL_LOOKAHEAD := 5.0 / 60.0
const HANDOFF_TERRAIN_MASK := 1
const TUNED_LAUNCH_MIN_MULTIPLIER := 2.0
const DEFAULT_LAUNCH_SPEED_LIMIT := 24.0
const TUNED_LAUNCH_SPEED_LIMIT := 38.0
const TUNED_BABY_LAUNCH_SPEED_LIMIT := 32.0
const TUNED_LAUNCH_CLEARANCE := 1.0
const TUNED_LAUNCH_LOOKAHEAD := 0.25
const WALL_HANDOFF_RECOVERY_SECONDS := 0.12
const WALL_CHEST_MAX_SHIFT := 0.03
const WALL_ARM_REBOUND_MAX_SHIFT := 0.045
const WALL_ARM_HANDOFF_MAX_SHIFT := 0.06
const WALL_ARM_HANDOFF_MIN_GAP := 3.5 * SOURCE_ANCHOR_TOLERANCE
const ORDINARY_WALL_SHOULDER_MIN_GAP := 2.5 * SOURCE_ANCHOR_TOLERANCE
const WALL_NECK_BRACE_MIN_GAP := 2.5 * SOURCE_ANCHOR_TOLERANCE
const WALL_NECK_LANDING_BLEND_END := 0.5
const WALL_SHOULDER_SLIDE_WINDOW := 5.0 / 60.0
const STAGGER_SHOULDER_TANGENT_FIT := 0.6
const STAGGER_CORNER_TANGENT_FIT := 0.8
const UNSHIFTED_STAGGER_SHOULDER_FIT := 0.55
const BRACED_STAGGER_SHOULDER_FIT := 0.7
const BRACED_STAGGER_MIN_WALL_SLIDE := 0.30
const SHALLOW_STAGGER_VERTICAL_FIT := 0.60
const SHALLOW_STAGGER_HORIZONTAL_FIT := 0.33
const EMBEDDED_STAGGER_SHOULDER_FIT := 0.40
const EMBEDDED_STAGGER_DIRECT_HORIZONTAL_FIT := 0.30
const EMBEDDED_STAGGER_WALL_CLEARANCE := 0.014
const STAGGER_BRACE_TANGENT_FIT := 0.30
const STAGGER_BRACE_OVERLAP := 3.0 * PROJECTION_COLLISION_MARGIN
const STAGGER_FLOOR_PREDICTION_PASSES := 2
const STAGGER_WALL_ROLL_LOOKAHEAD := 0.13
const STAGGER_WALL_ROLL_SHARED_LIFT := 0.018
const STAGGER_WALL_ROLL_GLANCING_DOT := 0.40
const STAGGER_WALL_ROLL_FAST_DESCENT := -3.0
const STAGGER_WALL_ROLL_NEAR_CONTACT := 0.012
const STAGGER_WALL_ROLL_CONTACT_HOLD_FRAMES := 3
const STAGGER_WALL_ROLL_SAME_FACE_DOT := 0.98
const STAGGER_WALL_BRACE_SECONDS := 0.08
const STAGGER_WALL_BRACE_MAX_VERTICAL_SPEED := 0.48
const STAGGER_WALL_BRACE_HEAD_HEIGHT := 0.17
const STAGGER_WALL_BRACE_HEAD_FRICTION_SCALE := 0.30
const STAGGER_FLOOR_ANCHOR_LIFT_SHARE := 0.10
const STAGGER_FLOOR_ANCHOR_MAX_TURN := 0.18
const STAGGER_BRACED_FOOT_OVERLAP := 0.026
const STAGGER_BRACED_HIP_MIN_FALL_SPEED := 0.60
const STAGGER_SLIP_DELAY := 22.0 / 60.0
const WALL_RELEASE_END := 0.70
const WALL_RELEASE_MAX_SPEED := 1.5
const WALL_RELEASE_RAMP := 0.05
const SABRE_RELEASE_GRIP := 0.25
const BLAST_BRACE_MAX_VERTICAL_SPEED := 1.0
const BLAST_BRACE_MIN_LEAN := 0.08
const BLAST_BRACE_INTO_WALL := 0.02
const BABY_BLAST_MAX_LIMB_TURN := 0.16 # Radians per 60 Hz solver step.
const BABY_BLAST_MAX_FOOT_TURN := 0.29 # Only when the hip clears a raised edge.
const STAGGER_SLIP_CONFIRM_SECONDS := 0.05
const STAGGER_SLIP_SETTLING_DISTANCE := 0.045
const STAGGER_SLIP_MIN_SUPPORT_OFFSET := 0.43
const STAGGER_SLIP_SUPPORT_HYSTERESIS := 0.055
const STAGGER_SLIP_MIN_CHEST_HEIGHT := 0.47
const STAGGER_CORNER_SLIP_DELAY := 0.53
const STAGGER_CORNER_SLIP_CHEST_HEIGHT := 0.94
const STAGGER_CORNER_SLIP_FACE_DOT := 0.60
const STAGGER_CORNER_SLIP_FOOT_OFFSET := 0.09
const STAGGER_SINGLE_SLIP_DELAY := 0.55
const STAGGER_SINGLE_SLIP_CHEST_HEIGHT := 0.85
const STAGGER_SINGLE_SLIP_MAX_VERTICAL_SPEED := 0.45
const STAGGER_SINGLE_SLIP_FACE_DOT := 0.96
const STAGGER_SINGLE_SLIP_FOOT_OFFSET := 0.18
const STAGGER_SINGLE_SLIP_CONFIRM_SECONDS := 0.066
const STAGGER_SINGLE_SLIP_SETTLING_DISTANCE := 0.035
const STAGGER_LATERAL_SLIP_MIN_ARM_RISE := 0.15
const STAGGER_LATERAL_SLIP_MIN_OFFSET := 0.13
const STAGGER_LATERAL_SLIP_DIRECTION_RATIO := 1.2
const STAGGER_LATERAL_SLIP_CONFIRM_SECONDS := 2.0 / 60.0
const STAGGER_TALL_BRACE_HEIGHT := 0.94
const STAGGER_TALL_BRACE_MAX_VERTICAL_SPEED := 0.25
const STAGGER_TALL_BRACE_LATERAL_OFFSET := 0.05
const STAGGER_WALL_DESCENT_HEIGHT := Vector2(0.72, 1.0)
const STAGGER_WALL_DESCENT_SPEED := Vector2(0.28, 1.1)
const STAGGER_SLIP_RESTORE_CHEST_HEIGHT := 0.42
const STAGGER_SLIP_MIN_HEAD_RISE := 0.23
const STAGGER_SLIP_MAX_VERTICAL_SPEED := 2.7
const STAGGER_SLIP_SKID_SPEED := 2.5
const STAGGER_SLIP_GRIP_RAMP_SECONDS := 0.10
# Give early rolls room to pivot. A late hand strike leaves less time
# to arrest a shared skid before the body fades.
const STAGGER_LATE_SKID_SECONDS := 0.80
const STAGGER_LATE_GRIP_RAMP_SECONDS := 0.05
const STAGGER_SLIP_FOOT_FRICTION_SCALE := 0.05
const STAGGER_SLIP_ARM_FRICTION_SCALE := 0.25
const STAGGER_SLIP_FOOT_OVERLAP := 0.03
const STAGGER_SLIP_LIFT_RELEASE_SECONDS := 0.10
const STAGGER_SLIP_LANDED_LIFT_TAIL := 2.0 / 60.0
const STAGGER_SLIP_FAST_RELEASE_SPEED := 4.2
const UNSHIFTED_STAGGER_CONTACT_FRACTION := 0.25
const STAGGER_SIDE_ENTRY_STEP_FRACTION := 0.25
const STAGGER_WALL_ENTRY_MIN_HEAD_ON_DOT := 0.85
const STAGGER_WALL_ENTRY_FIT := 0.65
const STAGGER_CORNER_SECOND_FACE_FRACTION := 0.5
const STAGGER_CORNER_PAIRED_CONTACT_WINDOW := 0.10
const STAGGER_CORNER_LATE_PAIR_FIT := 0.40
const STAGGER_CORNER_LATE_SECOND_FIT := 0.50
const FLOOR_ROLL_LIMB_SHARE := 0.6
const FLOOR_ROLL_HEAD_DOWN_DOT := 0.55
const CORNER_SHOULDER_BIAS := 0.025
const CORNER_ENTRY_SHOULDER_BIAS := 0.16
const INVERTED_CONE_BIAS := 0.04
const CORNER_SHOULDER_OPEN_COS := 0.5
const CORNER_SHOULDER_NORMAL_DOT := 0.35
const WALL_APPROACH_SHOULDER_COS := 0.06
const WALL_APPROACH_SHOULDER_BIAS := 0.04
const SABRE_HANDOFF_SHOULDER_SWING_COS := cos(deg_to_rad(20.0))
const BABY_ATTACK_HANDOFF_SWEEP_TICKS := 2
const BABY_SHOULDER_LAUNCH_LOOKAHEAD := 1.5
const BABY_BLENDED_SHOULDER_LOOKAHEAD := 3.5
const PURSUIT_HANDOFF_SWEEP := 0.16
const PURSUIT_RAISED_SHOULDER_SWEEP := 0.25
const PURSUIT_HANDOFF_SWEEP_MARGIN := 0.045
const PURSUIT_BRACED_SHOULDER_COS := 0.10
const PURSUIT_BRACED_SHOULDER_BIAS := 0.16
const PURSUIT_EMBEDDED_SHOULDER_IDLE_WEIGHT := 0.15
const WALL_SLIDE_MIN_GAP := 4.0 * SOURCE_ANCHOR_TOLERANCE
const FIRST_WALL_SHOULDER_SLIDE_MIN_GAP := 0.17
const TUNED_LIMB_RECOVERY_GAP := 8.0 * SOURCE_ANCHOR_TOLERANCE
const TUNED_WALL_SLIDE_MAX_VERTICAL_RATIO := 0.6
const WALL_SLIDE_MAX := 0.08
const REBOUND_SLIDE_MAX_NORMAL_FRACTION := 0.65
const FIRST_FLOOR_CHEST_MAX_SHIFT := 0.03
const EARLY_ARM_SLIDE_RESIDUAL := 0.125
const EARLY_ARM_SLIDE_EXTRA := 0.02
const BABY_FLOOR_ANCHOR_GAP := 0.08
const BABY_SUPPORTED_LEG_SLIDE_GAP := 2.0 * EARLY_ROLL_ANCHOR_LIMIT
const BABY_LARGE_LEG_SLIDE_GAP := 3.0 * EARLY_ROLL_ANCHOR_LIMIT
const BABY_FLOOR_ANCHOR_CLEARANCE := 0.02
const BABY_WALL_HIP_APPROACH_COS := cos(deg_to_rad(68.0))
const BABY_WALL_HIP_APPROACH_GAP := 0.04
const BABY_PINNED_HIP_APPROACH_COS := 0.5
const BABY_BRACED_HIP_APPROACH_COS := cos(deg_to_rad(52.0))
const BABY_PINNED_HIP_LOOKAHEAD := 1.5
const BABY_PINNED_HIP_BIAS := (CONE_OVERSHOOT_BIAS + INVERTED_CONE_BIAS) * 0.5
const BABY_WALL_HIP_MIN_CLOSING_STEP := 0.05
const BABY_WALL_HIP_FAST_CLOSING_STEP := 0.25
const BABY_WALL_HIP_FLOOR_LOOKAHEAD := 2.0
const BABY_WALL_HIP_NEAR_PERP_COS := cos(deg_to_rad(80.0))
const BABY_WALL_HIP_DEEP_TURN_COS := cos(deg_to_rad(112.0))
const BABY_WALL_HIP_FOLDED_COS := cos(deg_to_rad(120.0))
const BABY_NECK_APPROACH_COS := 0.5
const BABY_NECK_APPROACH_GAP := 0.04
const BABY_BRACED_FOOT_MIN_AGE := 0.55
const BABY_WALL_LIMB_SHIFT := 0.35
const BABY_WALL_CHEST_SHIFT := 0.10
const BABY_CORNER_ANCHOR_RECOVERY_GAP := 3.0 * SOURCE_ANCHOR_TOLERANCE
const BABY_CORNER_DEEP_FLOOR_OVERLAP := 2.0 * BABY_FLOOR_ANCHOR_GAP
const BABY_CORNER_SHARED_LIFT_OVERLAP := 0.20
const BABY_CORNER_UNREPORTED_LIMB_SHARE := 0.25
const BABY_CORNER_LOCAL_LIFT_DEPTH := 0.22
const BABY_CORNER_LOCAL_LIMB_SHARE := 0.40
const FLOOR_WALL_MAX_RECOVERY_TRAVEL := 0.20

static var _initial_source_joint_bias := INF

var _handoff_query_snapshot: Dictionary[PhysicalBone3D, PhysicsShapeQueryParameters3D]
var _handoff_box_snapshot: Dictionary[PhysicalBone3D, AABB]
var _handoff_ray_region: AABB
var _handoff_region_floor: AABB
var _handoff_region_wall: AABB
var _handoff_region_wall_local: AABB
var _handoff_wall_from_world := Transform3D.IDENTITY
var _sample_names: Array[String]
var _sample_bone_ids: Array[int]
var _sample_body_offsets: Array[Transform3D]
var _sampled_skeleton_transform: Transform3D
var _same_pose_history := false
var _crowd_pose: Array[Transform3D]
var _crowd_prior: Array[Transform3D]
var _prior_uses_current_bones := false
var _crowd_prior_world: Transform3D
var _pending_poses := 0
var _pose_correction_gate: PHYSICAL_PART.PoseCorrectionGate
var _source_joint_biases: Dictionary[RID, float]
var _prepared_source_joints: Array[PhysicalPart]
var _wall_handoff_frame := -1
var _last_baby_head_wall_contact_frame := -2
var _launch_frame := -1
var _recovered_early_wall_entry := false
var _corner_shoulder_bias_started := false
var pursuit_handoff_direction := Vector3.ZERO
var _tuned_wall_poses: Dictionary[String, Vector3]
var _baby_handoff_wall_entries: Dictionary[String, Dictionary]
var joint_span_multiplier := 1.0
var use_tuned_wall_sweep := false
var blast_wall_recovery := false
var blast_brace_scale := 1.0
var use_tuned_floor_support := false
var use_baby_floor_anchors := false
var only_lab_floor := false
var _anchor_terrain_bounds: Array[AABB] = []
var reconcile_attack_shoulders := false
var reconcile_stagger_shoulders := false
var release_field_wall_brace := false
var _stagger_wall_shoulder_fitted := false
var _stagger_wall_brace_age := 0.0
var _stagger_slip_support_age := 0.0
var _stagger_corner_support_age := 0.0
var _stagger_corner_start_chest_height := 0.0
var _stagger_single_support_age := 0.0
var _stagger_single_start_chest_height := 0.0
var _stagger_single_support_normal := Vector2.ZERO
var _stagger_slip_friction_restored_frame := -1
var _localize_slipping_foot_lift := false
var _stagger_support_leg := RID()
var _stagger_support_frame := -2
var _stagger_support_lean := Vector2.ZERO
var _stagger_slip_start_chest_height := 0.0
var _stagger_slip_original_friction: Dictionary[String, float]
var _wall_release_age := 0.0
var _stagger_wall_brace_head_friction := -1.0
var _localize_stagger_floor_lift := false
var _stagger_roll_contact_frame := -2
var _stagger_roll_contact_wall := RID()
var _stagger_roll_contact_normal := Vector3.ZERO
var _stagger_roll_contact_kind := StaggerRollContact.FORECAST
var _stagger_sliding_arm: PhysicalPart
var _stagger_roll_brace_frame := -10
var _stagger_roll_brace_wall := RID()
var _stagger_roll_brace_normal := Vector3.ZERO
var use_ground_roll_recovery := false
var release_sabre_wall_brace := false
var sabre_wall_slipped := false
var floor_landing_confirmed := false
var _stagger_wall_arm_poses: Dictionary[String, Transform3D]
var sweep_baby_attack_handoff := false
var _baby_attack_near_wall := false
var _baby_shoulder_near_wall := &""
var _blended_attack_wall_travel := Vector3.ZERO
var _baby_wall_anchors := false
var _baby_waiting_for_wall_contact := false
var wall_handoff_animation: AnimationPlayer
var wall_handoff_idle: StringName
var wall_handoff_idle_pose: Array[Transform3D]
var _skin_interpolation: CorpseSkinInterpolation
var _previous_modifier_mode: Skeleton3D.ModifierCallbackModeProcess
var _tuned_launch_footprint := AABB()

static var _handoff_bounds_shape: BoxShape3D
static var _handoff_bounds_query: PhysicsShapeQueryParameters3D
static var _tuned_launch_query: PhysicsShapeQueryParameters3D
static var _handoff_ray := PhysicsRayQueryParameters3D.new()
static var _handoff_entry_point_query := PhysicsPointQueryParameters3D.new()
static var _handoff_box_queries: Dictionary[BoxShape3D, PhysicsShapeQueryParameters3D]
static var _body_shapes: Dictionary[Vector3, BoxShape3D]

func _make_body_shape(size: Vector3) -> BoxShape3D:
	if not _body_shapes.has(size):
		var box := super._make_body_shape(size)
		_body_shapes[size] = box
		var query := PhysicsShapeQueryParameters3D.new()
		query.shape = box
		query.collision_mask = HANDOFF_TERRAIN_MASK
		_handoff_box_queries[box] = query
	return _body_shapes[size]

func begin(profile: Resource, direction: Vector3, location: String, distance: float, gravity: float,
		flat_floor: CollisionShape3D = null, floor_impact_limb_share := 0.0, limit_first_contact_stretch := false,
		linear_override := INF, upward_override := INF) -> bool:
	_blended_attack_wall_travel = Vector3.ZERO
	_stagger_wall_shoulder_fitted = false
	_stagger_wall_brace_age = 0.0
	_stagger_wall_brace_head_friction = -1.0
	floor_landing_confirmed = false
	_stagger_wall_arm_poses.clear()
	_restore_stagger_slip_friction()
	sabre_wall_slipped = false
	_stagger_slip_friction_restored_frame = -1
	_stagger_support_frame = -2
	_stagger_roll_contact_frame = -2
	_stagger_roll_contact_wall = RID()
	_stagger_roll_contact_kind = StaggerRollContact.FORECAST
	_stagger_roll_brace_frame = -10
	_stagger_roll_brace_wall = RID()
	var blended_baby_attack := use_baby_floor_anchors and not sweep_baby_attack_handoff
	if (blended_baby_attack or reconcile_stagger_shoulders) and not source_joints.is_empty() \
			and not only_lab_floor and not use_tuned_wall_sweep:
		# Test the captured shoulder along the shared transport from the incoming hit.
		# A nearby wall off the path does not need the extra fit for a blended pose.
		var mass := 0.0
		for body: PhysicalBone3D in bodies.values():
			mass += body.mass
		var impulse: float = profile.linear_impulse if linear_override == INF else linear_override
		var speed: float = impulse * clampf(profile.transport_fraction, 0.0, 0.98) * profile.strength_at(distance) / mass
		var lookahead := BABY_BLENDED_SHOULDER_LOOKAHEAD if blended_baby_attack else 1.0
		_blended_attack_wall_travel = direction.normalized() * speed \
			* (lookahead * get_physics_process_delta_time())
	if not super.begin(profile, direction, location, distance, gravity,
			flat_floor, floor_impact_limb_share, limit_first_contact_stretch, linear_override, upward_override):
		return false
	_launch_frame = Engine.get_physics_frames()
	_recovered_early_wall_entry = false
	_corner_shoulder_bias_started = false
	if use_tuned_wall_sweep:
		for name: String in bodies:
			var body: PhysicalBone3D = bodies[name]
			_tuned_wall_poses[name] = body.global_position
	elif sweep_baby_attack_handoff:
		if _limit_first_contact_stretch and not only_lab_floor and _wall_handoff_frame < 0:
			_soften_baby_shoulder_before_wall_contact()
		for name: String in ["Arm.L", "Arm.R"]:
			var body: PhysicalBone3D = bodies[name]
			_tuned_wall_poses[name] = body.global_position
	elif reconcile_attack_shoulders and _limit_first_contact_stretch and not only_lab_floor \
			and _wall_handoff_frame < 0 and _attack_shoulders_start_aligned():
		for name: String in bodies:
			_terrain_poses[name] = bodies[name].global_transform
	if reconcile_stagger_shoulders and not only_lab_floor and not use_tuned_wall_sweep:
		for name: String in ["Arm.L", "Arm.R"]:
			_stagger_wall_arm_poses[name] = bodies[name].global_transform
	return true

func _soften_baby_shoulder_before_wall_contact() -> void:
	var floor := _flat_floor.get_parent() as StaticBody3D
	if floor == null:
		return
	var torso: Transform3D = current.Chest
	for name: String in ["Arm.L", "Arm.R"]:
		var joint_rid: RID = source_joint_rids[name]
		if _source_joint_biases.has(joint_rid):
			continue
		var arm: PhysicalBone3D = bodies[name]
		var spec: Dictionary = source_joints[name]
		var parent: Transform3D = torso * spec.parent_frame
		var child: Transform3D = current[name] * spec.child_frame
		if parent.basis.x.dot(child.basis.x) > 0.0 \
				or parent.origin.distance_squared_to(child.origin) <= SOURCE_ANCHOR_TOLERANCE ** 2:
			continue
		var state := PhysicsServer3D.body_get_direct_state(arm.get_rid())
		if state == null:
			continue
		# The server has the launch velocity, but its pose can still precede handoff.
		var travel := state.linear_velocity * (BABY_SHOULDER_LAUNCH_LOOKAHEAD * get_physics_process_delta_time())
		if not _test_projection_motion(arm, arm.global_transform, travel, floor.get_rid()) \
				or absf(_projection_hit.get_collision_normal().y) >= MAX_WALL_NORMAL_Y \
				or not _is_fixed_wall(_projection_hit.get_collider()) \
				or travel.dot(_projection_hit.get_collision_normal()) >= 0.0:
			continue
		_set_source_joint_bias(joint_rid, CONE_OVERSHOOT_BIAS)

func prepare_pose_correction() -> void:
	if _pose_correction_gate != null:
		return
	# The bodies can sleep independently. The first one that reports a
	# solve can correct the entire rig without the other bodies repeating it.
	_pose_correction_gate = PHYSICAL_PART.PoseCorrectionGate.new()
	_pose_correction_gate.correct = _correct_physical_pose
	for body: PHYSICAL_PART in bodies.values():
		body.shared_pose_correction = _pose_correction_gate

func _bind_pose_correction() -> void:
	prepare_pose_correction()
	_pose_correction_gate.frame = -1

func allow_tuned_launch(multiplier: float, direction: Vector3, baby: bool) -> void:
	if _wall_handoff_frame >= 0:
		return
	var progress := clampf(inverse_lerp(TUNED_LAUNCH_MIN_MULTIPLIER, 10.0, multiplier), 0.0, 1.0)
	var ceiling := TUNED_BABY_LAUNCH_SPEED_LIMIT if baby else TUNED_LAUNCH_SPEED_LIMIT
	var limit := lerpf(DEFAULT_LAUNCH_SPEED_LIMIT, ceiling, progress)
	var bounds := AABB()
	for part in _physical_parts:
		var shape_bounds := AABB(-part.half_size, part.half_size * 2.0)
		var body_bounds := part.body.global_transform * shape_bounds
		bounds = bounds.merge(body_bounds) if bounds.has_volume() else body_bounds
	if not bounds.has_volume():
		return
	var chest: PHYSICAL_PART = bodies.Chest
	_tuned_launch_footprint = AABB(bounds.position - chest.global_position, bounds.size).grow(TUNED_LAUNCH_CLEARANCE)
	if not _tuned_launch_path_clear(chest.global_position, direction.normalized() * limit):
		_tuned_launch_footprint = AABB()
		return
	_set_tuned_launch_limit(limit)

func _tuned_launch_path_clear(chest_position: Vector3, flight_velocity: Vector3) -> bool:
	if not is_instance_valid(_flat_floor) or _flat_floor.disabled:
		return false
	var floor_box := _flat_floor.shape as BoxShape3D
	var pose := _flat_floor.global_transform
	if floor_box == null or pose.basis != Basis.IDENTITY:
		return false
	var half := floor_box.size * 0.5
	var footprint := AABB(_tuned_launch_footprint.position + chest_position, _tuned_launch_footprint.size)
	var travel := flight_velocity * TUNED_LAUNCH_LOOKAHEAD
	var bounds := footprint.merge(AABB(footprint.position + travel, footprint.size))
	if (bounds.position.x < pose.origin.x - half.x or bounds.end.x > pose.origin.x + half.x
			or bounds.position.z < pose.origin.z - half.z or bounds.end.z > pose.origin.z + half.z):
		return false
	if get_parent().get_parent().has_only_lab_floor(_flat_floor):
		return true
	if _tuned_launch_query == null:
		_tuned_launch_query = PhysicsShapeQueryParameters3D.new()
		_tuned_launch_query.shape = BoxShape3D.new()
		_tuned_launch_query.collision_mask = HANDOFF_TERRAIN_MASK
	var box := _tuned_launch_query.shape as BoxShape3D
	box.size = bounds.size
	_tuned_launch_query.transform = Transform3D(Basis.IDENTITY, bounds.get_center())
	_tuned_launch_query.exclude = [_flat_floor.get_parent().get_rid()]
	return skeleton.get_world_3d().direct_space_state.intersect_shape(_tuned_launch_query, 1).is_empty()

func _set_tuned_launch_limit(limit: float) -> void:
	for part in _physical_parts:
		var limb := part.body as PHYSICAL_PART
		limb.maximum_linear_speed = limit

func _correct_physical_pose() -> void:
	var frame := Engine.get_physics_frames()
	# Every physical bone calls this, but pose correction already processes the whole rig.
	if not running or _pose_correction_frame == frame:
		return
	_anchor_terrain_bounds = _lab_terrain_bounds_for_tick()
	# A wall can appear mid-flight. Once the single-floor proof is lost,
	# finish this fall with terrain handling, even if the wall goes away.
	if only_lab_floor and _anchor_terrain_bounds.size() != 1:
		only_lab_floor = false
	var blast_contact := blast_wall_recovery and not only_lab_floor \
		and frame - _launch_frame <= Engine.physics_ticks_per_second
	if blast_contact and not _tuned_wall_poses.is_empty():
		_recover_blast_head_contact()
	# Restore the original solver limit before reaching a wall or floor edge.
	if _tuned_launch_footprint.has_volume():
		var chest: PHYSICAL_PART = bodies.Chest
		var flight := chest.linear_velocity.limit_length(chest.maximum_linear_speed)
		if not _tuned_launch_path_clear(chest.global_position, flight):
			_tuned_launch_footprint = AABB()
			_set_tuned_launch_limit(DEFAULT_LAUNCH_SPEED_LIMIT)
	if _tuned_wall_poses.is_empty():
		# Keep floor and joint projection, including the first roll and baby
		# anchors. A stagger can still brace against a floor edge.
		if only_lab_floor and not reconcile_stagger_shoulders:
			super._correct_physical_pose()
			return
		var lab_floor := is_instance_valid(_flat_floor) and not _flat_floor.disabled
		var early_wall_flight := lab_floor \
			and frame - _launch_frame <= roundi(WALL_SHOULDER_SLIDE_WINDOW * Engine.physics_ticks_per_second)
		var track_wall_entry := early_wall_flight and not _terrain_poses.is_empty()
		# A rotating arm may enter the wall one tick before its first contact manifold.
		if track_wall_entry:
			_rewind_unreported_shoulder_entry(frame)
		elif early_wall_flight and not only_lab_floor and not _limit_first_contact_stretch and not use_baby_floor_anchors \
				and not use_tuned_wall_sweep and _wall_handoff_frame < 0:
			_recover_ordinary_shoulder_entry()
		if early_wall_flight:
			_rewind_stagger_corner_arms()
		else:
			_stagger_wall_arm_poses.clear()
		var soften_shoulders := _should_soften_corner_shoulders(frame)
		super._correct_physical_pose()
		# Clear floor penetration first. Otherwise the floor can remain
		# the deepest contact and veto a valid sideways shift at its seam.
		if blast_contact:
			_recover_blast_head_contact()
			if use_baby_floor_anchors:
				_recover_baby_blast_limbs()
		# Share the planted-foot and wall friction checks, not the stagger-specific
		# shoulder fit. Keep the incoming Field Set pose and initial impulse intact.
		if reconcile_stagger_shoulders or (release_field_wall_brace and use_ground_roll_recovery and not only_lab_floor):
			_ease_stagger_wall_brace()
			_ease_unbalanced_stagger_support(frame)
		elif not only_lab_floor and (release_sabre_wall_brace or blast_wall_recovery):
			_ease_unbalanced_stagger_support(frame, true)
		if soften_shoulders:
			for name: String in ["Arm.L", "Arm.R"]:
				_set_source_joint_bias(source_joint_rids[name], CORNER_SHOULDER_BIAS)
		else:
			_stabilize_early_shoulder_cones(frame)
			_soften_free_shoulder_during_first_wall_rebound(frame)
			if lab_floor and frame == _launch_frame + 1:
				_soften_shoulder_entering_corner()
		for name: String in _stagger_wall_arm_poses:
			var state := PhysicsServer3D.body_get_direct_state(bodies[name].get_rid())
			if state != null:
				_stagger_wall_arm_poses[name] = state.transform
		if track_wall_entry:
			for name: String in bodies:
				var state := PhysicsServer3D.body_get_direct_state(bodies[name].get_rid())
				if state != null:
					_terrain_poses[name] = state.transform
		elif not _terrain_poses.is_empty() and is_instance_valid(_flat_floor):
			_terrain_poses.clear()
		return
	if not use_tuned_wall_sweep:
		var first_solve := frame <= _launch_frame + 1
		if first_solve:
			_sweep_tuned_lab_walls(true)
		super._correct_physical_pose()
		if not first_solve:
			# The regular solver can already return an arm to the entry side.
			_sweep_tuned_lab_walls(true)
		if frame >= _launch_frame + roundi(WALL_SHOULDER_SLIDE_WINDOW * Engine.physics_ticks_per_second):
			_baby_handoff_wall_entries.clear()
			_tuned_wall_poses.clear()
		elif frame >= _launch_frame + BABY_ATTACK_HANDOFF_SWEEP_TICKS:
			# Keep following an exit only for arms with a confirmed entry.
			for name: String in _tuned_wall_poses.keys():
				if not _baby_handoff_wall_entries.has(name):
					_tuned_wall_poses.erase(name)
		_save_wall_sweep_positions()
		return
	_sweep_tuned_lab_walls()
	super._correct_physical_pose()
	if use_tuned_floor_support and _limit_first_contact_stretch and not use_baby_floor_anchors and not _baby_wall_anchors:
		if frame <= _launch_frame + 1:
			_recover_tuned_wall_shoulders()
		elif floor_impact_blend <= 0.0:
			_recover_tuned_supported_legs()
	if _baby_wall_anchors:
		# A floor hit can hide a wall from the first ray. Check the
		# corrected pose before saving the start of the next sweep.
		_sweep_tuned_lab_walls()
	_save_wall_sweep_positions()

func _ease_stagger_wall_brace() -> void:
	if use_tuned_wall_sweep or not is_instance_valid(_flat_floor) or _flat_floor.disabled:
		return
	var head: PhysicalBone3D = bodies.Head
	var chest: PhysicalBone3D = bodies.Chest
	var floor_body := _flat_floor.get_parent()
	var planted := not floor_landing_confirmed \
		and absf(chest.linear_velocity.y) < STAGGER_WALL_BRACE_MAX_VERTICAL_SPEED \
		and head.global_position.y > chest.global_position.y + STAGGER_WALL_BRACE_HEAD_HEIGHT \
		and (_body_supported_by(bodies["Leg.L"], floor_body) or _body_supported_by(bodies["Leg.R"], floor_body))
	var head_state := PhysicsServer3D.body_get_direct_state(head.get_rid()) if planted else null
	var braced := head_state != null and _has_fixed_wall_contact(head_state)
	var step := 1.0 / Engine.physics_ticks_per_second
	# A one-tick break in the manifold need not restart the whole brace check.
	_stagger_wall_brace_age = _stagger_wall_brace_age + step if braced \
		else move_toward(_stagger_wall_brace_age, 0.0, 2.0 * step)
	if braced and _stagger_wall_brace_age >= STAGGER_WALL_BRACE_SECONDS:
		if _stagger_wall_brace_head_friction < 0.0:
			_stagger_wall_brace_head_friction = head.friction
			head.friction *= STAGGER_WALL_BRACE_HEAD_FRICTION_SCALE
	elif _stagger_wall_brace_head_friction >= 0.0:
		# Restore ordinary grip once the body is dropping or the head leaves the wall.
		head.friction = _stagger_wall_brace_head_friction
		_stagger_wall_brace_head_friction = -1.0


func _ease_unbalanced_stagger_support(frame: int, ramped_release := false) -> void:
	if only_lab_floor or use_tuned_wall_sweep \
			or not is_instance_valid(_flat_floor) or _flat_floor.disabled:
		return
	var step := 1.0 / Engine.physics_ticks_per_second
	var age := (frame - _launch_frame) * step
	if age < STAGGER_SLIP_DELAY - 0.00001:
		return
	# Allow enough time to fall before the short Lab fade. The grip ramp
	# needs at least three physics samples, independent of display FPS.
	if ramped_release and _stagger_slip_original_friction.is_empty() \
			and (age > WALL_RELEASE_END or 3.0 * step > WALL_RELEASE_RAMP + 0.00001):
		return
	var floor_box := _flat_floor.shape as BoxShape3D
	if floor_box == null or not _flat_floor.global_basis.y.is_equal_approx(Vector3.UP):
		return
	var floor := _flat_floor.get_parent()
	var chest: PhysicalBone3D = bodies.Chest
	var head: PhysicalBone3D = bodies.Head
	var chest_height := chest.global_position.y - _flat_floor.global_position.y - floor_box.size.y * 0.5
	if not _stagger_slip_original_friction.is_empty():
		if chest_height < STAGGER_SLIP_RESTORE_CHEST_HEIGHT * blast_brace_scale or _body_supported_by(chest, floor) \
				or (head.global_position.y < chest.global_position.y and _body_supported_by(head, floor)):
			_restore_stagger_slip_friction()
		elif ramped_release:
			_advance_wall_release(step)
		elif not floor_landing_confirmed and _stagger_sliding_arm != null:
			_recover_skidding_feet(floor, step, age >= STAGGER_LATE_SKID_SECONDS)
		return
	if ramped_release:
		_check_wall_release(floor, chest_height, step)
		return
	if chest_height < STAGGER_SLIP_MIN_CHEST_HEIGHT \
			or head.global_position.y - chest.global_position.y < STAGGER_SLIP_MIN_HEAD_RISE \
			or absf(chest.linear_velocity.y) > STAGGER_SLIP_MAX_VERTICAL_SPEED:
		_stagger_slip_support_age = 0.0
		_stagger_corner_support_age = 0.0
		_stagger_single_support_age = 0.0
		return
	var test_corner := age >= STAGGER_CORNER_SLIP_DELAY and chest_height > STAGGER_CORNER_SLIP_CHEST_HEIGHT \
		and absf(chest.linear_velocity.y) < STAGGER_WALL_BRACE_MAX_VERTICAL_SPEED
	var test_single := age >= STAGGER_SINGLE_SLIP_DELAY \
		and chest_height > STAGGER_SINGLE_SLIP_CHEST_HEIGHT \
		and absf(chest.linear_velocity.y) < STAGGER_SINGLE_SLIP_MAX_VERTICAL_SPEED
	var high_arm_contact := chest.global_position.y + STAGGER_LATERAL_SLIP_MIN_ARM_RISE
	var braced := false
	var cross_braced := false
	var aligned_contacts := true
	var first_normal := Vector3.ZERO
	var raised_arm_brace := false
	var core_wall_contact := false
	var arm_not_rising := false
	for name in ["Head", "Chest", "Arm.L", "Arm.R"]:
		var state := PhysicsServer3D.body_get_direct_state(bodies[name].get_rid())
		if state == null:
			continue
		if not test_corner and not test_single:
			if _has_fixed_wall_contact(state):
				braced = true
				break
			continue
		for index in state.get_contact_count():
			var normal := state.get_contact_local_normal(index)
			if absf(normal.y) >= MAX_WALL_NORMAL_Y or not _is_fixed_wall(state.get_contact_collider_object(index)):
				continue
			braced = true
			if test_single:
				if name == "Head" or name == "Chest":
					core_wall_contact = true
				elif state.get_contact_collider_position(index).y > high_arm_contact:
					raised_arm_brace = true
					arm_not_rising = arm_not_rising or state.linear_velocity.y <= 0.0
			if first_normal == Vector3.ZERO:
				first_normal = normal
			elif absf(normal.dot(first_normal)) < STAGGER_CORNER_SLIP_FACE_DOT:
				cross_braced = true
			if normal.dot(first_normal) < STAGGER_SINGLE_SLIP_FACE_DOT:
				aligned_contacts = false
	var quiet_high_brace := floor_landing_confirmed and chest_height > STAGGER_TALL_BRACE_HEIGHT \
		and absf(chest.linear_velocity.y) < STAGGER_TALL_BRACE_MAX_VERTICAL_SPEED
	# A rectangular footprint can hide a lateral lean between diagonal foot contacts.
	var arm_only := test_single and aligned_contacts and raised_arm_brace and not core_wall_contact
	# The footprint scan also records the sole supporting leg, if any.
	var previous_leg := _stagger_support_leg
	var support_offset := _stagger_support_offset(floor, quiet_high_brace and arm_only) if braced else Vector2.ZERO
	var support_offset_squared := support_offset.length_squared()
	# Below the tall corner threshold, a landed torso can still hang
	# between two wall faces with its weight far beyond the planted feet.
	var loaded_corner := floor_landing_confirmed and test_single and core_wall_contact \
		and support_offset_squared >= STAGGER_SINGLE_SLIP_FOOT_OFFSET ** 2
	var corner := cross_braced and (loaded_corner or (test_corner \
		and support_offset_squared >= STAGGER_CORNER_SLIP_FOOT_OFFSET ** 2))
	var wall_normal := Vector2(first_normal.x, first_normal.z).normalized()
	var toward_wall := -support_offset.dot(wall_normal)
	var along_wall := absf(support_offset.cross(wall_normal))
	# An arm caught high can carry the torso when its weight has shifted along
	# the wall. Check the arm separately when the core is clear of the wall.
	# Before landing confirmation, the arm must also have stopped rising and the
	# weight shift must be mostly along the wall.
	var lateral_limit := STAGGER_TALL_BRACE_LATERAL_OFFSET if quiet_high_brace else STAGGER_LATERAL_SLIP_MIN_OFFSET
	var lateral := arm_only and along_wall >= lateral_limit \
		and (floor_landing_confirmed or (arm_not_rising \
			and along_wall >= absf(toward_wall) * STAGGER_LATERAL_SLIP_DIRECTION_RATIO))
	# Once landed, a high torso can pivot along a single wall while its
	# head is still resting against it. Release the feet, keeping the arm grip.
	var leaning_core := quiet_high_brace and core_wall_contact and along_wall > STAGGER_SINGLE_SLIP_FOOT_OFFSET
	var single := test_single and aligned_contacts \
		and ((floor_landing_confirmed and toward_wall >= STAGGER_SINGLE_SLIP_FOOT_OFFSET) or lateral or leaning_core)

	# A single arm can brace the fall while the loaded foot alternates.
	# The two samples must keep leaning in the same direction. Carry the
	# timer through that transfer only when the downward travel exceeds
	# the shared floor lift. Release still needs an actual outside step.
	var arm_brace := braced and not floor_landing_confirmed and _stagger_roll_brace_frame == frame \
		and _stagger_roll_contact_kind == StaggerRollContact.ARM and chest.linear_velocity.y < 0.0 \
		and _stagger_support_leg.is_valid()
	var transfer := arm_brace and _stagger_support_frame == frame - 1 and previous_leg != _stagger_support_leg \
		and -chest.linear_velocity.y * step > STAGGER_WALL_ROLL_SHARED_LIFT \
		and _stagger_slip_support_age > 0.0 and support_offset_squared < STAGGER_SLIP_MIN_SUPPORT_OFFSET ** 2 \
		and support_offset_squared > STAGGER_SINGLE_SLIP_FOOT_OFFSET ** 2 \
		and support_offset.normalized().dot(_stagger_support_lean.normalized()) >= STAGGER_WALL_ROLL_SAME_FACE_DOT \
		and (_stagger_support_lean + support_offset).length_squared() >= (2.0 * STAGGER_SLIP_MIN_SUPPORT_OFFSET) ** 2
	_stagger_support_frame = frame if arm_brace else -2
	_stagger_support_lean = support_offset
	var release_upper_body := _confirm_stagger_slip(
		support_offset_squared, chest_height, chest.linear_velocity.y, step, transfer
	) or _confirm_stagger_corner_slip(corner, chest_height, step)
	var single_hold := STAGGER_LATERAL_SLIP_CONFIRM_SECONDS if lateral else STAGGER_SINGLE_SLIP_CONFIRM_SECONDS
	if not release_upper_body and not _confirm_stagger_single_slip(single, wall_normal, chest_height, step, single_hold):
		return
	# Once the lean is confirmed, let the bracing arm slide with the
	# feet. Keeping the arm planted can lift the chest on the next step.
	for name: String in ["Arm.L", "Arm.R", "Leg.L", "Leg.R"]:
		if not release_upper_body and not lateral and name.begins_with("Arm."):
			continue
		var part: PhysicalBone3D = bodies[name]
		_stagger_slip_original_friction[name] = part.friction
		part.friction *= STAGGER_SLIP_FOOT_FRICTION_SCALE if name.begins_with("Leg.") else STAGGER_SLIP_ARM_FRICTION_SCALE


# A high finisher or blast can pin the upper body against stone while the feet
# still grip the floor far beyond the centre of mass. Leave normal rolls,
# glancing hits and bodies already descending under gravity alone.
func _check_wall_release(floor: Node, height: float, step: float) -> void:
	var chest: PhysicalBone3D = bodies.Chest
	var head: PhysicalBone3D = bodies.Head
	var velocity := chest.linear_velocity
	var vertical_limit := BLAST_BRACE_MAX_VERTICAL_SPEED if blast_wall_recovery else STAGGER_WALL_BRACE_MAX_VERTICAL_SPEED
	if height < STAGGER_SINGLE_SLIP_CHEST_HEIGHT * blast_brace_scale \
			or head.global_position.y - chest.global_position.y < STAGGER_SLIP_MIN_HEAD_RISE \
			or absf(velocity.y) > vertical_limit \
			or velocity.length_squared() > WALL_RELEASE_MAX_SPEED ** 2:
		_stagger_slip_support_age = 0.0
		return
	if blast_wall_recovery:
		if not _blast_leans_into_wall(floor):
			return
	else:
		var offset_squared := 0.0
		for name in ["Head", "Chest", "Arm.L", "Arm.R"]:
			var state := PhysicsServer3D.body_get_direct_state(bodies[name].get_rid())
			if state != null and _has_fixed_wall_contact(state):
				offset_squared = _stagger_support_offset(floor).length_squared()
				break
		if not _confirm_stagger_slip(offset_squared, height, velocity.y, step, false):
			return
	for name: String in ["Arm.L", "Arm.R", "Leg.L", "Leg.R"]:
		_stagger_slip_original_friction[name] = bodies[name].friction
	sabre_wall_slipped = not blast_wall_recovery
	_advance_wall_release(step)


# The first foot can skid before both feet confirm a landing. Require
# a real wall contact and the centre of mass leaning into that face.
func _blast_leans_into_wall(floor: Node) -> bool:
	var lean := _stagger_support_offset(floor)
	if lean.length_squared() <= BLAST_BRACE_MIN_LEAN ** 2:
		return false
	for name in ["Head", "Chest", "Arm.L", "Arm.R"]:
		var state := PhysicsServer3D.body_get_direct_state(bodies[name].get_rid())
		if state == null:
			continue
		for i in state.get_contact_count():
			var normal := state.get_contact_local_normal(i)
			if absf(normal.y) < MAX_WALL_NORMAL_Y and -lean.dot(Vector2(normal.x, normal.z)) > BLAST_BRACE_INTO_WALL \
					and _is_fixed_wall(state.get_contact_collider_object(i)):
				return true
	return false


func _advance_wall_release(step: float) -> void:
	if _wall_release_age >= WALL_RELEASE_RAMP:
		return
	_wall_release_age += step
	var weight := smoothstep(0.0, WALL_RELEASE_RAMP, _wall_release_age)
	var grip := STAGGER_SLIP_FOOT_FRICTION_SCALE if blast_wall_recovery else SABRE_RELEASE_GRIP
	for name: String in _stagger_slip_original_friction:
		bodies[name].friction = _stagger_slip_original_friction[name] * lerpf(1.0, grip, weight)


# Reject opposing feet during a pivot. A shared skid needs both speed
# and a common direction along the floor.
func _feet_skid_together(left: PhysicalBone3D, right: PhysicalBone3D) -> bool:
	var a := left.linear_velocity.slide(Vector3.UP)
	var b := right.linear_velocity.slide(Vector3.UP)
	return a.dot(b) > STAGGER_SLIP_SKID_SPEED ** 2


func _recover_skidding_feet(floor: Node, step: float, late: bool) -> void:
	var left: PhysicalBone3D = bodies["Leg.L"]
	var right: PhysicalBone3D = bodies["Leg.R"]
	if late:
		if not _feet_skid_together(left, right):
			return
	elif left.linear_velocity.slide(Vector3.UP).length_squared() <= STAGGER_SLIP_SKID_SPEED ** 2 \
			or right.linear_velocity.slide(Vector3.UP).length_squared() <= STAGGER_SLIP_SKID_SPEED ** 2:
		return
	if not _body_supported_by(left, floor) or not _body_supported_by(right, floor):
		return
	# Solver contacts can alternate between the feet and the sliding hand.
	# Only use the actual overlap for grip, never to confirm a landing.
	if not _body_supported_by(_stagger_sliding_arm.body, floor):
		if not late:
			return
		var state := PhysicsServer3D.body_get_direct_state(_stagger_sliding_arm.rid)
		if state == null or _flat_floor_overlap(_stagger_sliding_arm, state) < 0.0:
			return
	var ramp := STAGGER_LATE_GRIP_RAMP_SECONDS if late else STAGGER_SLIP_GRIP_RAMP_SECONDS
	for foot: String in ["Leg.L", "Leg.R"]:
		var leg: PhysicalBone3D = bodies[foot]
		var original := _stagger_slip_original_friction[foot]
		if leg.friction < original:
			leg.friction = move_toward(leg.friction, original, original * step / ramp)


func _confirm_stagger_slip(support_offset_squared: float, chest_height: float,
		vertical_speed: float, step: float, transfer: bool) -> bool:
	var outside_feet := support_offset_squared >= STAGGER_SLIP_MIN_SUPPORT_OFFSET ** 2
	# A correction can lift the torso even while its velocity points down.
	# Let a brief foot transfer continue the check in that case.
	var supporting_lift := _stagger_slip_support_age > 0.0 and vertical_speed <= 0.0 \
		and chest_height > _stagger_slip_start_chest_height + FLOOR_REST_SLOP
	var transfer_offset := STAGGER_SLIP_MIN_SUPPORT_OFFSET - STAGGER_SLIP_SUPPORT_HYSTERESIS
	if not outside_feet and not transfer and not (supporting_lift and support_offset_squared >= transfer_offset ** 2):
		# A foot can alternate contacts while the limb correction is still active.
		_stagger_slip_support_age = maxf(0.0, _stagger_slip_support_age - step)
		return false
	if _stagger_slip_support_age == 0.0:
		_stagger_slip_start_chest_height = chest_height
	_stagger_slip_support_age += step
	# The ordinary support threshold still has to be met when releasing grip.
	if not outside_feet or _stagger_slip_support_age + 0.00001 < STAGGER_SLIP_CONFIRM_SECONDS:
		return false
	# Keep the ordinary contacts while the torso is already descending.
	if chest_height < _stagger_slip_start_chest_height - STAGGER_SLIP_SETTLING_DISTANCE:
		_stagger_slip_support_age = 0.0
		return false
	return true


func _confirm_stagger_corner_slip(can_release: bool, chest_height: float, step: float) -> bool:
	# Two faces can hold a mostly upright torso with much less distance from
	# the feet. Keep this confirmation independent of the ordinary support check.
	if not can_release:
		_stagger_corner_support_age = maxf(0.0, _stagger_corner_support_age - step)
		return false
	if _stagger_corner_support_age <= 0.0:
		_stagger_corner_start_chest_height = chest_height
	_stagger_corner_support_age += step
	if chest_height < _stagger_corner_start_chest_height - STAGGER_SLIP_SETTLING_DISTANCE:
		_stagger_corner_support_age = 0.0
		return false
	return _stagger_corner_support_age + 0.00001 >= STAGGER_SLIP_CONFIRM_SECONDS


func _confirm_stagger_single_slip(supported: bool, wall_normal: Vector2, chest_height: float, step: float,
		hold_seconds: float) -> bool:
	if not supported:
		_stagger_single_support_age = maxf(0.0, _stagger_single_support_age - step)
		return false
	if _stagger_single_support_normal.dot(wall_normal) < STAGGER_SINGLE_SLIP_FACE_DOT:
		_stagger_single_support_age = 0.0
	_stagger_single_support_normal = wall_normal
	if _stagger_single_support_age <= 0.0:
		_stagger_single_start_chest_height = chest_height
	_stagger_single_support_age += step
	if chest_height < _stagger_single_start_chest_height - STAGGER_SINGLE_SLIP_SETTLING_DISTANCE:
		_stagger_single_support_age = 0.0
		return false
	return _stagger_single_support_age + 0.00001 >= hold_seconds


func _stagger_support_offset(floor: Node, measure_footprint := false) -> Vector2:
	var footprint := PackedVector2Array()
	var minimum := Vector2(INF, INF)
	var maximum := Vector2(-INF, -INF)
	_stagger_support_leg = RID()
	for name in ["Leg.L", "Leg.R"]:
		var leg: RID = bodies[name].get_rid()
		var state := PhysicsServer3D.body_get_direct_state(leg)
		if state == null:
			continue
		for index in state.get_contact_count():
			if state.get_contact_collider_object(index) != floor or state.get_contact_local_normal(index).y < MIN_SUPPORT_NORMAL_Y:
				continue
			var point := state.get_contact_collider_position(index)
			var contact := Vector2(point.x, point.z)
			if not minimum.is_finite():
				_stagger_support_leg = leg
			elif _stagger_support_leg != leg:
				_stagger_support_leg = RID()
			if measure_footprint:
				footprint.append(contact)
			minimum = minimum.min(contact)
			maximum = maximum.max(contact)
	if not minimum.is_finite():
		return Vector2.ZERO
	var center := Vector3.ZERO
	var mass := 0.0
	for part in _physical_parts:
		var state := PhysicsServer3D.body_get_direct_state(part.rid)
		if state == null:
			return Vector2.ZERO
		center += (state.transform.origin + state.center_of_mass) * part.body.mass
		mass += part.body.mass
	var projected := Vector2(center.x, center.z) / mass
	if footprint.size() > 1:
		var hull := Geometry2D.convex_hull(footprint)
		if hull.size() > 3 and Geometry2D.is_point_in_polygon(projected, hull):
			return Vector2.ZERO
		var nearest := projected - hull[0]
		for i in range(1, hull.size()):
			var edge := Geometry2D.get_closest_point_to_segment(projected, hull[i - 1], hull[i])
			if projected.distance_squared_to(edge) < nearest.length_squared():
				nearest = projected - edge
		return nearest
	# Use a conservative footprint so a center between two contacts remains supported.
	return projected - projected.clamp(minimum, maximum)


func _restore_stagger_slip_friction() -> void:
	_wall_release_age = 0.0
	_stagger_sliding_arm = null
	if not _stagger_slip_original_friction.is_empty():
		var chest: PhysicalBone3D = bodies.Chest
		# Let a slow, already supported roll use the ordinary floor correction.
		_stagger_slip_friction_restored_frame = Engine.get_physics_frames() \
			if chest.linear_velocity.y < -STAGGER_SLIP_FAST_RELEASE_SPEED else -1
	for name in _stagger_slip_original_friction:
		bodies[name].friction = _stagger_slip_original_friction[name]
	_stagger_slip_original_friction.clear()
	_stagger_slip_support_age = 0.0
	_stagger_corner_support_age = 0.0
	_stagger_single_support_age = 0.0


func _lab_terrain_bounds_for_tick() -> Array[AABB]:
	if not is_instance_valid(_flat_floor):
		return []
	var group := get_parent().get_parent()
	if not group.has_method("lab_ragdoll_terrain_bounds"):
		return []
	return group.lab_ragdoll_terrain_bounds(_flat_floor)

func _has_opposed_deep_wall_contacts(points: Array[Vector3]) -> bool:
	for i in range(0, points.size(), 2):
		var offset := points[i + 1] - points[i]
		var depth := offset.length()
		if depth <= TERRAIN_DEEP_OVERLAP or absf(offset.y) >= MAX_WALL_NORMAL_Y * depth:
			continue
		for other in range(0, points.size(), 2):
			var edge := points[other + 1] - points[other]
			var edge_depth := edge.length()
			if edge_depth > PROJECTION_COLLISION_MARGIN and absf(edge.y) < MAX_WALL_NORMAL_Y * edge_depth \
					and offset.dot(edge) < -0.85 * depth * edge_depth:
				return true
	return false


func _rewind_stagger_corner_arms() -> void:
	# Solver recovery can push a deeply pinned arm through the seam between
	# fixed walls. Follow the sampled motion back to a less embedded pose.
	for name: String in _stagger_wall_arm_poses:
		var limb: PhysicalBone3D = bodies[name]
		var state := PhysicsServer3D.body_get_direct_state(limb.get_rid())
		if state == null or not _has_fixed_wall_contact(state):
			continue
		var points := _terrain_contact_points(limb, state, Vector3.ZERO)
		if not _has_opposed_deep_wall_contacts(points):
			continue
		var space := state.get_space_state()
		var obstacles := space.intersect_shape(_terrain_query, 3)
		if obstacles.size() != 2 or not _is_fixed_wall(obstacles[0].collider) \
				or not _is_fixed_wall(obstacles[1].collider) or obstacles[0].rid == obstacles[1].rid:
			continue
		var previous_pose: Transform3D = _stagger_wall_arm_poses[name]
		var start := state.transform
		if start.origin.distance_squared_to(previous_pose.origin) > TERRAIN_POSE_REWIND_LIMIT ** 2 \
				or _deepest_contact(_terrain_contacts_at(limb, space, previous_pose)) > TERRAIN_DEEP_OVERLAP:
			continue
		for sample in range(1, 5):
			var pose := start.interpolate_with(previous_pose, float(sample) * 0.25)
			var remaining := _terrain_contacts_at(limb, space, pose)
			if _has_opposed_deep_wall_contacts(remaining) or _deepest_contact(remaining) > TERRAIN_DEEP_OVERLAP:
				continue
			var new_obstacle := false
			for contact in space.intersect_shape(_terrain_query, 3):
				if not _same_wall_shape(contact, obstacles[0]) and not _same_wall_shape(contact, obstacles[1]):
					new_obstacle = true
					break
			if new_obstacle:
				continue
			state.transform = pose
			# Cancel travel back into the seam while retaining the vertical motion and spin.
			var departure := (pose.origin - start.origin).slide(Vector3.UP).normalized()
			state.linear_velocity -= departure * minf(state.linear_velocity.dot(departure), 0.0)
			break


func _attack_shoulders_start_aligned() -> bool:
	# Launches with shoulders already adjusted by wall clearance keep their handoff path.
	var torso: PhysicalBone3D = bodies.Chest
	for name: String in ["Arm.L", "Arm.R"]:
		var joint: Dictionary = source_joints[name]
		var arm: PhysicalBone3D = bodies[name]
		var parent_pose: Transform3D = torso.global_transform * joint.parent_frame
		var child_pose: Transform3D = arm.global_transform * joint.child_frame
		if parent_pose.origin.distance_squared_to(child_pose.origin) > PROJECTION_COLLISION_MARGIN ** 2:
			return false
	return true

func _rewind_unreported_shoulder_entry(frame: int) -> void:
	var check_first_entry := not sweep_baby_attack_handoff and frame == _launch_frame + 1
	var shallow_entry := false
	for name: String in ["Arm.L", "Arm.R"]:
		var arm: PhysicalBone3D = bodies[name]
		var state := PhysicsServer3D.body_get_direct_state(arm.get_rid())
		if state == null or state.get_contact_count() != 0:
			continue
		var overlap := _shoulder_wall_penetration(arm, state)
		if overlap > TERRAIN_DEEP_OVERLAP:
			_rewind_swept_terrain_pose()
			return
		if check_first_entry and overlap > TERRAIN_DEEP_RESIDUAL:
			shallow_entry = shallow_entry or _shoulder_stretched_before_chest_contact(name, state)
	if shallow_entry:
		# Return to the shallower pose before the first wall solve. The native
		# contact supplies the impulse once the shoulder reaches the surface.
		_rewind_swept_terrain_pose(TERRAIN_DEEP_RESIDUAL, false)

func _shoulder_stretched_before_chest_contact(name: String, state: PhysicsDirectBodyState3D) -> bool:
	var torso := PhysicsServer3D.body_get_direct_state(bodies.Chest.get_rid())
	if torso == null or torso.get_contact_count() != 0:
		return false
	var joint: Dictionary = source_joints[name]
	var parent: Transform3D = torso.transform * joint.parent_frame
	var child: Transform3D = state.transform * joint.child_frame
	return parent.origin.distance_squared_to(child.origin) > (1.5 * SOURCE_ANCHOR_TOLERANCE) ** 2

func _shoulder_wall_penetration(arm: PhysicalBone3D, state: PhysicsDirectBodyState3D) -> float:
	var points := _terrain_contact_points(arm, state, Vector3.ZERO)
	var overlap := 0.0
	for i in range(0, points.size(), 2):
		var offset := points[i + 1] - points[i]
		var depth := offset.length()
		if depth > overlap and absf(offset.y) < depth * MAX_WALL_NORMAL_Y:
			overlap = depth
	return overlap

func _recover_ordinary_shoulder_entry() -> void:
	# A deep overlap can kick the arm away while the chest is still approaching.
	# A shoulder that was corrected in flight can still enter the wall on its
	# first reported contact. Let the solver supply the impulse in both cases.
	var motion := Vector3.ZERO
	var deepest := TERRAIN_DEEP_OVERLAP
	var shoulder: PhysicalBone3D
	var shoulder_state: PhysicsDirectBodyState3D
	var shoulder_pose := Transform3D.IDENTITY
	for part in _source_anchor_projections:
		if part.name != "Arm.L" and part.name != "Arm.R":
			continue
		var state := PhysicsServer3D.body_get_direct_state(part.rid)
		if state == null or (state.get_contact_count() > 0
				and (not _recovered_early_wall_entry or not _has_fixed_wall_contact(state))):
			continue
		var arm := part.body
		if arm.collision_mask == HANDOFF_TERRAIN_MASK and not _anchor_terrain_bounds.is_empty():
			var collider := arm.get_child(0) as CollisionShape3D
			var pose := state.transform * collider.transform
			var bounds := pose * AABB(-part.half_size, part.half_size * 2.0)
			if _clears_known_handoff_terrain(bounds.grow(PROJECTION_COLLISION_MARGIN)):
				continue
		var points := _terrain_contact_points(arm, state, Vector3.ZERO)
		for i in range(0, points.size(), 2):
			var offset := points[i + 1] - points[i]
			var depth := offset.length()
			if depth <= deepest or absf(offset.y) >= depth * MAX_WALL_NORMAL_Y:
				continue
			var normal := offset / depth
			var lever := points[i] - state.transform.origin - state.center_of_mass
			if (state.linear_velocity + state.angular_velocity.cross(lever)).dot(normal) >= 0.0:
				continue
			motion = normal * (depth - TERRAIN_RESIDUAL_OVERLAP)
			shoulder = arm
			shoulder_state = state
			shoulder_pose = state.transform
			deepest = depth
	if shoulder == null or not _test_projection_motion(shoulder, shoulder_pose, Vector3.ZERO) \
			or _projection_hit.get_collision_count() == 0 \
			or not _is_fixed_wall(_projection_hit.get_collider()) \
			or _projection_hit.get_collision_normal().dot(motion.normalized()) < 0.95:
		return
	# Keep the solver's existing response when several parts are already
	# embedded. A full-body correction would also redirect those contacts.
	for body: PhysicalBone3D in bodies.values():
		if body == shoulder:
			continue
		var state := PhysicsServer3D.body_get_direct_state(body.get_rid())
		if state == null or _deepest_contact(_terrain_contact_points(body, state, Vector3.ZERO)) > PROJECTION_COLLISION_MARGIN:
			return
	_try_terrain_translation(motion.limit_length(WALL_SLIDE_MAX), shoulder)
	if shoulder_state.transform != shoulder_pose:
		_recovered_early_wall_entry = true

func _test_free_anchor_motion(part: PhysicalPart, pose: Transform3D, motion: Vector3) -> bool:
	return _test_box_motion(part, pose, motion, _anchor_terrain_bounds)

func _test_box_motion(part: PhysicalPart, pose: Transform3D, motion: Vector3, terrain: Array[AABB]) -> bool:
	if terrain.is_empty() or part.body.collision_mask != HANDOFF_TERRAIN_MASK:
		return _test_projection_motion(part.body, pose, motion)
	# Anchor projection translates a centered box without rotating it.
	# Sweep its current world extents, retaining the solver margin.
	var bounds := pose * AABB(-part.half_size, part.half_size * 2.0)
	var sweep := AABB(bounds.position + motion.min(Vector3.ZERO),
		bounds.size + motion.abs()).grow(PROJECTION_COLLISION_MARGIN)
	for obstacle in terrain:
		if sweep.intersects(obstacle):
			return _test_projection_motion(part.body, pose, motion)
	return false

func _should_soften_corner_shoulders(frame: int) -> bool:
	if not reconcile_attack_shoulders or not _limit_first_contact_stretch or only_lab_floor \
			or frame - _launch_frame > roundi(WALL_SHOULDER_SLIDE_WINDOW * Engine.physics_ticks_per_second):
		return false
	# Check the current boxes before anchor projection can clear one of the
	# contacts. A fast launch into two faces can drive the cones past sideways
	# in a single solve, before the regular overshoot bias can take effect.
	var chest := bodies.Chest as PhysicalBone3D
	var torso := PhysicsServer3D.body_get_direct_state(chest.get_rid())
	if torso == null:
		return false
	var first_normal := Vector3.ZERO
	var deepest_wall := 0.0
	var cones_open := true
	for name: String in ["Arm.L", "Arm.R"]:
		var arm: PhysicalBone3D = bodies[name]
		var state := PhysicsServer3D.body_get_direct_state(arm.get_rid())
		if state == null:
			return false
		var points := _terrain_contacts_at(arm, state.get_space_state(), state.transform)
		var normal := Vector3.ZERO
		var deepest := PROJECTION_COLLISION_MARGIN
		for i in range(0, points.size(), 2):
			var offset := points[i + 1] - points[i]
			var depth := offset.length()
			if depth > deepest and absf(offset.y) < MAX_WALL_NORMAL_Y * depth:
				deepest = depth
				normal = offset / depth
		if normal.is_zero_approx() or absf(first_normal.dot(normal)) >= CORNER_SHOULDER_NORMAL_DOT:
			return false
		first_normal = normal
		deepest_wall = maxf(deepest_wall, deepest)
		var joint: Dictionary = source_joints[name]
		var child_pose: Transform3D = state.transform * joint.child_frame
		var parent_pose: Transform3D = torso.transform * joint.parent_frame
		cones_open = cones_open and child_pose.basis.x.dot(parent_pose.basis.x) >= CORNER_SHOULDER_OPEN_COS
	if not _corner_shoulder_bias_started and deepest_wall <= TERRAIN_DEEP_OVERLAP and not cones_open:
		return false
	_corner_shoulder_bias_started = true
	return true

func _stabilize_early_shoulder_cones(frame: int) -> void:
	var pursuit_contact := not reconcile_attack_shoulders and not pursuit_handoff_direction.is_zero_approx()
	if (not reconcile_attack_shoulders and not pursuit_contact) or not _limit_first_contact_stretch or sweep_baby_attack_handoff \
			or use_tuned_wall_sweep or only_lab_floor \
			or frame - _launch_frame > roundi(WALL_SHOULDER_SLIDE_WINDOW * Engine.physics_ticks_per_second):
		return
	var chest: PhysicalBone3D = bodies.Chest
	var torso := PhysicsServer3D.body_get_direct_state(chest.get_rid())
	if torso == null:
		return
	for name in ["Arm.R", "Arm.L"]:
		var arm: PhysicalBone3D = bodies[name]
		var state := PhysicsServer3D.body_get_direct_state(arm.get_rid())
		if state == null:
			continue
		var joint: Dictionary = source_joints[name]
		var child_axis: Vector3 = (state.transform * joint.child_frame).basis.x
		var parent_axis: Vector3 = (torso.transform * joint.parent_frame).basis.x
		var alignment := parent_axis.dot(child_axis)
		if alignment >= CONE_SUPPORT_OVERSHOOT_COS:
			continue
		if pursuit_contact:
			# A deeply pinned arm can wrench the joint as the free torso turns
			# through the near-perpendicular cone angle on its next solve.
			if alignment <= PURSUIT_BRACED_SHOULDER_COS and torso.get_contact_count() == 0 and _has_fixed_wall_contact(state) \
					and _shoulder_wall_penetration(arm, state) > TERRAIN_DEEP_OVERLAP:
				_set_source_joint_bias(source_joint_rids[name],
					INVERTED_CONE_BIAS if alignment <= 0.0 else PURSUIT_BRACED_SHOULDER_BIAS)
			continue
		# The opposite arm can load this shoulder through the chest before
		# this arm has a contact of its own.
		var other: PhysicalBone3D = bodies["Arm.L" if name == "Arm.R" else "Arm.R"]
		var arm_free := not _shoulder_touches_wall(arm)
		var wall_support := arm_free and _shoulder_touches_wall(other)
		var bias := INVERTED_CONE_BIAS if alignment <= 0.0 else CONE_OVERSHOOT_BIAS
		if not wall_support:
			if arm_free and alignment > 0.0 and alignment <= WALL_APPROACH_SHOULDER_COS \
					and _shoulder_reaches_wall(arm, state):
				bias = WALL_APPROACH_SHOULDER_BIAS
			elif not _shoulders_contact_distinct_walls(state, other):
				# The same cone can overshoot when one arm takes the first wall load.
				if arm_free or torso.get_contact_count() != 0 \
						or _shoulder_wall_penetration(arm, state) <= TERRAIN_DEEP_OVERLAP:
					continue
		_set_source_joint_bias(source_joint_rids[name], bias)


func _soften_free_shoulder_during_first_wall_rebound(frame: int) -> void:
	if not reconcile_attack_shoulders or not _limit_first_contact_stretch or only_lab_floor \
			or sweep_baby_attack_handoff or _wall_handoff_frame != _launch_frame or frame != _launch_frame + 1:
		return
	var torso := PhysicsServer3D.body_get_direct_state(bodies.Chest.get_rid())
	if torso == null:
		return
	for arm_name: String in ["Arm.L", "Arm.R"]:
		var arm: PhysicalBone3D = bodies[arm_name]
		var state := PhysicsServer3D.body_get_direct_state(arm.get_rid())
		if state == null or state.get_contact_count() != 0:
			continue
		# The first solve can move this arm deep into the wall before contacts
		# are reported. Rebound changes the chest motion on the next solve.
		var points := _terrain_contacts_at(arm, state.get_space_state(), state.transform)
		for i in range(0, points.size(), 2):
			var offset := points[i + 1] - points[i]
			var depth := offset.length()
			if depth <= TERRAIN_DEEP_OVERLAP or absf(offset.y) >= depth * MAX_WALL_NORMAL_Y:
				continue
			var opposite_name := "Arm.R" if arm_name == "Arm.L" else "Arm.L"
			var opposite := PhysicsServer3D.body_get_direct_state(bodies[opposite_name].get_rid())
			if opposite == null or opposite.get_contact_count() != 0:
				continue
			# Keep the ordinary joint bias if the free arm follows the torso
			# closely along the wall.
			var relative_travel := (opposite.linear_velocity - torso.linear_velocity) * state.step
			var slide := relative_travel.slide(offset / depth).slide(Vector3.UP)
			if slide.length_squared() > SOURCE_ANCHOR_TOLERANCE ** 2:
				_set_source_joint_bias(source_joint_rids[opposite_name], CORNER_SHOULDER_BIAS)
				break


func _soften_shoulder_entering_corner() -> void:
	if not reconcile_attack_shoulders or not _limit_first_contact_stretch or only_lab_floor \
			or sweep_baby_attack_handoff or use_tuned_wall_sweep:
		return
	var torso := PhysicsServer3D.body_get_direct_state(bodies.Chest.get_rid())
	if torso == null or torso.get_contact_count() != 0:
		return
	# The arm and head can load different wall faces before the first contact
	# manifold. Soften the shoulder for the upcoming solve without moving the rig.
	for name: String in ["Arm.L", "Arm.R"]:
		var joint: RID = source_joint_rids[name]
		if _source_joint_biases.get(joint, _initial_source_joint_bias) <= CORNER_ENTRY_SHOULDER_BIAS:
			continue
		var arm: PhysicalBone3D = bodies[name]
		var state := PhysicsServer3D.body_get_direct_state(arm.get_rid())
		if state == null or state.get_contact_count() != 0:
			continue
		var points := _terrain_contacts_at(arm, state.get_space_state(), state.transform)
		for i in range(0, points.size(), 2):
			var separation := points[i + 1] - points[i]
			var depth := separation.length()
			if depth <= TERRAIN_DEEP_RESIDUAL or absf(separation.y) >= depth * MAX_WALL_NORMAL_Y \
					or state.linear_velocity.dot(separation) >= 0.0:
				continue
			if _head_overlaps_other_wall(separation / depth):
				_set_source_joint_bias(joint, CORNER_ENTRY_SHOULDER_BIAS)
				break


func _head_overlaps_other_wall(normal: Vector3) -> bool:
	var head: PhysicalBone3D = bodies.Head
	var state := PhysicsServer3D.body_get_direct_state(head.get_rid())
	if state == null:
		return false
	var points := _terrain_contacts_at(head, state.get_space_state(), state.transform)
	for i in range(0, points.size(), 2):
		var separation := points[i + 1] - points[i]
		var depth := separation.length()
		if depth > PROJECTION_COLLISION_MARGIN and absf(separation.y) < depth * MAX_WALL_NORMAL_Y \
				and absf(separation.dot(normal)) < depth * CORNER_SHOULDER_NORMAL_DOT:
			return true
	return false


func _shoulder_reaches_wall(arm: PhysicalBone3D, state: PhysicsDirectBodyState3D) -> bool:
	var collider := arm.get_child(0) as CollisionShape3D
	var shape := collider.shape as BoxShape3D
	var half_size := shape.size * 0.5
	var bounds := (state.transform * collider.transform) * AABB(-half_size, shape.size)
	var travel := state.linear_velocity * state.step
	# Enclose the next translation and the reach of the box as it rotates.
	var reach := bounds.merge(AABB(bounds.position + travel, bounds.size)).grow(half_size.length())
	for hit in _query_handoff_bounds(state.get_space_state(), reach, arm.collision_mask):
		if hit.collider != _flat_floor.get_parent() and _is_fixed_wall(hit.collider):
			return true
	return false


func _shoulders_contact_distinct_walls(state: PhysicsDirectBodyState3D, other: PhysicalBone3D) -> bool:
	if state.get_contact_count() == 0:
		return false
	var opposite_state := PhysicsServer3D.body_get_direct_state(other.get_rid())
	if opposite_state == null:
		return false
	for contact in state.get_contact_count():
		var normal := state.get_contact_local_normal(contact)
		if absf(normal.y) >= MAX_WALL_NORMAL_Y or not _is_fixed_wall(state.get_contact_collider_object(contact)):
			continue
		# Reported contacts can persist through a tick without any box overlap.
		for opposite_contact in opposite_state.get_contact_count():
			var opposite := opposite_state.get_contact_local_normal(opposite_contact)
			if absf(opposite.y) < MAX_WALL_NORMAL_Y and absf(normal.dot(opposite)) < CORNER_SHOULDER_NORMAL_DOT \
					and _is_fixed_wall(opposite_state.get_contact_collider_object(opposite_contact)):
				return true
	return false


func _shoulder_touches_wall(arm: PhysicalBone3D) -> bool:
	var state := PhysicsServer3D.body_get_direct_state(arm.get_rid())
	if state == null:
		return false
	if _has_fixed_wall_contact(state):
		return true
	# The box can already intersect a face before the solver reports a contact.
	var points := _terrain_contacts_at(arm, state.get_space_state(), state.transform)
	for i in range(0, points.size(), 2):
		var offset := points[i + 1] - points[i]
		var depth := offset.length()
		if depth > PROJECTION_COLLISION_MARGIN and absf(offset.y) < MAX_WALL_NORMAL_Y * depth:
			return true
	return false


func _save_wall_sweep_positions() -> void:
	for name: String in _tuned_wall_poses:
		var body: PhysicalBone3D = bodies[name]
		var state := PhysicsServer3D.body_get_direct_state(body.get_rid())
		if state != null:
			_tuned_wall_poses[name] = state.transform.origin

func _sweep_tuned_lab_walls(through_wall_only := false) -> void:
	# A fast, rotating part can reach the far side before Godot reports its
	# first contact. Sweep its centre and leave surface contacts to the solver.
	for name: String in _tuned_wall_poses:
		var body: PhysicalBone3D = bodies[name]
		var state := PhysicsServer3D.body_get_direct_state(body.get_rid())
		if state == null:
			continue
		var start := _tuned_wall_poses[name]
		var finish := state.transform.origin
		var travel := finish - start
		if Vector2(travel.x, travel.z).length_squared() <= PROJECTION_COLLISION_MARGIN ** 2:
			continue
		var space := state.get_space_state()
		_handoff_ray.collision_mask = body.collision_mask
		var velocity := state.linear_velocity
		# Sweep the remaining slide from the contact so it cannot cross
		# another face of the same corner.
		for sweep in 3:
			_handoff_ray.from = start
			_handoff_ray.to = finish
			var hit := space.intersect_ray(_handoff_ray)
			if not hit.is_empty() and is_instance_valid(_flat_floor) \
					and hit.collider == _flat_floor.get_parent() and hit.normal.is_equal_approx(Vector3.UP):
				hit = _wall_after_flat_floor(space, body, state.transform, hit.position, finish)
			if through_wall_only:
				hit = _confirmed_baby_wall_entry(space, body, state.transform, name, start, finish, hit, sweep == 0)
			if hit.is_empty() or not _is_fixed_wall(hit.collider) or absf(hit.normal.y) >= MAX_WALL_NORMAL_Y:
				start = finish
				break
			if use_baby_floor_anchors and use_tuned_floor_support:
				use_baby_floor_anchors = false
				_baby_wall_anchors = true
			var point: Vector3 = hit.position
			var normal: Vector3 = hit.normal
			start = point + normal * (2.0 * PROJECTION_COLLISION_MARGIN)
			finish = start + (finish - point).slide(normal)
			var closing := velocity.dot(normal)
			if closing < 0.0:
				velocity -= normal * closing
			if start.distance_squared_to(finish) <= PROJECTION_COLLISION_MARGIN ** 2:
				break
		if start != state.transform.origin:
			var pose := state.transform
			pose.origin = start
			state.transform = pose
			state.linear_velocity = velocity

func _confirmed_baby_wall_entry(space: PhysicsDirectSpaceState3D, body: PhysicalBone3D, pose: Transform3D,
		part_name: String, start: Vector3, finish: Vector3, forward: Dictionary, actual_step: bool) -> Dictionary:
	var valid_forward := not forward.is_empty() and _is_fixed_wall(forward.collider) \
		and absf(forward.normal.y) < MAX_WALL_NORMAL_Y
	var entry: Dictionary = _baby_handoff_wall_entries.get(part_name, {}) if actual_step else {}
	if not valid_forward and entry.is_empty():
		return {}
	_handoff_ray.from = finish
	_handoff_ray.to = start
	var reverse := space.intersect_ray(_handoff_ray)
	if valid_forward and _same_wall_shape(forward, reverse) and (reverse.normal as Vector3).dot(forward.normal) < 0.0:
		_baby_handoff_wall_entries.erase(part_name)
		return forward
	if not entry.is_empty() and _same_wall_shape(entry, reverse):
		# A ray starting inside misses the entry face. Check that the old
		# sample was inside the same shape before using the saved face.
		_baby_handoff_wall_entries.erase(part_name)
		if (reverse.normal as Vector3).dot(entry.normal) < -0.99 and _wall_shape_contains(space, start, entry):
			var collider := body.get_child(0) as CollisionShape3D
			var box := collider.shape as BoxShape3D
			if box != null:
				# Seat the whole arm box on the entry side in a two-step crossing.
				var normal: Vector3 = entry.normal
				var world_box := pose * collider.transform
				var radius := (world_box.basis.transposed() * normal).abs().dot(box.size * 0.5)
				entry.position += normal * (radius - normal.dot(world_box.origin - pose.origin))
			return entry
	if actual_step and valid_forward and _wall_shape_contains(space, finish, forward):
		_baby_handoff_wall_entries[part_name] = forward
	return {}

static func _same_wall_shape(hit: Dictionary, other: Dictionary) -> bool:
	return not other.is_empty() and hit.rid == other.rid and hit.shape == other.shape

func _wall_shape_contains(space: PhysicsDirectSpaceState3D, point: Vector3, wall: Dictionary) -> bool:
	_handoff_entry_point_query.position = point
	_handoff_entry_point_query.collision_mask = _handoff_ray.collision_mask
	for overlap: Dictionary in space.intersect_point(_handoff_entry_point_query, 4):
		if _same_wall_shape(wall, overlap):
			return true
	return false


func _wall_after_flat_floor(space: PhysicsDirectSpaceState3D, body: PhysicalBone3D,
		pose: Transform3D, contact: Vector3, finish: Vector3) -> Dictionary:
	var floor_box := _flat_floor.shape as BoxShape3D
	var floor_pose := _flat_floor.global_transform
	if floor_box == null or _flat_floor.disabled or not floor_pose.basis.y.is_equal_approx(Vector3.UP) \
			or not floor_pose.basis.get_scale().is_equal_approx(Vector3.ONE):
		return {}
	var half := floor_box.size * 0.5
	if absf(contact.y - floor_pose.origin.y - half.y) > PROJECTION_COLLISION_MARGIN:
		return {}
	var collider := body.get_child(0) as CollisionShape3D
	var shape := collider.shape as BoxShape3D
	pose.origin = finish
	var bounds := (floor_pose.affine_inverse() * pose * collider.transform) * AABB(-shape.size * 0.5, shape.size)
	if bounds.position.x < -half.x or bounds.end.x > half.x \
			or bounds.position.z < -half.z or bounds.end.z > half.z:
		return {}
	# Follow the rest of the horizontal path across the floor. Only an
	# obstacle that reaches the ground can block this part of the sweep.
	var height := contact.y + 2.0 * PROJECTION_COLLISION_MARGIN
	_handoff_ray.from = Vector3(contact.x, height, contact.z)
	_handoff_ray.to = Vector3(finish.x, height, finish.z)
	var wall := space.intersect_ray(_handoff_ray)
	if not wall.is_empty() and is_zero_approx(wall.normal.y):
		return wall
	return {}

func _init() -> void:
	_defer_inherited = true

func setup(target: Skeleton3D, part_layout: Array = PARTS, bone_names: Dictionary = {},
		body_offsets: Dictionary = {}, authored_joints: Dictionary = {}, prepared: PackedScene = null) -> void:
	super.setup(target, part_layout, bone_names, body_offsets, authored_joints, prepared)
	_sample_names.clear()
	_sample_bone_ids.clear()
	_sample_body_offsets.clear()
	_crowd_pose.clear()
	_crowd_prior.clear()
	_pending_poses = 0
	for name: String in bodies:
		var body: PhysicalBone3D = bodies[name]
		_sample_names.append(name)
		_sample_bone_ids.append(body.get_bone_id())
		_sample_body_offsets.append(body.body_offset)

func prepare_source_joints() -> void:
	# Bind the authored data at spawn. Attach the native joints after simulation starts.
	_prepared_source_joints.clear()
	for child_name: String in source_joints:
		_prepared_source_joints.append(_prepare_source_joint(child_name))

func _build_source_joints() -> void:
	if _prepared_source_joints.is_empty():
		super._build_source_joints()
	else:
		for projection in _prepared_source_joints:
			_attach_source_joint(projection)
		_prepared_source_joints.clear()
	var baby_attack_launch := sweep_baby_attack_handoff and _limit_first_contact_stretch and not use_tuned_wall_sweep
	if not baby_attack_launch and not _baby_attack_near_wall and _baby_shoulder_near_wall.is_empty():
		return
	# The first solve can apply a large angular impulse before the live
	# cone correction gets a chance to lower its bias.
	for joint: PhysicalPart in _source_anchor_projections:
		var near_wall := _baby_attack_near_wall or joint.name == _baby_shoulder_near_wall
		var shoulder := joint.name == "Arm.L" or joint.name == "Arm.R"
		if not near_wall and not (baby_attack_launch and shoulder):
			continue
		var parent_pose: Transform3D = current[source_joints[joint.name].parent] * joint.parent_frame
		var child_pose: Transform3D = current[joint.name] * joint.child_frame
		if not near_wall:
			# Attack windup can raise the shoulder inside the handoff fitting
			# threshold. Use the captured pose and only soften its cone.
			var lift := child_pose.origin.y - parent_pose.origin.y
			if lift <= SOURCE_ANCHOR_TOLERANCE or lift > 2.0 * SOURCE_ANCHOR_TOLERANCE:
				continue
		if parent_pose.basis.x.dot(child_pose.basis.x) <= 0.0:
			_set_source_joint_bias(joint.joint, CONE_OVERSHOOT_BIAS)

func _attach_source_joint(projection: PhysicalPart) -> void:
	if joint_span_multiplier != 1.0:
		projection.swing_span = minf(projection.swing_span * joint_span_multiplier, PI)
		projection.twist_span = minf(projection.twist_span * joint_span_multiplier, PI)
	super._attach_source_joint(projection)
	# Discover the engine's default once, after the first real cone is created.
	if _initial_source_joint_bias == INF:
		var native_bias := PhysicsServer3D.cone_twist_joint_get_param(projection.joint,
			PhysicsServer3D.CONE_TWIST_JOINT_BIAS)
		_initial_source_joint_bias = CONE_DEFAULT_BIAS if is_equal_approx(native_bias, CONE_DEFAULT_BIAS) else native_bias

# Retain every evaluated bone and root at physics rate. Only the last two
# samples need body offsets and world transforms when handing off to physics.
func record_crowd_pose(delta: float, held_pose: bool) -> void:
	var world_pose := skeleton.global_transform
	sample_delta = delta
	if held_pose and _pending_poses > 0:
		# Turning or sliding a planted actor changes its world velocity even
		# when both samples share exactly the same skeleton-space transforms.
		_prior_uses_current_bones = true
		_crowd_prior_world = _sampled_skeleton_transform
		_same_pose_history = world_pose == _crowd_prior_world
		_sampled_skeleton_transform = world_pose
		_pending_poses = 2
	else:
		if _crowd_pose.is_empty():
			_crowd_pose.resize(_sample_bone_ids.size())
			_crowd_prior.resize(_sample_bone_ids.size())
		_prior_uses_current_bones = false
		var next := _crowd_prior
		_crowd_prior = _crowd_pose
		_crowd_pose = next
		_crowd_prior_world = _sampled_skeleton_transform
		_sampled_skeleton_transform = world_pose
		_same_pose_history = false
		_pending_poses = mini(2, _pending_poses + 1)
		for i in _sample_bone_ids.size():
			_crowd_pose[i] = skeleton.get_bone_global_pose(_sample_bone_ids[i])
	sample_count += 1

func _flush_crowd_poses() -> void:
	if _pending_poses == 0:
		return
	var prior := _crowd_pose if _prior_uses_current_bones else _crowd_prior
	for i in _sample_names.size():
		var name := _sample_names[i]
		var pose := _sampled_skeleton_transform * _crowd_pose[i] * _sample_body_offsets[i]
		if _same_pose_history:
			previous[name] = pose
		elif _pending_poses == 2:
			previous[name] = _crowd_prior_world * prior[i] * _sample_body_offsets[i]
		elif sample_count > 1:
			previous[name] = current[name]
		current[name] = pose
	_pending_poses = 0

func sample(delta: float, held_pose := false, world_pose: Transform3D = skeleton.global_transform) -> void:
	if _pending_poses:
		_flush_crowd_poses()
	sample_delta = delta
	if held_pose and sample_count > 0 and _sampled_skeleton_transform == world_pose:
		# A held pose still advances the history clock. Keep the buffers distinct
		# so the first moving sample can produce the correct inherited velocity.
		if not _same_pose_history:
			for name in _sample_names:
				previous[name] = current[name]
			_same_pose_history = true
		sample_count += 1
		return
	_same_pose_history = false
	# Both dictionaries keep the same body keys, so the older buffer can be overwritten.
	var next := previous
	previous = current
	current = next
	_sampled_skeleton_transform = world_pose
	for i in _sample_names.size():
		current[_sample_names[i]] = (_sampled_skeleton_transform * skeleton.get_bone_global_pose(_sample_bone_ids[i])
			* _sample_body_offsets[i])
	sample_count += 1

func restore_prior_loop_pose(player: AnimationPlayer, phase: float, world: Transform3D, step: float) -> void:
	# Reconstruct just the missing penultimate pose on a lethal hit. Averaging
	# over an entire offscreen batch changes the spin at a stride reversal.
	_flush_crowd_poses()
	var now := player.current_animation_position
	player.seek(fposmod(phase, player.current_animation_length), true, true)
	for i in _sample_names.size():
		previous[_sample_names[i]] = world * skeleton.get_bone_global_pose(_sample_bone_ids[i]) * _sample_body_offsets[i]
	player.seek(now, true, true)
	sample_delta = step
	_same_pose_history = false

func prepare_handoff_samples(delta: float, verify_transform: bool) -> void:
	_flush_crowd_poses()
	# A Lab fixture can reposition a zombie between its last living sample
	# and the hit. The clearance query and the physics rig need the same pose.
	if sample_count >= 2 and (not verify_transform \
			or _sampled_skeleton_transform.is_equal_approx(skeleton.global_transform)):
		return
	sample(delta)
	sample(delta)

func _handoff_wall_clearance() -> Vector3:
	_baby_attack_near_wall = false
	if not is_instance_valid(_flat_floor):
		return super._handoff_wall_clearance()
	_baby_shoulder_near_wall = &""
	# A stagger can be queued while the last evaluated attack pose still has
	# raised shoulders. Check the sampled body and wall before the first solve.
	var detect_blended_baby_pose := use_baby_floor_anchors and not sweep_baby_attack_handoff
	if ((reconcile_attack_shoulders and sweep_baby_attack_handoff) or detect_blended_baby_pose) \
			and not use_tuned_wall_sweep and not only_lab_floor:
		_baby_shoulder_near_wall = _find_baby_shoulder_near_wall(_blended_attack_wall_travel)
	if detect_blended_baby_pose and not _baby_shoulder_near_wall.is_empty():
		sweep_baby_attack_handoff = true
	var shoulder_blocked_by_wall := (
		(reconcile_attack_shoulders and not sweep_baby_attack_handoff)
		or not _baby_shoulder_near_wall.is_empty()) and _fit_attack_shoulders()

	if not pursuit_handoff_direction.is_zero_approx() and not only_lab_floor and not use_tuned_wall_sweep:
		_fit_pursuit_handoff()

	# Only skip the detailed queries when the entire captured rig clears terrain.
	var bounds: AABB
	var collision_mask := 0
	var first := true
	for part in _physical_parts:
		var pose: Transform3D = current[part.name]
		# All six rigid Lab colliders use the centered boxes registered at setup.
		# Sample their current pose after any shoulder adjustment.
		var box := pose * AABB(-part.half_size, part.half_size * 2.0)
		bounds = box if first else bounds.merge(box)
		collision_mask |= part.body.collision_mask
		first = false
	bounds = bounds.grow(PROJECTION_COLLISION_MARGIN)
	# A shallow overlap with the floor top is left to the native solver.
	# With only the flat floor on the terrain mask, no other object can
	# veto the existing top-only shortcut.
	if only_lab_floor and collision_mask == HANDOFF_TERRAIN_MASK:
		var floor_body := _flat_floor.get_parent() as StaticBody3D
		if floor_body != null and _is_floor_top_overlap(floor_body.get_rid(), bounds, true):
			return Vector3.ZERO
	var space := skeleton.get_world_3d().direct_space_state
	if collision_mask == HANDOFF_TERRAIN_MASK and _clears_known_handoff_terrain(bounds):
		return _fit_stagger_without_body_shift(space)
	var overlaps := _query_handoff_bounds(space, bounds, collision_mask)
	if sweep_baby_attack_handoff and not use_tuned_wall_sweep:
		for overlap: Dictionary in overlaps:
			if overlap.collider != _flat_floor.get_parent() and _is_fixed_wall(overlap.collider):
				_baby_attack_near_wall = true
				break
	if overlaps.is_empty():
		return _fit_stagger_without_body_shift(space)
	if overlaps.size() == 1 and _is_floor_top_overlap(overlaps[0].rid, bounds):
		return _fit_stagger_without_body_shift(space)
	var wall_tolerance := PROJECTION_COLLISION_MARGIN if use_tuned_wall_sweep else SOURCE_ANCHOR_TOLERANCE
	if wall_handoff_animation != null and (shoulder_blocked_by_wall or _handoff_straddles_wall(
			space, collision_mask, Vector3.ZERO, wall_tolerance, {})
			or _handoff_arm_needs_clearance(space, overlaps)):
		_wall_handoff_frame = Engine.get_physics_frames()
		# All candidate poses share the rig's collision configuration.
		if collision_mask == HANDOFF_TERRAIN_MASK:
			for body: PhysicalBone3D in bodies.values():
				if body.collision_mask != HANDOFF_TERRAIN_MASK:
					continue
				var collider := body.get_child(0) as CollisionShape3D
				if collider.transform == Transform3D.IDENTITY:
					var query: PhysicsShapeQueryParameters3D = _handoff_box_queries.get(collider.shape)
					if query != null:
						_handoff_query_snapshot[body] = query
						# Every candidate uses the same local box and collider offset.
						var size: Vector3 = (collider.shape as BoxShape3D).size
						_handoff_box_snapshot[body] = AABB(-0.5 * size, size)
		var shift := _blend_wall_handoff(space, collision_mask, overlaps, bounds)
		if reconcile_attack_shoulders and not sweep_baby_attack_handoff and not use_tuned_wall_sweep:
			if _limit_first_contact_stretch:
				# The blend can free an arm while leaving its translated shoulder high.
				# Retry the anchor fit on the cleared launch pose.
				_fit_attack_shoulders(shift)
			if shoulder_blocked_by_wall and shift.is_zero_approx() and overlaps.size() == 1:
				_clear_seated_handoff_shoulders(space, overlaps[0].rid)
		_handoff_query_snapshot.clear()
		_handoff_box_snapshot.clear()
		return shift
	var shift := super._handoff_wall_clearance()
	if shift.is_zero_approx():
		_fit_stagger_without_body_shift(space)
	elif reconcile_stagger_shoulders and not only_lab_floor and not use_tuned_wall_sweep:
		_fit_stagger_shoulders_at_wall(space, shift)
	if not pursuit_handoff_direction.is_zero_approx() and _limit_first_contact_stretch and not use_tuned_wall_sweep \
			and is_equal_approx(shift.length_squared(), HANDOFF_MAX_SHIFT ** 2):
		_blend_embedded_pursuit_shoulder(space, shift)
	if shift.is_zero_approx() or not reconcile_attack_shoulders or not _limit_first_contact_stretch \
			or use_tuned_wall_sweep or overlaps.size() != 1:
		return shift
	var wall: RID = overlaps[0].rid
	if not _is_fixed_wall(overlaps[0].collider) or not _is_single_box(wall):
		return shift
	return _clear_sabre_shoulder_handoff(space, wall, shift)


func _clears_known_handoff_terrain(bounds: AABB) -> bool:
	var obstacles := _lab_terrain_bounds_for_tick()
	if obstacles.is_empty():
		return false
	if obstacles[0].intersects(bounds) and not _is_floor_top_overlap(_flat_floor.get_parent().get_rid(), bounds):
		return false
	for i in range(1, obstacles.size()):
		if obstacles[i].intersects(bounds):
			return false
	return true

func _query_handoff_bounds(space: PhysicsDirectSpaceState3D, bounds: AABB, collision_mask: int) -> Array[Dictionary]:
	if _handoff_bounds_query == null:
		_handoff_bounds_shape = BoxShape3D.new()
		_handoff_bounds_query = PhysicsShapeQueryParameters3D.new()
		_handoff_bounds_query.shape = _handoff_bounds_shape
	_handoff_bounds_shape.size = bounds.size
	_handoff_bounds_query.transform = Transform3D(Basis.IDENTITY, bounds.get_center())
	_handoff_bounds_query.collision_mask = collision_mask
	return space.intersect_shape(_handoff_bounds_query, 2)


func _find_baby_shoulder_near_wall(travel := Vector3.ZERO) -> StringName:
	var shoulder := &""
	var space := skeleton.get_world_3d().direct_space_state
	var reach := DEFAULT_LAUNCH_SPEED_LIMIT * get_physics_process_delta_time()
	var padding := Vector3(reach, PROJECTION_COLLISION_MARGIN, reach)
	for name: String in ["Arm.L", "Arm.R"]:
		var spec: Dictionary = source_joints[name]
		var pose: Transform3D = current[name]
		var child: Transform3D = pose * spec.child_frame
		var parent: Transform3D = current[spec.parent] * spec.parent_frame
		if child.basis.x.dot(parent.basis.x) > 0.0:
			continue
		if child.origin.distance_squared_to(parent.origin) <= (2.0 * SOURCE_ANCHOR_TOLERANCE) ** 2:
			continue
		var arm: PhysicalBone3D = bodies[name]
		if not travel.is_zero_approx() and (not _test_projection_motion(arm, pose, travel)
				or not _is_fixed_wall(_projection_hit.get_collider())
				or absf(_projection_hit.get_collision_normal().y) >= MAX_WALL_NORMAL_Y):
			continue
		var collider := arm.get_child(0) as CollisionShape3D
		var shape := collider.shape as BoxShape3D
		var bounds := (pose * collider.transform) * AABB(-shape.size * 0.5, shape.size)
		bounds = AABB(bounds.position - padding, bounds.size + 2.0 * padding)
		for hit in _query_handoff_bounds(space, bounds, arm.collision_mask):
			if hit.collider != _flat_floor.get_parent() and _is_fixed_wall(hit.collider):
				# Keep the original corner handoff when both shoulders can meet cover.
				if not shoulder.is_empty():
					return &""
				shoulder = StringName(name)
				break
	return shoulder


func _clear_sabre_shoulder_handoff(space: PhysicsDirectSpaceState3D, wall: RID, shift: Vector3) -> Vector3:
	# A swung-out shoulder can catch on the small residual overlap allowed
	# by the ordinary handoff. Clear it before the first solve can kick the arm.
	var normal := shift.normalized()
	var overlap := PROJECTION_COLLISION_MARGIN
	for name: String in ["Arm.L", "Arm.R"]:
		var joint: Dictionary = source_joints[name]
		var child: Transform3D = current[name] * joint.child_frame
		var parent: Transform3D = current[joint.parent] * joint.parent_frame
		if child.basis.x.normalized().dot(parent.basis.x.normalized()) >= SABRE_HANDOFF_SHOULDER_SWING_COS:
			continue
		var pose: Transform3D = current[name].translated(shift)
		var points := _terrain_contacts_at(bodies[name], space, pose)
		for i in range(0, points.size(), 2):
			var separation := points[i + 1] - points[i]
			var depth := separation.dot(normal)
			if depth > overlap and depth >= separation.length() - PROJECTION_COLLISION_MARGIN:
				overlap = depth
	if overlap <= PROJECTION_COLLISION_MARGIN \
			or overlap > HANDOFF_WALL_REST_OVERLAP + PROJECTION_COLLISION_MARGIN:
		return shift
	var clearance := normal * (overlap + PROJECTION_COLLISION_MARGIN)
	if (shift + clearance).length_squared() > HANDOFF_MAX_SHIFT ** 2:
		return shift
	# The extra retreat is away from this box. Sweep every part against the
	# remaining geometry so stepping out of one wall cannot enter another.
	for name: String in current:
		if _test_projection_motion(bodies[name], current[name].translated(shift), clearance, wall):
			return shift
	return shift + clearance

func _fit_pursuit_handoff() -> void:
	var terrain := _lab_terrain_bounds_for_tick()
	if terrain.size() < 2:
		return
	var travel := pursuit_handoff_direction * PURSUIT_HANDOFF_SWEEP
	var late_travel := pursuit_handoff_direction * PURSUIT_RAISED_SHOULDER_SWEEP
	var left_pose: Transform3D = current["Arm.L"]
	var right_pose: Transform3D = current["Arm.R"]
	for name: String in ["Head", "Arm.L", "Arm.R"]:
		var part: PhysicalBone3D = bodies[name]
		var pose: Transform3D = current[name]
		var joint: Dictionary = source_joints[name]
		var gap: Vector3 = (current[joint.parent] * joint.parent_frame).origin - (pose * joint.child_frame).origin
		var distance := gap.length()
		if distance <= 2.5 * SOURCE_ANCHOR_TOLERANCE:
			continue
		var collider := part.get_child(0) as CollisionShape3D
		var shape := collider.shape as BoxShape3D
		if shape == null:
			continue
		var bounds := (pose * collider.transform) * AABB(-0.5 * shape.size, shape.size)
		var raised_shoulder := name != "Head" and gap.y < -SOURCE_ANCHOR_TOLERANCE
		var reach_travel := late_travel if raised_shoulder else travel
		var reach := bounds.merge(AABB(bounds.position + reach_travel, bounds.size)).grow(PURSUIT_HANDOFF_SWEEP_MARGIN)
		var beside_wall := false
		for index in range(1, terrain.size()):
			if reach.intersects(terrain[index]):
				beside_wall = true
				break
		if not beside_wall:
			continue
		var late_contact := not _test_projection_motion(part, pose, travel)
		if late_contact:
			if not raised_shoulder:
				continue
			# Leave the existing fit in charge if the opposite arm has an earlier contact.
			var other: PhysicalBone3D = bodies["Arm.R" if name == "Arm.L" else "Arm.L"]
			var other_pose := right_pose if name == "Arm.L" else left_pose
			if _test_projection_motion(other, other_pose, travel) or not _test_projection_motion(part, pose, late_travel):
				continue
		var wall := _projection_hit.get_collider() as PhysicsBody3D
		if not _is_fixed_wall(wall) or absf(_projection_hit.get_collision_normal().y) >= MAX_WALL_NORMAL_Y:
			continue
		# Leave the authored joint tolerance. Only apply a shift whose entire
		# path is clear before the wall can load that limb on the first solve.
		var motion := (gap * (1.0 - SOURCE_ANCHOR_TOLERANCE / distance)).limit_length(HANDOFF_MAX_SHIFT)
		if _test_projection_motion(part, pose, motion):
			var normal := _projection_hit.get_collision_normal()
			if name == "Head" or not is_zero_approx(_projection_hit.get_collision_safe_fraction()) \
					or absf(normal.y) >= MAX_WALL_NORMAL_Y or not _is_fixed_wall(_projection_hit.get_collider()):
				continue
			# A shallow starting overlap can hide a clear path out of the wall.
			# Sweep the retreat and then the rest of the intended shift.
			var retreat := _wall_overlap_retreat(part, pose, shape.size * 0.5, motion, normal)
			if retreat.is_zero_approx() \
					or retreat.length_squared() > (HANDOFF_WALL_REST_OVERLAP + 2.0 * PROJECTION_COLLISION_MARGIN) ** 2 \
					or _test_projection_motion(part, pose.translated(retreat), motion - retreat):
				continue
		if late_contact and _test_projection_motion(part, pose.translated(motion), late_travel):
			continue
		_translate_handoff_part(name, part, motion)

func _blend_embedded_pursuit_shoulder(space: PhysicsDirectSpaceState3D, shift: Vector3) -> void:
	if wall_handoff_idle_pose.size() != skeleton.get_bone_count():
		return
	var wall_normal := shift.normalized()
	for name: String in ["Arm.L", "Arm.R"]:
		var arm: PhysicalBone3D = bodies[name]
		var captured: Transform3D = current[name]
		var depth := _deepest_contact(_terrain_contacts_at(arm, space, captured.translated(shift)))
		# This local blend only fits an arm within the ordinary retreat range.
		if depth <= 2.0 * SOURCE_ANCHOR_TOLERANCE or depth > HANDOFF_MAX_SHIFT:
			continue
		var bone := arm.get_bone_id()
		var parent_pose := skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.get_bone_parent(bone))
		var idle := parent_pose * wall_handoff_idle_pose[bone] * arm.body_offset
		var fit := captured.interpolate_with(idle, PURSUIT_EMBEDDED_SHOULDER_IDLE_WEIGHT)
		var points := _terrain_contacts_at(arm, space, fit.translated(shift))
		var side_recovery := Vector3.ZERO
		for i in range(0, points.size(), 2):
			var separation := points[i + 1] - points[i]
			var amount := separation.length()
			if amount <= HANDOFF_WALL_REST_OVERLAP or absf(separation.y) >= amount * MAX_WALL_NORMAL_Y:
				continue
			if absf(separation.dot(wall_normal)) < amount * CORNER_SHOULDER_NORMAL_DOT \
					and separation.length_squared() > side_recovery.length_squared():
				side_recovery = separation
		if side_recovery.is_zero_approx() or side_recovery.length_squared() > SOURCE_ANCHOR_TOLERANCE ** 2:
			continue
		fit.origin += side_recovery
		var midway := captured.interpolate_with(fit, 0.5)
		# The common retreat has reached its limit. Verify that blending this
		# arm reduces the remaining overlap without deepening a neighboring contact.
		if not _pursuit_shoulder_pose_fits(arm, space, midway.translated(shift), wall_normal, depth) \
				or not _pursuit_shoulder_pose_fits(arm, space, fit.translated(shift), wall_normal, depth - FLOOR_CONTACT_SLOP):
			continue
		skeleton.set_bone_global_pose(bone, skeleton.global_transform.affine_inverse() * fit * arm.body_offset.affine_inverse())
		current[name] = fit
		# Apply the same world translation and local rotation to the older pose.
		# The difference between the two samples still gives the inherited velocity.
		var older: Transform3D = previous[name]
		older.origin += fit.origin - captured.origin
		older.basis *= captured.basis.inverse() * fit.basis
		previous[name] = older


func _pursuit_shoulder_pose_fits(arm: PhysicalBone3D, space: PhysicsDirectSpaceState3D,
		pose: Transform3D, wall_normal: Vector3, max_depth: float) -> bool:
	var points := _terrain_contacts_at(arm, space, pose)
	for i in range(0, points.size(), 2):
		var separation := points[i + 1] - points[i]
		var depth := separation.length()
		if depth > PROJECTION_COLLISION_MARGIN \
				and (depth > max_depth or (depth > HANDOFF_WALL_REST_OVERLAP \
				and separation.dot(wall_normal) < depth - PROJECTION_COLLISION_MARGIN)):
			return false
	return true


func _fit_attack_shoulders(shift := Vector3.ZERO) -> bool:
	# A&S can translate the shoulders during windup. Seat the MD2 joints
	# before the first solve so the cone joints start from connected anchors.
	var space := skeleton.get_world_3d().direct_space_state
	var blocked_by_wall := false
	# The first solve has not populated the anchor cache yet.
	var terrain := _lab_terrain_bounds_for_tick()
	for part in _physical_parts:
		var name := part.name
		if name != "Arm.L" and name != "Arm.R":
			continue
		var joint: Dictionary = source_joints[name]
		var pose: Transform3D = current[name]
		var gap: Vector3 = (current[joint.parent] * joint.parent_frame).origin - (pose * joint.child_frame).origin
		if gap.length_squared() <= (2.0 * SOURCE_ANCHOR_TOLERANCE) ** 2:
			continue
		var arm := part.body
		var launch_pose := pose.translated(shift)
		var motion := gap
		if _test_box_motion(part, launch_pose, gap, terrain):
			motion = Vector3.ZERO
			if _limit_first_contact_stretch:
				motion = _shoulder_handoff_slide(arm, space, launch_pose, gap)
			if motion.is_zero_approx() and _limit_first_contact_stretch and not sweep_baby_attack_handoff \
					and not use_tuned_wall_sweep:
				motion = _fit_shoulder_between_wall_faces(arm, space, launch_pose, gap)
			if motion.is_zero_approx():
				# The box can be embedded while its centre still clears the wall.
				# Let the existing wall handoff choose a pose in that case.
				var points := _terrain_contacts_at(arm, space, launch_pose)
				for i in range(0, points.size(), 2):
					var offset := points[i + 1] - points[i]
					var depth := offset.length()
					if depth > TERRAIN_DEEP_RESIDUAL and absf(offset.y) < depth * MAX_WALL_NORMAL_Y:
						blocked_by_wall = true
						break
				continue
		_translate_handoff_part(name, arm, motion)
	return blocked_by_wall

func _fit_stagger_without_body_shift(space: PhysicsDirectSpaceState3D) -> Vector3:
	# A raised shoulder may need clearance even when the whole rig can stay in place.
	if not reconcile_stagger_shoulders or only_lab_floor or use_tuned_wall_sweep:
		return Vector3.ZERO
	_fit_stagger_shoulders_at_wall(space, Vector3.ZERO)
	return Vector3.ZERO


func _fit_stagger_shoulders_at_wall(space: PhysicsDirectSpaceState3D, shift: Vector3) -> void:
	# The last evaluated pose can still hold an arm high after the stagger starts.
	# Work from the displaced launch pose so a shallow wall overlap can clear.
	for name: String in ["Arm.L", "Arm.R"]:
		var joint: Dictionary = source_joints[name]
		var arm: PhysicalBone3D = bodies[name]
		var pose: Transform3D = current[name]
		var gap: Vector3 = (current[joint.parent] * joint.parent_frame).origin - (pose * joint.child_frame).origin
		if gap.y >= 0.0 or gap.length_squared() <= (2.0 * SOURCE_ANCHOR_TOLERANCE) ** 2:
			continue
		var launch_pose := pose.translated(shift)
		var gap_blocked := _test_projection_motion(arm, launch_pose, gap) and _projection_hit.get_collision_count() > 0
		if shift.is_zero_approx():
			var clear_motion := Vector3.ZERO
			if gap_blocked and _projection_hit.get_collision_safe_fraction() <= UNSHIFTED_STAGGER_CONTACT_FRACTION:
				clear_motion = _fit_unshifted_stagger_arm(arm, space, launch_pose, gap)
			if clear_motion.is_zero_approx():
				# A clear anchor path can still hit a wall during the first transport step.
				clear_motion = _fit_approaching_stagger_arm(arm, space, launch_pose, gap)
			if not clear_motion.is_zero_approx():
				_translate_handoff_part(name, arm, clear_motion)
				_stagger_wall_shoulder_fitted = true
			continue
		if not gap_blocked or _projection_hit.get_collision_safe_fraction() > 0.0:
			continue
		var wall_normal := _projection_hit.get_collision_normal()
		var shifted_along_wall := absf(shift.normalized().dot(wall_normal)) < CORNER_SHOULDER_NORMAL_DOT \
			and absf(wall_normal.y) < MAX_WALL_NORMAL_Y and _is_fixed_wall(_projection_hit.get_collider())
		var motion := _shoulder_handoff_slide(arm, space, launch_pose, gap)
		if motion.is_zero_approx() or motion.dot(wall_normal) > SOURCE_ANCHOR_TOLERANCE:
			var clear_motion := _fit_approaching_stagger_arm(arm, space, launch_pose, gap, false)
			if clear_motion.is_zero_approx() and shifted_along_wall:
				# The torso moved clear of one face, but the raised arm can still
				# straddle both. Let the two-plane fit supply the wall clearance.
				var tangent := gap.slide(wall_normal) * STAGGER_CORNER_TANGENT_FIT
				clear_motion = _fit_shoulder_between_wall_faces(arm, space, launch_pose, tangent)
			if not clear_motion.is_zero_approx():
				_translate_handoff_part(name, arm, clear_motion)
				_stagger_wall_shoulder_fitted = true
			continue
		# Complete the retreat from the wall while leaving part of the arm height for the solver.
		motion = motion.project(wall_normal) + motion.slide(wall_normal) * STAGGER_SHOULDER_TANGENT_FIT
		_translate_handoff_part(name, arm, motion)


func _fit_approaching_stagger_arm(arm: PhysicalBone3D, space: PhysicsDirectSpaceState3D,
		pose: Transform3D, gap: Vector3, allow_direct := true) -> Vector3:
	var travel := _blended_attack_wall_travel
	if travel.is_zero_approx() or not _test_projection_motion(arm, pose, travel) \
			or _projection_hit.get_collision_count() == 0:
		return Vector3.ZERO
	var wall_normal := _projection_hit.get_collision_normal()
	var fraction := _projection_hit.get_collision_safe_fraction()
	if not _is_fixed_wall(_projection_hit.get_collider()) \
			or absf(wall_normal.y) >= MAX_WALL_NORMAL_Y:
		return Vector3.ZERO
	var facing := travel.normalized().dot(wall_normal)
	if facing >= -CORNER_SHOULDER_NORMAL_DOT:
		var late_side_entry := allow_direct and fraction > STAGGER_SIDE_ENTRY_STEP_FRACTION
		return _fit_stagger_corner_approach(arm, space, pose, gap, travel, wall_normal, late_side_entry)
	if not allow_direct or facing > -STAGGER_WALL_ENTRY_MIN_HEAD_ON_DOT or fraction <= 0.0:
		return Vector3.ZERO
	# The transport sweep already limits direct impacts to the first physics step.
	# Seat part of the raised shoulder along the wall before that impact.
	var motion := (gap - wall_normal * minf(gap.dot(wall_normal), 0.0)) * STAGGER_WALL_ENTRY_FIT
	if _test_projection_motion(arm, pose, motion):
		motion *= _projection_hit.get_collision_safe_fraction()
	if (gap - motion).length_squared() >= gap.length_squared() \
			or _deepest_contact(_terrain_contacts_at(arm, space, pose.translated(motion))) > PROJECTION_COLLISION_MARGIN:
		return Vector3.ZERO
	return motion


func _fit_stagger_corner_approach(arm: PhysicalBone3D, space: PhysicsDirectSpaceState3D,
		pose: Transform3D, gap: Vector3, travel: Vector3, side_normal: Vector3, late_side_entry: bool) -> Vector3:
	var side := _projection_hit.get_collider_rid()
	var side_fraction := _projection_hit.get_collision_safe_fraction()
	var direction := travel.normalized()
	if not _is_single_box(side):
		return Vector3.ZERO
	# Look past the shallow side contact for a second face in the direction of the throw.
	if not _test_projection_motion(arm, pose, travel, side) or _projection_hit.get_collision_count() == 0:
		return Vector3.ZERO
	var wall_normal := _projection_hit.get_collision_normal()
	var fraction := _projection_hit.get_collision_safe_fraction()
	if fraction <= 0.0 or not _is_fixed_wall(_projection_hit.get_collider()) \
			or absf(wall_normal.y) >= MAX_WALL_NORMAL_Y or absf(side_normal.dot(wall_normal)) >= CORNER_SHOULDER_NORMAL_DOT \
			or direction.dot(wall_normal) > -STAGGER_WALL_ENTRY_MIN_HEAD_ON_DOT:
		return Vector3.ZERO
	# A later side hit needs a second face at almost the same point in this step.
	if late_side_entry and absf(fraction - side_fraction) > STAGGER_CORNER_PAIRED_CONTACT_WINDOW:
		return Vector3.ZERO
	var points := _terrain_contacts_at(arm, space, pose)
	if late_side_entry and _deepest_contact(points) > PROJECTION_COLLISION_MARGIN:
		return Vector3.ZERO
	var depth := 0.0
	for i in range(0, points.size(), 2):
		var offset := points[i + 1] - points[i]
		var amount := offset.length()
		if amount <= PROJECTION_COLLISION_MARGIN:
			continue
		if amount > 3.0 * HANDOFF_WALL_REST_OVERLAP or offset.dot(side_normal) < 0.98 * amount:
			return Vector3.ZERO
		depth = maxf(depth, amount)
	var fit := STAGGER_WALL_ENTRY_FIT
	if late_side_entry:
		fit = STAGGER_CORNER_LATE_PAIR_FIT
	elif fraction > STAGGER_CORNER_SECOND_FACE_FRACTION:
		fit = STAGGER_CORNER_LATE_SECOND_FIT
	var motion := (gap - wall_normal * minf(gap.dot(wall_normal), 0.0)) * fit
	var side_exit := motion.dot(side_normal)
	var target := pose.translated(motion)
	if side_exit <= depth \
			or _deepest_contact(_terrain_contacts_at(arm, space, target)) > PROJECTION_COLLISION_MARGIN:
		return Vector3.ZERO
	# Sweep back so the arm can leave the known shallow overlap without crossing a new obstacle.
	if _test_projection_motion(arm, target, -motion):
		var excess := (1.0 - _projection_hit.get_collision_unsafe_fraction() - depth / side_exit) * motion.length()
		if _projection_hit.get_collision_count() == 0 or _projection_hit.get_collider_rid() != side \
				or excess > 2.0 * PROJECTION_COLLISION_MARGIN:
			return Vector3.ZERO
	return motion


func _fit_unshifted_stagger_arm(arm: PhysicalBone3D, space: PhysicsDirectSpaceState3D,
		pose: Transform3D, gap: Vector3) -> Vector3:
	var wall_normal := _projection_hit.get_collision_normal()
	if not _is_fixed_wall(_projection_hit.get_collider()) or absf(wall_normal.y) >= MAX_WALL_NORMAL_Y:
		return Vector3.ZERO
	var starting_wall := _projection_hit.get_collider_rid()
	var target_motion := gap * UNSHIFTED_STAGGER_SHOULDER_FIT
	var free_distance := maxf(-gap.dot(wall_normal), 0.0) * _projection_hit.get_collision_safe_fraction()
	var points := _terrain_contacts_at(arm, space, pose)
	var deepest := _deepest_contact(points)
	if deepest > 3.0 * HANDOFF_WALL_REST_OVERLAP:
		return Vector3.ZERO
	var depth := 0.0
	for i in range(0, points.size(), 2):
		var offset := points[i + 1] - points[i]
		var amount := offset.length()
		if amount <= PROJECTION_COLLISION_MARGIN:
			continue
		var plane := offset / amount
		if plane.dot(wall_normal) < 0.98:
			if deepest > 2.0 * HANDOFF_WALL_REST_OVERLAP:
				return Vector3.ZERO
			return _fit_shoulder_between_wall_faces(arm, space, pose, target_motion)
		depth = maxf(depth, amount)
	if depth <= PROJECTION_COLLISION_MARGIN:
		if free_distance > 2.0 * PROJECTION_COLLISION_MARGIN:
			return Vector3.ZERO
		var slide := _shoulder_handoff_slide(arm, space, pose, gap)
		return slide.project(wall_normal) + slide.slide(wall_normal) * UNSHIFTED_STAGGER_SHOULDER_FIT
	var clearance := 2.0 * PROJECTION_COLLISION_MARGIN
	if depth > HANDOFF_WALL_REST_OVERLAP:
		# Free the raised arm from a single wall before a direct throw. Leave
		# part of the anchor correction to the solver so the arm can still swing.
		var travel := _blended_attack_wall_travel.normalized()
		if travel.dot(wall_normal) > -STAGGER_WALL_ENTRY_MIN_HEAD_ON_DOT:
			return Vector3.ZERO
		target_motion = gap * EMBEDDED_STAGGER_SHOULDER_FIT
		if travel.slide(wall_normal).length_squared() < BRACED_STAGGER_MIN_WALL_SLIDE ** 2:
			# With little sideways travel, keep the raised arm closer to its
			# original horizontal position so the first wall hit can tip the rig.
			target_motion -= gap.slide(Vector3.UP) * (EMBEDDED_STAGGER_SHOULDER_FIT - EMBEDDED_STAGGER_DIRECT_HORIZONTAL_FIT)
		clearance += EMBEDDED_STAGGER_WALL_CLEARANCE
	elif target_motion.dot(wall_normal) <= depth:
		var travel := _blended_attack_wall_travel.normalized()
		if travel.dot(wall_normal) > -STAGGER_WALL_ENTRY_MIN_HEAD_ON_DOT:
			return Vector3.ZERO
		if travel.slide(wall_normal).length_squared() < BRACED_STAGGER_MIN_WALL_SLIDE ** 2:
			# Retain the shallow first contact so the wall still helps tip the rig.
			var motion := (Vector3.UP * gap.y * SHALLOW_STAGGER_VERTICAL_FIT \
				+ gap.slide(Vector3.UP) * SHALLOW_STAGGER_HORIZONTAL_FIT).slide(wall_normal)
			if not _is_single_box(starting_wall) or _test_projection_motion(arm, pose, motion, starting_wall):
				return Vector3.ZERO
			for fraction in [0.5, 1.0]:
				var points_at_pose := _terrain_contacts_at(arm, space, pose.translated(motion * fraction))
				if _deepest_contact(points_at_pose) > depth + PROJECTION_COLLISION_MARGIN:
					return Vector3.ZERO
			return motion
		# Clear the shallow overlap when the throw also travels along the wall.
		target_motion = gap * BRACED_STAGGER_SHOULDER_FIT
	var shift := depth + clearance - target_motion.dot(wall_normal)
	if shift > SOURCE_ANCHOR_TOLERANCE:
		if depth > HANDOFF_WALL_REST_OVERLAP:
			return _fit_stagger_arm_on_wall(arm, space, pose, gap, starting_wall, wall_normal, depth)
		return Vector3.ZERO
	var motion := target_motion + wall_normal * maxf(shift, 0.0)
	var target := pose.translated(motion)
	# The first retreat can enter the other face of a tight corner.
	var other_points := _terrain_contacts_at(arm, space, target)
	var side_normal := Vector3.ZERO
	var side_depth := 0.0
	for i in range(0, other_points.size(), 2):
		var offset := other_points[i + 1] - other_points[i]
		var amount := offset.length()
		if amount <= PROJECTION_COLLISION_MARGIN:
			continue
		var plane := offset / amount
		if absf(plane.y) >= MAX_WALL_NORMAL_Y or absf(plane.dot(wall_normal)) > 0.1 \
				or amount + 2.0 * PROJECTION_COLLISION_MARGIN > SOURCE_ANCHOR_TOLERANCE:
			return Vector3.ZERO
		if side_depth > 0.0 and side_normal.dot(plane) < 0.99:
			return Vector3.ZERO
		side_normal = plane
		side_depth = maxf(side_depth, amount)
	if side_depth > 0.0:
		motion += side_normal * (side_depth + 2.0 * PROJECTION_COLLISION_MARGIN)
		target = pose.translated(motion)
		if _deepest_contact(_terrain_contacts_at(arm, space, target)) > PROJECTION_COLLISION_MARGIN:
			return Vector3.ZERO
	var separation := motion.dot(wall_normal)
	if separation <= depth:
		return Vector3.ZERO
	# The reverse sweep may reach the original overlap but must otherwise stay clear.
	if _test_projection_motion(arm, target, -motion):
		var excess := (1.0 - _projection_hit.get_collision_unsafe_fraction() - depth / separation) * motion.length()
		if excess > 2.0 * PROJECTION_COLLISION_MARGIN:
			return Vector3.ZERO
	return motion


func _fit_stagger_arm_on_wall(arm: PhysicalBone3D, space: PhysicsDirectSpaceState3D,
		pose: Transform3D, gap: Vector3, wall: RID, normal: Vector3, depth: float) -> Vector3:
	# Keep a shallow brace when fully extracting the arm would exceed its
	# retreat allowance. The native contact can still tip the body into a fall.
	var retreat := depth - STAGGER_BRACE_OVERLAP
	var motion := gap.slide(normal) * STAGGER_BRACE_TANGENT_FIT + normal * retreat
	if not _is_single_box(wall) or _test_projection_motion(arm, pose, motion, wall):
		return Vector3.ZERO
	for fraction in [0.5, 1.0]:
		var points := _terrain_contacts_at(arm, space, pose.translated(motion * fraction))
		var allowed_depth: float = depth - retreat * fraction + 2.0 * PROJECTION_COLLISION_MARGIN
		for i in range(0, points.size(), 2):
			var offset := points[i + 1] - points[i]
			var amount := offset.length()
			if amount > PROJECTION_COLLISION_MARGIN and (offset.dot(normal) < 0.98 * amount or amount > allowed_depth):
				return Vector3.ZERO
	return motion


func _clear_seated_handoff_shoulders(space: PhysicsDirectSpaceState3D, wall: RID) -> void:
	# The anchored pose can still overlap the wall by the allowed rest depth.
	# Clear that shallow overlap before the first solver impulse.
	for name in ["Arm.L", "Arm.R"]:
		var joint: Dictionary = source_joints[name]
		var arm: PhysicalBone3D = bodies[name]
		var pose: Transform3D = current[name]
		var gap: Vector3 = (current[joint.parent] * joint.parent_frame).origin - (pose * joint.child_frame).origin
		if gap.length_squared() > SOURCE_ANCHOR_TOLERANCE ** 2:
			continue
		if not _test_projection_motion(arm, pose, Vector3.ZERO) or _projection_hit.get_collider_rid() != wall:
			continue
		var motion := _shoulder_handoff_slide(arm, space, pose, gap)
		var distance := motion.length()
		if distance < HANDOFF_WALL_REST_OVERLAP or distance > HANDOFF_WALL_REST_OVERLAP + 3.0 * PROJECTION_COLLISION_MARGIN \
				or (gap - motion).length_squared() > SOURCE_ANCHOR_TOLERANCE ** 2:
			continue
		_translate_handoff_part(name, arm, motion)


func _translate_handoff_part(name: String, part: PhysicalBone3D, motion: Vector3) -> void:
	var bone := part.get_bone_id()
	var parent_pose := skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.get_bone_parent(bone))
	skeleton.set_bone_pose_position(bone, skeleton.get_bone_pose_position(bone) + parent_pose.basis.inverse() * motion)
	# Shift both samples so reseating the joint contributes no launch velocity.
	current[name] = current[name].translated(motion)
	previous[name] = previous[name].translated(motion)


func _fit_shoulder_between_wall_faces(arm: PhysicalBone3D, space: PhysicsDirectSpaceState3D,
		pose: Transform3D, gap: Vector3) -> Vector3:
	var normals: Array[Vector3] = []
	var depths: Array[float] = []
	var points := _terrain_contacts_at(arm, space, pose)
	for i in range(0, points.size(), 2):
		var offset := points[i + 1] - points[i]
		var depth := offset.length()
		if depth <= PROJECTION_COLLISION_MARGIN:
			continue
		if absf(offset.y) >= depth * MAX_WALL_NORMAL_Y or depth > TERRAIN_DEEP_RESIDUAL:
			return Vector3.ZERO
		var normal := offset / depth
		if normals.is_empty() or (normals.size() == 1 and absf(normal.dot(normals[0])) < CORNER_SHOULDER_NORMAL_DOT):
			normals.append(normal)
			depths.append(depth)
			continue
		var face := -1
		for index in normals.size():
			if normals[index].dot(normal) > 0.99:
				face = index
				break
		if face < 0:
			return Vector3.ZERO
		depths[face] = maxf(depths[face], depth)
	if normals.size() != 2:
		return Vector3.ZERO
	# Find the closest motion to the anchor that clears both wall planes.
	var first := normals[0]
	var second := normals[1]
	var dot := first.dot(second)
	var a := depths[0] + 2.0 * PROJECTION_COLLISION_MARGIN - gap.dot(first)
	var b := depths[1] + 2.0 * PROJECTION_COLLISION_MARGIN - gap.dot(second)
	var motion := gap
	if a > 0.0 and b <= a * dot:
		motion += first * a
	elif b > 0.0 and a <= b * dot:
		motion += second * b
	elif maxf(a, b) > 0.0:
		motion += (first * (a - dot * b) + second * (b - dot * a)) / (1.0 - dot * dot)
	if (motion - gap).length_squared() > SOURCE_ANCHOR_TOLERANCE ** 2:
		return Vector3.ZERO
	var first_exit := motion.dot(first)
	var second_exit := motion.dot(second)
	if first_exit <= depths[0] or second_exit <= depths[1]:
		return Vector3.ZERO
	var target := pose.translated(motion)
	if _deepest_contact(_terrain_contacts_at(arm, space, target)) > PROJECTION_COLLISION_MARGIN:
		return Vector3.ZERO
	# Sweep back from the clear target. A hit before the two starting
	# overlaps means another obstacle blocks the path.
	var escape_fraction := maxf(depths[0] / first_exit, depths[1] / second_exit)
	if _test_projection_motion(arm, target, -motion):
		var excess := (1.0 - _projection_hit.get_collision_unsafe_fraction() - escape_fraction) * motion.length()
		if excess > 2.0 * PROJECTION_COLLISION_MARGIN:
			return Vector3.ZERO
	return motion


func _shoulder_handoff_slide(arm: PhysicalBone3D, space: PhysicsDirectSpaceState3D, pose: Transform3D,
		gap: Vector3) -> Vector3:
	if _projection_hit.get_collision_count() == 0:
		return Vector3.ZERO
	var wall := _projection_hit.get_collider() as PhysicsBody3D
	var wall_rid := _projection_hit.get_collider_rid()
	var normal := _projection_hit.get_collision_normal()
	if not _is_fixed_wall(wall) or not _is_single_box(wall_rid) or absf(normal.y) >= MAX_WALL_NORMAL_Y:
		return Vector3.ZERO
	if is_zero_approx(_projection_hit.get_collision_safe_fraction()):
		# Clear an initial overlap before sliding. A small residual at the
		# anchor leaves room for the arm when the exact target is inside the wall.
		var shape := (arm.get_child(0) as CollisionShape3D).shape as BoxShape3D
		var reach := gap + normal * (1.5 * SOURCE_ANCHOR_TOLERANCE)
		var retreat := _wall_overlap_retreat(arm, pose, shape.size * 0.5, reach, normal)
		if not retreat.is_zero_approx():
			var remaining := gap - retreat
			var along_wall := remaining.slide(normal) + normal * maxf(remaining.dot(normal), 0.0)
			if not _test_projection_motion(arm, pose.translated(retreat), along_wall):
				return retreat + along_wall
	var motion := gap.slide(normal)
	if motion.is_zero_approx() or (gap - motion).length() > SOURCE_ANCHOR_TOLERANCE:
		return Vector3.ZERO
	# Sweep against the other geometry and check the contacted wall
	# separately, since a grazing overlap can block a parallel sweep.
	if _deepest_contact(_terrain_contacts_at(arm, space, pose)) > PROJECTION_COLLISION_MARGIN \
			or _test_projection_motion(arm, pose, motion, wall_rid):
		return Vector3.ZERO
	var middle := _deepest_contact(_terrain_contacts_at(arm, space, pose.translated(0.5 * motion)))
	var end := _deepest_contact(_terrain_contacts_at(arm, space, pose.translated(motion)))
	return motion if maxf(middle, end) <= PROJECTION_COLLISION_MARGIN else Vector3.ZERO

static func _is_fixed_wall(body: Object) -> bool:
	return body is StaticBody3D or (body is RigidBody3D and body.freeze)

func _handoff_arm_needs_clearance(space: PhysicsDirectSpaceState3D, overlaps: Array[Dictionary]) -> bool:
	var wall_shapes := 0
	var floor_body := _flat_floor.get_parent()
	for hit in overlaps:
		var blocker: Object = hit.collider
		if blocker != floor_body and _is_fixed_wall(blocker):
			wall_shapes += PhysicsServer3D.body_get_shape_count(hit.rid)
	var compound_wall := wall_shapes >= 2
	var check_deep_pursuit_corner := not pursuit_handoff_direction.is_zero_approx() and not use_tuned_wall_sweep
	if not compound_wall and not check_deep_pursuit_corner:
		return false
	# The arm box can catch opposing faces or an underside while its centre clears the walls.
	for name in ["Arm.L", "Arm.R"]:
		var points := _terrain_contacts_at(bodies[name], space, current[name])
		var normals: Array[Vector3] = []
		var deep_wall_normals: Array[Vector3] = []
		for i in range(0, points.size(), 2):
			var separation := points[i + 1] - points[i]
			var depth := separation.length()
			if depth <= HANDOFF_MIN_WALL_OVERLAP:
				continue
			if compound_wall and separation.y <= -depth * HANDOFF_SUPPORT_NORMAL_Y:
				return true
			if absf(separation.y) >= depth * MAX_WALL_NORMAL_Y:
				continue
			var normal := separation / depth
			if compound_wall:
				for other in normals:
					if normal.dot(other) < -0.90:
						return true
				normals.append(normal)
			if check_deep_pursuit_corner and depth > HANDOFF_MAX_SHIFT:
				# A whole-body shift cannot free a pursuit shoulder embedded
				# beyond that shift limit in two separate faces.
				for other in deep_wall_normals:
					if absf(normal.dot(other)) < CORNER_SHOULDER_NORMAL_DOT:
						return true
				deep_wall_normals.append(normal)
	return false

func _is_floor_top_overlap(hit: RID, bounds: AABB, allow_above := false) -> bool:
	var floor_body := _flat_floor.get_parent() as StaticBody3D
	var floor_shape := _flat_floor.shape as BoxShape3D
	if floor_body == null or floor_shape == null or _flat_floor.disabled or hit != floor_body.get_rid() \
			or PhysicsServer3D.body_get_shape_count(hit) != 1:
		return false
	var pose := _flat_floor.global_transform
	if pose.basis != Basis.IDENTITY:
		return false
	var half := floor_shape.size * 0.5
	var low := pose.origin - half
	var high := pose.origin + half
	# Only skip a shallow top overlap with enough room that a box cannot
	# contact a side. Floor penetration is still resolved by the solver.
	var depth := high.y - bounds.position.y
	if depth < 0.0:
		return allow_above
	if depth > floor_shape.size.y * 0.5 or bounds.end.y <= high.y:
		return false
	return bounds.position.x > low.x + depth and bounds.end.x < high.x - depth \
		and bounds.position.z > low.z + depth and bounds.end.z < high.z - depth

static func capture_wall_handoff_idle(rig: Skeleton3D, animation: AnimationPlayer,
		clip: StringName) -> Array[Transform3D]:
	animation.stop()
	rig.reset_bone_poses()
	animation.play(clip)
	animation.advance(0.0)
	animation.pause()
	var pose: Array[Transform3D] = []
	for bone in rig.get_bone_count():
		pose.append(rig.get_bone_pose(bone))
	return pose

func _blend_wall_handoff(space: PhysicsDirectSpaceState3D, collision_mask: int,
		overlaps: Array[Dictionary], initial_bounds: AABB) -> Vector3:
	var wall := RID()
	var wall_bounds := AABB()
	var local_wall_bounds := AABB()
	var wall_from_world := Transform3D.IDENTITY
	var axis_aligned := false
	for overlap in overlaps:
		var candidate := overlap.collider as PhysicsBody3D
		if not _is_fixed_wall(candidate) or candidate == _flat_floor.get_parent() or not _is_single_box(candidate.get_rid()):
			continue
		var rid := candidate.get_rid()
		var pose: Transform3D = PhysicsServer3D.body_get_state(rid, PhysicsServer3D.BODY_STATE_TRANSFORM)
		pose *= PhysicsServer3D.body_get_shape_transform(rid, 0)
		var half: Vector3 = PhysicsServer3D.shape_get_data(PhysicsServer3D.body_get_shape(rid, 0))
		if pose.basis == Basis.IDENTITY:
			axis_aligned = true
			wall = rid
			wall_bounds = AABB(pose.origin - half, half * 2.0)
			wall_from_world = Transform3D.IDENTITY
			local_wall_bounds = wall_bounds
			break
		# Only admit level, unscaled boxes. Horizontal shifts have the same
		# maximum length in world and wall coordinates.
		if wall.is_valid() or pose.basis.y != Vector3.UP \
				or not pose.basis.is_equal_approx(pose.basis.orthonormalized()):
			continue
		wall = rid
		local_wall_bounds = AABB(-half, half * 2.0)
		wall_from_world = pose.affine_inverse()
		wall_bounds = pose * local_wall_bounds
	var region := AABB()
	var floor_bounds := AABB()
	if wall.is_valid():
		floor_bounds = _handoff_floor_bounds()
		if floor_bounds.has_volume():
			# Check one neighborhood for every blend. Only limbs fully within
			# this volume qualify for skipping the subsequent contact queries.
			region = initial_bounds.grow(0.45)
			if not _handoff_region_is_clear(space, collision_mask, wall, region):
				region = AABB()
	_handoff_ray_region = region
	_handoff_region_floor = floor_bounds
	_handoff_region_wall = wall_bounds
	_handoff_region_wall_local = local_wall_bounds
	_handoff_wall_from_world = wall_from_world
	var source: Array[Transform3D] = []
	for bone in skeleton.get_bone_count():
		source.append(skeleton.get_bone_pose(bone))
	var idle := wall_handoff_idle_pose
	if idle.size() != source.size():
		idle = capture_wall_handoff_idle(skeleton, wall_handoff_animation, wall_handoff_idle)
	else:
		# The cached pose drives every bone in the blend below. Keep the
		# living animation paused while ownership transfers to the simulator.
		wall_handoff_animation.pause()
	# Collision depends only on the sampled bones and their ancestors.
	var collision_bones := PackedInt32Array()
	var parent_bones := PackedInt32Array()
	for sampled_bone in _sample_bone_ids:
		var bone := sampled_bone
		while bone >= 0 and not collision_bones.has(bone):
			collision_bones.append(bone)
			bone = skeleton.get_bone_parent(bone)
			if bone >= 0 and not parent_bones.has(bone):
				parent_bones.append(bone)
	collision_bones.sort()

	# Search from the least visible correction. Interpolate the remaining
	# bones once the chosen blend is known.
	var selected_weight := 1.0
	var shift := Vector3.ZERO
	var shift_known := true
	var rays_clear := false
	for idle_weight: float in [0.25, 0.50, 0.75, 1.0]:
		selected_weight = idle_weight
		for bone in collision_bones:
			skeleton.set_bone_pose(bone, source[bone].interpolate_with(idle[bone], idle_weight))
		sample(sample_delta)
		# A blend can produce the same collider poses, especially from Idle.
		if idle_weight != 0.25 and current == previous and (idle_weight < 1.0 or shift_known):
			continue
		# Reject a trapped collider before looking for rays blocked at every shift.
		if idle_weight < 1.0 and _wall_handoff_part_cannot_clear(region, local_wall_bounds, floor_bounds, wall_from_world):
			shift_known = false
			continue
		if idle_weight < 1.0 and axis_aligned \
				and _wall_blocks_every_handoff_shift(space, collision_mask, wall, wall_bounds, region, floor_bounds):
			shift_known = false
			continue
		var clear_parts := _find_clear_handoff_parts(region, floor_bounds, wall_bounds)
		var candidate_shift := _solve_handoff_clearance(clear_parts, idle_weight < 1.0)
		if not candidate_shift.is_finite():
			shift_known = false
			continue
		shift = candidate_shift
		shift_known = true
		if idle_weight < 1.0 and _wall_handoff_is_clear(space, collision_mask, shift, "", {}, clear_parts):
			rays_clear = true
			break
	for bone in source.size():
		if not collision_bones.has(bone):
			skeleton.set_bone_pose(bone, source[bone].interpolate_with(idle[bone], selected_weight))
	var final_shift := _preserve_wall_handoff_branches(space, collision_mask, source, shift, parent_bones, rays_clear)
	_handoff_ray_region = AABB()
	return final_shift

func _handoff_floor_bounds() -> AABB:
	var floor := _flat_floor.get_parent() as StaticBody3D
	if floor == null or not _is_single_box(floor.get_rid()):
		return AABB()
	var rid := floor.get_rid()
	var pose: Transform3D = PhysicsServer3D.body_get_state(rid, PhysicsServer3D.BODY_STATE_TRANSFORM)
	pose *= PhysicsServer3D.body_get_shape_transform(rid, 0)
	if pose.basis != Basis.IDENTITY:
		return AABB()
	var half: Vector3 = PhysicsServer3D.shape_get_data(PhysicsServer3D.body_get_shape(rid, 0))
	return AABB(pose.origin - half, half * 2.0)

func _handoff_region_is_clear(space: PhysicsDirectSpaceState3D, collision_mask: int,
		wall: RID, region: AABB) -> bool:
	var floor := _flat_floor.get_parent() as StaticBody3D
	_handoff_bounds_shape.size = region.size
	_handoff_bounds_query.transform = Transform3D(Basis.IDENTITY, region.get_center())
	_handoff_bounds_query.collision_mask = collision_mask
	_handoff_bounds_query.exclude = [wall, floor.get_rid()]
	var clear := space.intersect_shape(_handoff_bounds_query, 1).is_empty()
	_handoff_bounds_query.exclude = []
	return clear

func _find_clear_handoff_parts(region: AABB, floor_bounds: AABB,
		wall_bounds: AABB) -> Dictionary[String, bool]:
	var clear_parts: Dictionary[String, bool] = {}
	if not region.has_volume():
		return clear_parts
	# Endpoints and midpoints can translate horizontally by at most HANDOFF_MAX_SHIFT.
	var margin := Vector3(HANDOFF_MAX_SHIFT, 0.0, HANDOFF_MAX_SHIFT) + Vector3.ONE * PROJECTION_COLLISION_MARGIN
	for part: PhysicalPart in _physical_parts:
		var shape_bounds: AABB = _handoff_box_snapshot.get(part.body, AABB())
		var pose: Transform3D = current[part.name]
		if not shape_bounds.has_volume():
			var collider := part.body.get_child(0) as CollisionShape3D
			var box := collider.shape as BoxShape3D
			if box == null:
				continue
			pose *= collider.transform
			shape_bounds = AABB(-0.5 * box.size, box.size)
		var bounds := pose * shape_bounds
		bounds.position -= margin
		bounds.size += 2.0 * margin
		if region.encloses(bounds) and not bounds.intersects(floor_bounds) and not bounds.intersects(wall_bounds):
			clear_parts[part.name] = true
	return clear_parts

func _wall_blocks_every_handoff_shift(space: PhysicsDirectSpaceState3D, collision_mask: int,
		wall: RID, bounds: AABB, region: AABB, floor_bounds: AABB) -> bool:
	# Handoff shifts translate both ends of the ray by at most 12 cm horizontally.
	# Require the whole shifted segment to enter the same side face of the box.
	var margin := HANDOFF_MAX_SHIFT + PROJECTION_COLLISION_MARGIN
	var origin := skeleton.global_position
	var low := bounds.position
	var high := bounds.end
	for pose: Transform3D in current.values():
		var endpoint := pose.origin
		if endpoint.y <= low.y + PROJECTION_COLLISION_MARGIN or endpoint.y >= high.y - PROJECTION_COLLISION_MARGIN:
			continue
		var start := Vector3(origin.x, endpoint.y, origin.z)
		var ray_bounds := AABB(start.min(endpoint), (endpoint - start).abs())
		var crosses_x := (start.x < low.x - margin and endpoint.x > low.x + margin) \
			or (start.x > high.x + margin and endpoint.x < high.x - margin)
		var crosses_z := (start.z < low.z - margin and endpoint.z > low.z + margin) \
			or (start.z > high.z + margin and endpoint.z < high.z - margin)
		if not ((crosses_x and ray_bounds.position.z > low.z + margin and ray_bounds.end.z < high.z - margin)
				or (crosses_z and ray_bounds.position.x > low.x + margin and ray_bounds.end.x < high.x - margin)):
			continue
		# Another collider in the swept ray can change which side the ray sees.
		var envelope := ray_bounds.grow(margin)
		# This region has already been tested with the wall and floor excluded.
		if region.has_volume() and region.encloses(envelope) and not envelope.intersects(floor_bounds):
			return true
		_handoff_bounds_shape.size = envelope.size
		_handoff_bounds_query.transform = Transform3D(Basis.IDENTITY, envelope.get_center())
		_handoff_bounds_query.collision_mask = collision_mask
		_handoff_bounds_query.exclude = [wall]
		var unobstructed := space.intersect_shape(_handoff_bounds_query, 1).is_empty()
		_handoff_bounds_query.exclude = []
		if unobstructed:
			return true
	return false

func _wall_handoff_part_cannot_clear(region: AABB, wall: AABB, floor_box: AABB,
		wall_from_world: Transform3D) -> bool:
	if not region.has_volume():
		return false
	var wall_axis := Vector3.AXIS_X if wall.size.x < wall.size.z else Vector3.AXIS_Z
	var tangent_axis := Vector3.AXIS_Z if wall_axis == Vector3.AXIS_X else Vector3.AXIS_X
	var shift_margin := HANDOFF_MAX_SHIFT + PROJECTION_COLLISION_MARGIN
	for name: String in ["Arm.L", "Arm.R", "Head"]:
		var body: PhysicalBone3D = bodies[name]
		var local_box: AABB = _handoff_box_snapshot.get(body, AABB())
		if not local_box.has_volume():
			continue
		var pose: Transform3D = current[name]
		var world_bounds := pose * local_box
		var bounds := world_bounds if wall_from_world == Transform3D.IDENTITY else (wall_from_world * pose) * local_box
		var low_depth := bounds.end[wall_axis] - wall.position[wall_axis]
		var high_depth := wall.end[wall_axis] - bounds.position[wall_axis]
		var in_wall := minf(low_depth, high_depth)
		if in_wall <= shift_margin + HANDOFF_WALL_REST_OVERLAP:
			continue
		var y_room := minf(bounds.position.y - wall.position.y, wall.end.y - bounds.end.y)
		var tangent_room := minf(bounds.position[tangent_axis] - wall.position[tangent_axis],
			wall.end[tangent_axis] - bounds.end[tangent_axis])
		# Leave enough room at the wall edges that only the two broad faces can separate the part.
		if minf(y_room, tangent_room) <= in_wall + 2.0 * shift_margin:
			continue
		var envelope := world_bounds.grow(shift_margin)
		if not region.encloses(envelope) or envelope.intersects(floor_box):
			continue
		# Neither broad face clears the allowed overlap at maximum travel.
		# The certified envelope rules out the floor, other colliders, and relief at a wall edge.
		return true
	return false

func _preserve_wall_handoff_branches(space: PhysicsDirectSpaceState3D, collision_mask: int,
		source: Array[Transform3D], shift: Vector3, parent_bones: PackedInt32Array, rays_clear: bool) -> Vector3:
	# Keep source rotation on branches that can move without reopening the overlap.
	# The ray origin, shift, mask and terrain stay fixed throughout this search.
	var skeleton_transform := skeleton.global_transform
	var origin := skeleton_transform.origin + shift
	_handoff_ray.collision_mask = collision_mask
	var wall_crossings: Dictionary[Vector3, bool] = {}
	# The last blend can be selected without a branch clearance check.
	# Verify its rays once so each independent limb can test just its own pose.
	if not rays_clear:
		rays_clear = not _handoff_straddles_wall(space, collision_mask, shift, 0.0, wall_crossings)
	for name in ["Head", "Arm.L", "Arm.R", "Leg.L", "Leg.R"]:
		var body: PhysicalBone3D = bodies[name]
		var bone := body.get_bone_id()
		var safe_pose := skeleton.get_bone_pose(bone)
		# From a verified pose, a terminal branch can only change its own ray.
		var sample_index := _sample_names.find(name)
		var independent_part := sample_index >= 0 and not parent_bones.has(bone) \
			and _sample_bone_ids.count(bone) == 1
		var check_single_part := rays_clear and independent_part
		var start_rotation := safe_pose.basis.get_rotation_quaternion()
		var target_rotation := source[bone].basis.get_rotation_quaternion()
		var scale := Basis.from_scale(safe_pose.basis.get_scale())
		for weight: float in [1.0, 0.5, 0.25]:
			var basis := Basis(start_rotation.slerp(target_rotation, weight)) * scale
			skeleton.set_bone_pose(bone, Transform3D(basis, safe_pose.origin))
			var clear := false
			if check_single_part:
				var pose := skeleton_transform * skeleton.get_bone_global_pose(bone) \
					* _sample_body_offsets[sample_index]
				clear = _wall_handoff_part_is_clear(space, body, pose.translated(shift)) \
					and not _wall_ray_crosses(space, origin, pose.origin, shift, 0.0, wall_crossings)
			else:
				sample(sample_delta)
				clear = _wall_handoff_is_clear(space, collision_mask, shift, name, wall_crossings)
			if clear:
				safe_pose = skeleton.get_bone_pose(bone)
				rays_clear = true
				break
		skeleton.set_bone_pose(bone, safe_pose)
		# Writing the pose can round its basis. Refresh the affected ray
		# before using the restored branch as evidence for the next one.
		if rays_clear:
			if independent_part:
				var pose := skeleton_transform * skeleton.get_bone_global_pose(bone) \
					* _sample_body_offsets[sample_index]
				rays_clear = not _wall_ray_crosses(space, origin, pose.origin, shift, 0.0, wall_crossings)
			else:
				rays_clear = skeleton.get_bone_pose(bone) == safe_pose
	# Both snapshots must agree so the correction itself doesn't become a launch impulse.
	sample(sample_delta)
	sample(sample_delta)
	return shift

func _wall_handoff_is_clear(space: PhysicsDirectSpaceState3D, collision_mask: int,
		shift: Vector3, changed_part: String, wall_crossings: Dictionary[Vector3, bool],
		clear_parts: Dictionary[String, bool] = {}) -> bool:
	# Reject embedded parts before checking rays across the rig.
	if not changed_part.is_empty():
		var pose: Transform3D = current[changed_part]
		return _wall_handoff_part_is_clear(space, bodies[changed_part], pose.translated(shift)) \
			and not _handoff_straddles_wall(space, collision_mask, shift, 0.0, wall_crossings)
	for name: String in current:
		# These parts clear terrain throughout the allowed horizontal shift.
		if clear_parts.has(name):
			continue
		var pose: Transform3D = current[name]
		if not _wall_handoff_part_is_clear(space, bodies[name], pose.translated(shift)):
			return false
	return not _handoff_straddles_wall(space, collision_mask, shift, 0.0, wall_crossings)

func _handoff_straddles_wall(space: PhysicsDirectSpaceState3D, collision_mask: int,
		shift: Vector3, tolerance: float, wall_crossings: Dictionary[Vector3, bool]) -> bool:
	# The synchronous query can reuse its parameters for the next body.
	_handoff_ray.collision_mask = collision_mask
	var origin := skeleton.global_position + shift
	for pose: Transform3D in current.values():
		if _wall_ray_crosses(space, origin, pose.origin, shift, tolerance, wall_crossings):
			return true
	return false

func _wall_ray_crosses(space: PhysicsDirectSpaceState3D, origin: Vector3, endpoint: Vector3,
		shift: Vector3, tolerance: float, wall_crossings: Dictionary[Vector3, bool]) -> bool:
	var cached: Variant = wall_crossings.get(endpoint)
	if cached != null:
		return cached
	var start := Vector3(origin.x, endpoint.y, origin.z)
	var finish := endpoint + shift
	if _handoff_ray_region.has_volume():
		# The region query excluded only the known floor and wall boxes.
		var ray_bounds := AABB(start.min(finish), (finish - start).abs()).grow(PROJECTION_COLLISION_MARGIN)
		if _handoff_ray_region.encloses(ray_bounds) and not _handoff_region_floor.intersects(ray_bounds):
			var clears_wall := not _handoff_region_wall.intersects(ray_bounds)
			if not clears_wall and _handoff_wall_from_world != Transform3D.IDENTITY:
				# The world-space box encloses empty space beside a rotated wall.
				var local_start := _handoff_wall_from_world * start
				var local_finish := _handoff_wall_from_world * finish
				var local_bounds := AABB(local_start.min(local_finish),
					(local_finish - local_start).abs()).grow(PROJECTION_COLLISION_MARGIN)
				clears_wall = not _handoff_region_wall_local.intersects(local_bounds)
			if clears_wall:
				wall_crossings[endpoint] = false
				return false
	var crosses := false
	if start.distance_squared_to(finish) > SOURCE_ANCHOR_TOLERANCE * SOURCE_ANCHOR_TOLERANCE:
		_handoff_ray.from = start
		_handoff_ray.to = finish
		var hit := space.intersect_ray(_handoff_ray)
		if not hit.is_empty() and _is_fixed_wall(hit.collider):
			var normal: Vector3 = hit.normal
			var point: Vector3 = hit.position
			crosses = absf(normal.y) < MAX_WALL_NORMAL_Y and normal.dot(point - finish) > tolerance
	wall_crossings[endpoint] = crosses
	return crosses

func _terrain_contacts_at(body: PhysicalBone3D, space: PhysicsDirectSpaceState3D, pose: Transform3D) -> Array[Vector3]:
	var query: PhysicsShapeQueryParameters3D = _handoff_query_snapshot.get(body)
	if query != null:
		if _handoff_ray_region.has_volume() and _handoff_wall_from_world != Transform3D.IDENTITY:
			# This snapshot shares the cached query's box and identity shape offset.
			# Test the exact candidate pose within the floor and wall-only region.
			var part_box: AABB = _handoff_box_snapshot[body]
			var wall_box := ((_handoff_wall_from_world * pose) * part_box).grow(PROJECTION_COLLISION_MARGIN)
			if not _handoff_region_wall_local.intersects(wall_box):
				var world_box := (pose * part_box).grow(PROJECTION_COLLISION_MARGIN)
				if _handoff_ray_region.encloses(world_box) and not _handoff_region_floor.intersects(world_box):
					return []
		# Set the pose just before the synchronous physics query.
		query.transform = pose
		return space.collide_shape(query, 16)
	return super._terrain_contacts_at(body, space, pose)


func is_near_lab_floor(tolerance: float, include_arena_caps := false) -> bool:
	if _is_near_support_box(_flat_floor, tolerance):
		return true
	if not include_arena_caps or only_lab_floor:
		return false
	var fixtures := _flat_floor.get_node_or_null("../../ArenaFixtures")
	if fixtures == null:
		return false
	for fixture in fixtures.get_children():
		if not fixture is StaticBody3D or (fixture.collision_layer & HANDOFF_TERRAIN_MASK) == 0:
			continue
		var cap := fixture.get_node_or_null("Collision") as CollisionShape3D
		if cap != null and not cap.disabled and _is_near_support_box(cap, tolerance):
			return true
	return false

func _is_near_support_box(receiver: CollisionShape3D, tolerance: float) -> bool:
	var floor_box := receiver.shape as BoxShape3D
	var floor_pose := receiver.global_transform
	if floor_box == null or floor_pose.basis.y.y < MIN_SUPPORT_NORMAL_Y \
			or not floor_pose.basis.get_scale().is_equal_approx(Vector3.ONE):
		return false
	var floor_half := floor_box.size * 0.5
	var floor_inverse := floor_pose.affine_inverse()
	var inner_minimum_y := INF
	for part in _parts:
		var body: PhysicalBone3D = bodies[part[0]]
		var size: Vector3 = part[2]
		var pose := floor_inverse * body.global_transform
		var bounds := pose * AABB(-size * 0.5, size)
		if bounds.position.x > floor_half.x or bounds.end.x < -floor_half.x \
				or bounds.position.z > floor_half.z or bounds.end.z < -floor_half.z:
			continue
		if bounds.position.x >= -floor_half.x and bounds.end.x <= floor_half.x \
				and bounds.position.z >= -floor_half.z and bounds.end.z <= floor_half.z:
			inner_minimum_y = minf(inner_minimum_y, bounds.position.y)
		elif bounds.position.y <= floor_half.y + tolerance and bounds.end.y >= floor_half.y - tolerance:
			# The lowest corner can hang beyond the lip while the rest of the part rolls on it.
			var edge_minimum_y := _floor_edge_minimum_y(pose, size * 0.5, bounds, floor_half)
			if absf(edge_minimum_y - floor_half.y) <= tolerance:
				return true
	return absf(inner_minimum_y - floor_half.y) <= tolerance

static func _floor_edge_minimum_y(pose: Transform3D, half: Vector3, bounds: AABB, floor_half: Vector3) -> float:
	var edges: Array[Plane] = []
	if bounds.position.x < -floor_half.x:
		edges.append(Plane(Vector3.LEFT, floor_half.x))
	if bounds.end.x > floor_half.x:
		edges.append(Plane(Vector3.RIGHT, floor_half.x))
	if bounds.position.z < -floor_half.z:
		edges.append(Plane(Vector3.FORWARD, floor_half.z))
	if bounds.end.z > floor_half.z:
		edges.append(Plane(Vector3.BACK, floor_half.z))
	var minimum_y := INF
	for axis in 3:
		var normal := pose.basis[axis]
		var side := 1.0 if normal.y < 0.0 else -1.0
		var center := pose.origin + normal * (half[axis] * side)
		var u := (axis + 1) % 3
		var v := (axis + 2) % 3
		var width := pose.basis[u] * half[u]
		var length := pose.basis[v] * half[v]
		var face := PackedVector3Array([
			center - width - length, center + width - length,
			center + width + length, center - width + length,
		])
		for edge in edges:
			face = Geometry3D.clip_polygon(face, edge)
			if face.is_empty():
				break
		for point in face:
			minimum_y = minf(minimum_y, point.y)
	return minimum_y

func has_flat_wall_rest_support(core_grounded: bool) -> bool:
	if not core_grounded:
		if _flat_floor.disabled:
			return false
		var floor_body := _flat_floor.get_parent()
		if not _body_supported_by(bodies["Leg.L"], floor_body) \
				or not _body_supported_by(bodies["Leg.R"], floor_body):
			return false
	for part in ["Head", "Chest"]:
		var body: PhysicalBone3D = bodies[part]
		var state := PhysicsServer3D.body_get_direct_state(body.get_rid())
		if state == null:
			continue
		for contact in state.get_contact_count():
			if absf(state.get_contact_local_normal(contact).y) < MAX_WALL_NORMAL_Y \
					and _is_fixed_wall(state.get_contact_collider_object(contact)):
				return true
	return false

func stagger_wall_descent_weight() -> float:
	if only_lab_floor or use_tuned_wall_sweep or not is_instance_valid(_flat_floor) or _flat_floor.disabled:
		return 0.0
	var floor_box := _flat_floor.shape as BoxShape3D
	if floor_box == null or not _flat_floor.global_basis.y.is_equal_approx(Vector3.UP):
		return 0.0
	var chest: PhysicalBone3D = bodies.Chest
	var chest_y := chest.global_position.y
	var height := chest_y - _flat_floor.global_position.y - floor_box.size.y * 0.5
	var speed := absf(chest.linear_velocity.y)
	if height <= STAGGER_WALL_DESCENT_HEIGHT.x or speed >= STAGGER_WALL_DESCENT_SPEED.y:
		return 0.0
	var height_weight := smoothstep(STAGGER_WALL_DESCENT_HEIGHT.x, STAGGER_WALL_DESCENT_HEIGHT.y, height)
	var speed_weight := 1.0 - smoothstep(STAGGER_WALL_DESCENT_SPEED.x, STAGGER_WALL_DESCENT_SPEED.y, speed)
	var legs_slipping := _stagger_slip_original_friction.has("Leg.L")
	var high_arm_contact := chest_y + STAGGER_LATERAL_SLIP_MIN_ARM_RISE
	for name in ["Head", "Arm.L", "Arm.R"]:
		if name == "Head" and not legs_slipping:
			continue
		var state := PhysicsServer3D.body_get_direct_state(bodies[name].get_rid())
		if state == null:
			continue
		for index in state.get_contact_count():
			var normal := state.get_contact_local_normal(index)
			if absf(normal.y) >= MAX_WALL_NORMAL_Y or not _is_fixed_wall(state.get_contact_collider_object(index)):
				continue
			if name == "Head" or state.get_contact_collider_position(index).y > high_arm_contact:
				# The height is measured from this floor. A leg supported only
				# by a raised fixture needs its usual terrain response.
				var floor := _flat_floor.get_parent()
				if not _body_supported_by(bodies["Leg.L"], floor) and not _body_supported_by(bodies["Leg.R"], floor):
					return 0.0
				return height_weight * speed_weight
	return 0.0


func has_unbalanced_single_wall_support(minimum_margin: float) -> bool:
	if not _upper_body_on_single_wall():
		return false
	var floor := _flat_floor.get_parent()
	if not _body_supported_by(bodies["Leg.L"], floor) or not _body_supported_by(bodies["Leg.R"], floor):
		return false
	var footprint := PackedVector2Array()
	for name in ["Leg.L", "Leg.R"]:
		var collider := bodies[name].get_child(0) as CollisionShape3D
		var half := (collider.shape as BoxShape3D).size * 0.5
		var pose := collider.global_transform
		for x: float in [-1.0, 1.0]:
			for y: float in [-1.0, 1.0]:
				for z: float in [-1.0, 1.0]:
					var corner := pose * (Vector3(x, y, z) * half)
					footprint.append(Vector2(corner.x, corner.z))
	# Use the complete foot boxes. Single reported points can lose their
	# contact patch for a tick even while the feet still carry the body.
	var hull := Geometry2D.convex_hull(footprint)
	var center := Vector3.ZERO
	var mass := 0.0
	for part in _physical_parts:
		var state := PhysicsServer3D.body_get_direct_state(part.rid)
		if state == null:
			return false
		center += (state.transform.origin + state.center_of_mass) * part.body.mass
		mass += part.body.mass
	var projected_center := Vector2(center.x, center.z) / mass
	if Geometry2D.is_point_in_polygon(projected_center, hull):
		return false
	for i in hull.size() - 1:
		var edge := Geometry2D.get_closest_point_to_segment(projected_center, hull[i], hull[i + 1])
		if edge.distance_to(projected_center) <= minimum_margin:
			return false
	return true


func _upper_body_on_single_wall() -> bool:
	var wall := RID()
	var face := -1
	var normal := Vector3.ZERO
	for name in ["Chest", "Head", "Leg.L", "Leg.R"]:
		var body: PhysicalBone3D = bodies[name]
		var state := PhysicsServer3D.body_get_direct_state(body.get_rid())
		if state == null:
			return false
		var upper_body: bool = name == "Chest" or name == "Head"
		var touched_wall := false
		for i in state.get_contact_count():
			var next := state.get_contact_local_normal(i)
			if absf(next.y) >= MAX_WALL_NORMAL_Y or not _is_fixed_wall(state.get_contact_collider_object(i)):
				continue
			if not upper_body:
				return false
			var rid := state.get_contact_collider(i)
			var shape := state.get_contact_collider_shape(i)
			if wall.is_valid() and (wall != rid or face != shape or normal.dot(next) < 0.95):
				return false
			wall = rid
			face = shape
			normal = next
			touched_wall = true
		if upper_body and not touched_wall:
			return false
	return true


func has_wall_rest_with_near_foot() -> bool:
	if _flat_floor.disabled or not has_flat_wall_rest_support(true):
		return false
	var floor_body := _flat_floor.get_parent()
	var left: PhysicalBone3D = bodies["Leg.L"]
	var right: PhysicalBone3D = bodies["Leg.R"]
	var left_supported := _body_supported_by(left, floor_body)
	var right_supported := _body_supported_by(right, floor_body)
	if left_supported == right_supported:
		return false
	var floor_box := _flat_floor.shape as BoxShape3D
	var floor_pose := _flat_floor.global_transform
	if floor_box == null or not floor_pose.basis.y.is_equal_approx(Vector3.UP) \
			or not floor_pose.basis.get_scale().is_equal_approx(Vector3.ONE):
		return false
	var foot := right if left_supported else left
	var collider := foot.get_child(0) as CollisionShape3D
	var size := (collider.shape as BoxShape3D).size
	var box := (floor_pose.affine_inverse() * collider.global_transform) * AABB(-size * 0.5, size)
	var half := floor_box.size * 0.5
	return box.position.x >= -half.x and box.end.x <= half.x \
		and box.position.z >= -half.z and box.end.z <= half.z \
		and absf(box.position.y - half.y) <= FLOOR_CONTACT_SLOP

func has_flat_corner_brace(max_linear := INF, max_angular := INF) -> bool:
	var floor_body := _flat_floor.get_parent()
	var foot_supported := false
	for name in ["Leg.L", "Leg.R"]:
		var body: PhysicalBone3D = bodies[name]
		if _body_supported_by(body, floor_body) and _body_below_speed(body, max_linear, max_angular):
			foot_supported = true
			break
	if not foot_supported or not _body_below_speed(bodies.Head, max_linear, max_angular) \
			or not _body_below_speed(bodies.Chest, max_linear, max_angular):
		return false
	var normals: Array[Vector3] = []
	var walls: Array[RID] = []
	var shapes := PackedInt32Array()
	for name in ["Head", "Chest"]:
		var body: PhysicalBone3D = bodies[name]
		var state := PhysicsServer3D.body_get_direct_state(body.get_rid())
		if state == null:
			continue
		for i in state.get_contact_count():
			var next := state.get_contact_local_normal(i)
			if absf(next.y) >= MAX_WALL_NORMAL_Y or not _is_fixed_wall(state.get_contact_collider_object(i)):
				continue
			var collider := state.get_contact_collider(i)
			var shape := state.get_contact_collider_shape(i)
			# Contact order can put a bevel before both supporting walls.
			# The two faces can belong to different shapes on one body.
			for previous in normals.size():
				if (collider != walls[previous] or shape != shapes[previous]) \
						and absf(normals[previous].dot(next)) < 0.25:
					return true
			normals.append(next)
			walls.append(collider)
			shapes.append(shape)
	return false

func has_stacked_wall_brace(max_linear: float, max_angular: float) -> bool:
	var head: PhysicalBone3D = bodies.Head
	if not _body_below_speed(head, max_linear, max_angular) \
			or not _body_below_speed(bodies.Chest, max_linear, max_angular):
		return false
	var floor_body := _flat_floor.get_parent()
	var foot_planted := false
	for name in ["Leg.L", "Leg.R"]:
		var foot: PhysicalBone3D = bodies[name]
		# The planted foot can rock under load while the torso stays supported.
		if _body_below_speed(foot, max_linear, INF) and _body_supported_by(foot, floor_body):
			foot_planted = true
			break
	if not foot_planted:
		return false
	var head_state := PhysicsServer3D.body_get_direct_state(head.get_rid())
	if head_state == null:
		return false
	for name in ["Arm.L", "Arm.R"]:
		var arm: PhysicalBone3D = bodies[name]
		if not _body_below_speed(arm, max_linear, max_angular):
			continue
		var arm_state := PhysicsServer3D.body_get_direct_state(arm.get_rid())
		if arm_state == null:
			continue
		for i in arm_state.get_contact_count():
			var normal := arm_state.get_contact_local_normal(i)
			if absf(normal.y) >= MAX_WALL_NORMAL_Y or not _is_fixed_wall(arm_state.get_contact_collider_object(i)):
				continue
			var wall := arm_state.get_contact_collider(i)
			var shape := arm_state.get_contact_collider_shape(i)
			var point := arm_state.get_contact_collider_position(i)
			for j in head_state.get_contact_count():
				# The upper and lower shapes can both carry the pose along one wall plane.
				if head_state.get_contact_collider(j) != wall or head_state.get_contact_collider_shape(j) == shape \
						or normal.dot(head_state.get_contact_local_normal(j)) <= 0.999:
					continue
				var separation := head_state.get_contact_collider_position(j) - point
				if absf(separation.dot(normal)) <= PROJECTION_COLLISION_MARGIN:
					return max_anchor_error() <= SOURCE_ANCHOR_TOLERANCE
	return false


static func _body_below_speed(body: PhysicalBone3D, max_linear: float, max_angular: float) -> bool:
	return body.linear_velocity.length_squared() < max_linear * max_linear \
		and body.angular_velocity.length_squared() < max_angular * max_angular

func _limit_shared_first_contact_lift(lifts: Dictionary[PhysicalBone3D, float],
		depths: Dictionary[PhysicalBone3D, float], shared_lift: float, slop: float) -> void:
	if shared_lift <= DEEP_CONTACT_LIFT_START:
		return
	var weight := smoothstep(DEEP_CONTACT_LIFT_START, DEEP_CONTACT_LIFT_FULL, shared_lift)
	var reduced_lift := lerpf(shared_lift, DEEP_CONTACT_SHARED_LIFT, weight)
	_distribute_floor_lift(lifts, depths, shared_lift, slop, reduced_lift, FIRST_CONTACT_ANCHOR_LIMIT)

func _limit_floor_anchor_stretch(lifts: Dictionary[PhysicalBone3D, float], depths: Dictionary[PhysicalBone3D, float],
		shared_lift: float, slop: float, anchor_limit: float) -> void:
	# A shared translation cannot stretch any joint. Keep the later
	# roll redistribution even when the relative correction is zero.
	var uniform := shared_lift > 0.0 and lifts.is_empty()
	if uniform:
		for part: PhysicalBone3D in depths:
			if depths[part] - slop > shared_lift:
				uniform = false
				break
	if not uniform:
		super._limit_floor_anchor_stretch(lifts, depths, shared_lift, slop, anchor_limit)
	if floor_landing_blended or floor_impact_blend <= 0.0 or floor_impact_blend >= EARLY_FLOOR_LIFT_BLEND_END \
			or shared_lift <= LOCAL_FLOOR_LIFT_START:
		return
	# Concentrated penetration needs more clearance at the deepest part.
	# Spread the remaining lift through the existing joint-limit pass.
	var concentration := 0.0
	if depths.size() == 1:
		concentration = 1.0
	elif depths.size() == 2:
		var depth := depths.values()
		var shallow := minf(depth[0], depth[1])
		var deep := maxf(depth[0], depth[1])
		concentration = smoothstep(2.5, 4.0, deep / shallow)
	var regular_weight := smoothstep(EARLY_FLOOR_LIFT_START, EARLY_FLOOR_LIFT_FULL, shared_lift)
	var local_weight := smoothstep(LOCAL_FLOOR_LIFT_START, LOCAL_FLOOR_LIFT_FULL, shared_lift) * concentration
	if regular_weight <= 0.0 and local_weight <= 0.0:
		return
	# A deeply overlapping single part can briefly have no solver contact
	# even though the prior contact has already started the landing blend.
	var floor_body := _flat_floor.get_parent()
	var deep_overlap := depths.size() == 1 and float(depths.values()[0]) - slop >= FLOOR_CONTACT_GAP_DEPTH
	var supported := false
	for body: PhysicalBone3D in bodies.values():
		if _body_supported_by(body, floor_body):
			supported = true
			break
	if not supported:
		regular_weight = 0.0
		if not deep_overlap:
			return
	var blend := 1.0 - smoothstep(EARLY_FLOOR_LIFT_BLEND_END * 0.5, EARLY_FLOOR_LIFT_BLEND_END, floor_impact_blend)
	var reduced_lift := lerpf(shared_lift, EARLY_FLOOR_SHARED_LIFT, regular_weight * blend)
	var local_lift := lerpf(shared_lift, LOCAL_FLOOR_SHARED_LIFT, local_weight * blend)
	if local_lift < reduced_lift and not _floor_roll_nears_obstacle(floor_body.get_rid()):
		reduced_lift = local_lift
	if reduced_lift < shared_lift:
		_distribute_floor_lift(lifts, depths, shared_lift, slop, reduced_lift, anchor_limit)

func _can_recover_first_ground_roll() -> bool:
	# Let a head-first impact tip into a roll before sharing its floor correction.
	var toward_head: Vector3 = bodies.Head.global_position - bodies.Chest.global_position
	return toward_head.y >= -FLOOR_ROLL_HEAD_DOWN_DOT * toward_head.length()


func _stagger_roll_braced_at_wall() -> bool:
	if not reconcile_stagger_shoulders or only_lab_floor or use_tuned_wall_sweep or floor_landing_confirmed:
		return false
	var chest: PhysicalBone3D = bodies.Chest
	var head: PhysicalBone3D = bodies.Head
	var floor := _flat_floor.get_parent() as StaticBody3D
	if floor == null or absf(chest.linear_velocity.y) > 4.0 or head.global_position.y < chest.global_position.y + 0.28 \
			or not (_body_supported_by(bodies["Leg.L"], floor) or _body_supported_by(bodies["Leg.R"], floor)):
		return false
	var launch := _blended_attack_wall_travel.normalized()
	var frame := Engine.get_physics_frames()
	var previous_contact := _stagger_roll_contact_frame == frame - 1
	for name in ["Arm.L", "Arm.R"]:
		var arm: PhysicalBone3D = bodies[name]
		var state := PhysicsServer3D.body_get_direct_state(arm.get_rid())
		if state == null or arm.global_position.y <= chest.global_position.y - 0.30:
			continue
		for index in state.get_contact_count():
			var normal := state.get_contact_local_normal(index)
			if absf(normal.y) >= MAX_WALL_NORMAL_Y or not _is_fixed_wall(state.get_contact_collider_object(index)):
				continue
			var wall := state.get_contact_collider(index)
			var sustained := previous_contact and wall == _stagger_roll_contact_wall \
				and normal.dot(_stagger_roll_contact_normal) >= STAGGER_WALL_ROLL_SAME_FACE_DOT
			var retained := frame - _stagger_roll_brace_frame <= STAGGER_WALL_ROLL_CONTACT_HOLD_FRAMES \
				and wall == _stagger_roll_brace_wall \
				and normal.dot(_stagger_roll_brace_normal) >= STAGGER_WALL_ROLL_SAME_FACE_DOT
			# A brief brush or a change of wall face can redirect the fall by itself.
			# Give that contact a step to develop before adjusting the floor roll.
			var direct := not previous_contact and absf(normal.dot(launch)) >= STAGGER_WALL_ROLL_GLANCING_DOT
			var braced := sustained or retained or direct
			_record_stagger_roll_wall(frame, wall, normal, StaggerRollContact.ARM, braced)
			return braced
	# A foot can take load before the wall manifold exists. Look ahead for a
	# slide along a wall or a fast descent, and keep close continuations of a brace.
	var floor_rid := floor.get_rid()
	for name in ["Head", "Chest", "Arm.L", "Arm.R"]:
		var part: PhysicalBone3D = bodies[name]
		var planar := part.linear_velocity.slide(Vector3.UP)
		if (planar.length_squared() <= 0.3
				or not _test_projection_motion(part, part.global_transform, planar * STAGGER_WALL_ROLL_LOOKAHEAD, floor_rid)
				or absf(_projection_hit.get_collision_normal().y) >= MAX_WALL_NORMAL_Y
				or not _is_fixed_wall(_projection_hit.get_collider())):
			continue
		var wall: RID = _projection_hit.get_collider_rid()
		var normal: Vector3 = _projection_hit.get_collision_normal()
		var continues_wall_contact := previous_contact and _stagger_roll_contact_kind != StaggerRollContact.FORECAST \
			and wall == _stagger_roll_contact_wall \
			and normal.dot(_stagger_roll_contact_normal) >= STAGGER_WALL_ROLL_SAME_FACE_DOT
		var imminent: bool = (name == "Head" or continues_wall_contact) \
			and _projection_hit.get_travel().length_squared() <= STAGGER_WALL_ROLL_NEAR_CONTACT ** 2
		# One step of continuity lets the approaching arm take over from a head
		# that was still touching this face as the supported body rolled away.
		var transfers_to_arm: bool = continues_wall_contact and _stagger_roll_contact_kind == StaggerRollContact.HEAD \
			and name.begins_with("Arm.") and planar.dot(normal) < 0.0
		if imminent or transfers_to_arm or absf(normal.dot(launch)) < STAGGER_WALL_ROLL_GLANCING_DOT \
				or chest.linear_velocity.y < STAGGER_WALL_ROLL_FAST_DESCENT:
			var head_on_wall: bool = name == "Head" and _stagger_head_touches_wall(head, wall, normal)
			var kind := StaggerRollContact.HEAD if head_on_wall else StaggerRollContact.FORECAST
			_record_stagger_roll_wall(frame, wall, normal, kind, true)
			return true
	return false


# A hand sliding down a wall can hit the floor between solver contacts
# while a foot still supports the body. Only accept a real side contact.
func _begin_floor_hand_slide(recent_brace: bool, late: bool) -> PhysicalPart:
	var floor := _flat_floor.get_parent() as StaticBody3D
	if floor == null:
		return null
	var left: PhysicalBone3D = bodies["Leg.L"]
	var right: PhysicalBone3D = bodies["Leg.R"]
	var planted_left := _body_supported_by(left, floor)
	var planted_right := _body_supported_by(right, floor)
	if not planted_left and not planted_right:
		return null
	var minimum_depth := STAGGER_WALL_ROLL_SHARED_LIFT
	# The hand may still be on the wall after the torso has left it,
	# or both feet may already be down. Require a real wall hit below.
	if not recent_brace or planted_left == planted_right:
		if not late or not _feet_skid_together(left, right):
			return null
		minimum_depth = FLOOR_CONTACT_SLOP
	for part in _source_anchor_projections:
		if part.name != "Arm.L" and part.name != "Arm.R":
			continue
		var state := PhysicsServer3D.body_get_direct_state(part.rid)
		if state != null and state.linear_velocity.y < STAGGER_WALL_ROLL_FAST_DESCENT \
				and _flat_floor_overlap(part, state) > minimum_depth and _has_fixed_wall_contact(state):
			if _stagger_slip_original_friction.has(part.name) and _hand_slipping_outward(part, state):
				part.body.friction = 0.0
			return part
	return null


# Only release a widening brace. A hand already folding back towards the
# legs needs its normal grip to roll the chest past the planted foot.
func _hand_slipping_outward(part: PhysicalPart, state: PhysicsDirectBodyState3D) -> bool:
	var chest := PhysicsServer3D.body_get_direct_state(bodies.Chest.get_rid())
	var legs: Vector3 = (bodies["Leg.L"].global_position + bodies["Leg.R"].global_position) * 0.5
	var to_feet := (legs - chest.transform.origin).slide(Vector3.UP).normalized()
	var down := state.transform.basis.transposed() * Vector3.DOWN
	var contact := state.transform * (part.half_size * down.sign())
	var to_hand := (contact - chest.transform.origin).slide(Vector3.UP).normalized()
	# The chest must be nearly in line between the hand and feet.
	if to_hand.dot(to_feet) > -cos(deg_to_rad(10.0)):
		return false
	var lever := contact - (state.transform.origin + state.center_of_mass)
	var velocity := state.linear_velocity + state.angular_velocity.cross(lever)
	return velocity.dot(to_hand) > 0.0


# Keep a deep foot correction local for one step if the head is still
# pinned to the same face, or the arm is transferring weight to the floor.
# This never renews the wall brace or counts as landing.
func _continue_slipping_foot_projection() -> bool:
	if not _has_buried_foot(STAGGER_SLIP_FOOT_OVERLAP):
		return false
	var floor := _flat_floor.get_parent() as StaticBody3D
	if floor == null:
		return false
	if _stagger_head_touches_wall(bodies.Head, _stagger_roll_brace_wall, _stagger_roll_brace_normal):
		return true
	return absf(bodies.Chest.linear_velocity.y) <= STAGGER_SLIP_MAX_VERTICAL_SPEED \
		and (_body_supported_by(bodies["Leg.L"], floor) or _body_supported_by(bodies["Leg.R"], floor)) \
		and (_body_supported_by(bodies["Arm.L"], floor) or _body_supported_by(bodies["Arm.R"], floor))


func _stagger_head_touches_wall(head: PhysicalBone3D, wall: RID, normal: Vector3) -> bool:
	var state := PhysicsServer3D.body_get_direct_state(head.get_rid())
	if state == null:
		return false
	for index in state.get_contact_count():
		if state.get_contact_collider(index) == wall \
				and normal.dot(state.get_contact_local_normal(index)) >= STAGGER_WALL_ROLL_SAME_FACE_DOT:
			return true
	return false


func _record_stagger_roll_wall(frame: int, wall: RID, normal: Vector3,
		kind: StaggerRollContact, braced: bool) -> void:
	_stagger_roll_contact_frame = frame
	_stagger_roll_contact_wall = wall
	_stagger_roll_contact_normal = normal
	_stagger_roll_contact_kind = kind
	if braced:
		_stagger_roll_brace_frame = frame
		_stagger_roll_brace_wall = wall
		_stagger_roll_brace_normal = normal


func _project_floor_contact(_share_verified_overlap := false) -> void:
	var floor_pose := _flat_floor.global_transform
	if not floor_pose.basis.y.is_equal_approx(Vector3.UP):
		var floor_box := _flat_floor.shape as BoxShape3D
		var normal := floor_pose.basis.y
		if floor_box != null and normal.y >= MIN_SUPPORT_NORMAL_Y \
				and floor_pose.basis.get_scale().is_equal_approx(Vector3.ONE):
			_project_sloped_floor_contact(floor_pose, floor_box.size * 0.5)
		return
	var early_baby_corner := not floor_landing_blended and use_baby_floor_anchors and not _limit_first_contact_stretch \
		and not only_lab_floor and not use_tuned_wall_sweep
	var repair_corner := early_baby_corner and _baby_corner_needs_anchor_recovery(true)
	if repair_corner:
		# Reseat the trapped limb before its floor overlap lifts the entire rig.
		_recover_baby_wall_anchors()
	var floor_limb_share := _floor_impact_limb_share
	# Distribute the first roll's floor recovery between the body and the penetrating limbs.
	var recovering_floor_roll := repair_corner or (not floor_landing_blended and (
		_recovered_early_wall_entry or _stagger_wall_shoulder_fitted
		or (use_ground_roll_recovery and floor_landing_confirmed and _can_recover_first_ground_roll())))
	# The open floor has no wall slip to release. Still distribute the
	# first roll's lift and support increased gravity.
	if only_lab_floor and not recovering_floor_roll and not use_tuned_floor_support and not use_tuned_wall_sweep:
		super._project_floor_contact()
		return
	if recovering_floor_roll:
		var chest := PhysicsServer3D.body_get_direct_state(bodies.Chest.get_rid())
		if chest != null and not _has_fixed_wall_contact(chest):
			# A slow chest can still have a fast-moving foot or arm. Keep
			# correcting the penetrating limb through the first roll.
			var share := BABY_CORNER_UNREPORTED_LIMB_SHARE if repair_corner and not _flat_floor_has_contact \
				else FLOOR_ROLL_LIMB_SHARE
			_floor_impact_limb_share = maxf(floor_limb_share, share)
	# Split the remaining lift when a foot is deeply below the verified floor
	# plane. The native contact flag still comes from the solver.
	var deep_foot := repair_corner and _has_buried_foot(BABY_CORNER_SHARED_LIFT_OVERLAP)
	if early_baby_corner and Engine.get_physics_frames() - _last_baby_head_wall_contact_frame <= 1:
		# A brief gap in the wall manifold can leave a deeply buried foot
		# lifting the rest of the body during the first roll.
		if _has_buried_foot(BABY_CORNER_LOCAL_LIFT_DEPTH):
			deep_foot = true
			_floor_impact_limb_share = maxf(_floor_impact_limb_share, BABY_CORNER_LOCAL_LIMB_SHARE)
	var stagger_wall_roll := _stagger_roll_braced_at_wall()
	if not blast_wall_recovery and not floor_landing_confirmed and not _stagger_slip_original_friction.is_empty():
		var recent_brace := _stagger_roll_brace_frame >= Engine.get_physics_frames() - 1
		if recent_brace and not stagger_wall_roll:
			stagger_wall_roll = _continue_slipping_foot_projection()
		if _stagger_sliding_arm == null:
			var age := float(Engine.get_physics_frames() - _launch_frame) / Engine.physics_ticks_per_second
			var late := age >= STAGGER_LATE_SKID_SECONDS
			if recent_brace or late:
				_stagger_sliding_arm = _begin_floor_hand_slide(recent_brace, late)
	if floor_landing_confirmed and _stagger_sliding_arm != null:
		# Resume the usual sliding grip. Full support or retirement restores
		# the original material through _restore_stagger_slip_friction().
		if _stagger_slip_original_friction.has(_stagger_sliding_arm.name):
			var original := _stagger_slip_original_friction[_stagger_sliding_arm.name]
			_stagger_sliding_arm.body.friction = original * STAGGER_SLIP_ARM_FRICTION_SCALE
		_stagger_sliding_arm = null
	# Once the torso has landed, give the trailing foot time to finish the roll.
	var lift_release_seconds := STAGGER_SLIP_LIFT_RELEASE_SECONDS \
		+ (STAGGER_SLIP_LANDED_LIFT_TAIL if floor_landing_confirmed else 0.0)
	var grip_just_restored := _stagger_slip_friction_restored_frame >= _launch_frame \
		and Engine.get_physics_frames() - _stagger_slip_friction_restored_frame \
			<= roundi(lift_release_seconds * Engine.physics_ticks_per_second)
	# A foot can rotate into the floor during the slide. Give that foot the
	# correction within its joint limit instead of bouncing the torso back up.
	var field_slide := release_field_wall_brace and not floor_landing_confirmed \
		and not _stagger_slip_original_friction.is_empty()
	_localize_slipping_foot_lift = (grip_just_restored or field_slide) and _has_buried_foot(STAGGER_SLIP_FOOT_OVERLAP)
	_localize_stagger_floor_lift = stagger_wall_roll or _stagger_sliding_arm != null
	var limit_first_contact := _limit_first_contact_stretch
	_limit_first_contact_stretch = limit_first_contact or _localize_stagger_floor_lift or _localize_slipping_foot_lift
	super._project_floor_contact(deep_foot or _localize_stagger_floor_lift or _localize_slipping_foot_lift)
	_limit_first_contact_stretch = limit_first_contact
	_localize_stagger_floor_lift = false
	_localize_slipping_foot_lift = false
	_floor_impact_limb_share = floor_limb_share
	if stagger_wall_roll or (recovering_floor_roll and _flat_floor_has_contact):
		var floor_box := _flat_floor.shape as BoxShape3D
		if floor_box != null and floor_pose.basis.get_scale().is_equal_approx(Vector3.ONE):
			# Anticipate a rotating corner entering the floor again, after
			# the engine has already reported the first real support.
			var half := floor_box.size * 0.5
			# After a stagger hits real support, recalculate which corner
			# can cross the floor after the preceding impulse changes the spin.
			var passes := 1
			if stagger_wall_roll or (_stagger_wall_shoulder_fitted and floor_landing_confirmed and not use_tuned_wall_sweep):
				passes = STAGGER_FLOOR_PREDICTION_PASSES
			_preempt_floor_penetration(half, floor_pose.affine_inverse(), floor_pose.origin.y + half.y, Vector3.UP, passes)
	# Late in a baby Sabre fall, both feet can catch while the upper body is
	# braced against a wall. Suppress the repeated rebounds in that position.
	if _limit_first_contact_stretch and use_baby_floor_anchors and not use_tuned_wall_sweep and not only_lab_floor \
			and _flat_floor_has_contact and floor_impact_blend <= 0.0 and not floor_landing_blended \
			and Engine.get_physics_frames() - _launch_frame >= ceili(BABY_BRACED_FOOT_MIN_AGE * Engine.physics_ticks_per_second) \
			and has_flat_wall_rest_support(false):
		for name: String in ["Leg.L", "Leg.R"]:
			var foot: PhysicalBone3D = bodies[name]
			if foot.bounce > 0.0:
				foot.bounce = 0.0
	if not use_tuned_floor_support or not floor_landing_blended:
		return
	var floor_body := _flat_floor.get_parent() as StaticBody3D
	if floor_body == null:
		return
	var default_gravity := float(ProjectSettings.get_setting("physics/3d/default_gravity", 9.8))
	# Once the landing blend has finished, carry the added gravity through
	# the supported parts. This keeps the normal solver from repeatedly
	# lifting those parts out of the floor under the higher load.
	for part in _physical_parts:
		var state := PhysicsServer3D.body_get_direct_state(part.rid)
		if state == null or state.sleeping or not _body_supported_by(part.body, floor_body):
			continue
		var added_acceleration := -state.total_gravity.y - default_gravity
		if added_acceleration > 0.0:
			PhysicsServer3D.body_apply_central_force(part.rid, Vector3.UP * added_acceleration * part.body.mass)


func _project_sloped_floor_contact(floor_pose: Transform3D, floor_half: Vector3) -> void:
	var floor_inverse := floor_pose.affine_inverse()
	var normal := floor_pose.basis.y
	var floor_height := floor_pose.origin.dot(normal) + floor_half.y
	var depth := 0.0
	for part in _physical_parts:
		var state := PhysicsServer3D.body_get_direct_state(part.rid)
		if state == null:
			return
		var pose := floor_inverse * state.transform
		var bounds := pose * AABB(-part.half_size, part.half_size * 2.0)
		if bounds.position.x >= -floor_half.x and bounds.end.x <= floor_half.x \
				and bounds.position.z >= -floor_half.z and bounds.end.z <= floor_half.z \
				and bounds.end.y >= -floor_half.y:
			depth = maxf(depth, floor_half.y - bounds.position.y)
		elif pose.origin.y >= floor_half.y and bounds.position.y < floor_half.y:
			var overlap_x := minf(bounds.end.x, floor_half.x) - maxf(bounds.position.x, -floor_half.x)
			var overlap_z := minf(bounds.end.z, floor_half.z) - maxf(bounds.position.z, -floor_half.z)
			if overlap_x <= 0.0 or overlap_z <= 0.0:
				continue
			var clipped_y := _floor_edge_minimum_y(pose, part.half_size, bounds, floor_half)
			var edge_depth := floor_half.y - clipped_y
			if edge_depth <= TERRAIN_RESIDUAL_OVERLAP:
				continue
			# Fade the shared lift as more of the box clears the lip. A small
			# overhanging contact should not pull the rest of the rig back up.
			var support := minf(overlap_x / bounds.size.x, overlap_z / bounds.size.z)
			var edge_weight := smoothstep(0.0, 0.5, support)
			depth = maxf(depth, lerpf(TERRAIN_RESIDUAL_OVERLAP, edge_depth, edge_weight))
	# Bound the position recovery and leave a contact for the next solve.
	var recovery_limit := FLOOR_ROLL_SHARED_LIFT
	if depth > TERRAIN_DEEP_OVERLAP and floor_impact_blend <= 0.0 and not floor_landing_blended:
		var chest := PhysicsServer3D.body_get_direct_state(bodies.Chest.get_rid())
		# Recover the incoming travel on a hard impact within the same lift allowance.
		var descent := maxf(-chest.linear_velocity.dot(normal), 0.0) * chest.step
		recovery_limit = minf(recovery_limit + descent, TERRAIN_DEEP_OVERLAP)
	var lift := clampf(depth - TERRAIN_RESIDUAL_OVERLAP, 0.0, recovery_limit)
	if lift > FLOOR_CONTACT_SLOP:
		# Travel vertically to avoid pushing a grounded limb sideways into a wall.
		var motion := Vector3.UP * (lift / normal.y)
		var fraction := 1.0
		var floor_rid: RID = _flat_floor.get_parent().get_rid()
		for part in _physical_parts:
			var state := PhysicsServer3D.body_get_direct_state(part.rid)
			if _test_projection_motion(part.body, state.transform, motion, floor_rid) \
					and motion.dot(_projection_hit.get_collision_normal()) < 0.0:
				fraction = minf(fraction, _projection_hit.get_collision_safe_fraction())
		for part in _physical_parts:
			var state := PhysicsServer3D.body_get_direct_state(part.rid)
			state.transform = state.transform.translated(motion * fraction)
	# An impulse on one corner can expose the opposite corner during the roll.
	_preempt_floor_penetration(floor_half, floor_inverse, floor_height, normal, 2)


func _resolve_floor_anchor_lifts(lifts: Dictionary[PhysicalBone3D, float], depths: Dictionary[PhysicalBone3D, float],
		shared_lift: float, slop: float, landing_blended: bool) -> void:
	super._resolve_floor_anchor_lifts(lifts, depths, shared_lift, slop, landing_blended)
	var slipping_foot_needs_clearance := _localize_slipping_foot_lift \
		and maxf(depths.get(bodies["Leg.L"], 0.0), depths.get(bodies["Leg.R"], 0.0)) >= shared_lift + slop - FLOOR_CONTACT_SLOP
	# During a hand slide, lift the chest only as much as its own clearance
	# and the joint limits require. A shared offset can bounce it back up
	# until the feet release. Keep the usual prediction and landing rules.
	var lift_limit := 0.0 if _stagger_sliding_arm != null else STAGGER_WALL_ROLL_SHARED_LIFT
	if (_localize_stagger_floor_lift or slipping_foot_needs_clearance) and shared_lift > lift_limit:
		_distribute_floor_lift(lifts, depths, shared_lift, slop, lift_limit, FIRST_CONTACT_ANCHOR_LIMIT)
	if (landing_blended or not _flat_floor_has_contact or floor_impact_blend <= HEAD_ROLL_LIFT_BLEND_START
			or floor_impact_blend >= HEAD_ROLL_LIFT_BLEND_END or shared_lift <= FLOOR_SINGLE_PART_SHARED_LIFT or depths.size() < 2):
		return
	var head: PhysicalBone3D = bodies.Head
	var head_overlap: float = depths.get(head, 0.0) - slop
	if head_overlap <= 0.045:
		return
	var other_overlap := 0.0
	for body: PhysicalBone3D in depths:
		if body != head:
			other_overlap = maxf(other_overlap, depths[body] - slop)
	# Keep more of a deep head correction local when every other part still
	# fits within the shared lift allowed for a single penetrating part.
	# A second part barely past the floor tolerance should not spread
	# a deep head correction across the rest of the rig.
	var shallow_secondary := 1.0 - smoothstep(FLOOR_CONTACT_SLOP * 0.5, FLOOR_CONTACT_SLOP, other_overlap)
	var deep_head := smoothstep(0.030, 0.036, head_overlap - shared_lift)
	var spare_lift := 1.0 - smoothstep(
		FLOOR_SINGLE_PART_SHARED_LIFT - FLOOR_CONTACT_SLOP, FLOOR_SINGLE_PART_SHARED_LIFT, other_overlap)
	var weight := smoothstep(0.045, 0.060, head_overlap) * maxf(shallow_secondary, deep_head * spare_lift)
	weight *= smoothstep(HEAD_ROLL_LIFT_BLEND_START, 0.36, floor_impact_blend) \
		* (1.0 - smoothstep(0.43, HEAD_ROLL_LIFT_BLEND_END, floor_impact_blend))
	if weight <= 0.0 or _floor_roll_nears_obstacle(_flat_floor.get_parent().get_rid()):
		return
	var local_lift := lerpf(shared_lift, FLOOR_SINGLE_PART_SHARED_LIFT, weight)
	_distribute_floor_lift(lifts, depths, shared_lift, slop, local_lift, EARLY_ROLL_ANCHOR_LIMIT)


func _floor_roll_nears_obstacle(floor: RID, include_contacts := false) -> bool:
	# Preserve the incoming pose of a roll that is about to contact a wall.
	for part in _physical_parts:
		var state := PhysicsServer3D.body_get_direct_state(part.rid)
		if state == null:
			continue
		if include_contacts:
			for index in state.get_contact_count():
				if state.get_contact_collider(index) != floor:
					return true
		var travel := state.linear_velocity.slide(Vector3.UP) * EARLY_FLOOR_WALL_LOOKAHEAD
		if _test_projection_motion(part.body, state.transform, travel, floor):
			return true
	return false

func _distribute_floor_lift(lifts: Dictionary[PhysicalBone3D, float], depths: Dictionary[PhysicalBone3D, float],
		shared_lift: float, slop: float, reduced_lift: float, anchor_limit: float) -> void:
	# All five MD2 zombie joints share one spine body. Solve its minimum
	# lift first, then raise only the limbs that need floor or joint clearance.
	var chest: PhysicalBone3D = bodies.Chest
	var chest_state := PhysicsServer3D.body_get_direct_state(chest.get_rid())
	if chest_state == null:
		return
	var chest_lift := maxf(reduced_lift, depths.get(chest, 0.0) - slop)
	var old_chest_lift: float = lifts.get(chest, maxf(shared_lift, depths.get(chest, 0.0) - slop))
	var limb_clearances: Dictionary[PhysicalBone3D, float] = {}
	var limb_gap_limits: Dictionary[PhysicalBone3D, Vector2] = {}
	for name: String in source_joint_rids:
		var joint: Dictionary = source_joints[name]
		if joint.parent != "Chest":
			return
		var limb: PhysicalBone3D = bodies[name]
		var limb_state := PhysicsServer3D.body_get_direct_state(limb.get_rid())
		if limb_state == null:
			return
		var chest_anchor: Vector3 = (chest_state.transform * joint.parent_frame).origin
		var limb_anchor: Vector3 = (limb_state.transform * joint.child_frame).origin
		var gap := chest_anchor - limb_anchor
		var old_limb_lift: float = lifts.get(limb, maxf(shared_lift, depths.get(limb, 0.0) - slop))
		var tolerance := maxf(anchor_limit,
			(gap + Vector3.UP * (old_chest_lift - old_limb_lift)).length())
		var vertical_limit := sqrt(maxf(tolerance * tolerance - gap.x * gap.x - gap.z * gap.z, 0.0))
		var limb_clearance := maxf(reduced_lift, depths.get(limb, 0.0) - slop)
		chest_lift = maxf(chest_lift, limb_clearance - gap.y - vertical_limit)
		limb_clearances[limb] = limb_clearance
		limb_gap_limits[limb] = Vector2(gap.y, vertical_limit)
	for limb: PhysicalBone3D in limb_clearances:
		var limit := limb_gap_limits[limb]
		lifts[limb] = maxf(limb_clearances[limb], chest_lift + limit.x - limit.y)
	lifts[chest] = chest_lift

func _constrain_free_anchor_motion(body: PhysicalBone3D, state: PhysicsDirectBodyState3D,
		motion: Vector3) -> Vector3:
	if motion.y >= 0.0 or not is_instance_valid(_flat_floor) or _flat_floor.disabled:
		return motion
	var early_baby_leg: bool = (not floor_landing_blended and use_baby_floor_anchors and not use_tuned_wall_sweep
		and Vector2(motion.x, motion.z).length_squared() > BABY_SUPPORTED_LEG_SLIDE_GAP ** 2
		and (body == bodies["Leg.L"] or body == bodies["Leg.R"]))
	if not floor_landing_blended and not early_baby_leg:
		return motion
	var floor_box := _flat_floor.shape as BoxShape3D
	var floor_pose := _flat_floor.global_transform
	if (floor_box == null or not floor_pose.basis.y.is_equal_approx(Vector3.UP)
			or not floor_pose.basis.get_scale().is_equal_approx(Vector3.ONE)):
		return motion
	var collider := body.get_child(0) as CollisionShape3D
	var shape := collider.shape as BoxShape3D
	var floor_inverse := floor_pose.affine_inverse()
	var pose := floor_inverse * state.transform * collider.transform
	var bounds := pose * AABB(-shape.size * 0.5, shape.size)
	var floor_half := floor_box.size * 0.5
	var local_motion := floor_inverse.basis * motion
	var target := bounds.position + local_motion
	if (target.x < -floor_half.x or target.x + bounds.size.x > floor_half.x
			or target.z < -floor_half.z or target.z + bounds.size.z > floor_half.z):
		return motion
	if not floor_landing_blended:
		# During first impact, a short downward component can cause the ground
		# sweep to discard nearly all of a free leg's sideways anchor recovery.
		var limit := -maxf(bounds.position.y - floor_half.y - PROJECTION_COLLISION_MARGIN, 0.0)
		if motion.y < limit and not _floor_roll_nears_obstacle(_flat_floor.get_parent().get_rid(), true):
			motion.y = limit
		return motion
	# Keep the preceding floor recovery when the joint would move a limb
	# below the resting clearance. Keep the tighter Sabre roll behavior.
	var clearance := bounds.position.y - floor_half.y + FLOOR_REST_SLOP
	if _limit_first_contact_stretch or clearance + motion.y < -FLOOR_REST_SLOP:
		motion.y = maxf(motion.y, -maxf(clearance, 0.0))
	return motion

func _recover_early_floor_arm_gap() -> void:
	if not _limit_first_contact_stretch or floor_landing_blended or floor_impact_blend <= 0.0 \
			or floor_impact_blend >= EARLY_ROLL_ANCHOR_BLEND_END \
			or not is_instance_valid(_flat_floor) or _flat_floor.disabled:
		return
	var floor_body := _flat_floor.get_parent() as StaticBody3D
	var chest: PhysicalBone3D = bodies.Chest
	var chest_state := PhysicsServer3D.body_get_direct_state(chest.get_rid())
	if floor_body == null or chest_state == null:
		return
	# During early support, continue the existing first-contact slide only
	# for a falling arm with a large gap mostly along the floor.
	for name in ["Arm.L", "Arm.R"]:
		var arm: PhysicalBone3D = bodies[name]
		var state := PhysicsServer3D.body_get_direct_state(arm.get_rid())
		if state == null or state.linear_velocity.y > 0.0:
			continue
		var spec: Dictionary = source_joints[name]
		var gap: Vector3 = (chest_state.transform * spec.parent_frame).origin \
			- (state.transform * spec.child_frame).origin
		var along_floor := gap.slide(Vector3.UP)
		var tangent := along_floor.length()
		if tangent > 2.0 * SOURCE_ANCHOR_TOLERANCE and absf(gap.y) <= tangent * 0.75 \
				and _body_supported_by(arm, floor_body):
			# Only extend the slide when its normal limit leaves a large gap.
			var remaining_tangent := sqrt(maxf(EARLY_ARM_SLIDE_RESIDUAL ** 2 - gap.y * gap.y, 0.0))
			var slide_limit := FIRST_CONTACT_ANCHOR_MAX_SLIDE + EARLY_ARM_SLIDE_EXTRA
			var slide_distance := minf(slide_limit, tangent - remaining_tangent)
			if slide_distance > FIRST_CONTACT_ANCHOR_MAX_SLIDE:
				var motion := along_floor * (slide_distance / tangent)
				if not _test_projection_motion(arm, state.transform, motion, floor_body.get_rid()):
					state.transform = state.transform.translated(motion)
					continue
			_slide_supported_anchor(arm, state, gap, gap.length(), floor_body.get_rid())

func _recover_baby_floor_anchors() -> void:
	var tuned := use_tuned_wall_sweep
	if not tuned and (floor_landing_blended or floor_impact_blend >= EARLY_ROLL_ANCHOR_BLEND_END):
		return
	if not is_instance_valid(_flat_floor) or _flat_floor.disabled:
		return
	var floor_body := _flat_floor.get_parent() as StaticBody3D
	var floor_box := _flat_floor.shape as BoxShape3D
	var floor_pose := _flat_floor.global_transform
	if floor_body == null or floor_box == null or not floor_pose.basis.y.is_equal_approx(Vector3.UP) \
			or not floor_pose.basis.get_scale().is_equal_approx(Vector3.ONE):
		return
	var floor_inverse := floor_pose.affine_inverse()
	var floor_half := floor_box.size * 0.5
	var floor_rid := floor_body.get_rid()
	var chest: PhysicalBone3D = bodies.Chest
	var parent := PhysicsServer3D.body_get_direct_state(chest.get_rid())
	if parent == null or (not tuned and parent.get_contact_count() > 0):
		return
	var gap_limit := BABY_FLOOR_ANCHOR_GAP if tuned else BABY_SUPPORTED_LEG_SLIDE_GAP
	var checked_obstacles := false
	for joint in _source_anchor_projections:
		var leg := joint.name == "Leg.L" or joint.name == "Leg.R"
		if not tuned and not leg:
			continue
		var state := PhysicsServer3D.body_get_direct_state(joint.rid)
		if state == null:
			continue
		var gap := (parent.transform * joint.parent_frame).origin - (state.transform * joint.child_frame).origin
		if not tuned:
			# Keep a planted leg on the floor when a large sideways error
			# opens ahead of the chest contact.
			gap.y = 0.0
		var distance := gap.length()
		if distance <= gap_limit or (not tuned and not _body_supported_by(joint.body, floor_body)):
			continue
		var tolerance := SOURCE_ANCHOR_TOLERANCE
		if not tuned and distance <= BABY_LARGE_LEG_SLIDE_GAP:
			# A smaller gap can be part of the planted leg's roll. Help only
			# when it opens quickly and leave more room for the support solver.
			var relative_velocity := parent.linear_velocity - state.linear_velocity
			var separation_step := relative_velocity.dot(gap / distance) * state.step
			if separation_step <= EARLY_ROLL_ANCHOR_LIMIT:
				continue
			tolerance = EARLY_ROLL_ANCHOR_LIMIT
		var local := floor_inverse * state.transform
		var extent := Basis(local.basis.x.abs(), local.basis.y.abs(), local.basis.z.abs()) * joint.half_size
		var clearance := local.origin.y - extent.y - floor_half.y
		var above_floor := tuned and clearance > BABY_FLOOR_ANCHOR_CLEARANCE and not _body_supported_by(joint.body, floor_body)
		if above_floor and (not leg or distance <= TUNED_LIMB_RECOVERY_GAP):
			continue
		if local.origin.y + extent.y < floor_half.y:
			continue
		# Bound the anchor correction by the travel the two pieces can cover in one step.
		var motion := gap * (1.0 - tolerance / distance)
		motion.y = maxf(motion.y, -maxf(clearance + FLOOR_REST_SLOP, 0.0))
		var speed_sum := float(chest.get("maximum_linear_speed")) + float(joint.body.get("maximum_linear_speed"))
		motion = motion.limit_length(speed_sum * state.step)
		var end := local.origin + floor_inverse.basis * motion
		if maxf(absf(end.x), absf(local.origin.x)) + extent.x > floor_half.x \
				or maxf(absf(end.z), absf(local.origin.z)) + extent.z > floor_half.z:
			continue
		if above_floor:
			if not use_tuned_floor_support and _has_fixed_wall_contact(parent):
				# A pinned chest can open a free leg's joint while it is still airborne.
				_recover_baby_wall_anchors()
				return
			_recover_raised_leg_wall_overlap(joint, state, motion, floor_rid,
				floor_pose.origin.y + floor_half.y)
			continue
		if tuned and not checked_obstacles:
			if _floor_roll_nears_obstacle(floor_rid, true):
				use_baby_floor_anchors = false
				_baby_wall_anchors = use_tuned_floor_support
				_baby_waiting_for_wall_contact = not use_tuned_floor_support
				return
			checked_obstacles = true
		if _test_projection_motion(joint.body, state.transform, motion, floor_rid):
			motion *= _projection_hit.get_collision_safe_fraction()
		if not motion.is_zero_approx():
			state.transform = state.transform.translated(motion)

func _baby_leg_needs_wall_recovery() -> bool:
	if not is_instance_valid(_flat_floor) or _flat_floor.disabled:
		return false
	var floor_body := _flat_floor.get_parent() as StaticBody3D
	var chest: PhysicalBone3D = bodies.Chest
	var parent := PhysicsServer3D.body_get_direct_state(chest.get_rid())
	if floor_body == null or parent == null:
		return false
	for name in ["Leg.L", "Leg.R"]:
		var leg: PhysicalBone3D = bodies[name]
		var state := PhysicsServer3D.body_get_direct_state(leg.get_rid())
		if state == null:
			continue
		if _has_fixed_wall_contact(state):
			return true
		var joint: Dictionary = source_joints.get(name, {})
		if joint.is_empty():
			continue
		var gap: Vector3 = (parent.transform * joint.parent_frame).origin - (state.transform * joint.child_frame).origin
		# A leg can overlap the wall before the contact manifold updates.
		if gap.length_squared() > TUNED_LIMB_RECOVERY_GAP ** 2 \
				and _test_projection_motion(leg, state.transform, Vector3.ZERO, floor_body.get_rid()) \
				and absf(_projection_hit.get_collision_normal().y) < MAX_WALL_NORMAL_Y \
				and _is_fixed_wall(_projection_hit.get_collider()):
			return true
	return false


func _has_fixed_wall_contact(state: PhysicsDirectBodyState3D) -> bool:
	for contact in state.get_contact_count():
		if absf(state.get_contact_local_normal(contact).y) < MAX_WALL_NORMAL_Y \
				and _is_fixed_wall(state.get_contact_collider_object(contact)):
			return true
	return false

func _recover_raised_leg_wall_overlap(joint: PhysicalPart, state: PhysicsDirectBodyState3D,
		motion: Vector3, floor: RID, floor_y: float) -> void:
	var pose := state.transform
	if not _test_projection_motion(joint.body, pose, motion) or _projection_hit.get_collision_safe_fraction() > 0.0:
		return
	var normal := _projection_hit.get_collision_normal()
	if absf(normal.y) >= MAX_WALL_NORMAL_Y or not _is_fixed_wall(_projection_hit.get_collider()):
		return
	# The solver can report a side hit at zero distance even while the leg
	# is moving away. Clear the initial box overlap and sweep the remainder.
	var retreat := _wall_overlap_retreat(joint.body, pose, joint.half_size, motion, normal, floor)
	if retreat.is_zero_approx():
		# Give the first-contact solver its existing window. After that,
		# a limb still braced on a side face can close the gap along it.
		var first_contact_ticks := roundi(WALL_SHOULDER_SLIDE_WINDOW * Engine.physics_ticks_per_second)
		if not use_tuned_floor_support and Engine.get_physics_frames() - _launch_frame > first_contact_ticks \
				and _has_fixed_wall_contact(state):
			_slide_floor_wall_part(joint.body, state, joint.half_size, motion, floor_y, floor)
		return
	var separated := pose.translated(retreat)
	var remainder := motion - retreat
	if _test_projection_motion(joint.body, separated, remainder):
		remainder *= _projection_hit.get_collision_safe_fraction()
	state.transform = separated.translated(remainder)

func _baby_neck_needs_wall_recovery() -> bool:
	var head: PhysicalBone3D = bodies.Head
	var state := PhysicsServer3D.body_get_direct_state(head.get_rid())
	if state == null or state.get_contact_count() == 0:
		return false
	for contact in state.get_contact_count():
		if absf(state.get_contact_local_normal(contact).y) >= MAX_WALL_NORMAL_Y \
				or not _is_fixed_wall(state.get_contact_collider_object(contact)):
			continue
		var chest: PhysicalBone3D = bodies.Chest
		var parent := PhysicsServer3D.body_get_direct_state(chest.get_rid())
		if parent == null:
			return false
		var joint: Dictionary = source_joints.Head
		var gap: Vector3 = (parent.transform * joint.parent_frame).origin - (state.transform * joint.child_frame).origin
		var gap_squared := gap.length_squared()
		if use_tuned_floor_support:
			return gap_squared > WALL_SLIDE_MIN_GAP ** 2
		# With only launch increased, recover during the first stretch from a
		# side contact, before the other joints open. Large gaps keep the existing path.
		return gap_squared > BABY_FLOOR_ANCHOR_GAP ** 2 and gap_squared <= WALL_SLIDE_MIN_GAP ** 2
	return false

func _recover_tuned_supported_legs() -> void:
	if not is_instance_valid(_flat_floor) or _flat_floor.disabled:
		return
	var floor_body := _flat_floor.get_parent() as StaticBody3D
	var floor_box := _flat_floor.shape as BoxShape3D
	if floor_body == null or floor_box == null or not _flat_floor.global_basis.y.is_equal_approx(Vector3.UP):
		return
	var chest: PhysicalBone3D = bodies.Chest
	var core := PhysicsServer3D.body_get_direct_state(chest.get_rid())
	if core == null or core.linear_velocity.y >= 0.0:
		return
	var core_contacts := core.get_contact_count()
	var floor := floor_body.get_rid()
	var floor_y := _flat_floor.global_position.y + floor_box.size.y * 0.5
	for joint in _source_anchor_projections:
		if joint.name != "Leg.L" and joint.name != "Leg.R":
			continue
		var state := PhysicsServer3D.body_get_direct_state(joint.rid)
		if state == null:
			continue
		var contacts := state.get_contact_count()
		if contacts == 0:
			continue
		var gap := (core.transform * joint.parent_frame).origin - (state.transform * joint.child_frame).origin
		if gap.length_squared() <= TUNED_LIMB_RECOVERY_GAP ** 2:
			continue
		var wall_support := false
		var floor_support := false
		var floor_only := true
		for i in contacts:
			var normal := state.get_contact_local_normal(i)
			var obstacle := state.get_contact_collider_object(i) as PhysicsBody3D
			var on_floor := obstacle == floor_body and normal.y >= MIN_SUPPORT_NORMAL_Y
			floor_support = floor_support or on_floor
			floor_only = floor_only and on_floor
			if absf(normal.y) < MAX_WALL_NORMAL_Y and gap.dot(normal) > 0.0 and _is_fixed_wall(obstacle):
				wall_support = wall_support or _is_single_box(obstacle.get_rid())
		if not floor_support:
			continue
		var tangent := gap.slide(Vector3.UP)
		var limit := (core.linear_velocity.length() + state.linear_velocity.length()) * state.step
		var motion := tangent.limit_length(limit)
		if core_contacts == 0 and wall_support and gap.y < 0.0:
			_slide_floor_wall_part(joint.body, state, joint.half_size, motion, floor_y, floor)
		elif core_contacts == 0 and floor_only and absf(gap.y) <= SOURCE_ANCHOR_TOLERANCE \
				and tangent.length_squared() > TUNED_LIMB_RECOVERY_GAP ** 2:
			# With a supported foot and the separation parallel to the ground,
			# keep floor height and let the swept slide follow the torso.
			if _test_projection_motion(joint.body, state.transform, motion, floor):
				motion *= _projection_hit.get_collision_safe_fraction()
			if not motion.is_zero_approx():
				state.transform = state.transform.translated(motion)
		elif floor_only and gap.y < -SOURCE_ANCHOR_TOLERANCE \
				and -gap.y <= TUNED_WALL_SLIDE_MAX_VERTICAL_RATIO * tangent.length() \
				and tangent.length_squared() > TUNED_LIMB_RECOVERY_GAP ** 2:
			# A vertical wall can block the inward component while the planted leg
			# still has room to follow along the wall. Keep true upper-body support.
			var side_contact := true
			for contact in core_contacts:
				side_contact = side_contact and absf(core.get_contact_local_normal(contact).y) < MAX_WALL_NORMAL_Y \
					and _is_fixed_wall(core.get_contact_collider_object(contact))
			if core_contacts == 0:
				side_contact = _test_projection_motion(joint.body, state.transform, motion, floor) \
					and absf(_projection_hit.get_collision_normal().y) < MAX_WALL_NORMAL_Y \
					and _is_fixed_wall(_projection_hit.get_collider())
			if side_contact:
				_slide_floor_wall_part(joint.body, state, joint.half_size, motion, floor_y, floor)


func _recover_tuned_wall_shoulders() -> void:
	if not is_instance_valid(_flat_floor) or _flat_floor.disabled:
		return
	var chest: PhysicalBone3D = bodies.Chest
	var core := PhysicsServer3D.body_get_direct_state(chest.get_rid())
	if core == null or core.get_contact_count() != 0:
		return
	for joint in _source_anchor_projections:
		if joint.name != "Arm.L" and joint.name != "Arm.R":
			continue
		var state := PhysicsServer3D.body_get_direct_state(joint.rid)
		if state == null or state.get_contact_count() == 0:
			continue
		var gap := (core.transform * joint.parent_frame).origin - (state.transform * joint.child_frame).origin
		var distance := gap.length()
		if distance <= TUNED_LIMB_RECOVERY_GAP:
			continue
		for i in state.get_contact_count():
			var normal := state.get_contact_local_normal(i)
			var wall := state.get_contact_collider_object(i) as PhysicsBody3D
			if absf(normal.y) >= MAX_WALL_NORMAL_Y or gap.dot(normal) <= PROJECTION_COLLISION_MARGIN \
					or not _is_fixed_wall(wall):
				continue
			# Bound the correction by how far the two parts can separate in one step.
			var relative_speed := float(joint.body.get("maximum_linear_speed")) + float(chest.get("maximum_linear_speed"))
			var limit := relative_speed * state.step
			if _recover_first_wall_shoulder(joint, state, wall.get_rid(), normal, gap, limit):
				break


func _recover_first_wall_shoulder(joint: PhysicalPart, state: PhysicsDirectBodyState3D,
		wall: RID, normal: Vector3, gap: Vector3, limit: float) -> bool:
	if not _is_single_box(wall) or normal.y != 0.0 or (absf(normal.x) != 1.0 and absf(normal.z) != 1.0):
		return false
	var wall_pose: Transform3D = PhysicsServer3D.body_get_state(wall, PhysicsServer3D.BODY_STATE_TRANSFORM)
	wall_pose *= PhysicsServer3D.body_get_shape_transform(wall, 0)
	if wall_pose.basis != Basis.IDENTITY:
		return false
	var wall_half: Vector3 = PhysicsServer3D.shape_get_data(PhysicsServer3D.body_get_shape(wall, 0))
	var pose := state.transform
	var side := (pose.origin - wall_pose.origin).dot(normal)
	if side <= 0.0:
		return false
	var extent := (pose.basis.transposed() * normal).abs().dot(joint.half_size)
	var retreat_distance := maxf(wall_half.dot(normal.abs()) + extent - side + 2.0 * PROJECTION_COLLISION_MARGIN, 0.0)
	if retreat_distance > limit:
		return false
	# Clear the contacted face first. The retreat only moves out of this
	# box, and both it and the following tangent sweep test all other bodies.
	var retreat := normal * retreat_distance
	if retreat_distance > 0.0 and _test_projection_motion(joint.body, pose, retreat, wall):
		return false
	var tangent := gap.slide(normal).limit_length(maxf(limit - retreat_distance, 0.0))
	var separated := pose.translated(retreat)
	if _test_projection_motion(joint.body, separated, tangent):
		tangent *= _projection_hit.get_collision_safe_fraction()
	var motion := retreat + tangent
	if (gap - motion).length_squared() >= gap.length_squared():
		return false
	state.transform = pose.translated(motion)
	return true


func _stabilize_baby_floor_neck() -> void:
	if _limit_first_contact_stretch or _floor_impact_limb_share <= 0.0 or not _flat_floor_has_contact:
		return
	var head: PhysicalBone3D = bodies.Head
	var chest: PhysicalBone3D = bodies.Chest
	var state := PhysicsServer3D.body_get_direct_state(head.get_rid())
	var parent := PhysicsServer3D.body_get_direct_state(chest.get_rid())
	if state == null or parent == null or state.get_contact_count() > 0 or parent.get_contact_count() > 0 \
			or state.linear_velocity.y >= 0.0:
		return
	var floor_body := _flat_floor.get_parent() as StaticBody3D
	if floor_body == null:
		return
	var spec: Dictionary = source_joints.Head
	var anchor: Transform3D = parent.transform * spec.parent_frame
	var neck: Transform3D = state.transform * spec.child_frame
	var alignment := anchor.basis.x.dot(neck.basis.x)
	if alignment <= 0.0 or alignment > BABY_NECK_APPROACH_COS \
			or anchor.origin.distance_squared_to(neck.origin) < BABY_NECK_APPROACH_GAP ** 2:
		return
	# Anticipate the cone's swing-axis reversal while another limb is
	# carrying the impact. Keep the head's normal contact response.
	var parent_angular := parent.angular_velocity.limit_length(chest.maximum_angular_speed)
	var head_angular := state.angular_velocity.limit_length(head.maximum_angular_speed)
	var rate := (parent_angular - head_angular).dot(anchor.basis.x.cross(neck.basis.x))
	if alignment + rate * state.step >= CONE_SUPPORT_OVERSHOOT_COS:
		return
	if not (_body_supported_by(bodies["Arm.L"], floor_body) or _body_supported_by(bodies["Arm.R"], floor_body)):
		return
	if not _test_projection_motion(head, state.transform, state.linear_velocity * state.step) \
			or _projection_hit.get_collider() != floor_body \
			or _projection_hit.get_collision_normal().y < MIN_SUPPORT_NORMAL_Y:
		return
	_set_source_joint_bias(source_joint_rids.Head, INVERTED_CONE_BIAS)


func _stabilize_baby_step_hip() -> void:
	if only_lab_floor or use_tuned_floor_support or not _limit_first_contact_stretch \
			or floor_impact_blend <= 0.0 or floor_impact_blend >= EARLY_FLOOR_LIFT_BLEND_END:
		return
	var core := PhysicsServer3D.body_get_direct_state(bodies.Chest.get_rid())
	if core == null or core.get_contact_count() != 0:
		return
	var floor := _flat_floor.get_parent() as StaticBody3D
	if floor == null:
		return
	for joint in _source_anchor_projections:
		if joint.name not in ["Leg.L", "Leg.R"]:
			continue
		var state := PhysicsServer3D.body_get_direct_state(joint.rid)
		if state == null or state.get_contact_count() != 0 or state.linear_velocity.y >= 0.0:
			continue
		var parent_frame := core.transform * joint.parent_frame
		var child_frame := state.transform * joint.child_frame
		var alignment := parent_frame.basis.x.dot(child_frame.basis.x)
		if alignment <= 0.0 or alignment > BABY_PINNED_HIP_APPROACH_COS \
				or parent_frame.origin.distance_squared_to(child_frame.origin) <= SOURCE_ANCHOR_TOLERANCE ** 2:
			continue
		# A descending leg can reach the raised surface before the solver
		# reports its contact. Confirm the other foot is already loaded there.
		if not _test_projection_motion(joint.body, state.transform, state.linear_velocity * state.step, floor.get_rid()) \
				or _projection_hit.get_collision_normal().y < MIN_SUPPORT_NORMAL_Y:
			continue
		var raised := _projection_hit.get_collider() as StaticBody3D
		var other: PhysicalBone3D = bodies["Leg.R" if joint.name == "Leg.L" else "Leg.L"]
		if raised != null and _body_supported_by(other, raised):
			_set_source_joint_bias(joint.joint, CONE_OVERSHOOT_BIAS)


func _head_supported_on_other_terrain(floor_body: PhysicsBody3D) -> bool:
	var head: PhysicalBone3D = bodies.Head
	var state := PhysicsServer3D.body_get_direct_state(head.get_rid())
	if state == null:
		return false
	for index in state.get_contact_count():
		var collider := state.get_contact_collider_object(index)
		if collider is StaticBody3D and collider != floor_body \
				and state.get_contact_local_normal(index).y >= MIN_SUPPORT_NORMAL_Y:
			return true
	return false


func _stabilize_baby_contact_leg_cones() -> void:
	var torso := bodies.Chest as PHYSICAL_PART
	var core := PhysicsServer3D.body_get_direct_state(torso.get_rid())
	if core == null:
		return
	var wall_contact := false
	var upper_wall_contact := false
	var floor_contact := false
	var contacts_checked := false
	var floor_body := _flat_floor.get_parent() as PhysicsBody3D
	var ordinary_landing := not _limit_first_contact_stretch
	for joint in _source_anchor_projections:
		if joint.name not in ["Leg.L", "Leg.R"]:
			continue
		var state := PhysicsServer3D.body_get_direct_state(joint.rid)
		if state == null:
			continue
		var parent_frame := core.transform * joint.parent_frame
		var child_frame := state.transform * joint.child_frame
		var alignment := parent_frame.basis.x.dot(child_frame.basis.x)
		# A foot braced at multiple points can snap around the hip as the torso
		# comes free. Keep some restoring torque so the chest does not bounce.
		if blast_wall_recovery and not only_lab_floor and alignment > 0.0 \
				and core.get_contact_count() == 0 and state.get_contact_count() > 1 \
				and parent_frame.origin.distance_squared_to(child_frame.origin) > (0.5 * SOURCE_ANCHOR_TOLERANCE) ** 2 \
				and _has_fixed_wall_contact(state):
			_set_source_joint_bias(joint.joint, CONE_DEFAULT_BIAS * 0.5)
			continue
		# The foot can leave the step while the hip is still opening.
		# Predict the next swing from the relative angular velocity and
		# ease the cone only near the anchor tolerance, before it snaps.
		if blast_wall_recovery and not only_lab_floor and state.get_contact_count() == 0 \
				and alignment > 0.0 and parent_frame.origin.distance_squared_to(child_frame.origin) > (0.8 * SOURCE_ANCHOR_TOLERANCE) ** 2:
			var sweep := (core.angular_velocity - state.angular_velocity).dot(parent_frame.basis.x.cross(child_frame.basis.x)) * state.step
			if sweep < 0.0 and alignment + sweep < BABY_WALL_HIP_APPROACH_COS:
				_set_source_joint_bias(joint.joint, CONE_OVERSHOOT_BIAS)
				continue
		# A blast can drive the chest into a step one tick ahead of the
		# trailing leg. Soften the open hip only when one more step of
		# chest travel could exceed the joint tolerance on its own.
		if blast_wall_recovery and not only_lab_floor and alignment < BABY_PINNED_HIP_APPROACH_COS \
				and core.get_contact_count() > 0 and state.get_contact_count() == 0 \
				and core.linear_velocity.length_squared() * state.step * state.step > SOURCE_ANCHOR_TOLERANCE ** 2 \
				and parent_frame.origin.distance_squared_to(child_frame.origin) > SOURCE_ANCHOR_TOLERANCE ** 2:
			_set_source_joint_bias(joint.joint, INVERTED_CONE_BIAS)
			continue
		if ordinary_landing and alignment <= BABY_WALL_HIP_NEAR_PERP_COS:
			# Anticipate the snap as a rapidly turning hip crosses perpendicular.
			# Before crossing, only intervene if the wall already braces the rig.
			if not only_lab_floor and _baby_hip_turning_into_corner(torso, core, joint, state,
					parent_frame.basis.x.cross(child_frame.basis.x), floor_body, alignment <= 0.0):
				# Deep turns need more recovery torque to settle before the fade.
				var bias := BABY_PINNED_HIP_BIAS if alignment <= BABY_WALL_HIP_DEEP_TURN_COS else INVERTED_CONE_BIAS
				if alignment <= BABY_WALL_HIP_FOLDED_COS:
					# Both cones can push against the same braced chest in one solve.
					bias *= _baby_folded_hip_bias_scale(core, joint, floor_body)
				_set_source_joint_bias(joint.joint, bias)
				continue
			if alignment <= 0.0:
				continue
		if alignment <= 0.0:
			# Past perpendicular, Godot flips the swing axis. Keep a smaller
			# angular correction here so the next solve cannot fling the hip
			# as hard before the per-body speed limit runs.
			_set_source_joint_bias(joint.joint, INVERTED_CONE_BIAS)
			continue
		var gap_squared := parent_frame.origin.distance_squared_to(child_frame.origin)
		# A head resting on raised stone loads the free hip before the leg
		# touches down. Use the existing gentler bias near the cone limit.
		if not only_lab_floor and not use_tuned_floor_support and _limit_first_contact_stretch \
				and floor_impact_blend <= 0.0 and alignment < CONE_SUPPORT_OVERSHOOT_COS \
				and gap_squared > BABY_WALL_HIP_APPROACH_GAP ** 2 \
				and core.get_contact_count() == 0 and state.get_contact_count() == 0 \
				and _head_supported_on_other_terrain(floor_body):
			_set_source_joint_bias(joint.joint, CONE_OVERSHOOT_BIAS)
			continue
		var can_soften_wall_hip := ordinary_landing and not only_lab_floor \
			and gap_squared > (0.5 * SOURCE_ANCHOR_TOLERANCE) ** 2
		var wall_braced_hip := can_soften_wall_hip and alignment <= BABY_BRACED_HIP_APPROACH_COS \
			and _has_fixed_wall_contact(state)
		var predicted := alignment >= CONE_SUPPORT_OVERSHOOT_COS
		var hip_opening_near_limit := predicted and alignment <= BABY_WALL_HIP_APPROACH_COS \
			and core.get_contact_count() == 0 and state.get_contact_count() == 0 \
			and gap_squared > BABY_WALL_HIP_APPROACH_GAP ** 2
		var approaching_limit := false
		var wall_pinned_leg := false
		var separating := false
		if predicted:
			# Predict the next dot product using the angular speeds the bodies can retain.
			var leg := joint.body as PHYSICAL_PART
			var torso_angular := core.angular_velocity.limit_length(torso.maximum_angular_speed)
			var leg_angular := state.angular_velocity.limit_length(leg.maximum_angular_speed)
			var alignment_rate := (torso_angular - leg_angular).dot(parent_frame.basis.x.cross(child_frame.basis.x))
			approaching_limit = alignment + alignment_rate * state.step < CONE_SUPPORT_OVERSHOOT_COS
			# A wall can pin the legs while the free torso is still turning. Look
			# slightly ahead with the capped speeds before the next contact solve.
			wall_pinned_leg = alignment <= BABY_PINNED_HIP_APPROACH_COS \
				and alignment + alignment_rate * state.step * BABY_PINNED_HIP_LOOKAHEAD < CONE_SUPPORT_OVERSHOOT_COS \
				and core.get_contact_count() == 0 and state.get_contact_count() > 0 \
				and gap_squared > BABY_WALL_HIP_APPROACH_GAP ** 2 \
				and _has_fixed_wall_contact(state)
			if not approaching_limit and not hip_opening_near_limit and not wall_pinned_leg and not wall_braced_hip:
				continue
			var parent_offset := parent_frame.origin - core.transform.origin - core.center_of_mass
			var child_offset := child_frame.origin - state.transform.origin - state.center_of_mass
			var parent_speed := core.linear_velocity + torso_angular.cross(parent_offset)
			var child_speed := state.linear_velocity + leg_angular.cross(child_offset)
			var gap_direction := (child_frame.origin - parent_frame.origin).normalized()
			var separation_step := (child_speed - parent_speed).dot(gap_direction) * state.step
			separating = separation_step > SOURCE_ANCHOR_TOLERANCE * 0.5
		# A falling torso can reach the wall a step before its contact is reported.
		# Keep the hip from pulling that torso and the leg apart on the same solve.
		if ordinary_landing and approaching_limit and alignment <= BABY_WALL_HIP_APPROACH_COS \
				and not only_lab_floor and _baby_torso_reaches_wall(torso, core, floor_body):
			_set_source_joint_bias(joint.joint, CONE_OVERSHOOT_BIAS)
			continue
		if not contacts_checked:
			contacts_checked = true
			for part in _physical_parts:
				var support := PhysicsServer3D.body_get_direct_state(part.rid)
				if support == null:
					continue
				for contact in support.get_contact_count():
					var normal := support.get_contact_local_normal(contact)
					var collider := support.get_contact_collider_object(contact)
					if normal.y > MIN_SUPPORT_NORMAL_Y and collider == floor_body:
						floor_contact = true
					elif absf(normal.y) < MAX_WALL_NORMAL_Y and _is_fixed_wall(collider):
						wall_contact = true
						if part.name != "Leg.L" and part.name != "Leg.R":
							upper_wall_contact = true
				if upper_wall_contact and floor_contact:
					break
			# The opposite foot can load this hip through the chest even when
			# the swinging leg and wall have no contact manifold.
			if not wall_contact and not floor_contact:
				return
		# During a corner roll the planted foot can lose its floor manifold
		# for a tick while the upper body and a leg still load the hip.
		if can_soften_wall_hip and approaching_limit and upper_wall_contact \
				and alignment <= BABY_PINNED_HIP_APPROACH_COS and core.linear_velocity.y < 0.0 \
				and state.linear_velocity.y < 0.0 and gap_squared > BABY_WALL_HIP_APPROACH_GAP ** 2 \
				and _baby_hip_braced_at_floor(joint, state):
			_set_source_joint_bias(joint.joint, CONE_OVERSHOOT_BIAS)
			continue
		# A wall-braced leg and the resting foot can load the same hip before it reaches its limit.
		if wall_braced_hip and floor_contact and predicted:
			_set_source_joint_bias(joint.joint, CONE_OVERSHOOT_BIAS)
			continue
		# A wall hit on the upper body can also load a free leg moving up as the torso falls.
		var free_leg_rising := upper_wall_contact and not floor_contact and state.get_contact_count() == 0 \
			and core.linear_velocity.y < 0.0 and state.linear_velocity.y > 0.0 \
			and gap_squared > BABY_WALL_HIP_APPROACH_GAP ** 2
		if can_soften_wall_hip and not predicted and (wall_braced_hip or free_leg_rising):
			_set_source_joint_bias(joint.joint, BABY_PINNED_HIP_BIAS)
			continue
		# The planted foot and upper-body wall contact can load a descending
		# free leg whose hip is already open, before the torso meets the wall.
		if can_soften_wall_hip and not predicted and upper_wall_contact and floor_contact \
				and core.get_contact_count() == 0 and state.get_contact_count() == 0 and state.linear_velocity.y < 0.0 \
				and _baby_torso_reaches_wall(torso, core, floor_body):
			_set_source_joint_bias(joint.joint, INVERTED_CONE_BIAS)
			continue
		if ordinary_landing and not predicted and (upper_wall_contact or not floor_contact or state.get_contact_count() > 0):
			continue
		if predicted:
			var floor_brace := approaching_limit and floor_contact and (not separating or upper_wall_contact)
			if not floor_brace and not (floor_contact and wall_pinned_leg):
				# The head or arm can load the hip before the leg's first contact is reported.
				if not hip_opening_near_limit or not upper_wall_contact or floor_body == null:
					continue
				var travel := state.linear_velocity * (2.0 * state.step)
				if not _test_projection_motion(joint.body, state.transform, travel, floor_body.get_rid()) \
						or absf(_projection_hit.get_collision_normal().y) >= MAX_WALL_NORMAL_Y \
						or not _is_fixed_wall(_projection_hit.get_collider()):
					continue
		var bias := BABY_PINNED_HIP_BIAS if floor_contact and wall_pinned_leg else CONE_OVERSHOOT_BIAS
		_set_source_joint_bias(joint.joint, bias)


func _baby_folded_hip_bias_scale(core: PhysicsDirectBodyState3D, hip: PhysicalPart, floor: PhysicsBody3D) -> float:
	for joint in _source_anchor_projections:
		if joint == hip or (joint.name != "Leg.L" and joint.name != "Leg.R"):
			continue
		var state := PhysicsServer3D.body_get_direct_state(joint.rid)
		if state == null:
			break
		var parent_axis := core.transform.basis * joint.parent_frame.basis.x
		var child_axis := state.transform.basis * joint.child_frame.basis.x
		var alignment := parent_axis.dot(child_axis)
		if alignment <= BABY_WALL_HIP_FOLDED_COS:
			return 0.5
		# A supporting foot can also transfer the other hip's correction into the corner.
		if alignment <= BABY_WALL_HIP_DEEP_TURN_COS and floor != null and _body_supported_by(joint.body, floor):
			return 0.55
		break
	return 1.0


func _baby_hip_braced_at_floor(joint: PhysicalPart, state: PhysicsDirectBodyState3D) -> bool:
	var other_name := "Leg.L" if joint.name == "Leg.R" else "Leg.R"
	var other := bodies[other_name] as PhysicalBone3D
	var support := PhysicsServer3D.body_get_direct_state(other.get_rid())
	return support != null and (_has_fixed_wall_contact(state) or _has_fixed_wall_contact(support)) \
		and _is_at_flat_floor(other, support.transform)


func _baby_hip_turning_into_corner(torso: PHYSICAL_PART, core: PhysicsDirectBodyState3D, joint: PhysicalPart,
		state: PhysicsDirectBodyState3D, axis: Vector3, floor: PhysicsBody3D, past_perpendicular: bool) -> bool:
	if core.linear_velocity.y >= 0.0 or state.linear_velocity.y >= 0.0:
		return false
	var floor_box := _flat_floor.shape as BoxShape3D
	if floor_box == null or not _flat_floor.global_basis.y.is_equal_approx(Vector3.UP):
		return false
	var pose := state.transform
	var foot_bottom := pose.origin.y - pose.basis.transposed().y.abs().dot(joint.half_size)
	var gap_to_floor := foot_bottom - _flat_floor.global_position.y - floor_box.size.y * 0.5
	if gap_to_floor > FLOOR_REST_SLOP - state.linear_velocity.y * state.step * BABY_WALL_HIP_FLOOR_LOOKAHEAD:
		return false
	var leg := joint.body as PHYSICAL_PART
	var angular_difference := core.angular_velocity.limit_length(torso.maximum_angular_speed) \
		- state.angular_velocity.limit_length(leg.maximum_angular_speed)
	var closing_step := BABY_WALL_HIP_MIN_CLOSING_STEP if past_perpendicular else BABY_WALL_HIP_FAST_CLOSING_STEP
	if angular_difference.dot(axis) * state.step >= -closing_step:
		return false
	for part in _physical_parts:
		var support := PhysicsServer3D.body_get_direct_state(part.rid)
		if support != null and _has_fixed_wall_contact(support):
			return true
	return past_perpendicular and floor != null and _floor_roll_nears_obstacle(floor.get_rid(), true)


func _baby_torso_reaches_wall(torso: PhysicalBone3D, core: PhysicsDirectBodyState3D, floor: PhysicsBody3D) -> bool:
	return (floor != null
		and _test_projection_motion(torso, core.transform, core.linear_velocity * core.step, floor.get_rid())
		and absf(_projection_hit.get_collision_normal().y) < MAX_WALL_NORMAL_Y
		and _is_fixed_wall(_projection_hit.get_collider()))


func _flat_floor_overlap(part: PhysicalPart, state: PhysicsDirectBodyState3D) -> float:
	var floor := _flat_floor.shape as BoxShape3D
	if floor == null:
		return 0.0
	var plane := _flat_floor.global_position.y + floor.size.y * 0.5
	var low := state.transform.origin.y - state.transform.basis.transposed().y.abs().dot(part.half_size)
	return plane - low


func has_braced_foot_transfer(peak_speed: float, support_speed: float) -> bool:
	# The wall brace already requires a real floor contact. A forecast or
	# last tick's brace alone must never count toward landing.
	if not reconcile_stagger_shoulders or _stagger_roll_brace_frame != Engine.get_physics_frames() \
			or _stagger_roll_contact_kind != StaggerRollContact.ARM:
		return false
	# A sliding limb can move faster than the supported core.
	var speed_limit := support_speed if _stagger_slip_original_friction.is_empty() else 2.0 * support_speed
	if peak_speed >= speed_limit or absf(bodies.Chest.linear_velocity.y) > STAGGER_SLIP_MAX_VERTICAL_SPEED:
		return false
	for part in _source_anchor_projections:
		if part.name != "Leg.L" and part.name != "Leg.R":
			continue
		var state := PhysicsServer3D.body_get_direct_state(part.rid)
		if state == null or _flat_floor_overlap(part, state) < -FLOOR_REST_SLOP:
			return false
	return true


func _has_buried_foot(minimum: float) -> bool:
	for part in _source_anchor_projections:
		if part.name != "Leg.L" and part.name != "Leg.R":
			continue
		var state := PhysicsServer3D.body_get_direct_state(part.rid)
		if state != null and _flat_floor_overlap(part, state) > minimum:
			return true
	return false


func _baby_corner_needs_anchor_recovery(before_floor := false) -> bool:
	var head: PhysicalBone3D = bodies.Head
	var head_state := PhysicsServer3D.body_get_direct_state(head.get_rid())
	if head_state == null:
		return false
	var wall_contact := _has_fixed_wall_contact(head_state)
	if before_floor and wall_contact:
		_last_baby_head_wall_contact_frame = Engine.get_physics_frames()
	if not before_floor and not wall_contact:
		return false
	var core := PhysicsServer3D.body_get_direct_state(bodies.Chest.get_rid())
	if core == null:
		return false
	for part in _source_anchor_projections:
		var state := PhysicsServer3D.body_get_direct_state(part.rid)
		if state != null and (core.transform * part.parent_frame).origin.distance_squared_to(
				(state.transform * part.child_frame).origin) > BABY_CORNER_ANCHOR_RECOVERY_GAP ** 2:
			if wall_contact:
				if not before_floor or _flat_floor_overlap(part, state) > BABY_CORNER_DEEP_FLOOR_OVERLAP:
					return true
				continue
			# The head can overlap the wall between two solver contact reports.
			var floor: RID = _flat_floor.get_parent().get_rid()
			return (_test_projection_motion(head, head_state.transform, Vector3.ZERO, floor)
				and _projection_hit.get_collision_count() > 0
				and absf(_projection_hit.get_collision_normal().y) < MAX_WALL_NORMAL_Y
				and _is_fixed_wall(_projection_hit.get_collider()))
	return false


func _recover_baby_wall_anchors() -> void:
	if not is_instance_valid(_flat_floor) or _flat_floor.disabled:
		return
	var floor_body := _flat_floor.get_parent() as StaticBody3D
	var floor_box := _flat_floor.shape as BoxShape3D
	if floor_body == null or floor_box == null or not _flat_floor.global_basis.y.is_equal_approx(Vector3.UP):
		return
	var floor_y := _flat_floor.global_position.y + floor_box.size.y * 0.5
	var floor := floor_body.get_rid()
	var chest: PhysicalBone3D = bodies.Chest
	var parent := PhysicsServer3D.body_get_direct_state(chest.get_rid())
	if parent == null:
		return
	var chest_box := (chest.get_child(0) as CollisionShape3D).shape as BoxShape3D
	var chest_half := chest_box.size * 0.5
	# When the floor and a wall block a limb, move the chest toward
	# the residual instead of trying to push the limb through the corner.
	# High-force wall rebounds can leave a severe gap after both bounded passes.
	# Recheck the residual with the same floor clamp and collision sweep.
	for pass_index in 3:
		var gap_limit := BABY_LARGE_LEG_SLIDE_GAP if pass_index == 2 else BABY_FLOOR_ANCHOR_GAP
		for joint in _source_anchor_projections:
			var child := PhysicsServer3D.body_get_direct_state(joint.rid)
			if child == null:
				continue
			var gap := (parent.transform * joint.parent_frame).origin - (child.transform * joint.child_frame).origin
			var distance := gap.length()
			if distance <= gap_limit:
				continue
			var motion := gap * (1.0 - SOURCE_ANCHOR_TOLERANCE / distance)
			var moved := _slide_floor_wall_part(joint.body, child, joint.half_size,
				motion.limit_length(BABY_WALL_LIMB_SHIFT), floor_y, floor)
			_slide_floor_wall_part(chest, parent, chest_half,
				(moved - motion).limit_length(BABY_WALL_CHEST_SHIFT), floor_y, floor)

func _slide_floor_wall_part(body: PhysicalBone3D, state: PhysicsDirectBodyState3D, half_size: Vector3,
		motion: Vector3, floor_y: float, floor: RID) -> Vector3:
	var start := state.transform.origin
	var basis := state.transform.basis
	var floor_clearance := start.y - Vector3(absf(basis.x.y), absf(basis.y.y), absf(basis.z.y)).dot(half_size) - floor_y
	# Clamp against the floor plane before each wall sweep so its
	# solver overlap does not block tangential motion at the corner.
	for sweep in 3:
		var moved_y := state.transform.origin.y - start.y
		var lowest_travel := -maxf(floor_clearance + moved_y + FLOOR_REST_SLOP, 0.0)
		motion.y = maxf(motion.y, lowest_travel)
		if motion.length_squared() <= PROJECTION_COLLISION_MARGIN ** 2:
			break
		if not _test_projection_motion(body, state.transform, motion, floor):
			state.transform = state.transform.translated(motion)
			break
		var normal := _projection_hit.get_collision_normal()
		var fraction := _projection_hit.get_collision_safe_fraction()
		if fraction == 0.0 and normal.y <= -MAX_WALL_NORMAL_Y and _is_fixed_wall(_projection_hit.get_collider()):
			var retreat := _wall_overlap_retreat(body, state.transform, half_size, motion, normal, floor)
			if not retreat.is_zero_approx():
				state.transform = state.transform.translated(retreat)
				motion -= retreat
				continue
		if fraction == 0.0 and absf(normal.y) < MAX_WALL_NORMAL_Y and _is_fixed_wall(_projection_hit.get_collider()):
			# The initial overlap can report a zero-distance hit even when
			# the part has room along the wall. Let the query separate the
			# box first, then sweep the requested correction from there.
			_projection_query.recovery_as_collision = false
			var collided := _test_projection_motion(body, state.transform, motion, floor)
			_projection_query.recovery_as_collision = true
			var travel := _projection_hit.get_travel()
			if travel.length() <= motion.length() + FLOOR_WALL_MAX_RECOVERY_TRAVEL and travel.y >= lowest_travel:
				state.transform = state.transform.translated(travel)
				if not collided:
					break
				motion = _projection_hit.get_remainder().slide(_projection_hit.get_collision_normal())
				continue
		state.transform = state.transform.translated(motion * fraction)
		if motion.dot(normal) >= 0.0:
			break
		motion = (motion * (1.0 - fraction)).slide(normal)
	return state.transform.origin - start

func _wall_overlap_retreat(body: PhysicalBone3D, pose: Transform3D, half_size: Vector3,
		motion: Vector3, normal: Vector3, floor := RID()) -> Vector3:
	# Clear the overlapping box along the requested horizontal motion in the wall's frame.
	var wall := _projection_hit.get_collider_rid()
	var collider := body.get_child(0) as CollisionShape3D
	if collider == null or collider.transform != Transform3D.IDENTITY or not _is_single_box(wall):
		return Vector3.ZERO
	var wall_pose: Transform3D = PhysicsServer3D.body_get_state(wall, PhysicsServer3D.BODY_STATE_TRANSFORM)
	wall_pose *= PhysicsServer3D.body_get_shape_transform(wall, 0)
	var rotation := wall_pose.basis
	if not rotation.y.is_equal_approx(Vector3.UP) or not is_equal_approx(rotation.determinant(), 1.0) \
			or not rotation.is_equal_approx(rotation.orthonormalized()):
		return Vector3.ZERO
	var wall_half: Vector3 = PhysicsServer3D.shape_get_data(PhysicsServer3D.body_get_shape(wall, 0))
	var horizontal := rotation.transposed() * normal
	horizontal.y = 0.0
	if not is_zero_approx(horizontal.x) and not is_zero_approx(horizontal.z):
		return Vector3.ZERO
	if horizontal.is_zero_approx():
		# An underside hit can point straight down. Use the nearest side on
		# the part's half of the box, subject to the same outward motion check.
		var relative := rotation.transposed() * (pose.origin - wall_pose.origin)
		var face_distance := (wall_half - relative.abs()).abs()
		horizontal = Vector3(relative.x, 0.0, 0.0) if face_distance.x <= face_distance.z else Vector3(0.0, 0.0, relative.z)
	var local_axis := Vector3(signf(horizontal.x), 0.0, 0.0) if is_zero_approx(horizontal.z) else Vector3(0.0, 0.0, signf(horizontal.z))
	var axis := rotation * local_axis
	var outward_travel := motion.dot(axis)
	if outward_travel <= 0.0:
		return Vector3.ZERO
	var wall_centre := wall_pose.origin.dot(axis)
	var part_centre := pose.origin.dot(axis)
	if part_centre <= wall_centre:
		return Vector3.ZERO
	var face := wall_centre + wall_half.dot(local_axis.abs())
	var extent := (pose.basis.transposed() * axis).abs().dot(half_size)
	var clearance := face - (part_centre - extent) + 2.0 * PROJECTION_COLLISION_MARGIN
	if clearance <= 0.0 or clearance > outward_travel:
		return Vector3.ZERO
	var retreat := axis * clearance
	# Overlap with this wall only decreases along the retreat. Sweep against
	# all other obstacles before moving the part.
	_projection_query.from = pose
	_projection_query.motion = retreat
	_projection_query.exclude_bodies = [floor, wall] if floor.is_valid() else [wall]
	var blocked := PhysicsServer3D.body_test_motion(body.get_rid(), _projection_query)
	_projection_query.exclude_bodies = []
	return Vector3.ZERO if blocked else retreat


func _project_stagger_anchors_above_floor() -> void:
	var floor_box := _flat_floor.shape as BoxShape3D
	var floor_pose := _flat_floor.global_transform
	var floor := _flat_floor.get_parent() as PhysicsBody3D
	if floor_box == null or floor == null or not floor_pose.basis.y.is_equal_approx(Vector3.UP) \
			or not floor_pose.basis.get_scale().is_equal_approx(Vector3.ONE):
		super._project_source_anchors()
		return

	var depths: Dictionary[RID, float] = {}
	for joint in _source_anchor_projections:
		if joint.name != "Leg.L" and joint.name != "Leg.R":
			continue
		var leg := PhysicsServer3D.body_get_direct_state(joint.rid)
		if leg != null:
			depths[joint.rid] = _flat_floor_overlap(joint, leg)
	super._project_source_anchors()

	var floor_inverse := floor_pose.affine_inverse()
	var floor_half := floor_box.size * 0.5
	for joint in _source_anchor_projections:
		if not depths.has(joint.rid):
			continue
		var leg := PhysicsServer3D.body_get_direct_state(joint.rid)
		if leg == null:
			continue
		var overlap := _flat_floor_overlap(joint, leg)
		var limit := maxf(depths[joint.rid], FLOOR_REST_SLOP)
		if overlap <= limit + PROJECTION_COLLISION_MARGIN:
			continue
		var foot_box := AABB(-joint.half_size, joint.half_size * 2.0)
		var bounds := (floor_inverse * leg.transform) * foot_box
		if bounds.position.x < -floor_half.x or bounds.end.x > floor_half.x \
				or bounds.position.z < -floor_half.z or bounds.end.z > floor_half.z:
			continue
		# Spend only a small part of the clearance on lifting the joint.
		# Lift the rest of the foot by turning it about its hip anchor.
		var lift := (overlap - limit) * STAGGER_FLOOR_ANCHOR_LIFT_SHARE
		var start := leg.transform.translated(Vector3.UP * lift)
		var anchor := (start * joint.child_frame).origin
		var down := start.basis.transposed() * Vector3.DOWN
		var corner := start * (joint.half_size * down.sign())
		var axis := (corner - anchor).cross(Vector3.UP).normalized()
		if axis.is_zero_approx():
			continue
		# Normally the corner must already be rising far enough. When an
		# arm braces on a wall, allow the turn to release a deeply pinned foot.
		var centre := start.origin + leg.center_of_mass
		var corner_velocity := leg.linear_velocity + leg.angular_velocity.cross(corner - centre)
		var pinned_foot := corner_velocity.y * leg.step < overlap - limit
		if pinned_foot:
			var arm_braced := false
			if overlap >= STAGGER_BRACED_FOOT_OVERLAP:
				for name in ["Arm.L", "Arm.R"]:
					var arm := PhysicsServer3D.body_get_direct_state(bodies[name].get_rid())
					if arm != null and _has_fixed_wall_contact(arm):
						arm_braced = true
						break
			if not arm_braced:
				# The hip constraint pushed the foot back through the floor.
				# Undo only that excess, leaving a collision margin inside the
				# resting tolerance. Keep the incoming angle and velocity.
				var correction := Vector3.UP * (overlap - limit + PROJECTION_COLLISION_MARGIN)
				if not _test_projection_motion(joint.body, leg.transform, correction, floor.get_rid()):
					leg.transform = leg.transform.translated(correction)
				continue
		var floor_y := corner.y + overlap - lift
		var lo := 0.0
		var hi := STAGGER_FLOOR_ANCHOR_MAX_TURN
		var target := start
		for sample in 8:
			var angle := hi if sample == 0 else (lo + hi) * 0.5
			var turned := Basis(axis, angle) * start.basis
			var pose := Transform3D(turned, anchor - turned * joint.child_frame.origin)
			var low := pose.origin.y - pose.basis.transposed().y.abs().dot(joint.half_size)
			if floor_y - low <= limit:
				hi = angle
				target = pose
			elif sample == 0:
				break
			else:
				lo = angle
		if target == start:
			continue
		var target_bounds := (floor_inverse * target) * foot_box
		if target_bounds.position.x < -floor_half.x or target_bounds.end.x > floor_half.x \
				or target_bounds.position.z < -floor_half.z or target_bounds.end.z > floor_half.z:
			continue
		# The flat floor plane is handled above. Check the turn against
		# other terrain before applying either the lift or the rotation.
		var midway := leg.transform.interpolate_with(target, 0.5)
		if (_test_projection_motion(joint.body, midway, Vector3.ZERO, floor.get_rid())
				or _test_projection_motion(joint.body, target, Vector3.ZERO, floor.get_rid())):
			continue
		if pinned_foot:
			var torso := PhysicsServer3D.body_get_direct_state(bodies.Chest.get_rid())
			if torso != null:
				var torso_lever := torso.transform.basis * joint.parent_frame.origin - torso.center_of_mass
				var torso_hip_velocity := torso.linear_velocity + torso.angular_velocity.cross(torso_lever)
				if torso_hip_velocity.y < -STAGGER_BRACED_HIP_MIN_FALL_SPEED:
					# Turning the leg moves the lever at the hip. Preserve part of
					# its vertical speed while the torso is already rolling down.
					var lever := joint.child_frame.origin - leg.center_of_mass_local
					var lever_change := leg.transform.basis * lever - target.basis * lever
					var hip_velocity_change := leg.angular_velocity.cross(lever_change)
					leg.linear_velocity += Vector3.UP * hip_velocity_change.y * 0.5
		leg.transform = target


# The Lab whitelist is rebuilt from the collision server each physics tick.
# Reserve the same four-metre clearance for the whole rig as on an empty
# floor. Ignore height so steps and low walls also keep the full solver.
func _clear_of_lab_walls(point: Vector3) -> bool:
	if _anchor_terrain_bounds.is_empty():
		return false
	var floor_box := _anchor_terrain_bounds[0]
	if minf(point.x - floor_box.position.x, floor_box.end.x - point.x) <= 4.0 \
			or minf(point.z - floor_box.position.z, floor_box.end.z - point.z) <= 4.0:
		return false
	for i in range(1, _anchor_terrain_bounds.size()):
		var wall := _anchor_terrain_bounds[i]
		if point.x >= wall.position.x - 4.0 and point.x <= wall.end.x + 4.0 \
				and point.z >= wall.position.z - 4.0 and point.z <= wall.end.z + 4.0:
			return false
	return true


func _project_source_anchors() -> void:
	var has_lab_floor := is_instance_valid(_flat_floor) and not _flat_floor.disabled
	var recent_handoff := _wall_handoff_frame >= 0 and Engine.get_physics_frames() - _wall_handoff_frame \
		<= roundi(WALL_HANDOFF_RECOVERY_SECONDS * Engine.physics_ticks_per_second)
	var past_early_roll := floor_landing_blended or (floor_impact_blend > WALL_NECK_LANDING_BLEND_END \
		and floor_impact_blend >= EARLY_ROLL_ANCHOR_BLEND_END)
	if has_lab_floor and past_early_roll and not recent_handoff and not _baby_waiting_for_wall_contact \
			and not _baby_wall_anchors and not (use_baby_floor_anchors and use_tuned_wall_sweep):
		# The launch and landing corrections have finished. The authored anchors still run.
		super._project_source_anchors()
		return
	# Keep floor recovery and native joint projection even far from the
	# fixtures. Never let a remote wall disable baby-specific recovery.
	var open_ground := false
	if has_lab_floor and not use_tuned_wall_sweep and not recent_handoff \
			and (only_lab_floor or (not use_baby_floor_anchors and not _baby_wall_anchors \
				and not _baby_waiting_for_wall_contact and _anchor_terrain_bounds.size() > 1)):
		open_ground = _clear_of_lab_walls(bodies.Chest.global_position)
	var lab_floor := not floor_landing_blended and has_lab_floor
	var sabre_floor := _limit_first_contact_stretch and lab_floor
	var sabre_flight := sabre_floor and floor_impact_blend <= 0.0
	var first_wall_window := lab_floor and floor_impact_blend <= 0.0 and Engine.get_physics_frames() - _launch_frame \
		<= roundi(WALL_SHOULDER_SLIDE_WINDOW * Engine.physics_ticks_per_second)
	var early_wall_landing := sabre_floor and floor_impact_blend > 0.0 \
		and floor_impact_blend <= WALL_NECK_LANDING_BLEND_END
	if sabre_flight and not open_ground:
		_recover_leading_head_wall_overlap()
	if lab_floor and reconcile_stagger_shoulders and not only_lab_floor \
			and not use_tuned_wall_sweep and not floor_landing_confirmed:
		_project_stagger_anchors_above_floor()
	else:
		super._project_source_anchors()
	if use_baby_floor_anchors:
		_recover_baby_floor_anchors()
		if lab_floor and not use_tuned_wall_sweep and (not _limit_first_contact_stretch or not only_lab_floor):
			_stabilize_baby_contact_leg_cones()
			_stabilize_baby_step_hip()
			_stabilize_baby_floor_neck()
	# The head box can touch the wall before its center reaches the wall sweep.
	if use_baby_floor_anchors and use_tuned_wall_sweep and _baby_neck_needs_wall_recovery():
		use_baby_floor_anchors = false
		_baby_wall_anchors = true
	# A predictive sweep can end the floor correction one tick before contact.
	if _baby_waiting_for_wall_contact and _baby_leg_needs_wall_recovery():
		_baby_waiting_for_wall_contact = false
		_baby_wall_anchors = true
	if _baby_wall_anchors:
		_recover_baby_wall_anchors()
	if first_wall_window and not open_ground:
		_slide_wall_shoulder_anchors()
	elif not open_ground and lab_floor and floor_impact_blend <= 0.0:
		_slide_rebounding_legs()
		if use_tuned_wall_sweep and not use_tuned_floor_support:
			_recover_rebounding_wall_legs()
	_recover_early_floor_arm_gap()
	_recover_floor_blocked_hip()
	if open_ground:
		return
	if lab_floor and use_baby_floor_anchors and not _limit_first_contact_stretch \
			and not only_lab_floor and not use_tuned_wall_sweep and _baby_corner_needs_anchor_recovery():
		# A blocked anchor can load other joints through the chest on the next solve.
		# Recover the rig together while keeping the floor and wall constraints.
		_recover_baby_wall_anchors()
	var ordinary_wall_flight := lab_floor and not sabre_floor and floor_impact_blend <= 0.0 \
		and not only_lab_floor and not use_baby_floor_anchors and not use_tuned_wall_sweep
	if not recent_handoff and not sabre_flight and not early_wall_landing and not ordinary_wall_flight:
		return

	# All five source joints share the chest. A side contact can block a
	# limb's projection, so check whether the chest has room to meet it.
	var motion := Vector3.ZERO
	var neck_wall := RID()
	var handoff_arm: PhysicsDirectBodyState3D
	var largest_gap := 2.0 * SOURCE_ANCHOR_TOLERANCE
	var chest: PhysicalBone3D = bodies.Chest
	var chest_state := PhysicsServer3D.body_get_direct_state(chest.get_rid())
	if chest_state == null:
		return
	if not recent_handoff:
		# The first contact can pin an arm before the solver turns it around.
		# Allow the ordinary positional shift on that tick with a free torso.
		var free_torso := chest_state.get_contact_count() == 0
		if ordinary_wall_flight and not free_torso:
			return
		var first_contact := Engine.get_physics_frames() == _launch_frame + 1 and free_torso
		for name in ["Head", "Arm.L", "Arm.R"]:
			var is_arm: bool = name != "Head"
			# A wall can still pin the descending head during the first part
			# of the floor roll. Only a free chest can follow it.
			if (early_wall_landing and (is_arm or not free_torso)) or (ordinary_wall_flight and not is_arm):
				continue
			var limb: PhysicalBone3D = bodies[name]
			var state := PhysicsServer3D.body_get_direct_state(limb.get_rid())
			if state == null or state.get_contact_count() == 0:
				continue
			if early_wall_landing and state.linear_velocity.y >= 0.0:
				continue
			var spec: Dictionary = source_joints[name]
			var gap: Vector3 = (chest_state.transform * spec.parent_frame).origin \
				- (state.transform * spec.child_frame).origin
			var distance := gap.length()
			if distance <= largest_gap:
				continue
			if is_arm and sabre_flight and not use_tuned_wall_sweep and distance > FIRST_WALL_SHOULDER_SLIDE_MIN_GAP:
				if chest_state.get_contact_count() == 0 and _recover_deep_shoulder_contact(limb, state, gap, distance):
					continue
				if _recover_compound_wall_shoulder(limb, state, gap, distance):
					gap = (chest_state.transform * spec.parent_frame).origin - (state.transform * spec.child_frame).origin
					distance = gap.length()
					if distance <= largest_gap:
						continue
				elif first_wall_window and chest_state.get_contact_count() == 0 \
						and _slide_contacting_shoulder(limb, state, gap):
					continue
			var follow_blocked_arm := is_arm and (first_contact or ordinary_wall_flight)
			var shift := _wall_anchor_motion(state, gap, not follow_blocked_arm, is_arm and not ordinary_wall_flight)
			if ordinary_wall_flight:
				# The arm can pin against a wall while the torso is still closing on it.
				# Follow it only for a large gap along a single face normal.
				if distance <= ORDINARY_WALL_SHOULDER_MIN_GAP or chest_state.linear_velocity.dot(shift) >= 0.0:
					continue
				var normal := shift.normalized()
				if gap.slide(normal).length_squared() > SOURCE_ANCHOR_TOLERANCE ** 2 or not _has_single_wall_face(state, normal):
					continue
			if early_wall_landing and not shift.is_zero_approx():
				var toward_anchor := gap * (1.0 - SOURCE_ANCHOR_TOLERANCE / distance)
				if not _test_projection_motion(limb, state.transform, toward_anchor) \
						or _projection_hit.get_collision_safe_fraction() > 0.0:
					continue
			var braced_neck := not is_arm and chest_state.get_contact_count() > 0
			var wall := RID()
			if braced_neck:
				if distance <= WALL_NECK_BRACE_MIN_GAP:
					continue
				wall = _shared_wall_contact(chest_state, state, shift)
				if not wall.is_valid():
					continue
			elif sabre_flight and not is_arm and shift.is_zero_approx():
				# The head can still be moving inward while the wall pins its
				# anchor. Confirm the block and follow the torso's retreat.
				shift = _wall_anchor_motion(state, gap, false)
				if not shift.is_zero_approx() and chest_state.linear_velocity.dot(shift) > 0.0:
					var toward_anchor := gap * (1.0 - SOURCE_ANCHOR_TOLERANCE / distance)
					if not _test_projection_motion(limb, state.transform, toward_anchor) \
							or _projection_hit.get_collision_safe_fraction() > 0.0:
						shift = Vector3.ZERO
				else:
					shift = Vector3.ZERO
			if not shift.is_zero_approx():
				largest_gap = distance
				motion = shift
				neck_wall = wall
				handoff_arm = null
				# A clean launch can pin both the chest and arm to the same
				# face. Let the existing overlap-checked retreat handle it.
				if is_arm and first_wall_window and distance > WALL_ARM_HANDOFF_MIN_GAP \
						and chest_state.get_contact_count() > 0 \
						and _shared_wall_contact(chest_state, state, shift).is_valid():
					handoff_arm = state
		if motion.is_zero_approx():
			return

	var gaps: Array[Vector3] = []
	for name: String in source_joint_rids:
		var spec: Dictionary = source_joints[name]
		var limb: PhysicalBone3D = bodies[name]
		var state := PhysicsServer3D.body_get_direct_state(limb.get_rid())
		if state == null or spec.parent != "Chest":
			return
		var gap: Vector3 = (chest_state.transform * spec.parent_frame).origin \
			- (state.transform * spec.child_frame).origin
		gaps.append(gap)
		var distance := gap.length()
		if not recent_handoff or distance <= largest_gap:
			continue
		var is_arm := name == "Arm.L" or name == "Arm.R"
		var shift := _wall_anchor_motion(state, gap, false, is_arm)
		if not shift.is_zero_approx():
			largest_gap = distance
			motion = shift
			handoff_arm = state if is_arm else null
	if motion.is_zero_approx():
		return
	var extended_arm_shift := motion.length_squared() > WALL_CHEST_MAX_SHIFT * WALL_CHEST_MAX_SHIFT + 0.000001
	if handoff_arm != null and extended_arm_shift and largest_gap > WALL_ARM_HANDOFF_MIN_GAP \
			and chest_state.get_contact_count() > 0:
		# A rebounding arm and chest on the same wall can need more room
		# than the ordinary rebound correction. Check the whole retreat.
		var wall := _shared_wall_contact(chest_state, handoff_arm, motion)
		var extra_motion := motion.normalized() * WALL_ARM_HANDOFF_MAX_SHIFT
		if wall.is_valid() and _wall_chest_shift_preserves_joints(gaps, largest_gap, extra_motion) \
				and _reduce_chest_wall_overlap(chest, chest_state, extra_motion, wall):
			return
	if _wall_chest_shift_preserves_joints(gaps, largest_gap, motion):
		if not _test_projection_motion(chest, chest_state.transform, motion):
			chest_state.transform = chest_state.transform.translated(motion)
			return
		if neck_wall.is_valid() and _reduce_chest_wall_overlap(chest, chest_state, motion, neck_wall):
			return
		var shared_wall_retreat := handoff_arm != null and not extended_arm_shift \
			and chest_state.get_contact_count() > 0 and chest_state.linear_velocity.dot(motion) > 0.0 \
			and _shared_wall_contact(chest_state, handoff_arm, motion).is_valid()
		if shared_wall_retreat or (extended_arm_shift and (recent_handoff or chest_state.get_contact_count() == 0)):
			# The forward sweep stops inside the chest's starting overlap.
			# Require clearance at the destination and sweep back to the start.
			var start := chest_state.transform
			_project_contacting_anchor(chest, chest_state, motion, true)
			if not chest_state.transform.is_equal_approx(start):
				return
	if extended_arm_shift:
		# A braced torso or another joint may still allow the ordinary shift.
		var fallback := motion.limit_length(WALL_CHEST_MAX_SHIFT)
		if _wall_chest_shift_preserves_joints(gaps, largest_gap, fallback) \
				and not _test_projection_motion(chest, chest_state.transform, fallback):
			chest_state.transform = chest_state.transform.translated(fallback)


func _slide_contacting_shoulder(limb: PhysicalBone3D, state: PhysicsDirectBodyState3D, gap: Vector3) -> bool:
	for index in state.get_contact_count():
		var normal := state.get_contact_local_normal(index)
		if absf(normal.y) >= MAX_WALL_NORMAL_Y or gap.dot(normal) >= 0.0 \
				or state.linear_velocity.dot(normal) <= 0.0 \
				or not _is_fixed_wall(state.get_contact_collider_object(index)):
			continue
		var depth := _deepest_contact(_terrain_contact_points(limb, state, Vector3.ZERO))
		if depth <= PROJECTION_COLLISION_MARGIN or depth > TERRAIN_DEEP_OVERLAP:
			continue
		# Clear the starting overlap while closing the part of the
		# shoulder gap that runs parallel to the wall.
		var clearance := depth + 2.0 * PROJECTION_COLLISION_MARGIN
		var slide_limit := sqrt(CONTACT_ANCHOR_RECOVERY_MAX_SHIFT ** 2 - clearance ** 2)
		var motion := gap.slide(normal).limit_length(slide_limit) + normal * clearance
		if (gap - motion).length_squared() >= gap.length_squared():
			continue
		var pose := state.transform
		_project_contacting_anchor(limb, state, motion, true, TERRAIN_DEEP_OVERLAP)
		if state.transform != pose:
			return true
		if depth <= TERRAIN_DEEP_RESIDUAL:
			continue
		# In a corner the first slide can exit this wall and enter the other.
		# Keep the wall clearance and slide along the line shared by both faces.
		var blocked := _terrain_contact_points(limb, state, motion)
		for i in range(0, blocked.size(), 2):
			var overlap := blocked[i + 1] - blocked[i]
			if overlap.length_squared() <= PROJECTION_COLLISION_MARGIN ** 2:
				continue
			var other_normal := overlap.normalized()
			if absf(other_normal.y) >= MAX_WALL_NORMAL_Y or absf(normal.dot(other_normal)) >= 0.25:
				continue
			var edge := normal.cross(other_normal).normalized()
			var retreat := normal * clearance + edge * clampf(gap.dot(edge), -slide_limit, slide_limit)
			if (gap - retreat).length_squared() >= gap.length_squared():
				continue
			_project_contacting_anchor(limb, state, retreat, true, TERRAIN_DEEP_OVERLAP)
			if state.transform != pose:
				return true
	return false


func _recover_deep_shoulder_contact(limb: PhysicalBone3D, state: PhysicsDirectBodyState3D,
		gap: Vector3, distance: float) -> bool:
	var wall_contact := false
	for i in state.get_contact_count():
		var normal := state.get_contact_local_normal(i)
		if absf(normal.y) < MAX_WALL_NORMAL_Y and gap.dot(normal) > 0.0 \
				and _is_fixed_wall(state.get_contact_collider_object(i)):
			wall_contact = true
			break
	if not wall_contact:
		return false
	var motion := gap * (minf(distance - SOURCE_ANCHOR_TOLERANCE, CONTACT_ANCHOR_RECOVERY_MAX_SHIFT) / distance)
	var points := _terrain_contact_points(limb, state, Vector3.ZERO)
	var escape_fraction := 0.0
	var deep_wall_overlap := false
	for i in range(0, points.size(), 2):
		var offset := points[i + 1] - points[i]
		var depth := offset.length()
		if depth <= PROJECTION_COLLISION_MARGIN:
			continue
		var separation := motion.dot(offset / depth)
		if separation <= depth:
			return false
		deep_wall_overlap = deep_wall_overlap or (depth > TERRAIN_DEEP_OVERLAP and absf(offset.y) < depth * MAX_WALL_NORMAL_Y)
		escape_fraction = maxf(escape_fraction, depth / separation)
	if not deep_wall_overlap or _deepest_contact(_terrain_contact_points(limb, state, motion)) > PROJECTION_COLLISION_MARGIN:
		return false
	# A sweep from the clear end must meet the original overlap only after
	# crossing the predicted free section. Keep the solver's rebound velocity.
	var destination := state.transform.translated(motion)
	if _test_projection_motion(limb, destination, -motion):
		var early_hit := 1.0 - _projection_hit.get_collision_unsafe_fraction() - escape_fraction
		if early_hit * motion.length() > 2.0 * PROJECTION_COLLISION_MARGIN:
			return false
	state.transform = destination
	return true


func _recover_compound_wall_shoulder(limb: PhysicalBone3D, state: PhysicsDirectBodyState3D,
		gap: Vector3, distance: float) -> bool:
	var wall := RID()
	for i in state.get_contact_count():
		var normal := state.get_contact_local_normal(i)
		var candidate := state.get_contact_collider(i)
		if absf(normal.y) < MAX_WALL_NORMAL_Y and _is_fixed_wall(state.get_contact_collider_object(i)) \
				and PhysicsServer3D.body_get_shape_count(candidate) > 1:
			wall = candidate
			break
	if not wall.is_valid():
		return false
	# Start at the current arm pose and remove motion into each existing contact.
	var points := _terrain_contact_points(limb, state, Vector3.ZERO)
	var motion := gap * (1.0 - SOURCE_ANCHOR_TOLERANCE / distance)
	var normals: Array[Vector3] = []
	var deepest := 0.0
	for i in range(0, points.size(), 2):
		var offset := points[i + 1] - points[i]
		var depth := offset.length()
		if depth <= PROJECTION_COLLISION_MARGIN:
			continue
		var normal := offset / depth
		if absf(normal.y) < MAX_WALL_NORMAL_Y:
			deepest = maxf(deepest, depth)
		normals.append(normal)
		if motion.dot(normal) < 0.0:
			motion = motion.slide(normal)
	motion = motion.limit_length(CONTACT_ANCHOR_RECOVERY_MAX_SHIFT)
	if deepest <= TERRAIN_DEEP_OVERLAP or (gap - motion).length_squared() >= gap.length_squared() \
			or motion.length_squared() <= PROJECTION_COLLISION_MARGIN * PROJECTION_COLLISION_MARGIN:
		return false
	# Clipping against a later face can reintroduce motion into an earlier one.
	for normal in normals:
		if motion.dot(normal) < -PROJECTION_COLLISION_MARGIN:
			return false
	var space := state.get_space_state()
	var already_overlapping := PackedInt32Array()
	# The contact query above also sets this shape query to the current pose.
	for hit in space.intersect_shape(_terrain_query, 16):
		if hit.rid == wall:
			already_overlapping.append(int(hit.shape))
	if already_overlapping.size() < 2:
		return false
	var collider := limb.get_child(0) as CollisionShape3D
	var box := collider.shape as BoxShape3D
	if box == null:
		return false
	var arm_pose := state.transform * collider.transform
	var wall_pose: Transform3D = PhysicsServer3D.body_get_state(wall, PhysicsServer3D.BODY_STATE_TRANSFORM)
	# The native cast excludes the whole wall body to escape the initial overlap.
	# Check its remaining shapes independently before trusting that cast.
	if _compound_sweep_hits_new_shape(space, limb.collision_mask, wall, wall_pose, already_overlapping, arm_pose, box, motion) \
			or _test_projection_motion(limb, state.transform, motion, wall):
		return false
	var mid := _deepest_contact(_terrain_contact_points(limb, state, motion * 0.5))
	var end := _deepest_contact(_terrain_contact_points(limb, state, motion))
	if mid > deepest + PROJECTION_COLLISION_MARGIN or end >= deepest - PROJECTION_COLLISION_MARGIN:
		return false
	state.transform = state.transform.translated(motion)
	return true


func _compound_sweep_hits_new_shape(space: PhysicsDirectSpaceState3D, mask: int, wall: RID, wall_pose: Transform3D,
		overlapping: PackedInt32Array, arm_pose: Transform3D, arm: BoxShape3D, motion: Vector3) -> bool:
	var start := arm_pose * AABB(-0.5 * arm.size, arm.size)
	var swept := start.merge(AABB(start.position + motion, start.size)).grow(PROJECTION_COLLISION_MARGIN)
	var volume := BoxShape3D.new()
	volume.size = swept.size
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = volume
	query.transform = Transform3D(Basis.IDENTITY, swept.get_center())
	query.collision_mask = mask
	var hits := space.intersect_shape(query, 16)
	if hits.size() >= 16:
		return true
	for hit in hits:
		var shape_index := int(hit.shape)
		if hit.rid != wall or shape_index in overlapping:
			continue
		var shape := PhysicsServer3D.body_get_shape(wall, shape_index)
		if PhysicsServer3D.shape_get_type(shape) != PhysicsServer3D.SHAPE_BOX:
			return true
		var half: Vector3 = PhysicsServer3D.shape_get_data(shape)
		var pose := wall_pose * PhysicsServer3D.body_get_shape_transform(wall, shape_index)
		if _swept_arm_hits_box(arm_pose, 0.5 * arm.size, motion, pose, half):
			return true
	return false


func _swept_arm_hits_box(arm: Transform3D, arm_half: Vector3, motion: Vector3,
		box: Transform3D, box_half: Vector3) -> bool:
	var axes: Array[Vector3] = [arm.basis.x, arm.basis.y, arm.basis.z, box.basis.x, box.basis.y, box.basis.z]
	for arm_axis in 3:
		for box_axis in 3:
			axes.append(arm.basis[arm_axis].cross(box.basis[box_axis]))
	# With fixed orientations, each separating axis gives a time interval of overlap.
	# The two boxes can touch only if those intervals intersect during the sweep.
	var offset := box.origin - arm.origin
	var enter := 0.0
	var exit := 1.0
	for raw in axes:
		if raw.length_squared() <= 0.000001:
			continue
		var axis := raw.normalized()
		var radius := (arm.basis.transposed() * axis).abs().dot(arm_half) \
			+ (box.basis.transposed() * axis).abs().dot(box_half) + PROJECTION_COLLISION_MARGIN
		var distance := offset.dot(axis)
		var velocity := motion.dot(axis)
		if velocity == 0.0:
			if absf(distance) > radius:
				return false
			continue
		var first := (distance - radius) / velocity
		var last := (distance + radius) / velocity
		enter = maxf(enter, minf(first, last))
		exit = minf(exit, maxf(first, last))
		if enter > exit:
			return false
	return true


func _part_clear_of_terrain(body: PhysicalBone3D, pose: Transform3D, walls_only := false) -> bool:
	if _anchor_terrain_bounds.is_empty() or body.collision_mask != HANDOFF_TERRAIN_MASK:
		return false
	var collider := body.get_child(0) as CollisionShape3D
	var box := collider.shape as BoxShape3D
	if box == null:
		return false
	var size := box.size
	var bounds := ((pose * collider.transform) * AABB(-0.5 * size, size)).grow(PROJECTION_COLLISION_MARGIN)
	# The verified Lab list starts with the floor. Unknown layouts
	# already fell back to native collision queries above.
	for i in range(int(walls_only), _anchor_terrain_bounds.size()):
		if bounds.intersects(_anchor_terrain_bounds[i]):
			return false
	return true

func _recover_baby_blast_limbs() -> void:
	# A fast limb can cross a raised edge before the first manifold or
	# while another corner already touches it. Keep the planted torso still.
	if not is_instance_valid(_flat_floor) or _flat_floor.disabled:
		return
	var box := _flat_floor.shape as BoxShape3D
	if box == null:
		return
	var floor_y := _flat_floor.global_position.y + box.size.y * 0.5
	for joint in _source_anchor_projections:
		if joint.name != "Leg.L" and joint.name != "Leg.R" and joint.name != "Arm.L" and joint.name != "Arm.R":
			continue
		var state := PhysicsServer3D.body_get_direct_state(joint.rid)
		if state == null or state.linear_velocity.length_squared() < TERRAIN_MIN_FALL_SPEED ** 2:
			continue
		var pose := state.transform
		if _part_clear_of_terrain(joint.body, pose, true):
			continue
		var points := _terrain_contact_points(joint.body, state, Vector3.ZERO)
		if points.is_empty():
			continue
		var pivot := pose * joint.child_frame.origin
		var leg := joint.name == "Leg.L" or joint.name == "Leg.R"
		var depth := joint.half_size.x
		var closing_speed := 0.0
		var turn_limit := BABY_BLAST_MAX_LIMB_TURN
		var normal := Vector3.ZERO
		for i in range(0, points.size(), 2):
			var surface := points[i + 1]
			var offset := surface - points[i]
			if surface.y <= floor_y + PROJECTION_COLLISION_MARGIN or offset.length_squared() <= depth * depth:
				continue
			var n := offset.normalized()
			# A swinging foot can cross the top while its centre is clear.
			# Only pivot from a free hip. Keep the centre test for a pinned
			# joint, vertical faces and arms so the torso cannot lever up.
			var free_foot := leg and n.y > MAX_WALL_NORMAL_Y and n.dot(pivot - surface) > joint.half_size.x
			var speed := -n.dot(state.linear_velocity)
			if free_foot:
				speed -= n.dot(state.angular_velocity.cross(points[i] - pose.origin))
			elif n.dot(pose.origin - surface) > PROJECTION_COLLISION_MARGIN:
				continue
			if speed <= TERRAIN_MIN_FALL_SPEED:
				continue
			depth = offset.length()
			normal = n
			closing_speed = speed
			turn_limit = BABY_BLAST_MAX_FOOT_TURN if free_foot else BABY_BLAST_MAX_LIMB_TURN
		if normal != Vector3.ZERO:
			points = _try_baby_limb_turn(joint, state, pivot, normal, depth, closing_speed, turn_limit, points)
		if leg:
			_recover_deep_leg(joint, state, pivot, points, floor_y)

func _try_baby_limb_turn(joint: PhysicalPart, state: PhysicsDirectBodyState3D,
		pivot: Vector3, normal: Vector3, depth: float, closing_speed: float,
		turn_limit: float, points: Array[Vector3]) -> Array[Vector3]:
	var pose := state.transform
	# Pivot the rigid block at its original joint. Limit travel at the
	# tip (twice the lever) and reject turns that worsen the overlap.
	var lever := pose.origin - pivot
	var axis := lever.cross(normal)
	if axis.length_squared() < joint.half_size.x * joint.half_size.x:
		return points
	var travel := minf(depth - TERRAIN_RESIDUAL_OVERLAP, closing_speed * state.step)
	var turn := Basis(axis.normalized(), minf(turn_limit, travel / (2.0 * axis.length())))
	var attempt := Transform3D(turn * pose.basis, pivot + turn * lever)
	var candidate := _terrain_contacts_at(joint.body, state.get_space_state(), attempt)
	if _deepest_contact(candidate) < depth - PROJECTION_COLLISION_MARGIN:
		state.transform = attempt
		return candidate
	return points

func _recover_deep_leg(joint: PhysicalPart, state: PhysicsDirectBodyState3D, pivot: Vector3, points: Array[Vector3], floor_y: float) -> void:
	# Resolve only the deep overlap left by the regular pivot. Close existing
	# hip separation along the contact normal without pushing the chest.
	var depth := TERRAIN_DEEP_RESIDUAL
	var normal := Vector3.ZERO
	var point := Vector3.ZERO
	for i in range(0, points.size(), 2):
		var offset := points[i + 1] - points[i]
		if points[i + 1].y > floor_y + PROJECTION_COLLISION_MARGIN and offset.length_squared() > depth * depth:
			normal = offset.normalized()
			depth = offset.length()
			point = points[i]
	if normal == Vector3.ZERO:
		return
	var chest := PhysicsServer3D.body_get_direct_state(bodies.Chest.get_rid())
	if chest == null:
		return
	var gap := (chest.transform * joint.parent_frame).origin - pivot
	var distance := minf(gap.dot(normal), TERRAIN_RESIDUAL_OVERLAP)
	if distance > PROJECTION_COLLISION_MARGIN:
		var pose := state.transform.translated(normal * distance)
		var residual := _deepest_contact(_terrain_contacts_at(joint.body, state.get_space_state(), pose))
		if residual < depth - PROJECTION_COLLISION_MARGIN:
			state.transform = pose
			if residual <= TERRAIN_DEEP_RESIDUAL:
				return
			depth = residual
			pivot += normal * distance
			point += normal * distance
	# The toe can still be moving into stone while the centre moves away.
	var speed := -normal.dot(state.linear_velocity + state.angular_velocity.cross(point - state.transform.origin))
	if speed > TERRAIN_MIN_FALL_SPEED:
		_try_baby_limb_turn(joint, state, pivot, normal, depth, speed, BABY_BLAST_MAX_LIMB_TURN * 0.5, points)

func _recover_blast_head_contact() -> void:
	var head: PhysicalBone3D = bodies.Head
	var state := PhysicsServer3D.body_get_direct_state(head.get_rid())
	if state == null or _part_clear_of_terrain(head, state.transform, true):
		return
	# A blast can drive the rotating head into stone before the first
	# manifold, even on ascent. Leave shallow contact for the native solver.
	var points := _terrain_contact_points(head, state, Vector3.ZERO)
	var deepest := 0.035
	var correction := Vector3.ZERO
	for i in range(0, points.size(), 2):
		var offset := points[i + 1] - points[i]
		var depth := offset.length()
		# A rotating box hitting a top edge reports an oblique normal.
		# Accept predominantly lateral contacts, but cap upward correction
		# so the edge cannot launch the body a second time.
		if depth <= deepest or offset.y * offset.y >= 0.5 * offset.length_squared():
			continue
		deepest = depth
		var normal := offset / depth
		var direction := Vector3(normal.x, clampf(normal.y, -MAX_WALL_NORMAL_Y, MAX_WALL_NORMAL_Y), normal.z).normalized()
		# A fast rocket impact can cross more than the ordinary recovery
		# limit. Only borrow the travel into the wall from this tick.
		var approach := -state.linear_velocity.dot(direction) * state.step
		var separation := (depth - 0.015) / normal.dot(direction)
		correction = direction * minf(separation, maxf(TERRAIN_MAX_RECOVERY_SHIFT, approach))
	if not correction.is_zero_approx():
		_try_terrain_translation(correction, head)

func _recover_leading_head_wall_overlap() -> void:
	var head: PhysicalBone3D = bodies.Head
	var state := PhysicsServer3D.body_get_direct_state(head.get_rid())
	if state == null or state.linear_velocity.y >= 0.0 or state.get_contact_count() > 0:
		return
	var velocity := state.linear_velocity
	var travel := Vector2(velocity.x, velocity.z) * state.step
	if travel.length_squared() <= TERRAIN_DEEP_OVERLAP ** 2:
		return
	if _part_clear_of_terrain(head, state.transform):
		return
	var chest: PhysicalBone3D = bodies.Chest
	var core := PhysicsServer3D.body_get_direct_state(chest.get_rid())
	if core == null or core.get_contact_count() > 0:
		return

	# A fast, rotating head can already overlap the wall before the solver
	# reports contact. Move the rig together and leave the rebound to the solver.
	var points := _terrain_contact_points(head, state, Vector3.ZERO)
	var deepest := TERRAIN_DEEP_RESIDUAL
	var correction := Vector3.ZERO
	for i in range(0, points.size(), 2):
		var offset := points[i + 1] - points[i]
		var depth := offset.length()
		if depth <= deepest or absf(offset.y) >= MAX_WALL_NORMAL_Y * depth:
			continue
		var normal := offset / depth
		var closing_speed := -velocity.dot(normal)
		if closing_speed <= 0.0 or (state.transform.origin - core.transform.origin).dot(normal) >= 0.0:
			continue
		deepest = depth
		var recovery := minf(depth - TERRAIN_RESIDUAL_OVERLAP, closing_speed * state.step * 0.5)
		correction = normal * minf(recovery, TERRAIN_MAX_RECOVERY_SHIFT)
	if not correction.is_zero_approx():
		_try_terrain_translation(correction, head)

func _slide_wall_shoulder_anchors() -> void:
	var chest: PhysicalBone3D = bodies.Chest
	var core := PhysicsServer3D.body_get_direct_state(chest.get_rid())
	if core == null:
		return
	# A clean launch can still hit the corner on the first few physics ticks.
	# Correct only large gaps and keep the translation parallel to the wall.
	var initial_collision := _wall_handoff_frame < 0
	var min_gap := FIRST_WALL_SHOULDER_SLIDE_MIN_GAP if initial_collision else WALL_SLIDE_MIN_GAP
	var max_normal_fraction := 0.5 if initial_collision else 0.2
	for name in ["Arm.L", "Arm.R"]:
		var limb: PhysicalBone3D = bodies[name]
		var state := PhysicsServer3D.body_get_direct_state(limb.get_rid())
		if state == null:
			continue
		var spec: Dictionary = source_joints[name]
		var gap: Vector3 = (core.transform * spec.parent_frame).origin - (state.transform * spec.child_frame).origin
		var distance := gap.length()
		# Start the existing wall slide sooner when the launch keeps loading the trapped arm.
		var early_inward_contact := initial_collision and _limit_first_contact_stretch and reconcile_attack_shoulders \
			and not sweep_baby_attack_handoff and not use_tuned_wall_sweep \
			and distance > 2.5 * SOURCE_ANCHOR_TOLERANCE and distance <= min_gap
		var slide_limit := WALL_SLIDE_MAX
		if early_inward_contact and distance <= 3.0 * SOURCE_ANCHOR_TOLERANCE:
			# Forecast where the anchors are moving before the next contact solve.
			# Use a smaller slide before the current gap reaches the usual threshold.
			slide_limit *= 0.5
			var core_lever: Vector3 = core.transform.basis * spec.parent_frame.origin - core.center_of_mass
			var limb_lever: Vector3 = state.transform.basis * spec.child_frame.origin - state.center_of_mass
			var core_velocity := core.linear_velocity + core.angular_velocity.cross(core_lever)
			var limb_velocity := state.linear_velocity + state.angular_velocity.cross(limb_lever)
			var closing_gap := gap + (core_velocity - limb_velocity) * state.step
			early_inward_contact = closing_gap.length_squared() > (3.0 * SOURCE_ANCHOR_TOLERANCE) ** 2
		if distance <= min_gap and not early_inward_contact:
			continue
		if not early_inward_contact and initial_collision and not use_tuned_wall_sweep and _restore_arm_across_wall(limb, state, core, gap):
			continue
		var contacts := state.get_contact_count()
		var free_torso := core.get_contact_count() == 0
		if (initial_collision and free_torso and contacts >= 2
				and absf(gap.y) >= FIRST_WALL_SHOULDER_SLIDE_MIN_GAP
				and _slide_at_wall_intersection(limb, state, gap.y)):
			continue
		# The shoulder can lose its solver contact while the wall still
		# blocks the motion to its anchor. Use the swept contact in that tick.
		var swept := contacts == 0
		if swept and (not initial_collision or not free_torso
				or not _test_projection_motion(limb, state.transform, gap)
				or _projection_hit.get_collision_count() == 0):
			continue
		for i in maxi(contacts, 1):
			var wall := (_projection_hit.get_collider() if swept else state.get_contact_collider_object(i)) as PhysicsBody3D
			var normal := _projection_hit.get_collision_normal() if swept else state.get_contact_local_normal(i)
			if not _is_fixed_wall(wall) or absf(normal.y) >= MAX_WALL_NORMAL_Y:
				continue
			if early_inward_contact and (swept or not free_torso or state.linear_velocity.dot(normal) >= 0.0 \
					or _shoulder_wall_penetration(limb, state) <= TERRAIN_DEEP_OVERLAP):
				continue
			var normal_gap := gap.dot(normal)
			if swept and not use_tuned_wall_sweep and normal_gap > 0.0 \
					and _projection_hit.get_collision_safe_fraction() == 0.0:
				# A shallow starting overlap can stop a forward cast even
				# when the correction points away from the wall.
				var pose := state.transform
				var recovery := gap * (1.0 - SOURCE_ANCHOR_TOLERANCE / distance)
				_project_contacting_anchor(limb, state, recovery, true)
				if state.transform != pose:
					break
			# An arm rebounding from the wall can also close a tangential
			# gap while the torso is free. Leave wall-normal motion to physics.
			var rebounding := normal_gap < 0.0 and free_torso \
				and state.linear_velocity.dot(normal) > 0.0
			var normal_fraction := REBOUND_SLIDE_MAX_NORMAL_FRACTION if rebounding or swept else max_normal_fraction
			if absf(normal_gap) > distance * normal_fraction:
				continue
			var wall_rid := wall.get_rid()
			if not _is_single_box(wall_rid):
				continue
			# Sweep against the other geometry, then verify that sliding along
			# the contact face does not deepen the starting overlap.
			_slide_along_wall(limb, state, gap, normal, wall_rid, slide_limit)
			break


func _restore_arm_across_wall(limb: PhysicalBone3D, state: PhysicsDirectBodyState3D,
		core: PhysicsDirectBodyState3D, gap: Vector3) -> bool:
	var arm := state.transform.origin
	var chest := core.transform.origin
	for index in state.get_contact_count():
		var normal := state.get_contact_local_normal(index)
		if absf(normal.y) > PROJECTION_COLLISION_MARGIN:
			continue
		var contact := state.get_contact_collider_position(index)
		if normal.dot(arm - contact) <= PROJECTION_COLLISION_MARGIN or normal.dot(chest - contact) >= 0.0:
			continue
		var wall := state.get_contact_collider(index)
		if not _is_fixed_wall(state.get_contact_collider_object(index)) or not _is_single_box(wall):
			continue
		# Require the same box to block the route from the torso and report
		# opposing faces. An ordinary near-side rebound leaves the arm alone.
		_handoff_ray.collision_mask = limb.collision_mask
		_handoff_ray.from = Vector3(chest.x, arm.y, chest.z)
		_handoff_ray.to = arm
		var hit := state.get_space_state().intersect_ray(_handoff_ray)
		if hit.is_empty() or hit.rid != wall or normal.dot(hit.normal) > -0.99:
			continue
		var near_normal: Vector3 = hit.normal
		var entry: Vector3 = hit.position
		var retreat := near_normal * (near_normal.dot(entry - arm) + 2.0 * PROJECTION_COLLISION_MARGIN)
		if (gap - retreat).length_squared() >= gap.length_squared() \
				or _test_projection_motion(limb, state.transform, retreat, wall):
			continue
		state.transform = state.transform.translated(retreat)
		state.linear_velocity -= near_normal * minf(state.linear_velocity.dot(near_normal), 0.0)
		return true
	return false

func _recover_rebounding_wall_legs() -> void:
	# At extreme launch, a wall can hold a leg down while the torso rebounds.
	# Sweep the leg back toward its joint without changing the rebound velocity.
	var floor_body := _flat_floor.get_parent() as StaticBody3D
	var floor_box := _flat_floor.shape as BoxShape3D
	if floor_body == null or floor_box == null or not _flat_floor.global_basis.y.is_equal_approx(Vector3.UP):
		return
	var floor := floor_body.get_rid()
	var floor_y := _flat_floor.global_position.y + floor_box.size.y * 0.5
	var core := PhysicsServer3D.body_get_direct_state(bodies.Chest.get_rid())
	if core == null:
		return
	for joint in _source_anchor_projections:
		if joint.name != "Leg.L" and joint.name != "Leg.R":
			continue
		var state := PhysicsServer3D.body_get_direct_state(joint.rid)
		if state == null or not _has_fixed_wall_contact(state):
			continue
		var gap := (core.transform * joint.parent_frame).origin - (state.transform * joint.child_frame).origin
		var distance := gap.length()
		if distance <= TUNED_LIMB_RECOVERY_GAP or gap.y <= SOURCE_ANCHOR_TOLERANCE:
			continue
		var advance := (core.linear_velocity - state.linear_velocity).dot(gap / distance) * state.step
		if advance <= SOURCE_ANCHOR_TOLERANCE:
			continue
		var motion := gap * (minf(advance, distance - SOURCE_ANCHOR_TOLERANCE) / distance)
		_slide_floor_wall_part(joint.body, state, joint.half_size, motion, floor_y, floor)


func _slide_rebounding_legs() -> void:
	var torso: PhysicalBone3D = bodies.Chest
	var core := PhysicsServer3D.body_get_direct_state(torso.get_rid())
	if core == null or core.get_contact_count() != 0 or core.linear_velocity.y >= 0.0:
		return
	# A falling leg can rebound before the rest of the body reaches the
	# wall. Close the large tangential gap without altering its rebound.
	for name in ["Leg.L", "Leg.R"]:
		var limb: PhysicalBone3D = bodies[name]
		var state := PhysicsServer3D.body_get_direct_state(limb.get_rid())
		if state == null or state.get_contact_count() == 0 or state.linear_velocity.y >= 0.0:
			continue
		var spec: Dictionary = source_joints[name]
		var gap: Vector3 = (core.transform * spec.parent_frame).origin - (state.transform * spec.child_frame).origin
		var distance := gap.length()
		if distance <= WALL_SLIDE_MIN_GAP:
			continue
		for i in state.get_contact_count():
			var wall := state.get_contact_collider_object(i) as PhysicsBody3D
			var normal := state.get_contact_local_normal(i)
			if not _is_fixed_wall(wall) or absf(normal.y) >= MAX_WALL_NORMAL_Y or state.linear_velocity.dot(normal) <= 0.0:
				continue
			var normal_gap := gap.dot(normal)
			if normal_gap >= 0.0 or -normal_gap > distance * REBOUND_SLIDE_MAX_NORMAL_FRACTION:
				continue
			var wall_rid := wall.get_rid()
			if _is_single_box(wall_rid) and _slide_along_wall(limb, state, gap, normal, wall_rid):
				break

func _slide_along_wall(limb: PhysicalBone3D, state: PhysicsDirectBodyState3D,
		gap: Vector3, normal: Vector3, wall: RID, limit := WALL_SLIDE_MAX) -> bool:
	var motion := gap.slide(normal).limit_length(limit)
	if _test_projection_motion(limb, state.transform, motion, wall):
		return false
	var start := _deepest_contact(_terrain_contact_points(limb, state, Vector3.ZERO))
	var end := _deepest_contact(_terrain_contact_points(limb, state, motion))
	var mid := _deepest_contact(_terrain_contact_points(limb, state, motion * 0.5))
	if maxf(mid, end) > maxf(start, PROJECTION_COLLISION_MARGIN) + PROJECTION_COLLISION_MARGIN:
		return false
	state.transform = state.transform.translated(motion)
	return true

func _slide_at_wall_intersection(limb: PhysicalBone3D, state: PhysicsDirectBodyState3D, vertical_gap: float) -> bool:
	var walls: Array[RID] = []
	var first_normal := Vector3.ZERO
	for i in state.get_contact_count():
		var wall := state.get_contact_collider_object(i) as PhysicsBody3D
		var normal := state.get_contact_local_normal(i)
		if not _is_fixed_wall(wall) or absf(normal.y) > 0.001:
			return false
		var rid := wall.get_rid()
		if rid in walls:
			if walls.size() == 1 and normal.dot(first_normal) < 0.99:
				return false
			continue
		if walls.size() == 2 or not _is_single_box(rid):
			return false
		if walls.is_empty():
			first_normal = normal
		elif absf(normal.dot(first_normal)) > 0.1:
			return false
		walls.append(rid)
	if walls.size() != 2:
		return false
	# The vertical direction is tangent to both faces. Sweep it against
	# other geometry, then check overlap with the contacted walls as well.
	var motion := Vector3.UP * clampf(vertical_gap, -WALL_SLIDE_MAX, WALL_SLIDE_MAX)
	var sweep := PhysicsTestMotionParameters3D.new()
	sweep.from = state.transform
	sweep.motion = motion
	sweep.margin = PROJECTION_COLLISION_MARGIN
	sweep.recovery_as_collision = true
	sweep.exclude_bodies = walls
	if PhysicsServer3D.body_test_motion(limb.get_rid(), sweep):
		return false
	var start := _deepest_contact(_terrain_contact_points(limb, state, Vector3.ZERO))
	var mid := _deepest_contact(_terrain_contact_points(limb, state, motion * 0.5))
	var end := _deepest_contact(_terrain_contact_points(limb, state, motion))
	if maxf(mid, end) > maxf(start, PROJECTION_COLLISION_MARGIN) + PROJECTION_COLLISION_MARGIN:
		return false
	state.transform = state.transform.translated(motion)
	return true

func _is_single_box(body: RID) -> bool:
	return PhysicsServer3D.body_get_shape_count(body) == 1 \
		and PhysicsServer3D.shape_get_type(PhysicsServer3D.body_get_shape(body, 0)) == PhysicsServer3D.SHAPE_BOX

func _wall_chest_shift_preserves_joints(gaps: Array[Vector3], largest_gap: float, motion: Vector3) -> bool:
	for gap: Vector3 in gaps:
		if (gap + motion).length() > largest_gap:
			return false
	return true

func _shared_wall_contact(chest: PhysicsDirectBodyState3D, head: PhysicsDirectBodyState3D,
		motion: Vector3) -> RID:
	if motion.is_zero_approx():
		return RID()
	var away := motion.normalized()
	var wall := chest.get_contact_collider(0)
	if not wall.is_valid() or PhysicsServer3D.body_get_shape_count(wall) != 1:
		return RID()
	if PhysicsServer3D.shape_get_type(PhysicsServer3D.body_get_shape(wall, 0)) != PhysicsServer3D.SHAPE_BOX:
		return RID()
	for index in chest.get_contact_count():
		if chest.get_contact_collider(index) != wall or chest.get_contact_local_normal(index).dot(away) < 0.95:
			return RID()
	for index in head.get_contact_count():
		if head.get_contact_collider(index) == wall and head.get_contact_local_normal(index).dot(away) >= 0.95:
			return wall
	return RID()

func _reduce_chest_wall_overlap(chest: PhysicalBone3D, state: PhysicsDirectBodyState3D,
		motion: Vector3, wall: RID) -> bool:
	# Both boxes hit the same face. The chest can retreat even if 3 cm
	# is insufficient to clear its starting overlap in one physics tick.
	var start := state.transform
	if _test_projection_motion(chest, start, motion, wall):
		return false
	var depth := _deepest_contact(_terrain_contact_points(chest, state, Vector3.ZERO))
	var halfway := _deepest_contact(_terrain_contact_points(chest, state, motion * 0.5))
	var end := _deepest_contact(_terrain_contact_points(chest, state, motion))
	var distance := motion.length()
	if depth <= PROJECTION_COLLISION_MARGIN or halfway >= depth or end >= halfway \
			or end > maxf(depth - distance, 0.0) + 2.0 * PROJECTION_COLLISION_MARGIN:
		return false
	state.transform = start.translated(motion)
	return true

func _has_single_wall_face(state: PhysicsDirectBodyState3D, normal: Vector3) -> bool:
	var wall := state.get_contact_collider(0)
	for index in state.get_contact_count():
		if state.get_contact_collider(index) != wall or state.get_contact_local_normal(index).dot(normal) < 0.95:
			return false
	return true

func _wall_anchor_motion(state: PhysicsDirectBodyState3D, gap: Vector3, require_rebound: bool,
		allow_extra_arm_shift := false) -> Vector3:
	for index in state.get_contact_count():
		var normal := state.get_contact_local_normal(index)
		if absf(normal.y) >= MAX_WALL_NORMAL_Y or not _is_fixed_wall(state.get_contact_collider_object(index)):
			continue
		var rebounding := state.linear_velocity.dot(normal) > 0.0
		if require_rebound and not rebounding:
			continue
		var blocked_distance := -gap.dot(normal) - SOURCE_ANCHOR_TOLERANCE
		if blocked_distance > 0.0:
			var max_shift := WALL_ARM_REBOUND_MAX_SHIFT if allow_extra_arm_shift and rebounding \
				else WALL_CHEST_MAX_SHIFT
			return normal * minf(blocked_distance, max_shift)
	return Vector3.ZERO

func _recover_floor_blocked_hip() -> void:
	if not _limit_first_contact_stretch or floor_landing_blended or floor_impact_blend > 0.0 \
			or not is_instance_valid(_flat_floor) or _flat_floor.disabled:
		return
	var chest: PhysicalBone3D = bodies.Chest
	var chest_state := PhysicsServer3D.body_get_direct_state(chest.get_rid())
	if chest_state == null or chest_state.get_contact_count() > 0:
		return
	var lift := 0.0
	for name in ["Leg.L", "Leg.R"]:
		var limb: PhysicalBone3D = bodies[name]
		var state := PhysicsServer3D.body_get_direct_state(limb.get_rid())
		if state == null or state.linear_velocity.y >= 0.0:
			continue
		var spec: Dictionary = source_joints[name]
		var gap: Vector3 = (chest_state.transform * spec.parent_frame).origin \
			- (state.transform * spec.child_frame).origin
		if gap.y >= -EARLY_ROLL_ANCHOR_LIMIT or not _is_at_flat_floor(limb, state.transform):
			continue
		lift = maxf(lift, minf(-gap.y - SOURCE_ANCHOR_TOLERANCE, FIRST_FLOOR_CHEST_MAX_SHIFT))
	if lift <= 0.0:
		return

	# The leg cannot move down any farther. Let the free torso close part of
	# the gap only if it reduces the worst error across all five joints.
	var motion := Vector3.UP * lift
	var before := 0.0
	var after := 0.0
	for name: String in source_joint_rids:
		var spec: Dictionary = source_joints[name]
		var limb: PhysicalBone3D = bodies[name]
		var state := PhysicsServer3D.body_get_direct_state(limb.get_rid())
		if state == null or spec.parent != "Chest":
			return
		var gap: Vector3 = (chest_state.transform * spec.parent_frame).origin \
			- (state.transform * spec.child_frame).origin
		before = maxf(before, gap.length_squared())
		after = maxf(after, (gap + motion).length_squared())
	if after < before and not _test_projection_motion(chest, chest_state.transform, motion):
		chest_state.transform = chest_state.transform.translated(motion)

func _is_at_flat_floor(body: PhysicalBone3D, transform: Transform3D) -> bool:
	var floor_box := _flat_floor.shape as BoxShape3D
	var floor_pose := _flat_floor.global_transform
	if floor_box == null or not floor_pose.basis.y.is_equal_approx(Vector3.UP) \
			or not floor_pose.basis.get_scale().is_equal_approx(Vector3.ONE):
		return false
	var collider := body.get_child(0) as CollisionShape3D
	var shape := collider.shape as BoxShape3D
	var pose := floor_pose.affine_inverse() * transform * collider.transform
	var bounds := pose * AABB(-shape.size * 0.5, shape.size)
	var half := floor_box.size * 0.5
	return absf(bounds.position.y - half.y) <= FLOOR_REST_SLOP + PROJECTION_COLLISION_MARGIN \
		and bounds.position.x >= -half.x and bounds.end.x <= half.x \
		and bounds.position.z >= -half.z and bounds.end.z <= half.z

func _set_source_joint_bias(joint: RID, bias: float) -> void:
	if _source_joint_biases.get(joint, _initial_source_joint_bias) == bias:
		return
	super._set_source_joint_bias(joint, bias)
	_source_joint_biases[joint] = bias

func prepare_skin_interpolation(binding: SkinBinding = null) -> void:
	if _skin_interpolation != null or not get_tree().physics_interpolation:
		return
	# Prepare the modifier after the simulator while the zombie is spawning.
	# It stays inactive until the simulator takes ownership of the pose.
	simulator.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	_skin_interpolation = CorpseSkinInterpolation.new()
	_skin_interpolation.active = false
	if binding == null:
		binding = SkinBinding.new()
	if binding.names.is_empty():
		binding.bind(bodies)
	_skin_interpolation.bone_ids = binding.bone_ids
	_skin_interpolation.body_to_bone = binding.body_to_bone
	for name in binding.names:
		_skin_interpolation.bodies.append(bodies[name])
	skeleton.add_child(_skin_interpolation)

func start_skin_interpolation() -> void:
	if not get_tree().physics_interpolation:
		return
	if _skin_interpolation == null:
		prepare_skin_interpolation()
	if _skin_interpolation.active:
		return
	# Reset every physical bone from its new transform in one traversal.
	simulator.reset_physics_interpolation()
	_previous_modifier_mode = skeleton.modifier_callback_mode_process
	skeleton.modifier_callback_mode_process = Skeleton3D.MODIFIER_CALLBACK_MODE_PROCESS_IDLE
	_skin_interpolation.active = true

func stop_skin_interpolation() -> void:
	if _skin_interpolation == null:
		return
	if _skin_interpolation.active:
		_skin_interpolation.active = false
		skeleton.modifier_callback_mode_process = _previous_modifier_mode
	_skin_interpolation.queue_free()
	_skin_interpolation = null

func stop_for_retirement() -> void:
	stop_skin_interpolation()
	set_physics_process(false)
	running = false
	# An inactive simulator stops its bones as non-colliding static bodies.
	simulator.active = false
	simulator.physical_bones_stop_simulation()

func release(visible_world_pose: Array[Transform3D] = []) -> void:
	_restore_stagger_slip_friction()
	stop_skin_interpolation()
	_prepared_source_joints.clear()
	_baby_handoff_wall_entries.clear()
	super.release(visible_world_pose)
	_pose_correction_gate = null
	_source_joint_biases.clear()
	_sample_names.clear()
	_sample_bone_ids.clear()
	_sample_body_offsets.clear()
	_crowd_pose.clear()
	_crowd_prior.clear()
	_pending_poses = 0

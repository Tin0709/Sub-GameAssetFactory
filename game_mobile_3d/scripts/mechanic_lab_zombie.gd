extends CharacterBody3D

signal melee_hit(amount: float)
signal mossy_alert(point: Vector3)
signal living_changed(alive: bool, actor: CharacterBody3D)
signal step_audio(point: Vector3)
signal corpse_impact(point: Vector3, receiver: CollisionObject3D, impulse: float)
signal idle_audio(point: Vector3)
signal swing_audio(point: Vector3)

enum DeathStrike { GROUND, AIR, SABRE_FINISHER, SABRE_GROUND }
signal melee_audio(point: Vector3, contact: bool)

const Feedback := preload("res://scripts/mechanic_lab_zombie_feedback.gd")
const HealthBars := preload("res://scripts/mechanic_lab_health_bars.gd")
const DamageNumbers := preload("res://scripts/mechanic_lab_damage_numbers.gd")
const Ragdoll := preload("res://scripts/mechanic_lab_ragdoll.gd")
const Gait := preload("res://scripts/mechanic_lab_zombie_gait.gd")
const DeathProfile := preload("res://scenes/dev/zombie_death_physics/death_profile.gd")
const CORPSE_SHADER := preload("res://materials/mechanic_lab_zombie_corpse.gdshader")
const LAB_SKIN_SHADER := preload("res://materials/mechanic_lab_zombie_skin.gdshader")
const LAB_SKIN_FLASH_SHADER := preload("res://materials/mechanic_lab_zombie_skin_flash.gdshader")
const LAB_SKIN_FADE_SHADER := preload("res://materials/mechanic_lab_zombie_skin_fade.gdshader")
const LAB_FLASH_SKIN_META := &"lab_flash_skin"
const LAB_FADE_SKIN_META := &"lab_fade_skin"
const HIT_FLASH_SHADER := preload("res://materials/mechanic_lab_zombie_hit_flash.gdshader")
const IDLE := &"Zombie_Idle"
const ActionsStuff := preload("res://scripts/mechanic_lab_zombie_actions_stuff.gd")
const IDLE_AUDIO_NOTIFY_TIME := 0.066887535
const IDLE_AUDIO_CHANCE := 0.5
const WALK_CLIPS := [&"Zombie_Walk", &"Zombie_Walk_Variant1", &"Zombie_Walk_Variant2"]
const CHASE_SPEED := 3.1
const LAB_ROAM_SPEED := 3.0
const EXPRESSIVE_WALK_REACH := 0.5 * LAB_ROAM_SPEED * Gait.WALK_DURATION * Gait.WALK_SUPPORT
const EXPRESSIVE_RUN_REACH := 0.5 * CHASE_SPEED * Gait.RUN_DURATION * Gait.RUN_SUPPORT
# PlayDebrisEffect notifies store phase in seconds and lateral/forward offsets in metres.
const WALK_STEP_NOTIFIES := {
	&"Zombie_Walk": [Vector3(0.427282363, 0.20, 0.0), Vector3(1.281282187, -0.20, 0.0)],
	&"Zombie_Walk_Variant1": [Vector3(0.427282006, 0.20, 0.0), Vector3(1.281281948, -0.20, 0.0)],
	&"Zombie_Walk_Variant2": [Vector3(0.427282006, 0.20, 0.0), Vector3(1.281281948, -0.20, 0.0)],
	Gait.WALK: [Vector3(Gait.PLANT * Gait.WALK_DURATION, 0.125, EXPRESSIVE_WALK_REACH),
		Vector3((Gait.PLANT + 0.5) * Gait.WALK_DURATION, -0.125, EXPRESSIVE_WALK_REACH)],
	Gait.RUN: [Vector3(Gait.PLANT * Gait.RUN_DURATION, 0.125, EXPRESSIVE_RUN_REACH),
		Vector3((Gait.PLANT + 0.5) * Gait.RUN_DURATION, -0.125, EXPRESSIVE_RUN_REACH)],
	# Source stride touchdown near 0.30 s left and 0.73 s right.
	ActionsStuff.MOVE: [Vector3(0.30, 0.125, 0.24), Vector3(0.73, -0.125, 0.16)],
	ActionsStuff.PURSUIT: [Vector3(0.30, 0.125, 0.24), Vector3(0.73, -0.125, 0.16)],
}
const STEP_MIN_SPEED_SQUARED := 0.15 * 0.15
const SPAWN := &"Zombie_Spawn"
const PREPARED_SPAWN_POSE := &"lab_spawn_pose_prepared"
const ATTACK := &"Zombie_BasicAttack"
const STAGGER := &"Zombie_Staggered"
const LIVING_STATES := {
	ActionsStuff.IDLE: IDLE,
	ActionsStuff.ALERT: IDLE,
	ActionsStuff.ALERT_SETTLED: IDLE,
	ActionsStuff.ALERT_ENTER: IDLE,
	ActionsStuff.ALERT_EXIT: IDLE,
	ActionsStuff.SPAWN: SPAWN,
	ActionsStuff.ATTACK: ATTACK,
	ActionsStuff.STAGGER: STAGGER,
}
const BASE_HEALTH := 8
const TRAINING_HEALTH := 48
const BABY_HEIGHT := 1.125
const BABY_SPEED := 8.5
const BABY_SIGHT_RADIUS_SQUARED := 15.0 * 15.0
const BABY_MELEE_DAMAGE := 5
const BABY_MELEE_REACH := 1.5
const BABY_MELEE_APPROACH := 1.02
const BABY_MAX_POISE := 50.0
const BABY_ATTACK_RATE := 1.1
const BABY_DEATH_LAUNCH_SCALE := 0.85
# Local contact and focus markers derived from the leading hand's swing.
const BABY_ATTACK_CONTACT := 20.0 / 30.0
const BABY_ATTACK_FOCUS_END := 18.0 / 30.0
# First source frames within 5 mm of the floor and the centres of those sole edges.
const BABY_STEP_CONTACTS := [Vector3(2.0 / 30.0, -0.117, 0.116), Vector3(8.0 / 30.0, 0.102, 0.083)]
const BABY_STEP_PHASE_TOLERANCE := 0.000001
const MAX_POISE := 28.0
const POISE_RECOVERY_DELAY := 2.0
const POISE_RECOVERY_PER_SECOND := 20.0
const STAGGER_DURATION := 0.65 # DefaultHostile.GA_BecomeStaggered.
const LIVING_LOOP_BLEND := 0.13
const BLAST_RESTART_TIME := 0.10
const KNOCKBACK_CONTROL_LOCK := 0.4 # DT_MeleePropertyDefinition: Sabre and Sword.
const KNOCKBACK_DECELERATION := 10.0
const DEFAULT_DEATH_IMPULSE := Vector2(285.0, 190.0)
# DT_MobDefinition.DefaultHostile -> GA_Ragdoll (HandleFinalDeath).
# Zombie inherits this row through MeleeAttackMob. The runtime solver formula
# is unavailable; Godot's speed, spin, and tier response are local calibration.
const DEATH_SOURCE_SPEED := 800.0
const DEATH_LAUNCH_ANGLE := 30.0
const DEATH_SOURCE_ANGULAR_SCALE := 40.0
const DEATH_TWIRL_CHANCE := 0.33
const DEATH_STRENGTH_THRESHOLDS := [400.0, 750.0, 1200.0]
const DEATH_ADDITIONAL_MULTIPLIERS := [0.5, 1.0, 1.5]
const DEATH_SPEED_TO_LAB := 0.0088
const DEATH_TIER_INFLUENCE := 0.75
const DEATH_ANGULAR_TO_LAB := 0.18
const DEATH_AIR_ATTACK_ANGULAR_TO_LAB := 0.14
const DEATH_FINISHER_ROLL_SPEED := 1.0
const ZOMBIE_GRAVITY := 50.0 # MD2 Overworld's default, converted from cm/sÃƒÆ’Ã¢â‚¬Å¡Ãƒâ€šÃ‚Â².
const SABRE_FINISHER_GRAVITY_HOLD := 0.30
const SABRE_GROUND_FLOOR_LIMB_SHARE := 0.35
const SABRE_FINISHER_FLOOR_LIMB_SHARE := 0.62
# MD2 DefaultPhysicalMaterial, shared by all six authored bodies.
const DEATH_SOURCE_FRICTION := 0.70
const DEATH_SOURCE_RESTITUTION := 0.30
const SOURCE_MASS_EXPONENT := 0.75
const SOURCE_RIG_LAB_MASS := 60.0
const DEATH_LANDING_BLEND_TIME := 0.20
const DEATH_AIR_LINEAR_DAMP := 0.01 # SK_Zombie_PhysicsAsset body defaults.
const DEATH_FLOOR_CONTACT_MARGIN := 0.02
const DEATH_LIMB_SUPPORT_DURATION := 0.10
const DEATH_LIMB_SUPPORT_MAX_SPEED := 2.0
const BABY_BLAST_ROLL_MAX_SPEED := 4.0
const BABY_BLAST_ROLL_LEVER := 0.165 # Effective lever in metres at the edge of the head.
const BABY_BLAST_ROLL_END_Y := 0.30
const DEATH_LANDING_LINEAR_DAMP := 3.0
const DEATH_LANDING_ANGULAR_DAMP := 4.0
const DEATH_SUPPORTED_ANGULAR_DAMP := 12.0
const SABRE_LATE_ROLL_ANGULAR_DAMP := 6.0
const SABRE_GROUNDED_SLIDE_DRAG := 4.0
const SABRE_WALL_SLIDE_DRAG := 26.0
const SABRE_WALL_SLIDE_MIN_SPEED := 0.5
const SABRE_ROLL_BLEND_END := 0.35
const SABRE_LOW_ROLL_MAX_AXIS_Y := 0.45
const SABRE_BRACE_MIN_AGE := 0.82
const WALL_BRACE_MIN_AGE := 1.5
const SABRE_CORNER_LANDING_MAX_SPEED := 0.60
const SABRE_BRACE_GRAVITY_SHARE := 0.65
const SABRE_BRACE_LIMB_SPEED_SHARE := 0.60
const SABRE_SUSPENDED_DESCENT_MIN_AGE := 0.88
const SABRE_SUSPENDED_DESCENT_MAX_SPEED := 1.50
const SABRE_SUSPENDED_DESCENT_MIN_FALL_SPEED := 0.08
const SABRE_SUSPENDED_DESCENT_GRAVITY_SHARE := 0.33
const SABRE_BRACE_BLEND_TIME := 0.10
const STAGGER_WALL_GRAVITY_MIN_AGE := 0.62
const STAGGER_WALL_GRAVITY_BLEND_SHARE := 0.75
const SABRE_ROLL_RESPONSE_TIME := 0.10
const DEATH_LANDING_ANGULAR_SPEED_LIMIT := 16.0
const HEIGHT := 1.95
const ADULT_RADIUS := 0.43
# SW.Mob.Zombie specializes the hostile mob's AI attributes, with a 360ÃƒÆ’Ã¢â‚¬Å¡Ãƒâ€šÃ‚Â°
# cone. The controller's generic engine sight defaults are broader.
const LAB_SIGHT_RADIUS_SQUARED := 10.0 * 10.0
const LAB_ELEVATED_SIGHT_HEIGHT_RATIO := 0.82
const LAB_LEDGE_HEIGHT := 2.0
const LAB_FLOOR_SLOP := 0.002
const LAB_SIGHT_DELAY := 0.4
const LAB_SIGHT_LOSS_DELAY := 2.0
const LAB_CROWD_SIGHT_HZ := 15.0
const LAB_BACKGROUND_DISTANCE_SQUARED := 18.0 * 18.0
const LAB_BACKGROUND_AI_HZ := 8.0
const LAB_BACKGROUND_POSE_HZ := 15.0
const LAB_OFFSCREEN_PURSUIT_DISTANCE_SQUARED := 6.0 * 6.0
const LAB_POSE_FRUSTUM_MARGIN := 2.5
const LAB_LAST_SEEN_STOP_DISTANCE := 0.10
const LAB_SIGHTING_PROBE_DISTANCE := 1.25
const LAB_ROAM_RADIUS := 10.0
const LAB_ROAM_DELAY := 1.0
const LAB_WAYPOINT_ARRIVAL := 0.10
const LAB_RETREAT_TURN_ARRIVAL := 0.025
const LAB_WAYPOINT_ROUNDING := 0.00001
const LAB_WALL_STALL_TIME := 0.25
const LAB_WALL_RECHECK_INTERVAL := 0.15
const MIN_WALL_PROGRESS_SPEED := LAB_ROAM_SPEED * 0.10
const LAB_ROAM_ATTEMPTS := 4
const LAB_DETOUR_LENGTH := 3.0
const LAB_DETOUR_MIN_LENGTH := 0.6
const LAB_DETOUR_TIMEOUT := 1.4
const LAB_DETOUR_WALL_CLEARANCE := 0.035
const LAB_WALL_EXIT_PROBE_DISTANCE := 1.0
const LAB_BLOCKED_WALL_EXIT_COST := 1.2
const LAB_PEER_RETREAT_LENGTH := 1.05
const CROWD_RETRY_MIN_ZOMBIES := 32
const BLOCKED_CHASE_RETRY_HZ := 30.0
const PACKED_WALK_RETRY_HZ := 15.0
const BLOCKED_WALK_MAX_SPEED_SQUARED := 0.01
const STALLED_GAIT_IDLE_DELAY := 0.22
const BLOCKED_GAIT_IDLE_DELAY := 0.12
const DEFERRED_GAIT_IDLE_DELAY := 0.075
const PACKED_GAIT_ALERT_DISTANCE_SQUARED := 6.0 * 6.0
const STALLED_GAIT_TRAVEL_SQUARED := 0.035 * 0.035
const STALLED_GAIT_CLEAR_SPEED_SQUARED := 0.5 * 0.5
const STALLED_GAIT_RELEASE_MIN_PAUSE := 0.10
const STALLED_GAIT_RELEASE_TURN_TIME := 0.06
# One baby walk cycle. Adult MD2 loops last over 1.5 s, well past a brief queue.
const LAB_MD2_STEP_MEMORY := 0.40
const BLOCKER_MOVE_DISTANCE_SQUARED := 0.025 * 0.025
const WALK_DESTINATION_MOVE_DISTANCE_SQUARED := 0.10 * 0.10
const MELEE_RANGE := 1.36
const MELEE_RANGE_TOLERANCE := 0.025
# Zombie overrides damage and attack speed. MeleeAttackMob supplies the range,
# cone and cooldown. The Lab uses AM_Zombie_BasicAttack's section and notify.
const MELEE_DAMAGE := 6
const MELEE_REACH := 2.0
const MELEE_HEIGHT_LIMIT := 2.0
const MELEE_HALF_ANGLE_COS := 0.9659258263 # cos(30 degrees / 2).
const MELEE_COOLDOWN := 0.5
const TELEGRAPH_RATE := 1.5
const TELEGRAPH_END := 15.0 / 30.0
const LAB_ATTACK_HIT_SECTION := 13.0 / 30.0
const LAB_MELEE_MONTAGE_RATE := 1.1
const MELEE_CONTACT_TIME := 17.0 / 30.0
const LEVEL_COLLISION_MASK := 1
const LIVING_ZOMBIE_LAYER := 4
const CORPSE_COLLISION_LAYER := 8
const CORPSE_LIFETIME := 5.0
const CORPSE_DESATURATION_START := 2.3
const LAB_CORPSE_DESATURATION_START := 0.1 # DefaultHostile GA_Dissolve DesaturateDelay.
const LAB_SHORT_CORPSE_LIFETIME := 1.2
const LAB_CORPSE_FADE_SECONDS := 0.18
const MD2_CORPSE_DISSOLVE_SECONDS := 1.0 # DefaultHostile GA_Dissolve DissolveDuration.
const CORPSE_DESATURATION_END := 3.6
const CORPSE_SETTLE_TIME := 0.10
const CORPSE_SETTLE_SPEED := 0.34
const CORPSE_SETTLE_SPIN := 1.6
const CORPSE_SETTLE_MAX_AXIS_Y := 0.32
const CORPSE_UPRIGHT_AXIS_Y := 0.70
const CORPSE_WALL_REST_TIME := 0.50
const CORPSE_TERRAIN_REST_TIME := 1.0
const CORPSE_TERRAIN_SUPPORT_MARGIN := 0.012
# Compare pose drift over a rest window using MD2's default material sleep speeds.
const CORPSE_TERRAIN_REST_SHIFT := 0.01 * CORPSE_WALL_REST_TIME
const CORPSE_TERRAIN_REST_TURN := 0.05 * CORPSE_WALL_REST_TIME
# Contact normals can oscillate against a wall even after visible motion stops.
const CORPSE_FLAT_WALL_REST_SHIFT := 0.015
const CORPSE_FLAT_WALL_REST_TURN := 0.05
const HIT_FLASH_DURATION := 0.083
const HIT_FLASH_FADE_FRACTION := 0.65
const SURVIVING_DIRECT_FLASH_FADE_FRACTION := 0.94

# Fit the existing seven-body solver to the verified SK_Zombie bind mesh.
const RAGDOLL_BONES := {
	"Hips": "J_Hip", "Chest": "J_Shoulders", "Head": "J_Head",
	"Arm.L": "J_L_Arm", "Arm.R": "J_R_Arm", "Leg.L": "J_L_Leg", "Leg.R": "J_R_Leg",
}
const RAGDOLL_PARTS := [
	["Hips", Vector3(0, 0.79, 0), Vector3(0.41, 0.16, 0.21), 8.0, 0.0, 0.0],
	["Chest", Vector3(0, 1.125, 0), Vector3(0.48, 0.71, 0.23), 22.0, 12.0, 8.0],
	["Head", Vector3(0, 1.742, 0), Vector3(0.48, 0.48, 0.48), 8.0, 22.0, 15.0],
	["Arm.L", Vector3(0.375, 1.117, 0), Vector3(0.23, 0.71, 0.23), 4.0, 48.0, 18.0],
	["Arm.R", Vector3(-0.375, 1.117, 0), Vector3(0.23, 0.71, 0.23), 4.0, 48.0, 18.0],
	["Leg.L", Vector3(0.125, 0.375, 0), Vector3(0.23, 0.71, 0.23), 7.0, 33.0, 14.0],
	["Leg.R", Vector3(-0.125, 0.375, 0), Vector3(0.23, 0.71, 0.23), 7.0, 33.0, 14.0],
]

var target: CharacterBody3D
var animation: AnimationPlayer
var ragdoll: Ragdoll
var _corpse_bones: Array
var max_health := TRAINING_HEALTH
var health := TRAINING_HEALTH:
	set(value):
		var was_alive := health > 0
		health = value
		var alive := health > 0
		if alive != was_alive:
			living_changed.emit(alive, self)
var is_baby := false
var is_mossy := false
var expressive_gait := false
var actions_stuff_animation := false
var actions_stuff_landing: ActionsStuff.LandingPose
var _actions_landing_time := -1.0
var _body_height := HEIGHT
var _chase_speed := CHASE_SPEED
var _roam_speed := LAB_ROAM_SPEED
var _sight_radius_squared := LAB_SIGHT_RADIUS_SQUARED
var _sight_delay := LAB_SIGHT_DELAY
var _melee_approach := MELEE_RANGE
var _melee_reach := MELEE_REACH
var _melee_damage := float(MELEE_DAMAGE)
var _max_poise := MAX_POISE
var _knockback_resistance := 1.0
var _attack_contact := MELEE_CONTACT_TIME
var _attack_focus_end := LAB_ATTACK_HIT_SECTION
var _telegraph_rate := TELEGRAPH_RATE
var ragdoll_launch_multiplier := 1.0
var death_motion := Vector2.ONE
var ragdoll_gravity_multiplier := 1.0
var _death_reference_mass := 0.0
var _death_damping_multiplier := 1.0
var _corpse_fade_duration := MD2_CORPSE_DISSOLVE_SECONDS
var corpse_lifetime := CORPSE_LIFETIME:
	set(seconds):
		corpse_lifetime = seconds
		# Blend the short mobile fade into the reference window from 4s to 5s.
		var weight := clampf(inverse_lerp(LAB_SHORT_CORPSE_LIFETIME, CORPSE_LIFETIME, seconds), 0.0, 1.0)
		_corpse_fade_duration = lerpf(LAB_CORPSE_FADE_SECONDS, MD2_CORPSE_DISSOLVE_SECONDS, weight)
var _feedback: Feedback
var _mesh: MeshInstance3D
var _ledge_shift := Vector2.ZERO
var _previous_peer_shift := Vector2.ZERO
var _peer_shift := Vector2.ZERO
var _shown_shift := Vector2.ZERO
var _batch_tick := -10
var _batch_frame := -10
var _batch_end := Vector2.ZERO
var _batch_step := Vector2.ZERO
var _batch_shift := Vector2.ZERO
var _walk_clip: StringName
var _knockback := Vector3.ZERO
var _knockback_deceleration := KNOCKBACK_DECELERATION
var _blast_push_tick := -1
var _ordered_push_frame := -1
var _blast_restart_left := 0.0
var _graze_stride := Vector3.ZERO
var _knockback_control_left := 0.0
var _death_direction := Vector3.ZERO
var blast_velocity := Vector2.ZERO
var _blast_slip_left := 0.0
var _blast_inverted_age := 0.0
var _blast_friction := 0.0
var _blast_step_supported := false
var _death_strength := 500.0
var _death_strike := DeathStrike.GROUND
var _death_rng := RandomNumberGenerator.new()
var _poise := MAX_POISE
var _poise_recovery_wait := 0.0
var _attack_cooldown := 0.0
var _windup_target_start := Vector3.ZERO
var _windup_tracking_target := false
var telegraph_serial := 0
var _target_visible := false
var _elevated_sight_only := false
var _hold_ledge_sight := false
var _drop_point := Vector3.INF
var _drop_retry_at := -1
var _drop_retries := 0
var _last_peer_slide_tick := -2
var _peer_slide_seconds := 0.0
var _terrain_slide := false
var _target_aggressive := false
var _sight_state_seconds := 0.0
var _last_seen_position := Vector3.ZERO
var _target_position_tick := -1
var _last_seen_travel := Vector3.ZERO
var _sighting_probe := Vector3.INF
var _sighting_probe_attempted := false
var _chase_detour := Vector3.INF
var _chase_detour_next := Vector3.INF
var _chase_peer_shortcut_distance := 0.0
var _chase_detour_time := 0.0
var _chase_detour_wall_normal := Vector3.ZERO
var _chase_detour_target := Vector3.ZERO
var _peer_flank := false
var _peer_pivot := false
var _wall_recheck_at_time_left := INF
var _partial_detour_origin := Vector3.INF
var _partial_detour_target := Vector3.INF
var _chase_stalled_seconds := 0.0
var _roam_origin := Vector3.ZERO
var _roam_destination := Vector3.INF
var _roam_wait := LAB_ROAM_DELAY
var _roam_blocked_seconds := 0.0
var _roam_rng := RandomNumberGenerator.new()
var _roam_pause_index := 0
var _stationary_gait_phase := -1.0
var _gait_requested := false
var _stalled_gait_seconds := 0.0
var _stalled_gait_anchor := Vector2.INF
var _standing_while_blocked := false
var _blocked_stride_clip := &""
var _blocked_stride_phase := 0.0
var _blocked_stride_tick := 0
var _first_blocked_alert_tick := -1
var _release_stride_left := 0.0
var _background_outside_view := false
var _background_pose_seconds := 0.0
var _background_sample_seconds := 0.0
var _loop_blend_left := 0.0
var _prior_loop_clip := &""
var _prior_loop_phase := 0.0
var _prior_loop_world := Transform3D.IDENTITY
var _prior_loop_step := 0.0
var _idle_audio_index := 0
var _idle_audio_phase := 0.0
var _idle_audio_period := 0.0
var _crowd_slot := 0
var _blocked_walk := false
var _last_wall_motion := Vector3.ZERO
var _pinch_tick := -2
var _last_wall_motion_tick := -2
var _blocking_zombie_id := 0
var _blocking_collider: WalkCapsule
var _blocking_position := Vector3.ZERO
var _blocking_peer_id := 0
var _blocking_peer_collider: WalkCapsule
var _blocking_peer_position := Vector3.ZERO
var _repeated_blocking_pair := false
var _packed_repeats := 0
var _stationary_single := false
# Extra side contacts are rare. Keep them out of the fast path for a single peer or pair.
var _spare_walk_blockers: Dictionary[int, Vector3] = {}
var _other_walk_blockers: Dictionary[int, Vector3] = {}
# Resolve the extra capsules once per contact set, as with the primary pair.
# Keep only IDs and positions in the history used to compare repeated packs.
var _pack_capsules: Dictionary[int, WalkCapsule] = {}
var _blocked_walk_destination := Vector3.ZERO
var _skipped_blocked_step := false
var _hit_index := 0
var _flash_left := 0.0
var _flash_peak := 1.0
var _flash_pending := false
var _lab_skin: ShaderMaterial
var _lab_flash_skin: ShaderMaterial
var _lab_fade_skin: ShaderMaterial
var _corpse_age := 0.0
var _corpse_fade_active := false
var _corpse_landed := false
var _limb_support_age := 0.0
var _corpse_parked := false
const MOSS_CENTERS := [&"moss_center", &"moss_center_b", &"moss_center_c"]
const MOSS_EXTENTS := [&"moss_half", &"moss_half_b", &"moss_half_c"]
var _moss_planes: PackedVector4Array
var _moss_count := 0
var _moss_rest_head := Vector3.ZERO
var _moss_floor_active := false
var _corpse_impact_count := 0
var _last_corpse_impact := RID()
var _next_corpse_impact_age := 0.10
var _corpse_color_finished := false
var _settled_seconds := 0.0
var _landing_age := INF
var _roll_damping_weight := 0.0
var _late_roll_damping := 0.0
var _wall_brace_age := 0.0
var _wall_descent_weight := 0.0
var _wall_descent_unsupported_age := 0.0
var _wall_gravity := false
var _flat_brace_weight := 0.0
var _had_upper_body_brace := false
var _landing_gravity_sent := NAN
var _landing_linear_damp_sent := NAN
var _wall_landing_age := 0.0
var _wall_landing_chest: Transform3D
var _wall_landing_head: Transform3D
var _terrain_rest_age := 0.0
var _terrain_rest_duration := 0.0
var _terrain_rest_strict := false
var _terrain_rest_poses: Dictionary[String, Transform3D]
var _ragdoll_layout: Dictionary
var _corpse_floor: CollisionShape3D
var lab_sight_probe: RayCast3D
var _actions_has_move := false
var _actions_has_pursuit := false
var _actions_has_fall := false
var _actions_has_idle := false
var _actions_has_alert := false
var _alert_blend_left := INF
var _actions_has_alert_enter := false
var _actions_has_alert_exit := false
static var _flash_material: ShaderMaterial
static var _death_profile: DeathProfile
static var _baby_death_profile: DeathProfile
static var _corpse_base_material: ShaderMaterial
var _live_capsule: CapsuleShape3D
var _live_collision: WalkCapsule
var _idle_floor_query: PhysicsShapeQueryParameters3D
static var _adult_capsule: CapsuleShape3D
static var _baby_capsule: CapsuleShape3D
# These main-thread queries run synchronously and store no results.
static var _sight_ray: PhysicsRayQueryParameters3D
var _lab_path_sweep: PhysicsShapeQueryParameters3D
var _short_leg_peers := PackedInt64Array()
var _path_floor_body := RID()

# Walkers can reuse a contact only while the same live capsule is still
# in place. Keep the authored shape and offset once, not per slide.
class WalkCapsule extends CollisionShape3D:
	var actor: CharacterBody3D
	var original_shape: CapsuleShape3D
	var original_radius: float
	var original_height: float
	var original_pose: Transform3D

	func _init(body: CharacterBody3D, capsule: CapsuleShape3D, height: float) -> void:
		actor = body
		original_shape = capsule
		original_radius = capsule.radius
		original_height = capsule.height
		position.y = height * 0.5
		original_pose = transform
		shape = capsule

	func blocks_at(point: Vector3) -> bool:
		return not disabled and is_inside_tree() and not is_queued_for_deletion() \
			and shape == original_shape and transform == original_pose \
			and original_shape.radius == original_radius and original_shape.height == original_height \
			and is_instance_valid(actor) and get_parent() == actor and not actor.is_queued_for_deletion() \
			and (actor.collision_layer & LIVING_ZOMBIE_LAYER) != 0 \
			and actor.global_position.distance_squared_to(point) <= BLOCKER_MOVE_DISTANCE_SQUARED

static func prepare_lab_skin(model: Node, mesh_name := "SK_Zombie") -> ShaderMaterial:
	var mesh := model.find_child(mesh_name, true, false) as MeshInstance3D
	var skin := mesh.get_active_material(0) as StandardMaterial3D if mesh != null else null
	if skin == null or skin.albedo_texture == null:
		return null
	if RenderingServer.get_current_rendering_method() == &"mobile" and DisplayServer.get_name() != "headless":
		_share_mobile_skin_vertex_format(mesh)
	var material := make_lab_skin(skin.albedo_texture)
	mesh.material_override = material
	return material.get_meta(LAB_FLASH_SKIN_META) if material.has_meta(LAB_FLASH_SKIN_META) else null

static func make_lab_skin(texture: Texture2D, eye_emission := 0.0, mossy := false) -> ShaderMaterial:
	# Pack the same material for the living and ragdoll states.
	var material := _make_lab_skin_material(preload("res://materials/mechanic_lab_mossy.gdshader") if mossy else LAB_SKIN_SHADER, texture, eye_emission)
	var fade := _make_lab_skin_material(preload("res://materials/mechanic_lab_mossy_fade.gdshader") if mossy else LAB_SKIN_FADE_SHADER, texture, eye_emission)
	material.set_meta(LAB_FADE_SKIN_META, fade)
	if RenderingServer.get_current_rendering_method() == &"mobile":
		var flash := _make_lab_skin_material(preload("res://materials/mechanic_lab_mossy_flash.gdshader") if mossy else LAB_SKIN_FLASH_SHADER, texture, eye_emission)
		material.set_meta(LAB_FLASH_SKIN_META, flash)
	return material

static func _make_lab_skin_material(shader: Shader, texture: Texture2D, eye_emission: float) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter(&"living_skin", texture)
	material.set_shader_parameter(&"corpse_skin", texture)
	if eye_emission > 0.0:
		material.set_shader_parameter(&"skin_eye_emission", eye_emission)
	return material

static func _share_mobile_skin_vertex_format(mesh: MeshInstance3D) -> void:
	var source := mesh.mesh as ArrayMesh
	if source == null or source.get_surface_count() != 1 or source.get_blend_shape_count() != 0:
		return
	var format := source.surface_get_format(0)
	if (format & Mesh.ARRAY_FORMAT_CUSTOM0) == 0:
		return
	var surface := RenderingServer.mesh_get_surface(source.get_rid(), 0)
	if surface.is_empty() or not surface.get("lods", []).is_empty():
		return
	# These Lab skin shaders never read CUSTOM0. The two imported rigs pack it
	# differently, which makes Mobile compile separate pipelines for each rig.
	var arrays := source.surface_get_arrays(0)
	arrays[Mesh.ARRAY_CUSTOM0] = null
	var custom_encoding := Mesh.ARRAY_FORMAT_CUSTOM_MASK << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	var compact_format := format & ~(Mesh.ARRAY_FORMAT_CUSTOM0 | custom_encoding)
	var compact := ArrayMesh.new()
	compact.add_surface_from_arrays(source.surface_get_primitive_type(0), arrays, [], {}, compact_format)
	if compact.surface_get_format(0) != compact_format:
		return
	# CUSTOM0 occupies the attribute buffer. Keep the original packed normals
	# and tangents in the separate vertex buffer to avoid quantizing them twice.
	compact.surface_update_vertex_region(0, 0, surface["vertex_data"])
	compact.surface_set_material(0, source.surface_get_material(0))
	compact.surface_set_name(0, source.surface_get_name(0))
	compact.resource_name = source.resource_name
	compact.shadow_mesh = source.shadow_mesh
	compact.custom_aabb = source.custom_aabb
	mesh.mesh = compact

func configure(model: Node, player: CharacterBody3D, effects: Node3D, digits: Array[Texture2D],
		serial: int, ragdoll_layout: Dictionary = {}, corpse_floor: CollisionShape3D = null,
		health_bars: HealthBars = null, damage_numbers: DamageNumbers = null, baby := false,
		sight_percent := 100) -> void:
	is_baby = baby
	set_lab_sight_percent(sight_percent)
	if is_mossy:
		max_health = roundi(max_health * 1.5)
		_melee_damage = MELEE_DAMAGE * 1.25
	if is_baby:
		_body_height = BABY_HEIGHT
		_chase_speed = BABY_SPEED
		_roam_speed = BABY_SPEED
		_sight_delay = 0.0 # DefaultHostile acquisition delay.
		_melee_approach = BABY_MELEE_APPROACH
		_melee_reach = BABY_MELEE_REACH
		_melee_damage = BABY_MELEE_DAMAGE
		_max_poise = BABY_MAX_POISE
		_poise = _max_poise
		_knockback_resistance = 2.0
		_attack_contact = BABY_ATTACK_CONTACT
		_attack_focus_end = BABY_ATTACK_FOCUS_END
		_telegraph_rate = BABY_ATTACK_RATE
	target = player
	_ragdoll_layout = ragdoll_layout
	_corpse_floor = corpse_floor
	_crowd_slot = serial
	_death_rng.seed = hash(Vector2i(serial, 1709))
	_roam_rng.seed = hash(Vector2i(serial, 4021))
	_walk_clip = WALK_CLIPS[0 if is_baby else serial % WALK_CLIPS.size()]
	add_child(model)
	animation = model.get_node("AnimationPlayer")
	animation.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	# Keep gait and air clip checks out of the per-tick path.
	animation.animation_list_changed.connect(_refresh_actions_clips)
	_refresh_actions_clips()
	_mesh = model.find_child("SK_BabyZombie" if is_baby else "SK_Zombie", true, false)
	var skin := _mesh.material_override as ShaderMaterial if _mesh != null else null
	if skin != null and skin.has_meta(LAB_FADE_SKIN_META) and is_instance_valid(_corpse_floor):
		_lab_fade_skin = skin.get_meta(LAB_FADE_SKIN_META) as ShaderMaterial
	if skin != null and skin.has_meta(LAB_FLASH_SKIN_META):
		_lab_skin = skin
		_lab_flash_skin = skin.get_meta(LAB_FLASH_SKIN_META) as ShaderMaterial
	_feedback = Feedback.new()
	_feedback.digits = digits
	_feedback.effects = effects
	_feedback.health_bars = health_bars
	_feedback.damage_numbers = damage_numbers
	_feedback.position.y = _body_height - HEIGHT
	if is_mossy:
		# Clear the leaf tips without changing the capsule or eye height.
		_feedback.position.y += maxf(0.14, _mesh.mesh.get_aabb().end.y - HEIGHT + 0.06)
	add_child(_feedback)
	if is_baby and _baby_capsule == null:
		_baby_capsule = CapsuleShape3D.new()
		_baby_capsule.radius = 0.24
		_baby_capsule.height = BABY_HEIGHT
	elif not is_baby and _adult_capsule == null:
		_adult_capsule = CapsuleShape3D.new()
		_adult_capsule.radius = ADULT_RADIUS
		_adult_capsule.height = HEIGHT
	_live_capsule = _baby_capsule if is_baby else _adult_capsule
	if _lab_path_sweep != null:
		_lab_path_sweep.shape = _live_capsule
	_live_collision = WalkCapsule.new(self, _live_capsule, _body_height)
	add_child(_live_collision)
	collision_layer = LIVING_ZOMBIE_LAYER
	collision_mask = LEVEL_COLLISION_MASK | 2 | LIVING_ZOMBIE_LAYER

func _refresh_actions_clips() -> void:
	_actions_has_move = animation.has_animation(ActionsStuff.MOVE)
	_actions_has_pursuit = animation.has_animation(ActionsStuff.PURSUIT)
	_actions_has_fall = animation.has_animation(ActionsStuff.FALL)
	_actions_has_idle = animation.has_animation(ActionsStuff.IDLE)
	_actions_has_alert = animation.has_animation(ActionsStuff.ALERT)
	_actions_has_alert_enter = animation.has_animation(ActionsStuff.ALERT_ENTER)
	_actions_has_alert_exit = animation.has_animation(ActionsStuff.ALERT_EXIT)

func combat_center() -> Vector3:
	return global_position + Vector3.UP * (_body_height * 0.5)

func contact_capsule_dimensions() -> Vector2:
	return Vector2(_live_capsule.radius, _live_capsule.mid_height * 0.5)

func _ready() -> void:
	set_process(false)
	_roam_origin = global_position
	if is_instance_valid(_corpse_floor) and _roam_origin.distance_squared_to(target.global_position) > _sight_radius_squared:
		_schedule_roam_pause()
	health = max_health
	var spawn_clip := _living_clip(SPAWN)
	animation.play(spawn_clip)
	if spawn_clip != SPAWN or not animation.get_parent().has_meta(PREPARED_SPAWN_POSE):
		animation.advance(0)
	ragdoll = Ragdoll.new()
	ragdoll.wall_handoff_animation = animation
	ragdoll.wall_handoff_idle = IDLE
	add_child(ragdoll)
	var skeleton := find_child("Skeleton3D", true, false) as Skeleton3D
	var source := _ragdoll_layout
	var prepared: PackedScene
	if source.is_empty():
		ragdoll.setup(skeleton, RAGDOLL_PARTS, RAGDOLL_BONES)
	else:
		if is_instance_valid(_corpse_floor):
			prepared = source.get("simulator_template") as PackedScene
		ragdoll.setup(skeleton, source.parts, source.bones, source.offsets, source.joints, prepared)
		if source.has("wall_handoff_idle_pose"):
			ragdoll.wall_handoff_idle_pose = source.wall_handoff_idle_pose
	# Setup fixes the bone order for this rig. Reuse the same view for
	# handoff, impulse accumulation, floor checks and settling.
	_corpse_bones = ragdoll.bodies.values()
	# Each packed layout has identical bone masses. Sum the actual engine
	# values once, in registration order, before per-kill tuning changes them.
	if prepared != null:
		if not source.has("launch_mass"):
			source.launch_mass = _unscaled_launch_mass()
		_death_reference_mass = source.launch_mass
	# Set the initial material on the dormant Lab bones. Keep collision
	# registration at handoff so simultaneous deaths retain their order.
	var prepare_bounce := is_instance_valid(_corpse_floor) and not ragdoll.source_joints.is_empty()
	for body: PhysicalBone3D in _corpse_bones:
		if prepare_bounce:
			body.bounce = DEATH_SOURCE_RESTITUTION
		# Preserve layer registration order. Only the packed rig's mask is already zero.
		body.collision_layer = 0
		if prepared == null:
			body.collision_mask = 0
	if is_instance_valid(_corpse_floor):
		ragdoll.prepare_source_joints()
		ragdoll.prepare_pose_correction()
		ragdoll.prepare_skin_interpolation(source.get("skin_binding") if prepared != null else null)
		# Save six dormant body updates per stride in open crowds only.
		# Changing broad-phase order near walls can alter the landing solve.
		if prepared != null and get_parent().has_living_crowd \
				and get_parent().has_only_lab_floor(_corpse_floor) \
				and ragdoll.simulator.transform == Transform3D.IDENTITY:
			ragdoll.simulator.top_level = true
		if animation.has_animation(ActionsStuff.MOVE):
			animation.animation_started.connect(_invalidate_stationary_gait)
			animation.caches_cleared.connect(_invalidate_stationary_gait)
		if animation.has_animation(IDLE):
			_idle_audio_period = animation.get_animation(IDLE).length
	if _death_profile == null:
		_death_profile = DeathProfile.new()
		_death_profile.angular_impulse = 0.8
		_death_profile.transport_fraction = 0.96
		_death_profile.linear_damping = DEATH_AIR_LINEAR_DAMP
		_death_profile.angular_damping = 0.9
		_death_profile.joint_resistance = 0.45
	# Mobile Lab skins already carry a flash material. Compiling the
	# fallback overlay here stalls the first spawn even though it is unused.
	if _lab_flash_skin == null and _flash_material == null:
		_flash_material = ShaderMaterial.new()
		_flash_material.shader = HIT_FLASH_SHADER

# Asset Dumper swaps Unreal Y/Z and exports centimetres as metres. Validate
# the conversion against both authored anchors in the verified mesh's bind pose.
static func _from_unreal(v: Array) -> Vector3:
	return Vector3(v[0], v[2], v[1])

static func _source_frame(frame: Array) -> Transform3D:
	var primary := _from_unreal(frame[1])
	var secondary := _from_unreal(frame[2])
	return Transform3D(Basis(primary, secondary, primary.cross(secondary)).orthonormalized(),
		_from_unreal(frame[0]) * 0.01)

static func source_ragdoll_layout(skeleton: Skeleton3D, profile: Dictionary) -> Dictionary:
	if skeleton == null or profile.get("schema") != "md2-zombie-physics/1":
		return {}
	var roles := {"J_Spine": "Chest", "J_Neck": "Head", "J_L_Arm": "Arm.L", "J_R_Arm": "Arm.R",
		"J_L_Leg": "Leg.L", "J_R_Leg": "Leg.R"}
	var bones := {}
	var offsets := {}
	var parts := []
	var joints := {}
	var total_mass_weight := 0.0
	for entry: Dictionary in profile.bodies:
		var name: String = roles.get(entry.bone, "")
		if name.is_empty() or skeleton.find_bone(entry.bone) < 0:
			return {}
		var size := _from_unreal(entry.size_cm) * 0.01
		var mass_weight := pow(size.x * size.y * size.z, SOURCE_MASS_EXPONENT)
		total_mass_weight += mass_weight
		bones[name] = entry.bone
		offsets[name] = Transform3D(Basis.IDENTITY, _from_unreal(entry.center_cm) * 0.01)
		parts.append([name, Vector3.ZERO, size, mass_weight, 0.0, 0.0])
	# The density and mass scale are shared. Normalize the relative masses to the lab's total.
	for part: Array in parts:
		part[3] *= SOURCE_RIG_LAB_MASS / total_mass_weight
	for entry: Dictionary in profile.constraints:
		var child: String = roles[entry.child]
		var parent: String = roles[entry.parent]
		var child_frame := _source_frame(entry.child_frame)
		var parent_frame := _source_frame(entry.parent_frame)
		var child_bind := skeleton.get_bone_global_rest(skeleton.find_bone(entry.child)) * child_frame
		var parent_bind := skeleton.get_bone_global_rest(skeleton.find_bone(entry.parent)) * parent_frame
		if child_bind.origin.distance_to(parent_bind.origin) > 0.005 or child_bind.basis.get_rotation_quaternion().angle_to(parent_bind.basis.get_rotation_quaternion()) > 0.03:
			push_warning("MD2 zombie physics anchors do not match the imported bind pose.")
			return {}
		joints[child] = {"parent": parent, "child_frame": offsets[child].affine_inverse() * child_frame,
			"parent_frame": offsets[parent].affine_inverse() * parent_frame, "swing": entry.swing, "twist": entry.twist}
	return {"parts": parts, "bones": bones, "offsets": offsets, "joints": joints}

func _process(delta: float) -> void:
	var smoothing := _batch_shift != Vector2.ZERO or _previous_peer_shift != Vector2.ZERO or _peer_shift != Vector2.ZERO
	if smoothing:
		# Use the net movement between draws when physics ticks are grouped.
		# Use the mesh's interpolation mode, which can differ from the tree.
		var shift := _peer_shift
		if _batch_shift != Vector2.ZERO and get_parent().batched_crowd_step:
			shift = _batch_shift
		elif _mesh.is_physics_interpolated_and_enabled():
			shift = _previous_peer_shift.lerp(shift, Engine.get_physics_interpolation_fraction())
		_show_shift(_ledge_shift if _ledge_shift != Vector2.ZERO else shift)
	if _corpse_fade_active:
		_present_corpse_fade()
	if _flash_left <= 0.0:
		set_process(_corpse_fade_active or smoothing)
		return
	# The first render delta includes time before the hit. Start the fade
	# after the peak that take_hit has already submitted.
	if _flash_pending:
		_flash_pending = false
		return
	_flash_left = maxf(0.0, _flash_left - delta)
	var fade_fraction := HIT_FLASH_FADE_FRACTION
	# Release the bright hold on a surviving primary target while the
	# position of the impact is still marked by light and streaks.
	if health > 0 and _flash_peak >= 1.0 and is_instance_valid(_corpse_floor):
		fade_fraction = SURVIVING_DIRECT_FLASH_FADE_FRACTION
	var flash := _flash_peak * smoothstep(0.0, HIT_FLASH_DURATION * fade_fraction, _flash_left)
	_mesh.set_instance_shader_parameter("hit_flash", flash)
	if _flash_left <= 0.0:
		if _lab_flash_skin != null:
			if _mesh.material_override == _lab_flash_skin:
				_mesh.material_override = _lab_skin
		else:
			_mesh.material_overlay = null
		set_process(_corpse_fade_active or smoothing)

func _present_corpse_fade() -> void:
	# Advance coverage within the current tick so it reaches zero at the
	# physics removal deadline, even when multiple frames share that tick.
	var remaining := corpse_lifetime - _corpse_age
	if get_tree().physics_interpolation:
		remaining -= Engine.get_physics_interpolation_fraction() * get_physics_process_delta_time()
	if remaining >= _corpse_fade_duration:
		return
	if _mesh.material_override != _lab_fade_skin:
		_mesh.material_override = _lab_fade_skin
		_mesh.material_overlay = null
	_mesh.set_instance_shader_parameter(&"corpse_fade",
		1.0 - smoothstep(0.0, _corpse_fade_duration, remaining))

func add_ledge_shift(offset: Vector2) -> void:
	if health > 0 and _lab_skin != null:
		_ledge_shift = (_ledge_shift + offset).limit_length(0.045)
		_show_shift(_ledge_shift)

func _clear_ledge_shift() -> void:
	_ledge_shift = Vector2.ZERO
	_show_shift(Vector2.ZERO)

func _show_shift(offset: Vector2) -> void:
	if offset == _shown_shift:
		return
	_shown_shift = offset
	_mesh.set_instance_shader_parameter(&"ledge_shift", offset)
	if _mesh.get_child_count() == 0:
		return
	var outline := _mesh.get_node_or_null("AimTargetOutline") as MeshInstance3D
	if outline != null:
		outline.set_instance_shader_parameter(&"ledge_shift", offset)

# Absorb contact jitter on the mesh only, up to 12 mm.
# The collider, AI, animation clock and ragdoll samples stay authoritative.
# Interpolate the offset on the same render clock as the moving capsule.
func _smooth_peer_reversal(previous: Vector3) -> void:
	var step := get_position_delta()
	var now := Vector2(step.x, step.z)
	var prior := Vector2(previous.x, previous.z)
	_peer_shift = _peer_correction(now, prior, _previous_peer_shift, maxf(absf(step.y), absf(previous.y)))
	if _peer_shift != Vector2.ZERO and not is_processing():
		set_process(true)

# Two 60 Hz steps may cancel or reinforce each other at 30 FPS. Compare
# only consecutive two-tick draws. Discard history across hitches or hits.
func _sample_batch_motion() -> void:
	var tick := Engine.get_physics_frames()
	var frame := Engine.get_process_frames()
	var point := Vector2(global_position.x, global_position.z)
	var step := point - _batch_end
	if tick != _batch_tick + 2 or frame != _batch_frame + 1:
		step = Vector2.ZERO
	elif not _skipped_blocked_step and is_on_wall():
		_batch_shift = _peer_correction(step, _batch_step, Vector2.ZERO, absf(get_position_delta().y), true)
		if _batch_shift != Vector2.ZERO:
			set_process(true)
	_batch_end = point
	_batch_step = step
	_batch_tick = tick
	_batch_frame = frame

func _peer_correction(now: Vector2, prior: Vector2, carry: Vector2, vertical: float, batched := false) -> Vector2:
	# Measure from the last displayed position. Releasing a previous offset
	# in one tick can otherwise cause a second reversal on the way out.
	var step := now - carry
	var dot := step.dot(prior)
	var reverse := dot < -0.005 * 0.005 and dot * dot > 0.49 * step.length_squared() * prior.length_squared()
	if not reverse and (batched or step.length_squared() < 0.006 * 0.006 or (prior == Vector2.ZERO and carry == Vector2.ZERO)):
		return Vector2.ZERO
	if get_slide_collision_count() == 0:
		return Vector2.ZERO
	var peer := get_slide_collision(0).get_collider() as CharacterBody3D
	if peer == null or peer.get_parent() != get_parent() or (peer.collision_layer & LIVING_ZOMBIE_LAYER) == 0:
		return Vector2.ZERO
	# A fixture elsewhere in the arena need not disable the flat-floor
	# correction. Keep a full capsule plus the offset clear of every wall.
	if not get_parent().has_only_lab_floor(_corpse_floor):
		if vertical > 0.001 or get_floor_normal().y < 0.999:
			return Vector2.ZERO
		var boxes: Array[AABB] = get_parent().lab_ragdoll_terrain_bounds(_corpse_floor)
		if boxes.is_empty():
			return Vector2.ZERO
		var point := global_position
		var clearance := ADULT_RADIUS + 0.012
		for i in range(1, boxes.size()):
			var box := boxes[i]
			if point.x >= box.position.x - clearance and point.x <= box.end.x + clearance \
					and point.z >= box.position.z - clearance and point.z <= box.end.z + clearance:
				return Vector2.ZERO
	if batched:
		# Grouped ticks already cancel small corrections inside the frame.
		return (-now.limit_length(prior.length()) * 0.9).limit_length(0.012)
	# Leave a little room for separation on the next tick while sliding.
	return (-step * (0.94 if reverse else 0.275)).limit_length(0.012)

func step_blast_push(delta: float, frame: int, blast_tick: int) -> bool:
	if health <= 0 or _blast_push_tick != blast_tick or _knockback == Vector3.ZERO:
		return false
	_ordered_push_frame = frame
	_step_actor(delta)
	return _knockback != Vector3.ZERO

func _physics_process(delta: float) -> void:
	# After a group step the ordinary child callback still runs. Never
	# double-tick AI, animations or impulses, or skip a later frame.
	if _ordered_push_frame >= 0:
		var stepped := _ordered_push_frame == Engine.get_physics_frames()
		_ordered_push_frame = -1
		if stepped:
			return
	_step_actor(delta)

func _step_actor(delta: float) -> void:
	if _batch_shift != Vector2.ZERO:
		_batch_shift = Vector2.ZERO
		_show_shift(Vector2.ZERO)
	if _ledge_shift != Vector2.ZERO:
		_clear_ledge_shift()
	if _previous_peer_shift != Vector2.ZERO or _peer_shift != Vector2.ZERO:
		_previous_peer_shift = _peer_shift
		_peer_shift = Vector2.ZERO
		if _previous_peer_shift == Vector2.ZERO:
			_show_shift(_ledge_shift)
	if health <= 0:
		_update_death(delta)
		return
	var position_now := global_position
	if position_now.y < -6.0:
		queue_free()
		return
	var recovery_time := maxf(0.0, delta - _poise_recovery_wait)
	_poise_recovery_wait = maxf(0.0, _poise_recovery_wait - delta)
	_poise = minf(_max_poise, _poise + POISE_RECOVERY_PER_SECOND * recovery_time)
	_attack_cooldown = maxf(0.0, _attack_cooldown - delta)
	var in_lab := is_instance_valid(_corpse_floor)
	var crowd: bool = in_lab and get_parent().has_living_crowd
	var background := in_lab and not _target_aggressive and not _target_visible \
		and position_now.distance_squared_to(target.global_position) > LAB_BACKGROUND_DISTANCE_SQUARED
	_background_outside_view = background and get_parent().lab_zombie_outside_view(self)
	var sample_ai := true
	if crowd or background:
		var frequency := LAB_BACKGROUND_AI_HZ if background else LAB_CROWD_SIGHT_HZ
		var stride := maxi(1, roundi(Engine.physics_ticks_per_second / frequency))
		sample_ai = Engine.get_physics_frames() % stride == _crowd_slot % stride
	var current_clip := animation.current_animation
	# Keep the last physics tick's root and clip clock before AI turns or
	# moves us. The camera may already have presented this deferred pose.
	_prior_loop_clip = &""
	if _background_sample_seconds > 0.0 and _loop_blend_left <= 0.0 and _is_background_loop(current_clip, false):
		_prior_loop_clip = current_clip
		_prior_loop_world = ragdoll.skeleton.global_transform
		_prior_loop_phase = animation.current_animation_position + _background_pose_seconds
		_prior_loop_step = delta
	_gait_requested = false
	if in_lab:
		_update_target_sight(delta, sample_ai, position_now, current_clip)
	var controlled_time := maxf(0.0, delta - _knockback_control_left)
	_knockback_control_left = maxf(0.0, _knockback_control_left - delta)
	var pushed := false
	var travel := Vector3.ZERO
	if _knockback != Vector3.ZERO:
		pushed = not _knockback.is_zero_approx()
		travel = _integrate_knockback(delta)
	if _graze_stride != Vector3.ZERO:
		travel += _integrate_graze_stride(delta, controlled_time, current_clip)
	if controlled_time > 0.000001:
		# A survivor pushed into the next rank can be released before
		# that rank moves. Keep breathing until a retry really advances.
		if _blast_restart_left == BLAST_RESTART_TIME and not pushed and is_on_floor() \
				and _target_aggressive and _living_state(current_clip) == IDLE:
			_standing_while_blocked = true
		var pursuit := _chase_velocity(controlled_time, in_lab, sample_ai, position_now, current_clip)
		if _blast_restart_left > 0.0 and _living_state(current_clip) != STAGGER:
			# Integrate the speed ramp over the unlocked part of this tick.
			# Never scale the impulse or shorten the authored stagger.
			var ramp := minf(_blast_restart_left, controlled_time)
			var lost := ramp * (_blast_restart_left - 0.5 * ramp) / BLAST_RESTART_TIME
			_blast_restart_left -= ramp
			if _gait_requested and is_on_floor():
				pursuit = pursuit.limit_length(_chase_speed * (1.0 - lost / controlled_time))
			else:
				_blast_restart_left = 0.0
		travel += pursuit * (controlled_time / delta)
	var was_grounded := is_on_floor()
	# Commit the complete request once before querying crowd contacts.
	var requested := Vector3(travel.x, 0.0, travel.z)
	if not was_grounded:
		requested.y = velocity.y
		requested += get_gravity() * _gravity_scale(ZOMBIE_GRAVITY) * delta
	velocity = requested
	var crowd_walking := crowd and not pushed and controlled_time == delta and not travel.is_zero_approx() \
		and (animation.current_animation in WALK_STEP_NOTIFIES or (_standing_while_blocked and _gait_requested))
	var destination := Vector3.ZERO
	if crowd_walking:
		destination = _roam_destination
		if _target_aggressive:
			if _sighting_probe.is_finite():
				destination = _sighting_probe
			else:
				destination = _chase_detour if _chase_detour.is_finite() else _last_seen_position
	_skipped_blocked_step = false
	if crowd_walking and _blocked_walk and was_grounded and (_target_aggressive or _blocking_zombie_id != 0):
		# Spread collision retries across zombies. Keep animation and pose history
		# on the full physics clock, including frames without a movement query.
		_skipped_blocked_step = _wait_for_walk_retry(destination)
	# Resting bodies still tick sight, AI, animation and pose history. Only
	# reuse a stationary floor contact after checking nearby geometry.
	var settled := crowd and travel == Vector3.ZERO and get_real_velocity() == Vector3.ZERO
	var resting := controlled_time == delta and (_background_outside_view or settled) \
		and _defer_idle_floor_check(position_now, travel, settled)
	# A steady two-tick draw consumes only the net displacement. Avoid
	# resolving and scheduling two independent offsets that won't be drawn.
	var grouped: bool = crowd_walking and get_parent().use_batch_motion and not _mesh.is_physics_interpolated_and_enabled()
	if not _skipped_blocked_step and not resting:
		var walking := in_lab and was_grounded and not pushed and controlled_time == delta and _gait_requested
		var check_reversal := walking and crowd_walking and not grouped and (not _blocked_walk or _previous_peer_shift != Vector2.ZERO) \
			and not _background_outside_view and absf(position_now.y) < 0.005 and not _corpse_floor.disabled and _lab_skin != null
		var previous := Vector3.ZERO
		if check_reversal:
			previous = get_position_delta() if is_on_wall() else travel * delta
		_resolve_live_step(position_now, travel, delta, walking, crowd, in_lab, crowd_walking, destination)
		if check_reversal and not _skipped_blocked_step and is_on_wall() and is_on_floor():
			_smooth_peer_reversal(previous)
	if grouped and get_parent().batched_crowd_step and was_grounded and is_on_floor() \
			and not _background_outside_view and absf(global_position.y) < 0.005 and not _corpse_floor.disabled \
			and _lab_skin != null:
		_sample_batch_motion()
	_advance_live_pose(delta, travel, in_lab, crowd, was_grounded, pushed)

func _resolve_live_step(position_now: Vector3, travel: Vector3, delta: float, walking: bool,
		crowd: bool, in_lab: bool, crowd_walking: bool, destination: Vector3) -> void:
	if walking and is_on_wall():
		if crowd_walking and not _blocked_walk and absf(position_now.y) < 0.005 and not _corpse_floor.disabled \
				and _yield_after_repeated_pinch(position_now):
			# Zero velocity still triggers depenetration. Defer only this attempt,
			# leaving sight, animation and pose sampling on their normal clocks.
			_skipped_blocked_step = true
			_last_wall_motion_tick = -2
			return
		_limit_peer_rebound(position_now, travel, delta)
		if crowd and not _blocked_walk and absf(position_now.y) < 0.005 and not _corpse_floor.disabled \
				and get_parent().closing_crowd_gap(_corpse_floor, position_now):
			_follow_moving_peer(position_now, delta)
	# A fast baby can reach the old position of a flanking peer or baby
	# before its new transform reaches the physics space. Reuse the
	# ledge grid for those crossings, never for combat impulses.
	var ledge_walk := walking and position_now.y > _live_capsule.radius and get_floor_normal().y > 0.999
	var ground_crossing := crowd_walking and walking and is_baby and absf(position_now.y) < 0.005
	# Short strides already get frequent contact updates. Only look up
	# neighbors when crossing more than a third of a radius in one tick.
	if (ledge_walk or ground_crossing) and velocity.length_squared() * delta * delta > _live_capsule.radius * _live_capsule.radius / 9.0:
		var step := velocity * delta
		var spaced: Vector3 = get_parent().limit_ledge_step(position_now, step, _live_capsule.radius)
		if spaced != step:
			# Leave mixed terrain contacts to the slide solver. Trimming
			# the bottom row again can strand another walker on top.
			if ledge_walk or not is_on_wall() or (get_slide_collision_count() > 0 \
					and get_last_slide_collision().get_collider() is CharacterBody3D):
				velocity = spaced / delta
	_terrain_slide = false
	var planted := crowd and velocity.y == 0.0 and (walking or is_on_floor())
	move_and_slide()
	if in_lab and _blast_push_tick >= 0 and _knockback != Vector3.ZERO and is_on_wall():
		_resolve_blast_contacts()
	if crowd_walking and walking and (is_baby or _peer_flank or _peer_pivot) and absf(global_position.y) < 0.005 and is_on_floor():
		get_parent().record_ledge_step(global_position, _live_capsule.radius)
	elif ledge_walk and global_position.distance_squared_to(position_now) > 0.015 * 0.015:
		get_parent().record_ledge_step(global_position, _live_capsule.radius,
			self if crowd and not _background_outside_view else null)
	# Horizontal knockback can exhaust all slides against peers too.
	# Recover only verified terrain support, including during the control lock.
	if in_lab and velocity.y <= 0.0 and not is_on_floor():
		_recover_crowd_floor(planted)
	_blocked_walk = crowd_walking and is_on_floor() and is_on_wall() \
		and get_real_velocity().slide(Vector3.UP).length_squared() < BLOCKED_WALK_MAX_SPEED_SQUARED
	if _blocked_walk or _blocking_zombie_id != 0:
		_update_walk_blocker(destination)

func _advance_live_pose(delta: float, travel: Vector3, in_lab: bool, crowd: bool,
		was_grounded: bool, pushed: bool) -> void:
	var held_pose := false
	# A real movement retry must resume walking on the first clear step,
	# so only deferred steps can skip the contact and gait checks.
	var waiting := _standing_while_blocked and _target_aggressive \
		and (_skipped_blocked_step or (in_lab and is_on_floor() and not pushed)) \
		and _actions_landing_time < 0.0 and _background_pose_seconds == 0.0 \
		and is_alert_loop(animation.current_animation)
	if waiting and _skipped_blocked_step:
		if _release_stride_left > 0.0:
			_release_stride_left = maxf(0.0, _release_stride_left - delta)
	else:
		_update_air_animation(travel)
		if in_lab:
			_update_stalled_gait(delta, was_grounded, Vector3.ZERO if pushed else travel)
	# Count the entire planted alert, including retries that stayed blocked.
	if waiting and _standing_while_blocked:
		_stationary_gait_phase = -1.0
		if _alert_blend_left != INF:
			_alert_blend_left -= delta
			if _alert_blend_left <= 0.0:
				_alert_blend_left = INF
				if animation.get_playing_speed() == 1.0 and animation.has_animation(ActionsStuff.ALERT_SETTLED):
					_swap_alert_loop(ActionsStuff.ALERT_SETTLED)
		animation.advance(delta)
	else:
		held_pose = _advance_animation(delta, travel, in_lab)
		if _actions_landing_time >= 0.0:
			_advance_landing(delta)
	# Ragdoll velocities use real physics time between evaluated poses, independent of the clip's speed.
	if _background_pose_seconds > 0.0:
		_background_sample_seconds += delta
	else:
		if crowd:
			ragdoll.record_crowd_pose(delta + _background_sample_seconds, held_pose)
		else:
			ragdoll.sample(delta + _background_sample_seconds, _background_outside_view and held_pose)
		_background_sample_seconds = 0.0

func _limit_peer_rebound(position_now: Vector3, travel: Vector3, delta: float) -> void:
	# Two opposing contacts may consume all slides and send a walker right
	# back to its previous position. Yield one step only after a real reversal.
	var motion := get_real_velocity().slide(Vector3.UP)
	if motion.length_squared() > STALLED_GAIT_CLEAR_SPEED_SQUARED:
		var tick := Engine.get_physics_frames()
		var reversed := tick == _last_wall_motion_tick + 1 and motion.dot(travel) < 0.0 \
				and (motion + _last_wall_motion).length_squared() < STALLED_GAIT_CLEAR_SPEED_SQUARED
		_last_wall_motion_tick = tick
		_last_wall_motion = motion
		if reversed and get_slide_collision_count() >= max_slides and _pinched_by_living_peers():
			velocity.x = 0.0
			velocity.z = 0.0
			return
	# Two walkers can both reclaim the entire gap opened by collision recovery
	# on the previous tick. Share that gap and preserve motion along the contact.
	var normal := get_wall_normal()
	var inward := -travel.dot(normal)
	if inward <= MIN_WALL_PROGRESS_SPEED or absf(normal.y) > 0.05 \
			or get_real_velocity().dot(normal) <= 0.5 or get_slide_collision_count() == 0:
		return
	var hit := get_slide_collision(0)
	var other := hit.get_collider() as CharacterBody3D
	if other == null or other.get_script() != get_script() or (other.collision_layer & LIVING_ZOMBIE_LAYER) == 0 \
			or hit.get_normal().dot(normal) < 0.95:
		return
	var spacing := (_walk_contact_position(other) - position_now).slide(Vector3.UP).length()
	var gap: float = spacing - _live_capsule.radius - other._live_capsule.radius
	var share := maxf(safe_margin, gap * 0.5) / delta
	if inward > share:
		velocity += normal * (inward - share)

func _follow_moving_peer(point: Vector3, delta: float) -> void:
	# Keep the tangential stride alongside a moving neighbour instead of
	# driving into it again. Still run move_and_slide for every actual step.
	if get_real_velocity().slide(Vector3.UP).length_squared() <= STALLED_GAIT_CLEAR_SPEED_SQUARED \
			or get_slide_collision_count() == 0:
		return
	var peer := get_slide_collision(0).get_collider() as CharacterBody3D
	if peer == null or peer.get_script() != get_script() or peer.get_parent() != get_parent() \
			or (peer.collision_layer & LIVING_ZOMBIE_LAYER) == 0 or not peer.is_on_floor() \
			or peer.get_real_velocity().dot(velocity) <= 0.5:
		return
	var normal := point - _walk_contact_position(peer)
	if absf(normal.y) > 0.005:
		return
	normal.y = 0.0
	var spacing := normal.length()
	var gap: float = spacing - _live_capsule.radius - peer._live_capsule.radius
	if gap < -safe_margin or spacing <= 0.0:
		return
	normal /= spacing
	var closing := -velocity.dot(normal)
	var available := maxf(0.0, gap - 2.0 * safe_margin) / delta
	# A head-on queue needs the usual blocker tracking and movement retries.
	if closing > available and closing * closing < 0.90 * velocity.length_squared():
		velocity += normal * (closing - available)

func _yield_after_repeated_pinch(point: Vector3) -> bool:
	var tick := Engine.get_physics_frames()
	if tick != _last_wall_motion_tick + 1:
		return false
	var motion := get_real_velocity().slide(Vector3.UP)
	var dot := motion.dot(_last_wall_motion)
	if dot >= 0.0 or dot * dot <= 0.49 * motion.length_squared() * _last_wall_motion.length_squared() \
			or (motion + _last_wall_motion).length_squared() >= STALLED_GAIT_CLEAR_SPEED_SQUARED:
		return false
	var group := get_parent()
	if not group.closing_crowd_gap(_corpse_floor, point) or not group.has_only_lab_floor(_corpse_floor):
		return false

	# The two sides can be reported in separate slides with a floor hit between them.
	var first: CharacterBody3D
	var normal := Vector3.ZERO
	for i in get_slide_collision_count():
		var slide := get_slide_collision(i)
		for j in slide.get_collision_count():
			var peer := slide.get_collider(j) as CharacterBody3D
			if peer == null or peer == first or peer.get_script() != get_script() \
					or (peer.collision_layer & LIVING_ZOMBIE_LAYER) == 0:
				continue
			if first == null:
				first = peer
				normal = slide.get_normal(j)
			elif normal.dot(slide.get_normal(j)) < -0.5:
				# A single turn may be intentional. Require a second reversal.
				var repeated := tick == _pinch_tick + 1
				_pinch_tick = tick
				# A backwards recovery has already yielded space. Let the next
				# forward step use it instead of holding up the row behind.
				return repeated and motion.dot(velocity) >= 0.0
	return false

func _pinched_by_living_peers() -> bool:
	var hit := get_slide_collision(0)
	# Require at least 120 degrees between the two contact normals.
	if hit.get_collision_count() < 2 or hit.get_normal(0).dot(hit.get_normal(1)) >= -0.5:
		return false
	var a := hit.get_collider(0) as CharacterBody3D
	var b := hit.get_collider(1) as CharacterBody3D
	return a != null and b != null and a != b and a.get_script() == get_script() and b.get_script() == get_script() \
			and (a.collision_layer & b.collision_layer & LIVING_ZOMBIE_LAYER) != 0

func _background_pose_tick() -> bool:
	var stride := maxi(1, roundi(Engine.physics_ticks_per_second / LAB_BACKGROUND_POSE_HZ))
	return Engine.get_physics_frames() % stride == _crowd_slot % stride

func _defer_idle_floor_check(position_now: Vector3, travel: Vector3, settled := false) -> bool:
	# Moving actors and actors near collision geometry always use the native step.
	if travel != Vector3.ZERO or not _knockback.is_zero_approx() \
			or not is_on_floor() or is_on_wall() or _blocked_walk or _corpse_floor.disabled \
			or _actions_landing_time >= 0.0 \
			or _background_pose_tick():
		return false
	var clip := animation.current_animation
	if not _is_background_loop(clip, true) and not (settled and (clip == SPAWN or clip == ActionsStuff.SPAWN)):
		return false
	var box := _corpse_floor.shape as BoxShape3D
	if box == null or _corpse_floor.global_basis != Basis.IDENTITY:
		return false
	var point := position_now - _corpse_floor.global_position
	var extent := box.size * 0.5
	if absf(point.y - extent.y) > safe_margin or absf(point.x) + _live_capsule.radius >= extent.x \
			or absf(point.z) + _live_capsule.radius >= extent.z:
		return false
	var group := get_parent()
	if not group.has_verified_lab_floor(_corpse_floor):
		return false
	# A stationary root does not guarantee an unchanged collision shape.
	# Let the native step re-establish contacts if either side changed.
	var floor_body := _corpse_floor.get_parent() as StaticBody3D
	if floor_body == null or (floor_body.collision_layer & collision_mask & LEVEL_COLLISION_MASK) == 0 \
			or not is_instance_valid(_live_collision) or not _live_collision.blocks_at(position_now) \
			or PhysicsServer3D.body_get_shape_count(floor_body.get_rid()) != 1:
		return false
	if _idle_floor_query == null:
		_idle_floor_query = PhysicsShapeQueryParameters3D.new()
		_idle_floor_query.shape = _live_capsule
		_idle_floor_query.exclude = [get_rid(), floor_body.get_rid()]
	_idle_floor_query.margin = maxf(safe_margin, 0.02)
	_idle_floor_query.collision_mask = collision_mask
	_idle_floor_query.transform = _live_collision.global_transform
	return get_world_3d().direct_space_state.intersect_shape(_idle_floor_query, 1).is_empty()

func _is_background_loop(clip: StringName, idle_only: bool) -> bool:
	return clip == IDLE or clip == ActionsStuff.IDLE or is_alert_loop(clip) \
		or (not idle_only and clip in WALK_STEP_NOTIFIES)

func _take_background_pose_time() -> float:
	var elapsed := _background_pose_seconds
	if elapsed > 0.0:
		_background_pose_seconds = 0.0
		get_parent().finish_zombie_pose(self)
	return elapsed

func flush_lab_background_pose() -> bool:
	var elapsed := _take_background_pose_time()
	if elapsed == 0.0:
		return false
	animation.advance(elapsed)
	return true

func _recover_crowd_floor(planted: bool) -> void:
	if _corpse_floor.disabled or not is_on_wall() or get_slide_collision_count() == 0 \
			or (collision_mask & LEVEL_COLLISION_MASK) == 0:
		return
	var group := get_parent()
	# Two side contacts can cancel the step before the slide limit and
	# leave a planted walker without a floor normal. Only retry early on
	# the verified flat arena, never when descending or near ledges.
	if get_slide_collision_count() < max_slides and (not planted or not group.has_only_lab_floor(_corpse_floor)):
		return
	var hit := get_last_slide_collision()
	var blocked_by_peer := false
	# A static wall can be the primary contact of a compound slide.
	for contact in hit.get_collision_count():
		var peer := hit.get_collider(contact) as CharacterBody3D
		if peer != null and peer.get_parent() == group \
				and (peer.collision_layer & LIVING_ZOMBIE_LAYER) != 0 and absf(hit.get_normal(contact).y) <= 0.05:
			blocked_by_peer = true
			break
	# A crowded slide can lift the feet just above safe_margin (1.2 mm
	# observed). Only widen the positive gap for this terrain-only snap.
	if not blocked_by_peer or not _within_flat_floor_margin(minf(floor_snap_length, 0.005)):
		return
	# A packed capsule can spend every slide on a neighboring zombie while its
	# feet stay within the flat floor's margin. Check the floor without peers.
	var movement_mask := collision_mask
	collision_mask = LEVEL_COLLISION_MASK
	apply_floor_snap()
	collision_mask = movement_mask
	if is_on_floor():
		velocity.y = 0.0

func _within_flat_floor_margin(top_gap := 0.0) -> bool:
	var box := _corpse_floor.shape as BoxShape3D
	if box == null or not _corpse_floor.global_basis.is_equal_approx(Basis.IDENTITY):
		return false
	var foot := _corpse_floor.to_local(global_position)
	var half := box.size * 0.5
	var gap := foot.y - half.y
	return gap >= -safe_margin and gap <= maxf(safe_margin, top_gap) and absf(foot.x) + _live_capsule.radius <= half.x \
			and absf(foot.z) + _live_capsule.radius <= half.z

func _wait_for_walk_retry(destination: Vector3) -> bool:
	var retry_hz := BLOCKED_CHASE_RETRY_HZ if _blocking_zombie_id == 0 else PACKED_WALK_RETRY_HZ
	var stride := maxi(1, roundi(Engine.physics_ticks_per_second / retry_hz))
	if _stationary_single or _packed_repeats >= 2 or (_blocking_peer_id != 0 and _repeated_blocking_pair):
		stride *= 2
	# Blocker movement can only bring a retry forward on an unscheduled tick.
	if (Engine.get_physics_frames() - _crowd_slot) % stride == 0:
		return false
	if _blocking_zombie_id == 0:
		return true
	if (collision_mask & LIVING_ZOMBIE_LAYER) == 0 \
			or destination.distance_squared_to(_blocked_walk_destination) > WALK_DESTINATION_MOVE_DISTANCE_SQUARED:
		return false
	# Check the two common contacts directly. A freed node must wake the
	# walker before the next scheduled movement test.
	if not is_instance_valid(_blocking_collider) or not _blocking_collider.blocks_at(_blocking_position):
		return false
	if _blocking_peer_id != 0:
		return is_instance_valid(_blocking_peer_collider) and _blocking_peer_collider.blocks_at(_blocking_peer_position)
	# With three or more contacts the extra peers replace the second slot.
	if _other_walk_blockers.is_empty():
		return true
	for extra_id in _other_walk_blockers:
		# A freed Node must be checked before assigning it to a typed local.
		var collider: Variant = _pack_capsules.get(extra_id)
		if not is_instance_valid(collider) or not collider.blocks_at(_other_walk_blockers[extra_id]):
			return false
	return true

static func _walk_collider(body: CharacterBody3D) -> WalkCapsule:
	return body.get(&"_live_collision") as WalkCapsule if body != null else null

func _update_walk_blocker(destination: Vector3) -> void:
	var previous_blocker := _blocking_zombie_id
	var previous_peer := _blocking_peer_id
	var previous_pack := _other_walk_blockers
	var had_pack := not previous_pack.is_empty()
	var previous_repeats := _packed_repeats
	_packed_repeats = 0
	var was_single := previous_blocker != 0 and previous_peer == 0 and not had_pack
	_stationary_single = false
	_blocking_zombie_id = 0
	_blocking_peer_id = 0
	_repeated_blocking_pair = false
	if not _pack_capsules.is_empty():
		_pack_capsules.clear()
	if had_pack:
		_other_walk_blockers = _spare_walk_blockers
		_other_walk_blockers.clear()
		_spare_walk_blockers = previous_pack
	if not _blocked_walk:
		return
	var crowd_group := get_parent()
	var wall_limit := cos(floor_max_angle)
	var up := up_direction
	var blocker: CharacterBody3D
	var peer: CharacterBody3D
	var peer_id := 0
	# A contact can recur in several slides. Read the identity first, but
	# only deduplicate contacts that already qualified as side blockers.
	var slides := get_slide_collision_count()
	for i in slides:
		var slide := get_slide_collision(slides - 1 - i)
		for contact in slide.get_collision_count():
			var id := slide.get_collider_id(contact)
			if id == _blocking_zombie_id or id == peer_id or id == 0 \
					or absf(slide.get_normal(contact).dot(up)) >= wall_limit:
				continue
			var other := instance_from_id(id) as CharacterBody3D
			if other == null or other.get_parent() != crowd_group or (other.collision_layer & LIVING_ZOMBIE_LAYER) == 0:
				continue
			if blocker == null:
				blocker = other
				_blocking_zombie_id = id
			elif peer == null:
				peer = other
				peer_id = id
			elif not _other_walk_blockers.has(id):
				_other_walk_blockers[id] = _walk_contact_position(other)
				_pack_capsules[id] = _walk_collider(other)
	if blocker == null:
		return
	_blocking_collider = _walk_collider(blocker)
	var contact_position := _walk_contact_position(blocker)
	# Only extend retries for a settled, head-on, single-file queue.
	# In open space a small change of angle can let the follower pass.
	if peer == null and was_single and previous_blocker == _blocking_zombie_id and _standing_while_blocked \
			and get_position_delta() == Vector3.ZERO and contact_position == _blocking_position \
			and _blocked_walk_destination == destination and not _chase_detour.is_finite() and not _drop_point.is_finite():
		var heading := (destination - global_position).slide(Vector3.UP).normalized()
		var gap := (contact_position - global_position).slide(Vector3.UP)
		if heading.dot(gap.normalized()) > 0.99 and is_instance_valid(_corpse_floor) and not _corpse_floor.disabled \
				and not crowd_group.has_only_lab_floor(_corpse_floor) and _within_flat_floor_margin():
			# At contact the gap approximates the combined capsule radii.
			var side := heading.cross(Vector3.UP) * gap.length()
			var center := global_position + Vector3.UP * _live_capsule.radius
			_stationary_single = not _sight_ray_clear(center, center + side) \
				and not _sight_ray_clear(center, center - side)
	var same_pack := had_pack and previous_blocker == _blocking_zombie_id \
		and contact_position == _blocking_position and destination == _blocked_walk_destination
	_blocking_position = contact_position
	# Retry when the destination changes, including on a new sighting.
	_blocked_walk_destination = destination
	if peer == null:
		return
	if not _other_walk_blockers.is_empty():
		# Only ease off after three matching contact sets. Keep checking every
		# peer each tick, including those reported in secondary slide contacts.
		_other_walk_blockers[peer_id] = _walk_contact_position(peer)
		_pack_capsules[peer_id] = _walk_collider(peer)
		if same_pack and previous_pack == _other_walk_blockers:
			_packed_repeats = mini(2, previous_repeats + 1)
		return
	_blocking_peer_id = peer_id
	_blocking_peer_collider = _walk_collider(peer)
	_blocking_peer_position = _walk_contact_position(peer)
	# Only slow a repeat jam. Either peer can wake the existing collision test.
	_repeated_blocking_pair = (previous_blocker == _blocking_zombie_id and previous_peer == _blocking_peer_id) \
		or (previous_blocker == _blocking_peer_id and previous_peer == _blocking_zombie_id)

static func _walk_contact_position(body: CharacterBody3D) -> Vector3:
	# The node can move before the physics space sees its new position.
	var pose: Transform3D = PhysicsServer3D.body_get_state(body.get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM)
	return pose.origin

func _share_blast_push(peer: CharacterBody3D, normal: Vector3) -> void:
	# One launcher can detonate once per tick in the Lab. Only exchange
	# residual travel between living recipients of that same detonation.
	if peer.get_script() != get_script() or peer.get_parent() != get_parent() or peer.health <= 0 \
			or peer._blast_push_tick != _blast_push_tick or absf(normal.y) > 0.05:
		return
	var axis := -normal.slide(Vector3.UP).normalized()
	var incoming := _knockback.dot(axis)
	var ahead: float = peer._knockback.dot(axis)
	if incoming < 0.5 or ahead < 0.0 or incoming - ahead < 0.25:
		return
	# Match only closing normal speeds. Each linear brake has remaining
	# travel v*t/2. Subtract exactly what the neighbour receives, even
	# when a graze has a much shorter braking window than a direct hit.
	var time := _knockback.length() / _knockback_deceleration
	var other_time: float = peer._knockback.length() / peer._knockback_deceleration
	var duration := maxf(other_time, time)
	var transfer := 0.5 * (incoming - ahead)
	_knockback -= axis * transfer
	peer._knockback = (peer._knockback * other_time + axis * transfer * time) / duration
	peer._knockback_deceleration = peer._knockback.length() / duration
	# Don't let an actively chasing graze run back through a shove over 5 cm.
	if transfer * time > 0.10 and peer._knockback_control_left < time:
		peer._knockback_control_left = time
		peer._graze_stride = Vector3.ZERO
		peer._blast_restart_left = BLAST_RESTART_TIME
		if peer.animation.current_animation in WALK_STEP_NOTIFIES:
			peer._play_loop(IDLE)

func _resolve_blast_contacts() -> void:
	# move_and_slide handles this step. Keep the original braking time
	# after passing a push to a neighbour or losing it against stone.
	var speed := _knockback.length()
	for i in get_slide_collision_count():
		var hit := get_slide_collision(i)
		for j in hit.get_collision_count():
			var collider := hit.get_collider(j)
			if collider is CharacterBody3D:
				_share_blast_push(collider, hit.get_normal(j))
				continue
			var wall := collider as StaticBody3D
			if wall == null or (wall.collision_layer & LEVEL_COLLISION_MASK) == 0:
				continue
			var normal := hit.get_normal(j)
			if absf(normal.y) > 0.05 or _knockback.dot(normal) >= 0.0:
				continue
			_knockback = _knockback.slide(normal.slide(Vector3.UP).normalized())
	var remaining := _knockback.length()
	if remaining < 0.001:
		_knockback = Vector3.ZERO
	else:
		_knockback_deceleration *= remaining / speed

func _integrate_graze_stride(delta: float, controlled_time: float, clip: StringName) -> Vector3:
	if not is_on_floor() or clip not in WALK_STEP_NOTIFIES:
		_graze_stride = Vector3.ZERO
		return Vector3.ZERO
	# Preserve sliding along a peer or a wall without carrying into it.
	if is_on_wall():
		var normal := get_wall_normal().slide(Vector3.UP).normalized()
		if _graze_stride.dot(normal) < 0.0:
			_graze_stride = _graze_stride.slide(normal)
	# Integrate only the locked part of this tick using the incoming
	# heading. The pursuit ramp handles the remainder with live steering.
	var elapsed := maxf(0.0, BLAST_RESTART_TIME - _blast_restart_left - _knockback_control_left)
	var span := minf(delta - controlled_time, elapsed)
	var stride := _graze_stride * (span * (elapsed - 0.5 * span) / (BLAST_RESTART_TIME * delta))
	if _knockback_control_left <= 0.0:
		_graze_stride = Vector3.ZERO
	return stride

func _integrate_knockback(delta: float) -> Vector3:
	var speed := _knockback.length()
	if speed <= 0.0:
		return Vector3.ZERO
	var direction := _knockback / speed
	var moving_time := minf(delta, speed / _knockback_deceleration)
	var end_speed := maxf(0.0, speed - _knockback_deceleration * moving_time)
	_knockback = Vector3.ZERO if is_zero_approx(end_speed) else direction * end_speed
	# move_and_slide uses a step velocity. Integrate the falling speed through
	# the moving part of the step so the push distance is independent of tick rate.
	return direction * ((speed + end_speed) * 0.5 * moving_time / delta)

func _advance_animation(delta: float, travel: Vector3, in_lab := false) -> bool:
	var clip := animation.current_animation
	# A finished one-shot has no clock to advance. If contact or knockback
	# deferred the next move, breathe until AI selects a new action.
	if in_lab and clip.is_empty() and health > 0 and _living_state(animation.assigned_animation) == ATTACK:
		_play_loop(IDLE)
		clip = animation.current_animation
	var state := _living_state(clip)
	if state != IDLE:
		_idle_audio_phase = 0.0
	if state != ATTACK:
		var expressive := Gait.is_gait(clip)
		var source_stride := clip == ActionsStuff.MOVE or clip == ActionsStuff.PURSUIT
		var play_steps := (not _skipped_blocked_step and clip in WALK_STEP_NOTIFIES and is_on_floor()
			and step_audio.has_connections())
		# A native walk normally runs at its authored rate. In a Lab queue
		# don't consume the next plant while the capsule is pinned. The
		# separate stall timer still blends into idle and remembers the foot.
		var native_queue := in_lab and _gait_requested and clip == _walk_clip \
			and is_on_floor() and is_on_wall() and _knockback_control_left <= 0.0 and _knockback.is_zero_approx()
		# Match native foot plants to the accelerating capsule. The A&S
		# stride already derives its clock from ground speed below.
		var grazing := _graze_stride != Vector3.ZERO
		var restarting := (_blast_restart_left > 0.0 or _peer_pivot) and in_lab and (_gait_requested or grazing) and clip == _walk_clip
		if _skipped_blocked_step and (expressive or source_stride or native_queue or restarting):
			# A deferred collision retry retains the previous velocity report,
			# while the gait is held at its current phase.
			delta = 0.0
		elif play_steps or expressive or source_stride or native_queue or restarting:
			var motion := get_real_velocity().slide(Vector3.UP)
			if play_steps:
				play_steps = motion.length_squared() >= STEP_MIN_SPEED_SQUARED \
					and (not grazing or motion.dot(global_basis.z) > 0.0) \
					and (not is_on_wall() or motion.dot(travel) >= MIN_WALL_PROGRESS_SPEED * travel.length()) \
					and not travel.is_zero_approx()
			if restarting:
				var forward := travel.normalized() if _peer_pivot else global_basis.z
				var speed := absf(motion.dot(forward)) if grazing else motion.dot(forward)
				delta *= clampf(speed / _chase_speed, 0.0, 1.0)
			elif native_queue:
				var planar_sq := motion.length_squared()
				if planar_sq <= 0.01 * 0.01:
					delta = 0.0
				elif planar_sq < STEP_MIN_SPEED_SQUARED:
					delta *= smoothstep(0.01, sqrt(STEP_MIN_SPEED_SQUARED), sqrt(planar_sq))
			elif source_stride:
				var speed := BABY_SPEED if _has_source_baby_stride() else ActionsStuff.SOURCE_STRIDE_SPEED * _body_height / 2.0
				var stride_speed := motion.dot(global_basis.z)
				if grazing:
					stride_speed = absf(stride_speed)
				var motion_squared := motion.length_squared()
				var meaningful_motion := in_lab and motion_squared >= STALLED_GAIT_CLEAR_SPEED_SQUARED
				if _gait_requested and is_on_floor() \
						and (stride_speed <= 0.0 or stride_speed * stride_speed < 0.25 * motion_squared) \
						and (_peer_pivot or meaningful_motion or is_on_wall() or _release_stride_left > 0.0):
					# The capsule can be moving in the new direction before the
					# body finishes turning. Let that progress drive a lighter stride.
					var progress := motion.dot(travel.normalized()) - MIN_WALL_PROGRESS_SPEED
					stride_speed = maxf(stride_speed, progress * 0.50)
					if meaningful_motion and is_on_wall() and _knockback.is_zero_approx():
						# A shallow slide can cover ground even when most of the
						# requested velocity points into the blocker.
						var tangent := Vector3.UP.cross(get_wall_normal()).normalized()
						var requested := travel.dot(tangent)
						var moved := signf(requested) * motion.dot(tangent)
						var along_wall := minf(moved, absf(requested))
						stride_speed = maxf(stride_speed, along_wall * 0.50)
						# The wall absorbs forward input. Use only intentional
						# tangent progress for the same footfall and dust cue.
						if along_wall >= MIN_WALL_PROGRESS_SPEED and step_audio.has_connections():
							play_steps = true
				delta *= maxf(stride_speed / speed, 0.0)
			elif expressive:
				# Keep the animated stance proportional to distance moved, including
				# a short final step and the lower speed along oblique walls.
				var speed := CHASE_SPEED if clip == Gait.RUN else LAB_ROAM_SPEED
				delta *= clampf(motion.dot(global_basis.z) / speed, 0.0, 1.0)
		# Run the MD2 idle clock once per physics tick. A camera reveal only
		# presents the pose and must not consume or delay an idle cue.
		var play_idle := state == IDLE and idle_audio.has_connections() \
			and not (_standing_while_blocked and _target_aggressive)
		if play_idle and _idle_audio_period > 0.0:
			var before_idle := _idle_audio_phase
			_idle_audio_phase = fposmod(before_idle + delta, _idle_audio_period)
			_emit_idle_audio(before_idle, _idle_audio_phase)
		# A single clip phase cannot reproduce an active blend at death.
		var offscreen_pursuit := in_lab and delta > 0.0 and _loop_blend_left <= 0.0 \
			and (source_stride or clip == _walk_clip) \
			and _can_defer_offscreen_pursuit()
		if delta > 0.0 and _loop_blend_left <= 0.0 and (offscreen_pursuit or _background_outside_view) and is_on_floor() \
				and _actions_landing_time < 0.0 and _knockback.is_zero_approx() and _knockback_control_left <= 0.0 \
				and (offscreen_pursuit or (_is_background_loop(clip, false) and animation.get_playing_speed() == 1.0)):
			# Patrol and pursuit both need the contact pose on the actual
			# footfall tick, even if the camera moves before the next batch.
			if not _background_pose_tick() and (state == IDLE or not step_audio.has_connections() \
					or not _walk_step_due(clip, delta + _background_pose_seconds)):
				if _background_pose_seconds == 0.0:
					get_parent().defer_zombie_pose(self)
				_background_pose_seconds += delta
				return true
			delta += _take_background_pose_time()
		elif _background_pose_seconds > 0.0:
			flush_lab_background_pose()
		var clip_drives_audio := play_steps or (play_idle and _idle_audio_period <= 0.0)
		var previous_phase := animation.current_animation_position if clip_drives_audio else 0.0
		var held_pose := false
		if source_stride and delta == 0.0:
			# The first stationary tick can still apply a new pose or blend weight.
			# The authored A&S move clip only writes transforms.
			if _actions_landing_time >= 0.0 or _stationary_gait_phase != animation.current_animation_position:
				animation.advance(0.0)
				_stationary_gait_phase = animation.current_animation_position
			else:
				held_pose = true
		else:
			_stationary_gait_phase = -1.0
			animation.advance(delta)
			if _loop_blend_left > 0.0:
				_loop_blend_left -= delta
		if play_steps:
			_emit_walk_step(clip, previous_phase)
		elif play_idle and _idle_audio_period <= 0.0:
			_emit_idle_audio(previous_phase, animation.current_animation_position)
		return held_pose
	_stationary_gait_phase = -1.0
	flush_lab_background_pose()
	var before := animation.current_animation_position
	var lab := is_instance_valid(_corpse_floor)
	var montage_rate := LAB_MELEE_MONTAGE_RATE if lab and not is_baby else 1.0
	var hit_section := _attack_focus_end if lab else TELEGRAPH_END
	var windup_rate := _telegraph_rate * montage_rate
	var telegraph_seconds := clampf((hit_section - before) / windup_rate, 0.0, delta)
	# AN_FocusOnTarget disables tracking at the start of Attack_Hit.
	if lab and telegraph_seconds > 0.0 and _target_visible:
		# Once the windup tracks a sidestep, it must track the way back too.
		_windup_tracking_target = _windup_tracking_target or _windup_target_has_moved(_last_seen_position)
		if _windup_tracking_target:
			_face_target(_last_seen_position - global_position, telegraph_seconds)
	var advance_seconds := telegraph_seconds * windup_rate + (delta - telegraph_seconds) * montage_rate
	animation.advance(advance_seconds)
	var after := before + advance_seconds
	# In the source Baby Zombie clip, the leading hand accelerates at release.
	if is_baby and before < BABY_ATTACK_FOCUS_END and after >= BABY_ATTACK_FOCUS_END:
		swing_audio.emit(combat_center())
	if before < _attack_contact and after >= _attack_contact:
		_check_melee_contact()
	if lab and health > 0 and _knockback_control_left > 0.000001 and is_on_floor() \
			and not animation.is_playing():
		# A light hit can leave movement locked after the full swing ends.
		# Resume the standing animation while the knockback timer runs out.
		_play_loop(IDLE)
	return false

func _invalidate_stationary_gait(_clip := &"") -> void:
	_stationary_gait_phase = -1.0

func _can_defer_offscreen_pursuit() -> bool:
	return _target_aggressive \
		and global_position.distance_squared_to(target.global_position) > LAB_OFFSCREEN_PURSUIT_DISTANCE_SQUARED \
		and get_parent().lab_zombie_outside_view(self) and animation.get_playing_speed() == 1.0

func _walk_step_due(clip: StringName, elapsed: float) -> bool:
	var phase := animation.current_animation_position
	var end := phase + elapsed + 0.000001
	# Let AnimationPlayer resolve the loop boundary on its own tick.
	if end >= animation.current_animation_length:
		return true
	# MD2 contacts occur once per clip, unlike the repeated A&S strides.
	# Wake on the contact tick so even a camera reveal cannot swallow it.
	if clip != ActionsStuff.MOVE and clip != ActionsStuff.PURSUIT:
		var keys: Array = BABY_STEP_CONTACTS if is_baby else WALK_STEP_NOTIFIES[clip]
		for key: Vector3 in keys:
			if phase < key.x and key.x <= end:
				return true
		return false
	var baby_stride := _has_source_baby_stride()
	var contacts: Array = ActionsStuff.BABY_CONTACTS if baby_stride else WALK_STEP_NOTIFIES[clip]
	var stride := ActionsStuff.BABY_STRIDE_SECONDS if baby_stride else ActionsStuff.STRIDE_SECONDS
	for contact: Vector3 in contacts:
		var next_step := contact.x + (floorf((phase - contact.x) / stride) + 1.0) * stride
		if next_step <= end:
			return true
	return false

func _emit_idle_audio(previous_phase: float, phase: float) -> void:
	var crossed := IDLE_AUDIO_NOTIFY_TIME > previous_phase and IDLE_AUDIO_NOTIFY_TIME <= phase
	if phase < previous_phase:
		crossed = IDLE_AUDIO_NOTIFY_TIME > previous_phase or IDLE_AUDIO_NOTIFY_TIME <= phase
	if crossed:
		_idle_audio_index += 1
		# Keep idle chance independent of the zombie's patrol and ragdoll draws.
		var roll := float(hash(Vector2i(_crowd_slot, _idle_audio_index))) / 4294967296.0
		if roll < IDLE_AUDIO_CHANCE:
			idle_audio.emit(combat_center())

func _emit_walk_step(clip: StringName, previous_phase: float) -> void:
	var phase := animation.current_animation_position
	var wrapped := phase < previous_phase
	if clip == ActionsStuff.MOVE or clip == ActionsStuff.PURSUIT:
		var end := phase + animation.current_animation_length if wrapped else phase
		var baby_stride := _has_source_baby_stride()
		var contacts: Array = ActionsStuff.BABY_CONTACTS if baby_stride else WALK_STEP_NOTIFIES[clip]
		var stride := ActionsStuff.BABY_STRIDE_SECONDS if baby_stride else ActionsStuff.STRIDE_SECONDS
		var size := 0.5 if is_baby and not baby_stride else 1.0
		for contact: Vector3 in contacts:
			var next_step := contact.x + (floorf((previous_phase - contact.x) / stride) + 1.0) * stride
			if next_step <= end:
				step_audio.emit(_source_step_point(contact, size))
		return
	var contacts: Array = BABY_STEP_CONTACTS if is_baby else WALK_STEP_NOTIFIES[clip]
	# The Baby contacts are exact 30 FPS keys stored in float32 vectors.
	# Apply the rounding tolerance to both bounds to avoid a late or repeated cue.
	var tolerance := BABY_STEP_PHASE_TOLERANCE if is_baby and is_instance_valid(_corpse_floor) else 0.0
	for contact: Vector3 in contacts:
		var after_previous := contact.x > previous_phase + tolerance
		var reached := contact.x <= phase + tolerance
		var crossed := (after_previous or reached) if wrapped else (after_previous and reached)
		if crossed:
			step_audio.emit(to_global(Vector3(contact.y, 0.0, contact.z)))

func _source_step_point(contact: Vector3, size: float) -> Vector3:
	# A&S supplies the beat and side. During turns and alert blends the actual
	# foot can be well behind its nominal position. Sample only on that beat.
	if is_instance_valid(_corpse_floor) and ragdoll != null:
		var rig := ragdoll.skeleton
		var leg := rig.find_bone(&"J_L_Leg" if contact.y > 0.0 else &"J_R_Leg")
		if leg >= 0:
			# The baby has no foot sockets, and the adult right leg has a
			# reversed bind axis. Project both rigid legs from the rest floor.
			var rest := rig.get_bone_global_rest(leg)
			var sole := rest.basis.inverse() * (Vector3.DOWN * rest.origin.y)
			var point := rig.global_transform * (rig.get_bone_global_pose(leg) * sole)
			point.y = global_position.y  # The Lab resolves the supporting surface.
			return point
	return to_global(Vector3(contact.y, 0.0, contact.z) * size)

func _has_source_baby_stride() -> bool:
	return is_baby and is_equal_approx(animation.current_animation_length, ActionsStuff.BABY_STRIDE_SECONDS)

func can_play_telegraph(serial: int) -> bool:
	return health > 0 and not is_queued_for_deletion() and telegraph_serial == serial \
		and _living_state(animation.current_animation) == ATTACK \
		and animation.current_animation_position < _attack_contact

func _target_on_platform() -> bool:
	# A brief landing on another zombie is not a terrain ledge.
	return target.is_on_floor() and (not target.has_method("has_ground_support") or target.has_ground_support())

func _in_melee_height(height_delta: float) -> bool:
	if height_delta <= _melee_reach:
		return true
	# On separate floors, each capsule can settle just off its support.
	# Only absorb contact slop at the authored vertical limit, never in flight.
	return height_delta <= _melee_reach + LAB_FLOOR_SLOP and is_instance_valid(_corpse_floor) \
		and is_on_floor() and _target_on_platform()

func _check_melee_contact() -> void:
	if target.get("is_dead") == true:
		return
	var offset := target.global_position - global_position
	if not _in_melee_height(absf(offset.y)):
		return
	offset.y = 0.0
	if offset.length_squared() > _melee_reach * _melee_reach or not _is_in_melee_cone(offset):
		return
	if _clear_sight_to(target.global_position):
		melee_audio.emit(combat_center(), true)
		melee_hit.emit(_melee_damage)

func _clear_sight_to(point: Vector3) -> bool:
	var origin := combat_center()
	var end := point + Vector3.UP * (HEIGHT * 0.5)
	# During sight loss, repeated rays usually still hit cover. Query the
	# live space directly so brief openings can still interrupt the timer.
	if (not _target_aggressive or _target_visible) and is_instance_valid(_corpse_floor) \
			and get_parent().has_living_crowd \
			and get_parent().can_skip_lab_sight_ray(origin, end):
		return true
	return _sight_ray_clear(origin, end)

func _sight_ray_clear(origin: Vector3, end: Vector3) -> bool:
	# The synchronous probe avoids allocating a hit dictionary per ray.
	# RayCast3D substitutes a downward ray for a zero target, so keep the
	# direct query for degenerate segments and actors outside the Lab.
	if is_instance_valid(lab_sight_probe) and origin != end:
		lab_sight_probe.global_position = origin
		lab_sight_probe.target_position = end - origin
		lab_sight_probe.force_raycast_update()
		return not lab_sight_probe.is_colliding()
	if _sight_ray == null:
		_sight_ray = PhysicsRayQueryParameters3D.new()
		_sight_ray.collision_mask = LEVEL_COLLISION_MASK
		_sight_ray.hit_from_inside = true
	_sight_ray.from = origin
	_sight_ray.to = end
	return get_world_3d().direct_space_state.intersect_ray(_sight_ray).is_empty()

func set_lab_sight_percent(percent: int) -> void:
	var base := BABY_SIGHT_RADIUS_SQUARED if is_baby else LAB_SIGHT_RADIUS_SQUARED
	var scale_factor := percent * 0.01
	_sight_radius_squared = base * scale_factor * scale_factor

func investigate_shot(origin: Vector3, shot_tick: int) -> void:
	# Lab rule: a hit gives the victim a direction to investigate, not sight.
	if health <= 0 or not is_instance_valid(_corpse_floor) or not origin.is_finite() \
			or not is_instance_valid(target) or target.get("is_dead") == true:
		return
	origin.y = global_position.y
	if not _target_visible and origin.is_equal_approx(global_position):
		return
	# The impact refreshes alertness now, but its location dates to release.
	# A later sighting or a faster second arrow may already have superseded it.
	var newer_shot := not _target_visible and shot_tick > _target_position_tick
	var redirect := newer_shot and (not _target_aggressive \
			or origin.distance_squared_to(_last_seen_position) > WALK_DESTINATION_MOVE_DISTANCE_SQUARED)
	if newer_shot:
		_target_position_tick = shot_tick
	_sight_state_seconds = 0.0
	if _target_aggressive and not redirect:
		return
	var newly_alerted := not _target_aggressive
	_target_aggressive = true
	_reset_roam()
	if redirect:
		_last_seen_position = origin
		_last_seen_travel = Vector3.ZERO
		_sighting_probe_attempted = true
	if newly_alerted and is_mossy:
		mossy_alert.emit(combat_center())

func _update_target_sight(delta: float, sample_ai: bool, position_now: Vector3, current_clip: StringName) -> void:
	if target.get("is_dead") == true:
		if _target_aggressive:
			_target_aggressive = false
			_reset_roam()
		_target_visible = false
		_elevated_sight_only = false
		_sight_state_seconds = 0.0
		return
	var point := target.global_position
	if position_now.distance_squared_to(point) > _sight_radius_squared:
		_target_visible = false
		_elevated_sight_only = false
		_sighting_probe = Vector3.INF
		_sighting_probe_attempted = true
	elif sample_ai or _target_visible != _target_aggressive or _needs_windup_sight(point, current_clip) \
			or _needs_approach_sight(point, position_now, current_clip, delta):
		# Once a transition starts, a brief change in cover must interrupt its clock.
		# Keep routine crowd checks staggered after the state stabilizes.
		_sample_target_sight(point)
	if _target_visible == _target_aggressive:
		_sight_state_seconds = 0.0
	else:
		var delay := LAB_SIGHT_LOSS_DELAY if _target_aggressive else _sight_delay
		_sight_state_seconds += delta
		if _sight_state_seconds >= delay - 0.000001:
			if _target_visible and _background_pose_seconds > 0.0:
				flush_lab_background_pose()
			_target_aggressive = _target_visible
			if is_mossy and _target_aggressive:
				mossy_alert.emit(combat_center())
			_sight_state_seconds = 0.0
			_reset_roam()

func _sample_target_sight(point: Vector3) -> void:
	var was_visible := _target_visible
	_target_visible = _clear_sight_to(point)
	_hold_ledge_sight = false
	_elevated_sight_only = not _target_visible and _can_see_elevated_head(point)
	_target_visible = _target_visible or _elevated_sight_only
	if _target_visible:
		_last_seen_travel = point - _last_seen_position if was_visible else Vector3.ZERO
		_last_seen_position = point
		_target_position_tick = Engine.get_physics_frames()
		if not was_visible:
			_sighting_probe = Vector3.INF
			_sighting_probe_attempted = false
	elif was_visible and _target_aggressive and not _chase_detour.is_finite() and is_on_floor():
		_try_vault_flank()

func _try_vault_flank() -> void:
	# Once, on losing sight of a running jump. Waiting for wall contact
	# first can spend the entire memory window running at the near face.
	var offset := _last_seen_position - global_position
	var heading := _last_seen_travel.slide(Vector3.UP)
	if offset.y <= _live_capsule.radius or heading.dot(offset) <= 0.0 or _corpse_floor.disabled:
		return
	var bounds := _corpse_floor.shape as BoxShape3D
	if bounds == null:
		return
	# Project only the observed crossing. Never sample the hidden player
	# to choose a side, extend sight memory or authorize a strike.
	offset.y = 0.0
	var center := combat_center()
	# Reuse the group's synchronous ray. Read its hit before any other probe.
	if not is_instance_valid(lab_sight_probe) or _sight_ray_clear(center, center + offset):
		return
	var body := lab_sight_probe.get_collider() as StaticBody3D
	var normal := lab_sight_probe.get_collision_normal()
	if body == null or heading.dot(normal) >= 0.0:
		return
	var owner_id := body.shape_find_owner(lab_sight_probe.get_collider_shape())
	var shape := body.shape_owner_get_owner(owner_id) as CollisionShape3D
	if shape == null:
		return
	var search := offset + heading.normalized() * LAB_SIGHTING_PROBE_DISTANCE
	var turn := _pass_box_edge(get_world_3d().direct_space_state, bounds, normal, search, shape, true)
	if turn.is_finite():
		_chase_detour = turn
		_chase_detour_time = LAB_SIGHT_LOSS_DELAY - _sight_state_seconds
		_chase_stalled_seconds = 0.0

func _can_see_elevated_head(point: Vector3) -> bool:
	var rise := point.y - global_position.y
	var eye_height := _body_height * LAB_ELEVATED_SIGHT_HEIGHT_RATIO
	# An adult chasing downhill may still see the player's head over the
	# lip. Use that sighting for a nearby landing, never for melee contact.
	if not is_baby and _target_aggressive and rise < -eye_height \
			and rise >= -LAB_LEDGE_HEIGHT - 2.0 * LAB_FLOOR_SLOP and is_on_floor() \
			and (point - global_position).slide(Vector3.UP).length_squared() <= _melee_reach * _melee_reach \
			and _target_on_platform():
		return _sight_ray_clear(global_position + Vector3.UP * eye_height,
			point + Vector3.UP * (HEIGHT * LAB_ELEVATED_SIGHT_HEIGHT_RATIO))
	var min_rise := _live_capsule.radius if is_baby else eye_height
	if rise <= min_rise or rise > LAB_LEDGE_HEIGHT + LAB_FLOOR_SLOP \
			or not is_instance_valid(_corpse_floor) or not is_on_floor() or not _target_on_platform():
		return false
	# Seeing a head above the ledge only informs the chase. Windup and
	# contact still require an unobstructed line to the player's torso.
	var eye := global_position + Vector3.UP * eye_height
	var head := point + Vector3.UP * (HEIGHT * LAB_ELEVATED_SIGHT_HEIGHT_RATIO)
	if not _sight_ray_clear(eye, head):
		return false
	# Advancing under a tall lip can hide the last visible part of a player.
	# Check only as far as we can move before the next sight sample.
	if rise > 1.0 + LAB_FLOOR_SLOP:
		var offset := (point - global_position).slide(Vector3.UP)
		# Stay alert within striking distance. A stationary capsule need not
		# touch the wall again each tick to prove the ledge still blocks it.
		if offset.length_squared() <= _melee_reach * _melee_reach:
			_hold_ledge_sight = true
		else:
			var hz := Engine.physics_ticks_per_second
			var stride := maxi(1, roundi(hz / LAB_CROWD_SIGHT_HZ)) if get_parent().has_living_crowd else 1
			var step := offset.move_toward(Vector3.ZERO, _melee_approach).limit_length(_chase_speed * stride / hz)
			_hold_ledge_sight = not _sight_ray_clear(eye + step, head)
	return true

func _needs_approach_sight(point: Vector3, position_now: Vector3, clip: StringName, delta: float) -> bool:
	# A cached destination can stop the chase between crowd sight samples.
	# Recheck cover only on the final approach step when the player is
	# already outside the stopping radius. Never steer to an unseen point.
	if not _target_visible or point == _last_seen_position:
		return false
	var cached := _last_seen_position - position_now
	var final_step := _melee_approach + maxf(MELEE_RANGE_TOLERANCE, _chase_speed * delta)
	if Vector2(cached.x, cached.z).length_squared() > final_step * final_step:
		return false
	var current := point - position_now
	var stop := _melee_approach + MELEE_RANGE_TOLERANCE
	return Vector2(current.x, current.z).length_squared() > stop * stop \
		and (clip in WALK_STEP_NOTIFIES or _living_state(clip) == IDLE)

func _needs_windup_sight(point: Vector3, current_clip: StringName) -> bool:
	if (current_clip != ATTACK and current_clip != ActionsStuff.ATTACK) \
			or animation.current_animation_position >= _attack_focus_end:
		return false
	# A moving target can sidestep or enter cover before the next crowd ray.
	# Check both positions so a return to the start is also sampled promptly.
	return _windup_target_has_moved(point) or _windup_target_has_moved(_last_seen_position)

func _windup_target_has_moved(point: Vector3) -> bool:
	var travel := point - _windup_target_start
	return Vector2(travel.x, travel.z).length_squared() > 0.0001

func _reset_roam() -> void:
	_roam_destination = Vector3.INF
	_roam_wait = LAB_ROAM_DELAY
	if not _target_aggressive:
		_schedule_roam_pause()
	_roam_blocked_seconds = 0.0
	_sighting_probe = Vector3.INF
	_partial_detour_origin = Vector3.INF
	_clear_chase_detour()

func _schedule_roam_pause() -> void:
	var variation := float(posmod(hash(Vector2i(_crowd_slot, _roam_pause_index)), 1024)) / 1023.0
	_roam_pause_index += 1
	_roam_wait = lerpf(0.85, 1.8, variation)

func _roam_velocity(delta: float, sample_ai: bool) -> Vector3:
	if not is_on_floor() or _corpse_floor.disabled:
		_play_loop(IDLE)
		return Vector3.ZERO
	if not _roam_destination.is_finite():
		_roam_wait = maxf(0.0, _roam_wait - delta)
		if sample_ai and _roam_wait <= 0.000001:
			_roam_destination = _pick_roam_destination()
			if not _roam_destination.is_finite():
				_reset_roam()
		if not _roam_destination.is_finite():
			_play_loop(IDLE)
			return Vector3.ZERO
	var offset := (_roam_destination - global_position).slide(Vector3.UP)
	var distance := offset.length()
	# A wall slide can have speed without making meaningful progress to the goal.
	var stalled := is_on_wall() and get_real_velocity().dot(offset) < MIN_WALL_PROGRESS_SPEED * distance
	_roam_blocked_seconds = _roam_blocked_seconds + delta if stalled else 0.0
	# The final capped step can round back to the previous world position.
	if distance <= LAB_WAYPOINT_ARRIVAL + LAB_WAYPOINT_ROUNDING or _roam_blocked_seconds >= LAB_WALL_STALL_TIME:
		_reset_roam()
		_play_loop(IDLE)
		return Vector3.ZERO
	_face_target(offset, delta)
	if stalled and _living_state(animation.current_animation) == IDLE:
		# Floor contact can flicker when the capsule is pinned at a wall.
		# Keep the resting pose until a movement retry produces a stride.
		_standing_while_blocked = true
	_play_gait()
	return offset * (minf(_roam_speed, (distance - LAB_WAYPOINT_ARRIVAL) / delta) / distance)

func _pick_roam_destination() -> Vector3:
	# Keep the capsule inside the flat Lab floor and test the body along
	# each proposed leg. A chest ray can clear low or narrow obstacles.
	var bounds := _corpse_floor.shape as BoxShape3D
	if bounds == null:
		return Vector3.INF
	var extent := bounds.size * 0.5 - Vector3.ONE * _live_capsule.radius
	var space := get_world_3d().direct_space_state
	_prepare_lab_path_sweep()
	for i in LAB_ROAM_ATTEMPTS:
		var angle := _roam_rng.randf_range(0.0, TAU)
		var radius := sqrt(_roam_rng.randf()) * LAB_ROAM_RADIUS
		var point := _roam_origin + Vector3(cos(angle), 0.0, sin(angle)) * radius
		var local := _corpse_floor.to_local(point)
		local.x = clampf(local.x, -extent.x, extent.x)
		local.z = clampf(local.z, -extent.z, extent.z)
		point = _corpse_floor.to_global(local)
		var travel := (point - global_position).slide(Vector3.UP)
		if travel.length_squared() <= 1.0:
			continue
		if _lab_path_fraction(space, travel) >= 1.0 and _lab_path_end_clear(space, travel):
			return point
	return Vector3.INF

func _prepare_lab_path_sweep(include_zombies := false) -> void:
	var floor := _corpse_floor.get_parent() as StaticBody3D
	var floor_body := floor.get_rid() if floor != null else RID()
	if _lab_path_sweep == null:
		_lab_path_sweep = PhysicsShapeQueryParameters3D.new()
		_lab_path_sweep.shape = _live_capsule
		_lab_path_sweep.exclude = [get_rid()]
	# Each chaser excludes itself and its supporting floor across route checks.
	if floor_body != _path_floor_body:
		_path_floor_body = floor_body
		_lab_path_sweep.exclude = [floor_body, get_rid()] if floor_body.is_valid() else [get_rid()]
	_lab_path_sweep.transform = Transform3D(Basis.IDENTITY, combat_center())
	_lab_path_sweep.collision_mask = LEVEL_COLLISION_MASK | (LIVING_ZOMBIE_LAYER if include_zombies else 0)

# Only skip terrain-only queries. The sweep already excludes the supporting
# floor, and the group invalidates its proof when extra geometry enters.
func _no_path_terrain() -> bool:
	return _path_floor_body.is_valid() and is_instance_valid(_corpse_floor) and get_parent().has_only_lab_floor(_corpse_floor)

func _lab_path_fraction(space: PhysicsDirectSpaceState3D, travel: Vector3) -> float:
	_lab_path_sweep.motion = travel
	var fractions := space.cast_motion(_lab_path_sweep)
	return 0.0 if fractions.is_empty() else fractions[0]

func _lab_path_end_clear(space: PhysicsDirectSpaceState3D, travel: Vector3) -> bool:
	var start := _lab_path_sweep.transform
	_lab_path_sweep.transform = start.translated(travel)
	var clear := space.intersect_shape(_lab_path_sweep, 1).is_empty()
	_lab_path_sweep.transform = start
	return clear

func _direct_approach_clear(space: PhysicsDirectSpaceState3D, approach: Vector3) -> bool:
	# A peer can release the endpoint without moving its body. Query the
	# current shapes first so a crowded endpoint still avoids a full cast.
	return _lab_path_end_clear(space, approach) and _lab_path_fraction(space, approach) >= 1.0 \
		and not _shortcut_enters_terrain(space, approach)

func _peer_overlaps_probe(peer: CharacterBody3D, center: Vector3, step: Vector3) -> bool:
	if peer == null or peer.get_script() != get_script() or peer.get_parent() != get_parent() \
			or (peer.collision_layer & _lab_path_sweep.collision_mask & LIVING_ZOMBIE_LAYER) == 0:
		return false
	# Match the live physics pose. Scene transforms can lead physics in a crowd tick.
	var rid := peer.get_rid()
	var pose: Transform3D = PhysicsServer3D.body_get_state(rid, PhysicsServer3D.BODY_STATE_TRANSFORM)
	if not pose.basis.y.is_equal_approx(Vector3.UP) or not pose.basis.is_conformal() \
			or not is_equal_approx(pose.basis.x.length_squared(), 1.0):
		return false
	var peer_capsule: Vector2 = peer.contact_capsule_dimensions()
	var offset := center - (pose.origin + Vector3.UP * (peer_capsule.x + peer_capsule.y))
	offset.y = maxf(0.0, absf(offset.y) - (_live_capsule.mid_height * 0.5 + peer_capsule.y))
	# Leave near-touching capsules to the physics query.
	var radius := _live_capsule.radius + peer_capsule.x
	if offset.length_squared() >= (radius - 0.015) ** 2:
		return false
	# A sweep ignores initial overlaps. Only reject a route early if the
	# blocker is separated at the start and penetrates well before 0.6 m.
	if (offset - step).length_squared() <= (radius + 0.001) ** 2:
		return false
	# Only trust the early rejection for the original, enabled capsule
	# at the tested offset. Otherwise let the full sweep decide.
	var collider := peer._live_collision as CollisionShape3D
	return is_instance_valid(collider) and not collider.disabled and collider.get_parent() == peer \
		and collider.shape == peer._live_capsule and PhysicsServer3D.body_get_shape_count(rid) == 1 \
		and PhysicsServer3D.body_get_shape(rid, 0) == collider.shape.get_rid() \
		and PhysicsServer3D.body_get_shape_transform(rid, 0) == Transform3D(
			Basis.IDENTITY, Vector3.UP * (peer._body_height * 0.5))

func _peer_closes_short_leg(space: PhysicsDirectSpaceState3D, travel: Vector3) -> bool:
	if not _blocked_walk:
		return false
	# Probe at 55.8 cm so a peer in the last part of the minimum leg
	# can reject it too. Leave 4.2 cm before the cutoff, in addition
	# to the penetration margin checked by _peer_overlaps_probe.
	var step := travel.limit_length(LAB_DETOUR_MIN_LENGTH * 0.93)
	if step.is_zero_approx():
		return false
	var start := _lab_path_sweep.transform
	var probe := start.translated(step)
	# Remember one possible blocker per cardinal direction, never a path
	# result. Check its live capsule against this exact origin and heading.
	var side := (0 if step.x < 0.0 else 1) if absf(step.x) > absf(step.z) else (2 if step.z < 0.0 else 3)
	if not _short_leg_peers.is_empty() and _short_leg_peers[side] != 0:
		var known := instance_from_id(_short_leg_peers[side]) as CharacterBody3D
		if _peer_overlaps_probe(known, probe.origin, step):
			return true
		_short_leg_peers[side] = 0
	_lab_path_sweep.transform = probe
	# Any one separating peer is sufficient, even in a packed corner.
	# If the first hit is inconclusive, the caller still sweeps the full leg.
	var hits := space.intersect_shape(_lab_path_sweep, 1)
	_lab_path_sweep.transform = start
	if hits.is_empty():
		return false
	var peer := hits[0].collider as CharacterBody3D
	if not _peer_overlaps_probe(peer, probe.origin, step):
		return false
	if _short_leg_peers.is_empty():
		_short_leg_peers.resize(4)
	_short_leg_peers[side] = hits[0].collider_id
	return true

func _clear_chase_detour() -> void:
	_chase_detour = Vector3.INF
	_chase_detour_next = Vector3.INF
	_chase_peer_shortcut_distance = 0.0
	_chase_detour_time = 0.0
	_chase_detour_wall_normal = Vector3.ZERO
	_peer_flank = false
	_wall_recheck_at_time_left = INF
	_chase_stalled_seconds = 0.0

func _chase_detour_velocity(offset: Vector3, target_distance: float, stop_distance: float,
		delta: float, sample_ai: bool) -> Vector3:
	var retry_stalled_detour := false
	if _chase_detour.is_finite():
		_chase_detour_time -= delta
		var travel := (_chase_detour - global_position).slide(Vector3.UP)
		var distance := travel.length()
		# The next leg was swept from the planned turn. Get closer to that
		# point before cutting back toward the blockers.
		var arrival_margin := LAB_RETREAT_TURN_ARRIVAL if _chase_detour_next.is_finite() else LAB_WAYPOINT_ARRIVAL
		if (_chase_detour_time > 0.0 and distance <= arrival_margin + LAB_WAYPOINT_ROUNDING
				and _chase_detour_next.is_finite()):
			var next := _chase_detour_next
			_chase_detour_next = Vector3.INF
			_chase_detour = _refresh_peer_turn(next, offset, stop_distance) if _target_visible else next
			if not _chase_detour.is_finite():
				_clear_chase_detour()
				return Vector3.ZERO
			_chase_detour_time = LAB_DETOUR_TIMEOUT
			_chase_stalled_seconds = 0.0
			travel = (_chase_detour - global_position).slide(Vector3.UP)
			distance = travel.length()
			arrival_margin = LAB_RETREAT_TURN_ARRIVAL if _chase_detour_next.is_finite() else LAB_WAYPOINT_ARRIVAL
		var stalled := is_on_wall() and get_real_velocity().dot(travel) < MIN_WALL_PROGRESS_SPEED * distance
		_chase_stalled_seconds = _chase_stalled_seconds + delta if stalled else 0.0
		retry_stalled_detour = _chase_stalled_seconds >= LAB_WALL_STALL_TIME
		if _chase_detour_time > 0.0 and distance > arrival_margin + LAB_WAYPOINT_ROUNDING and not retry_stalled_detour:
			var direct_clear := false
			if sample_ai:
				var space := get_world_3d().direct_space_state
				# Terrain and peers can both obstruct the shortcut while we detour.
				_prepare_lab_path_sweep(true)
				# Chase stops at the approach margin, even if the target's center
				# has no room for this zombie's capsule.
				var approach := offset.move_toward(Vector3.ZERO, stop_distance)
				direct_clear = _direct_approach_clear(space, approach)
				if not direct_clear and _peer_flank:
					direct_clear = _can_leave_peer_flank(space, travel, distance, offset, approach, stop_distance)
				if not direct_clear and distance <= _chase_peer_shortcut_distance \
						and _target_visible and not _chase_detour_next.is_finite():
					_chase_peer_shortcut_distance = 0.0
					travel = _try_peer_flank_shortcut(space, travel, offset, stop_distance)
					distance = travel.length()
				if not direct_clear and _reconsider_wall_detour(space, travel, offset, stop_distance):
					travel = (_chase_detour - global_position).slide(Vector3.UP)
					distance = travel.length()
			if not direct_clear:
				return travel * (minf(_chase_speed, (distance - arrival_margin) / delta) / distance)
			_partial_detour_origin = Vector3.INF
		_clear_chase_detour()

	# The offset uses the last confirmed sighting. Plan around a new
	# obstacle on that route while the target is still remembered.
	if not is_on_wall() or get_real_velocity().dot(offset) >= MIN_WALL_PROGRESS_SPEED * target_distance:
		_chase_stalled_seconds = 0.0
		return Vector3.ZERO
	# The direct approach is still blocked, so the elapsed stall can count toward a replacement.
	_chase_stalled_seconds = LAB_WALL_STALL_TIME if retry_stalled_detour else _chase_stalled_seconds + delta
	if not sample_ai or _chase_stalled_seconds < LAB_WALL_STALL_TIME:
		return Vector3.ZERO
	_chase_stalled_seconds = 0.0

	var bounds := _corpse_floor.shape as BoxShape3D
	if bounds == null:
		return Vector3.ZERO
	var first_blocker: CollisionObject3D
	var first_normal := Vector3.ZERO
	var peer_normal := Vector3.ZERO
	# Preserve the priority of each slide's main contact. A compound slide
	# may also hold the other peer or wall face needed to find a flank.
	var slides := get_slide_collision_count()
	var group := get_parent()
	var floor_body := _corpse_floor.get_parent()
	# Revisit only the span containing compound slides. A crowd pressed
	# against a single neighbour often has no secondary contact at all.
	var first_compound := slides
	var compound_end := 0
	for start_contact in 2:
		if start_contact == 1 and compound_end == 0:
			break
		var begin := 0 if start_contact == 0 else first_compound
		var end := slides if start_contact == 0 else compound_end
		for i in range(begin, end):
			var collision := get_slide_collision(i)
			var count := collision.get_collision_count()
			if start_contact == 0 and count > 1:
				first_compound = mini(first_compound, i)
				compound_end = i + 1
			var limit := mini(1, count) if start_contact == 0 else count
			for contact in range(start_contact, limit):
				# Floors and contacts facing away cannot obstruct this approach.
				var normal := collision.get_normal(contact).slide(Vector3.UP)
				if normal.dot(offset) >= -0.1:
					continue
				var obstacle := collision.get_collider(contact) as CollisionObject3D
				var living_blocker := obstacle is CharacterBody3D and obstacle.get_parent() == group \
					and (obstacle.collision_layer & LIVING_ZOMBIE_LAYER) != 0
				var fixed_blocker: bool = obstacle is StaticBody3D or (obstacle is RigidBody3D and obstacle.freeze)
				if (not fixed_blocker and not living_blocker) or obstacle == floor_body:
					continue
				var trying_second := first_blocker != null
				if trying_second:
					var first_is_peer := first_blocker is CharacterBody3D
					# While tracking a last sighting, a fixed wall may offer a
					# connected flank even if the main contact is with a peer.
					var allow_pair := (living_blocker or first_is_peer) if _target_visible else (fixed_blocker or not first_is_peer)
					if not allow_pair or (living_blocker and obstacle == first_blocker) \
							or normal.normalized().dot(first_normal) > 0.98:
						continue
				if living_blocker and peer_normal.is_zero_approx():
					peer_normal = normal
				var wall_shape := collision.get_collider_shape(contact) as CollisionShape3D if fixed_blocker else null
				_chase_detour = _find_contact_detour(bounds, normal, offset, stop_distance, fixed_blocker, wall_shape)
				if _chase_detour.is_finite():
					_chase_detour_time = LAB_DETOUR_TIMEOUT
					return (_chase_detour - global_position).slide(Vector3.UP).normalized() * _chase_speed
				if trying_second:
					var other_peer_normal := normal if living_blocker and first_blocker is CharacterBody3D else Vector3.ZERO
					return _back_out_from_peer(bounds, peer_normal, offset, stop_distance, other_peer_normal)
				first_blocker = obstacle
				first_normal = normal.normalized()
	return _back_out_from_peer(bounds, peer_normal, offset, stop_distance)

func _refresh_peer_turn(follow_on: Vector3, offset: Vector3, stop_distance: float) -> Vector3:
	# A peer can enter the flank while this zombie backs up to the turn.
	var space := get_world_3d().direct_space_state
	_prepare_lab_path_sweep(true)
	var travel := (follow_on - global_position).slide(Vector3.UP)
	var fraction := _lab_path_fraction(space, travel)
	var endpoint_clear := _lab_path_end_clear(space, travel)
	if fraction >= 1.0 and endpoint_clear:
		return follow_on

	var approach := offset.move_toward(Vector3.ZERO, stop_distance)
	if _direct_approach_clear(space, approach):
		return Vector3.INF
	# Motion casts ignore overlap at the start. A new flank must start
	# clear so it cannot plan through the capsule already touching us.
	if not _lab_path_end_clear(space, Vector3.ZERO):
		return follow_on

	var forward := travel.normalized()
	var short_leg := travel * fraction - forward * LAB_DETOUR_WALL_CLEARANCE
	if short_leg.dot(forward) >= LAB_DETOUR_MIN_LENGTH and _lab_path_end_clear(space, short_leg) \
			and _detour_reaches_approach(space, short_leg, offset, stop_distance, true):
		return global_position + short_leg

	var floor_box := _corpse_floor.shape as BoxShape3D
	if not endpoint_clear or floor_box == null:
		return follow_on
	# Keep the destination if a side step can reconnect to it and the
	# approach from there still clears the live capsules.
	var extent := floor_box.size * 0.5 - Vector3.ONE * _live_capsule.radius
	var lateral := forward.cross(Vector3.UP)
	if lateral.dot(offset) < 0.0:
		lateral = -lateral
	var start := _lab_path_sweep.transform
	for side in [lateral, -lateral]:
		for width in [LAB_PEER_RETREAT_LENGTH, LAB_PEER_RETREAT_LENGTH + _live_capsule.radius]:
			var shift := _detour_floor_travel(global_position, side * width, extent)
			if shift.length_squared() < LAB_DETOUR_MIN_LENGTH ** 2 \
					or _lab_path_fraction(space, shift) < 1.0 or not _lab_path_end_clear(space, shift):
				continue
			var next_leg := travel - shift
			_lab_path_sweep.transform = start.translated(shift)
			var open := _lab_path_fraction(space, next_leg) >= 1.0 \
				and _detour_reaches_approach(space, next_leg, offset - shift, stop_distance, true)
			_lab_path_sweep.transform = start
			if open:
				_chase_detour_next = follow_on
				return global_position + shift
	return follow_on


func _back_out_from_peer(bounds: BoxShape3D, normal: Vector3, offset: Vector3, stop_distance: float,
		other_peer_normal := Vector3.ZERO) -> Vector3:
	if normal.is_zero_approx() or not _target_visible:
		return Vector3.ZERO
	# When both sides are closed, only back out if the retreat connects to a
	# flank that can reach the melee approach around the current blockers.
	var space := get_world_3d().direct_space_state
	_chase_detour = _retreat_detour(space, bounds, normal, offset, stop_distance, INF, true)
	if not _chase_detour.is_finite() and not other_peer_normal.is_zero_approx():
		# Moving away from just one peer can aim the retreat into the other.
		var first := normal.normalized()
		var second := other_peer_normal.normalized()
		var away := (first + second).normalized()
		if away.dot(first) > 0.35 and away.dot(second) > 0.35:
			_chase_detour = _retreat_detour(space, bounds, away, offset, stop_distance, INF, true)
			if _chase_detour.is_finite():
				# Try once after following more than half of the lateral leg.
				_chase_peer_shortcut_distance = _chase_detour.distance_to(_chase_detour_next) * 0.45
	if not _chase_detour.is_finite():
		return Vector3.ZERO
	_chase_detour_time = LAB_DETOUR_TIMEOUT
	return (_chase_detour - global_position).slide(Vector3.UP).normalized() * _chase_speed

func _try_peer_flank_shortcut(space: PhysicsDirectSpaceState3D, flank: Vector3,
		target_offset: Vector3, stop_distance: float) -> Vector3:
	# From the current position, aim midway along the original approach.
	# Confirm both legs with the live capsule before replacing the flank.
	var approach := (target_offset - flank).move_toward(Vector3.ZERO, stop_distance) * 0.48
	var diagonal := flank + approach
	var distance := diagonal.length()
	if distance < LAB_DETOUR_MIN_LENGTH or distance > _chase_speed * LAB_DETOUR_TIMEOUT \
			or distance + 0.35 >= flank.length() + approach.length():
		return flank
	if not _lab_path_end_clear(space, diagonal) or not _lab_path_end_clear(space, Vector3.ZERO) \
			or _lab_path_fraction(space, diagonal) < 1.0 \
			or not _detour_reaches_approach(space, diagonal, target_offset, stop_distance, true):
		return flank
	_chase_detour = global_position + diagonal
	_chase_detour_time = LAB_DETOUR_TIMEOUT
	return diagonal

func _shortcut_enters_terrain(space: PhysicsDirectSpaceState3D, approach: Vector3) -> bool:
	if _no_path_terrain():
		return false
	# The cast ignores shapes overlapping its origin. Only reject a shortcut
	# that moves into an existing terrain contact, so a departing step can escape.
	var mask := _lab_path_sweep.collision_mask
	_lab_path_sweep.collision_mask = LEVEL_COLLISION_MASK
	var contacts := space.collide_shape(_lab_path_sweep)
	_lab_path_sweep.collision_mask = mask
	for i in range(0, contacts.size(), 2):
		var away := contacts[i + 1] - contacts[i]
		if away.dot(approach) < -0.000001:
			return true
	return false

func _find_contact_detour(bounds: BoxShape3D, normal: Vector3, offset: Vector3, stop_distance: float,
		fixed_blocker: bool, wall_shape: CollisionShape3D) -> Vector3:
	var space := get_world_3d().direct_space_state
	var packed_blocker: bool = not fixed_blocker and get_parent().has_living_crowd
	var waypoint := _choose_detour_waypoint(space, bounds, normal, offset, stop_distance, packed_blocker,
		fixed_blocker, LAB_DETOUR_LENGTH, Vector3.ZERO, wall_shape)
	if not fixed_blocker:
		if packed_blocker and _target_visible and waypoint.is_finite():
			_peer_flank = true
			_chase_detour_target = global_position + offset
		return waypoint
	if waypoint.is_finite():
		if not _chase_detour_next.is_finite():
			_chase_detour_wall_normal = normal.normalized()
			_chase_detour_target = global_position + offset
		return waypoint
	if not _target_visible:
		# Bound the extended search by the time left on the last sighting.
		var available := minf(LAB_DETOUR_TIMEOUT, LAB_SIGHT_LOSS_DELAY - _sight_state_seconds)
		var reach := _chase_speed * available
		if reach > LAB_DETOUR_LENGTH:
			waypoint = _choose_detour_waypoint(space, bounds, normal, offset, stop_distance, false, true, reach)
	if not waypoint.is_finite():
		var retreat_budget := INF if _target_visible else _chase_speed * (LAB_SIGHT_LOSS_DELAY - _sight_state_seconds)
		if retreat_budget > 2.0 * LAB_DETOUR_MIN_LENGTH:
			waypoint = _retreat_detour(space, bounds, normal, offset, stop_distance, retreat_budget)
	return waypoint

func _can_leave_peer_flank(space: PhysicsDirectSpaceState3D, travel: Vector3, distance: float,
		offset: Vector3, approach: Vector3, stop_distance: float) -> bool:
	# A full approach can still end inside the front rank after the player
	# crosses behind us. Don't finish a long leg away from a visible target
	# if a full flank length is already open in the new direction.
	if not _target_visible or distance < LAB_DETOUR_MIN_LENGTH or travel.dot(offset) >= 0.0 \
			or approach.length_squared() <= LAB_DETOUR_LENGTH ** 2:
		return false
	var observed_shift := global_position + offset - _chase_detour_target
	if observed_shift.dot(travel) >= -distance * LAB_DETOUR_MIN_LENGTH:
		return false
	# Casts can ignore an initial overlap. Check both ends with live peers,
	# then require terrain clearance all the way to the melee approach.
	var lane := approach.limit_length(LAB_DETOUR_LENGTH)
	return _lab_path_fraction(space, lane) >= 1.0 and _lab_path_end_clear(space, lane) \
		and _lab_path_end_clear(space, Vector3.ZERO) \
		and _detour_reaches_approach(space, Vector3.ZERO, offset, stop_distance)

func _reconsider_wall_detour(space: PhysicsDirectSpaceState3D, travel: Vector3,
		offset: Vector3, stop_distance: float) -> bool:
	if not _target_visible or _chase_detour_wall_normal.is_zero_approx() \
			or _chase_detour_time > _wall_recheck_at_time_left:
		return false
	# Keep the current flank for small movements and while the target remains on that side.
	var lateral := _chase_detour_wall_normal.cross(Vector3.UP)
	var along_route := lateral * signf(travel.dot(lateral))
	var target_position := global_position + offset
	if (offset.dot(along_route) >= 0.0
			or (target_position - _chase_detour_target).dot(along_route) > -LAB_DETOUR_MIN_LENGTH):
		return false
	if _detour_reaches_approach(space, travel, offset, stop_distance):
		_chase_detour_target = target_position
		_wall_recheck_at_time_left = INF
		return false
	var bounds := _corpse_floor.shape as BoxShape3D
	if bounds == null:
		return false
	var waypoint := _choose_detour_waypoint(space, bounds, _chase_detour_wall_normal,
		offset, stop_distance, false, true, LAB_DETOUR_LENGTH, -along_route)
	if not waypoint.is_finite():
		# A chaser already moving along the wall may need a longer leg to reach the opposite edge.
		var reach := minf(_chase_speed * LAB_DETOUR_TIMEOUT, LAB_DETOUR_LENGTH + 2.0 * LAB_DETOUR_MIN_LENGTH)
		if reach > LAB_DETOUR_LENGTH:
			waypoint = _choose_detour_waypoint(space, bounds, _chase_detour_wall_normal,
				offset, stop_distance, false, true, reach, -along_route)
	if not waypoint.is_finite():
		# A peer may leave the alternate flank. Keep the last checked target
		# until a route connects, and pace retries with the current route clock.
		_wall_recheck_at_time_left = _chase_detour_time - LAB_WALL_RECHECK_INTERVAL
		return false
	_chase_detour_target = target_position
	_wall_recheck_at_time_left = INF
	_chase_detour = waypoint
	_chase_detour_time = LAB_DETOUR_TIMEOUT
	_chase_stalled_seconds = 0.0
	return true

func _choose_detour_waypoint(space: PhysicsDirectSpaceState3D, bounds: BoxShape3D, normal: Vector3,
		target_offset: Vector3, stop_distance: float, packed_blocker: bool, fixed_blocker: bool,
		search_distance := LAB_DETOUR_LENGTH, required_direction := Vector3.ZERO, wall_shape: CollisionShape3D = null) -> Vector3:
	_prepare_lab_path_sweep(true)
	# Open a small gap beside the wall before testing the two legs.
	# A shape cast can omit contacts already touching its start.
	var extent := bounds.size * 0.5 - Vector3.ONE * _live_capsule.radius
	var clearance := normal.normalized() * LAB_DETOUR_WALL_CLEARANCE
	var clear_origin := _corpse_floor.to_local(global_position + clearance)
	if absf(clear_origin.x) > extent.x or absf(clear_origin.z) > extent.z \
			or not _lab_path_end_clear(space, clearance):
		clearance = Vector3.ZERO
	_lab_path_sweep.transform = _lab_path_sweep.transform.translated(clearance)
	var origin := global_position + clearance
	var lateral := normal.cross(Vector3.UP).normalized()
	if _crowd_slot % 2 != 0:
		lateral = -lateral
	var best := Vector3.INF
	var min_distance := LAB_DETOUR_MIN_LENGTH * LAB_DETOUR_MIN_LENGTH
	var best_distance := min_distance
	var best_remaining := INF
	var best_route_length := INF
	var best_connects := false
	var approach := target_offset - clearance
	var inspect_exit := fixed_blocker and _target_visible and get_parent().get_child_count() > 1
	for direction in [lateral, -lateral]:
		if direction.dot(required_direction) < 0.0:
			continue
		var travel := _detour_floor_travel(origin, direction * search_distance, extent)
		var max_distance := travel.length_squared()
		# A sweep can only shorten this leg. Keep the earlier connected leg on a tie.
		if max_distance <= min_distance or (best_connects and not fixed_blocker and max_distance <= best_distance):
			continue
		# A short cast can report a hit while grazing the peer we are
		# walking around, even with a clear full sweep and endpoint.
		# Only reject confirmed deep overlaps before sweeping the actual leg.
		if packed_blocker and _peer_closes_short_leg(space, travel):
			continue
		travel *= _lab_path_fraction(space, travel)
		var distance := travel.length_squared()
		if distance <= min_distance or (best_connects and not fixed_blocker and distance <= best_distance):
			continue
		var remaining := 0.0
		var route_length := 0.0
		if fixed_blocker:
			remaining = (approach - travel).length_squared()
			route_length = sqrt(distance) + maxf(0.0, sqrt(remaining) - stop_distance)
			# Test a second endpoint and approach only if they can improve a connected route.
			if best_connects and (route_length >= best_route_length or is_equal_approx(route_length, best_route_length)):
				continue
		if not _lab_path_end_clear(space, travel):
			continue
		var connects := _detour_reaches_approach(space, travel, approach, stop_distance)
		var better_leg := distance > best_distance
		if fixed_blocker and connects:
			if inspect_exit and _wall_detour_exit_blocked(space, travel, approach, stop_distance):
				route_length += LAB_BLOCKED_WALL_EXIT_COST
			better_leg = route_length < best_route_length
		elif fixed_blocker and is_equal_approx(distance, best_distance):
			# Equal partial legs favor the side that leaves less distance to the target.
			better_leg = remaining < best_remaining and not is_equal_approx(remaining, best_remaining)
		# Only initial searches with fresh sight can commit to a partial flank.
		if (connects or (required_direction.is_zero_approx() and _target_visible)) and ((connects and not best_connects)
				or (connects == best_connects and better_leg)):
			best = origin + travel
			best_distance = distance
			best_remaining = remaining
			best_route_length = route_length
			best_connects = connects
	if not fixed_blocker or search_distance != LAB_DETOUR_LENGTH:
		return best
	if best_connects:
		_partial_detour_origin = Vector3.INF
		return best
	if _target_visible and wall_shape != null:
		var turn := _pass_box_edge(space, bounds, normal, target_offset, wall_shape)
		if turn.is_finite():
			_partial_detour_origin = Vector3.INF
			return turn
	if not best.is_finite():
		return best
	# A partial leg can return the zombie to the same corner. Give a repeated
	# attempt its full reachable distance while keeping the same swept checks.
	var target_position := global_position + target_offset
	var revisits := _partial_detour_origin.distance_squared_to(global_position) <= LAB_WAYPOINT_ARRIVAL ** 2 \
		and _partial_detour_target.distance_squared_to(target_position) <= LAB_WAYPOINT_ARRIVAL ** 2
	_partial_detour_origin = global_position
	_partial_detour_target = target_position
	var reachable_length := _chase_speed * LAB_DETOUR_TIMEOUT
	if revisits and reachable_length > search_distance:
		var longer := _choose_detour_waypoint(space, bounds, normal, target_offset,
			stop_distance, packed_blocker, fixed_blocker, reachable_length)
		if longer.is_finite() and longer.distance_squared_to(global_position) > best.distance_squared_to(global_position):
			return longer
	return best

func _pass_box_edge(space: PhysicsDirectSpaceState3D, bounds: BoxShape3D, normal: Vector3,
		target_offset: Vector3, wall_shape: CollisionShape3D, vault := false) -> Vector3:
	var wall := wall_shape.shape as BoxShape3D
	var pose := wall_shape.global_transform
	if wall == null or not pose.basis.y.is_equal_approx(Vector3.UP) or not pose.basis.is_conformal():
		return Vector3.INF
	var to_wall := pose.affine_inverse()
	var local_start := to_wall * global_position
	var face := (to_wall.basis * normal).normalized()
	var depth := 0 if absf(face.x) > absf(face.z) else 2
	var side := 2 - depth
	var near_sign := signf(face[depth])
	var half := wall.size * 0.5
	var target_in_wall := local_start + to_wall.basis * target_offset
	if absf(face[depth]) < 0.99 or local_start[depth] * near_sign < half[depth] \
			or target_in_wall[depth] * near_sign >= -half[depth]:
		return Vector3.INF

	# When a direct approach from either flank is blocked by a second wall,
	# first cross the current edge, then plan again from the space beyond it.
	_prepare_lab_path_sweep(true)
	var start := _lab_path_sweep.transform
	var extent := bounds.size * 0.5 - Vector3.ONE * _live_capsule.radius
	var clearance := _live_capsule.radius + LAB_DETOUR_WALL_CLEARANCE
	var max_leg := _chase_speed * (LAB_SIGHT_LOSS_DELAY - _sight_state_seconds if vault else LAB_DETOUR_TIMEOUT)
	var best_turn := Vector3.INF
	var best_exit := Vector3.INF
	var best_cost := INF
	# Approach diagonally from a distance. Preserve the sidestep for a
	# chaser already touching the wall, and split equal vault routes.
	var turn_depth := half[depth] + clearance
	if not vault:
		turn_depth = maxf(absf(local_start[depth]), turn_depth)
	var first_side := 1.0 if vault and _crowd_slot % 2 != 0 else -1.0
	for direction: float in [first_side, -first_side]:
		var turn := local_start
		turn[side] = direction * (half[side] + clearance)
		turn[depth] = near_sign * turn_depth
		var exit := turn
		exit[depth] = -near_sign * (half[depth] + clearance + LAB_WAYPOINT_ARRIVAL)
		var approach := (pose * turn - global_position).slide(Vector3.UP)
		var passage := (pose.basis * (exit - turn)).slide(Vector3.UP)
		var finish := approach + passage
		var approach_length := approach.length()
		var passage_length := passage.length()
		if vault and approach_length + clearance >= max_leg:
			continue
		var cost := approach_length + passage_length + (target_offset - finish).length()
		if cost >= best_cost or approach_length <= LAB_RETREAT_TURN_ARRIVAL \
				or approach_length >= max_leg or passage_length >= max_leg:
			continue
		# A blocked endpoint already rules out this full-length leg.
		if not _detour_floor_travel(global_position, finish, extent).is_equal_approx(finish) \
				or not _detour_floor_travel(global_position, approach, extent).is_equal_approx(approach) \
				or not _lab_path_end_clear(space, approach) or _lab_path_fraction(space, approach) < 1.0:
			continue
		_lab_path_sweep.transform = start.translated(approach)
		var clear := _lab_path_end_clear(space, passage) and _lab_path_fraction(space, passage) >= 1.0
		_lab_path_sweep.transform = start
		if clear:
			best_turn = global_position + approach
			best_exit = global_position + finish
			best_cost = cost
	if best_turn.is_finite():
		_chase_detour_next = best_exit
	return best_turn


func _detour_floor_travel(origin: Vector3, travel: Vector3, extent: Vector3) -> Vector3:
	var local := _corpse_floor.to_local(origin + travel)
	local.x = clampf(local.x, -extent.x, extent.x)
	local.z = clampf(local.z, -extent.z, extent.z)
	return (_corpse_floor.to_global(local) - origin).slide(Vector3.UP)

func _retreat_detour(space: PhysicsDirectSpaceState3D, bounds: BoxShape3D, normal: Vector3,
		target_offset: Vector3, stop_distance: float, distance_budget: float, include_peers := false) -> Vector3:
	# The two legs must fit in the remaining sight-loss window when following a
	# remembered target. Both still require a checked connection to its approach.
	_prepare_lab_path_sweep(true)
	var extent := bounds.size * 0.5 - Vector3.ONE * _live_capsule.radius
	var retreat_limit := LAB_PEER_RETREAT_LENGTH if include_peers else LAB_DETOUR_LENGTH
	var retreat_distance := minf(retreat_limit, distance_budget - LAB_DETOUR_MIN_LENGTH)
	var retreat := _detour_floor_travel(global_position, normal.normalized() * retreat_distance, extent)
	if include_peers and get_parent().has_living_crowd and _peer_closes_short_leg(space, retreat):
		return Vector3.INF
	retreat *= _lab_path_fraction(space, retreat)
	if retreat.length_squared() <= LAB_DETOUR_MIN_LENGTH ** 2 or not _lab_path_end_clear(space, retreat):
		return Vector3.INF
	var start := _lab_path_sweep.transform
	_lab_path_sweep.transform = start.translated(retreat)
	var origin := global_position + retreat
	var lateral := normal.cross(Vector3.UP).normalized()
	if _crowd_slot % 2 != 0:
		lateral = -lateral
	var approach := target_offset - retreat
	var best := Vector3.INF
	var best_length := INF
	var side_distance := minf(_chase_speed * LAB_DETOUR_TIMEOUT, LAB_DETOUR_LENGTH * 1.5)
	side_distance = minf(side_distance, distance_budget - retreat.length())
	for direction in [lateral, -lateral]:
		var travel := _detour_floor_travel(origin, direction * side_distance, extent)
		travel *= _lab_path_fraction(space, travel)
		if travel.length_squared() <= LAB_DETOUR_MIN_LENGTH ** 2:
			continue
		var length := travel.length() + maxf(0.0, (approach - travel).length() - stop_distance)
		if length >= best_length or is_equal_approx(length, best_length) or not _lab_path_end_clear(space, travel):
			continue
		if _detour_reaches_approach(space, travel, approach, stop_distance, include_peers):
			best = origin + travel
			best_length = length
	_lab_path_sweep.transform = start
	if best.is_finite():
		_chase_detour_next = best
		return origin
	return Vector3.INF

func _detour_reaches_approach(space: PhysicsDirectSpaceState3D, detour: Vector3,
		target_offset: Vector3, stop_distance: float, include_peers := false) -> bool:
	var approach := target_offset - detour
	var distance := approach.length()
	if distance <= stop_distance or (not include_peers and _no_path_terrain()):
		return true
	approach *= (distance - stop_distance) / distance
	var start := _lab_path_sweep.transform
	var mask := _lab_path_sweep.collision_mask
	# Ordinary detours test the remainder against terrain. A retreat from a
	# crowd pocket needs an approach that also clears the current peers.
	_lab_path_sweep.transform = start.translated(detour)
	var clear: bool
	if include_peers:
		# Crowded melee endpoints often rule out the entire approach.
		clear = _lab_path_end_clear(space, approach) and _lab_path_fraction(space, approach) >= 1.0
	else:
		_lab_path_sweep.collision_mask = LEVEL_COLLISION_MASK
		clear = _lab_path_fraction(space, approach) >= 1.0 and _lab_path_end_clear(space, approach)
	_lab_path_sweep.transform = start
	_lab_path_sweep.collision_mask = mask
	return clear

func _wall_detour_exit_blocked(space: PhysicsDirectSpaceState3D, detour: Vector3,
		target_offset: Vector3, stop_distance: float) -> bool:
	# A peer just around a corner can block the turn even when both terrain legs are clear.
	if not _wall_exit_has_peer(space, detour, target_offset, stop_distance):
		return false
	# A long lateral leg can pass a usable earlier turn. Find that turn against
	# terrain first, then check the nearby parts of the exit for live capsules.
	var near_turn := detour.move_toward(Vector3.ZERO, LAB_DETOUR_MIN_LENGTH * 3.0)
	var clear_turn := detour
	for step in 4:
		var middle := near_turn.lerp(clear_turn, 0.5)
		if _detour_reaches_approach(space, middle, target_offset, stop_distance):
			clear_turn = middle
		else:
			near_turn = middle
	for turn: Vector3 in [clear_turn, clear_turn.move_toward(detour, 0.25)]:
		if _lab_path_end_clear(space, turn) and not _wall_exit_has_peer(space, turn, target_offset, stop_distance):
			return false
	return true

func _wall_exit_has_peer(space: PhysicsDirectSpaceState3D, detour: Vector3,
		target_offset: Vector3, stop_distance: float) -> bool:
	# A crowd at the far end of the approach should not veto the turn.
	var exit := (target_offset - detour).move_toward(Vector3.ZERO, stop_distance).limit_length(LAB_WALL_EXIT_PROBE_DISTANCE)
	if exit.is_zero_approx():
		return false
	var start := _lab_path_sweep.transform
	var mask := _lab_path_sweep.collision_mask
	_lab_path_sweep.transform = start.translated(detour)
	_lab_path_sweep.collision_mask = LIVING_ZOMBIE_LAYER
	var blocked := _lab_path_fraction(space, exit) < 1.0 or not _lab_path_end_clear(space, exit)
	_lab_path_sweep.transform = start
	_lab_path_sweep.collision_mask = mask
	return blocked

func _is_in_melee_cone(planar_offset: Vector3) -> bool:
	return global_basis.z.dot(planar_offset) >= planar_offset.length() * MELEE_HALF_ANGLE_COS

# A flank can end facing away from the target. Shorten the first
# returning steps until the body catches up with the chosen path.
func _peer_return_velocity(travel: Vector3, turning: bool) -> Vector3:
	var alignment := global_basis.z.dot(travel.normalized())
	if alignment >= 0.70 or (not turning and alignment >= -0.28):
		return travel
	_peer_pivot = true
	return travel * lerpf(0.14, 1.0, smoothstep(-0.55, 0.70, alignment))

func _face_target(offset: Vector3, delta: float) -> void:
	if Vector2(offset.x, offset.z).length_squared() > 0.0001:
		var current_rotation := rotation
		var next_rotation := current_rotation
		next_rotation.y = lerp_angle(current_rotation.y, atan2(offset.x, offset.z), minf(delta * 10.0, 1.0))
		# A body motion can change the basis without changing the reported Euler angle.
		# Only skip the write if Godot would rebuild the same local basis.
		if next_rotation.y != current_rotation.y or not is_instance_valid(_corpse_floor) \
				or basis != Basis.from_euler(next_rotation, rotation_order) * Basis.from_scale(scale):
			rotation = next_rotation

func _try_sighting_probe() -> void:
	_sighting_probe_attempted = true
	var heading := _last_seen_travel.slide(Vector3.UP)
	var bounds := _corpse_floor.shape as BoxShape3D
	if heading.is_zero_approx() or bounds == null or not _corpse_floor.global_basis.y.is_equal_approx(Vector3.UP):
		return
	# Inspect a short continuation of the visible movement. The remembered
	# point and its expiry stay independent of the search destination.
	var point := _last_seen_position + heading.normalized() * LAB_SIGHTING_PROBE_DISTANCE
	var travel := (point - global_position).slide(Vector3.UP)
	var budget := _chase_speed * (LAB_SIGHT_LOSS_DELAY - _sight_state_seconds)
	var extent := bounds.size * 0.5 - Vector3.ONE * _live_capsule.radius
	travel = _detour_floor_travel(global_position, travel.limit_length(budget), extent)
	var space := get_world_3d().direct_space_state
	_prepare_lab_path_sweep(true)
	travel *= _lab_path_fraction(space, travel)
	if travel.length_squared() > LAB_WAYPOINT_ARRIVAL ** 2 and _lab_path_end_clear(space, travel):
		_clear_chase_detour()
		_sighting_probe = global_position + travel

func _step_down_velocity(point: Vector3, delta: float) -> Vector3:
	var tick := Engine.get_physics_frames()
	if tick >= _drop_retry_at and (is_on_floor() or is_on_wall()):
		# Only widen a continuously blocked approach. Coming back to the
		# ledge after losing sight starts with the nearest landings again.
		var retry := tick == _drop_retry_at and not _drop_point.is_finite()
		_drop_retry_at = tick + ceili(Engine.physics_ticks_per_second * LAB_WALL_RECHECK_INTERVAL)
		_drop_retries = _drop_retries + 1 if retry else 0
		_drop_point = _find_step_down(point, retry)
		_clear_chase_detour()
	return _drop_velocity(delta)

func _drop_velocity(delta: float) -> Vector3:
	if not _drop_point.is_finite():
		return Vector3.ZERO
	var offset := (_drop_point - global_position).slide(Vector3.UP)
	return _limit_lab_pursuit_to_floor((offset / delta).limit_length(_chase_speed), delta)

func _on_living_support() -> bool:
	# A queued walker can reuse a confirmed terrain contact until its
	# next move_and_slide. Never cache a peer or the snap ray fallback.
	if _skipped_blocked_step and _terrain_slide:
		return false
	var normal := get_floor_normal()
	for i in get_slide_collision_count():
		var hit := get_slide_collision(i)
		for j in hit.get_collision_count():
			if hit.get_normal(j).dot(normal) > 0.999:
				if hit.get_collider(j) is CharacterBody3D:
					return true
				_terrain_slide = true
				return false
	# Floor snapping can yield a normal without a slide contact. Check the
	# terrain along the lower capsule's contact normal before winding up.
	var radius := _live_capsule.radius
	var center := global_position + Vector3.UP * radius
	return _sight_ray_clear(center, center - normal * (radius + 0.04))

func _player_clearance() -> float:
	var body := target.get_node_or_null(^"BodyCollision") as CollisionShape3D
	var capsule := body.shape as CapsuleShape3D if body != null else null
	return _live_capsule.radius + capsule.radius if capsule != null else 0.0

func _step_off_peer(offset: Vector3, delta: float) -> Vector3:
	var slide := get_floor_normal().slide(Vector3.UP)
	if slide.length_squared() < 0.01:
		slide = -offset if offset.length_squared() > 0.000001 else global_basis.x
	# Between rounded supports the downhill direction can repeatedly turn
	# back into the crowd. Favor the outside after one continuous retry
	# interval, still respecting the wall tangent below.
	var tick := Engine.get_physics_frames()
	_peer_slide_seconds = _peer_slide_seconds + delta if tick == _last_peer_slide_tick + 1 else delta
	_last_peer_slide_tick = tick
	if _peer_slide_seconds > LAB_WALL_RECHECK_INTERVAL and offset.length_squared() > 0.000001:
		slide = -offset.normalized()
	elif slide.dot(offset) > 0.0:
		if offset.distance_to(slide.normalized() * _live_capsule.radius) < _player_clearance():
			# Sliding straight off a neighbor can wedge the player against
			# the riser. Keep the downhill side, but pass beside the player.
			var tangent := offset.cross(Vector3.UP).normalized()
			slide = tangent if slide.dot(tangent) >= 0.0 else -tangent
	if is_on_wall():
		var wall := get_wall_normal().slide(Vector3.UP).normalized()
		if slide.dot(wall) < 0.0:
			slide = wall.cross(Vector3.UP)
			if slide.dot(offset) > 0.0:
				slide = -slide
	# Carry the slide past the curved contact. Steering back to the player
	# on the first airborne tick can put us right back on the same head.
	slide = slide.normalized()
	_drop_point = global_position + slide * _live_capsule.radius
	_face_target(offset, delta)
	_play_gait()
	return _limit_lab_pursuit_to_floor(slide * LAB_ROAM_SPEED, delta)

func _find_step_down(point: Vector3, retry: bool) -> Vector3:
	var separation := (global_position - point).slide(Vector3.UP)
	var forward := -separation.normalized()
	var side := forward.cross(Vector3.UP) * (1.0 if _crowd_slot % 2 else -1.0)
	# A clear landing can still send us across the head of a player
	# running back under the lip. Reconsider after the next sighting.
	var clearance_sq := _player_clearance() ** 2 if _last_seen_travel.dot(separation) > 0.0 else 0.0
	var check_path := clearance_sq > 0.0 and separation.length_squared() > clearance_sq
	var space := get_world_3d().direct_space_state
	_prepare_lab_path_sweep(true)
	# Clear the sloped contact of the capsule on a lip for the horizontal
	# sweep only. Actual movement still uses move_and_slide and gravity.
	var start := _lab_path_sweep.transform.translated(Vector3.UP * 0.01)
	var blockers := _lab_path_sweep.collision_mask | target.collision_layer
	var down := Vector3.DOWN * (global_position.y - point.y)
	var close := _melee_approach * 0.75
	var offsets: Array[Vector3] = [-forward * close, side * close, -side * close]
	if retry:
		# Leave one body width beside each occupied landing.
		var flank := side * (close + _live_capsule.radius * 2.0)
		offsets.append(flank)
		offsets.append(-flank)
		# At an oblique lip, the player-centered flank can land on a peer.
		# Sidestep even when directly above the player's shoulder, where
		# waiting on the lip can block their takeoff. Keep all shaft checks.
		if separation.length_squared() <= _melee_approach * _melee_approach and not is_on_wall():
			offsets.append(separation + flank)
			offsets.append(separation - flank)
			# Allow the first wave to clear before using a diagonal exit
			# from directly overhead in a narrow corridor.
			if _drop_retries >= 4 and separation.length_squared() <= _player_clearance() ** 2:
				offsets.append((forward + side) * close)
				offsets.append((forward - side) * close)
	for index in offsets.size():
		if check_path:
			var nearest := Geometry3D.get_closest_point_to_segment(Vector3.ZERO, separation, offsets[index])
			if nearest.length_squared() < clearance_sq:
				continue
		var destination := point + offsets[index]
		var travel := (destination - global_position).slide(Vector3.UP)
		_lab_path_sweep.transform = start
		_lab_path_sweep.collision_mask = blockers
		# Most attempts in a crowd fail at the landing. Reject them before
		# spending two capsule sweeps on the approach and the descent.
		if not _lab_path_end_clear(space, travel + down) or _lab_path_fraction(space, travel) < 1.0:
			continue
		_lab_path_sweep.transform = start.translated(travel)
		if not _lab_path_end_clear(space, Vector3.ZERO) or _lab_path_fraction(space, down) < 1.0:
			continue
		if index >= 3:
			# Don't drop behind a wall just because the shaft is clear.
			# Living neighbors can move or be skirted on the lower floor.
			_lab_path_sweep.transform = _lab_path_sweep.transform.translated(down)
			_lab_path_sweep.collision_mask = LEVEL_COLLISION_MASK
			if index >= 7:
				# Reserve diagonal approaches for constricted terrain. In open
				# space they funnel several chasers through the same head.
				var center := point.lerp(destination, 0.5) + Vector3.UP * _live_capsule.radius
				var lateral := offsets[index].cross(Vector3.UP).normalized() * _melee_approach
				if _sight_ray_clear(center - lateral, center + lateral):
					continue
			if _lab_path_fraction(space, point - destination) < 1.0:
				continue
		# A clear shaft still needs solid terrain at the player's elevation.
		if not _sight_ray_clear(destination + Vector3.UP * 0.04, destination - Vector3.UP * 0.04):
			return destination
	return Vector3.INF

func _chase_velocity(delta: float, in_lab: bool, sample_ai: bool,
		position_now: Vector3, current_clip: StringName) -> Vector3:
	var turning := _peer_pivot
	_peer_pivot = false
	var clip := _living_state(current_clip)
	if clip == SPAWN or clip == ATTACK or clip == STAGGER:
		return Vector3.ZERO
	if in_lab and not _target_aggressive:
		return _roam_velocity(delta, sample_ai)
	if not in_lab and target.get("is_dead") == true:
		_play_loop(IDLE)
		return Vector3.ZERO
	var target_visible := not in_lab or _target_visible
	var point := _last_seen_position if in_lab else target.global_position
	var offset := point - position_now
	var height_delta := absf(offset.y)
	offset.y = 0.0
	var distance := offset.length()
	var stop_distance := _melee_approach if target_visible else LAB_LAST_SEEN_STOP_DISTANCE
	var in_approach_range := distance <= stop_distance + MELEE_RANGE_TOLERANCE
	var needs_approach := not in_approach_range and not (in_lab and _elevated_sight_only and _hold_ledge_sight)
	var melee_from_riser := false
	# Most of the crowd pursues on level ground. A pending landing must
	# still be resolved even on the tick that the heights line up.
	if height_delta > LAB_FLOOR_SLOP or _drop_point.is_finite():
		var drop := position_now.y - point.y
		# A wall can hide the player halfway down. Resolve unstable footing
		# before pathing towards the last sighting, even beyond melee reach.
		if in_lab and not target_visible and drop > _live_capsule.radius:
			if is_on_floor() and _on_living_support():
				return _step_off_peer(offset, delta)
			if not is_on_floor() and _drop_point.is_finite() and velocity.y <= 0.0:
				return _drop_velocity(delta)
		if in_lab and drop > LAB_FLOOR_SLOP and target_visible and distance <= _melee_reach:
			if is_on_floor() and drop > _live_capsule.radius and _on_living_support():
				return _step_off_peer(offset, delta)
			if not is_on_floor() and (_drop_point.is_finite() or (velocity.y <= 0.0 \
					and in_approach_range and _target_on_platform())):
				# Finish crossing to the landing before winding up a strike.
				_face_target(offset, delta)
				_play_loop(IDLE)
				return _drop_velocity(delta)
		# Allow contact slop at both ends of a two-block descent. Keep the
		# stricter vertical reach check for windup and damage.
		# Finish a committed descent even when the torso briefly clears the
		# rim within the adult's two-block vertical reach.
		var follow_down := not is_baby and (_elevated_sight_only or _drop_point.is_finite()) \
				and drop > _body_height * LAB_ELEVATED_SIGHT_HEIGHT_RATIO
		if in_lab and target_visible and in_approach_range \
				and drop <= LAB_LEDGE_HEIGHT + 2.0 * LAB_FLOOR_SLOP \
				and (follow_down or (drop > _melee_reach and not _in_melee_height(height_delta))) \
				and _target_on_platform():
			var step := _step_down_velocity(point, delta)
			if not step.is_zero_approx():
				_face_target(step, delta)
				_play_gait()
				return step
		elif _drop_point.is_finite():
			_drop_point = Vector3.INF
		# A riser can block the preferred approach distance while the target
		# above it is already inside the authored attack range.
		if in_lab and target_visible and needs_approach \
			and drop < -_live_capsule.radius and _in_melee_height(height_delta) \
			and distance <= _melee_reach and _terrain_blocks_melee_approach(offset, distance):
			melee_from_riser = not _elevated_sight_only
			needs_approach = false
	if in_lab and not target_visible and is_on_floor() and not _corpse_floor.disabled:
		if not needs_approach and sample_ai and not _sighting_probe_attempted:
			_try_sighting_probe()
		if _sighting_probe.is_finite():
			_face_target(_last_seen_travel, delta)
			var search := (_sighting_probe - global_position).slide(Vector3.UP)
			if search.length_squared() <= LAB_WAYPOINT_ARRIVAL ** 2:
				_play_loop(IDLE)
				return Vector3.ZERO
			_play_gait()
			return _limit_lab_pursuit_to_floor((search / delta).limit_length(_chase_speed), delta)
	var returning := _peer_flank or turning
	var grounded_lab_approach := in_lab and needs_approach and is_on_floor() and not _corpse_floor.disabled
	if grounded_lab_approach:
		var detour := _chase_detour_velocity(offset, distance, stop_distance, delta, sample_ai)
		if not detour.is_zero_approx():
			_face_target(detour, delta)
			_play_gait()
			return detour
	elif in_lab:
		_clear_chase_detour()
	_face_target(offset, delta)
	if needs_approach:
		var direction := offset / distance if grounded_lab_approach else offset.normalized()
		var travel := direction * minf(_chase_speed, (distance - stop_distance) / delta)
		if grounded_lab_approach:
			travel = _limit_lab_pursuit_to_floor(travel, delta)
			# Ending a flank beyond sight still requires a turn toward the
			# last sighting. Keep the short pivot stride until facing catches up.
			if returning:
				travel = _peer_return_velocity(travel, turning)
		if travel.is_zero_approx():
			_play_loop(IDLE)
		else:
			_play_gait()
		return travel
	# Complete the approach turn before locking the swing's heading.
	if target_visible and (not in_lab or not _elevated_sight_only) and _attack_cooldown <= 0.0 and _in_melee_height(height_delta) \
			and _is_in_melee_cone(offset):
		var target_position := target.global_position
		if in_lab and (not sample_ai or melee_from_riser) \
				and not _confirm_windup_target(target_position, melee_from_riser):
			_play_loop(IDLE)
			return Vector3.ZERO
		_windup_target_start = target_position
		_windup_tracking_target = false
		flush_lab_background_pose()
		_play_transition(_living_clip(ATTACK), 0.1)
		_attack_cooldown = MELEE_COOLDOWN
		telegraph_serial += 1
		melee_audio.emit(combat_center(), false)
	else:
		_play_loop(IDLE)
	return Vector3.ZERO

func _limit_lab_pursuit_to_floor(travel: Vector3, delta: float) -> Vector3:
	var floor_box := _corpse_floor.shape as BoxShape3D
	if floor_box == null or not _corpse_floor.global_basis.y.is_equal_approx(Vector3.UP):
		return travel
	var extent := floor_box.size * 0.5 - Vector3.ONE * _live_capsule.radius
	var end := _corpse_floor.to_local(global_position + travel * delta)
	if absf(end.x) <= extent.x and absf(end.z) <= extent.z:
		return travel
	# Steer back toward supported ground when a capsule slides beyond the inset.
	end.x = clampf(end.x, -extent.x, extent.x)
	end.z = clampf(end.z, -extent.z, extent.z)
	var endpoint := _corpse_floor.to_global(end)
	if endpoint.is_equal_approx(global_position):
		return Vector3.ZERO
	return ((endpoint - global_position) / delta).limit_length(travel.length())

func _terrain_blocks_melee_approach(offset: Vector3, distance: float) -> bool:
	if not is_on_floor() or not is_on_wall() \
			or get_real_velocity().dot(offset) >= MIN_WALL_PROGRESS_SPEED * distance:
		return false
	for index in get_slide_collision_count():
		var collision := get_slide_collision(index)
		for contact in collision.get_collision_count():
			var blocker := collision.get_collider(contact)
			if not (blocker is StaticBody3D or (blocker is RigidBody3D and blocker.freeze)):
				continue
			if collision.get_normal(contact).slide(Vector3.UP).dot(offset) < -0.1:
				return true
	return false

func _confirm_windup_target(point: Vector3, melee_from_riser: bool) -> bool:
	# Crowd sight runs on a staggered clock. The current target must still
	# be in reach and in front before this tick can commit the windup.
	var offset := point - global_position
	if not _in_melee_height(absf(offset.y)):
		return false
	offset.y = 0.0
	var start_range := _melee_reach if melee_from_riser else _melee_approach + MELEE_RANGE_TOLERANCE
	if offset.length_squared() > start_range ** 2 or not _is_in_melee_cone(offset):
		return false
	_sample_target_sight(point)
	return _target_visible and not _elevated_sight_only

func _living_state(clip: StringName) -> StringName:
	return LIVING_STATES.get(clip, clip)

func _living_clip(clip: StringName) -> StringName:
	if actions_stuff_animation and _actions_has_idle:
		match clip:
			IDLE:
				if _actions_has_alert and (is_baby or _target_aggressive):
					return ActionsStuff.ALERT
				return ActionsStuff.IDLE
			SPAWN: return ActionsStuff.SPAWN
			ATTACK: return ActionsStuff.ATTACK
			STAGGER: return ActionsStuff.STAGGER
	return clip

static func is_alert_loop(clip: StringName) -> bool:
	return clip == ActionsStuff.ALERT or clip == ActionsStuff.ALERT_SETTLED

func _swap_alert_loop(clip: StringName) -> void:
	var phase := animation.current_animation_position
	animation.play(clip, 0.0)
	animation.seek(phase)

func _play_transition(clip: StringName, blend: float, speed := 1.0) -> void:
	if _background_sample_seconds > 0.0 and _prior_loop_clip != &"" and animation.current_animation == _prior_loop_clip:
		# A lethal hit on the first blended tick needs the outgoing pose.
		# The controller may already have turned or moved since that step.
		flush_lab_background_pose()
		ragdoll.sample(_background_sample_seconds, false, _prior_loop_world)
		_background_sample_seconds = 0.0
	# Restore all outgoing channels for the blend into MD2 or another A&S
	# motion. Stay on the full clip past the longest blend before switching.
	if animation.current_animation == ActionsStuff.ALERT_SETTLED:
		_swap_alert_loop(ActionsStuff.ALERT)
	_alert_blend_left = 0.25 if clip == ActionsStuff.ALERT and _standing_while_blocked else INF
	_loop_blend_left = blend if _is_background_loop(clip, false) else 0.0
	_prior_loop_clip = &""
	animation.play(clip, blend, speed)

func _play_loop(clip: StringName) -> void:
	if actions_stuff_animation and not is_on_floor() and _is_air_clip(animation.assigned_animation):
		return
	var previous := animation.current_animation
	var finished := animation.assigned_animation if previous.is_empty() else &""
	clip = _living_clip(clip)
	if clip == ActionsStuff.ALERT and previous == ActionsStuff.ALERT_SETTLED:
		return
	if clip == ActionsStuff.ALERT and _actions_has_alert_enter:
		if (previous == ActionsStuff.ALERT_ENTER or (is_baby and finished == ActionsStuff.SPAWN)
				or (not is_baby and (previous == ActionsStuff.IDLE or previous == ActionsStuff.MOVE))):
			clip = ActionsStuff.ALERT_ENTER
	elif clip == ActionsStuff.IDLE and _actions_has_alert_exit:
		if is_alert_loop(previous) or previous == ActionsStuff.PURSUIT or previous == ActionsStuff.ALERT_EXIT:
			clip = ActionsStuff.ALERT_EXIT
	if previous != clip:
		flush_lab_background_pose()
		_play_transition(clip, LIVING_LOOP_BLEND)
		# Keep the authored gesture and breathing phase across clip boundaries.
		if ((finished == ActionsStuff.SPAWN and clip == ActionsStuff.ALERT_ENTER)
				or (finished == ActionsStuff.ALERT_ENTER and clip == ActionsStuff.ALERT)
				or (finished == ActionsStuff.ALERT_EXIT and clip == ActionsStuff.IDLE)):
			var phase := fposmod(animation.get_animation(finished).length, animation.current_animation_length)
			animation.seek(phase)
		elif clip == ActionsStuff.ALERT and _standing_while_blocked and _target_aggressive \
				and (previous == ActionsStuff.PURSUIT or previous == ActionsStuff.MOVE):
			# Keep breathing through short steps in a queue. Stagger the first
			# breath per actor without consuming the gameplay RNG or seeking the
			# arm-raise, attack, or footstep clips.
			if _first_blocked_alert_tick < 0:
				_first_blocked_alert_tick = _blocked_stride_tick
			var period := animation.current_animation_length
			var offset := float(posmod(hash(Vector2i(_crowd_slot, 31)), 4096)) / 4096.0
			var elapsed := float(_blocked_stride_tick - _first_blocked_alert_tick) / Engine.physics_ticks_per_second
			animation.seek(fposmod(elapsed + offset * period, period))

func _play_gait() -> void:
	_gait_requested = true
	if _standing_while_blocked:
		return
	var clip := _walk_clip
	if actions_stuff_animation and _actions_has_move:
		clip = ActionsStuff.MOVE
		if _target_aggressive and _actions_has_pursuit:
			clip = ActionsStuff.PURSUIT
	elif expressive_gait:
		clip = Gait.RUN if _target_aggressive else Gait.WALK
	var previous := animation.current_animation
	if clip == previous:
		return
	flush_lab_background_pose()
	if ((clip == ActionsStuff.MOVE and previous == ActionsStuff.PURSUIT)
			or (clip == ActionsStuff.PURSUIT and previous == ActionsStuff.MOVE)):
		# The source walk and pursuit have the same leg keys every 0.75 s.
		var phase := fposmod(animation.current_animation_position, ActionsStuff.STRIDE_SECONDS)
		_play_transition(clip, 0.13)
		animation.seek(phase)
		return
	if (clip in [ActionsStuff.MOVE, ActionsStuff.PURSUIT] or previous in [ActionsStuff.MOVE, ActionsStuff.PURSUIT]
			or previous not in WALK_STEP_NOTIFIES or not (expressive_gait or Gait.is_gait(previous))):
		_play_loop(clip)
		return
	# Match the leading foot on live switches and on patrol/pursuit transitions.
	var progress := animation.current_animation_position / animation.current_animation_length
	var phase := fposmod(progress - Gait.plant_phase(previous) + Gait.plant_phase(clip), 1.0)
	_play_transition(clip, 0.13)
	animation.seek(phase * animation.current_animation_length)

func _update_stalled_gait(delta: float, was_grounded: bool, travel := Vector3.ZERO) -> void:
	_release_stride_left = maxf(0.0, _release_stride_left - delta)
	var grounded := is_on_floor()
	var air_clip := _is_air_clip(animation.assigned_animation)
	if _gait_requested and not grounded and was_grounded and is_on_wall() and not air_clip:
		var vertical_step := get_position_delta().y
		# The solver can also correct a capsule upward from slight penetration.
		# Keep the pose timer if that correction ends within the floor margin.
		if absf(vertical_step) <= safe_margin or (vertical_step > 0.0 and is_instance_valid(_corpse_floor) \
				and not _corpse_floor.disabled and (collision_mask & LEVEL_COLLISION_MASK) != 0 \
				and _within_flat_floor_margin()):
			# A packed side slide can miss support on alternating ticks. Count
			# planted time here, but only switch clips on confirmed support.
			if _stalled_gait_seconds > 0.0 and _target_aggressive and not _standing_while_blocked \
					and (animation.current_animation == ActionsStuff.PURSUIT or animation.current_animation == ActionsStuff.MOVE) \
					and is_instance_valid(_corpse_floor) and not _corpse_floor.disabled \
					and (collision_mask & LEVEL_COLLISION_MASK) != 0 and get_parent().has_living_crowd \
					and get_real_velocity().length_squared() < STALLED_GAIT_CLEAR_SPEED_SQUARED \
					and _within_flat_floor_margin(0.005):
				_stalled_gait_seconds += delta
			return
	if not _gait_requested or not grounded or air_clip:
		_stalled_gait_seconds = 0.0
		_stalled_gait_anchor = Vector2.INF
		_standing_while_blocked = false
		_blocked_stride_clip = &""
		_release_stride_left = 0.0
		return
	var motion := get_real_velocity()
	var current := global_position
	var point := Vector2(current.x, current.z)
	if not _stalled_gait_anchor.is_finite():
		_stalled_gait_anchor = point
	if not _skipped_blocked_step and is_on_wall() \
			and motion.dot(travel) < -MIN_WALL_PROGRESS_SPEED * travel.length():
		# A contact can push the capsule backward while the zombie is trying to
		# move forward. Rebase the anchor so that displacement cannot restart its gait.
		_stalled_gait_anchor = point
	# Small collision corrections can report motion for one tick while the
	# capsule stays in place. Require net travel or an unobstructed stride.
	var on_wall := is_on_wall()
	var planar_speed_squared := Vector2(motion.x, motion.z).length_squared()
	var clear_stride := not on_wall and planar_speed_squared >= STALLED_GAIT_CLEAR_SPEED_SQUARED
	if _blast_restart_left > 0.0 and not on_wall and motion.dot(travel) > 0.0:
		# The first free step of the acceleration ramp can be below 0.5 m/s.
		clear_stride = true
	var moving := not _skipped_blocked_step and (clear_stride
		or point.distance_squared_to(_stalled_gait_anchor) >= STALLED_GAIT_TRAVEL_SQUARED)
	if moving and on_wall:
		var heading := Vector2(travel.x, travel.z)
		if (point - _stalled_gait_anchor).dot(heading) < -safe_margin * heading.length():
			# Slow pressure can build up a step's worth of retreat across ticks.
			_stalled_gait_anchor = point
			moving = false
	if moving:
		if clear_stride and _stalled_gait_seconds >= STALLED_GAIT_RELEASE_MIN_PAUSE:
			_release_stride_left = STALLED_GAIT_RELEASE_TURN_TIME
		_stalled_gait_seconds = 0.0
		_stalled_gait_anchor = point
		if _standing_while_blocked:
			_standing_while_blocked = false
			_play_gait()
			# A short queue at a wall should not restart every actor on the same
			# foot. Restore before sampling this tick's step contact interval.
			if _blocked_stride_clip != &"" and animation.current_animation == _blocked_stride_clip:
				var wait_ticks := Engine.get_physics_frames() - _blocked_stride_tick
				var window := LAB_MD2_STEP_MEMORY if _blocked_stride_clip in WALK_CLIPS else animation.current_animation_length
				if wait_ticks < window * Engine.physics_ticks_per_second:
					animation.seek(_blocked_stride_phase)
			_blocked_stride_clip = &""
		return
	if _standing_while_blocked:
		if not animation.is_playing():
			_play_loop(IDLE)
		return
	_stalled_gait_seconds += delta
	# A side collision with no progress confirms the stop before the
	# general stall timeout. The movement retry continues through the blend.
	var idle_delay := STALLED_GAIT_IDLE_DELAY
	if _blocked_walk and _skipped_blocked_step:
		idle_delay = DEFERRED_GAIT_IDLE_DELAY
	elif on_wall and _stationary_gait_phase >= 0.0 and _target_aggressive \
			and get_parent().has_living_crowd and (planar_speed_squared <= STEP_MIN_SPEED_SQUARED \
			or (planar_speed_squared < STALLED_GAIT_CLEAR_SPEED_SQUARED and motion.dot(global_basis.z) <= 0.0 \
				and motion.dot(travel) <= MIN_WALL_PROGRESS_SPEED * travel.length()) \
			or motion.dot(travel) < -MIN_WALL_PROGRESS_SPEED * travel.length()):
		# Sideways pressure can clear _blocked_walk without advancing the
		# planted A&S stride along the facing or requested travel direction.
		idle_delay = DEFERRED_GAIT_IDLE_DELAY
	elif _blocked_walk:
		idle_delay = BLOCKED_GAIT_IDLE_DELAY
		if _blocking_zombie_id != 0 and get_parent().has_living_crowd \
				and planar_speed_squared <= STEP_MIN_SPEED_SQUARED:
			# A planted zombie in the rear ranks can settle before its next retry.
			var target_position := target.global_position
			var target_point := Vector2(target_position.x, target_position.z)
			if point.distance_squared_to(target_point) >= PACKED_GAIT_ALERT_DISTANCE_SQUARED:
				idle_delay = DEFERRED_GAIT_IDLE_DELAY
	elif not on_wall and _target_aggressive and planar_speed_squared < BLOCKED_WALK_MAX_SPEED_SQUARED \
			and travel.length_squared() >= STALLED_GAIT_CLEAR_SPEED_SQUARED:
		# A pursuit step can be pinned even when no wall contact is reported.
		idle_delay = BLOCKED_GAIT_IDLE_DELAY
	elif on_wall and planar_speed_squared < BLOCKED_WALK_MAX_SPEED_SQUARED and not get_parent().has_living_crowd:
		# Small groups never defer movement retries, but a planted capsule can
		# still hold its stride against a wall or another zombie.
		idle_delay = BLOCKED_GAIT_IDLE_DELAY
	if _stalled_gait_seconds >= idle_delay:
		# Keep the blocked movement retries active while the visible pose settles.
		_standing_while_blocked = true
		var clip := animation.current_animation
		if clip == ActionsStuff.MOVE or clip == ActionsStuff.PURSUIT or clip in WALK_CLIPS:
			flush_lab_background_pose()
			_blocked_stride_clip = clip
			_blocked_stride_phase = animation.current_animation_position
			_blocked_stride_tick = Engine.get_physics_frames()
		_play_loop(IDLE)

func _is_air_clip(clip: StringName) -> bool:
	return clip == ActionsStuff.JUMP or clip == ActionsStuff.FALL

func _update_air_animation(travel: Vector3) -> void:
	if not actions_stuff_animation or not _actions_has_fall:
		return
	# The assigned clip still identifies the held pose after a long fall.
	var current := animation.assigned_animation
	if is_on_floor():
		if _is_air_clip(current):
			if actions_stuff_landing != null:
				_actions_landing_time = 0.0
			if travel.is_zero_approx():
				_play_loop(IDLE)
			else:
				_play_gait()
		return
	var living := _living_state(animation.current_animation)
	if living == ATTACK or living == SPAWN or living == STAGGER:
		return
	var next := current
	if velocity.y < -0.5:
		next = ActionsStuff.FALL
	elif velocity.y > 0.5 and current != ActionsStuff.FALL:
		next = ActionsStuff.JUMP
	if next != current:
		flush_lab_background_pose()
		_play_transition(next, 0.16 if next == ActionsStuff.FALL else 0.24)

func _advance_landing(delta: float) -> void:
	if not actions_stuff_animation or not is_on_floor():
		_actions_landing_time = -1.0
		return
	actions_stuff_landing.clear_floor(ragdoll.skeleton, _landing_support_plane())
	_actions_landing_time += delta
	var time := _actions_landing_time - ActionsStuff.LANDING_DELAY
	if time >= actions_stuff_landing.duration:
		_actions_landing_time = -1.0
	elif time >= 0.0:
		actions_stuff_landing.apply(ragdoll.skeleton, time)

func _landing_support_plane() -> Plane:
	var normal := get_floor_normal()
	for i in get_slide_collision_count():
		var collision := get_slide_collision(i)
		for contact in collision.get_collision_count():
			if collision.get_normal(contact).dot(normal) > 0.999:
				return Plane(normal, collision.get_position(contact))
	return Plane(normal, global_position)

func take_hit(amount: int, direction: Vector3, launch_impulse: Vector2 = DEFAULT_DEATH_IMPULSE,
		stagger: float = MAX_POISE, knockback_strength: float = 500.0, death_strike := DeathStrike.GROUND,
		push_duration := 0.0, flash_peak := 1.0, defer_visuals := false,
		blast_contact := false) -> Dictionary:
	if health <= 0 or amount <= 0:
		return {}
	_batch_tick = -10
	if _batch_shift != Vector2.ZERO or _ledge_shift != Vector2.ZERO or _previous_peer_shift != Vector2.ZERO or _peer_shift != Vector2.ZERO:
		_batch_shift = Vector2.ZERO
		_previous_peer_shift = Vector2.ZERO
		_peer_shift = Vector2.ZERO
		_clear_ledge_shift()
	flush_lab_background_pose()
	# The camera can already have presented the pose while its physics sample is still pending.
	if _background_sample_seconds > 0.0:
		ragdoll.sample(_background_sample_seconds)
		_background_sample_seconds = 0.0
	_blocked_walk = false
	health = maxi(0, health - amount)
	_hit_index += 1
	direction.y = 0.0
	direction = direction.normalized()
	var origin := _feedback.damage_number_origin()
	var visual := {}
	if defer_visuals:
		visual = {"amount": amount, "remaining": health, "index": _hit_index, "origin": origin, "peak": flash_peak}
	else:
		_feedback.show_hit(amount, health, max_health, _hit_index, origin)
		if flash_peak > 0.0:
			show_hit_flash(flash_peak)
	if health <= 0:
		if _prior_loop_clip != &"" and animation.current_animation == _prior_loop_clip:
			ragdoll.restore_prior_loop_pose(animation, _prior_loop_phase, _prior_loop_world, _prior_loop_step)
		_death_direction = direction
		_death_strength = knockback_strength
		_death_strike = death_strike
		if is_instance_valid(_corpse_floor):
			var group := get_parent()
			var mass_multiplier: float = group.ragdoll_mass_multiplier
			_death_damping_multiplier = group.ragdoll_damping_multiplier
			ragdoll.joint_span_multiplier = group.ragdoll_joint_span_multiplier
			if mass_multiplier != 1.0:
				if _death_reference_mass <= 0.0:
					_death_reference_mass = _unscaled_launch_mass()
				for body: PhysicalBone3D in _corpse_bones:
					body.mass *= mass_multiplier
		if is_instance_valid(_corpse_floor) and animation.current_animation == SPAWN:
			# The source spawn clip scales J_Hip to 1%. The ragdoll's authored
			# colliders and joint frames require the full-size skeleton.
			animation.play(IDLE, 0.0)
			animation.advance(0.0)
			ragdoll.sample_count = 0
		animation.pause()
		# A Lab follower can move again in this very tick. Retire the living
		# capsule before it can block a slide or wake a stale queue contact.
		# The separate ragdoll bodies keep their own terrain-only masks.
		if is_instance_valid(_corpse_floor):
			collision_layer = 0
			collision_mask = 0
		else:
			set_deferred("collision_layer", 0)
			set_deferred("collision_mask", 0)
	elif stagger > 0.0:
		_peer_pivot = false
		_blast_restart_left = 0.0
		_graze_stride = Vector3.ZERO
		_blast_push_tick = Engine.get_physics_frames() if blast_contact else -1
		_knockback = direction * launch_impulse.x / (80.0 * _knockback_resistance)
		_knockback_deceleration = KNOCKBACK_DECELERATION
		if not _knockback.is_zero_approx():
			var lock_weight := 1.0
			if push_duration > 0.0:
				# Fit the push time while retaining the strength-derived open-floor travel.
				var speed := _knockback.length()
				if blast_contact:
					# A graze adds a short radial slip to the existing stride.
					# Normalize baby travel so the same exposure interrupts both gaits equally.
					var entry_speed := speed / BABY_DEATH_LAUNCH_SCALE if is_baby else speed
					var reach := entry_speed * entry_speed / (2.0 * KNOCKBACK_DECELERATION)
					lock_weight = smoothstep(0.075, 0.24, reach)
					# Initial speed is twice travel / duration. Easing duration
					# with the control lock made weaker grazes launch faster.
					var duration_weight := clampf(inverse_lerp(0.075, 0.24, reach), 0.0, 1.0)
					push_duration = lerpf(0.13, push_duration, duration_weight)
				var scale := speed / (KNOCKBACK_DECELERATION * push_duration)
				_knockback *= scale
				if blast_contact and lock_weight > 0.0:
					# Feet absorb some chase momentum. Cap it relative to the push
					# so a fast runner at the edge cannot reverse the blast.
					var carry := get_real_velocity().slide(Vector3.UP) * 0.5
					_knockback += carry.limit_length(minf(1.5, speed * scale * 0.25)) * lock_weight
				_knockback_deceleration = _knockback.length() / push_duration if blast_contact else speed * scale / push_duration
			_knockback_control_left = maxf(_knockback_control_left, KNOCKBACK_CONTROL_LOCK * lock_weight)
		if blast_contact and is_instance_valid(_corpse_floor) and _knockback_control_left >= LIVING_LOOP_BLEND:
			_blast_restart_left = BLAST_RESTART_TIME
		_poise -= stagger
		_poise_recovery_wait = POISE_RECOVERY_DELAY
		if _poise <= 0.0:
			_poise = _max_poise
			if _living_state(animation.current_animation) != STAGGER:
				var clip := _living_clip(STAGGER)
				if clip == STAGGER:
					animation.stop(true)
				var clip_duration := animation.get_animation(clip).length
				_play_transition(clip, 0.0 if clip == STAGGER else 0.12, clip_duration / STAGGER_DURATION)
		elif _knockback_control_left > 0.0 and animation.current_animation in WALK_STEP_NOTIFIES:
			# Preserve foot phase when pursuit resumes before an idle blend can finish.
			if not blast_contact or _knockback_control_left >= LIVING_LOOP_BLEND:
				_play_loop(IDLE)
			elif is_instance_valid(_corpse_floor) and _target_aggressive and is_on_floor():
				# A graze keeps the stride. Centre a linear speed recovery on
				# control release, conserving lost travel on a straight chase.
				# If hit time clips the ramp, its missing area is triangular.
				_graze_stride = get_real_velocity().slide(Vector3.UP).limit_length(_chase_speed)
				var half := minf(_knockback_control_left, 0.5 * BLAST_RESTART_TIME)
				_blast_restart_left = sqrt(2.0 * BLAST_RESTART_TIME * half) - half
	return visual

func show_deferred_hit(visual: Dictionary, number_opacity := 1.0, short_number := false) -> void:
	var anchor: Vector3 = visual.get("splash_anchor", combat_center() if short_number else Vector3.INF)
	_feedback.show_hit(visual.amount, visual.remaining, max_health, visual.index, visual.origin,
		visual.get("splash", false), number_opacity, anchor, short_number)
	if visual.peak > 0.0:
		show_hit_flash(visual.peak)

func sync_hit_health() -> void:
	_feedback.show_hit_health(health, max_health, _hit_index)

func show_hit_flash(flash_peak: float) -> void:
	if _lab_fade_skin != null and _mesh.material_override == _lab_fade_skin:
		return
	if _flash_left <= 0.0:
		if _lab_flash_skin != null:
			_mesh.material_override = _lab_flash_skin
			# The normalized Mobile buffer clips the old overlay before blending.
			_mesh.set_instance_shader_parameter(&"flash_red", 3.2 if get_viewport().use_hdr_2d else 2.0)
		else:
			_mesh.material_overlay = _flash_material
	# Several hits can arrive before one frame. Display the strongest of them.
	_flash_peak = maxf(_flash_peak, flash_peak) if _flash_pending else flash_peak
	_mesh.set_instance_shader_parameter("hit_flash", _flash_peak)
	_flash_left = HIT_FLASH_DURATION
	_flash_pending = true
	set_process(true)

func restore_lab_simulator() -> void:
	if ragdoll != null and ragdoll.simulator != null and ragdoll.simulator.top_level:
		ragdoll.simulator.top_level = false
		ragdoll.simulator.transform = Transform3D.IDENTITY

func _unscaled_launch_mass() -> float:
	var total := 0.0
	for bone: PhysicalBone3D in _corpse_bones:
		total += bone.mass
	return total

# Supply only nearby verified stone faces. The shader folds soft foliage
# after skinning so it follows the interpolated head without adding rigid mass.
func _update_moss_wall(at: Vector3) -> void:
	var bounds: Array[AABB] = get_parent().lab_ragdoll_terrain_bounds(_corpse_floor)
	# Layout 4 has at most three overlapping reaches (two walls + the step).
	# Preserve fixture order when distances cross, and skip all empty slots.
	var count := 0
	for i in range(1, bounds.size()):
		var box := bounds[i]
		var separation := at - at.clamp(box.position, box.end)
		var distance := separation.length_squared()
		if distance >= 0.95 * 0.95 or distance < 0.000001 or separation.y < 0.0:
			continue
		# At a lip this rotates continuously between the side and top.
		# Only upward-facing caps exist, so the shader can reconstruct Y.
		var normal := separation / sqrt(distance)
		var c := box.get_center()
		var h := box.size * 0.5
		_set_moss_plane(count, Vector4(c.x, c.y, c.z, normal.x), Vector4(h.x, h.y, h.z, normal.z))
		count += 1
		if count == MOSS_CENTERS.size():
			break
	for i in range(count, _moss_count):
		_set_moss_plane(i, Vector4.ZERO, Vector4.ZERO)
	_moss_count = count
	# The validated base floor includes a 1 cm broad-phase margin.
	var on_floor := not bounds.is_empty() and absf(bounds[0].end.y - 0.01) < 0.0001 \
		and bounds[0].has_point(Vector3(at.x, 0, at.z))
	if on_floor != _moss_floor_active:
		_moss_floor_active = on_floor
		_mesh.set_instance_shader_parameter(&"moss_ground", on_floor)

func _set_moss_plane(slot: int, center: Vector4, extent: Vector4) -> void:
	if _moss_planes.is_empty():
		_moss_planes.resize(2 * MOSS_CENTERS.size())
	if _moss_planes[2 * slot] != center:
		_moss_planes[2 * slot] = center
		_mesh.set_instance_shader_parameter(MOSS_CENTERS[slot], center)
	if _moss_planes[2 * slot + 1] != extent:
		_moss_planes[2 * slot + 1] = extent
		_mesh.set_instance_shader_parameter(MOSS_EXTENTS[slot], extent)

func _update_death(delta: float) -> void:
	_corpse_age += delta
	if _corpse_age >= corpse_lifetime - 0.00001:
		set_physics_process(false)
		if is_instance_valid(_corpse_floor):
			get_parent().retire_corpse(self)
		else:
			queue_free()
		return
	if not _corpse_color_finished:
		var fade_start := LAB_CORPSE_DESATURATION_START if is_instance_valid(_corpse_floor) else CORPSE_DESATURATION_START
		if _corpse_age >= fade_start - 0.00001:
			_update_corpse_material(fade_start)
	var remaining := corpse_lifetime - _corpse_age
	if not _corpse_fade_active and _lab_fade_skin != null and remaining < _corpse_fade_duration + delta:
		_corpse_fade_active = true
		set_process(true)
	if is_mossy and blast_velocity != Vector2.ZERO and is_instance_valid(_corpse_floor):
		if _corpse_parked:
			_update_moss_wall(_moss_rest_head)
		elif ragdoll.running:
			_moss_rest_head = ragdoll.bodies.Head.global_position
			_update_moss_wall(_moss_rest_head)
	if _corpse_parked:
		return
	var sabre_finisher := _death_strike == DeathStrike.SABRE_FINISHER
	var source_rig := not ragdoll.source_joints.is_empty()
	if not ragdoll.running:
		var lab_floor := is_instance_valid(_corpse_floor)
		if lab_floor:
			restore_lab_simulator()
		ragdoll.prepare_handoff_samples(delta, lab_floor)
		ragdoll.only_lab_floor = lab_floor and get_parent().has_only_lab_floor(_corpse_floor)
		ragdoll.reconcile_attack_shoulders = lab_floor and source_rig \
			and animation.assigned_animation == ActionsStuff.ATTACK and _actions_has_alert
		ragdoll.reconcile_stagger_shoulders = lab_floor and source_rig and not is_baby \
			and _death_strike == DeathStrike.GROUND and _actions_has_alert \
			and animation.assigned_animation == ActionsStuff.STAGGER
		ragdoll.sweep_baby_attack_handoff = lab_floor and is_baby and animation.assigned_animation == ActionsStuff.ATTACK
		ragdoll.blast_wall_recovery = lab_floor and blast_velocity != Vector2.ZERO
		# The baby's legs are half length, even after switching the contact anchors.
		ragdoll.blast_brace_scale = 0.5 if is_baby and ragdoll.blast_wall_recovery else 1.0
		ragdoll.use_tuned_floor_support = lab_floor and ragdoll_gravity_multiplier > 1.0
		ragdoll.use_tuned_wall_sweep = lab_floor and (
			ragdoll_launch_multiplier > 1.0 or ragdoll_gravity_multiplier > 1.0)
		ragdoll.use_ground_roll_recovery = lab_floor and source_rig and not is_baby and not ragdoll.use_tuned_wall_sweep \
				and (_death_strike == DeathStrike.GROUND or _death_strike == DeathStrike.SABRE_GROUND)
		# Longer-lived bodies have time to use the normal wall descent.
		ragdoll.release_sabre_wall_brace = lab_floor and source_rig and sabre_finisher and not is_baby \
				and corpse_lifetime <= LAB_SHORT_CORPSE_LIFETIME + 0.00001 \
				and is_equal_approx(ragdoll_launch_multiplier, 1.0) and is_equal_approx(ragdoll_gravity_multiplier, 1.0)
		ragdoll.use_baby_floor_anchors = is_baby and lab_floor
		for body: PhysicalBone3D in _corpse_bones:
			# The player uses layer 2, which the living controllers can stand on.
			body.collision_layer = CORPSE_COLLISION_LAYER
			body.collision_mask = LEVEL_COLLISION_MASK
			if source_rig and not lab_floor:
				body.bounce = DEATH_SOURCE_RESTITUTION
				body.friction = DEATH_SOURCE_FRICTION
		if sabre_finisher:
			# Start with MD2's default material values on the leading contact.
			var head: PhysicalBone3D = ragdoll.bodies.Head
			head.friction = DEATH_SOURCE_FRICTION
			if not source_rig:
				head.bounce = DEATH_SOURCE_RESTITUTION
		var angle := deg_to_rad(DEATH_LAUNCH_ANGLE)
		# Keep the strike's impulse constant as the same rig gets heavier or lighter.
		var reference_mass := _death_reference_mass if _death_reference_mass > 0.0 else _unscaled_launch_mass()
		var launch_impulse := _death_launch_speed(_death_strength) * reference_mass * ragdoll_launch_multiplier
		launch_impulse *= death_motion.x
		if is_baby:
			launch_impulse *= BABY_DEATH_LAUNCH_SCALE
		var direction := Vector3.FORWARD if _death_direction.is_zero_approx() else _death_direction
		if (lab_floor and source_rig and sabre_finisher and not is_baby
				and animation.assigned_animation == ActionsStuff.PURSUIT):
			ragdoll.pursuit_handoff_direction = direction
		var floor_impact_limb_share := 0.0
		if sabre_finisher:
			floor_impact_limb_share = SABRE_FINISHER_FLOOR_LIMB_SHARE
		elif _death_strike == DeathStrike.SABRE_GROUND:
			floor_impact_limb_share = SABRE_GROUND_FLOOR_LIMB_SHARE
		var flight_gravity := ZOMBIE_GRAVITY * ragdoll_gravity_multiplier
		var profile := _death_profile
		if is_baby:
			if _baby_death_profile == null:
				_baby_death_profile = _death_profile.duplicate() as DeathProfile
				# Match the smaller rig's inertia and share more of the hit across its body.
				_baby_death_profile.angular_impulse *= reference_mass / SOURCE_RIG_LAB_MASS * (BABY_HEIGHT / HEIGHT) ** 2
				_baby_death_profile.transport_fraction = 0.98
			profile = _baby_death_profile
		var scale_fallback_limits := not source_rig and ragdoll.joint_span_multiplier != 1.0
		if _death_damping_multiplier != 1.0 or scale_fallback_limits:
			# Share the standard profile across corpses. Only tuned deaths need a copy.
			profile = profile.duplicate() as DeathProfile
			profile.linear_damping *= _death_damping_multiplier
			profile.angular_damping *= _death_damping_multiplier
			if scale_fallback_limits:
				profile.limit_scale *= ragdoll.joint_span_multiplier
		var launch := Vector2(cos(angle), sin(angle)) * launch_impulse
		if blast_velocity != Vector2.ZERO:
			launch = blast_velocity * reference_mass * ragdoll_launch_multiplier
		if ragdoll.begin(profile, direction, "Chest", 0.0, flight_gravity,
				_corpse_floor, floor_impact_limb_share, sabre_finisher, launch.x, launch.y):
			_apply_death_tumble(_death_spin(direction) * death_motion.y, ragdoll.handoff_center_of_mass)
			if lab_floor:
				if ragdoll_launch_multiplier > Ragdoll.TUNED_LAUNCH_MIN_MULTIPLIER:
					ragdoll.allow_tuned_launch(ragdoll_launch_multiplier, direction, is_baby)
				if is_mossy and ragdoll.blast_wall_recovery:
					_moss_rest_head = ragdoll.bodies.Head.global_position
					_update_moss_wall(_moss_rest_head)
				ragdoll.start_skin_interpolation()
		return
	var lab_floor := is_instance_valid(_corpse_floor)
	var measure_impact: bool = lab_floor and _corpse_impact_count < 2 and _corpse_age >= _next_corpse_impact_age \
		and get_parent().corpse_impact_audio_enabled
	var minimum_impact := (4.0 if is_baby else 12.0) if measure_impact else INF
	var contact := ragdoll.contact_motion(not _corpse_landed and lab_floor, minimum_impact, _last_corpse_impact)
	if contact.is_empty():
		_limb_support_age = 0.0
		return
	if contact.has("impact"):
		var impact: Dictionary = contact.impact
		var receiver := impact.receiver as CollisionObject3D
		if receiver != null:
			_last_corpse_impact = receiver.get_rid()
			_corpse_impact_count += 1
			_next_corpse_impact_age = _corpse_age + 0.10
			corpse_impact.emit(impact.point, receiver, impact.impulse)
	if not _corpse_landed:
		# On a terrace, limbs can carry the body before the core reaches a surface.
		# Require sustained support so a brief grazing hit keeps its flight response.
		var limbs_supporting: bool = contact.supports >= 2 and contact.linear < DEATH_LIMB_SUPPORT_MAX_SPEED
		# A corner can carry the upper body and one planted foot while a free
		# limb still swings. Measure the brace before blending landing gravity.
		if not limbs_supporting and sabre_finisher and source_rig and is_instance_valid(_corpse_floor) \
				and not _corpse_floor.disabled and _corpse_age >= WALL_BRACE_MIN_AGE \
				and contact.supports == 1 and contact.leg_supported:
			limbs_supporting = ragdoll.has_flat_corner_brace(SABRE_CORNER_LANDING_MAX_SPEED, CORPSE_SETTLE_SPIN)
			if not limbs_supporting and not is_baby and not ragdoll.use_tuned_wall_sweep:
				limbs_supporting = ragdoll.has_stacked_wall_brace(SABRE_CORNER_LANDING_MAX_SPEED, CORPSE_SETTLE_SPIN)
			_absorb_late_foot_rebounds(contact)
		if not limbs_supporting and contact.linear < DEATH_LIMB_SUPPORT_MAX_SPEED:
			limbs_supporting = _has_tuned_wall_brace(contact)
		# Two slow support steps must start the landing. While the arm
		# bears weight on the wall, one foot can briefly take over from
		# the other without restarting the whole confirmation window.
		if not limbs_supporting and contact.leg_supported and _limb_support_age >= 2.0 * delta - 0.00001 \
				and _corpse_age >= Ragdoll.STAGGER_SINGLE_SLIP_DELAY:
			limbs_supporting = ragdoll.has_braced_foot_transfer(contact.linear, DEATH_LIMB_SUPPORT_MAX_SPEED)
		if limbs_supporting:
			_wall_landing_age = 0.0
		elif sabre_finisher and source_rig and is_instance_valid(_corpse_floor) and not is_baby:
			limbs_supporting = _has_sustained_wall_landing(delta, contact)
		_limb_support_age = _limb_support_age + delta if limbs_supporting else 0.0
	if not _corpse_landed and (contact.core_supports > 0 or _limb_support_age >= DEATH_LIMB_SUPPORT_DURATION - 0.00001):
		_corpse_landed = true
		ragdoll.floor_landing_confirmed = lab_floor
		_landing_age = 0.0
		ragdoll.set_physics_process(false)
		for body: PhysicalBone3D in _corpse_bones:
			# Leave room for the floor impulse to roll the body over a limb.
			body.set("maximum_angular_speed", DEATH_LANDING_ANGULAR_SPEED_LIMIT)
			# The source material supplies the first impacts. Godot's resting
			# contact phase uses an inelastic response to avoid repeated rebounds.
			if source_rig:
				body.bounce = 0.0
	if _corpse_landed:
		var supported: bool = contact.supports > 0
		if supported and source_rig and contact.core_supports == 0 and not is_instance_valid(_corpse_floor):
			# Keep Overworld gravity while the corpse is perched upright without core support.
			supported = absf(_corpse_axis().normalized().y) <= CORPSE_UPRIGHT_AXIS_Y
		_update_landing_forces(delta, sabre_finisher, supported, contact)
		_check_corpse_settled(delta, contact)
		if sabre_finisher and not _corpse_parked:
			_assist_flat_wall_descent(delta, contact)
			_assist_suspended_sabre_descent(contact)

func _has_sustained_wall_landing(delta: float, motion: Dictionary) -> bool:
	if _corpse_floor.disabled or _corpse_age < WALL_BRACE_MIN_AGE or ragdoll.use_tuned_wall_sweep \
			or not is_equal_approx(ragdoll_gravity_multiplier, 1.0) \
			or motion.supports != 1 or not motion.leg_supported or motion.core_supports != 0:
		_wall_landing_age = 0.0
		return false
	# A free torso can hang between a planted foot and a head against the wall.
	# Let the usual brace rules handle direct support through the chest.
	var chest: PhysicalBone3D = ragdoll.bodies.Chest
	var chest_state := PhysicsServer3D.body_get_direct_state(chest.get_rid())
	if chest_state == null or chest_state.get_contact_count() > 0:
		_wall_landing_age = 0.0
		return false
	var floor_body := _corpse_floor.get_parent()
	if not (Ragdoll._body_supported_by(ragdoll.bodies["Leg.L"], floor_body) \
			or Ragdoll._body_supported_by(ragdoll.bodies["Leg.R"], floor_body)) \
			or not ragdoll.has_flat_wall_rest_support(true) \
			or ragdoll.max_anchor_error() > Ragdoll.SOURCE_ANCHOR_TOLERANCE:
		_wall_landing_age = 0.0
		return false
	var chest_pose := chest.global_transform
	var head_pose: Transform3D = ragdoll.bodies.Head.global_transform
	# Require the head and chest to stay in a small pose envelope before
	# transitioning to landing gravity. Momentary wall contacts can still roll off.
	if _wall_landing_age <= 0.0 or _wall_landing_pose_moved(_wall_landing_chest, chest_pose) \
			or _wall_landing_pose_moved(_wall_landing_head, head_pose):
		_wall_landing_chest = chest_pose
		_wall_landing_head = head_pose
		_wall_landing_age = delta
		return false
	_wall_landing_age += delta
	return _wall_landing_age >= CORPSE_WALL_REST_TIME - 0.00001


static func _wall_landing_pose_moved(start: Transform3D, pose: Transform3D) -> bool:
	return start.origin.distance_squared_to(pose.origin) > CORPSE_FLAT_WALL_REST_SHIFT ** 2 \
		or start.basis.get_rotation_quaternion().angle_to(pose.basis.get_rotation_quaternion()) > CORPSE_FLAT_WALL_REST_TURN


func _absorb_late_foot_rebounds(contact: Dictionary) -> void:
	var left: PhysicalBone3D = ragdoll.bodies["Leg.L"]
	if is_baby or ragdoll.use_tuned_wall_sweep or left.bounce <= 0.0 \
			or contact.linear > SABRE_CORNER_LANDING_MAX_SPEED or contact.angular > CORPSE_SETTLE_SPIN:
		return
	var axis_y := absf(_corpse_axis().normalized().y)
	if axis_y <= SABRE_LOW_ROLL_MAX_AXIS_Y or axis_y > CORPSE_UPRIGHT_AXIS_Y \
			or not ragdoll.has_flat_wall_rest_support(true):
		return
	var floor_body := _corpse_floor.get_parent()
	var right: PhysicalBone3D = ragdoll.bodies["Leg.R"]
	if Ragdoll._body_supported_by(left, floor_body) or Ragdoll._body_supported_by(right, floor_body):
		# A foot can keep bouncing against the floor while the upper body
		# slides down a wall. Absorb that rebound as the body tips over.
		left.bounce = 0.0
		right.bounce = 0.0

# A flat crown can balance the short rig until it fades. Only follow the
# existing lean while that single contact carries the whole body.
func _lower_inverted_blast_feet(delta: float, motion: Dictionary) -> void:
	if motion.supports != 1 or motion.core_supports != 1 or motion.leg_supported or motion.linear > BABY_BLAST_ROLL_MAX_SPEED \
			or _corpse_age > 2.0 or ragdoll.use_tuned_wall_sweep or not is_equal_approx(ragdoll_gravity_multiplier, 1.0):
		_blast_inverted_age = 0.0
		return
	var head: PhysicalBone3D = ragdoll.bodies.Head
	var tilt := _corpse_axis().normalized()
	var threshold := BABY_BLAST_ROLL_END_Y if _blast_inverted_age > 0.0 else CORPSE_UPRIGHT_AXIS_Y
	if -tilt.y < threshold or not Ragdoll._body_supported_by(head, _corpse_floor.get_parent()):
		_blast_inverted_age = 0.0
		return
	_blast_inverted_age += delta
	var blend := smoothstep(0.0, 0.10, _blast_inverted_age) * smoothstep(BABY_BLAST_ROLL_END_Y, CORPSE_UPRIGHT_AXIS_Y, -tilt.y)
	var down := get_gravity().length()
	# Ease off as the crown rolls over its edge. No kick along the ground
	# and no prescribed direction for a perfectly vertical landing.
	var roll := tilt.cross(Vector3.UP)
	var speed := head.angular_velocity.dot(roll.normalized())
	var torque := roll * (1.0 - smoothstep(3.0, 6.0, speed)) * (head.mass * (ZOMBIE_GRAVITY - down) * BABY_BLAST_ROLL_LEVER * blend)
	PhysicsServer3D.body_apply_torque(head.get_rid(), torque)
	for limb in ["Leg.L", "Leg.R"]:
		var leg: PhysicalBone3D = ragdoll.bodies[limb]
		var extra := maxf(0.0, ZOMBIE_GRAVITY - down * leg.gravity_scale)
		PhysicsServer3D.body_apply_central_force(leg.get_rid(), Vector3.DOWN * (extra * blend * leg.mass))


# A small head can wedge against an angled lip while the feet carry the
# weight. Ease friction on that contact only, restoring the authored value.
func _release_blast_head(delta: float, motion: Dictionary) -> void:
	var head: PhysicalBone3D = ragdoll.bodies.Head
	if _blast_slip_left <= 0.0 and motion.supports >= 3 and motion.core_supports == 0 \
			and motion.leg_supported and motion.linear < CORPSE_SETTLE_SPEED:
		var state := PhysicsServer3D.body_get_direct_state(head.get_rid())
		if state == null:
			return
		for index in state.get_contact_count():
			if state.get_contact_collider_object(index) is StaticBody3D \
					and state.get_contact_local_normal(index).y > 0.1:
				_blast_slip_left = 0.5
				_blast_friction = head.friction
				break
	if _blast_slip_left > 0.0:
		_blast_slip_left = maxf(0.0, _blast_slip_left - delta)
		var fade := smoothstep(0.0, 0.15, _blast_slip_left) * smoothstep(0.0, 0.1, 0.5 - _blast_slip_left)
		head.friction = lerpf(_blast_friction, 0.08, fade)

# On a step, a sloped body can rest across two different floor heights.
# Resist residual joint motion only if the actual contact hull carries it.
func _damp_blast_step(delta: float, motion: Dictionary) -> bool:
	if motion.supports < 2 or motion.core_supports == 0 or not motion.leg_supported \
			or motion.linear >= 0.55 or absf(_corpse_axis().normalized().y) <= CORPSE_SETTLE_MAX_AXIS_Y:
		return false
	if not (ragdoll.terrain_support_margin(false) > CORPSE_TERRAIN_SUPPORT_MARGIN):
		return false
	var drag := minf(24.0, 0.8 / delta) * (1.0 - smoothstep(0.20, 0.55, motion.linear))
	for part: PhysicalBone3D in _corpse_bones:
		PhysicsServer3D.body_apply_central_force(part.get_rid(), -part.linear_velocity * part.mass * drag)
	return true

func _update_landing_forces(delta: float, sabre_finisher: bool, supported: bool, motion: Dictionary) -> void:
	var flat_floor := is_instance_valid(_corpse_floor) and not _corpse_floor.disabled
	if not supported and flat_floor:
		# A brief contact dropout can happen on any strike while rolling
		# across a stone lip. Keep support only within the cap's footprint.
		supported = ragdoll.is_near_lab_floor(DEATH_FLOOR_CONTACT_MARGIN, _landing_age > 0.0)
	var flat_sabre_finisher := flat_floor and sabre_finisher
	# The flat floor can support the roll immediately. Keep the extra
	# gravity hold for the finisher's bank and ledge contacts.
	var gravity_hold := SABRE_FINISHER_GRAVITY_HOLD if sabre_finisher and not flat_floor else 0.0
	var gravity_blend_end := gravity_hold + DEATH_LANDING_BLEND_TIME
	var landing_blend_end := maxf(gravity_blend_end, SABRE_ROLL_BLEND_END) if flat_sabre_finisher else gravity_blend_end
	var contact_age := minf(_landing_age + delta, landing_blend_end) if supported else 0.0
	# Add rolling resistance once the flat floor carries the slow, low pose.
	# The original response still drives the first impact and free flight.
	var damp_supported_roll: bool = flat_floor and not ragdoll.source_joints.is_empty() \
		and contact_age >= gravity_blend_end - 0.00001 and motion.supports >= 3 \
		and motion.core_supports > 0 and motion.leg_supported and motion.linear <= DEATH_LIMB_SUPPORT_MAX_SPEED \
		and absf(_corpse_axis().normalized().y) <= CORPSE_SETTLE_MAX_AXIS_Y
	var roll_weight := 1.0 if damp_supported_roll else 0.0
	if flat_sabre_finisher and not ragdoll.source_joints.is_empty():
		roll_weight = _sabre_roll_weight(delta, contact_age, motion, damp_supported_roll) if supported else 0.0
	# Ease into supported-roll damping when the wall carries the upper body.
	if contact_age >= gravity_blend_end - 0.00001 and _corpse_age >= WALL_BRACE_MIN_AGE:
		var planted_wall_brace: bool = flat_floor and not ragdoll.use_tuned_wall_sweep and not ragdoll.source_joints.is_empty() \
			and motion.supports == 2 and motion.core_supports == 0 and motion.leg_supported \
			and motion.linear <= CORPSE_SETTLE_SPEED and motion.angular <= CORPSE_SETTLE_SPIN \
			and ragdoll.has_flat_wall_rest_support(false)
		if planted_wall_brace or (motion.linear < DEATH_LIMB_SUPPORT_MAX_SPEED and _has_tuned_wall_brace(motion)):
			roll_weight = maxf(roll_weight, move_toward(_roll_damping_weight, 1.0, delta / DEATH_LANDING_BLEND_TIME))
	if flat_sabre_finisher and damp_supported_roll and roll_weight > 0.9 and not _had_upper_body_brace:
		# Keep the existing fall from an upper-body brace through its roll.
		var drag := smoothstep(0.78, 1.00, _corpse_age) * (1.0 - smoothstep(0.9, 2.0, motion.linear))
		if drag > 0.0:
			_resist_grounded_slide(drag * SABRE_GROUNDED_SLIDE_DRAG)
	elif flat_sabre_finisher and ragdoll.sabre_wall_slipped and motion.core_supports > 0:
		# After slipping off a wall, wait for the torso or head to bear weight.
		# A fast swinging limb alone must not brake the entire body.
		_resist_grounded_slide(SABRE_WALL_SLIDE_DRAG, SABRE_WALL_SLIDE_MIN_SPEED)
	if flat_floor and is_baby and blast_velocity != Vector2.ZERO:
		_lower_inverted_blast_feet(delta, motion)
	if blast_velocity != Vector2.ZERO and flat_floor and _corpse_age > 0.75:
		if is_baby:
			_release_blast_head(delta, motion)
		else:
			_blast_step_supported = _damp_blast_step(delta, motion)
			if _blast_step_supported:
				roll_weight = maxf(roll_weight, move_toward(_roll_damping_weight, 1.0, delta / DEATH_LANDING_BLEND_TIME))
	var wall_gravity := _update_wall_brace(delta, motion)
	# A slow corpse propped on its upper body can take seconds for its
	# feet to come down. Restore some flight gravity until it rolls off.
	var braced: bool = flat_sabre_finisher and not ragdoll.source_joints.is_empty() \
		and contact_age >= gravity_blend_end - 0.00001 and _corpse_age >= SABRE_BRACE_MIN_AGE \
		and motion.core_supports > 0 and motion.supports == 2 and not motion.leg_supported
	_had_upper_body_brace = _had_upper_body_brace or braced
	var brace_target := 0.0
	if braced:
		# Free limbs can still swing while the floor carries the upper body.
		var head: PhysicalBone3D = ragdoll.bodies.Head
		var chest: PhysicalBone3D = ragdoll.bodies.Chest
		var core_speed := maxf(head.linear_velocity.length(), chest.linear_velocity.length())
		var brace_speed := maxf(core_speed, motion.linear * SABRE_BRACE_LIMB_SPEED_SHARE)
		brace_target = 1.0 - smoothstep(0.6, 1.6, brace_speed)
	elif ragdoll.reconcile_stagger_shoulders and flat_floor and not wall_gravity \
			and _corpse_age >= STAGGER_WALL_GRAVITY_MIN_AGE and contact_age >= gravity_blend_end * 0.5 \
			and motion.core_supports == 0 and motion.leg_supported:
		# Keep part of the flight gravity during the slow roll off a wall contact.
		brace_target = STAGGER_WALL_GRAVITY_BLEND_SHARE * ragdoll.stagger_wall_descent_weight()
	var flat_brace_weight := move_toward(_flat_brace_weight, brace_target, delta / SABRE_BRACE_BLEND_TIME)
	var late_roll_damping := 0.0
	if flat_sabre_finisher and contact_age >= DEATH_LANDING_BLEND_TIME and motion.leg_supported and motion.core_supports > 0:
		# Fade in more resistance during the slow final roll on the lab floor.
		var slow_roll := (1.0 - smoothstep(0.4, 1.5, motion.linear)) * smoothstep(0.60, 0.90, _corpse_age)
		var target := SABRE_LATE_ROLL_ANGULAR_DAMP * roll_weight * slow_roll
		if _had_upper_body_brace and damp_supported_roll and motion.supports >= 4 and motion.core_supports == 1:
			target *= 1.0 - _suspended_chest_weight()
		var roll_gain := DEATH_SUPPORTED_ANGULAR_DAMP - DEATH_LANDING_ANGULAR_DAMP
		var damping_step := roll_gain * delta / SABRE_ROLL_RESPONSE_TIME
		# Share the existing ramp with the ordinary supported-roll damping.
		var head: PhysicalBone3D = ragdoll.bodies.Head
		var base_damping := lerpf(DEATH_LANDING_ANGULAR_DAMP, DEATH_SUPPORTED_ANGULAR_DAMP, roll_weight)
		var current_damping := head.angular_damp / _death_damping_multiplier
		late_roll_damping = minf(target, maxf(current_damping + damping_step - base_damping, 0.0))
	if is_equal_approx(contact_age, _landing_age) and is_equal_approx(roll_weight, _roll_damping_weight) \
			and wall_gravity == _wall_gravity and is_equal_approx(flat_brace_weight, _flat_brace_weight) \
			and is_equal_approx(late_roll_damping, _late_roll_damping):
		return
	_landing_age = contact_age
	_roll_damping_weight = roll_weight
	_late_roll_damping = late_roll_damping
	_wall_gravity = wall_gravity
	_flat_brace_weight = flat_brace_weight
	var blend := smoothstep(0.0, DEATH_LANDING_BLEND_TIME, _landing_age)
	var gravity_blend := smoothstep(gravity_hold, gravity_blend_end, _landing_age)
	var flight_gravity_scale := _gravity_scale(ZOMBIE_GRAVITY)
	var gravity_scale := flight_gravity_scale if wall_gravity else lerpf(flight_gravity_scale, 1.0, gravity_blend)
	gravity_scale = lerpf(gravity_scale, flight_gravity_scale, _flat_brace_weight * SABRE_BRACE_GRAVITY_SHARE)
	ragdoll.floor_impact_blend = gravity_blend if flat_sabre_finisher else 0.0
	ragdoll.floor_landing_blended = not wall_gravity and is_equal_approx(gravity_blend, 1.0)
	var linear_damp := lerpf(_death_profile.linear_damping, DEATH_LANDING_LINEAR_DAMP, blend)
	var base_angular_damp := lerpf(_death_profile.angular_damping, DEATH_LANDING_ANGULAR_DAMP, blend)
	var angular_damp := lerpf(base_angular_damp, DEATH_SUPPORTED_ANGULAR_DAMP, roll_weight) + late_roll_damping
	linear_damp *= _death_damping_multiplier
	angular_damp *= _death_damping_multiplier
	var final_gravity := gravity_scale * ragdoll_gravity_multiplier
	# The six Lab bodies receive the same values. Roll damping can keep
	# changing after these channels have finished their landing blend.
	# GodotPhysics can wake a body when its old gravity is near zero.
	var write_gravity := not flat_floor or final_gravity != _landing_gravity_sent or is_zero_approx(final_gravity)
	var write_linear_damp := not flat_floor or linear_damp != _landing_linear_damp_sent
	for body: PhysicalBone3D in _corpse_bones:
		if write_gravity:
			body.gravity_scale = final_gravity
		if write_linear_damp:
			body.linear_damp = linear_damp
		body.angular_damp = angular_damp
	_landing_gravity_sent = final_gravity
	_landing_linear_damp_sent = linear_damp

func _assist_flat_wall_descent(delta: float, motion: Dictionary) -> void:
	if not is_instance_valid(_corpse_floor) or _corpse_floor.disabled or is_baby \
			or ragdoll.source_joints.is_empty() or ragdoll.use_tuned_wall_sweep \
			or not is_equal_approx(ragdoll_gravity_multiplier, 1.0):
		return
	var target := float(_should_restore_wall_gravity(delta, motion))
	_wall_descent_weight = move_toward(_wall_descent_weight, target, delta / SABRE_BRACE_BLEND_TIME)
	if _wall_descent_weight <= 0.0:
		return
	# The floor roll keeps its normal contact state while the torso slides down the wall.
	var acceleration := Vector3.DOWN * (ZOMBIE_GRAVITY - get_gravity().length()) * _wall_descent_weight
	for body: PhysicalBone3D in _corpse_bones:
		PhysicsServer3D.body_apply_central_force(body.get_rid(), acceleration * body.mass)


func _should_restore_wall_gravity(delta: float, motion: Dictionary) -> bool:
	if not ragdoll.floor_landing_blended or _corpse_age < WALL_BRACE_MIN_AGE or motion.core_supports > 0:
		_wall_brace_age = 0.0
		_wall_descent_unsupported_age = 0.0
		return false
	var axis := absf(_corpse_axis().normalized().y)
	if _wall_descent_weight > 0.0 and axis > SABRE_LOW_ROLL_MAX_AXIS_Y:
		# As the body tips, a foot may briefly leave the floor.
		_wall_descent_unsupported_age = 0.0 if motion.leg_supported else _wall_descent_unsupported_age + delta
		if _wall_descent_unsupported_age < CORPSE_SETTLE_TIME:
			return true
	var braced: bool = axis > CORPSE_UPRIGHT_AXIS_Y and motion.supports == 2 and motion.leg_supported \
		and motion.linear <= CORPSE_SETTLE_SPEED and motion.angular <= CORPSE_SETTLE_SPIN \
		and ragdoll.has_unbalanced_single_wall_support(DEATH_FLOOR_CONTACT_MARGIN * 2.0)
	_wall_brace_age = _wall_brace_age + delta if braced else 0.0
	_wall_descent_unsupported_age = 0.0
	return _wall_brace_age >= CORPSE_SETTLE_TIME


func _assist_suspended_sabre_descent(motion: Dictionary) -> void:
	if _settled_seconds > 0.0 or _corpse_age < SABRE_SUSPENDED_DESCENT_MIN_AGE or not is_instance_valid(_corpse_floor) \
			or _corpse_floor.disabled or is_baby or ragdoll.source_joints.is_empty() \
			or not is_equal_approx(ragdoll_gravity_multiplier, 1.0) or ragdoll.use_tuned_wall_sweep \
			or not ragdoll.floor_landing_blended or _wall_gravity \
			or motion.supports < 4 or motion.core_supports != 1 or not motion.leg_supported \
			or motion.linear > SABRE_SUSPENDED_DESCENT_MAX_SPEED \
			or absf(_corpse_axis().normalized().y) > SABRE_LOW_ROLL_MAX_AXIS_Y:
		return
	var chest: PhysicalBone3D = ragdoll.bodies.Chest
	var floor_body := _corpse_floor.get_parent()
	if chest.linear_velocity.y > -SABRE_SUSPENDED_DESCENT_MIN_FALL_SPEED \
			or not Ragdoll._body_supported_by(ragdoll.bodies.Head, floor_body):
		return
	var height_weight := _suspended_chest_weight()
	if height_weight <= 0.00001:
		return
	# When the planted head and legs carry a descending chest, briefly restore
	# part of the Overworld gravity. Apply it evenly so it adds no launch torque.
	var acceleration := Vector3.DOWN * (ZOMBIE_GRAVITY - get_gravity().length()) * ragdoll_gravity_multiplier
	acceleration *= height_weight * SABRE_SUSPENDED_DESCENT_GRAVITY_SHARE
	for body: PhysicalBone3D in _corpse_bones:
		PhysicsServer3D.body_apply_central_force(body.get_rid(), acceleration * body.mass)

func _suspended_chest_weight() -> float:
	var floor_box := _corpse_floor.shape as BoxShape3D
	if floor_box == null or not _corpse_floor.global_basis.y.is_equal_approx(Vector3.UP):
		return 0.0
	var floor_body := _corpse_floor.get_parent()
	if not Ragdoll._body_supported_by(ragdoll.bodies["Leg.L"], floor_body) \
			or not Ragdoll._body_supported_by(ragdoll.bodies["Leg.R"], floor_body):
		return 0.0
	# Require both feet on the actual flat floor, and fade out as the chest descends.
	var collider := ragdoll.bodies.Chest.get_child(0) as CollisionShape3D
	var half_size := (collider.shape as BoxShape3D).size * 0.5
	var chest_bottom := collider.global_position.y - collider.global_basis.transposed().y.abs().dot(half_size)
	var floor_top := _corpse_floor.global_position.y + floor_box.size.y * 0.5
	return smoothstep(DEATH_FLOOR_CONTACT_MARGIN, 0.10, chest_bottom - floor_top)

func _resist_grounded_slide(drag: float, min_speed := 0.0) -> void:
	# A uniform horizontal acceleration opposes whole-body drift. Leave
	# the downward motion and the relative motion at each joint to the solver.
	var momentum := Vector3.ZERO
	var mass := 0.0
	for body: PhysicalBone3D in _corpse_bones:
		momentum += body.linear_velocity * body.mass
		mass += body.mass
	momentum.y = 0.0
	if min_speed > 0.0:
		drag *= smoothstep(min_speed, min_speed + 1.0, momentum.length() / mass)
	var acceleration := -momentum * (drag / mass)
	if acceleration.length_squared() <= 0.0001:
		return
	for body: PhysicalBone3D in _corpse_bones:
		PhysicsServer3D.body_apply_central_force(body.get_rid(), acceleration * body.mass)

func _sabre_roll_weight(delta: float, contact_age: float, motion: Dictionary, fully_supported: bool) -> float:
	var target := 0.0
	if fully_supported:
		target = 1.0
	elif motion.supports > 0 and contact_age > DEATH_LANDING_BLEND_TIME:
		# A low body starts to lose spin with its first support. More parts
		# touching the floor bring the roll gradually toward full resistance.
		var grounded := lerpf(0.15, 1.0, clampf((motion.supports - 1.0) / 3.0, 0.0, 1.0))
		var low := 1.0 - smoothstep(0.20, SABRE_LOW_ROLL_MAX_AXIS_Y, absf(_corpse_axis().normalized().y))
		target = grounded * low * smoothstep(DEATH_LANDING_BLEND_TIME, SABRE_ROLL_BLEND_END, contact_age)
	return move_toward(_roll_damping_weight, target, delta / SABRE_ROLL_RESPONSE_TIME)

func _update_wall_brace(delta: float, motion: Dictionary) -> bool:
	if is_instance_valid(_corpse_floor) or ragdoll.source_joints.is_empty():
		return false
	var slow: bool = motion.linear <= CORPSE_SETTLE_SPEED and motion.angular <= CORPSE_SETTLE_SPIN
	# Wait until the corpse stalls against a wall with its weight outside its floor contacts.
	# Once it begins to tip, keep Overworld gravity until the brace releases.
	if (slow or _wall_gravity) and absf(_corpse_axis().normalized().y) > CORPSE_SETTLE_MAX_AXIS_Y \
			and ragdoll.is_braced_against_terrain():
		_wall_brace_age += delta
	else:
		_wall_brace_age = 0.0
	return _wall_brace_age >= CORPSE_SETTLE_TIME

static func _gravity_scale(acceleration: float) -> float:
	return acceleration / float(ProjectSettings.get_setting("physics/3d/default_gravity", 9.8))

func _corpse_axis() -> Vector3:
	var bodies := ragdoll.bodies
	var feet: Vector3 = (bodies["Leg.L"].global_position + bodies["Leg.R"].global_position) * 0.5
	return bodies.Head.global_position - feet

func _check_corpse_settled(delta: float, motion: Dictionary) -> void:
	var normally_supported := _has_rest_support(motion)
	_settled_seconds = _settled_seconds + delta if normally_supported else 0.0
	if _settled_seconds >= CORPSE_SETTLE_TIME or _check_terrain_rest(delta, motion, normally_supported):
		_queue_corpse_pose_capture()

func _has_rest_support(motion: Dictionary) -> bool:
	if not motion.leg_supported or motion.supports < 3 \
		or motion.linear > CORPSE_SETTLE_SPEED or motion.angular > CORPSE_SETTLE_SPIN:
		return false
	# A head-first hit can stall before the body falls over. On terraces,
	# compare the pose with the actual surface span between core and feet.
	var head_to_feet := _corpse_axis()
	var axis := head_to_feet.normalized()
	var near_horizontal := absf(axis.y) <= CORPSE_SETTLE_MAX_AXIS_Y
	# On the flat floor a near-horizontal corpse can rest on both legs and an arm.
	if motion.core_supports == 0 and (not near_horizontal or not ragdoll.has_flat_limb_support()):
		return false
	if near_horizontal:
		return true
	var span: Vector3 = motion.support_span
	var horizontal_span := Vector2(span.x, span.z).length()
	var support_up := Vector3.UP.slide(span.normalized()).normalized()
	return horizontal_span >= head_to_feet.length() * 0.5 and absf(axis.dot(support_up)) <= CORPSE_SETTLE_MAX_AXIS_Y

func _has_tuned_wall_brace(motion: Dictionary) -> bool:
	if not ragdoll.use_tuned_wall_sweep or ragdoll.use_tuned_floor_support or ragdoll.source_joints.is_empty() \
			or _corpse_age < WALL_BRACE_MIN_AGE or motion.core_supports > 0 \
			or not motion.leg_supported or not is_instance_valid(_corpse_floor) or _corpse_floor.disabled:
		return false
	var floor_body := _corpse_floor.get_parent()
	return (Ragdoll._body_supported_by(ragdoll.bodies["Leg.L"], floor_body) \
		or Ragdoll._body_supported_by(ragdoll.bodies["Leg.R"], floor_body)) \
		and ragdoll.has_flat_wall_rest_support(true)

func _check_terrain_rest(delta: float, motion: Dictionary, normally_supported: bool) -> bool:
	var two_parts: bool = motion.supports == 2
	var flat_floor := is_instance_valid(_corpse_floor)
	var speed_scale := 1.0 if flat_floor else 0.5
	var intermittent_foot: bool = flat_floor and _death_strike == DeathStrike.SABRE_FINISHER \
		and motion.supports == 1 and motion.leg_supported
	# A braced pose under raised gravity can have intermittent solver speed
	# spikes. With the torso and legs supported, test the sustained pose drift.
	var measure_supported_pose: bool = flat_floor and ragdoll.use_tuned_floor_support \
		and ragdoll.floor_landing_blended and not _corpse_floor.disabled \
		and motion.supports >= 3 and motion.core_supports > 0
	var slow_motion: bool = motion.linear <= CORPSE_SETTLE_SPEED * speed_scale \
		and motion.angular <= CORPSE_SETTLE_SPIN * speed_scale
	# Keep tracking a fully supported pose across transient solver speed spikes.
	var grounded_baby: bool = is_baby and measure_supported_pose and motion.supports >= 4 \
		and absf(_corpse_axis().normalized().y) <= CORPSE_SETTLE_MAX_AXIS_Y \
		and ragdoll.has_flat_limb_support() \
		and Ragdoll._body_supported_by(ragdoll.bodies.Chest, _corpse_floor.get_parent())
	var slow_support: bool = (not normally_supported or grounded_baby) and not ragdoll.source_joints.is_empty() \
		and (motion.supports >= 2 or intermittent_foot) \
		and (slow_motion or measure_supported_pose)
	var strict_wall_rest := false
	# A second foot can lose contact for a tick while the pose stays braced.
	if slow_motion and ragdoll.floor_landing_blended and _has_tuned_wall_brace(motion):
		slow_support = ragdoll.max_anchor_error() <= Ragdoll.SOURCE_ANCHOR_TOLERANCE
	elif slow_support:
		if flat_floor:
			# A wall can carry the upper body while the floor carries the
			# chest and legs, or both feet. Verify the pose stays put.
			slow_support = motion.leg_supported and (not two_parts or motion.core_supports == 0)
			if slow_support and intermittent_foot:
				slow_support = ragdoll.has_wall_rest_with_near_foot()
				# Two wall faces can carry the torso even with the second leg
				# off the floor. Require the tighter terrain pose envelope.
				strict_wall_rest = not slow_support and not _corpse_floor.disabled \
					and _corpse_age >= WALL_BRACE_MIN_AGE \
					and ragdoll.floor_landing_blended and ragdoll.has_flat_corner_brace()
				slow_support = slow_support or strict_wall_rest
			elif slow_support:
				slow_support = grounded_baby or ragdoll.has_flat_wall_rest_support(motion.core_supports > 0)
				if not slow_support and two_parts and not is_baby and not _corpse_floor.disabled \
						and _death_strike == DeathStrike.SABRE_FINISHER and _corpse_age >= WALL_BRACE_MIN_AGE \
						and ragdoll.floor_landing_blended and not ragdoll.use_tuned_wall_sweep:
					# A limb can brace the wall while both feet carry the weight.
					var floor_body := _corpse_floor.get_parent()
					strict_wall_rest = Ragdoll._body_supported_by(ragdoll.bodies["Leg.L"], floor_body) \
						and Ragdoll._body_supported_by(ragdoll.bodies["Leg.R"], floor_body) \
						and ragdoll.terrain_support_margin(true) > CORPSE_TERRAIN_SUPPORT_MARGIN
					slow_support = strict_wall_rest
			slow_support = slow_support and ragdoll.max_anchor_error() <= Ragdoll.SOURCE_ANCHOR_TOLERANCE
		else:
			slow_support = motion.core_supports > 0 and (not two_parts or motion.leg_supported) \
				and ragdoll.terrain_support_margin(two_parts) > CORPSE_TERRAIN_SUPPORT_MARGIN
	# A short torso can rest across the lip with both legs hanging free.
	# Require stable upward support under the mass and strict per-bone drift.
	if not slow_support and is_baby and blast_velocity != Vector2.ZERO and flat_floor and slow_motion and _corpse_age >= 0.75 \
			and not motion.leg_supported and motion.core_supports == 2 and motion.supports >= 3 \
			and not ragdoll.use_tuned_wall_sweep and not _corpse_floor.disabled and not ragdoll.only_lab_floor and ragdoll.floor_landing_blended \
			and absf(_corpse_axis().normalized().y) <= CORPSE_UPRIGHT_AXIS_Y \
			and ragdoll.terrain_support_margin(false) > CORPSE_TERRAIN_SUPPORT_MARGIN:
		strict_wall_rest = ragdoll.max_anchor_error() <= Ragdoll.SOURCE_ANCHOR_TOLERANCE
		slow_support = strict_wall_rest
	if _blast_step_supported and flat_floor and not _corpse_floor.disabled and _corpse_age > 1.2 and slow_motion:
		# Still require the full rest window and the existing per-bone drift limits.
		slow_support = ragdoll.max_anchor_error() <= Ragdoll.SOURCE_ANCHOR_TOLERANCE
	if not slow_support:
		_terrain_rest_age = 0.0
		_terrain_rest_poses.clear()
		return false
	# Solver velocities can oscillate on a supported edge. Check that each
	# body stays near the same pose throughout the whole rest window.
	var duration := CORPSE_WALL_REST_TIME if flat_floor or two_parts else CORPSE_TERRAIN_REST_TIME
	var flat_wall_support := flat_floor and not strict_wall_rest
	var shift_limit := CORPSE_FLAT_WALL_REST_SHIFT if flat_wall_support else CORPSE_TERRAIN_REST_SHIFT
	var turn_limit := CORPSE_FLAT_WALL_REST_TURN if flat_wall_support else CORPSE_TERRAIN_REST_TURN
	var moved := false
	for name in _terrain_rest_poses:
		var body: PhysicalBone3D = ragdoll.bodies[name]
		var start := _terrain_rest_poses[name]
		var pose := body.global_transform
		if pose.origin.distance_to(start.origin) > shift_limit \
				or pose.basis.get_rotation_quaternion().angle_to(start.basis.get_rotation_quaternion()) > turn_limit:
			moved = true
			break
	if moved or _terrain_rest_poses.is_empty() or duration != _terrain_rest_duration or strict_wall_rest != _terrain_rest_strict:
		for name: String in ragdoll.bodies:
			_terrain_rest_poses[name] = ragdoll.bodies[name].global_transform
		_terrain_rest_duration = duration
		_terrain_rest_strict = strict_wall_rest
		_terrain_rest_age = 0.0
		return false
	_terrain_rest_age += delta
	return _terrain_rest_age >= _terrain_rest_duration - 0.00001

func _queue_corpse_pose_capture() -> void:
	var skeleton := ragdoll.skeleton
	if not skeleton.skeleton_updated.is_connected(_capture_corpse_pose):
		skeleton.skeleton_updated.connect(_capture_corpse_pose, CONNECT_ONE_SHOT)
		if is_instance_valid(_corpse_floor):
			# Park at the solver's final pose instead of an in-between render sample.
			ragdoll.stop_skin_interpolation()
			# Queue the final Lab pose from this physics tick, even when the
			# renderer processes several physics ticks in one frame.
			skeleton.advance(0.0)

func _capture_corpse_pose() -> void:
	# Read the evaluated physical pose while the skeleton modifiers are applied.
	var skeleton := ragdoll.skeleton
	var pose: Array[Transform3D] = []
	for i in skeleton.get_bone_count():
		pose.append(skeleton.global_transform * skeleton.get_bone_global_pose(i))
	_park_corpse.call_deferred(pose)

func _park_corpse(pose: Array[Transform3D]) -> void:
	if not is_queued_for_deletion() and ragdoll.running:
		ragdoll.release(pose)
		_corpse_parked = true

static func _death_launch_speed(strength: float) -> float:
	var extra := 0.0
	for tier in DEATH_STRENGTH_THRESHOLDS.size():
		if strength < DEATH_STRENGTH_THRESHOLDS[tier]:
			break
		extra = DEATH_ADDITIONAL_MULTIPLIERS[tier]
	return DEATH_SOURCE_SPEED * DEATH_SPEED_TO_LAB * (1.0 + extra * DEATH_TIER_INFLUENCE)

func _death_spin(direction: Vector3) -> Vector3:
	var angular_scale := DEATH_AIR_ATTACK_ANGULAR_TO_LAB if _death_strike == DeathStrike.AIR else DEATH_ANGULAR_TO_LAB
	var speed := DEATH_SOURCE_ANGULAR_SCALE * angular_scale
	var spin := Vector3.UP.cross(direction) * speed
	if _death_strike != DeathStrike.AIR and _death_strength >= DEATH_STRENGTH_THRESHOLDS[1]:
		# An off-axis launch lets the grounded finisher roll onto its side.
		spin -= direction * DEATH_FINISHER_ROLL_SPEED
	if _death_rng.randf() < DEATH_TWIRL_CHANCE:
		spin.y = speed * (0.45 if _death_rng.randf() < 0.5 else -0.45)
	return spin

func _apply_death_tumble(spin: Vector3, centre: Vector3) -> void:
	# Start a shared rotation about the mass centre. Its tangential impulses
	# sum to zero, so this does not add another push along the strike.
	for body: PhysicalBone3D in _corpse_bones:
		body.apply_central_impulse(spin.cross(body.global_position - centre) * body.mass)
		body.angular_velocity += spin

func _update_corpse_material(fade_start: float) -> void:
	if _mesh.material_override == null:
		if _corpse_base_material == null:
			var skin := _mesh.get_active_material(0) as StandardMaterial3D
			if skin == null:
				return
			_corpse_base_material = ShaderMaterial.new()
			_corpse_base_material.shader = CORPSE_SHADER
			_corpse_base_material.set_shader_parameter("skin", skin.albedo_texture)
		_mesh.material_override = _corpse_base_material
	var gray := smoothstep(fade_start, CORPSE_DESATURATION_END, _corpse_age) * 0.80
	_mesh.set_instance_shader_parameter("desaturation", gray)
	_corpse_color_finished = is_instance_valid(_corpse_floor) and _corpse_age >= CORPSE_DESATURATION_END

func _exit_tree() -> void:
	if is_instance_valid(ragdoll):
		ragdoll.release()

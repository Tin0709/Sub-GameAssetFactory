extends "res://scenes/dev/actions_stuff_research/md2_sabre_prototype_v001/world_map_actor.gd"
## MechanicLab-only weapon input, locomotion and attachments.

const CrossPollinator := preload("res://scripts/mechanic_lab_cross_pollinator.gd")
const Rifle := preload("res://scripts/mechanic_lab_rifle.gd")
const CurvedGreatsword := preload("res://scripts/mechanic_lab_curved_greatsword.gd")
const Gauntlets := preload("res://scripts/mechanic_lab_gauntlets.gd")
const LabLocomotion := preload("res://scripts/mechanic_lab_locomotion.gd")
const Bow := preload("res://scripts/mechanic_lab_bow.gd")
const LabCombo := preload("res://scripts/mechanic_lab_combo.gd")
const LabStepUp := preload("res://scripts/mechanic_lab_step_up.gd")
const LabZombie := preload("res://scripts/mechanic_lab_zombie.gd")

signal bow_drawn
signal bow_released(serial: int, charged: bool, target: Variant)
signal braking_foot_contact(sole: Vector3, incoming: Vector3)
signal tool_ground_cue(cue: Dictionary, serial: int, sample_time: float)
signal tool_swing_audio_cue(index: int, airborne: bool, sample_time: float)
signal tool_landing_audio_cue(serial: int, sample_time: float)
signal tool_landing_accent_cue(serial: int, sample_time: float)
signal tool_recovery_landing_cue(serial: int, sample_time: float)

# Native capsule peaks at 2.428 m, 0.70 m above the measured ballistic arc.
const TAKEOFF_LIFT := 0.70
const TAKEOFF_WINDOW := 0.12
const BOW_MIN_DRAW_SECONDS := 0.10
const BOW_DRAW_BLEND_SECONDS := 0.12
const BOW_RECOVERY_TAP_SECONDS := 0.16
enum BowRecoveryInput { NONE, PRESSED, RELEASED }
const IDLE_GESTURE_BLEND_SECONDS := 0.18
const MIN_WALL_STEP_PROGRESS := 0.10
const BRAKE_MIN_SPEED := 5.0
const BRAKE_MIN_RUN_SECONDS := 0.15
const BRAKE_SUPPORT_WINDOW := 0.12
const BRAKE_TURN_DOT := 0.17
const BRAKE_SPEED_RETENTION := 0.65
const POST_LANDING_STEP_INTERVAL := 0.10
const BLADE_TRAIL_WALL_GAP := 0.012
const STEP_MIN_HEIGHT := 0.12
const STEP_MAX_HEIGHT := 1.002
const STEP_DURATION := 0.24
const STEP_APPROACH_REACH := 0.075
const STEP_ATTACK_TAP_SECONDS := 0.35
const CROWD_PUSH_OFF_BUFFER_SECONDS := 0.08
const CROWD_SLIDE_SPEED := 2.2
const CROWD_SLIDE_ACCELERATION := 20.0
const CROWD_SLIDE_RETRY := 0.15
const CROWD_SLIDE_REACH := 1.1
const CROWD_SLIDE_MIN_REACH := 0.18
const CROWD_SLIDE_PROBE_CLEARANCE := 0.025
const CROWD_STALL_SECONDS := 0.10
const CROWD_STEER_RELEASE_SECONDS := 1.0 / 30.0
const CROWD_MAX_STALL_SECONDS := 0.26
const CROWD_ESCAPE_MIN_SPEED := 0.20
const CROWD_MIN_SUPPORT_DOT := 0.02
const CROWD_GLANCE_ANGLE := deg_to_rad(1.0)
const FLOOR_ANGLE_TOLERANCE := 0.01

var auto_step_enabled := false
var _auto_step := LabStepUp.new(^"BodyCollision", 0.5, STEP_APPROACH_REACH, true)
var _crowd_support := Vector3.ZERO
var _crowd_wall_contact := false
var _crowd_push_off_available := true
var _crowd_push_off_buffer_left := 0.0
var _crowd_push_off_this_tick := false
var _crowd_slide := Vector3.ZERO
var _crowd_slide_left := 0.0
var _crowd_slide_retry := 0.0
var _crowd_slide_probe := KinematicCollision3D.new()
var _crowd_stall_time := 0.0
var _crowd_stall_start := Vector3.ZERO
var _crowd_descent_active := false
var _crowd_descent_probe: PhysicsShapeQueryParameters3D
var _step_attack_left := -1.0
var _step_attack_held := false
var crossbow_equipped := false
var rifle: Rifle
var crossbow_can_fire: Callable
var crossbow_release_pose_time := 0.0
var gauntlets_equipped := false
var basic_gauntlets_equipped := false
var _crossbow_pose_serial := -1
var _crossbow_mount: MeshInstance3D
var _crossbow_carry_mesh: Mesh
var _crossbow_recoil_mesh: Mesh
var _crossbow_socket: BoneAttachment3D
var _crossbow_carry_bone := -1
var _crossbow_recoil_bone := -1
var tool_air_hold := -1.0
var tool_air_loop := -1.0
var tool_air_landing := -1.0
var sabre_landing_cues: Array = []
var bow_equipped := false
var bow_release_pose_time := INF
var bow_target: Callable
var bow_can_draw: Callable
var _bow_mount: MeshInstance3D
var _bow_socket: BoneAttachment3D
var _bow_meshes: Array[Mesh]
var _bow_grip_from := Transform3D.IDENTITY
var _bow_down := false
var _bow_drawing := false
var _bow_release_pending := false
var _bow_held_seconds := 0.0
var _bow_charge_ready_time := INF
var _bow_draw_seconds := 0.0
var _bow_recovery := 0.0
var _bow_recovery_input := BowRecoveryInput.NONE
var _bow_action_time := 0.0
var _bow_aim_tick := -1
var _bow_aim: Variant
var _weapon_clip_bake_fps := 120.0
var _prepared_crossbow_clips: Dictionary[String, Node3D] = {}
var _prepared_gauntlet_clips: Dictionary[String, Node3D] = {}
var hitstop_seconds := 0.0:
	set(value):
		hitstop_seconds = value
		if value <= 0.0:
			_pending_hitstop_serial = -1
			combo.impact_pause_left = 0.0
var _pending_hitstop_serial := -1
var _manual_melee_serial := -1
var _aim_support_y := INF
var _takeoff_attack_pressed := false
var _landed_dive_serial := -1
var _brake_run_motion := Vector2.ZERO
var _brake_run_seconds := 0.0
var _brake_incoming := Vector2.ZERO
var _brake_expires := 0.0
var presented_blade_boxes: Array[Dictionary] = []
var presented_blade_bounds: AABB

func _init() -> void:
	combo = LabCombo.new()

func _ready() -> void:
	super._ready()
	attack_accepted.connect(_on_melee_aim_attack_accepted)
	heavy_jump_landed.connect(func(_point, _facing, serial, _height): _landed_dive_serial = serial)
	effects.trail_end_fraction = _blade_trail_end_fraction
	effects.presented_blade_fraction = _presented_blade_fraction
	effects.rounded_ribbon_clearance = _rounded_ribbon_clears_boxes

func _blade_trail_end_fraction(base: Vector3, tip: Vector3) -> float:
	var span := base.distance_to(tip)
	if span <= 0.000001:
		return 1.0
	var space := get_world_3d().direct_space_state
	var ray := PhysicsRayQueryParameters3D.create(base, tip, 1, [get_rid()])
	var wall_normal_limit := cos(floor_max_angle)
	var wall := space.intersect_ray(ray)
	var blade_fraction := 1.0
	if not wall.is_empty() and absf(wall.normal.y) < wall_normal_limit:
		blade_fraction = maxf(0.0, (base.distance_to(wall.position) - BLADE_TRAIL_WALL_GAP) / span)
	# An exaggerated swing can carry both blade markers through a wall in
	# one pose. Keep that disconnected segment out of the ribbon.
	ray.from = Vector3(global_position.x, base.y, global_position.z)
	ray.to = base
	if not ray.from.is_equal_approx(ray.to):
		wall = space.intersect_ray(ray)
		if not wall.is_empty() and absf(wall.normal.y) < wall_normal_limit:
			return 0.0
	return blade_fraction

func _rounded_ribbon_clears_boxes(bounds: AABB) -> bool:
	var padded := bounds.grow(BLADE_TRAIL_WALL_GAP)
	if presented_blade_boxes.is_empty() or not presented_blade_bounds.encloses(padded):
		return false
	for box in presented_blade_boxes:
		var pose: Transform3D = box.transform
		var size: Vector3 = box.size
		var local_box := AABB(-size * 0.5, size)
		# World bounds include empty corners around a rotated box. Require
		# overlap in its own axes as well before falling back to fragment clipping.
		if padded.intersects(pose * local_box) and (pose.affine_inverse() * padded).intersects(local_box):
			return false
	return true

func _presented_blade_fraction(base: Vector3, tip: Vector3, origin: Vector2) -> float:
	# Reuse the complete set of nearby static boxes found on the physics tick.
	if presented_blade_boxes.is_empty():
		return -1.0
	var span := base.distance_to(tip)
	if span <= 0.000001:
		return -1.0
	var actor_at_blade_height := Vector3(origin.x, base.y, origin.y)
	if not presented_blade_bounds.has_point(actor_at_blade_height) or not presented_blade_bounds.has_point(base) \
			or not presented_blade_bounds.has_point(tip):
		return -1.0
	# Each result records the segment fraction and absolute Y of the entry
	# normal. Resolve the first surface before classifying it, like the ray.
	var probe_grip := not actor_at_blade_height.is_equal_approx(base)
	var grip_hit := Vector2(INF, 1.0)
	var blade_hit := Vector2(INF, 1.0)
	for box in presented_blade_boxes:
		var size: Vector3 = box.size
		var bounds := AABB(-size * 0.5, size)
		var inverse: Transform3D = box.transform.affine_inverse()
		var local_base := inverse * base
		var local_origin := inverse * actor_at_blade_height
		# A ray starting inside a box can have a different hit convention.
		if bounds.has_point(local_base) or bounds.has_point(local_origin):
			return -1.0
		var normal_from_local := inverse.basis.transposed()
		if probe_grip:
			grip_hit = _nearest_blade_box_entry(grip_hit, bounds, local_origin, local_base, normal_from_local)
		blade_hit = _nearest_blade_box_entry(blade_hit, bounds, local_base, inverse * tip, normal_from_local)
	var wall_normal_limit := cos(floor_max_angle)
	if grip_hit.y < wall_normal_limit:
		return 0.0
	if blade_hit.y < wall_normal_limit:
		return clampf(blade_hit.x - BLADE_TRAIL_WALL_GAP / span, 0.0, 1.0)
	return 1.0

static func _nearest_blade_box_entry(nearest: Vector2, bounds: AABB, from: Vector3, to: Vector3,
		normal_from_local: Basis) -> Vector2:
	var entry: Variant = bounds.intersects_segment(from, to)
	if entry == null:
		return nearest
	var segment := to - from
	var fraction := (Vector3(entry) - from).dot(segment) / segment.length_squared()
	if fraction >= nearest.x:
		return nearest
	var face: Vector3 = ((entry - bounds.get_center()) / bounds.size).abs()
	var normal := normal_from_local[face.max_axis_index()].normalized()
	return Vector2(fraction, absf(normal.y))

func confirm_ground_melee_contact(serial: int) -> void:
	if not _grounded or not review_clip.is_empty():
		return
	combo.confirm_ground_contact(serial)
	if hitstop_seconds > 0.0:
		_pending_hitstop_serial = serial

func source_step_dust_size() -> float:
	# Shot and recovery replace the upper body clip while crossbow steps
	# still use the audio-only locomotion effects.
	if crossbow_equipped and active_clip in [CrossPollinator.SHOT, CrossPollinator.RECOVERY]:
		return 0.0
	# The A&S Shovel run takes the verified MD2 Master Run dust profile.
	# Emit it from the supported sole already sampled by the Lab.
	if hybrid_motion != null and hybrid_motion.uses_shovel_run(self, active_clip):
		return 1.0
	var step_clip := active_clip
	# During a moving attack, the leg pose can advance a separate gait.
	if step_clip not in GAITS and _gait_cycles_this_tick > 0.0 and source_gait != null:
		if bow_equipped and step_clip == Bow.ACTION and hybrid_motion != null:
			step_clip = "Run" if hybrid_motion.run_weight > 0.5 else "Walk"
		else:
			var gait: Dictionary = source_gait.state(_animation_motion_speed)
			step_clip = gait.right if float(gait.weight) > 0.5 else gait.left
	var source: String = clips.get(step_clip, {}).get("source_name", "")
	# Use the verified Master effects as the Curved Greatsword fallback.
	match source:
		"Player_Master_Run", "Player_2H_Medium_Run":
			return 1.0
		"Player_Master_Walk", "Player_2H_Medium_Walk", "Player_Crossbow_Walk", "Player_Crossbow_Run":
			return 0.0
	return -1.0

func configure_crossbow_mount(mount: MeshInstance3D, carry_mesh: Mesh, recoil_mesh: Mesh) -> void:
	_crossbow_mount = mount
	_crossbow_carry_mesh = carry_mesh
	_crossbow_recoil_mesh = recoil_mesh
	_crossbow_socket = mount.get_parent() as BoneAttachment3D
	_crossbow_carry_bone = skeleton.find_bone(&"J_L_Weapon")
	_crossbow_recoil_bone = skeleton.find_bone(&"J_L_Weapon1")

func configure_bow_mount(mount: MeshInstance3D, meshes: Array[Mesh]) -> void:
	_bow_mount = mount
	_bow_socket = mount.get_parent() as BoneAttachment3D
	_bow_meshes = meshes

func bow_busy() -> bool:
	return _bow_down or _bow_drawing or _bow_recovery > 0.0

func bow_charge_cue_age(display_time: float) -> float:
	if not bow_equipped or is_dead or not review_clip.is_empty():
		return -1.0
	if not _bow_drawing and _bow_recovery <= 0.0:
		return -1.0
	# Input and physics may have released the bow while the old draw pose is still on screen.
	if display_time + 0.000001 >= bow_release_pose_time:
		return -1.0
	var age := display_time - _bow_charge_ready_time
	return maxf(0.0, age) if age >= -0.000001 else -1.0

func _refresh_markers() -> void:
	super._refresh_markers()
	if rifle != null:
		rifle.sync_mount()
	if bow_equipped and _bow_mount != null:
		var in_action := active_clip == Bow.ACTION
		var state := Bow.mesh_state(_bow_action_time) if in_action else 0
		var hand := skeleton.get_bone_global_pose(_bow_socket.bone_idx)
		_bow_socket.transform = hand
		var grip := Bow.ACTION_GRIP if in_action else Transform3D.IDENTITY
		_bow_mount.transform = _bow_grip_from.interpolate_with(grip, source_transition.incoming_weight)
		if _bow_mount.mesh != _bow_meshes[state]:
			_bow_mount.mesh = _bow_meshes[state]
	if not crossbow_equipped or _crossbow_mount == null:
		return
	var hand := skeleton.get_bone_global_pose(_crossbow_socket.bone_idx)
	var carry := skeleton.get_bone_global_pose(_crossbow_carry_bone)
	var recoil := skeleton.get_bone_global_pose(_crossbow_recoil_bone)
	var recoiling := recoil.basis.x.length_squared() > carry.basis.x.length_squared()
	var weapon := recoil if recoiling else carry
	# The source switches models by collapsing one weapon branch. Use a
	# single full-size instance so transitions never interpolate that scale.
	var relative := (hand.affine_inverse() * weapon).orthonormalized()
	_crossbow_socket.transform = hand
	_crossbow_mount.transform = relative * Transform3D(Basis.IDENTITY, CrossPollinator.MESH_OFFSET)
	var mesh := _crossbow_recoil_mesh if recoiling else _crossbow_carry_mesh
	if _crossbow_mount.mesh != mesh:
		_crossbow_mount.mesh = mesh

func _create_hybrid_motion() -> RefCounted:
	return LabLocomotion.new()

func rifle_expression_clip(entry: Dictionary) -> Animation:
	# Keep the verified source scene available for the actual crossbow.
	# Retargeting consumes its import, so give it a detached copy.
	var path: String = entry.path
	if not _prepared_crossbow_clips.has(path):
		prepare_crossbow_clip(entry)
	elif FileAccess.get_sha256(path) != entry.sha256:
		return null
	var source: Node3D = _prepared_crossbow_clips.get(path)
	if source == null:
		return null
	_prepared_crossbow_clips[path] = source.duplicate(0) as Node3D
	var clip := _retarget_private_clip(path, entry.duration)
	_prepared_crossbow_clips[path] = source
	return clip

func prepare_crossbow_clip(entry: Dictionary) -> void:
	_prepare_weapon_clip(entry, _prepared_crossbow_clips, CrossPollinator.CLIP_BAKE_FPS)

func prepare_gauntlet_clip(entry: Dictionary) -> void:
	_prepare_weapon_clip(entry, _prepared_gauntlet_clips)

func _prepare_weapon_clip(entry: Dictionary, cache: Dictionary[String, Node3D], bake_fps := 120.0) -> void:
	var path: String = entry.path
	if path.is_empty() or cache.has(path) or not FileAccess.file_exists(path):
		return
	if FileAccess.get_sha256(path) != entry.sha256:
		return
	var scene := load_private_model(path, GLTFDocument.IMPORT_FLAG_DISCARD_MESHES_AND_MATERIALS, bake_fps)
	if scene != null:
		cache[path] = scene

func clear_prepared_crossbow_clips() -> void:
	_clear_prepared_weapon_clips(_prepared_crossbow_clips)

func clear_prepared_gauntlet_clips() -> void:
	_clear_prepared_weapon_clips(_prepared_gauntlet_clips)

func _clear_prepared_weapon_clips(cache: Dictionary[String, Node3D]) -> void:
	for scene: Node3D in cache.values():
		scene.free()
	cache.clear()

func _exit_tree() -> void:
	clear_prepared_crossbow_clips()
	clear_prepared_gauntlet_clips()

func _load_private_clip_library(entries: Array, library_name: StringName, combat_config: Variant = null,
		reuse_verified_sources := false) -> bool:
	# Both ranged weapons give the same source clip separate shot and recovery entries.
	var shared_source := reuse_verified_sources or library_name in [Bow.BOW_LIBRARY, CrossPollinator.LIBRARY]
	if library_name in [CrossPollinator.LIBRARY, CrossPollinator.LOCOMOTION_LIBRARY]:
		_weapon_clip_bake_fps = CrossPollinator.CLIP_BAKE_FPS
	elif library_name in [CurvedGreatsword.LIBRARY, CurvedGreatsword.LOCOMOTION_LIBRARY,
			CurvedGreatsword.AIR_LIBRARY, CurvedGreatsword.INSPECT_LIBRARY]:
		_weapon_clip_bake_fps = CurvedGreatsword.CLIP_BAKE_FPS
	var loaded := super._load_private_clip_library(entries, library_name, combat_config, shared_source)
	_weapon_clip_bake_fps = 120.0
	return loaded

func _import_private_clip_scene(path: String) -> Node3D:
	# The calling loader rechecks the source checksum before reaching here.
	var cache := _prepared_crossbow_clips if _prepared_crossbow_clips.has(path) else _prepared_gauntlet_clips
	var scene: Node3D = cache.get(path)
	if scene != null:
		cache.erase(path)
	else:
		scene = load_private_model(path, GLTFDocument.IMPORT_FLAG_DISCARD_MESHES_AND_MATERIALS, _weapon_clip_bake_fps)
	return scene

func _post_landing_step_interval() -> float:
	# Absorb the touchdown settling pose and admit the first running stride.
	return POST_LANDING_STEP_INTERVAL

func _physics_process(delta: float) -> void:
	var was_grounded := _grounded
	if was_grounded:
		_aim_support_y = global_position.y
	# A landing pose can outlive its platform. Leave it before the parent
	# re-arms double gravity and a second impact for the same attack.
	if combo.phase == &"air_attack" and combo.serial == _landed_dive_serial and not has_ground_support():
		combo.cancel()
	if was_grounded and combo.ground_windup_active():
		_remember_manual_melee_aim(combo.serial)
	var attack_pressed := _takeoff_attack_pressed
	var keep_attack_held: bool = combo.held
	_takeoff_attack_pressed = false
	if crossbow_equipped and combo.held and not _crossbow_has_ammo():
		# Let the final shot recover while the physical trigger stays held.
		combo.attack(false)
	var planted_bow := _bow_locks_ground_movement()
	var direction_before := requested_direction
	var jump_before := requested_jump
	if planted_bow:
		requested_direction = Vector2.ZERO
		requested_jump = false
		velocity.x = 0.0
		velocity.z = 0.0
	_crowd_push_off_this_tick = false
	var shots_before := rifle.shots if rifle != null else 0
	super._physics_process(delta)
	if rifle != null and rifle.motion.launcher and _grounded and active_clip == "JumpLanding" \
			and _uses_native_jump_pose(active_clip) and foot_placement != null and review_clip.is_empty() and not is_dead:
		# The native landing bypasses placement, but the launcher blends
		# its own legs over that pose. Clear the ground without locking a step.
		foot_placement.apply(delta, true, false, false, combo.serial)
		_refresh_markers()
	if rifle != null and rifle.motion.launcher and foot_placement != null and review_clip.is_empty() and not is_dead:
		_launcher_step_clearance(delta)
	else:
		_boot_turn.fill(Vector3.ZERO)
	if rifle != null and rifle.shots > shots_before:
		_align_shot_heading()
	if _crowd_wall_contact and _crowd_stall_time > 0.0 and _crowd_stall_time + delta >= CROWD_STALL_SECONDS:
		var fall_speed := (global_position.y - _crowd_stall_start.y) / _crowd_stall_time
		if fall_speed >= -CROWD_ESCAPE_MIN_SPEED:
			# A wedge can stop the fall without setting Godot's floor flag.
			# Discard velocity already absorbed by the contact before releasing it.
			velocity.y = maxf(velocity.y, minf(0.0, fall_speed))
	_advance_step_attack(delta)
	var attack_on_takeoff := attack_pressed and (was_grounded or _crowd_push_off_this_tick)
	if attack_on_takeoff and not _grounded and _jump_stage == "JumpTakeoff" and not combo.active():
		# Jump cancels the current combo. Carry a fresh press into the air
		# after takeoff physics, including a tap released before this tick.
		_dispatch_attack(true)
		if not keep_attack_held:
			_dispatch_attack(false)
	if _pending_hitstop_serial >= 0:
		# Movement was already forecast for the contact tick. Start the hold
		# on the next tick so capsule, montage and buffered input stay in sync.
		if not is_dead and _grounded:
			combo.pause_after_contact(_pending_hitstop_serial, hitstop_seconds)
		_pending_hitstop_serial = -1
	if planted_bow:
		requested_direction = direction_before
		requested_jump = jump_before
	if crossbow_equipped and not is_dead and (_left or _e) and not combo.held and _step_attack_left < 0.0:
		# Re-arm a held trigger after jumping or when ammunition returns.
		attack(true)

# Hitscan and hit reactions use the new facing immediately. Turn the previous
# render sample about its own feet, retaining stride, position and pose timing.
func _align_shot_heading() -> void:
	var before: Dictionary = render_presenter.previous
	var after: Dictionary = render_presenter.current
	if before.is_empty() or after.is_empty():
		return
	var from_axis := Transform3D(before.rig).basis.z
	var to_axis := Transform3D(after.rig).basis.z
	var yaw := wrapf(atan2(to_axis.x, to_axis.z) - atan2(from_axis.x, from_axis.z), -PI, PI)
	if is_zero_approx(yaw):
		return
	var turn := Basis(Vector3.UP, yaw)
	var pivot: Vector3 = before.actor
	var offset := Transform3D(turn, pivot - turn * pivot)
	before.rig = offset * Transform3D(before.rig)
	for transforms: Array in [before.world, before.meshes]:
		for i in transforms.size():
			transforms[i] = offset * Transform3D(transforms[i])

func _resolve_jump_press(pressed: bool, input_enabled: bool, delta: float) -> bool:
	if not pressed and _crowd_push_off_buffer_left <= 0.0:
		return false
	if (not using_original_source or not input_enabled or not _crowd_push_off_available
			or velocity.y > 0.0 or smooth_step_active):
		_crowd_push_off_buffer_left = 0.0
		return pressed
	_crowd_push_off_buffer_left = maxf(0.0, _crowd_push_off_buffer_left - delta)
	if _crowd_support.is_zero_approx() or _crowd_support_direction().is_zero_approx():
		# Keep a fresh tap on descent long enough for the next capsule contact.
		if (pressed and _jump_stage == "JumpAirborne" and not has_ground_support()
				and _time_since_grounded + delta > coyote_time):
			_crowd_push_off_buffer_left = CROWD_PUSH_OFF_BUFFER_SECONDS
		return pressed
	if not pressed and _crowd_push_off_buffer_left <= 0.0:
		return false
	# Feed the normal jump gate without turning a living capsule into level support.
	# The base controller adds this tick before checking its coyote window.
	_time_since_grounded = -delta
	_crowd_push_off_available = false
	_crowd_push_off_buffer_left = 0.0
	_crowd_push_off_this_tick = true
	return true

func _bow_locks_ground_movement() -> bool:
	# The MD2 controller input tree runs ranged aim instead of PlayerMove
	# while the ranged input is held. Release hands control back to movement.
	return bow_equipped and _bow_drawing and not _bow_release_pending and has_ground_support()

func _live_movement_input_enabled() -> bool:
	return not _bow_locks_ground_movement() and super._live_movement_input_enabled()

func has_ground_support() -> bool:
	return super.has_ground_support() and _crowd_support.is_zero_approx()

func movement_measurements() -> Dictionary:
	var report := super.movement_measurements()
	if measured_jump_active and report.has("jump_physics"):
		report.jump_physics.unexplained_root_advance_applied = true
		report.jump_physics.scope = "Lab: measured arc plus collision-tested takeoff lift, native easing unknown."
		report.jump_physics.takeoff_lift_m = TAKEOFF_LIFT
		report.jump_physics.peak_m = jump_height + TAKEOFF_LIFT
	return report

func _move_actor(delta: float, intent: Vector2, allow_step: bool) -> bool:
	_leave_crowd_support(delta, intent)
	var free_descent := _needs_crowd_descent(delta, intent)
	var stepping := false
	var uses_step := auto_step_enabled or _auto_step.active
	if uses_step:
		var direction := Vector3(intent.x, 0.0, intent.y)
		var movement := Vector3(velocity.x, 0.0, velocity.z)
		var following_intent := movement.normalized().dot(direction.normalized()) >= 0.9
		stepping = _auto_step.before_move(self, direction, delta,
			auto_step_enabled and allow_step and not free_descent and _crowd_support.is_zero_approx() \
				and (_auto_step.active or following_intent),
			STEP_MIN_HEIGHT, STEP_MAX_HEIGHT, STEP_DURATION)
	var on_crowd := not _crowd_support.is_zero_approx()
	var crowd_slide := not free_descent and floor_block_on_wall and velocity.y <= 0.0 \
		and not intent.is_zero_approx() and (on_crowd or (allow_step and not stepping and has_ground_support())) \
		and _has_crowd_walls_only()
	var slide_angle := wall_min_slide_angle
	var movement_mask := collision_mask
	if free_descent:
		collision_mask = movement_mask & ~LabZombie.LIVING_ZOMBIE_LAYER
	elif crowd_slide and on_crowd:
		# Adjacent capsules can register both floor and wall when landing on heads.
		floor_block_on_wall = false
	elif crowd_slide:
		# On terrain retain solid contact, but let a shallow tangent build around
		# the capsule. A small dead zone keeps a dead-centre approach stable.
		wall_min_slide_angle = minf(slide_angle, CROWD_GLANCE_ANGLE)
	# Ease out the observed offset over the first half of takeoff. Include it
	# in the collision sweep only. The actor restores ballistic velocity after
	# the move unless the ceiling stopped the ascent.
	var rise_limit := INF
	if (measured_jump_active and review_clip.is_empty() and _jump_stage == "JumpTakeoff"
			and velocity.y > 0.0 and _jump_time < TAKEOFF_WINDOW and delta > 0.0):
		rise_limit = velocity.y - gravity * delta * (1.0 if _heavy_slam_active else 0.5)
		var remaining := 1.0 - _jump_time / TAKEOFF_WINDOW
		var after := maxf(0.0, remaining - delta / TAKEOFF_WINDOW)
		velocity.y += TAKEOFF_LIFT * (remaining * remaining - after * after) / delta
	var launching := _jump_stage == "JumpTakeoff" and velocity.y > 0.0 and not intent.is_zero_approx()
	var planar_before := Vector2(velocity.x, velocity.z) if launching else Vector2.ZERO
	var incoming_speed := Vector2(velocity.x, velocity.z).length()
	move_and_slide()
	# Keep some momentum around a living shoulder while rising, only
	# along a resolved slide that still advances in the input direction.
	if velocity.y > 0.0 and not intent.is_zero_approx() and _has_crowd_wall_contact():
		var outgoing := Vector2(velocity.x, velocity.z)
		var speed := outgoing.length()
		if outgoing.dot(intent) > 0.01 and speed < incoming_speed:
			outgoing *= lerpf(speed, incoming_speed, 0.5) / speed
			velocity.x = outgoing.x
			velocity.z = outgoing.y
	# The actor skips its midpoint correction on ceiling contact. Discard
	# extra sweep lift and keep only ballistic speed after clearing a mob.
	if is_on_ceiling() and is_finite(rise_limit):
		velocity.y = minf(velocity.y, rise_limit)
	if launching and velocity.y > 0.0 and not planar_before.is_zero_approx() and _has_crowd_wall_contact(true):
		# A glancing capsule can redirect vertical takeoff lift into a
		# backwards launch. Keep the swept position and lateral deflection.
		var planar := Vector2(velocity.x, velocity.z)
		if planar.dot(planar_before) < 0.0:
			planar = planar.slide(planar_before.normalized())
		planar = planar.limit_length(planar_before.length())
		velocity.x = planar.x
		velocity.z = planar.y
	if is_on_ceiling() and is_finite(rise_limit) and velocity.y > 0.0 and velocity.y < rise_limit:
		if _cleared_overhead_mob(rise_limit * delta, velocity.slide(up_direction) * delta):
			velocity.y = rise_limit
	if free_descent:
		collision_mask = movement_mask
	elif crowd_slide and on_crowd:
		floor_block_on_wall = true
	elif crowd_slide:
		wall_min_slide_angle = slide_angle
	if uses_step:
		_auto_step.after_move(self, stepping)
	_crowd_support = Vector3.ZERO if free_descent else _crowd_support_direction()
	_crowd_wall_contact = not free_descent and not stepping and velocity.y <= 0.0 \
		and _has_crowd_wall_contact()
	_crowd_slide_left -= maxf(0.0, get_position_delta().dot(_crowd_slide))
	if has_ground_support():
		_crowd_stall_time = 0.0
		_crowd_push_off_available = true
		_crowd_push_off_buffer_left = 0.0
		_clear_crowd_slide()
	if stepping and not _auto_step.active and is_on_floor():
		velocity.y = minf(0.0, velocity.y)
	# A map may first detect a short step down after the collision sweep.
	return _auto_step.active

func _needs_crowd_descent(delta: float, intent: Vector2) -> bool:
	# Complete an escaping fall so adjacent capsules cannot catch it again.
	if _crowd_descent_active and velocity.y <= 0.0 and not has_ground_support():
		return true
	if not _crowd_descent_active:
		if _jump_stage == "JumpTakeoff" and velocity.y > 0.0:
			_crowd_stall_time = 0.0
			return false
		if _crowd_stall_time == 0.0:
			if _crowd_support.is_zero_approx() and not _crowd_wall_contact:
				return false
			_crowd_stall_start = global_position
		# Adjacent capsules can alternate between floor and wall contacts while
		# pushing the player back to the same spot. Measure net travel across the
		# whole window so a single recovery movement cannot reset it.
		_crowd_stall_time += delta
		# A moving head can bob down a few centimetres, repeatedly resetting
		# the stall window. Release a steered landing on confirmed living
		# support before counting that motion as progress toward terrain.
		if (not intent.is_zero_approx() and not _crowd_support.is_zero_approx()
				and _crowd_stall_time >= CROWD_STEER_RELEASE_SECONDS):
			_crowd_stall_time = 0.0
			_crowd_descent_active = true
			return true
		if _crowd_stall_time < CROWD_STALL_SECONDS:
			return false
		var travel := global_position - _crowd_stall_start
		var direction := Vector3(intent.x, 0.0, intent.y).normalized()
		# Without input, an assisted slide still counts as progress toward the floor.
		var planar_travel := travel.slide(up_direction)
		var progress := planar_travel.length() if direction.is_zero_approx() else planar_travel.dot(direction)
		var minimum_travel := CROWD_ESCAPE_MIN_SPEED * _crowd_stall_time
		if travel.dot(up_direction) < -minimum_travel:
			_crowd_stall_time = 0.0
			return false
		if progress >= minimum_travel and _crowd_stall_time < CROWD_MAX_STALL_SECONDS:
			return false
		_crowd_stall_time = 0.0
	# Confirm the stall still involves a living capsule. After descent,
	# restore normal collision as soon as the player has room.
	var body := $BodyCollision as CollisionShape3D
	if _crowd_descent_probe == null:
		_crowd_descent_probe = PhysicsShapeQueryParameters3D.new()
		_crowd_descent_probe.collision_mask = LabZombie.LIVING_ZOMBIE_LAYER
		_crowd_descent_probe.margin = maxf(safe_margin, 0.02)
	_crowd_descent_probe.shape = body.shape
	_crowd_descent_probe.transform = body.global_transform
	_crowd_descent_active = not get_world_3d().direct_space_state.intersect_shape(_crowd_descent_probe, 1).is_empty()
	return _crowd_descent_active

func _cleared_overhead_mob(reach: float, lateral: Vector3) -> bool:
	var ceiling_limit := -cos(floor_max_angle + FLOOR_ANGLE_TOLERANCE)
	var brushed_mob := false
	for i in get_slide_collision_count():
		var hit := get_slide_collision(i)
		for j in hit.get_collision_count():
			if hit.get_normal(j).dot(up_direction) > ceiling_limit:
				continue
			var zombie := hit.get_collider(j) as LabZombie
			if zombie == null or zombie.health <= 0:
				return false
			brushed_mob = true
	if not brushed_mob:
		return false
	var rise := up_direction * reach
	if not test_move(global_transform, rise, null, safe_margin):
		return true
	# A side contact can redirect the jump out from under the lip.
	# Probe the capped outgoing motion without moving the body.
	var hit_side := KinematicCollision3D.new()
	if not test_move(global_transform, rise + lateral, hit_side, safe_margin):
		return true
	var normal := hit_side.get_normal()
	if absf(normal.dot(up_direction)) > 0.001:
		return false
	return not test_move(global_transform.translated(hit_side.get_travel()),
		hit_side.get_remainder().slide(normal), null, safe_margin)

func _has_crowd_wall_contact(include_overhang := false) -> bool:
	# A descending capsule can be wedged against the side of a zombie.
	# Even an almost horizontal normal can block downward travel in a crowd.
	if not is_on_wall() or is_on_floor():
		return false
	for i in get_slide_collision_count():
		var hit := get_slide_collision(i)
		for contact in hit.get_collision_count():
			if not include_overhang and hit.get_normal(contact).dot(up_direction) < -CROWD_MIN_SUPPORT_DOT:
				continue
			var zombie := hit.get_collider(contact) as LabZombie
			if zombie != null and zombie.health > 0:
				return true
	return false

func _has_crowd_walls_only() -> bool:
	if not is_on_wall():
		return false
	var floor_limit := cos(floor_max_angle + FLOOR_ANGLE_TOLERANCE)
	var crowd_wall := false
	for i in get_slide_collision_count():
		var hit := get_slide_collision(i)
		for j in hit.get_collision_count():
			if absf(hit.get_normal(j).dot(up_direction)) >= floor_limit:
				continue
			var zombie := hit.get_collider(j) as LabZombie
			if zombie == null or zombie.health <= 0:
				return false
			crowd_wall = true
	return crowd_wall

func _crowd_support_direction() -> Vector3:
	if not is_on_floor():
		return Vector3.ZERO
	var contact_on_zombie := false
	var outward := Vector3.ZERO
	var floor_limit := cos(floor_max_angle + FLOOR_ANGLE_TOLERANCE)
	var collisions := get_slide_collision_count()
	for index in range(collisions + 1):
		var hit: KinematicCollision3D
		if index < collisions:
			hit = get_slide_collision(index)
		else:
			# Floor snap can retain support without recording a slide collision.
			var descended := get_position_delta().dot(up_direction) < -safe_margin
			if contact_on_zombie or (_crowd_support.is_zero_approx() and not descended):
				break
			var snap := maxf(floor_snap_length, safe_margin)
			if not test_move(global_transform, -up_direction * snap, _crowd_slide_probe, safe_margin, true, 4):
				break
			hit = _crowd_slide_probe
		for contact in hit.get_collision_count():
			var normal := hit.get_normal(contact)
			var up := normal.dot(up_direction)
			var zombie := hit.get_collider(contact) as LabZombie
			if zombie == null or zombie.health <= 0:
				if up >= floor_limit:
					return Vector3.ZERO
			elif up > CROWD_MIN_SUPPORT_DOT:
				# Two steep capsule normals can combine into engine floor support.
				contact_on_zombie = true
				outward += normal.slide(up_direction)
	if not contact_on_zombie:
		return Vector3.ZERO
	return visual.global_basis.z.slide(up_direction).normalized() \
		if outward.length_squared() < 0.01 else outward.normalized()

func _leave_crowd_support(delta: float, intent: Vector2) -> void:
	# Keep player steering when there is input. The assist only settles a fall
	# that would otherwise balance on top of one or more round mob capsules.
	if not intent.is_zero_approx() or velocity.y > 0.0:
		_clear_crowd_slide()
		return
	if _crowd_support.is_zero_approx() and _crowd_slide_left <= 0.0:
		return
	_crowd_slide_retry -= delta
	if not _crowd_support.is_zero_approx() and _crowd_slide_retry <= 0.0 \
			and (_crowd_slide_left <= 0.0 or current_speed < 0.25):
		_pick_crowd_slide()
		_crowd_slide_retry = CROWD_SLIDE_RETRY
	if _crowd_slide_left <= 0.0:
		return
	var target_speed := minf(CROWD_SLIDE_SPEED, _crowd_slide_left / delta)
	# The input integrator already decelerated the requested velocity. Ramp
	# using the motion actually achieved on the previous physics tick.
	var planar := get_real_velocity().slide(up_direction).move_toward(_crowd_slide * target_speed,
		CROWD_SLIDE_ACCELERATION * delta)
	velocity = planar + up_direction * velocity.dot(up_direction)

func _pick_crowd_slide() -> void:
	# Search from the actor's actual height with a small probe clearance.
	# The chosen movement still goes through move_and_slide.
	var from := global_transform
	from.origin += up_direction * CROWD_SLIDE_PROBE_CLEARANCE
	var best := Vector3.ZERO
	var best_drop := 0.12
	var short_path := Vector3.ZERO
	var short_reach := 0.0
	var short_drop := best_drop
	var floor_limit := cos(floor_max_angle + FLOOR_ANGLE_TOLERANCE)
	for angle in [0.0, PI / 4.0, -PI / 4.0, PI / 2.0, -PI / 2.0, PI * 0.75, -PI * 0.75, PI]:
		var direction := _crowd_support.rotated(up_direction, angle)
		var reach := CROWD_SLIDE_REACH
		var blocked := test_move(from, direction * reach, _crowd_slide_probe)
		if blocked:
			if not best.is_zero_approx():
				continue
			reach = _crowd_slide_probe.get_travel().dot(direction) - CROWD_SLIDE_PROBE_CLEARANCE
			if reach < CROWD_SLIDE_MIN_REACH:
				continue
		var offset := direction * reach
		if not test_move(from.translated(offset), -up_direction * 2.5, _crowd_slide_probe):
			continue
		var drop := -_crowd_slide_probe.get_travel().dot(up_direction)
		if blocked:
			# A short sweep can leave the crowd before it reaches a wall.
			# Only follow it if the landing probe finds a walkable surface.
			if drop > short_drop + CROWD_SLIDE_PROBE_CLEARANCE + 0.01 \
					and not (_crowd_slide_probe.get_collider() is LabZombie) \
					and _crowd_slide_probe.get_normal().dot(up_direction) >= floor_limit:
				short_drop = drop - CROWD_SLIDE_PROBE_CLEARANCE
				short_path = direction
				short_reach = reach
		elif drop > best_drop + 0.01:
			best_drop = drop
			best = direction
	_crowd_slide = short_path if best.is_zero_approx() else best
	_crowd_slide_left = short_reach if best.is_zero_approx() else CROWD_SLIDE_REACH

# A long sideways stride can put a boot through a riser before the capsule
# reaches it. Rotate the rigid leg at the hip, leaving body motion untouched.
var _boot_turn: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]

func _launcher_step_clearance(delta: float) -> void:
	var rig: Skeleton3D = foot_placement.rig
	var space := get_world_3d().direct_space_state
	for side in 2:
		var sample: Dictionary = foot_placement._samples(side)
		var reach: Vector3 = sample.center - global_position
		reach.y = 0.0
		var turn := Vector3.ZERO
		var bone: int = foot_placement.geometry.legs[side]
		var hip: Vector3 = rig.to_global(rig.get_bone_global_pose(bone).origin)
		# At the stride crossover a corner can reach the wall while the
		# sole centre is still inside the capsule.
		if reach.length_squared() < 0.09:
			for pt: Vector3 in sample.points:
				var corner := Vector3(pt.x - global_position.x, 0.0, pt.z - global_position.z)
				if corner.length_squared() > reach.length_squared():
					reach = corner
		if reach.length_squared() > 0.08:
			var start := global_position + Vector3.UP * 0.08
			var ray := PhysicsRayQueryParameters3D.create(start, start + reach.normalized() * 1.15, 1, [get_rid()])
			var hit := space.intersect_ray(ray)
			if not hit.is_empty() and absf(hit.normal.y) < 0.01:
				var normal: Vector3 = hit.normal
				# Begin retracting slightly ahead of a fast diagonal approach.
				var approach := clampf(-velocity.dot(normal) * delta, 0.0, 0.10)
				var room := maxf(0.0, normal.dot(hip - hit.position) - 0.012 - approach * 0.45)
				var angle := 0.0
				for pt: Vector3 in sample.points:
					var forward := normal.dot(hip - pt)
					var drop := hip.y - pt.y
					if forward <= room or drop < 0.05:
						continue
					var radius := Vector2(forward, drop).length()
					angle = maxf(angle, atan2(forward, drop) - asin(room / radius))
				turn = Vector3.DOWN.cross(normal) * minf(angle, 0.95)
		var previous := _boot_turn[side]
		turn = previous.move_toward(turn, delta * (12.0 if turn.length_squared() > previous.length_squared() else 7.0))
		_boot_turn[side] = turn
		# A descending foot may touch down one tick before the capsule.
		var lift := 0.0
		if not _grounded and velocity.y < 0.0:
			for pt: Vector3 in sample.points:
				if pt.y >= global_position.y:
					continue
				var above := Vector3(pt.x, global_position.y + 0.04, pt.z)
				var floor_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(above, pt, 1, [get_rid()]))
				if not floor_hit.is_empty() and floor_hit.normal.y > 0.7:
					lift = maxf(lift, floor_hit.position.y - pt.y)
		if turn.is_zero_approx() and lift <= 0.0:
			continue
		var pose := rig.get_bone_pose(bone)
		if not foot_placement._saved.has(bone):
			foot_placement._saved[bone] = pose
		var parent := rig.global_basis * rig.get_bone_global_pose(rig.get_bone_parent(bone)).basis
		if not turn.is_zero_approx():
			var rotation := Basis(turn.normalized(), turn.length())
			pose.basis = parent.inverse() * rotation * parent * pose.basis
			for pt: Vector3 in sample.points:
				lift = maxf(lift, global_position.y - (hip + rotation * (pt - hip)).y)
		pose.origin += parent.inverse() * Vector3.UP * minf(lift, 0.065)
		rig.set_bone_pose(bone, pose)

func reset_actor() -> void:
	_boot_turn.fill(Vector3.ZERO)
	# Defeat and repositioning terminate the action, unlike a focus change.
	if rifle != null:
		rifle.release()
	_manual_melee_serial = -1
	_aim_support_y = INF
	_auto_step.reset()
	_crowd_support = Vector3.ZERO
	_crowd_wall_contact = false
	_crowd_stall_time = 0.0
	_crowd_descent_active = false
	_crowd_push_off_available = true
	_clear_crowd_slide()
	super.reset_actor()

# Keep the takeoff plane in the manual target search at the apex. The
# actual muzzle position still determines pitch, reach and obstruction.
func manual_aim_base() -> Vector3:
	var base := global_position
	if not _grounded and _jump_stage in ["JumpTakeoff", "JumpAirborne"]:
		base.y = minf(base.y, _aim_support_y)
	return base

func keeps_manual_melee_aim(serial: int) -> bool:
	return serial == _manual_melee_serial and not bow_equipped and not crossbow_equipped

func _on_melee_aim_attack_accepted(_index: int, clip: String, serial: int) -> void:
	# The combo may start a strike after this tick's facing update.
	if _grounded and clip != "AirAttack":
		_remember_manual_melee_aim(serial)

func _remember_manual_melee_aim(serial: int) -> void:
	if not bow_equipped and not crossbow_equipped and (_q != _c or _right):
		_manual_melee_serial = serial

func _clear_crowd_slide() -> void:
	_crowd_slide = Vector3.ZERO
	_crowd_slide_left = 0.0
	_crowd_slide_retry = 0.0

func clear_braking_contact() -> void:
	_brake_run_motion = Vector2.ZERO
	_brake_run_seconds = 0.0
	_brake_incoming = Vector2.ZERO

func _emit_surface_contact(soles: Array, landed: bool) -> void:
	if smooth_step_active:
		# The gait stays grounded during the lift, but its planted pose
		# cannot supply a floor cue until the capsule reaches the top.
		_surface_feet.fill(false)
		clear_braking_contact()
		return
	super._emit_surface_contact(soles, landed)
	if soles.size() != 2 or landed or not _grounded or is_on_wall() or is_dead \
			or combo.active() or not review_clip.is_empty() or not _live_movement_input_enabled():
		clear_braking_contact()
		return
	var movement := _movement_effect_intent()
	var intent := movement.normalized()
	var requested_speed := movement.length() * (run_speed if _run_requested else walk_speed)
	var actual := get_real_velocity()
	var motion := Vector2(actual.x, actual.z)
	# Arm the cue from sustained running. Short taps and walking cannot arm it.
	var held_heading := intent.dot(_brake_run_motion.normalized())
	if _brake_run_seconds >= BRAKE_MIN_RUN_SECONDS and (held_heading <= BRAKE_TURN_DOT \
			or requested_speed <= _brake_run_motion.length() * BRAKE_SPEED_RETENTION):
		_brake_incoming = _brake_run_motion
		_brake_expires = simulation_clock + BRAKE_SUPPORT_WINDOW
	if _run_requested and motion.length_squared() >= BRAKE_MIN_SPEED * BRAKE_MIN_SPEED \
			and intent.dot(motion.normalized()) >= 0.9:
		if held_heading < 0.9:
			_brake_run_seconds = 0.0
		_brake_run_seconds += get_physics_process_delta_time()
		_brake_run_motion = motion
	else:
		_brake_run_seconds = 0.0
		_brake_run_motion = Vector2.ZERO
	if _brake_incoming.is_zero_approx():
		return
	var incoming_direction := _brake_incoming.normalized()
	var braking_speed := _brake_incoming.length() * BRAKE_SPEED_RETENTION
	if simulation_clock > _brake_expires or (intent.dot(incoming_direction) > BRAKE_TURN_DOT \
			and requested_speed > braking_speed):
		_brake_incoming = Vector2.ZERO
		return
	# Wait for lost forward momentum and a planted sole in the evaluated pose.
	if motion.dot(incoming_direction) > braking_speed:
		return
	var foot := -1
	for side in 2:
		if _surface_feet[side] and (foot < 0 or soles[side].height < soles[foot].height):
			foot = side
	if foot >= 0:
		braking_foot_contact.emit(soles[foot].center, Vector3(_brake_incoming.x, 0.0, _brake_incoming.y))
		_brake_incoming = Vector2.ZERO

func _movement_effect_intent() -> Vector2:
	if scripted_input:
		return requested_direction.limit_length()
	var stick := Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	return (_movement_right * stick.x + _movement_back * stick.y).limit_length()

func accepts_step_during_wall_contact() -> bool:
	if not is_on_wall() or not _move_requested:
		return true
	var direction := _movement_effect_intent()
	var strength := direction.length()
	if is_zero_approx(strength):
		return true
	var motion := get_real_velocity()
	var forward_speed := Vector2(motion.x, motion.z).dot(direction / strength)
	var requested_speed := (run_speed if _run_requested else walk_speed) * strength
	return forward_speed >= requested_speed * MIN_WALL_STEP_PROGRESS

func attack(value: bool) -> void:
	if rifle != null:
		if not is_dead:
			rifle.attack(value)
		return
	if not bow_equipped and auto_step_enabled and (smooth_step_active or _step_attack_left >= 0.0):
		# Starting a ground combo here would stop the lift while the capsule
		# is still in front of the riser. Keep one press for the next support.
		if value and not _step_attack_held and not is_dead:
			_step_attack_left = STEP_ATTACK_TAP_SECONDS
		_step_attack_held = value and _step_attack_left >= 0.0
		return
	if bow_equipped:
		if value:
			if not bow_busy():
				_begin_bow_draw()
			elif not _bow_down and _bow_recovery > 0.0 and _bow_recovery <= BOW_RECOVERY_TAP_SECONDS \
					and _bow_recovery_input == BowRecoveryInput.NONE:
				_bow_recovery_input = BowRecoveryInput.PRESSED
		elif _bow_drawing:
			# The next press can start a later draw, but cannot undo this release.
			_bow_release_pending = true
		elif _bow_recovery_input == BowRecoveryInput.PRESSED:
			_bow_recovery_input = BowRecoveryInput.RELEASED
		_bow_down = value
		return
	_dispatch_attack(value, true)

func _dispatch_attack(value: bool, remember_takeoff := false) -> void:
	if value and crossbow_equipped and not _crossbow_has_ammo():
		return
	if (remember_takeoff and value and not combo.held and not is_dead
			and (crossbow_equipped or aerial_melee_enabled)
			and (_grounded or not _crowd_support.is_zero_approx())):
		_takeoff_attack_pressed = true
	if not crossbow_equipped:
		super.attack(value)
		return
	if value:
		resume_gameplay()
	# The crossbow uses the same action in the air and on the ground.
	# Using the aerial melee phase would start the heavy-slam gravity path.
	combo.attack(value, false)
	if novelty_jump != null and combo.active():
		novelty_jump.cancel()

func _advance_step_attack(delta: float) -> void:
	if _step_attack_left < 0.0:
		return
	_step_attack_left = maxf(0.0, _step_attack_left - delta)
	if is_dead or not auto_step_enabled or (_step_attack_left == 0.0 and not _step_attack_held):
		_clear_step_attack()
		return
	if not smooth_step_active and has_ground_support():
		var held := _step_attack_held
		_clear_step_attack()
		attack(true)
		if not held:
			attack(false)

func _clear_step_attack() -> void:
	_step_attack_left = -1.0
	_step_attack_held = false

func _crossbow_has_ammo() -> bool:
	return crossbow_can_fire.is_valid() and crossbow_can_fire.call()

func _begin_bow_draw() -> void:
	if is_dead or not bow_can_draw.is_valid() or not bow_can_draw.call():
		return
	resume_gameplay()
	if active_clip == Bow.ACTION:
		# Recovery and draw share one clip. Blend the restart from the visible pose.
		_bow_grip_from = _bow_mount.transform
		source_transition.begin(BOW_DRAW_BLEND_SECONDS)
	_bow_drawing = true
	_bow_release_pending = false
	_bow_aim_tick = -1
	_bow_held_seconds = 0.0
	_bow_charge_ready_time = INF
	bow_release_pose_time = INF
	_bow_draw_seconds = 0.0
	_bow_action_time = Bow.DRAW_START
	if novelty_jump != null:
		novelty_jump.cancel()
	bow_drawn.emit()


func release_inputs() -> void:
	if rifle != null:
		rifle.release_inputs()
	_takeoff_attack_pressed = false
	_crowd_push_off_buffer_left = 0.0
	_clear_step_attack()
	# Touch cancellation can bypass the key-up and mouse-up handlers.
	# Clear the input that can re-arm the Crossbow after its ammo returns.
	_e = false
	_left = false
	_bow_down = false
	_bow_drawing = false
	_bow_release_pending = false
	_bow_recovery = 0.0
	_bow_recovery_input = BowRecoveryInput.NONE
	_bow_charge_ready_time = INF
	bow_release_pose_time = INF
	super.release_inputs()

func _play(key: String, blend: float = 0.04) -> void:
	if bow_equipped and _bow_mount != null and active_clip != key:
		_bow_grip_from = _bow_mount.transform if not active_clip.is_empty() else Transform3D.IDENTITY
	if key == Bow.ACTION and review_clip.is_empty():
		super._play(key, blend)
		animation_player.seek(_bow_action_time)
		return
	if crossbow_equipped and combo.active() and review_clip.is_empty():
		if key == CrossPollinator.SHOT and _crossbow_pose_serial != combo.serial:
			_crossbow_pose_serial = combo.serial
			if active_clip == key:
				animation_player.seek(0.0, true)
		elif key == CrossPollinator.RECOVERY and active_clip != key:
			super._play(key, blend)
			animation_player.seek(CrossPollinator.ATTACK_PERIOD, true)
			return
	super._play(key, blend)

func _combat_entry(key: String) -> bool:
	return (bow_equipped and key == Bow.ACTION) or super._combat_entry(key)

func _combat_entry_blend(key: String) -> float:
	if key == Bow.ACTION:
		return BOW_DRAW_BLEND_SECONDS
	var seconds := super._combat_entry_blend(key)
	if key == CrossPollinator.SHOT and active_clip in GAITS:
		# Blend the running stride into the authored shot within one shot period.
		return maxf(seconds, 0.10)
	return seconds

func _combat_stride_pose(phase: float, speed: float) -> Array[Transform3D]:
	if crossbow_equipped and hybrid_motion != null:
		return hybrid_motion.run_pose(phase) if _run_requested else source_gait.sample("Walk", phase)
	return super._combat_stride_pose(phase, speed)

func _combat_stride_period(speed: float, state: Dictionary) -> float:
	if crossbow_equipped and hybrid_motion != null:
		if not _run_requested:
			return float(clips.Walk.duration) * walk_stride_speed / maxf(speed, 0.001)
		return hybrid_motion.period(speed, 1.0)
	return super._combat_stride_period(speed, state)

func _restart_combat_stride() -> bool:
	return not crossbow_equipped and super._restart_combat_stride()

func _use_composed_gait(key: String) -> bool:
	return key not in LabLocomotion.WALKS and super._use_composed_gait(key)

func _composed_gait_period(key: String, speed: float, state: Dictionary) -> float:
	if hybrid_motion != null and hybrid_motion.uses_crossbow_run(self, key):
		return hybrid_motion.period(speed, 1.0)
	if hybrid_motion != null and hybrid_motion.uses_shovel_run(self, key):
		return hybrid_motion.period(speed, 1.0)
	return super._composed_gait_period(key, speed, state)

func _select_clip() -> String:
	if rifle != null:
		_idle_wait = 0.0
		_inspecting = false
		# Field Set layers an upright carry, fire or reload over the jump legs.
		# Skip the full-body flip from takeoff, even if input arrives midair.
		# Keep the chain counter and the player's novelty setting intact.
		if novelty_jump != null and novelty_jump.flip and review_clip.is_empty():
			novelty_jump.flip = false
	if bow_equipped and (_bow_drawing or _bow_recovery > 0.0) and review_clip.is_empty():
		_idle_wait = 0.0
		_inspect_age = 0.0
		_inspecting = false
		return Bow.ACTION
	var key := super._select_clip()
	if key in LabLocomotion.WALKS and weapon_source_locomotion and review_clip.is_empty():
		# These profiles have a dedicated armed Walk, shared across directions.
		return "Walk"
	return key

func _outgoing_locomotion_sampler(key: String, phase: float) -> Callable:
	if key in LabLocomotion.WALKS:
		# SourceTransition already holds the exact outgoing pose. The shared
		# speed blend would reintroduce Idle or Run while fading out a Walk.
		_outgoing_locomotion_state.clear()
		return Callable()
	if key not in GAITS or not weapon_source_locomotion:
		var outgoing := super._outgoing_locomotion_sampler(key, phase)
		if basic_gauntlets_equipped and key in LabLocomotion.RUNS and hybrid_motion != null:
			_outgoing_locomotion_state.balance_gauntlet_arms = true
		return outgoing
	var crossbow_run: bool = hybrid_motion != null and hybrid_motion.uses_crossbow_run(self, key)
	var shovel_run: bool = hybrid_motion != null and hybrid_motion.uses_shovel_run(self, key)
	var cursor := {"clip": key, "phase": phase}
	_outgoing_locomotion_state = cursor
	return func(delta: float) -> Array[Transform3D]:
		var speed := _animation_motion_speed if _combat_plan_active else current_speed
		var gait_state: Dictionary = source_gait.state(speed)
		cursor.phase = fposmod(float(cursor.phase) + delta / _composed_gait_period(key, speed, gait_state), 1.0)
		if shovel_run:
			return hybrid_motion.source_run_pose(float(cursor.phase))
		if crossbow_run:
			return hybrid_motion.crossbow_run_pose(float(cursor.phase))
		return source_gait.compose(float(cursor.phase), speed)

func _begin_pose_transition(key: String, seconds: float) -> void:
	if bow_equipped and active_clip == Bow.ACTION:
		source_transition.begin_evaluated(0.25, Callable(), &"smoothstep")
		return
	if key == "InspectWeapon" or (active_clip == "InspectWeapon" and key == "Idle"):
		source_transition.begin_evaluated(IDLE_GESTURE_BLEND_SECONDS, Callable(), &"smoothstep")
		return
	if hybrid_motion != null and (hybrid_motion.uses_shovel_run(self, key) or hybrid_motion.uses_shovel_run(self, active_clip)):
		source_transition.begin_evaluated(maxf(seconds, 0.11), Callable(), &"smoothstep")
		return
	if crossbow_equipped and active_clip in [CrossPollinator.SHOT, CrossPollinator.RECOVERY]:
		if key in GAITS or key in ["Idle", "CombatReady", "InspectWeapon"]:
			source_transition.begin_evaluated(CrossPollinator.BLEND_OUT_SECONDS, Callable(), &"smoothstep")
			return
	super._begin_pose_transition(key, seconds)

func begin_gauntlet_landing() -> void:
	combo.air_landing_started = true
	combo.time = Gauntlets.AIR_CONTACT
	if active_clip == "AirAttack":
		animation_player.seek(combo.time, true)

func _animate(delta: float) -> void:
	if not _grounded and combo.phase == &"air_attack" and combo.buffer_until >= 0.0:
		# A queued ground strike must not start after walking off the support.
		combo.buffer_until = -1.0
	if combo.impact_pause_left > 0.0:
		simulation_clock += delta
		combo.advance(delta)
		_refresh_markers()
		if effects != null:
			effects.sample(delta, effects._was_active,
				marker_base.global_position, marker_tip.global_position, combo.serial)
		return
	var release_bow := false
	var target: Variant = null
	if bow_equipped and review_clip.is_empty():
		var draw_step := delta
		if _bow_recovery > 0.0:
			var recovery_step := minf(delta, _bow_recovery)
			_bow_recovery -= recovery_step
			_bow_action_time = minf(Bow.RELEASE_END, _bow_action_time + recovery_step)
			draw_step -= recovery_step
			if _bow_recovery <= 0.0:
				var tapped := _bow_recovery_input == BowRecoveryInput.RELEASED
				_bow_recovery_input = BowRecoveryInput.NONE
				if _bow_down or tapped:
					_begin_bow_draw()
					# A later press may be held through the queued tap. The tap's
					# release still belongs to this arrow.
					_bow_release_pending = tapped and _bow_drawing
		if _bow_drawing:
			_bow_draw_seconds += draw_step
			if not _bow_release_pending:
				_bow_held_seconds += draw_step
				if _bow_charge_ready_time == INF and Bow.is_fully_drawn(_bow_held_seconds):
					_bow_charge_ready_time = effects.clock + delta - maxf(0.0, _bow_held_seconds - Bow.CHARGE_TIME)
			_bow_action_time = lerpf(Bow.DRAW_START, Bow.DRAW_HOLD, clampf(_bow_draw_seconds / Bow.CHARGE_TIME, 0.0, 1.0))
			if _bow_release_pending and _bow_draw_seconds >= BOW_MIN_DRAW_SECONDS:
				_bow_drawing = false
				_bow_release_pending = false
				_bow_recovery = Bow.ATTACK_PERIOD_SECONDS
				_bow_action_time = Bow.RELEASE_START
				release_bow = true
		if _bow_drawing or release_bow:
			if combat_requested and has_aim_point:
				target = aim_point
			elif not combat_requested and bow_target.is_valid():
				var frame := Engine.get_physics_frames()
				if _bow_aim_tick != frame:
					_bow_aim_tick = frame
					_bow_aim = bow_target.call(Bow.AIM_RANGE, Vector3(velocity.x, 0.0, velocity.z))
				target = _bow_aim
			if target is Vector3:
				var aim: Vector3 = target - global_position
				if Vector2(aim.x, aim.z).length_squared() > 0.01:
					var heading := atan2(aim.x, aim.z)
					visual.rotation.y = heading if release_bow else rotate_toward(visual.rotation.y, heading, ground_turn_rate * delta)
					if hybrid_motion != null:
						hybrid_motion.facing.reset(visual.rotation.y)
	if gauntlets_equipped and combo.phase == &"air_attack" and active_clip == "AirAttack":
		if not combo.air_landing_started and combo.time >= 18.0 / 30.0:
			# Hold the airborne pose until physics reports support.
			combo.time = 18.0 / 30.0 - delta * combo.playback_rate()
			animation_player.seek(combo.time, true)
		elif combo.air_landing_started and combo.time >= 31.0 / 30.0 and combo.time < 71.0 / 30.0:
			# The export contains a long static segment between impact and recovery.
			combo.time = 71.0 / 30.0
			animation_player.seek(combo.time, true)
	elif tool_air_hold >= 0.0 and combo.phase == &"air_attack" and active_clip == "AirAttack" \
			and not combo.air_landing_started and combo.time >= tool_air_hold:
		combo.time = tool_air_loop if tool_air_hold - tool_air_loop > 1.0 / 30.0 \
			else tool_air_hold - delta * combo.playback_rate()
		animation_player.seek(combo.time, true)
	var previous_time: float = combo.time
	var previous_serial: int = combo.serial
	if crossbow_equipped:
		# The base actor emits the shot after posing the mount but before
		# advancing the effect clock to the end of this animation sample.
		crossbow_release_pose_time = effects.clock + delta
	if rifle != null:
		rifle.face.restore()
	super._animate(delta)
	if rifle != null and review_clip.is_empty() and not is_dead:
		rifle.advance(self, delta)
	if review_clip.is_empty() and not _grounded and combo.phase == &"air_attack":
		var cue_start := previous_time if combo.serial == previous_serial else 0.0
		var flight_time: float = clips.AirAttack.get("flight_audio_time", 0.0)
		if cue_start < flight_time and flight_time <= combo.time:
			tool_swing_audio_cue.emit(combo.index, true, _tool_cue_sample_time(flight_time))
	if _grounded and review_clip.is_empty():
		var same_attack: bool = combo.serial == previous_serial
		var cue_start := previous_time if same_attack else 0.0
		if combo.phase == &"attack" and combo.native_enabled:
			var window: Dictionary = combo.native_windows[combo.index]
			var swing_time: float = window.get("swing_audio_time", 0.0)
			if cue_start < swing_time and swing_time <= combo.time:
				tool_swing_audio_cue.emit(combo.index, false, _tool_cue_sample_time(swing_time))
			if same_attack:
				_emit_tool_ground_cues(window.get("ground_effects", []), previous_time)
		elif combo.phase == &"air_attack" and combo.air_landing_started:
			var landing_time: float = clips.AirAttack.get("landing_audio_time", 0.0)
			if cue_start < landing_time and landing_time <= combo.time:
				tool_landing_audio_cue.emit(combo.serial, _tool_cue_sample_time(landing_time))
			var accent_time: float = clips.AirAttack.get("landing_accent_time", 0.0)
			if cue_start < accent_time and accent_time <= combo.time:
				tool_landing_accent_cue.emit(combo.serial, _tool_cue_sample_time(accent_time))
			var recovery_time: float = clips.AirAttack.get("recovery_landing_time", 0.0)
			if cue_start < recovery_time and recovery_time <= combo.time:
				tool_recovery_landing_cue.emit(combo.serial, _tool_cue_sample_time(recovery_time))
			if same_attack:
				_emit_tool_ground_cues(air_ground_effect_cues(), previous_time)
	if release_bow:
		combo.serial += 1
		bow_release_pose_time = effects.clock
		bow_released.emit(combo.serial, Bow.is_fully_drawn(_bow_held_seconds), target)

func air_ground_effect_cues() -> Array:
	return sabre_landing_cues if combo.use_sabre_air_sections else clips.get("AirAttack", {}).get("ground_effects", [])

func _emit_tool_ground_cues(cues: Array, previous_time: float) -> void:
	for cue: Dictionary in cues:
		if previous_time < cue.time and cue.time <= combo.time:
			tool_ground_cue.emit(cue, combo.serial, _tool_cue_sample_time(cue.time))

func _tool_cue_sample_time(clip_time: float) -> float:
	return effects.clock - (combo.time - clip_time) / combo.playback_rate()

func begin_tool_landing() -> void:
	if tool_air_landing < 0.0 or combo.phase != &"air_attack":
		return
	combo.air_landing_started = true
	combo.time = tool_air_landing
	if active_clip == "AirAttack":
		animation_player.seek(combo.time, true)

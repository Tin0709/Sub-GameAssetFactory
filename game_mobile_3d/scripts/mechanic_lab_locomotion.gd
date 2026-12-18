extends "res://scenes/dev/actions_stuff_research/md2_sabre_prototype_v001/hybrid_motion.gd"
## MechanicLab uses the source MD2 Walk for each weapon profile.

const WALKS := ["Walk", "StrafeLeft", "StrafeRight", "CombatWalk", "CombatStrafeLeft", "CombatStrafeRight"]
const RUNS := ["Run", "CombatRun"]
# Right-foot contact on the A&S cycle occurs just after the MD2 Walk seam.
const CROSSBOW_RUN_PHASE_OFFSET := 0.05
const CROSSBOW_UNIT := 1.0 / 16.0
const SHOVEL_RUN := "PLayer_Shovel_Run"
const ARM_MIRROR := Basis(Vector3.LEFT, Vector3.UP, Vector3.BACK)
const Bow := preload("res://scripts/mechanic_lab_bow.gd")
var _left_arm := -1
var _right_arm := -1
var _crossbow_carry: Array[Transform3D] = []
var _neck := -1
var _bow_leg_weight := 0.0

func setup(skeleton: Skeleton3D, path: String, target_path: String) -> bool:
	if not super.setup(skeleton, path, target_path):
		return false
	_load_landing(path.get_base_dir().path_join("lab_stationary_landing.json"))
	_left_arm = rig.find_bone("J_L_Arm")
	_right_arm = rig.find_bone("J_R_Arm")
	return _left_arm >= 0 and _right_arm >= 0

# Optional private export of the stationary Skin showcase, contact through recovery.
func _load_landing(path: String) -> void:
	if not FileAccess.file_exists(path) or FileAccess.get_sha256(path) != "b1519e0ffe838d3c169bb1e1722a4b7d30c90721e161d779ca48b940703ad468":
		return
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	if data.groups != group_names:
		return
	var frames := []
	for row: Array in data.frames:
		var values: Array[Transform3D] = []
		for i in range(0, row.size(), 12):
			values.append(Transform3D(Vector3(row[i], row[i+1], row[i+2]),
				Vector3(row[i+3], row[i+4], row[i+5]), Vector3(row[i+6], row[i+7], row[i+8]),
				Vector3(row[i+9], row[i+10], row[i+11])))
		frames.append(values)
	streams["LabLanding"] = {"frames": frames, "duration": 1.0, "loop": false}

func uses_crossbow_run(actor, key: String) -> bool:
	return actor.review_clip.is_empty() and key in RUNS and (actor.crossbow_equipped \
		or (actor.weapon_source_locomotion and actor.clips[key].source_name == "Player_Crossbow_Run"))

func reset() -> void:
	super.reset()
	_bow_leg_weight = 0.0

func apply(actor, key: String, delta: float) -> void:
	if actor.bow_equipped and actor.review_clip.is_empty() and key == Bow.ACTION and actor.combat_legs != null:
		_apply_bow_stride(actor, delta)
		return
	_bow_leg_weight = 0.0
	if actor.review_clip.is_empty() and key in WALKS:
		phase_advanced = 0.0
		phase_hz = 0.0
		owns_pose = false
		last_kind = "MD2Walk"
		_last_stage = actor._jump_stage
		return
	if uses_shovel_run(actor, key):
		var duration: float = actor.clips[key].duration
		phase = fposmod(actor.animation_player.current_animation_position / duration, 1.0)
		phase_hz = actor._playback_speed / duration
		phase_advanced = delta * phase_hz
		var pose := source_run_pose(phase)
		for bone in pose.size():
			rig.set_bone_pose(bone, pose[bone])
		run_weight = 1.0
		owns_pose = true
		last_kind = "ShovelActionsStuffRun"
		_last_stage = actor._jump_stage
		return
	if uses_crossbow_run(actor, key):
		var duration: float = actor.clips[key].duration
		phase = fposmod(actor.animation_player.current_animation_position / duration, 1.0)
		phase_hz = actor._playback_speed / duration
		phase_advanced = delta * phase_hz
		var composed := crossbow_run_pose(phase)
		for bone in composed.size():
			rig.set_bone_pose(bone, composed[bone])
		last_kind = "CrossbowRun"
		run_weight = 1.0
		owns_pose = true
		_last_stage = actor._jump_stage
		return
	if last_kind == "MD2Walk" and key in RUNS:
		phase = fposmod(actor.animation_player.current_animation_position / float(actor.clips[key].duration), 1.0)
		run_weight = 1.0
	super.apply(actor, key, delta)
	if key == "JumpLanding" and actor.act_landing:
		var pose := _locals(_sample("LabLanding", actor._jump_time))
		for i in pose.size():
			rig.set_bone_pose(i, pose[i])
		last_kind = "LabLanding"
		owns_pose = true
	if actor.basic_gauntlets_equipped and key in RUNS and owns_pose:
		var current := rig.get_bone_pose_rotation(_right_arm)
		rig.set_bone_pose_rotation(_right_arm, _balanced_right_arm(current, phase, run_weight))

func outgoing_pose(delta: float, cursor: Dictionary, speed: float) -> Array[Transform3D]:
	var pose := super.outgoing_pose(delta, cursor, speed)
	if cursor.get("balance_gauntlet_arms", false):
		var basis := pose[_right_arm].basis
		var rotation := _balanced_right_arm(basis.get_rotation_quaternion(), float(cursor.phase), float(cursor.weight))
		pose[_right_arm].basis = Basis(rotation) * Basis.from_scale(basis.get_scale())
	return pose

func _balanced_right_arm(current: Quaternion, cycle: float, weight: float) -> Quaternion:
	if weight <= 0.0:
		return current
	# The source uses a generic single-hand holding modifier on the right.
	# A paired gauntlet wants equal swing, so mirror the unrestricted arm
	# one alternating step later around the shared shoulder frame.
	var opposite := source_run_pose(cycle + 0.5)
	var left := opposite[_left_arm].basis.orthonormalized()
	var right := ARM_MIRROR * left * ARM_MIRROR
	return current.slerp(right.get_rotation_quaternion(), weight)

func uses_shovel_run(actor, key: String) -> bool:
	return actor.weapon_source_locomotion and actor.review_clip.is_empty() and key in RUNS \
		and actor.clips[key].source_name == SHOVEL_RUN

func source_run_pose(cycle: float) -> Array[Transform3D]:
	return _locals(_sample("Run", cycle * float(streams.Run.duration)))

func _apply_bow_stride(actor, delta: float) -> void:
	phase_advanced = 0.0
	phase_hz = 0.0
	owns_pose = false
	last_kind = "BowAction"
	_last_stage = actor._jump_stage
	if not actor._grounded:
		_bow_leg_weight = 0.0
		return
	var moving: bool = actor._move_requested and actor.current_speed > 0.025
	if not moving and _bow_leg_weight <= 0.0:
		return
	run_weight = move_toward(run_weight, 1.0 if actor._run_requested else 0.0, delta / 0.22)
	var speed: float = actor.current_speed
	var walk_stride: float = float(actor.clips.Walk.duration) * actor.walk_stride_speed
	var cycle_distance := lerpf(walk_stride, period(1.0, 1.0), run_weight)
	var before: float = actor._gait_resume_phase
	phase_hz = speed / cycle_distance if moving else 0.0
	phase_advanced = delta * phase_hz
	phase = fposmod(before + phase_advanced, 1.0)
	actor._gait_resume_phase = phase
	actor._gait_cycles_this_tick += phase_advanced
	var pose: Array[Transform3D] = []
	if run_weight < 1.0:
		pose = actor.source_gait.sample("Walk", phase)
	if run_weight > 0.0:
		var run := _locals(_sample("Run", phase * float(streams.Run.duration)))
		if pose.is_empty():
			pose = run
		else:
			for bone: int in actor.combat_legs.bones:
				pose[bone] = pose[bone].interpolate_with(run[bone], run_weight)
	# Use the existing leg mask and raw-pose restoration. The Bow owns
	# the rest of the skeleton, including its draw and release clocks.
	actor.combat_legs.weight = _bow_leg_weight
	actor.combat_legs.apply(pose, moving, delta)
	_bow_leg_weight = actor.combat_legs.weight
	if moving and run_weight < 0.5:
		var duration: float = actor.clips.Walk.duration
		actor._dispatch_locomotion_events("Walk", before * duration, phase_advanced * duration, delta)

func _prepare_crossbow_run() -> void:
	# ACT grounded sprint + ordinary carry, mirrored for the Lab's J_L_Hand
	# socket. Keep the rig's hand, scale and recoil helpers at rest.
	_neck = rig.find_bone("J_Neck")
	_crossbow_carry = _native_rest.duplicate()
	# Seat the rigid hands below the thicker Lab rail. The source pitches
	# (-30, -70) put the support palm through the top of this mesh.
	_crossbow_carry[_left_arm] = _carry_arm(_left_arm, Vector3(-35, -15, 15), Vector3.ZERO)
	_crossbow_carry[_right_arm] = _carry_arm(_right_arm, Vector3(-60, -20, -56), Vector3(0.3, 1.2, 0.9))
	var item := rig.find_bone("J_L_Weapon")
	_crossbow_carry[item].basis = Basis(Vector3.UP, deg_to_rad(-16.0)) * Basis(Vector3.RIGHT, deg_to_rad(-9.0))

func _carry_arm(bone: int, angles: Vector3, offset: Vector3) -> Transform3D:
	# Chest-local axes are lateral, forward and down. The ACT shoulder
	# pivot is one pixel below the pivot on this skeleton.
	var rotation := Basis.from_euler(angles * (PI / 180.0), EULER_ORDER_YZX)
	var pivot := Vector3.BACK * CROSSBOW_UNIT
	var origin := _native_rest[bone].origin + offset * CROSSBOW_UNIT + pivot - rotation * pivot
	return Transform3D(rotation, origin)

func crossbow_run_pose(cycle: float) -> Array[Transform3D]:
	if _crossbow_carry.is_empty():
		_prepare_crossbow_run()
	var pose := run_pose(cycle)
	# The hold cancels the alternating arm swings and keeps 20% of
	# sprint yaw. Counter-rotate the neck to preserve the source gaze.
	var chest := pose[_body_bone].basis
	var yaw := atan2(chest.x.y, chest.x.x)
	var carry := Basis(Vector3.BACK, deg_to_rad(-12.0) + yaw * 0.2)
	pose[_body_bone].basis = carry
	pose[_neck].basis = carry.transposed() * chest * pose[_neck].basis
	for bone in _arm_bones:
		pose[bone] = _crossbow_carry[bone]
	# Both palms share the same vertical contact/rebound channel.
	var lift := 0.5 * CROSSBOW_UNIT * cos(TAU * 2.0 * (cycle + CROSSBOW_RUN_PHASE_OFFSET))
	pose[_left_arm].origin.z += lift
	pose[_right_arm].origin.z += lift
	return pose

func run_pose(cycle: float) -> Array[Transform3D]:
	return source_run_pose(cycle + CROSSBOW_RUN_PHASE_OFFSET)

func keep_shoulders_attached() -> void:
	# The paired grip already comes from the source shoulders.
	if owns_pose and last_kind == "CrossbowRun":
		owns_pose = false
		super.keep_shoulders_attached()
		owns_pose = true
		return
	super.keep_shoulders_attached()

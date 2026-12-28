extends RefCounted
## Read-only, local Blender poses on the MechanicLab rig. All clocks use seconds.
const Rocket := preload("res://scripts/mechanic_lab_rocket.gd")
const CHANNELS := 12
const Sampler := preload("res://scripts/animation_pose_sampler.gd")
# Travel per cycle measured from the Master clips' supporting foot, in metres.
const RUN_TRAVEL := 3.0
const WALK_TRAVEL := 1.733333
const RUN_PHASE_OFFSET := -0.10
const IDLE_FRAMES := 192
const INSPECT_FRAMES := 240
const INSPECT_DELAY := 6.0
const REPEAT_PAUSE := 8.0
var _idle_seconds := 0.0
var inspect_time := -1.0
var _walk: Sampler
var _run: Sampler
var _step_weight := 0.0
var _running := 0.0
var _heading := 0.0
var _leg_phase := 0.0
var _reverse := false
var _legs: Array[int] = []
var _hip := -1
var _root := -1
var rig: Skeleton3D
var ids: Array[int] = []
var clips := {}
var _last: Array[Transform3D] = []
var _from: Array[Transform3D] = []
var _blend_age := 0.0
var _blend_start := 0
var _stride := 0.0
var _clock := 0.0
var aim_seconds := 0.14
var _mode := ""
var _moving := false
var _spine := 0
var _arms := 0
var _weapon := 0

var _parents: Array[int] = []
var _rest: Array[Transform3D] = []

# Only the main thread may inspect the live skeleton.
func bind_rig(skeleton: Skeleton3D, profile: Dictionary) -> bool:
	rig = skeleton
	for name: String in profile.bones:
		var id := rig.find_bone(name)
		if id < 0:
			return false
		ids.append(id)
	_spine = profile.bones.find("J_Spine")
	_arms = profile.bones.find("J_L_Arm")
	_weapon = profile.bones.find("J_R_Weapon")
	_root = profile.bones.find("J_Root")
	_hip = profile.bones.find("J_Hip")
	_legs = [profile.bones.find("J_R_Leg"), profile.bones.find("J_L_Leg")]
	for id in ids:
		var parent := rig.get_bone_parent(id)
		if parent >= 0 and ids.find(parent) < 0:
			return false
		_parents.append(ids.find(parent))
		_rest.append(rig.get_bone_global_rest(id))
	return true

func read_poses(profile: Dictionary, path: String, idle_path: String) -> bool:
	if not _read_clips(path, profile.clips):
		return false
	if idle_path.is_empty():
		push_warning("Missing local TaCZ upper poses. Using the original carry.")
		return true
	return _read_clips(idle_path, {
		"hold": {"count": IDLE_FRAMES, "fps": 60, "offset": 0},
		"inspect": {"count": INSPECT_FRAMES, "fps": 60, "offset": (IDLE_FRAMES + 1) * ids.size() * CHANNELS * 4}
	})

func _read_clips(path: String, entries: Dictionary) -> bool:
	var raw := FileAccess.get_file_as_bytes(path).to_float32_array()
	for key: String in entries:
		var info: Dictionary = entries[key]
		var offset := int(info.offset) >> 2
		var count := int(info.count)
		var frames: Array = []
		if offset + (count + 1) * ids.size() * CHANNELS > raw.size():
			return false
		for f in count + 1:
			var world: Array[Transform3D] = []
			var pose: Array[Transform3D] = []
			for i in ids.size():
				var tr := Transform3D(Vector3(raw[offset], raw[offset+1], raw[offset+2]),
					Vector3(raw[offset+3], raw[offset+4], raw[offset+5]),
					Vector3(raw[offset+6], raw[offset+7], raw[offset+8]),
					Vector3(raw[offset+9], raw[offset+10], raw[offset+11]))
				offset += CHANNELS
				# The Blender export stores deformations, except the art-directed prop socket.
				if i != _weapon:
					tr = tr * _rest[i]
				world.append(tr)
				pose.append(world[_parents[i]].affine_inverse() * tr if _parents[i] >= 0 else tr)
			frames.append(pose)
		clips[key] = {"frames": frames, "count": count, "fps": float(info.fps)}
	return true

func reset() -> void:
	launcher_pitch = 0.0
	cancel_inspection()
	_last.clear()
	_from.clear()
	_clock = 0.0
	_stride = 0.0
	_step_weight = 0.0
	_running = 0.0
	_heading = 0.0
	_leg_phase = 0.0
	_reverse = false
	_mode = ""
	_from_air = false

func cancel_inspection() -> void:
	_idle_seconds = 0.0
	inspect_time = -1.0

func request_inspection(actor) -> bool:
	if not clips.has("inspect") or inspect_time >= 0.0 or actor.is_dead or not actor.review_clip.is_empty():
		return false
	if not actor._grounded or actor._move_requested or actor.active_clip != "Idle" or actor.combat_requested:
		return false
	inspect_time = 0.0
	return true

func _idle_upper(actor, delta: float, pose: Array[Transform3D]) -> void:
	_idle_seconds += delta
	if inspect_time < 0.0 and _idle_seconds >= INSPECT_DELAY:
		request_inspection(actor)
	var take := "hold"
	var t := fposmod(_clock, duration("hold"))
	if inspect_time >= 0.0:
		inspect_time += delta
		if inspect_time >= duration("inspect"):
			inspect_time = -1.0
			_idle_seconds = -REPEAT_PAUSE
		else:
			take = "inspect"
			t = inspect_time
	var upper := sample(take, t * clips[take].fps)
	# Leave the live MD2 idle, foot placement and facial branches in control.
	for i in range(_spine, ids.size()):
		pose[i] = upper[i]

func duration(key: String) -> float:
	return clips[key].count / float(clips[key].fps)

func sample(key: String, frame: float) -> Array[Transform3D]:
	var clip: Dictionary = clips[key]
	frame = clampf(frame, 0.0, clip.count)
	var index := mini(floori(frame), clip.count - 1)
	var a: Array = clip.frames[index]
	var b: Array = clip.frames[index + 1]
	var result: Array[Transform3D] = []
	for i in ids.size():
		result.append(a[i].interpolate_with(b[i], frame - index))
	return result

func _master_step(actor, pose: Array[Transform3D]) -> void:
	# Only sample the two animated leg branches. Do not overlay the Master arms,
	# head or face. The Field Set run lowers the hips at different contact times.
	if _walk == null:
		_walk = Sampler.new(actor.source_gait.animations.Walk, rig)
		_run = Sampler.new(actor.source_gait.animations.Run, rig)
	var walk_time := _leg_phase * _walk.clip.length
	var run_time := fposmod(_leg_phase + RUN_PHASE_OFFSET, 1.0) * _run.clip.length
	var weight := 1.0 if _from_air else smoothstep(0.0, 1.0, _step_weight)
	var root := rig.get_bone_rest(ids[_root])
	root.basis = Basis(_walk.rotation(ids[_root], walk_time).slerp(_run.rotation(ids[_root], run_time), _running))
	var hip := rig.get_bone_rest(ids[_hip])
	pose[_root] = pose[_root].interpolate_with(root, weight)
	pose[_hip] = pose[_hip].interpolate_with(hip, weight)
	# Keep the two hip sockets apart when strafing. Steer the swing along travel,
	# but backpedal without spinning the feet 180 degrees or twisting the spine.
	var world := Vector3(sin(_heading), 0.0, cos(_heading))
	var travel := rig.global_basis.inverse() * world
	var yaw := atan2(travel.x, travel.z)
	var up := (root.basis * hip.basis).inverse() * Vector3.UP
	var swing := Basis(up, yaw)
	var stance := Basis(up, sin(yaw) * deg_to_rad(75.0))
	for i in _legs:
		var bone := ids[i]
		var rest := rig.get_bone_rest(bone)
		# Master Run's left foot grazes the ground on its forward swing.
		# Mirror the clean right contact half a cycle later for equal clearance.
		var run_bone := ids[_legs[0]]
		var t: float = run_time if i == _legs[0] else fposmod(run_time + _run.clip.length * 0.5, _run.clip.length)
		var run_origin: Vector3 = _run.position(run_bone, t)
		var run_basis := Basis(_run.rotation(run_bone, t))
		if i != _legs[0]:
			run_origin.x = -run_origin.x
			var deformation := run_basis * rig.get_bone_rest(run_bone).basis.inverse()
			run_basis = Basis.FLIP_X * deformation * Basis.FLIP_X * rest.basis
		var origin: Vector3 = _walk.position(bone, walk_time).lerp(run_origin, _running)
		var rotation: Quaternion = _walk.rotation(bone, walk_time).slerp(run_basis.get_rotation_quaternion(), _running)
		var basis := swing * Basis(rotation) * rest.basis.inverse() * swing.inverse() * stance * rest.basis
		var target := Transform3D(basis, stance * rest.origin + swing * (origin - rest.origin))
		pose[i] = pose[i].interpolate_with(target, weight)

func _advance_step(actor, action: String, delta: float, period: float) -> void:
	# The launcher can reload through a strafe or a turn. Keep the same leg
	# phase until the reload ends, even if aim is released midway.
	var stepping: bool = actor.source_gait != null and (action in ["aim", "fire"] \
			or (launcher and action == "reload"))
	if stepping:
		var travel: Vector3 = actor.get_real_velocity()
		var heading := atan2(travel.x, travel.z)
		var target := smoothstep(actor.walk_speed, actor.run_speed, actor.current_speed)
		if _step_weight == 0.0:
			_heading = heading
			_running = target
			_reverse = false
			_leg_phase = _stride
		else:
			# A quick left/right swap should retrace the planted step, not sweep
			# the feet through a half turn. Keep bag and torso time moving forward.
			if _reverse:
				heading += PI
			if cos(heading - _heading) < -0.7071:
				_reverse = not _reverse
				heading += PI
			_heading = lerp_angle(_heading, heading, 1.0 - exp(-24.0 * delta))
			_running = move_toward(_running, target, delta * 9.0)
	_step_weight = move_toward(_step_weight, 1.0 if stepping else 0.0, delta * 10.0)
	var cycles: float = actor.current_speed / lerpf(WALK_TRAVEL, RUN_TRAVEL, _running)
	var advance := delta * lerpf(1.0 / maxf(0.01, period), cycles, _step_weight)
	_stride = fposmod(_stride + advance, 1.0)
	_leg_phase = fposmod(_leg_phase + (-advance if _reverse else advance), 1.0)

var launcher := false
var launcher_pitch := 0.0
var _from_air := false

func apply(actor, delta: float, action: String, frame: float, shot_age: float = 0.0) -> void:
	_clock += delta
	var moving: bool = actor._grounded and actor.current_speed > 0.025 and actor._move_requested
	var gait := "run" if actor._run_requested else "walk"
	if moving:
		var period: float = duration("walk") * actor.walk_stride_speed / actor.current_speed
		if gait == "run":
			period = actor.hybrid_motion.period(actor.current_speed, 1.0) if actor.hybrid_motion != null else duration("run")
		_advance_step(actor, action, delta, period)
	else:
		_step_weight = 0.0
	var base := gait if moving else ("idle" if actor._grounded else "air")
	var resting: bool = base == "idle" and action == "" and actor.active_clip == "Idle" \
			and not actor._move_requested and clips.has("hold")
	if not resting:
		cancel_inspection()
	var pose: Array[Transform3D] = []
	if moving:
		pose = sample(gait, _stride * float(clips[gait].count))
	else:
		# Jump and the optional fallback continue to use the original arm carry.
		var carry: Array = clips.walk.frames[0]
		for i in ids.size():
			pose.append(carry[i] if i >= _arms and i <= _weapon else rig.get_bone_pose(ids[i]))
		if resting:
			_idle_upper(actor, delta, pose)
		elif base == "idle" and action == "" and actor.active_clip == "JumpLanding" and clips.has("hold"):
			# Ground contact and Idle share the same mode. Preserve the initial
			# compression, then recover the upper body during the landing clip.
			# The actor clears its jump clock on the last sample of that clip.
			var duration_s: float = actor.clips.JumpLanding.duration
			var elapsed: float = duration_s if actor._jump_stage.is_empty() else actor._jump_time
			var weight := smoothstep(0.18 * duration_s, duration_s, elapsed)
			var hold := sample("hold", fposmod(_clock, duration("hold")) * clips.hold.fps)
			for i in range(_spine, ids.size()):
				pose[i] = pose[i].interpolate_with(hold[i], weight)
	if launcher:
		# The shoulder solver owns the upper body. Keep the live lower pose
		# across aim, recoil and reload so the rifle takes cannot shift planted feet.
		_launcher_pose(pose, base, action, frame, shot_age)
	elif action != "":
		if action == "aim":
			frame = fposmod(_clock, duration("aim")) * clips.aim.fps
		var overlay := sample(action, frame)
		# Keep stepping during aim, fire and reload. Standing uses the entire take.
		for i in range(_spine if moving or not actor._grounded else 0, ids.size()):
			pose[i] = overlay[i]
	var mode := base + "/" + ("inspect" if inspect_time >= 0.0 else action)
	if mode != _mode:
		# The MD2 lower body is already playing continuously across both idle takes.
		_blend_start = _spine if resting and _mode in ["idle/", "idle/inspect"] else 0
		# Reload may end before the landing has finished blending.
		_from_air = launcher and moving and (_mode.begins_with("air/") \
				or (_from_air and _step_weight > 0.0 and _step_weight < 1.0))
		_from = _last
		_blend_age = 0.0
		_mode = mode
	_blend_age += delta
	var transition := aim_seconds if action == "aim" else 0.14
	if inspect_time >= 0.0:
		transition = 0.22
	var mix := smoothstep(0.0, 0.055 if action == "fire" else transition, _blend_age)
	# Blend once from flight into the final directional stride. Applying
	# a second gait fade here sweeps the legs through a forward run first.
	if _step_weight > 0.0 and _from_air:
		_master_step(actor, pose)
	# The 55 ms recoil response is too short for a jumping stride.
	var jump_blend := launcher and (base == "air" or action == "fire")
	var lower_mix := smoothstep(0.0, 0.16, _blend_age) if jump_blend else mix
	if (mix < 1.0 or lower_mix < 1.0) and not _from.is_empty():
		for i in range(_blend_start, ids.size()):
			pose[i] = _from[i].interpolate_with(pose[i], lower_mix if i < _spine else mix)
	if _step_weight > 0.0 and not _from_air:
		_master_step(actor, pose)
	for i in ids.size():
		rig.set_bone_pose(ids[i], pose[i])
	_last = pose

# Keep the existing stride and landing. Solve both rigid arms from their
# shoulder pivots to the two grips, then express the tube in hand space.
func _launcher_pose(pose: Array[Transform3D], base: String, action: String, frame: float, shot_age: float = 0.0) -> void:
	var aim := sample("aim", fposmod(_clock, duration("aim")) * clips.aim.fps)
	var run := base == "run"
	var step := _stride * TAU
	var travel := (1.0 if run else 0.52) if base in ["run", "walk"] else 0.0
	# Seat the tube before the trigger can fire again, even for a late tap.
	var progress := clampf(frame / float(clips.reload.count), 0.0, 1.0) if action == "reload" else 0.0
	var brace := 1.0 if action in ["aim", "fire"] else smoothstep(0.76, 1.0, progress)
	var reload_arc := sin(PI * progress) * (1.0 - smoothstep(0.82, 1.0, progress))
	var inspect := sin(PI * inspect_time / duration("inspect")) if inspect_time >= 0.0 else 0.0
	# The rifle clip skips frames between its pulse and tail. Use elapsed
	# time so recoil returns continuously across that cut.
	var kick := sin(PI * clampf(shot_age / 0.20, 0.0, 1.0)) if action == "fire" else 0.0
	var drift := travel * sin(step) * lerpf(1.0, 0.35, brace)
	var pitch := 0.10 * kick + 0.32 * reload_arc + 0.21 * inspect
	var carry_pitch := (0.24 if run else 0.12) + 0.035 * travel * cos(2.0 * step) + 0.014 * sin(_clock * 2.4)
	# On release or early manual reload let the shoulder unwind into
	# the carry pose. Both hands follow the intermediate grip positions.
	if action.is_empty() or (action == "reload" and progress < 0.5):
		pitch += launcher_pitch + carry_pitch * (1.0 - smoothstep(0.0, 0.80, absf(launcher_pitch)))
	else:
		pitch += lerpf(carry_pitch, launcher_pitch, brace)
	for i in range(_spine, ids.size()):
		pose[i] = aim[i]
	pose[_spine].basis = Basis(Vector3.FORWARD, 0.055 * drift) * pose[_spine].basis
	var world: Array[Transform3D] = []
	for i in ids.size():
		var parent := world[_parents[i]] if _parents[i] >= 0 else Transform3D.IDENTITY
		# Turn the shoulders together while the feet keep their original heading.
		if i == _spine and pitch < -0.65:
			var twist := Basis(Vector3.UP, 0.19 * smoothstep(0.65, 1.32, -pitch))
			pose[i].basis = parent.basis.inverse() * twist * parent.basis * pose[i].basis
		world.append(parent * pose[i])
	var shoulder := world[_arms - 1].origin
	var tube := Basis(Vector3.UP, 0.065 * drift + 0.36 * inspect) * Basis(Vector3.RIGHT, -pitch)
	# Cant toward the sight line to compensate for the offset shoulder.
	var inward := 0.22 * smoothstep(0.0, 0.45, -pitch)
	tube = Basis(Vector3.BACK, inward) * tube
	var grip := shoulder + Vector3(-0.395 + 0.018 * drift, -0.025 - 0.13 * reload_arc, 0.36)
	# Recoil follows the tilted bore so the support hand stays seated
	# when the launcher rises from a steep shot.
	grip -= tube.z * (0.065 * kick)
	# Slide the stock out along the shoulder on steep declines to keep the
	# support palm on the foregrip without lengthening either rigid arm.
	grip.x -= 0.045 * smoothstep(0.55, 1.13, -pitch) + 0.16 * inward
	var socket := Transform3D(tube * Basis(Vector3.LEFT, Vector3.BACK, Vector3.UP), grip + tube * Vector3(0, 0.21, 0.218))
	for i in range(_arms, _weapon + 1):
		var parent := world[_parents[i]]
		if i == _arms or i == _arms + 2:
			var target := socket * Rocket.REAR_GRIP
			if i == _arms:
				target = socket * (Rocket.FORE_GRIP + Vector3(-0.055, -0.10, -0.12) * reload_arc)
			var arm := world[i].basis
			# The hand bone is offset from the arm's Z axis on this rig.
			# Aim the actual pivot-to-palm vector without stretching the limb.
			var palm := arm * pose[i + 1].origin
			var swing := Quaternion(palm.normalized(), world[i].origin.direction_to(target))
			pose[i].basis = parent.basis.inverse() * Basis(swing) * arm
		elif i == _weapon:
			pose[i] = parent.affine_inverse() * socket
		world[i] = parent * pose[i]

extends RefCounted
## Read-only, local Blender poses on the MechanicLab rig. All clocks use seconds.
const CHANNELS := 12
var rig: Skeleton3D
var ids: Array[int] = []
var clips := {}
var _last: Array[Transform3D] = []
var _from: Array[Transform3D] = []
var _blend_age := 0.0
var _stride := 0.0
var _clock := 0.0
var aim_seconds := 0.14
var _mode := ""
var _moving := false
var _spine := 0
var _arms := 0
var _weapon := 0

func setup(skeleton: Skeleton3D, profile: Dictionary, path: String) -> bool:
	rig = skeleton
	for name: String in profile.bones:
		var id := rig.find_bone(name)
		if id < 0:
			return false
		ids.append(id)
	_spine = profile.bones.find("J_Spine")
	_arms = profile.bones.find("J_L_Arm")
	_weapon = profile.bones.find("J_R_Weapon")
	var parents: Array[int] = []
	for id in ids:
		var parent := rig.get_bone_parent(id)
		if parent >= 0 and ids.find(parent) < 0:
			return false
		parents.append(ids.find(parent))
	var raw := FileAccess.get_file_as_bytes(path).to_float32_array()
	for key: String in profile.clips:
		var info: Dictionary = profile.clips[key]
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
					tr = tr * rig.get_bone_global_rest(ids[i])
				world.append(tr)
				pose.append(world[parents[i]].affine_inverse() * tr if parents[i] >= 0 else tr)
			frames.append(pose)
		clips[key] = {"frames": frames, "count": count, "fps": float(info.fps)}
	return true

func reset() -> void:
	_last.clear()
	_from.clear()
	_clock = 0.0
	_stride = 0.0
	_mode = ""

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

func apply(actor, delta: float, action: String, frame: float) -> void:
	_clock += delta
	var moving: bool = actor._grounded and actor.current_speed > 0.025 and actor._move_requested
	var gait := "run" if actor._run_requested else "walk"
	if moving:
		var period: float = duration("walk") * actor.walk_stride_speed / actor.current_speed
		if gait == "run":
			period = actor.hybrid_motion.period(actor.current_speed, 1.0) if actor.hybrid_motion != null else duration("run")
		_stride = fposmod(_stride + delta / maxf(0.01, period), 1.0)
	var base := gait if moving else ("idle" if actor._grounded else "air")
	var mode := base + "/" + action
	var pose: Array[Transform3D] = []
	if moving:
		pose = sample(gait, _stride * float(clips[gait].count))
	else:
		# No standalone idle in the library. Preserve breathing, feet, jump and face.
		var carry: Array = clips.walk.frames[0]
		for i in ids.size():
			pose.append(carry[i] if i >= _arms and i <= _weapon else rig.get_bone_pose(ids[i]))
	if action != "":
		if action == "aim":
			frame = fposmod(_clock, duration("aim")) * clips.aim.fps
		var overlay := sample(action, frame)
		# Keep stepping during aim, fire and reload. Standing uses the entire take.
		for i in range(_spine if moving or not actor._grounded else 0, ids.size()):
			pose[i] = overlay[i]
	if mode != _mode:
		_from = _last
		_blend_age = 0.0
		_mode = mode
	_blend_age += delta
	var transition := aim_seconds if action == "aim" else 0.14
	var mix := smoothstep(0.0, 0.055 if action == "fire" else transition, _blend_age)
	for i in ids.size():
		if mix < 1.0 and not _from.is_empty():
			pose[i] = _from[i].interpolate_with(pose[i], mix)
		rig.set_bone_pose(ids[i], pose[i])
	_last = pose

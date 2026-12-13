extends RefCounted
## The Field Set body takes animate the head but omit the MD2 facial tracks.
const Crossbow := preload("res://scripts/mechanic_lab_cross_pollinator.gd")
const Source := preload("res://scripts/mechanic_lab_weapon_source.gd")
const Sampler := preload("res://scripts/animation_pose_sampler.gd")
const FEATURES := [&"J_L_EyeIris", &"J_R_EyeIris", &"J_L_Eyebrow", &"J_R_Eyebrow",
	&"J_Mouth", &"J_L_EyePupil", &"J_R_EyePupil"]

var _rig: Skeleton3D
var _head: int
var _bones: Array[int] = []
var _roots: Array[bool] = []
var _base: Array[Transform3D] = []
var _base_head: Transform3D
var _captured := false
var _expression: Array[Transform3D] = []
var _weight := 0.0
var _time := 0.0

func setup(actor) -> void:
	_rig = actor.skeleton
	_head = _rig.find_bone(&"J_Head")
	for feature in FEATURES:
		var bone := _rig.find_bone(feature)
		_bones.append(bone)
		# Irises, brows and mouth are head siblings. Pupils already follow the irises.
		_roots.append(_rig.get_bone_parent(bone) == _rig.get_bone_parent(_head))
	_base.resize(_bones.size())
	# Only read the expression. The crossbow need not have been equipped first.
	var shot: Animation
	if actor.clips.has(Crossbow.SHOT):
		shot = actor.animation_player.get_animation(actor.clips[Crossbow.SHOT].action)
	elif OS.has_feature("editor"):
		var entry := Crossbow.shot_clip_entry(Source.research_root())
		if FileAccess.file_exists(entry.path) and FileAccess.get_sha256(entry.path) == entry.sha256:
			shot = actor._retarget_private_clip(entry.path, entry.duration)
	if shot == null:
		push_warning("Crossbow expression unavailable. Keeping the underlying facial animation.")
		return
	var sampler := Sampler.new(shot, _rig)
	var scales := {}
	for track in shot.get_track_count():
		if shot.track_get_type(track) == Animation.TYPE_SCALE_3D:
			scales[_rig.find_bone(shot.track_get_path(track).get_subname(0))] = track
	# Keep the held squint stable, then play the authored blink and recovery once.
	for frame in roundi(Crossbow.RECOIL_END * Crossbow.CLIP_BAKE_FPS) + 1:
		var t := frame / Crossbow.CLIP_BAKE_FPS
		var inverse := Transform3D(Basis(sampler.rotation(_head, t)), sampler.position(_head, t)).affine_inverse()
		for i in _bones.size():
			var bone := _bones[i]
			var pose := Transform3D(Basis(sampler.rotation(bone, t)), sampler.position(bone, t))
			if scales.has(bone):
				pose.basis *= Basis.from_scale(shot.scale_track_interpolate(scales[bone], t))
			_expression.append(inverse * pose if _roots[i] else pose)

func restore() -> void:
	# Some clips omit constant channels. Never feed the last overlay into the next sample.
	if not _captured:
		return
	_rig.set_bone_pose(_head, _base_head)
	for i in _bones.size():
		_rig.set_bone_pose(_bones[i], _base[i])
	_captured = false

func reset() -> void:
	restore()
	_weight = 0.0
	_time = 0.0

func capture() -> void:
	_base_head = _rig.get_bone_pose(_head)
	for i in _bones.size():
		_base[i] = _rig.get_bone_pose(_bones[i])
	_captured = true

func apply(delta: float, aiming: bool, age: float) -> void:
	var focused := not _expression.is_empty() and (aiming or age < Crossbow.RECOIL_END)
	_weight = move_toward(_weight, 1.0 if focused else 0.0, delta / (0.045 if focused else 0.10))
	# Releasing a long aim must fade from the held pose, not jump to the last blink.
	if aiming:
		_time = 0.0
	elif focused:
		_time = minf(age, _time + delta)
	var frame := _time * Crossbow.CLIP_BAKE_FPS
	var a := floori(frame) * _bones.size()
	var b := ceili(frame) * _bones.size()
	var inverse := _base_head.affine_inverse()
	var head := _rig.get_bone_pose(_head)
	var mix := smoothstep(0.0, 1.0, _weight)
	for i in _bones.size():
		var root := _roots[i]
		var local := inverse * _base[i] if root else _base[i]
		if _weight > 0.0:
			var target := _expression[a + i]
			if a != b:
				target = target.interpolate_with(_expression[b + i], frame - floorf(frame))
			local = local.interpolate_with(target, mix)
		_rig.set_bone_pose(_bones[i], head * local if root else local)

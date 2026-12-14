extends Node3D
## Jade's body and expression joints follow the presented player pose.
## Only the hair and waist ties sample the private Blender actions.

const Source := preload("res://scripts/mechanic_lab_weapon_source.gd")
const MODEL := "blender/jade_skin_v001/Jade_MechanicLab.glb"
const SHA256 := "cf21070f562435536ac74f797b43271d6e832feb9206ea6add11b4fb0560efb8"
const CLIPS := [&"Idle", &"Walk", &"Run"]
# Jade's three Blender actions place both eyes one texel lower than the
# common bind pose, with a small clearance in front of the face.
const EYE_OFFSET := Vector3(0.0, 0.00568, 0.0625)
enum { IDLE, WALK, RUN }

var meshes: Array[MeshInstance3D] = []
var _actor: CharacterBody3D
var _rig: Skeleton3D
var _body := PackedInt32Array()
var _sources := PackedInt32Array()
var _parents := PackedInt32Array()
var _eyes := PackedInt32Array()
var _head := -1
var _extras := PackedInt32Array()
var _clips: Array[Animation] = []
var _tracks: Array[PackedInt32Array] = []
var _stride := 0.0
var _run := 0.0


static func source_available() -> bool:
	return OS.has_feature("editor") and FileAccess.file_exists(Source.research_root().path_join(MODEL))


func setup(actor: CharacterBody3D) -> bool:
	var path := Source.verified_path(Source.research_root(), MODEL, SHA256)
	if path.is_empty():
		return false
	var asset: Node3D = actor.load_private_model(path)
	if asset == null:
		return false
	add_child(asset)
	var rigs := asset.find_children("*", "Skeleton3D", true, false)
	var players := asset.find_children("*", "AnimationPlayer", true, false)
	if rigs.size() != 1 or players.size() != 1:
		return false
	_actor = actor
	_rig = rigs[0] as Skeleton3D
	if not _bind_pose(actor.skeleton) or not _bind_clips(players[0]):
		return false
	players[0].free()
	for mesh: MeshInstance3D in asset.find_children("*", "MeshInstance3D", true, false):
		if mesh.mesh == null or mesh.skin == null or mesh.get_node_or_null(mesh.skeleton) != _rig:
			return false
		meshes.append(mesh)
		for surface in mesh.mesh.get_surface_count():
			var material := mesh.get_active_material(surface) as StandardMaterial3D
			if material == null:
				return false
			if material.albedo_texture != null:
				material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
				material.texture_repeat = false
				material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				material.cull_mode = BaseMaterial3D.CULL_DISABLED
	if meshes.size() != 4:
		return false
	name = "JadeAppearance"
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	process_priority = actor.process_priority + 1
	hide()
	set_process(false)
	actor.add_child(self)
	return true


func _bind_pose(source: Skeleton3D) -> bool:
	_head = source.find_bone(&"J_Head")
	for bone in _rig.get_bone_count():
		var joint := _rig.get_bone_name(bone)
		if joint.begins_with("Hair") or joint.begins_with("Sash"):
			_extras.append(bone)
			continue
		# These unweighted branches can have zero scale in ranged poses.
		if joint.contains("Weapon") or joint.begins_with("J_Socket"):
			continue
		var index := source.find_bone(joint)
		if index < 0:
			return false
		var parent := _rig.get_bone_parent(bone)
		var parent_index := -1 if parent < 0 else source.find_bone(_rig.get_bone_name(parent))
		if parent >= 0 and parent_index < 0:
			return false
		_body.append(bone)
		_sources.append(index)
		_parents.append(parent_index)
		if joint in [&"J_L_EyeIris", &"J_R_EyeIris"]:
			_eyes.append(bone)
	return _extras.size() == 12 and _head >= 0 and _eyes.size() == 2


func _bind_clips(player: AnimationPlayer) -> bool:
	for key: StringName in CLIPS:
		if not player.has_animation(key):
			return false
		var clip := player.get_animation(key)
		clip.loop_mode = Animation.LOOP_LINEAR
		var tracks := PackedInt32Array()
		tracks.resize(_rig.get_bone_count())
		tracks.fill(-1)
		for track in clip.get_track_count():
			var bone := _rig.find_bone(clip.track_get_path(track).get_concatenated_subnames())
			if bone not in _extras or clip.track_get_type(track) != Animation.TYPE_ROTATION_3D:
				return false
			tracks[bone] = track
		_clips.append(clip)
		_tracks.append(tracks)
	return true


func show_skin(active: bool) -> void:
	if active:
		_update_pose(1.0)
	visible = active
	set_process(active)


func _process(delta: float) -> void:
	_update_pose(delta / 0.12)


func _update_pose(blend_step: float) -> void:
	var presenter: Node = _actor.render_presenter
	if presenter.display_world.is_empty():
		return
	var previous: Transform3D = presenter.previous.rig
	var world := previous.interpolate_with(presenter.current.rig, presenter.render_alpha)
	global_transform = world
	var head: Transform3D = presenter.display_world[_head]
	# The Blender rig shares the Lab rest transforms. Use the interpolated
	# world poses so facial plates also follow the head between physics ticks.
	for i in _body.size():
		var parent: Transform3D = world if _parents[i] < 0 else presenter.display_world[_parents[i]]
		var pose: Transform3D = presenter.display_world[_sources[i]]
		if _body[i] in _eyes:
			pose.origin += head.basis * EYE_OFFSET
		_rig.set_bone_pose(_body[i], parent.affine_inverse() * pose)

	var speed: float = _actor.current_speed if _actor.is_on_floor() and not _actor.is_dead else 0.0
	_stride = move_toward(_stride, smoothstep(0.0, _actor.walk_speed * 0.8, speed), blend_step)
	_run = move_toward(_run, smoothstep(_actor.walk_speed + 0.01, _actor.run_speed * 0.9, speed), blend_step)
	var phase := fposmod(_actor._gait_resume_phase - _actor._gait_cycles_this_tick
		* (1.0 - presenter.render_alpha), 1.0)
	var idle_time := fposmod(presenter.display_clock, _clips[IDLE].length)
	for bone in _extras:
		var rotation: Quaternion
		if _stride == 0.0:
			rotation = _rotation(IDLE, bone, idle_time)
		else:
			if _run == 1.0:
				rotation = _rotation(RUN, bone, phase * _clips[RUN].length)
			else:
				rotation = _rotation(WALK, bone, phase * _clips[WALK].length)
				if _run > 0.0:
					rotation = rotation.slerp(_rotation(RUN, bone, phase * _clips[RUN].length), _run)
			if _stride < 1.0:
				rotation = _rotation(IDLE, bone, idle_time).slerp(rotation, _stride)
		_rig.set_bone_pose_rotation(bone, rotation)


func _rotation(clip: int, bone: int, time: float) -> Quaternion:
	var track := _tracks[clip][bone]
	# The walk rig includes extra tie segments. Other clips inherit parent motion.
	if track < 0:
		return _rig.get_bone_rest(bone).basis.get_rotation_quaternion()
	return _clips[clip].rotation_track_interpolate(track, time)

extends Node3D
## Body and expression joints follow the presented player pose.
## Only accessory joints sample the private Blender actions.

const Source := preload("res://scripts/mechanic_lab_weapon_source.gd")
const CHECKSUMS := {
	"Jade": "9133c439857915be5b18ddb12162235deffeeee6689ac1ea5c7b75b35bc3c57e",
	"Rex": "d2081520f9f3d9a5f323131f2da39068f7574f2ad24d3e4c2d907b1b855919cb",
	"Jake": "d4ccb56cd3644340cd2a169bfc933e12d7f9f043cdd8cea1ce6eca00638c33c3",
	"Rowan": "6eb585660cbd5e5f9e4a19611ef759052206597e3614c22023d2bb4d490e0f9f",
	"Finn": "616966f27dd44184544aa13422a20664a3280b5f2409ac86d22d94092f060860",
	"Ivy": "4803c34ce1cc2184943de9fe5909046fb939842b4986fc8ac323468c4504292e",
	"Reid": "61fe991f62c431ff65f4fda19fcb2761e22f8cf5b499e225b139fecd04501a49",
}
const CLIPS := [&"Idle", &"Walk", &"Run"]
# Head-local offsets from the Blender actions, relative to the shared bind pose.
const JADE_EYES := Vector3(0.0, 0.00568, 0.0625)
const EYES_AND_BROWS := Vector3(0.0, 0.093, 1.0) / 16.0
const MOUTH := Vector3(0.0, 0.093, 0.89) / 16.0
enum { IDLE, WALK, RUN }

var meshes: Array[MeshInstance3D] = []
var _actor: CharacterBody3D
var _rig: Skeleton3D
var _body := PackedInt32Array()
var _sources := PackedInt32Array()
var _parents := PackedInt32Array()
var _face_offsets: Dictionary[int, Vector3] = {}
var _head := -1
var _extras := PackedInt32Array()
var _clips: Array[Animation] = []
var _tracks: Array[PackedInt32Array] = []
var _stride := 0.0
var _run := 0.0
var _hair: MeshInstance3D
var _hair_fits: Array[Mesh] = []


static func model_path(character: String) -> String:
	var folder := "jade_skin_v002" if character == "Jade" else "lab_survivors_v001"
	return "blender/%s/%s_MechanicLab.glb" % [folder, character]


static func source_available(character: String) -> bool:
	return OS.has_feature("editor") and CHECKSUMS.has(character) \
		and FileAccess.file_exists(Source.research_root().path_join(model_path(character)))


func setup(actor: CharacterBody3D, character: String) -> bool:
	if not CHECKSUMS.has(character):
		return false
	var path := Source.verified_path(Source.research_root(), model_path(character), CHECKSUMS[character])
	if path.is_empty():
		return false
	var asset: Node3D = actor.load_private_model(path)
	if asset == null:
		return false
	add_child(asset)
	var rigs := asset.find_children("*", "Skeleton3D", true, false)
	var players := asset.find_children("*", "AnimationPlayer", true, false)
	if rigs.size() != 1:
		return false
	_actor = actor
	_rig = rigs[0] as Skeleton3D
	var jade := character == "Jade"
	if not _bind_pose(actor.skeleton, jade):
		return false
	if not _extras.is_empty() and (players.size() != 1 or not _bind_clips(players[0])):
		return false
	for player in players:
		player.free()
	for mesh: MeshInstance3D in asset.find_children("*", "MeshInstance3D", true, false):
		if mesh.mesh == null or mesh.skin == null or mesh.get_node_or_null(mesh.skeleton) != _rig:
			return false
		for surface in mesh.mesh.get_surface_count():
			var material := mesh.get_active_material(surface) as StandardMaterial3D
			if material == null:
				return false
			if material.albedo_texture != null:
				material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
				material.texture_repeat = false
				material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				material.cull_mode = BaseMaterial3D.CULL_DISABLED
		if jade and mesh.name in [&"JadeHairIdle", &"JadeHair", &"JadeHairRun"]:
			# All three fits share the Walk bind pose. Keep one instance for hit effects.
			if _hair_fits.is_empty():
				_hair_fits.resize(CLIPS.size())
			if mesh.name != &"JadeHair":
				_hair_fits[IDLE if mesh.name == &"JadeHairIdle" else RUN] = mesh.mesh
				mesh.free()
				continue
			_hair = mesh
			_hair_fits[WALK] = mesh.mesh
		meshes.append(mesh)
	if jade and (_hair == null or _hair_fits.has(null)):
		return false
	if meshes.size() != (4 if jade else 3):
		return false
	name = character + "Appearance"
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	process_priority = actor.process_priority + 1
	hide()
	set_process(false)
	actor.add_child(self)
	return true


func _bind_pose(source: Skeleton3D, jade: bool) -> bool:
	_head = source.find_bone(&"J_Head")
	for bone in _rig.get_bone_count():
		var joint := _rig.get_bone_name(bone)
		if not joint.begins_with("J_"):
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
			_face_offsets[bone] = JADE_EYES if jade else EYES_AND_BROWS
		elif not jade and joint in [&"J_L_Eyebrow", &"J_R_Eyebrow"]:
			_face_offsets[bone] = EYES_AND_BROWS
		elif not jade and joint == &"J_Mouth":
			_face_offsets[bone] = MOUTH
	return _head >= 0 and _face_offsets.size() == (2 if jade else 5)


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
		if _face_offsets.has(_body[i]):
			pose.origin += head.basis * _face_offsets[_body[i]]
		_rig.set_bone_pose(_body[i], parent.affine_inverse() * pose)

	if _extras.is_empty():
		return
	var speed: float = _actor.current_speed if _actor.is_on_floor() and not _actor.is_dead else 0.0
	_stride = move_toward(_stride, smoothstep(0.0, _actor.walk_speed * 0.8, speed), blend_step)
	_run = move_toward(_run, smoothstep(_actor.walk_speed + 0.01, _actor.run_speed * 0.9, speed), blend_step)
	if _hair != null:
		# Switch the cut at the midpoint of the same blend driving the hair bones.
		var fit := IDLE if _stride < 0.5 else (RUN if _run >= 0.5 else WALK)
		if _hair.mesh != _hair_fits[fit]:
			_hair.mesh = _hair_fits[fit]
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

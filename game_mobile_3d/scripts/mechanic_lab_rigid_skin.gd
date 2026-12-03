extends Node3D
## Mount Blender's six rigid body parts on the live MechanicLab rig.

const Source := preload("res://scripts/mechanic_lab_weapon_source.gd")
const PART_BONES := {
	"Head": &"J_Head",
	"Torso": &"J_Spine",
	"RightArm": &"J_R_Arm",
	"LeftArm": &"J_L_Arm",
	"RightLeg": &"J_R_Leg",
	"LeftLeg": &"J_L_Leg",
}
const EYE_BONES := [&"J_R_EyeIris", &"J_R_EyePupil", &"J_L_EyeIris", &"J_L_EyePupil"]
const TILE_SIZE := 1.0 / 6.0

var meshes: Array[MeshInstance3D] = []
var _presenter: Node
var _part_bones := PackedInt32Array()
var _bind_offsets: Array[Transform3D] = []
var _eyes := PackedInt32Array()
var _eye_rest_inverses: Array[Transform3D] = []
var _face: StandardMaterial3D


static func _has_local_model(model: String) -> bool:
	return OS.has_feature("editor") and FileAccess.file_exists(Source.research_root().path_join(model))


func _setup_skin(actor: CharacterBody3D, skin_name: String, model: String, sha256: String,
		with_expressions: bool) -> bool:
	var path := Source.verified_path(Source.research_root(), model, sha256)
	if path.is_empty():
		return false
	var asset: Node3D = actor.load_private_model(path)
	if asset == null:
		return false
	add_child(asset)
	var rig: Skeleton3D = actor.skeleton
	for part_name: String in PART_BONES:
		var mesh := asset.get_node_or_null(NodePath(skin_name + part_name)) as MeshInstance3D
		var bone := rig.find_bone(PART_BONES[part_name])
		if mesh == null or mesh.mesh == null or bone < 0:
			return false
		meshes.append(mesh)
		_part_bones.append(bone)
		_bind_offsets.append(rig.get_bone_global_rest(bone).affine_inverse() * asset.transform * mesh.transform)
		mesh.top_level = true
		mesh.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		for surface in mesh.mesh.get_surface_count():
			var material := mesh.get_active_material(surface) as StandardMaterial3D
			if material == null or material.albedo_texture == null:
				return false
			material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
			material.texture_repeat = false
			if with_expressions and part_name == "Head" and material.albedo_texture.get_size() == Vector2(96, 96):
				_face = material
			else:
				material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				material.cull_mode = BaseMaterial3D.CULL_DISABLED
	if with_expressions and not _bind_face(rig):
		return false

	_presenter = actor.render_presenter
	name = skin_name + "Appearance"
	process_priority = actor.process_priority + 1
	hide()
	actor.add_child(self)
	set_process(false)
	return true


func _bind_face(rig: Skeleton3D) -> bool:
	if _face == null:
		return false
	_face.uv1_scale = Vector3(TILE_SIZE, TILE_SIZE, 1.0)
	for bone_name: StringName in EYE_BONES:
		var bone := rig.find_bone(bone_name)
		if bone < 0:
			return false
		_eyes.append(bone)
		_eye_rest_inverses.append(rig.get_bone_rest(bone).affine_inverse())
	return true


func show_skin(active: bool) -> void:
	if active:
		_process(0.0)
	visible = active
	set_process(active)


func _process(_delta: float) -> void:
	if _presenter.display_world.is_empty():
		return
	for part in meshes.size():
		meshes[part].global_transform = Transform3D(_presenter.display_world[_part_bones[part]]) * _bind_offsets[part]
	if _face == null:
		return
	var offset := Vector3(_eye_state(0) * TILE_SIZE, _eye_state(2) * TILE_SIZE, 0.0)
	if _face.uv1_offset != offset:
		_face.uv1_offset = offset


func _eye_state(first: int) -> int:
	# Match the atlas authored in Skin.blend. Rows select the left eye, columns the right.
	var iris := _sample_eye_bone(first)
	var pupil := _sample_eye_bone(first + 1)
	var lid := iris.basis.z.length()
	var close := 2 if lid < 0.22 else (1 if lid < 0.83 else 0)
	return 2 * close + int(absf(pupil.origin.x) > 0.033)


func _sample_eye_bone(index: int) -> Transform3D:
	var bone := _eyes[index]
	var previous: Transform3D = _presenter.previous.poses[bone]
	var current: Transform3D = _presenter.current.poses[bone]
	return _eye_rest_inverses[index] * previous.interpolate_with(current, _presenter.render_alpha)

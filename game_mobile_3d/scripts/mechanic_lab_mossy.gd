extends RefCounted
## Private local export from tools/export_mechanic_lab_mossy.py. One skinned draw per actor.
const Zombie := preload("res://scripts/mechanic_lab_zombie.gd")
const BONES := [&"J_Head", &"J_Shoulders", &"J_L_Arm", &"J_R_Arm", &"J_L_Leg", &"J_R_Leg"]
const NAMES := ["Briar Husk", "Bog Walker", "Leaf Drifter", "Rustcap", "Fen Keeper"]
var meshes: Array[ArrayMesh] = []
var skins: Array[ShaderMaterial] = []
var bag: Array[int] = []
var rng := RandomNumberGenerator.new()

static func folder() -> String:
	var path := OS.get_environment("GAF_MOSSY_ROOT")
	if path.is_empty():
		var home := OS.get_environment("USERPROFILE" if OS.has_feature("windows") else "HOME")
		path = home.path_join("Desktop/Dev/Blender BackUp/Zombies/Mossy Zombie/MechanicLab")
	return path

func prepare(scene: PackedScene) -> bool:
	if skins.size() == NAMES.size():
		return true
	if not OS.has_feature("editor") or scene == null:
		return false
	var path := folder().path_join("skins-v1.json")
	if not FileAccess.file_exists(path):
		return false
	var rows = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not rows is Array or rows.size() != NAMES.size():
		return false
	var model := scene.instantiate()
	var mesh := model.find_child("SK_Zombie", true, false) as MeshInstance3D
	var skeleton := model.find_child("Skeleton3D", true, false) as Skeleton3D
	var binds: Array[int] = []
	binds.resize(BONES.size())
	binds.fill(-1)
	for i in mesh.skin.get_bind_count():
		var bone := mesh.skin.get_bind_name(i)
		if bone.is_empty():
			bone = skeleton.get_bone_name(mesh.skin.get_bind_bone(i))
		var slot := BONES.find(bone)
		if slot >= 0:
			binds[slot] = i
	model.free()
	if binds.has(-1):
		return false
	meshes.clear()
	skins.clear()
	for row in rows:
		if not row is Dictionary or row.get("name") != NAMES[skins.size()] or not _build(row, binds):
			return false
	return true

func _build(row: Dictionary, binds: Array[int]) -> bool:
	var atlas := Marshalls.base64_to_raw(row.get("atlas", ""))
	var xyz := Marshalls.base64_to_raw(row.get("positions", "")).to_float32_array()
	var normals_raw := Marshalls.base64_to_raw(row.get("normals", "")).to_float32_array()
	var uv_raw := Marshalls.base64_to_raw(row.get("uv", "")).to_float32_array()
	var joints := Marshalls.base64_to_raw(row.get("binds", ""))
	var indices := Marshalls.base64_to_raw(row.get("indices", "")).to_int32_array()
	var n := joints.size()
	if n == 0 or normals_raw.size() != n*3 or uv_raw.size() != n*2 or xyz.size() != n*3 or atlas.size() != 128 * 64 * 4 \
			or indices.is_empty() or indices.size() % 3 != 0:
		return false
	for idx in indices:
		if idx < 0 or idx >= n:
			return false
	var bones := PackedInt32Array()
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uv := PackedVector2Array()
	var weights := PackedFloat32Array()
	var foliage := PackedColorArray()
	bones.resize(n * 4)
	weights.resize(n * 4)
	for i in n:
		if joints[i] >= binds.size():
			return false
		bones[i * 4] = binds[joints[i]]
		vertices.append(Vector3(xyz[i*3], xyz[i*3+1], xyz[i*3+2]))
		normals.append(Vector3(normals_raw[i*3], normals_raw[i*3+1], normals_raw[i*3+2]))
		uv.append(Vector2(uv_raw[i*2], uv_raw[i*2+1]))
		weights[i * 4] = 1.0
		# Only the overhanging vertices can yield. Keep the base head cube rigid.
		var offset := (vertices[i] - Vector3(0, 1.742, 0)).abs()
		var flexible := joints[i] == 0 and offset[offset.max_axis_index()] > 0.255
		foliage.append(Color.WHITE if flexible else Color.BLACK)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_COLOR] = foliage
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_BONES] = bones
	arrays[Mesh.ARRAY_WEIGHTS] = weights
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var image := Image.create_from_data(128, 64, false, Image.FORMAT_RGBA8, atlas)
	var skin := Zombie.make_lab_skin(ImageTexture.create_from_image(image), 0.16, true)
	skin.resource_name = row.name
	meshes.append(mesh)
	skins.append(skin)
	return true

func apply(mesh: MeshInstance3D, trial_rng: RandomNumberGenerator = null) -> void:
	if bag.is_empty():
		bag.assign(range(skins.size()))
	var shuffle := trial_rng if trial_rng != null else rng
	var index := bag.pop_at(shuffle.randi_range(0, bag.size() - 1)) as int
	mesh.mesh = meshes[index]
	mesh.material_override = skins[index]

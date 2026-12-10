extends Node3D

const MODEL := "Creek Clinic.glb"
const LOCAL_EXPORTS := "../../Blender BackUp/Building/Godot Building Lab"
const ROOM_LIGHTS := [
	Vector2(-17.5, 3.5), Vector2(-17.5, 8.5), Vector2(-4, 5.5), Vector2(8.5, 5.5), Vector2(17.5, 5.5),
	Vector2(-18, 20), Vector2(-11.5, 20), Vector2(-5.5, 20), Vector2(6, 20), Vector2(13, 20), Vector2(18.5, 20),
	Vector2(-17, 32), Vector2(-8.5, 32), Vector2(-0.5, 32), Vector2(7, 32), Vector2(13, 32), Vector2(18, 32),
]
const CORRIDOR_ROWS := [12.7, 26.35]
const CORRIDOR_COLUMNS := [-17.0, -8.5, 0.0, 8.5, 17.0]

var geometry_count := 0
var roof: Node3D
var _cutaway_layers: Array[Node3D] = []
var _upper_storeys: Array[Node3D] = []
var _overhead_slats: Array[Node] = []
var _materials: Dictionary = {}
var _mesh_shapes: Dictionary[Mesh, ConcavePolygonShape3D] = {}

static func model_path(relative_file: String = MODEL, private_md2 := false) -> String:
	if private_md2:
		if not OS.has_feature("editor"):
			return ""
		var research := OS.get_environment("MD2_RESEARCH_ROOT")
		if research.is_empty():
			research = OS.get_environment("USERPROFILE").path_join("Desktop/MD2 Research")
		var path := research.path_join("godot_lab").path_join(relative_file).simplify_path()
		var project := ProjectSettings.globalize_path("res://").simplify_path().replace("\\", "/").to_lower()
		if not path.is_absolute_path() or path.replace("\\", "/").to_lower().begins_with(project):
			return ""
		return path
	var directory := OS.get_environment("GAF_BUILDING_LAB_ASSETS")
	if directory.is_empty():
		directory = ProjectSettings.globalize_path("res://").path_join(LOCAL_EXPORTS).simplify_path()
	return directory.path_join(relative_file)

func load_model(relative_file: String = MODEL, lights: Array = [], include_clinic_lights := true,
		light_height := 3.42, upper_lights: Array = [], storey_height := 2.78,
		third_lights: Array = [], vertex_tints := false, omitted_meshes := PackedStringArray(),
		private_md2 := false) -> Error:
	var path := model_path(relative_file, private_md2)
	if not FileAccess.file_exists(path):
		return ERR_FILE_NOT_FOUND
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	var result := document.append_from_file(path, state)
	if result != OK:
		return result
	var model := document.generate_scene(state) as Node3D
	if model == null:
		return ERR_FILE_CORRUPT
	for name in ["Roof", "UpperWalls", "Ceilings"]:
		var layer := model.find_child(name, true, false) as Node3D
		if layer == null:
			model.free()
			return ERR_FILE_CORRUPT
		_cutaway_layers.append(layer)
	for name in ["UpperStorey","ThirdStorey"]:
		var storey := model.find_child(name,true,false) as Node3D
		if storey == null:
			continue
		_upper_storeys.append(storey)
		var high_walls := storey.find_child(name+"HighWalls", true, false) as Node3D
		if high_walls != null:
			_cutaway_layers.append(high_walls)
	roof = _cutaway_layers.front()
	_overhead_slats = model.find_children("DoorLift__*", "Node3D", true, false)
	for name: String in omitted_meshes:
		var mesh := model.find_child(name, true, false) as MeshInstance3D
		if mesh != null:
			mesh.free()
	_apply_geometry(model, false, vertex_tints)
	add_child(model)
	if include_clinic_lights:
		_light_rooms()
	elif not lights.is_empty():
		var interior := Node3D.new()
		interior.name = "RoomLighting"
		add_child(interior)
		for light: Vector4 in lights:
			_add_light(interior, light.x, light.y, light.z, light.w, light_height)
		for light: Vector4 in upper_lights:
			_add_light(interior, light.x, light.y, light.z, light.w, light_height + storey_height)
		for light: Vector4 in third_lights:
			_add_light(interior, light.x, light.y, light.z, light.w, light_height + 2.0*storey_height)
	return OK

func storey_count() -> int:
	return 1 + _upper_storeys.size()

func set_cutaway(enabled: bool, storey_index := 0) -> void:
	for layer in _cutaway_layers:
		layer.visible = not enabled
	for index in _upper_storeys.size():
		_upper_storeys[index].visible = not enabled or index < storey_index
	for slat: Node3D in _overhead_slats:
		slat.visible = not enabled or absf(slat.basis.y.y) > 0.5

func _apply_geometry(node: Node, decorative := false, vertex_tints := false) -> void:
	decorative = decorative or String(node.name).ends_with("Decor")
	if node is MeshInstance3D and node.mesh != null:
		geometry_count += 1
		if String(node.name).begins_with("Stair collision") or String(node.name).begins_with("Native collision"):
			node.hide()
		for index in range(node.mesh.get_surface_count()):
			var material := node.mesh.surface_get_material(index) as StandardMaterial3D
			if material != null and not _materials.has(material):
				material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS_ANISOTROPIC
				if vertex_tints:
					material.vertex_color_use_as_albedo = true
				_materials[material] = true
		var shape: ConcavePolygonShape3D = _mesh_shapes.get(node.mesh)
		if shape == null:
			shape = node.mesh.create_trimesh_shape()
			if shape != null:
				shape.backface_collision = true
				_mesh_shapes[node.mesh] = shape
		if shape != null:
			var body := StaticBody3D.new()
			body.name = "ReviewSurface" if decorative else "Solid"
			# Layer 2 lets the review ray identify signs and small details without blocking walking.
			body.collision_layer = 2 if decorative else 1
			body.collision_mask = 0
			var collider := CollisionShape3D.new()
			collider.shape = shape
			body.add_child(collider)
			node.add_child(body)
	for child in node.get_children():
		if child is Node3D and not child is StaticBody3D:
			_apply_geometry(child, decorative, vertex_tints)

func _light_rooms() -> void:
	var interior := Node3D.new()
	interior.name = "RoomLighting"
	add_child(interior)
	for location in ROOM_LIGHTS:
		_add_light(interior, location.x, location.y, 6.5, 1.35)
	var waiting_fill := SpotLight3D.new()
	waiting_fill.name = "WaitingRoomFill"
	waiting_fill.position = Vector3(-8.2, 3.60, -5.35)
	waiting_fill.rotation_degrees.x = -90.0
	waiting_fill.light_color = Color(1.0, 0.96, 0.89)
	waiting_fill.light_energy = 1.45
	waiting_fill.spot_range = 8.0
	waiting_fill.spot_angle = 79.0
	waiting_fill.spot_angle_attenuation = 0.60
	interior.add_child(waiting_fill)
	for row in CORRIDOR_ROWS:
		for column in CORRIDOR_COLUMNS:
			_add_light(interior, column, row, 5.0, 0.95)

func _add_light(parent: Node3D, x: float, y: float, reach: float, energy: float, height := 3.42) -> void:
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(x, height, -y)
	lamp.light_color = Color(1.0, 0.92, 0.80)
	lamp.light_energy = energy
	lamp.omni_range = reach
	lamp.omni_attenuation = 1.65
	parent.add_child(lamp)


extends Node3D
## Transient Forest cover with one shared spring field, independent of map area.
const Cover := preload("res://scenes/dev/actions_stuff_research/overworld_fidelity_v001/forest_cover_grass.gd")
const Bundle := preload("res://scenes/dev/actions_stuff_research/overworld_fidelity_v001/private_bundle.gd")
const Lighting := preload("res://scenes/dev/actions_stuff_research/overworld_fidelity_v001/world_map_grass_light.gd")
const Wind := preload("res://scenes/dev/actions_stuff_research/overworld_fidelity_v001/world_map_grass_wind.gd")
const Field := preload("res://scenes/dev/actions_stuff_research/grass_md2_v001/interaction_field.gd")
const Forest := preload("res://assets/graphics/biomes/forest_reference.tres")
const Planting := preload("res://scenes/dev/evergreen/evergreen_planting.gd")
const Flora := preload("evergreen_flora.gd")
const NAMES := Flora.NAMES
const GROUND := "OW MD2 | MI_MasterTerrain_Opaque_Overworld"

var planting: Planting
var meadow_enabled := true
var _meshes: Array[Mesh] = []
var _material: ShaderMaterial
var _plants: Array[ShaderMaterial] = []
var _lighting := Lighting.new()
var _field: Field
var _origin := Vector2.ZERO
var _clock := 0.
var _wind_axis := Vector2.ZERO
var _wind_period := 0.
var _actor: CharacterBody3D
var _floor_y := 0.
var _shadows := false


func setup(source: Bundle, actor: CharacterBody3D, path: String, size: Vector2i) -> bool:
	# Reuse the verified arena source. Load the small Forest atlas separately
	# so changing interaction and lighting never mutates the arena's materials.
	var bundle := Bundle.new()
	bundle.root = source.root
	bundle.data = source.data
	if Cover.load_into(bundle).is_empty():
		return false
	Flora.load_into(bundle, source)
	var bounds: Array[AABB] = []
	for asset: String in NAMES:
		var mesh: Mesh = bundle.meshes.get(asset)
		if not mesh and bounds.size() < 3:
			return false
		_meshes.append(mesh)
		bounds.append(mesh.get_aabb() if mesh else AABB())
	var layout := Planting.new()
	if not layout.setup(path, size, bounds):
		return false
	planting = layout
	_actor = actor
	_material = bundle.materials[0]
	var direction: Vector2 = _material.get_shader_parameter("wind_direction")
	_wind_axis = direction.normalized()
	_wind_period = float(_material.get_shader_parameter("frequency")) * TAU
	for mat in bundle.materials:
		mat.set_shader_parameter("ground_atlas", source.textures[source.data.materials[GROUND].texture])
		mat.set_shader_parameter("ground_uv", source.grass_top_uv())
	var lighting := _lighting
	lighting.setup(self, bundle)
	lighting.apply(bundle.materials, true, get_viewport().msaa_3d != Viewport.MSAA_DISABLED, Forest)
	_shadows = lighting.active
	if lighting.active:
		# Match the dark turf of this Minecraft atlas without replacing the
		# verified Forest cutout or baking light into the ground.
		for mat in bundle.materials:
			if mat == _material or mat.get_shader_parameter("splayed_rest_motion") == true:
				mat.set_shader_parameter("study_grass_root_palette", Vector2(0., .97))
				mat.set_shader_parameter("study_grass_ground_tone", Forest.grass_ground_tone)
				mat.set_shader_parameter("grass_blade_gain", Vector3(1.23, 1.56, 1.32) if mat == _material else Vector3(1.12, 1.21, 1.08))
				mat.set_shader_parameter("study_grass_shadow_height", .75)
	var wind := Wind.new()
	wind.setup(bundle)
	wind.apply(bundle.materials, true)
	_field = Field.new(34., true)
	_field.reuse_previous_upload = true
	_plants = bundle.materials
	for mat in _plants:
		mat.set_shader_parameter("field_extent", _field.extent)
		if mat != _material and mat.get_shader_parameter("splayed_rest_motion") != true:
			mat.set_shader_parameter("cell_limited_motion", true)
	_bind_field()
	process_mode = Node.PROCESS_MODE_PAUSABLE
	return true


func attach(chunk: MeshInstance3D, groups: Array, meadow: PackedFloat32Array = PackedFloat32Array()) -> void:
	if not meadow.is_empty():
		var cover := _batch(_meshes[Flora.FAN], meadow, false)
		cover.name = "Meadow"
		cover.visible = visible and meadow_enabled
		cover.visibility_range_end = 90.
		chunk.add_child(cover)
	for i in groups.size():
		var buffer: PackedFloat32Array = groups[i]
		if buffer.is_empty():
			continue
		var casts := _shadows and (i < 3 or i >= Flora.FERN)
		var batch := _batch(_meshes[i], buffer, casts)
		batch.name = NAMES[i].get_file()
		batch.visible = visible
		chunk.add_child(batch)


func _batch(mesh: Mesh, buffer: PackedFloat32Array, casts: bool) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = buffer.size() / 16
	mm.buffer = buffer
	var batch := MultiMeshInstance3D.new()
	batch.multimesh = mm
	batch.extra_cull_margin = 1.5
	batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if casts else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return batch


func sync_flowers(showcase: Node) -> void:
	_lighting.sync_flowers(showcase, Forest)


func crop_breeze() -> Vector3:
	return Vector3(_wind_axis.x, _wind_axis.y, _clock * _wind_period)


func _bind_field() -> void:
	for mat in _plants:
		mat.set_shader_parameter("interaction_field", _field.texture)
		mat.set_shader_parameter("interaction_previous", _field.previous_texture)


func _physics_process(delta: float) -> void:
	if not _field or not is_visible_in_tree():
		return
	_clock += delta
	var pos := _actor.global_position
	var xz := Vector2(pos.x, pos.z)
	if xz.distance_squared_to(_origin) > 14. * 14.:
		if not _field.initialized or xz.distance_squared_to(_origin) >= _field.extent * _field.extent:
			_origin = xz.floor()
			_field.reset()
		else:
			var offset := Vector2i(((xz - _origin) / _field.cell).round())
			_field.move_origin(offset)
			_origin += Vector2(offset) * _field.cell
		for mat in _plants:
			mat.set_shader_parameter("interaction_center", _origin)
	if _actor.is_on_floor():
		_floor_y = pos.y
	_field.advance(delta, pos - Vector3(_origin.x, _floor_y, _origin.y), _actor.velocity)


func _process(_delta: float) -> void:
	if not _field or not is_visible_in_tree():
		return
	if _field.upload():
		_bind_field()
	var alpha := Engine.get_physics_interpolation_fraction()
	for mat in _plants:
		mat.set_shader_parameter("interaction_alpha", alpha)
		mat.set_shader_parameter("wind_time", _clock)

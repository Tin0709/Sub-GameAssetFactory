extends RefCounted
## Render-only cover for the supported MechanicLab body meshes.

const STANDARD_SHADER := preload("res://materials/mechanic_lab_body_wall.gdshader")
const COVER_INCLUDE := "res://materials/mechanic_lab_body_wall.gdshaderinc"
const BODY_MESHES := [&"SabrePrototypeBody", &"Kai Run | Body", &"JadeBody", &"JadeSash",
	&"Kai Run | Left forearm wrap", &"Kai Run | Right upper-arm wrap",
	&"HankTorso", &"HankRightArm", &"HankLeftArm", &"HankRightLeg", &"HankLeftLeg"]

var _variants: Dictionary[Shader, Shader] = {}
var _standard_materials: Dictionary[StandardMaterial3D, ShaderMaterial] = {}
var _repeat_shader: Shader
var _original_shaders: Dictionary[ShaderMaterial, Shader] = {}
var _overrides: Dictionary[MeshInstance3D, Material] = {}
var _installed: Dictionary[MeshInstance3D, ShaderMaterial] = {}
var _active: Array[ShaderMaterial] = []
var _flash: ShaderMaterial
var _prepared_surfaces: Dictionary[String, bool] = {}


func sample(meshes: Array[MeshInstance3D], axes: PackedVector4Array, count: int, cylinders: int,
		flash: ShaderMaterial, mist: Node3D) -> void:
	_active.clear()
	for mesh in meshes:
		if mesh.name not in BODY_MESHES or not mesh.is_visible_in_tree():
			continue
		var source := mesh.get_active_material(0)
		var material: ShaderMaterial
		if source is StandardMaterial3D:
			material = _standard_mask(source)
			if material != null:
				_overrides[mesh] = mesh.get_surface_override_material(0)
				_installed[mesh] = material
				mesh.set_surface_override_material(0, material)
		elif source is ShaderMaterial:
			material = source if _installed.get(mesh) == source else _adapt_player_shader(source, mist)
		if material != null and material not in _active:
			_active.append(material)
	_flash = flash
	_active.append(_flash)
	for material in _active:
		material.set_shader_parameter(&"body_cover_count", count)
		material.set_shader_parameter(&"body_cover_cylinders", cylinders)
		material.set_shader_parameter(&"body_cover_axes", axes)


func present(actor_xz: Vector2) -> void:
	for material in _active:
		material.set_shader_parameter(&"body_cover_actor_xz", actor_xz)


func clear() -> void:
	for mesh in _overrides:
		if is_instance_valid(mesh) and mesh.get_surface_override_material(0) == _installed[mesh]:
			mesh.set_surface_override_material(0, _overrides[mesh])
	_overrides.clear()
	_installed.clear()
	for material in _original_shaders:
		var original := _original_shaders[material]
		if _base_shader(material.shader) == _variants.get(_base_shader(original)):
			material.shader = original
	_original_shaders.clear()
	if _flash != null:
		_flash.set_shader_parameter(&"body_cover_count", 0)
		_flash = null
	_active.clear()


func prepare_shader_rids(meshes: Array[MeshInstance3D], mist: Node3D) -> void:
	for mesh in meshes:
		if not is_instance_valid(mesh) or not mesh.is_visible_in_tree() or mesh.name not in BODY_MESHES:
			continue
		var material := mesh.get_active_material(0) as ShaderMaterial
		if material == null:
			continue
		var shader := _cover_shader(material.shader, mist)
		if shader != null:
			shader.get_rid()


func make_pipeline_sample(meshes: Array[MeshInstance3D], mist: Node3D) -> Node3D:
	var group := Node3D.new()
	group.name = "RangedBodyCoverPipelineSample"
	for mesh in meshes:
		if not is_instance_valid(mesh) or not mesh.is_visible_in_tree() or mesh.name not in BODY_MESHES:
			continue
		var geometry := mesh.mesh as ArrayMesh
		var skeleton := mesh.get_node_or_null(mesh.skeleton) as Skeleton3D
		if geometry == null:
			continue
		var source := mesh.get_active_material(0)
		var material: ShaderMaterial
		if source is StandardMaterial3D:
			material = _standard_mask(source)
		elif source is ShaderMaterial:
			var original := _original_shaders.get(source, source.shader) as Shader
			var shader := _cover_shader(original, mist)
			if shader != null:
				material = source.duplicate() as ShaderMaterial
				material.shader = shader
		if material == null:
			continue
		var key := "%d/%d/%d" % [material.shader.get_instance_id(),
			geometry.surface_get_format(0), mesh.cast_shadow]
		if _prepared_surfaces.has(key):
			continue
		_prepared_surfaces[key] = true
		var invisible := material.duplicate() as ShaderMaterial
		var axes := PackedVector4Array()
		axes.resize(12)
		invisible.set_shader_parameter(&"body_cover_axes", axes)
		invisible.set_shader_parameter(&"body_cover_count", 1)
		var sample := MeshInstance3D.new()
		sample.mesh = mesh.mesh
		if skeleton != null and mesh.skin != null:
			sample.skin = mesh.skin
			sample.skeleton = skeleton.get_path()
		sample.layers = mesh.layers
		sample.cast_shadow = mesh.cast_shadow
		sample.material_override = invisible
		group.add_child(sample)
	if group.get_child_count() == 0:
		group.free()
		return null
	return group


func _adapt_player_shader(material: ShaderMaterial, mist: Node3D) -> ShaderMaterial:
	# Compose with the existing mist variant so its binder can keep updating this material.
	var original := material.shader
	var previous := _original_shaders.get(material) as Shader
	if previous != null and _base_shader(original) == _variants.get(_base_shader(previous)):
		return material
	var shader := _cover_shader(original, mist)
	if shader == null:
		return null
	_original_shaders[material] = original
	material.shader = shader
	return material


func _cover_shader(original: Shader, mist: Node3D) -> Shader:
	var base := _base_shader(original)
	const FRAGMENT := "\nvoid fragment(){"
	if base == null or not base.code.contains("#define GAF_PLAYER_CUTOUT") or not base.code.contains(FRAGMENT):
		return null
	if not _variants.has(base):
		var variant := Shader.new()
		variant.code = base.code.replace(FRAGMENT,
			"\n#include \"%s\"%s\n\tlab_clip_body_cover(actor_world);" % [COVER_INCLUDE, FRAGMENT])
		_variants[base] = variant
	var cover := _variants[base] as Shader
	return mist.material_variant(cover) if original != base and mist != null else cover


func _base_shader(shader: Shader) -> Shader:
	return shader.get_meta(&"gaf_mist_base", shader) if shader != null else null


func _standard_mask(source: StandardMaterial3D) -> ShaderMaterial:
	if _standard_materials.has(source):
		return _standard_materials[source]
	if source.transparency != BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR \
			or source.cull_mode != BaseMaterial3D.CULL_DISABLED or source.albedo_texture == null:
		return null
	var material := ShaderMaterial.new()
	material.shader = STANDARD_SHADER
	if source.texture_repeat:
		if _repeat_shader == null:
			_repeat_shader = Shader.new()
			_repeat_shader.code = STANDARD_SHADER.code.replace("repeat_disable", "repeat_enable")
		material.shader = _repeat_shader
	material.render_priority = source.render_priority
	var values := {
		&"albedo_map": source.albedo_texture, &"albedo_tint": source.albedo_color,
		&"metallic_map": source.metallic_texture, &"metal_channel": _channel(source.metallic_texture_channel),
		&"roughness_map": source.roughness_texture, &"rough_channel": _channel(source.roughness_texture_channel),
		&"source_pbr": Vector3(source.metallic, source.roughness, source.metallic_specular),
		&"cutout": source.alpha_scissor_threshold, &"emission_map": source.emission_texture,
		&"emission_tint": source.emission,
		&"emission_gain": source.emission_energy_multiplier if source.emission_enabled else 0.0,
		&"emission_add": source.emission_operator == BaseMaterial3D.EMISSION_OP_ADD,
	}
	for parameter: StringName in values:
		if values[parameter] != null:
			material.set_shader_parameter(parameter, values[parameter])
	_standard_materials[source] = material
	return material


func _channel(value: int) -> Vector4:
	if value == BaseMaterial3D.TEXTURE_CHANNEL_GRAYSCALE:
		return Vector4(1.0 / 3.0, 1.0 / 3.0, 1.0 / 3.0, 0.0)
	var channel := Vector4.ZERO
	channel[value] = 1.0
	return channel

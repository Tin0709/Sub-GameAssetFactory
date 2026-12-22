## Map-local bindings for MechanicLab outfits. Keep the GLB materials and
## the arena untouched, including when Jade swaps hair meshes on the fly.
extends RefCounted

const Profiles := preload("res://scripts/world_map_survivor_material.gd")

var _cache := {}
var _current := -1
var _rows: Array = []
var _last := Vector3(-1., -1., -1.)
var _last_axis := Vector3.ZERO
var _wrap := 0.
var _lamp_wrap := 0.
var _last_pool := Vector3.ZERO
var _floor_y := INF
var _native: Dictionary[ShaderMaterial, Variant] = {}


func select(lab: Node, enabled: bool) -> void:
	var id: int = lab._selected_skin if enabled else -1
	if id == _current:
		return
	for row in _rows:
		if row[0].get_surface_override_material(row[1]) == row[3]:
			row[0].set_surface_override_material(row[1], row[2])
	for mat in _native:
		mat.set_shader_parameter("kai_ground_bounce", _native[mat])
	_native.clear()
	_rows = []
	_current = id
	_last = Vector3(-1., -1., -1.)
	if id < 0 or not lab.look:
		return
	_floor_y = INF
	if id == 0:
		# The original body and facial plates already use WorldMap PBR.
		# Keep its verified response. Return only the missing ground light.
		for mesh: MeshInstance3D in lab._md2_skin_visibility:
			if mesh.name not in [&"SabrePrototypeBody", &"SabrePrototypeFace"]:
				continue
			var mat := mesh.get_active_material(0) as ShaderMaterial
			if mat and mat.get_shader_parameter("recovered_self_light") == true and mat not in _native:
				_native[mat] = mat.get_shader_parameter("kai_ground_bounce")
		return
	if not lab._custom_skins.has(id):
		return
	var character: String = lab.CUSTOM_SKINS[id]
	if not _cache.has(id):
		_cache[id] = _adapt(lab.look.player_material, lab._custom_skins[id].meshes, character)
	_rows = _cache[id]
	_lamp_wrap = Profiles.LAMP_WRAP.get(character, 0.)
	_wrap = Profiles.SKY_WRAP.get(character, 0.)
	for row in _rows:
		row[0].set_surface_override_material(row[1], row[3])


func _adapt(builder: RefCounted, meshes: Array, character: String) -> Array:
	var response: Texture2D
	var rows := []
	for mesh: MeshInstance3D in meshes:
		for i in mesh.mesh.get_surface_count():
			var src := mesh.get_active_material(i) as BaseMaterial3D
			if not src:
				continue
			var mat: ShaderMaterial = builder.create(mesh, src, src.albedo_color, true)
			if not mat:
				continue
			if src.roughness_texture:
				if not response:
					response = Profiles.build(character, src.roughness_texture)
				if not response:
					return []
				mat.set_shader_parameter("rough_map", response)
				mat.set_shader_parameter("survivor_response", true)
				mat.set_shader_parameter("skin_wrap_enabled", true)
			elif src.resource_name != "JadeMouth":
				continue
			mat.shader = builder.variant(src.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR,
					true, false, src.cull_mode == BaseMaterial3D.CULL_BACK, src.texture_repeat, true, true)
			mat.set_shader_parameter("player_sun_specular_normalization", 1.)
			rows.append([mesh, i, mesh.get_surface_override_material(i), mat])
	return rows if response else []


func apply(axis: Vector3, irradiance: Vector3, pool: Vector3, feet: float) -> void:
	if _rows.is_empty() and _native.is_empty():
		return
	var sky_changed := irradiance != _last or axis != _last_axis
	var lamp_changed := pool != _last_pool or (pool != Vector3.ZERO and feet != _floor_y)
	if not sky_changed and not lamp_changed:
		return
	_last = irradiance
	_last_axis = axis
	_last_pool = pool
	_floor_y = feet
	if not _native.is_empty():
		var ground := pool * 1.85 + irradiance * .48
		for mat in _native:
			mat.set_shader_parameter("kai_ground_bounce", Vector4(ground.x, ground.y, ground.z, feet))
		return
	var face := Vector4(axis.x, axis.y, axis.z, irradiance.y * .56 * _wrap)
	for row in _rows:
		var mat: ShaderMaterial = row[3]
		if sky_changed:
			mat.set_shader_parameter("actor_shade_return", irradiance)
			mat.set_shader_parameter("survivor_face_sky", face)
			mat.set_shader_parameter("survivor_hair_sky", irradiance * .64)
		if lamp_changed:
			mat.set_shader_parameter("portable_night_return", pool * .67)
			mat.set_shader_parameter("survivor_lamp_return", pool * (.69 * _lamp_wrap))
			mat.set_shader_parameter("player_probe_base", feet)

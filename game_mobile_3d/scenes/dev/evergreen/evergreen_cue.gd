## Evergreen's orthographic camera can look through several streamed leaf
## sectors at once. Collect conservative heights off-thread, then let the
## depth/stencil pair from Forest choose individual pixels.
extends "res://scripts/world_map_canopy_player_cue.gd"

const Forest := preload("res://assets/graphics/biomes/forest_reference.tres")
const CELL := 4
const GRID := 8

var corners: Dictionary[Vector2, bool] = {}
var marker: ShaderMaterial
var _marked: Array[MeshInstance3D] = []
var _skins := {}
var _plain := StandardMaterial3D.new()
var _hour := -INF
var _balanced := false


static func heights(solid: Array, lookup: Dictionary) -> PackedFloat32Array:
	var result := PackedFloat32Array()
	if solid.is_empty() or lookup.is_empty():
		return result
	var uv: PackedVector2Array = solid[Mesh.ARRAY_TEX_UV]
	var vertices: PackedVector3Array = solid[Mesh.ARRAY_VERTEX]
	result.resize(GRID * GRID)
	result.fill(-INF)
	var leaves := PackedInt32Array()
	for i in range(0, uv.size(), 4):
		if lookup.has(uv[i]):
			var p := (vertices[i] + vertices[i + 2]) * .5
			var cell := clampi(floori(p.x / CELL), 0, GRID - 1) + GRID * clampi(floori(p.z / CELL), 0, GRID - 1)
			result[cell] = maxf(result[cell], p.y + .5)
			leaves.append(i)
			leaves.append(cell)
	# Opaque leaf quads have no water depth. Use its five bits in the
	# runtime copy to carry a soft crown gradient; keep the face bits.
	if not leaves.is_empty() and solid[Mesh.ARRAY_CUSTOM0] != null:
		var data: PackedByteArray = solid[Mesh.ARRAY_CUSTOM0]
		for index in range(0, leaves.size(), 2):
			var first := leaves[index]
			var ceiling := result[leaves[index + 1]]
			for v in range(first, first + 4):
				var depth := clampi(roundi((ceiling - vertices[v].y) * 2.), 0, 14)
				data[v * 4 + 3] = (data[v * 4 + 3] & 7) | ((31 - depth) << 3)
		solid[Mesh.ARRAY_CUSTOM0] = data
	return result


func setup(shader: Shader, atlas: Texture2D, foliage: Texture2D) -> void:
	if not supported() or RenderingServer.get_rendering_device() == null or corners.is_empty():
		return
	tree_stencil_enabled = true
	marker = ShaderMaterial.new()
	var mask := Shader.new()
	mask.code = "#define CANOPY_MASK\n" + shader.code
	marker.shader = mask
	marker.render_priority = 16
	marker.set_shader_parameter("atlas", atlas)
	marker.set_shader_parameter("foliage_types", foliage)
	opacity_weight = 1.
	clarity_weight = 1.
	shape_weight = 1.


func _add_skin(lab: Node, id: int) -> bool:
	var puppet: Node = lab.player.render_presenter if id == 0 else null
	var sources: Array[MeshInstance3D] = []
	var rows: Array[Array] = []
	if id != 0 and not lab._custom_skins.has(id):
		return false
	var pieces: Array = puppet.meshes if puppet else lab._custom_skins[id].meshes
	for mesh: MeshInstance3D in pieces:
		var key := String(mesh.name).to_lower()
		if not mesh.mesh or "weapon" in key or "sword" in key or "lantern" in key or key.ends_with("sabre"):
			continue
		sources.append(mesh)
		for i in mesh.mesh.get_surface_count():
			var mat := mesh.get_active_material(i) as BaseMaterial3D
			if not mat:
				mat = mesh.mesh.surface_get_material(i) as BaseMaterial3D
			rows.append([mesh, i, null, mat if mat else _plain])
	if rows.is_empty():
		return false
	_build(rows, sources, puppet)
	_skins[id] = true
	return true


func _sectors(live: Dictionary, start: Vector3, camera: Camera3D) -> Array[MeshInstance3D]:
	var result: Array[MeshInstance3D] = []
	var axis := camera.global_basis.z
	# The orthographic skyline can extend past the camera origin.
	var distance := (camera.global_position - start).dot(axis) - minf(0., camera.near)
	for step in range(0, ceili(distance), 3):
		var p := start + axis * step
		var xz := Vector2(p.x, p.z)
		var lo := Vector2i(((xz - Vector2(3, 3)) / CELL).floor())
		var hi := Vector2i(((xz + Vector2(3, 3)) / CELL).floor())
		for x in range(lo.x, hi.x + 1):
			for z in range(lo.y, hi.y + 1):
				var tile := Vector2i(x, z)
				var local := Vector2i(posmod(x, GRID), posmod(z, GRID))
				var chunk: MeshInstance3D = live.get((tile - local) / GRID)
				if not chunk or chunk in result:
					continue
				var grid: PackedFloat32Array = chunk.get_meta(&"canopy")
				if not grid.is_empty() and grid[local.x + GRID * local.y] >= p.y - 2.5:
					result.append(chunk)
	return result


func update_view(lab: Node, live: Dictionary, playing: bool) -> bool:
	if not marker:
		return false
	var camera: Camera3D = lab.camera
	var center: Vector3 = lab.player.global_position + Vector3.UP
	var selected: Array[MeshInstance3D] = []
	if playing and camera.is_current() and camera.projection == Camera3D.PROJECTION_ORTHOGONAL:
		selected = _sectors(live, center, camera)
	if not selected.is_empty() and not _skins.has(lab._selected_skin) and not _add_skin(lab, lab._selected_skin):
		selected.clear()
	for chunk in _marked:
		if is_instance_valid(chunk) and chunk not in selected:
			chunk.material_overlay = null
	for chunk in selected:
		if chunk not in _marked:
			chunk.material_overlay = marker
	_marked = selected
	var enabled := not selected.is_empty()
	if enabled != (weight > 0.):
		weight = float(enabled)
		for mesh in meshes:
			mesh.visible = enabled
	if not enabled:
		return false
	marker.set_shader_parameter("player_focus", lab.player.global_position)
	for source in _morph_proxies:
		if source.is_visible_in_tree():
			var proxy := _morph_proxies[source]
			if source.mesh != proxy.mesh:
				proxy.mesh = source.mesh
			for i in source.get_blend_shape_count():
				proxy.set_blend_shape_value(i, source.get_blend_shape_value(i))
	var hour: float = lab.showcase.hour
	var view_y := camera.global_basis.y.dot(center - camera.global_position)
	var balanced: bool = lab._night_balance and lab.climate != null
	if is_equal_approx(hour, _hour) and balanced == _balanced:
		if absf(night_relief.y - view_y) > .002:
			night_relief.y = view_y
			for mat in _cue_materials:
				mat.set_shader_parameter("night_relief", night_relief)
		return true
	_hour = hour
	var day := smoothstep(5., 8., hour) * (1. - smoothstep(16.5, 20., hour))
	night_relief = Vector2(1. - day, view_y)
	day_tone_weight = day
	cue_tint = Forest.canopy_tint(hour, 1.)
	# Apply the streaming lab's exposure correction only to covered samples.
	# Keep Forest's time response and the visible player's skin untouched.
	_balanced = balanced
	if balanced:
		cue_tint *= lab.climate.canopy_tint(hour, 1.)
	cue_response = Forest.canopy_response(hour, 1.)
	# MechanicLab daylight has lower exposure than Forest's post pass. The
	# noon torso was RGB 19/29/29 behind leaves with the unscaled material.
	cue_response.x *= lerpf(1., 13., day)
	for mat in _cue_materials:
		mat.set_shader_parameter("day_tone_weight", day)
		mat.set_shader_parameter("cue_tint", cue_tint)
		mat.set_shader_parameter("cue_response", cue_response)
		mat.set_shader_parameter("night_relief", night_relief)
	return true

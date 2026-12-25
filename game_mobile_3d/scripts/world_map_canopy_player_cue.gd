extends Node

const VisiblePass := preload("res://materials/world_map_canopy_player_visible.gdshader")
const CuePass := preload("res://materials/world_map_canopy_player_cue.gdshader")

var meshes: Array[MeshInstance3D] = []
var weight := 0.0
var tree_stencil_enabled := false
# Procedural trees can provide the same stencil receiver as the Forest grove.
var tree_receiver: Node
var opacity_weight := 0.0
var day_tone_weight := 0.0
var cue_tint := Vector3.ONE
var cue_response := Vector2.ONE
var clarity_weight := 0.0
var shape_weight := 0.0
# Night weight and the projected torso center shared by both time curves.
var night_relief := Vector2.ZERO
var _cue_materials: Array[ShaderMaterial] = []
# One visible/hidden pair per opacity test and render order, local to this player.
var _mask_pairs: Dictionary[Array, ShaderMaterial] = {}
var _attempted := false
var _alternate: Node3D
var _alternate_sources: Array[MeshInstance3D] = []
var _built_alternates: Dictionary[Node3D, bool] = {}
var _morph_proxies: Dictionary[MeshInstance3D, MeshInstance3D] = {}

func set_alternate(appearance: Node3D, sources: Array[MeshInstance3D]) -> void:
	_alternate = appearance
	_alternate_sources = sources

static func supported() -> bool:
	return RenderingServer.get_current_rendering_method() == "mobile" \
		and RenderingServer.get_current_rendering_driver_name() in ["d3d12", "vulkan"]


func available(level: Node) -> bool:
	return supported() and (is_instance_valid(tree_receiver) or (is_instance_valid(level.grove) and level.grove.source_oaks)) \
		and level.player.get("using_original_source") == true and level.player.get("primary_ready") == true

func _behind_canopy(level: Node) -> bool:
	# Broad phase only. Let stencil and depth decide the visible pixels.
	var camera: Camera3D = level.get_node("Camera3D")
	if not camera.is_current() or camera.projection != Camera3D.PROJECTION_ORTHOGONAL:
		return false
	var centre: Vector3 = level.presentation.player_position() + Vector3.UP
	var axis := camera.global_basis.z
	var end := centre + axis * ((camera.global_position - centre).dot(axis) - camera.near)
	return level.geometry.canopy_intersects_view(centre, end)


func sync(level: Node, strength: float, day_tone: float, clarity: float, opacity_scale: float, shape: float = 0., night: float = 0.) -> void:
	var target := 0.0
	var trees: Node = tree_receiver if is_instance_valid(tree_receiver) else level.grove
	var opening := 0.0
	var gain := 1.
	# Keep the tree writer bound while the cue is configured, even when its Noon weight is zero.
	var configured: bool = strength > 0.0 and available(level) and level.showcase.forest_active()
	var imported: bool = level.biome_controller != null and level.look.has_tree_canopy()
	if imported and strength > 0. and supported():
		var amount: float = level.biome_controller.tree_cue_strength()
		if amount > 0. and level.player.get("is_dead") != true and level.player.is_visible_in_tree() and _behind_canopy(level):
			target = strength * amount
			gain = level.biome_controller.tree_cue_gain()
			clarity = 1.
			shape = .75
	if configured != tree_stencil_enabled:
		tree_stencil_enabled = configured
		level.look.refresh_grove_lighting()
	if configured and not level.player.is_dead \
			and level.player.is_visible_in_tree() and (trees.visible or trees.spruce_visible()):
		var noon_distance: float = absf(level.showcase.hour - 12.0)
		var coverage := smoothstep(0.0, 0.5, noon_distance)
		target = strength * coverage
		opening = 1.0 - coverage
		# A continuously advanced clock can miss exact noon by a few ULPs.
		# Don't submit the two proxy passes for a numerically invisible cue.
		if target < 1e-12:
			target = 0.0
	# Attaching hidden proxies lets Mobile prepare their pipelines during scene setup.
	if configured or (imported and target > 0.):
		if not _attempted:
			_attempted = true
			var presenter: Node = level.player.get("render_presenter")
			if presenter != null:
				_build(level.look.actor_materials, presenter.meshes, presenter)
			else:
				var sources: Array[MeshInstance3D] = []
				for row: Array in level.look.actor_materials:
					if not sources.has(row[0]):
						sources.append(row[0])
				_build(level.look.actor_materials, sources)
		if is_instance_valid(_alternate) and not _built_alternates.has(_alternate) and _alternate.is_visible_in_tree():
			_built_alternates[_alternate] = true
			_build(level.look.actor_materials, _alternate_sources)
	if target > 0.0:
		for source in _morph_proxies:
			if source.is_visible_in_tree():
				var proxy := _morph_proxies[source]
				if source.mesh != proxy.mesh:
					proxy.mesh = source.mesh
				for index in source.get_blend_shape_count():
					var value := source.get_blend_shape_value(index)
					if value != proxy.get_blend_shape_value(index):
						proxy.set_blend_shape_value(index, value)
	if meshes.is_empty():
		target = 0.0
	if imported:
		level.look.set_tree_cue(target, target * level.biome_controller.tree_gap_fill() if target > 0. else 0.)
	# Keep time separate from strength so adjusting a paused slider cannot move the edge.
	var transition := Vector3.ZERO
	if target > 0.0 and opening > 0.0:
		var blend: float = level.showcase.canopy_cue_transition_weight()
		if blend > 0.0:
			transition = Vector3(opening, strength, blend)
	if is_instance_valid(trees):
		var reveal: float = level.showcase.trunk_reveal_weight() if configured and target > 0.0 else 0.0
		var fill: float = level.showcase.cue_leaf_fill_weight() * target if configured and target > 0. else 0.
		if target != weight or trees.player_cue_transition != transition \
				or trees.trunk_reveal != reveal or trees.cue_leaf_fill != fill:
			trees.set_player_cue_weight(target, transition, reveal, fill)
	var tone := day_tone if target > 0.0 else 0.0
	var clarity_target := clarity if target > 0.0 else 0.0
	var shape_target := shape if target > 0.0 else 0.0
	# View-space height follows the rendered pose through jumps and camera easing.
	# A shared center keeps separate accessory meshes on the same gradient.
	var relief := Vector2.ZERO
	if target > 0. and (night > 0. or shape_target > 0.):
		var camera: Camera3D = level.get_node("Camera3D")
		var center: Vector3 = level.presentation.player_position() + Vector3.UP
		relief = Vector2(night, camera.global_basis.y.dot(center - camera.global_position))
		if absf(relief.y - night_relief.y) < .002:
			relief.y = night_relief.y
	if relief != night_relief:
		night_relief = relief
		for material in _cue_materials:
			material.set_shader_parameter("night_relief", relief)
	var response: Vector2 = level.showcase.canopy_cue_response() if target > 0. else Vector2.ONE
	if response != cue_response:
		cue_response = response
		for material in _cue_materials:
			material.set_shader_parameter("cue_response", response)
	var opacity := target * opacity_scale
	var tint: Vector3 = level.showcase.canopy_cue_tint() * gain if target > 0.0 else Vector3.ONE
	if target == weight and tone == day_tone_weight and clarity_target == clarity_weight \
			and opacity == opacity_weight and shape_target == shape_weight and tint == cue_tint:
		return
	if tint != cue_tint:
		cue_tint = tint
		for material in _cue_materials:
			material.set_shader_parameter("cue_tint", tint)
	if target != weight:
		weight = target
		for proxy in meshes:
			proxy.visible = target > 0.0
	if opacity != opacity_weight:
		opacity_weight = opacity
		for material in _cue_materials:
			material.set_shader_parameter("cue_weight", opacity)
	if shape_target != shape_weight:
		shape_weight = shape_target
		for material in _cue_materials:
			material.set_shader_parameter("shape_weight", shape_weight)
	if tone != day_tone_weight or clarity_target != clarity_weight:
		day_tone_weight = tone
		clarity_weight = clarity_target
		for material in _cue_materials:
			material.set_shader_parameter("day_tone_weight", tone)
			material.set_shader_parameter("clarity_weight", clarity_target)

func _build(surfaces: Array[Array], sources: Array[MeshInstance3D], presenter: Node = null) -> void:
	var copies: Dictionary[MeshInstance3D, MeshInstance3D] = {}
	var counts: Dictionary[MeshInstance3D, int] = {}
	for row: Array in surfaces:
		counts[row[0]] = counts.get(row[0], 0) + 1
	for row: Array in surfaces:
		var source: MeshInstance3D = row[0]
		if counts[source] != source.mesh.get_surface_count() or not sources.has(source):
			continue
		var proxy: MeshInstance3D = copies.get(source)
		if proxy == null:
			proxy = MeshInstance3D.new()
			proxy.name = "CanopyCue"
			proxy.mesh = source.mesh
			proxy.skin = source.skin
			proxy.layers = source.layers
			proxy.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
			proxy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			proxy.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
			proxy.visible = weight > 0.0
			source.add_child(proxy)
			var skeleton := source.get_node_or_null(source.skeleton)
			if skeleton is Skeleton3D:
				proxy.skeleton = proxy.get_path_to(skeleton)
			if presenter != null:
				presenter.add_mesh_follower(source, proxy)
			elif source.get_blend_shape_count() > 0 or source.name == &"JadeHair":
				# The alternate mesh already follows the live presentation skeleton.
				_morph_proxies[source] = proxy
			copies[source] = proxy
			meshes.append(proxy)
		var opacity: BaseMaterial3D = row[3]
		# Imported leaf blocks mark depth before the fading roof. Resolve
		# them before its backing (-1) and front wall (0). Grove coverage
		# needs the late pair so its own stencil is available first.
		var priority := 20 if tree_stencil_enabled else -3
		var cutout := opacity.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR and opacity.albedo_texture != null
		var key := [priority, opacity.albedo_texture if cutout else null, opacity.alpha_scissor_threshold if cutout else 0.]
		if _mask_pairs.has(key):
			proxy.set_surface_override_material(row[1], _mask_pairs[key])
			continue
		var mask := _make_material(VisiblePass, priority, opacity)
		var cue := _make_material(CuePass, priority + 1, opacity)
		cue.set_shader_parameter("cue_weight", opacity_weight)
		cue.set_shader_parameter("day_tone_weight", day_tone_weight)
		cue.set_shader_parameter("cue_tint", cue_tint)
		cue.set_shader_parameter("cue_response", cue_response)
		cue.set_shader_parameter("clarity_weight", clarity_weight)
		cue.set_shader_parameter("shape_weight", shape_weight)
		cue.set_shader_parameter("night_relief", night_relief)
		mask.next_pass = cue
		_mask_pairs[key] = mask
		proxy.set_surface_override_material(row[1], mask)
		_cue_materials.append(cue)

func _make_material(shader: Shader, priority: int, opacity: BaseMaterial3D) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = shader
	material.render_priority = priority
	if opacity.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR and opacity.albedo_texture != null:
		material.set_shader_parameter("opacity_texture", opacity.albedo_texture)
		material.set_shader_parameter("cutoff", opacity.alpha_scissor_threshold)
	return material

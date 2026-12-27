extends "res://scenes/dev/actions_stuff_research/overworld_fidelity_v001/world_map_plants.gd"

const SLAM_COVER_PARAMETERS := [
	&"clip_count", &"clip_planes", &"support_plane_count", &"neighbor_count", &"wave_to_support",
	&"support_caps", &"cylinder_count", &"blocker_count", &"blocker_axes",
]
const SLASH_GRASS_MOTION := [
	&"wind_time", &"wind_intensity", &"interaction_alpha", &"interaction_strength", &"lab_grass_slam_rim",
	&"lab_grass_blast",
]

const MAX_SLAM_COVER_BOXES := 3
var _blast := Vector4.ZERO

var _ground_bounds: AABB
var _support_bounds: Array[AABB] = []
var _cap_batches: Array[MultiMeshInstance3D] = []
var _slam_rim := Vector2.ZERO
var _slam_normal := Vector3.UP
var _slam_radius := 0.0
var _slam_radius_range := Vector2.ONE
var _slam_neon := false
var _slam_ring: MeshInstance3D
var _slam_over_grass := false
var _slam_shader: Shader
var _slam_depth_shader: Shader
var _slam_overlay: ShaderMaterial
var _slam_source: ShaderMaterial
var _slash_grass_batches: Dictionary[MultiMeshInstance3D, AABB] = {}
var _slash_stencil_shaders: Dictionary[Shader, Shader] = {}
var _slash_markers: Dictionary[ShaderMaterial, ShaderMaterial] = {}
var _active_slash_markers: Array[MultiMeshInstance3D] = []
var _slash_ribbon: MeshInstance3D
var _slash_ribbon_source: ShaderMaterial
var _slash_ribbon_shader: Shader
var _slash_ribbon_depth_shader: Shader
var _slash_ribbon_overlay: ShaderMaterial
var _slash_ribbon_uniforms: Array[StringName] = []


func setup_lab(lab: Node3D, ground: CollisionShape3D) -> bool:
	if not ground.shape is BoxShape3D or not OS.has_feature("editor"):
		return false
	bundle = READER.new()
	var path := READER.default_path()
	var research := OS.get_environment("MD2_RESEARCH_ROOT")
	if not research.is_empty():
		path = research.path_join("godot_lab/overworld_fidelity_v001/bundle.private.json")
	if bundle.read(path).is_empty():
		return false
	for name: String in MEDIUM + [GRASSES[0], GRASSES[1]]:
		if not bundle.meshes.has(name):
			return false
	world = lab
	player = lab.get_node("Actors/Player") as CharacterBody3D
	process_physics_priority = 4
	process_priority = 1
	forest_cover_species = ForestCover.load_into(bundle)
	for material: ShaderMaterial in bundle.materials:
		_native_wind_intensities[material.get_instance_id()] = float(material.get_shader_parameter("wind_intensity"))
	grass_splay = GRASS_SPLAY.new()
	grass_splay.setup(bundle)
	grass_wind = GRASS_WIND.new()
	grass_wind.setup(bundle)
	grass_light = GRASS_LIGHT.new()
	grass_light.setup(world, bundle)
	_ground_bounds = _surface_bounds(ground)
	_support_bounds.append(_ground_bounds)
	interaction = Spring.new(maxf(_ground_bounds.size.x, _ground_bounds.size.z) + 4.0, true)
	interaction.reuse_previous_upload = true
	interaction.surface_height_provider = _surface_height
	_cluster.seed = 8291
	_cluster.frequency = 0.075
	_cluster.fractal_octaves = 2
	_build_native_patches()
	_plant_surface(ground, true)
	_prepare_materials()
	var foliage_shader := Shader.new()
	foliage_shader.code = READER.PlantShader.code.replace("shader_type spatial;",
		"shader_type spatial;\n#define GAF_LAB_GRASS_SLAM")
	for material: ShaderMaterial in materials:
		material.shader = foliage_shader
		material.set_shader_parameter("ground_mask_enabled", false)
	_refresh_grass_lighting()
	_flush_cell_batches()
	_refresh_grass_wind()
	# Match the stencil support of the lab's Mobile and Forward+ renderers.
	if RenderingServer.get_current_rendering_method() != "gl_compatibility":
		_register_slash_grass(0)
		_slash_ribbon = player.effects.ribbon
		_slam_ring = lab.get_node_or_null("CombatEffects/ToolGroundSlam")
	if player.has_signal(&"presentation_reset"):
		player.connect(&"presentation_reset", reset)
	return true


func set_grass_visible(value: bool) -> void:
	if visible == value:
		return
	visible = value
	set_process(value)
	set_physics_process(value)
	if value:
		reset()
	else:
		_clear_blast()
		clear_shockwave()
		_clear_slash_overlay()


func start_blast(point: Vector3, source: ShaderMaterial = null) -> void:
	# Copy at contact only. Stencil markers created later duplicate these uniforms.
	var targets := materials + _slash_markers.values()
	for key: StringName in SLAM_COVER_PARAMETERS:
		var value: Variant = source.get_shader_parameter(key) if source != null else null
		if value == null:
			if key != &"clip_count" and key != &"blocker_count":
				continue
			value = 0
		var parameter := StringName("blast_" + String(key))
		for target: ShaderMaterial in targets:
			target.set_shader_parameter(parameter, value)
	_blast = Vector4(point.x, point.y, point.z, 0.001)

func _advance_blast(delta: float) -> void:
	if _blast.w == 0.0:
		return
	_blast.w += delta
	if _blast.w >= 1.6:
		_blast = Vector4.ZERO
	_publish_blast()

func _clear_blast() -> void:
	if _blast.w > 0.0:
		_blast = Vector4.ZERO
		_publish_blast()

func _publish_blast() -> void:
	for material: ShaderMaterial in materials:
		material.set_shader_parameter(&"lab_grass_blast", _blast)

func reset() -> void:
	_clear_blast()
	clear_shockwave()
	_clear_slash_overlay()
	super.reset()


func _process(delta: float) -> void:
	super._process(delta)
	_advance_blast(delta)
	var camera := get_viewport().get_camera_3d()
	if camera == null or camera.projection != Camera3D.PROJECTION_ORTHOGONAL or _slash_ribbon == null:
		_clear_slash_overlay()
		return
	var ribbon_material: ShaderMaterial
	if _slash_ribbon.is_visible_in_tree() and _slash_ribbon.mesh != null and _slash_ribbon.mesh.get_surface_count() > 0:
		ribbon_material = _slash_ribbon.material_override as ShaderMaterial
	var slash := ribbon_material != null and ribbon_material.shader != null
	var slam := _slam_over_grass and _slam_ring.is_visible_in_tree()
	if not slash and not slam:
		_clear_slash_overlay()
		return

	# A finishing trail and the first impact can share a frame. Mark each
	# clump only once and keep the leaf mask identical for both effects.
	var view := camera.get_camera_transform().affine_inverse()
	var region: AABB
	if slash:
		region = view * _slash_ribbon.global_transform * _slash_ribbon.get_aabb()
	if slam:
		var wave := view * _slam_ring.global_transform * _slam_ring.get_aabb()
		region = region.merge(wave) if slash else wave
	region = region.grow(0.05)
	var window := Vector4(region.position.x, region.position.y, region.end.x, region.end.y)
	var synced: Array[ShaderMaterial] = []
	var upcoming: Array[MultiMeshInstance3D] = []
	for batch: MultiMeshInstance3D in _slash_grass_batches:
		var bounds := view * _slash_grass_batches[batch]
		# Skip clumps outside the projected effects or behind both.
		if (bounds.end.z < region.position.z or bounds.position.x > window.z
				or bounds.end.x < window.x or bounds.position.y > window.w or bounds.end.y < window.y):
			continue
		var source := batch.multimesh.mesh.surface_get_material(0) as ShaderMaterial
		var marker := _slash_marker_for(source)
		if marker not in synced:
			_sync_effect_uniforms(source, marker, SLASH_GRASS_MOTION)
			marker.set_shader_parameter(&"lab_grass_stencil_window", window)
			synced.append(marker)
		if batch.material_overlay != marker:
			batch.material_overlay = marker
		upcoming.append(batch)

	for batch in _active_slash_markers:
		if batch not in upcoming:
			batch.material_overlay = null
	_active_slash_markers = upcoming
	if upcoming.is_empty():
		_clear_slash_overlay()
		return
	if slam:
		_show_slam_overlay()
	else:
		_hide_slam_overlay()
	if not slash:
		_hide_ribbon_overlay()
		return
	_prepare_slash_ribbon(ribbon_material)
	_sync_effect_uniforms(ribbon_material, _slash_ribbon_overlay, _slash_ribbon_uniforms)
	if _slash_ribbon.material_overlay != _slash_ribbon_overlay:
		_slash_ribbon.material_overlay = _slash_ribbon_overlay
		ribbon_material.shader = _slash_ribbon_depth_shader


func _prepare_slash_ribbon(source: ShaderMaterial) -> void:
	if _slash_ribbon_source == source:
		return
	_slash_ribbon_source = source
	_slash_ribbon_shader = source.shader
	_slash_ribbon_depth_shader = _grass_shader_variant(_slash_ribbon_shader, "GAF_LAB_SLASH_DEPTH")
	_slash_ribbon_overlay = source.duplicate() as ShaderMaterial
	_slash_ribbon_overlay.shader = _grass_shader_variant(_slash_ribbon_shader, "GAF_LAB_SLASH_BEHIND_GRASS")
	_slash_ribbon_overlay.render_priority = source.render_priority + 1
	_slash_ribbon_overlay.set_shader_parameter(&"lab_slash_floor_height", _ground_bounds.end.y)
	_slash_ribbon_uniforms.clear()
	for uniform in source.shader.get_shader_uniform_list():
		_slash_ribbon_uniforms.append(StringName(uniform.name))


func make_slash_pipeline_sample() -> Node3D:
	if _slash_ribbon == null or not visible:
		return null
	var source := _slash_ribbon.material_override as ShaderMaterial
	if source == null:
		return null
	var ribbon_sample: MeshInstance3D = player.effects.make_ribbon_pipeline_sample()
	_prepare_slash_ribbon(source)
	var material := ribbon_sample.material_override as ShaderMaterial
	material.shader = _slash_ribbon_depth_shader
	var overlay := _slash_ribbon_overlay.duplicate() as ShaderMaterial
	overlay.set_shader_parameter(&"opacity_scale", 0.0)
	ribbon_sample.material_overlay = overlay
	ribbon_sample.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var sample := Node3D.new()
	sample.name = "GrassSlashPipelineSample"
	sample.add_child(ribbon_sample)
	# Warm both passes without drawing a visible impact in the arena.
	if _slam_ring != null:
		_prepare_slam_overlay()
		var ring := MeshInstance3D.new()
		ring.mesh = _slam_ring.mesh
		var depth := _slam_overlay.duplicate() as ShaderMaterial
		depth.shader = _slam_depth_shader
		depth.set_shader_parameter(&"opacity_scale", 0.0)
		ring.material_override = depth
		var light := _slam_overlay.duplicate() as ShaderMaterial
		light.set_shader_parameter(&"opacity_scale", 0.0)
		ring.material_overlay = light
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sample.add_child(ring)
	var prepared: Array[Shader] = []
	for batch: MultiMeshInstance3D in _slash_grass_batches:
		var source_material := batch.multimesh.mesh.surface_get_material(0) as ShaderMaterial
		var marker := _slash_marker_for(source_material)
		if marker.shader in prepared:
			continue
		prepared.append(marker.shader)
		var multimesh := MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.use_custom_data = true
		multimesh.mesh = batch.multimesh.mesh
		multimesh.instance_count = 1
		multimesh.set_instance_transform(0, Transform3D.IDENTITY)
		var patch := MultiMeshInstance3D.new()
		patch.multimesh = multimesh
		var marker_sample := marker.duplicate() as ShaderMaterial
		# This draw compiles the pipeline with an empty stencil window.
		marker_sample.set_shader_parameter(&"lab_grass_stencil_window", Vector4(1.0, 1.0, -1.0, -1.0))
		patch.material_override = marker_sample
		patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sample.add_child(patch)
	return sample


func _register_slash_grass(first: int) -> void:
	for index in range(first, get_child_count()):
		var batch := get_child(index) as MultiMeshInstance3D
		_slash_grass_batches[batch] = batch.get_aabb().grow(batch.extra_cull_margin)


func _slash_marker_for(source: ShaderMaterial) -> ShaderMaterial:
	var material := _slash_markers.get(source) as ShaderMaterial
	if material == null or material.get_meta(&"authored_shader") != source.shader:
		var shader := _slash_stencil_shaders.get(source.shader) as Shader
		if shader == null:
			shader = _grass_shader_variant(source.shader, "GAF_LAB_GRASS_STENCIL")
			_slash_stencil_shaders[source.shader] = shader
		material = source.duplicate() as ShaderMaterial
		material.shader = shader
		material.render_priority = -2
		material.set_meta(&"authored_shader", source.shader)
		_slash_markers[source] = material
	return material


static func _grass_shader_variant(source: Shader, define: String) -> Shader:
	var shader := Shader.new()
	shader.code = source.code.replace("shader_type spatial;", "shader_type spatial;\n#define " + define)
	return shader


static func _sync_effect_uniforms(source: ShaderMaterial, target: ShaderMaterial, uniforms: Array) -> void:
	for parameter: StringName in uniforms:
		var value: Variant = source.get_shader_parameter(parameter)
		if value != null:
			target.set_shader_parameter(parameter, value)


func _clear_slash_overlay() -> void:
	for batch in _active_slash_markers:
		batch.material_overlay = null
	_active_slash_markers.clear()
	_hide_slam_overlay()
	_hide_ribbon_overlay()


func _hide_ribbon_overlay() -> void:
	if _slash_ribbon != null and _slash_ribbon.material_overlay != null:
		_slash_ribbon.material_overlay = null
	if _slash_ribbon_source != null and _slash_ribbon_source.shader == _slash_ribbon_depth_shader:
		_slash_ribbon_source.shader = _slash_ribbon_shader


func _prepare_slam_overlay() -> void:
	if _slam_overlay != null:
		return
	var source := _slam_ring.material_override as ShaderMaterial
	_slam_shader = source.shader
	_slam_depth_shader = _grass_shader_variant(_slam_shader, "GAF_LAB_SLAM_DEPTH")
	_slam_overlay = source.duplicate() as ShaderMaterial
	_slam_overlay.shader = _grass_shader_variant(_slam_shader, "GAF_LAB_SLAM_ON_GRASS")
	_slam_overlay.render_priority = source.render_priority + 1


func _show_slam_overlay() -> void:
	if _slam_ring.material_overlay != _slam_overlay:
		_slam_source.shader = _slam_depth_shader
		_slam_ring.material_overlay = _slam_overlay
	_slam_overlay.set_shader_parameter(&"progress", _slam_source.get_shader_parameter(&"progress"))
	_slam_overlay.set_shader_parameter(&"opacity_scale", _slam_source.get_shader_parameter(&"opacity_scale"))


func _hide_slam_overlay() -> void:
	if _slam_source != null and _slam_depth_shader != null and _slam_source.shader == _slam_depth_shader:
		_slam_source.shader = _slam_shader
		_slam_ring.material_overlay = null


func has_bound_shockwave() -> bool:
	return _slam_source != null


# A foreground leaf can be closer than a wall between the wave and camera.
# The Lab's three axis-aligned fixtures are also the grass support boxes.
# Fall back to normal depth testing for unknown layouts.
func _bind_slam_cover(wave: Transform3D, open_floor: bool) -> bool:
	_prepare_slam_overlay()
	if open_floor:
		_slam_overlay.set_shader_parameter(&"lab_slam_box_count", 0)
		return true
	var count := _support_bounds.size() - 1
	if count < 1 or count > MAX_SLAM_COVER_BOXES or count != world.get_node("ArenaFixtures").get_child_count():
		return false
	var boxes := PackedVector3Array()
	for i in range(1, _support_bounds.size()):
		var bounds := _support_bounds[i]
		if bounds.end.y > wave.origin.y:
			boxes.append(bounds.get_center())
			boxes.append(bounds.size * 0.5)
	_slam_overlay.set_shader_parameter(&"lab_slam_box_count", boxes.size() / 2)
	if not boxes.is_empty():
		boxes.resize(MAX_SLAM_COVER_BOXES * 2)
		_slam_overlay.set_shader_parameter(&"lab_slam_boxes", boxes)
	return true


func bind_shockwave(wave: Transform3D, source: ShaderMaterial, radius: float, lift: float, open_floor: bool) -> void:
	_hide_slam_overlay()
	_slam_source = source
	_slam_over_grass = _slam_ring != null and _bind_slam_cover(wave, open_floor)
	if _slam_over_grass:
		_sync_effect_uniforms(source, _slam_overlay, SLAM_COVER_PARAMETERS)
		_sync_effect_uniforms(source, _slam_overlay, [&"tint", &"neon", &"aerial",
				&"original_aerial_radius_range", &"stone_receiver", &"neon_palette"])
	_slam_normal = wave.basis.y
	_slam_radius = radius
	_slam_radius_range = source.get_shader_parameter(&"original_aerial_radius_range")
	_slam_neon = source.get_shader_parameter(&"neon")
	var inverse := Projection(wave.affine_inverse())
	# Only extend the leading bend beyond the sampled disc on a verified
	# unobstructed floor. Fixtures use the same coverage as the ring.
	var extent := radius + 0.78 if open_floor else radius
	for material: ShaderMaterial in materials + _slash_markers.values():
		material.set_shader_parameter(&"lab_grass_slam_to_wave", inverse)
		material.set_shader_parameter(&"lab_grass_slam_origin", wave.origin)
		material.set_shader_parameter(&"lab_grass_slam_bounds", Vector2(extent, lift))
		for parameter: StringName in SLAM_COVER_PARAMETERS:
			var value: Variant = source.get_shader_parameter(parameter)
			if value != null:
				material.set_shader_parameter(parameter, value)


func present_shockwave(progress: float, camera: Camera3D) -> void:
	var exponent := 3.45
	if _slam_neon:
		var viewport := get_viewport()
		var size := viewport.get_visible_rect().size
		var span := size.y if camera.keep_aspect == Camera3D.KEEP_HEIGHT else size.x
		# Use the larger of the two render-pixel footprints in the wave plane,
		# matching the Neon expansion rule used by the ring shader.
		var view := camera.get_camera_transform().basis
		var facing := maxf(0.001, absf(view.z.dot(_slam_normal)))
		var slope := maxf(absf(view.x.dot(_slam_normal)), absf(view.y.dot(_slam_normal))) / facing
		var pixel_width := camera.size * sqrt(1.0 + slope * slope) / (span * viewport.scaling_3d_scale)
		exponent = lerpf(2.0, 2.72, smoothstep(0.065, 0.12, pixel_width / _slam_radius))
	var ratio := lerpf(_slam_radius_range.x, _slam_radius_range.y, smoothstep(0.12, 0.50, progress))
	var front := lerpf(0.20, 0.90, 1.0 - pow(1.0 - progress, exponent))
	var strength := smoothstep(0.0, 0.14, progress) * (1.0 - smoothstep(0.70, 0.98, progress))
	_set_shockwave_rim(Vector2(_slam_radius * ratio * front, strength))


func clear_shockwave() -> void:
	_hide_slam_overlay()
	_slam_over_grass = false
	_slam_source = null
	_set_shockwave_rim(Vector2.ZERO)


func _set_shockwave_rim(value: Vector2) -> void:
	if _slam_rim == value:
		return
	_slam_rim = value
	for material: ShaderMaterial in materials:
		material.set_shader_parameter(&"lab_grass_slam_rim", value)


func refresh_caps(fixtures: Node3D) -> void:
	_clear_blast()
	_clear_slash_overlay()
	for batch: MultiMeshInstance3D in _cap_batches:
		_slash_grass_batches.erase(batch)
		instance_count -= batch.multimesh.instance_count
		batch.free()
	_cap_batches.clear()
	_support_bounds.assign([_ground_bounds])
	batch_count = get_child_count()
	var floor_batches := batch_count
	for fixture: Node in fixtures.get_children():
		var collider := fixture.get_node_or_null("Collision") as CollisionShape3D
		if collider == null or collider.disabled or not collider.shape is BoxShape3D:
			continue
		_support_bounds.append(_surface_bounds(collider))
		_plant_surface(collider, false)
	_flush_cell_batches()
	var wind_active: bool = recovered_wind_enabled and grass_wind.configured
	for index in range(floor_batches, get_child_count()):
		var batch := get_child(index) as MultiMeshInstance3D
		_cap_batches.append(batch)
		if wind_active and batch.get_meta("green_grass", false):
			batch.extra_cull_margin = grass_wind.margin(batch.multimesh, batch.global_basis)
	if _slash_ribbon != null:
		_register_slash_grass(floor_batches)


func _plant_surface(collider: CollisionShape3D, allow_cover: bool) -> void:
	var box := collider.shape as BoxShape3D
	var half := box.size * 0.5
	var cells := Vector2i(ceili(box.size.x), ceili(box.size.z))
	var cell_size := Vector2(box.size.x / cells.x, box.size.z / cells.y)
	var frame := collider.global_transform
	var axes := frame.basis.orthonormalized()
	_rng.seed = hash(frame.origin) + 110826
	for z in cells.y:
		for x in cells.x:
			var offset := (Vector2(x, z) + Vector2(0.5, 0.5)) * cell_size - Vector2(half.x, half.z)
			offset += Vector2(_rng.randf_range(-0.09, 0.09), _rng.randf_range(-0.09, 0.09)) * cell_size
			var position := frame * Vector3(offset.x, half.y, offset.y)
			var cell := Vector2i(floori(position.x), floori(position.z))
			var asset := _patch_name(_rng.randi_range(0, 5))
			var yaw := _rng.randf() * TAU
			if allow_cover and not forest_cover_species.is_empty():
				var clustered := _cluster.get_noise_2dv(Vector2(cell)) > 0.08
				if posmod(hash(cell), 1000) < (28 if clustered else 7):
					asset = forest_cover_species[posmod(hash(cell + Vector2i(741, 129)), forest_cover_species.size())]
					yaw = float(posmod(hash(cell + Vector2i(593, 827)), 4)) * PI * 0.5
			var rotation := Basis(Vector3.UP, yaw)
			var mesh: Mesh = bundle.meshes[asset]
			var silhouette := Transform3D(rotation, Vector3.ZERO) * mesh.get_aabb()
			var reach := silhouette.position.abs().max(silhouette.end.abs())
			var room := Vector2(half.x, half.z) - offset.abs()
			var scale := minf(1.0, minf(room.x / maxf(0.01, reach.x), room.y / maxf(0.01, reach.z)))
			var pose := Transform3D(axes * rotation.scaled(Vector3.ONE * scale), position)
			var key := asset
			if asset not in forest_cover_species:
				var tile := Vector2i(floori(position.x / TILE), floori(position.z / TILE))
				key += "/" + str(tile)
			if not _groups.has(key):
				_groups[key] = {"asset": asset, "transforms": [], "custom": []}
			var batch: Dictionary = _groups[key]
			batch.transforms.append(pose)
			batch.custom.append(Color(_rng.randf() * TAU, cell.x + 0.5, cell.y + 0.5, scale))
			instance_count += 1


static func _surface_bounds(collider: CollisionShape3D) -> AABB:
	var size := (collider.shape as BoxShape3D).size
	return collider.global_transform * AABB(-size * 0.5, size)


func _surface_height(x: float, z: float) -> float:
	var height := -INF
	for bounds: AABB in _support_bounds:
		if x >= bounds.position.x and x <= bounds.end.x and z >= bounds.position.z and z <= bounds.end.z:
			height = maxf(height, bounds.end.y)
	return height

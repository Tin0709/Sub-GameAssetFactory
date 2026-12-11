extends "res://scenes/dev/actions_stuff_research/overworld_fidelity_v001/world_map_plants.gd"

const BladeEffects := preload("res://scenes/dev/actions_stuff_research/md2_sabre_prototype_v001/effects.gd")
const SLAM_COVER_PARAMETERS := [
	&"clip_count", &"clip_planes", &"support_plane_count", &"neighbor_count", &"wave_to_support",
	&"support_caps", &"cylinder_count", &"blocker_count", &"blocker_axes",
]
const SLASH_SPAN_LIMIT := 49
const SLASH_SPAN_LENGTH := 0.34
const SLASH_RECOVERY_SECONDS := 0.10

var _ground_bounds: AABB
var _support_bounds: Array[AABB] = []
var _cap_batches: Array[MultiMeshInstance3D] = []
var _slam_rim := Vector2.ZERO
var _slam_normal := Vector3.UP
var _slam_radius := 0.0
var _slam_radius_range := Vector2.ONE
var _slam_neon := false
var _slash_weight := 0.0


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
		"shader_type spatial;\n#define GAF_LAB_GRASS_SLAM\n#define GAF_LAB_GRASS_SLASH")
	for material: ShaderMaterial in materials:
		material.shader = foliage_shader
		material.set_shader_parameter("ground_mask_enabled", false)
	_refresh_grass_lighting()
	_flush_cell_batches()
	_refresh_grass_wind()
	player.effects.capture_ribbon_strips = true
	if player.has_signal(&"presentation_reset"):
		player.connect(&"presentation_reset", reset)
	return true


func set_grass_visible(value: bool) -> void:
	if visible == value:
		return
	visible = value
	player.effects.capture_ribbon_strips = value
	set_process(value)
	set_physics_process(value)
	if value:
		reset()
	else:
		clear_shockwave()
		_set_slash_weight(0.0)


func reset() -> void:
	clear_shockwave()
	_set_slash_weight(0.0)
	super.reset()


func _process(delta: float) -> void:
	super._process(delta)
	var effects := player.effects as BladeEffects
	var ribbon := effects.ribbon
	var camera := get_viewport().get_camera_3d()
	if (camera == null or camera.projection != Camera3D.PROJECTION_ORTHOGONAL
			or ribbon == null or not ribbon.is_visible_in_tree() or ribbon.mesh == null
			or ribbon.mesh.get_surface_count() == 0):
		_set_slash_weight(move_toward(_slash_weight, 0.0, delta / SLASH_RECOVERY_SECONDS))
		return
	# Project the same strips submitted for this frame's ribbon draw.
	var camera_pose := camera.get_camera_transform()
	var view := camera_pose.affine_inverse()
	var ribbon_to_view := view * ribbon.global_transform
	var ribbon_bounds := ribbon.get_aabb()
	var viewport := get_viewport()
	var size := viewport.get_visible_rect().size
	var span := size.y if camera.keep_aspect == Camera3D.KEEP_HEIGHT else size.x
	var pixel_width := camera.size / maxf(1.0, span * viewport.scaling_3d_scale)
	# Leave room for the soft glow at close range and for resampling at far zoom.
	var feather := maxf(0.075, pixel_width * 1.5)
	var bounds := (ribbon_to_view * ribbon_bounds).grow(feather * 2.0)
	var window := Vector4(bounds.position.x, bounds.position.y, bounds.end.x, bounds.end.y)
	var world_bounds := ribbon.global_transform * ribbon_bounds
	var height_range := Vector2(world_bounds.position.y - 2.0, world_bounds.end.y + 2.0)
	var quads_a := PackedVector4Array()
	var quads_b := PackedVector4Array()
	var spans := _slash_spans(effects.presented_ribbon_vertices, effects.presented_ribbon_styles,
			ribbon_to_view, quads_a, quads_b)
	var quad_count := quads_a.size()
	quads_a.append_array(spans[0])
	quads_b.append_array(spans[1])
	var count := mini(quads_a.size(), SLASH_SPAN_LIMIT)
	if count == 0:
		_set_slash_weight(move_toward(_slash_weight, 0.0, delta / SLASH_RECOVERY_SECONDS))
		return
	quads_a.resize(SLASH_SPAN_LIMIT)
	quads_b.resize(SLASH_SPAN_LIMIT)
	for material: ShaderMaterial in materials:
		material.set_shader_parameter(&"lab_grass_slash_window", window)
		material.set_shader_parameter(&"lab_grass_slash_height", height_range)
		material.set_shader_parameter(&"lab_grass_slash_start", quads_a)
		material.set_shader_parameter(&"lab_grass_slash_end", quads_b)
		material.set_shader_parameter(&"lab_grass_slash_count", count)
		material.set_shader_parameter(&"lab_grass_slash_quads", mini(quad_count, count))
		material.set_shader_parameter(&"lab_grass_slash_feather", feather)
	_set_slash_weight(1.0)


func _slash_spans(vertices: PackedVector3Array, styles: PackedByteArray,
		ribbon_to_view: Transform3D, quads_a: PackedVector4Array,
		quads_b: PackedVector4Array) -> Array[PackedVector4Array]:
	var starts := PackedVector4Array()
	var ends := PackedVector4Array()
	for strip in styles.size():
		var i := strip * 4
		var rounded := styles[strip] == BladeEffects.RibbonStrip.ROUNDED
		var inner_a := ribbon_to_view * vertices[i]
		var outer_a := ribbon_to_view * vertices[i + 1]
		var outer_b := ribbon_to_view * vertices[i + 2]
		var inner_b := ribbon_to_view * vertices[i + 3]
		if not rounded:
			# The standard ribbon uses two triangles. Their projected outline
			# follows the widening blade row and the thinning end of a strike.
			quads_a.append(Vector4(inner_a.x, inner_a.y, outer_a.x, outer_a.y))
			quads_b.append(Vector4(outer_b.x, outer_b.y, inner_b.x, inner_b.y))
			continue
		var a := _slash_cross_section(inner_a, outer_a, 0.64, 0.29)
		var b := _slash_cross_section(inner_b, outer_b, 0.64, 0.29)
		if not ends.is_empty() and ends[-1].distance_to(a) < 0.035 \
				and starts[-1].distance_to(b) < SLASH_SPAN_LENGTH:
			starts[-1].z = maxf(a.z, starts[-1].z)
			ends[-1] = b
		else:
			if starts.size() == SLASH_SPAN_LIMIT:
				continue
			starts.append(a)
			ends.append(b)
	return [starts, ends]


static func _slash_cross_section(inner: Vector3, outer: Vector3, center: float, width: float) -> Vector4:
	var position := inner.lerp(outer, center)
	var projected := Vector2(outer.x - inner.x, outer.y - inner.y).length()
	return Vector4(position.x, position.y, projected * width + 0.035, 0.0)


func _set_slash_weight(value: float) -> void:
	if _slash_weight == value:
		return
	_slash_weight = value
	for material: ShaderMaterial in materials:
		material.set_shader_parameter(&"lab_grass_slash_weight", value)


func bind_shockwave(wave: Transform3D, source: ShaderMaterial, radius: float, lift: float, open_floor: bool) -> void:
	_slam_normal = wave.basis.y
	_slam_radius = radius
	_slam_radius_range = source.get_shader_parameter(&"original_aerial_radius_range")
	_slam_neon = source.get_shader_parameter(&"neon")
	var inverse := Projection(wave.affine_inverse())
	# Only extend the leading bend beyond the sampled disc on a verified
	# unobstructed floor. Fixtures use the same coverage as the ring.
	var extent := radius + 0.78 if open_floor else radius
	for material: ShaderMaterial in materials:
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
	_set_shockwave_rim(Vector2.ZERO)


func _set_shockwave_rim(value: Vector2) -> void:
	if _slam_rim == value:
		return
	_slam_rim = value
	for material: ShaderMaterial in materials:
		material.set_shader_parameter(&"lab_grass_slam_rim", value)


func refresh_caps(fixtures: Node3D) -> void:
	for batch: MultiMeshInstance3D in _cap_batches:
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

extends MultiMeshInstance3D
## MechanicLab adapter for the NS_ArrowHit_Generic velocity-aligned sprites.

const Source := preload("res://scripts/mechanic_lab_weapon_source.gd")
const Fan := preload("res://scripts/mechanic_lab_spark_fan.gd")
const COMPACT_FAN_SCALE := 0.46
const SHADER := preload("res://materials/mechanic_lab_polaris_impact.gdshader")
const CURVE_PATH := "reports/depth/vfx/polaris-impact-curves.private.json"
const CURVE_HASH := "015f9dceb8c6f2527dc79b457d296164135839fb4db3a15ad588deb9d05cd76e"
# 25 bolts in a full magazine, with at most ten sprites per bolt.
const CAPACITY := 250
const COVER_IMPACT_LIMIT := 25
const COVER_BOXES_PER_IMPACT := 2
const NO_COVER_SLOT := 255
const NO_COVER_GLINT := 254
const GLINT_COVER_BIT := 128
const COLOR_DIVISOR := 250.0
const COLOR_CURVE_SAMPLES := 128
const SIZE_CURVE_SAMPLES := 103
# Linear User.Color on the saved PlayerChargedArrow component. The Lab
# uses that tint for an opening accent, with the existing warm fade.
const CHARGED_ACCENT_RGB := Vector3(0.058977, 0.587809, 1.0)
const SURFACE_GAP := 0.003
const OPEN_SPRITE := Color(0.5, 0.5, 1.0)
const GLINT_MIN_PIXELS := 7.5
const GLINT_MAX_SIZE := 1.10
const GLINT_SURFACE_CLEARANCE := 0.05

class ContactCapsule:
	var bottom: Vector3
	var top: Vector3
	var radius: float

	func _init(centre: Vector3, dimensions: Vector2) -> void:
		var span := Vector3.UP * dimensions.y
		bottom = centre - span
		top = centre + span
		radius = dimensions.x

class Spark:
	var fan_origin := Vector3.ZERO
	var fan_ray := Vector3.ZERO
	var point: Vector3
	var velocity: Vector3
	var acceleration: Vector3
	var size: Vector2
	var age := 0.0
	var first_step := 0.0
	var birth_frame := -1
	var sample_tick := -1.0
	var previous_point: Vector3
	var previous_velocity: Vector3
	var previous_age := 0.0
	var lifetime: float
	var drag: float
	var colors: PackedFloat32Array
	var surface := Plane()
	var cover: Dictionary
	var glint_point := Vector3.INF
	var glint_capsule: ContactCapsule

var _particles: Array[Spark] = []
var _draw_sparks: Array[Spark] = []
var _forward_colors: PackedFloat32Array
var _charged_forward_colors: PackedFloat32Array
var _sphere_colors: PackedFloat32Array
var _sizes: PackedFloat32Array
var _random := RandomNumberGenerator.new()
var _slot := 0
var _impact_id := 0
var _active_count := 0
var _first_slot := CAPACITY
var _last_slot := -1
var _draw_count := 0
var _draw_pending := false
var _interpolate_draw := false
var _submitted_covers: Array[Dictionary] = []
var _cover_payload_dirty := false
var duration_scale := 1.0
var neon_combat := false
var spawn_count_scale := 1.0:
	set(value):
		if spawn_count_scale == value:
			return
		spawn_count_scale = value
		if value <= 0.0 and multimesh != null:
			clear()

func setup(research_root: String) -> bool:
	var path := Source.verified_path(research_root, CURVE_PATH, CURVE_HASH)
	if path.is_empty():
		return false
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary or data.get("schema") != "mechanic-lab-md2-polaris-impact/1":
		return false
	_forward_colors = PackedFloat32Array(data.forward_rgba)
	_sphere_colors = PackedFloat32Array(data.sphere_rgba)
	_sizes = PackedFloat32Array(data.size_xy)
	if _forward_colors.size() != COLOR_CURVE_SAMPLES * 4 or _sphere_colors.size() != COLOR_CURVE_SAMPLES * 4 \
			or _sizes.size() != SIZE_CURVE_SAMPLES * 2:
		return false
	_charged_forward_colors = _forward_colors.duplicate()
	var charge_tint := CHARGED_ACCENT_RGB.lerp(Vector3.ONE, 0.22)
	for sample in COLOR_CURVE_SAMPLES:
		var offset := sample * 4
		var warm := Vector3(_forward_colors[offset], _forward_colors[offset + 1], _forward_colors[offset + 2])
		var mix_weight := 1.0 - smoothstep(0.08, 0.27, float(sample) / (COLOR_CURVE_SAMPLES - 1))
		var rgb := warm.lerp(charge_tint * warm.x, mix_weight)
		_charged_forward_colors[offset] = rgb.x
		_charged_forward_colors[offset + 1] = rgb.y
		_charged_forward_colors[offset + 2] = rgb.z
	multimesh = _make_batch(CAPACITY)
	multimesh.visible_instance_count = 0
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_draw_sparks.resize(CAPACITY)
	for i in CAPACITY:
		var spark := Spark.new()
		spark.lifetime = 0.0
		_particles.append(spark)
	_random.seed = 84713
	return true

static func _make_batch(capacity: int) -> MultiMesh:
	var material := ShaderMaterial.new()
	material.shader = SHADER
	material.render_priority = 3
	var quad := QuadMesh.new()
	quad.material = material
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.use_custom_data = true
	batch.mesh = quad
	batch.instance_count = capacity
	return batch

static func make_pipeline_sample() -> MultiMeshInstance3D:
	var sample := MultiMeshInstance3D.new()
	sample.name = "ArrowImpactPipelineSample"
	var batch := _make_batch(1)
	batch.set_instance_transform(0, Transform3D.IDENTITY)
	batch.set_instance_color(0, OPEN_SPRITE)
	batch.set_instance_custom_data(0, Color(0.0, 0.0, 0.0, 0.0))
	sample.multimesh = batch
	return sample

func set_opacity(opacity: float) -> void:
	visible = opacity > 0.0
	var material := multimesh.mesh.material as ShaderMaterial
	material.set_shader_parameter("opacity_scale", opacity)

func set_neon_style(enabled: bool, palette := 0) -> void:
	neon_combat = enabled
	var material := multimesh.mesh.material as ShaderMaterial
	material.set_shader_parameter(&"neon", enabled)
	material.set_shader_parameter(&"neon_palette", palette)

func burst(point: Vector3, direction: Vector3, normal: Vector3, first_step: float,
		on_terrain := false, charged := false, obstacles: Dictionary = {}, presenting := false,
		shown_tick := -1.0, cover_query: Dictionary = {}, living_capsule: ContactCapsule = null) -> void:
	if spawn_count_scale <= 0.0:
		return
	# The engine-side impact rotation is approximated from the surface normal.
	# Native local X points out of the surface and local Z points up.
	var axis := normal.normalized() if not normal.is_zero_approx() else -direction.normalized()
	var up := Vector3.UP if absf(axis.y) < 0.99 else Vector3.FORWARD
	var spread_axis := Basis.looking_at(axis, up, true).y
	var outside := point + axis * SURFACE_GAP
	var cover := {}
	if not obstacles.is_empty() or not cover_query.is_empty():
		_impact_id += 1
		cover = {"id": _impact_id, "point": outside, "axes": obstacles.get("axes", PackedVector4Array()),
			"cylinder_mask": obstacles.get("cylinder_mask", 0)}
		if not cover_query.is_empty():
			cover.query = cover_query
	var surface := Plane()
	if on_terrain:
		surface = Plane(axis, axis.dot(outside))
		# On flat ground, lift the scatter along the incoming shot instead
		# of choosing an arbitrary horizontal axis for the upward normal.
		var floor_axis := (axis + direction.slide(axis) * 0.8).normalized()
		spread_axis = spread_axis.lerp(floor_axis, smoothstep(0.70, 1.0, absf(axis.y))).normalized()
	var birth_frame := -1 if presenting else Engine.get_process_frames()
	# Niagara's system update truncates the independently scaled burst counts.
	var forward_count := int(_random.randi_range(4, 5) * spawn_count_scale)
	var forward_colors := _charged_forward_colors if charged else _forward_colors
	var camera := get_viewport().get_camera_3d()
	var view := camera.global_basis.orthonormalized() if camera != null else Basis.IDENTITY
	var heading := axis if on_terrain else direction
	# A prop entering the 3 m query should not halve the entire burst.
	# Use the nearest surface already measured by the cover selector. Pick
	# the scale just once so that refreshing cover cannot teleport live tips.
	var fan_scale := 1.0
	if on_terrain:
		fan_scale = COMPACT_FAN_SCALE
	elif not cover.is_empty() and not cover.axes.is_empty():
		var clearance := sqrt(float(obstacles.get("nearest_distance_squared", 0.0)))
		var weight := smoothstep(Fan.MAX_REACH * COMPACT_FAN_SCALE, Fan.MAX_REACH, clearance)
		fan_scale = lerpf(COMPACT_FAN_SCALE, 1.0, weight)
	for i in forward_count:
		var velocity := _cone_direction(axis, 0.2) * _random.randf_range(11.0, 20.0)
		var spark := _spawn(outside, velocity, -axis * 1.5, Vector2(_random.randf_range(0.08, 0.13), 0.08),
			_random.randf_range(0.2, 0.4), 9.0, forward_colors, first_step, birth_frame, surface, cover,
			shown_tick, living_capsule if i == 0 and not on_terrain else null)
		if i > 0:
			_set_fan(spark, outside, view, heading, i - 1, fan_scale)
	var sphere_count := int(_random.randi_range(4, 5) * spawn_count_scale)
	for i in sphere_count:
		var offset := _cone_direction(Vector3.UP, 1.0) * (0.30 * pow(_random.randf(), 1.0 / 3.0))
		var velocity := _cone_direction(spread_axis, 0.8) * _random.randf_range(5.0, 12.0)
		if on_terrain:
			# Fold the sphere and inward velocity into the exposed hemisphere.
			offset -= 2.0 * minf(0.0, offset.dot(axis)) * axis
			velocity -= 2.0 * minf(0.0, velocity.dot(axis)) * axis
		var spawn_point := outside + offset
		if living_capsule != null:
			var nearest := Geometry3D.get_closest_point_to_segment(spawn_point, living_capsule.bottom, living_capsule.top)
			var radial := spawn_point - nearest
			var distance := radial.length()
			if distance < living_capsule.radius:
				var outward := radial / distance if distance > 0.0001 else axis
				spawn_point = nearest + outward * (living_capsule.radius + SURFACE_GAP)
				# Keep the first partial step from immediately burying the corrected spark again.
				if velocity.dot(outward) < 0.0:
					velocity = velocity.bounce(outward)
		var spark := _spawn(spawn_point, velocity, Vector3.DOWN * 1.5, Vector2(_random.randf_range(0.09, 0.13), 0.07),
			_random.randf_range(0.2, 0.3), 4.0, _sphere_colors, first_step, birth_frame, surface, cover, shown_tick)
		if i < sphere_count - 1:
			_set_fan(spark, outside, view, heading, forward_count - 1 + i, fan_scale)

func _set_fan(spark: Spark, origin: Vector3, view: Basis, heading: Vector3, index: int, scale_factor: float) -> void:
	if index < 0 or index >= Fan.REACH.size():
		return
	spark.fan_origin = origin
	spark.fan_ray = Fan.ray(heading, view, index, spark.velocity.normalized().dot(view.x)) * scale_factor
	if spark.fan_ray.dot(spark.surface.normal) < 0.0:
		spark.fan_ray = spark.fan_ray.bounce(spark.surface.normal)

func _cone_direction(axis: Vector3, spread: float) -> Vector3:
	var minimum := cos(PI * _random.randf() * spread) if spread < 1.0 else -1.0
	var axial := _random.randf_range(minimum, 1.0)
	var radial := sqrt(maxf(0.0, 1.0 - axial * axial))
	var azimuth := _random.randf_range(0.0, TAU)
	var up := Vector3.UP if absf(axis.y) < 0.99 else Vector3.FORWARD
	return Basis.looking_at(axis, up, true) * Vector3(radial * cos(azimuth), radial * sin(azimuth), axial)

func _spawn(point: Vector3, velocity: Vector3, acceleration: Vector3, size: Vector2,
		lifetime: float, drag: float, colors: PackedFloat32Array, first_step: float, birth_frame: int,
		surface: Plane, cover: Dictionary, shown_tick: float, glint_capsule: ContactCapsule = null) -> Spark:
	var spark := _particles[_slot]
	_first_slot = mini(_first_slot, _slot)
	_last_slot = maxi(_last_slot, _slot)
	_slot = (_slot + 1) % CAPACITY
	spark.point = point
	spark.velocity = velocity
	spark.acceleration = acceleration
	spark.size = size
	spark.age = 0.0
	spark.first_step = first_step
	spark.birth_frame = birth_frame
	spark.sample_tick = shown_tick
	spark.previous_point = point
	spark.previous_velocity = velocity
	spark.previous_age = 0.0
	spark.lifetime = lifetime
	spark.drag = drag
	spark.colors = colors
	spark.surface = surface
	spark.cover = cover
	spark.glint_point = point if glint_capsule != null else Vector3.INF
	spark.glint_capsule = glint_capsule
	spark.fan_ray = Vector3.ZERO
	_active_count = mini(CAPACITY, _active_count + 1)
	return spark

static func _step_velocity(spark: Spark, step: float) -> Vector3:
	# The cooked Niagara update divides the updated velocity by 1 + drag * dt.
	return (spark.velocity + spark.acceleration * step) / (1.0 + spark.drag * step)

func advance(delta: float, defer_timed_draw := false) -> bool:
	if _active_count == 0:
		return false
	var render_frame := Engine.get_process_frames()
	var earliest_shown_tick := float(Engine.get_physics_frames()) - 1.0
	var draw_now := not defer_timed_draw
	var active_count := 0
	var draw_count := 0
	var interpolate_draw := false
	var first_slot := CAPACITY
	var last_slot := -1
	var regular_step := delta / duration_scale
	# Keep the pool's draw order while skipping the unused ends of the pool.
	for index in range(_first_slot, _last_slot + 1):
		var spark := _particles[index]
		var timed := spark.sample_tick >= 0.0
		if spark.age < spark.lifetime:
			# Direct callers can inspect their particles immediately after a tick.
			draw_now = draw_now or spark.birth_frame >= 0
			# Use the real partial collision tick, then retain that sample across
			# any other physics steps preceding the first rendered impact.
			var first_sample := spark.first_step < INF
			var step := 0.0
			if first_sample:
				step = spark.first_step / duration_scale
			elif spark.birth_frame != render_frame:
				step = regular_step
			spark.first_step = INF
			if timed and not first_sample and step > 0.0:
				spark.previous_point = spark.point
				spark.previous_velocity = spark.velocity
				spark.previous_age = spark.age
				spark.sample_tick += 1.0
			spark.age += step
			if spark.age < spark.lifetime:
				active_count += 1
			elif not timed:
				continue
			if step > 0.0:
				spark.velocity = _step_velocity(spark, step)
				spark.point += spark.velocity * step
				var penetration := spark.surface.distance_to(spark.point)
				if penetration < 0.0:
					spark.point -= spark.surface.normal * penetration
					spark.velocity -= spark.surface.normal * minf(0.0, spark.velocity.dot(spark.surface.normal))
		elif not timed or spark.sample_tick < earliest_shown_tick or spark.previous_age >= spark.lifetime:
			continue
		first_slot = mini(first_slot, index)
		last_slot = index
		_draw_sparks[draw_count] = spark
		draw_count += 1
		interpolate_draw = interpolate_draw or timed
	_active_count = active_count
	_draw_count = draw_count
	_interpolate_draw = interpolate_draw
	_first_slot = first_slot
	_last_slot = last_slot
	_draw_pending = true
	if draw_now:
		present()
	return _active_count > 0

func refresh_cover(sample_cover: Callable) -> void:
	var refreshed: Dictionary[int, bool] = {}
	var earliest_shown_tick := float(Engine.get_physics_frames()) - 1.0
	for index in range(_first_slot, _last_slot + 1):
		var spark := _particles[index]
		if spark.age >= spark.lifetime and (spark.sample_tick < 0.0 \
				or spark.sample_tick < earliest_shown_tick or spark.previous_age >= spark.lifetime):
			continue
		var cover := spark.cover
		if not cover.has("query") or refreshed.has(cover.id):
			continue
		# Every particle from this impact shares the same cover record.
		var obstacles: Dictionary = sample_cover.call(cover.query)
		var axes: PackedVector4Array = obstacles.get("axes", PackedVector4Array())
		var cylinder_mask: int = obstacles.get("cylinder_mask", 0)
		if cover.axes != axes or cover.cylinder_mask != cylinder_mask:
			cover.axes = axes
			cover.cylinder_mask = cylinder_mask
			_cover_payload_dirty = true
		refreshed[cover.id] = true
		_draw_pending = true

func present(shown_tick := -1.0) -> void:
	if not _draw_pending and not (_interpolate_draw and shown_tick >= 0.0):
		return
	_draw_pending = false
	if _draw_count == 0:
		multimesh.custom_aabb = AABB()
		multimesh.visible_instance_count = 0
		return
	var viewport := get_viewport()
	var camera := viewport.get_camera_3d()
	var view := camera.global_basis if camera != null else Basis.IDENTITY
	var minimum_glint_size := 0.0
	if camera != null and camera.projection == Camera3D.PROJECTION_ORTHOGONAL:
		var render_size := viewport.get_visible_rect().size * viewport.get_stretch_transform().get_scale()
		var axis_pixels := render_size.y if camera.keep_aspect == Camera3D.KEEP_HEIGHT else render_size.x
		var render_pixels := maxf(1.0, axis_pixels * viewport.scaling_3d_scale)
		minimum_glint_size = minf(GLINT_MAX_SIZE, GLINT_MIN_PIXELS * camera.size / render_pixels)
	var inverse := global_transform.affine_inverse()
	var cover_slots: Dictionary[int, int] = {}
	var covers: Array[Dictionary] = []
	var next_step := get_physics_process_delta_time() / duration_scale
	var visible_count := 0
	var bounds := AABB()
	var mesh_bounds := multimesh.mesh.get_aabb()
	for index in _draw_count:
		var spark := _draw_sparks[index]
		# Fan rays and glints derive their pose from age and their fixed
		# contact anchor. Only the free streaks need a projected flight path.
		var glint := neon_combat and spark.glint_point.is_finite()
		var fan := not spark.fan_ray.is_zero_approx()
		var free_flight := not glint and not fan
		var age := spark.age
		var point := spark.point
		var velocity := spark.velocity
		if shown_tick >= 0.0 and spark.sample_tick >= 0.0:
			# The first impact draw anchors the fixed solver samples. A draw
			# can fall on either side of the latest completed sample.
			var offset := clampf(shown_tick - spark.sample_tick, -1.0, 1.0)
			if offset < -0.000001:
				age = lerpf(spark.previous_age, age, 1.0 + offset)
				if free_flight:
					point = spark.previous_point.lerp(point, 1.0 + offset)
					velocity = spark.previous_velocity.lerp(velocity, 1.0 + offset)
			elif offset > 0.000001:
				age += offset * next_step
				if free_flight:
					var next_velocity := _step_velocity(spark, next_step)
					var next_point := point + next_velocity * next_step
					var penetration := spark.surface.distance_to(next_point)
					if penetration < 0.0:
						next_point -= spark.surface.normal * penetration
						next_velocity -= spark.surface.normal * minf(0.0, next_velocity.dot(spark.surface.normal))
					point = point.lerp(next_point, offset)
					velocity = velocity.lerp(next_velocity, offset)
		if age >= spark.lifetime:
			continue
		var life_fraction := age / spark.lifetime
		# All channels in a curve share the two sample indices and the interpolation weight.
		var size_cursor := life_fraction * (SIZE_CURVE_SAMPLES - 1)
		var size_index := int(size_cursor)
		var size_weight := size_cursor - size_index
		var size_a := size_index * 2
		var size_b := mini(size_index + 1, SIZE_CURVE_SAMPLES - 1) * 2
		var size := spark.size * Vector2(
			lerpf(_sizes[size_a], _sizes[size_b], size_weight),
			lerpf(_sizes[size_a + 1], _sizes[size_b + 1], size_weight))
		if neon_combat:
			size *= Vector2(2.9, 2.2)
		var color_cursor := life_fraction * (COLOR_CURVE_SAMPLES - 1)
		var color_index := int(color_cursor)
		var color_weight := color_cursor - color_index
		var color_a := color_index * 4
		var color_b := mini(color_index + 1, COLOR_CURVE_SAMPLES - 1) * 4
		var colors := spark.colors
		var color := Color(
			lerpf(colors[color_a], colors[color_b], color_weight) / COLOR_DIVISOR,
			lerpf(colors[color_a + 1], colors[color_b + 1], color_weight) / COLOR_DIVISOR,
			lerpf(colors[color_a + 2], colors[color_b + 2], color_weight) / COLOR_DIVISOR,
			lerpf(colors[color_a + 3], colors[color_b + 3], color_weight))
		var sprite: Basis
		if glint:
			# Use one forward sprite as a short, stationary living-contact cue.
			point = spark.glint_point
			if camera != null and camera.projection == Camera3D.PROJECTION_ORTHOGONAL \
					and (spark.cover.is_empty() or spark.cover.axes.is_empty()):
				point = _visible_glint_point(point, view.z, spark.glint_capsule)
			var pulse := lerpf(0.55, 0.82, smoothstep(0.0, 0.22, life_fraction))
			var width := maxf(pulse, minimum_glint_size)
			sprite = Basis(view.x * width, view.y * width, view.z)
			color.a = 1.0 - smoothstep(0.06, 0.45, life_fraction)
		elif fan:
			# Use the same interpolated impact clock as the original emitter.
			var span := Fan.span(age, spark.lifetime, spark.fan_ray.length(), size.y)
			var axis := spark.fan_ray.normalized()
			var projected := axis.slide(view.z)
			var length_axis := projected.normalized() if not projected.is_zero_approx() else view.y
			var width := maxf(minf(0.24, minimum_glint_size * 0.35), (spark.size.x + 0.035) * (1.0 - life_fraction))
			point = spark.fan_origin + axis * span.x
			sprite = Basis(length_axis.cross(view.z) * width, length_axis * span.y * projected.length(), view.z)
			# Keep terrain on its physical depth even without other cover.
			var code := 2.0 if spark.surface.normal.is_zero_approx() else 4.0
			color.a = code + (1.0 - smoothstep(0.052, minf(spark.lifetime, 0.21), age))
		else:
			var length_axis := velocity.slide(view.z).normalized()
			if length_axis.is_zero_approx():
				length_axis = view.y
			var width_axis := length_axis.cross(view.z)
			sprite = Basis(width_axis * size.x, length_axis * size.y, view.z)
		var plane_data := OPEN_SPRITE
		if not spark.surface.normal.is_zero_approx():
			var normal := spark.surface.normal
			var slope := Vector2(sprite.x.dot(normal), sprite.y.dot(normal))
			var span := absf(slope.x) + absf(slope.y)
			var clearance := maxf(0.0, spark.surface.distance_to(point))
			if clearance < span * 0.5:
				# COLOR carries the normalized plane in the unit quad's XY.
				# Keep the Niagara palette in INSTANCE_CUSTOM.
				slope /= span
				plane_data = Color(0.5 + 0.5 * slope.x, 0.5 + 0.5 * slope.y, clearance / span)
		var cover_index := NO_COVER_SLOT
		if not spark.cover.is_empty() and not spark.cover.axes.is_empty():
			var id: int = spark.cover.id
			var slot: int = cover_slots.get(id, NO_COVER_SLOT)
			if slot == NO_COVER_SLOT and covers.size() < COVER_IMPACT_LIMIT:
				slot = covers.size()
				cover_slots[id] = slot
				covers.append(spark.cover)
			cover_index = slot
		if glint:
			# Keep the existing cover lookup while encoding the glint in the same byte.
			cover_index = NO_COVER_GLINT if cover_index == NO_COVER_SLOT else cover_index + GLINT_COVER_BIT
		plane_data.a = float(cover_index) / NO_COVER_SLOT
		var pose := inverse * Transform3D(sprite, point)
		var sprite_bounds := pose * mesh_bounds
		bounds = sprite_bounds if visible_count == 0 else bounds.merge(sprite_bounds)
		multimesh.set_instance_transform(visible_count, pose)
		multimesh.set_instance_color(visible_count, plane_data)
		multimesh.set_instance_custom_data(visible_count, color)
		visible_count += 1
	# The particles move every frame. Their cover payload only changes when
	# the visible slot order changes or a refresh edits the shared axes.
	if not covers.is_empty() and (_cover_payload_dirty or covers != _submitted_covers):
		_upload_cover(covers)
	# Make the new impact available to visibility culling on its first draw.
	multimesh.custom_aabb = bounds.grow(0.001) if visible_count > 0 else AABB()
	multimesh.visible_instance_count = visible_count
	if shown_tick >= 0.0 and _active_count == 0 and visible_count == 0:
		_draw_count = 0
		_interpolate_draw = false
		_first_slot = CAPACITY
		_last_slot = -1

static func _visible_glint_point(point: Vector3, view_axis: Vector3, capsule: ContactCapsule) -> Vector3:
	# Intersect the view line with the rounded shell at the hit. Moving only
	# in camera depth keeps the projected impact on the arrow's contact.
	var section := Geometry3D.get_closest_point_to_segment(point, capsule.bottom, capsule.top)
	var offset := point - section
	var depth := offset.dot(view_axis)
	var radius := capsule.radius + GLINT_SURFACE_CLEARANCE
	var depth_squared := radius * radius - offset.slide(view_axis).length_squared()
	if depth_squared <= 0.0:
		return point
	var front := sqrt(depth_squared)
	return point + view_axis * maxf(0.0, front - depth)

func _upload_cover(covers: Array[Dictionary]) -> void:
	var emitters := PackedVector4Array()
	var rows := PackedVector4Array()
	for cover in covers:
		var emitter: Vector3 = cover.point
		var axes: PackedVector4Array = cover.axes
		# Two count bits and two shape bits keep the per-hit upload the same size.
		var cover_info := floori(axes.size() / 3.0) | (int(cover.cylinder_mask) << 2)
		emitters.append(Vector4(emitter.x, emitter.y, emitter.z, cover_info))
		rows.append_array(axes)
		rows.resize(emitters.size() * COVER_BOXES_PER_IMPACT * 3)
	emitters.resize(COVER_IMPACT_LIMIT)
	rows.resize(COVER_IMPACT_LIMIT * COVER_BOXES_PER_IMPACT * 3)
	var material := multimesh.mesh.material as ShaderMaterial
	material.set_shader_parameter(&"cover_emitters", emitters)
	material.set_shader_parameter(&"cover_axes", rows)
	_submitted_covers = covers
	_cover_payload_dirty = false

func clear() -> void:
	_submitted_covers.clear()
	_cover_payload_dirty = false
	for spark in _particles:
		spark.age = spark.lifetime
		spark.cover.clear()
		spark.glint_capsule = null
	_slot = 0
	_active_count = 0
	_first_slot = CAPACITY
	_last_slot = -1
	_draw_count = 0
	_draw_pending = false
	_interpolate_draw = false
	multimesh.custom_aabb = AABB()
	multimesh.visible_instance_count = 0

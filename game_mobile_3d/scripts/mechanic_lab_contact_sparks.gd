extends Node3D

const EffectSource := preload("res://scripts/mechanic_lab_effect_source.gd")
const Fan := preload("res://scripts/mechanic_lab_spark_fan.gd")
const STREAK_SHADER := preload("res://materials/mechanic_lab_contact_sparks.gdshader")
const SOURCE := "extracted/2026-10-25 19-26-25/Game/Spicewood/Materials/Common/T_PixelStreaksVertical.png"
const SOURCE_SHA256 := "62965f5ebeead3815fc44ecb3b4f8de27b929d907980e8cae8178c1f260c0c00"
const SOURCE_REGION := Rect2i(101, 8, 5, 14)
const SPARKS_PER_CONTACT := 9
const CONTACTS_PER_FRAME := 5
const CAPACITY := CONTACTS_PER_FRAME * SPARKS_PER_CONTACT
const MAX_WALL_BOXES := 8
# Retain the compact neighbourhood for the capped, high-clutter query.
const WALL_SEARCH_MARGIN := 1.45
const NEON_STREAK_SCALE := Vector2(2.8, 2.2)
const NEON_STREAK_MIN_PIXELS := 1.1
const NEON_STREAK_MAX_WIDTH := 0.24
const NEON_CORE_SIZE := 0.86
const NEON_CORE_START_SCALE := 0.62
const NEON_CORE_MIN_PIXELS := 7.5
const NEON_CORE_MAX_SIZE := 1.10
const NEON_CORE_MAX_DEPTH_LIFT := 0.24
const CONTACT_TIME_EPSILON := 0.000000001
const DEFAULT_TRAVEL_DAMPING := 0.42
const SPLASH_PEAK_OPACITY := 0.68
const SPLASH_TAIL_LIFETIME_SCALE := 1.25
const SURFACE_CLEARANCE := 0.015
const HOT := Color(1.0, 0.89, 0.54)
const COOL := Color(1.0, 0.44, 0.10)

enum ContactView { IN_FRAME, FRAME_EDGE, OUT_OF_FRAME }

class Spark:
	var contact_point: Vector3
	var origin: Vector3
	var velocity: Vector3
	var age := 0.0
	var lifetime := 0.0
	var lingering_tail := false
	var peak_opacity := 1.0
	var travel_damping := DEFAULT_TRAVEL_DAMPING
	var length := 0.0
	var width := 0.0
	var burst_core := false
	var fan_ray := Vector3.ZERO
	var neon_palette := 0

var _streaks: MultiMesh
var _particles: Array[Spark] = []
var _pending: Array[Dictionary] = []
var _next := 0
var _replacement_phase := false
var _replacement_slots: Array[int] = []
var _replacement_ranks := PackedFloat64Array()
var _contact_budget := CONTACTS_PER_FRAME
var _sparks_per_contact := SPARKS_PER_CONTACT
var _pool_limit := CAPACITY
var _random := RandomNumberGenerator.new()
var _display_clock: Callable
var _wall_box_count := 0
var _wall_cylinder_mask := 0
var _dense_cover := false
var duration_scale := 1.0
var neon_combat := false
var neon_palette := 0

func setup(display_clock := Callable()) -> bool:
	var source := EffectSource.load_image(SOURCE, SOURCE_SHA256, Vector2i(128, 128))
	if source == null:
		return false
	_display_clock = display_clock
	var mask := Image.create_empty(SOURCE_REGION.size.x, SOURCE_REGION.size.y, false, Image.FORMAT_RGBA8)
	for y in mask.get_height():
		for x in mask.get_width():
			var opacity := source.get_pixelv(SOURCE_REGION.position + Vector2i(x, y)).r
			mask.set_pixel(x, y, Color(1.0, 1.0, 1.0, opacity))
	var material := ShaderMaterial.new()
	material.shader = STREAK_SHADER
	material.render_priority = 3
	material.set_shader_parameter(&"streak_mask", ImageTexture.create_from_image(mask))
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	quad.material = material
	_streaks = MultiMesh.new()
	_streaks.transform_format = MultiMesh.TRANSFORM_3D
	_streaks.use_colors = true
	_streaks.use_custom_data = true
	_streaks.mesh = quad
	_streaks.instance_count = CAPACITY
	_streaks.visible_instance_count = 0
	var renderer := MultiMeshInstance3D.new()
	renderer.name = "Streaks"
	renderer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	renderer.multimesh = _streaks
	add_child(renderer)
	for i in CAPACITY:
		_particles.append(Spark.new())
	_replacement_ranks.resize(CAPACITY)
	_random.seed = 58136
	set_process(false)
	return true

func set_opacity(opacity: float) -> void:
	visible = opacity > 0.0
	var material := _streaks.mesh.material as ShaderMaterial
	material.set_shader_parameter("opacity_scale", opacity)

func set_neon_style(enabled: bool) -> void:
	neon_combat = enabled
	(_streaks.mesh.material as ShaderMaterial).set_shader_parameter(&"neon", enabled)

func wall_search_margin() -> float:
	return Fan.MAX_REACH + 0.30

func set_budget_scale(scale: float) -> void:
	_contact_budget = ceili(CONTACTS_PER_FRAME * scale)
	_sparks_per_contact = ceili(SPARKS_PER_CONTACT * scale)
	_pool_limit = _contact_budget * _sparks_per_contact
	if _pool_limit == 0:
		_next = 0
		clear()
		return
	_next %= _pool_limit
	# Keep the direct hits and closest splash hits while visible sparks finish fading.
	if _pending.size() > _contact_budget:
		_pending.resize(_contact_budget)

func set_wall_boxes(axes: PackedVector4Array, cylinder_mask := 0, dense := false) -> void:
	var count := floori(axes.size() / 3.0)
	if count == 0 and _wall_box_count == 0 and dense == _dense_cover:
		return
	var material := _streaks.mesh.material as ShaderMaterial
	if dense != _dense_cover:
		_dense_cover = dense
		material.set_shader_parameter(&"cover_limit", WALL_SEARCH_MARGIN if dense else 0.0)
	if count != _wall_box_count:
		_wall_box_count = count
		material.set_shader_parameter(&"wall_box_count", _wall_box_count)
	if cylinder_mask != _wall_cylinder_mask:
		_wall_cylinder_mask = cylinder_mask
		material.set_shader_parameter(&"wall_cylinder_mask", cylinder_mask)
	if count > 0:
		axes.resize(MAX_WALL_BOXES * 3)
		material.set_shader_parameter(&"wall_box_axes", axes)

func extend_wall_search(bounds: AABB) -> AABB:
	# An empty seed requests just the extent of the remaining contacts.
	var has_seed := bounds.has_volume()
	var has_anchor := has_seed
	var margin := wall_search_margin()
	var anchors := bounds.grow(-margin) if has_seed else AABB()
	for spark in _particles:
		if spark.age < spark.lifetime:
			anchors = anchors.expand(spark.contact_point) if has_anchor else AABB(spark.contact_point, Vector3.ZERO)
			has_anchor = true
	for contact in _pending:
		anchors = anchors.expand(contact.point) if has_anchor else AABB(contact.point, Vector3.ZERO)
		has_anchor = true
	if not has_anchor:
		return bounds
	var expanded := anchors.grow(margin)
	return bounds.merge(expanded) if has_seed else expanded

func wall_search_origins(contact: Vector3) -> PackedVector3Array:
	var origins := PackedVector3Array()
	if contact.is_finite():
		origins.append(contact)
	for spark in _particles:
		if spark.age < spark.lifetime and not origins.has(spark.contact_point):
			origins.append(spark.contact_point)
	for queued in _pending:
		if not origins.has(queued.point):
			origins.append(queued.point)
	return origins

func has_wall_cover() -> bool:
	return _wall_box_count > 0

func contact_queue_index(distance: float, splash: bool, view_rank := ContactView.IN_FRAME) -> int:
	var index := _pending.size()
	while index > 0:
		var previous := _pending[index - 1]
		var previous_rank: int = previous.view_rank
		var comes_after: bool
		if view_rank != previous_rank:
			comes_after = view_rank > previous_rank
		elif splash != previous.splash:
			comes_after = splash
		else:
			comes_after = distance >= float(previous.distance)
		if comes_after:
			break
		index -= 1
	return -1 if index == _contact_budget else index

func queue_contact(point: Vector3, attack_direction: Vector3, distance: float, sample_time := -1.0,
		punch_axis := Vector3.ZERO, near_feet := false, splash := false, sweep_axis := Vector3.ZERO,
		travel_damping := DEFAULT_TRAVEL_DAMPING, index := -1, splash_normal := Vector3.ZERO,
		sparse_splash := false, body_center := Vector3.ZERO, body_capsule := Vector2.ZERO,
		view_rank := ContactView.IN_FRAME) -> void:
	if _contact_budget == 0:
		return
	if index < 0:
		index = contact_queue_index(distance, splash, view_rank)
		if index < 0:
			return
	_pending.insert(index, {"point": point, "direction": attack_direction, "distance": distance,
		"sample_time": sample_time, "punch_axis": punch_axis, "near_feet": near_feet,
		"splash": splash, "sweep_axis": sweep_axis,
		"travel_damping": travel_damping, "splash_normal": splash_normal, "sparse_splash": sparse_splash,
		"body_center": body_center, "body_capsule": body_capsule, "view_rank": view_rank, "palette": neon_palette})
	if _pending.size() > _contact_budget:
		_pending.pop_back()
	set_process(true)

static func contact_surface_point(centre: Vector3, capsule: Vector2, weapon_points: PackedVector3Array,
		direction: Vector3, toward_viewer := Vector3.ZERO) -> Vector3:
	var axis := Vector3.UP * capsule.y
	var body_point: Vector3
	var weapon_point: Vector3
	if weapon_points.size() == 1:
		weapon_point = weapon_points[0]
		body_point = Geometry3D.get_closest_point_to_segment(weapon_point, centre - axis, centre + axis)
	else:
		var closest := Geometry3D.get_closest_points_between_segments(
			centre - axis, centre + axis, weapon_points[0], weapon_points[1])
		body_point = closest[0]
		weapon_point = closest[1]
	var normal := (weapon_point - body_point).normalized()
	if normal.is_zero_approx():
		normal = -direction.normalized()
	var surface := body_point + normal * capsule.x
	var radius_squared := capsule.x * capsule.x
	if weapon_points.size() == 2 and body_point.distance_squared_to(weapon_point) < radius_squared:
		return _visible_capsule_crossing(weapon_points, weapon_point, centre - axis, centre + axis,
			radius_squared, toward_viewer, surface)
	return surface

static func _visible_capsule_crossing(weapon_points: PackedVector3Array, inside: Vector3,
		axis_start: Vector3, axis_end: Vector3, radius_squared: float, toward_viewer: Vector3,
		fallback: Vector3) -> Vector3:
	var visible_crossing := fallback
	var best_facing := 0.0
	for endpoint in weapon_points:
		var endpoint_axis := Geometry3D.get_closest_point_to_segment(endpoint, axis_start, axis_end)
		if endpoint.distance_squared_to(endpoint_axis) < radius_squared:
			continue
		var crossing := _bisect_capsule_crossing(endpoint, inside, axis_start, axis_end, radius_squared)
		if toward_viewer.is_zero_approx():
			return crossing
		# A crossing on the rear of the capsule can hide the entire initial burst.
		var surface_normal := (crossing - Geometry3D.get_closest_point_to_segment(crossing, axis_start, axis_end)).normalized()
		var facing := surface_normal.dot(toward_viewer)
		if facing > best_facing:
			best_facing = facing
			visible_crossing = crossing
	return visible_crossing

static func _bisect_capsule_crossing(outside: Vector3, inside: Vector3,
		axis_start: Vector3, axis_end: Vector3, radius_squared: float) -> Vector3:
	# The capsule is convex, so the two endpoints bracket one surface crossing.
	for iteration in 12:
		var midpoint := (outside + inside) * 0.5
		var axis_point := Geometry3D.get_closest_point_to_segment(midpoint, axis_start, axis_end)
		if midpoint.distance_squared_to(axis_point) < radius_squared:
			inside = midpoint
		else:
			outside = midpoint
	return (inside + outside) * 0.5

func _spark_slot(splash: bool) -> int:
	if not _replacement_phase:
		var preferred := _particles[_next]
		if preferred.age >= preferred.lifetime:
			return _next
		for offset in range(1, _pool_limit):
			var slot := (_next + offset) % _pool_limit
			var spark := _particles[slot]
			if spark.age >= spark.lifetime:
				return slot
		_rank_old_sparks()
	return _take_ranked_slot(splash)

func _rank_old_sparks() -> void:
	# Once full, the pool can only lose eligible slots until ages advance.
	_replacement_phase = true
	_replacement_slots.clear()
	for slot in _pool_limit:
		var spark := _particles[slot]
		if spark.age > 0.0:
			_replacement_slots.append(slot)
			_replacement_ranks[slot] = float(spark.peak_opacity < 1.0) + spark.age / spark.lifetime
	_replacement_slots.sort_custom(func(a: int, b: int) -> bool:
		return _replacement_ranks[a] < _replacement_ranks[b])

func _take_ranked_slot(splash: bool) -> int:
	if _replacement_slots.is_empty():
		return -1
	var chosen := _replacement_slots.size() - 1
	var best := _replacement_slots[chosen]
	# A live splash ranks ahead of every live direct hit.
	if splash and _particles[best].peak_opacity >= 1.0:
		return -1
	var rank := _replacement_ranks[best]
	# Equal ranks still follow the ring from the last allocated slot.
	var distance := posmod(best - _next, _pool_limit)
	for index in range(chosen - 1, -1, -1):
		var slot := _replacement_slots[index]
		if _replacement_ranks[slot] != rank:
			break
		var offset := posmod(slot - _next, _pool_limit)
		if offset < distance:
			chosen = index
			distance = offset
	return _replacement_slots.pop_at(chosen)

func _spawn_burst(point: Vector3, attack_direction: Vector3, punch_axis: Vector3, near_feet: bool,
		sweep_axis: Vector3, travel_damping: float, peak_opacity: float, splash_normal: Vector3,
		sparse_splash: bool, body_center: Vector3, body_capsule: Vector2, view: Basis, palette := 0) -> void:
	var angle := _random.randf_range(0.0, TAU)
	var bias := attack_direction.normalized() * 0.24 + sweep_axis * 0.82
	var speed := Vector2(2.0, 4.4)
	var lifetime := Vector2(0.15, 0.24)
	var length := Vector2(0.15, 0.26)
	var width := Vector2(0.045, 0.075)
	var compact_punch := not punch_axis.is_zero_approx()
	if compact_punch:
		bias = punch_axis.normalized() * 1.24
		speed = Vector2(1.9, 3.7)
		lifetime = Vector2(0.105, 0.16)
		length = Vector2(0.075, 0.14)
		width = Vector2(0.067, 0.105)
	var body_axis := Vector3.UP * body_capsule.y
	var axis_start := body_center - body_axis
	var axis_end := body_center + body_axis
	var body_radius_squared := body_capsule.x * body_capsule.x
	var heading := bias if not bias.is_zero_approx() else attack_direction
	# Keep the compact secondary splashes and the last free-moving fleck.
	var fan_count := mini(_sparks_per_contact - 2, Fan.REACH.size()) if peak_opacity == 1.0 else 0
	for i in _sparks_per_contact:
		var yaw := angle + TAU * float(i) / _sparks_per_contact + _random.randf_range(-0.17, 0.17)
		var outward := Vector3(cos(yaw), _random.randf_range(-0.42, 0.8), sin(yaw))
		if near_feet:
			outward.y = absf(outward.y)
		outward = (outward + bias).normalized()
		# Splash streaks start on the target surface. Keep them out of its body.
		if outward.dot(splash_normal) < 0.0:
			outward = outward.bounce(splash_normal)
		var velocity := outward * _random.randf_range(speed.x, speed.y)
		var life := _random.randf_range(lifetime.x, lifetime.y)
		var spark_length := _random.randf_range(length.x, length.y)
		var spark_width := _random.randf_range(width.x, width.y)
		var slot := _spark_slot(peak_opacity < 1.0)
		if slot < 0:
			continue
		var spark := _particles[slot]
		_next = (slot + 1) % _pool_limit
		spark.contact_point = point
		# Interleave near-contact streaks with the wider fan so the silhouette
		# stays readable when the glove or body hides part of the contact.
		var near_punch := compact_punch and i % 3 == 0
		var spawn_offset := 0.5 * spark_length + 0.045 if near_punch else 0.21
		var origin := point + outward * spawn_offset
		if body_capsule.x > 0.0:
			var nearest := Geometry3D.get_closest_point_to_segment(origin, axis_start, axis_end)
			var radial := origin - nearest
			if radial.length_squared() < body_radius_squared:
				# Bring buried seeds to the surface.
				var normal := radial.normalized()
				if normal.is_zero_approx():
					normal = (point - Geometry3D.get_closest_point_to_segment(point, axis_start, axis_end)).normalized()
				origin = nearest + normal * (body_capsule.x + SURFACE_CLEARANCE)
				# A short punch streak can sink back in before it becomes readable.
				# Keep the speed and let its existing outward or upward motion carry it clear.
				if compact_punch and velocity.dot(normal) < 0.0:
					var tangent := velocity.slide(normal).normalized()
					velocity = (normal if tangent.is_zero_approx() else tangent) * velocity.length()
		spark.origin = origin
		spark.velocity = velocity
		spark.age = 0.0
		# Keep a few streaks visible after the body flash fades in a small cleave.
		spark.lingering_tail = sparse_splash and i % 3 == 0
		spark.lifetime = life * (SPLASH_TAIL_LIFETIME_SCALE if spark.lingering_tail else 1.0)
		spark.peak_opacity = peak_opacity
		spark.travel_damping = travel_damping
		spark.length = spark_length
		spark.width = spark_width
		spark.burst_core = i == 0 and peak_opacity == 1.0
		spark.fan_ray = Vector3.ZERO
		if i > 0 and i <= fan_count:
			var ray := Fan.ray(heading, view, i - 1, sin(yaw))
			if near_feet and ray.y < 0.0:
				ray = ray.bounce(Vector3.UP)
			spark.fan_ray = ray * (0.58 if compact_punch else 1.0)
		spark.neon_palette = palette

func _process(delta: float) -> void:
	# The elapsed frame only advances streaks that were already displayed.
	var step := delta / duration_scale
	for spark in _particles:
		if spark.age < spark.lifetime:
			spark.age += step
	var display_time := float(_display_clock.call()) if not _pending.is_empty() and _display_clock.is_valid() else INF
	var viewport := get_viewport()
	var camera := viewport.get_camera_3d()
	var view := camera.global_basis.orthonormalized() if camera != null else Basis.IDENTITY
	_replacement_phase = false
	var pending_index := 0
	while pending_index < _pending.size():
		var contact := _pending[pending_index]
		if contact.sample_time > display_time + CONTACT_TIME_EPSILON:
			pending_index += 1
			continue
		var peak_opacity := SPLASH_PEAK_OPACITY if contact.splash else 1.0
		_spawn_burst(contact.point, contact.direction, contact.punch_axis, contact.near_feet, contact.sweep_axis,
			contact.travel_damping, peak_opacity, contact.splash_normal, contact.sparse_splash,
			contact.body_center, contact.body_capsule, view, contact.palette)
		_pending.remove_at(pending_index)
	var minimum_width := 0.0
	var minimum_core_size := 0.0
	if camera != null and camera.projection == Camera3D.PROJECTION_ORTHOGONAL:
		# Convert the logical viewport size to 3D render pixels, including canvas stretch.
		var render_size := viewport.get_visible_rect().size * viewport.get_stretch_transform().get_scale()
		var axis_pixels := render_size.y if camera.keep_aspect == Camera3D.KEEP_HEIGHT else render_size.x
		var render_pixels := maxf(1.0, axis_pixels * viewport.scaling_3d_scale)
		var meters_per_pixel := camera.size / render_pixels
		minimum_width = minf(NEON_STREAK_MAX_WIDTH, NEON_STREAK_MIN_PIXELS * meters_per_pixel)
		minimum_core_size = minf(NEON_CORE_MAX_SIZE, NEON_CORE_MIN_PIXELS * meters_per_pixel)
	var core_lift := Vector3.ZERO
	if _wall_box_count == 0 and minimum_core_size > NEON_CORE_SIZE * NEON_CORE_START_SCALE:
		# Pull the distant glow forward along the view axis to clear shallow body
		# overlap. Keep its projected position and the physical emitter anchor.
		var lift_weight := smoothstep(NEON_CORE_SIZE * NEON_CORE_START_SCALE, NEON_CORE_SIZE * 0.92, minimum_core_size)
		core_lift = view.z * NEON_CORE_MAX_DEPTH_LIFT * lift_weight
	var count := 0
	var bounds := AABB()
	var diagonal_squared := 0.0
	var world_to_local := global_transform.affine_inverse()
	var streak_scale := NEON_STREAK_SCALE if neon_combat else Vector2.ONE
	for spark in _particles:
		if spark.age >= spark.lifetime:
			continue
		var progress := spark.age / spark.lifetime
		var point: Vector3
		var basis: Basis
		var size := 1.0 - 0.58 * progress
		var core := spark.burst_core and _sparks_per_contact > 1
		if core:
			# Dedicate one of the direct hit's existing slots to the impact at its origin.
			point = spark.contact_point + core_lift
			var pulse_size := NEON_CORE_SIZE * lerpf(NEON_CORE_START_SCALE, 1.0, smoothstep(0.0, 0.28, progress))
			var core_size := maxf(pulse_size, minimum_core_size)
			basis = Basis(view.x * core_size, view.y * core_size, view.z)
		elif not spark.fan_ray.is_zero_approx():
			var span := Fan.span(spark.age, spark.lifetime, spark.fan_ray.length(), spark.length * size)
			var axis := spark.fan_ray.normalized()
			var projected := axis.slide(view.z)
			var up := projected.normalized() if not projected.is_zero_approx() else view.y
			var width := maxf(minf(0.24, minimum_width * 2.4), (spark.width + 0.075) * size)
			point = spark.contact_point + axis * span.x + core_lift
			basis = Basis(up.cross(view.z) * width, up * span.y * projected.length(), view.z)
		else:
			var distance_time := spark.age * (1.0 - spark.travel_damping * progress)
			point = spark.origin + spark.velocity * distance_time
			var up := spark.velocity.slide(view.z).normalized()
			if up.is_zero_approx():
				up = view.y
			var side := up.cross(view.z)
			var width := maxf(minimum_width, spark.width * size * streak_scale.x)
			basis = Basis(side * width, up * spark.length * size * streak_scale.y, view.z)
		diagonal_squared = maxf(diagonal_squared, basis.x.length_squared() + basis.y.length_squared())
		var local_point := world_to_local * point
		bounds = AABB(local_point, Vector3.ZERO) if count == 0 else bounds.expand(local_point)
		_streaks.set_instance_transform(count, Transform3D(basis, local_point))
		# A small offset retains precision in Compatibility multimeshes.
		var offset := point - spark.contact_point
		var effect_code := spark.neon_palette * 2 + int(core) + (16 if not spark.fan_ray.is_zero_approx() else 0)
		_streaks.set_instance_custom_data(count, Color(offset.x, offset.y, offset.z, float(effect_code)))
		var color := HOT.lerp(COOL, smoothstep(0.42 if spark.lingering_tail else 0.22, 1.0, progress))
		color.a = spark.peak_opacity * (1.0 - smoothstep(0.54 if spark.lingering_tail else 0.18, 1.0, progress))
		if core:
			color.a = 1.0 - smoothstep(0.04, 0.64, progress)
		_streaks.set_instance_color(count, color)
		count += 1
	# Supply bounds for the new burst before it becomes visible to the culler.
	_streaks.custom_aabb = bounds.grow(0.5 * sqrt(diagonal_squared) + 0.001) if count > 0 else AABB()
	_streaks.visible_instance_count = count
	set_process(count > 0 or not _pending.is_empty())

func clear() -> void:
	_pending.clear()
	for spark in _particles:
		spark.age = spark.lifetime
	_streaks.custom_aabb = AABB()
	_streaks.visible_instance_count = 0
	set_process(false)

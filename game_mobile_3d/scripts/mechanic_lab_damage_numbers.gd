extends MultiMeshInstance3D

const SHADER := preload("res://materials/mechanic_lab_damage_numbers.gdshader")
const BillboardSize := preload("res://scripts/mechanic_lab_billboard_size.gd")
const HealthBars := preload("res://scripts/mechanic_lab_health_bars.gd")
const DIGIT_SIZE := 32
const DIGIT_COUNT := 10
const DIGIT_ADVANCE := 24.5
const NUMBER_PIXEL_SIZE := 0.0144
const DIRECT_GLYPH_MIN_PIXELS := 12.0
const DIRECT_GLYPH_MAX_SCALE := 2.0
const NUMBER_DURATION := 0.68
const POP_DURATION := 0.11
const POP_START_SCALE := 0.85
const POP_SCALE_CHANGE := 0.28
const FADE_DURATION := 0.28
const DIRECT_DURATION := 1.48
const DIRECT_RISE_DURATION := 1.15
const DIRECT_RISE_HEIGHT := 2.65
const DIRECT_FADE_DURATION := 0.30
const INITIAL_CAPACITY := 64
const DIGIT_CACHE_CAPACITY := 64
# A full buffer upload is cheaper for bursts. Sparse hits can write just the live slots.
const BUFFER_UPLOAD_MIN_GLYPHS := 48
const INSTANCE_FLOATS := 16
const LAYOUT_CELL := 0.24
const DENSE_LAYOUT_MIN_LABELS := 8
const DENSE_LAYOUT_CELLS_PER_LABEL := 80
const DENSE_LAYOUT_MAX_CELLS := 2048
# Index each bar by its centre. Expand the query to find neighbouring bars
# that can reach into the number, then test the actual rectangles.
const BAR_LAYOUT_CELL := 1.2
# Cover rounding at cell boundaries before the exact rectangle test.
const BAR_QUERY_PADDING := Vector2(HealthBars.BAR_SIZE.x, HealthBars.BAR_SIZE.y * HealthBars.MAX_FOCUSED_HEIGHT_SCALE) \
	* 0.5 + Vector2(0.0001, 0.0001)
const LAYOUT_POP_SCALE := 1.16
const POP_TRAVEL := 1.0 - (1.0 - POP_DURATION / NUMBER_DURATION) ** 2
const DIRECT_POP_TRAVEL := 1.0 - (1.0 - POP_DURATION / DIRECT_RISE_DURATION) ** 3
# Bound the work on a simultaneous burst. All glyphs still draw.
const LAYOUT_LIMIT := 48
const DIRECT_POP_MIN_LABELS := 8
const DIRECT_POP_MAX_LABELS := 2
const POP_LAYOUT_TIMES := [0.0, 1.0 / 30.0, 2.0 / 30.0, 0.1]
const EXTRA_DIRECT_LANES := [Vector2(-0.55, 1.65), Vector2(0.55, 1.65), Vector2(0.0, 1.65)]
const OUTER_LAYOUT_LANES := [Vector2(-1.70, 0.75), Vector2(1.70, 0.75)]
const LAYOUT_STEPS := [
	Vector2.ZERO, Vector2(0, 1.15), Vector2(-1.15, 0), Vector2(1.15, 0),
	Vector2(-0.85, 1.15), Vector2(0.85, 1.15), Vector2(0, 2.05),
]

class DamageNumber:
	var ascii_digits: PackedByteArray
	var glyph_size: Vector2
	var glyph_scale := 1.0
	var layout_extent: Vector2
	var origin: Vector3
	var splash_anchor: Vector3
	var travel: Vector3
	var age := 0.0
	var splash := false
	var peak_opacity := 1.0
	var pending := true
	var centre: Vector3
	var depth: float
	var hit_order: int
	var layout_offset := Vector2.ZERO
	var layout_pending := true

	func update_extent(scale: float) -> void:
		glyph_size = Vector2(DIGIT_SIZE + DIGIT_ADVANCE * (ascii_digits.size() - 1), DIGIT_SIZE) * scale
		layout_extent = glyph_size * (0.5 * NUMBER_PIXEL_SIZE * LAYOUT_POP_SCALE) + Vector2(0.035, 0.035)

var health_bars: HealthBars
var _numbers: Array[DamageNumber] = []
var _visible_numbers: Array[DamageNumber] = []
var _instance_buffer := PackedFloat32Array()
var _next_hit_order := 0
var _available_numbers: Array[DamageNumber] = []
var _amount_digits: Dictionary[int, PackedByteArray] = {}

func setup(glyphs: Array[Texture2D]) -> void:
	var atlas := Image.create_empty(DIGIT_SIZE * DIGIT_COUNT, DIGIT_SIZE, false, Image.FORMAT_RGBA8)
	for i in DIGIT_COUNT:
		atlas.blit_rect(glyphs[i].get_image(), Rect2i(0, 0, DIGIT_SIZE, DIGIT_SIZE), Vector2i(i * DIGIT_SIZE, 0))
	var material := ShaderMaterial.new()
	material.shader = SHADER
	material.render_priority = 102
	material.set_shader_parameter("digits", ImageTexture.create_from_image(atlas))
	material_override = material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = DIGIT_SIZE * NUMBER_PIXEL_SIZE * DIRECT_GLYPH_MAX_SCALE
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * DIGIT_SIZE * NUMBER_PIXEL_SIZE
	multimesh = MultiMesh.new()
	multimesh.mesh = quad
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.instance_count = INITIAL_CAPACITY
	multimesh.visible_instance_count = 0

func add_number(amount: int, origin: Vector3, lateral: Vector3, splash := false, peak_opacity := 1.0,
		splash_anchor := Vector3.INF) -> void:
	var number: DamageNumber = DamageNumber.new() if _available_numbers.is_empty() else _available_numbers.pop_back()
	number.age = 0.0
	number.splash = splash
	number.splash_anchor = splash_anchor
	number.peak_opacity = peak_opacity
	number.pending = true
	number.layout_pending = true
	number.layout_offset = Vector2.ZERO
	number.hit_order = _next_hit_order
	_next_hit_order += 1
	var digits = _amount_digits.get(amount)
	if digits == null:
		digits = str(amount).to_ascii_buffer()
		if _amount_digits.size() < DIGIT_CACHE_CAPACITY:
			_amount_digits[amount] = digits
	number.ascii_digits = digits
	# The digit count stays fixed until this number returns to the pool.
	number.glyph_scale = 1.0
	number.update_extent(number.glyph_scale)
	number.origin = origin + lateral * 0.12
	number.travel = Vector3.UP * (0.74 if splash else DIRECT_RISE_HEIGHT) + lateral * 0.32
	_numbers.append(number)

func present(delta: float, player_popups: Node3D = null) -> void:
	if _numbers.is_empty():
		return
	var camera := get_viewport().get_camera_3d()
	var direct_scale := 0.0
	var glyph_count := 0
	var direct_glyph_count := 0
	var has_new_numbers := false
	for i in range(_numbers.size() - 1, -1, -1):
		var number := _numbers[i]
		# The first render delta can include time before this hit.
		if number.pending:
			number.pending = false
			has_new_numbers = true
		else:
			number.age += delta
		var duration := NUMBER_DURATION if number.splash else DIRECT_DURATION
		if number.age >= duration:
			_numbers.remove_at(i)
			if _available_numbers.size() < INITIAL_CAPACITY:
				_available_numbers.append(number)
		else:
			var count := number.ascii_digits.size()
			glyph_count += count
			if not number.splash:
				direct_glyph_count += count
				if direct_scale == 0.0:
					direct_scale = direct_glyph_scale(camera)
				# Only the lane is fixed at birth. Recompute from the camera
				# so returning to close range removes the distant size boost.
				if direct_scale != number.glyph_scale:
					number.glyph_scale = direct_scale
					number.update_extent(number.glyph_scale)
	if glyph_count == 0:
		multimesh.visible_instance_count = 0
		return
	var camera_side := camera.global_basis.x if camera != null else Vector3.RIGHT
	var camera_up := camera.global_basis.y if camera != null else Vector3.UP
	var camera_back := camera.global_basis.z if camera != null else Vector3.BACK
	var previous_depth := -INF
	var previous_hit_order := -1
	var needs_sort := false
	# Numbers from one hit share an age. Reuse each rise curve's last sample.
	var last_direct_age := -1.0
	var last_splash_age := -1.0
	var direct_weight := 0.0
	var splash_weight := 0.0
	for number in _numbers:
		# Let direct hits settle near the top of their arc before fading.
		var age := number.age
		if age == 0.0:
			number.centre = number.origin
		elif number.splash:
			if age != last_splash_age:
				last_splash_age = age
				splash_weight = Tween.interpolate_value(0.0, 1.0, age, NUMBER_DURATION, Tween.TRANS_QUAD, Tween.EASE_OUT)
			number.centre = number.origin + number.travel * splash_weight
		else:
			if age != last_direct_age:
				last_direct_age = age
				direct_weight = 1.0 if age >= DIRECT_RISE_DURATION else Tween.interpolate_value(
					0.0, 1.0, age, DIRECT_RISE_DURATION, Tween.TRANS_CUBIC, Tween.EASE_OUT)
			number.centre = number.origin + number.travel * direct_weight
		number.depth = number.centre.dot(camera_back)
		needs_sort = needs_sort or number.depth < previous_depth \
			or (number.depth == previous_depth and number.hit_order < previous_hit_order)
		previous_depth = number.depth
		previous_hit_order = number.hit_order
	# Sort far to near within each draw group, with later hits last at equal depth.
	if needs_sort:
		_numbers.sort_custom(func(a: DamageNumber, b: DamageNumber) -> bool:
			return a.depth < b.depth or (a.depth == b.depth and a.hit_order < b.hit_order))
	var player_bounds := _player_popup_bounds(player_popups, camera_side, camera_up)
	if has_new_numbers:
		if camera != null and camera.projection == Camera3D.PROJECTION_ORTHOGONAL:
			# Reserve room for a burst during the next few wheel steps. Keep
			# the actual footprint for drawing, culling and player protection.
			var reserve := 1.0
			if _numbers.size() >= DENSE_LAYOUT_MIN_LABELS and direct_scale == 1.0:
				var pixels := BillboardSize.orthographic_height(camera, DIGIT_SIZE * NUMBER_PIXEL_SIZE)
				if pixels > 0.0:
					reserve = clampf(2.0 * DIRECT_GLYPH_MIN_PIXELS / pixels, 1.0, DIRECT_GLYPH_MAX_SCALE)
			if reserve > 1.0:
				for number in _numbers:
					if number.layout_pending and not number.splash:
						number.update_extent(reserve)
			_place_new_numbers(camera, camera_side, camera_up, player_bounds)
			if reserve > 1.0:
				for number in _numbers:
					if not number.splash:
						number.update_extent(number.glyph_scale)
		elif _numbers.size() == 1:
			_numbers[0].layout_pending = false
	# Keep timing, placement and depth order independent of zoom. Cull only
	# the upload, with room for the entire billboard at peak pop scale.
	var draw_numbers := _numbers
	if camera != null and camera.projection == Camera3D.PROJECTION_ORTHOGONAL \
			and camera.size <= HealthBars.CULL_MAX_CAMERA_SIZE and _numbers.size() >= DENSE_LAYOUT_MIN_LABELS:
		var limits := camera.get_camera_projection().get_viewport_half_extents()
		var view := camera.get_camera_transform().affine_inverse()
		_visible_numbers.clear()
		for number in _numbers:
			var projected := view * number.centre
			var point := Vector2(projected.x, projected.y) + number.layout_offset
			var reach := limits + number.layout_extent
			if absf(point.x) <= reach.x and absf(point.y) <= reach.y:
				_visible_numbers.append(number)
			else:
				glyph_count -= number.ascii_digits.size()
				if not number.splash:
					direct_glyph_count -= number.ascii_digits.size()
		if glyph_count == 0:
			multimesh.visible_instance_count = 0
			return
		draw_numbers = _visible_numbers
	if glyph_count > multimesh.instance_count:
		multimesh.instance_count = nearest_po2(glyph_count)
	var upload_buffer := glyph_count >= BUFFER_UPLOAD_MIN_GLYPHS
	if upload_buffer:
		_instance_buffer.resize(multimesh.instance_count * INSTANCE_FLOATS)
	# Emit splash glyphs before primary hits in the same instance batch.
	var splash_slot := 0
	var direct_slot := glyph_count - direct_glyph_count
	var local_from_world := global_transform.affine_inverse()
	var last_scale_age := -1.0
	var scale := POP_START_SCALE
	for number in draw_numbers:
		if number.age != last_scale_age:
			last_scale_age = number.age
			scale = _number_scale(number.age)
		var duration := NUMBER_DURATION if number.splash else DIRECT_DURATION
		var fade_duration := FADE_DURATION if number.splash else DIRECT_FADE_DURATION
		var alpha := number.peak_opacity * minf(1.0, (duration - number.age) / fade_duration)
		var centre := number.centre + camera_side * number.layout_offset.x + camera_up * number.layout_offset.y
		if not player_bounds.is_empty():
			var point := Vector2(centre.dot(camera_side), centre.dot(camera_up))
			var extent := number.layout_extent * (scale / LAYOUT_POP_SCALE)
			alpha *= _opacity_near_player_popup(Rect2(point - extent, extent * 2.0), player_bounds)
		var glyph_scale := scale * number.glyph_scale
		var spacing := camera_side * (DIGIT_ADVANCE * NUMBER_PIXEL_SIZE * glyph_scale)
		var digits := number.ascii_digits
		var middle := (digits.size() - 1) * 0.5
		var slot := splash_slot if number.splash else direct_slot
		for i in digits.size():
			var origin := centre + spacing * (i - middle)
			var point := local_from_world * origin
			var digit := digits[i] - 48
			if upload_buffer:
				# MultiMesh stores three row-major transform rows, then four custom floats.
				var offset := slot * INSTANCE_FLOATS
				_instance_buffer[offset] = glyph_scale
				_instance_buffer[offset + 3] = point.x
				_instance_buffer[offset + 5] = glyph_scale
				_instance_buffer[offset + 7] = point.y
				_instance_buffer[offset + 10] = glyph_scale
				_instance_buffer[offset + 11] = point.z
				_instance_buffer[offset + 12] = digit
				_instance_buffer[offset + 13] = alpha
			else:
				multimesh.set_instance_transform(slot, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * glyph_scale), point))
				multimesh.set_instance_custom_data(slot, Color(digit, alpha, 0.0, 0.0))
			slot += 1
		if number.splash:
			splash_slot = slot
		else:
			direct_slot = slot
	if upload_buffer:
		multimesh.buffer = _instance_buffer
	multimesh.visible_instance_count = glyph_count
	_visible_numbers.clear()

static func direct_glyph_scale(camera: Camera3D) -> float:
	var pixels := BillboardSize.orthographic_height(camera, DIGIT_SIZE * NUMBER_PIXEL_SIZE)
	if pixels <= 0.0:
		return 1.0
	return clampf(DIRECT_GLYPH_MIN_PIXELS / pixels, 1.0, DIRECT_GLYPH_MAX_SCALE)

func _player_popup_bounds(popups: Node3D, side: Vector3, up: Vector3) -> Array[Rect2]:
	var bounds: Array[Rect2] = []
	if popups == null:
		return bounds
	for popup: Node3D in popups.get_children():
		if popup.is_queued_for_deletion():
			continue
		var glyph := popup.get_child(0) as Sprite3D
		# Release the overlap mask gradually as the red number fades.
		var weight := smoothstep(0.12, 0.85, glyph.modulate.a)
		if weight <= 0.0:
			continue
		var centre := Vector2(popup.global_position.dot(side), popup.global_position.dot(up))
		var width := DIGIT_SIZE + (popup.get_child_count() - 1) * DIGIT_ADVANCE
		var extent := Vector2(width * popup.scale.x, DIGIT_SIZE * popup.scale.y) * (glyph.pixel_size * weight * 0.5)
		bounds.append(Rect2(centre - extent, extent * 2.0).grow(0.055 * weight))
	return bounds

static func _opacity_near_player_popup(bounds: Rect2, player_bounds: Array[Rect2]) -> float:
	# Yield only where incoming and outgoing feedback cross.
	var overlap := 0.0
	for popup in player_bounds:
		overlap = maxf(overlap, bounds.intersection(popup).get_area())
	return lerpf(1.0, 0.14, smoothstep(0.01, 0.30, overlap / bounds.get_area()))

func _place_new_numbers(camera: Camera3D, side: Vector3, up: Vector3, player_bounds: Array[Rect2] = []) -> void:
	var bar_cells := _damage_bar_cells(side, up)
	# Reserve incoming damage at birth. Split at cell edges so even wide
	# multi-digit popups contribute their overlap area only once.
	# Outgoing numbers rise faster than red player damage. Leave room below
	# the latter during launch, with a longer corridor for multi-target bursts.
	var clearance := 0.0
	if not player_bounds.is_empty():
		for number in _numbers:
			if number.layout_pending and number.splash:
				clearance = 1.3
				break
	for red in player_bounds:
		var popup := red if clearance == 0.0 else red.grow_individual(0.0, clearance, 0.0, 0.0)
		var first := Vector2i((popup.position / BAR_LAYOUT_CELL).floor())
		var end_cell := Vector2i((popup.end / BAR_LAYOUT_CELL).ceil())
		for y in range(first.y, end_cell.y):
			for x in range(first.x, end_cell.x):
				var key := (y << 16) + x
				var tile := Rect2(Vector2(x, y) * BAR_LAYOUT_CELL, Vector2.ONE * BAR_LAYOUT_CELL)
				if not bar_cells.has(key):
					bar_cells[key] = []
				bar_cells[key].append(popup.intersection(tile))
	var steps := LAYOUT_STEPS
	if not bar_cells.is_empty():
		steps = LAYOUT_STEPS.duplicate()
		steps.insert(1, Vector2(0.0, 0.52))
	var occupied := {}
	var new_direct := PackedInt32Array()
	var new_direct_ranges: Array[Rect2] = []
	var indices := _layout_indices()
	var view_ranges: Dictionary[int, Rect2] = {}
	var viewport_plane := Rect2()
	var enlarged_direct := 0
	var incoming_direct := 0
	for index in indices:
		var number := _numbers[index]
		if not number.splash:
			incoming_direct += 1
			enlarged_direct += int(number.glyph_scale > 1.0)
			view_ranges[index] = _direct_pop_view_range(number, camera, side, number.layout_extent)
		elif number.splash_anchor.is_finite():
			if not viewport_plane.has_area():
				viewport_plane = _viewport_in_camera_plane(camera, side, up)
			var edge_range := _splash_pop_view_range(number, camera, side, up, viewport_plane)
			if edge_range.has_area():
				view_ranges[index] = edge_range
	if _numbers.size() == 1 and _numbers[0].splash and bar_cells.is_empty() and view_ranges.is_empty():
		_numbers[0].layout_pending = false
		return
	var direct_steps := steps
	if enlarged_direct > 1 or incoming_direct >= DENSE_LAYOUT_MIN_LABELS:
		# The horizontal reach is capped. When wide hits stack vertically,
		# leave one full peak height above the 1.15 row for the top label.
		direct_steps = steps.duplicate()
		direct_steps[-1] = Vector2(0, 2.15)
	# A blast can land before zooming out. Its labels keep their birth
	# lanes, so offer extra room even when they start at regular scale.
	if incoming_direct >= DENSE_LAYOUT_MIN_LABELS:
		# Fit multi-digit values first. Single digits can use the gaps.
		var wide := PackedInt32Array()
		var narrow := PackedInt32Array()
		for index in indices:
			var label := _numbers[index]
			if not label.splash and label.ascii_digits.size() > 1:
				wide.append(index)
			else:
				narrow.append(index)
		wide.append_array(narrow)
		indices = wide
		direct_steps.append_array([
			Vector2(-1.4, 2.15), Vector2(1.4, 2.15),
			Vector2(-2.0, 0.65), Vector2(2.0, 0.65),
			Vector2(-2.0, 1.65), Vector2(2.0, 1.65),
			Vector2(0, 3.15), Vector2(-1.25, 3.15), Vector2(1.25, 3.15),
		])
	var dense_bounds := _dense_layout_bounds(side, up, direct_steps, indices, view_ranges)
	var dense_counts := PackedInt32Array()
	if dense_bounds.has_area():
		dense_counts.resize(dense_bounds.size.x * dense_bounds.size.y)
	# Reserve the numbers already on screen. Layout happens at birth so
	# an older number continues to float without snapping to a new lane.
	var pending_count := 0
	var direct_count := 0
	for number in _numbers:
		direct_count += int(not number.splash and number.age < DIRECT_DURATION - 0.25 * DIRECT_FADE_DURATION)
		if number.layout_pending:
			pending_count += 1
			number.layout_pending = false
			continue
		var centre := Vector2(number.centre.dot(side), number.centre.dot(up))
		_measure_cells(occupied, centre + number.layout_offset, number.layout_extent, true, dense_counts, dense_bounds)
	for index in indices:
		var number := _numbers[index]
		var centre := Vector2(number.centre.dot(side), number.centre.dot(up))
		var extent := number.layout_extent
		var view_range: Rect2 = view_ranges.get(index, Rect2())
		var fits_view := view_range.has_area()
		var reach := Vector2(minf(extent.x * 2.0, 1.0), extent.y * 2.0)
		var pop_travel := POP_TRAVEL if number.splash else DIRECT_POP_TRAVEL
		var travel := Vector2(number.travel.dot(side), number.travel.dot(up)) * pop_travel
		var best_blocked := true
		var best := 0x7fffffff
		var visited := PackedVector2Array()
		var lanes := direct_steps if not number.splash else steps
		if number.splash and fits_view and not bar_cells.is_empty():
			lanes = steps + OUTER_LAYOUT_LANES
		for step: Vector2 in lanes:
			var offset := step * reach
			if fits_view:
				offset = offset.clamp(view_range.position, view_range.end)
				if visited.has(offset):
					continue
				visited.append(offset)
			var point := centre + offset
			# Once a lane clears the bars, a tie or worse cannot replace it.
			# Reject those lanes before building and querying the swept rect.
			var score := 0
			if not best_blocked:
				score = _measure_cells(occupied, point, extent, false, dense_counts, dense_bounds, best)
				if score >= best:
					continue
			var blocked := false
			if not bar_cells.is_empty():
				var face := Rect2(point - extent, extent * 2.0)
				var during_pop := face.merge(Rect2(face.position + travel, face.size))
				blocked = _hits_bar(bar_cells, during_pop)
			if best_blocked:
				# A first clear lane wins even against a blocked zero. Its full
				# score becomes the limit for subsequent clear lanes.
				var limit := best if blocked else 0x7fffffff
				if limit == 0:
					continue
				score = _measure_cells(occupied, point, extent, false, dense_counts, dense_bounds, limit)
				if score >= limit:
					continue
			elif blocked:
				continue
			best = score
			best_blocked = blocked
			number.layout_offset = offset
			if not blocked and score == 0:
				break
		_measure_cells(occupied, centre + number.layout_offset, extent, true, dense_counts, dense_bounds)
		# Consecutive direct hits can cross during the pop even in a sparse scene.
		if not number.splash and (direct_count > 1 or _numbers.size() >= DIRECT_POP_MIN_LABELS) \
				and new_direct.size() < DIRECT_POP_MAX_LABELS:
			new_direct.append(index)
			new_direct_ranges.append(view_range)
	var pop_frames: Array[Array] = []
	if new_direct.size() > 1:
		pop_frames = _project_pop_frames(side, up, new_direct)
	for i in new_direct.size():
		var index := new_direct[i]
		_refine_direct_pop(_numbers[index], index, side, up, direct_steps, bar_cells, pending_count > LAYOUT_LIMIT,
			pop_frames, new_direct_ranges[i])

static func _viewport_in_camera_plane(camera: Camera3D, side: Vector3, up: Vector3) -> Rect2:
	var viewport := camera.get_viewport().get_visible_rect()
	var top_left := camera.project_position(viewport.position, camera.near)
	var bottom_right := camera.project_position(viewport.end, camera.near)
	return Rect2(Vector2(top_left.dot(side), bottom_right.dot(up)),
		Vector2((bottom_right - top_left).dot(side), (top_left - bottom_right).dot(up)))

static func _splash_pop_view_range(number: DamageNumber, camera: Camera3D, side: Vector3, up: Vector3,
		viewport: Rect2) -> Rect2:
	var extent := number.layout_extent
	var centre := Vector2(number.centre.dot(side), number.centre.dot(up))
	var travel := Vector2(number.travel.dot(side), number.travel.dot(up)) * POP_TRAVEL
	var face := Rect2(centre - extent, extent * 2.0)
	var sweep := face.merge(Rect2(face.position + travel, face.size))
	if viewport.encloses(sweep):
		return Rect2()
	# Keep the popup near its hit. Never pull a distant source into the frame.
	var anchor := Vector2(number.splash_anchor.dot(side), number.splash_anchor.dot(up))
	if not viewport.has_point(anchor) or camera.is_position_behind(number.splash_anchor):
		return Rect2()
	# Allow a wider move to either side of a bar, while limiting vertical correction.
	var limit := Vector2(extent.x * 3.4, extent.y * 2.0)
	var allowed := Rect2(viewport.position - sweep.position, viewport.size - sweep.size)
	if not allowed.has_area():
		return Rect2()
	return allowed.intersection(Rect2(-limit, limit * 2.0))

func _direct_pop_view_range(number: DamageNumber, camera: Camera3D, side: Vector3, extent: Vector2) -> Rect2:
	if camera.is_position_behind(number.centre):
		return Rect2()
	var viewport := camera.get_viewport().get_visible_rect()
	var start := camera.unproject_position(number.centre)
	var pixels_per_unit := camera.unproject_position(number.centre + side).x - start.x
	var half_size := extent * pixels_per_unit
	if not viewport.intersects(Rect2(start - half_size, half_size * 2.0)):
		return Rect2()
	# The number stays in one lane while it rises. Fit its initial sweep
	# using the peak glyph size, then let the rest of its flight play out.
	var finish := camera.unproject_position(_number_position(number, number.age + POP_LAYOUT_TIMES.back()))
	var low := start.min(finish) - half_size
	var high := start.max(finish) + half_size
	# Moving up in the camera's plane moves toward smaller pixel Y.
	var min_offset := Vector2(viewport.position.x - low.x, high.y - viewport.end.y) / pixels_per_unit
	var max_offset := Vector2(viewport.end.x - high.x, low.y - viewport.position.y) / pixels_per_unit
	return Rect2(min_offset, max_offset - min_offset)

func _project_pop_frames(side: Vector3, up: Vector3, direct_indices: PackedInt32Array) -> Array[Array]:
	# Project the shared flight paths once. Apply each peer's latest lane
	# afterwards so the second direct hit avoids the first refined lane.
	var pop_frames: Array[Array] = []
	for time: float in POP_LAYOUT_TIMES:
		var fresh_sample := _sample_fresh_pop(time)
		var footprints: Array[Rect2] = []
		footprints.resize(_numbers.size())
		for i in _numbers.size():
			var peer := _numbers[i]
			var end := NUMBER_DURATION - 0.25 * FADE_DURATION if peer.splash else DIRECT_DURATION - 0.25 * DIRECT_FADE_DURATION
			if peer.age + time < end or i in direct_indices:
				footprints[i] = _pop_footprint(peer, side, up, time, fresh_sample)
		pop_frames.append(footprints)
	return pop_frames

func _layout_indices() -> PackedInt32Array:
	# Keep near-to-far placement order. Reserve room for the same direct
	# numbers that can receive pop refinement when a burst exceeds the cap.
	var indices := PackedInt32Array()
	var direct_count := 0
	for index in range(_numbers.size() - 1, -1, -1):
		var number := _numbers[index]
		if not number.layout_pending:
			continue
		if indices.size() == LAYOUT_LIMIT:
			if number.splash:
				continue
			for selected in range(indices.size() - 1, -1, -1):
				if _numbers[indices[selected]].splash:
					indices.remove_at(selected)
					break
		indices.append(index)
		direct_count += int(not number.splash)
		if indices.size() == LAYOUT_LIMIT and direct_count >= DIRECT_POP_MAX_LABELS:
			break
	return indices

func _refine_direct_pop(number: DamageNumber, index: int, side: Vector3, up: Vector3,
		steps: Array, bar_cells: Dictionary, overflow: bool, pop_frames: Array[Array], view_range: Rect2) -> void:
	# Price the actual labels during the pop. A fast-rising direct number
	# can enter an occupied spot even when its birth position is clear.
	var extent := number.layout_extent
	var reach := Vector2(minf(extent.x * 2.0, 1.0), extent.y * 2.0)
	var offsets := PackedVector2Array()
	var offset_bounds := Rect2(number.layout_offset, Vector2.ZERO)
	var lanes := steps + EXTRA_DIRECT_LANES
	if overflow:
		_append_visible_outer_lanes(lanes, number, side, up, extent, reach)
	var fits_view := view_range.has_area()
	for step: Vector2 in lanes:
		var offset := step * reach
		if fits_view:
			offset = offset.clamp(view_range.position, view_range.end)
		if offset == number.layout_offset or offsets.has(offset):
			continue
		offsets.append(offset)
		offset_bounds = offset_bounds.expand(offset)
	var samples: Array[Rect2] = []
	var occupied: Array[Array] = []
	var shared_footprints := not pop_frames.is_empty()
	for frame in POP_LAYOUT_TIMES.size():
		var time: float = POP_LAYOUT_TIMES[frame]
		var footprints: Array = pop_frames[frame] if shared_footprints else []
		var fresh_sample: PackedFloat64Array
		if not shared_footprints:
			fresh_sample = _sample_fresh_pop(time)
		var bounds: Rect2 = footprints[index] if shared_footprints else _pop_footprint(number, side, up, time, fresh_sample)
		samples.append(bounds)
		var search := Rect2(bounds.position + offset_bounds.position, bounds.size + offset_bounds.size)
		var others: Array[Rect2] = []
		for i in _numbers.size():
			if i == index:
				continue
			var peer := _numbers[i]
			var end := NUMBER_DURATION - 0.25 * FADE_DURATION if peer.splash else DIRECT_DURATION - 0.25 * DIRECT_FADE_DURATION
			if peer.age + time >= end:
				continue
			var projected: Rect2 = footprints[i] if shared_footprints else _pop_footprint(peer, side, up, time, fresh_sample)
			projected.position += peer.layout_offset
			if search.intersects(projected):
				others.append(projected)
		occupied.append(others)
	var best_offset := number.layout_offset
	var best := _pop_cost(samples, occupied, bar_cells, best_offset)
	if best < 0.15:
		return
	for offset in offsets:
		var cost := _pop_cost(samples, occupied, bar_cells, offset, best)
		if cost + 0.01 < best:
			best = cost
			best_offset = offset
	number.layout_offset = best_offset

func _append_visible_outer_lanes(lanes: Array, number: DamageNumber, side: Vector3, up: Vector3,
		extent: Vector2, reach: Vector2) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var viewport := get_viewport().get_visible_rect()
	var finish := _number_position(number, number.age + POP_LAYOUT_TIMES.back())
	# Use the maximum pop extent along the sweep to keep wider lanes on screen.
	var corner := side * extent.x - up * extent.y
	for lane: Vector2 in OUTER_LAYOUT_LANES:
		var shift := side * lane.x * reach.x + up * lane.y * reach.y
		var first := Rect2(camera.unproject_position(number.centre + shift - corner), Vector2.ZERO)
		first = first.expand(camera.unproject_position(number.centre + shift + corner))
		first = first.expand(camera.unproject_position(finish + shift - corner))
		first = first.expand(camera.unproject_position(finish + shift + corner))
		if viewport.encloses(first):
			lanes.append(lane)

static func _number_scale(age: float) -> float:
	if age >= POP_DURATION:
		return POP_START_SCALE + POP_SCALE_CHANGE
	return Tween.interpolate_value(POP_START_SCALE, POP_SCALE_CHANGE, age, POP_DURATION, Tween.TRANS_BACK, Tween.EASE_OUT)

static func _number_position(number: DamageNumber, age: float) -> Vector3:
	if age == 0.0:
		return number.origin
	var rise_duration := NUMBER_DURATION if number.splash else DIRECT_RISE_DURATION
	if age >= rise_duration:
		return number.origin + number.travel
	var transition := Tween.TRANS_QUAD if number.splash else Tween.TRANS_CUBIC
	var motion: Vector3 = Tween.interpolate_value(Vector3.ZERO, number.travel,
		age, rise_duration, transition, Tween.EASE_OUT)
	return number.origin + motion

static func _sample_fresh_pop(time: float) -> PackedFloat64Array:
	# Numbers born together have age zero and share the same scale and travel curves.
	var splash_weight: float = Tween.interpolate_value(
		0.0, 1.0, time, NUMBER_DURATION, Tween.TRANS_QUAD, Tween.EASE_OUT)
	var direct_weight: float = Tween.interpolate_value(
		0.0, 1.0, time, DIRECT_RISE_DURATION, Tween.TRANS_CUBIC, Tween.EASE_OUT)
	return PackedFloat64Array([_number_scale(time), splash_weight, direct_weight])

func _pop_footprint(number: DamageNumber, side: Vector3, up: Vector3, elapsed: float,
		fresh_sample: PackedFloat64Array) -> Rect2:
	var age := number.age + elapsed
	var point: Vector3
	var scale: float
	if number.age == 0.0:
		var weight := fresh_sample[1] if number.splash else fresh_sample[2]
		point = number.origin + number.travel * weight
		scale = fresh_sample[0]
	else:
		point = _number_position(number, age)
		scale = _number_scale(age)
	var centre := Vector2(point.dot(side), point.dot(up))
	var size := number.glyph_size * NUMBER_PIXEL_SIZE * scale
	return Rect2(centre - 0.5 * size, size)

func _pop_cost(samples: Array[Rect2], occupied: Array[Array], bar_cells: Dictionary, offset: Vector2, limit := INF) -> float:
	# Favor nearby lanes and penalize overlap between numbers more than overlap with a bar.
	var result := offset.length_squared() * 0.035
	for i in samples.size():
		var bounds := samples[i]
		bounds.position += offset
		var area := bounds.get_area()
		if area <= 0.0:
			continue
		var overlap := 0.0
		for rect: Rect2 in occupied[i]:
			overlap += rect.intersection(bounds).get_area()
		result += (overlap * 3.0 + _bar_overlap(bar_cells, bounds)) / area
		if result >= limit:
			break
	return result

static func _bar_overlap(cells: Dictionary, bounds: Rect2) -> float:
	var overlap := 0.0
	var first := Vector2i(((bounds.position - BAR_QUERY_PADDING) / BAR_LAYOUT_CELL).floor())
	var last := Vector2i(((bounds.end + BAR_QUERY_PADDING) / BAR_LAYOUT_CELL).floor())
	for y in range(first.y, last.y + 1):
		var row := y << 16
		for x in range(first.x, last.x + 1):
			var bars: Variant = cells.get(row + x)
			if bars == null:
				continue
			for bar: Rect2 in bars:
				overlap += bar.intersection(bounds).get_area()
	return overlap

func _dense_layout_bounds(side: Vector3, up: Vector3, steps: Array, indices: PackedInt32Array,
		view_ranges: Dictionary[int, Rect2]) -> Rect2i:
	# All live labels reserve cells, even on a small follow-up hit. Size the
	# budget for that work, but only cover lanes the new labels can query.
	if indices.is_empty() or _numbers.size() < DENSE_LAYOUT_MIN_LABELS:
		return Rect2i()
	var grid_limit := mini(DENSE_LAYOUT_MAX_CELLS, _numbers.size() * DENSE_LAYOUT_CELLS_PER_LABEL)
	var lower := Vector2(INF, INF)
	var upper := -lower
	var extent := Vector2.ZERO
	for i in indices:
		var number := _numbers[i]
		var point := Vector2(number.centre.dot(side), number.centre.dot(up))
		lower = lower.min(point)
		upper = upper.max(point)
		var span := (upper - lower) / LAYOUT_CELL + Vector2.ONE
		if span.x * span.y > grid_limit:
			return Rect2i()
		extent = extent.max(number.layout_extent)
	var reach := Vector2(minf(extent.x * 2.0, 1.0), extent.y * 2.0)
	var min_step := Vector2.ZERO
	var max_step := Vector2.ZERO
	for step: Vector2 in steps:
		min_step = min_step.min(step)
		max_step = max_step.max(step)
	var first_corner := lower + min_step * reach - extent
	var last_corner := upper + max_step * reach + extent
	# Keeping a direct number on screen can move it past the usual lane bounds.
	for index in view_ranges:
		var view_range := view_ranges[index]
		if not view_range.has_area():
			continue
		var number := _numbers[index]
		var point := Vector2(number.centre.dot(side), number.centre.dot(up))
		var half_size := number.layout_extent
		if number.splash:
			first_corner = first_corner.min(point + view_range.position - half_size)
			last_corner = last_corner.max(point + view_range.end + half_size)
			continue
		var lane_scale := Vector2(minf(half_size.x * 2.0, 1.0), half_size.y * 2.0)
		var first_lane := (min_step * lane_scale).clamp(view_range.position, view_range.end)
		var last_lane := (max_step * lane_scale).clamp(view_range.position, view_range.end)
		first_corner = first_corner.min(point + first_lane - half_size)
		last_corner = last_corner.max(point + last_lane + half_size)
	var first := Vector2i((first_corner / LAYOUT_CELL).floor()) - Vector2i.ONE
	var last := Vector2i((last_corner / LAYOUT_CELL).floor()) + Vector2i.ONE
	var size := last - first + Vector2i.ONE
	return Rect2i(first, size) if size.x * size.y <= grid_limit else Rect2i()

func _damage_bar_cells(side: Vector3, up: Vector3) -> Dictionary:
	var cells := {}
	if health_bars == null:
		return cells
	var focused_index := health_bars.focused_layout_index()
	var positions := health_bars.positions_for_damage_layout()
	for index in positions.size():
		var point := positions[index]
		var size := HealthBars.BAR_SIZE
		if index == focused_index:
			size.y *= health_bars.focused_height_scale
		var centre := Vector2(point.dot(side), point.dot(up))
		var coordinate := Vector2i((centre / BAR_LAYOUT_CELL).floor())
		var cell := (coordinate.y << 16) + coordinate.x
		if not cells.has(cell):
			cells[cell] = []
		cells[cell].append(Rect2(centre - size * 0.5, size))
	return cells

static func _hits_bar(cells: Dictionary, bounds: Rect2) -> bool:
	# In a dense group, the cell behind the popup usually rules the lane
	# out. Only expand to neighbouring cells when that first test misses.
	var centre := Vector2i((bounds.get_center() / BAR_LAYOUT_CELL).floor())
	var centre_cell := (centre.y << 16) + centre.x
	var local: Variant = cells.get(centre_cell)
	if local != null:
		for bar: Rect2 in local:
			if bar.intersects(bounds):
				return true
	var first := Vector2i(((bounds.position - BAR_QUERY_PADDING) / BAR_LAYOUT_CELL).floor())
	var last := Vector2i(((bounds.end + BAR_QUERY_PADDING) / BAR_LAYOUT_CELL).floor())
	for y in range(first.y, last.y + 1):
		var row := y << 16
		for x in range(first.x, last.x + 1):
			if row + x == centre_cell:
				continue
			var bars: Variant = cells.get(row + x)
			if bars == null:
				continue
			for bar: Rect2 in bars:
				if bar.intersects(bounds):
					return true
	return false

func _measure_cells(occupied: Dictionary, centre: Vector2, extent: Vector2, reserve: bool,
		dense_counts: PackedInt32Array, dense_bounds: Rect2i, limit := 0x7fffffff) -> int:
	var first := Vector2i(((centre - extent) / LAYOUT_CELL).floor())
	var last := Vector2i(((centre + extent) / LAYOUT_CELL).floor())
	var score := 0
	if dense_bounds.has_area():
		# Old labels can be outside the search area. Reserve only the cells
		# the new labels can score, including any part of an old label inside.
		var from := first.max(dense_bounds.position) - dense_bounds.position
		var to := (last + Vector2i.ONE).min(dense_bounds.end) - dense_bounds.position
		for y in range(from.y, to.y):
			var row := y * dense_bounds.size.x
			if reserve:
				for slot in range(row + from.x, row + to.x):
					dense_counts[slot] += 1
			else:
				for slot in range(row + from.x, row + to.x):
					score += dense_counts[slot]
				if score >= limit:
					break
		return score
	for y in range(first.y, last.y + 1):
		# One row spans far more cells than the Lab stage.
		var row := y << 16
		if reserve:
			for x in range(first.x, last.x + 1):
				var cell := row + x
				occupied[cell] = occupied.get(cell, 0) + 1
		else:
			for x in range(first.x, last.x + 1):
				score += int(occupied.get(row + x, 0))
			if score >= limit:
				break
	return score

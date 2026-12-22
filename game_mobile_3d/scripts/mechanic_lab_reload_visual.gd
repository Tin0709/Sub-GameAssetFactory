extends Node3D
## Visual-only handoff for the Lab's existing 114-frame third-person clip.
## Half-open triangle ranges obtained from the artist's vertex groups and
## checked against the SHA-pinned GLBs. No new external meshes or materials.
const GROUPS := {
	"Copper": [2628, 1588, 1984],
	"Birch": [1664, 372, 508, 1616, 1664],
	"Moss": [2364, 1044, 1072, 2268, 2316],
	"Slate": [2048, 336, 464, 2024, 2048],
}
const START := 0.34
const RELEASE := 0.426
const RETURN := 0.555
const FADE := 0.36

class Parts:
	var original: Mesh
	var body: ArrayMesh
	var insert: ArrayMesh
	var pivot: Vector3

var _cache := {}
var _parts: Parts
var _mount: MeshInstance3D
var _presenter: Node
var _index: int
var _hand: int
var _old := MeshInstance3D.new()
var _new := MeshInstance3D.new()
var _phase := 0.0
var _previous := 0.0
var _held_phase := -1.0
var _held_pose: Transform3D
var _drop_age := -1.0
var _fall_speed := 1.45
var _drop_pose: Transform3D
const DROP_CLEARANCE := 0.09
var _drop_center: Vector3
var _drop_axis: Vector3
var _carrier: CharacterBody3D
var _carry_velocity := Vector3.ZERO
const CARRY_DRAG := 9.0
var _drop_bounds: Array[AABB] = []

func setup(actor: Node, mount: MeshInstance3D, index: int) -> void:
	_carrier = actor
	_mount = mount
	_presenter = actor.render_presenter
	_index = index
	_hand = actor.skeleton.find_bone("J_L_Hand")
	process_priority = actor.process_priority + 3
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for item in [_old, _new]:
		add_child(item)
		item.hide()
	set_process(false)

func _surface(arrays: Array, indices: PackedInt32Array, material: Material) -> ArrayMesh:
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, material)
	return mesh

func _split(source: Mesh, ranges: Array) -> Parts:
	var arrays := source.surface_get_arrays(0)
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	if indices.size() != 3 * ranges[0]:
		push_warning("Field Set mesh layout changed. Keeping the original animation.")
		return null
	var body := PackedInt32Array()
	var piece := PackedInt32Array()
	var cursor := 0
	for i in range(1, ranges.size(), 2):
		body.append_array(indices.slice(cursor, ranges[i] * 3))
		cursor = ranges[i+1] * 3
		piece.append_array(indices.slice(ranges[i] * 3, cursor))
	body.append_array(indices.slice(cursor))
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var bounds := AABB(vertices[piece[0]], Vector3.ZERO)
	for i in piece:
		bounds = bounds.expand(vertices[i])
	var parts := Parts.new()
	parts.original = source
	parts.pivot = bounds.get_center()
	var material := source.surface_get_material(0)
	parts.body = _surface(arrays, body, material)
	parts.insert = _surface(arrays, piece, material)
	parts.insert.custom_aabb = bounds
	return parts

func select(label: String) -> void:
	clear()
	_parts = null
	if not GROUPS.has(label):
		return
	if not _cache.has(label):
		_cache[label] = _split(_mount.mesh, GROUPS[label])
	_parts = _cache[label]
	if _parts != null:
		_old.mesh = _parts.insert
		_new.mesh = _parts.insert

func clear() -> void:
	if _parts != null and _mount.mesh == _parts.body:
		_mount.mesh = _parts.original
	_old.hide()
	_new.hide()
	_previous = 0.0
	_held_phase = -1.0
	_phase = 0.0
	_drop_age = -1.0
	_carry_velocity = Vector3.ZERO
	set_process(false)

func set_arena_bounds(bounds: Array[AABB]) -> void:
	_drop_bounds.clear()
	for box in bounds:
		_drop_bounds.append(box.grow(DROP_CLEARANCE))

func _resolve_release() -> void:
	# A hand may already overlap cover. Project onto the nearest exposed
	# face, excluding the underside and the seam between adjacent walls.
	var best := INF
	var result := _drop_center
	for box in _drop_bounds:
		if not box.has_point(_drop_center):
			continue
		for face in [Vector3.UP, Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
			var axis: int = face.abs().max_axis_index()
			var point := _drop_center
			point[axis] = box.end[axis] if face[axis] > 0 else box.position[axis]
			var distance := point.distance_squared_to(_drop_center)
			if distance >= best:
				continue
			var exposed := true
			for other in _drop_bounds:
				if other.has_point(point + face * 0.0001):
					exposed = false
					break
			if exposed:
				best = distance
				result = point
	_drop_center = result

func _crossing_time(delta: float, distance: float, displacement: float, kick: float, carry: float) -> float:
	if carry == 0.0:
		return delta * distance / displacement
	if distance == 0.0:
		return 0.0
	# A chord underestimates early travel as inherited speed decays.
	# Only solve on crossed faces, where the endpoints bracket the hit.
	var low := 0.0
	var high := delta
	for iteration in 12:
		var t := (low + high) * 0.5
		var at_t := kick * t + carry * ((1.0 - exp(-CARRY_DRAG * t)) / CARRY_DRAG)
		if (at_t < distance) == (displacement > 0.0):
			low = t
		else:
			high = t
	return (low + high) * 0.5

func _advance_drop(delta: float) -> void:
	var carry := _carry_velocity
	var next := _drop_center + _drop_axis * (1.45 * delta)
	# Integrate the inherited horizontal motion independently of the spin.
	# Exponential drag keeps the total drift bounded across render rates.
	if _carry_velocity != Vector3.ZERO:
		var decay := exp(-CARRY_DRAG * delta)
		next += _carry_velocity * ((1.0 - decay) / CARRY_DRAG)
		_carry_velocity *= decay
	var speed := _fall_speed
	_fall_speed += 20.0 * delta
	next.y = _drop_center.y - delta * (speed + 10.0 * delta)
	for box in _drop_bounds:
		if next.y >= box.end.y:
			continue
		# Intersect the whole horizontal step with both slabs. The endpoint
		# can already be outside the second face on a glancing corner hit.
		var entry := 0.0
		var leave := delta
		var side := -1
		var edge := 0.0
		for axis in [Vector3.AXIS_X, Vector3.AXIS_Z]:
			var start := _drop_center[axis]
			var finish := next[axis]
			var low := box.position[axis]
			var high := box.end[axis]
			if maxf(start, finish) <= low or minf(start, finish) >= high:
				leave = 0.0
				break
			if start <= low or start >= high:
				var boundary := low if start <= low else high
				var time := _crossing_time(delta, boundary - start, finish - start, _drop_axis[axis] * 1.45, carry[axis])
				if time >= entry:
					entry = time
					side = axis
					edge = boundary
			if finish <= low or finish >= high:
				var boundary := low if finish <= low else high
				leave = minf(leave, _crossing_time(delta, boundary - start, finish - start, _drop_axis[axis] * 1.45, carry[axis]))
		if entry >= leave:
			continue
		if side >= 0 and _drop_center.y - entry * (speed + 10.0 * entry) < box.end.y:
			next[side] = edge
			_carry_velocity[side] = 0.0
		elif _drop_center.y - leave * (speed + 10.0 * leave) <= box.end.y:
			# Landing cancels downward speed. Resume falling only after exit.
			var free_time := delta - leave
			next.y = box.end.y - 10.0 * free_time * free_time
			_fall_speed = 20.0 * free_time
	_drop_center = next
	_drop_center.y = maxf(DROP_CLEARANCE, _drop_center.y)
	_drop_age += delta

func advance(phase: float) -> void:
	if _parts == null:
		return
	_previous = _phase
	_phase = phase
	if phase >= START and _previous < START:
		set_process(true)
	elif phase <= 0.0 and _previous > 0.0:
		clear()

func _process(delta: float) -> void:
	var t := lerpf(_previous, _phase, _presenter.render_alpha)
	if t < START:
		return
	var base: Transform3D = _presenter.display_meshes[_index]
	var hand: Transform3D = _presenter.display_world[_hand]
	var carry := hand.origin + base.basis * Vector3(0.065, 0.02, 0.02)
	# Rotate around the loose piece itself, not the parent mesh's origin.
	var normal := base.basis.x.normalized()
	var tilted := base.basis.rotated(normal, -0.32)
	var in_hand := Transform3D(tilted, carry - tilted * _parts.pivot)
	_old.material_override = _mount.material_override
	_new.material_override = _mount.material_override
	if t < RETURN:
		if _mount.mesh != _parts.body:
			_mount.mesh = _parts.body
	else:
		if _mount.mesh != _parts.original:
			_mount.mesh = _parts.original
		_new.hide()
	if t < RELEASE:
		_old.show()
		_old.global_transform = base.interpolate_with(in_hand, smoothstep(START, RELEASE, t))
		_held_phase = t
		_held_pose = in_hand
	else:
		var drop_delta := delta
		if _drop_age < 0.0:
			# Sample the grip at release, even when a render frame spans several
			# physics steps. Only integrate the remainder of that frame.
			if _held_phase >= START:
				var fraction := inverse_lerp(_held_phase, t, RELEASE)
				_drop_pose = _held_pose.interpolate_with(in_hand, fraction)
				drop_delta *= 1.0 - fraction
			elif _old.visible:
				_drop_pose = _old.global_transform
			else:
				_drop_pose = in_hand
				drop_delta = 0.0
			_drop_center = _drop_pose * _parts.pivot
			_drop_axis = _drop_pose.basis.x.normalized()
			if _held_phase >= START:
				# Snapshot actual travel once. A blocked runner should drop in place.
				_carry_velocity = _carrier.get_real_velocity().slide(Vector3.UP).limit_length(7.0)
			_resolve_release()
			_fall_speed = 1.45
			_drop_age = 0.0
			_old.show()
		if _drop_age < FADE and drop_delta > 0.0:
			_advance_drop(drop_delta)
		if _drop_age < FADE:
			var turn := _drop_pose.basis.rotated(_drop_axis, 7.0 * _drop_age)
			turn = turn.scaled(Vector3.ONE * (1.0 - smoothstep(0.2, FADE, _drop_age)))
			_old.global_transform = Transform3D(turn, _drop_center - turn * _parts.pivot)
		else:
			_old.hide()
		if t < RETURN:
			var weight := smoothstep(0.47, RETURN, t)
			var pose := in_hand.interpolate_with(base, weight)
			var reveal := smoothstep(RELEASE, 0.47, t)
			var anchor := pose * _parts.pivot
			# The incoming silhouette emerges from behind the block hand.
			anchor -= base.basis.x * (0.09 * (1.0 - reveal))
			pose.basis = pose.basis.scaled(Vector3.ONE * maxf(0.01, reveal))
			pose.origin = anchor - pose.basis * _parts.pivot
			_new.global_transform = pose
			_new.show()
	if t >= RETURN and not _old.visible:
		set_process(false)

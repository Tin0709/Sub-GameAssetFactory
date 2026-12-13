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
var _drop_age := -1.0
var _drop_pose: Transform3D
var _floor_y := 0.0

func setup(actor: Node, mount: MeshInstance3D, index: int) -> void:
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
	_phase = 0.0
	_drop_age = -1.0
	set_process(false)

func advance(phase: float, floor_y: float) -> void:
	if _parts == null:
		return
	_previous = _phase
	_phase = phase
	_floor_y = floor_y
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
	else:
		if _drop_age < 0.0:
			_drop_pose = _old.global_transform if _old.visible else in_hand
			_drop_age = 0.0
			_old.show()
		_drop_age += delta
		if _drop_age < FADE:
			var at := _drop_pose * _parts.pivot
			at += normal * (_drop_age * 1.45)
			at.y = maxf(_floor_y + 0.09, at.y - _drop_age * (1.45 + 10.0 * _drop_age))
			var axis := _drop_pose.basis.x.normalized()
			var turn := _drop_pose.basis.rotated(axis, 7.0 * _drop_age)
			turn = turn.scaled(Vector3.ONE * (1.0 - smoothstep(0.2, FADE, _drop_age)))
			_old.global_transform = Transform3D(turn, at - turn * _parts.pivot)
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

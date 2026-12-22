extends RefCounted
## Interact only when both render and physics archives agree on the leaf.
## Closed leaves stay batched. A moving leaf borrows its sector's material.
const HALF := .09375
const ARM := .5 - HALF
const AXES := [Vector3.LEFT, Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK]

class Leaf:
	var at: Vector3i
	var quads: PackedInt32Array
	var center: Vector3
	var pivot: Vector3
	var angle: float
	var size: Vector3
	var ends: Array[StaticBody3D] = []
	var arrays: Array = []
	var sector: MeshInstance3D
	var panel: MeshInstance3D
	var fraction := 0.
	var opening := false
	var inside := Vector3.ZERO

	func pose(t: float) -> Transform3D:
		var spin := Basis(Vector3.UP, angle * smoothstep(0., 1., t))
		# Keep the moving panel inside its original one-block bay. A
		# centre-line hinge alone swings the square corner into the jamb.
		var inset := HALF * (absf(spin.x.x) + absf(spin.x.z) - 1.)
		var away := (Vector3(at) + Vector3(.5, 1., .5) - pivot).sign()
		return Transform3D(spin, pivot + spin * (center - pivot) + away * inset)

	func place(t: float) -> void:
		fraction = t
		var xform := pose(t)
		for i in 2:
			if is_instance_valid(ends[i]):
				ends[i].global_transform = xform.translated(Vector3.UP * (i - .5))
		if is_instance_valid(panel):
			panel.global_transform = xform

	func separate() -> void:
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(0, sector.mesh.surface_get_material(0))
		panel = MeshInstance3D.new()
		panel.mesh = mesh
		sector.add_child(panel)
		var blank := PackedByteArray()
		blank.resize(48)
		for i in quads:
			sector.mesh.surface_update_vertex_region(0, i * 48, blank)
		place(0.)

	func restore() -> void:
		place(0.)
		if is_instance_valid(panel):
			var positions: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX].duplicate()
			var offset := center - sector.global_position
			for i in positions.size():
				positions[i] += offset
			var raw := positions.to_byte_array()
			for i in quads.size():
				sector.mesh.surface_update_vertex_region(0, quads[i] * 48, raw.slice(i * 48, i * 48 + 48))
			panel.hide()
			panel.queue_free()
			panel = null
		ends.clear()
		opening = false

var rooms: Array = []
var _tiles := {}
var _near := {}
var _moving: Array[Leaf] = []
var _nearby: Leaf
var _requested := false
var _warning := 0.
var _view_end := Vector3.ZERO
var _view_amount := 0.
var sight := Vector4.ZERO
var _button: Button


func load_index(path: String) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var file := FileAccess.open(path, FileAccess.READ)
	if not file or file.get_length() < 40 or file.get_length() > 4194304 or file.get_32() != 0x31445645:
		return false
	var count := file.get_32()
	var digest := file.get_buffer(32)
	var data := file.get_buffer(file.get_length() - 40)
	var check := HashingContext.new()
	check.start(HashingContext.HASH_SHA256)
	check.update(data)
	if count < 1 or count > 65536 or check.finish() != digest:
		return false
	var tiles := {}
	var i := 0
	for j in count:
		if i + 12 > data.size():
			return false
		var at := Vector3i(data.decode_s16(i), data.decode_s16(i+2), data.decode_s16(i+4))
		var axis := int(data[i+6])
		var n := int(data[i+7])
		var tag := data.decode_u32(i+8)
		i += 12
		if axis > 7 or n < 4 or n > 12 or i + n*4 > data.size():
			return false
		var key := Vector2i(at.x >> 5, at.z >> 5)
		if not tiles.has(key):
			tiles[key] = [tag, []]
		if tiles[key][0] != tag:
			return false
		var leaf := Leaf.new()
		leaf.at = at
		var facing: Vector3 = AXES[axis & 3]
		leaf.center = Vector3(at) + Vector3(.5, 1., .5) - facing * ARM
		leaf.angle = -PI*.5 if axis >= 4 else PI*.5
		leaf.pivot = leaf.center - facing.rotated(Vector3.UP, -leaf.angle).round() * ARM
		leaf.size = Vector3.ONE - facing.abs() * (2.*ARM)
		leaf.quads = data.slice(i, i+4*n).to_int32_array()
		tiles[key][1].append(leaf)
		i += 4*n
	if i != data.size():
		return false
	_tiles = tiles
	return true


func setup(button: Button) -> void:
	_button = button
	_button.focus_mode = Control.FOCUS_NONE
	_button.hide()


func request() -> void:
	_requested = true


func attach(key: Vector2i, chunk: MeshInstance3D, batch: Array, tag: int) -> void:
	if not _tiles.has(key) or _tiles[key][0] != tag or batch.is_empty():
		return
	var positions: PackedVector3Array = batch[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = batch[Mesh.ARRAY_TEX_UV]
	var colors: PackedByteArray = batch[Mesh.ARRAY_CUSTOM0]
	var lit = batch[Mesh.ARRAY_CUSTOM1]
	for leaf: Leaf in _tiles[key][1]:
		var vertices := PackedVector3Array()
		var uvs := PackedVector2Array()
		var rgb := PackedByteArray()
		var light := PackedByteArray()
		var offset := leaf.center - chunk.position
		for i in leaf.quads:
			if i < 0 or (i+1)*4 > positions.size():
				break
			for j in range(i*4, i*4+4):
				var p := positions[j] - offset
				var over := p.abs() - leaf.size * .5 - Vector3.UP * .5
				if maxf(over.x, maxf(over.y, over.z)) > .0001:
					break
				vertices.append(p)
				uvs.append(uv[j])
			rgb.append_array(colors.slice(i*16, i*16+16))
			if lit != null:
				light.append_array(lit.slice(i*16, i*16+16))
		if vertices.size() != leaf.quads.size()*4:
			continue
		leaf.arrays.resize(Mesh.ARRAY_MAX)
		leaf.arrays[Mesh.ARRAY_VERTEX] = vertices
		leaf.arrays[Mesh.ARRAY_TEX_UV] = uvs
		leaf.arrays[Mesh.ARRAY_CUSTOM0] = rgb
		if lit != null:
			leaf.arrays[Mesh.ARRAY_CUSTOM1] = light
		leaf.arrays[Mesh.ARRAY_INDEX] = batch[Mesh.ARRAY_INDEX].slice(0, leaf.quads.size()*6)
		leaf.sector = chunk
		_near[leaf.at] = leaf


func retire(key: Vector2i) -> void:
	if not _tiles.has(key):
		return
	for leaf: Leaf in _tiles[key][1]:
		if leaf in _moving:
			leaf.restore()
			_moving.erase(leaf)
		leaf.ends.clear()
		leaf.arrays.clear()
		leaf.sector = null
		_near.erase(leaf.at)


func reset() -> void:
	for leaf in _moving:
		leaf.restore()
	_moving.clear()
	_nearby = null
	_warning = 0.
	_view_amount = 0.
	sight = Vector4.ZERO
	_requested = false
	_button.hide()


func _bind(leaf: Leaf, terrain: Node3D) -> bool:
	if leaf.ends.size() == 2 and is_instance_valid(leaf.ends[0]) and is_instance_valid(leaf.ends[1]):
		return true
	leaf.ends.clear()
	for i in 2:
		var pos := leaf.center + Vector3.UP * (i - .5)
		var group = terrain._active.get(Vector3i((pos / terrain.CELL).floor()))
		if not group:
			return false
		var found := false
		for box in group.get_children():
			if box.global_position == pos and box.get_child(0).shape.size == leaf.size:
				leaf.ends.append(box)
				found = true
				break
		if not found:
			return false
	return true


func _nearest(feet: Vector3, terrain: Node3D, space: PhysicsDirectSpaceState3D) -> Leaf:
	if _near.is_empty():
		return null
	var chest := feet + Vector3.UP
	var best := 2.05
	var candidate: Leaf
	var origin := Vector3i(floori(feet.x), roundi(feet.y), floori(feet.z))
	for x in range(origin.x-2, origin.x+3):
		for z in range(origin.z-2, origin.z+3):
			var leaf: Leaf = _near.get(Vector3i(x, origin.y, z))
			if not leaf:
				continue
			var distance := chest.distance_to(leaf.center)
			if distance >= best or not _bind(leaf, terrain):
				continue
			var ray := PhysicsRayQueryParameters3D.create(chest, leaf.center, 1)
			var hit := space.intersect_ray(ray)
			if not hit.is_empty() and not hit.collider in leaf.ends:
				continue
			best = distance
			candidate = leaf
	return candidate


# The default camera turns a diagonal key pair eight degrees off the
# axis. Only guide near-straight approaches while between the jambs.
# Preserve speed, explicit sideways input, attacks and all collision tests.
func guide(body: CharacterBody3D, intent: Vector3) -> void:
	if not _nearby or _nearby.fraction < 1.:
		return
	var axis := Vector3.RIGHT if _nearby.size.x < .5 else Vector3.BACK
	var tangent := Vector3(axis.z, 0., axis.x)
	var offset := body.global_position - _nearby.center
	var side := offset.dot(tangent)
	var planar := Vector3(body.velocity.x, 0., body.velocity.z)
	if absf(offset.dot(axis)) > 1.45 or absf(side) > .37 or absf(intent.normalized().dot(axis)) < .975:
		return
	if planar.normalized().dot(intent.normalized()) < .97 or body.velocity.y > .01:
		return
	var target := axis * signf(planar.dot(axis)) - tangent * clampf(side * 1.7, -.38, .38)
	planar = target.normalized() * planar.length()
	body.velocity.x = planar.x
	body.velocity.z = planar.z


func _safe(leaf: Leaf, space: PhysicsDirectSpaceState3D, t: float) -> bool:
	var shape := BoxShape3D.new()
	# Allow the 17.5 mm maximum corner overhang at the latch side.
	# Keep the full thickness and leave the blocking boxes unchanged.
	var latch := Vector3.RIGHT if leaf.size.x > .5 else Vector3.BACK
	shape.size = leaf.size + Vector3.UP - Vector3.ONE * .006 - latch * .036
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.exclude = [leaf.ends[0].get_rid(), leaf.ends[1].get_rid()]
	q.transform = leaf.pose(t)
	return space.intersect_shape(q, 1).is_empty()


# Classify only exterior leaves from ground contact on the current floor.
# A room-to-room door or an unknown footprint retains the two-way probe.
func _inside_direction(leaf: Leaf) -> Vector3:
	var axis := Vector3.RIGHT if leaf.size.x < .5 else Vector3.BACK
	var foot := leaf.center - Vector3.UP
	var positive := false
	var negative := false
	for room in rooms:
		if room:
			positive = positive or room.contains_feet(foot + axis * 1.45)
			negative = negative or room.contains_feet(foot - axis * 1.45)
	if positive == negative:
		return Vector3.ZERO
	return axis if positive else -axis


# Use the actual centre of the opening and stop at the first solid
# obstacle behind it. This does not change LOS, aim, or room membership.
func _view(feet: Vector3, space: PhysicsDirectSpaceState3D, delta: float) -> void:
	var show := false
	var eye := feet + Vector3.UP * 1.25
	if _nearby and _nearby.fraction > .72 and _nearby.opening:
		var axis := Vector3.RIGHT if _nearby.size.x < .5 else Vector3.BACK
		var toward := _nearby.center - eye
		toward.y = 0.
		var along := absf(toward.dot(axis))
		var direction := toward.normalized()
		var aligned := along > .24 and absf(direction.dot(axis)) > .938
		# Do not reverse the opening at the hinge while the floor is still
		# fading in. Keep the sight ray aimed at the lit end of the room.
		if _nearby.inside != Vector3.ZERO and along < 1.35:
			var side := toward - axis * toward.dot(axis)
			if side.length_squared() < .37 * .37:
				direction = _nearby.inside
				aligned = true
		if aligned:
			var target := eye + toward + direction * 2.85
			var ray := PhysicsRayQueryParameters3D.create(eye, target, 1)
			ray.hit_from_inside = true
			var hit := space.intersect_ray(ray)
			if not hit.is_empty():
				target = hit.position - direction * .35
			if (target - eye).dot(direction) > maxf(0., toward.dot(direction)) + .3:
				show = true
				_view_end = target - Vector3.UP * 1.25
	_view_amount = move_toward(_view_amount, 1. if show else 0., delta * 7.)
	var extent := _view_end - feet
	sight = Vector4(extent.x, extent.y, extent.z, _view_amount) if _view_amount > 0. else Vector4.ZERO


func update(terrain: Node3D, feet: Vector3, delta: float) -> void:
	var space := terrain.get_world_3d().direct_space_state
	_warning = maxf(0., _warning-delta)
	for i in range(_moving.size()-1, -1, -1):
		var leaf := _moving[i]
		if leaf.center.distance_squared_to(feet) > 400. or not is_instance_valid(leaf.ends[0]) or not is_instance_valid(leaf.ends[1]):
			leaf.restore()
			_moving.erase(leaf)
			continue
		var goal := 1. if leaf.opening else 0.
		if leaf.fraction == goal and goal > 0.:
			continue
		var next := move_toward(leaf.fraction, goal, delta * 4.5)
		if leaf.fraction == next or _safe(leaf, space, next):
			leaf.place(next)
			if next == 0.:
				leaf.restore()
				_moving.erase(leaf)
		else:
			_warning = .45
	_nearby = _nearest(feet, terrain, space)
	if _requested and _nearby:
		var door := _nearby
		if not door in _moving:
			door.inside = _inside_direction(door)
			door.separate()
			_moving.append(door)
		door.opening = not door.opening
		_warning = 0.
	_requested = false
	_view(feet, space, delta)
	_button.visible = _nearby != null
	if _nearby:
		_button.text = "F   ·   Vướng cửa" if _warning > 0. else ("F   ·   Đóng cửa" if _nearby.opening else "F   ·   Mở cửa")

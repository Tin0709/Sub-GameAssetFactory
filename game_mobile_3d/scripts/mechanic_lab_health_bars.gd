extends MultiMeshInstance3D

const HEALTH_SHADER := preload("res://materials/mechanic_lab_zombie_health.gdshader")
const BATCH_SHADER := preload("res://materials/mechanic_lab_health_bars.gdshader")
const CROWD_SHADER := preload("res://materials/mechanic_lab_crowd_bars.gdshader")
const BillboardSize := preload("res://scripts/mechanic_lab_billboard_size.gd")
const BAR_HEIGHT := 2.16
const BAR_SIZE := Vector2(0.86, 0.165)
const INITIAL_CAPACITY := 128
const FOCUS_DURATION := 1.5
const FOCUSED_MIN_HEIGHT_PIXELS := 4.0
const MAX_FOCUSED_HEIGHT_SCALE := 2.4
const FOCUSED_RELEASE_TIME := 0.16
const CULL_MIN_BARS := 32
const CULL_MAX_CAMERA_SIZE := 12.0
const BILLBOARD_CULL_MARGIN := Vector2(0.5, 0.5)

enum Mode { FULL, FOCUSED, AUTOMATIC }

const AUTO_FOCUS_ENTER := 32
const AUTO_FOCUS_EXIT := 24
const CROWD_RADIUS_SQUARED := 25.0
const CROWD_START := 12
const CROWD_FULL := 32
const DEPTH_UNITS := 65536.0

var crowd_anchor: Node3D
# Optional view-space centre. Other labs keep the opaque small-batch path.
var protected_player := Vector3.ZERO:
	set(value):
		if protected_player.distance_squared_to(value) > .000001:
			protected_player = value
			_crowd_material.set_shader_parameter(&"protected_player", value)
var _opaque_material := ShaderMaterial.new()
var _crowd_material := ShaderMaterial.new()
var _owners: Array[Node3D] = []
var _positions := PackedVector3Array()
var _fills := PackedColorArray()
var _mode := Mode.FULL
var _focus_only := false
var _recent_direct_owner: Node3D
var _recent_direct_left := 0.0
var _recent_direct_pending := false
var _release_cover := 0.0
var focused_height_scale := 1.0
var _focused_draw_index := -1
var _crowd_moved := PackedByteArray()
var _crowd_keys := PackedInt64Array()
var _crowd_draw_slots := PackedInt32Array()
var _crowd_axis := Vector3.ZERO
var _crowd_focus := -1
var _compact_bars := false
var _drawn_positions := PackedVector3Array()
var _drawn_fills := PackedColorArray()

static func make_quad() -> QuadMesh:
	var quad := QuadMesh.new()
	quad.size = BAR_SIZE
	return quad

func _ready() -> void:
	_opaque_material.shader = BATCH_SHADER
	_crowd_material.shader = CROWD_SHADER
	material_override = _opaque_material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var quad := make_quad()
	# The shader rotates the quad after the usual mesh bounds check.
	extra_cull_margin = Vector2(BAR_SIZE.x, BAR_SIZE.y * MAX_FOCUSED_HEIGHT_SCALE).length() * 0.5
	multimesh = MultiMesh.new()
	multimesh.mesh = quad
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.instance_count = INITIAL_CAPACITY
	multimesh.visible_instance_count = 0
	set_process(false)

func prepare_mobile_pipeline(floor: MeshInstance3D, near_point: Vector3) -> void:
	if RenderingServer.get_current_rendering_method() != &"mobile" or DisplayServer.get_name() == "headless" \
			or not floor.is_visible_in_tree():
		return
	var box := floor.mesh as BoxMesh
	if box == null or box.size.y <= BAR_SIZE.y:
		return
	var point := floor.to_local(near_point)
	point.y = 0.0
	var margin := BAR_SIZE.length()
	if absf(point.x) + margin >= box.size.x * 0.5 or absf(point.z) + margin >= box.size.z * 0.5:
		return
	# Use the existing batch to submit one billboard inside the opaque floor.
	# A real bar added early can safely take over slot zero before the first draw.
	multimesh.set_instance_transform(0, Transform3D(Basis.IDENTITY, to_local(floor.to_global(point))))
	# Warm both passes with the same hidden quad before the first crowd forms.
	material_overlay = _crowd_material
	multimesh.visible_instance_count = 1
	RenderingServer.frame_post_draw.connect(_finish_pipeline_sample, CONNECT_ONE_SHOT)

func _finish_pipeline_sample() -> void:
	material_overlay = null
	if _focus_only:
		_draw_focused_bar()
	elif not _compact_bars:
		multimesh.visible_instance_count = _owners.size()

func set_focus_only(enabled: bool) -> void:
	set_mode(Mode.FOCUSED if enabled else Mode.FULL)

func set_mode(mode: Mode) -> void:
	if mode == _mode:
		return
	_mode = mode
	_set_focus_only(mode == Mode.FOCUSED or (mode == Mode.AUTOMATIC and _owners.size() >= AUTO_FOCUS_ENTER))

func _set_focus_only(enabled: bool) -> void:
	if _focus_only == enabled:
		return
	_focus_only = enabled
	if enabled:
		_crowd_draw_slots.clear()
		_use_bar_material(_opaque_material)
		_compact_bars = false
		_drawn_positions.clear()
		_drawn_fills.clear()
		_draw_focused_bar()
		return
	_restore_full_batch()

func mark_direct_hit(owner_node: Node3D) -> void:
	_recent_direct_owner = owner_node
	_recent_direct_left = FOCUS_DURATION if owner_node != null else 0.0
	_recent_direct_pending = owner_node != null

func advance_focus(delta: float) -> void:
	# The frame that presents the hit can include time before the bar was visible.
	if _recent_direct_pending:
		_recent_direct_pending = false
	elif _recent_direct_left > 0.0:
		_recent_direct_left = maxf(0.0, _recent_direct_left - delta)
	_update_focused_height()
	# Restore the normal player mask before the descending bar crosses
	# the face. No uploads outside the last fraction of the highlight.
	var release := 0.0
	if protected_player.z < 0. and _recent_direct_left > 0.0:
		release = 1.0 - smoothstep(FOCUSED_RELEASE_TIME * .62, FOCUSED_RELEASE_TIME, _recent_direct_left)
	if _release_cover != release:
		_release_cover = release
		_crowd_material.set_shader_parameter(&"release_cover", release)

func _update_focused_height() -> void:
	var height_scale := 1.0
	if _recent_direct_left > 0.0:
		var pixels := BillboardSize.orthographic_height(get_viewport().get_camera_3d(), BAR_SIZE.y)
		if pixels > 0.0:
			var readable_scale := clampf(FOCUSED_MIN_HEIGHT_PIXELS / pixels, 1.0, MAX_FOCUSED_HEIGHT_SCALE)
			height_scale = lerpf(1.0, readable_scale, smoothstep(0.0, FOCUSED_RELEASE_TIME, _recent_direct_left))
	if focused_height_scale != height_scale:
		focused_height_scale = height_scale
		(material_override as ShaderMaterial).set_shader_parameter("focused_height_scale", height_scale)

func _focused_slot() -> int:
	# During scene teardown, zombie feedback can unregister after the batch leaves the tree.
	if _recent_direct_left <= 0.0 or not is_instance_valid(_recent_direct_owner):
		return -1
	if not is_inside_tree() or not _recent_direct_owner.is_inside_tree():
		return -1
	return _recent_direct_owner.get("bar_slot")

func _draw_focused_bar() -> void:
	var slot := _focused_slot()
	_set_focused_draw_index(0 if slot >= 0 else -1)
	var count := int(slot >= 0)
	if multimesh.visible_instance_count != count:
		multimesh.visible_instance_count = count
	if slot >= 0:
		# The logical slot keeps its health and owner. Focus only packs the
		# selected bar into the first slot of the same GPU batch.
		multimesh.set_instance_transform(0, Transform3D(Basis.IDENTITY, _bar_position(_owners[slot])))
		multimesh.set_instance_custom_data(0, _fills[slot])

func _set_focused_draw_index(index: int) -> void:
	if index != _focused_draw_index:
		_focused_draw_index = index
		(material_override as ShaderMaterial).set_shader_parameter("focused_instance", index)

func add_bar(owner_node: Node3D) -> int:
	_restore_owner_order()
	var slot := _owners.size()
	if slot == multimesh.instance_count:
		multimesh.instance_count *= 2
		if _compact_bars:
			_drawn_positions.clear()
			_drawn_fills.clear()
		elif not _focus_only:
			for i in slot:
				_write_bar(i)
	_owners.append(owner_node)
	_positions.append(_bar_position(owner_node))
	_fills.append(Color(1.0, 1.0, 0.0, 1.0))
	if _mode == Mode.AUTOMATIC and not _focus_only and _owners.size() >= AUTO_FOCUS_ENTER:
		_set_focus_only(true)
	elif not _focus_only and not _compact_bars:
		_write_bar(slot)
		multimesh.visible_instance_count = _owners.size()
	set_process(true)
	return slot

func remove_bar(slot: int) -> void:
	_restore_owner_order()
	if _recent_direct_owner == _owners[slot]:
		mark_direct_hit(null)
	var last := _owners.size() - 1
	if slot != last:
		var moved := _owners[last]
		_owners[slot] = moved
		_positions[slot] = _positions[last]
		_fills[slot] = _fills[last]
		moved.set("bar_slot", slot)
		if not _focus_only and not _compact_bars:
			_write_bar(slot)
	_owners.pop_back()
	_positions.resize(last)
	_fills.resize(last)
	if last <= CROWD_START:
		_use_bar_material(_opaque_material)
	if _mode == Mode.AUTOMATIC and _focus_only and last <= AUTO_FOCUS_EXIT:
		_set_focus_only(false)
	elif _focus_only:
		_draw_focused_bar()
	elif not _compact_bars or last == 0:
		multimesh.visible_instance_count = last
		_compact_bars = false
	set_process(last > 0)

# Blue masks a bar without removing the owner, moving the slot or
# dropping delayed damage. Zero in the arena and on every new slot.
func set_bar_obscured(slot: int, hidden: bool) -> void:
	if slot < 0 or slot >= _fills.size() or _fills[slot].b == float(hidden):
		return
	var fill := _fills[slot]
	fill.b = float(hidden)
	_fills[slot] = fill
	if not _focus_only and not _compact_bars:
		multimesh.set_instance_custom_data(_draw_slot(slot), fill)


func set_bar_health(slot: int, health: float, delayed: float) -> void:
	var fill := Color(health, delayed, _fills[slot].b, 1.0)
	_fills[slot] = fill
	if not _focus_only and not _compact_bars:
		multimesh.set_instance_custom_data(_draw_slot(slot), fill)

func _process(_delta: float) -> void:
	if _focus_only:
		_draw_focused_bar()
		return
	var protect := protected_player.z < 0.
	var camera := get_viewport().get_camera_3d() if protect or _owners.size() > CROWD_START else null
	var orthographic := camera != null and camera.projection == Camera3D.PROJECTION_ORTHOGONAL
	if orthographic and camera.size <= CULL_MAX_CAMERA_SIZE and _owners.size() >= CULL_MIN_BARS:
		_crowd_draw_slots.clear()
		if protect:
			_crowd_material.set_shader_parameter(&"crowd_center_weight", Vector4.ZERO)
		_use_bar_material(_crowd_material if protect else _opaque_material)
		_draw_close_batch(camera, protect)
		return
	# Close zoom packs only on-screen owners. Rebuild directly in the final
	# order when zooming out, even if none of the owners moved.
	var repack := _compact_bars
	_compact_bars = false
	var focused := _focused_slot()
	var local_from_world := global_transform.affine_inverse()
	var head := Vector3.UP * BAR_HEIGHT
	var check_nearby := orthographic and (protect or camera.size > CULL_MAX_CAMERA_SIZE) and is_instance_valid(crowd_anchor)
	var center := crowd_anchor.global_position + head if check_nearby else Vector3.ZERO
	var nearby := 0
	var moved := false
	var sorted_batch := not _crowd_draw_slots.is_empty()
	var batch := multimesh
	for slot in _owners.size():
		var world_point := _owners[slot].global_transform * head
		if check_nearby and nearby < CROWD_FULL and world_point.distance_squared_to(center) < CROWD_RADIUS_SQUARED:
			nearby += 1
		if slot == focused and protect:
			world_point = _clear_face(world_point)
		var point := local_from_world * world_point
		if point != _positions[slot]:
			_positions[slot] = point
			moved = true
			if sorted_batch:
				# Defer uploads until the depth sort resolves the destination.
				_crowd_moved[slot] = 1
				# Sorted keys stay indexed by draw slot until the next sort.
				if slot != _crowd_focus:
					var depth := roundi(point.dot(_crowd_axis) * DEPTH_UNITS)
					_crowd_keys[_crowd_draw_slots[slot]] = (depth << 32) | slot
			elif not repack:
				batch.set_instance_transform(slot, Transform3D(Basis.IDENTITY, point))
	if repack:
		batch.visible_instance_count = _owners.size()
	if nearby > CROWD_START or (protect and nearby > 0):
		var axis := global_basis.transposed() * camera.get_camera_transform().basis.z
		_order_crowd(axis, focused, repack, moved)
		var weight := smoothstep(CROWD_START, CROWD_FULL, nearby) * smoothstep(CULL_MAX_CAMERA_SIZE, 24.0, camera.size)
		_crowd_material.set_shader_parameter(&"crowd_center_weight", Vector4(center.x, center.y, center.z, weight))
		_use_bar_material(_crowd_material)
	else:
		_restore_owner_order(repack)
		_use_bar_material(_opaque_material)
	_set_focused_draw_index(_draw_slot(focused))

func _order_crowd(axis: Vector3, focused: int, repack: bool, moved: bool) -> void:
	# Alpha blends in instance order. Sort far to near with the logical slot
	# as a stable tie-breaker, keeping the direct hit above all neighbours.
	var count := _owners.size()
	var rebuild := _crowd_draw_slots.is_empty() or axis != _crowd_axis or focused != _crowd_focus
	if not rebuild and not moved:
		return
	if _crowd_draw_slots.is_empty():
		_crowd_draw_slots.resize(count)
		_crowd_moved.resize(count)
		_crowd_moved.fill(0)
		if repack:
			_crowd_draw_slots.fill(-1)
		else:
			for slot in count:
				_crowd_draw_slots[slot] = slot
	if rebuild:
		_crowd_axis = axis
		_crowd_focus = focused
		_crowd_keys.resize(count)
		for slot in count:
			var depth := 0x7fffffff if slot == focused else roundi(_positions[slot].dot(axis) * DEPTH_UNITS)
			_crowd_keys[slot] = (depth << 32) | slot
	_crowd_keys.sort()
	var batch := multimesh
	for draw in count:
		var slot := _crowd_keys[draw] & 0xffffffff
		var changed := _crowd_draw_slots[slot] != draw
		if changed:
			_crowd_draw_slots[slot] = draw
			batch.set_instance_custom_data(draw, _fills[slot])
		if changed or _crowd_moved[slot]:
			batch.set_instance_transform(draw, Transform3D(Basis.IDENTITY, _positions[slot]))
	_crowd_moved.fill(0)

func _draw_slot(slot: int) -> int:
	return slot if slot < 0 or _crowd_draw_slots.is_empty() else _crowd_draw_slots[slot]

func _restore_owner_order(repack: bool = false) -> void:
	if not repack and _crowd_draw_slots.is_empty():
		return
	var batch := multimesh
	for slot in _owners.size():
		if repack or _crowd_draw_slots[slot] != slot or _crowd_moved[slot]:
			batch.set_instance_transform(slot, Transform3D(Basis.IDENTITY, _positions[slot]))
			batch.set_instance_custom_data(slot, _fills[slot])
	_crowd_draw_slots.clear()
	_set_focused_draw_index(_focused_slot())

func _use_bar_material(material: ShaderMaterial) -> void:
	if material_override == material:
		return
	material.set_shader_parameter(&"focused_instance", _focused_draw_index)
	material.set_shader_parameter(&"focused_height_scale", focused_height_scale)
	material_override = material

func _restore_full_batch() -> void:
	_compact_bars = false
	# Feedback can unregister during teardown after the batch leaves the scene.
	if is_inside_tree():
		for slot in _owners.size():
			_positions[slot] = _bar_position(_owners[slot])
	_restore_owner_order(true)
	multimesh.visible_instance_count = _owners.size()

# Both the bar and its damage-label exclusion rectangle must move together.
# Only offset the last direct hit, in front of the player and near their face.
func _clear_face(point: Vector3) -> Vector3:
	var camera := get_viewport().get_camera_3d()
	if not camera or camera.projection != Camera3D.PROJECTION_ORTHOGONAL:
		return point
	var frame := camera.get_camera_transform()
	var rel := frame.affine_inverse() * point - protected_player
	var overlap := (1. - smoothstep(.62, .94, absf(rel.x))) * smoothstep(.0, .3, rel.z)
	var lift := maxf(0., 1.04 - rel.y) * smoothstep(-.48, .05, rel.y)
	var hold := 1. if _focus_only else smoothstep(0., FOCUSED_RELEASE_TIME, _recent_direct_left)
	return point + frame.basis.y * (lift * overlap * hold)

func _draw_close_batch(camera: Camera3D, protect: bool) -> void:
	if not _compact_bars:
		_compact_bars = true
		_drawn_positions.clear()
		_drawn_fills.clear()
	# Billboards can still be visible with their center outside the viewport.
	var limits := camera.get_camera_projection().get_viewport_half_extents() + BILLBOARD_CULL_MARGIN
	var view_from_world := camera.get_camera_transform().affine_inverse()
	var local_from_world := global_transform.affine_inverse()
	var head := Vector3.UP * BAR_HEIGHT
	var batch := multimesh
	var count := 0
	var focused_slot := _focused_slot()
	var focused_draw_index := -1
	if protect:
		_crowd_keys.resize(_owners.size())
	for slot in _owners.size():
		var world_point := _owners[slot].global_transform * head
		if protect and slot == focused_slot:
			world_point = _clear_face(world_point)
		var view_point := view_from_world * world_point
		if absf(view_point.x) > limits.x or absf(view_point.y) > limits.y:
			continue
		var point := local_from_world * world_point
		if protect:
			# Sort only the submitted transparent bars. Owner slots stay
			# stable for health changes, removal and popup layout.
			_positions[slot] = point
			var depth := 0x7fffffff if slot == focused_slot else roundi(view_point.z * DEPTH_UNITS)
			_crowd_keys[count] = (depth << 32) | slot
		else:
			if slot == focused_slot:
				focused_draw_index = count
			_submit_close(count, point, _fills[slot])
		count += 1
	if protect:
		_crowd_keys.resize(count)
		_crowd_keys.sort()
		for draw in count:
			var slot := _crowd_keys[draw] & 0xffffffff
			if slot == focused_slot:
				focused_draw_index = draw
			_submit_close(draw, _positions[slot], _fills[slot])
	if count != batch.visible_instance_count:
		batch.visible_instance_count = count
	_set_focused_draw_index(focused_draw_index)

func _submit_close(draw: int, point: Vector3, fill: Color) -> void:
	if draw == _drawn_positions.size():
		_drawn_positions.append(point)
		_drawn_fills.append(fill)
		multimesh.set_instance_transform(draw, Transform3D(Basis.IDENTITY, point))
		multimesh.set_instance_custom_data(draw, fill)
		return
	if point != _drawn_positions[draw]:
		_drawn_positions[draw] = point
		multimesh.set_instance_transform(draw, Transform3D(Basis.IDENTITY, point))
	if fill != _drawn_fills[draw]:
		_drawn_fills[draw] = fill
		multimesh.set_instance_custom_data(draw, fill)

func focused_layout_index() -> int:
	var slot := _focused_slot()
	return 0 if _focus_only and slot >= 0 else slot

func positions_for_damage_layout() -> PackedVector3Array:
	if _focus_only:
		var slot := _focused_slot()
		if slot < 0:
			return PackedVector3Array()
		var point := _owners[slot].to_global(Vector3.UP * BAR_HEIGHT)
		return PackedVector3Array([_clear_face(point) if protected_player.z < 0. else point])
	var positions := PackedVector3Array()
	positions.resize(_owners.size())
	# Read the current poses. The Lab places numbers before this node
	# uploads the bar instances for the same render frame.
	for i in _owners.size():
		positions[i] = _owners[i].to_global(Vector3.UP * BAR_HEIGHT)
	if protected_player.z < 0.:
		var direct := _focused_slot()
		if direct >= 0:
			positions[direct] = _clear_face(positions[direct])
	return positions

func _bar_position(owner_node: Node3D) -> Vector3:
	var point := owner_node.to_global(Vector3.UP * BAR_HEIGHT)
	if protected_player.z < 0. and owner_node == _recent_direct_owner and _recent_direct_left > 0.:
		point = _clear_face(point)
	return to_local(point)

func _write_bar(slot: int) -> void:
	var draw := _draw_slot(slot)
	multimesh.set_instance_transform(draw, Transform3D(Basis.IDENTITY, _positions[slot]))
	multimesh.set_instance_custom_data(draw, _fills[slot])

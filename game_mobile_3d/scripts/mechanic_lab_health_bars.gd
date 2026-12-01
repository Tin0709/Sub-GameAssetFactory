extends MultiMeshInstance3D

const HEALTH_SHADER := preload("res://materials/mechanic_lab_zombie_health.gdshader")
const BATCH_SHADER := preload("res://materials/mechanic_lab_health_bars.gdshader")
const BAR_HEIGHT := 2.16
const BAR_SIZE := Vector2(0.86, 0.165)
const INITIAL_CAPACITY := 128

var _owners: Array[Node3D] = []
var _positions := PackedVector3Array()
var _fills := PackedColorArray()

static func make_quad() -> QuadMesh:
	var quad := QuadMesh.new()
	quad.size = BAR_SIZE
	return quad

func _ready() -> void:
	var material := ShaderMaterial.new()
	material.shader = BATCH_SHADER
	material_override = material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var quad := make_quad()
	# The shader rotates the quad after the usual mesh bounds check.
	extra_cull_margin = quad.size.length() * 0.5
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
	multimesh.visible_instance_count = 1
	RenderingServer.frame_post_draw.connect(_finish_pipeline_sample, CONNECT_ONE_SHOT)

func _finish_pipeline_sample() -> void:
	multimesh.visible_instance_count = _owners.size()

func add_bar(owner_node: Node3D) -> int:
	var slot := _owners.size()
	if slot == multimesh.instance_count:
		multimesh.instance_count *= 2
		for i in slot:
			_write_bar(i)
	_owners.append(owner_node)
	_positions.append(_bar_position(owner_node))
	_fills.append(Color(1.0, 1.0, 0.0, 1.0))
	_write_bar(slot)
	multimesh.visible_instance_count = _owners.size()
	set_process(true)
	return slot

func remove_bar(slot: int) -> void:
	var last := _owners.size() - 1
	if slot != last:
		var moved := _owners[last]
		_owners[slot] = moved
		_positions[slot] = _positions[last]
		_fills[slot] = _fills[last]
		moved.set("bar_slot", slot)
		_write_bar(slot)
	_owners.pop_back()
	_positions.resize(last)
	_fills.resize(last)
	multimesh.visible_instance_count = last
	set_process(last > 0)

func set_bar_health(slot: int, health: float, delayed: float) -> void:
	var fill := Color(health, delayed, 0.0, 1.0)
	_fills[slot] = fill
	multimesh.set_instance_custom_data(slot, fill)

func _process(_delta: float) -> void:
	var local_from_world := global_transform.affine_inverse()
	var head := Vector3.UP * BAR_HEIGHT
	for slot in _owners.size():
		var point := local_from_world * (_owners[slot].global_transform * head)
		if point != _positions[slot]:
			_positions[slot] = point
			multimesh.set_instance_transform(slot, Transform3D(Basis.IDENTITY, point))

func positions_for_damage_layout() -> PackedVector3Array:
	var positions := PackedVector3Array()
	positions.resize(_owners.size())
	# Read the current poses. The Lab places numbers before this node
	# uploads the bar instances for the same render frame.
	for i in _owners.size():
		positions[i] = _owners[i].to_global(Vector3.UP * BAR_HEIGHT)
	return positions

func _bar_position(owner_node: Node3D) -> Vector3:
	return to_local(owner_node.to_global(Vector3.UP * BAR_HEIGHT))

func _write_bar(slot: int) -> void:
	multimesh.set_instance_transform(slot, Transform3D(Basis.IDENTITY, _positions[slot]))
	multimesh.set_instance_custom_data(slot, _fills[slot])

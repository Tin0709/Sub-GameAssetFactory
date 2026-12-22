extends Node
## Small indirect-light occluders driven by the displayed sole geometry.
const Phase := preload("res://scripts/world_map_phase_finish.gd")
const STRENGTH := .24
static var _owner: WeakRef

var feet: Array[Vector4] = [Vector4.ZERO, Vector4.ZERO]
var _level: Node3D
var _camera: Camera3D
var _presenter: Node
var _skeleton: Skeleton3D
var _legs: Array[int] = []
var _soles: Array[Array] = [[], []]
var _published_camera := Vector3.INF

func setup(level: Node3D) -> void:
	set_process(false)
	var actor: CharacterBody3D = level.player
	if RenderingServer.get_current_rendering_method() != "mobile":
		return
	if actor.get("primary_ready") == true:
		var source: RefCounted = actor.direction_adapter
		if source == null or not is_instance_valid(actor.render_presenter):
			return
		for side in 2:
			for entry: Dictionary in source._sole_points[side]:
				_soles[side].append([entry.bone, Transform3D(entry.bind) * Vector3(entry.point)])
			if _soles[side].is_empty():
				return
		_presenter = actor.render_presenter
	else:
		# Bundled CuboidPlayer uses the same leg corners as the jump support.
		var visual := actor.get_node_or_null("Visual")
		if visual == null or not visual.get("skeleton") is Skeleton3D:
			return
		_skeleton = visual.skeleton
		_legs = [_skeleton.find_bone("Leg.L"), _skeleton.find_bone("Leg.R")]
		if _legs.has(-1):
			return
	_level = level
	_camera = level.get_node("Camera3D")
	_owner = weakref(self)
	RenderingServer.global_shader_parameter_set("gaf_player_sole_left", Vector4.ZERO)
	RenderingServer.global_shader_parameter_set("gaf_player_sole_right", Vector4.ZERO)
	process_priority = 92 # After camera and interpolated actor pose.
	set_process(true)

func available() -> bool:
	return _level != null

func _process(_delta: float) -> void:
	refresh()

func _strength() -> float:
	var review: Node = _level.showcase
	var gain := 0.
	if _camera.is_current():
		if _level.biome_controller != null:
			gain = _level.biome_controller.sole_strength()
		elif review.forest_active() and review.atmosphere_review == "combined":
			gain = STRENGTH
		if gain > 0.:
			gain *= Phase.phase_weight(review.hour) * review._lighting_scale(&"foot_contact")
	return gain

func refresh() -> void:
	if _owner == null or _owner.get_ref() != self:
		return
	var gain := _strength()
	var left := Vector4.ZERO
	var right := Vector4.ZERO
	if gain > 0. and is_instance_valid(_skeleton):
		var pose := _skeleton.get_global_transform_interpolated()
		left = _cuboid_foot(pose * _skeleton.get_bone_global_pose(_legs[0]), gain)
		right = _cuboid_foot(pose * _skeleton.get_bone_global_pose(_legs[1]), gain)
	elif gain > 0. and is_instance_valid(_presenter) and not _presenter.display_world.is_empty():
		left = _foot(0, gain)
		right = _foot(1, gain)
	if left != feet[0]:
		feet[0] = left
		RenderingServer.global_shader_parameter_set("gaf_player_sole_left", left)
	if right != feet[1]:
		feet[1] = right
		RenderingServer.global_shader_parameter_set("gaf_player_sole_right", right)
	if (left.w > 0. or right.w > 0.) and _published_camera != _camera.global_position:
		_published_camera = _camera.global_position
		RenderingServer.global_shader_parameter_set("gaf_player_sole_camera", _published_camera)

func _foot(side: int, gain: float) -> Vector4:
	var center := Vector2.ZERO
	var bottom := INF
	for entry: Array in _soles[side]:
		var point := Transform3D(_presenter.display_world[entry[0]]) * Vector3(entry[1])
		center += Vector2(point.x, point.z)
		bottom = minf(bottom, point.y)
	center /= _soles[side].size()
	return _support(center, bottom, gain)


func _cuboid_foot(pose: Transform3D, gain: float) -> Vector4:
	var sole := pose * Vector3(0., .675, 0.)
	var bottom := sole.y - .1125 * (absf(pose.basis.x.y) + absf(pose.basis.z.y))
	return _support(Vector2(sole.x, sole.z), bottom, gain)


func _floor_height(center: Vector2, bottom: float) -> float:
	return _level.fixture_floor(center, bottom + .21) if _level.biome_controller != null \
		else _level.surface_height(center.x, center.y)

func _support(center: Vector2, bottom: float, gain: float) -> Vector4:
	# Sample the interval under the displayed sole, not the roof above it.
	var floor_y := _floor_height(center, bottom)
	if not is_finite(floor_y):
		return Vector4.ZERO
	var clearance := bottom - floor_y
	# A sole next to a higher step must not darken its top above the shoe.
	var support := smoothstep(-.21, -.08, clearance) * (1. - smoothstep(.045, .31, clearance))
	if support <= 0.:
		return Vector4.ZERO
	return Vector4(center.x, floor_y, center.y, gain * support)

func _exit_tree() -> void:
	if _owner != null and _owner.get_ref() == self:
		RenderingServer.global_shader_parameter_set("gaf_player_sole_left", Vector4.ZERO)
		RenderingServer.global_shader_parameter_set("gaf_player_sole_right", Vector4.ZERO)
		_owner = null

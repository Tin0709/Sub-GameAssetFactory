extends RefCounted
## Bound the player and nearby threats in the orthographic image with four
## pairs of parallel lines. The fragment cost is independent of crowd size.
const Zombie := preload("res://scripts/mechanic_lab_zombie.gd")
const DIAGONAL := .70710678
const CORE := Vector4.ONE * 1.5
var bounds := Vector4.ZERO
var _diagonals := Vector4.ZERO
var _goal := Vector4.ZERO
var _diagonal_goal := Vector4.ZERO
var _ticks := 0


func clear(materials: Array) -> void:
	_ticks = 0
	_goal = Vector4.ZERO
	_diagonal_goal = Vector4.ZERO
	_publish(materials, Vector4.ZERO, Vector4.ZERO)


func _publish(materials: Array, axes: Vector4, corners: Vector4) -> void:
	if bounds == axes and _diagonals == corners:
		return
	bounds = axes
	_diagonals = corners
	for mat in materials:
		mat.set_shader_parameter("combat_bounds", bounds)
		mat.set_shader_parameter("combat_diagonals", _diagonals)


func _sample(group: Node3D, origin: Vector3, view: Basis) -> void:
	var axes := Vector4.ZERO
	var corners := Vector4.ZERO
	for mob: Zombie in group.get_children():
		# Read existing AI visibility. Never aim through a wall, or use a
		# last-known target, a body on the floor or an elevated-only sighting.
		if mob.health <= 0 or not mob._target_visible or mob._elevated_sight_only or mob.is_queued_for_deletion():
			continue
		var offset := mob.global_position - origin
		if absf(offset.y) > 1.2 or offset.length_squared() >= 64.:
			continue
		var weight := 1. - smoothstep(6., 8., offset.length())
		var x := offset.dot(view.x)
		var y := offset.dot(view.y)
		var u := (x + y) * DIAGONAL
		var v := (x - y) * DIAGONAL
		axes = axes.max((Vector4(x, -x, y, -y) + Vector4.ONE) * weight)
		corners = corners.max((Vector4(u, -u, v, -v) + Vector4.ONE) * weight)
	_goal = axes.max(CORE) if axes != Vector4.ZERO else Vector4.ZERO
	_diagonal_goal = corners.max(CORE) if corners != Vector4.ZERO else Vector4.ZERO


func update(group: Node3D, origin: Vector3, view: Basis, materials: Array, delta: float) -> void:
	if group.get_child_count() == 0:
		if bounds == Vector4.ZERO:
			return
		_goal = Vector4.ZERO
		_diagonal_goal = Vector4.ZERO
		_ticks = 0
	elif _ticks == 0:
		_sample(group, origin, view)
		_ticks = 3
	else:
		_ticks -= 1
	# Open quickly. Ease back more slowly when a target drops or turns.
	_publish(materials, _ease(bounds, _goal, delta), _ease(_diagonals, _diagonal_goal, delta))


static func _ease(current: Vector4, target: Vector4, delta: float) -> Vector4:
	return target.clamp(current - Vector4.ONE * (18. * delta), current + Vector4.ONE * (48. * delta))

extends Node

const RIG_PREFIX := "DoorAssembly__"
const USE_REACH := 3.05
const SWING_TIME := 0.28
const PLAYER_CLEARANCE := 0.34

var assemblies: Dictionary[String, Node3D] = {}
var _open_angles: Dictionary[Node3D, float] = {}
var _open_lift_poses: Dictionary[Node3D, Transform3D] = {}
var _animations: Dictionary[Node3D, Tween] = {}

func index_clinic(clinic: Node3D) -> void:
	for rig: Node3D in clinic.find_children("DoorAssembly__*", "Node3D", true, false):
		assemblies[String(rig.name).trim_prefix(RIG_PREFIX)] = rig
		var native_open := rig.find_child("NativeDoorOpenPose*", false, false) as Node3D
		if native_open != null:
			rig.set_meta("native_door", true)
		rig.set_meta("door_open", native_open == null)
		for pivot: Node3D in _pivots(rig):
			_open_angles[pivot] = native_open.rotation.y if native_open != null else pivot.rotation.y
			if native_open != null:
				rig.set_meta("door_open", absf(pivot.rotation.y) > 0.01)
		for panel: Node3D in _lift_panels(rig):
			_open_lift_poses[panel] = panel.transform

func set_open(rig: Node3D, opening: bool, immediate := false) -> void:
	var previous: Tween = _animations.get(rig)
	if previous != null and previous.is_valid():
		previous.kill()
	rig.set_meta("door_open", opening)
	if immediate:
		for pivot: Node3D in _pivots(rig):
			pivot.rotation.y = _open_angles[pivot] if opening else 0.0
		for panel: Node3D in _lift_panels(rig):
			panel.transform = _lift_target(rig, panel, opening)
		return
	var motion := create_tween().set_parallel().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	motion.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_animations[rig] = motion
	for pivot: Node3D in _pivots(rig):
		var angle: float = _open_angles[pivot] if opening else 0.0
		motion.tween_property(pivot, "rotation:y", angle, SWING_TIME)
	for panel: Node3D in _lift_panels(rig):
		var target := _lift_target(rig, panel, opening)
		motion.tween_property(panel, "position", target.origin, 0.57)
		motion.tween_property(panel, "quaternion", target.basis.get_rotation_quaternion(), 0.57)

func use_aimed(camera: Camera3D, reviewer: Node3D, hit: Dictionary) -> String:
	return _toggle(_aimed_rig(camera, hit), reviewer)

func use_pointed(reviewer: Node3D, hit: Dictionary) -> String:
	return _toggle(_rig_from_hit(hit), reviewer)

func _toggle(rig: Node3D, reviewer: Node3D) -> String:
	if rig == null:
		return ""
	var existing: Tween = _animations.get(rig)
	if existing != null and existing.is_running():
		return ""
	if _reviewer_in_swing(rig, reviewer.global_position):
		return "Lùi khỏi khoảng mở của cánh cửa."
	set_open(rig, not bool(rig.get_meta("door_open", true)))
	return ""

func _aimed_rig(camera: Camera3D, hit: Dictionary) -> Node3D:
	var origin := camera.global_position
	var direction := -camera.global_basis.z
	var limit := USE_REACH
	if not hit.is_empty():
		var distance := origin.distance_to(hit["position"])
		if distance <= USE_REACH:
			var target := _rig_from_hit(hit)
			if target != null:
				return target
		limit = minf(limit, distance + 0.24)
	var selected: Node3D
	for rig: Node3D in assemblies.values():
		var local_origin := rig.to_local(origin)
		var local_axis := rig.global_basis.inverse() * direction
		if absf(local_axis.z) < 0.001:
			continue
		var distance := -local_origin.z / local_axis.z
		if distance <= 0.1 or distance > limit:
			continue
		var gate := local_origin + local_axis * distance
		var frame := rig.find_child("Blue steel door frame*", false, false) as MeshInstance3D
		if frame == null:
			frame = rig.find_child("Door frame*", false, false) as MeshInstance3D
		if frame == null:
			frame = rig.find_child("Timber door frame*", false, false) as MeshInstance3D
		var half_width := 0.5
		var height := 2.0
		if frame != null:
			half_width = frame.get_aabb().size.x * 0.5
			height = frame.get_aabb().end.y
		elif not rig.has_meta("native_door"):
			continue
		if absf(gate.x) <= half_width and gate.y >= 0.0 and gate.y <= height:
			limit = distance
			selected = rig
	return selected

func _rig_from_hit(hit: Dictionary) -> Node3D:
	var target := hit.get("object") as Node3D
	while target != null:
		if String(target.name).begins_with(RIG_PREFIX):
			return target if target.is_visible_in_tree() else null
		target = target.get_parent_node_3d()
	return null

func _reviewer_in_swing(rig: Node3D, position: Vector3) -> bool:
	var local := rig.to_local(position)
	if rig.has_meta("native_door"):
		if local.y >= 2.0 or local.y + 1.78 <= 0.0:
			return false
		var pivot := _pivots(rig)[0] as Node3D
		var movement := local - pivot.position
		var into_opening := -movement.x * signf(pivot.position.x)
		# The Minecraft hinge sits in the plane of the closed leaf and swings toward local +Z.
		return into_opening >= -PLAYER_CLEARANCE and movement.z >= -PLAYER_CLEARANCE and \
			Vector2(movement.x, movement.z).length() < 1.0 + PLAYER_CLEARANCE
	if not _lift_panels(rig).is_empty():
		var frame := rig.find_child("Door frame*", false, false) as MeshInstance3D
		return frame != null and absf(local.x) < frame.get_aabb().size.x * 0.5 + PLAYER_CLEARANCE and absf(local.z) < 0.62
	for pivot: Node3D in _pivots(rig):
		var movement := local - pivot.position
		var into_opening := -movement.x * signf(pivot.position.x)
		var swing_side := movement.z * signf(pivot.position.z)
		var panel := pivot.get_child(0) as MeshInstance3D
		var reach := panel.get_aabb().size.x + PLAYER_CLEARANCE
		if into_opening >= -PLAYER_CLEARANCE and swing_side >= -PLAYER_CLEARANCE and Vector2(movement.x, movement.z).length() < reach:
			return true
	return false

func _pivots(rig: Node3D) -> Array[Node]:
	return rig.find_children("DoorPivot__*", "Node3D", false, false)

func _lift_panels(rig: Node3D) -> Array[Node]:
	return rig.find_children("DoorLift__*", "Node3D", false, false)

func _lift_target(rig: Node3D, panel: Node3D, opening: bool) -> Transform3D:
	if opening:
		return _open_lift_poses[panel]
	var suffix := String(panel.name).trim_prefix("DoorLift__")
	return (rig.get_node("DoorLiftClosed__" + suffix) as Node3D).transform


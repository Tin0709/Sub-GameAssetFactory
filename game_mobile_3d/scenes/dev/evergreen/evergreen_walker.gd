extends "res://scripts/mechanic_lab_zombie.gd"
## A single open leaf leaves 13/16 m clear. Adults turn their shoulders
## in the threshold only. Never resize the shared arena or Baby shapes.
static var _passing: CapsuleShape3D
var _wide: CapsuleShape3D
var _doors: RefCounted
var screened := false
var _prior_shadow: GeometryInstance3D.ShadowCastingSetting
var _prior_visible := true


func set_screened(value: bool) -> void:
	if value == screened:
		return
	screened = value
	if value:
		_prior_shadow = _mesh.cast_shadow
		_prior_visible = _mesh.visible
		if _prior_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			_mesh.hide()
		else:
			_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	else:
		_mesh.cast_shadow = _prior_shadow
		_mesh.visible = _prior_visible


func _width(narrow: bool) -> void:
	if is_baby or narrow == (_wide != null):
		return
	if narrow:
		_wide = _live_capsule
		if _passing == null:
			_passing = _wide.duplicate()
			_passing.radius = .38
		_live_capsule = _passing
	else:
		# Wait for elbow room rather than expanding inside another body.
		var check := PhysicsShapeQueryParameters3D.new()
		check.shape = _wide
		check.transform = _live_collision.global_transform.translated(Vector3.UP * .002)
		check.collision_mask = collision_mask
		check.exclude = [get_rid()]
		if not get_world_3d().direct_space_state.intersect_shape(check, 1).is_empty():
			return
		_live_capsule = _wide
		_wide = null
	_live_collision.shape = _live_capsule
	if _lab_path_sweep:
		_lab_path_sweep.shape = _live_capsule


func _chase_velocity(delta: float, in_lab: bool, sample_ai: bool,
		position_now: Vector3, current_clip: StringName) -> Vector3:
	var travel := super._chase_velocity(delta, in_lab, sample_ai, position_now, current_clip)
	if _doors == null:
		_doors = get_parent().get_parent().map_view.doors
	for panel in _doors._moving:
		if panel.fraction < 1. or absf(position_now.y - panel.at.y) > .13:
			continue
		var axis := Vector3.RIGHT if panel.size.x < .5 else Vector3.BACK
		var across := Vector3(axis.z, 0., axis.x)
		var origin: Vector3 = Vector3(panel.at) + Vector3(.5, 0., .5)
		var along := (position_now - origin).dot(axis)
		var side := (position_now - origin).dot(across)
		if absf(along) > 1.78 or absf(side) > .65:
			continue
		if not _target_aggressive or not _target_visible or travel.is_zero_approx() or not is_on_floor():
			continue
		var forward := travel.dot(axis)
		if absf(forward) < travel.length() * .74 or absf(travel.y) > .01:
			continue
		if absf(along) > 1.12 and forward * along > 0.:
			continue
		var center := signf((panel.center - panel.pivot).dot(across)) * .09375
		var lateral := clampf((center - side) / delta, -travel.length(), travel.length())
		if absf(side - center) > .025 and absf(along) > .9 and along * forward < 0.:
			lateral = clampf(lateral, -travel.length() * .92, travel.length() * .92)
		_width(true)
		return axis * signf(forward) * sqrt(maxf(0., travel.length_squared() - lateral*lateral)) + across * lateral
	_width(false)
	return travel

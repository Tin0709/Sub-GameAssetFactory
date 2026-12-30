extends RefCounted
## Only the open switchbacks at Pine Knob use a tight shoulder cut.
## Keep geometry, supports, collision, roof transitions and casters intact.
const SIGHT := &"cp16_stair_sight"
const CLEARANCE := .556
var _tower: Node3D
var _enabled := false
var _last := Vector4.ZERO

func bind(w) -> void:
	clear()
	for row in w.street.plan.yards:
		if row[0] == "Pine-T":
			_tower = row[2]
			break

func set_enabled(value: bool) -> void:
	_enabled = value
	if not value:
		_publish(Vector4.ZERO)

func frame(w) -> void:
	if not _enabled or not is_instance_valid(_tower):
		return
	if w.lens_id != 0 or not _tower.active:
		_publish(Vector4.ZERO)
		return
	var foot: Vector3 = w.street.player.showcase_display_position()
	# The 2D roof footprint also contains the open ground underneath the
	# watch cabin. Only let the normal room reveal take over up on the deck.
	if _tower.cover.amount > 0. and _tower.to_local(foot).y > _tower.WATCH_DECK - .15:
		_publish(Vector4.ZERO)
		return
	_publish(Vector4(foot.x, foot.y, foot.z, CLEARANCE))

func _publish(probe: Vector4) -> void:
	if probe != _last and is_instance_valid(_tower):
		_tower.mat.set_shader_parameter(SIGHT, probe)
		_last = probe

func clear() -> void:
	set_enabled(false)
	_last = Vector4.ZERO
	_tower = null

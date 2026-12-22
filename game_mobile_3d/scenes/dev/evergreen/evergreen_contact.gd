extends "res://scripts/world_map_player_contact.gd"


func _strength() -> float:
	if not _camera.is_current() or not _level.on_map or not _level.climate:
		return 0.
	var strength: float = _level.climate.sole_contact_strength
	if not is_finite(strength):
		return 0.
	var room: float = _level.map_view._openings._roof_weight
	var weight := maxf(room, Phase.phase_weight(_level.showcase.hour))
	return clampf(strength, 0., .75) * lerpf(.6, 1., weight)


func _floor_height(center: Vector2, bottom: float) -> float:
	return _level.terrain.contact_height(center, bottom)

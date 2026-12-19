extends Resource
## One floor of a building. Both boxes are in world metres.
## Put the bottom of the trigger at the standing surface of this floor.
@export var interior := AABB()
## Enclose only the roof and upper storeys that may disappear.
@export var cover := AABB()
## Use only for an isolated beam or roof with its own tight cover box.
## Fade the entire marked section together, including attached roof leaves.
## Leave off for continuous ceilings, where the camera opens a local window.
@export var reveal_whole_section := false

## Seconds for a full reveal or restore at an exterior doorway.
## Shared ceilings still hand off quickly when entering another room.
@export_range(.2, .4, .01, "suffix:s") var exterior_fade_seconds := .35

## Horizontal exit tolerance in metres. No effect on entry or on other floors.
@export_range(0., .3, .01, "suffix:m") var exit_margin := .08

func holds_exit(feet: Vector3) -> bool:
	if not is_finite(exit_margin) or exit_margin <= 0. or not feet.is_finite():
		return false
	var edge := feet.clamp(interior.position, interior.end)
	edge.y = feet.y
	var margin := minf(exit_margin, .3)
	return feet.distance_squared_to(edge) <= margin * margin and contains_feet(edge)


func contains_feet(feet: Vector3) -> bool:
	if not interior.is_finite() or not cover.is_finite() or not interior.has_volume() or not cover.has_volume():
		return false
	# Tolerate floor contact error without admitting a visitor on the roof.
	return interior.has_point(feet) or (feet.y < interior.position.y \
		and interior.has_point(feet + Vector3.UP * .04))


func mask_min(weight: float) -> Vector4:
	return Vector4(cover.position.x, cover.position.y, cover.position.z, weight)


func mask_max(feet_y: float) -> Vector4:
	# The feather starts at +1.8 m. Keep the next half-step solid even
	# while the mask for the lower floor is still fading out.
	var base := maxf(interior.position.y, feet_y - 1.2)
	return Vector4(cover.end.x, cover.end.y, cover.end.z, base)

extends Resource
## One floor of a building. Both boxes are in world metres.
## Put the bottom of the trigger at the standing surface of this floor.
@export var interior := AABB()
## Enclose only the roof and upper storeys that may disappear.
@export var cover := AABB()

func contains_feet(feet: Vector3) -> bool:
	if not interior.is_finite() or not cover.is_finite() or not interior.has_volume() or not cover.has_volume():
		return false
	# Tolerate floor contact error without admitting a visitor on the roof.
	return interior.has_point(feet) or (feet.y < interior.position.y \
		and interior.has_point(feet + Vector3.UP * .04))


func mask_min(weight: float) -> Vector4:
	return Vector4(cover.position.x, cover.position.y, cover.position.z, weight)


func mask_max() -> Vector4:
	return Vector4(cover.end.x, cover.end.y, cover.end.z, interior.position.y)

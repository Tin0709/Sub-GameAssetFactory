extends Resource
## One floor of a building. Both boxes are in world metres.
## Put the bottom of the trigger at the standing surface of this floor.
@export var interior := AABB()
## Runtime identity for a placed building. Map-authored regions retain
## the original shared scope. Never serialize a scene instance ID.
var building_id := 0
## Average diffuse colour of the floor and nearby walls, in sRGB. Black
## disables reflected light on this floor. Paired wings use the first tint.
@export_color_no_alpha var interior_reflectance := Color(.98, .91, .84)
## Fraction of sky hidden by a placed mesh room. Reduce for open roofs.
## Controls the survivor face and hair sky response independently of floor tint.
@export_range(0., 1., .05) var interior_sky_cover := 1.
## Extra trigger footprints for a recessed doorway or an irregular floor.
## X, Z, width, depth in world metres. Share Interior's height and the same
## shell. Keep each inside Cover. These never enlarge the rendering masks.
@export var interior_extensions_xz: Array[Rect2] = []
## Enclose only the roof and upper storeys that may disappear.
@export var cover := AABB()
## Use only for an isolated beam or roof with its own tight cover box.
## Fade the entire marked section together, including attached roof leaves.
## Leave off for continuous ceilings, where the camera opens a local window.
@export var reveal_whole_section := false

## Optional name shared by two touching, non-overlapping sections of an
## L-shaped house. Paired per storey at build time. Use the same name
## upstairs. Both wings use the first region's exterior fade time.
@export var wing_pair: StringName = &""

## For a whole house, set the width of the outside wall band measured
## inward from the cover footprint. Zero keeps the original roof only.
## Author on grid boundaries before building, so hidden floor faces can be capped.
@export_range(0., 8., .5, "suffix:m") var exterior_wall_width := 0.

## Widen the camera opening under the eaves on approach. Zero retains
## the narrow terrain opening and leaves doors intact until entry.
@export_range(0., 1., .05) var exterior_sightline := 1.

## Optional outer wall footprint in world XZ. Leave empty for walls
## flush with the roof. For overhanging eaves, keep this inside Cover.
@export var exterior_wall_xz := Rect2()

## Up to four detached supports or fixtures under this floor's eaves.
## Use whole cell boundaries. Leave gaps for benches and other surroundings.
@export var exterior_pieces_xz: Array[Rect2] = []
## How far below this floor the exterior pieces extend, down to their foot.
## Only affects marked pieces, never the main wall band or the floor.
@export_range(0., 64., .5, "suffix:m") var exterior_piece_drop := 0.
const MAX_PIECES := 4

## MeshInstance3D paths relative to the map or the placed building root.
## Buildings with Include Mesh Children also accept a hinge or group node.
## Every surface must support the building_opening instance uniform.
@export var exterior_mesh_paths: Array[NodePath] = []

## Doors, partitions and tall furniture retained on this floor. Only the
## area in front of the player fades. The same path can be exterior on
## the floor below. With Hide Upper Storeys the building adds that link
## automatically. Requires the interior_sightline instance uniform.
@export var interior_mesh_paths: Array[NodePath] = []

## Optional XZ rectangle for the last stairs crossing the first metre
## of the cover. With a wall band, keeps the stairs and fades the rest
## of that floor with its walls instead of slicing through the landing.
@export var stair_opening_xz := Rect2()

## Seconds for a full reveal or restore at an exterior doorway.
## Shared ceilings still hand off quickly when entering another room.
@export_range(.2, .4, .01, "suffix:s") var exterior_fade_seconds := .35

## Horizontal exit tolerance in metres. No effect on entry or on other floors.
@export_range(0., .3, .01, "suffix:m") var exit_margin := .08

func reflects_interior() -> bool:
	var tint := interior_reflectance
	return reveal_whole_section and (building_id != 0 or wall_width() > 0.) and tint.v > 0. \
		and Vector3(tint.r, tint.g, tint.b).is_finite()


func wall_width() -> float:
	if not reveal_whole_section or not is_finite(exterior_wall_width) or exterior_wall_width <= 0.:
		return 0.
	var footprint := Rect2(cover.position.x, cover.position.z, cover.size.x, cover.size.z)
	if exterior_wall_xz != Rect2():
		if not exterior_wall_xz.is_finite() or not exterior_wall_xz.has_area() or not footprint.encloses(exterior_wall_xz):
			return 0.
		footprint = exterior_wall_xz
	# Reject a band that would swallow the entire interior.
	return exterior_wall_width if exterior_wall_width * 2. < minf(footprint.size.x, footprint.size.y) else 0.


# Distance to the entry volume, restricted to this storey. Do not select
# upper floors from the street or open a building beneath a rooftop player.
func approach_distance(feet: Vector3) -> float:
	if not is_finite(exterior_sightline) or exterior_sightline <= 0. or wall_width() <= 0.:
		return INF
	if not interior.is_finite() or not interior.has_volume() or not cover.is_finite() or not cover.has_volume():
		return INF
	if feet.y < interior.position.y - 1. or feet.y >= interior.end.y:
		return INF
	var distance := feet.distance_to(feet.clamp(interior.position, interior.end))
	for rect in interior_extensions_xz:
		if _valid_extension(rect):
			var box := _extension_box(rect)
			distance = minf(distance, feet.distance_to(feet.clamp(box.position, box.end)))
	return distance


func _valid_extension(rect: Rect2) -> bool:
	return rect.has_area() and rect.is_finite() and Rect2(cover.position.x, cover.position.z,
		cover.size.x, cover.size.z).encloses(rect)


func _extension_box(rect: Rect2) -> AABB:
	return AABB(Vector3(rect.position.x, interior.position.y, rect.position.y),
		Vector3(rect.size.x, interior.size.y, rect.size.y))


func near_interior(feet: Vector3, margin: float) -> bool:
	if interior.grow(margin).has_point(feet):
		return true
	for rect in interior_extensions_xz:
		if _valid_extension(rect) and _extension_box(rect).grow(margin).has_point(feet):
			return true
	return false


func wall_mask() -> Vector4:
	var rect := exterior_wall_xz
	return Vector4(rect.position.x, rect.position.y, rect.end.x, rect.end.y)


func _in_wall(point: Vector3, width: float) -> bool:
	var xz := Vector2(point.x, point.z)
	var rect := exterior_wall_xz
	if rect == Rect2():
		rect = Rect2(cover.position.x, cover.position.z, cover.size.x, cover.size.z)
	return rect.has_point(xz) and not rect.grow(-width).has_point(xz)


# Never extend a detached support beyond this roof or into the living area.
func exterior_piece(index: int, width: float) -> Rect2:
	if width <= 0. or index < 0 or index >= mini(MAX_PIECES, exterior_pieces_xz.size()):
		return Rect2()
	var rect := exterior_pieces_xz[index]
	var roof := Rect2(cover.position.x, cover.position.z, cover.size.x, cover.size.z)
	var wall := roof if exterior_wall_xz == Rect2() else exterior_wall_xz
	if not rect.is_finite() or not rect.has_area() or not roof.encloses(rect) or wall.grow(-width).intersects(rect):
		return Rect2()
	return rect


func has_piece(xz: Vector2, width: float) -> bool:
	for i in mini(MAX_PIECES, exterior_pieces_xz.size()):
		if exterior_piece(i, width).has_point(xz):
			return true
	return false


func stair_mask() -> Vector4:
	var rect := stair_opening_xz
	if not rect.has_area() or not rect.is_finite() or wall_width() == 0.:
		return Vector4.ZERO
	return Vector4(rect.position.x, rect.position.y, rect.end.x, rect.end.y)


func piece_floor() -> float:
	var base := interior.position.y
	if exterior_pieces_xz.is_empty() or not is_finite(exterior_piece_drop):
		return base
	return base - clampf(exterior_piece_drop, 0., 64.)


func reveal_bounds() -> AABB:
	if wall_width() == 0.:
		return cover
	var bounds := cover
	var end := bounds.end
	bounds.position.y = minf(piece_floor(), bounds.position.y)
	bounds.end = end
	return bounds


# First removed elevation in a block column. A column just outside
# the roof can still need a side face if it touches a hidden block.
func cap_height(point: Vector3) -> float:
	if point.x < cover.position.x or point.x >= cover.end.x or point.z < cover.position.z or point.z >= cover.end.z:
		return INF
	var width := wall_width()
	if width > 0.:
		if has_piece(Vector2(point.x, point.z), width):
			return piece_floor()
		if _in_wall(point, width):
			return interior.position.y
		if stair_opening_xz.has_point(Vector2(point.x, point.z)):
			return cover.position.y + 1.
	return cover.position.y


func holds_exit(feet: Vector3) -> bool:
	if not is_finite(exit_margin) or exit_margin <= 0. or not feet.is_finite():
		return false
	if not _on_storey(feet.y):
		return false
	var margin := minf(exit_margin, .3)
	var xz := Vector2(feet.x, feet.z)
	var base := Rect2(interior.position.x, interior.position.z, interior.size.x, interior.size.z)
	if xz.distance_squared_to(xz.clamp(base.position, base.end)) <= margin * margin:
		return true
	for rect in interior_extensions_xz:
		if _valid_extension(rect) and xz.distance_squared_to(xz.clamp(rect.position, rect.end)) <= margin * margin:
			return true
	return false


func _on_storey(y: float) -> bool:
	if not interior.is_finite() or not cover.is_finite() or not interior.has_volume() or not cover.has_volume():
		return false
	# Tolerate floor contact error without admitting a visitor on the roof.
	return y >= interior.position.y - .04 and y <= interior.end.y


func contains_feet(feet: Vector3) -> bool:
	if not _on_storey(feet.y):
		return false
	var point := Vector3(feet.x, interior.position.y, feet.z)
	if interior.has_point(point):
		return true
	for rect in interior_extensions_xz:
		if _valid_extension(rect) and _extension_box(rect).has_point(point):
			return true
	return false


func mask_min(weight: float) -> Vector4:
	return Vector4(cover.position.x, cover.position.y, cover.position.z, weight)


func mask_max(feet_y: float) -> Vector4:
	# The feather starts at +1.8 m. Keep the next half-step solid even
	# while the mask for the lower floor is still fading out.
	var base := maxf(interior.position.y, feet_y - 1.2)
	return Vector4(cover.end.x, cover.end.y, cover.end.z, base)

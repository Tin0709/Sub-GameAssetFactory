extends Resource
## Cropped world-space visibility tiles, ordered by sample hour and packed into R8.

const ZERO := [0., 0., 0., 0., 0., 0., 0., 0., 0., 0., 0., 0., 0., 0., 0., 0.]

@export var texture: ImageTexture3D
@export var origin := Vector3.ZERO
@export var spacing := 1.25
@export var tile := Vector3i.ZERO
@export var columns := 0
@export var hours: PackedFloat32Array
@export var directions: PackedVector3Array
@export var layout_sha256 := ""
## Empty only for fields baked for layouts without imported leaf blocks.
@export var cutout_canopy_signature := ""

func is_valid() -> bool:
	if (texture == null or texture.get_format() != Image.FORMAT_R8 or not origin.is_finite()
			or not is_finite(spacing) or spacing < .25 or columns < 1 or columns > 8
			or tile.x < 2 or tile.y < 2 or tile.z < 2 or hours.size() < 2 or hours.size() > 32
			or directions.size() != hours.size() or layout_sha256.length() != 64
			or (not cutout_canopy_signature.is_empty() and cutout_canopy_signature.length() != 64)):
		return false
	if (texture.get_width() != columns * tile.x or texture.get_depth() != tile.z
			or texture.get_height() != ceili(float(hours.size()) / columns) * tile.y):
		return false
	var previous := -1.
	for index in hours.size():
		var h := hours[index]
		var ray := directions[index]
		if (not is_finite(h) or h < 0. or h >= 24. or h <= previous
				or not ray.is_finite() or ray.y <= 0. or absf(ray.length_squared() - 1.) > .01):
			return false
		previous = h
	return true

func matches_layout(path: String, geometry: Node3D) -> bool:
	if not is_valid() or geometry == null or layout_sha256 != FileAccess.get_sha256(path):
		return false
	if cutout_canopy_signature.is_empty():
		return not geometry.has_imported_leaf_blocks()
	return cutout_canopy_signature == geometry.baked_canopy_source_identity()

func parameters(sun: DirectionalLight3D, energy: float, hour: float, gain: float, ambient_limit: float) -> PackedFloat32Array:
	if (gain <= 0. or hour < hours[0] or hour > hours[hours.size() - 1] or not sun.is_visible_in_tree()
			or not sun.shadow_enabled or minf(energy, sun.light_energy) <= 0.):
		return PackedFloat32Array(ZERO)
	var high := clampi(hours.bsearch(hour), 1, hours.size() - 1)
	var low := high - 1
	var weight := inverse_lerp(hours[low], hours[high], hour)
	if hours[high] - hours[low] > .75 and weight > 0. and weight < 1.:
		return PackedFloat32Array(ZERO)
	var expected := directions[low].slerp(directions[high], weight)
	var error := expected.angle_to(sun.global_basis.z.normalized())
	gain *= 1. - smoothstep(deg_to_rad(.7), deg_to_rad(2.), error)
	if gain <= 0.:
		return PackedFloat32Array(ZERO)
	var color := sun.light_color.srgb_to_linear()
	return PackedFloat32Array([color.r * energy, color.g * energy, color.b * energy, gain,
		low, high, weight, columns, origin.x, origin.y, origin.z, spacing, tile.x, tile.y, tile.z, ambient_limit])

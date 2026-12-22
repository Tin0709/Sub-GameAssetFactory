## EVG1 terrain names mapped to verified 16px Forest albedo. The array is
## transient and attached to the private terrain load, never the exported map.
extends RefCounted

const ATLAS_SHA := "4db8d16e986366be22626ae82e1a9af5382f6987eff0f782ab5a72805292f397"
const TOP := Vector2i(48, 800)
const EDGE := Vector2i(32, 800)
const EARTH := Vector2i(208, 624)
const ROCK := Vector2i(464, 800)
const TRACK := Vector2i(640, 800)
const PEBBLES := Vector2i(112, 800)
const MOSSY := Vector2i(576, 800)
const OVERLAY := 63
var layers := {}


func append_tiles(atlas: Image, sha: String, images: Array[Image]) -> void:
	if sha != ATLAS_SHA or atlas.get_size() != Vector2i(1024, 1024):
		return
	# Forest has two matched turf pairs. Blend before filtering to keep
	# the same green across the lip and the top without a second GPU tap.
	var turf := _tile(atlas, TOP, Vector3.ONE, images[0], .45)
	var edge := _tile(atlas, EDGE, Vector3.ONE, images[1], .45)
	edge.flip_y()
	_add(images, "grass_block_top", turf)
	_add(images, "grass_block_side", edge)
	layers["grass_block_side_overlay"] = OVERLAY
	_add(images, "dirt", _tile(atlas, EARTH, Vector3.ONE, images[2], .45))
	_add(images, "coarse_dirt", _tile(atlas, PEBBLES))
	_add(images, "rooted_dirt", _tile(atlas, TRACK))
	_add(images, "gravel", _tile(atlas, PEBBLES, Vector3(.86, .98, 1.10), images[4], .42))
	_add(images, "dirt_path_top", _tile(atlas, TRACK, Vector3.ONE, images[3], .55))
	_add(images, "dirt_path_side", _tile(atlas, EARTH))
	_add(images, "sand", _tile(atlas, EARTH, Vector3(3.64, 4.66, 3.66), images[2], .15))
	_add(images, "red_sand", _tile(atlas, EARTH, Vector3(2.68, 1.03, .44), images[2], .15))
	_add(images, "podzol_top", _tile(atlas, PEBBLES, Vector3(.93, .7, .50), images[2], .58))
	_add(images, "stone", _tile(atlas, ROCK, Vector3.ONE, images[4], .40))
	_add(images, "andesite", _tile(atlas, MOSSY, Vector3(.82, .82, .88)))
	# Keep long furrows aligned across adjacent fields.
	for wet in [false, true]:
		var rows := _tile(atlas, EARTH, Vector3.ONE, images[2], .58)
		for y in 16:
			for x in 16:
				var gain := (.73 if x % 4 < 2 else 1.) * (.74 if wet else 1.)
				var c := rows.get_pixel(x, y)
				rows.set_pixel(x, y, Color(c.r * gain, c.g * gain, c.b * gain))
		_add(images, "farmland_moist" if wet else "farmland", rows)
	# Material analogues, not verified native IDs for these block names.
	for row in [
		["tuff", MOSSY, Vector3(.56, .59, .61)],
		["diorite", ROCK, Vector3(1.38, 1.38, 1.46)],
		["granite", PEBBLES, Vector3(1.57, 1.03, .92)],
		["snow", EARTH, Vector3(4.65, 6.65, 9.15)],
		["clay", EARTH, Vector3(1.64, 2.46, 3.72)],
		["mud", TRACK, Vector3(.33, .41, .46)],
		["moss_block", TOP, Vector3(.91, 1.09, .71)],
		["podzol_side", EARTH, Vector3(.92, .76, .66)],
	]:
		_add(images, row[0], _tile(atlas, row[1], row[2]))


func _add(images: Array[Image], key: String, tile: Image) -> void:
	layers[key] = images.size()
	tile.generate_mipmaps()
	images.append(tile)


static func _tile(atlas: Image, origin: Vector2i, gain := Vector3.ONE,
		second: Image = null, mix_in := 0.) -> Image:
	var tile := atlas.get_region(Rect2i(origin, Vector2i(16, 16)))
	if second != null or gain != Vector3.ONE:
		for y in 16:
			for x in 16:
				var c := tile.get_pixel(x, y).srgb_to_linear()
				if second != null:
					c = c.lerp(second.get_pixel(x, y).srgb_to_linear(), mix_in)
				tile.set_pixel(x, y, (c * Color(gain.x, gain.y, gain.z)).clamp().linear_to_srgb())
	return tile


# Atlas origins in this EVG1 pack are (4,0) mod 8. Store the other
# half-tile bits in G alongside the layer, retaining R for canopy and crops.
func code(sprite: String, origin: Vector2i, size: Vector2i) -> int:
	if size != Vector2i(16, 16) or origin.x % 8 != 4 or origin.y % 8 != 0:
		return 0
	var layer: int = layers.get(sprite, 0)
	if not layer:
		return 0
	return (layer << 2) | ((origin.x >> 3) & 1) | ((origin.y >> 2) & 2)

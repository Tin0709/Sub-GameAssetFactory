extends RefCounted
## Transient private texture array. Layer order is shared with the terrain shader.
const MANIFEST := "godot_lab/world_map_unified_showcase_v001/terrain_source_atlas_v001/sources.private.json"
const TILE_KEYS := ["grass_top", "grass_side", "dirt", "path", "stone"]
const TILE_SIZE := 16
const NO_ALTERNATE_TILES := Vector4i(-1, -1, -1, -1)
const LUMA := Vector3(.2126, .7152, .0722)

static func load_tiles(alternate_grass := NO_ALTERNATE_TILES, alternate_ground := NO_ALTERNATE_TILES,
		path_mix := 0., append_tiles := Callable()) -> Texture2DArray:
	return _load_surface_arrays(false, alternate_grass, alternate_ground, path_mix, append_tiles).get("grass")

static func load_lab_tiles() -> Dictionary[String, Texture2DArray]:
	return _load_surface_arrays(true)

static func _load_surface_arrays(include_lab_surfaces: bool, alternate_grass := NO_ALTERNATE_TILES,
		alternate_ground := NO_ALTERNATE_TILES, path_mix := 0., append_tiles := Callable()) -> Dictionary[String, Texture2DArray]:
	var surfaces: Dictionary[String, Texture2DArray] = {}
	if not OS.has_feature("editor"):
		return surfaces
	var root := OS.get_environment("MD2_RESEARCH_ROOT")
	if root.is_empty():
		root = OS.get_environment("USERPROFILE").path_join("Desktop/MD2 Research")
	root = root.simplify_path().replace("\\", "/").trim_suffix("/")
	var project := ProjectSettings.globalize_path("res://").simplify_path().replace("\\", "/").trim_suffix("/").to_lower()
	if not root.is_absolute_path() or root.begins_with("res://") or root.begins_with("user://") \
		or root.to_lower() == project or root.to_lower().begins_with(project + "/"):
		return surfaces
	var path := root.path_join(MANIFEST)
	if not FileAccess.file_exists(path):
		return surfaces
	var manifest: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not manifest is Dictionary or manifest.get("schema") != "private_world_map_terrain_atlas_v1" \
		or not manifest.get("atlas") is String or not manifest.get("sha256") is String or not manifest.get("tiles") is Dictionary:
		return surfaces
	var relative: String = manifest.atlas
	if relative.is_absolute_path() or relative.get_extension().to_lower() != "png":
		return surfaces
	var atlas_path := root.path_join(relative.replace("\\", "/")).simplify_path()
	if not atlas_path.begins_with(root + "/extracted/") or not FileAccess.file_exists(atlas_path) \
		or FileAccess.get_sha256(atlas_path) != manifest.sha256:
		return surfaces
	var atlas := Image.load_from_file(atlas_path)
	if atlas == null or atlas.is_empty():
		return surfaces
	var images: Array[Image] = []
	var surface_reflectance := PackedVector3Array()
	for key in TILE_KEYS:
		var offset: Variant = manifest.tiles.get(key)
		if not offset is Array or offset.size() != 2 or not (offset[0] is float or offset[0] is int) \
			or not (offset[1] is float or offset[1] is int):
			return surfaces
		var tile := Rect2i(int(offset[0]), int(offset[1]), TILE_SIZE, TILE_SIZE)
		if not Rect2i(Vector2i.ZERO, atlas.get_size()).encloses(tile):
			return surfaces
		var image := atlas.get_region(tile)
		surface_reflectance.append(_tile_reflectance(image))
		image.generate_mipmaps()
		images.append(image)
	var alternate_side: ImageTexture
	if not include_lab_surfaces and alternate_grass != NO_ALTERNATE_TILES:
		var bounds := Rect2i(Vector2i.ZERO, atlas.get_size())
		var extent := Vector2i(TILE_SIZE, TILE_SIZE)
		var top_rect := Rect2i(Vector2i(alternate_grass.x, alternate_grass.y), extent)
		var side_rect := Rect2i(Vector2i(alternate_grass.z, alternate_grass.w), extent)
		if bounds.encloses(top_rect) and bounds.encloses(side_rect):
			alternate_side = _make_clamped_grass_side(atlas.get_region(side_rect))
			if alternate_side != null:
				var top := atlas.get_region(top_rect)
				top.generate_mipmaps()
				images.append(top)
	var alternate_path: Image
	var alternate_stone: Image
	if not include_lab_surfaces and alternate_ground != NO_ALTERNATE_TILES:
		var bounds := Rect2i(Vector2i.ZERO, atlas.get_size())
		var extent := Vector2i(TILE_SIZE, TILE_SIZE)
		var path_rect := Rect2i(Vector2i(alternate_ground.x, alternate_ground.y), extent)
		var stone_rect := Rect2i(Vector2i(alternate_ground.z, alternate_ground.w), extent)
		if is_finite(path_mix) and path_mix > 0. and bounds.encloses(path_rect):
			alternate_path = _mix_tile(images[3], atlas.get_region(path_rect), clampf(path_mix, 0., 1.))
		if bounds.encloses(stone_rect):
			var stone := atlas.get_region(stone_rect)
			var luma := _tile_reflectance(stone).dot(LUMA)
			if luma > .00001:
				alternate_stone = _mix_tile(images[4], stone, 1., surface_reflectance[4].dot(LUMA) / luma)
	# Optional slots in the shader are grass top 5, path 6, stone 7.
	if alternate_path != null or alternate_stone != null:
		if images.size() == TILE_KEYS.size():
			images.append(images[0])
		images.append(alternate_path if alternate_path != null else images[3])
		if alternate_stone != null:
			images.append(alternate_stone)
	# Optional map-specific layers share this verified decode and array.
	# Do not expose a second file path or read pixels back from the GPU.
	if append_tiles.is_valid():
		append_tiles.call(atlas, manifest.sha256, images)
	var grass := _create_texture(images, surface_reflectance)
	if grass == null:
		return surfaces
	surfaces["grass"] = grass
	if not include_lab_surfaces:
		grass.set_meta(&"grass_side_clamped", _make_clamped_grass_side(images[1]))
		if alternate_side != null:
			grass.set_meta(&"alternate_grass_side", alternate_side)
	if alternate_path != null:
		grass.set_meta(&"alternate_path", true)
	if alternate_stone != null:
		grass.set_meta(&"alternate_stone", true)
	if include_lab_surfaces:
		# All three flat stages share the same verified atlas read and decode.
		for surface in ["dirt", "stone"]:
			var layer := TILE_KEYS.find(surface)
			var variant := images.duplicate()
			var reflectance := surface_reflectance.duplicate()
			variant[0] = images[layer]
			reflectance[0] = surface_reflectance[layer]
			var texture := _create_texture(variant, reflectance)
			if texture != null:
				surfaces[surface] = texture
	return surfaces

static func _tile_reflectance(image: Image) -> Vector3:
	var sum := Vector3.ZERO
	for y in TILE_SIZE:
		for x in TILE_SIZE:
			var color := image.get_pixel(x, y).srgb_to_linear()
			sum += Vector3(color.r, color.g, color.b)
	return sum / float(TILE_SIZE * TILE_SIZE)

static func _mix_tile(source: Image, donor: Image, amount: float, donor_gain := 1.) -> Image:
	var result := source.duplicate() as Image
	result.clear_mipmaps()
	for y in TILE_SIZE:
		for x in TILE_SIZE:
			var base := source.get_pixel(x, y).srgb_to_linear()
			var target := donor.get_pixel(x, y).srgb_to_linear()
			target = Color(target.r * donor_gain, target.g * donor_gain, target.b * donor_gain, target.a)
			result.set_pixel(x, y, base.lerp(target, amount).linear_to_srgb())
	result.generate_mipmaps()
	return result

static func _make_clamped_grass_side(side: Image) -> ImageTexture:
	# At each mip, the reflected row supplies the same edge color across the
	# vertical seam. The horizontal axis still repeats across adjoining blocks.
	var reflected := side.duplicate() as Image
	reflected.clear_mipmaps()
	reflected.flip_y()
	var extent := Vector2i(TILE_SIZE, TILE_SIZE)
	var padded := Image.create_empty(extent.x, extent.y * 2, false, side.get_format())
	padded.blit_rect(side, Rect2i(Vector2i.ZERO, extent), Vector2i.ZERO)
	padded.blit_rect(reflected, Rect2i(Vector2i.ZERO, extent), Vector2i(0, extent.y))
	padded.generate_mipmaps()
	return ImageTexture.create_from_image(padded)

static func _create_texture(images: Array[Image], surface_reflectance: PackedVector3Array) -> Texture2DArray:
	var texture := Texture2DArray.new()
	if texture.create_from_images(images) != OK:
		return null
	# Low-frequency reflectance used by the local receiver, with no texture readback.
	texture.set_meta("surface_reflectance", surface_reflectance)
	return texture

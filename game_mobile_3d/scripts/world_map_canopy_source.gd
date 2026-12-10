extends RefCounted
## The bake samples the same alpha coverage used by the portable leaf material.

const ALPHA_SCISSOR := .5

static func cutout_mask(material: BaseMaterial3D) -> Array:
	if material == null or material.albedo_texture == null:
		return []
	var image := material.albedo_texture.get_image()
	if image == null or (image.is_compressed() and image.decompress() != OK):
		return []
	var size := image.get_size()
	if size.x == 0 or size.y == 0:
		return []
	var alpha := material.albedo_color.a
	if not is_finite(alpha):
		return []
	var mask := PackedByteArray()
	mask.resize(size.x * size.y)
	if image.get_format() == Image.FORMAT_RGBA8:
		var rgba := image.get_data()
		var first_opaque := 0
		while first_opaque < 256 and Color8(0, 0, 0, first_opaque).a * alpha < ALPHA_SCISSOR:
			first_opaque += 1
		for pixel in mask.size():
			mask[pixel] = int(rgba[pixel * 4 + 3] >= first_opaque)
	else:
		for y in size.y:
			for x in size.x:
				mask[y * size.x + x] = int(image.get_pixel(x, y).a * alpha >= ALPHA_SCISSOR)
	return [size, mask]

static func signature(geometry: Node3D) -> String:
	var kinds: Array = geometry._leaf_sources.keys()
	if kinds.is_empty():
		return ""
	kinds.sort()
	var hash := HashingContext.new()
	hash.start(HashingContext.HASH_SHA256)
	hash.update(var_to_bytes(["gaf-cutout-canopy:1", ALPHA_SCISSOR, kinds]))
	var material_masks: Dictionary = {}
	for kind: String in kinds:
		var parts: Array = geometry._parts[kind]
		hash.update(var_to_bytes(parts.size()))
		for part: Dictionary in parts:
			var mesh: Mesh = part.mesh
			hash.update(var_to_bytes([part.transform, mesh.get_surface_count()]))
			for index in mesh.get_surface_count():
				var material := mesh.surface_get_material(index) as BaseMaterial3D
				if material == null:
					return ""
				var key := [material.albedo_texture, material.albedo_color.a]
				if not material_masks.has(key):
					material_masks[key] = cutout_mask(material)
				var mask: Array = material_masks[key]
				if mask.is_empty():
					return ""
				var arrays := mesh.surface_get_arrays(index)
				hash.update(var_to_bytes([mesh.surface_get_primitive_type(index),
					arrays[Mesh.ARRAY_VERTEX], arrays[Mesh.ARRAY_TEX_UV], arrays[Mesh.ARRAY_INDEX], mask[0]]))
				hash.update(mask[1])
	return hash.finish().hex_encode()

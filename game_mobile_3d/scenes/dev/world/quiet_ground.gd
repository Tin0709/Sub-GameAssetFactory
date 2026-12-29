extends RefCounted

# Desktop reference inputs stay outside res://. Never persist the generated resource.
static func load_reference() -> Array[Image]:
	var pack := ZIPReader.new()
	if not OS.has_feature("editor") or pack.open(OS.get_system_dir(OS.SYSTEM_DIR_DESKTOP).path_join("MD2 Grass Block.zip")) != OK:
		return []
	var result: Array[Image] = []
	for face in ["top", "top_2", "side", "bottom"]:
		var color := Image.new()
		var data := Image.new()
		if color.load_png_from_buffer(pack.read_file("MD2 Grass Block/grass_block_%s.png" % face)) != OK or data.load_png_from_buffer(pack.read_file("MD2 Grass Block/MRES/grass_block_%s_MRES.png" % face)) != OK:
			return []
		if color.get_size() != Vector2i(16,16) or data.get_size()!=color.get_size():
			return []
		color.convert(Image.FORMAT_RGBA8)
		for y in 16:
			for x in 16:
				var c := color.get_pixel(x,y)
				c.a = data.get_pixel(x,y).g
				color.set_pixel(x,y,c)
		if face=="side": color.flip_y()
		result.append(color)
	pack.close()
	return result

static func setup(mat:ShaderMaterial,args:PackedStringArray):
	var ref := "soil=B" in args
	if "soil=A" in args: return
	var refined := not ref and "soil=C" not in args
	if refined and "soil=D" not in args:
		# Explicit historical and instrumented passes need the original pigment paths.
		for key in args:
			if key in ["old_ground","px32","turf_proof","plain_sprigs","soil_flags","raised_lanes","root_ring"] or key.begins_with("omit_") or key.begins_with("paint="): return
	var images := load_reference() if ref else preload("quiet_tiles.gd").tiles()
	if images.is_empty():
		push_error("Local MD2 Grass Block.zip reference unavailable")
		return
	var flags := "#define QUIET_SOIL\n"
	if refined:
		flags+="#define REFINED_SOIL\n"
		if "sod_corn" not in args:flags+="#define SEED_ROWS\n"
		if "rim_light" in args: flags+="#define SOD_LIGHT\n"
		elif "rim_turn" in args: flags+="#define SOD_TURN\n"
		elif "rim_flat" not in args: flags+="#define SOD_TURN\n#define SOD_FIT\n"
		if "matte" not in args: flags+="#define LEAF_SHEEN\n"
	if ref: flags+="#define ZIP_SOIL\n"
	if "albedo" in args and "gallery" in args: flags+="#define RAW_SOIL\n"
	if not ref and "soil_point" not in args:
		for tile in images: tile.generate_mipmaps()
		flags+="#define SOIL_MIPS\n"
	var array := Texture2DArray.new()
	if array.create_from_images(images)!=OK:
		push_error("Invalid ground texture array")
		return
	mat.shader.code=flags+mat.shader.code
	mat.set_shader_parameter("soil_tiles",array)
	mat.set_shader_parameter("soil_scale",.5 if "ppm8" in args else (.75 if "ppm12" in args else 1.))
	mat.set_shader_parameter("soil_alt","top2" in args)

extends SceneTree

const SunlitMist := preload("res://scripts/terrain_sunlit_mist.gd")

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or DisplayServer.get_name() == "headless" or FileAccess.file_exists(args[1]):
		printerr("Pass the metadata JSON and a new destination .res in a rendering session.")
		quit(1)
		return
	var meta: Variant = JSON.parse_string(FileAccess.get_file_as_string(args[0]))
	var raw_path := args[0].get_basename() + ".r8"
	if not meta is Dictionary or not FileAccess.file_exists(raw_path):
		quit(2)
		return
	var dims := Vector3i(_vector(meta.get("dimensions", [])))
	var plane := dims.x * dims.y
	var payload := FileAccess.get_file_as_bytes(raw_path)
	if (dims[dims.min_axis_index()] < 2 or dims.x > 256 or dims.y > 256 or dims.z > 256
			or payload.size() != plane * dims.z or FileAccess.get_sha256(raw_path) != meta.get("sha256", "")):
		quit(3)
		return
	var slices: Array[Image] = []
	for z in dims.z:
		slices.append(Image.create_from_data(dims.x, dims.y, false, Image.FORMAT_R8,
			payload.slice(z * plane, (z + 1) * plane)))
	var field := SunlitMist.new()
	field.texture = ImageTexture3D.new()
	if field.texture.create(Image.FORMAT_R8, dims.x, dims.y, dims.z, false, slices) != OK:
		quit(4)
		return
	field.origin = _vector(meta.get("origin", []))
	field.spacing = float(meta.get("step", 0.))
	field.tile = Vector3i(_vector(meta.get("size", [])))
	field.columns = int(meta.get("columns", 0))
	field.layout_sha256 = meta.get("layout_sha256", "")
	field.cutout_canopy_signature = meta.get("cutout_canopy_signature", "")
	for sample: Dictionary in meta.get("rows", []):
		field.hours.append(float(sample.get("hour", -1.)))
		field.directions.append(_vector(sample.get("incoming", [])))
	if not field.is_valid():
		printerr("Invalid sunlit mist metadata.")
		quit(5)
		return
	quit(ResourceSaver.save(field, args[1], ResourceSaver.FLAG_COMPRESS))

func _vector(values: Array) -> Vector3:
	return Vector3(values[0], values[1], values[2]) if values.size() == 3 else Vector3.ZERO

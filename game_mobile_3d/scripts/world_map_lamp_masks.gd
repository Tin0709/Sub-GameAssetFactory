extends RefCounted

# Small, per-material bank. Keep the original texture at normal and close zoom.
const STEPS := 16
var masks: Array[Texture2D] = []
var index := 0
var initialized := false

func prepare(source: Texture2D, gain: float) -> void:
	if source == null or source.get_size() != Vector2(32, 32):
		return
	var img := source.get_image()
	if img == null or (img.is_compressed() and img.decompress() != OK):
		return
	masks.append(source)
	var frames: Array[Image] = []
	for i in STEPS:
		frames.append(Image.create(32, 32, false, Image.FORMAT_RGB8))
	for y in 32:
		for x in 32:
			var base := img.get_pixel(x, y)
			var sum := Color(0, 0, 0, 0)
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					var sample := img.get_pixel(clampi(x+dx, 0, 31), clampi(y+dy, 0, 31))
					sum += sample.srgb_to_linear() * float((2-absi(dx))*(2-absi(dy)))
			var filtered := (sum * (gain / 16.)).linear_to_srgb()
			for i in STEPS:
				frames[i].set_pixel(x, y, base.lerp(filtered, float(i+1)/STEPS))
	for frame in frames:
		masks.append(ImageTexture.create_from_image(frame))

func update(material: Material, target: int, gain: float) -> void:
	if not initialized:
		initialized = true
		prepare(material.get_shader_parameter("glow_map") if material is ShaderMaterial else material.emission_texture, gain)
	if masks.is_empty() or index == target:
		return
	index = target
	if material is ShaderMaterial:
		material.set_shader_parameter("glow_map", masks[index])
	else:
		material.emission_texture = masks[index]

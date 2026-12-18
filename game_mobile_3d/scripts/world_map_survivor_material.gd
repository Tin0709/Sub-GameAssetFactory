extends RefCounted
## Calibrated against the checksum-verified Lab GLBs from the local Skin.blend.
## Green codes come from each outfit's MRES palette and hair UVs, not albedo.
## Hair, eyes and leather codes, then (roughness, specular) for hair and cloth.
const PROFILES := {
	"Jade":  [201, 180, -1, Vector2(.61, .40), Vector2(.92, .22)],
	"Rex":   [197, 164, 190, Vector2(.57, .43), Vector2(.94, .20)],
	"Jake":  [199, 156, 192, Vector2(.66, .36), Vector2(.91, .23)],
	"Rowan": [188, 157, 168, Vector2(.58, .42), Vector2(.91, .24)],
	"Finn":  [196, 165, 184, Vector2(.62, .41), Vector2(.90, .24)],
	"Ivy":   [192, 154, 181, Vector2(.68, .34), Vector2(.93, .20)],
	"Reid":  [192, 154, 181, Vector2(.60, .40), Vector2(.90, .24)],
}

# Relative response under the hip lamp. Rowan's face is already warm in
# the red fringe, while Rex and Finn lose more contrast under their hair.
const LAMP_WRAP := {
	"Jade": .84, "Rex": 1., "Jake": .90, "Rowan": .68,
	"Finn": 1., "Ivy": .85, "Reid": .95,
}

# Vertical face response to diffuse sky when the key light is behind the head.
const SKY_WRAP := {
	"Jade": .84, "Rex": .98, "Jake": .75, "Rowan": .82,
	"Finn": 1., "Ivy": .74, "Reid": .92,
}

static func build(character: String, mres: Texture2D) -> Texture2D:
	if not PROFILES.has(character) or mres.get_size() != Vector2(64, 64):
		return null
	var profile: Array = PROFILES[character]
	var image := mres.get_image()
	image.convert(Image.FORMAT_RGBA8)
	# Build once per outfit. Reuse the existing roughness sample in both
	# lighting paths. The original image stays intact for native rendering.
	for y in image.get_height():
		for x in image.get_width():
			var texel := image.get_pixel(x, y)
			var code := texel.g8
			var response: Vector2 = profile[4]
			var metal := 0.0
			# A packs mutually exclusive lobes. Hair .25, eyes .5, skin .5 + S.
			var lobe := 0.0
			if texel.a8 > 0:
				response = Vector2(.75, .30)
				lobe = (128.0 + texel.a8) / 255.0
			elif texel.r8 > 0:
				response = Vector2(maxf(.47, texel.g), .43)
				metal = texel.r
			elif code == profile[0]:
				response = profile[3]
				lobe = 64.0 / 255.0
			elif code == profile[1]:
				response = Vector2(.50, .36)
				lobe = 128.0 / 255.0
			elif code == profile[2]:
				response = Vector2(.71, .32)
			elif code == 234:
				response = Vector2(.96, .18)
			image.set_pixel(x, y, Color(response.y, response.x, metal, lobe))
	return ImageTexture.create_from_image(image)

extends RefCounted

const RIM := ["64372f", "71382a", "58362f", "86452d", "60312a", "503933"]
const SPOKES := ["75342a", "5e3029", "843e2c", "513a34"]

static func build(p) -> void:
	var base: Transform3D = p.frame
	var half_step := PI / 12.0
	var face := .72 * cos(half_step)
	var chord := 1.44 * sin(half_step)
	for side in [-1, 1]:
		var hub := base.translated_local(Vector3(side * 1.54, .71, 0))
		# The outer corners meet at the vertices of a twelve-sided iron band.
		for i in 12:
			p.frame = hub.rotated_local(Vector3.RIGHT, (2 * i + 1) * half_step)
			p.box(0, face - .031, 0, .108, .062, chord, RIM[(i + side + 6) % 6], p.METAL)
			if i == 1 or i == 7 or i == 10:
				p.box(side * .055, face - .027, side * .076, .008, .029, .09, "af6137", p.METAL)
		for i in 8:
			p.frame = hub.rotated_local(Vector3.RIGHT, i * TAU / 8.0)
			p.box(0, .36, 0, .042, .622, .044, SPOKES[i % 4], p.METAL)
		p.frame = hub
		p.box(0, 0, 0, .19, .188, .188, "532c27", p.METAL, .026)
		p.box(side * .102, 0, 0, .046, .144, .144, "893f2c", p.METAL, .012)
		p.box(side * .143, 0, 0, .054, .078, .078, "493e36", p.METAL, .009)
	p.frame = base

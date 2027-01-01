extends RefCounted
## Fixed waterwheel. The mill supplies the shaft and both bearings.
const STEP := TAU / 16.0
const OAK := ["866647", "997552", "74583f", "906f50", "796047"]
const RUST := ["54443a", "694737", "464441"]

static func build(p) -> void:
	var axle: Transform3D = p.frame
	var stamping: bool = p.stamp
	p.stamp = false
	p.box(0, 0, 0, .64, .64, 1.19, "674c36", p.WOOD, .026)
	for side in [-1, 1]:
		p.box(0, 0, side * .61, .56, .56, .07, "413d36", p.METAL, .012)
		p.box(0, 0, side * .664, .405, .405, .05, "704d39", p.METAL, .009)
		for x in [-.213, .213]:
			for y in [-.213, .213]:
				p.box(x, y, side * .659, .067, .067, .032, "9d7958", p.METAL)

	# Local X points out from the axle. A broken spoke remains on both cheeks.
	for i in 16:
		p.frame = axle.rotated_local(Vector3.BACK, i * STEP)
		for side in [-1, 1]:
			if i == 2:
				var tip := .88 if side < 0 else 1.21
				p.box((tip + .24) / 2, 0, side * .508, tip - .24, .195, .166, "76573c", p.WOOD, .013)
				p.box(tip + .079, -.052, side * .508, .19, .077, .151, "ac885c", p.WOOD)
				continue
			if i == 1 or i == 3:
				continue
			if i % 2 == 0:
				p.box(1.08, 0, side * .508, 1.68, .205, .166, OAK[(i + 1) % 5], p.WOOD)
				p.box(1.777, 0, side * .616, .484, .133, .064, RUST[i % 3], p.METAL)
				for r in [1.609, 1.928]:
					p.box(r, 0, side * .663, .075, .078, .042, "947050", p.METAL)
			# Alternate the lap depth so the broad faces never coincide.
			var z: float = side * (.518 + .008 * (i % 2))
			if i == 12:
				p.box(1.87, 0, z, .18, .79, .18, "64513d", p.WOOD, .01, 0., true)
				p.box(2.015, 0, z, .11, .823, .18, "394036", p.WOOD, .008, 0., true)
			else:
				p.box(1.925, 0, z, .29, .823, .18, OAK[i % 5], p.WOOD, .0, 0., true)
			if i == 0 or i == 4:
				var sign_y := 1.0 if i == 0 else -1.0
				p.box(1.862, sign_y * .49, z, .104, .19, .158, "b18a59", p.WOOD, .008, 0., true)
				p.box(1.974, sign_y * .44, z, .099, .082, .14, "765539", p.WOOD, 0., 0., true)

		# Float boards span the two rims. A narrow lip catches the current.
		if i == 1 or i == 2:
			continue
		p.frame = axle.rotated_local(Vector3.BACK, (i + .5) * STEP)
		var soaked := i == 11 or i == 12
		p.box(2.04, 0, 0, .45, .104, 1.38, "454537" if soaked else OAK[(i + 3) % 5], p.WOOD, .011)
		if i == 0 or i == 3 or i == 7:
			var offset := -.29 if i == 3 else .29
			p.box(2.251, .074, offset, .13, .116, .78, "846242", p.WOOD, .01)
		else:
			p.box(2.251, .074, 0, .13, .116, 1.35, "303931" if soaked else "a47b4e", p.WOOD, .01)
	p.frame = axle
	p.stamp = stamping

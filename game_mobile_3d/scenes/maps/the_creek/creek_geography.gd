extends RefCounted
## Authored terrain layout. X runs east, negative Z is north.

const ROAD_Z := -4.0
const ROAD_HALF_WIDTH := 3.5
const SIDEWALK_WIDTH := 2.0
const POND_CENTER := Vector2(74, 43)
const POND_HEIGHT := -0.72
const FOOTBRIDGE_CENTER := Vector2(-23, 31)
const CHURCH_PLATFORM_HEIGHT := 4.5
const HOME_PLATFORM_HEIGHT := 0.5

enum Surface { GRASS, DIRT, ROCK, ROAD, SIDEWALK, FARMLAND, GRAVEL, STREAMBED }
enum Water { DRY, CREEK, POND }

const SURFACES: Array[StringName] = [
	&"grass", &"dirt", &"rock", &"road", &"sidewalk", &"farmland", &"gravel", &"streambed",
]
const WATER_NAMES: Array[StringName] = [&"", &"creek", &"pond"]

const CREEK_POINTS: Array[Vector2] = [
	Vector2(-91, -13), Vector2(-86, -10), Vector2(-81, -6), Vector2(-79, 0),
	Vector2(-75, 4), Vector2(-69, 7), Vector2(-63, 11), Vector2(-58, 12),
	Vector2(-55, 16), Vector2(-53, 22), Vector2(-48, 25), Vector2(-43, 28),
	Vector2(-37, 29), Vector2(-30, 29), Vector2(-23, 31), Vector2(-18, 33),
	Vector2(-17, 38), Vector2(-13, 43), Vector2(-9, 47), Vector2(-2, 50),
	Vector2(4.5, 56),
]
const CREEK_RADII: Array[float] = [
	2.4, 2.8, 2.6, 2.4, 2.5, 2.8, 3.2, 2.7, 2.8, 2.4, 2.7,
	2.6, 3.2, 3.0, 2.35, 2.2, 2.75, 3.3, 3.0, 3.15, 3.25,
]
const NEIGHBORHOOD_ROAD: Array[Vector2] = [
	Vector2(-56, -8), Vector2(-56, -25), Vector2(-40, -25), Vector2(-40, -28),
	Vector2(-3, -28), Vector2(-3, -25), Vector2(12, -25), Vector2(12, -15),
]
const CHURCH_TRAIL: Array[Vector2] = [
	Vector2(-69, -23), Vector2(-64, -27), Vector2(-54, -30), Vector2(-53, -35),
	Vector2(-52, -39), Vector2(-58, -44),
]
const FARM_LANE: Array[Vector2] = [
	Vector2(53, 0), Vector2(53, 6), Vector2(50, 9), Vector2(39, 13), Vector2(25, 14),
	Vector2(10, 16), Vector2(4, 20), Vector2(1, 27), Vector2(-4, 31.5),
	Vector2(-13, 31.5), Vector2(-23, 31), Vector2(-31, 27), Vector2(-34, 21),
	Vector2(-38, 14), Vector2(-42, 9), Vector2(-44, 1),
]
const FARM_LOOP: Array[Vector2] = [
	Vector2(3, 23), Vector2(11, 29), Vector2(25, 31), Vector2(40, 31),
	Vector2(54, 30), Vector2(65, 30), Vector2(71, 26), Vector2(71, 22),
	Vector2(64, 19), Vector2(51, 18), Vector2(39, 13),
]
const CREEK_TRAIL: Array[Vector2] = [
	Vector2(-23, 31), Vector2(-27, 37.5), Vector2(-34, 43), Vector2(-42, 47),
	Vector2(-53, 48), Vector2(-67, 43), Vector2(-74, 43),
]
const RIDGE_TRAIL: Array[Vector2] = [
	Vector2(61, -21), Vector2(70, -24), Vector2(76, -30),
	Vector2(77, -40), Vector2(73, -46), Vector2(64, -48),
]
const FORECOURTS: Array[Rect2] = [
	Rect2(-76, -12.5, 18, 4), Rect2(-54, -13, 29, 4),
	Rect2(-20, -13, 16, 4), Rect2(-2, -14, 20, 5), Rect2(20, -14, 28, 5),
]


static func sample(point: Vector2) -> Vector4:
	var x := point.x
	var z := point.y
	var height := _natural_height(point)
	var surface := Surface.GRASS

	if _inside(point, Rect2(-86, -24, 172, 25.5)):
		height = 0.0
	if _inside(point, Rect2(-81, -48.5, 23, 13.0)):
		height = CHURCH_PLATFORM_HEIGHT
	elif _inside(point, Rect2(-59, -48.0, 10, 8.5)):
		height = 4.0
	if x >= -71.5 and x < -67.5 and z >= -35.5 and z < -23.5:
		height = clampf((-z - 25.0) * 0.5, 0.0, CHURCH_PLATFORM_HEIGHT)
		surface = Surface.SIDEWALK
	elif _inside(point, Rect2(-72.5, -38, 7, 3)):
		surface = Surface.SIDEWALK
	elif x < -51.0 and z < -24 and _path_distance_squared(point, CHURCH_TRAIL) <= 1.55 * 1.55:
		height = maxf(height, clampf(snappedf((-z - 24.0) * 0.22, 0.25), 0.0, 4.0))
		surface = Surface.DIRT

	if _inside(point, Rect2(-43, -39, 35, 13)):
		height = HOME_PLATFORM_HEIGHT
	if z < -7.5 and z > -30 and x > -60 and x < 15 and _path_distance_squared(point, NEIGHBORHOOD_ROAD) <= 2.1 * 2.1:
		height = 0.0
		surface = Surface.ROAD
	for apron: Rect2 in FORECOURTS:
		if _inside(point, apron):
			surface = Surface.GRAVEL
			break

	if _inside(point, Rect2(-28, 18.0, 11, 11.5)) or _inside(point, Rect2(2.5, 10.0, 70, 22.5)):
		height = 0.0
	if _inside(point, Rect2(8, 34.0, 25, 17)):
		height = 0.0
		surface = Surface.FARMLAND
	elif _inside(point, Rect2(35, 34.0, 29, 17)):
		height = 0.0
		surface = Surface.DIRT
	if z >= 1.0 and (
		_path_distance_squared(point, FARM_LANE) <= 1.70 * 1.70
		or _path_distance_squared(point, FARM_LOOP) <= 1.60 * 1.60
	):
		height = 0.0
		surface = Surface.DIRT
	if _inside(point, Rect2(8, 23, 57, 6.5)) and surface != Surface.DIRT:
		surface = Surface.GRAVEL
	if x < -20 and z > 30 and _path_distance_squared(point, CREEK_TRAIL) <= 1.65 * 1.65:
		height = minf(height, snappedf(maxf(0.0, (-x - 28.0) * 0.037), 0.25))
		surface = Surface.DIRT
	if x > 60 and z < -18 and _path_distance_squared(point, RIDGE_TRAIL) <= 1.55 * 1.55:
		height = minf(height, snappedf(maxf(0.0, -z - 21.0) * 0.15, 0.25))
		surface = Surface.DIRT

	var water_height: float = NAN
	var water := Water.DRY
	if x < 12.0 and z > -18.0:
		var creek_distance := _creek_distance_from_bank(point)
		if creek_distance <= 0.0:
			water = Water.CREEK
			water_height = _creek_height(z)
			height = minf(height, water_height - (0.65 if creek_distance > -1.05 else 1.0))
			surface = Surface.STREAMBED
		elif creek_distance < 2.35:
			height = minf(height, maxf(0.0 if z > 12 else 0.25, _creek_height(z) + 1.30))
			if creek_distance < 1.0:
				surface = Surface.DIRT

	if x > 61 and z > 31:
		var offset := point - POND_CENTER
		var pond_radius := pow(pow(absf(offset.x) / 9.25, 3.0) + pow(absf(offset.y) / 6.2, 3.0), 1.0 / 3.0)
		var inlet := absf(x - 74) < 1.3 and z >= 33 and z <= 38
		if pond_radius <= 1.0 or inlet:
			water = Water.POND
			water_height = POND_HEIGHT
			height = water_height - (0.55 if pond_radius > 0.76 else 1.15)
			surface = Surface.STREAMBED
		elif pond_radius <= 1.20:
			height = minf(height, 0.0)
			surface = Surface.DIRT

	# X = bed elevation, Y = surface index, Z = water elevation, W = water kind.
	return Vector4(height, surface, water_height, water)


static func street_surface(z: float) -> int:
	var distance := absf(z - ROAD_Z)
	if distance < ROAD_HALF_WIDTH:
		return Surface.ROAD
	if distance < ROAD_HALF_WIDTH + SIDEWALK_WIDTH:
		return Surface.SIDEWALK
	return -1


static func _natural_height(point: Vector2) -> float:
	var x := point.x
	var z := point.y
	var shape := maxf(
		_mound(point, Vector2(-77, -42), Vector2(20, 17), 4.9),
		_mound(point, Vector2(-31, -49), Vector2(26, 13), 3.2)
	)
	shape = maxf(shape, _mound(point, Vector2(-24, 47), Vector2(24, 12), 2.0))
	shape = maxf(shape, _mound(point, Vector2(-70, 35), Vector2(22, 20), 3.4))
	shape = maxf(shape, _mound(point, Vector2(-47, 11), Vector2(18, 10), 1.35))
	shape = maxf(shape, _mound(point, Vector2(-8, 12), Vector2(17, 12), 1.35))
	shape = maxf(shape, _mound(point, Vector2(84, 18), Vector2(14, 26), 2.1))
	shape = maxf(shape, _mound(point, Vector2(17, -42), Vector2(21, 12), 2.5))
	shape = maxf(shape, _mound(point, Vector2(53, -37), Vector2(28, 18), 3.5))
	shape += _cliff_terraces(point)
	var undulation := sin(x * 0.174 + z * 0.114) * cos(z * 0.227 - x * 0.048) * 0.25
	var seams := sin(x * 0.305 - z * 0.207) * sin(z * 0.21 + x * 0.05) * 0.16
	return maxf(0.0, snappedf(shape + undulation + seams + 0.16, 0.25))


static func _mound(point: Vector2, center: Vector2, radius: Vector2, peak: float) -> float:
	var local := (point - center) / radius
	var distance := pow(pow(absf(local.x), 3.0) + pow(absf(local.y), 3.0), 1.0 / 3.0)
	return peak * maxf(0.0, 1.0 - distance)


static func _cliff_terraces(point: Vector2) -> float:
	if point.x < 26 or point.y > -21:
		return 0.0
	var shelves: Array[Vector4] = [
		Vector4(54, -35, 20, 11), Vector4(51, -38, 16.5, 9),
		Vector4(55, -39, 12.5, 6.4), Vector4(57, -43, 7.8, 4.6),
	]
	var value := 0.0
	for i: int in shelves.size():
		var shelf := shelves[i]
		var dx := (point.x - shelf.x) / shelf.z
		var dz := (point.y - shelf.y) / shelf.w
		var edge := pow(absf(dx), 4.0) + pow(absf(dz), 4.0)
		var irregularity := sin(point.x * 0.79 + i) * 0.10 + cos(point.y * 0.66 + i * 0.75) * 0.13
		if edge + irregularity < 1.0:
			value += 1.25 if i < 2 else 1.5
	return value


static func _creek_distance_from_bank(point: Vector2) -> float:
	var best := INF
	for index: int in range(CREEK_POINTS.size() - 1):
		var a := CREEK_POINTS[index]
		var b := CREEK_POINTS[index + 1]
		var delta := b - a
		var t := clampf((point - a).dot(delta) / delta.length_squared(), 0.0, 1.0)
		best = minf(best, point.distance_to(a + delta * t) - lerpf(CREEK_RADII[index], CREEK_RADII[index + 1], t))
	return best


static func _creek_height(z: float) -> float:
	if z < 8.0:
		return -1.04
	if z < 17.0:
		return -1.62
	if z < 27.0:
		return -2.13
	if z < 40.0:
		return -2.61
	if z < 48.0:
		return -2.95
	return -3.25


static func _inside(point: Vector2, area: Rect2) -> bool:
	return area.has_point(point)


static func _path_distance_squared(point: Vector2, path: Array[Vector2]) -> float:
	var closest := INF
	for i: int in range(path.size() - 1):
		var a := path[i]
		var delta := path[i + 1] - a
		var t := clampf((point - a).dot(delta) / delta.length_squared(), 0.0, 1.0)
		closest = minf(closest, point.distance_squared_to(a + delta * t))
	return closest

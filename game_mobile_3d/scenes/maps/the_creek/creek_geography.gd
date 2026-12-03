extends RefCounted
## Authored terrain layout. X runs east, negative Z is north.

const ROAD_Z := -4.0
const ROAD_HALF_WIDTH := 3.5
const SIDEWALK_WIDTH := 2.0
const SITE_SCALE := Vector2(108.0 / 88.0, 1.2)
const POND_SITE := Vector2(74, 43)
const FOOTBRIDGE_SITE := Vector2(-23, 31)
const POND_CENTER := Vector2(POND_SITE.x * SITE_SCALE.x, ROAD_Z + (POND_SITE.y - ROAD_Z) * SITE_SCALE.y)
const FOOTBRIDGE_CENTER := Vector2(FOOTBRIDGE_SITE.x * SITE_SCALE.x, ROAD_Z + (FOOTBRIDGE_SITE.y - ROAD_Z) * SITE_SCALE.y)
const POND_HEIGHT := -0.72
const FOOTBRIDGE_DRY_LANDING_WIDTH := 2.35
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
# X/Z center of each ledge and its cross-channel slope. Sampling on the
# metre grid keeps the cascades stepped even as the channel turns.
const CREEK_LEDGES: Array[Vector3] = [
	Vector3(-67.75, 8.0, 0.60), Vector3(-54.75, 17.0, 0.46),
	Vector3(-45.0, 27.0, 0.68), Vector3(-15.75, 40.0, 0.48),
	Vector3(-6.0, 48.0, 0.58),
]
const POOL_LEVELS: Array[float] = [-1.04, -1.62, -2.13, -2.61, -2.95, -3.25]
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
const PLOWED_FIELD := Rect2(8, 34, 25, 17)
const HARVEST_FIELD := Rect2(35, 34, 29, 17)
const FURROW_HALF_WIDTH := 0.21
const FURROW_SHOULDER := 0.16

# The broad shelf is broken by upright blocks of differing height and depth.
# Areas are grid-aligned and the tallest stamp owns each cell.
const RIDGE_BLOCKS: Array[Array] = [
	[Rect2(44, -42, 26, 11), 2.25, false],
	[Rect2(46, -44, 23, 12), 3.0, false],
	[Rect2(49, -44, 16, 9), 6.25, true],
	[Rect2(51, -44, 11, 7), 7.75, true],
	[Rect2(52, -45, 8, 5), 8.5, false],
	[Rect2(54, -46, 4, 3), 9.0, true],
	[Rect2(42, -38, 2, 3), 3.5, true],
	[Rect2(44, -40, 3, 5), 4.5, true],
	[Rect2(46, -39, 2, 5), 5.5, true],
	[Rect2(47, -36, 2, 4), 4.25, true],
	[Rect2(49, -37, 2, 6), 5.0, true],
	[Rect2(51, -36, 2, 5), 6.5, true],
	[Rect2(53, -37, 1, 4), 7.25, true],
	[Rect2(54, -36, 2, 5), 5.75, true],
	[Rect2(56, -37, 2, 5), 7.5, true],
	[Rect2(58, -36, 2, 5), 6.75, true],
	[Rect2(60, -35, 1, 5), 5.25, true],
	[Rect2(61, -36, 2, 4), 7.0, true],
	[Rect2(63, -36, 2, 5), 4.75, true],
	[Rect2(65, -37, 2, 4), 6.0, true],
	[Rect2(67, -36, 1, 4), 4.5, true],
	[Rect2(68, -35, 2, 3), 3.75, true],
	[Rect2(68, -40, 2, 3), 4.75, true],
	[Rect2(66, -42, 3, 3), 5.75, true],
	[Rect2(64, -43, 2, 4), 6.75, true],
	[Rect2(50, -44, 2, 3), 8.0, true],
	[Rect2(48, -44, 2, 3), 5.75, true],
	[Rect2(45, -43, 2, 3), 3.5, true],
	[Rect2(44, -33, 2, 3), 2.5, true],
	[Rect2(47, -31, 2, 2), 2.75, true],
	[Rect2(50, -30, 1, 2), 3.0, true],
	[Rect2(52, -31, 2, 3), 3.5, true],
	[Rect2(55, -30, 2, 2), 2.75, true],
	[Rect2(58, -31, 2, 3), 3.75, true],
	[Rect2(61, -30, 1, 2), 2.25, true],
	[Rect2(63, -31, 2, 2), 3.75, true],
	[Rect2(66, -31, 2, 3), 2.75, true],
	[Rect2(69, -30, 2, 2), 2.5, true],
	[Rect2(71, -35, 2, 2), 2.25, true],
	[Rect2(42, -32, 1, 1), 1.5, true],
	[Rect2(49, -27, 1, 1), 1.5, true],
	[Rect2(56, -27, 2, 1), 1.5, true],
	[Rect2(65, -27, 2, 1), 1.25, true],
	[Rect2(71, -30, 1, 1), 1.75, true],
]

# The north sidewalk stays continuous, with individual pedestrian and vehicle
# surfaces branching into each town property.
const TOWN_GROUND: Array[Array] = [
	[Rect2(-73.5, -12.2, 10.4, 3.85), Surface.SIDEWALK], # Gas pump frontage
	[Rect2(-77, -15.8, 4.5, 7.7), Surface.ROAD],
	[Rect2(-63.5, -12.4, 4.7, 3.4), Surface.GRAVEL],
	[Rect2(-51.8, -10.8, 18.9, 2.2), Surface.SIDEWALK], # Shops market court
	[Rect2(-42.4, -10.4, 12.6, 1.85), Surface.SIDEWALK],
	[Rect2(-32.3, -13.7, 6.1, 4.9), Surface.ROAD],
	[Rect2(-21.5, -12.4, 9.4, 4.1), Surface.SIDEWALK], # Clinic entrance
	[Rect2(-13.1, -13.3, 4.8, 4.9), Surface.ROAD],
	[Rect2(-3.7, -13.25, 16.3, 4.9), Surface.ROAD], # Fire Station engine bays
	[Rect2(12.6, -13.15, 4.0, 4.9), Surface.SIDEWALK],
	[Rect2(25.4, -12.5, 12.25, 1.2), Surface.SIDEWALK], # Motel room frontage
	[Rect2(21.8, -11.3, 20.7, 3.0), Surface.ROAD],
	[Rect2(-44.15, -31.5, 2.3, 4.2), Surface.SIDEWALK], # Homes
	[Rect2(-33.15, -31.5, 2.3, 4.2), Surface.SIDEWALK],
	[Rect2(-22.15, -31.5, 2.3, 4.2), Surface.SIDEWALK],
	[Rect2(-11.15, -31.5, 2.3, 4.2), Surface.SIDEWALK],
	[Rect2(53.0, -13.2, 2.2, 4.85), Surface.SIDEWALK],
	[Rect2(57.7, -17.2, 2.8, 8.0), Surface.GRAVEL],
	[Rect2(76.0, -14.1, 2.25, 5.75), Surface.SIDEWALK],
]
const PARK_LOOP: Array[Vector2] = [
	Vector2(-39.8, -25), Vector2(-39.8, -21.5), Vector2(-36.3, -19.0),
	Vector2(-32, -18.8), Vector2(-26.1, -18.8), Vector2(-22.0, -20.0),
	Vector2(-22.7, -23.0), Vector2(-27.6, -25.3), Vector2(-34.0, -25.7),
	Vector2(-39.8, -25.0),
]
const PARK_CENTER_WALK: Array[Vector2] = [
	Vector2(-33.5, -29.5), Vector2(-33.5, -25.7), Vector2(-34.2, -23.4),
	Vector2(-33.0, -21.9), Vector2(-32.0, -18.8),
]
const PARK_TOWN_WALK: Array[Vector2] = [
	Vector2(-22, -20), Vector2(-23.6, -18.2), Vector2(-24, -15.7),
	Vector2(-24, -12.2), Vector2(-24, -8.3),
]
const PARK_POCKETS: Array[Array] = [
	[Rect2(-39.15, -24.5, 4.5, 2.8), Surface.DIRT],
	[Rect2(-30.8, -23.6, 5.2, 3.05), Surface.DIRT],
	[Rect2(-33.9, -20.1, 4.4, 2.25), Surface.SIDEWALK],
	[Rect2(-24.2, -21.1, 3.4, 2.3), Surface.SIDEWALK],
]
const FARM_YARDS: Array[Array] = [
	[Rect2(8.2, 24.2, 7.0, 3.8), Surface.GRAVEL], # Farmhouse
	[Rect2(10.0, 27.4, 2.75, 2.6), Surface.DIRT],
	[Rect2(23.65, 22.5, 15.4, 6.4), Surface.GRAVEL], # Barn and tractor court
	[Rect2(25.0, 28.9, 8.6, 2.3), Surface.DIRT],
	[Rect2(51.7, 26.0, 10.3, 4.0), Surface.GRAVEL], # Workshop
	[Rect2(55.2, 29.6, 4.7, 1.7), Surface.DIRT],
]
const CREEK_PATH_WEST: Array[Vector2] = [
	Vector2(-55.0, 0.8), Vector2(-54.6, 4.5), Vector2(-51.1, 7.45),
	Vector2(-46.8, 8.0), Vector2(-42.2, 9.8), Vector2(-39.6, 12.6),
]
const CREEK_PATH_EAST: Array[Vector2] = [
	Vector2(-24.0, 0.8), Vector2(-24.0, 4.85), Vector2(-27.2, 7.1),
	Vector2(-32.1, 7.8), Vector2(-36.4, 10.2), Vector2(-39.6, 12.6),
]
const CREEK_POCKETS: Array[Array] = [
	[Rect2(-40.0, 10.4, 3.85, 3.4), Surface.GRAVEL],
	[Rect2(-39.45, 9.85, 2.9, 4.45), Surface.GRAVEL],
	[Rect2(-29.75, 37.75, 3.2, 2.7), Surface.GRAVEL],
	[Rect2(-29.15, 37.2, 2.6, 3.55), Surface.GRAVEL],
]


static func site_to_world(point: Vector2) -> Vector2:
	return Vector2(point.x * SITE_SCALE.x, ROAD_Z + (point.y - ROAD_Z) * SITE_SCALE.y)


static func world_to_site(point: Vector2) -> Vector2:
	return Vector2(point.x / SITE_SCALE.x, ROAD_Z + (point.y - ROAD_Z) / SITE_SCALE.y)


static func sample(world: Vector2) -> Vector4:
	var point := world_to_site(world)
	var x := point.x
	var z := point.y
	var height := _natural_height(point)
	var surface := Surface.GRASS

	if _inside(point, Rect2(-86, -24, 172, 25.5)):
		height = 0.0
	if _inside(point, Rect2(-81, -48.5, 23, 14.0)):
		height = CHURCH_PLATFORM_HEIGHT
	elif _inside(point, Rect2(-59, -48.0, 10, 8.5)):
		height = 4.0
	if x >= -71.5 and x < -67.5 and z >= -35.5 and z < -23.5:
		height = clampf(snappedf((-z - 25.0) * 0.5, 0.5), 0.0, CHURCH_PLATFORM_HEIGHT)
		surface = Surface.SIDEWALK
	elif _inside(point, Rect2(-72.5, -38, 7, 3)):
		surface = Surface.SIDEWALK
	elif x < -51.0 and z < -24 and _path_distance_squared(point, CHURCH_TRAIL) <= 1.55 * 1.55:
		height = maxf(height, clampf(snappedf((-z - 24.0) * 0.22, 0.25), 0.0, 4.0))
		surface = Surface.DIRT

	if _inside(point, Rect2(-49, -39, 45, 13)):
		height = HOME_PLATFORM_HEIGHT
	if z < -7.5 and z > -30 and x > -60 and x < 15 and _path_distance_squared(point, NEIGHBORHOOD_ROAD) <= 2.1 * 2.1:
		height = 0.0
		surface = Surface.ROAD
	if z < -8.0 and z > -32.0 and x > -80.0 and x < 81.0:
		var paving := _ground_patch(point, TOWN_GROUND)
		if paving >= 0:
			surface = paving
		if x >= -42.0 and x < -19.0 and z >= -30.0:
			var park_ground := _ground_patch(point, PARK_POCKETS)
			if park_ground >= 0:
				surface = park_ground
			elif _path_distance_squared(point, PARK_LOOP) <= 1.0 or (
				_path_distance_squared(point, PARK_CENTER_WALK) <= 0.95 * 0.95
				or _path_distance_squared(point, PARK_TOWN_WALK) <= 0.95 * 0.95
			):
				surface = Surface.SIDEWALK

	if _inside(point, Rect2(-29, 18.0, 12, 11.5)) or _inside(point, Rect2(2.5, 10.0, 70, 22.5)):
		height = 0.0
	if _inside(point, PLOWED_FIELD):
		height = 0.0
		surface = Surface.FARMLAND
	elif _inside(point, HARVEST_FIELD):
		height = 0.0
		surface = Surface.DIRT
	if z >= 1.0 and (
		_path_distance_squared(point, FARM_LANE) <= 1.70 * 1.70
		or _path_distance_squared(point, FARM_LOOP) <= 1.60 * 1.60
	):
		height = 0.0
		surface = Surface.DIRT
	if z > 22.0 and z < 32.0 and x >= 8.0 and x < 63.0:
		var farm_ground := _ground_patch(point, FARM_YARDS)
		if farm_ground >= 0:
			surface = farm_ground
	if z > 0.0 and z < 14.5 and x > -57.0 and x < -22.0 and (
		_path_distance_squared(point, CREEK_PATH_WEST) <= 1.22 * 1.22
		or _path_distance_squared(point, CREEK_PATH_EAST) <= 1.18 * 1.18
	):
		height = minf(height, snappedf(z * 0.045, 0.25))
		surface = Surface.DIRT
	if x < -20 and z > 30 and _path_distance_squared(point, CREEK_TRAIL) <= 1.65 * 1.65:
		height = minf(height, snappedf(maxf(0.0, (-x - 28.0) * 0.037), 0.25))
		surface = Surface.DIRT
	if x > -41.0 and x < -26.0 and z > 9.0 and z < 41.0:
		var creek_ground := _ground_patch(point, CREEK_POCKETS)
		if creek_ground >= 0:
			height = 0.0
			surface = creek_ground
	if x >= 42.0 and x < 74.0 and z <= -27.0 and z >= -47.0:
		for block: Array in RIDGE_BLOCKS:
			var region: Rect2 = block[0]
			var elevation: float = block[1]
			if region.has_point(point) and elevation >= height:
				height = elevation
				surface = Surface.ROCK if block[2] else Surface.GRASS
	if x > 60 and z < -18 and _path_distance_squared(point, RIDGE_TRAIL) <= 1.55 * 1.55:
		height = snappedf(maxf(0.0, -z - 21.0) * 0.135, 0.25)
		surface = Surface.DIRT

	var water_height: float = NAN
	var water := Water.DRY
	if x < 12.0 and z > -18.0:
		var creek_distance := _creek_distance_from_bank(point)
		var creek_y := _creek_height(point)
		var bridge_offset := world - FOOTBRIDGE_CENTER
		# Constrict the water at the bridge to fit its existing deck in world metres.
		if absf(bridge_offset.x) < 5.8 and absf(bridge_offset.y) < 7.0:
			var full_channel := smoothstep(FOOTBRIDGE_DRY_LANDING_WIDTH, 5.8, absf(bridge_offset.x))
			var throat := absf(bridge_offset.y - bridge_offset.x * 0.12) - 1.72
			creek_distance = lerpf(throat / SITE_SCALE.y, creek_distance, full_channel)
		if creek_distance <= 0.0:
			water = Water.CREEK
			water_height = creek_y
			height = minf(height, water_height - (0.65 if creek_distance > -1.05 else 1.0))
			surface = Surface.STREAMBED
		elif creek_distance < 2.35:
			# The uncultivated stretches expose staggered stone shelves at water level.
			# Keep the crossing, trails and authored yards at their walking grades.
			var shelf_width := 0.78 + 0.47 * sin(floorf(world.y * 0.39) * 0.83 + floorf(world.x * 0.38))
			if surface == Surface.GRASS and z > 5.0 and absf(bridge_offset.x) > 6.2 and creek_distance < shelf_width:
				height = snappedf(creek_y + 0.64 + 0.12 * cos(floorf(world.x) * 1.4),0.25)
				surface = Surface.ROCK
			else:
				height = minf(height, maxf(0.0 if z > 12 else 0.25, creek_y + 1.30))
			if surface == Surface.GRASS and creek_distance < 1.0:
				surface = Surface.DIRT
		if water == Water.DRY and absf(bridge_offset.x) < FOOTBRIDGE_DRY_LANDING_WIDTH and absf(bridge_offset.y) <= 4.15:
			height = 0.0
			surface = Surface.DIRT

	if x > 61 and z > 31:
		var offset := point - POND_SITE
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


## The profile is independent of chunk edges. Two field beds share the terrain grid
## with narrower cultivation marks within each metre.
static func furrow_profile(x: float, z: int) -> Vector2:
	var cell := world_to_site(Vector2(x, z))
	var plowed := PLOWED_FIELD.has_point(cell)
	if not plowed and not HARVEST_FIELD.has_point(cell):
		return Vector2.ZERO
	var parcel := PLOWED_FIELD if plowed else HARVEST_FIELD
	var row := z - ceili(site_to_world(parcel.position).y)
	var local_x := cell.x - parcel.position.x
	var start := 1 + (row * 3 + int(plowed)) % 4
	var tail := 1 + (row * 7 + 2) % 3
	var break_at := 9 + (row * 5) % 13
	if local_x < start or local_x >= parcel.size.x - tail:
		return Vector2.ZERO
	if (row % 3 == 1 and absf(local_x - break_at) < 1.05) or (not plowed and row % 7 == 6 and local_x < 9):
		return Vector2.ZERO
	var offset := float((row * 5) % 3 - 1) * 0.067
	var elevation := 0.128 + float((row * 7) % 4) * 0.006
	return Vector2(offset, elevation)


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
	shape = maxf(shape, _mound(point, Vector2(55, -39), Vector2(28, 18), 2.35))
	shape = maxf(shape, _mound(point, Vector2(-85, -51), Vector2(12, 9), 2.1))
	shape = maxf(shape, _mound(point, Vector2(-77, 51), Vector2(16, 10), 1.65))
	shape = maxf(shape, _mound(point, Vector2(84, 49), Vector2(11, 10), 1.15))
	shape = maxf(shape, _mound(point, Vector2(27, -54), Vector2(17, 8), 2.05))

	var undulation := sin(x * 0.174 + z * 0.114) * cos(z * 0.227 - x * 0.048) * 0.25
	var seams := sin(x * 0.305 - z * 0.207) * sin(z * 0.21 + x * 0.05) * 0.16
	return maxf(0.0, snappedf(shape + undulation + seams + 0.16, 0.25))


static func _mound(point: Vector2, center: Vector2, radius: Vector2, peak: float) -> float:
	var local := (point - center) / radius
	var distance := pow(pow(absf(local.x), 3.0) + pow(absf(local.y), 3.0), 1.0 / 3.0)
	return peak * maxf(0.0, 1.0 - distance)


static func _creek_distance_from_bank(point: Vector2) -> float:
	var best := INF
	for index: int in range(CREEK_POINTS.size() - 1):
		var a := CREEK_POINTS[index]
		var b := CREEK_POINTS[index + 1]
		var delta := b - a
		var t := clampf((point - a).dot(delta) / delta.length_squared(), 0.0, 1.0)
		best = minf(best, point.distance_to(a + delta * t) - lerpf(CREEK_RADII[index], CREEK_RADII[index + 1], t))
	return best


static func _creek_height(point: Vector2) -> float:
	for index in CREEK_LEDGES.size():
		var ledge := CREEK_LEDGES[index]
		var cross := clampf(point.x - ledge.x,-3.5,3.5)
		if point.y + cross * ledge.z < ledge.y:
			return POOL_LEVELS[index]
	return POOL_LEVELS[-1]


static func _ground_patch(point: Vector2, patches: Array[Array]) -> int:
	for patch: Array in patches:
		var bounds: Rect2 = patch[0]
		if bounds.has_point(point):
			return int(patch[1])
	return -1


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

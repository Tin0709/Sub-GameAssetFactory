extends RefCounted
## Authored terrain layout. X runs east, negative Z is north.

const ROAD_Z := -4.0
const ROAD_HALF_WIDTH := 3.5
const SIDEWALK_WIDTH := 2.0
const SITE_SCALE := Vector2(108.0 / 88.0, 1.2)
const TOWN_CORE := Rect2(-108.0,-66.0,216.0,132.0)
const EAST_TRAILHEAD_X := 142.75
const EAST_TRAILHEAD_DRIVE_HALF_WIDTH := 2.4
const EAST_STOREHOUSE_SITE := Vector2(146.7,-17.0)
const EAST_TRAILHEAD_YARD := Rect2(140.9,-17.45,10.25,5.55)
const POND_SITE := Vector2(74, 43)
const FOOTBRIDGE_SITE := Vector2(-23, 31)
const POND_CENTER := Vector2(POND_SITE.x * SITE_SCALE.x, ROAD_Z + (POND_SITE.y - ROAD_Z) * SITE_SCALE.y)
const FOOTBRIDGE_CENTER := Vector2(FOOTBRIDGE_SITE.x * SITE_SCALE.x, ROAD_Z + (FOOTBRIDGE_SITE.y - ROAD_Z) * SITE_SCALE.y)
const POND_HEIGHT := -0.72
const POND_INLET_X := 91.5
const POND_CULVERT_SITE := Vector2(POND_INLET_X / SITE_SCALE.x,36.65)
const POND_CULVERT_Z := ROAD_Z + (POND_CULVERT_SITE.y - ROAD_Z) * SITE_SCALE.y
const FOOTBRIDGE_DRY_LANDING_WIDTH := 2.35
const BLOCK_HEIGHT := 1.0
const CHURCH_PLATFORM_HEIGHT := 5.0
const HOME_PLATFORM_HEIGHT := 1.0
const CHURCH_ASCENT_START := Vector2(-69.52,-23.85)
const CHURCH_ASCENT_END := Vector2(-69.52,-33.0)
const CHURCH_FORECOURT := Rect2(-74.25,-38.0,9.9,4.94)
const CHURCHYARD := Rect2(-65.4,-44.1,12.65,9.65)

enum Surface {
	GRASS, DIRT, ROCK, ROAD, SIDEWALK, FARMLAND, GRAVEL, STREAMBED, RIDGE_STONE, RIDGE_PATH,
	FARM_TRACK, FARM_COURT, HARVEST,
}
enum Water { DRY, CREEK, POND }

const SURFACES: Array[StringName] = [
	&"grass", &"dirt", &"rock", &"road", &"sidewalk", &"farmland", &"gravel", &"streambed",
	&"ridge_stone", &"ridge_path",
	&"farm_track", &"farm_court", &"harvest",
]
const WATER_NAMES: Array[StringName] = [&"", &"creek", &"pond"]

const CREEK_POINTS: Array[Vector2] = [
	Vector2(-139,-30), Vector2(-127,-29), Vector2(-114,-24), Vector2(-103,-21),
	Vector2(-91, -13), Vector2(-86, -10), Vector2(-81, -6), Vector2(-79, 0),
	Vector2(-76, 5.1), Vector2(-69.5, 8.2), Vector2(-63, 11), Vector2(-58.4, 12.6),
	Vector2(-55, 16), Vector2(-53, 22), Vector2(-47.3, 24.7), Vector2(-43, 28.6),
	Vector2(-37, 30.0), Vector2(-30, 28.5), Vector2(-23, 31), Vector2(-18, 33.4),
	Vector2(-17, 39), Vector2(-13, 43), Vector2(-8.4, 48), Vector2(-2, 50),
	Vector2(4.5,56), Vector2(6.6,64), Vector2(1.8,70), Vector2(-1.5,79), Vector2(-7.5,87),
]
const CREEK_RADII: Array[float] = [
	3.2, 3.0, 2.65, 3.25,
	2.4, 2.8, 2.6, 2.4, 2.1, 3.6, 3.8, 2.85, 1.7, 2.0, 3.5,
	2.3, 3.75, 2.65, 2.35, 2.15, 3.5, 2.5, 3.85, 2.5, 3.25, 3.0, 3.75, 2.85, 3.35,
]
# Rock sill at the upper narrows. The rest of the elevation falls along the
# stream's shallow reaches, without repeating the same dam shape.
const UPPER_RIFFLE := Vector2(-54.8,17.8)
const WEST_JUNCTION_X := -56.0
const NEIGHBORHOOD_ROAD_HALF_WIDTH := 2.1
const WEST_MAIN_CROSSING_X := -52.4
const WEST_SIDE_CROSSING_Z := -11.65
const PARK_MAIN_CROSSING_X := -24.0
const NEIGHBORHOOD_ROAD: Array[Vector2] = [
	Vector2(WEST_JUNCTION_X, -8), Vector2(WEST_JUNCTION_X, -25), Vector2(-40, -25), Vector2(-40, -28),
	Vector2(-3, -28), Vector2(11.1, -28.4),
]
const EAST_SERVICE_X := 42.7
const EAST_SERVICE_BACK_Z := -32.2
const MOTEL_LOT := Rect2(19.1,-18.55,23.6,9.55)
const FIRE_APRON_EXIT_X := 7.6
const FIRE_APRON_EXIT_HALF_WIDTH := 2.5
const EAST_SERVICE_ROAD: Array[Vector2] = [
	Vector2(10.6,-28.4), Vector2(17.9,-28.4), Vector2(17.9,EAST_SERVICE_BACK_Z),
	Vector2(EAST_SERVICE_X,EAST_SERVICE_BACK_Z), Vector2(EAST_SERVICE_X,-8.4),
]
const EAST_SERVICE_ROAD_HALF_WIDTH := 2.40
const EAST_SERVICE_WALK_EDGE := 3.35
const CHURCH_APPROACH: Array[Vector2] = [
	Vector2(-59.3,-7.7), Vector2(-59.3,-12.25), Vector2(-60.6,-15.9),
	Vector2(-64.25,-18.6), Vector2(-67.8,-21.0), Vector2(-69.52,-23.65),
]
const CHURCHYARD_WALK: Array[Vector2] = [
	Vector2(-68.15,-34.9), Vector2(-64.8,-35.15), Vector2(-63.9,-38.45),
	Vector2(-54.25,-38.45),
]
const CHURCH_BUTTRESSES: Array[Array] = [
	[Vector2(-76.2,-36.85), Vector2(11.6,10.6),5.8],
	[Vector2(-72.75,-30.4), Vector2(7.25,8.55),3.05],
	[Vector2(-66.55,-31.7), Vector2(5.8,7.4),3.65],
	[Vector2(-60.4,-36.75), Vector2(9.25,7.75),5.15],
	[Vector2(-53.95,-39.5), Vector2(9.6,8.75),5.5],
	[Vector2(-51.75,-33.75), Vector2(4.5,4.4),2.6],
]
const FARM_ENTRY_X := 53.0
const FARM_LANE_HALF_WIDTH := 1.70
const FARM_VEHICLE_APPROACH_HALF_WIDTH := 2.38
const FARM_SERVICE_LOOP_HALF_WIDTH := 2.02
const FARM_LANE: Array[Vector2] = [
	Vector2(FARM_ENTRY_X, 0), Vector2(FARM_ENTRY_X, 6), Vector2(50, 9), Vector2(39, 13), Vector2(25, 14),
	Vector2(10, 16), Vector2(4, 20), Vector2(1, 27), Vector2(-4, 31.5),
	Vector2(-13, 31.5), Vector2(-23, 31), Vector2(-31, 27), Vector2(-34, 21),
	Vector2(-38, 14), Vector2(-42, 9), Vector2(-44, 1),
]
const FARM_LOOP: Array[Vector2] = [
	Vector2(3, 23), Vector2(11, 29), Vector2(25, 31), Vector2(40, 31),
	Vector2(54, 30), Vector2(65, 30), Vector2(71, 26), Vector2(71, 22),
	Vector2(64, 19), Vector2(51, 18), Vector2(39, 13),
]
const FARM_FIELD_WALK: Array[Vector2] = [
	Vector2(34.0,31.0), Vector2(34.1,34.0), Vector2(34.1,47.0),
	Vector2(34.3,51.1), Vector2(36.0,53.05),
]
const FARM_POND_WALK: Array[Vector2] = [
	Vector2(64.6,30.0), Vector2(65.9,32.7), Vector2(69.0,35.5), Vector2(72.9,36.65),
	Vector2(78.0,36.65), Vector2(82.8,37.35), Vector2(84.55,43.0),
	Vector2(84.6,47.05), Vector2(81.0,50.9), Vector2(77.15,51.55),
	Vector2(70.6,51.3), Vector2(64.9,50.9),
]
const CREEK_TRAIL: Array[Vector2] = [
	Vector2(-23, 31), Vector2(-27, 37.5), Vector2(-34, 43), Vector2(-42, 47),
	Vector2(-53, 48), Vector2(-67, 43), Vector2(-74, 43),
]
const OUTLYING_TRAILS := [
	[Vector2(-95,1.4),Vector2(-96,5.4),Vector2(-103,9),Vector2(-112,13.8),
		Vector2(-120,13),Vector2(-123,23.4),Vector2(-119,34),Vector2(-110,38),
		Vector2(-100,42),Vector2(-86,46),Vector2(-74,43)],
	[Vector2(66.5,-47.2),Vector2(62.7,-49.8),Vector2(59,-55),Vector2(54,-62),
		Vector2(41,-66),Vector2(34,-72),Vector2(23,-74),Vector2(8,-73),Vector2(1,-68)],
	[Vector2(110,1.5),Vector2(110,9),Vector2(114,17),Vector2(117,25),
		Vector2(113,33),Vector2(103,38),Vector2(94,40),Vector2(84.55,43)],
	[Vector2(-53,48),Vector2(-55,56),Vector2(-51,62),Vector2(-48,68),
		Vector2(-37,72.5),Vector2(-28,73),Vector2(-21,70.5)],
]
const OUTLYING_RISES := [
	[Vector2(-118,-57),Vector2(25,19),2.5], [Vector2(-108,38),Vector2(19,27),2.0],
	[Vector2(-59,71),Vector2(30,18),2.1], [Vector2(-20,-76),Vector2(31,13),2.35],
	[Vector2(39,-70),Vector2(18,14),1.85], [Vector2(105,-51),Vector2(25,21),2.6],
	[Vector2(116,39),Vector2(19,22),1.85], [Vector2(62,72),Vector2(25,19),2.1],
	[Vector2(144,-38.6),Vector2(18,15),3.9], [Vector2(154.1,-58.2),Vector2(14,17),3.25],
	[Vector2(153,24),Vector2(12,17),2.85], [Vector2(145,58),Vector2(15,20),3.8],
]
const EAST_NORTH_WALK: Array[Vector2] = [
	Vector2(142.7,-15.55), Vector2(141.8,-19.0), Vector2(139.2,-23.8),
	Vector2(135.0,-28.85), Vector2(130.5,-30.6), Vector2(123.9,-26.6),
	Vector2(119.8,-19.4), Vector2(119.4,-10.0), Vector2(119.4,-8.05),
]
const EAST_FARM_WALK: Array[Vector2] = [
	Vector2(EAST_TRAILHEAD_X,0.2), Vector2(142.65,7.1), Vector2(145.6,14.9),
	Vector2(143.5,22.8), Vector2(138.8,29.5), Vector2(132.0,32.6),
	Vector2(124.0,29.8), Vector2(117.0,25.0),
]
const RIDGE_TRAIL: Array[Vector2] = [
	Vector2(64.2,-8.0), Vector2(63.8,-17.0), Vector2(63.5,-22.0),
	Vector2(67.3,-25.5), Vector2(71.5,-29.2), Vector2(73.9,-34.3),
	Vector2(74.8,-40.2), Vector2(72.5,-45.5), Vector2(68.0,-48.7), Vector2(62.7,-49.8),
]
const RIDGE_NEIGHBORHOOD_LINK: Array[Vector2] = [
	Vector2(45.2,-25.65), Vector2(47.85,-25.45), Vector2(51.65,-26.2),
	Vector2(55.7,-25.85), Vector2(60.35,-25.1), Vector2(63.,-24.25), Vector2(66.5,-24.77),
]
const RIDGE_BOUNDS := Rect2(36.0,-55.8,44.0,32.8)
const PLOWED_FIELD := Rect2(8, 34, 25, 17)
const HARVEST_FIELD := Rect2(35, 34, 29, 17)
const FURROW_HALF_WIDTH := 0.21
const FURROW_SHOULDER := 0.16

# Main crowns, the lower spurs that connect them, and a few exposed pieces of
# talus at their feet. Each profile is sampled on the one-metre terrain grid.
const RIDGE_OUTCROPS: Array[Array] = [
	[Vector2(50,-40.7),Vector2(9.2,7.0),7.3],
	[Vector2(58.6,-42.6),Vector2(10.1,7.3),9.4],
	[Vector2(66.1,-39.2),Vector2(7.0,7.5),7.5],
	[Vector2(46.8,-35.6),Vector2(5.5,5.5),4.0],
	[Vector2(52.6,-34.4),Vector2(5.4,6.2),5.1],
	[Vector2(60.7,-35.6),Vector2(5.5,6.9),5.7],
	[Vector2(67.8,-34.4),Vector2(5.2,5.0),4.6],
	[Vector2(70.85,-37.7),Vector2(3.2,4.0),3.55],
	[Vector2(51.3,-30.1),Vector2(2.0,2.55),2.5],
	[Vector2(55.4,-30.7),Vector2(2.8,2.25),2.55],
	[Vector2(63.2,-29.2),Vector2(2.9,2.4),2.37],
	[Vector2(42.7,-35.7),Vector2(1.4,2.0),2.45],
	[Vector2(70.2,-31.05),Vector2(1.9,1.65),2.3],
]
const RIDGE_GULLIES: Array[Array] = [
	[Vector2(48.8,-31),Vector2(49.0,-35.5),Vector2(53.0,-40.8)],
	[Vector2(56.3,-29),Vector2(57.9,-34.7),Vector2(58.2,-39.2)],
	[Vector2(67.25,-30.0),Vector2(65.5,-34.8),Vector2(63.85,-40.9)],
]
const RIDGE_SOIL_CAPS: Array[Array] = [
	[Vector2(48.85,-41.45),Vector2(3.65,2.65)],
	[Vector2(56.4,-44.2),Vector2(5.0,2.9)],
	[Vector2(62.75,-43.1),Vector2(3.7,2.9)],
	[Vector2(65.85,-38.2),Vector2(2.7,2.3)],
	[Vector2(51.75,-35.1),Vector2(2.3,2.05)],
	[Vector2(60.0,-35.6),Vector2(2.55,1.8)],
]

# Pedestrian and service surfaces branch from Main Street into each property.
const TOWN_GROUND: Array[Array] = [
	[Rect2(-73.5, -12.2, 10.4, 3.85), Surface.SIDEWALK], # Gas pump frontage
	[Rect2(-72.4, -13.65, 8.0, 1.75), Surface.SIDEWALK], # Pump island to shop door
	[Rect2(-77, -15.8, 4.5, 7.7), Surface.ROAD],
	[Rect2(-63.5, -12.4, 4.7, 3.4), Surface.GRAVEL],
	[Rect2(WEST_MAIN_CROSSING_X-1.49, -16.7, 2.70, 8.65), Surface.SIDEWALK],
	[Rect2(-60.0, WEST_SIDE_CROSSING_Z-1.0, 2.04, 2.0), Surface.SIDEWALK],
	[Rect2(-51.8, -10.8, 18.9, 2.2), Surface.SIDEWALK], # Shops market court
	[Rect2(-42.4, -10.4, 12.6, 1.85), Surface.SIDEWALK],
	[Rect2(-32.3, -13.7, 6.1, 4.9), Surface.ROAD],
	[Rect2(-24.9, -13.7, 12.8, 5.35), Surface.SIDEWALK], # Clinic entrance court
	[Rect2(-24.8, -15.25, 2.85, 2.3), Surface.SIDEWALK], # Connect to the west walk
	[Rect2(-13.1, -13.3, 4.8, 4.9), Surface.ROAD],
	[Rect2(-3.7, -15.8, 16.3, 7.45), Surface.ROAD], # Fire Station engine apron
	[Rect2(12.6, -16.4, 4.0, 8.15), Surface.SIDEWALK],
	[Rect2(18.65, -21.15, 21.75, 2.60), Surface.SIDEWALK], # Motel guest walk
	[Rect2(18.65, -20.0, 1.44, 11.65), Surface.SIDEWALK], # West pedestrian entrance
	[Rect2(39.1, -18.55, 1.35, 4.65), Surface.SIDEWALK], # Separate stalls from the service street
	[Rect2(19.1, -9.05, 21.0, .70), Surface.SIDEWALK], # Main Street footway
	[Rect2(20.0, -18.55, 20.4, 4.65), Surface.ROAD], # Parking stalls
	[Rect2(19.1, -13.95, 23.6, 4.95), Surface.ROAD], # Clear maneuvering aisle
	[Rect2(37.25, -28.75, 3.0, 3.45), Surface.GRAVEL], # Motel waste collection pad
	[Rect2(-44.15, -31.5, 2.3, 4.2), Surface.SIDEWALK], # Homes
	[Rect2(-33.15, -31.5, 2.3, 4.2), Surface.SIDEWALK],
	[Rect2(-22.15, -31.5, 2.3, 4.2), Surface.SIDEWALK],
	[Rect2(-11.15, -31.5, 2.3, 4.2), Surface.SIDEWALK],
	[Rect2(53.0, -13.2, 2.2, 4.85), Surface.SIDEWALK],
	[Rect2(57.28, -18.2, 3.65, 9.35), Surface.GRAVEL], # East garage driveway
	[Rect2(56.1, -16.25, 5.6, 3.25), Surface.GRAVEL], # Turning apron
	[Rect2(61.2, -17.03, 2.65, 1.74), Surface.GRAVEL], # Walk-through to the ridge path
	[Rect2(76.0, -14.1, 2.25, 5.75), Surface.SIDEWALK],
]
const PARK_TOWN_WALK: Array[Vector2] = [
	Vector2(PARK_MAIN_CROSSING_X,-8.0), Vector2(PARK_MAIN_CROSSING_X,-11.9), Vector2(-26.1,-14.55),
	Vector2(-26.8,-16.8), Vector2(-26.5,-18.7), Vector2(-25.6,-20.6),
	Vector2(-25.2,-23.5), Vector2(-27.0,-25.55),
	Vector2(-33.5,-26.05), Vector2(-33.5,-29.1),
]
const PARK_SWING_WALK: Array[Vector2] = [
	Vector2(-33.5,-26.05), Vector2(-36.5,-25.15), Vector2(-36.8,-23.9),
]
const PARK_SEATS_WALK: Array[Vector2] = [
	Vector2(-25.6,-20.6), Vector2(-28.4,-19.4), Vector2(-33.4,-19.5), Vector2(-36.2,-20.45),
]
const CIVIC_PASSAGE: Array[Vector2] = [
	Vector2(-7.45,-8.0), Vector2(-7.45,-13.8), Vector2(-7.75,-16.8),
	Vector2(-7.75,-23.85), Vector2(-5.0,-26.4), Vector2(-3.4,-27.0),
]
const PARK_POCKETS: Array[Array] = [
	[Rect2(-39.15,-24.6,4.65,3.1), Surface.DIRT],
	[Rect2(-30.4,-23.2,4.1,3.0), Surface.DIRT],
	[Rect2(-37.5,-20.9,4.25,2.15), Surface.SIDEWALK],
	[Rect2(-29.2,-18.55,2.05,2.75), Surface.SIDEWALK],
]
const CIVIC_REST_COURT := Rect2(-7.45,-21.65,3.4,2.55)
const CIVIC_SERVICE_YARD := Rect2(-10.66,-20.25,2.56,6.0)
const FARM_FOUNDATIONS: Array[Rect2] = [
	Rect2(7.35,18.1,7.35,7.33), Rect2(24.8,14.6,16.15,10.08),
	Rect2(50.75,20.2,10.6,9.35), Rect2(24.65,11.45,2.75,3.0),
	Rect2(57.5,10.4,9.2,5.1),
]
const FARM_COURTS: Array[Array] = [
	[Vector2(11.55,25.9),Vector2(4.8,3.7)],
	[Vector2(18.4,26.9),Vector2(5.4,3.15)],
	[Vector2(30.0,25.46),Vector2(8.05,4.4)],
	[Vector2(23.95,27.75),Vector2(3.45,2.65)],
	[Vector2(37.1,26.2),Vector2(4.1,3.0)],
	[Vector2(38.0,23.4),Vector2(3.85,2.9)],
	[Vector2(57.3,27.82),Vector2(7.05,3.65)],
	[Vector2(62.45,13.2),Vector2(3.9,2.55)],
]
const CREEK_PATH_WEST: Array[Vector2] = [
	Vector2(WEST_MAIN_CROSSING_X, 0.6), Vector2(-53.1, 2.65), Vector2(-54.6, 4.5), Vector2(-51.1, 7.45),
	Vector2(-46.8, 8.0), Vector2(-42.2, 9.8), Vector2(-39.6, 12.6),
]
const CREEK_PATH_EAST: Array[Vector2] = [
	Vector2(PARK_MAIN_CROSSING_X, 0.8), Vector2(-24.0, 4.85), Vector2(-27.2, 7.1),
	Vector2(-32.1, 7.8), Vector2(-36.4, 10.2), Vector2(-39.6, 12.6),
]
const WEST_TRAIL_LANDING := Rect2(WEST_MAIN_CROSSING_X-1.05, 0.45, 2.1, 1.8)
const PARK_TRAIL_LANDING := Rect2(PARK_MAIN_CROSSING_X-1.05, 0.45, 2.1, 1.8)
const GREENHOUSE_WALK: Array[Vector2] = [
	Vector2(-25.0,25.0), Vector2(-24.8,27.2), Vector2(-24.5,28.6), Vector2(-24.2,30.8),
]
const ORCHARD_PLOT := Rect2(-21.8,14.75,14.9,12.15)
const ORCHARD_HARVEST_PAD := Rect2(-8.38,15.78,4.85,3.55)
const ORCHARD_HARVEST_ENTRY: Array[Vector2] = [
	Vector2(-7.95,20.32), Vector2(-7.15,19.23), Vector2(-7.08,18.6),
]
const ORCHARD_WALK: Array[Vector2] = [
	Vector2(-24.8,27.2), Vector2(-22.0,26.0), Vector2(-21.3,22.9),
	Vector2(-20.0,19.9), Vector2(-16.35,19.8), Vector2(-10.3,19.85),
	Vector2(-7.95,20.35), Vector2(-5.35,21.55), Vector2(-1.9,23.65), Vector2(1.55,25.55),
]
const CREEK_POCKETS: Array[Array] = [
	[Rect2(-40.0, 10.4, 3.85, 3.4), Surface.GRAVEL],
	[Rect2(-39.45, 9.85, 2.9, 4.45), Surface.GRAVEL],
	[Rect2(-29.75, 37.75, 3.2, 2.7), Surface.GRAVEL],
	[Rect2(-29.15, 37.2, 2.6, 3.55), Surface.GRAVEL],
	[Rect2(-26.95, 24.55, 4.3, 2.5), Surface.GRAVEL],
]


static func site_to_world(point: Vector2) -> Vector2:
	return Vector2(point.x * SITE_SCALE.x, ROAD_Z + (point.y - ROAD_Z) * SITE_SCALE.y)


static func world_to_site(point: Vector2) -> Vector2:
	return Vector2(point.x / SITE_SCALE.x, ROAD_Z + (point.y - ROAD_Z) / SITE_SCALE.y)


static func sample(world: Vector2) -> Vector4:
	var point := world_to_site(world)
	var x := point.x
	var z := point.y
	var height := _natural_height(point,world)
	var surface := Surface.GRASS

	if _inside(point, Rect2(-86, -24, 172, 25.5)):
		height = 0.0
	if x < -49.0 and z < -22.0 and z > -51.0:
		var hillside := _church_slope(point,height)
		height = hillside.x
		surface = int(hillside.y) as Surface

	if _inside(point, Rect2(-49, -39, 45, 13)):
		height = HOME_PLATFORM_HEIGHT
	if z < -7.5 and z > -31 and x > -60 and x < 15 \
			and _path_distance_squared(point, NEIGHBORHOOD_ROAD) <= NEIGHBORHOOD_ROAD_HALF_WIDTH * NEIGHBORHOOD_ROAD_HALF_WIDTH:
		height = 0.0
		surface = Surface.ROAD
	if z < -8.0 and z > -32.0 and x > -80.0 and x < 81.0:
		var paving := _ground_patch(point, TOWN_GROUND)
		if paving >= 0:
			surface = paving
		if x > 18.9 and x < 42.9 and z > -28.95 and z < -8.3:
			height = 0.0
		if x >= -41.0 and x < -21.0 and z >= -30.0:
			var park_ground := _ground_patch(point, PARK_POCKETS)
			if park_ground >= 0:
				surface = park_ground
				height = 0.0
			elif surface != Surface.ROAD and (
				_path_distance_squared(point,PARK_TOWN_WALK) <= 0.94 * 0.94
				or _path_distance_squared(point,PARK_SWING_WALK) <= 0.89 * 0.89
				or _path_distance_squared(point,PARK_SEATS_WALK) <= 0.83 * 0.83
			):
				surface = Surface.SIDEWALK
				height = 0.0
		if x > -10.67 and x < -2.2 and z > -28.6:
			if CIVIC_SERVICE_YARD.has_point(point) or CIVIC_REST_COURT.has_point(point) \
					or _path_distance_squared(point,CIVIC_PASSAGE) <= 0.98 * 0.98:
				height = 0.0
				surface = Surface.SIDEWALK
	if x > 7.2 and x < 46.1 and z < -8.2 and z > -36.1:
		var distance := _path_distance_squared(point,EAST_SERVICE_ROAD)
		if distance <= EAST_SERVICE_ROAD_HALF_WIDTH*EAST_SERVICE_ROAD_HALF_WIDTH:
			height = 0.0
			surface = Surface.ROAD
		elif distance <= EAST_SERVICE_WALK_EDGE*EAST_SERVICE_WALK_EDGE and surface != Surface.ROAD:
			height = 0.0
			surface = Surface.SIDEWALK

	if x < -57.8 and x > -73.0 and z > -24.25 and z < -7.75:
		var at_stairs := Rect2(-71.85,-24.25,4.65,2.85).has_point(point)
		if at_stairs or _path_distance_squared(point,CHURCH_APPROACH) <= 1.13 * 1.13:
			height = 0.0
			surface = Surface.SIDEWALK

	if _inside(point, Rect2(-29,18.0,12,11.5)):
		height = 0.0
	if x > 6.0 and x < 68.0 and z >= 10.0 and z <= 30.8:
		for foundation: Rect2 in FARM_FOUNDATIONS:
			if foundation.has_point(point):
				height = 0.0
				break
	if _inside(point, PLOWED_FIELD):
		height = 0.0
		surface = Surface.FARMLAND
	elif _inside(point, HARVEST_FIELD):
		height = 0.0
		surface = Surface.HARVEST
	elif PLOWED_FIELD.grow(0.85).has_point(point) or HARVEST_FIELD.grow(0.85).has_point(point):
		# Leave a working verge between the furrows and the fence posts.
		height = 0.0
	var farm_lane_width := FARM_VEHICLE_APPROACH_HALF_WIDTH if x > 35.0 and z < 16.0 else FARM_LANE_HALF_WIDTH
	if z > 9.0 and z < 32.0 and x >= 5.0 and x < 67.0 and _farm_court(point):
		height = 0.0
		surface = Surface.FARM_COURT
	elif z >= 1.0 and (
		_path_distance_squared(point,FARM_LANE) <= farm_lane_width*farm_lane_width
		or (x > 0.0 and z > 11.0 and _path_distance_squared(point,FARM_LOOP) <= FARM_SERVICE_LOOP_HALF_WIDTH*FARM_SERVICE_LOOP_HALF_WIDTH)
	):
		height = 0.0
		surface = Surface.FARM_TRACK if x >= 2.5 else Surface.DIRT
	var field_walk := x >= 32.0 and x <= 37.5 and _path_distance_squared(point,FARM_FIELD_WALK) <= 1.04 * 1.04
	var pond_walk := x >= 63.0 and z >= 30.0 and _path_distance_squared(point,FARM_POND_WALK) <= 1.12 * 1.12
	if z >= 30.0 and (field_walk or pond_walk):
		height = 0.0
		surface = Surface.FARM_TRACK
	if WEST_TRAIL_LANDING.has_point(point) or PARK_TRAIL_LANDING.has_point(point):
		height = 0.0
		surface = Surface.SIDEWALK
	elif z > 0.0 and z < 14.5 and x > -57.0 and x < -22.0 and (
		_path_distance_squared(point, CREEK_PATH_WEST) <= 1.22 * 1.22
		or _path_distance_squared(point, CREEK_PATH_EAST) <= 1.18 * 1.18
	):
		height = 0.0
		surface = Surface.DIRT
	if x < -20 and z > 30 and _path_distance_squared(point, CREEK_TRAIL) <= 1.65 * 1.65:
		height = 0.0
		surface = Surface.DIRT
	if z > 24.0 and z < 33.0 and x > -27.0 and x < -22.0 and (
		_path_distance_squared(point,GREENHOUSE_WALK) <= 0.88 * 0.88
	):
		height = 0.0
		surface = Surface.DIRT
	if ORCHARD_PLOT.has_point(point) and z < 22.0:
		# The raised planting row has a stepped shoulder with breaks in its edge.
		var verge := 17.65 + 0.55 * sin(x * .82) + 0.28 * cos(x * 1.57)
		if z > verge:
			height = minf(height,0.0)
	if x >= -26.0 and x <= 3.0 and z > 18.0 and z < 29.0 and (
		_path_distance_squared(point,ORCHARD_WALK) <= 1.05 * 1.05
	):
		height = 0.0
		surface = Surface.FARM_TRACK
	if x > -9.35 and x < -3.15 and z > 15.6 and z < 20.45:
		if ORCHARD_HARVEST_PAD.has_point(point) or _path_distance_squared(point,ORCHARD_HARVEST_ENTRY) <= 0.92 * 0.92:
			height = 0.0
			surface = Surface.GRAVEL
	if x > -41.0 and x < -22.0 and z > 9.0 and z < 41.0:
		var creek_ground := _ground_patch(point, CREEK_POCKETS)
		if creek_ground >= 0:
			height = 0.0
			surface = creek_ground
	if RIDGE_BOUNDS.has_point(point) and surface != Surface.ROAD and surface != Surface.SIDEWALK:
		var relief := _ridge_relief(point)
		if relief.x >= height + 0.45:
			height = relief.x
			surface = Surface.RIDGE_STONE if relief.y > 0.0 else Surface.GRASS
	if x > 60 and x < 78 and z < -7.5 and z > -52:
		var distance := sqrt(_path_distance_squared(point,RIDGE_TRAIL))
		var width := 1.04 + 0.14 * sin(z*0.42+x*0.77)
		if distance <= width:
			height = 0.0
			surface = Surface.RIDGE_PATH
		elif z < -23.0 and distance < width+2.5 and surface == Surface.GRASS:
			height *= smoothstep(width,width+2.5,distance)
	if x > 45.0 and x < 68.0 and z > -28.9 and z < -22.0 and surface != Surface.ROAD and surface != Surface.SIDEWALK:
		var distance := sqrt(_path_distance_squared(point,RIDGE_NEIGHBORHOOD_LINK))
		if distance <= 1.13:
			height = 0.0
			surface = Surface.RIDGE_PATH
		elif distance < 2.55 and surface == Surface.GRASS:
			height *= smoothstep(1.13,2.55,distance)
	if not TOWN_CORE.grow(-13.0).has_point(world):
		for trail: Array in OUTLYING_TRAILS:
			var distance := sqrt(_path_distance_squared(point,trail))
			var width := 1.12 + 0.18 * sin(x*.36+z*.62)
			if distance <= width:
				height = 0.0
				if surface == Surface.GRASS or surface == Surface.DIRT:
					surface = Surface.DIRT
				break
			if distance < width+3.0:
				height *= smoothstep(width,width+3.0,distance)
	if x >= 115.2 and x <= 153.0 and z > -33.8 and z < 35.6:
		var footpath := EAST_NORTH_WALK if z < -1.0 else EAST_FARM_WALK
		var distance := sqrt(_path_distance_squared(point,footpath))
		var width := 1.15 + .18*sin(x*.42+z*.67)
		if distance <= width:
			height = 0.0
			surface = Surface.RIDGE_PATH if z < -1.0 else Surface.DIRT
		elif distance < width+2.0 and surface == Surface.GRASS:
			height *= smoothstep(width,width+2.0,distance)
		if EAST_TRAILHEAD_YARD.has_point(point) or Rect2(142.8,-20.2,7.8,4.4).has_point(point):
			height = 0.0
			surface = Surface.GRAVEL
		if z > -13.25 and z < -7.75 and absf(x-EAST_TRAILHEAD_X) <= EAST_TRAILHEAD_DRIVE_HALF_WIDTH:
			height = 0.0
			surface = Surface.ROAD

	var water_height: float = NAN
	var water := Water.DRY
	if x < 12.0 and z > (-35.0 if x < -89.0 else -18.0):
		var bridge_offset := world - FOOTBRIDGE_CENTER
		var near_bridge := absf(bridge_offset.x) < 5.8 and absf(bridge_offset.y) < 7.0
		var creek_distance := _creek_distance_from_bank(point, near_bridge)
		var creek_y := creek_grade(world) + _creek_drop(point)
		# Constrict the water at the bridge to fit its existing deck in world metres.
		if near_bridge:
			var full_channel := smoothstep(FOOTBRIDGE_DRY_LANDING_WIDTH, 5.8, absf(bridge_offset.x))
			var throat := absf(bridge_offset.y - bridge_offset.x * 0.12) - 1.72
			creek_distance = lerpf(throat / SITE_SCALE.y, creek_distance, full_channel)
		if creek_distance <= 0.0:
			water = Water.CREEK
			water_height = creek_y
			var scour := 0.20 * sin(point.x * 0.47 + point.y * 0.28)
			var depth := lerpf(0.31,1.32+scour,smoothstep(0.2,2.65,-creek_distance))
			height = water_height - depth
			surface = Surface.STREAMBED
		elif creek_distance < 5.0 and surface == Surface.GRASS:
			var bank := _creek_bank(point,creek_distance,creek_y,height)
			height = bank.x
			surface = int(bank.y) as Surface
		if water == Water.DRY and absf(bridge_offset.x) < FOOTBRIDGE_DRY_LANDING_WIDTH and absf(bridge_offset.y) <= 4.15:
			height = 0.0
			surface = Surface.DIRT

	if x > 61 and z > 31:
		var offset := point - POND_SITE
		var radius := Vector2(9.15 + 0.66*sin(offset.y*0.55),6.35 + 0.49*cos(offset.x*0.71))
		var shore := (offset + Vector2(offset.y*0.13,offset.x*0.07)).abs() / radius
		var pond_radius := pow(pow(shore.x,2.65)+pow(shore.y,2.65),1.0/2.65)
		pond_radius += 0.065 * sin(offset.x*1.05-offset.y*0.64)
		var inlet := absf(world.x-POND_INLET_X) < 0.51 and z >= 33.8 and z <= 39.4
		var crossing := absf(world.y-POND_CULVERT_Z) < 0.81 and absf(world.x-POND_INLET_X) < 4.9
		if (crossing or pond_walk) and not inlet:
			height = 0.0
			surface = Surface.FARM_TRACK
		elif pond_radius <= 1.0 or inlet:
			water = Water.POND
			water_height = POND_HEIGHT
			height = -1.0 if pond_radius > 0.76 else -2.0
			surface = Surface.STREAMBED
		elif pond_radius <= 1.19 and surface == Surface.GRASS:
			height = minf(height, 0.0)
			surface = Surface.GRAVEL if sin(offset.x*1.1+offset.y*0.5) > 0.58 else Surface.DIRT

	# All solid block surfaces use whole metre levels. Water keeps its
	# independent grade, and a wet cell's bed always remains below it.
	var block_top := snappedf(height,BLOCK_HEIGHT)
	if water != Water.DRY:
		block_top = minf(block_top, floorf((water_height - 0.17) / BLOCK_HEIGHT) * BLOCK_HEIGHT)
	return Vector4(block_top, surface, water_height, water)


## The profile is independent of chunk edges. Two field beds share the terrain grid
## with narrower cultivation marks within each metre.
static func furrow_profile(x: float, z: int) -> Vector2:
	var cell := world_to_site(Vector2(x, z))
	var plowed := PLOWED_FIELD.has_point(cell)
	if not plowed and not HARVEST_FIELD.has_point(cell):
		return Vector2.ZERO
	var parcel := PLOWED_FIELD if plowed else HARVEST_FIELD
	if absf(cell.y-parcel.get_center().y) >= parcel.size.y*0.5-0.5:
		return Vector2.ZERO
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
	var elevation := (0.113 if plowed else 0.08) + float((row * 7) % 5) * 0.009
	return Vector2(offset, elevation)


static func street_surface(z: float, x: float = INF) -> int:
	var distance := absf(z - ROAD_Z)
	if distance < ROAD_HALF_WIDTH:
		return Surface.ROAD
	if distance < ROAD_HALF_WIDTH + SIDEWALK_WIDTH:
		if z < ROAD_Z:
			var site_x := x / SITE_SCALE.x
			if absf(site_x - WEST_JUNCTION_X) <= NEIGHBORHOOD_ROAD_HALF_WIDTH \
					or absf(site_x - EAST_SERVICE_X) <= EAST_SERVICE_ROAD_HALF_WIDTH \
					or absf(site_x - FIRE_APRON_EXIT_X) <= FIRE_APRON_EXIT_HALF_WIDTH \
					or absf(site_x - EAST_TRAILHEAD_X) <= EAST_TRAILHEAD_DRIVE_HALF_WIDTH:
				return Surface.ROAD
		return Surface.SIDEWALK
	return -1


static func _natural_height(point: Vector2,world: Vector2) -> float:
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
	shape = maxf(shape, _mound(point, Vector2(63.35,9.7),Vector2(12.5,6.2),1.63))
	shape = maxf(shape, _mound(point, Vector2(43.2,18.3),Vector2(7.55,8.2),1.54))
	shape = maxf(shape, _mound(point, Vector2(52.0,53.3),Vector2(18.0,5.2),1.38))
	shape = maxf(shape, _mound(point, Vector2(17, -42), Vector2(21, 12), 2.5))
	shape = maxf(shape, _mound(point, Vector2(55, -39), Vector2(28, 18), 2.35))
	shape = maxf(shape, _mound(point, Vector2(67.1,-55.5),Vector2(10.5,6.1),3.1))
	shape = maxf(shape, _mound(point, Vector2(76.4,-52.5),Vector2(6.7,4.3),2.4))
	shape = maxf(shape, _mound(point, Vector2(-85, -51), Vector2(12, 9), 2.1))
	shape = maxf(shape, _mound(point, Vector2(-77, 51), Vector2(16, 10), 1.65))
	shape = maxf(shape, _mound(point, Vector2(84, 49), Vector2(11, 10), 1.15))
	shape = maxf(shape, _mound(point, Vector2(27, -54), Vector2(17, 8), 2.05))
	for rise: Array in OUTLYING_RISES:
		shape = maxf(shape, _mound(point,rise[0],rise[1],rise[2]))

	var undulation := sin(x * 0.174 + z * 0.114) * cos(z * 0.227 - x * 0.048) * 0.25
	var seams := sin(x * 0.305 - z * 0.207) * sin(z * 0.21 + x * 0.05) * 0.16
	var distance := (world.abs() - TOWN_CORE.size*.5).max(Vector2.ZERO).length()
	var detail := lerpf(1.0,0.19,smoothstep(0.0,12.0,distance))
	return maxf(0.0, snappedf(shape + (undulation + seams)*detail + 0.16, 0.25))


static func _mound(point: Vector2, center: Vector2, radius: Vector2, peak: float) -> float:
	var local := ((point - center) / radius).abs()
	if maxf(local.x, local.y) >= 1.0:
		return 0.0
	var distance := pow(pow(local.x, 3.0) + pow(local.y, 3.0), 1.0 / 3.0)
	return peak * maxf(0.0, 1.0 - distance)


static func _farm_court(point: Vector2) -> bool:
	var chipped_edge := 0.10 + 0.065 * sin(point.x*0.76+point.y*1.36)
	for court: Array in FARM_COURTS:
		if _mound(point,court[0],court[1],1.0) > chipped_edge:
			return true
	return false


static func _church_slope(point: Vector2, natural_height: float) -> Vector2:
	var height := natural_height
	var surface := Surface.GRASS
	for spur: Array in CHURCH_BUTTRESSES:
		height = maxf(height,_mound(point,spur[0],spur[1],spur[2]))
	if height > 1.6 and sin(point.x * 1.31 + point.y * 0.86) + cos(point.y * 0.95) > 0.81:
		surface = Surface.RIDGE_STONE
	# The church and burial plots sit on level shoulders of the same hill.
	if Rect2(-75.25,-45.4,10.6,10.6).has_point(point) or CHURCHYARD.has_point(point):
		height = CHURCH_PLATFORM_HEIGHT
		surface = Surface.GRASS
	if CHURCH_FORECOURT.has_point(point) or _path_distance_squared(point,CHURCHYARD_WALK) <= 0.83 * 0.83:
		height = CHURCH_PLATFORM_HEIGHT
		surface = Surface.SIDEWALK
	# Leave the cell below the top of the ramp low enough for its landing.
	if absf(point.x-CHURCH_ASCENT_START.x) < 1.61 and point.y >= -34.35 and point.y < -23.5:
		var grade := inverse_lerp(CHURCH_ASCENT_START.y,CHURCH_ASCENT_END.y,point.y + 0.47)
		height = floorf(clampf(grade,0.0,1.0) * CHURCH_PLATFORM_HEIGHT)
		surface = Surface.SIDEWALK
	return Vector2(height,surface)


static func _ridge_relief(point: Vector2) -> Vector2:
	var peak := 0.0
	for outcrop: Array in RIDGE_OUTCROPS:
		var offset := ((point - (outcrop[0] as Vector2)) / (outcrop[1] as Vector2)).abs()
		if maxf(offset.x, offset.y) >= 1.0:
			continue
		var distance := pow(pow(offset.x,2.5) + pow(offset.y,2.5),0.4)
		peak = maxf(peak,float(outcrop[2]) * maxf(0.0,1.0 - pow(distance,1.5)))
	if peak < 0.8:
		return Vector2.ZERO
	var joints := sin(point.x*1.12+point.y*0.32) * cos(point.y*0.95-point.x*0.20)
	var shelves := sin(point.x*0.59-point.y*0.88)
	var cut := 0.0
	for gully: Array in RIDGE_GULLIES:
		cut = maxf(cut,1.55 * (1.0 - smoothstep(0.18,1.73,sqrt(_path_distance_squared(point,gully)))))
	var height := peak + 0.42*joints + 0.23*shelves - cut
	if height >= 3.5 and cut < 0.65:
		for cap: Array in RIDGE_SOIL_CAPS:
			var soil := _mound(point,cap[0],cap[1],1.0)
			if soil > 0.22 + 0.13*joints + 0.09*shelves:
				return Vector2(height,0.0)
	var exposed := height >= 3.5 or height >= 1.75 and shelves + joints*0.45 >= -0.58
	return Vector2(height,float(exposed))


static func _creek_distance_from_bank(point: Vector2, near_bridge: bool) -> float:
	# Outside the bridge blend, distances beyond 5 site units do not affect the cell.
	# Include the 0.45 unit erosion noise envelope in the segment bounds.
	var best := INF if near_bridge else 5.5
	for index: int in range(CREEK_POINTS.size() - 1):
		var a := CREEK_POINTS[index]
		var b := CREEK_POINTS[index + 1]
		var radius_a := CREEK_RADII[index]
		var radius_b := CREEK_RADII[index + 1]
		var reach := best + maxf(radius_a, radius_b)
		if point.x < minf(a.x,b.x) - reach or point.x > maxf(a.x,b.x) + reach:
			continue
		if point.y < minf(a.y,b.y) - reach or point.y > maxf(a.y,b.y) + reach:
			continue
		var delta := b - a
		var t := clampf((point - a).dot(delta) / delta.length_squared(), 0.0, 1.0)
		best = minf(best, point.distance_to(a + delta * t) - lerpf(radius_a, radius_b, t))
	if point.y > 2.0:
		best += 0.29 * sin(point.x * 0.81 + point.y * 0.68) + 0.16 * cos(point.x * 1.23 - point.y * 0.57)
	return best


static func creek_grade(world: Vector2) -> float:
	var z := world_to_site(world).y
	return -1.04 - 0.34 * smoothstep(1.0,14.0,z) - 0.62 * smoothstep(19.0,37.0,z) \
		- 0.66 * smoothstep(37.0,56.0,z) - 0.38 * smoothstep(56.0,87.0,z)


static func _creek_drop(point: Vector2) -> float:
	var sill := point - UPPER_RIFFLE
	return -0.56 if sill.y + clampf(sill.x,-2.4,2.4) * 0.51 >= 0.0 else 0.0


## Cross-sections alternate between narrow ledges and wider low gravel bars.
## The terrain mesh exposes the erosion in discretized stone and soil treads.
static func _creek_bank(point: Vector2, distance: float, water_y: float, natural: float) -> Vector2:
	var shelf := 0.75 + 0.48 * sin(point.x * 0.53 + point.y * 0.43)
	var bank_width := 3.35 + 1.25 * sin(point.x * 0.18 - point.y * 0.41)
	var exposed := ceilf((water_y + 0.10) / BLOCK_HEIGHT) * BLOCK_HEIGHT
	var grade := smoothstep(shelf,bank_width+0.8,distance)
	var height := minf(natural,lerpf(exposed,natural,grade))
	if distance < shelf + 0.35:
		var ground := Surface.GRAVEL if sin(point.x*0.37+point.y*0.36) > -0.1 else Surface.ROCK
		return Vector2(height,ground)
	if distance < bank_width - 0.6 and height < natural - 0.5 and floori(point.x-point.y) % 5 != 0:
		return Vector2(height,Surface.DIRT)
	return Vector2(height,Surface.GRASS)


static func _ground_patch(point: Vector2, patches: Array[Array]) -> int:
	for patch: Array in patches:
		var bounds: Rect2 = patch[0]
		if bounds.has_point(point):
			return int(patch[1])
	return -1


static func _inside(point: Vector2, area: Rect2) -> bool:
	return area.has_point(point)


static func _path_distance_squared(point: Vector2, path: Array) -> float:
	var closest := INF
	for i: int in range(path.size() - 1):
		var a: Vector2 = path[i]
		var delta: Vector2 = path[i + 1] - a
		var t := clampf((point - a).dot(delta) / delta.length_squared(), 0.0, 1.0)
		closest = minf(closest, point.distance_squared_to(a + delta * t))
	return closest

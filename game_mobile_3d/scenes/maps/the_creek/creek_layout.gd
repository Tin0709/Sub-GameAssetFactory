extends RefCounted
## Survey of the reference board. X is east, negative Z is north.
## Footprints use the assembled, unscaled Godot dimensions.

const Geography = preload("res://scenes/maps/the_creek/creek_geography.gd")

const CHUNK_SIZE := 24
const REFERENCE_X_SCALE := 108. / 88.
const REFERENCE_Z_SCALE := 1.20
const STREET_Z := -4.
const BARN_PLAN_SCALE := Vector2(1.40,1.22)
const BARN_PORTAL_Z := 3.70
const SPAWN := Vector2(-42, -8.1)
const DISTRICTS: Array[String] = ["Town", "Neighborhood", "Farms", "ChurchHill", "CreekValley", "Cliffs"]
const REVIEW_POINTS := {
	"Main Street": Vector2(-43, -1),
	"Town Park": Vector2(-25.2,-23.5),
	"Motel Parking": Vector2(34.7,-12.65),
	"East Service Road": Vector2(36.4,Geography.EAST_SERVICE_BACK_Z),
	"East Cottage Garage": Vector2(59.3,-13.75),
	"Ridge Footpath": Vector2(54.5,-26.0),
	"Church": Vector2(-69, -35),
	"Farms": Vector2(31, 27),
	"Farm Pond": Vector2(72.4,36.65),
	"Creek": Vector2(-25, 28),
	"Cliffs": Vector2(69.2,-27.2),
	"East Trailhead": Vector2(146.0,-12.05),
	"Orchard Harvest": Vector2(-7.12,18.75),
}

# Southern lips of the raised cottage plots in world metres.
const HOME_STAIR_LANDINGS: Array[Vector2] = [
	Vector2(-52.75,-31.5), Vector2(-39.25,-35.5), Vector2(-25.75,-35.5), Vector2(-12.25,-35.5),
]

const BUILDINGS := [
	["Town", "gas_station", "Gas Station", -68., -13., 8.6, 8.6, true],
	["Town", "shops", "Shops", -42., -14., 23.8, 9.1, true],
	["Town", "clinic", "Clinic", -17., -15., 15.0, 10.0, true],
	["Town", "fire_station", "Fire Station", 6., -18.8, 22.7, 13.8, true],
	["Town", "small_motel", "Small Motel", 31., -23.4, 15.0, 8.5, true],
	["Neighborhood", "house_gray", "East Cottage", 54., -15., 8.0, 6.0, false],
	["Neighborhood", "house_garage", "East Cottage Garage", 59., -19., 5.6, 5.8, false],
	["Neighborhood", "house_terracotta", "East Farm Cottage", 77., -16., 8.5, 6.0, false],
	["Neighborhood", "house_red", "Red Cottage", -43., -33., 8.2, 6.0, false],
	["Neighborhood", "house_gray", "Grey Cottage", -32., -33., 8.0, 6.0, false],
	["Neighborhood", "house_charcoal", "Charcoal Cottage", -21., -33., 8.0, 6.0, false],
	["Neighborhood", "house_terracotta", "Terracotta Cottage", -10., -33., 8.5, 6.0, false],
	["ChurchHill", "church", "Church", -70., -40., 9.5, 9.5, true],
	["Farms", "farmhouse", "Farmhouse", 11., 22., 7.4, 7.0, true],
	["Farms", "barn", "Red Barn", 31., 20., 18.4, 10.9, true],
	["Farms", "silo", "Silo", 26., 13., 3.1, 3.1, false],
	["Farms", "workshop", "Farm Workshop", 56., 25., 11.2, 10., true],
	["Farms", "greenhouse", "Greenhouse", -25., 22., 6.4, 6.4, true],
	["Neighborhood", "east_trail_storehouse", "East Trail Storehouse", Geography.EAST_STOREHOUSE_SITE.x, Geography.EAST_STOREHOUSE_SITE.y, 7.0, 5.6, true],
]

const PROPS := [
	["Neighborhood","swing",-37.,-23.,0.], ["Neighborhood","slide",-28.,-22.,90.],
	["Neighborhood","picnic",-34.65,-19.4,0.],
	["Neighborhood","park_notice",-28.65,-17.35,0.],
	["Neighborhood","park_bench",-36.8,-19.95,0.],
	["Neighborhood","park_bench",-30.85,-25.15,180.],
	["Town","park_bench",-5.68,-21.1,90.],
	["CreekValley","picnic",-38.,12.,12.], ["CreekValley","footbridge",-23.,31.,-6.],
	["Farms","culvert",Geography.POND_CULVERT_SITE.x,Geography.POND_CULVERT_SITE.y,0.],
]

# The furnished cottage doorway and the side of the bed in the GLB's local frame.
const COTTAGE_ROOMS := {
	"house_gray": [Vector2(.542,2.165),-1.0],
	"house_red": [Vector2(1.201,2.015),-1.0],
	"house_charcoal": [Vector2(.442,2.045),1.0],
	"house_terracotta": [Vector2(.247,2.145),-1.0],
}
const DEEPER_COTTAGES := ["house_gray", "house_charcoal", "house_red", "house_terracotta"]
const COTTAGE_DEPTH_EXTENSION := 1.20
const COTTAGE_FURNITURE_REAR_SHIFT := .93
const CHURCH_NAVE_EXTENSION := 1.50

const TREE_ANCHORS := [
	Vector2(-84,-34), Vector2(-82,-49), Vector2(-61.25,-22.8), Vector2(-50.8,-43.8),
	Vector2(-34,-45), Vector2(-19,-42), Vector2(-3,-43), Vector2(15,-42),
	Vector2(37,-21), Vector2(-48,-21), Vector2(-40.2,-20.7),
	Vector2(-31.8,-24.1),Vector2(-37.6,-19.8),Vector2(-10.5,-22.25),
	Vector2(-76,6), Vector2(-68,12), Vector2(-43,9), Vector2(-27,13),
	Vector2(-11,10), Vector2(4,7), Vector2(18,5), Vector2(27,4),
	Vector2(67,4), Vector2(81,4),
	# Windbreaks on the open farm slopes and trees framing the pond.
	Vector2(13.35,12.15),Vector2(17.1,11.0),Vector2(20.25,10.1),
	Vector2(33.1,10.2),Vector2(38.0,9.5),Vector2(42.1,9.4),
	Vector2(66.65,17.1),Vector2(70.5,14.0),Vector2(74.05,13.5),
	Vector2(81.05,33.1),Vector2(86.0,36.65),Vector2(85.95,49.95),
	# The ridge is framed by a western grove and a tree line above its eastern
	# trail, leaving the footpath and the faces in the central hollow visible.
	Vector2(36.8,-35.1),Vector2(37.9,-39.7),Vector2(40.4,-43.8),
	Vector2(43.5,-49.2),Vector2(47.7,-50.2),Vector2(52.3,-51.5),
	Vector2(48.0,-26.9),Vector2(51.6,-25.1),Vector2(55.5,-26.7),
	Vector2(48.5,-41.6),Vector2(55.7,-44.75),Vector2(62.75,-43.05),
	Vector2(63.2,-53.6),Vector2(67.1,-54.2),Vector2(70.7,-53.5),Vector2(74.5,-52.8),
	Vector2(76.4,-45.8),Vector2(78.3,-42.8),
	Vector2(79.2,-30.2),Vector2(82.0,-27.4),
]

const ORCHARD_TREES: Array[Vector2] = [
	Vector2(-18.75,16.2), Vector2(-13.8,16.2), Vector2(-9.35,16.2),
	Vector2(-18.75,24.95), Vector2(-13.8,24.95), Vector2(-9.35,24.95),
]

## Box proxies for large fixed contents. Coordinates are metres in each exported
## building's local X/Y/Z frame. Each pair is center, then box dimensions.
const FARMHOUSE_DEPTH_EXTENSION := 1.20
const FARMHOUSE_KITCHEN_COLLISION := [
	[Vector3(-1.19,.67,-1.77),Vector3(2.24,.98,.63)],
	[Vector3(-2.04,.55,.22),Vector3(.61,.78,.70)],
]
const FARMHOUSE_BED_COLLISION := [Vector3(1.462,.525,-2.285),Vector3(1.245,.71,1.778)]
const CLINIC_COUCH_COLLISION := [
	[Vector3(-4.337,.919,-1.776),Vector3(.816,.934,2.094)],
	[Vector3(2.716,.919,-1.629),Vector3(.816,.934,2.094)],
]
const CLINIC_SWINGS := {
	"Door_Exam": 1.39,
	"Door_Treatment": -1.39,
	"Door_Supply": -1.39,
}
const FIRE_ENGINE_COLLISION := [Vector3(-8.286,1.07,.260),Vector3(3.054,2.13,7.236)]
const GAS_STATION_WIDER_AISLE_COLLISION := [
	[Vector3(-1.477,.56,-1.546),Vector3(.512,1.05,1.375)],
	[Vector3(.053,.604,-1.633),Vector3(.551,1.148,1.561)],
	[Vector3(1.451,.604,-1.633),Vector3(.551,1.148,1.561)],
]
const GAS_STORE_DEPTH_EXTENSION := 1.10
const GAS_STORE_REAR_FURNITURE_COLLISION := [
	[Vector3(-2.047,.886,-3.674),Vector3(.547,1.691,1.300)], # Coolers
	[Vector3(-.316,.709,-4.180),Vector3(1.442,1.365,.491)], # Stock rack
	[Vector3(-1.349,.604,-4.133),Vector3(.324,1.161,.584)], # Hand truck
	[Vector3(.631,.181,-4.158),Vector3(.302,.316,.276)], # Mop bucket
	[Vector3(2.834,.446,-1.006),Vector3(.649,.808,1.002)], # Chest freezer
]
const SHOPS_ROOM_COLLISION := [
	# Grocery display runs and both legs of the checkout.
	[Vector3(-7.395,.818,-.100),Vector3(.863,1.494,2.885)],
	[Vector3(-4.855,.819,-.100),Vector3(.863,1.496,2.885)],
	[Vector3(-10.582,1.16,-.740),Vector3(.684,2.18,2.994)], # Refrigerators
	[Vector3(-9.325,.500,2.550),Vector3(2.85,.858,.730)],
	[Vector3(-10.425,.500,1.915),Vector3(.650,.858,.730)],
	[Vector3(-9.745,.965,-2.853),Vector3(1.68,1.788,.592)], # Stock shelves
	[Vector3(-6.410,.965,-2.853),Vector3(1.66,1.788,.592)],
	[Vector3(-9.865,.451,-2.010),Vector3(.592,.760,.592)], # Service cart
	# Diner booths, stools, counter and cook line.
	[Vector3(-1.555,.557,2.120),Vector3(1.508,.972,1.808)],
	[Vector3(-1.555,.557,.300),Vector3(1.508,.972,1.808)],
	[Vector3(.605,.415,2.105),Vector3(.396,.690,.396)],
	[Vector3(.605,.415,1.300),Vector3(.396,.690,.396)],
	[Vector3(.605,.415,.490),Vector3(.396,.690,.396)],
	[Vector3(1.155,.561,1.419),Vector3(.635,.980,2.918)],
	[Vector3(1.728,.561,2.506),Vector3(.716,.980,.744)],
	[Vector3(2.665,.545,-.480),Vector3(.812,.948,.897)], # Range
	[Vector3(2.665,2.050,-.476),Vector3(.926,.503,1.048)], # Range hood
	[Vector3(2.763,.490,1.307),Vector3(.710,.838,1.640)], # Prep and sink
	# Garage lift columns are separate. Leave a drivable lane between them.
	[Vector3(5.315,1.149,1.390),Vector3(.271,2.154,.300)],
	[Vector3(7.485,1.149,1.390),Vector3(.271,2.154,.300)],
	[Vector3(8.385,.579,-.710),Vector3(2.22,1.016,.603)],
	[Vector3(10.215,1.013,-.650),Vector3(1.302,1.884,.620)],
	[Vector3(10.495,.600,.240),Vector3(.778,1.058,.487)],
	[Vector3(10.455,.146,1.780),Vector3(.708,.150,.708)],
	[Vector3(10.575,.240,2.510),Vector3(.682,.338,.640)],
]

const WORKSHOP_COLLISION := [
	[Vector3(-.710,.627,-2.361),Vector3(4.690,1.016,.991)], # Workbench
	[Vector3(2.614,1.262,-2.342),Vector3(1.530,2.286,1.304)], # Main shelving
	[Vector3(-2.735,.337,2.164),Vector3(.577,.500,.637)], # Left front crate
	[Vector3(-3.085,.394,.951),Vector3(.628,.566,.677)],
	[Vector3(2.655,.360,2.213),Vector3(.647,.493,.718)], # Right front crate
	[Vector3(5.054,1.090,-1.250),Vector3(1.618,1.942,.760)], # Side shelving
	[Vector3(5.537,.343,1.510),Vector3(.594,.448,.625)], # Moved side crate
	[Vector3(5.615,.382,.574),Vector3(.677,.526,.663)],
	[Vector3(5.545,.306,-.180),Vector3(.387,.374,.364)], # Barrel
	[Vector3(5.661,.448,2.244),Vector3(.391,.614,.284)], # Fuel can
	[Vector3(4.090,.564,4.758),Vector3(1.990,.994,1.246)], # Yard wagon
]

const INTERIOR_COLLISION := {
	"gas_station":[
		[Vector3(-1.30,.54,-1.25),Vector3(.48,.99,1.29)],
		[Vector3(-.11,.58,-1.63),Vector3(.50,1.08,1.48)],
		[Vector3(1.29,.58,-1.63),Vector3(.50,1.08,1.48)],
	],
	"shops":[
		[Vector3(-7.39,.73,-.26),Vector3(.79,1.38,3.10)],
		[Vector3(-4.86,.73,-.26),Vector3(.79,1.38,3.10)],
		[Vector3(-10.56,1.08,-.74),Vector3(.64,2.06,2.88)],
		[Vector3(-1.55,.48,2.13),Vector3(1.36,.86,1.65)],
		[Vector3(-1.55,.48,.30),Vector3(1.36,.86,1.60)],
		[Vector3(1.37,.52,1.03),Vector3(.69,.99,3.54)],
	],
	"clinic":[
		[Vector3(-3.54,.87,2.27),Vector3(2.95,.81,.59)],
		[Vector3(-4.73,.86,1.30),Vector3(.61,.82,1.49)],
		[Vector3(1.13,.73,.73),Vector3(2.17,.53,.58)],
		[Vector3(5.44,1.23,-.69),Vector3(.81,1.55,3.41)],
	],
	"fire_station":[
		[Vector3(-7.85,1.08,.60),Vector3(2.38,2.13,5.67)],
		[Vector3(-7.90,.50,-4.50),Vector3(3.26,.91,.92)],
	],
	"small_motel":[
		[Vector3(-5.01,.55,-1.60),Vector3(1.55,1.03,2.22)],
		[Vector3(-.68,.55,-1.53),Vector3(1.66,1.03,2.34)],
		[Vector3(3.58,.55,-1.60),Vector3(1.55,1.03,2.22)],
	],
	"church":[
		[Vector3(.035,.81,1.51),Vector3(1.49,.86,.50)],
		[Vector3(.035,.81,.69),Vector3(1.49,.86,.50)],
		[Vector3(.035,.81,-.13),Vector3(1.49,.86,.50)],
		[Vector3(.035,.81,-.95),Vector3(1.49,.86,.50)],
		[Vector3(2.80,.81,1.51),Vector3(1.49,.86,.50)],
		[Vector3(2.80,.81,.69),Vector3(1.49,.86,.50)],
		[Vector3(2.80,.81,-.13),Vector3(1.49,.86,.50)],
		[Vector3(2.80,.81,-.95),Vector3(1.49,.86,.50)],
		[Vector3(1.42,1.03,-2.56),Vector3(1.40,.77,.72)],
	],
	"farmhouse":FARMHOUSE_KITCHEN_COLLISION + [
		[Vector3(1.46,.52,-1.085),Vector3(1.23,.71,1.73)],
		[Vector3(-.116,.56,1.12),Vector3(1.04,.74,.71)],
	],
	"house_garage":[
		[Vector3(0.,.586,-1.77),Vector3(2.49,1.03,1.47)],
		[Vector3(-1.29,.43,.51),Vector3(.98,.72,1.47)],
		[Vector3(1.53,.38,-.50),Vector3(.59,.65,.99)],
	],
	"east_trail_storehouse":[
		[Vector3(-2.12,.54,-1.39),Vector3(1.46,.94,.74)],
		[Vector3(2.37,.86,-.55),Vector3(.55,1.56,2.58)],
	],
	"barn":[
		[Vector3(-2.57,.70,-.17),Vector3(3.36,1.17,5.82)],
	],
	"greenhouse":[
		[Vector3(-1.405,.285,.43),Vector3(1.42,.48,3.06)],
		[Vector3(1.435,.285,.33),Vector3(1.42,.48,2.96)],
	],
	"workshop":[
		[Vector3(-.71,.61,-2.36),Vector3(4.53,.98,.92)],
	],
}


static func from_reference(point: Vector2) -> Vector2:
	return Vector2(point.x*REFERENCE_X_SCALE, STREET_Z+(point.y-STREET_Z)*REFERENCE_Z_SCALE)


static func to_reference(point: Vector2) -> Vector2:
	return Vector2(point.x/REFERENCE_X_SCALE, STREET_Z+(point.y-STREET_Z)/REFERENCE_Z_SCALE)


static func building_site(item: Array) -> Vector2:
	return from_reference(Vector2(item[3],item[4])).snapped(Vector2(.25,.25))


static func building_delta(id: String) -> Vector2:
	for item: Array in BUILDINGS:
		if item[1] == id:
			return building_site(item)-Vector2(item[3],item[4])
	return Vector2.ZERO


static func building_clearance(point: Vector2) -> bool:
	for entry: Array in BUILDINGS:
		var delta := (point - building_site(entry)).abs()
		if delta.x < entry[5] * .5 + 2. and delta.y < entry[6] * .5 + 3.:
			return false
	return true


static func planting_allowed(point: Vector2) -> bool:
	var reference := to_reference(point)
	if Geography.RIDGE_BOUNDS.has_point(reference):
		return false
	if reference.y < 1. and reference.y > -24.:
		return false
	if reference.x > 3. and reference.y > 9. and reference.y < 53.:
		return false
	if Geography.ORCHARD_PLOT.grow(1.05).has_point(reference):
		return false
	# Keep the uphill gameplay view clear between the foot of the stairs and the church.
	if Rect2(-69.2,-34.35,3.45,5.5).has_point(reference):
		return false
	if Geography.CHURCHYARD.grow(0.75).has_point(reference) or Rect2(-46,-27,28,10).has_point(reference):
		return false
	return building_clearance(point)

extends RefCounted
## Survey of the reference board. X is east, negative Z is north.
## Footprints use the assembled, unscaled Godot dimensions.

const CHUNK_SIZE := 24
const SPAWN := Vector2(-43, -0.5)
const DISTRICTS: Array[String] = ["Town", "Neighborhood", "Farms", "ChurchHill", "CreekValley", "Cliffs"]
const REVIEW_POINTS := {
	"Main Street": Vector2(-43, -1),
	"Church": Vector2(-69, -35),
	"Farms": Vector2(31, 27),
	"Creek": Vector2(-25, 28),
	"Cliffs": Vector2(51, -29),
}

const BUILDINGS := [
	["Town", "gas_station", "Gas Station", -68., -13., 8.6, 8.6, true],
	["Town", "shops", "Shops", -42., -14., 23.8, 9.1, true],
	["Town", "clinic", "Clinic", -17., -15., 15.0, 10.0, true],
	["Town", "fire_station", "Fire Station", 6., -16., 22.7, 13.8, true],
	["Town", "small_motel", "Small Motel", 31., -14., 15.0, 8.5, true],
	["Neighborhood", "house_gray", "East Cottage", 54., -15., 8.0, 6.0, false],
	["Neighborhood", "house_terracotta", "East Farm Cottage", 77., -16., 8.5, 6.0, false],
	["Neighborhood", "house_red", "Red Cottage", -43., -33., 8.2, 6.0, false],
	["Neighborhood", "house_gray", "Grey Cottage", -32., -33., 8.0, 6.0, false],
	["Neighborhood", "house_charcoal", "Charcoal Cottage", -21., -33., 8.0, 6.0, false],
	["Neighborhood", "house_terracotta", "Terracotta Cottage", -10., -33., 8.5, 6.0, false],
	["ChurchHill", "church", "Church", -70., -40., 9.5, 9.5, true],
	["Farms", "farmhouse", "Farmhouse", 11., 22., 7.4, 7.0, true],
	["Farms", "barn", "Red Barn", 31., 20., 13.7, 8.5, true],
	["Farms", "silo", "Silo", 26., 13., 2.7, 2.7, false],
	["Farms", "workshop", "Farm Workshop", 56., 25., 11.2, 10., true],
	["Farms", "greenhouse", "Greenhouse", -25., 22., 6.4, 6.4, true],
]

const PROPS := [
	["Neighborhood","swing",-37.,-23.,0.], ["Neighborhood","slide",-28.,-22.,90.],
	["Neighborhood","picnic",-32.,-19.,0.], ["Neighborhood","picnic",-22.,-20.,90.],
	["CreekValley","picnic",-38.,12.,12.], ["CreekValley","footbridge",-23.,31.,-6.],
	["Farms","culvert",73.,37.,0.],
]

const TREE_ANCHORS := [
	Vector2(-84,-34), Vector2(-82,-49), Vector2(-57,-35), Vector2(-51,-44),
	Vector2(-34,-45), Vector2(-19,-42), Vector2(-3,-43), Vector2(15,-42),
	Vector2(37,-46), Vector2(37,-29), Vector2(37,-21), Vector2(68,-41),
	Vector2(76,-34), Vector2(66,-24), Vector2(-48,-21), Vector2(-33,-21),
	Vector2(-76,6), Vector2(-68,12), Vector2(-43,9), Vector2(-27,13),
	Vector2(-11,10), Vector2(4,7), Vector2(18,5), Vector2(27,4),
	Vector2(67,4), Vector2(81,4), Vector2(-13,22), Vector2(-18,21),
	Vector2(-11,27), Vector2(-19,26), Vector2(-15,17),
]


static func building_clearance(point: Vector2) -> bool:
	for entry: Array in BUILDINGS:
		var delta := (point - Vector2(entry[3], entry[4])).abs()
		if delta.x < entry[5] * .5 + 2. and delta.y < entry[6] * .5 + 3.:
			return false
	return true


static func planting_allowed(point: Vector2) -> bool:
	if point.y < 1. and point.y > -24.:
		return false
	if point.x > 3. and point.y > 9. and point.y < 53.:
		return false
	if Rect2(-64,-46,15,12).has_point(point) or Rect2(-46,-27,28,10).has_point(point):
		return false
	return building_clearance(point)

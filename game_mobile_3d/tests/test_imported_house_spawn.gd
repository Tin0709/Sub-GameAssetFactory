extends SceneTree

const Map := preload("res://scripts/world_map.gd")
const Region := preload("res://scripts/roof_reveal_region.gd")

func _initialize() -> void:
	var world := Map.new()
	world.runtime = {"offset": [-12, 1, 7], "border": {"min": [-12, -2, -12], "max": [12, 14, 12]}}
	var house := Region.new()
	house.interior = AABB(Vector3(-3, 1, -3), Vector3(6, 3, 6))
	house.cover = AABB(Vector3(-4, 4, -4), Vector3(8, 1, 8))
	house.exterior_wall_width = 1.
	house.reveal_whole_section = true
	world.roof_reveal_regions.append(house)
	for x in range(-8, 8):
		for z in range(-8, 8):
			var column := Vector2i(x + 12, z - 7)
			var high := 4. if x >= -4 and x < 4 and z >= -4 and z < 4 else 0.
			world.columns[column] = high
			world.solid_intervals[column] = [Vector2(high - 1., high)]
	var failures: Array[String] = []
	var original := world.find_spawn()
	if not is_equal_approx(original.y, 5.02):
		failures.append("unmarked import changed")
	world.prefer_exterior_spawn = true
	var outside := world.find_spawn()
	if not is_equal_approx(outside.y, 1.02) or world._over_house(outside):
		failures.append("spawn must clear exterior and eaves")
	house.cover = AABB(Vector3(-10, 4, -10), Vector3(20, 1, 20))
	if world.find_spawn() != original:
		failures.append("no outdoor space must use validated original spawn")
	world.columns.clear()
	if world.find_spawn().is_finite():
		failures.append("do not invent a position with no valid floor")
	world.free()
	print("HOUSE_SPAWN failures=", failures)
	quit(int(not failures.is_empty()))

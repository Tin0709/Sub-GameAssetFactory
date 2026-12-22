extends SceneTree
## Compare both indexed queries with the original exhaustive predicates.
const Geometry := preload("res://scripts/world_map_geometry.gd")


func _initialize() -> void:
	var grid := Geometry.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7351
	var checks := 0
	for count in [2, 384, 32, 0]:
		grid.tree_canopy_regions.clear()
		for i in count:
			var origin := Vector3(rng.randi_range(-120, 120), rng.randi_range(2, 10), rng.randi_range(-120, 120))
			grid.tree_canopy_regions.append(AABB(origin, Vector3(6, 3, 5)))
		if count == 384:
			grid.tree_canopy_regions.append(AABB(Vector3(-200, 12, -200), Vector3(400, 2, 400)))
			grid.tree_canopy_regions.append(AABB(Vector3.INF, Vector3.ONE))
			grid.tree_canopy_regions.append(AABB())
			grid.tree_canopy_regions.append(AABB(Vector3(-19, 3, -19), Vector3(2, 1, 2)))
		grid._index_canopies()
		for n in 512:
			var p := Vector3(rng.randf_range(-130, 130), rng.randf_range(0, 16), rng.randf_range(-130, 130))
			var q := p + Vector3(rng.randf_range(-20, 20), 8, rng.randf_range(-20, 20))
			if n == 0:
				p = Vector3(-16, 0, -16)
				q = p + Vector3.UP * 6
			elif n == 1:
				q = Vector3(400, 100, 400)
			elif n == 2:
				q = p
			var point := false
			var ray := false
			for box in grid.tree_canopy_regions:
				if box.is_finite() and box.has_volume():
					point = point or box.has_point(p)
					ray = ray or box.grow(1.6).intersects_segment(p, q) != null
			if grid._in_tree_canopy(p) != point or grid.canopy_intersects_view(p, q) != ray:
				push_error("Canopy mismatch at %s -> %s with %d regions" % [p, q, count])
				grid.free()
				quit(1)
				return
			checks += 2
	grid.free()
	print("CANOPY_INDEX checks=", checks)
	quit()

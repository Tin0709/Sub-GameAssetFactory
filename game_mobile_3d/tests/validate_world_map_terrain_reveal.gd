extends SceneTree

const GATE_CASES := [
	[Vector2(42.5, 33.5), 0.0],
	[Vector2(44.5, -10.5), 0.0],
	[Vector2(44.5, 34.5), 1.0],
	[Vector2(45.5, -16.5), 1.0],
	[Vector2(-7.5, 45.5), 1.0],
	[Vector2(-21.5, 13.5), 0.0],
]

func _initialize() -> void:
	call_deferred("run")

class CoverMap extends Node3D:
	var geometry := preload("res://scripts/world_map_geometry.gd").new()

func check_overhang(failures: Array[String]) -> void:
	var layout := CoverMap.new()
	root.add_child(layout)
	var grid := layout.geometry
	layout.add_child(grid)
	var view := Camera3D.new()
	layout.add_child(view)
	view.projection = Camera3D.PROJECTION_ORTHOGONAL
	var feet := Vector3(.5, 0., .5)
	view.position = feet + Vector3(0., 10., 10.)
	view.look_at(feet)
	# The half slab covers the eyes but the three shoulder rays pass below.
	grid._occupied_halves[Vector3i(0, 6, 1)] = true
	grid._terrain_ceiling = 7.
	var roof_top := Vector3(.5, 3.5, 1.5)
	if grid.terrain_blocks_segment(roof_top, roof_top + Vector3.UP) \
			or not grid.terrain_blocks_segment(roof_top, roof_top - Vector3.UP) \
			or not grid.terrain_blocks_segment(roof_top - Vector3.UP, roof_top + Vector3.UP):
		failures.append("Top slab lost an intersection or blocked the sky above it")
	if grid.cutaway_visibility(feet, view) != 1.:
		failures.append("Overhang hides eyes while shoulders remain clear")
	var approach := feet + Vector3.BACK * .65
	if grid.cutaway_visibility(approach, view) != 0. \
			or grid.cutaway_visibility(approach, view, Vector3.FORWARD * .65) != 1. \
			or grid.cutaway_visibility(approach, view, Vector3.BACK * .65) != 0.:
		failures.append("Only motion towards the slab should anticipate occlusion")
	if grid.cutaway_visibility(feet, view, Vector3.BACK * .65) != 1.:
		failures.append("Movement towards the exit obscured the current face")
	grid._occupied_halves.clear()
	if grid.cutaway_visibility(feet, view) != 0.:
		failures.append("Empty passage remained faded")

	var bounce := preload("res://scripts/world_map_actor_ground_light.gd").new()
	bounce._world = layout
	bounce._face_sky = Vector4(0., 1., 0., .1)
	bounce._cover_strength = .8
	bounce._skin_materials.append(ShaderMaterial.new())
	for z in range(-2, 3):
		for x in range(-2, 3):
			grid._occupied_halves[Vector3i(x, 6, z)] = true
	bounce._update_face_cover(feet, 0.)
	if bounce._cover != 1.:
		failures.append("Roof leaked sky")
	bounce._update_face_cover(feet + Vector3.RIGHT * 2., 1. / 60.)
	if not (bounce._cover_target < bounce._cover and bounce._cover < 1.):
		failures.append("Sky coverage did not ease near the edge")
	bounce._update_face_cover(feet + Vector3.RIGHT * 10., 1. / 60.)
	if bounce._cover != 0.:
		failures.append("Old roof persisted after teleport")
	bounce.free()
	layout.free()

func run() -> void:
	var world: Node = load("res://scenes/WorldMap.tscn").instantiate()
	root.add_child(world)
	current_scene = world
	await process_frame
	world.process_mode = Node.PROCESS_MODE_DISABLED
	var camera: Camera3D = world.get_node("Camera3D")
	var geometry: Node = world.geometry
	var failures: Array[String] = []
	check_overhang(failures)
	var highest := -INF
	for cell: Vector3i in geometry._occupied_halves:
		highest = maxf(highest, cell.y + 1)
	if not is_finite(highest) or geometry._terrain_ceiling != highest:
		failures.append("Reveal ceiling must match the top of the highest occupied half-block")
	if geometry.has_method("cutaway_visibility"):
		for item: Array in GATE_CASES:
			var at: Vector2 = item[0]
			var feet := Vector3(at.x, world.surface_height(at.x, at.y) + .02, at.y)
			camera.position = feet + world.CAMERA_OFFSET
			var actual: float = geometry.cutaway_visibility(feet, camera)
			if not is_equal_approx(actual, item[1]):
				failures.append("%s uses weight %s, expected %s" % [at, actual, item[1]])
	else:
		failures.append("The cutaway does not evaluate upper-body occlusion.")
	var wall := Vector3(44.5, world.surface_height(44.5, 34.5) + .02, 34.5)
	var view := wall + Vector3(12., 15., 16.)
	for weight: float in [.75, 0., 0., .35]:
		geometry.update_cutaway(wall, view, true, weight)
		geometry.update_cloud_time(weight)
		var revealed := 0
		for item: Dictionary in geometry._cutaway_chunks:
			var expected_cast := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if item.active \
				else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			if item.caster.visible != item.active or item.visual.cast_shadow != expected_cast:
				failures.append("The terrain and its shadow caster disagree at weight %s" % weight)
				break
			if not item.active:
				continue
			revealed += 1
			for material: ShaderMaterial in item.materials:
				var cloud: float = material.get_shader_parameter("cloud_time")
				var blend: float = material.get_shader_parameter("cutaway_weight")
				if not is_equal_approx(cloud, weight) or not is_equal_approx(blend, weight):
					failures.append("Cloud time or cutaway weight was stale after revealing terrain")
		if (revealed > 0) != (weight > 0.):
			failures.append("The cutaway did not enter or leave the revealed state at weight %s" % weight)
	geometry.reset_cutaway_materials()
	geometry.update_cloud_time(5.)
	for item: Dictionary in geometry._cutaway_chunks:
		if item.active or item.caster.visible or not item.materials.is_empty():
			failures.append("Reset kept an active cutaway material or caster")
			break
	print("TERRAIN_REVEAL cases=", GATE_CASES.size(), " failures=", failures)
	world.free()
	quit(0 if failures.is_empty() else 1)

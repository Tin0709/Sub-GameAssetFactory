extends SceneTree

const Geometry := preload("res://scripts/world_map_geometry.gd")
const Region := preload("res://scripts/roof_reveal_region.gd")
const Spans := preload("res://scripts/world_map_open_spans.gd")

var failures: Array[String] = []
var checks := 0

func check(ok: bool, title: String) -> void:
	checks += 1
	if not ok:
		failures.append(title)


func fixture(width: int, depth: int, thin: bool, shift: Vector3i) -> Dictionary:
	var data := {"palette": [
		{"kind":"stone_block","category":"terrain","height":1.,"base_y_offset":0.},
		{"kind":"stone_slab","category":"terrain","height":.5,"base_y_offset":.5}],
		"offset":[shift.x, shift.y, shift.z], "cells":[]}
	for x in width:
		for z in depth:
			var corner := (x == 0 or x == width - 1) and (z == 0 or z == depth - 1)
			data.cells.append([x, -5, z, 0])
			data.cells.append([x, -1, z, int(thin and not corner)])
			if corner:
				for y in range(-4, -1):
					data.cells.append([x, y, z, 0])
	return data


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var geo := Geometry.new()
	root.add_child(geo)
	for thin in [true, false]:
		var offset := Vector3i(13, -7, -26) if thin else Vector3i(-11, 4, 9)
		var width := 12 if thin else 4
		var depth := 7 if thin else 9
		var data := fixture(width, depth, thin, offset)
		geo.build(data, true, true)
		check(geo.build_errors.is_empty(), str(geo.build_errors))
		check(geo.roof_regions.size() == 1 and geo.roof_caps.size() == 1, "one automatic deck and cap batch")
		if geo.roof_regions.size() != 1:
			continue
		var room := geo.roof_regions[0]
		var start := Vector3(offset)
		var feet := start + Vector3(2., -4., 2.)
		var outside := start + Vector3(2., -4., -2.)
		var ray := Vector3(0., 15., 20.)
		check(room.cover == AABB(start + Vector3.DOWN, Vector3(width, 1., depth)), "translated cover")
		check(room.interior.position == start + Vector3.DOWN * 4., "translated floor")
		check(geo._roof_at(feet) == room and geo._roof_at(feet + Vector3.UP * 4.) == null, "roof walk")
		check(Spans.in_front(geo._open_spans, outside, ray, null) == room, "camera sees intervening span")
		check(Spans.in_front(geo._open_spans, outside, Vector3(0.,15.,-20.), null) == null, "rotated behind camera")
		check(Spans.in_front(geo._open_spans, outside, Vector3.UP, null) == null, "short sightline")
		geo._follow_roof(outside, true, 0., false, ray)
		check(geo._roof_weight == 1. and geo._contact_room == null, "visual reveal without entering")
		for step in 8:
			geo._follow_roof(outside, true, 1./60., false, Vector3.ZERO)
		var partial := geo._roof_weight
		geo._follow_roof(outside, true, 1./60., false, ray)
		check(partial > 0. and partial < 1. and is_equal_approx(geo._roof_weight - partial, 1./21.), "reverse mid-fade")
		geo._follow_roof(feet, true, 0.)
		geo._follow_roof(feet + Vector3.UP * .7, true, 1./60., true)
		check(geo._roof_weight == 1. and geo.roof_caps[room].visible, "jump holds open")
		geo._follow_roof(feet + Vector3.UP * 4., true, 0.)
		check(geo._roof_weight == 0. and not geo.roof_caps[room].visible, "restore on deck")
		var grid := geo._occupied_halves
		var blocks := geo.cells
		var authored: Array[Region] = [room.duplicate()]
		check(Spans.detect(blocks, grid, {}, start, authored).is_empty(), "authored priority")
		var obstructed := blocks.duplicate()
		obstructed[Vector3i(2, 0, 2)] = 1
		check(Spans.detect(obstructed, grid, {}, start, []).is_empty(), "attached railing")
		for change in [Vector3i(2,-1,2), Vector3i(0,-5,0), Vector3i(1,-5,1), Vector3i(-1,-1,2), Vector3i(1,-9,1)]:
			var broken := grid.duplicate()
			if not broken.erase(change):
				broken[change] = true
			check(Spans.detect(blocks, broken, {}, start, []).is_empty(), "invalid topology " + str(change))
		geo.build(data, true, false)
		check(geo.roof_regions.is_empty() and geo.roof_caps.is_empty(), "opt out and rebuild")
	geo.free()
	print("OPEN_SPANS cases=", checks, " failures=", failures)
	quit(int(not failures.is_empty()))

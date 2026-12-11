extends RefCounted
## Export the measured cutout and plant origins from the same imported scene.

const CanopySource := preload("res://scripts/world_map_canopy_source.gd")
const PLANT_KINDS := ["short_grass", "tall_grass"]

static func describe(world: Node3D) -> Dictionary:
	var cells: Array = []
	var fractions: Dictionary = {}
	for cell: Vector3i in world.geometry.cells:
		var entry: Dictionary = world.runtime.palette[world.geometry.cells[cell]]
		var kind: String = entry.kind
		if entry.category == "leaf":
			if not fractions.has(kind):
				var clear := _cutout_clear_fraction(world.geometry._leaf_sources[kind])
				if clear < 0.:
					return {}
				fractions[kind] = clear
			var base := cell.y * 2 + roundi(float(entry.base_y_offset) * 2.)
			for half in roundi(float(entry.height) * 2.):
				cells.append([cell.x, base + half, cell.z, fractions[kind]])
	var signature := CanopySource.signature(world.geometry)
	if not cells.is_empty() and signature.is_empty():
		return {}
	return {"cells": cells, "source_signature": signature}

static func grass_receivers(world: Node3D) -> Array:
	var grass: Array = []
	for cell: Vector3i in world.geometry.cells:
		var entry: Dictionary = world.runtime.palette[world.geometry.cells[cell]]
		var kind: String = entry.kind
		if kind in PLANT_KINDS:
			var origin: Vector3 = world.geometry._placement(cell, entry)
			for part: Dictionary in world.geometry._parts[kind]:
				var at: Vector3 = origin + part.transform.origin
				grass.append([at.x, at.y, at.z, kind])
	return grass

static func _cutout_clear_fraction(parts: Array) -> float:
	const SUBDIVISIONS := 48
	var area := 0.
	var clear_area := 0.
	for surfaces: Array in parts:
		for surface: Dictionary in surfaces:
			var cutout := CanopySource.cutout_mask(surface.material as BaseMaterial3D)
			if cutout.is_empty():
				return -1.
			var size: Vector2i = cutout[0]
			var mask: PackedByteArray = cutout[1]
			var vertices: Array = surface.interior.duplicate()
			for face: Dictionary in surface.faces.values():
				vertices.append_array(face.whole)
			for corner in range(0, vertices.size(), 3):
				var a: Array = vertices[corner]
				var b: Array = vertices[corner + 1]
				var c: Array = vertices[corner + 2]
				var face_area: float = (b[0] - a[0]).cross(c[0] - a[0]).length() * .5
				if face_area <= .000001:
					continue
				var clear := 0
				var count := 0
				for y in SUBDIVISIONS:
					for x in SUBDIVISIONS - y:
						var u := (x + 1. / 3.) / SUBDIVISIONS
						var v := (y + 1. / 3.) / SUBDIVISIONS
						var uv: Vector2 = (1. - u - v) * a[2] + u * b[2] + v * c[2]
						var texel := Vector2i(uv * Vector2(size))
						texel = texel.clamp(Vector2i.ZERO, size - Vector2i.ONE)
						clear += 1 - mask[texel.y * size.x + texel.x]
						count += 1
				clear_area += face_area * float(clear) / float(count)
				area += face_area
	return clear_area / area if area > 0. else -1.

extends Node3D
## Reconstructs authored meshes on the schematic grid, without scattering or grading.
const RoofRevealRegion = preload("res://scripts/roof_reveal_region.gd")
const OpenSpans := preload("res://scripts/world_map_open_spans.gd")
const CHUNK_SIZE := 10
const SPARSE_PLANT_BATCH_MAX := 4
const LANTERN_TERRAIN_LAYER := 1 << 17
const ASSET_DIRECTORY := "res://assets/environment/world_map_v1/"
const LOOK_PRESET = preload("res://assets/graphics/meadow_daylight_v5/preset.tres")
const EPSILON := 0.00001
const FACE_DIRECTIONS := [Vector3i.LEFT, Vector3i.RIGHT, Vector3i.FORWARD, Vector3i.BACK, Vector3i.DOWN, Vector3i.UP]
const HALF_CELL_SCALE := Vector3(1., 2., 1.)
const REVEAL_CHEST_HEIGHT := 1.19
const REVEAL_EYE_HEIGHT := 1.72
const REVEAL_SHOULDER_OFFSETS := [-.28, 0., .28]

var cells: Dictionary[Vector3i, int] = {}
var terrain_triangles := 0
var terrain_face_area := 0.0
var placement_counts: Dictionary = {}
var terrain_chunks: Array[MeshInstance3D] = []
var vegetation_batches: Array[MultiMeshInstance3D] = []
var accent_batches: Array[MultiMeshInstance3D] = []
var leaf_collision_count := 0
var build_errors: Array[String] = []

var _palette: Array = []
var _offset := Vector3.ZERO
var _occupied_halves: Dictionary[Vector3i, bool] = {}
# Exclusive top in local half-cell coordinates. Unbuilt grids are unbounded.
var _terrain_ceiling := INF
var _mist_grid_center := Vector3i.ZERO
var _mist_grid := PackedByteArray()
var _mist_header := Vector4.INF
var _leaf_halves: Dictionary[Vector3i, Vector3i] = {}
var _leaf_cluster_roots: Dictionary[Vector3i, float] = {}
var _parts: Dictionary = {}
var _terrain_sources: Dictionary = {}
var _leaf_sources: Dictionary = {}
var _canopy_source_identity: Variant = null
var _leaf_variants: Dictionary = {}
var _cutaway_chunks: Array[Dictionary] = []
var _active_cutaway_chunks: Array[Dictionary] = []


func build(runtime: Dictionary, batch_sparse_vegetation: bool = false, detect_spans := false) -> void:
	_clear_geometry()
	_index_canopies()
	_pair_wings()
	_palette = runtime.get("palette", [])
	var translation: Array = runtime.get("offset", [])
	if translation.size() != 3 or _palette.is_empty():
		build_errors.append("Runtime must have a palette and a three-coordinate offset.")
		return
	_offset = Vector3(translation[0], translation[1], translation[2])
	var highest := -INF
	var chunks: Dictionary = {}
	var used_kinds: Dictionary = {}
	for record: Array in runtime.get("cells", []):
		if record.size() != 4:
			build_errors.append("Cell must contain x, y, z and palette index.")
			continue
		var cell := Vector3i(record[0], record[1], record[2])
		var palette_index := int(record[3])
		if cells.has(cell) or palette_index < 0 or palette_index >= _palette.size():
			build_errors.append("Duplicate cell or invalid palette index at %s." % cell)
			continue
		cells[cell] = palette_index
		var entry: Dictionary = _palette[palette_index]
		var category := str(entry.get("category", ""))
		if category in ["marker", "paired_upper"]:
			continue
		if category not in ["terrain", "plant", "leaf"]:
			build_errors.append("Unsupported category %s at %s." % [category, cell])
			continue
		var kind := str(entry.get("kind", ""))
		used_kinds[kind] = category
		var chunk := _chunk_at(cell)
		if not chunks.has(chunk):
			chunks[chunk] = []
		chunks[chunk].append(cell)
		if category in ["terrain", "leaf"]:
			var height := float(entry.get("height", 1.0))
			var base := float(entry.get("base_y_offset", 0.0))
			if (not is_equal_approx(height, 0.5) and not is_equal_approx(height, 1.0)) or not is_equal_approx(base * 2.0, roundf(base * 2.0)):
				build_errors.append("Non half-grid block dimensions at %s." % cell)
				continue
			if category == "terrain":
				for half in roundi(height * 2.0):
					var key := Vector3i(cell.x, cell.y * 2 + roundi(base * 2.0) + half, cell.z)
					if _occupied_halves.has(key):
						build_errors.append("Overlapping terrain at half-cell %s." % key)
					_occupied_halves[key] = true
					highest = maxf(highest, key.y + 1)
			else:
				for half in roundi(height * 2.0):
					_leaf_halves[Vector3i(cell.x, cell.y * 2 + roundi(base * 2.0) + half, cell.z)] = cell
	if not build_errors.is_empty():
		return
	_terrain_ceiling = highest if is_finite(highest) else INF
	for kind: String in used_kinds:
		_load_parts(kind)
		if used_kinds[kind] == "terrain" and _parts.has(kind):
			_cache_terrain(kind)
		elif used_kinds[kind] == "leaf" and _parts.has(kind):
			_cache_leaf(kind)
	if not build_errors.is_empty():
		return
	if detect_spans and global_basis.is_equal_approx(Basis.IDENTITY):
		_open_spans = OpenSpans.detect(cells, _occupied_halves, _leaf_halves, to_global(_offset), roof_regions)
		if not _open_spans.is_empty():
			roof_regions = roof_regions.duplicate()
			roof_regions.append_array(_open_spans)
	_index_leaf_clusters()
	var sparse_tiles: Dictionary = {}
	var cap_batches := {}
	for chunk: Vector2i in chunks:
		_build_chunk(chunk, chunks[chunk], batch_sparse_vegetation, sparse_tiles, cap_batches)
	_finish_roof_caps(cap_batches)
	for group: Dictionary in sparse_tiles.values():
		_build_multimeshes(group.chunk, group.origin, group.kind, group.placements, group.mask, group.leaf_data, vegetation_batches, group.tree, group.get("part_index", -1))
	set_meta("terrain_triangles", terrain_triangles)
	set_meta("terrain_face_area", terrain_face_area)
	set_meta("placement_counts", placement_counts.duplicate())


func _clear_geometry() -> void:
	for span in _open_spans:
		roof_regions.erase(span)
	_open_spans.clear()
	for child in get_children():
		remove_child(child)
		child.queue_free()
	cells.clear()
	_occupied_halves.clear()
	_terrain_ceiling = INF
	_mist_grid = PackedByteArray()
	_mist_header = Vector4.INF
	_leaf_halves.clear()
	_leaf_cluster_roots.clear()
	_parts.clear()
	_terrain_sources.clear()
	_leaf_sources.clear()
	_canopy_source_identity = null
	_leaf_variants.clear()
	_cutaway_chunks.clear()
	_active_cutaway_chunks.clear()
	_follow_roof(Vector3.ZERO, false, 0.)
	_publish_cliff_opening(Vector4.ZERO)
	_cliff_foliage.clear()
	_roof_leaves.clear()
	for material in _shell_fixtures:
		material.set_shader_parameter(&"shell_opening", 0.)
	_shell_fixtures.clear()
	_sightlines.fill(Vector4.ZERO)
	_approaches.clear()
	shell_meshes.clear()
	terrain_chunks.clear()
	roof_caps.clear()
	vegetation_batches.clear()
	accent_batches.clear()
	placement_counts.clear()
	build_errors.clear()
	terrain_triangles = 0
	terrain_face_area = 0.0
	leaf_collision_count = 0


func _chunk_at(cell: Vector3i) -> Vector2i:
	return Vector2i(floori((cell.x + _offset.x) / CHUNK_SIZE), floori((cell.z + _offset.z) / CHUNK_SIZE))


func _placement(cell: Vector3i, entry: Dictionary) -> Vector3:
	return Vector3(cell) + _offset + Vector3(0.5, float(entry.get("base_y_offset", 0.0)), 0.5)


func _index_leaf_clusters() -> void:
	# Half-voxel adjacency joins touching full/slab modules, including stacked ones.
	# Every module in a cluster receives the same world-space wind root height.
	var visited: Dictionary[Vector3i, bool] = {}
	for first: Vector3i in _leaf_halves:
		if visited.has(first):
			continue
		var pending: Array[Vector3i] = [first]
		var owners: Dictionary[Vector3i, bool] = {}
		var minimum_y := first.y
		visited[first] = true
		while not pending.is_empty():
			var half: Vector3i = pending.pop_back()
			minimum_y = mini(minimum_y, half.y)
			owners[_leaf_halves[half]] = true
			for direction: Vector3i in FACE_DIRECTIONS:
				var neighbour := half + direction
				if _leaf_halves.has(neighbour) and not visited.has(neighbour):
					visited[neighbour] = true
					pending.append(neighbour)
		for owner: Vector3i in owners:
			_leaf_cluster_roots[owner] = minimum_y * 0.5 + _offset.y


func has_imported_leaf_blocks() -> bool:
	return not _leaf_halves.is_empty()


func baked_canopy_source_identity() -> String:
	if _canopy_source_identity == null:
		_canopy_source_identity = preload("res://scripts/world_map_canopy_source.gd").signature(self)
	return _canopy_source_identity


func _leaf_contact_mask(cell: Vector3i, entry: Dictionary) -> int:
	var height_halves := roundi(float(entry.height) * 2.0)
	var base := Vector3i(cell.x, cell.y * 2 + roundi(float(entry.base_y_offset) * 2.0), cell.z)
	var mask := 0
	for face in FACE_DIRECTIONS.size():
		var direction: Vector3i = FACE_DIRECTIONS[face]
		if direction.y == 0:
			for half in height_halves:
				if _leaf_halves.has(base + direction + Vector3i(0, half, 0)):
					mask |= 1 << (face * 2 + half)
		else:
			var neighbour := base + Vector3i(0, height_halves if direction.y > 0 else -1, 0)
			if _leaf_halves.has(neighbour):
				mask |= 1 << (face * 2)
	return mask


func _load_parts(kind: String) -> void:
	var filename: String = {"leaf": "leaf_a", "leaf_slab": "leaf_slab_a"}.get(kind, kind)
	var path := ASSET_DIRECTORY + str(filename) + ".glb"
	if not ResourceLoader.exists(path):
		build_errors.append("Missing authored asset: " + path)
		return
	var scene := load(path) as PackedScene
	if scene == null:
		build_errors.append("Asset is not a PackedScene: " + path)
		return
	var source := scene.instantiate()
	var parts: Array[Dictionary] = []
	_collect_parts(source, Transform3D.IDENTITY, parts)
	source.free()
	if parts.is_empty():
		build_errors.append("Asset contains no meshes: " + path)
		return
	_parts[kind] = parts


func _collect_parts(node: Node, parent_transform: Transform3D, result: Array[Dictionary]) -> void:
	var local_transform := parent_transform
	if node is Node3D:
		local_transform = parent_transform * node.transform
	if node is MeshInstance3D and node.mesh != null:
		# A local mesh copy retains effective material overrides without editing imports.
		var mesh: Mesh = node.mesh
		for surface in mesh.get_surface_count():
			if node.get_active_material(surface) != mesh.surface_get_material(surface):
				mesh = mesh.duplicate()
				for index in mesh.get_surface_count():
					mesh.surface_set_material(index, node.get_active_material(index))
				break
		result.append({"mesh": mesh, "transform": local_transform})
	for child in node.get_children():
		_collect_parts(child, local_transform, result)


func _cache_terrain(kind: String) -> void:
	var surfaces: Array[Dictionary] = []
	for part: Dictionary in _parts[kind]:
		var mesh: Mesh = part.mesh
		var transform: Transform3D = part.transform
		for surface_index in mesh.get_surface_count():
			var arrays := mesh.surface_get_arrays(surface_index)
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			var faces: Dictionary = {}
			var count := indices.size() if not indices.is_empty() else vertices.size()
			for index in range(0, count, 3):
				var triangle: Array = []
				for corner in 3:
					var source_index := indices[index + corner] if not indices.is_empty() else index + corner
					triangle.append(_source_vertex(arrays, source_index, transform))
				var normal: Vector3 = triangle[0][1]
				var direction := Vector3i(roundi(normal.x), roundi(normal.y), roundi(normal.z))
				if Vector3(direction).length_squared() != 1.0 or normal.dot(Vector3(direction)) < 0.999:
					build_errors.append("Terrain asset %s has a non-axis-aligned face." % kind)
					return
				if not faces.has(direction):
					faces[direction] = {"whole": [], "lower": [], "upper": []}
				faces[direction].whole.append_array(triangle)
				if direction.y == 0:
					faces[direction].lower.append_array(_clip_triangle(triangle, 0.5, true))
					faces[direction].upper.append_array(_clip_triangle(triangle, 0.5, false))
			var material := mesh.surface_get_material(surface_index)
			if material == null:
				build_errors.append("Terrain asset %s surface %d has no native material." % [kind, surface_index])
				return
			surfaces.append({"material": material, "faces": faces})
	_terrain_sources[kind] = surfaces


func _source_vertex(arrays: Array, index: int, transform: Transform3D) -> Array:
	var vertex: Vector3 = transform * arrays[Mesh.ARRAY_VERTEX][index]
	var normal: Vector3 = (transform.basis.inverse().transposed() * arrays[Mesh.ARRAY_NORMAL][index]).normalized()
	var uv := Vector2.ZERO
	var uv2 := Vector2.ZERO
	var color := Color.WHITE
	var tangent := Plane(1, 0, 0, 1)
	if arrays[Mesh.ARRAY_TEX_UV] != null:
		uv = arrays[Mesh.ARRAY_TEX_UV][index]
	if arrays[Mesh.ARRAY_TEX_UV2] != null:
		uv2 = arrays[Mesh.ARRAY_TEX_UV2][index]
	if arrays[Mesh.ARRAY_COLOR] != null:
		color = arrays[Mesh.ARRAY_COLOR][index]
	if arrays[Mesh.ARRAY_TANGENT] != null:
		var values: PackedFloat32Array = arrays[Mesh.ARRAY_TANGENT]
		var axis := (transform.basis * Vector3(values[index * 4], values[index * 4 + 1], values[index * 4 + 2])).normalized()
		tangent = Plane(axis, values[index * 4 + 3])
	return [vertex, normal, uv, uv2, color, tangent]


func _cache_leaf(kind: String) -> void:
	var parts: Array = []
	var height := 0.5 if kind == "leaf_slab" else 1.0
	for part: Dictionary in _parts[kind]:
		var mesh: Mesh = part.mesh
		var surfaces: Array[Dictionary] = []
		for surface_index in mesh.get_surface_count():
			var arrays := mesh.surface_get_arrays(surface_index)
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			var faces: Dictionary = {}
			var interior: Array = []
			var count := indices.size() if not indices.is_empty() else vertices.size()
			for index in range(0, count, 3):
				var triangle: Array = []
				for corner in 3:
					var source_index := indices[index + corner] if not indices.is_empty() else index + corner
					triangle.append(_source_vertex(arrays, source_index, part.transform))
				var face := _leaf_boundary_face(triangle, height)
				if face < 0:
					interior.append_array(triangle)
					continue
				if not faces.has(face):
					faces[face] = {"whole": [], "lower": [], "upper": []}
				faces[face].whole.append_array(triangle)
				if FACE_DIRECTIONS[face].y == 0:
					faces[face].lower.append_array(_clip_triangle(triangle, 0.5, true))
					faces[face].upper.append_array(_clip_triangle(triangle, 0.5, false))
			surfaces.append({"material": mesh.surface_get_material(surface_index), "interior": interior, "faces": faces})
		parts.append(surfaces)
	_leaf_sources[kind] = parts


func _leaf_boundary_face(triangle: Array, height: float) -> int:
	# Only exact core boundary faces participate. Foliage overhang and interior
	# cards keep the native geometry even when two neighbouring bushes interleave.
	for vertex: Array in triangle:
		var point: Vector3 = vertex[0]
		if absf(point.x) > 0.5 + EPSILON or absf(point.z) > 0.5 + EPSILON or point.y < -EPSILON or point.y > height + EPSILON:
			return -1
	for face in FACE_DIRECTIONS.size():
		var direction: Vector3 = FACE_DIRECTIONS[face]
		var coordinate := height if direction.y > 0 else (0.0 if direction.y < 0 else 0.5)
		var on_plane := true
		for vertex: Array in triangle:
			if absf(direction.dot(vertex[0]) - coordinate) > EPSILON:
				on_plane = false
				break
		if on_plane:
			return face
	return -1


func _leaf_parts_for_contacts(kind: String, mask: int) -> Array:
	if mask == 0:
		return _parts[kind]
	var key := "%s:%d" % [kind, mask]
	if _leaf_variants.has(key):
		return _leaf_variants[key]
	var parts: Array[Dictionary] = []
	for part_index in _parts[kind].size():
		var surfaces: Array = _leaf_sources[kind][part_index]
		var changed := false
		for surface: Dictionary in surfaces:
			for face: int in surface.faces:
				if ((mask >> (face * 2)) & 3) != 0:
					changed = true
		if not changed:
			parts.append(_parts[kind][part_index])
			continue
		var mesh := ArrayMesh.new()
		for surface: Dictionary in surfaces:
			var selected: Array = surface.interior.duplicate()
			for face: int in surface.faces:
				var hidden: int = (mask >> (face * 2)) & 3
				var triangles: Dictionary = surface.faces[face]
				if hidden == 0:
					selected.append_array(triangles.whole)
				elif FACE_DIRECTIONS[face].y == 0 and kind != "leaf_slab":
					if hidden == 1:
						selected.append_array(triangles.upper)
					elif hidden == 2:
						selected.append_array(triangles.lower)
			if selected.is_empty():
				continue
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			st.set_material(surface.material)
			_emit_triangles(st, selected, Vector3.ZERO, false)
			st.index()
			st.commit(mesh)
		parts.append({"mesh": mesh, "transform": Transform3D.IDENTITY})
	_leaf_variants[key] = parts
	return parts


func _clip_triangle(triangle: Array, height: float, keep_below: bool) -> Array:
	# Sutherland-Hodgman clipping interpolates authored UVs at the half-block seam.
	var polygon: Array = []
	var previous: Array = triangle.back()
	var previous_inside: bool = previous[0].y <= height + EPSILON if keep_below else previous[0].y >= height - EPSILON
	for current: Array in triangle:
		var current_inside: bool = current[0].y <= height + EPSILON if keep_below else current[0].y >= height - EPSILON
		if current_inside != previous_inside:
			var weight: float = (height - previous[0].y) / (current[0].y - previous[0].y)
			var point: Array = []
			for channel in 5:
				point.append(previous[channel].lerp(current[channel], weight))
			var tangent_axis: Vector3 = previous[5].normal.lerp(current[5].normal, weight).normalized()
			point.append(Plane(tangent_axis, previous[5].d))
			polygon.append(point)
		if current_inside:
			polygon.append(current)
		previous = current
		previous_inside = current_inside
	var result: Array = []
	for index in range(1, polygon.size() - 1):
		result.append_array([polygon[0], polygon[index], polygon[index + 1]])
	return result


# Same world-space boxes for static leaf tags and moving stencil queries.
# Index the padded footprint so segments on a cell boundary include nearby crowns.
const CANOPY_PAD := 1.6
const CANOPY_CELL := 16.
const CANOPY_CELL_LIMIT := 64
var _canopy_cells: Dictionary[Vector2i, Array] = {}
var _wide_canopies: Array[AABB] = []


func _canopy_cell(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / CANOPY_CELL), floori(p.z / CANOPY_CELL))


func _index_canopies() -> void:
	_canopy_cells.clear()
	_wide_canopies.clear()
	if tree_canopy_regions.size() < 32:
		return
	for box in tree_canopy_regions:
		if not box.has_volume() or not box.is_finite():
			continue
		var padded := box.grow(CANOPY_PAD)
		var lo := _canopy_cell(padded.position)
		var hi := _canopy_cell(padded.end)
		if (hi.x - lo.x + 1) * (hi.y - lo.y + 1) > CANOPY_CELL_LIMIT:
			_wide_canopies.append(box)
			continue
		for x in range(lo.x, hi.x + 1):
			for z in range(lo.y, hi.y + 1):
				var cell := Vector2i(x, z)
				if not _canopy_cells.has(cell):
					_canopy_cells[cell] = []
				_canopy_cells[cell].append(box)


func _in_tree_canopy(centre: Vector3) -> bool:
	if not _canopy_cells.is_empty():
		for box in _wide_canopies:
			if box.has_point(centre):
				return true
		var cell := _canopy_cell(centre)
		if not _canopy_cells.has(cell):
			return false
		for box: AABB in _canopy_cells[cell]:
			if box.has_point(centre):
				return true
		return false
	for box in tree_canopy_regions:
		if box.has_volume() and box.is_finite() and box.has_point(centre):
			return true
	return false


func canopy_intersects_view(centre: Vector3, eye: Vector3) -> bool:
	if not _canopy_cells.is_empty():
		var lo := _canopy_cell(centre.min(eye))
		var hi := _canopy_cell(centre.max(eye))
		# Fall back to a bounded list scan on very long overview rays.
		if (hi.x - lo.x + 1) * (hi.y - lo.y + 1) <= CANOPY_CELL_LIMIT:
			for box in _wide_canopies:
				if box.grow(CANOPY_PAD).intersects_segment(centre, eye) != null:
					return true
			for x in range(lo.x, hi.x + 1):
				for z in range(lo.y, hi.y + 1):
					var cell := Vector2i(x, z)
					if _canopy_cells.has(cell):
						for box: AABB in _canopy_cells[cell]:
							if box.grow(CANOPY_PAD).intersects_segment(centre, eye) != null:
								return true
			return false
	for box in tree_canopy_regions:
		if box.has_volume() and box.is_finite() and box.grow(CANOPY_PAD).intersects_segment(centre, eye) != null:
			return true
	return false


# A sparse batch may span a roof and unrelated bushes. Tag the original
# block centre once, before grouping parts or applying wind displacement.
func _in_leaf_roof(centre: Vector3, candidates: Array[RoofRevealRegion] = roof_regions) -> bool:
	for region in candidates:
		if region != null and region.cover.has_volume() and region.cover.is_finite() and region.reveal_bounds().has_point(centre):
			return true
	return false


# Cull by footprint once per chunk instead of testing every cell against
# every building. Chunk ownership uses the cell origin, while face tests
# use the centre and may reach one block across the next chunk boundary.
func _chunk_roofs(origin: Vector3) -> Array[RoofRevealRegion]:
	if roof_regions.is_empty():
		return roof_regions
	var candidates: Array[RoofRevealRegion] = []
	var area := Rect2(origin.x + .5, origin.z + .5, CHUNK_SIZE, CHUNK_SIZE).grow(1.01)
	var inverse := global_transform.affine_inverse()
	for region in roof_regions:
		if region == null or not region.cover.is_finite() or not region.cover.has_volume():
			continue
		var bounds := inverse * region.reveal_bounds()
		if area.intersects(Rect2(bounds.position.x, bounds.position.z, bounds.size.x, bounds.size.z)):
			candidates.append(region)
	return candidates


func _build_chunk(chunk: Vector2i, chunk_cells: Array, batch_sparse_vegetation: bool, sparse_tiles: Dictionary, cap_batches: Dictionary) -> void:
	var origin := Vector3(chunk.x * CHUNK_SIZE, 0, chunk.y * CHUNK_SIZE)
	var candidates := _chunk_roofs(origin)
	var builders: Dictionary = {}
	var surface_bounds: Dictionary = {}
	var plants: Dictionary = {}
	for cell: Vector3i in chunk_cells:
		var entry: Dictionary = _palette[cells[cell]]
		var kind := str(entry.kind)
		placement_counts[kind] = int(placement_counts.get(kind, 0)) + 1
		var placement := _placement(cell, entry) - origin
		if entry.category == "terrain":
			_emit_cell(builders, surface_bounds, kind, cell, entry, placement)
			if not candidates.is_empty():
				_collect_roof_caps(cap_batches, cell, entry, placement + origin, candidates)
		else:
			var mask := _leaf_contact_mask(cell, entry) if entry.category == "leaf" else -1
			var tree := false
			var roof := false
			if entry.category == "leaf" and (not tree_canopy_regions.is_empty() or not candidates.is_empty()):
				var centre := to_global(placement + origin + Vector3.UP * float(entry.height) * .5)
				tree = _in_tree_canopy(centre)
				roof = not tree and _in_leaf_roof(centre, candidates)
			var group := "%s:%d" % [kind, mask] + (":tree" if tree else "")
			if not plants.has(group):
				plants[group] = {"kind": kind, "mask": mask, "placements": [], "leaf_data": [], "tree": tree}
			plants[group].placements.append(placement)
			if entry.category == "leaf":
				plants[group].leaf_data.append(Color(_leaf_cluster_roots[cell], float(roof), float(entry.height) * .5 if roof else 0., 0))
	_finish_terrain(chunk, origin, builders, surface_bounds)
	for group: Dictionary in plants.values():
		if batch_sparse_vegetation and group.placements.size() <= SPARSE_PLANT_BATCH_MAX:
			_queue_sparse_vegetation(sparse_tiles, chunk, origin, group)
		else:
			_build_multimeshes(chunk, origin, group.kind, group.placements, group.mask, group.leaf_data, vegetation_batches, group.tree)


# Restore only faces previously culled against a disappearing neighbour.
# Keep these visual surfaces out of the collision and shadow geometry.
func _collect_roof_caps(batches: Dictionary, cell: Vector3i, entry: Dictionary,
		placement: Vector3, candidates: Array[RoofRevealRegion]) -> void:
	var top := placement + Vector3.UP * float(entry.height)
	var above := Vector3i(cell.x, roundi((top.y - _offset.y) * 2.), cell.z)
	var point := to_global(top)
	var closed_top := _occupied_halves.has(above)
	for region in candidates:
		if not region.reveal_bounds().grow(1.01).has_point(point):
			continue
		var cut := region.cap_height(point)
		if closed_top and absf(point.y - cut) <= .1 and cut < region.cover.end.y:
			_add_cap(batches, region, entry, placement, Vector3i.UP, "whole")
		if region.wall_width() > 0. and point.y > region.piece_floor() and point.y - float(entry.height) < minf(cut, region.cover.end.y):
			_collect_shell_sides(batches, region, entry, placement, above, point, cut)


# A retained block can be a final stair, furniture touching a wall, or
# the next building touching the eaves. Each half of its face can have
# a different neighbour. Leave any already visible half in the base mesh.
func _collect_shell_sides(batches: Dictionary, region: RoofRevealRegion, entry: Dictionary,
		placement: Vector3, above: Vector3i, top: Vector3, cut: float) -> void:
	var full := float(entry.height) > .5
	var base := above - Vector3i.UP * (2 if full else 1)
	var lower_y := top.y - float(entry.height) + .25
	var upper_y := lower_y + .5
	# The opposite wing also disappears. Cap only the parts that survive
	# on that side of the seam, or a floating vertical sheet remains.
	if _partners.has(region):
		cut = minf(cut, _partners[region].cap_height(top))
	var limit := minf(cut, region.cover.end.y)
	for side in [Vector3i.LEFT, Vector3i.RIGHT, Vector3i.FORWARD, Vector3i.BACK]:
		var neighbour_cut := region.cap_height(top + Vector3(side))
		if neighbour_cut >= limit:
			continue
		var lower := lower_y >= neighbour_cut and lower_y < limit and _occupied_halves.has(base + side)
		var upper := full and upper_y >= neighbour_cut and upper_y < limit and _occupied_halves.has(base + side + Vector3i.UP)
		if lower or upper:
			var part := "whole" if not full or (lower and upper) else ("lower" if lower else "upper")
			_add_cap(batches, region, entry, placement, side, part)


func _add_cap(batches: Dictionary, region: RoofRevealRegion, entry: Dictionary, placement: Vector3,
		direction: Vector3i, part: String) -> void:
	# Both wings use the same cap coverage interval. Batch under their
	# common floor after classifying faces with each wing's own bounds.
	if _leaders.has(region):
		region = _leaders[region]
	if not batches.has(region):
		batches[region] = {}
	var batch: Dictionary = batches[region]
	for surface: Dictionary in _terrain_sources[entry.kind]:
		if not surface.faces.has(direction):
			continue
		if not batch.has(surface.material):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			st.set_material(surface.material)
			batch[surface.material] = st
		_emit_triangles(batch[surface.material], surface.faces[direction][part], placement, false)


func _finish_roof_caps(batches: Dictionary) -> void:
	for region in batches:
		var mesh := ArrayMesh.new()
		for st: SurfaceTool in batches[region].values():
			st.index()
			st.commit(mesh)
		if mesh.get_surface_count() == 0:
			continue
		var cap := MeshInstance3D.new()
		cap.mesh = mesh
		cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cap.visible = false
		add_child(cap)
		roof_caps[region] = cap


func _queue_sparse_vegetation(tiles: Dictionary, chunk: Vector2i, origin: Vector3, group: Dictionary) -> void:
	# The contact mask only cuts boundary faces. Other parts often reuse
	# the exact same source mesh across many different neighbour masks.
	if group.tree:
		var parts := _leaf_parts_for_contacts(group.kind, group.mask)
		for index in parts.size():
			var split := group.duplicate(true)
			split.part_index = index
			if parts[index].mesh == _parts[group.kind][index].mesh:
				split.mask = 0
			_queue_vegetation_part(tiles, chunk, origin, split)
	else:
		_queue_vegetation_part(tiles, chunk, origin, group)


func _queue_vegetation_part(tiles: Dictionary, chunk: Vector2i, origin: Vector3, group: Dictionary) -> void:
	var tile := Vector2i(floori(chunk.x * .5), floori(chunk.y * .5))
	var key := [tile, group.kind, group.mask, group.get("part_index", -1)]
	if not tiles.has(key):
		group.chunk = chunk
		group.origin = origin
		tiles[key] = group
		return
	var merged: Dictionary = tiles[key]
	var shift: Vector3 = origin - merged.origin
	for placement: Vector3 in group.placements:
		merged.placements.append(placement + shift)
	merged.leaf_data.append_array(group.leaf_data)


func _emit_cell(builders: Dictionary, surface_bounds: Dictionary, kind: String, cell: Vector3i, entry: Dictionary, placement: Vector3) -> void:
	var height_halves := roundi(float(entry.height) * 2.0)
	var base := Vector3i(cell.x, cell.y * 2 + roundi(float(entry.get("base_y_offset", 0.0)) * 2.0), cell.z)
	var source_surfaces: Array = _terrain_sources[kind]
	for surface_index in source_surfaces.size():
		var surface: Dictionary = source_surfaces[surface_index]
		var key := "%s:%d" % [kind, surface_index]
		var contributed := false
		for direction: Vector3i in surface.faces:
			var face: Dictionary = surface.faces[direction]
			var selected: Array = []
			if direction.y != 0:
				var neighbour := base + Vector3i(0, height_halves if direction.y > 0 else -1, 0)
				if not _occupied_halves.has(neighbour):
					selected = face.whole
			else:
				var lower_open := not _occupied_halves.has(base + direction)
				var upper_open := height_halves == 2 and not _occupied_halves.has(base + direction + Vector3i.UP)
				if lower_open and (height_halves == 1 or upper_open):
					selected = face.whole
				elif lower_open:
					selected = face.lower
				elif upper_open:
					selected = face.upper
			if selected.is_empty():
				continue
			if not builders.has(key):
				var st := SurfaceTool.new()
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				st.set_material(surface.material)
				builders[key] = st
			contributed = true
			_emit_triangles(builders[key], selected, placement)
		if contributed:
			var block := AABB(placement - Vector3(.5, 0., .5), Vector3(1., .5 * height_halves, 1.))
			surface_bounds[key] = block.merge(surface_bounds[key]) if surface_bounds.has(key) else block


func _emit_triangles(st: SurfaceTool, vertices: Array, placement: Vector3, count_terrain: bool = true) -> void:
	for index in range(0, vertices.size(), 3):
		var a: Vector3 = vertices[index][0]
		var b: Vector3 = vertices[index + 1][0]
		var c: Vector3 = vertices[index + 2][0]
		var area := (b - a).cross(c - a).length() * 0.5
		if area < EPSILON * EPSILON:
			continue
		for corner in 3:
			var vertex: Array = vertices[index + corner]
			st.set_normal(vertex[1])
			st.set_uv(vertex[2])
			st.set_uv2(vertex[3])
			st.set_color(vertex[4])
			st.set_tangent(vertex[5])
			st.add_vertex(vertex[0] + placement)
		if count_terrain:
			terrain_triangles += 1
			terrain_face_area += area


func _finish_terrain(chunk: Vector2i, origin: Vector3, builders: Dictionary, surface_bounds: Dictionary) -> void:
	if builders.is_empty():
		return
	var mesh := ArrayMesh.new()
	var surface_tops := PackedInt32Array()
	var receivers: Array[AABB] = []
	for key: String in builders:
		var st: SurfaceTool = builders[key]
		var bounds: AABB = surface_bounds[key]
		surface_tops.append(roundi((bounds.end.y - _offset.y) * HALF_CELL_SCALE.y))
		# Enclose the projected body capsule, including its feathered rim.
		receivers.append(bounds.grow(1.85))
		st.index()
		st.commit(mesh)
	var visual := MeshInstance3D.new()
	visual.name = "Terrain_%d_%d" % [chunk.x, chunk.y]
	visual.mesh = mesh
	visual.position = origin
	visual.layers |= LANTERN_TERRAIN_LAYER
	add_child(visual)
	terrain_chunks.append(visual)
	var body := StaticBody3D.new()
	body.name = "WorldCollision"
	body.collision_layer = 1
	body.collision_mask = 0
	visual.add_child(body)
	var shape := CollisionShape3D.new()
	shape.shape = mesh.create_trimesh_shape()
	body.add_child(shape)
	var caster := MeshInstance3D.new()
	caster.name = "NativeShadowCaster"
	caster.mesh = mesh
	caster.layers |= LANTERN_TERRAIN_LAYER
	caster.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	caster.visible = false
	visual.add_child(caster)
	_cutaway_chunks.append({"visual": visual, "caster": caster, "active": false, "materials": [],
		"surface_tops": surface_tops, "receivers": receivers, "backings": {}, "floor_half": 0})


func build_accent_planting(anchor: Vector2i, planting: Dictionary) -> void:
	var origin := Vector3(anchor.x, 0.0, anchor.y)
	for kind: String in planting:
		var positions: Array = []
		for point: Vector3 in planting[kind]:
			positions.append(point - origin)
		if positions.is_empty(): continue
		if not _parts.has(kind): _load_parts(kind)
		if _parts.has(kind):
			_build_multimeshes(anchor, origin, kind, positions, -1, [], accent_batches)


func _build_multimeshes(chunk: Vector2i, origin: Vector3, kind: String, placements: Array, contact_mask: int, leaf_data: Array, batches: Array[MultiMeshInstance3D], tree := false, only_part := -1) -> void:
	var parts: Array = _parts[kind] if contact_mask < 0 else _leaf_parts_for_contacts(kind, contact_mask)
	for part_index in parts.size():
		if only_part >= 0 and part_index != only_part:
			continue
		var part: Dictionary = parts[part_index]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = not leaf_data.is_empty()
		mm.mesh = part.mesh
		mm.instance_count = placements.size()
		for index in placements.size():
			mm.set_instance_transform(index, Transform3D(Basis.IDENTITY, placements[index]) * part.transform)
			if mm.use_custom_data:
				mm.set_instance_custom_data(index, leaf_data[index])
		var visual := MultiMeshInstance3D.new()
		visual.name = "%s_%d_%d_%d_%d" % [kind, chunk.x, chunk.y, part_index, contact_mask]
		visual.multimesh = mm
		visual.position = origin
		visual.set_meta("kind", kind)
		visual.set_meta("source_part", part_index)
		if contact_mask >= 0:
			visual.set_meta("leaf_contact_mask", contact_mask)
			if tree:
				visual.set_meta("tree_canopy", true)
		add_child(visual)
		batches.append(visual)


var _current_cloud_time:=0.0
var _supports_backing := true
var cutaway_shader: Shader = LOOK_PRESET.cutaway_shader:
	set(value):
		cutaway_shader = value
		_supports_backing = value != null and value.get_shader_uniform_list().any(
			func(info: Dictionary) -> bool: return info.name == &"cutaway_backing")
var _cutaway_weight := 1.
var _cliff_foliage: Array[ShaderMaterial] = []
var _cliff_opening := Vector4.ZERO
var roof_regions: Array[RoofRevealRegion] = []
var _open_spans: Array[RoofRevealRegion] = []
var tree_canopy_regions: Array[AABB] = []
var roof_caps: Dictionary[RoofRevealRegion, MeshInstance3D] = {}
var _roof_leaves: Array[ShaderMaterial] = []
# Current room first, then any covers still fading out at a junction.
const ROOF_LOW := [&"roof_min", &"outgoing_roof_min", &"third_roof_min", &"fourth_roof_min"]
const ROOF_HIGH := [&"roof_max", &"outgoing_roof_max", &"third_roof_max", &"fourth_roof_max"]
signal interior_reflection_changed
var interior_reflection := Vector3.ZERO
var interior_sky_cover := 0.
var _rooms: Array[RoofRevealRegion] = []
var _weights: Array[float] = []
# One fade per floor, one shader slot per rectangular wing. Reuse the
# existing four masks even when changing floors in a two-wing building.
var _partners: Dictionary[RoofRevealRegion, RoofRevealRegion] = {}
var _leaders: Dictionary[RoofRevealRegion, RoofRevealRegion] = {}
var _sections: Array[RoofRevealRegion] = _rooms
var _coverage: Array[float] = _weights
var _whole_sections := Vector4.ZERO
var _wall_widths := Vector4.ZERO
var _wall_floors := Vector4.ZERO
var _piece_floors := Vector4.ZERO
var _piece_counts := Vector4.ZERO
var _pieces := PackedVector4Array()
var _piece_rooms: Array[RoofRevealRegion] = [null, null, null, null]
var shell_meshes := preload("res://scripts/roof_shell_meshes.gd").new()
var _shell_fixtures: Dictionary[ShaderMaterial, Vector3] = {}
var _walls := PackedVector4Array([Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO])
var _stairs := PackedVector4Array([Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO])
var _lows: Array[Vector4] = [Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO]
var _highs: Array[Vector4] = [Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO]

var _roof: RoofRevealRegion:
	get: return _rooms.front() if not _rooms.is_empty() else null
var _outgoing_roof: RoofRevealRegion:
	get: return _rooms[1] if _rooms.size() > 1 else null
var _roof_min: Vector4:
	get: return _lows[0]
var _roof_max: Vector4:
	get: return _highs[0]
var _outgoing_min: Vector4:
	get: return _lows[2 if _roof != null and _partners.has(_roof) else 1]
var _outgoing_max: Vector4:
	get: return _highs[2 if _roof != null and _partners.has(_roof) else 1]
var _roof_weight: float:
	get: return _lows[0].w
var _outgoing_weight: float:
	get: return _outgoing_min.w


var _last_roof_feet := Vector3.INF
var _support_y := INF
var _contact_room: RoofRevealRegion
var descending_storey := false
# Two vec4s per region in world_map_cutaway_v5. Keep authored order
# stable across a street so a distance tie does not dirty every material.
const MAX_SIGHTLINES := 8
var _sightlines := _empty_sightlines()
var _approaches: Dictionary[RoofRevealRegion, float] = {}


static func _empty_sightlines() -> PackedVector4Array:
	var boxes := PackedVector4Array()
	boxes.resize(MAX_SIGHTLINES * 2)
	return boxes


var _room_handoff := false
const MAX_STOREY_GAP := 1.05 # One block plus contact tolerance.
const STOREY_DROP := .55 # Clear a half-step before leaving the upper room.


func _pair_wings() -> void:
	_partners.clear()
	_leaders.clear()
	var floors := {}
	for room in roof_regions:
		if room == null or room.wing_pair == &"":
			continue
		if not floors.has(room.wing_pair):
			floors[room.wing_pair] = {}
		# A reusable house keeps its own wing names, even in a row of copies.
		var level_key := [room.building_id, room.interior.position.y]
		var levels: Dictionary = floors[room.wing_pair]
		if not levels.has(level_key):
			levels[level_key] = []
		levels[level_key].append(room)
	for name_key in floors:
		for wings: Array in floors[name_key].values():
			if wings.size() != 2 or not _can_pair(wings[0], wings[1]):
				push_warning("Wing pair '%s' needs two adjoining whole sections per floor. Using separate openings." % name_key)
				continue
			_partners[wings[0]] = wings[1]
			_partners[wings[1]] = wings[0]
			_leaders[wings[1]] = wings[0]
	# Unpaired maps bind the original arrays directly.
	if _partners.is_empty():
		_sections = _rooms
		_coverage = _weights
	else:
		_sections = []
		_coverage = []


func _can_pair(a: RoofRevealRegion, b: RoofRevealRegion) -> bool:
	if a.wall_width() <= 0. or b.wall_width() <= 0. or not a.contains_feet(a.interior.position) \
			or not b.contains_feet(b.interior.position):
		return false
	# Disjoint footprints ensure that the two weights never add up on a
	# shared block. A matching label across a street must not hide a neighbour.
	var overlap := a.cover.end.min(b.cover.end) - a.cover.position.max(b.cover.position)
	return (is_zero_approx(overlap.x) and overlap.z > 0.) or (is_zero_approx(overlap.z) and overlap.x > 0.)


func _linked_storeys(lower: RoofRevealRegion, upper: RoofRevealRegion) -> bool:
	if lower.building_id != upper.building_id:
		return false
	var gap := upper.interior.position.y - lower.interior.end.y
	return gap >= 0. and gap <= MAX_STOREY_GAP and lower.cover.intersects(upper.cover)


func _roof_at(feet: Vector3) -> RoofRevealRegion:
	var below: RoofRevealRegion
	var above: RoofRevealRegion
	for region in roof_regions:
		if region == null:
			continue
		if region.contains_feet(feet):
			return region
		# A stair may stop inside the thickness of a floor. Require rooms on
		# both sides at this XZ, so an exterior rooftop never opens by itself.
		var base := region.interior.position.y
		var top := region.interior.end.y
		if feet.y > top + MAX_STOREY_GAP or feet.y < base - MAX_STOREY_GAP:
			continue
		if not region.contains_feet(Vector3(feet.x, base, feet.z)):
			continue
		if feet.y > top and (below == null or top > below.interior.end.y):
			below = region
		if feet.y < base and (above == null or base < above.interior.position.y):
			above = region
	if below != null and above != null and _linked_storeys(below, above):
		return above
	return null


# Only extend a live contact. _roof can also be an outgoing room, which
# must never reopen merely because the player passes nearby outside.
func _doorway_contact(feet: Vector3, continuous: bool) -> RoofRevealRegion:
	var room := _roof_at(feet)
	if room != null or not continuous or _contact_room == null:
		return room
	if _contact_room not in roof_regions or feet.distance_squared_to(_last_roof_feet) > 1.:
		return null
	if _contact_room.holds_exit(feet):
		return _contact_room
	return null


# Adjacent interiors can meet at a slab or a one-block threshold.
# Only carry the outgoing fade through an actual shared edge, never
# across a corner, an exterior gap or a separate ceiling.
func _shared_step(a: RoofRevealRegion, b: RoofRevealRegion) -> bool:
	if a.building_id != b.building_id:
		return false
	var rise := absf(a.interior.position.y - b.interior.position.y)
	if rise > MAX_STOREY_GAP or not a.cover.intersects(b.cover):
		return false
	var overlap := a.interior.end.min(b.interior.end) - a.interior.position.max(b.interior.position)
	return overlap.y > 0. and ((is_zero_approx(overlap.x) and overlap.z > 0.) \
		or (is_zero_approx(overlap.z) and overlap.x > 0.))


func _can_keep_roof(region: RoofRevealRegion, feet: Vector3, next: RoofRevealRegion) -> bool:
	if region == null or region not in roof_regions:
		return false
	var nearby := region.interior.grow(1.5)
	if next == null:
		# A closing roof has a finite lifetime. Let a runner finish that
		# fade past the horizontal margin, keeping the vertical and warp guards.
		return feet.distance_squared_to(_last_roof_feet) <= 1. and feet.y >= nearby.position.y and feet.y <= nearby.end.y
	if is_equal_approx(next.interior.position.y, region.interior.position.y):
		return region.near_interior(feet, 1.5)
	# Only carry a fade between connected floors during continuous movement.
	if feet.distance_squared_to(_last_roof_feet) > 1. or not region.near_interior(Vector3(feet.x, nearby.position.y, feet.z), 1.5):
		return false
	return _linked_storeys(region, next) or _linked_storeys(next, region) or _shared_step(region, next)


func _drop_room(index: int) -> void:
	if roof_caps.has(_rooms[index]):
		roof_caps[_rooms[index]].visible = false
	_rooms.remove_at(index)
	_weights.remove_at(index)


func _bring_room_forward(room: RoofRevealRegion) -> void:
	var index := _rooms.find(room)
	var weight := 0.
	if index >= 0:
		weight = _weights[index]
		_rooms.remove_at(index)
		_weights.remove_at(index)
	_rooms.push_front(room)
	_weights.push_front(weight)
	if roof_caps.has(room):
		roof_caps[room].visible = true
	# On a rapid third crossing, retire the weakest outgoing floor as
	# one unit. Carry its blend into the arriving floor to keep shared roofs open.
	var count := _rooms.size()
	for active in _rooms:
		if _partners.has(active):
			count += 1
	while count > ROOF_LOW.size():
		var retire := 1
		for i in range(2, _rooms.size()):
			if _weights[i] < _weights[retire]:
				retire = i
		_weights[0] = minf(1., _weights[0] + _weights[retire])
		count -= 2 if _partners.has(_rooms[retire]) else 1
		_drop_room(retire)


func _keep_floor(room: RoofRevealRegion, feet: Vector3, contact: RoofRevealRegion) -> bool:
	return _can_keep_roof(room, feet, contact) or (_partners.has(room) \
		and _can_keep_roof(_partners[room], feet, contact))


func _follow_roof(feet: Vector3, enabled: bool, delta: float, airborne: bool = false, sight_ray := Vector3.ZERO) -> bool:
	# Keep the takeoff floor through an ordinary jump. When falling through
	# a shaft, start opening the lower room before its ceiling hides the body.
	if not enabled or not airborne or delta <= 0. or _contact_room == null or feet.distance_squared_to(_last_roof_feet) > 1.:
		_support_y = feet.y
		descending_storey = false
	elif feet.y < minf(_support_y, _contact_room.interior.position.y) - STOREY_DROP:
		var probe := Vector3(feet.x, _contact_room.interior.position.y, feet.z)
		var under_floor := _contact_room.contains_feet(probe)
		probe.y = minf(feet.y, _contact_room.interior.position.y - MAX_STOREY_GAP)
		var lower := _roof_at(probe) if under_floor else null
		if lower != null and _linked_storeys(lower, _contact_room):
			# Hold the lower side while crossing the thickness of the slab.
			_support_y = minf(feet.y, lower.interior.end.y)
			descending_storey = true
	elif descending_storey:
		_support_y = minf(feet.y, _contact_room.interior.end.y)
	var support := Vector3(feet.x, _support_y, feet.z)
	_contact_room = _doorway_contact(support, delta > 0.) if enabled else null
	if _contact_room == null:
		descending_storey = false
	var next := _contact_room
	if enabled and next == null and not _open_spans.is_empty():
		next = OpenSpans.in_front(_open_spans, support, sight_ray, _roof)
	if next != null and _leaders.has(next):
		next = _leaders[next]
	var old_slots := _sections.size()
	var old_count := _rooms.size()
	var snap := not enabled or delta <= 0.
	for i in range(old_count - 1, -1, -1):
		if _rooms[i] != next and (snap or not _keep_floor(_rooms[i], feet, _contact_room)):
			_drop_room(i)
	if next == null:
		_room_handoff = false
	elif next != _roof:
		# A step can retire the previous room before we start the handoff.
		# Keep the short interior timing until we reach an exterior door.
		_room_handoff = old_count > 0
		_bring_room_forward(next)
	_last_roof_feet = feet if enabled else Vector3.INF

	# Spend one fade step across ALL retiring rooms. Subtracting one step
	# from each would close the shared ceiling halfway through a turn.
	var duration := .2
	if not _room_handoff and not _rooms.is_empty() and is_finite(_rooms[0].exterior_fade_seconds):
		duration = clampf(_rooms[0].exterior_fade_seconds, .2, .4)
	var step := 1. if snap else delta / duration
	var first := 0
	if next != null:
		_weights[0] = move_toward(_weights[0], 1., step)
		first = 1
	if first < _rooms.size():
		var total := 0.
		for i in range(first, _rooms.size()):
			total += _weights[i]
		var remaining := maxf(0., total - step)
		for i in range(_rooms.size() - 1, first - 1, -1):
			if is_zero_approx(remaining):
				_drop_room(i)
			else:
				_weights[i] *= remaining / total

	if not _partners.is_empty():
		var slot := 0
		for i in _rooms.size():
			var room := _rooms[i]
			for part in (2 if _partners.has(room) else 1):
				if slot == _sections.size():
					_sections.append(null)
					_coverage.append(0.)
				_sections[slot] = room if part == 0 else _partners[room]
				_coverage[slot] = _weights[i]
				slot += 1
		if slot < _sections.size():
			_sections.resize(slot)
			_coverage.resize(slot)
	var changed := false
	for i in maxi(old_slots, _sections.size()):
		var low := _sections[i].mask_min(_coverage[i]) if i < _sections.size() else Vector4.ZERO
		var high := _sections[i].mask_max(_support_y) if i < _sections.size() else Vector4.ZERO
		var whole := 1. if i < _sections.size() and _sections[i].reveal_whole_section else 0.
		var width := _sections[i].wall_width() if whole > 0. else 0.
		var floor_y := _sections[i].interior.position.y if width > 0. else 0.
		var stairs := _sections[i].stair_mask() if width > 0. else Vector4.ZERO
		var walls := _sections[i].wall_mask() if width > 0. else Vector4.ZERO
		var owner := _sections[i] if width > 0. and not _sections[i].exterior_pieces_xz.is_empty() else null
		if owner != _piece_rooms[i]:
			_set_piece_slot(i, owner, width)
			changed = true
		if walls != _walls[i] or stairs != _stairs[i] or low != _lows[i] or high != _highs[i] or whole != _whole_sections[i] \
				or width != _wall_widths[i] or floor_y != _wall_floors[i]:
			_walls[i] = walls
			_stairs[i] = stairs
			_wall_widths[i] = width
			_wall_floors[i] = floor_y
			_whole_sections[i] = whole
			_lows[i] = low
			_highs[i] = high
			changed = true
	if changed and _wall_widths != Vector4.ZERO:
		_sync_shell_caps()
	return changed


# Adjacent floors can uncover the same face on another building. Give
# overlapping caps disjoint intervals of the same coverage pattern. Keep
# their ordering stable when the current and outgoing rooms swap on a turn.
func _sync_shell_caps() -> void:
	for i in _rooms.size():
		var room := _rooms[i]
		if room.wall_width() <= 0. or not roof_caps.has(room):
			continue
		var begin := 0.
		for j in _rooms.size():
			if _rooms[j].get_instance_id() < room.get_instance_id():
				begin += _weights[j]
		var interval := Vector2(begin, begin + _weights[i])
		roof_caps[room].set_instance_shader_parameter(&"shell_cap_range", interval)


# The footprints are authored before build, just like the matching floor caps.
# Repack only on a change of owner, including a reversal on shared stairs.
func _set_piece_slot(slot: int, room: RoofRevealRegion, width: float) -> void:
	_piece_rooms[slot] = room
	_piece_floors[slot] = room.piece_floor() if room != null else 0.
	_piece_counts[slot] = 0.
	if room == null:
		return
	if _pieces.is_empty():
		_pieces.resize(ROOF_LOW.size() * RoofRevealRegion.MAX_PIECES)
	var base := slot * RoofRevealRegion.MAX_PIECES
	for i in mini(room.exterior_pieces_xz.size(), RoofRevealRegion.MAX_PIECES):
		var rect := room.exterior_piece(i, width)
		if rect.has_area():
			_pieces[base + int(_piece_counts[slot])] = Vector4(rect.position.x, rect.position.y, rect.end.x, rect.end.y)
			_piece_counts[slot] += 1.


func register_shell_fixture(material: ShaderMaterial, foot: Vector3) -> void:
	if roof_regions.is_empty() or _shell_fixtures.get(material) == foot:
		return
	_shell_fixtures[material] = foot
	_sync_shell_fixture(material, foot)


func _sync_shell_fixture(material: ShaderMaterial, foot: Vector3) -> void:
	var opening := 0.
	for i in _sections.size():
		var room := _piece_rooms[i]
		if room != null and foot.y >= _piece_floors[i] - .04 and foot.y < room.cover.end.y \
				and room.has_piece(Vector2(foot.x, foot.z), _wall_widths[i]):
			opening += _coverage[i]
	material.set_shader_parameter(&"shell_opening", minf(opening, 1.))


func _bind_roof(material: ShaderMaterial) -> void:
	material.set_shader_parameter(&"roof_piece_counts", _piece_counts)
	if _piece_counts != Vector4.ZERO:
		material.set_shader_parameter(&"roof_piece_floors", _piece_floors)
		material.set_shader_parameter(&"roof_pieces", _pieces)
	material.set_shader_parameter("whole_roof_sections", _whole_sections)
	material.set_shader_parameter("roof_wall_widths", _wall_widths)
	material.set_shader_parameter("roof_wall_floors", _wall_floors)
	material.set_shader_parameter("roof_stairs", _stairs)
	material.set_shader_parameter("roof_walls", _walls)
	for i in ROOF_LOW.size():
		material.set_shader_parameter(ROOF_LOW[i], _lows[i])
		material.set_shader_parameter(ROOF_HIGH[i], _highs[i])


func register_roof_leaves(material: ShaderMaterial) -> void:
	if not _roof_leaves.has(material):
		_roof_leaves.append(material)
	# Also rebind when the lighting variant changes under an open roof.
	_bind_roof(material)


func register_cliff_foliage(material: ShaderMaterial) -> void:
	if not _cliff_foliage.has(material):
		_cliff_foliage.append(material)
		material.set_shader_parameter("cliff_opening", _cliff_opening)


func _publish_cliff_opening(opening: Vector4) -> void:
	if opening == _cliff_opening:
		return
	_cliff_opening = opening
	for material in _cliff_foliage:
		material.set_shader_parameter("cliff_opening", opening)


## One 24-bit column per square metre around the lantern. Only terrain casts
## these shadows. Snap the cache, not the emitter, and leave a half metre guard.
## Shared read-only snapshot. Duplicate before modifying a returned grid.
func mist_blockers(source: Vector3, strength: float) -> PackedByteArray:
	if strength <= 0. or not is_finite(strength) or not source.is_finite() \
			or _occupied_halves.is_empty() or not global_basis.is_equal_approx(Basis.IDENTITY):
		return PackedByteArray()
	var origin := global_position + _offset
	var center := Vector3i((source - origin).round())
	var first := center - Vector3i(6, 6, 6)
	var corner := origin + Vector3(first)
	var header := Vector4(corner.x, corner.y, corner.z, minf(strength, 1.))
	if center == _mist_grid_center and header == _mist_header:
		return _mist_grid
	if _mist_grid.is_empty() or center != _mist_grid_center:
		# Reuse overlapping columns on steps and jumps. A one-block move
		# only queries the incoming strip, not all 3,456 half-blocks.
		var shift := center - _mist_grid_center
		var next := PackedByteArray()
		next.resize(16 + 144 * 4)
		for z in 12:
			for x in 12:
				var flags := 0
				var begin := 0
				var end := 24
				var sx := x + shift.x
				var sz := z + shift.z
				if not _mist_grid.is_empty() and sx >= 0 and sx < 12 and sz >= 0 and sz < 12 and absi(shift.y) < 12:
					flags = _mist_grid.decode_u32(16 + (sz * 12 + sx) * 4)
					if shift.y < 0:
						end = -shift.y * 2
						flags = (flags << end) & 0xffffff
					else:
						begin = 24 - shift.y * 2
						flags >>= shift.y * 2
				var cell := Vector3i(first.x + x, first.y * 2, first.z + z)
				cell.y += begin
				for half in range(begin, end):
					if _occupied_halves.has(cell):
						flags |= 1 << half
					cell.y += 1
				next.encode_u32(16 + (z * 12 + x) * 4, flags)
		_mist_grid = next
		_mist_grid_center = center
	else:
		# A different opacity or translated map needs a new header. Never
		# mutate a snapshot still held by a fixture or the render thread.
		_mist_grid = _mist_grid.duplicate()
	_mist_header = header
	_mist_grid.encode_float(0, header.x)
	_mist_grid.encode_float(4, header.y)
	_mist_grid.encode_float(8, header.z)
	_mist_grid.encode_float(12, header.w)
	return _mist_grid


## Limit an overhead emitter against the same solid half-blocks that cast shadows.
## Sample adjacent undersides before entering the footprint, including diagonal corners.
func overhead_light_height(feet: Vector3, requested: float) -> float:
	const RADIUS := .75
	const CLEARANCE := .17
	const KNEE := .16
	if requested <= REVEAL_CHEST_HEIGHT or _occupied_halves.is_empty():
		return requested
	var grid := to_local(feet) - _offset
	var low := ceili((grid.y + REVEAL_CHEST_HEIGHT) * 2.)
	var high := floori((grid.y + requested + CLEARANCE + KNEE) * 2.)
	var result := requested
	for z in range(floori(grid.z - RADIUS), floori(grid.z + RADIUS) + 1):
		var dz := maxf(absf(grid.z - z - .5) - .5, 0.)
		for x in range(floori(grid.x - RADIUS), floori(grid.x + RADIUS) + 1):
			var dx := maxf(absf(grid.x - x - .5) - .5, 0.)
			var distance_sq := dx * dx + dz * dz
			if distance_sq >= RADIUS * RADIUS:
				continue
			for half in range(low, high + 1):
				var cell := Vector3i(x, half, z)
				if not _occupied_halves.has(cell) or _occupied_halves.has(cell + Vector3i.DOWN):
					continue
				# Round the vertical transition as a jump approaches the underside.
				var cap := half * .5 - grid.y - CLEARANCE
				var overlap := maxf(KNEE - absf(requested - cap), 0.)
				var limited := minf(requested, cap) - overlap * overlap / (4. * KNEE)
				result = minf(result, lerpf(limited, requested, smoothstep(0., RADIUS, sqrt(distance_sq))))
				break
	return result


func cutaway_visibility(feet: Vector3, camera: Camera3D, lead := Vector3.ZERO, gear_tip := Vector3.INF,
		gear_mid := Vector3.INF) -> float:
	if camera.projection != Camera3D.PROJECTION_ORTHOGONAL:
		return 1.
	# Fade terrain when it blocks the upper body. Low steps can hide the boots
	# with the same solid surface as the rest of the scene.
	var axis := camera.global_basis.z.normalized()
	var side := camera.global_basis.x.normalized()
	var chest := feet + Vector3.UP * REVEAL_CHEST_HEIGHT
	var reach := (camera.global_position - chest).dot(axis) - camera.near
	var local_from_world := global_transform.affine_inverse()
	var ray := (local_from_world.basis * axis) * HALF_CELL_SCALE
	# At an overhang the shoulder rays can clear the lip before the face.
	# Keep the existing reveal active while the centre of the head is hidden.
	var eye := feet + Vector3.UP * REVEAL_EYE_HEIGHT
	var eye_reach := (camera.global_position - eye).dot(axis) - camera.near
	var eye_origin := local_from_world * (eye + axis * .025)
	if _terrain_on_ray((eye_origin - _offset) * HALF_CELL_SCALE, ray, eye_reach - .025):
		return 1.
	if lead.length_squared() > .0001:
		var ahead := eye_origin + local_from_world.basis * lead
		if _terrain_on_ray((ahead - _offset) * HALF_CELL_SCALE, ray, eye_reach - .025 - lead.dot(axis)):
			return 1.
	var covered := 0
	for lateral: float in REVEAL_SHOULDER_OFFSETS:
		var origin := local_from_world * (chest + side * lateral + axis * .025)
		if _terrain_on_ray((origin - _offset) * HALF_CELL_SCALE, ray, reach - .025):
			covered += 1
	# Outside a doorway the jamb can mask the legs even when the head
	# clears the lintel. Probe only the part of the ray inside this house,
	# above a one-block step. The shader still limits fading to the body.
	if covered < REVEAL_SHOULDER_OFFSETS.size() and axis.y > .01 and not roof_regions.is_empty():
		if _jamb_blocks_view(feet, camera, axis, side, gear_tip, gear_mid):
			return 1.
		# Include one physics tick for rounding the blend up to whole frames.
		if lead.length_squared() > .0001 and _jamb_blocks_view(feet + lead * 1.15, camera, axis, side, Vector3.INF):
			return 1.
	# Under a leaf roof a tall sill can cover the entire lower body even
	# when chest and eye rays clear it. Ignore low steps and open ground.
	if covered == 0 and not roof_regions.is_empty() and axis.y > .01:
		var legs := feet + Vector3.UP * .56
		var skip := 1.24 / axis.y
		var leg_reach := (camera.global_position - legs).dot(axis) - camera.near
		if leg_reach > skip:
			var origin := local_from_world * (legs + axis * skip)
			if _terrain_on_ray((origin - _offset) * HALF_CELL_SCALE, ray, leg_reach - skip):
				if _doorway_contact(feet, true) != null:
					return 1.
	return float(covered) / REVEAL_SHOULDER_OFFSETS.size()


func _jamb_blocks_view(feet: Vector3, camera: Camera3D, axis: Vector3, side: Vector3, gear_tip: Vector3,
		gear_mid := Vector3.INF) -> bool:
	var shin := feet + Vector3.UP * .46
	var limit := (camera.global_position - shin).dot(axis) - camera.near
	var skip_step := .64 / axis.y
	for room in roof_regions:
		if room == null or not room.reveal_whole_section or not room.near_interior(feet, 5.):
			continue
		var gap := room.approach_distance(feet)
		if gap >= 5. or limit <= skip_step or (gap == 0. and _approach_strength(room, gap) <= 0.):
			continue
		var shell := room.reveal_bounds()
		for lateral: float in REVEAL_SHOULDER_OFFSETS:
			var foot := shin + side * lateral
			var a := foot + axis * skip_step
			var b := foot + axis * limit
			if _blocked_in_shell(shell, a, b):
				return true
		# A carried blade can cross the jamb while the body clears the door.
		# Use its live position only. Predicting a swinging tip opens empty space.
		if _gear_blocked(shell, feet, camera, axis, gear_tip) or _gear_blocked(shell, feet, camera, axis, gear_mid):
			return true
	return false


# A corner can pass between the hilt and tip as the view rotates.
func _gear_blocked(shell: AABB, feet: Vector3, camera: Camera3D, axis: Vector3, point: Vector3) -> bool:
	if not point.is_finite() or point.distance_squared_to(feet) > 9.:
		return false
	var begin := maxf(.025, (feet.y + 1.1 - point.y) / axis.y)
	var end := (camera.global_position - point).dot(axis) - camera.near
	return begin < end and _blocked_in_shell(shell, point + axis * begin, point + axis * end)


func _blocked_in_shell(shell: AABB, a: Vector3, b: Vector3) -> bool:
	var entry = shell.intersects_segment(a, b)
	if entry == null:
		return false
	var exit_point = shell.intersects_segment(b, a)
	return exit_point != null and terrain_blocks_segment(entry, exit_point)


## Visibility of a local diffuse source at boot, chest and head height.
## Both render paths use the map's full and half-block occupancy.
func actor_light_visibility(source: Vector3, feet: Vector3) -> Vector3:
	if not source.is_finite() or not feet.is_finite():
		return Vector3.ZERO
	var visible := Vector3.ONE
	for i in 3:
		if terrain_blocks_segment(source, feet + Vector3.UP * (.25 + .75 * i)):
			visible[i] = 0.
	return visible


## World-space segment against solid terrain only. Map boundary colliders
## constrain movement but must not cast shadows or block indirect light.
func terrain_blocks_segment(start: Vector3, end: Vector3) -> bool:
	var travel := end - start
	var reach := travel.length()
	if reach <= EPSILON or _occupied_halves.is_empty():
		return false
	var local_from_world := global_transform.affine_inverse()
	var origin := (local_from_world * start - _offset) * HALF_CELL_SCALE
	return _terrain_on_ray(origin, (local_from_world.basis * (travel / reach)) * HALF_CELL_SCALE, reach)


func _terrain_on_ray(origin: Vector3, direction: Vector3, reach: float) -> bool:
	# Sky, light and orthographic visibility rays often continue far above
	# the last solid. Only trim upward travel, leaving a margin for DDA ties.
	if direction.y > 0.:
		if origin.y >= _terrain_ceiling:
			return false
		reach = minf(reach, (_terrain_ceiling + .01 - origin.y) / direction.y)
	var cell := Vector3i(origin.floor())
	var step := Vector3i(direction.sign())
	var interval := Vector3(INF, INF, INF)
	var crossing := interval
	for axis in 3:
		if step[axis] == 0:
			continue
		interval[axis] = absf(1. / direction[axis])
		var boundary := float(cell[axis]) + (1. if step[axis] > 0 else 0.)
		crossing[axis] = (boundary - origin[axis]) / direction[axis]
	var travelled := 0.
	while travelled < reach:
		var axis := crossing.min_axis_index()
		var edge := crossing[axis]
		# A shared edge or corner can touch a cell without entering its volume.
		if edge > travelled + EPSILON and _occupied_halves.has(cell):
			return true
		travelled = edge
		cell[axis] += step[axis]
		crossing[axis] += interval[axis]
	return false


# Only retire a sightline as its own full shell opens. An occupied building
# can still have a second wall or a swinging gate between it and the camera.
func _same_opening(room: RoofRevealRegion, active: RoofRevealRegion) -> bool:
	return room == active or _linked_storeys(room, active) or _linked_storeys(active, room)


func _approach_strength(room: RoofRevealRegion, distance: float) -> float:
	var exposed := 0.
	for i in _rooms.size():
		var active := _rooms[i]
		if not active.reveal_whole_section:
			continue
		if _same_opening(room, active) or (_partners.has(active) and _same_opening(room, _partners[active])):
			exposed += _weights[i]
	var approach := 1. - smoothstep(.70, 1., exposed)
	return approach * minf(room.exterior_sightline, 1.) * (1. - smoothstep(2.5, 5., distance))


# Doors have their own instance parameters. Only voxel walls share a
# bounded shader array, so even a crowded corner cannot drop a moving door.
func _follow_sightline(feet: Vector3, start: Vector3, camera: Vector3, enabled: bool) -> bool:
	_approaches.clear()
	if enabled:
		for room in roof_regions:
			if room == null or not room.near_interior(feet, 5.):
				continue
			var gap := room.approach_distance(feet)
			if gap >= 5.:
				continue
			var strength := _approach_strength(room, gap)
			if strength > 0. and room.reveal_bounds().grow(3.3).intersects_segment(start, camera) != null:
				_approaches[room] = strength
	shell_meshes.follow_sightlines(_approaches, start)
	# If a dense layout exceeds the voxel budget, keep direct blockers
	# ahead of peripheral ones, then prefer the strongest approach.
	if _approaches.size() > MAX_SIGHTLINES:
		var priority := {}
		for room in _approaches:
			var hit := room.reveal_bounds().intersects_segment(start, camera) != null
			priority[room] = _approaches[room] + (2. if hit else 0.)
		var ranked := _approaches.keys()
		ranked.sort_custom(func(a, b): return priority[a] > priority[b])
		for i in range(MAX_SIGHTLINES, ranked.size()):
			_approaches.erase(ranked[i])
	var changed := false
	var slot := 0
	for room in _approaches:
		var bounds := room.reveal_bounds()
		var low := Vector4(bounds.position.x, bounds.position.y, bounds.position.z, _approaches[room])
		var high := Vector4(bounds.end.x, bounds.end.y, bounds.end.z, 0.)
		if _sightlines[slot] != low or _sightlines[slot + 1] != high:
			_sightlines[slot] = low
			_sightlines[slot + 1] = high
			changed = true
		slot += 2
	while slot < _sightlines.size() and _sightlines[slot].w > 0.:
		_sightlines[slot] = Vector4.ZERO
		_sightlines[slot + 1] = Vector4.ZERO
		slot += 2
		changed = true
	return changed


func update_cutaway(player_position: Vector3, camera_position: Vector3, enabled: bool = true,
		weight: float = 1., delta: float = 0., airborne: bool = false, sight_axis := Vector3.ZERO) -> void:
	# Coincident endpoints are the overview/controller contract for restoring imports.
	enabled = enabled and player_position.distance_squared_to(camera_position) > EPSILON
	var roof_changed := false
	if not roof_regions.is_empty() or not _rooms.is_empty():
		var ray := sight_axis * maxf(0., (camera_position - player_position).dot(sight_axis))
		roof_changed = _follow_roof(player_position, enabled, delta, airborne, ray)
	if roof_changed:
		_sync_roof_receivers()
	var start := player_position + Vector3(0, 0.9, 0)
	var sightline_changed := false
	if not roof_regions.is_empty() or _sightlines[0].w > 0.:
		sightline_changed = _follow_sightline(player_position, start, camera_position, enabled)
	enabled = enabled and (weight > 0. or _roof != null)
	var weight_changed := weight != _cutaway_weight
	_cutaway_weight = weight
	_publish_cliff_opening(Vector4(start.x, start.y, start.z, weight) if enabled else Vector4.ZERO)
	# Keep terrain wholly below the feet in the opaque pass. Otherwise a
	# translucent wall can write depth before the floor behind it is drawn.
	# A split wall can live entirely below the jumping player.
	var lowest := player_position.y
	if _wall_widths != Vector4.ZERO:
		for i in _sections.size():
			if _wall_widths[i] > 0.:
				lowest = minf(lowest, _piece_floors[i] if _piece_counts[i] > 0. else _wall_floors[i])
	var base := Vector3(player_position.x, lowest, player_position.z)
	var floor_half := floori((to_local(base).y - _offset.y + .03) * HALF_CELL_SCALE.y) if enabled else 0
	var candidates := _cutaway_chunks if enabled else _active_cutaway_chunks
	if enabled:
		_active_cutaway_chunks.clear()
	for item: Dictionary in candidates:
		var visual: MeshInstance3D = item.visual
		var active := false
		if enabled:
			var bounds: AABB = visual.global_transform * visual.mesh.get_aabb()
			# Keep continuous roofs in the normal camera corridor. Only a
			# deliberately grouped section may cross it into another chunk.
			if bounds.end.y > lowest + 0.15:
				active = bounds.grow(3.4).intersects_segment(start, camera_position) != null
				if not active and _whole_sections != Vector4.ZERO:
					for room in _sections:
						if room.reveal_whole_section and room.reveal_bounds().intersects(bounds):
							active = true
							break
		if active and item.materials.is_empty():
			for surface in visual.mesh.get_surface_count():
				item.materials.append(_make_cutaway_material(visual.mesh.surface_get_material(surface)))
		var activation_changed: bool = active != item.active
		if activation_changed or (active and floor_half != item.floor_half):
			var tops: PackedInt32Array = item.surface_tops
			for surface in tops.size():
				var fade := active and tops[surface] > floor_half
				if activation_changed or fade != (tops[surface] > item.floor_half):
					visual.set_surface_override_material(surface, item.materials[surface] if fade else null)
			item.floor_half = floor_half
		if activation_changed:
			visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if active else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			item.caster.visible = active
			item.active = active
		if active:
			_active_cutaway_chunks.append(item)
			if _supports_backing:
				_update_cutaway_receivers(item, visual, start, camera_position)
			for material: ShaderMaterial in item.materials:
				if activation_changed:
					material.set_shader_parameter("cloud_time", _current_cloud_time)
				if activation_changed or roof_changed:
					_bind_roof(material)
				if activation_changed or sightline_changed:
					material.set_shader_parameter("sightline_boxes", _sightlines)
				if activation_changed or weight_changed:
					material.set_shader_parameter("cutaway_weight", weight)
				material.set_shader_parameter("cutaway_start", start)
				material.set_shader_parameter("cutaway_end", camera_position)
	if not enabled:
		_active_cutaway_chunks.clear()


# Transparent terrain writes depth. Resolve the real floor or rear wall first
# only where the sightline behind the actor crosses a faded surface's bounds.
func _update_cutaway_receivers(item: Dictionary, visual: MeshInstance3D, start: Vector3, camera_position: Vector3) -> void:
	var local := visual.global_transform.affine_inverse()
	var origin := local * start
	var rear := local.basis * (start - camera_position).normalized()
	var bounds: Array[AABB] = item.receivers
	for surface in bounds.size():
		if item.surface_tops[surface] <= item.floor_half:
			continue
		var front: ShaderMaterial = item.materials[surface]
		var needed := bounds[surface].intersects_ray(origin, rear) != null
		if (_roof != null or _sightlines[0].w > 0.) and not needed:
			needed = bounds[surface].grow(1.6).intersects_ray(origin, rear) != null
		if needed == (front.next_pass != null):
			continue
		if not needed:
			front.next_pass = null
			continue
		if not item.backings.has(surface):
			var backing := front.duplicate() as ShaderMaterial
			backing.set_shader_parameter("cutaway_backing", true)
			backing.render_priority = front.render_priority - 1
			item.backings[surface] = backing
			# Preserve the first N surface indices and share all light updates.
			item.materials.append(backing)
		front.next_pass = item.backings[surface]


func _make_cutaway_material(native: Material) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = cutaway_shader
	material.set_shader_parameter("cutaway_enabled", true)
	if native is BaseMaterial3D:
		material.set_shader_parameter("use_albedo_texture", native.albedo_texture != null)
		material.set_shader_parameter("atlas", native.albedo_texture)
		material.set_shader_parameter("albedo_tint", native.albedo_color)
		material.set_shader_parameter("native_roughness", native.roughness)
		material.set_shader_parameter("native_metallic", native.metallic)
		material.set_shader_parameter("native_specular", native.metallic_specular)
		material.set_shader_parameter("use_vertex_color", native.vertex_color_use_as_albedo)
	elif native is ShaderMaterial:
		for parameter: String in ["use_source_terrain", "source_terrain_tiles", "night_path_chroma", "source_path_chroma", "stone_twilight_color", "stone_detail_mip", "source_path_edge_filter",
				"terrain_outline_strength", "terrain_outline_width", "source_grass_side", "use_clamped_grass_side",
				"source_alternate_grass_side", "source_grass_atlas_blend", "source_grass_top_atlas_blend",
				"source_ground_atlas_blend", "meadow_print", "meadow_page"]:
			var value: Variant = native.get_shader_parameter(parameter)
			if value != null: material.set_shader_parameter(parameter, value)
		for parameter:String in preload("res://scripts/world_map_terrain_material.gd").PARAMETERS+["terrain_key_radiance","terrain_ambient_scale","terrain_ambient_tint","terrain_colored_visibility","turf_ambient_color","night_stone_blue_softness","dawn_stone_sky_color","stone_day_sky","stone_wall_sky","portable_terrain_sky_state"]:
			var value:Variant=native.get_shader_parameter(parameter)
			if value!=null:material.set_shader_parameter(parameter,value)
		for parameter: String in ["regional_sky_field", "regional_sky_bounds", "regional_sky_phase", "regional_sky_state",
				"night_sky_field", "night_sky_state", "night_sky_roots", "night_sky_grass_start", "night_stone_top_cool",
				"day_bounce_field", "day_bounce_key", "stone_bounce_focus", "stone_bounce_limit",
				"stone_diffuse_field", "stone_diffuse_strength", "stone_twilight_field", "stone_twilight_strength"]:
			var value: Variant = native.get_shader_parameter(parameter)
			if value != null: material.set_shader_parameter(parameter, value)
		for parameter: String in ["atlas", "smooth_atlas", "smooth_sampling", "use_albedo_texture", "albedo_tint", "native_roughness", "native_metallic", "native_specular", "use_vertex_color", "ground_grade", "texture_contrast", "grass_variation_strength", "contact_shade_strength", "plant_soil_strength", "path_blending", "path_verge", "path_surface_map", "path_grass_atlas", "path_dirt_atlas", "path_map_origin", "path_map_size", "oak_root_sites", "oak_root_beds", "clouds_enabled", "cloud_time", "cloud_field", "cloud_shape", "canopy_field", "canopy_origin", "canopy_extent", "canopy_base_y", "ground_bounce_map", "ground_bounce_direction", "ground_bounce_radius"]:
			var value: Variant = native.get_shader_parameter(parameter)
			if value != null:
				material.set_shader_parameter(parameter, value)
	return material

func update_terrain_color(parameter: StringName, value: Variant) -> void:
	for item: Dictionary in _cutaway_chunks:
		for material: ShaderMaterial in item.materials:
			material.set_shader_parameter(parameter, value)

func update_cloud_style(texture: Texture2D, shape: Vector4) -> void:
	# Cached inactive cutaways can be reactivated later without rebuilding.
	for item: Dictionary in _cutaway_chunks:
		for material: ShaderMaterial in item.materials:
			if texture != null:
				material.set_shader_parameter("cloud_field",texture)
			material.set_shader_parameter("cloud_shape",shape)

func update_cloud_time(time: float) -> void:
	_current_cloud_time=time
	for item: Dictionary in _active_cutaway_chunks:
		for material: ShaderMaterial in item.materials:
			material.set_shader_parameter("cloud_time",time)


func _sync_roof_receivers() -> void:
	shell_meshes.sync(_rooms, _weights, _partners)
	# The two wings of an L-shaped house share a single floor weight.
	# Sum floor transitions, not individual shell sections or meshes.
	var reflected := Vector3.ZERO
	interior_sky_cover = 0.
	for i in _rooms.size():
		if _rooms[i].reflects_interior():
			var tint := _rooms[i].interior_reflectance.clamp().srgb_to_linear()
			reflected += Vector3(tint.r, tint.g, tint.b) * _weights[i]
		# Mesh ceilings are absent from voxel sky probes. A dark room can
		# still block the sky even when its diffuse return is disabled.
		var cover := _rooms[i].interior_sky_cover
		if _rooms[i].reveal_whole_section and _rooms[i].building_id != 0 and is_finite(cover):
			interior_sky_cover += clampf(cover, 0., 1.) * _weights[i]
	interior_sky_cover = clampf(interior_sky_cover, 0., 1.)
	if reflected != interior_reflection:
		interior_reflection = reflected
		interior_reflection_changed.emit()
	for material in _shell_fixtures:
		_sync_shell_fixture(material, _shell_fixtures[material])
	for material in _roof_leaves:
		_bind_roof(material)


func reset_cutaway_materials() -> void:
	_follow_sightline(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, false)
	_follow_roof(Vector3.ZERO, false, 0.)
	_sync_roof_receivers()
	_publish_cliff_opening(Vector4.ZERO)
	# Scene-local A/B material edits must also invalidate any cached fade copies.
	_active_cutaway_chunks.clear()
	for item: Dictionary in _cutaway_chunks:
		var visual: MeshInstance3D = item.visual
		for surface in visual.mesh.get_surface_count():
			visual.set_surface_override_material(surface, null)
		visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		item.caster.visible = false
		item.active = false
		item.materials.clear()
		item.backings.clear()

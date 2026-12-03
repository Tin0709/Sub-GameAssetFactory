extends Node3D
## The Creek terrain. All queries use map-local metres and match the chunk meshes.

const Geography = preload("res://scenes/maps/the_creek/creek_geography.gd")
const X_MIN := -108
const X_MAX := 108
const Z_MIN := -66
const Z_MAX := 66
const CHUNK_SIZE := 16
const ROAD_Z := Geography.ROAD_Z
const POND_CENTER := Geography.POND_CENTER
const FOOTBRIDGE_CENTER := Geography.FOOTBRIDGE_CENTER
const CHURCH_PLATFORM_HEIGHT := Geography.CHURCH_PLATFORM_HEIGHT
const HOME_PLATFORM_HEIGHT := Geography.HOME_PLATFORM_HEIGHT
const CREEK_POINTS_SITE := Geography.CREEK_POINTS
const SURFACES := Geography.SURFACES

const _WIDTH := X_MAX - X_MIN
# Center the road exactly at Z -4. The two outermost cells are half-depth.
const _DEPTH := Z_MAX - Z_MIN + 1
const _EDGE_BASE := -5.0
const _BRIDGE_UNDERSIDE := -0.42
const _NEIGHBORS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
const _FACE_NORMALS: Array[Vector3] = [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]
const _DEBUG_SURFACE_COLORS: Array[Color] = [
	Color("#657235"), Color("#9c7c50"), Color("#66635b"), Color("#393638"),
	Color("#7a7670"), Color("#574033"), Color("#787168"), Color("#504d43"), Color("#858276"), Color("#a08a6c"),
]


class ChunkSurface extends RefCounted:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var tangents := PackedFloat32Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()


var _bed_heights := PackedFloat32Array()
var _bed_surfaces := PackedByteArray()
var _deck_surfaces := PackedInt32Array()
var _water_elevations := PackedFloat32Array()
var _water_kinds := PackedByteArray()
var _furrows := PackedVector2Array()
var _chunks: Node3D


static func site_to_world(point: Vector2) -> Vector2:
	return Geography.site_to_world(point)


static func world_to_site(point: Vector2) -> Vector2:
	return Geography.world_to_site(point)


static func creek_points_world() -> PackedVector2Array:
	var world_points := PackedVector2Array()
	for site_point: Vector2 in CREEK_POINTS_SITE:
		world_points.append(site_to_world(site_point))
	return world_points


## Half cells at the north and south map edges cannot support a full block.
func full_block_center(point: Vector2) -> Vector2:
	var index := _world_cell(point.x,point.y)
	if index < 0:
		return Vector2.INF
	@warning_ignore("integer_division")
	var row := index / _WIDTH
	if row == 0 or row == _DEPTH-1:
		return Vector2.INF
	var column := index % _WIDTH
	return Vector2(X_MIN+column+0.5,Z_MIN+row)


func height_at(x: float, z: float) -> float:
	_ensure_grid()
	var cell := _world_cell(x, z)
	if cell < 0:
		return NAN
	return 0.0 if _deck_surfaces[cell] >= 0 else _bed_heights[cell] + _furrow_height(cell, z)


func surface_at(x: float, z: float) -> StringName:
	_ensure_grid()
	var cell := _world_cell(x, z)
	if cell < 0:
		return &""
	var surface := _deck_surfaces[cell] if _deck_surfaces[cell] >= 0 else _bed_surfaces[cell]
	var furrow := _furrows[cell]
	if furrow.y > 0.0 and _furrow_distance(furrow, z) < Geography.FURROW_HALF_WIDTH:
		surface = _disturbed_surface(surface)
	return SURFACES[surface]


func water_height_at(x: float, z: float) -> float:
	_ensure_grid()
	var cell := _world_cell(x, z)
	return NAN if cell < 0 else _water_elevations[cell]


func water_kind_at(x: float, z: float) -> StringName:
	_ensure_grid()
	var cell := _world_cell(x, z)
	return &"" if cell < 0 else Geography.WATER_NAMES[_water_kinds[cell]]


func water_depth_at(x: float, z: float) -> float:
	_ensure_grid()
	var cell := _world_cell(x, z)
	return NAN if cell < 0 else _water_elevations[cell] - _bed_heights[cell]


func build(materials_by_surface: Dictionary, uv_scale_by_surface: Dictionary = {}) -> void:
	_ensure_grid()
	if is_instance_valid(_chunks):
		remove_child(_chunks)
		_chunks.queue_free()
	_chunks = Node3D.new()
	_chunks.name = "Chunks"
	add_child(_chunks)

	var materials: Array[Material] = []
	var uv_scales := PackedFloat32Array()
	for index: int in SURFACES.size():
		var kind: StringName = SURFACES[index]
		var material := materials_by_surface.get(kind) as Material
		if material == null:
			material = _debug_material(index)
		materials.append(material)
		uv_scales.append(float(uv_scale_by_surface.get(kind, 1.0)))

	for z: int in range(0, _DEPTH, CHUNK_SIZE):
		for x: int in range(0, _WIDTH, CHUNK_SIZE):
			_build_chunk(x, z, materials, uv_scales)


## Low, chunked terrain continues behind the walkable north ridge in the
## gameplay camera. Its length and visibility are independent of the map grid.
func north_hinterland(grass: Material, stone: Material) -> Node3D:
	const CHUNK_WIDTH := 24
	const SCENIC_DEPTH := 24
	const BAND_DEPTH := 2
	var rim := Node3D.new()
	rim.name = "NorthHinterland"
	for start_x in range(X_MIN,X_MAX,CHUNK_WIDTH):
		var origin := Vector3(start_x,0.0,Z_MIN)
		var top := ChunkSurface.new()
		var sides := ChunkSurface.new()
		for x in range(start_x,mini(start_x+CHUNK_WIDTH,X_MAX)):
			for south in range(Z_MIN,Z_MIN-SCENIC_DEPTH,-BAND_DEPTH):
				var north := south - BAND_DEPTH
				var grade := _hinterland_grade(x,south)
				var a := Vector3(x,grade,north)
				var b := Vector3(x+1,grade,north)
				var c := Vector3(x+1,grade,south)
				var d := Vector3(x,grade,south)
				_quad(top,a,b,c,d,Vector3.UP,origin,0.83)
				if x+1 < X_MAX:
					_hinterland_wall(sides,b,c,_hinterland_grade(x+1,south),Vector3.RIGHT,origin)
				if north > Z_MIN-SCENIC_DEPTH:
					_hinterland_wall(sides,a,b,_hinterland_grade(x,north),Vector3.FORWARD,origin)
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,_surface_arrays(top))
		mesh.surface_set_material(0,grass)
		if not sides.indices.is_empty():
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,_surface_arrays(sides))
			mesh.surface_set_material(1,stone)
		var chunk := MeshInstance3D.new()
		chunk.name = "NorthSlope_%d" % start_x
		chunk.mesh = mesh
		chunk.position = origin
		chunk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		chunk.visibility_range_end = 64.0
		rim.add_child(chunk)
	return rim


func _hinterland_grade(x: int,z: int) -> float:
	var edge := height_at(x+0.5,Z_MIN+0.1)
	var depth := float(Z_MIN-z)
	var outer := 2.2 + sin(x*0.106+depth*0.093)*1.10 + cos(x*0.17-depth*0.12)*0.80
	return snappedf(lerpf(edge,outer,smoothstep(1.0,16.0,depth)),Geography.BLOCK_HEIGHT)


func _hinterland_wall(batch: ChunkSurface,a: Vector3,b: Vector3,adjacent: float,n: Vector3,origin: Vector3) -> void:
	if is_equal_approx(a.y,adjacent):
		return
	var next_a := Vector3(a.x,adjacent,a.z)
	var next_b := Vector3(b.x,adjacent,b.z)
	if adjacent < a.y:
		_quad(batch,next_a,next_b,b,a,n,origin,1.0)
	else:
		_quad(batch,b,a,next_a,next_b,-n,origin,1.0)


func _ensure_grid() -> void:
	if not _bed_heights.is_empty():
		return
	var size := _WIDTH * _DEPTH
	_bed_heights.resize(size)
	_bed_surfaces.resize(size)
	_deck_surfaces.resize(size)
	_deck_surfaces.fill(-1)
	_water_elevations.resize(size)
	_water_kinds.resize(size)
	_furrows.resize(size)
	for z: int in _DEPTH:
		var center_z := float(z + Z_MIN)
		var street_surface := Geography.street_surface(center_z)
		for x: int in _WIDTH:
			var cell := _cell(x, z)
			var sample := Geography.sample(Vector2(x + X_MIN + 0.5, center_z))
			var wet := int(sample.w) != Geography.Water.DRY
			_water_elevations[cell] = sample.z
			_water_kinds[cell] = int(sample.w)
			_bed_heights[cell] = sample.x
			_bed_surfaces[cell] = int(sample.y)
			if not wet and (sample.y == Geography.Surface.FARMLAND or sample.y == Geography.Surface.DIRT):
				_furrows[cell] = Geography.furrow_profile(x + X_MIN + 0.5, int(center_z))
			if street_surface >= 0:
				if wet:
					_deck_surfaces[cell] = street_surface
				else:
					_bed_heights[cell] = 0.0
					_bed_surfaces[cell] = street_surface


func _build_chunk(x_start: int, z_start: int, materials: Array[Material], uv_scales: PackedFloat32Array) -> void:
	var batch: Array[ChunkSurface] = []
	for _index: int in SURFACES.size():
		batch.append(ChunkSurface.new())

	var x_stop := mini(x_start + CHUNK_SIZE, _WIDTH)
	var z_stop := mini(z_start + CHUNK_SIZE, _DEPTH)
	var chunk_width := x_stop - x_start
	var chunk_depth := z_stop - z_start
	var origin := Vector3(x_start + X_MIN, 0.0, _z_edge(z_start))
	var visited := PackedByteArray()
	visited.resize(chunk_width * chunk_depth)

	# Greedy rectangles keep the flat street, open pads and lakebed inexpensive.
	for z: int in range(z_start, z_stop):
		for x: int in range(x_start, x_stop):
			var visited_index := (z - z_start) * chunk_width + x - x_start
			if visited[visited_index] != 0:
				continue
			var cell := _cell(x, z)
			var height := _bed_heights[cell]
			var surface := _bed_surfaces[cell]
			var furrow := _furrows[cell]
			var x_end := x + 1
			while x_end < x_stop and _run_matches(
				x_end, x_end + 1, z, height, surface, furrow, visited, x_start, z_start, chunk_width
			):
				x_end += 1
			var z_end := z + 1
			while furrow.y == 0.0 and z_end < z_stop and _run_matches(
				x, x_end, z_end, height, surface, furrow, visited, x_start, z_start, chunk_width
			):
				z_end += 1
			for row: int in range(z, z_end):
				for col: int in range(x, x_end):
					visited[(row - z_start) * chunk_width + col - x_start] = 1
			if furrow.y > 0.0:
				_furrow_top(batch, x, x_end, z, height, surface, furrow, origin, uv_scales)
			else:
				_top(batch[surface], x, x_end, z, z_end, height, origin, uv_scales[surface])

	for z: int in range(z_start, z_stop):
		for x: int in range(x_start, x_stop):
			var cell := _cell(x, z)
			var height := _bed_heights[cell]
			var surface := _bed_surfaces[cell]
			var bridge := _deck_surfaces[cell]
			if bridge >= 0:
				_top(batch[bridge], x, x + 1, z, z + 1, 0.0, origin, uv_scales[bridge])
				var rock := Geography.Surface.ROCK
				_top(batch[rock], x, x + 1, z, z + 1, _BRIDGE_UNDERSIDE, origin, uv_scales[rock], true)
			for face: int in _NEIGHBORS.size():
				var direction := _NEIGHBORS[face]
				var neighbor := _cell(x + direction.x, z + direction.y)
				var lower := _EDGE_BASE if neighbor < 0 else _bed_heights[neighbor]
				if height > lower:
					_exposed_wall(batch, uv_scales, x, z, lower, height, face, surface, neighbor, origin)
				if bridge >= 0 and (neighbor < 0 or _deck_surfaces[neighbor] < 0) and lower < 0.0:
					var stone := Geography.Surface.SIDEWALK
					_wall(batch[stone], x, z, maxf(_BRIDGE_UNDERSIDE, lower), 0.0, face, origin, uv_scales[stone])

	var mesh := ArrayMesh.new()
	mesh.resource_name = "CreekTerrain_%02d_%02d" % [x_start / CHUNK_SIZE, z_start / CHUNK_SIZE]
	var collision_faces := PackedVector3Array()
	for index: int in batch.size():
		var surface_batch := batch[index]
		if surface_batch.indices.is_empty():
			continue
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,_surface_arrays(surface_batch))
		var surface_index := mesh.get_surface_count() - 1
		mesh.surface_set_name(surface_index, SURFACES[index])
		mesh.surface_set_material(surface_index, materials[index])
		for vert: int in surface_batch.indices:
			collision_faces.append(surface_batch.vertices[vert])

	var chunk := MeshInstance3D.new()
	chunk.name = mesh.resource_name
	chunk.mesh = mesh
	chunk.position = origin
	_chunks.add_child(chunk)

	var static_body := StaticBody3D.new()
	static_body.name = "TerrainCollision"
	static_body.collision_layer = 1
	static_body.collision_mask = 0
	chunk.add_child(static_body)
	var collision := CollisionShape3D.new()
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(collision_faces)
	collision.shape = shape
	static_body.add_child(collision)


func _run_matches(
	x_start: int, x_stop: int, z: int, height: float, surface: int, furrow: Vector2,
	visited: PackedByteArray, x_origin: int, z_origin: int, width: int
) -> bool:
	for x: int in range(x_start, x_stop):
		var index := _cell(x, z)
		if visited[(z - z_origin) * width + x - x_origin] != 0:
			return false
		if _bed_surfaces[index] != surface or _bed_heights[index] != height or _furrows[index] != furrow:
			return false
	return true


func _exposed_wall(
	batch: Array[ChunkSurface], uv_scales: PackedFloat32Array,
	x: int, z: int, low: float, high: float, face: int, surface: int, neighbor: int, origin: Vector3
) -> void:
	var water_bank := neighbor >= 0 and _water_kinds[neighbor] != Geography.Water.DRY
	var soil := Geography.Surface.DIRT
	var rock := Geography.Surface.ROCK
	var ridge := Geography.Surface.RIDGE_STONE
	var site := world_to_site(Vector2(x + X_MIN + 0.5, z + Z_MIN))
	if surface == ridge or (Geography.RIDGE_BOUNDS.has_point(site) and high - low >= 1.5):
		_wall(batch[ridge], x, z, low, high, face, origin, uv_scales[ridge])
		return
	if not water_bank and high - low <= 0.5 and surface != rock:
		_wall(batch[soil], x, z, low, high, face, origin, uv_scales[soil])
		return
	if surface == Geography.Surface.GRASS or surface == Geography.Surface.DIRT:
		var soil_bottom := maxf(low, high - 0.28)
		_wall(batch[rock], x, z, low, soil_bottom, face, origin, uv_scales[rock])
		_wall(batch[soil], x, z, soil_bottom, high, face, origin, uv_scales[soil])
	else:
		_wall(batch[rock], x, z, low, high, face, origin, uv_scales[rock])


func _furrow_height(cell: int, z: float) -> float:
	var furrow := _furrows[cell]
	if furrow.y <= 0.0:
		return 0.0
	var shoulder := _furrow_distance(furrow, z) - Geography.FURROW_HALF_WIDTH
	return furrow.y * clampf(1.0 - shoulder / Geography.FURROW_SHOULDER, 0.0, 1.0)


func _furrow_distance(furrow: Vector2, z: float) -> float:
	return absf(z - floorf(z + 0.5) - furrow.x)


func _disturbed_surface(base_surface: int) -> int:
	return Geography.Surface.DIRT if base_surface == Geography.Surface.FARMLAND else Geography.Surface.FARMLAND


func _furrow_top(
	batch: Array[ChunkSurface], x: int, x_end: int, z: int, height: float, surface: int,
	furrow: Vector2, origin: Vector3, uv_scales: PackedFloat32Array
) -> void:
	var x0 := float(x + X_MIN)
	var x1 := float(x_end + X_MIN)
	var crest_center := z + Z_MIN + furrow.x
	var rise := furrow.y
	var center_0 := crest_center - Geography.FURROW_HALF_WIDTH
	var center_1 := crest_center + Geography.FURROW_HALF_WIDTH
	var edges := PackedFloat32Array([
		_z_edge(z), center_0 - Geography.FURROW_SHOULDER, center_0,
		center_1, center_1 + Geography.FURROW_SHOULDER, _z_edge(z + 1),
	])
	var grades := PackedFloat32Array([height, height, height + rise, height + rise, height, height])
	var disturbed := _disturbed_surface(surface)
	for i: int in range(edges.size() - 1):
		var kind := disturbed if i == 2 else surface
		var a := Vector3(x0, grades[i], edges[i])
		var b := Vector3(x1, grades[i], edges[i])
		var c := Vector3(x1, grades[i + 1], edges[i + 1])
		var d := Vector3(x0, grades[i + 1], edges[i + 1])
		var normal := (d - a).cross(b - a).normalized()
		_quad(batch[kind], a, b, c, d, normal, origin, uv_scales[kind])
		if absf(grades[i] - height) + absf(grades[i + 1] - height) < 0.005:
			continue
		if x <= 0 or _furrows[_cell(x - 1, z)] != furrow:
			_quad(batch[kind], Vector3(x0, height, d.z), Vector3(x0, height, a.z),
				a, d, Vector3.LEFT, origin, uv_scales[kind])
		if x_end >= _WIDTH or _furrows[_cell(x_end, z)] != furrow:
			_quad(batch[kind], Vector3(x1, height, b.z), Vector3(x1, height, c.z),
				c, b, Vector3.RIGHT, origin, uv_scales[kind])


func _top(
	batch: ChunkSurface, x: int, x_end: int, z: int, z_end: int, height: float,
	origin: Vector3, uv_scale: float, underside: bool = false
) -> void:
	var x0 := float(x + X_MIN)
	var x1 := float(x_end + X_MIN)
	var z0 := _z_edge(z)
	var z1 := _z_edge(z_end)
	var a := Vector3(x0, height, z0)
	var b := Vector3(x1, height, z0)
	var c := Vector3(x1, height, z1)
	var d := Vector3(x0, height, z1)
	if underside:
		_quad(batch, d, c, b, a, Vector3.DOWN, origin, uv_scale)
	else:
		_quad(batch, a, b, c, d, Vector3.UP, origin, uv_scale)


func _wall(
	batch: ChunkSurface, x: int, z: int, low: float, high: float,
	face: int, origin: Vector3, uv_scale: float
) -> void:
	if high - low < 0.001:
		return
	var x0 := float(x + X_MIN)
	var x1 := x0 + 1.0
	var z0 := _z_edge(z)
	var z1 := _z_edge(z + 1)
	var a: Vector3
	var b: Vector3
	match face:
		0:
			a = Vector3(x1, low, z0)
			b = Vector3(x1, low, z1)
		1:
			a = Vector3(x0, low, z1)
			b = Vector3(x0, low, z0)
		2:
			a = Vector3(x1, low, z1)
			b = Vector3(x0, low, z1)
		_:
			a = Vector3(x0, low, z0)
			b = Vector3(x1, low, z0)
	_quad(batch, a, b, Vector3(b.x, high, b.z), Vector3(a.x, high, a.z), _FACE_NORMALS[face], origin, uv_scale)


func _quad(
	batch: ChunkSurface, a: Vector3, b: Vector3, c: Vector3, d: Vector3,
	normal: Vector3, origin: Vector3, uv_scale: float
) -> void:
	var base := batch.vertices.size()
	var horizontal := absf(normal.y) > 0.5
	var tangent := Vector3.BACK if absf(normal.x) > 0.5 else Vector3.RIGHT
	var bitangent := Vector3.BACK if horizontal else Vector3.DOWN
	var tangent_sign := signf(normal.cross(tangent).dot(bitangent))
	for point: Vector3 in [a, b, c, d]:
		batch.vertices.append(point - origin)
		batch.normals.append(normal)
		batch.tangents.append_array([tangent.x, tangent.y, tangent.z, tangent_sign])
		batch.uvs.append(Vector2(point.dot(tangent), point.dot(bitangent)) * uv_scale)
	if b != c and a != b:
		batch.indices.append_array([base, base + 1, base + 2])
	if a != d and c != d:
		batch.indices.append_array([base, base + 2, base + 3])


func _surface_arrays(surface: ChunkSurface) -> Array:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = surface.vertices
	arrays[Mesh.ARRAY_NORMAL] = surface.normals
	arrays[Mesh.ARRAY_TANGENT] = surface.tangents
	arrays[Mesh.ARRAY_TEX_UV] = surface.uvs
	arrays[Mesh.ARRAY_INDEX] = surface.indices
	return arrays


func _world_cell(x: float, z: float) -> int:
	if x < X_MIN or x >= X_MAX or z < Z_MIN or z >= Z_MAX:
		return -1
	return _cell(floori(x) - X_MIN, floori(z + 0.5) - Z_MIN)


func _cell(x: int, z: int) -> int:
	if x < 0 or x >= _WIDTH or z < 0 or z >= _DEPTH:
		return -1
	return x + z * _WIDTH


func _z_edge(index: int) -> float:
	return clampf(Z_MIN + index - 0.5, Z_MIN, Z_MAX)


func _debug_material(surface_index: int) -> Material:
	var material := StandardMaterial3D.new()
	material.albedo_color = _DEBUG_SURFACE_COLORS[surface_index]
	material.roughness = 0.95
	return material

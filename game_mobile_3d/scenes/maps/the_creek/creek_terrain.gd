extends Node3D
## The Creek terrain. All queries use map-local metres and match the chunk meshes.

const Geography = preload("res://scenes/maps/the_creek/creek_geography.gd")
const X_MIN := -160
const EAST_COUNTRYSIDE_START := 160
const X_MAX := 192
const Z_MIN := -96
const Z_MAX := 96
const CHUNK_SIZE := 16
const SCENIC_DEPTH := 24
const RIDGE_TREAD_RANGE := 3.0
const RIDGE_TREAD_TEXELS_PER_METRE := 2.0
const _SCENIC_MATERIALS: Array[StringName] = [&"grass", &"rock", &"road", &"sidewalk", &"streambed"]
const _SCENIC_UV := [0.83, 1.0, 1.0, 1.8, 1.0]
enum ScenicSurface { GRASS, ROCK, ROAD, SIDEWALK, STREAMBED }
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
	Color("#9a815a"), Color("#908371"), Color("#a78956"),
]


class ChunkSurface extends RefCounted:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var tangents := PackedFloat32Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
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


static func ridge_tread_bounds() -> Rect2:
	var start := Geography.site_to_world(Geography.RIDGE_BOUNDS.position).floor()
	var end_site := Vector2(Geography.RIDGE_BOUNDS.end.x, Geography.RIDGE_TRAIL[0].y)
	var end := Geography.site_to_world(end_site).ceil()
	return Rect2(start, end-start).grow(RIDGE_TREAD_RANGE)


## A small distance field anchored to the same routes used to shape the terrain.
static func ridge_tread_image() -> Image:
	var bounds := ridge_tread_bounds()
	var size := Vector2i(bounds.size * RIDGE_TREAD_TEXELS_PER_METRE)
	var image_rect := Rect2i(Vector2i.ZERO, size)
	var pixels := PackedByteArray()
	pixels.resize(size.x * size.y)
	pixels.fill(255)
	for path: Array in [Geography.RIDGE_TRAIL, Geography.RIDGE_NEIGHBORHOOD_LINK]:
		for index: int in range(1,path.size()):
			var a := Geography.site_to_world(path[index-1])
			var b := Geography.site_to_world(path[index])
			var lo := (a.min(b)-bounds.position-Vector2.ONE*RIDGE_TREAD_RANGE) * RIDGE_TREAD_TEXELS_PER_METRE
			var hi := (a.max(b)-bounds.position+Vector2.ONE*RIDGE_TREAD_RANGE) * RIDGE_TREAD_TEXELS_PER_METRE
			var stamp := Rect2i(Vector2i(lo.floor()), Vector2i(hi.ceil()-lo.floor())).intersection(image_rect)
			var segment := b-a
			var inverse_length_squared := 1.0/segment.length_squared()
			for y: int in range(stamp.position.y,stamp.end.y):
				for x: int in range(stamp.position.x,stamp.end.x):
					var point := bounds.position+(Vector2(x,y)+Vector2(0.5,0.5))/RIDGE_TREAD_TEXELS_PER_METRE
					var fraction := clampf((point-a).dot(segment)*inverse_length_squared,0.,1.)
					var distance_m := point.distance_to(a+segment*fraction)
					var encoded := roundi(255.0*minf(distance_m/RIDGE_TREAD_RANGE,1.0))
					var cell := x+y*size.x
					pixels[cell] = mini(pixels[cell],encoded)
	return Image.create_from_data(size.x,size.y,false,Image.FORMAT_R8,pixels)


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


## Bake the local shoreline once. R stores reach and G stores the water level
## multiplied by reach, so interpolation across a dry texel preserves the level.
func shoreline_image() -> Image:
	_ensure_grid()
	var field := PackedByteArray()
	field.resize(_WIDTH*_DEPTH*2)
	var kernel: Array[Vector3i] = []
	for dz: int in range(-2,3):
		for dx: int in range(-2,3):
			var distance := Vector2(dx,dz).length()
			var reach := roundi(255.0*(1.0-smoothstep(0.0,2.65,distance)))
			if reach > 0:
				kernel.append(Vector3i(dx,dz,reach))
	for z: int in _DEPTH:
		for x: int in _WIDTH:
			var cell := _cell(x,z)
			if _water_kinds[cell] == Geography.Water.DRY:
				continue
			var encoded_level := clampf((_water_elevations[cell]+8.0)/16.0,0.0,1.0)
			for stamp: Vector3i in kernel:
				var target := _cell(x+stamp.x,z+stamp.y)
				if target < 0:
					continue
				var offset := target*2
				if field[offset] < stamp.z:
					field[offset] = stamp.z
					field[offset+1] = roundi(encoded_level*stamp.z)
	return Image.create_from_data(_WIDTH,_DEPTH,false,Image.FORMAT_RG8,field)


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


## The outer terrain is only a visual continuation of the playable grid.
## It shares the current grass, road, stone and water materials.
func scenic_perimeter(materials: Dictionary, water: Material) -> Node3D:
	const SCENIC_CHUNK := 24
	var rim := Node3D.new()
	rim.name = "ScenicPerimeter"
	for edge: String in ["North", "South", "West", "East"]:
		var section := Node3D.new()
		section.name = edge + "Hinterland"
		rim.add_child(section)
		var horizontal := edge == "North" or edge == "South"
		var first := X_MIN if horizontal else Z_MIN - SCENIC_DEPTH
		var end := X_MAX if horizontal else Z_MAX + SCENIC_DEPTH + 1
		for along in range(first, end, SCENIC_CHUNK):
			section.add_child(_scenic_chunk(edge, along, mini(along+SCENIC_CHUNK,end), materials, water))
	return rim


func _scenic_chunk(edge: String, first: int, end: int, materials: Dictionary, water: Material) -> MeshInstance3D:
	var surfaces: Array[ChunkSurface] = []
	for kind: StringName in _SCENIC_MATERIALS:
		surfaces.append(ChunkSurface.new())
	var water_faces := ChunkSurface.new()
	var origin_2d := _scenic_rect(edge,first,0).position
	var origin := Vector3(origin_2d.x,0.0,origin_2d.y)
	for band: int in range(0, SCENIC_DEPTH, 2):
		var run := Rect2()
		var run_height := 0.0
		var run_kind := ScenicSurface.GRASS
		for along in range(first, end):
			var box := _scenic_rect(edge,along,band)
			var values := _scenic_sample(box.get_center())
			var a := Vector3(box.position.x,values.x,box.position.y)
			var b := Vector3(box.end.x,values.x,box.position.y)
			var c := Vector3(box.end.x,values.x,box.end.y)
			var d := Vector3(box.position.x,values.x,box.end.y)
			var kind := int(values.y) as ScenicSurface
			if run.has_area() and run_kind == kind and run_height == values.x:
				run = run.merge(box)
			else:
				if run.has_area():
					_scenic_top(surfaces[run_kind],run,run_height,origin,_SCENIC_UV[run_kind])
				run = box
				run_height = values.x
				run_kind = kind
			var outside_x := Vector2(box.end.x+.1,box.get_center().y)
			var outside_z := Vector2(box.get_center().x,box.end.y+.1)
			if outside_x.x <= X_MAX + SCENIC_DEPTH:
				_hinterland_wall(surfaces[ScenicSurface.ROCK],b,c,_scenic_sample(outside_x).x,Vector3.RIGHT,origin)
			if absf(outside_z.y) <= Z_MAX + SCENIC_DEPTH:
				_hinterland_wall(surfaces[ScenicSurface.ROCK],c,d,_scenic_sample(outside_z).x,Vector3.BACK,origin)
			if is_finite(values.z) and kind == ScenicSurface.STREAMBED:
				var west := edge == "West"
				var flow := Vector2(0.93,0.37) if west else Vector2(0.30,0.95)
				var field := Color(clampf((values.z-values.x)*0.5,0.0,1.0),
					flow.x*0.5+0.5,flow.y*0.5+0.5,0.30)
				a.y = values.z
				b.y = values.z
				c.y = values.z
				d.y = values.z
				_quad(water_faces,a,b,c,d,Vector3.UP,origin,1.0)
				water_faces.colors.append_array([field,field,field,field])
		_scenic_top(surfaces[run_kind],run,run_height,origin,_SCENIC_UV[run_kind])
	var mesh := ArrayMesh.new()
	for index: int in _SCENIC_MATERIALS.size():
		if not surfaces[index].indices.is_empty():
			var kind := _SCENIC_MATERIALS[index]
			_add_scenic_surface(mesh, surfaces[index], materials[kind], kind)
	if not water_faces.indices.is_empty():
		_add_scenic_surface(mesh, water_faces, water, &"creek")
	var chunk := MeshInstance3D.new()
	chunk.name = edge + "Slope_%d" % first
	chunk.position = origin
	chunk.mesh = mesh
	chunk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	chunk.visibility_range_end = 64.0
	return chunk


func _scenic_top(batch: ChunkSurface, box: Rect2, height: float, origin: Vector3, uv_scale: float) -> void:
	_quad(batch,Vector3(box.position.x,height,box.position.y),Vector3(box.end.x,height,box.position.y),
		Vector3(box.end.x,height,box.end.y),Vector3(box.position.x,height,box.end.y),Vector3.UP,origin,uv_scale)


func _add_scenic_surface(mesh: ArrayMesh, batch: ChunkSurface, material: Material, title: StringName) -> void:
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,_surface_arrays(batch))
	var index := mesh.get_surface_count() - 1
	mesh.surface_set_material(index,material)
	mesh.surface_set_name(index,title)


func _scenic_rect(edge: String, along: int, band: int) -> Rect2:
	match edge:
		"North": return Rect2(along,Z_MIN-band-2,1,2)
		"South": return Rect2(along,Z_MAX+band,1,2)
	var z0 := maxf(along-.5,Z_MIN-SCENIC_DEPTH)
	var z1 := minf(along+.5,Z_MAX+SCENIC_DEPTH)
	var x := X_MIN-band-2 if edge == "West" else X_MAX+band
	return Rect2(x,z0,2,z1-z0)


func _scenic_sample(point: Vector2) -> Vector3:
	var core := Rect2(X_MIN,Z_MIN,X_MAX-X_MIN,Z_MAX-Z_MIN)
	if core.has_point(point):
		return Vector3(height_at(point.x,point.y),ScenicSurface.GRASS,NAN)
	# Both the top and its neighboring face query the same cell center.
	# In the corner strips, the Z grid follows the half-width edge rows.
	if point.x < X_MIN or point.x >= X_MAX:
		point.x = _scenic_band_center(point.x,X_MIN,X_MAX)
		point.y = clampf(roundf(point.y),Z_MIN-SCENIC_DEPTH+.25,Z_MAX+SCENIC_DEPTH-.25)
	else:
		point.x = floorf(point.x)+.5
		point.y = _scenic_band_center(point.y,Z_MIN,Z_MAX)
	var edge := point.clamp(core.position,core.end)
	var distance := (point-edge).abs()
	var depth := maxf(distance.x,distance.y)
	var west_drift := roundf(maxf(0.0,X_MIN-point.x-1.0)*0.39)
	var south_drift := roundf(maxf(0.0,point.y-Z_MAX-1.0)*0.33)
	var anchor := (edge + Vector2(-south_drift,west_drift)).clamp(core.position+Vector2(.1,.1),core.end-Vector2(.1,.1))
	var water := water_height_at(anchor.x,anchor.y)
	var street := Geography.street_surface(point.y)
	if distance.x > 0.0 and street >= 0:
		return Vector3(0.,ScenicSurface.ROAD if street == Geography.Surface.ROAD else ScenicSurface.SIDEWALK,NAN)
	var height := roundf(height_at(anchor.x,anchor.y))
	if is_finite(water):
		var bed := minf(height,floorf(water-0.2))
		return Vector3(bed,ScenicSurface.STREAMBED,water)
	var blend := smoothstep(1.0,15.0,depth)
	var rolling := 1.65 + sin(point.x*.106 + point.y*.093)*1.1 + cos(point.x*.17-point.y*.12)*.80
	if distance.x > 0.0:
		rolling *= smoothstep(6.0,11.0,absf(point.y-ROAD_Z))
	var ground := surface_at(anchor.x,anchor.y)
	var rocky := depth < 4.0 and ground in [&"rock",&"gravel",&"streambed",&"ridge_stone"]
	return Vector3(roundf(lerpf(height,rolling,blend)),ScenicSurface.ROCK if rocky else ScenicSurface.GRASS,NAN)


func _scenic_band_center(coord: float, low: int, high: int) -> float:
	if coord < low:
		return low - floorf((low-coord)*.5)*2.0 - 1.0
	return high + floorf((coord-high)*.5)*2.0 + 1.0


func scenic_tree_height(point: Vector2) -> float:
	if _world_cell(point.x,point.y) >= 0:
		return NAN
	var sample := _scenic_sample(point)
	return sample.x if sample.y == ScenicSurface.GRASS else NAN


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
		for x: int in _WIDTH:
			var cell := _cell(x, z)
			var center_x := x + X_MIN + 0.5
			var sample := Geography.sample(Vector2(center_x, center_z))
			var wet := int(sample.w) != Geography.Water.DRY
			_water_elevations[cell] = sample.z
			_water_kinds[cell] = int(sample.w)
			_bed_heights[cell] = sample.x
			_bed_surfaces[cell] = int(sample.y)
			if not wet and int(sample.y) in [Geography.Surface.FARMLAND,Geography.Surface.HARVEST]:
				_furrows[cell] = Geography.furrow_profile(center_x, int(center_z))
			var street_surface := Geography.street_surface(center_z,center_x)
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

	_build_exposed_walls(batch, uv_scales, Rect2i(x_start,z_start,chunk_width,chunk_depth), origin)
	for z: int in range(z_start, z_stop):
		for x: int in range(x_start, x_stop):
			var cell := _cell(x, z)
			var bridge := _deck_surfaces[cell]
			if bridge < 0:
				continue
			_top(batch[bridge], x, x + 1, z, z + 1, 0.0, origin, uv_scales[bridge])
			var rock := Geography.Surface.ROCK
			_top(batch[rock], x, x + 1, z, z + 1, _BRIDGE_UNDERSIDE, origin, uv_scales[rock], true)
			for face: int in _NEIGHBORS.size():
				var direction := _NEIGHBORS[face]
				var neighbor := _cell(x + direction.x, z + direction.y)
				var lower := _EDGE_BASE if neighbor < 0 else _bed_heights[neighbor]
				if (neighbor < 0 or _deck_surfaces[neighbor] < 0) and lower < 0.0:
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


func _build_exposed_walls(batch: Array[ChunkSurface], uv_scales: PackedFloat32Array,
		cells: Rect2i, origin: Vector3) -> void:
	# A continuous wall uses the same world-space UVs and collider as its voxel faces.
	for face: int in _NEIGHBORS.size():
		var spans_z := face < 2
		var plane_start := cells.position.x if spans_z else cells.position.y
		var plane_end := cells.end.x if spans_z else cells.end.y
		var along_start := cells.position.y if spans_z else cells.position.x
		var along_end := cells.end.y if spans_z else cells.end.x
		for plane: int in range(plane_start,plane_end):
			var run := Vector4.ZERO
			var run_start := along_start
			for along: int in range(along_start,along_end+1):
				var cell := Vector2i(plane,along) if spans_z else Vector2i(along,plane)
				var profile := _wall_profile(cell,_NEIGHBORS[face]) if along < along_end else Vector4.ZERO
				if profile == run:
					continue
				if run.y > run.x:
					var start := Vector2i(plane,run_start) if spans_z else Vector2i(run_start,plane)
					var span := along-run_start
					var material := int(run.z)
					var cap := int(run.w)
					var cap_base := maxf(run.x,run.y-.28) if cap >= 0 else run.y
					_wall(batch[material],start.x,start.y,run.x,cap_base,face,origin,uv_scales[material],span)
					if cap >= 0:
						var cap_scale := 1.0 if cap == Geography.Surface.GRASS else uv_scales[cap]
						_wall(batch[cap],start.x,start.y,cap_base,run.y,face,origin,cap_scale,span)
				run = profile
				run_start = along


func _wall_profile(spot: Vector2i, direction: Vector2i) -> Vector4:
	var cell := _cell(spot.x,spot.y)
	var neighbor := _cell(spot.x+direction.x,spot.y+direction.y)
	var high := _bed_heights[cell]
	var low := _EDGE_BASE if neighbor < 0 else _bed_heights[neighbor]
	if high <= low:
		return Vector4.ZERO
	var surface := _bed_surfaces[cell]
	var water_bank := neighbor >= 0 and _water_kinds[neighbor] != Geography.Water.DRY
	var soil := Geography.Surface.DIRT
	var rock := Geography.Surface.ROCK
	var ridge := Geography.Surface.RIDGE_STONE
	if surface == ridge or (high - low >= 1.5 \
			and Geography.RIDGE_BOUNDS.has_point(world_to_site(Vector2(spot.x+X_MIN+.5,spot.y+Z_MIN)))):
		return Vector4(low,high,ridge,-1)
	if not water_bank and high - low <= 0.5 and surface != rock:
		return Vector4(low,high,soil,-1)
	if surface == Geography.Surface.GRASS or surface == Geography.Surface.DIRT:
		return Vector4(low,high,rock,surface)
	return Vector4(low,high,rock,-1)


func _furrow_height(cell: int, z: float) -> float:
	var furrow := _furrows[cell]
	if furrow.y <= 0.0:
		return 0.0
	var shoulder := _furrow_distance(furrow, z) - Geography.FURROW_HALF_WIDTH
	return furrow.y * clampf(1.0 - shoulder / Geography.FURROW_SHOULDER, 0.0, 1.0)


func _furrow_distance(furrow: Vector2, z: float) -> float:
	return absf(z - floorf(z + 0.5) - furrow.x)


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
	for i: int in range(edges.size() - 1):
		var a := Vector3(x0, grades[i], edges[i])
		var b := Vector3(x1, grades[i], edges[i])
		var c := Vector3(x1, grades[i + 1], edges[i + 1])
		var d := Vector3(x0, grades[i + 1], edges[i + 1])
		var normal := (d - a).cross(b - a).normalized()
		_quad(batch[surface],a,b,c,d,normal,origin,uv_scales[surface])
		if absf(grades[i] - height) + absf(grades[i + 1] - height) < 0.005:
			continue
		if x <= 0 or _furrows[_cell(x - 1, z)] != furrow:
			_quad(batch[surface],Vector3(x0,height,d.z),Vector3(x0,height,a.z),
				a,d,Vector3.LEFT,origin,uv_scales[surface])
		if x_end >= _WIDTH or _furrows[_cell(x_end, z)] != furrow:
			_quad(batch[surface],Vector3(x1,height,b.z),Vector3(x1,height,c.z),
				c,b,Vector3.RIGHT,origin,uv_scales[surface])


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
	face: int, origin: Vector3, uv_scale: float, span: int = 1
) -> void:
	if high - low < 0.001:
		return
	var x0 := float(x + X_MIN)
	var x1 := x0 + (1 if face < 2 else span)
	var z0 := _z_edge(z)
	var z1 := _z_edge(z + (span if face < 2 else 1))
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
	if not surface.colors.is_empty():
		arrays[Mesh.ARRAY_COLOR] = surface.colors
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

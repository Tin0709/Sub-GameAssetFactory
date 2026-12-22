extends RefCounted
## Group exterior occlusion by structure, independently of indoor contact.
## Bind changes only. A walk across the port can overlap the outgoing hall,
## the next roof, and an awning. Slots are shared across all terrain passes.
const Facade := preload("res://scenes/dev/evergreen/evergreen_facade.gd")
const Plan := preload("res://scenes/dev/evergreen/evergreen_roof.gd")
const Yard := preload("res://scenes/dev/evergreen/evergreen_yard.gd")
const LIMIT := 8
const CELL := 32
var _bins := {}
var _last_cell := Vector2i(99999,99999)
var _candidates: Array[Facade] = []

var market := Facade.new()
var buildings: Array[Facade] = []
var _materials: Array[ShaderMaterial]
var _lower := PackedVector4Array()
var _upper := PackedVector4Array()
var _tiles := PackedVector2Array()
var _count := 0
var active_yards: Array[Yard] = []
var weight := 0.


func setup(view: Node3D, halls: Array, port: Array, bounds: AABB,
		materials: Array[ShaderMaterial], path: String) -> void:
	var file := FileAccess.open(path, FileAccess.READ)
	if not file:
		return
	var tile := Vector4.ZERO
	while not file.eof_reached():
		var row := file.get_line().split(" ", false)
		if row.size() == 5 and row[4] == "minecraft:block/stone":
			tile = Vector4(float(row[0]), float(row[1]), float(row[2]), float(row[3]))
			break
	if tile.z <= 0. or tile.w <= 0.:
		return
	_materials = materials
	_lower.resize(LIMIT)
	_upper.resize(LIMIT)
	_tiles.resize(LIMIT)
	var atlas: Texture2D = materials[0].get_shader_parameter("atlas")
	for hall in halls:
		if bounds.has_volume() and hall.interior.merge(hall.cover).encloses(bounds):
			market.setup(view, hall, bounds, atlas, tile)
			buildings.append(market)
			break
	for hall in port:
		var shell: AABB = hall.interior.merge(hall.cover)
		if hall.profile >= Plan.Profile.CANOPY:
			var gate := Facade.new()
			if hall.profile == Plan.Profile.CANOPY:
				gate.overhead(hall.cover)
			else:
				gate.overhead(shell, false)
				gate.lip = .25 if shell.size.x == 16. else 1.025
			gate._shell = shell
			gate.offset = Vector2(hall._offset)
			gate.add_cover_faces(view, hall.cap_mesh, materials[0])
			buildings.append(gate)
			continue
		var body := shell
		if hall.profile != Plan.Profile.BOOTH:
			body.position += Vector3(1,0,1)
			body.size -= Vector3(2,0,5)
			body.size.y = 15. if hall.profile == Plan.Profile.FREIGHT else 7.
			var awning := Facade.new()
			var y := 8. if hall.profile == Plan.Profile.FREIGHT else 5.
			awning.overhead(AABB(Vector3(shell.position.x, shell.position.y + y, body.end.z),
					Vector3(shell.size.x, 1., 4.)))
			if hall.profile == Plan.Profile.GABLE:
				# Include the support posts in the fade, not the stalls
				# below. Only the overhang itself decides contact.
				awning._shell.position.y = shell.position.y
				awning._shell.size.y = y + 1.
				awning.offset = Vector2(hall._offset) + Vector2(0, body.end.z - shell.position.z)
			buildings.append(awning)
		var part := Facade.new()
		part.setup(view, hall, body, atlas, tile)
		buildings.append(part)
	Yard.new().read_survey(path.get_base_dir().path_join("yards.evy"), view._district, view, materials, atlas, buildings)
	# The streaming grid also limits the set of possible sight-line hits.
	for part in buildings:
		var first := _cell(part.nearby.position)
		var last := _cell(part.nearby.end)
		for z in range(first.y,last.y+1):
			for x in range(first.x,last.x+1):
				_bins.get_or_add(Vector2i(x,z), []).append(part)


func _cell(point: Vector3) -> Vector2i:
	return Vector2i(floori(point.x / CELL), floori(point.z / CELL))


func _gather(feet: Vector3) -> void:
	var cell := _cell(feet)
	if cell == _last_cell:
		return
	_last_cell = cell
	var previous := _candidates
	_candidates = []
	_candidates.assign(_bins.get(cell, []))
	# Retire a fading outgoing surface even on a teleport to another biome.
	for part in previous:
		if part.weight > 0. and part not in _candidates:
			_candidates.append(part)


func behind_yard(point: Vector3) -> bool:
	for part in active_yards:
		if part._shell.has_point(point) and part.floor_plan._inside(point.x, point.z):
			return true
	return false


func update(feet: Vector3, camera: Camera3D, active: bool, delta: float, velocity: Vector3) -> void:
	var count := 0
	var dirty := false
	weight = 0.
	active_yards.clear()
	_gather(feet)
	for part in _candidates:
		if part.weight == 0. and (not active or not part.nearby.has_point(feet)):
			continue
		part.update(feet, camera, active, delta, velocity)
		if part.weight <= 0. or count >= LIMIT:
			continue
		if part is Yard:
			active_yards.append(part)
		weight = maxf(weight, part.weight)
		var lo := part._shell.position
		var hi := part._shell.end
		var row := Vector4(lo.x,lo.y,lo.z,part.weight)
		if row != _lower[count]:
			dirty = true
			_lower[count] = row
			_upper[count] = Vector4(hi.x,hi.y,hi.z,part.lip)
			_tiles[count] = part.offset
		count += 1
	if not dirty and count == _count:
		return
	_count = count
	for mat in _materials:
		mat.set_shader_parameter("hall_count", count)
		if dirty:
			mat.set_shader_parameter("hall_lower", _lower)
			mat.set_shader_parameter("hall_upper", _upper)
			mat.set_shader_parameter("hall_tile", _tiles)

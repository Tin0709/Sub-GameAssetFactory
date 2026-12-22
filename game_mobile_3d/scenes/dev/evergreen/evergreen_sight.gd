extends RefCounted
## Group exterior occlusion by structure, independently of indoor contact.
## Bind changes only. A walk across the port can overlap the outgoing hall,
## the next roof, and an awning. Slots are shared across all terrain passes.
const Facade := preload("res://scenes/dev/evergreen/evergreen_facade.gd")
const Plan := preload("res://scenes/dev/evergreen/evergreen_roof.gd")
const LIMIT := 4

var market := Facade.new()
var buildings: Array[Facade] = []
var _materials: Array[ShaderMaterial]
var _lower := PackedVector4Array()
var _upper := PackedVector4Array()
var _tiles := PackedVector2Array()
var _count := 0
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
		if hall.profile == Plan.Profile.CANOPY:
			var gate := Facade.new()
			gate.overhead(hall.cover)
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
			buildings.append(awning)
		var part := Facade.new()
		part.setup(view, hall, body, atlas, tile)
		buildings.append(part)


func update(feet: Vector3, camera: Camera3D, active: bool, delta: float, velocity: Vector3) -> void:
	var count := 0
	var dirty := false
	weight = 0.
	for part in buildings:
		if part.weight == 0. and (not active or not part.nearby.has_point(feet)):
			continue
		part.update(feet, camera, active, delta, velocity)
		if part.weight <= 0. or count >= LIMIT:
			continue
		weight = maxf(weight, part.weight)
		var lo := part._shell.position
		var hi := part._shell.end
		var row := Vector4(lo.x,lo.y,lo.z,part.weight)
		if row != _lower[count]:
			dirty = true
			_lower[count] = row
			_upper[count] = Vector4(hi.x,hi.y,hi.z,0.)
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

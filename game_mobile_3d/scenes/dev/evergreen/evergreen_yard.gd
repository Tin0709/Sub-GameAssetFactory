extends "res://scenes/dev/evergreen/evergreen_facade.gd"
## Street view of an Oakwood house. A pitched roof, its wings and both
## storeys share one sight test. The indoor plan still owns room changes.
const Lid := preload("res://scenes/dev/evergreen/evergreen_yard.gdshader")
var floor_plan: Resource
var levels: PackedByteArray
var tile_rect: Vector4
var _width: int
var _depth: int
var _cuts
var _doors
var _passages := PackedVector3Array([Vector3.ZERO, Vector3.ZERO])


func attach(view: Node3D, atlas: Texture2D, heights: Texture2D, field: Vector4) -> void:
	_cuts = view._openings
	_doors = view.doors
	_shell = floor_plan.interior.merge(floor_plan.cover)
	_width = int(_shell.size.x)
	_depth = int(_shell.size.z)
	# The rectangular neighbour test only rejects distant houses. A floor
	# with a recessed wall must not classify its yard as an indoor room.
	nearby = _shell.grow(24.)
	_mass = AABB(_shell.end, Vector3.ZERO)
	lip = -1.
	var plane := PlaneMesh.new()
	plane.size = Vector2(_width,_depth)
	_surface = MeshInstance3D.new()
	_surface.mesh = plane
	_surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_surface.position = _shell.get_center()
	_surface.position.y = _shell.position.y + .055
	_surface.extra_cull_margin = 6.
	_material = ShaderMaterial.new()
	_material.shader = Lid
	_material.set_shader_parameter("atlas", atlas)
	_material.set_shader_parameter("tile", tile_rect)
	_material.set_shader_parameter("yard_levels", heights)
	_material.set_shader_parameter("origin", Vector2(field.x,field.y))
	_surface.material_override = _material
	_surface.hide()
	view.add_child(_surface)


func _coverage(amount: float) -> float:
	# The exterior and the indoor cut share a single fade at the door.
	if _cuts._roof == floor_plan:
		amount = minf(amount, 1. - _cuts._roof_weight)
	elif _cuts._outgoing_roof == floor_plan:
		amount = minf(amount, 1. - _cuts._outgoing_weight)
	if amount > 0.:
		var first := Vector3.ZERO
		var second := Vector3.ZERO
		for leaf in _doors._moving:
			if _shell.has_point(leaf.center) and leaf.at.y == int(_shell.position.y):
				var opening := Vector3(leaf.at.x,leaf.at.z,leaf.fraction)
				if first == Vector3.ZERO:
					first = opening
				else:
					second = opening
					break
		if _passages[0] != first or _passages[1] != second:
			_passages[0] = first
			_passages[1] = second
			_material.set_shader_parameter("passages", _passages)
	return amount


func _blocks(feet: Vector3, basis: Basis) -> bool:
	if floor_plan._inside(feet.x,feet.z):
		return false
	return super._blocks(feet,basis)


func _hit(origin: Vector3, toward: Vector3) -> bool:
	# Walk only the cells crossed by this ray, including sub-block grazes.
	if toward.y <= .001 or origin.y >= _shell.end.y:
		return false
	var start := origin
	if not _shell.has_point(start):
		var entry = _shell.intersects_ray(origin,toward)
		if entry == null:
			return false
		start = entry
	var p := start - _shell.position + toward * .0001
	var x := floori(p.x)
	var z := floori(p.z)
	var sx := 1 if toward.x > 0. else -1
	var sz := 1 if toward.z > 0. else -1
	var dx := 1. / maxf(.000001, absf(toward.x))
	var dz := 1. / maxf(.000001, absf(toward.z))
	var tx := (x + 1. - p.x if sx > 0 else p.x - x) * dx
	var tz := (z + 1. - p.z if sz > 0 else p.z - z) * dz
	var y := start.y
	while x >= 0 and x < _width and z >= 0 and z < _depth and y < _shell.end.y:
		var idx := 2 * (z * _width + x)
		var next_y := start.y + minf(tx,tz) * toward.y
		if y < (levels[idx+1] & 127) and next_y >= (levels[idx] & 63):
			return true
		y = next_y
		if tx < tz:
			x += sx
			tx += dx
		else:
			z += sz
			tz += dz
	return false


func read_survey(path: String, district: Array, view: Node3D, materials: Array[ShaderMaterial],
		atlas: Texture2D, parts: Array) -> void:
	if not FileAccess.file_exists(path):
		return
	var file := FileAccess.open(path, FileAccess.READ)
	if not file or file.get_length() < 13 or file.get_length() > 1048576:
		return
	if file.get_buffer(4).get_string_from_ascii() != "EVY1":
		return
	var count := file.get_32()
	var length := file.get_32()
	if count < 1 or count > 128 or length > 1048576 or length < 17 * count:
		return
	var data := file.get_buffer(file.get_length()-12).decompress(length, FileAccess.COMPRESSION_DEFLATE)
	if data.size() != length:
		return
	var plans := {}
	for room in district:
		if room is Plan:
			plans[room.interior.position] = room
	var result: Array = []
	var bounds := Rect2i()
	var cursor := 0
	for i in count:
		if cursor + 17 > length:
			return
		var x := data.decode_s16(cursor)
		var z := data.decode_s16(cursor+2)
		var w := int(data[cursor+4])
		var d := int(data[cursor+5])
		var base := int(data[cursor+6])
		var tile := Vector4(data.decode_u16(cursor+9),data.decode_u16(cursor+11),
				data.decode_u16(cursor+13),data.decode_u16(cursor+15))
		var key := Vector3(x,base,z)
		var room = plans.get(key)
		if not room or room.cover.size.x != w or room.cover.size.z != d or (
				room.cover.position.y != data[cursor+7] or room.cover.end.y != data[cursor+8]):
			return
		if tile.z < 1. or tile.w < 1. or tile.x+tile.z > atlas.get_width() or tile.y+tile.w > atlas.get_height():
			return
		plans.erase(key)
		cursor += 17
		if cursor + w*d*3 > length or room._mask != data.slice(cursor,cursor+w*d):
			return
		cursor += w*d
		var house = get_script().new()
		house.floor_plan = room
		house.tile_rect = tile
		house.levels = data.slice(cursor,cursor+w*d*2)
		cursor += w*d*2
		for k in w*d:
			var low := int(house.levels[k*2]) & 63
			var high := int(house.levels[k*2+1]) & 127
			if (high == 0 and low != 0) or (high > 0 and (low < base or high <= low or high > room.cover.end.y)):
				return
		var rect := Rect2i(x,z,w,d)
		bounds = bounds.merge(rect) if bounds.has_area() else rect
		result.append(house)
	if cursor != length or bounds.size.x > 1024 or bounds.size.y > 1024:
		return
	var image := Image.create(bounds.size.x,bounds.size.y,false,Image.FORMAT_RG8)
	for house in result:
		var box: AABB = house.floor_plan.cover
		var size := Vector2i(box.size.x,box.size.z)
		var patch := Image.create_from_data(size.x,size.y,false,Image.FORMAT_RG8,house.levels)
		var pos := Vector2i(box.position.x,box.position.z) - bounds.position
		image.blit_rect(patch,Rect2i(Vector2i.ZERO,size),pos)
	var field := Vector4(bounds.position.x,bounds.position.y,bounds.size.x,bounds.size.y)
	var heights := ImageTexture.create_from_image(image)
	for house in result:
		house.attach(view,atlas,heights,field)
		parts.append(house)
	for mat in materials:
		mat.set_shader_parameter("yard_field",field)
		mat.set_shader_parameter("yard_levels",heights)

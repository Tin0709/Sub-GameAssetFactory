extends "res://scripts/roof_reveal_region.gd"
## A non-rectangular storey from tools/evergreen_roofs.py. One byte per
## column is shared by contact tests and the solid / glass render passes.
const Region := preload("res://scripts/roof_reveal_region.gd")
const STRIDE := 48
const ACROSS := 8
const LIMIT := 128
var _mask: PackedByteArray
var _section_data: PackedByteArray
var _offset: Vector2i
enum Profile { HOUSE, GABLE, FREIGHT, BOOTH, CANOPY, FREESTANDING }
var profile := Profile.HOUSE
var cap_mesh: ArrayMesh
var hall_field := Vector4.ZERO
var port_field := Vector4.ZERO
var field_rows := Vector2i.ZERO


func _inside(x: float, z: float) -> bool:
	var dx := floori(x - cover.position.x)
	var dz := floori(z - cover.position.z)
	return dx >= 0 and dz >= 0 and dx < cover.size.x and dz < cover.size.z and (
			_mask[dz * int(cover.size.x) + dx] >= 128)


func contains_feet(feet: Vector3) -> bool:
	return _on_storey(feet.y) and _inside(feet.x, feet.z)


func holds_exit(feet: Vector3) -> bool:
	if not _on_storey(feet.y):
		return false
	return _inside(feet.x + exit_margin, feet.z) or _inside(feet.x - exit_margin, feet.z) or (
			_inside(feet.x, feet.z + exit_margin) or _inside(feet.x, feet.z - exit_margin))


func wall_mask() -> Vector4:
	# An inverted rectangle identifies a footprint atlas slot. Width and
	# depth travel with it so a sample can never read an adjacent storey.
	return Vector4(_offset.x, _offset.y, -cover.size.x, -cover.size.z)


func _parse(path: String, extended: bool, sections := false, large := false, profiled := false) -> Array[Region]:
	var magic := "EVR2" if extended else "EVR1"
	if sections:
		magic = "EVR4" if profiled else "EVR3"
	var width := 192 if large else STRIDE
	var depth := width if large else (STRIDE * 2 if extended else STRIDE)
	var max_size := 4194304 if extended else 512 * 1024
	if not FileAccess.file_exists(path):
		return []
	var file := FileAccess.open(path, FileAccess.READ)
	if not file or file.get_length() < 13 or file.get_length() > max_size:
		return []
	if file.get_buffer(4).get_string_from_ascii() != magic:
		return []
	var count := file.get_32()
	var length := file.get_32()
	if count < 1 or count > LIMIT or length < count * 10 or length > max_size:
		return []
	var data := file.get_buffer(file.get_length() - 12).decompress(length, FileAccess.COMPRESSION_DEFLATE)
	if data.size() != length:
		return []
	var reader := preload("res://scenes/dev/evergreen/evergreen_tile.gd").new()
	if extended:
		reader.prepare(65536)
	var rooms: Array[Region] = []
	var cursor := 0
	for i in count:
		var kind := Profile.HOUSE
		if profiled:
			if cursor >= length or data[cursor] < Profile.GABLE or data[cursor] > Profile.FREESTANDING:
				return []
			kind = data[cursor] as Profile
			cursor += 1
		if cursor + 9 > length:
			return []
		var x := data.decode_s16(cursor)
		var z := data.decode_s16(cursor + 2)
		var w := int(data[cursor + 4])
		var d := int(data[cursor + 5])
		var base := int(data[cursor + 6])
		var lid := int(data[cursor + 7])
		var top := int(data[cursor + 8])
		cursor += 9
		if w < 3 or d < 3 or w > width or d > depth or cursor + w * d > length or lid < base + 2 or top <= lid:
			return []
		var room = get_script().new()
		room.profile = kind
		if (kind in [Profile.GABLE, Profile.FREIGHT] and (w < 8 or d < 9 or top <= base + 6)):
			return []
		var mask: PackedByteArray
		if sections:
			if cursor + 2 * w * d > length:
				return []
			room._section_data = data.slice(cursor, cursor + 2 * w * d)
			mask.resize(w * d)
			for j in mask.size():
				mask[j] = data[cursor + j * 2]
				var tag := int(data[cursor + j * 2 + 1])
				if tag > 4 or (tag > 0 and mask[j] < 128):
					return []
			cursor += 2 * w * d
		else:
			mask = data.slice(cursor, cursor + w * d)
			cursor += w * d
		var indoor := false
		for b in mask:
			var code := int(b) & 63
			if (not extended and (b & 64) != 0) or code > top - base or (b >= 128 and code < 2):
				return []
			indoor = indoor or b >= 128
		if indoor == (kind >= Profile.CANOPY):
			return []
		room.interior = AABB(Vector3(x, base, z), Vector3(w, lid - base, d))
		room.cover = AABB(Vector3(x, lid, z), Vector3(w, top - lid, d))
		room.reveal_whole_section = true
		room.exterior_wall_width = 1.
		room.exterior_sightline = 0.
		room._mask = mask
		if extended:
			if cursor + 4 > length:
				return []
			var n := data.decode_u32(cursor)
			cursor += 4
			if n < 4 or n > 65536 or n % 4 != 0 or cursor + n * 24 > length:
				return []
			var batch := reader._batch(data, cursor, n)
			cursor += n * 24
			room.cap_mesh = ArrayMesh.new()
			room.cap_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, batch)
		rooms.append(room)
	if cursor != length:
		return []
	return rooms


func load_district(path: String, materials: Array, authored: Array[Region], extended_path := "") -> Array[Region]:
	var rooms := _parse(path, false)
	var district_size := rooms.size()
	if not extended_path.is_empty():
		rooms.append_array(_parse(extended_path, true))
	if rooms.is_empty():
		return authored
	var short_height := STRIDE * ceili(float(district_size) / ACROSS)
	var tall_height := 2 * STRIDE * ceili(float(rooms.size() - district_size) / ACROSS)
	var atlas := Image.create(STRIDE * ACROSS, short_height + tall_height, false, Image.FORMAT_R8)
	for i in rooms.size():
		var room = rooms[i]
		var size := Vector2i(room.cover.size.x, room.cover.size.z)
		var tall := i >= district_size
		var index := i - district_size if tall else i
		@warning_ignore("integer_division")
		var offset := Vector2i(index % ACROSS, index / ACROSS) * STRIDE
		if tall:
			offset.y = short_height + 2 * offset.y
		room._offset = offset
		var image := Image.create_from_data(size.x, size.y, false, Image.FORMAT_R8, room._mask)
		atlas.blit_rect(image, Rect2i(Vector2i.ZERO, size), offset)
	var texture := ImageTexture.create_from_image(atlas)
	for material in materials:
		material.set_shader_parameter("roof_columns", texture)
	# Prefer exact masks over the provisional box for the same building.
	for original in authored:
		var replaced := false
		for room in rooms:
			if room.interior.encloses(original.interior):
				replaced = true
				break
		if not replaced:
			rooms.append(original)
	return rooms


# Secondary draw data shares the surveyed contact masks and atlas layout.
# Reject the whole override if it was baked for different storeys.
func load_sections(path: String, regions: Array[Region], original: Texture2D, meshes: Dictionary) -> Texture2D:
	if not original:
		return null
	var revised := _parse(path, true, true)
	var floors: Array[Region] = []
	for region in regions:
		if region.get_script() == get_script():
			floors.append(region)
	if revised.is_empty() or revised.size() != floors.size():
		return null
	var atlas := Image.create(original.get_width(), original.get_height(), false, Image.FORMAT_RG8)
	var verified := {}
	for i in floors.size():
		var source = floors[i]
		var replacement = revised[i]
		if source.cover != replacement.cover or source.interior != replacement.interior:
			return null
		var mask: PackedByteArray = replacement._mask
		for j in mask.size():
			if (mask[j] & 192) != (source._mask[j] & 192):
				return null
		var size := Vector2i(source.cover.size.x, source.cover.size.z)
		var image := Image.create_from_data(size.x, size.y, false, Image.FORMAT_RG8, replacement._section_data)
		atlas.blit_rect(image, Rect2i(Vector2i.ZERO, size), source._offset)
		verified[source] = replacement.cap_mesh
	meshes.assign(verified)
	return ImageTexture.create_from_image(atlas)


# Large floor plans live below the housing atlas. Keep the original rooms
# for comparison, and never add a second contact for the same building.
func load_halls(path: String, district: Array[Region], existing: Texture2D,
		expanded: Array[Region], halls: Array[Region], profiled := false) -> Texture2D:
	if not existing:
		return existing
	var extra := _parse(path, true, true, true, profiled)
	if extra.is_empty():
		return existing
	var combined := district.duplicate()
	var height := existing.get_height()
	# Pack narrow halls side-by-side. Keep previous rows unchanged so
	# the original and enriched atlases can share every previous offset.
	var left := 0
	var row_height := 0
	for hall in extra:
		var rect := hall.interior
		if left + rect.size.x > existing.get_width():
			height += row_height
			row_height = 0
			left = 0
		if rect.size.x > existing.get_width() or rect.size.z + height > 2048:
			return existing
		for i in range(combined.size()-1, -1, -1):
			var other := combined[i] as Region
			if hall.profile >= Profile.CANOPY or not other.interior.intersects(rect):
				continue
			if other.get_script() == get_script() or not rect.encloses(other.interior):
				return existing
			combined.remove_at(i)
		hall._offset = Vector2i(left, height)
		left += int(rect.size.x)
		row_height = maxi(row_height, int(rect.size.z))
		if hall.profile < Profile.CANOPY:
			combined.append(hall)
	height += row_height
	# A second address by map coordinate protects registered shells from
	# local aperture effects even before a sight-line fade is active.
	# Fold wide plans into vertical strips of the same atlas, once on load.
	var bounds := Rect2i()
	for hall in extra:
		var area := Rect2i(int(hall.cover.position.x), int(hall.cover.position.z),
				int(hall.cover.size.x), int(hall.cover.size.z))
		bounds = bounds.merge(area) if bounds.has_area() else area
	var stride := existing.get_width()
	var strips := ceili(float(bounds.size.x) / stride)
	var row := height
	height += strips * bounds.size.y
	if height > 2048:
		return existing
	var field := Vector4(bounds.position.x, bounds.position.y, bounds.size.x, bounds.size.y)
	if profiled:
		port_field = field
		field_rows.y = row
	else:
		hall_field = field
		field_rows.x = row
	var levels := Image.create(bounds.size.x, bounds.size.y, false, Image.FORMAT_RG8)
	var atlas := Image.create(existing.get_width(), height, false, Image.FORMAT_RG8)
	var source := existing.get_image()
	if source.get_format() != Image.FORMAT_RG8:
		source.convert(Image.FORMAT_RG8)
	atlas.blit_rect(source, Rect2i(Vector2i.ZERO, source.get_size()), Vector2i.ZERO)
	for hall in extra:
		var size := Vector2i(hall.cover.size.x, hall.cover.size.z)
		var image := Image.create_from_data(size.x, size.y, false, Image.FORMAT_RG8, hall._section_data)
		atlas.blit_rect(image, Rect2i(Vector2i.ZERO, size), hall._offset)
		var pos := Vector2i(hall.cover.position.x, hall.cover.position.z) - bounds.position
		var base := int(hall.interior.position.y)
		var top := hall.cover.end.y / 255.
		if hall.profile == Profile.FREESTANDING:
			levels.fill_rect(Rect2i(pos, size), Color(base / 255., top, 0.))
			continue
		for z in size.y:
			for x in size.x:
				var code := int(hall._mask[z * size.x + x]) & 63
				if not code:
					continue
				var at := pos + Vector2i(x,z)
				var old := levels.get_pixelv(at)
				var low := (base + code - 1) / 255.
				# A staffed booth and the gate roof share columns.
				if old.g > 0.:
					low = minf(low, old.r)
				levels.set_pixelv(at, Color(low, maxf(top, old.g), 0.))
	for strip in strips:
		var x := strip * stride
		var src := Rect2i(x, 0, mini(stride, bounds.size.x - x), bounds.size.y)
		atlas.blit_rect(levels, src, Vector2i(0, row + strip * bounds.size.y))
	expanded.assign(combined)
	halls.assign(extra)
	return ImageTexture.create_from_image(atlas)

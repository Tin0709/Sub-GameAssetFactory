## Read-only Minecraft world viewer. One world block equals one Godot unit.
extends Node3D

const FloorPlan := preload("res://scenes/dev/evergreen/evergreen_roof.gd")
const WorldGeometry := preload("res://scripts/world_map_geometry.gd")
const Trees := preload("res://scenes/dev/evergreen/evergreen_trees.gd")
const Canopy := preload("res://scenes/dev/evergreen/evergreen_cue.gd")
const Grass := preload("res://scenes/dev/evergreen/evergreen_grass.gd")
const SourceTerrain := preload("res://scripts/world_map_source_terrain.gd")
const TileReader := preload("res://scenes/dev/evergreen/evergreen_tile.gd")
const BlockShader := preload("res://scenes/dev/evergreen/evergreen.gdshader")
const ARCHIVE := "Desktop/Dev/Maps concept/Minecraft maps/Main Map/Harbour/Evergreen/GodotLab"
const MAP_MIN := Vector2(-384, -448)
const MAP_SIZE := Vector2(2848, 2743)
const TILE_SIZE := 32
const LOAD_RADIUS := 178.0
const KEEP_RADIUS := 212.0
const SHORTCUTS := "1234567890IPVNBJUXTCZ"
const SKY := Color(0.76, 0.855, 0.925)
# MC camera position (including eye height), yaw and pitch in degrees.
const STOPS := [
	["Tudor Manor", Vector3(2002, 50.62, 414), -152.82, 20.1],
	["Oakwood High", Vector3(1434, 34.6, 599), -187.84, 25.0],
	["Khu biệt thự", Vector3(1363, 61.62, 920), -83.58, 31.65],
	["Film Studio", Vector3(1015, 38.62, 20), 144.69, 24.35],
	["Pinebrook", Vector3(261, 25.6, 1129), -39.29, 12.52],
	["Harvest Valley", Vector3(1864, 93.6, 1004), 157.07, 41.0],
	["Oakwood Market", Vector3(1267, 50.6, 749), 178.41, 37.13],
	["Cảng hàng hóa", Vector3(1390, 81.6, 1842), 134.0, 26.2],
	["Chợ bến thuyền", Vector3(762, 34.62, 1556), 128.0, 21.0],
	["Dãy núi phía bắc", Vector3(755, 200, -242), 159.0, 29.5],
	["Nhà dân", Vector3(1573.5, 11.74, 19.5), 123.69, 10.37],
	["Bãi hoa Pinebrook", Vector3(255.5, 18, 1101.5), 144.46, 36.0],
	["Vườn tulip", Vector3(1526.5, 18, 1299.5), 144.46, 36.0],
	["Garage Oakwood", Vector3(1548.5, 13., 36.5), 180., 15.],
	["Nhà hai tầng", Vector3(1505.5, 12.7, 32.5), 180., 8.],
	["Cầu thang Tudor", Vector3(2049.5, 22.6, 339.5), 180., 8.],
	["Sân Tây Tudor", Vector3(2030.5, 22.6, 322.5), 90., 6.],
	["Rừng Pinebrook", Vector3(360.5, 31, 1209.5), 143.13, 36.87],
	["Kho hàng cảng", Vector3(1155.5, 20., 1598.5), 180., 25.],
	["Cổng cảng", Vector3(1435.5, 18., 1533.5), 180., 25.],
	["Sân sau Oakwood", Vector3(1499.5, 17., 6.5), 143.13, 36.87],
]

# Walkable surfaces, distinct from the aerial tour's camera positions.
const LANDINGS := [
	Vector3(2015, 19, 394), Vector3(1434, 10, 599), Vector3(1363, 10, 920),
	Vector3(1015, 10, 20), Vector3(261, 12, 1129), Vector3(1864, 11, 1004),
	Vector3(1267, 10, 732), Vector3(1360, 10, 1736), Vector3(773, 10, 1541),
	Vector3(755, 68, -242), Vector3(1573, 10, 19),
	Vector3(250, 11, 1094), Vector3(1521, 11, 1292), Vector3(1548, 10, 30), Vector3(1505, 11, 32), Vector3(2049, 21, 339), Vector3(2030, 21, 322), Vector3(348, 15, 1193),
	Vector3(1155, 10, 1588), Vector3(1435, 10, 1522), Vector3(1499, 10, 6),
]
var playing := true
var reveal := 0.0
var _suspended := false
var _restore_layers: Array[CanvasLayer] = []
@onready var host := get_parent()
@onready var _mobs := get_node("../Zombies")

class LoadJob:
	var tags := PackedInt64Array()
	var task_id := -1
	var batches: Array
	var groups: Array
	var forest: Trees.Sector
	var canopy: PackedFloat32Array
	var fixtures: Array[Vector4] = []
	var meadow := PackedFloat32Array()
	func decode(reader: RefCounted, path: String, key: Vector2i, layout: RefCounted, leaves: Dictionary, trees: Trees) -> void:
		var roots := PackedByteArray()
		batches = reader.read_tile(path, fixtures, roots, tags)
		if not batches.is_empty():
			canopy = Canopy.heights(batches[0], leaves)
			if not tags.is_empty():
				forest = trees.decode(key, tags[0], batches[0], reader)
		if layout and not batches.is_empty():
			groups = layout.extract(batches[0], key)
			if not roots.is_empty():
				meadow = layout.undergrowth(roots, key)

var doors := preload("res://scenes/dev/evergreen/evergreen_doors.gd").new()
var _root: String
var _section_meshes: Dictionary[Resource, ArrayMesh] = {}
var _drawn_caps: Array[MeshInstance3D] = []
var _section_columns: Texture2D
var _original_columns: Texture2D
var _district: Array[FloorPlan.Region] = []
var _expanded: Array[FloorPlan.Region] = []
var facade := preload("res://scenes/dev/evergreen/evergreen_sight.gd").new()
var _port: Array[FloorPlan.Region] = []
var _halls: Array[FloorPlan.Region] = []
var tidy_rooms := true:
	set(value):
		tidy_rooms = value
		_bind_sections()
var _caps: Dictionary[Resource, MeshInstance3D] = {}
var _lamps := preload("res://scenes/dev/evergreen/evergreen_lights.gd").new()
var _openings := WorldGeometry.new()
var trees := Trees.new()
var _cue := Canopy.new()
var _grass := Grass.new()
var _reader := TileReader.new()
var _camera := Camera3D.new()
var _materials: Array[ShaderMaterial] = []
var _ground: Image
var _landscape := preload("res://scenes/dev/evergreen/evergreen_ground.gd").new()
var indoor_focus := true:
	set(value):
		indoor_focus = value
		for mat in _materials:
			mat.set_shader_parameter("indoor_focus", value)
var _wall_enabled := true
var room_light := true
var _entry_focus := 0.
var _ground_enabled := true
var _ground_ready := false
var _live := {}
var _jobs := {}
var _pending: Array[Vector2i] = []
var _wanted := {}
var _failed := {}
var _last_cell := Vector2i(-10000, -10000)
var _place := ""
var _speed := 19.0
var _dragging := false
var _mouse_origin := Vector2.ZERO
var _hud := CanvasLayer.new()
var _badges := Control.new()
var _info := Label.new()
var _title := Label.new()
var _map_panel := PanelContainer.new()
var _overview := TextureRect.new()
var _map_status := Label.new()
var _elapsed := 0.0


func _ready() -> void:
	_root = OS.get_environment("EVERGREEN_LAB_DIR")
	if _root.is_empty():
		_root = OS.get_environment("USERPROFILE").path_join(ARCHIVE)
	_root = _root.replace("\\", "/")
	_setup_view()
	# Use WorldMap's floor handoff, doorway hysteresis and roof bindings with
	# the streamed atlas. No second copy of the terrain is built.
	_openings.roof_regions = host.roof_reveal_regions
	add_child(_openings)
	add_child(_lamps)
	_lamps.setup(host)
	add_child(_hud)
	if not _open_archive():
		var message := "Không mở được dữ liệu Evergreen. Kiểm tra thư mục\n" + _root
		push_error(message)
		var label := _label(message, 18, Color("#142529"))
		_hud.add_child(label)
		label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		set_process(false)
		set_process_unhandled_input(false)
		return
	trees.setup(_root.path_join("trees.evf"), _materials, _cue.marker)
	doors.load_index(_root.path_join("doors.evd"))
	_setup_hud()
	_hud.layer = 20
	_badges.hide()


func _open_archive() -> bool:
	var path := _root.path_join("manifest.json")
	if not FileAccess.file_exists(path):
		return false
	var info = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not info is Dictionary or info.get("version") != 1 or info.get("tiles") != 7654:
		return false
	var largest := int(info.get("largest", 0))
	if largest <= 0 or largest > TileReader.MAX_VERTICES or largest % 4 != 0:
		return false
	var atlas := Image.load_from_file(_root.path_join("atlas.png"))
	_ground = Image.load_from_file(_root.path_join("height.png"))
	var plan := Image.load_from_file(_root.path_join("map.png"))
	if not atlas or not _ground or not plan or _ground.get_size() != Vector2i(MAP_SIZE):
		return false
	_overview.texture = ImageTexture.create_from_image(plan)
	atlas.generate_mipmaps()
	var texture := ImageTexture.create_from_image(atlas)
	var tiles := _load_ground()
	var foliage := _foliage_lookup(atlas.get_size())
	add_child(_cue)
	_cue.setup(BlockShader, texture, foliage)
	var translucent := Shader.new()
	translucent.code = "#define TRANSPARENT_BATCH\n" + BlockShader.code
	var lit := Shader.new()
	lit.code = "#define LAMP_FIELD\n" + BlockShader.code
	for shader: Shader in [BlockShader, translucent, lit]:
		var mat := ShaderMaterial.new()
		mat.shader = shader
		mat.set_shader_parameter("atlas", texture)
		mat.set_shader_parameter("indoor_focus", indoor_focus)
		mat.set_shader_parameter("foliage_types", foliage)
		mat.set_shader_parameter("horizon", SKY)
		_materials.append(mat)
		_openings.register_roof_leaves(mat)
	# The navigation raster stores the highest occupied block, biased by
	# 16. Share one linear R8 texture between lit and unlit sectors.
	if _ground.get_format() in [Image.FORMAT_L8, Image.FORMAT_R8]:
		var sky_map := ImageTexture.create_from_image(_ground)
		for i in [0, 2]:
			_materials[i].set_shader_parameter("sky_heights", sky_map)
			_materials[i].set_shader_parameter("sky_bounds", Vector4(
					MAP_MIN.x, MAP_MIN.y, 1. / MAP_SIZE.x, 1. / MAP_SIZE.y))
	add_child(_grass)
	if is_instance_valid(host._lab_grass):
		var toggle: CheckButton = host.get_node("HUD/MD2GrassToggle")
		if _grass.setup(host._lab_grass.bundle, host.player, _root.path_join("uv.txt"), atlas.get_size()):
			toggle.toggled.connect(_switch_grass)
			_switch_grass(toggle.button_pressed)
		else:
			push_warning("Evergreen: dùng cỏ Minecraft vì thiếu dữ liệu cỏ Forest hoặc UV.")
	var plans := FloorPlan.new()
	_openings.roof_regions = plans.load_district(_root.path_join("roofs.evr"), _materials,
			host.roof_reveal_regions, _root.path_join("estate.evr"))
	_district = _openings.roof_regions
	doors.rooms = _district
	_original_columns = _materials[0].get_shader_parameter("roof_columns")
	_section_columns = plans.load_sections(_root.path_join("sections.evr"),
			_openings.roof_regions, _original_columns, _section_meshes)
	_section_columns = plans.load_halls(_root.path_join("halls.evr"), _district,
			_section_columns if _section_columns else _original_columns, _expanded, _halls)
	var base := _expanded if not _halls.is_empty() else _district
	_section_columns = plans.load_halls(_root.path_join("docks.evr"), base,
			_section_columns, _expanded, _port, true)
	for mat in _materials:
		mat.set_shader_parameter("hall_field", plans.hall_field)
		mat.set_shader_parameter("port_field", plans.port_field)
		mat.set_shader_parameter("field_rows", plans.field_rows)
	_bind_sections()
	facade.setup(self, _halls, _port, host.hall_obstruction, _materials, _root.path_join("uv.txt"))
	for room in _district:
		if room is FloorPlan and room.cap_mesh:
			_cap_for(room, room.cap_mesh)
	_setup_trails(tiles)
	_reader.prepare(largest + 4096)
	if _grass.planting:
		_reader.load_meadow(_root.path_join("undergrowth.evp"))
	return true


var _trails_ready := false
var _trails_enabled := true


func _load_ground() -> Texture2DArray:
	var profile = host.climate
	if not profile:
		return null
	var tiles := SourceTerrain.load_tiles(SourceTerrain.NO_ALTERNATE_TILES,
			profile.source_ground_atlas_tiles, profile.source_path_atlas_mix, _landscape.append_tiles)
	_ground_ready = tiles != null and not _landscape.layers.is_empty() \
			and _reader.load_shelter(_root.path_join("ground.exg"))
	return tiles


func _setup_trails(tiles: Texture2DArray) -> void:
	if not tiles:
		return
	for i in [0, 2]:
		_materials[i].set_shader_parameter("trail_tiles", tiles)
		_materials[i].set_shader_parameter("furrow_layer", _landscape.layers.get("farmland", -2))
		_materials[i].set_shader_parameter("forest_ground", _ground_ready and _ground_enabled)
		_materials[i].set_shader_parameter("trail_filter", host.climate.source_path_edge_filter)
	if host.climate.trail_strength > 0. and tiles.get_meta(&"alternate_path", false):
		_trails_ready = _reader.load_trails(_root.path_join("trails.evt"))


# EVG1 atlas entries have four pixels of padding. A quarter-size RG
# lookup classifies faces at the UV corners without editing the map.
func _foliage_lookup(size: Vector2i) -> ImageTexture:
	var path := _root.path_join("uv.txt")
	var image := Image.create(1, 1, false, Image.FORMAT_R8)
	if not FileAccess.file_exists(path):
		return ImageTexture.create_from_image(image)
	var file := FileAccess.open(path, FileAccess.READ)
	if not file or file.get_line().to_int() != size.x:
		return ImageTexture.create_from_image(image)
	image = Image.create(size.x >> 2, size.y >> 2, false, Image.FORMAT_RG8)
	while file.get_position() < file.get_length():
		var fields := file.get_line().split(" ", false)
		if fields.size() != 5:
			continue
		var sprite := fields[4].get_file()
		var leaf := sprite.ends_with("_leaves")
		var bark := not sprite.begins_with("stripped_") and (sprite.ends_with("_log") or sprite.ends_with("_log_top"))
		# Reserve the bottom quarter of the same R8 channel for natural
		# terrain. Keep all wood and canopy tests above .25 unchanged.
		var kind := 1.0 if leaf else (.5 if bark else 0.)
		if fields[4].begins_with("minecraft:block/"):
			if sprite in ["grass_block_side", "grass_block_side_overlay", "dirt", "dirt_path_side",
					"podzol_side", "coarse_dirt", "rooted_dirt", "gravel", "sand", "mud"]:
				kind = .0625
				if sprite == "gravel":
					kind = .08
			elif sprite in ["stone", "andesite", "diorite", "granite", "tuff", "bricks",
					"cobblestone", "smooth_stone", "sandstone", "quartz_block_side"] or (
					sprite.ends_with("_bricks") or sprite.ends_with("_planks")
					or sprite.ends_with("_concrete") or sprite.ends_with("_tiles")
					or sprite.begins_with("stripped_") and sprite.ends_with("_log")):
				kind = .016
			elif sprite.begins_with("wheat_stage"):
				kind = .125
		var lo := Vector2i(fields[0].to_int(), fields[1].to_int())
		var hi := lo + Vector2i(fields[2].to_int(), fields[3].to_int())
		var ground := 0
		if _ground_ready and fields[4].begins_with("minecraft:block/"):
			ground = _landscape.code(sprite, lo, hi - lo)
		if kind == 0. and ground == 0:
			continue
		if leaf:
			for corner in [lo, hi, Vector2i(lo.x, hi.y), Vector2i(hi.x, lo.y)]:
				_cue.corners[Vector2(corner) / Vector2(size)] = true
		# Include both endpoints as UVs can land on either edge.
		var first := Vector2i(lo.x >> 2, lo.y >> 2)
		var last := Vector2i(hi.x >> 2, hi.y >> 2)
		image.fill_rect(Rect2i(first, last - first + Vector2i.ONE), Color(kind, float(ground) / 255., 0))
		if kind == .125:
			# EVG1 crops have UV top at the ear, UV bottom at the root.
			image.fill_rect(Rect2i(first.x, last.y, last.x - first.x + 1, 1), Color(.1875, 0, 0))
	return ImageTexture.create_from_image(image)


func set_landscape(ground: bool, meadow: bool, trails: bool) -> void:
	_trails_enabled = trails
	if _ground_enabled != ground:
		_ground_enabled = ground
		if _ground_ready:
			for i in [0, 2]:
				_materials[i].set_shader_parameter("forest_ground", ground)
	if _grass.meadow_enabled != meadow:
		_grass.meadow_enabled = meadow
		if _grass.planting:
			_switch_grass(_grass.visible)


func _switch_grass(enabled: bool) -> void:
	_grass.visible = enabled
	_materials[0].set_shader_parameter("forest_grass", enabled)
	_materials[2].set_shader_parameter("forest_grass", enabled)
	for chunk: MeshInstance3D in _live.values():
		for child in chunk.get_children():
			if child is MultiMeshInstance3D:
				child.visible = enabled and (child.name != &"Meadow" or _grass.meadow_enabled)


func _setup_view() -> void:
	_camera.fov = 60
	_camera.near = 0.08
	_camera.far = 520
	add_child(_camera)

func _focus() -> Vector3:
	return host.player.global_position if playing else _camera.position


func _sync_mode() -> void:
	var suspended := not playing or _map_panel.visible
	_badges.visible = not playing and not _map_panel.visible
	if suspended == _suspended:
		return
	_suspended = suspended
	if suspended:
		host.player.release_inputs()
		for layer in [host.get_node("HUD"), host.get_node("CombatHUD")]:
			if layer.visible:
				_restore_layers.append(layer)
				layer.hide()
	else:
		for layer in _restore_layers:
			layer.show()
		_restore_layers.clear()
	get_tree().paused = suspended


func _switch_camera() -> void:
	_release_mouse()
	playing = not playing
	if playing:
		host.camera.make_current()
	else:
		host.combat_view.clear(_materials)
		_camera.global_transform = host.camera.global_transform
		_camera.make_current()
		_place = "Bay tự do"
	_hud.show()
	_sync_mode()
	_after_jump()


func visit(index: int) -> void:
	if playing:
		if host.travel(LANDINGS[index]):
			_place = STOPS[index][0]
			_after_jump()
		return
	var stop: Array = STOPS[index]
	_camera.position = stop[1]
	_camera.rotation_degrees = Vector3(-stop[3], 180.0 - stop[2], 0)
	_place = stop[0]
	_after_jump()


func _after_jump() -> void:
	_release_mouse()
	_map_panel.hide()
	_last_cell = Vector2i(-10000, -10000)
	_schedule()
	_refresh()


func _distance_sq(key: Vector2i) -> float:
	var p := Vector2(_focus().x, _focus().z)
	var outside := (p - (Vector2(key) + Vector2(0.5, 0.5)) * TILE_SIZE).abs() - Vector2(16, 16)
	return outside.max(Vector2.ZERO).length_squared()


func _schedule() -> void:
	var focus := Vector2(_focus().x, _focus().z)
	var cell := Vector2i((focus / 8.0).floor())
	if cell == _last_cell:
		return
	_last_cell = cell
	var center := Vector2i((focus / TILE_SIZE).floor())
	_wanted.clear()
	_pending.clear()
	for key: Vector2i in _live.keys():
		if _distance_sq(key) > (90.0 * 90.0 if playing else KEEP_RADIUS * KEEP_RADIUS):
			trees.retire(key)
			doors.retire(key)
			_live[key].queue_free()
			_lamps.retire(key)
			_live.erase(key)
	for z in range(maxi(-14, center.y - 6), mini(72, center.y + 7)):
		for x in range(maxi(-12, center.x - 6), mini(77, center.x + 7)):
			var key := Vector2i(x, z)
			if _distance_sq(key) > (55.0 * 55.0 if playing else LOAD_RADIUS * LOAD_RADIUS):
				continue
			_wanted[key] = true
			if not _live.has(key) and not _jobs.has(key) and not _failed.has(key):
				_pending.append(key)
	_pending.sort_custom(func(a: Vector2i, b: Vector2i): return _distance_sq(a) > _distance_sq(b))


func _stream() -> void:
	var limit := Time.get_ticks_usec() + 5400
	for key: Vector2i in _jobs.keys():
		var job: LoadJob = _jobs[key]
		if not WorkerThreadPool.is_task_completed(job.task_id):
			continue
		WorkerThreadPool.wait_for_task_completion(job.task_id)
		_jobs.erase(key)
		if not _wanted.has(key):
			continue
		if job.batches.is_empty():
			_failed[key] = true
			push_error("Evergreen tile missing or damaged %s" % key)
		else:
			_attach(key, job.batches, job.groups, job.canopy, job.meadow, job.tags[0] if not job.tags.is_empty() else -1)
			trees.register(key, job.forest)
			_lamps.register(key, job.fixtures)
		if Time.get_ticks_usec() >= limit:
			break
	while _jobs.size() < 8 and not _pending.is_empty():
		var key: Vector2i = _pending.pop_back()
		var job := LoadJob.new()
		var path := _root.path_join("tiles/%d_%d.evg" % [key.x, key.y])
		job.task_id = WorkerThreadPool.add_task(job.decode.bind(_reader, path, key, _grass.planting, _cue.corners, trees))
		_jobs[key] = job


func _attach(key: Vector2i, batches: Array, groups: Array, canopy: PackedFloat32Array, meadow: PackedFloat32Array, tag: int = -1) -> void:
	var mesh := ArrayMesh.new()
	for i in range(batches.size()):
		if batches[i].is_empty():
			continue
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, batches[i])
		var material_index := 2 if batches[i][Mesh.ARRAY_CUSTOM1] != null else i
		mesh.surface_set_material(mesh.get_surface_count() - 1, _materials[material_index])
	var chunk := MeshInstance3D.new()
	chunk.name = "Sector_%d_%d" % [key.x, key.y]
	chunk.position = Vector3(key.x * TILE_SIZE, 0, key.y * TILE_SIZE)
	chunk.mesh = mesh
	chunk.set_meta(&"canopy", canopy)
	add_child(chunk)
	_grass.attach(chunk, groups, meadow)
	doors.attach(key, chunk, batches[0], tag)
	_live[key] = chunk


func is_stream_ready() -> bool:
	return _pending.is_empty() and _jobs.is_empty() and _failed.is_empty() and not _live.is_empty()


func _exit_tree() -> void:
	if _suspended:
		get_tree().paused = false
	_release_mouse()
	for job: LoadJob in _jobs.values():
		WorkerThreadPool.wait_for_task_completion(job.task_id)
	_jobs.clear()



var _lamp_energy := Vector2.ZERO
var _outfit := preload("res://scripts/biome_survivor_light.gd").new()

func _physics_process(delta: float) -> void:
	_lamps.follow(host, visible and playing, _lamp_energy, delta)
	var door := playing and visible and doors._nearby != null and indoor_focus
	_entry_focus = move_toward(_entry_focus, 1. if door else 0., delta * 5.)


# During a storey change the two floors share one fade. The sky,
# contact shadows and foliage must not flash back to outdoor settings.
func indoor_weight() -> float:
	return minf(1., _openings._roof_weight + _openings._outgoing_weight)


func _bind_sections() -> void:
	if not _original_columns:
		return
	var use_sections := tidy_rooms and _section_columns != null and _section_columns != _original_columns
	if not _expanded.is_empty():
		var rooms := _expanded if use_sections else _district
		if not is_same(rooms, _openings.roof_regions):
			_openings.roof_regions = rooms
			doors.rooms = rooms
			# An outgoing large slot would now address beyond the old atlas.
			if (_openings._roof in _halls or _openings._outgoing_roof in _halls or
					_openings._roof in _port or _openings._outgoing_roof in _port):
				_openings.update_cutaway(Vector3.ZERO, Vector3.ZERO, false, 1., 0.)
	for material in _materials:
		material.set_shader_parameter("tidy_sections", use_sections)
		material.set_shader_parameter("roof_columns", _section_columns if use_sections else _original_columns)


func _cap_for(room: Resource, mesh: ArrayMesh) -> MeshInstance3D:
	var patch := _caps.get(room) as MeshInstance3D
	if not patch:
		patch = MeshInstance3D.new()
		patch.material_override = _materials[0]
		patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		patch.hide()
		add_child(patch)
		_caps[room] = patch
	if patch.mesh != mesh:
		patch.mesh = mesh
	return patch


func _draw_sections() -> bool:
	var vines := false
	var current: Array[MeshInstance3D] = []
	if playing:
		for slot in _openings._sections.size():
			var room = _openings._sections[slot]
			if not room is FloorPlan:
				continue
			var mesh: ArrayMesh = _section_meshes.get(room, room.cap_mesh) if tidy_rooms else room.cap_mesh
			if not mesh:
				continue
			var cap := _cap_for(room, mesh)
			vines = vines or room.cap_mesh != null
			cap.visible = true
			current.append(cap)
			var amount: float = _openings._coverage[slot]
			amount = lerpf(amount, smoothstep(.18, .56, amount), smoothstep(.7, 1., indoor_weight()))
			cap.set_instance_shader_parameter("cut_coverage", amount)
	for cap in _drawn_caps:
		if cap not in current:
			cap.hide()
	_drawn_caps = current
	return vines


func _process(delta: float) -> void:
	trees.update(host.player.global_position, host.camera, visible and playing, delta, host.player.velocity)
	if not visible:
		facade.update(host.player.global_position, host.camera, false, delta, Vector3.ZERO)
		_mobs.screen_interiors(facade, host.player.global_position)
		if _cue.weight > 0.:
			_cue.update_view(host, _live, false)
		return
	_openings.update_cutaway(host.player.global_position, host.camera.global_position, playing,
			1.0, delta, not host.player.is_on_floor(), host.camera.global_basis.z)
	facade.update(host.player.global_position, host.camera, visible and playing and tidy_rooms, delta, host.player.velocity)
	_mobs.screen_interiors(facade, host.player.global_position)
	var vines := _draw_sections()
	for m in _materials:
		m.set_shader_parameter("cut_vines", vines)
		m.set_shader_parameter("entry_sight", doors.sight if playing and indoor_focus else Vector4.ZERO)
	var outdoors := indoor_weight() < .999
	var enabled := _cue.update_view(host, _live, playing and outdoors)
	_materials[0].set_shader_parameter("canopy_cue", enabled)
	_materials[2].set_shader_parameter("canopy_cue", enabled)
	var hour: float = host.showcase.hour
	var daylight := smoothstep(5., 8., hour) * (1. - smoothstep(16.5, 19.5, hour))
	var clouds: float = host.showcase.weather_weight()
	if _grass.visible and _grass.planting:
		_grass.sync_flowers(host.showcase)
	_lamp_energy = Vector2(1. + .4 * daylight, 1. - daylight * (1. - .18 * clouds))
	_materials[2].set_shader_parameter("lamp_energy", _lamp_energy)
	var cloud_sky := Vector3(.41, .56, .61)
	var clear_sky := Vector3(.32, .41, .39)
	var leaf_sky := clear_sky.lerp(cloud_sky, clouds) * daylight
	if _trails_ready:
		var trail: float = host.climate.trail_strength if _trails_enabled and _grass.visible and host.climate else 0.
		for i in [0, 2]:
			_materials[i].set_shader_parameter("trail_strength", trail)
	# Retain cool diffuse light after the canopy daylight curve reaches zero.
	var field_sky := leaf_sky + Vector3(.042, .050, .078) * (1. - daylight)
	var sun: DirectionalLight3D = host.get_node("Sun")
	var axis := sun.global_basis.z
	if playing and host.climate:
		var face_light := Vector3(.18, .20, .23).lerp(Vector3(.16, .19, .22), clouds)
		var exterior := 1. - indoor_weight()
		var lamp: OmniLight3D = host.showcase._player_light
		var pool := Vector3.ZERO
		if lamp and lamp.visible:
			var tint := lamp.light_color.srgb_to_linear()
			pool = Vector3.ONE.lerp(Vector3(tint.r, tint.g, tint.b), .72)
			pool *= .15 * clampf(lamp.light_energy, 0., 1.) * lerpf(.25, 1., exterior)
		var gain: float = host.climate.actor_shade_return
		_outfit.apply(axis, face_light * (gain * daylight * exterior), pool * gain, host.player.global_position.y)
	var earth := Vector4(axis.x, axis.y, axis.z, host.climate.earth_side_return if host.climate else 0.)
	var wall: float = host.climate.wall_sky_return if _wall_enabled and host.climate else 0.
	# Share the moving actor's sky response with the exposed room.
	var bounce := Vector3.ZERO
	if room_light and playing and host.climate and indoor_weight() > 0.:
		var env: Environment = host.get_node("WorldEnvironment").environment
		var ambient := env.ambient_light_color.srgb_to_linear() * env.ambient_light_energy
		bounce = host.climate.interior_actor_return(hour, Vector3(ambient.r, ambient.g, ambient.b), 1.)
		bounce *= host.climate.room_diffuse_return * Vector3(1., .89, .77)
	var wall_light := Vector3(.30, .325, .38).lerp(Vector3(.19, .21, .24), clouds)
	for i in [0, 2]:
		_materials[i].set_shader_parameter("entry_focus", _entry_focus)
		_materials[i].set_shader_parameter("room_sky", bounce)
		_materials[i].set_shader_parameter("wall_sky", wall_light * (wall * daylight))
	var grain: float = host.climate.grain_transmission if host.climate and _grass.visible and _grass.planting else 0.
	var breeze := _grass.crop_breeze() if grain > 0. else Vector3.ZERO
	for mat in _materials:
		mat.set_shader_parameter("earth_sun", earth)
		mat.set_shader_parameter("field_sky", Vector4(field_sky.x, field_sky.y, field_sky.z, daylight))
		mat.set_shader_parameter("grain_wind", Vector4(breeze.x, breeze.y, breeze.z, grain))
		mat.set_shader_parameter("crown_sky", leaf_sky)
		mat.set_shader_parameter("follow_player", playing)
		if playing:
			mat.set_shader_parameter("player_focus", _focus())
			mat.set_shader_parameter("reveal", reveal)
	if playing:
		_schedule()
	elif not _map_panel.visible and get_window().has_focus():
		var motion := Vector3(
			_axis(KEY_D, KEY_A), _axis(KEY_E, KEY_Q), _axis(KEY_S, KEY_W)
		)
		var speed := _speed * (3.0 if Input.is_key_pressed(KEY_SHIFT) else 1.0)
		var step := _camera.basis * Vector3(motion.x, 0, motion.z) + Vector3.UP * motion.y
		if motion != Vector3.ZERO:
			_camera.position += step.normalized() * speed * minf(delta, 0.08)
			_camera.position = _camera.position.clamp(Vector3(-383.9, -15, -447.9), Vector3(2463.9, 360, 2294.9))
			_schedule()
			_place = "Bay tự do"
	_stream()
	_elapsed += delta
	if _elapsed >= 0.15:
		_elapsed = 0.0
		_refresh()


func _axis(positive: Key, negative: Key) -> float:
	return float(Input.is_physical_key_pressed(positive)) - float(Input.is_physical_key_pressed(negative))


func _release_mouse() -> void:
	if _dragging:
		_dragging = false
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		if is_inside_tree() and get_window().has_focus():
			get_viewport().warp_mouse(_mouse_origin)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_release_mouse()


func toggle_map() -> void:
	_release_mouse()
	_hud.show()
	_map_panel.visible = not _map_panel.visible
	_overview.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F7 and playing and not _map_panel.visible:
			host.toggle_arena()
			get_viewport().set_input_as_handled()
			return
		if not visible:
			return
		match event.keycode:
			KEY_F:
				if not playing or _map_panel.visible or event.shift_pressed or not doors._nearby:
					return
				doors.request()
			KEY_G:
				# Pass plain G through to the existing vegetation control.
				if not event.shift_pressed or not playing or _map_panel.visible or not _ground_ready:
					return
				set_landscape(not _ground_enabled, _grass.meadow_enabled, _trails_enabled)
			KEY_K:
				if not playing or _map_panel.visible or not _grass.planting:
					return
				if event.shift_pressed and _trails_ready:
					_trails_enabled = not _trails_enabled
					return
				set_landscape(_ground_enabled, not _grass.meadow_enabled, _trails_enabled)
			KEY_O:
				if not event.shift_pressed or not playing or _map_panel.visible:
					return
				host.combat_focus = not host.combat_focus
			KEY_Y:
				if not event.shift_pressed or not playing or _map_panel.visible:
					return
				host.skyline = not host.skyline
			KEY_L:
				if not event.shift_pressed or not playing or _map_panel.visible:
					return
				room_light = not room_light
			KEY_F2:
				if not event.shift_pressed or not playing or _map_panel.visible:
					return
				indoor_focus = not indoor_focus
			KEY_F3:
				if not event.shift_pressed or not playing or _map_panel.visible:
					return
				_wall_enabled = not _wall_enabled
			KEY_F6:
				if playing and not _map_panel.visible:
					if event.shift_pressed:
						host.toggle_night_balance()
					else:
						host.toggle_clouds()
			KEY_F9:
				if not event.shift_pressed or not playing or _map_panel.visible:
					return
				tidy_rooms = not tidy_rooms
			KEY_F8:
				if not event.shift_pressed or not playing or _map_panel.visible:
					return
				trees.enabled = not trees.enabled
			KEY_F4:
				_switch_camera()
			KEY_M:
				toggle_map()
			KEY_I, KEY_P, KEY_V, KEY_N, KEY_B, KEY_J, KEY_U, KEY_X, KEY_T, KEY_C, KEY_Z:
				if playing and not _map_panel.visible:
					return
				visit(SHORTCUTS.find(String.chr(event.keycode)))
			KEY_H:
				if playing:
					return
				_map_panel.hide()
				_hud.visible = not _hud.visible
			KEY_ESCAPE:
				if not _map_panel.visible:
					return
				_release_mouse()
				_map_panel.hide()
			_:
				if event.keycode >= KEY_0 and event.keycode <= KEY_9:
					visit((event.keycode - KEY_0 + 9) % 10)
				else:
					return
		get_viewport().set_input_as_handled()
	if playing or _map_panel.visible:
		return
	if event is InputEventMouseButton:
		match event.button_index:
			MOUSE_BUTTON_RIGHT:
				if event.pressed:
					_mouse_origin = event.position
					_dragging = true
					Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
				else:
					_release_mouse()
			MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_UP:
				if event.pressed:
					_speed = clampf(_speed * (1.25 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 0.8), 2, 96)
	if event is InputEventMouseMotion and _dragging:
		_camera.rotation.y -= event.relative.x * 0.003
		_camera.rotation.x = clampf(_camera.rotation.x - event.relative.y * 0.003, -1.56, 1.56)


func _label(text: String, font_size: int, color: Color) -> Label:
	var l := Label.new()
	_style_label(l, font_size, color)
	l.text = text
	return l


func _style_label(l: Label, font_size: int, color: Color) -> void:
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _style_box(box: PanelContainer, pad: int) -> void:
	var skin := StyleBoxFlat.new()
	skin.bg_color = Color("#0b1b20ee")
	skin.set_corner_radius_all(9)
	skin.content_margin_left = pad
	skin.content_margin_right = pad
	skin.content_margin_top = pad * 0.65
	skin.content_margin_bottom = pad * 0.65
	box.add_theme_stylebox_override("panel", skin)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _setup_hud() -> void:
	_hud.add_child(_badges)
	_badges.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_badges.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var panel := PanelContainer.new()
	_style_box(panel, 15)
	_badges.add_child(panel)
	panel.position = Vector2(18, 18)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(column)
	column.add_theme_constant_override("separation", 1)
	_style_label(_title, 17, Color("#abefca"))
	_style_label(_info, 13, Color("#edfaf8"))
	column.add_child(_title)
	column.add_child(_info)
	var controls := PanelContainer.new()
	_style_box(controls, 14)
	_badges.add_child(controls)
	controls.add_child(_label("F4   Nhân vật     ·     M   Bản đồ     ·     0–9, I, P, V, N, B, J, U, X, T, C, Z   Điểm đến     ·     WASD   Bay     ·     Q / E   Hạ / nâng     ·     Giữ chuột phải   Xoay     ·     Shift   Nhanh     ·     H   Ẩn", 14, Color("#e2eeeb")))
	controls.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	controls.position.y -= 16
	_hud.add_child(_map_panel)
	_style_box(_map_panel, 18)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	_map_panel.add_child(row)
	_overview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_overview.custom_minimum_size = Vector2(624, 601)
	_overview.gui_input.connect(_map_input)
	_overview.draw.connect(_draw_markers)
	_overview.mouse_default_cursor_shape = Control.CURSOR_CROSS
	row.add_child(_overview)
	var stops := VBoxContainer.new()
	stops.custom_minimum_size.x = 225
	stops.add_theme_constant_override("separation", 0)
	row.add_child(stops)
	stops.add_child(_label("EVERGREEN", 24, Color("#abefca")))
	stops.add_child(_label("Chọn điểm trên bản đồ hoặc\nđến một địa danh bên dưới.", 15, Color.WHITE))
	for i in range(STOPS.size()):
		var button := Button.new()
		button.focus_mode = Control.FOCUS_NONE
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.text = "  %s     %s" % [SHORTCUTS[i], STOPS[i][0]]
		button.add_theme_font_size_override("font_size", 14)
		# Keep the full destination list and escape hint visible at 720p.
		for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
			var style := button.get_theme_stylebox(state).duplicate() as StyleBox
			style.content_margin_top = 1.
			style.content_margin_bottom = 1.
			button.add_theme_stylebox_override(state, style)
		button.custom_minimum_size.y = 25
		button.pressed.connect(visit.bind(i))
		stops.add_child(button)
	_style_label(_map_status, 14, Color("#abefca"))
	stops.add_child(_map_status)
	stops.add_child(_label("M / Esc    Đóng bản đồ", 14, Color("#cbd6d9")))
	_map_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_map_panel.hide()
	_map_panel.visibility_changed.connect(_sync_mode)


# Separate stops that would overlap at this map scale. Hit testing
# uses the very same marker centres, including the offset markers.
const MARKER_OFFSETS := {"U": Vector2(-14, -20), "J": Vector2(14, -16), "P": Vector2(-16, -18), "Z": Vector2(-15, -14), "B": Vector2(-19, 13), "I": Vector2(14, -18), "N": Vector2(9, 16)}


func _marker(index: int) -> Vector2:
	var p: Vector3 = LANDINGS[index] if playing else STOPS[index][1]
	var pos := (Vector2(p.x, p.z) - MAP_MIN) / MAP_SIZE * _overview.size
	return pos + Vector2(MARKER_OFFSETS.get(SHORTCUTS[index], Vector2.ZERO))


func _draw_markers() -> void:
	for i in range(STOPS.size()):
		var pos := _marker(i)
		if SHORTCUTS[i] in MARKER_OFFSETS:
			_overview.draw_line(pos - Vector2(MARKER_OFFSETS[SHORTCUTS[i]]), pos, Color("#abefca"), 1.5)
		_overview.draw_circle(pos, 11, Color("#0f2228"), true, -1, true)
		_overview.draw_string(ThemeDB.fallback_font, pos + Vector2(-10, 5), SHORTCUTS[i], HORIZONTAL_ALIGNMENT_CENTER, 20, 14, Color.WHITE)
	var cam := Vector2(_focus().x, _focus().z)
	var here := (cam - MAP_MIN) / MAP_SIZE * _overview.size
	_overview.draw_arc(here, 14, 0, TAU, 40, Color("#fff068"), 3.0, true)


func _map_input(event: InputEvent) -> void:
	if not event is InputEventMouse:
		return
	var xz := ((event as InputEventMouse).position / _overview.size * MAP_SIZE).clamp(Vector2.ZERO, MAP_SIZE - Vector2.ONE)
	var height := roundi(_ground.get_pixelv(Vector2i(xz)).r * 255.0) - 16
	xz += MAP_MIN
	_map_status.text = "X %d    Y %d    Z %d" % [xz.x, height, xz.y]
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		for i in range(STOPS.size()):
			if event.position.distance_to(_marker(i)) <= 11.:
				visit(i)
				return
		if playing:
			if host.travel(Vector3(xz.x, height + 1, xz.y)):
				_after_jump()
			else:
				_map_status.text = "Không có chỗ đứng gần đây"
			return
		_camera.position = Vector3(xz.x, height + 34, xz.y)
		_camera.rotation_degrees = Vector3(-76, 0, 0)
		_place = "Bay tự do"
		_after_jump()


func _refresh() -> void:
	var pos := _camera.position
	_title.text = "EVERGREEN    /    " + _place
	var state := "Đã tải" if is_stream_ready() else "Đang tải %d ô" % [_jobs.size() + _pending.size()]
	if _failed.size() > 0:
		state = "Lỗi %d ô" % _failed.size()
	_info.text = "X %d   Y %d   Z %d      ·      %s      ·      %d m/s" % [pos.x, pos.y, pos.z, state, _speed]

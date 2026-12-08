extends Node3D

const ClinicSource = preload("res://scenes/dev/building/building_lab_clinic.gd")
const DoorControl = preload("res://scenes/dev/building/building_lab_doors.gd")
const WORLD_MAP_DAYLIGHT = preload("res://assets/graphics/meadow_daylight_v5/preset.tres")
const WORLD_MAP_DAY_GRADE = preload("res://assets/graphics/meadow_daylight_v5/day_balanced.res")
const WORLD_MAP_AMBIENT = preload("res://materials/world_map_ambient.gdshader")
const WALK_SHADOW_DISTANCE := 29.0
const CAMERA_OFFSET := Vector3(12.0, 15.0, 16.0)
const SPAWN := Vector3(0.0, 0.20, 7.6)
const DEFAULT_SIZE := 69.0
const DEFAULT_FOV := 72.0
const CLOSEUP_FOV := 30.0
const FOOT_SPEED := 4.35
const SPRINT_SPEED := 7.0
const MOUSE_SPEED := 0.0025
const HOME_LIGHTS := [Vector4(-2.38, -1.24, 3.9, 1.06), Vector4(2.42, -1.15, 3.9, 1.04),
	Vector4(-1.64, 2.52, 3.9, 1.17), Vector4(2.67, 2.63, 3.8, 1.10)]
const COURT_LIGHTS := [Vector4(-16.8,-3.9,4.9,1.16),Vector4(-12.1,-.8,5.2,1.42),
	Vector4(-6.9,-3.9,4.9,1.16),Vector4(-2.2,-.8,5.2,1.42),
	Vector4(3.,-3.9,4.9,1.16),Vector4(7.7,-.8,5.2,1.42),
	Vector4(12.9,-3.9,4.9,1.16),Vector4(17.6,-.8,5.2,1.42),
	Vector4(-22.4,.45,5.6,1.31),Vector4(22.2,.45,5.6,1.31),
	Vector4(-9.1,4.69,5.0,1.01),Vector4(.4,5.39,5.1,1.10),Vector4(10.7,4.82,5.0,1.01)]
const BUILDINGS := [
	{
		"id": "clinic", "title": "Creek Clinic", "file": "Creek Clinic.glb",
		"spawn": SPAWN, "overview_size": DEFAULT_SIZE,
	},
	{
		"id": "fire_station", "title": "Trạm cứu hỏa", "file": "Fire Station/Fire Station.glb",
		"spawn": Vector3(8.4, 0.2, 10.2), "overview_size": 33.0,
		"lights": [Vector4(-8, -1, 7, 1.65), Vector4(-2, -1, 7, 1.65),
			Vector4(3, 3.6, 7, 1.55), Vector4(-7, 6.2, 7, 1.4),
			Vector4(8.2, -2.7, 5.5, 1.65), Vector4(8.2, 2.5, 5.5, 1.65),
			Vector4(7.5, 6.1, 5.2, 1.25), Vector4(9.5, 7.6, 4, 1.15)],
	},
	{
		"id": "shops", "title": "Shops · Market & Diner", "file": "Shops/Shops.glb",
		"spawn": Vector3(-3.8, 0.20, 7.2), "overview_size": 25.5,
		"lights": [Vector4(-5.9, -1.9, 5.2, 1.36), Vector4(-2.2, 1.25, 5.3, 1.4),
			Vector4(-5.6, 3.72, 4.2, 1.15), Vector4(2.0, -1.62, 5.2, 1.4),
			Vector4(5.8, .75, 5.4, 1.45), Vector4(1.32, 3.82, 4.0, 1.08)],
	},
	{
		"id": "garage", "title": "Garage sửa xe", "file": "Auto Repair/Auto Repair.glb",
		"spawn": Vector3(2.60, 0.20, 7.2), "overview_size": 20.0,
		"lights": [Vector4(-1.25, -1.9, 5.6, 1.52), Vector4(-1.0, 2.55, 6.0, 1.65),
			Vector4(2.8, -2.2, 4.5, 1.31), Vector4(2.7, 2.48, 4.7, 1.16)],
	},
	{
		"id": "church", "title": "Nhà thờ Creek", "file": "Church/Church.glb",
		"spawn": Vector3(1.25, 0.20, 7.15), "overview_size": 24.0,
		"lights": [Vector4(1.23, -2.30, 5.5, 1.14), Vector4(1.22, 2.5, 6.1, 1.21),
			Vector4(1.25, 5.9, 5.4, 1.26), Vector4(-3.73, -1.70, 3.8, 1.06)],
	},
	{
		"id": "cemetery", "title": "Nghĩa trang", "file": "Churchyard/Churchyard.glb",
		"spawn": Vector3(0.0, 0.20, 6.90), "overview_size": 22.0,
	},
	{
		"id": "red_cottage", "title": "Nhà Red Cottage", "file": "Red Cottage/Red Cottage.glb",
		"spawn": Vector3(-1.05, 0.2, 6.64), "overview_size": 20.0,
		"lights": HOME_LIGHTS, "light_height": 2.43,
	},
	{
		"id": "grey_cottage", "title": "Nhà Grey Cottage", "file": "Grey Cottage/Grey Cottage.glb",
		"spawn": Vector3(1.53, 0.2, 6.64), "overview_size": 20.0,
		"lights": HOME_LIGHTS, "light_height": 2.43,
	},
	{
		"id": "charcoal_cottage", "title": "Nhà Charcoal hai tầng", "file": "Charcoal Cottage/Charcoal Cottage.glb",
		"spawn": Vector3(.36, 0.2, 6.64), "overview_size": 20.5,
		"lights": HOME_LIGHTS, "light_height": 2.43,
		"upper_lights": [Vector4(-2.46, -1.36, 4.5, 1.29), Vector4(-2.24, 2.48, 4.5, 1.24),
			Vector4(1.01, .43, 4.0, 1.14), Vector4(2.36, 3.41, 3.46, 1.10)],
	},
	{
		"id": "terracotta_cottage", "title": "Nhà Terracotta Cottage", "file": "Terracotta Cottage/Terracotta Cottage.glb",
		"spawn": Vector3(-.22, 0.2, 6.64), "overview_size": 20.0,
		"lights": HOME_LIGHTS, "light_height": 2.43,
	},
	{
		"id": "east_farm_cottage", "title": "Nhà East Farm Cottage", "file": "East Farm Cottage/East Farm Cottage.glb",
		"spawn": Vector3(-.75, 0.2, 6.64), "overview_size": 21.0,
		"lights": HOME_LIGHTS, "light_height": 2.43,
	},
	{
		"id": "supermarket", "title": "Siêu thị Creek Foods", "file": "Creek Foods/Creek Foods.glb",
		"spawn": Vector3(-18, 0.2, 24.6), "overview_size": 78.0, "light_height": 3.82,
		"lights": [Vector4(-21.5, -10.5, 8.1, 2.15), Vector4(-12, -11.7, 8.0, 2.0),
			Vector4(-4, -12, 8.4, 2.0), Vector4(4.5, -11.5, 8.3, 2.0),
			Vector4(14, -11, 8.4, 2.0), Vector4(22, -11, 8.4, 2.0),
			Vector4(-22, -.8, 8.8, 2.0), Vector4(-13, .8, 9.0, 2.10),
			Vector4(-4, -.6, 9, 2.25), Vector4(5.1, .6, 9, 2.18),
			Vector4(14, .40, 9, 2.2), Vector4(22, .50, 8.8, 2.10),
			Vector4(-22.5, 8.9, 7.4, 1.8), Vector4(-10, 8, 7.4, 1.8),
			Vector4(1, 8, 7.4, 1.8), Vector4(12, 8, 7.4, 1.87), Vector4(22, 8.4, 7.4, 1.8),
			Vector4(-23, 16.8, 6.3, 1.60), Vector4(-15, 16.8, 6.2, 1.55),
			Vector4(-6, 17.1, 6.2, 1.50), Vector4(2.1, 17, 6, 1.55),
			Vector4(9.3, 17, 6.2, 1.52), Vector4(15.2, 16.4, 7.5, 2.0),
			Vector4(23, 16.3, 8.0, 2.05)],
	},
	{
		"id": "school", "title": "Trường Creek", "file": "Creek School/Creek School.glb",
		"spawn": Vector3(-3.8, 0.2, 22.1), "overview_size": 76.0, "light_height": 3.02,
		"lights": [Vector4(-21.4, -10.7, 8.4, 1.87), Vector4(-11.3, -10.0, 8.4, 1.8),
			Vector4(-3.8, -11.8, 7.2, 1.53), Vector4(1.7, -6.1, 6.6, 1.51), Vector4(8.2, -8.5, 6.8, 1.55),
			Vector4(-18.5, 7.2, 8.3, 1.88), Vector4(-8.0, 7.4, 8.3, 1.85), Vector4(1.5, 7.7, 7.5, 1.79),
			Vector4(-22.3, .10, 7.1, 1.57), Vector4(-10.8, .10, 7.1, 1.57), Vector4(-1.4, .10, 6.9, 1.56),
			Vector4(8.6, .15, 7.1, 1.53), Vector4(14.6, -13.7, 6.2, 1.78)],
		"upper_lights": [Vector4(-21.4, -10.2, 8.4, 1.80), Vector4(-11.3, -10.1, 8.4, 1.8),
			Vector4(-3.8, -9.9, 7.8, 1.63), Vector4(3.4, -7.9, 8.1, 1.58),
			Vector4(-17.1, 7.9, 7.1, 1.88), Vector4(-7.6, 7.7, 7.3, 1.85), Vector4(1.7, 7.6, 7.5, 1.82),
			Vector4(-24.2, 9.25, 7.0, 1.62), Vector4(9.3, 9.3, 7.0, 1.62),
			Vector4(-14.2, .12, 8.0, 1.62), Vector4(1.8, .12, 8.0, 1.60),
			Vector4(16.1, -6.1, 9.0, 2.12), Vector4(20.2, 2.5, 9.0, 2.15), Vector4(17.4, 9.8, 8.6, 2.06)],
	},
	{
		"id": "creek_court", "title": "Căn hộ Creek Court", "file": "Creek Court/Creek Court.glb",
		"spawn": Vector3(0,0.2,-15.0), "spawn_yaw": PI, "overview_size": 62.0,
		"light_height": 2.61, "storey_height": 3.06,
		"lights": COURT_LIGHTS, "upper_lights": COURT_LIGHTS, "third_lights": COURT_LIGHTS,
	},
	{
		"id": "testing_house", "title": "Testing House · Suburban Family Farmhouse",
		"file": "Testing House/Testing House.glb",
		"spawn": Vector3(24.2, 0.16, 21.0), "spawn_yaw": PI / 2.0, "overview_size": 96.0,
		"step_height": 0.6, "jump_speed": 4.9,
	},
	{
		"id": "testing_grass", "title": "Testing Grass",
		"file": "Testing Grass/Testing Grass.glb",
		"spawn": Vector3(0.5, 3.2, 8.5), "overview_size": 30.0,
		"has_roof": false, "vertex_tints": true,
	},
]

var clinic: ClinicSource
var doors: DoorControl
var _active_building := 0
var _spawn := SPAWN
var _spawn_yaw := 0.0
var _step_height := 0.0
var _jump_speed := 4.15
var _overview_size := DEFAULT_SIZE
var _keep_overview_on_site := false
var _door_use_pending := false
var _door_click := Vector2.ZERO
var _door_notice_timer := 0.0
var _previous_msaa: Viewport.MSAA
var _gameplay_daylight: Environment
var _inspection_daylight: Environment
var _owns_shadow_atlas := false
var _first_person := false
var _cutaway := false
var _review_storey := 0
var _yaw := 0.0
var _pitch := 0.0
var _gravity := float(ProjectSettings.get_setting("physics/3d/default_gravity"))

@onready var sun: DirectionalLight3D = $Sun
@onready var reviewer: CharacterBody3D = $Reviewer
@onready var marker: Node3D = $Reviewer/Marker
@onready var eye: Camera3D = $Reviewer/Eye
@onready var overview: Camera3D = $Overview
@onready var title: Label = $HUD/Panel/Margin/Content/Title
@onready var building_picker: OptionButton = $HUD/Panel/Margin/Content/BuildingPicker
@onready var overview_button: Button = $HUD/Panel/Margin/Content/Views/OverviewButton
@onready var eye_button: Button = $HUD/Panel/Margin/Content/Views/EyeButton
@onready var roof_button: Button = $HUD/Panel/Margin/Content/Views/RoofButton
@onready var upper_floor_button: Button = $HUD/Panel/Margin/Content/Views/UpperFloorButton
@onready var graphics_button: Button = $HUD/Panel/Margin/Content/GraphicsButton
@onready var help: Label = $HUD/Panel/Margin/Content/Help
@onready var crosshair: Label = $HUD/Crosshair
@onready var status: Label = $HUD/Status
@onready var coordinates = $HUD/Coordinates

func _ready() -> void:
	_apply_world_map_daylight()
	overview_button.pressed.connect(set_first_person.bind(false))
	eye_button.pressed.connect(set_first_person.bind(true))
	roof_button.pressed.connect(toggle_roof)
	upper_floor_button.pressed.connect(toggle_upper_storey)
	graphics_button.toggled.connect(set_detail_graphics)
	set_first_person(false)
	for item: Dictionary in BUILDINGS:
		building_picker.add_item(item["title"])
	building_picker.item_selected.connect(_select_building)
	select_building("clinic")

func select_building(building_id: String) -> Error:
	for index in range(BUILDINGS.size()):
		if BUILDINGS[index]["id"] == building_id:
			return _select_building(index)
	return ERR_DOES_NOT_EXIST

func _select_building(index: int) -> Error:
	if clinic != null and index == _active_building:
		return OK
	var entry: Dictionary = BUILDINGS[index]
	var imported := ClinicSource.new()
	var file: String = entry["file"]
	var is_clinic: bool = entry["id"] == "clinic"
	var model_error := imported.load_model(file, entry.get("lights", []), is_clinic,
		entry.get("light_height", 3.42), entry.get("upper_lights", []),
		entry.get("storey_height", 2.78), entry.get("third_lights", []), entry.get("vertex_tints", false))
	if model_error != OK:
		imported.free()
		building_picker.select(_active_building)
		status.text = "Không tải được %s (%s).\n%s" % [entry["title"], error_string(model_error), ClinicSource.model_path(file)]
		status.show()
		return model_error
	if is_instance_valid(clinic):
		remove_child(clinic)
		clinic.queue_free()
	if is_instance_valid(doors):
		remove_child(doors)
		doors.queue_free()
	doors = DoorControl.new()
	add_child(doors)
	clinic = imported
	_review_storey = 0
	clinic.name = "Clinic" if is_clinic else "BuildingAsset"
	add_child(clinic)
	if entry["id"] == "testing_grass":
		_animate_firefly_glow()
	doors.index_clinic(clinic)
	_active_building = index
	_update_help()
	_spawn = entry["spawn"]
	_spawn_yaw = entry.get("spawn_yaw", 0.0)
	_step_height = entry.get("step_height", 0.0)
	_jump_speed = entry.get("jump_speed", 4.15)
	_overview_size = entry["overview_size"]
	_keep_overview_on_site = not is_clinic
	overview.size = _overview_size
	eye.fov = DEFAULT_FOV
	building_picker.select(index)
	title.text = "Building  /  " + entry["title"]
	get_window().set_deferred("title", "Building - " + entry["title"])
	_door_use_pending = false
	_door_notice_timer = 0.0
	status.hide()
	reset_reviewer()
	_apply_roof()
	print("Building Lab ready: %s (%d meshes)" % [entry["title"], clinic.geometry_count])
	return OK

func _animate_firefly_glow() -> void:
	var glow := clinic.find_child("Firefly glow", true, false) as MeshInstance3D
	if glow == null:
		return
	var material := glow.mesh.surface_get_material(0) as StandardMaterial3D
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var path := ClinicSource.model_path("Testing Grass/Firefly Glow.png")
	if not FileAccess.file_exists(path):
		return
	var sheet := Image.load_from_file(path)
	if sheet == null or sheet.get_size() != Vector2i(16, 160):
		return
	var animation := AnimatedTexture.new()
	animation.frames = 10
	for index in range(animation.frames):
		var frame := sheet.get_region(Rect2i(0, index * 16, 16, 16))
		frame.generate_mipmaps()
		animation.set_frame_texture(index, ImageTexture.create_from_image(frame))
		animation.set_frame_duration(index, 3.0 / 20.0)
	material.albedo_texture = animation
	material.emission_texture = animation

func _apply_world_map_daylight() -> void:
	_previous_msaa = get_viewport().msaa_3d
	_inspection_daylight = WORLD_MAP_DAYLIGHT.environment.duplicate() as Environment
	_inspection_daylight.background_color = Color(0.57, 0.68, 0.69)
	_inspection_daylight.ambient_light_color = Color(0.69, 0.75, 0.83)
	_inspection_daylight.ambient_light_energy = 0.41
	_inspection_daylight.adjustment_enabled = true
	_inspection_daylight.adjustment_color_correction = WORLD_MAP_DAY_GRADE
	_inspection_daylight.glow_enabled = false
	_inspection_daylight.fog_density = 0.0
	_gameplay_daylight = _inspection_daylight.duplicate() as Environment
	# The main WorldMap's noon lighting is the reference for this fixed review stage.
	_gameplay_daylight.ambient_light_color = Color(0.3919, 0.6395, 1.0)
	_gameplay_daylight.ambient_light_energy = 0.1930774
	_gameplay_daylight.adjustment_contrast = 0.95
	_gameplay_daylight.adjustment_saturation = 1.08
	var device := RenderingServer.get_rendering_device()
	if device != null and RenderingServer.get_current_rendering_method() == "mobile":
		var field := ShaderMaterial.new()
		field.shader = WORLD_MAP_AMBIENT
		var center := Vector3(0.024575, 0.070787, 0.193077)
		field.set_shader_parameter("center", center)
		field.set_shader_parameter("vertical", center * Vector3(0.15, 0.25, 0.45))
		field.set_shader_parameter("horizontal", center * 0.18)
		var sky := Sky.new()
		sky.sky_material = field
		sky.radiance_size = Sky.RADIANCE_SIZE_32
		sky.process_mode = Sky.PROCESS_MODE_QUALITY
		_gameplay_daylight.sky = sky
		_gameplay_daylight.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
		_gameplay_daylight.ambient_light_sky_contribution = 1.0
		var usage := RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT | RenderingDevice.TEXTURE_USAGE_DEPTH_STENCIL_ATTACHMENT_BIT
		var depth_16bit := device.texture_is_format_supported_for_usage(RenderingDevice.DATA_FORMAT_D16_UNORM, usage)
		RenderingServer.directional_shadow_atlas_set_size(WORLD_MAP_DAYLIGHT.shadow_atlas_size, depth_16bit)
		RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH)
		_owns_shadow_atlas = true
	for property: String in WORLD_MAP_DAYLIGHT.sun_settings:
		sun.set(property, WORLD_MAP_DAYLIGHT.sun_settings[property])
	sun.light_color = Color(0.9833, 1.0, 0.8971)
	sun.light_energy = 1.998142
	sun.shadow_blur = 1.08
	sun.shadow_normal_bias = 0.76
	set_detail_graphics(false)

func set_detail_graphics(enabled: bool) -> void:
	$World.environment = _inspection_daylight if enabled else _gameplay_daylight
	get_viewport().msaa_3d = Viewport.MSAA_4X if enabled else Viewport.MSAA_2X
	graphics_button.set_pressed_no_signal(enabled)

func _exit_tree() -> void:
	get_viewport().msaa_3d = _previous_msaa
	if _owns_shadow_atlas:
		var settings := "rendering/lights_and_shadows/directional_shadow/"
		RenderingServer.directional_shadow_atlas_set_size(
			int(ProjectSettings.get_setting_with_override(settings + "size")),
			bool(ProjectSettings.get_setting_with_override(settings + "16_bits")))
		RenderingServer.directional_soft_shadow_filter_set_quality(
			int(ProjectSettings.get_setting_with_override(settings + "soft_shadow_filter_quality")) as RenderingServer.ShadowQuality)

func set_first_person(enabled: bool) -> void:
	_door_use_pending = false
	_first_person = enabled
	marker.visible = not enabled
	crosshair.visible = enabled
	overview_button.set_pressed_no_signal(not enabled)
	eye_button.set_pressed_no_signal(enabled)
	_apply_roof()
	if enabled:
		sun.directional_shadow_max_distance = WALK_SHADOW_DISTANCE
		eye.make_current()
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	else:
		_update_overview()
		overview.make_current()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_update_help()

func _update_help() -> void:
	if BUILDINGS[_active_building]["id"] == "testing_grass":
		if _first_person:
			help.text = "WASD đi  ·  Chuột nhìn  ·  Shift chạy  ·  Space nhảy\nLăn chuột zoom  ·  0 đặt lại zoom  ·  Esc thả chuột\nTab đổi góc  ·  R về điểm xuất phát"
		else:
			help.text = "WASD di chuyển  ·  Lăn chuột zoom  ·  0 đặt lại zoom\nTab đổi góc  ·  R về điểm xuất phát"
	elif _first_person:
		help.text = "WASD đi  ·  Chuột nhìn  ·  Shift chạy  ·  Space nhảy\nLăn chuột zoom  ·  0 đặt lại zoom  ·  Esc thả chuột\nTab đổi góc  ·  Chuột phải hoặc E mở/đóng cửa  ·  R về lối vào"
	else:
		help.text = "WASD di chuyển  ·  Lăn chuột zoom  ·  0 đặt lại zoom\nTab đổi góc  ·  T ẩn/hiện mái  ·  R về lối vào\nChuột phải vào cánh cửa để mở/đóng"

func toggle_roof() -> void:
	if not roof_button.disabled:
		_cutaway = not _cutaway
		_review_storey = 0
		_apply_roof()

func toggle_upper_storey() -> void:
	if _first_person or clinic == null or clinic.storey_count() < 2:
		return
	_review_storey = (_review_storey + 1) % clinic.storey_count()
	_cutaway = true
	_apply_roof()

func reset_reviewer() -> void:
	reviewer.global_position = _spawn
	reviewer.velocity = Vector3.ZERO
	_yaw = _spawn_yaw
	_pitch = 0.0
	_rotate_eye()
	_update_overview()

func _apply_roof() -> void:
	roof_button.disabled = _first_person or not BUILDINGS[_active_building].get("has_roof", true)
	roof_button.set_pressed_no_signal(_cutaway)
	upper_floor_button.visible = clinic != null and clinic.storey_count() > 1
	upper_floor_button.disabled = _first_person
	upper_floor_button.set_pressed_no_signal(_review_storey > 0)
	upper_floor_button.text = "Tầng %d" % (_review_storey + 1) if _cutaway else "Tầng 2"
	if clinic != null:
		clinic.set_cutaway(_cutaway and not _first_person, _review_storey)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_TAB:
				set_first_person(not _first_person)
			KEY_ESCAPE:
				if _first_person:
					Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			KEY_E:
				_door_use_pending = _first_person and clinic != null
			KEY_T:
				toggle_roof()
			KEY_R:
				reset_reviewer()
			KEY_0:
				if _first_person:
					eye.fov = DEFAULT_FOV
				else:
					overview.size = _overview_size
	if event is InputEventMouseMotion and _first_person and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var turn_speed := MOUSE_SPEED * eye.fov / DEFAULT_FOV
		_yaw = wrapf(_yaw - event.relative.x * turn_speed, -PI, PI)
		_pitch = clampf(_pitch - event.relative.y * turn_speed, -1.45, 1.45)
		_rotate_eye()
	if event is InputEventMouseButton and event.pressed:
		if _first_person and event.button_index == MOUSE_BUTTON_LEFT:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			_door_click = event.position
			_door_use_pending = clinic != null
		elif event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			var factor := 0.86 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 0.86
			if _first_person:
				eye.fov = clampf(eye.fov * factor, CLOSEUP_FOV, DEFAULT_FOV)
			else:
				overview.size = clampf(overview.size * factor, 10.0, 112.0)

func _physics_process(delta: float) -> void:
	if not reviewer.is_on_floor():
		reviewer.velocity.y -= _gravity * delta
	elif Input.is_action_just_pressed("jump"):
		reviewer.velocity.y = _jump_speed
	var axes := Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	var basis := reviewer.global_basis if _first_person else overview.global_basis
	var forward := -basis.z
	forward.y = 0.0
	var direction := basis.x * axes.x - forward.normalized() * axes.y
	var speed := SPRINT_SPEED if Input.is_physical_key_pressed(KEY_SHIFT) else FOOT_SPEED
	reviewer.velocity.x = direction.x * speed
	reviewer.velocity.z = direction.z * speed
	if _step_height > 0.0:
		_step_up(delta)
	reviewer.move_and_slide()
	if reviewer.global_position.y < -3.0:
		reset_reviewer()
	var camera := eye if _first_person else overview
	var viewport := get_viewport()
	var pixel := viewport.get_visible_rect().get_center() if _first_person else viewport.get_mouse_position()
	if _door_use_pending and not _first_person:
		pixel = _door_click
	var hit: Dictionary = coordinates.update_readout(camera, pixel, reviewer)
	if _door_use_pending:
		_door_use_pending = false
		var hint := doors.use_aimed(eye, reviewer, hit) if _first_person else doors.use_pointed(reviewer, hit)
		if not hint.is_empty():
			status.text = hint
			status.show()
			_door_notice_timer = 1.8
	if _door_notice_timer > 0.0:
		_door_notice_timer -= delta
		if _door_notice_timer <= 0.0:
			status.hide()

func _step_up(delta: float) -> void:
	if not reviewer.is_on_floor() or reviewer.velocity.y > 0.0:
		return
	var motion := Vector3(reviewer.velocity.x, 0.0, reviewer.velocity.z) * delta
	if motion.is_zero_approx():
		return
	var origin := reviewer.global_transform
	if not reviewer.test_move(origin, motion):
		return
	var lift := Vector3.UP * _step_height
	# Sample past the capsule edge to find the top of the next slab.
	var ledge := motion + motion.normalized() * 0.30
	if reviewer.test_move(origin, lift) or reviewer.test_move(origin.translated(lift), ledge):
		return
	var support := KinematicCollision3D.new()
	if not reviewer.test_move(origin.translated(lift + ledge), Vector3.DOWN * (_step_height + 0.05), support):
		return
	var height := _step_height + support.get_travel().y
	if height > 0.05 and support.get_normal().dot(Vector3.UP) >= cos(reviewer.floor_max_angle):
		reviewer.global_position += ledge + Vector3.UP * (height + 0.002)


func _process(_delta: float) -> void:
	if not _first_person:
		_update_overview()

func _rotate_eye() -> void:
	reviewer.rotation.y = _yaw
	eye.rotation.x = _pitch

func _update_overview() -> void:
	var distance := clampf(overview.size / 26.0, 1.0, 4.0)
	var focus := reviewer.global_position + Vector3(0.0, 0.75, -minf(overview.size * 0.18, 12.0))
	if _keep_overview_on_site:
		focus = Vector3(0.0, 0.75, -1.5).lerp(focus, 0.44)
	overview.look_at_from_position(focus + CAMERA_OFFSET * distance, focus)
	sun.directional_shadow_max_distance = maxf(WALK_SHADOW_DISTANCE, distance * CAMERA_OFFSET.length() + overview.size * 0.7)


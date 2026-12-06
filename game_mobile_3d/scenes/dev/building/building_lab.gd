extends Node3D

const ClinicSource = preload("res://scenes/dev/building/building_lab_clinic.gd")
const DoorControl = preload("res://scenes/dev/building/building_lab_doors.gd")
const WORLD_MAP_DAYLIGHT = preload("res://assets/graphics/meadow_daylight_v5/preset.tres")
const WORLD_MAP_DAY_GRADE = preload("res://assets/graphics/meadow_daylight_v5/day_balanced.res")
const WALK_SHADOW_DISTANCE := 29.0
const CAMERA_OFFSET := Vector3(12.0, 15.0, 16.0)
const SPAWN := Vector3(0.0, 0.20, 7.6)
const DEFAULT_SIZE := 69.0
const DEFAULT_FOV := 72.0
const CLOSEUP_FOV := 30.0
const FOOT_SPEED := 4.35
const SPRINT_SPEED := 7.0
const MOUSE_SPEED := 0.0025

var clinic: ClinicSource
var doors := DoorControl.new()
var _door_use_pending := false
var _door_notice_timer := 0.0
var _previous_msaa: Viewport.MSAA
var _first_person := false
var _cutaway := false
var _yaw := 0.0
var _pitch := 0.0
var _gravity := float(ProjectSettings.get_setting("physics/3d/default_gravity"))

@onready var sun: DirectionalLight3D = $Sun
@onready var reviewer: CharacterBody3D = $Reviewer
@onready var marker: Node3D = $Reviewer/Marker
@onready var eye: Camera3D = $Reviewer/Eye
@onready var overview: Camera3D = $Overview
@onready var overview_button: Button = $HUD/Panel/Margin/Content/Views/OverviewButton
@onready var eye_button: Button = $HUD/Panel/Margin/Content/Views/EyeButton
@onready var roof_button: Button = $HUD/Panel/Margin/Content/Views/RoofButton
@onready var help: Label = $HUD/Panel/Margin/Content/Help
@onready var crosshair: Label = $HUD/Crosshair
@onready var status: Label = $HUD/Status
@onready var coordinates = $HUD/Coordinates

func _ready() -> void:
	get_window().set_deferred("title", "Building - Creek Clinic")
	_apply_world_map_daylight()
	overview_button.pressed.connect(set_first_person.bind(false))
	eye_button.pressed.connect(set_first_person.bind(true))
	roof_button.pressed.connect(toggle_roof)
	var imported := ClinicSource.new()
	imported.name = "Clinic"
	var model_error := imported.load_model()
	if model_error == OK:
		clinic = imported
		add_child(clinic)
		add_child(doors)
		doors.index_clinic(clinic)
		print("Building Lab ready: Creek Clinic (%d meshes)" % clinic.geometry_count)
	else:
		imported.free()
		doors.free()
		status.text = "Không tải được Creek Clinic (%s). Tệp GLB:
%s" % [error_string(model_error), ClinicSource.model_path()]
		status.show()
	reset_reviewer()
	set_first_person(false)

func _apply_world_map_daylight() -> void:
	_previous_msaa = get_viewport().msaa_3d
	get_viewport().msaa_3d = Viewport.MSAA_4X
	var environment := WORLD_MAP_DAYLIGHT.environment.duplicate() as Environment
	# Keep the WorldMap day grade with softer, more neutral fill for close inspection.
	environment.background_color = Color(0.57, 0.68, 0.69)
	environment.ambient_light_color = Color(0.69, 0.75, 0.83)
	environment.ambient_light_energy = 0.41
	environment.adjustment_enabled = true
	environment.adjustment_color_correction = WORLD_MAP_DAY_GRADE
	environment.glow_enabled = false
	environment.fog_density = 0.0
	$World.environment = environment
	for property: String in WORLD_MAP_DAYLIGHT.sun_settings:
		sun.set(property, WORLD_MAP_DAYLIGHT.sun_settings[property])
	sun.light_color = Color(0.9833, 1.0, 0.8971)
	sun.light_energy = 1.998142
	sun.shadow_blur = 1.08
	sun.shadow_normal_bias = 0.76

func _exit_tree() -> void:
	get_viewport().msaa_3d = _previous_msaa

func set_first_person(enabled: bool) -> void:
	_first_person = enabled
	marker.visible = not enabled
	crosshair.visible = enabled
	overview_button.set_pressed_no_signal(not enabled)
	eye_button.set_pressed_no_signal(enabled)
	roof_button.disabled = enabled
	_apply_roof()
	if enabled:
		sun.directional_shadow_max_distance = WALK_SHADOW_DISTANCE
		eye.make_current()
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		help.text = "WASD đi  ·  Chuột nhìn  ·  Shift chạy  ·  Space nhảy\nLăn chuột zoom  ·  0 đặt lại zoom  ·  Esc thả chuột\nTab đổi góc  ·  E đóng/mở cửa  ·  R về lối vào"
	else:
		_update_overview()
		overview.make_current()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		help.text = "WASD di chuyển  ·  Lăn chuột zoom  ·  0 đặt lại zoom\nTab đổi góc  ·  T ẩn/hiện mái  ·  R về lối vào"

func toggle_roof() -> void:
	if not _first_person:
		_cutaway = not _cutaway
		_apply_roof()

func reset_reviewer() -> void:
	reviewer.global_position = SPAWN
	reviewer.velocity = Vector3.ZERO
	_yaw = 0.0
	_pitch = 0.0
	_rotate_eye()
	_update_overview()

func _apply_roof() -> void:
	roof_button.set_pressed_no_signal(_cutaway)
	if clinic != null:
		clinic.set_cutaway(_cutaway and not _first_person)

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
					overview.size = DEFAULT_SIZE
	if event is InputEventMouseMotion and _first_person and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var turn_speed := MOUSE_SPEED * eye.fov / DEFAULT_FOV
		_yaw = wrapf(_yaw - event.relative.x * turn_speed, -PI, PI)
		_pitch = clampf(_pitch - event.relative.y * turn_speed, -1.45, 1.45)
		_rotate_eye()
	if event is InputEventMouseButton and event.pressed:
		if _first_person and event.button_index == MOUSE_BUTTON_LEFT:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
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
		reviewer.velocity.y = 4.15
	var axes := Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	var basis := reviewer.global_basis if _first_person else overview.global_basis
	var forward := -basis.z
	forward.y = 0.0
	var direction := basis.x * axes.x - forward.normalized() * axes.y
	var speed := SPRINT_SPEED if Input.is_physical_key_pressed(KEY_SHIFT) else FOOT_SPEED
	reviewer.velocity.x = direction.x * speed
	reviewer.velocity.z = direction.z * speed
	reviewer.move_and_slide()
	if reviewer.global_position.y < -3.0:
		reset_reviewer()
	var camera := eye if _first_person else overview
	var viewport := get_viewport()
	var pixel := viewport.get_visible_rect().get_center() if _first_person else viewport.get_mouse_position()
	var hit: Dictionary = coordinates.update_readout(camera, pixel, reviewer)
	if _door_use_pending:
		_door_use_pending = false
		var hint := doors.use_aimed(eye, reviewer, hit)
		if not hint.is_empty():
			status.text = hint
			status.show()
			_door_notice_timer = 1.8
	if _door_notice_timer > 0.0:
		_door_notice_timer -= delta
		if _door_notice_timer <= 0.0:
			status.hide()

func _process(_delta: float) -> void:
	if not _first_person:
		_update_overview()

func _rotate_eye() -> void:
	reviewer.rotation.y = _yaw
	eye.rotation.x = _pitch

func _update_overview() -> void:
	var distance := clampf(overview.size / 26.0, 1.0, 4.0)
	var focus := reviewer.global_position + Vector3(0.0, 0.75, -minf(overview.size * 0.18, 12.0))
	overview.look_at_from_position(focus + CAMERA_OFFSET * distance, focus)
	sun.directional_shadow_max_distance = maxf(WALK_SHADOW_DISTANCE, distance * CAMERA_OFFSET.length() + overview.size * 0.7)


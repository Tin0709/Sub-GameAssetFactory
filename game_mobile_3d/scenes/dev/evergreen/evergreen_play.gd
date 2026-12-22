## Share the live lab scene, character, HUD and combat systems. Only the
## playfield and its world-space queries are specific to Evergreen.
extends "res://scripts/mechanic_lab.gd"

const Terrain := preload("res://scenes/dev/evergreen/evergreen_collision.gd")
const Viewer := preload("res://scenes/dev/evergreen/evergreen_lab.gd")

const Region := preload("res://scripts/roof_reveal_region.gd")
const Climate := preload("res://scripts/biome_graphics_profile.gd")
@export var climate: Climate = preload("res://assets/graphics/biomes/evergreen.tres")
var _cloud_button: Button
var _cloud_target := 0.
var _night_balance := true
@export var port_canopy := AABB()
@export var hall_obstruction := AABB()
@export var roof_reveal_regions: Array[Region] = []
# Leave five millimetres for the floor recovery and overhead contact margin.
# A 2 m capsule wedges under the lintel of an open two-block door.
const DOOR_CLEARANCE := 0.005
const StairAssist := preload("res://scenes/dev/evergreen/evergreen_step.gd")
var _map_step: StairAssist
var _arena_step: RefCounted
# The orthographic camera sits 25 m down the view axis. Let high roofs
# and harbour cranes project from behind it without moving the follow rig.
const SKYLINE_NEAR := -48.
var combat_view := preload("res://scenes/dev/evergreen/evergreen_combat_view.gd").new()
var combat_focus := true:
	set(value):
		combat_focus = value
		if not value:
			combat_view.clear(map_view._materials)

var _arena_near := .05
var skyline := true:
	set(value):
		skyline = value
		if on_map:
			_sync_skyline()

var _arena_height := 0.0
var _arena_body_y := 0.0

var terrain := Terrain.new()
var map_view := Viewer.new()
var on_map := false
var _checkpoint := SPAWN
var _occlusion_ray := PhysicsRayQueryParameters3D.create(Vector3.ZERO, CAMERA_OFFSET, 1)
var _arena_title: String
var _map_buttons: Array[Button] = []
var _arena_buttons: Array[Button] = []
var _links := HBoxContainer.new()


func _ready() -> void:
	super._ready()
	_arena_near = camera.near
	_arena_step = player._auto_step
	_map_step = StairAssist.new(^"BodyCollision", .5, player.STEP_APPROACH_REACH, true)
	if _player_body != null and _player_body.shape is CapsuleShape3D:
		_arena_height = _player_body.shape.height
		_arena_body_y = _player_body.position.y
	DisplayServer.window_set_title("Evergreen Lab")
	_arena_title = $HUD/Title.text
	$HUD/MD2GrassToggle.toggled.connect(_guard_arena_grass)
	terrain.name = "WorldCollision"
	add_child(terrain)
	map_view.name = "Map"
	map_view.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(map_view)
	if not map_view.is_processing() or not terrain.open(map_view._root):
		$HUD/Title.text = "Thiếu dữ liệu Evergreen"
		$HUD/Controls.text = "Kiểm tra manifest.json và collision.evc trong GodotLab."
		map_view.set_process_unhandled_input(false)
		map_view.set_process(false)
		return
	if climate and climate.overcast:
		showcase.set_lab_weather_profile(climate.overcast)
		_cloud_target = climate.start_overcast
	_setup_travel_controls()
	var interact := _travel_button("", map_view.doors.request)
	interact.custom_minimum_size = Vector2(152, 40)
	$HUD.add_child(interact)
	interact.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	interact.position.y -= 112
	map_view.doors.setup(interact)
	_map_step.doors = map_view.doors
	var contact := preload("res://scenes/dev/evergreen/evergreen_contact.gd").new()
	contact.name = "FootContact"
	add_child(contact)
	contact.setup(self)
	_prepare_surface_audio("stone")
	_prepare_surface_audio("dirt")
	if _preset_trial.is_empty():
		toggle_arena()
	else:
		map_view.hide()


func _travel_button(title: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = title
	button.pressed.connect(callback)
	$HUD._style(button)
	button.add_theme_stylebox_override("normal", $HUD._box(Color("101c24dd")))
	return button


func _setup_travel_controls() -> void:
	$HUD.add_child(_links)
	_links.position = Vector2(120, 662)
	_links.add_theme_constant_override("separation", 8)
	$HUD/Settings.toggled.connect(func(open: bool): _links.visible = not open)
	_arena_buttons = [$HUD/ArenaLayout, $HUD/FloorSurface, $HUD/MD2GrassToggle]
	var labels := ["Bản đồ  ·  M", "Bay tự do  ·  F4", "Sân thử  ·  F7"]
	var actions := [map_view.toggle_map, map_view._switch_camera, toggle_arena]
	for i in labels.size():
		var item := _travel_button(labels[i], actions[i])
		$HUD.add_child(item)
		_map_buttons.append(item)
		var shortcut := _travel_button(labels[i], actions[i])
		shortcut.custom_minimum_size.y = 40
		_links.add_child(shortcut)
	var back := _travel_button("Về Evergreen  ·  F7", toggle_arena)
	back.custom_minimum_size.y = 40
	_links.add_child(back)
	if climate and climate.overcast:
		_cloud_button = _travel_button("", toggle_clouds)
		_cloud_button.custom_minimum_size = Vector2(156, 40)
		_links.add_child(_cloud_button)
		_update_sky_label()


# MechanicLab captures defaults during super._ready(), before the archive
# opens. Store the requested options, not transient asset availability.
func _capture_tuning() -> Dictionary:
	var settings := super._capture_tuning()
	settings.evergreen_tidy_rooms = map_view.tidy_rooms
	settings.evergreen_trees = map_view.trees.enabled
	settings.evergreen_skyline = skyline
	settings.evergreen_combat_focus = combat_focus
	settings.evergreen_ground = map_view._ground_enabled
	settings.evergreen_meadow = map_view._grass.meadow_enabled
	settings.evergreen_trails = map_view._trails_enabled
	settings.evergreen_night = _night_balance
	settings.evergreen_wall = map_view._wall_enabled
	settings.evergreen_room_light = map_view.room_light
	settings.evergreen_indoor_focus = map_view.indoor_focus
	return settings


func _tuning_problem(values: Dictionary) -> String:
	for key in ["evergreen_tidy_rooms", "evergreen_trees", "evergreen_skyline", "evergreen_combat_focus", "evergreen_ground", "evergreen_meadow", "evergreen_trails",
			"evergreen_night", "evergreen_wall", "evergreen_indoor_focus", "evergreen_room_light"]:
		if not values.get(key, true) is bool:
			return "Thiết lập đồ họa Evergreen trong preset không hợp lệ."
	return super._tuning_problem(values)


func _apply_tuning(settings: Dictionary) -> bool:
	if not super._apply_tuning(settings):
		return false
	# Legacy slots inherit the boot settings rather than the last A/B view.
	var values := _merged_tuning(settings)
	map_view.set_landscape(values.evergreen_ground, values.evergreen_meadow, values.evergreen_trails)
	map_view.tidy_rooms = values.evergreen_tidy_rooms
	map_view.trees.enabled = values.evergreen_trees
	skyline = values.evergreen_skyline
	combat_focus = values.evergreen_combat_focus
	map_view._wall_enabled = values.evergreen_wall
	map_view.room_light = values.evergreen_room_light
	map_view.indoor_focus = values.evergreen_indoor_focus
	_set_night_balance(values.evergreen_night)
	return true


func _set_night_balance(enabled: bool) -> void:
	_night_balance = enabled
	showcase.set_lab_sky_profile(climate if on_map and enabled else null)


func toggle_night_balance() -> void:
	if on_map:
		_set_night_balance(not _night_balance)


func toggle_clouds() -> void:
	if not on_map or not _cloud_button:
		return
	showcase.set_weather(0. if showcase.weather_target() > 0. else 1.)
	_update_sky_label()


func _update_sky_label() -> void:
	if _cloud_button:
		_cloud_button.visible = on_map
		_cloud_button.text = ("Nhiều mây" if showcase.weather_target() > 0. else "Trời quang") + "  ·  F6"


func _swap_controls() -> void:
	# Reuse the drawer's existing slots, keeping the original arena settings.
	for i in _arena_buttons.size():
		var old := _arena_buttons[i] if on_map else _map_buttons[i]
		var next := _map_buttons[i] if on_map else _arena_buttons[i]
		var index: int = $HUD._items.find(old)
		if index >= 0:
			next.position = old.position
			next.size = old.size
			next.visible = old.visible
			$HUD._items[index] = next
		old.hide()
		_links.get_child(i).visible = on_map
	_links.get_child(3).visible = not on_map


func _guard_arena_grass(_enabled: bool) -> void:
	if on_map and is_instance_valid(_lab_grass):
		_lab_grass.set_grass_visible(false)


func _select_arena_layout(index: int) -> bool:
	if on_map and index != 0:
		toggle_arena()
	var applied := super._select_arena_layout(index)
	if on_map:
		player.auto_step_enabled = true
	return applied


func _select_skin(id: int) -> void:
	super._select_skin(id)
	_sync_skin()


func _sync_skin() -> void:
	map_view._outfit.select(self, on_map and climate and climate.actor_shade_return > 0.)


func _sync_skyline() -> void:
	var extended := on_map and skyline and camera.projection == Camera3D.PROJECTION_ORTHOGONAL
	if not extended:
		combat_view.clear(map_view._materials)
	camera.near = SKYLINE_NEAR if extended else _arena_near
	for material in map_view._materials:
		material.set_shader_parameter("high_foreground", extended)


func toggle_arena() -> void:
	if not on_map and not super._select_arena_layout(0):
		return
	on_map = not on_map
	_sync_skyline()
	_set_night_balance(_night_balance)
	_sync_skin()
	if _cloud_button:
		if not on_map:
			_cloud_target = showcase.weather_target()
		showcase.set_weather(_cloud_target if on_map else 0., 0.)
		_update_sky_label()
	if _arena_height > 0.0:
		var clearance := DOOR_CLEARANCE if on_map else 0.0
		_player_body.shape.height = _arena_height - clearance
		_player_body.position.y = _arena_body_y - clearance * .5
	$Zombies.on_map = on_map
	$Ground.visible = not on_map
	$Ground/Collision.disabled = on_map
	map_view.visible = on_map
	_swap_controls()
	if is_instance_valid(_lab_grass):
		_lab_grass.set_grass_visible(not on_map and $HUD/MD2GrassToggle.button_pressed)
	player._auto_step = _map_step if on_map else _arena_step
	player.auto_step_enabled = on_map
	if on_map:
		$HUD/Title.text = "Evergreen"
		$HUD/Controls.text = $HUD/Controls.text.replace("về giữa", "về điểm đến")
		if _checkpoint == SPAWN:
			map_view.visit(0)
		else:
			travel(_checkpoint)
	else:
		if player.is_on_floor():
			_checkpoint = player.global_position
		map_view.doors.reset()
		terrain.clear()
		$Zombies.set_lab_spawn_obstacles($ArenaFixtures.active_bounds(), $ArenaFixtures.get_children())
		$HUD/Controls.text = $HUD/Controls.text.replace("về điểm đến", "về giữa")
		$HUD/Title.text = _arena_title
		spawn_position = SPAWN
		_clear_encounter()
		reset_player()


func _clear_encounter() -> void:
	_stop_crowd_spawn()
	for zombie in $Zombies.get_children():
		zombie.queue_free()


func travel(hint: Vector3) -> bool:
	var landing := terrain.landing(hint)
	if not landing.is_finite():
		$HUD/SpawnStatus.text = "Không có chỗ đứng. Hãy chọn vị trí khác."
		return false
	_checkpoint = landing
	spawn_position = landing
	_clear_encounter()
	reset_player()
	return true


func reset_player() -> void:
	combat_view.clear(map_view._materials)
	super.reset_player()
	if on_map:
		map_view.doors.reset()
		terrain.follow(_checkpoint)
		player.position = _checkpoint
		player.reset_physics_interpolation()
		_camera_support_height = _checkpoint.y
		_camera_frame_height = _checkpoint.y
		camera.position = CAMERA_OFFSET + _checkpoint
		camera.reset_physics_interpolation()
		if player.has_signal("presentation_reset"):
			player.emit_signal("presentation_reset")


func _physics_process(delta: float) -> void:
	if on_map:
		var p := player.global_position
		if p.x < -384 or p.z < -448 or p.x >= 2464 or p.z >= 2295:
			reset_player()
		terrain.follow(player.global_position)
		map_view.doors.update(terrain, player.global_position, delta)
		# Keep the surrounding scenery intact until something crosses the
		# orthographic line of sight. Probe both the head and the torso.
		var space := get_world_3d().direct_space_state
		var coverage := 0.0
		for height in [1.65, 0.8]:
			_occlusion_ray.from = player.global_position + Vector3.UP * height
			_occlusion_ray.to = _occlusion_ray.from + CAMERA_OFFSET
			var hit := space.intersect_ray(_occlusion_ray)
			if hit.is_empty():
				continue
			if hit.collider is Terrain.Surface and hit.collider.footstep == "grass":
				coverage = 0.25
			else:
				coverage = 1.0
				break
		map_view.reveal = move_toward(map_view.reveal, coverage, delta * 5.0)
		if combat_focus and skyline and map_view.playing and camera.projection == Camera3D.PROJECTION_ORTHOGONAL:
			combat_view.update($Zombies, player.global_position, camera.global_basis, map_view._materials, delta)
		# Retire distant actors before the floor under them is streamed out.
		if Engine.get_physics_frames() % 12 == 0:
			for zombie: Node3D in $Zombies.get_children():
				var diff := (zombie.global_position - player.global_position).abs()
				if maxf(diff.x, diff.z) > 22 or diff.y > 14:
					zombie.queue_free()
	super._physics_process(delta)


func _ground_surface_contact(body: CollisionObject3D, point: Vector3, normal: Vector3) -> Dictionary:
	if body is Terrain.Surface:
		return {"position": point, "normal": normal, "surface": body.footstep, "receiver": body}
	return super._ground_surface_contact(body, point, normal)

## Share the live lab scene, character, HUD and combat systems. Only the
## playfield and its world-space queries are specific to Evergreen.
extends "res://scripts/mechanic_lab.gd"

const Terrain := preload("res://scenes/dev/evergreen/evergreen_collision.gd")
const Viewer := preload("res://scenes/dev/evergreen/evergreen_lab.gd")

var terrain := Terrain.new()
var map_view := Viewer.new()
var on_map := false
var _checkpoint := SPAWN
var _arena_title: String


func _ready() -> void:
	super._ready()
	DisplayServer.window_set_title("Evergreen Lab")
	_arena_title = $HUD/Title.text
	terrain.name = "WorldCollision"
	add_child(terrain)
	map_view.name = "Map"
	map_view.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(map_view)
	if not map_view.is_processing() or not terrain.open(map_view._root):
		$HUD/Title.text = "Thiếu dữ liệu Evergreen"
		$HUD/Controls.text = "Kiểm tra manifest.json và collision.evc trong GodotLab."
		map_view.set_process_unhandled_input(false)
		return
	_prepare_surface_audio("stone")
	_prepare_surface_audio("dirt")
	if _preset_trial.is_empty():
		toggle_arena()
	else:
		map_view.hide()


func toggle_arena() -> void:
	if not on_map and not super._select_arena_layout(0):
		return
	on_map = not on_map
	$Zombies.on_map = on_map
	$Ground.visible = not on_map
	$Ground/Collision.disabled = on_map
	map_view.visible = on_map
	for control in [$HUD/FloorSurface, $HUD/ArenaLayout, $HUD/MD2GrassToggle]:
		control.visible = not on_map
	if is_instance_valid(_lab_grass):
		_lab_grass.set_grass_visible(not on_map and $HUD/MD2GrassToggle.button_pressed)
	player.auto_step_enabled = on_map
	if on_map:
		$HUD/Title.text = "Evergreen  ·  M Bản đồ  ·  F4 Bay  ·  F7 Sân thử"
		if _checkpoint == SPAWN:
			map_view.visit(0)
		else:
			travel(_checkpoint)
	else:
		terrain.clear()
		$HUD/Title.text = _arena_title + "   ·   F7 Evergreen"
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
	super.reset_player()
	if on_map:
		terrain.follow(_checkpoint)
		player.position = _checkpoint
		player.reset_physics_interpolation()
		_camera_support_height = _checkpoint.y
		_camera_frame_height = _checkpoint.y
		camera.position = CAMERA_OFFSET + _checkpoint
		camera.reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	if on_map:
		var p := player.global_position
		if p.x < -384 or p.z < -448 or p.x >= 2464 or p.z >= 2295:
			reset_player()
		terrain.follow(player.global_position)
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

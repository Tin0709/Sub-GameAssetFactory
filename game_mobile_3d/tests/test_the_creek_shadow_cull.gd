extends SceneTree

const ShadowCull = preload("res://scenes/maps/the_creek/creek_shadow_cull.gd")
const CASTS := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
const NO_SHADOW := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
const DOUBLE_SIDED := GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED

var failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _building(where: Vector3) -> MeshInstance3D:
	var building := Node3D.new()
	root.add_child(building)
	building.position = where
	var wall := MeshInstance3D.new()
	wall.name = "Shell_Test"
	wall.mesh = BoxMesh.new()
	building.add_child(wall)
	return wall


func _run() -> void:
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.position = Vector3(0.,4.,10.)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 10.
	var sun := DirectionalLight3D.new()
	root.add_child(sun)
	sun.shadow_enabled = true
	sun.rotation_degrees = Vector3(-90.,0.,0.)
	var nearby := _building(Vector3.ZERO)
	var upstream := _building(Vector3(-40.,4.,0.))
	upstream.cast_shadow = DOUBLE_SIDED
	var moving_door := MeshInstance3D.new()
	moving_door.name = "Door_Test"
	moving_door.mesh = BoxMesh.new()
	upstream.get_parent().add_child(moving_door)
	var cull := ShadowCull.new()
	cull.add_building(nearby.get_parent())
	cull.add_building(upstream.get_parent())
	cull.update(camera,sun)
	_check(nearby.cast_shadow == CASTS, "Leave an on-screen building casting shadows")
	_check(upstream.cast_shadow == NO_SHADOW, "Cull an entirely off-screen shadow")
	_check(upstream.visible and moving_door.cast_shadow == CASTS, "Preserve visibility and moving door shadows")
	sun.rotation_degrees = Vector3(-21.,-90.,0.)
	cull.update(camera,sun)
	_check(upstream.cast_shadow == DOUBLE_SIDED, "Retain off-screen sunward casters with on-screen shadows")
	sun.rotation_degrees = Vector3(-90.,0.,0.)
	camera.h_offset = -40.0
	cull.update(camera,sun)
	_check(upstream.cast_shadow == DOUBLE_SIDED and nearby.cast_shadow == NO_SHADOW,
			"Respect the camera's horizontal projection offset")
	cull.restore()
	_check(upstream.cast_shadow == DOUBLE_SIDED and nearby.cast_shadow == CASTS, "Restore the authored modes")
	cull.update(camera,sun)
	_check(nearby.cast_shadow == NO_SHADOW, "Reclassify after restoring the overview")
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	cull.update(camera,sun)
	_check(nearby.cast_shadow == CASTS, "Restore when changing to an unsupported projection")
	for failure: String in failures:
		push_error(failure)
	print("The Creek building shadow culling, failures=",failures.size())
	quit(int(not failures.is_empty()))


func _check(condition: bool, description: String) -> void:
	if not condition:
		failures.append(description)

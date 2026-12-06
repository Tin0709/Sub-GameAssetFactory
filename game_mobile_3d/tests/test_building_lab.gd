extends SceneTree

const SCENE := "res://scenes/dev/building/Building.tscn"
const DOORS := [
	Vector4(0, 0.5, 0, 1), Vector4(-21.5, 13, 1, 0), Vector4(21.5, 13, -1, 0),
	Vector4(21.5, 27, -1, 0), Vector4(-12.5, 3, -1, 0), Vector4(-12.5, 8, -1, 0),
	Vector4(0, 10.5, 0, -1), Vector4(9, 10.5, 0, -1), Vector4(17, 10.5, 0, -1),
	Vector4(-18, 15.5, 0, 1), Vector4(-12, 15.5, 0, 1), Vector4(-6, 15.5, 0, 1),
	Vector4(6, 15.5, 0, 1), Vector4(13, 15.5, 0, 1), Vector4(18, 15.5, 0, 1),
	Vector4(0, 15.5, 0, 1), Vector4(0, 24.5, 0, 1), Vector4(-17, 28.5, 0, 1),
	Vector4(-9, 28.5, 0, 1), Vector4(0, 28.5, 0, 1), Vector4(7, 28.5, 0, 1),
	Vector4(13, 28.5, 0, 1), Vector4(18, 28.5, 0, 1),
]

var failures := PackedStringArray()

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var scene := load(SCENE) as PackedScene if ResourceLoader.exists(SCENE) else null
	if scene == null:
		push_error("Building review scene did not load")
		quit(1)
		return
	var lab = scene.instantiate()
	root.add_child(lab)
	for i in range(4):
		await physics_frame
	var body := lab.get_node("Reviewer") as CharacterBody3D
	var overview := lab.get_node("Overview") as Camera3D
	var eye := body.get_node("Eye") as Camera3D
	var ground := lab.get_node("Ground/Bounds").shape as BoxShape3D
	_check(ground.size.x >= 100.0 and ground.size.z >= 100.0, "flat ground at least 100×100")
	_check(lab.clinic != null and lab.clinic.geometry_count > 450, "full Creek Clinic model loaded")
	if lab.clinic == null:
		print(lab.get_node("HUD/Status").text)
		_finish()
		return
	# Texture alpha on solid Doomsday props is cutout coverage. Only real glass uses blending.
	for name in ["Waiting - row seat", "Waiting - courtesy wheelchair", "Waiting - literature table",
			"Exam 01 - examination couch", "Treatment - patient transfer stretcher", "Reception - workstation"]:
		_check(_has_transparency(lab.clinic, name, BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR), name + " writes depth")
		_check(not _has_transparency(lab.clinic, name, BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS), name + " avoids blend sorting")
	_check(_has_transparency(lab.clinic, "Sliding entry glazing", BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS), "entrance glass stays translucent")
	_check(_has_transparency(lab.clinic, "Lab - petri dish", BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS), "Petri dish stays translucent")
	_check(_has_transparency(lab.clinic, "Lab - specimen rack", BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS), "test tube glass stays translucent")
	_check(_has_transparency(lab.clinic, "Lab - specimen rack", BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR), "test tube rack writes depth")
	_check(overview.current and overview.projection == Camera3D.PROJECTION_ORTHOGONAL, "normal top-down default")
	var environment := (lab.get_node("World") as WorldEnvironment).environment
	var sun := lab.get_node("Sun") as DirectionalLight3D
	_check(root.msaa_3d == Viewport.MSAA_2X, "WorldMap 2x MSAA")
	_check(environment.adjustment_color_correction == preload("res://assets/graphics/meadow_daylight_v5/day_balanced.res"), "WorldMap daylight LUT")
	_check(environment.tonemap_mode == Environment.TONE_MAPPER_FILMIC and is_equal_approx(environment.tonemap_exposure, 0.96), "WorldMap tone mapping")
	_check(sun.shadow_enabled and sun.directional_shadow_max_distance > 70.0, "overview shadow coverage")
	var prior_position := body.position
	lab.set_first_person(true)
	_check(eye.current and eye.position.is_equal_approx(Vector3(0, 1.65, 0)), "eye-level perspective")
	_check(body.position.is_equal_approx(prior_position), "camera preserves position")
	_check(is_equal_approx(sun.directional_shadow_max_distance, 29.0), "WorldMap walking shadow range")
	lab.set_first_person(false)
	lab.toggle_roof()
	_check(not lab.clinic.roof.visible, "top-down roof cutaway")
	lab.set_first_person(true)
	_check(lab.clinic.roof.visible, "first-person restores roof")
	lab.set_first_person(false)
	_check(not lab.clinic.roof.visible, "cutaway preference survives camera switch")

	# Test the physical player capsule sweeping across all surveyed door thresholds.
	for i in range(DOORS.size()):
		var door: Vector4 = DOORS[i]
		var midpoint := Vector3(door.x, 0.34, -door.y)
		var motion := Vector3(door.z, 0, -door.w)
		var outside := Transform3D(Basis.IDENTITY, midpoint - motion * 0.76)
		_check(not body.test_move(outside, motion * 1.52, null, 0.001, true), "door %02d clear" % [i + 1])
	var wall_probe := Transform3D(Basis.IDENTITY, Vector3(3.0, 0.30, 1.0))
	_check(body.test_move(wall_probe, Vector3(0, 0, -2.5)), "front wall blocks player")
	lab.reset_reviewer()
	lab.set_first_person(true)
	Input.action_press("move_forward")
	for i in range(190):
		await physics_frame
	Input.action_release("move_forward")
	_check(body.position.z < -4.5, "player walks in from site through main entrance")
	_check(body.is_on_floor(), "player stands on clinic floor")
	lab.set_first_person(false)
	_check(overview.current and body.position.z < -4.5, "mode switch keeps player inside")
	_finish()

func _has_transparency(clinic: Node, name: String, mode: BaseMaterial3D.Transparency) -> bool:
	var instance := clinic.find_child(name, true, false) as MeshInstance3D
	if instance == null:
		return false
	for index in range(instance.mesh.get_surface_count()):
		var surface := instance.get_active_material(index) as StandardMaterial3D
		if surface != null and surface.transparency == mode:
			return true
	return false

func _check(condition: bool, evidence: String) -> void:
	if not condition:
		failures.append(evidence)

func _finish() -> void:
	if failures.is_empty():
		print("BUILDING LAB PASS: 23 doors, full clinic, flat plot, both cameras, roof cutaway, grounded walk")
	else:
		for failure in failures:
			push_error("Building Lab check failed: " + failure)
	quit(0 if failures.is_empty() else 1)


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
	_check(_has_transparency(lab.clinic, "Blue steel door leaf - entrance 1", BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS), "entrance glass stays translucent")
	_check(_has_transparency(lab.clinic, "Lab - petri dish", BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS), "Petri dish stays translucent")
	_check(_has_transparency(lab.clinic, "Lab - specimen rack", BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS), "test tube glass stays translucent")
	_check(_has_transparency(lab.clinic, "Lab - specimen rack", BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR), "test tube rack writes depth")
	_check(overview.current and overview.projection == Camera3D.PROJECTION_ORTHOGONAL, "normal top-down default")
	var environment := (lab.get_node("World") as WorldEnvironment).environment
	var sun := lab.get_node("Sun") as DirectionalLight3D
	_check(root.msaa_3d == Viewport.MSAA_2X, "gameplay MSAA default")
	_check(environment.adjustment_color_correction == preload("res://assets/graphics/meadow_daylight_v5/day_balanced.res"), "WorldMap daylight LUT")
	_check(environment.tonemap_mode == Environment.TONE_MAPPER_FILMIC and is_equal_approx(environment.tonemap_exposure, 0.96), "WorldMap tone mapping")
	_check(is_equal_approx(environment.adjustment_contrast, 0.95) and is_equal_approx(environment.adjustment_saturation, 1.08), "gameplay contrast and saturation")
	var position_before_review: Vector3 = body.position
	lab.graphics_button.button_pressed = true
	var detail := (lab.get_node("World") as WorldEnvironment).environment
	_check(root.msaa_3d == Viewport.MSAA_4X and detail.ambient_light_energy > environment.ambient_light_energy, "detail review has stronger fill and 4x MSAA")
	_check(overview.current and body.position.is_equal_approx(position_before_review), "graphics toggle preserves camera and player")
	lab.graphics_button.button_pressed = false
	_check(root.msaa_3d == Viewport.MSAA_2X and (lab.get_node("World") as WorldEnvironment).environment == environment, "gameplay environment restores exactly")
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
	_check(lab.clinic.find_children("Exam ?? - clinical waste bin*", "MeshInstance3D", true, false).is_empty(), "exam rooms have no wheelie bins")
	await _check_door_assemblies(lab, body, eye)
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
	var coordinates := lab.get_node_or_null("HUD/Coordinates")
	_check(coordinates != null, "screenshot coordinates overlay")
	if coordinates != null:
		await _check_coordinates(lab, coordinates, body, overview, eye)

	_finish()

func _check_door_assemblies(lab: Node, body: CharacterBody3D, eye: Camera3D) -> void:
	_check(lab.doors.assemblies.size() == 21, "21 fitted steel door assemblies")
	var leaf_count := 0
	for rig: Node3D in lab.doors.assemblies.values():
		var frame := rig.find_child("Blue steel door frame*", false, false) as MeshInstance3D
		_check(_has_blue_steel(frame), String(rig.name) + " has a blue steel frame")
		for panel: MeshInstance3D in rig.find_children("Blue steel door leaf*", "MeshInstance3D", true, false):
			leaf_count += 1
			_check(_has_blue_steel(panel), String(panel.name) + " uses the shared blue steel")
		lab.doors.set_open(rig, false, true)
	_check(leaf_count == 25, "25 blue steel door leaves")
	for i in range(3):
		await physics_frame
	for index in range(DOORS.size()):
		var door: Vector4 = DOORS[index]
		var direction := Vector3(door.z, 0, -door.w)
		var floor_center := Vector3(door.x, 0.34, -door.y)
		var start := Transform3D(Basis.IDENTITY, floor_center - direction * .76)
		var stops_body := body.test_move(start, direction * 1.52, null, .001, true)
		_check(stops_body != (index in [6, 15]), "closed door blocks its fitted opening %02d" % [index+1])
		var above := floor_center + Vector3.UP * 2.88
		var query := PhysicsRayQueryParameters3D.create(above-direction*.90, above+direction*.90, 1)
		query.exclude = [body.get_rid()]
		var top_hit := body.get_world_3d().direct_space_state.intersect_ray(query)
		var top_body := top_hit.get("collider") as Node3D
		_check(top_body != null and String(top_body.get_parent().name).begins_with("Lintel and wall"), "head of portal %02d is solid wall" % [index+1])
	for rig: Node3D in lab.doors.assemblies.values():
		lab.doors.set_open(rig, true, true)
	var records: Node3D = lab.doors.assemblies["admin"]
	lab.set_physics_process(false)
	lab.set_first_person(true)
	body.position = Vector3(-9, .06, -26.65)
	eye.look_at(Vector3(-9, 1.52, -28.50))
	await physics_frame
	var message: String = lab.doors.use_aimed(eye, body, {})
	_check(message.is_empty() and not bool(records.get_meta("door_open")), "aim through open Records doorway and close it")
	for i in range(27):
		await physics_frame
	var pivot := records.find_child("DoorPivot__admin__1", true, false) as Node3D
	_check(absf(pivot.rotation.y) < .001, "Records door swings into its frame")
	lab.doors.set_open(records, true, true)
	body.position = Vector3(-9.25,.03,-28.58)
	eye.look_at(Vector3(-9,1.48,-28.18))
	await physics_frame
	var protected_message: String = lab.doors.use_aimed(eye, body, {"position": eye.global_position, "object": pivot})
	_check(not protected_message.is_empty() and bool(records.get_meta("door_open")), "door does not swing through the reviewer")
	lab.set_physics_process(true)

func _has_blue_steel(mesh_instance: MeshInstance3D) -> bool:
	if mesh_instance == null:
		return false
	for slot in range(mesh_instance.mesh.get_surface_count()):
		var material := mesh_instance.get_active_material(slot) as StandardMaterial3D
		if material != null and material.resource_name == "Clinic blue door steel":
			var paint := material.albedo_color
			return paint.b > paint.g and paint.g > paint.r and material.roughness < 0.6
	return false

func _check_coordinates(lab: Node, coordinates: Node, body: CharacterBody3D,
		overview: Camera3D, eye: Camera3D) -> void:
	lab.set_physics_process(false)
	lab.set_first_person(true)
	body.position = Vector3(-3.32, 0.06, -5.07)
	var seat := lab.clinic.find_child("Waiting - row seat_009", true, false) as MeshInstance3D
	var center: Vector3 = seat.to_global(seat.get_aabb().get_center())
	eye.look_at(center)
	await physics_frame
	await physics_frame
	var center_pixel := root.get_visible_rect().get_center()
	var hit: Dictionary = coordinates.update_readout(eye, center_pixel, body)
	_check(not hit.is_empty() and String(hit.get("name", "")).begins_with("Waiting - row seat"), "crosshair identifies waiting seat")
	_check(coordinates.get_node("Margin/Readout/Position").text.contains("X -3.32"), "readable position in screenshot")
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	wheel.pressed = true
	lab._unhandled_input(wheel)
	_check(eye.fov < 72.0 and is_equal_approx(overview.size, 69.0), "first-person zoom is independent")
	var reset := InputEventKey.new()
	reset.physical_keycode = KEY_0
	reset.pressed = true
	lab._unhandled_input(reset)
	_check(is_equal_approx(eye.fov, 72.0), "first-person zoom reset")
	lab.set_first_person(false)
	lab.set_process(false)
	if not lab.clinic.roof.visible:
		lab.toggle_roof()
	overview.look_at_from_position(Vector3(6, 30, -20), Vector3(6, 0, -20), Vector3.FORWARD)
	var roof_hit: Dictionary = coordinates.update_readout(overview, center_pixel, body)
	_check(not roof_hit.is_empty() and roof_hit["position"].y > 3.9, "overview cursor hits visible roof")
	lab.toggle_roof()
	overview.look_at_from_position(Vector3(6, 30, -20), Vector3(6, 0, -20), Vector3.FORWARD)
	var open_hit: Dictionary = coordinates.update_readout(overview, center_pixel, body)
	_check(not open_hit.is_empty() and open_hit["position"].y < 3.0, "cursor ignores roof and ceiling in cutaway")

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
		print("BUILDING LAB PASS: 23 traversable openings, 21 fitted blue steel assemblies, 25 door leaves, both cameras, roof cutaway, grounded walk, coordinates and zoom")
	else:
		for failure in failures:
			push_error("Building Lab check failed: " + failure)
	quit(0 if failures.is_empty() else 1)


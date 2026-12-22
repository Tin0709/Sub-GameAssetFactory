extends "res://tests/test_evergreen_sections.gd"
## Exterior sight, indoor sections and A/B fallback on the same resident map.

func _run() -> void:
	lab = load("res://scenes/dev/evergreen/EvergreenLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	await _ticks(45)
	var v = lab.map_view
	if v._halls.size() != 1 or v._section_meshes.size() != 66 or not v.tidy_rooms:
		push_error("Check halls.evr and sections.evr")
		quit(1)
		return
	var hall = v._halls[0]
	_check(hall.cover.size == Vector3(90,15,86), "Unexpected plan")
	for point in [Vector3(1231,10,618), Vector3(1310,10,687), Vector3(1270,10,691)]:
		_check(hall.contains_feet(point), "Floor gap " + str(point))
	for point in [Vector3(1229,10,620), Vector3(1270,10,692), Vector3(1270,21,630)]:
		_check(not hall.contains_feet(point), "False entry " + str(point))
	lab.get_node("HUD").hide()
	lab.get_node("CombatHUD").hide()
	var render := DisplayServer.get_name() != "headless"
	await _settle(Vector3(1276,10,611))
	_check(v.facade.market._blocks(Vector3(1276.5,10.,602.25), lab.camera.global_basis), "Missed projecting cornice")
	_check(not v.facade.market._blocks(Vector3(1276.5,10.,598.), lab.camera.global_basis), "Early fade on road")
	var ray := PhysicsRayQueryParameters3D.create(Vector3(1276.5,11.,611.5),Vector3(1276.5,11.,621.),1)
	var space: PhysicsDirectSpaceState3D = lab.get_world_3d().direct_space_state
	var hit := space.intersect_ray(ray)
	print("North ",lab.player.position," ",v.facade.weight," ", hit)
	_check(not hit.is_empty() and v.facade.weight == 1. and v.indoor_weight() == 0. and v._drawn_caps.is_empty(), "Rear obstruction")
	if render:
		var marker := MeshInstance3D.new()
		var shape := BoxMesh.new()
		shape.size = Vector3(.6,2.,.6)
		marker.mesh = shape
		var paint := StandardMaterial3D.new()
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.albedo_color = Color.MAGENTA
		marker.material_override = paint
		lab.add_child(marker)
		marker.position = Vector3(1276.5,11.,615.55)
		var hidden := await _pink_count()
		marker.position.z = 612.5
		var witness := await _pink_count()
		print("Leak pixels ",hidden," control ",witness)
		_check(witness > 30 and hidden == 0, "Visible interior from sidewalk or missing control")
		marker.queue_free()
	v.tidy_rooms = false
	await _ticks(8)
	_check(v.facade.weight == 0. and not v.facade.market._surface.visible and space.intersect_ray(ray).get("position") == hit.get("position"), "Shell changed collision")
	v.tidy_rooms = true
	await _settle(Vector3(1225,10,636))
	print("West ",lab.player.position," ",v.facade.weight)
	_check(v.facade.weight == 1. and v.indoor_weight() == 0., "West obstruction")
	await _settle(Vector3(1270,10,695))
	_check(v.indoor_weight() == 0. and v.facade.weight == 0., "Parking")
	await _settle(Vector3(1274,10,628))
	_check(v._openings._roof == hall and v.facade.weight == 0. and v._drawn_caps.size() == 1, "Missing rear cut")
	var after: Image
	if render:
		await RenderingServer.frame_post_draw
		after = root.get_texture().get_image()
	v.tidy_rooms = false
	await _ticks(38)
	_check(v.indoor_weight() == 0. and v._drawn_caps.is_empty(), "Hall leaked into original atlas")
	if render:
		await RenderingServer.frame_post_draw
		var before := root.get_texture().get_image()
		var changes := 0
		for y in range(0,before.get_height(),4):
			for x in range(0,before.get_width()/4,4):
				if absf(before.get_pixel(x,y).get_luminance() - after.get_pixel(x,y).get_luminance()) > .05:
					changes += 1
		print("Remote changes ",changes)
		_check(changes > 1000, "No change away from actor")
	v.tidy_rooms = true
	await _ticks(40)
	_check(v._openings._roof == hall and v.indoor_weight() == 1. and v._drawn_caps.size() == 1, "Restore")
	await _settle(Vector3(1573,10,19))
	_check(v._openings._roof != hall and v._drawn_caps.size() == 1 and not v._caps[hall].visible, "Sticky hall")
	print("EVERGREEN_HALLS ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)


func _pink_count() -> int:
	await _ticks(5)
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var count := 0
	for y in range(img.get_height()):
		for x in range(img.get_width()):
			var color := img.get_pixel(x,y)
			if color.r > .55 and color.g < .28 and color.b > .55:
				count += 1
	return count

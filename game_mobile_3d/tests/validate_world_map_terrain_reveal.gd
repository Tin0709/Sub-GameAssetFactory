extends SceneTree

const GATE_CASES := [
	[Vector2(42.5, 33.5), 0.0],
	[Vector2(44.5, -10.5), 0.0],
	[Vector2(44.5, 34.5), 1.0],
	[Vector2(45.5, -16.5), 1.0],
	[Vector2(-7.5, 45.5), 1.0],
	[Vector2(-21.5, 13.5), 0.0],
]

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var world: Node = load("res://scenes/WorldMap.tscn").instantiate()
	root.add_child(world)
	current_scene = world
	await process_frame
	world.process_mode = Node.PROCESS_MODE_DISABLED
	var camera: Camera3D = world.get_node("Camera3D")
	var geometry: Node = world.geometry
	var failures: Array[String] = []
	if geometry.has_method("cutaway_visibility"):
		for item: Array in GATE_CASES:
			var at: Vector2 = item[0]
			var feet := Vector3(at.x, world.surface_height(at.x, at.y) + .02, at.y)
			camera.position = feet + world.CAMERA_OFFSET
			var actual: float = geometry.cutaway_visibility(feet, camera)
			if not is_equal_approx(actual, item[1]):
				failures.append("%s uses weight %s, expected %s" % [at, actual, item[1]])
	else:
		failures.append("The cutaway does not evaluate upper-body occlusion.")
	var wall := Vector3(44.5, world.surface_height(44.5, 34.5) + .02, 34.5)
	var view := wall + Vector3(12., 15., 16.)
	for weight: float in [.75, 0., 0., .35]:
		geometry.update_cutaway(wall, view, true, weight)
		geometry.update_cloud_time(weight)
		var revealed := 0
		for item: Dictionary in geometry._cutaway_chunks:
			var expected_cast := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if item.active \
				else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			if item.caster.visible != item.active or item.visual.cast_shadow != expected_cast:
				failures.append("The terrain and its shadow caster disagree at weight %s" % weight)
				break
			if not item.active:
				continue
			revealed += 1
			for material: ShaderMaterial in item.materials:
				var cloud: float = material.get_shader_parameter("cloud_time")
				var blend: float = material.get_shader_parameter("cutaway_weight")
				if not is_equal_approx(cloud, weight) or not is_equal_approx(blend, weight):
					failures.append("Cloud time or cutaway weight was stale after revealing terrain")
		if (revealed > 0) != (weight > 0.):
			failures.append("The cutaway did not enter or leave the revealed state at weight %s" % weight)
	geometry.reset_cutaway_materials()
	geometry.update_cloud_time(5.)
	for item: Dictionary in geometry._cutaway_chunks:
		if item.active or item.caster.visible or not item.materials.is_empty():
			failures.append("Reset kept an active cutaway material or caster")
			break
	print("TERRAIN_REVEAL cases=", GATE_CASES.size(), " failures=", failures)
	world.free()
	quit(0 if failures.is_empty() else 1)

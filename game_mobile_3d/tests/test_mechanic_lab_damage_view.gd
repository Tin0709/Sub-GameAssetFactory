extends SceneTree

const Numbers := preload("res://scripts/mechanic_lab_damage_numbers.gd")

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var camera := Camera3D.new()
	camera.set_orthogonal(4.5, 0.05, 100.0)
	root.add_child(camera)
	camera.make_current()
	var labels := Numbers.new()
	root.add_child(labels)
	var digits: Array[Texture2D] = []
	var texture := ImageTexture.create_from_image(Image.create_empty(32, 32, false, Image.FORMAT_RGBA8))
	for i in 10:
		digits.append(texture)
	labels.setup(digits)
	var failures: Array[String] = []
	var edge := camera.get_camera_projection().get_viewport_half_extents().x
	for i in 100:
		var x := 0.0 if i < 10 else (edge + 0.1 if i == 10 else 18.0)
		labels.add_number(123, Vector3(x, -1, -10), Vector3.ZERO, i % 2 == 0, 0.5 if i % 2 == 0 else 1.0)
	labels.present(0.0)
	# Fix lanes after the initial layout to isolate clipping from overlap avoidance.
	for number in labels._numbers:
		number.layout_offset = Vector2.ZERO
	labels.present(0.0)
	var batch := labels.multimesh
	if batch.visible_instance_count != 33:
		failures.append("Keep ten full numbers and one partially visible number")
	check_order(batch, 18, failures)
	camera.position.x = 45
	labels.present(0.2)
	if batch.visible_instance_count != 0 or labels._numbers.size() != 100:
		failures.append("Offscreen flight must continue without drawing")
	camera.position.x = 18
	labels.present(0.0)
	if batch.visible_instance_count != 267 or not is_equal_approx(labels._numbers.front().age, 0.2):
		failures.append("Restore the far group at its current age")
	check_order(batch, 132, failures)
	camera.position.x = 9
	camera.size = 30
	labels.present(0.0)
	if batch.visible_instance_count != 300:
		failures.append("Zooming out must restore the entire batch")
	labels.present(2.0)
	if batch.visible_instance_count != 0 or not labels._numbers.is_empty():
		failures.append("All labels must expire")
	print("DAMAGE_VIEW failures=",failures)
	labels.free()
	camera.free()
	quit(int(not failures.is_empty()))

func check_order(batch: MultiMesh, splash_digits: int, failures: Array[String]) -> void:
	if DisplayServer.get_name() == "headless":
		return
	for i in batch.visible_instance_count:
		var data := batch.get_instance_custom_data(i)
		var alpha := 0.5 if i < splash_digits else 1.0
		if absf(data.g - alpha) > 0.005 or not is_equal_approx(data.r, float(i % 3 + 1)):
			failures.append("Wrong digit or splash priority at slot %d" % i)
			return

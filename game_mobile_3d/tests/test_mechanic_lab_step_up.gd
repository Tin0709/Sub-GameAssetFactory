extends SceneTree

const LAB := preload("res://scenes/dev/MechanicLab.tscn")

func _initialize() -> void:
	run.call_deferred()

func add_box(parent: Node3D, size: Vector3, center: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = center
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)
	parent.add_child(body)
	return body

func run() -> void:
	var lab := LAB.instantiate()
	root.add_child(lab)
	lab._set_combat_audio(false)
	var player = lab.player
	if not player.primary_ready:
		push_error("The MechanicLab source player is required")
		quit(1)
		return
	add_box(lab, Vector3(1, 1, 1), Vector3(0, 0.5, -2))
	player.set("auto_step_enabled", true)
	player.scripted_input = true
	for i in 8:
		await physics_frame
	player.requested_direction = Vector2.UP
	var highest := 0.0
	for i in 65:
		await physics_frame
		highest = maxf(highest, player.position.y)
	var reached := highest >= 0.985
	print("MECHANIC_LAB_STEP_UP ", JSON.stringify({"reached": reached, "highest_m": highest,
		"final_position": str(player.position)}))
	if not reached:
		push_error("Walking into a one-block obstacle should reach its top without jump input")
	lab.free()
	quit(0 if reached else 1)

extends SceneTree
var lab
var failed := false

func _initialize() -> void:
	call_deferred("run")

func check(ok:bool, description:String) -> void:
	if not ok:
		failed = true
		push_error(description)

func jump(run_forward:bool) -> void:
	var p = lab.player
	for i in 65: await physics_frame
	var start:Vector3 = lab.camera.position
	var ground:float = p.position.y
	var drift := 0.
	var height := 0.
	for i in 72:
		p.requested_jump = i == 5
		p.requested_direction = Vector2.RIGHT if run_forward else Vector2.ZERO
		p.requested_run = run_forward
		await physics_frame
		height = maxf(height,p.position.y-ground)
		drift = maxf(drift,absf(lab.camera.position.y-start.y))
	p.requested_direction = Vector2.ZERO
	p.requested_run = false
	print("JUMP ",height,"  camera vertical travel ",drift)
	check(height > 1. and drift < .005,"Unexpected jump height or camera bounce")
	if run_forward:
		check(lab.camera.position.distance_to(start)>2.,"Camera stopped following travel")

func run() -> void:
	lab = load("res://scenes/dev/greyford_v2/GreyfordV2.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	var p = lab.player
	p.scripted_input = true
	await jump(false)
	lab.toggle_mira()
	check(lab._armed(),"Mira unavailable")
	await jump(false)
	await jump(true)
	lab.travel(8)
	await jump(false)
	check(lab.overview==1.,"Vertical motion left the tower overview")
	lab.travel(0)
	# A temporary platform to verify an actual change of support elevation.
	var block := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(3.,.5,3.)
	block.add_child(shape)
	lab.add_child(block)
	block.position = Vector3(17.,.25,6.)
	p._reset_map_actor_at(Vector3(17.,.62,6.),0.)
	for i in 65: await physics_frame
	check(absf(lab.pivot.y-1.96)<.01,"New floor not acquired")
	print("GREYFORD_JUMP ", "FAIL" if failed else "PASS")
	quit(int(failed))

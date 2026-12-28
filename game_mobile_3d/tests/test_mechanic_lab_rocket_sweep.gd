extends SceneTree
## A segment in a moving capsule's frame, including roster changes mid-flight.
const Lab := preload("res://scenes/dev/MechanicLab.tscn")
const Rocket := preload("res://scripts/mechanic_lab_rocket.gd")
var failures := []
var lab
var group
var rocket: Rocket

func _initialize():
	run.call_deferred()

func spawn(x: float):
	var point := Vector3(x,0,5)
	group._spawn_at(point, lab.player.global_position, lab.player, lab.get_node("CombatEffects"), true, true)
	var actor = group.get_child(-1)
	actor.set_physics_process(false)
	actor.global_position = point
	return actor

func sweep(low: float, high: float) -> Dictionary:
	return rocket.cast(lab.get_world_3d().direct_space_state, Vector3(0,0.5,low), Vector3(0,0.5,high), rocket.actors())

func check(valid: bool, message: String):
	if not valid:
		failures.append(message)

func run():
	lab = Lab.instantiate()
	root.add_child(lab)
	current_scene = lab
	lab._set_combat_audio(false)
	group = lab.get_node("Zombies")
	group._load_baby_assets()
	rocket = Rocket.new()
	lab.add_child(rocket)
	rocket.setup(group,lab._combat_audio,lab.camera)
	await physics_frame
	var gone = spawn(3.)
	var runner = spawn(-0.31)
	var far = spawn(4.)
	check(sweep(4.5,4.85).is_empty(),"early contact")
	gone.free()
	var added = spawn(-3.)
	group.move_child(far,0)
	runner.position.x = 0.31
	var hit := sweep(4.85,5.15)
	check(hit.get("collider")==runner,"crossing during removal and reorder")
	if not hit.is_empty():
		var feet := rocket.blast_feet(hit.position, rocket.actors(), hit.fraction)
		check(feet.size() == 1 and feet.has(runner), "filter distant actors")
		var contact: Vector3 = feet[runner]
		check(absf(contact.x-lerpf(-0.31,0.31,hit.fraction))<0.00001,"feet at substep")
		# The live shape can lean a few millimetres away from the feet.
		var center: Vector3 = contact + (runner._live_collision.global_position - runner.global_position)
		var dims: Vector2 = runner.contact_capsule_dimensions()
		var offset: Vector3 = hit.position - center
		offset.y -= clampf(offset.y, -dims.y, dims.y)
		check(absf(offset.length()-dims.x)<0.00001,"first contact")
		var added_feet := rocket.blast_feet(added.global_position, rocket.actors(), hit.fraction)
		check(added_feet[added].is_equal_approx(added.global_position), "spawn inherits no travel")
		var edge := contact - Vector3.RIGHT * (Rocket.R - 0.001)
		check(rocket.blast_feet(edge, rocket.actors(), hit.fraction).has(runner), "inside at impact")
		check(not rocket.blast_feet(edge, rocket.actors(), 1.0).has(runner), "outside at tick end")
	runner.collision_layer = 0
	runner.position.x = -1.
	check(sweep(4.85,5.15).is_empty(),"inactive")
	runner.collision_layer = 4
	runner.position.x = 1.
	check(sweep(4.85,5.15).is_empty(),"reactivation inherits no travel")
	var close = spawn(0.)
	close.position.z = 3.
	var next = spawn(0.)
	next.position.z = 4.
	group.move_child(next,0)
	check(sweep(2.,6.).get("collider")==close,"nearest of two")
	close.queue_free()
	check(sweep(2.,6.).get("collider")==next,"queued deletion")
	await physics_frame
	check(sweep(2.,6.).get("collider")==next,"after deletion")
	rocket.clear()
	next.position.x = 2.
	check(sweep(2.,6.).is_empty(),"fresh shot")
	print("ROCKET_SWEEP ",failures)
	lab.free()
	quit(int(not failures.is_empty()))

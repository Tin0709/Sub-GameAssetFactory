extends SceneTree

const Lab := preload("res://scenes/dev/MechanicLab.tscn")
const CrossPollinator := preload("res://scripts/mechanic_lab_cross_pollinator.gd")

var failures: Array[String] = []

func _initialize() -> void:
	run.call_deferred()

func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
		printerr("FAIL ", message)

func ticks(count: int) -> void:
	for frame in count:
		await physics_frame

func tap() -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = KEY_E
		event.pressed = pressed
		root.push_input(event, true)
		await ticks(2)

func run() -> void:
	var lab = Lab.instantiate()
	root.add_child(lab)
	current_scene = lab
	await ticks(12)
	var menu := lab.get_node("HUD/Weapon") as OptionButton
	var crossbow: int = lab.Weapon.CROSS_POLLINATOR
	menu.select(crossbow)
	menu.item_selected.emit(crossbow)
	if lab._crossbow == null:
		check(false, "The fixture equips Cross Pollinator")
		quit(1)
		return
	var origins: Array[Vector3] = []
	var muzzle_errors: Array[float] = []
	var impacts: Array[Node3D] = []
	var bolt = lab._crossbow
	bolt.shot_fired.connect(func(origin: Vector3):
		origins.append(origin)
		muzzle_errors.append(origin.distance_to(lab._crossbow_mount.to_global(CrossPollinator.MUZZLE))))
	bolt.bolt_impact.connect(func(hit, _direction, _serial): impacts.append(hit.collider))
	await ticks(12)
	await tap()
	check(origins.size() == 1, "The empty shot samples the actual release muzzle")
	if origins.is_empty():
		quit(1)
		return
	var muzzle := origins[0]
	lab.reset_player()
	await ticks(12)
	var group = lab.get_node("Zombies")
	lab.get_node("HUD/SpawnZombie").pressed.emit()
	if group.get_child_count() != 1:
		check(false, "The fixture spawns an adult zombie")
		quit(1)
		return
	var target = group.get_child(0)
	target.set_physics_process(false)
	target.health = 100
	var origin: Vector3 = lab.player.global_position
	target.global_position = origin + Vector3(2.6, 0.0, 4.2)
	var center: Vector3 = target.combat_center()
	var chest: Vector3 = origin + group.MELEE_CONTACT_HEIGHT
	var post := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.08, 2.5, 0.08)
	collision.shape = box
	post.add_child(collision)
	post.position = lab.to_local(chest.lerp(center, 0.39))
	lab.add_child(post)
	await ticks(3)
	var space := lab.get_world_3d().direct_space_state as PhysicsDirectSpaceState3D
	var ray := PhysicsRayQueryParameters3D.create(chest, center, 1)
	var body_blocked: bool = space.intersect_ray(ray).get("collider") == post
	var launch_clear: bool = bolt.has_clear_aim_path(center, muzzle)
	check(body_blocked and launch_clear,
		"The same target is screened from the chest while the bolt fits past the post")
	origins.clear()
	muzzle_errors.clear()
	impacts.clear()
	await tap()
	await ticks(40)
	var actual_clear: bool = origins.size() == 1 and bolt.has_clear_aim_path(center, origins[0])
	print("CROSSBOW_AIM_AROUND_POST ", JSON.stringify({"chest_blocked": body_blocked,
		"launch_clear": actual_clear, "target_hp": target.health, "shots": origins.size(),
		"hits": impacts.map(func(other): return str(other.name))}))
	check(actual_clear, "The path is open from the sampled release pose")
	check(origins.size() == 1 and muzzle_errors[0] < 0.0001, "The fitted muzzle releases one projectile")
	check(impacts == [target] and target.health == 92, "The clear projectile path admits the target for auto-aim")
	# The centre ray hits the wall, but the same shot reaches the front of
	# the zombie's capsule before it reaches the wall.
	lab.reset_player()
	target.health = 100
	box.size.x = 1.8
	post.global_position = center - Vector3.BACK * 0.17
	await ticks(12)
	ray.from = muzzle
	check(space.intersect_ray(ray).get("collider") == post, "The exposed target's centre is behind a wall")
	check(bolt.has_clear_aim_path(center, muzzle), "A target can intercept the sphere before the wall")
	impacts.clear()
	await tap()
	await ticks(40)
	check(impacts == [target] and target.health == 92, "Cover behind the first living contact keeps the valid hit")
	print("MECHANIC_LAB_CROSSBOW_AIM ", JSON.stringify({"failures": failures}))
	quit(0 if failures.is_empty() else 1)

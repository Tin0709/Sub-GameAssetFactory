extends SceneTree

const Lab := preload("res://scenes/dev/MechanicLab.tscn")
const CrossPollinator := preload("res://scripts/mechanic_lab_cross_pollinator.gd")
const Bow := preload("res://scripts/mechanic_lab_bow.gd")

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

func key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = pressed
	root.push_input(event, true)

func fire(held_ticks: int) -> void:
	key(KEY_E, true)
	await ticks(held_ticks)
	key(KEY_E, false)
	await ticks(12)

func run() -> void:
	var lab = Lab.instantiate()
	root.add_child(lab)
	current_scene = lab
	await ticks(12)
	await replay(lab, lab.Weapon.CROSS_POLLINATOR, false)
	await replay(lab, lab.Weapon.BOW, false)
	await replay(lab, lab.Weapon.BOW, true)
	print("MECHANIC_LAB_RANGED_AIM ", JSON.stringify({"failures": failures}))
	quit(0 if failures.is_empty() else 1)

func replay(lab: Node3D, weapon: int, charged: bool) -> void:
	var is_bow: bool = weapon == lab.Weapon.BOW
	var label := "Bow charged" if charged else ("Bow normal" if is_bow else "Cross Pollinator")
	var damage := 54 if charged else (18 if is_bow else 8)
	var held_ticks := ceili(Engine.physics_ticks_per_second * (Bow.CHARGE_TIME + 0.1)) if charged else 2
	lab.reset_player()
	var menu := lab.get_node("HUD/Weapon") as OptionButton
	menu.select(weapon)
	menu.item_selected.emit(weapon)
	var bolt: Node3D = lab._bow if is_bow else lab._crossbow
	if bolt == null:
		check(false, "%s equips for the replay" % label)
		return
	var mount: Node3D = lab._bow_mount if is_bow else lab._crossbow_mount
	var arrow_offset := Bow.ARROW_OFFSET if is_bow else CrossPollinator.MUZZLE
	var origins: Array[Vector3] = []
	var muzzle_errors: Array[float] = []
	var impacts: Array[Node3D] = []
	var shot := func(origin: Vector3):
		origins.append(origin)
		muzzle_errors.append(origin.distance_to(mount.to_global(arrow_offset)))
	var impact := func(hit, _direction, _serial): impacts.append(hit.collider)
	bolt.shot_fired.connect(shot)
	bolt.bolt_impact.connect(impact)
	await ticks(12)
	await fire(held_ticks)
	check(origins.size() == 1, "%s empty shot samples the actual release origin" % label)
	if origins.is_empty():
		return
	var muzzle := origins[0]
	lab.reset_player()
	await ticks(12)
	var group = lab.get_node("Zombies")
	lab.get_node("HUD/SpawnZombie").pressed.emit()
	if group.get_child_count() != 1:
		check(false, "%s fixture spawns an adult zombie" % label)
		return
	var target = group.get_child(0)
	target.set_physics_process(false)
	target.health = 100
	var origin: Vector3 = lab.player.global_position
	var side := -1.0 if is_bow and muzzle.x > origin.x else 1.0
	target.global_position = origin + Vector3(side * 2.9, 0.0, 4.2)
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
		"%s has a covered body ray and open projectile path" % label)
	origins.clear()
	muzzle_errors.clear()
	impacts.clear()
	await fire(held_ticks)
	await ticks(40)
	var actual_clear: bool = origins.size() == 1 and bolt.has_clear_aim_path(center, origins[0])
	print("RANGED_AIM_AROUND_POST ", JSON.stringify({"weapon": label, "chest_blocked": body_blocked,
		"launch_clear": actual_clear, "target_hp": target.health, "shots": origins.size(),
		"hits": impacts.map(func(other): return str(other.name))}))
	check(actual_clear, "%s path is open from the sampled release pose" % label)
	check(origins.size() == 1 and muzzle_errors[0] < 0.0001, "%s launches one projectile at the posed weapon" % label)
	check(impacts == [target] and target.health == 100 - damage, "%s hits the reachable screened target" % label)

	lab.reset_player()
	target.health = 100
	await ticks(12)
	origins.clear()
	impacts.clear()
	# Hold both turn keys to enter manual aim at a fixed heading.
	key(KEY_Q, true)
	key(KEY_C, true)
	await ticks(2)
	check(lab.player.combat_requested and is_zero_approx(lab.player.turn_axis), "%s enters fixed manual aim" % label)
	await fire(held_ticks)
	key(KEY_Q, false)
	key(KEY_C, false)
	await ticks(40)
	check(origins.size() == 1 and impacts.is_empty() and target.health == 100, "%s respects manual aim near cover" % label)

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
	await fire(held_ticks)
	await ticks(40)
	check(impacts == [target] and target.health == 100 - damage, "%s still hits the exposed capsule in front of the wall" % label)
	bolt.shot_fired.disconnect(shot)
	bolt.bolt_impact.disconnect(impact)
	lab.reset_player()
	target.free()
	post.free()

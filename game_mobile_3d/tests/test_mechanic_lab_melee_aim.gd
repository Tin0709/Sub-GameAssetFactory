extends SceneTree

const Lab := preload("res://scenes/dev/MechanicLab.tscn")

var failures: Array[String] = []

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		Engine.physics_ticks_per_second = int(args[0])
	run.call_deferred()

func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
		printerr("FAIL ", message)

func attack(pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = KEY_E
	event.pressed = pressed
	root.push_input(event, true)

func run() -> void:
	var lab = Lab.instantiate()
	root.add_child(lab)
	current_scene = lab
	for frame in ceili(Engine.physics_ticks_per_second * 0.2):
		await physics_frame
	var menu := lab.get_node("HUD/Weapon") as OptionButton
	var pickaxe: int = lab.Weapon.PICKAXE
	menu.select(pickaxe)
	menu.item_selected.emit(pickaxe)
	check(lab.player.clips.has("NativePickaxeAttack3"), "The lab equips the native Pickaxe combo")
	if failures.is_empty():
		await replay(lab, false)
		await replay(lab, true)
	print("MECHANIC_LAB_MELEE_AIM ", JSON.stringify({"hz": Engine.physics_ticks_per_second, "failures": failures}))
	quit(0 if failures.is_empty() else 1)

func replay(lab: Node3D, move_inside: bool) -> void:
	lab.reset_player()
	for frame in ceili(Engine.physics_ticks_per_second * 0.2):
		await physics_frame
	var group = lab.get_node("Zombies")
	var origin: Vector3 = lab.player.global_position
	var zombies: Array[CharacterBody3D] = []
	for offset in [Vector3(0.0, 0.0, 0.95), Vector3(2.35, 0.0, 0.20)]:
		lab.get_node("HUD/SpawnZombie").pressed.emit()
		if group.get_child_count() == zombies.size():
			check(false, "The melee aim fixture spawns both targets")
			return
		var target: CharacterBody3D = group.get_children().back()
		target.set_physics_process(false)
		target.set("health", 100)
		target.global_position = origin + offset
		zombies.append(target)
	var close := zombies[0]
	var reachable := zombies[1]
	var clips: Array[String] = []
	var accepted := func(_index, clip, _serial): clips.append(clip)
	lab.player.attack_accepted.connect(accepted)
	attack(true)
	for frame in 5 * Engine.physics_ticks_per_second:
		await physics_frame
		if clips.size() == 2 and move_inside:
			close.global_position.z = origin.z + 1.85
		if clips.size() == 3:
			break
	attack(false)
	check(clips == ["NativePickaxeAttack1", "NativePickaxeAttack2", "NativePickaxeAttack3"],
		"Held E enters the third strike after the two light Pickaxe hits")
	check(int(close.get("health")) == 68 and int(reachable.get("health")) == 100,
		"The first two strikes still hit the closest target")
	if move_inside:
		await physics_frame
		check(group._aim_target == close, "The finisher initially locks the closer target inside its strike area")
		close.global_position.z = origin.z + 0.95
	await physics_frame
	check(group._aim_target == reachable, "The finisher selects a target it can reach (moved inside: %s)" % move_inside)
	await process_frame
	await process_frame
	var outline := lab.find_child("AimTargetOutline", true, false) as MeshInstance3D
	check(outline != null and outline.is_visible_in_tree() and outline.get_parent() == reachable.get("_mesh"),
		"The windup outline follows the reachable target after retargeting")
	for frame in Engine.physics_ticks_per_second:
		await physics_frame
	print("PICKAXE_FINISHER ", JSON.stringify({"moved_inside": move_inside,
		"close_hp": close.get("health"), "reachable_hp": reachable.get("health")}))
	check(int(close.get("health")) == 68 and int(reachable.get("health")) == 76,
		"The finisher lands one full hit on the reachable target (moved inside: %s)" % move_inside)
	check(is_instance_valid(outline) and not outline.visible,
		"The target outline releases when the windup ends")
	lab.player.attack_accepted.disconnect(accepted)
	for zombie in zombies:
		zombie.free()

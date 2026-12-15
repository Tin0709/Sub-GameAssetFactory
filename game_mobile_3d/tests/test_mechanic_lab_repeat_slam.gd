extends "res://tests/test_mechanic_lab_requested_weapons.gd"

const LAB := preload("res://scenes/dev/MechanicLab.tscn")
var landings: Array[Vector3] = []

func run() -> void:
	var lab := LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	lab._set_combat_audio(false)
	var player = lab.player
	player.heavy_jump_landed.connect(func(point, _forward, _serial, _height): landings.append(point))
	var style := lab.get_node("HUD/ImpactFxPanel/Rows/CombatStyle") as OptionButton
	var cases := 0
	for neon: bool in [false, true]:
		style.select(style.get_item_index(int(neon)))
		style.item_selected.emit(style.selected)
		for slot: int in [lab.Weapon.SABRE, lab.Weapon.CURVED_GREATSWORD, lab.Weapon.CLEAVER,
				lab.Weapon.PICKAXE, lab.Weapon.SHOVEL, lab.Weapon.SWORD, lab.Weapon.AXE,
				lab.Weapon.GAUNTLETS, lab.Weapon.BASIC_GAUNTLETS]:
			lab.reset_player()
			await ticks(8)
			lab._select_weapon(slot)
			check(lab._equipped_weapon == slot, "Equipped slot %d" % slot)
			await check_chain(lab, slot, neon)
			cases += 1
	lab.reset_player()
	await ticks(8)
	lab._select_weapon(lab.Weapon.SABRE)
	landings.clear()
	await jump_strike()
	await wait_for_landing(1)
	lab.reset_player()
	await ticks(10)
	check(not lab._tool_slam_ring.visible and lab._tool_slam_time < 0.0
		and lab._pending_tool_ground_cues.is_empty(), "Reset discards the committed wave")
	print("REPEAT_SLAM cases=", cases, " failures=", failures)
	lab.free()
	quit(int(failures > 0))

func jump_strike() -> void:
	Input.action_press("jump")
	await ticks(3)
	Input.action_release("jump")
	await tap_attack()

func wait_for_landing(count: int) -> void:
	for i in Engine.physics_ticks_per_second:
		if landings.size() >= count:
			return
		await physics_frame
	check(false, "Missing touchdown %d" % count)

func check_chain(lab, slot: int, neon: bool) -> void:
	landings.clear()
	await jump_strike()
	await wait_for_landing(1)
	var shown_after: Array[int] = []
	var was_visible := false
	var label := "slot %d neon %s" % [slot, neon]
	# Re-jump on the first possible tick. This cuts short any pending
	# landing clip, but the first strike already landed.
	Input.action_press("jump")
	for i in Engine.physics_ticks_per_second:
		if i == 3:
			Input.action_release("jump")
		if i == 6 or i == 8:
			attack(i == 6)
		await physics_frame
		if i == 2:
			check(not lab.player.has_ground_support(), "Re-jumped for " + label)
		# At 30 FPS the presenter can rebase a pending wave's start time
		# before its first visible frame. Count actual visible intervals.
		var visible: bool = lab._tool_slam_ring.visible
		if visible and not was_visible:
			shown_after.append(landings.size())
			check(absf(lab._tool_slam_ring.global_position.y - lab.GROUND_SLAM_HEIGHT) < 0.002,
				"Wave stays at ground level for " + label)
		was_visible = visible
	check(landings.size() == 2 and shown_after == [1, 2],
		"One visible wave per touchdown for " + label)
	print("CHAIN ", label, " landings=", landings.size(), " visible_after=", shown_after)

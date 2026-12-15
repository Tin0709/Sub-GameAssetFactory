extends "res://tests/test_mechanic_lab_step_up.gd"
## Run at 60 physics ticks/s. The capsule lands just outside the lip,
## facing a zombie on the cap. The wall normal there is diagonal.

var landings: Array[Vector3] = []

func run() -> void:
	var lab := LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	lab._set_combat_audio(false)
	await tick(8)
	check(lab._select_arena_layout(2), "Load both stone receivers")
	var platform := lab.get_node("ArenaFixtures/RearWall") as StaticBody3D
	var neighbor := lab.get_node("ArenaFixtures/SideWall") as StaticBody3D
	set_platform(platform, -1.0)
	set_platform(neighbor, -6.0)
	var player = lab.player
	player.scripted_input = true
	player.heavy_jump_landed.connect(func(point, _facing, _serial, _height): landings.append(point))
	var menu := lab.get_node("HUD/ImpactFxPanel/Rows/CombatStyle") as OptionButton
	for style in [0, 1]:
		menu.select(menu.get_item_index(style))
		menu.item_selected.emit(menu.selected)
		for weapon in ["SABRE", "SWORD", "CURVED_GREATSWORD", "AXE", "CLEAVER",
				"PICKAXE", "SHOVEL", "BASIC_GAUNTLETS", "GAUNTLETS"]:
			lab._select_weapon(lab.Weapon[weapon])
			for baby in [false, true]:
				await check_inward(lab, platform, weapon, style, baby)
	lab._select_weapon(lab.Weapon.SWORD)
	for gap in [0.0, 0.5]:
		set_platform(neighbor, -3.0 - gap)
		await check_seam(lab, platform if gap > 0.0 else neighbor, gap)
	print("TWO_BLOCK_SLAM checks=", checks, " failures=", failures)
	lab.free()
	quit(0 if failures.is_empty() else 1)

func set_platform(body: StaticBody3D, z: float) -> void:
	body.position = Vector3(0, 1, z)
	body.get_node("Collision").shape.size = Vector3(8, 2, 2)
	body.get_node("Mesh").mesh.size = Vector3(8, 2, 2)

func slam(lab, moving: bool) -> Array[Vector3]:
	var player = lab.player
	await tick(10)
	landings.clear()
	player.requested_direction = Vector2.UP if moving else Vector2.ZERO
	player.requested_run = moving
	player.requested_jump = true
	var waves: Array[Vector3] = []
	var visible := false
	for frame in range(1, 80):
		await physics_frame
		player.requested_jump = false
		if frame == 12:
			player.attack(true)
		if frame == 14:
			player.attack(false)
		if player.has_ground_support():
			player.requested_direction = Vector2.ZERO
		var ring := lab._tool_slam_ring as MeshInstance3D
		if ring.visible and not visible:
			waves.append(ring.global_position)
		visible = ring.visible
	return waves

func check_inward(lab, platform: StaticBody3D, weapon: String, style: int, baby: bool) -> void:
	var player = lab.player
	player._reset_map_actor_at(Vector3(0, 0.01, 2.55), PI)
	var group = lab.get_node("Zombies")
	var label := "%s style %d baby %s" % [weapon, style, baby]
	if not group.spawn(player, Basis.IDENTITY, lab.get_node("CombatEffects"), false, baby):
		check(false, "Spawn target for " + label)
		return
	var zombie = group.get_child(0)
	zombie.position = Vector3(0, 2.001, -1.5)
	zombie.set_physics_process(false)
	zombie.max_health = 500
	zombie.health = 500
	zombie.reset_physics_interpolation()
	var waves := await slam(lab, true)
	check(landings.size() == 1 and landings[0].z > 0.0 and absf(landings[0].y - 2.0) < 0.03,
		"Land on the near edge for " + label)
	check(zombie.health < 500, "Hit the target on the cap for " + label)
	check(lab._slam_burst_receiver_id == platform.get_instance_id() and lab._slam_burst_point.z < -0.1,
		"Project the burst onto the stone in front for " + label)
	check(waves.size() == 1 and waves[0].z < -0.2 and waves[0].z >= -2.0
		and absf(waves[0].y - 2.0 - lab.GROUND_SLAM_HEIGHT) < 0.002, "One wave on the cap for " + label)
	print("INWARD ", label, " land=", landings, " waves=", waves, " hp=", zombie.health)
	zombie.free()

func check_seam(lab, expected: StaticBody3D, gap: float) -> void:
	lab.player._reset_map_actor_at(Vector3(0, 2.01, -1.35), PI)
	var waves := await slam(lab, false)
	check(landings.size() == 1 and waves.size() == 1, "One landing and wave at gap %s" % gap)
	check(lab._slam_burst_receiver_id == expected.get_instance_id(), "Burst respects gap %s" % gap)
	check(waves.size() == 1 and absf(waves[0].z - expected.position.z) <= 1.0, "Wave respects gap %s" % gap)
	print("SEAM gap=", gap, " land=", landings, " waves=", waves)

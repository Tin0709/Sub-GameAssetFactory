extends SceneTree
## Reproduce an interrupted pursuit pressed into the inside corner.
## Requires the private Field Set, ACT and terrain bundles. Physics runs at 60 Hz.
const Zombie := preload("res://scripts/mechanic_lab_zombie.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var lab = preload("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	for i in 22:
		await physics_frame
	lab._set_combat_audio(false)
	lab._lab_grass.set_grass_visible(false)
	var player = lab.player
	player.scripted_input = true
	var group = lab.get_node("Zombies")
	group.set_actions_stuff_animation(true)
	if not lab._select_arena_layout(2):
		printerr("Missing corner fixture")
		quit(1)
		return
	# The wall support detector uses this height to distinguish a high brace from a seated pose.
	var z_height_limit := Zombie.Ragdoll.STAGGER_SINGLE_SLIP_CHEST_HEIGHT
	var failures := 0
	var serial := 0
	for slot in lab.FIELD_SET:
		lab._select_weapon(slot)
		group._spawn_serial = 1
		serial += 1
		if player.rifle == null or not group.spawn(player, Basis.IDENTITY, lab.get_node("CombatEffects"), true, false):
			printerr("Missing Field Set or zombie")
			quit(1)
			return
		var z := group.get_child(-1) as Zombie
		z.set_physics_process(false)
		z.position = Vector3(-3.12, 0.02, -3.86)
		z.rotation.y = PI / 4.0 - 0.17
		z.health = 1
		z.reset_physics_interpolation()
		z.animation.play(Zombie.ActionsStuff.PURSUIT, 0.0)
		z.animation.advance(0.0)
		z.animation.seek(0.125, true)
		z.ragdoll.sample(1.0 / 60.0)
		await physics_frame
		z.ragdoll.sample(1.0 / 60.0)
		z._death_rng.seed = 22
		var strike: Dictionary = player.rifle.profile.strike.duplicate()
		strike.damage = 1
		var hit := {"collider": z, "position": z.ragdoll.bodies.Chest.global_position}
		group.strike_bolt(hit, Vector3(-1, 0, -1).normalized(), 100000020 + serial, strike, player.rifle.CLIP)
		z.set_physics_process(true)
		var landed := -1
		var height := INF
		var overlap := 0.0
		var gap := 0.0
		for tick in 74:
			await physics_frame
			if not is_instance_valid(z) or z._corpse_parked:
				break
			if not z.ragdoll.running:
				continue
			if z._corpse_landed and landed < 0:
				landed = tick
			height = z.ragdoll.bodies.Chest.global_position.y
			gap = maxf(gap, z.ragdoll.max_anchor_error())
			overlap = maxf(overlap, -z.ragdoll.minimum_corner_y())
		print("FIELD_CORNER ", lab.FIELD_SET[slot], " landed=", landed, " height=", height,
			" overlap=", overlap, " gap=", gap)
		if landed < 0 or height >= z_height_limit or overlap > 0.014 or gap > 0.12:
			failures += 1
		if is_instance_valid(z):
			z.free()
		await physics_frame
	lab.free()
	print("FIELD_CORNER_TEST failures=", failures, " profiles=", serial)
	quit(int(failures != 0 or serial != 5))

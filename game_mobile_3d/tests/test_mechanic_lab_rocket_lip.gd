extends SceneTree
## Compare the actual strike to a dense reference through the stone lip.
## The three original samples represent equal bands from 10% to 100% height.

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var lab = load("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	lab._set_combat_audio(false)
	lab.player.scripted_input = true
	for i in 15: await physics_frame
	var menu = lab.get_node("HUD/Weapon")
	menu.select(lab.Weapon.ROCKET_JUMPER)
	menu.item_selected.emit(menu.selected)
	var rocket = lab._rifle.rocket
	var group = lab.get_node("Zombies")
	group._load_baby_assets()
	if not group.prepare_mossy_wave() or not lab._select_arena_layout(3):
		quit(2)
		return
	await physics_frame
	var space = lab.get_world_3d().direct_space_state
	var failed := false
	for kind in ["adult", "baby", "mossy"]:
		var feet := Vector3(-1.8, 0.002, -1.35)
		group._spawn_at(feet, lab.player.global_position, lab.player, lab.get_node("CombatEffects"),
			true, kind == "baby", kind == "mossy")
		var actor = group.get_child(-1)
		actor.max_health = 100
		var peak_error := 0
		var pushes := 0
		var worst_jump := 0
		var last := -1
		for j in 41:
			var origin := Vector3(-1.8, 1.035, -2.04 - j * 0.01)
			var rays := 256
			var clear := 0
			var ray := PhysicsRayQueryParameters3D.create(origin, feet, 1)
			for k in rays:
				ray.to = feet + Vector3.UP * actor._body_height * (0.1 + 0.9 * (k + 0.5) / rays)
				clear += int(space.intersect_ray(ray).is_empty())
			var weight := (1.0 - smoothstep(0.0, rocket.R, feet.z - origin.z)) * clear / rays
			var expected := maxi(1, roundi(32 * weight)) if clear > 0 else 0
			actor.health = 100
			actor._knockback = Vector3.ZERO
			rocket.serial += 1
			rocket.burst(origin, [actor], Vector3.BACK, {actor: feet})
			var damage: int = 100 - actor.health
			peak_error = maxi(peak_error, absi(expected - damage))
			pushes += int(actor._knockback.z > 0.0)
			if last >= 0:
				worst_jump = maxi(worst_jump, absi(last - damage))
			last = damage
		print("LIP ", [kind, peak_error, worst_jump, pushes])
		failed = failed or peak_error > 1 or worst_jump > 5 or pushes != 41
		actor.queue_free()
		await physics_frame
	lab.free()
	print("LIP_FAILED ", failed)
	quit(int(failed))

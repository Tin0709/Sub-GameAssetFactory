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
	# Rising rays skim the near edge. Falling rays skim the far edge.
	# Include a fully hidden actor, a clear cap and diagonal corner paths.
	var max_fraction_error := 0.0
	var counts := [0, 0, 0]
	for point in [Vector3(-1.8, 0.002, -1.4), Vector3(-1.8, 1.002, -2.6),
			Vector3(0.3, 0.002, -2.5), Vector3(-1.8, 0.002, -5.8)]:
		for origin in [Vector3(-1.8, 0.035, -1.9), Vector3(-1.8, 0.75, -1.5),
				Vector3(-2, 1.6, -3.9), Vector3(-0.51, 1.035, -2.13),
				Vector3(-1.2, 0.4, -1.6), Vector3(-1.8, 1.035, -3.8)]:
			var boxes: Array[AABB] = group.blast_cover_boxes(origin)
			failed = failed or boxes.size() != 3
			for height in [1.125, 1.95]:
				var fraction: float = rocket._visible_body(origin, point, height, boxes)
				var ray := PhysicsRayQueryParameters3D.create(origin, point, 1)
				var clear := 0
				for k in 512:
					ray.to = point + Vector3.UP * height * (0.1 + 0.9 * (k + 0.5) / 512)
					clear += int(space.intersect_ray(ray).is_empty())
				counts[0 if clear == 0 else (2 if clear == 512 else 1)] += 1
				max_fraction_error = maxf(max_fraction_error, absf(fraction - clear / 512.0))
	print("COVER ", [counts, max_fraction_error])
	failed = failed or counts.has(0) or max_fraction_error > 0.003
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
		var previous_speed := INF
		var peak_speed_step := 0.0
		for j in 41:
			var origin := Vector3(-1.8, 1.035, -2.04 - j * 0.01)
			var rays := 256
			var clear := 0
			var ray := PhysicsRayQueryParameters3D.create(origin, feet, 1)
			for k in rays:
				ray.to = feet + Vector3.UP * actor._body_height * (0.1 + 0.9 * (k + 0.5) / rays)
				clear += int(space.intersect_ray(ray).is_empty())
			var distance := feet.z - origin.z
			var splash := 32.0 * (1.0 - smoothstep(0.0, rocket.R, distance))
			var open_damage := lerpf(105.0, splash, smoothstep(0.466, 0.896, distance))
			var expected := maxi(1, roundi(open_damage * clear / rays)) if clear > 0 else 0
			actor.health = 100
			actor._knockback = Vector3.ZERO
			rocket.serial += 1
			rocket.burst(origin, [actor], Vector3.BACK, {actor: feet})
			var damage: int = 100 - actor.health
			peak_error = maxi(peak_error, absi(expected - damage))
			var speed: float = actor._knockback.z
			pushes += int(speed > 0.0)
			if is_finite(previous_speed):
				peak_speed_step = maxf(peak_speed_step, absf(previous_speed - speed))
				failed = failed or speed > previous_speed + 0.001
			previous_speed = speed
			if last >= 0:
				worst_jump = maxi(worst_jump, absi(last - damage))
			last = damage
		print("LIP ", [kind, peak_error, worst_jump, pushes, peak_speed_step])
		failed = failed or peak_error > 1 or worst_jump > 5 or pushes != 41
		actor.queue_free()
		await physics_frame
	lab.free()
	print("LIP_FAILED ", failed)
	quit(int(failed))

extends SceneTree

const LAB := preload("res://scenes/dev/MechanicLab.tscn")

var failures: Array[String] = []

func _initialize() -> void:
	run.call_deferred()

func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)

func slow_updates(lab: Node3D, count: int, early_crowd := false) -> int:
	var prepared := 0
	for i in count:
		lab.set("_last_combat_preparation_frame_us", Time.get_ticks_usec() - 70000)
		prepared += int(lab._prepare_combat_resource(early_crowd))
	return prepared

func fast_update(lab: Node3D, early_crowd := false) -> bool:
	lab.set("_last_combat_preparation_frame_us", Time.get_ticks_usec())
	return lab._prepare_combat_resource(early_crowd)

func run() -> void:
	var lab := LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	if lab._can_prepare_ranged_cover():
		check(not lab._body_wall_mask._variants.is_empty(), "Scene entry prepares the body cover shader before its first draw")
		check(lab._body_wall_mask._prepared_surfaces.is_empty(), "Body cover samples still wait for the first scene draw")
	lab.set_process(false)
	lab._set_combat_audio(false)
	if lab._can_prepare_ranged_cover():
		var body_draw := -1
		var landing_draw := -1
		var covered_dust_draw := -1
		var effects := lab.get_node("CombatEffects")
		for frame in 4:
			await RenderingServer.frame_pre_draw
			if effects.has_node("RangedBodyCoverPipelineSample"):
				body_draw = frame
			if effects.has_node("LandingDustPipelineSample"):
				landing_draw = frame
			if effects.has_node("CoveredGroundSmokePipelineSample"):
				covered_dust_draw = frame
			await RenderingServer.frame_post_draw
		check(body_draw >= 0 and landing_draw == body_draw + 1 and covered_dust_draw == landing_draw + 1,
			"Body cover and the two landing dust samples use three successive draws")
	# Exercise the paced fallback even on renderers that prepare at scene entry.
	lab._next_projectile_shader = 0
	var previous_cap := Engine.max_fps
	Engine.max_fps = 60
	for i in 8:
		await physics_frame
	var player: CharacterBody3D = lab.player
	check(player.is_on_floor(), "The idle player has floor support")

	lab.set("_last_combat_preparation_frame_us", Time.get_ticks_usec() - 1000000)
	check(not lab._prepare_combat_resource(), "A single long frame does not open a preparation slot")
	check(slow_updates(lab, 5, true) == 0, "Slow frames during crowd spawning do not prepare projectile shaders")
	check(slow_updates(lab, 3) == 0 and lab._next_projectile_shader == 0,
		"Slow idle frames wait before starting renderer work")
	check(slow_updates(lab, 1) == 1 and lab._next_projectile_shader == 1,
		"Sustained slow idle frames prepare one shader")

	check(slow_updates(lab, 3) == 0, "The quiet interval restarts after each preparation item")
	player.set("combat_requested", true)
	check(slow_updates(lab, 5) == 0, "Combat input always takes priority over preparation")
	player.set("combat_requested", false)
	check(slow_updates(lab, 3) == 0, "The slow slot waits for fresh idle time after combat")
	player.set("scripted_input", true)
	player.set("requested_direction", Vector2.RIGHT)
	check(slow_updates(lab, 5) == 0, "Movement input blocks slow preparation slots")
	player.set("requested_direction", Vector2.ZERO)
	check(slow_updates(lab, 3) == 0, "The slow slot waits for fresh idle time after movement")
	check(slow_updates(lab, 9) == 3 and lab._next_projectile_shader == 4,
		"Slow idle updates finish the remaining projectile shaders one per interval")

	var group := lab.get_node("Zombies")
	check(group.spawn(player, Basis.IDENTITY, lab.get_node("CombatEffects"), true),
		"The fixture can create a live zombie")
	check(slow_updates(lab, 5) == 0, "Slow preparation yields while a zombie is present")
	for zombie in group.get_children():
		zombie.free()

	var queued_clips: int = lab._pending_crossbow_clips.size()
	check(queued_clips > 0, "The fixture includes Crossbow assets queued for idle")
	var feedback_requested := [0]
	lab._pending_crowd_feedback_samples.clear()
	lab._pending_crowd_feedback_samples.append(func() -> Node3D:
		feedback_requested[0] += 1
		return null)
	check(slow_updates(lab, 5, true) == 0 and feedback_requested[0] == 0,
		"Slow frames during crowd spawning leave feedback samples queued")
	check(slow_updates(lab, 4) == 1 and feedback_requested[0] == 1,
		"Sustained slow idle updates can prepare a crowd feedback sample")
	var samples_requested := [0]
	lab._pending_melee_pipeline_samples.push_front(func() -> Node3D:
		samples_requested[0] += 1
		return null)
	check(slow_updates(lab, 4) == 1 and samples_requested[0] == 1,
		"Slow idle updates can prepare a melee renderer sample after the projectile shaders")
	lab._pending_melee_pipeline_samples.clear()
	check(slow_updates(lab, 8) == 0 and lab._pending_crossbow_clips.size() == queued_clips,
		"Slow slots do not import Crossbow clips")
	check(fast_update(lab) and lab._pending_crossbow_clips.size() == queued_clips - 1,
		"A normal frame can still prepare a Crossbow clip")

	lab._pending_crossbow_clips.clear()
	lab._pending_crossbow_mesh_loads.clear()
	lab._pending_crossbow_action.clear()
	var gauntlet_clips: int = lab._pending_gauntlet_clips.size()
	check(gauntlet_clips == 7, "Both Gauntlets share seven queued source clips")
	if gauntlet_clips > 0:
		var entry: Dictionary = lab._pending_gauntlet_clips[0]
		player.prepare_gauntlet_clip({"path": entry.path + ".missing", "sha256": entry.sha256})
		player.prepare_gauntlet_clip({"path": entry.path, "sha256": ""})
		check(player.get("_prepared_gauntlet_clips").is_empty(), "Missing or unverified files never enter the cache")
	check(slow_updates(lab, 8) == 0 and not fast_update(lab, true),
		"Slow and crowd-spawn frames leave Gauntlets clips waiting")
	player.set("requested_direction", Vector2.RIGHT)
	check(not fast_update(lab), "Movement gets priority over Gauntlets clips on fast frames")
	player.set("requested_direction", Vector2.ZERO)
	player.set("combat_requested", true)
	check(not fast_update(lab), "Combat input gets priority over Gauntlets clips on fast frames")
	player.set("combat_requested", false)
	check(group.spawn(player, Basis.IDENTITY, lab.get_node("CombatEffects"), true),
		"The fixture can create a live zombie before Gauntlets preparation")
	check(not fast_update(lab) and lab._pending_gauntlet_clips.size() == gauntlet_clips,
		"A live wave leaves Gauntlets clips waiting")
	for zombie in group.get_children():
		zombie.free()
	check(fast_update(lab) and lab._pending_gauntlet_clips.size() == gauntlet_clips - 1
			and player.get("_prepared_gauntlet_clips").size() == 1,
		"One quiet Gauntlets slot stages one validated clip")
	var ranged_cache_count: int = player.get("_prepared_crossbow_clips").size()
	lab._select_weapon(lab.Weapon.GAUNTLETS)
	check(lab._equipped_weapon == lab.Weapon.GAUNTLETS and lab._pending_gauntlet_clips.is_empty()
			and player.get("_prepared_gauntlet_clips").is_empty(),
		"Selecting Gauntlets with a partial cache imports the rest and releases the staging scenes")
	check(player.get("_prepared_crossbow_clips").size() == ranged_cache_count,
		"Selecting Gauntlets leaves Crossbow clips available")

	# Headless trials do not normally request mobile GPU preparation.
	lab._pending_field_shaders.assign([lab.Rifle.FieldFX.Pulse, lab.Rifle.FieldFX.Brass])
	player.set("requested_direction", Vector2.RIGHT)
	check(not fast_update(lab), "Field preparation yields to movement")
	player.set("requested_direction", Vector2.ZERO)
	check(slow_updates(lab, 5) == 0 and not fast_update(lab, true),
		"Slow frames and crowd spawning skip Field preparation")
	for remaining in [1, 0]:
		check(fast_update(lab) and lab._pending_field_shaders.size() == remaining and lab._rifle == null,
			"One shader per quiet frame without arming a rifle")

	var dive_samples := [0]
	var dive_sample := func() -> Node3D:
		dive_samples[0] += 1
		return null
	lab._pending_air_attack_pipeline_samples.assign([dive_sample])
	lab._pending_melee_pipeline_samples.assign([dive_sample])
	check(player.drop_for_lab(5.0), "The preparation fixture starts the Lab drop")
	for i in 2:
		await physics_frame
	check(not fast_update(lab), "An ordinary fall keeps dive preparation queued")
	player.attack(true)
	for i in 2:
		await physics_frame
	check(player.combo.phase == &"air_attack" and not player.is_on_floor(),
		"The player is performing an aerial attack before touchdown")
	check(slow_updates(lab, 1) == 0 and not fast_update(lab, true) and dive_samples[0] == 0,
		"Slow or crowd spawn frames leave the airborne effect sample queued")
	check(fast_update(lab) and dive_samples[0] == 1
		and lab._pending_air_attack_pipeline_samples.is_empty() and lab._pending_melee_pipeline_samples.is_empty(),
		"An available frame in an active dive prepares one shared sample without queuing it twice")
	player.attack(false)

	Engine.max_fps = previous_cap
	lab.free()
	print("LAB_SLOW_RENDERER_PREPARATION failures=", failures)
	quit(0 if failures.is_empty() else 1)

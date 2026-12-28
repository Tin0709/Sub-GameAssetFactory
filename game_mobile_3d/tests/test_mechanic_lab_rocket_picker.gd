extends SceneTree
## Run with --rendering-method mobile --audio-driver Dummy --fixed-fps 60.
## --headless injects only the pending shader queue for scheduling checks.
var failures := []

func _initialize() -> void:
	run.call_deferred()

func check(condition: bool, label: String) -> void:
	if not condition:
		failures.append(label)

func run() -> void:
	var lab = load("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	lab.player.scripted_input = true
	lab._set_combat_audio(false)
	for i in 15:
		await physics_frame
	var group = lab.get_node("Zombies")
	var base: Vector3 = lab.player.global_position
	lab.camera.size = lab.MAX_CAMERA_SIZE
	for i in 100:
		var at := base + Vector3((i % 11 - 5) * 0.98, 0, 8.0 + floori(i / 11.0) * 0.98)
		group._spawn_at(at, base, lab.player, lab.get_node("CombatEffects"), true, false, false)
		var actor = group.get_child(-1)
		actor._play_loop(actor.IDLE)
		actor.investigate_shot(base, Engine.get_physics_frames())
	var menu: OptionButton = lab.get_node("HUD/Weapon")
	var queue: Array = lab._pending_field_shaders
	if DisplayServer.get_name() == "headless":
		queue.assign([lab.Rifle.FieldFX.Pulse, lab.Rifle.FieldFX.Brass])
		queue.append_array(lab.ROCKET_SHADERS)
	check(queue.size() == 5, "expected cold shader queue")
	if DisplayServer.get_name() == "headless":
		lab._last_combat_preparation_frame_us = Time.get_ticks_usec()
		lab._prepare_combat_resource()
		check(queue.size() == 5, "closed picker")
		menu.show_popup()
		lab._last_combat_preparation_frame_us = Time.get_ticks_usec() - 70000
		lab._prepare_combat_resource()
		check(queue.size() == 5, "slow frame")
		lab._last_combat_preparation_frame_us = Time.get_ticks_usec()
		lab._prepare_combat_resource(true)
		check(queue.size() == 5, "crowd spawn")
		lab._last_combat_preparation_frame_us = Time.get_ticks_usec()
		lab._prepare_combat_resource()
		check(queue.size() == 4, "one shader in available slot")
		check(not lab._prepare_combat_resource() and queue.size() == 4, "recovery frame")
	else:
		menu.show_popup()
	var last := Time.get_ticks_usec()
	var worst := 0
	for i in 24:
		await physics_frame
		var now := Time.get_ticks_usec()
		worst = maxi(worst, now - last)
		last = now
	check(menu.get_popup().visible and lab._rifle == null, "picker remains open without arming")
	menu.get_popup().hide()
	check(queue.size() >= 2 and queue[0] == lab.Rifle.FieldFX.Pulse and queue[1] == lab.Rifle.FieldFX.Brass,
		"conventional shaders stay queued")
	var visible := 0
	for actor in group.get_children():
		if actor.is_visible_in_tree() and lab.camera.is_position_in_frustum(actor.combat_center()):
			visible += 1
	check(visible == 100, "all actors in view")
	var pending := queue.size()
	var start := Time.get_ticks_usec()
	menu.select(lab.Weapon.ROCKET_JUMPER)
	menu.item_selected.emit(lab.Weapon.ROCKET_JUMPER)
	var equip_us := Time.get_ticks_usec() - start
	check(lab._equipped_weapon == lab.Weapon.ROCKET_JUMPER and lab._rifle.fx == null and queue.size() == 2,
		"selection consumes remaining launcher shaders only")
	print("ROCKET_PICKER_CROWD ", [visible, pending, worst, equip_us], " failures=", failures)
	lab.free()
	quit(int(not failures.is_empty()))

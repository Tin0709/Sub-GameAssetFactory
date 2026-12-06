extends SceneTree

const Lab := preload("res://scenes/dev/MechanicLab.tscn")
const LabCombo := preload("res://scripts/mechanic_lab_combo.gd")
const CurvedGreatsword := 2

var failures: Array[String] = []

func _initialize() -> void:
	run.call_deferred()

func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
		printerr("FAIL ", message)

func ticks(count: int) -> void:
	for i in count:
		await physics_frame

func attack(pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = KEY_E
	event.pressed = pressed
	root.push_input(event, true)

func run() -> void:
	var lab = Lab.instantiate()
	root.add_child(lab)
	current_scene = lab
	lab._set_combat_audio(false)
	var slider := lab.get_node_or_null("HUD/Hitstop/Slider") as HSlider
	check(slider != null, "The Lab exposes the hitstop control")
	if slider == null:
		quit(1)
		return
	check(slider.value == 0.0 and slider.max_value == 60.0, "The experiment starts at 0 ms and is bounded")
	var baseline: Dictionary = await replay(lab, slider, 0.0, true)
	var tuned: Dictionary = await replay(lab, slider, 60.0, true)
	check(baseline.hits == [2, 2, 2] and tuned.hits == baseline.hits,
		"The three-strike chain still damages both enemies once per swing")
	check(baseline.clips == tuned.clips and tuned.clips.size() == 3,
		"Held input follows the same three attack links")
	check(tuned.held_ticks >= 9 and tuned.held_ticks <= 12,
		"Two targets trigger one 60 ms pause per strike")
	check(tuned.fx_advanced and tuned.combo_matches_pose and tuned.world_advanced,
		"The pose and montage hold while the simulation and effects continue")
	check(tuned.corpse_ticks > 0, "A lethal victim enters and advances its ragdoll during the hold")
	check(tuned.last_contact - baseline.last_contact in [7, 8],
		"The contact-to-contact delay includes both earlier pauses")

	var miss: Dictionary = await replay(lab, slider, 60.0, false)
	var normal_miss: Dictionary = await replay(lab, slider, 0.0, false)
	check(miss.held_ticks == 0 and miss.clips == normal_miss.clips
		and miss.end_tick == normal_miss.end_tick, "Whiffs advance at normal speed")
	for hitstop: float in [0.0, 60.0]:
		var tapped: Dictionary = await replay(lab, slider, hitstop, true, true)
		check(tapped.clips == baseline.clips.slice(0, 2) and tapped.hits == [2, 2],
			"A released tap on confirmed contact plays exactly one follow-up at %.0f ms" % hitstop)
	check_clock_partition(lab.player.combo)
	await check_turn_during_hitstop(lab, slider)
	print("MECHANIC_LAB_HITSTOP ", JSON.stringify({"failures": failures, "baseline": baseline, "tuned": tuned}))
	quit(0 if failures.is_empty() else 1)

func check_clock_partition(source: RefCounted) -> void:
	for rate in [30, 60, 120]:
		var combo := LabCombo.new()
		combo.setup(source.clips)
		combo.native_enabled = true
		combo.native_windows = source.native_windows
		combo.native_input_policy = "live_hold"
		combo.native_tap_buffer_seconds = 0.02
		combo.phase = &"attack"
		combo.time = 0.05
		combo.serial = 8
		combo._impact_sent = true
		combo.pause_after_contact(8, 0.055)
		combo.request_attack()
		var total := 0.0
		for i in rate:
			var step := minf(1.0 / rate, combo.impact_pause_left)
			if step <= 0.0:
				break
			var plan := combo.movement_plan(step)
			check(plan.size() == 1 and not plan[0].move, "The capsule plan holds during the whole paused interval")
			total += step
			combo.advance(step)
		check(is_equal_approx(total, 0.055) and is_equal_approx(combo.time, 0.05)
			and is_equal_approx(combo.clock, 0.055)
			and is_equal_approx(combo.buffer_until - combo.clock, 0.02),
			"A partitioned hold preserves the pose and buffered tap at %d Hz" % rate)
		combo.pause_after_contact(8, 0.06)
		check(combo.impact_pause_left == 0.0, "Repeated contacts cannot restart a completed pause")
		combo.serial += 1
		combo.pause_after_contact(9, 0.06)
		combo.cancel()
		check(combo.impact_pause_left == 0.0 and not combo.active(), "Cancellation clears an active pause")

func check_turn_during_hitstop(lab, slider: HSlider) -> void:
	lab.reset_player()
	lab.player.scripted_input = true
	lab.player.requested_direction = Vector2.ZERO
	slider.value = 60.0
	await ticks(12)
	lab.get_node("HUD/SpawnZombie").pressed.emit()
	var target = lab.get_node("Zombies").get_child(0)
	target.set_physics_process(false)
	target.position = lab.player.global_position + lab.player.visual.global_basis.z * 1.25
	target.health = 300
	var player = lab.player
	attack(true)
	for i in Engine.physics_ticks_per_second:
		await physics_frame
		if player.combo.impact_pause_left > 0.0:
			break
	attack(false)
	check(player.combo.impact_pause_left > 0.0 and target.health < 300, "A live hit starts the facing test")
	var facing := player.visual.global_basis.z as Vector3
	var stick := Vector3(facing.z, 0.0, -facing.x).normalized()
	player.requested_direction = Vector2(stick.x, stick.z)
	var step := 1.0 / Engine.physics_ticks_per_second
	var prior_yaw: float = player.visual.rotation.y
	var prior_tip: Vector3 = player.marker_tip.global_position
	for frame in ceili(0.06 / step):
		if player.combo.impact_pause_left < step - 0.000001:
			break
		await physics_frame
	check(absf(wrapf(player.visual.rotation.y - prior_yaw, -PI, PI)) < 0.00001
		and player.marker_tip.global_position.distance_to(prior_tip) < 0.001,
		"The whole attack pose stays planted while a direction is held in hitstop")
	var open_time := step - float(player.combo.impact_pause_left)
	prior_yaw = player.visual.rotation.y
	await physics_frame
	var turned := absf(wrapf(player.visual.rotation.y - prior_yaw, -PI, PI))
	check(is_equal_approx(turned, player.ground_turn_rate * open_time),
		"Turning resumes on the unpaused part of the tick without a full-frame snap")

func replay(lab: Node3D, slider: HSlider, milliseconds: float, has_targets: bool,
		tap_after_hit := false) -> Dictionary:
	var weapon := lab.get_node("HUD/Weapon") as OptionButton
	var group := lab.get_node("Zombies")
	for actor in group.get_children():
		actor.free()
	lab.reset_player()
	await ticks(12)
	weapon.select(CurvedGreatsword)
	weapon.item_selected.emit(CurvedGreatsword)
	check(weapon.selected == CurvedGreatsword, "Curved Greatsword is equipped for each replay")
	slider.value = milliseconds
	await ticks(12)
	var victim
	for x in [-0.36, 0.36] if has_targets else []:
		lab.get_node("HUD/SpawnZombie").pressed.emit()
		var zombie = group.get_children().back()
		zombie.set_physics_process(false)
		zombie.health = 200
		zombie.position = Vector3(x, 0.0, 1.3 if x > 0.0 else 1.2)
		if x > 0.0:
			victim = zombie
			victim.health = 20

	var contacts := {}
	var clips: Array[String] = []
	var start_tick := Engine.get_physics_frames()
	var contact_at := [-1]
	var hit := func(_point, _direction, _clip, _index, serial, lethal):
		contacts[serial] = contacts.get(serial, 0) + 1
		contact_at[0] = Engine.get_physics_frames() - start_tick
		if lethal and is_instance_valid(victim):
			victim.set_physics_process(true)
	var accepted := func(_index, clip, _serial): clips.append(clip)
	group.sabre_contact.connect(hit)
	lab.player.attack_accepted.connect(accepted)
	var hold_ticks := 0
	var corpse_ticks := 0
	var effects_advanced := true
	var combo_matches_pose := true
	var world_advanced := true
	var end_tick := 0
	var did_tap := false
	var expected_links := 2 if tap_after_hit else 3
	attack(true)
	if tap_after_hit:
		attack(false)
	for tick in 245:
		var prior: float = lab.player.combo.time
		var prior_pose: float = lab.player.animation_player.current_animation_position
		var prior_serial: int = lab.player.combo.serial
		var prior_fx: float = lab.player.effects.clock
		var prior_simulation: float = lab.player.simulation_clock
		var prior_age: float = victim._corpse_age if is_instance_valid(victim) else 0.0
		var was_attacking: bool = lab.player.combo.phase == &"attack"
		await physics_frame
		if (was_attacking and lab.player.combo.serial == prior_serial and
				is_equal_approx(lab.player.combo.time, prior)):
			hold_ticks += 1
			combo_matches_pose = combo_matches_pose and is_equal_approx(
				lab.player.animation_player.current_animation_position, prior_pose)
			effects_advanced = effects_advanced and lab.player.effects.clock > prior_fx
			world_advanced = world_advanced and lab.player.simulation_clock > prior_simulation
			if is_instance_valid(victim) and victim.ragdoll.running and victim._corpse_age > prior_age:
				corpse_ticks += 1
		if tap_after_hit and not did_tap and not contacts.is_empty():
			attack(true)
			attack(false)
			did_tap = true
		if clips.size() == expected_links:
			attack(false)
			if not lab.player.combo.active():
				end_tick = tick
				break
	attack(false)
	group.sabre_contact.disconnect(hit)
	lab.player.attack_accepted.disconnect(accepted)
	return {"hits": contacts.values(), "clips": clips, "held_ticks": hold_ticks, "last_contact": contact_at[0],
		"fx_advanced": effects_advanced, "combo_matches_pose": combo_matches_pose,
		"world_advanced": world_advanced, "end_tick": end_tick, "corpse_ticks": corpse_ticks}

extends SceneTree

const ContactSparks := preload("res://scripts/mechanic_lab_contact_sparks.gd")
const DamageNumbers := preload("res://scripts/mechanic_lab_damage_numbers.gd")
const HealthBars := preload("res://scripts/mechanic_lab_health_bars.gd")
const MovementDust := preload("res://scripts/mechanic_lab_movement_dust.gd")
const Crossbow := preload("res://scripts/mechanic_lab_cross_pollinator.gd")

class HealthBarOwner extends Node3D:
	var bar_slot := -1

class FlashMonitor extends Node:
	var zombie: CharacterBody3D
	var actor: CharacterBody3D
	var hit := false
	var contact_time := -1.0
	var values: Array[float] = []
	var sparks: MultiMeshInstance3D
	var numbers: MultiMeshInstance3D
	var light: OmniLight3D
	var spark_counts: Array[int] = []
	var first_body_clock := INF
	var first_flash_clock := INF
	var first_streak_clock := INF
	var last_clock_without_streak := -INF
	var first_health_clock := INF
	var first_number_clock := INF
	var first_number_age := INF

	func _process(_delta: float) -> void:
		if hit:
			var mesh := zombie.get("_mesh") as MeshInstance3D
			var parameter: Variant = mesh.get_instance_shader_parameter("hit_flash")
			var weight := float(parameter) if parameter != null else 0.0
			values.append(weight)
			var clock: float = actor.render_presenter.display_clock
			if weight > 0.0 and is_inf(first_body_clock):
				first_body_clock = clock
			if is_inf(first_health_clock) and zombie._feedback._health_ratio < 1.0:
				first_health_clock = clock
			if is_inf(first_number_clock) and numbers.multimesh.visible_instance_count > 0:
				first_number_clock = clock
				first_number_age = numbers._numbers.front().age
			if light.visible and light.light_energy > 0.0 and is_inf(first_flash_clock):
				first_flash_clock = clock
			if sparks != null:
				var count := sparks.multimesh.visible_instance_count
				spark_counts.append(count)
				if is_inf(first_streak_clock):
					if count > 0:
						first_streak_clock = clock
					else:
						last_clock_without_streak = clock

	func sample_contact(_index: int, _clip: String, _serial: int, sample: float) -> void:
		if hit and contact_time < 0.0:
			contact_time = sample

var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, description: String) -> void:
	if not condition:
		failures.append(description)
		printerr("FAIL ", description)

func ticks(count: int) -> void:
	for i in count:
		await physics_frame

func attack(pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = KEY_E
	event.pressed = pressed
	root.push_input(event, true)

func check_hit(fatal: bool) -> void:
	var lab = preload("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	var group := lab.get_node("Zombies")
	await ticks(13)
	lab.get_node("HUD/BaseZombieToggle").button_pressed = fatal
	lab.get_node("HUD/SpawnZombie").pressed.emit()
	check(group.get_child_count() == 1, "A verified zombie spawns")
	if group.get_child_count() != 1:
		lab.free()
		return
	var zombie = group.get_child(0)
	var monitor := FlashMonitor.new()
	monitor.zombie = zombie
	monitor.actor = lab.player
	monitor.sparks = lab.get_node_or_null("ContactSparks/Streaks") as MultiMeshInstance3D
	monitor.numbers = lab.get_node("CombatEffects/ZombieDamageNumbers") as MultiMeshInstance3D
	monitor.light = lab.get_node("CombatImpactLight")
	check(monitor.sparks != null, "Lab initializes the private source spark renderer")
	monitor.process_priority = 100
	lab.add_child(monitor)
	group.sabre_contact.connect(func(_point, _direction, _clip, _index, _serial, _lethal): monitor.hit = true)
	lab.player.grounded_sabre_impact.connect(monitor.sample_contact)
	await ticks(38)
	attack(true)
	await ticks(2)
	attack(false)
	await ticks(36)
	var visible: Array[float] = monitor.values.filter(func(weight: float): return weight > 0.0)
	check(not visible.is_empty() and is_equal_approx(visible[0], 1.0),
		"First displayed hit frame uses full body flash (fatal: %s)" % fatal)
	check(not monitor.values.is_empty() and is_zero_approx(monitor.values.back())
		and zombie._mesh.material_overlay == null and not zombie.is_processing(),
		"The temporary overlay clears and stops updating (fatal: %s)" % fatal)
	check(zombie.health == (0 if fatal else 36) and zombie.ragdoll.running == fatal,
		"Flash leaves damage and ragdoll handoff intact (fatal: %s)" % fatal)
	check(not monitor.spark_counts.is_empty() and monitor.spark_counts.max() >= 6
		and monitor.spark_counts.max() <= 12 and monitor.spark_counts.back() == 0,
		"Body contact starts a bounded spark burst that fades (fatal: %s)" % fatal)
	check(monitor.contact_time >= 0.0 and is_finite(monitor.first_streak_clock)
		and monitor.first_streak_clock >= monitor.contact_time - ContactSparks.CONTACT_TIME_EPSILON
		and monitor.last_clock_without_streak < monitor.contact_time - ContactSparks.CONTACT_TIME_EPSILON
		and is_equal_approx(monitor.first_flash_clock, monitor.first_streak_clock),
		"Grounded contact light and sparks begin together on the first eligible frame (fatal: %s)" % fatal)
	check(is_finite(monitor.first_body_clock) and is_equal_approx(monitor.first_body_clock, monitor.first_streak_clock),
		"The body flash begins with sparks on the displayed contact pose (fatal: %s)" % fatal)
	check(is_finite(monitor.first_health_clock) and is_equal_approx(monitor.first_health_clock, monitor.first_streak_clock),
		"The overhead health updates on the displayed contact pose (fatal: %s)" % fatal)
	check((zombie._feedback.bar_slot < 0) == fatal,
		"The contact presentation removes the bar only for a lethal hit")
	check(is_finite(monitor.first_number_clock) and is_equal_approx(monitor.first_number_clock, monitor.first_streak_clock)
		and is_zero_approx(monitor.first_number_age),
		"The damage number starts at age zero on the displayed contact pose (fatal: %s)" % fatal)
	print("MELEE_FEEDBACK_ONSET fatal=", fatal, " bar=", monitor.first_health_clock - monitor.contact_time,
		" glyphs=", monitor.first_number_clock - monitor.contact_time, " spark=", monitor.first_streak_clock - monitor.contact_time)
	print("BODY_FLASH_ONSET fatal=", fatal, " body=", monitor.first_body_clock - monitor.contact_time,
		" spark=", monitor.first_streak_clock - monitor.contact_time)
	print("BODY_FLASH fatal=", fatal, " samples=", monitor.values.slice(0, 11))
	lab.free()

func check_spark_off_budget() -> void:
	var lab = load("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	await ticks(12)
	var picker := lab.get_node("HUD/ImpactFxPanel/Rows/ContactSparkQuality") as OptionButton
	var off := picker.get_item_index(3)
	check(off >= 0, "Impact settings include a dedicated no-particle budget")
	if off < 0:
		lab.free()
		return
	var sparks := lab.get_node("ContactSparks") as ContactSparks
	var zombie_group = lab.get_node("Zombies")
	var actor: CharacterBody3D = lab.player
	var point: Vector3 = actor.global_position + Vector3.UP + actor.visual.global_basis.z
	sparks.queue_contact(point, Vector3.FORWARD, 0.0)
	sparks._process(0.0)
	sparks.queue_contact(point, Vector3.FORWARD, 0.0, 1000.0)
	check(sparks._streaks.visible_instance_count > 0 and sparks._pending.size() == 1,
		"The fixture has both active and waiting melee sparks")
	picker.select(off)
	picker.item_selected.emit(off)
	check(sparks._streaks.visible_instance_count == 0 and sparks._pending.is_empty() and not sparks.is_processing(),
		"Off clears both active and waiting melee sparks")

	check(zombie_group.spawn(actor, Basis.IDENTITY, lab.get_node("CombatEffects")), "The melee target spawns")
	var target = zombie_group.get_child(0)
	target.set_physics_process(false)
	target.global_position = actor.global_position + actor.visual.global_basis.z * 1.4
	var original_health: int = target.health
	attack(true)
	await ticks(2)
	attack(false)
	var displayed := false
	for tick in 45:
		await process_frame
		if target.health < original_health and lab._impact_light.visible \
				and float(target._mesh.get_instance_shader_parameter("hit_flash")) > 0.0:
			displayed = true
			break
	check(displayed, "A real attack still deals damage and presents the light and body flash")
	check(sparks._streaks.visible_instance_count == 0 and sparks._pending.is_empty() and not sparks.is_processing(),
		"The real attack does not enqueue or process any melee sparks in Off")

	for tick in 60:
		await physics_frame
	var weapons := lab.get_node("HUD/Weapon") as OptionButton
	for weapon_index: int in [lab.Weapon.CROSS_POLLINATOR, lab.Weapon.BOW]:
		weapons.select(weapon_index)
		weapons.item_selected.emit(weapon_index)
		var weapon = lab._crossbow if weapon_index == lab.Weapon.CROSS_POLLINATOR else lab._bow
		if weapon == null:
			check(false, "The ranged weapon is available for the Off replay")
			continue
		var cover_queries := [0]
		var original_cover: Callable = weapon.spark_cover
		weapon.spark_cover = func(hit: Dictionary) -> Dictionary:
			cover_queries[0] += 1
			# The synthetic floor hits have no receiver shape.
			var query := hit.duplicate()
			query.get_or_add("rid", RID())
			query.get_or_add("shape", -1)
			return original_cover.call(query)
		var incoming := {"position": point, "normal": Vector3.UP}
		var shown := [0]
		var presented := func(_hit: Dictionary): shown[0] += 1
		weapon.impact_presented.connect(presented)
		weapon._queue_impact(incoming, Vector3.DOWN, false, true, 10.0, 0.01)
		weapon._present_impacts(INF, 10.1)
		weapon.impact_sparks.present(10.1)
		check(cover_queries[0] == 0 and weapon.impact_sparks.multimesh.visible_instance_count == 0
			and shown[0] == 1, "The projectile presents its impact with no spark work")
		# A cue generated while Off must not gain unoccluded sparks after re-enabling.
		weapon._queue_impact({"position": point, "normal": Vector3.UP}, Vector3.DOWN, false, true, 12.0, 0.01)
		picker.select(0)
		picker.item_selected.emit(0)
		weapon._present_impacts(INF, 12.1)
		weapon.impact_sparks.present(12.1)
		check(weapon.impact_sparks.multimesh.visible_instance_count == 0 and shown[0] == 2,
			"Re-enabling the particles never adds sparks to an impact recorded in Off")
		weapon._queue_impact({"position": point, "normal": Vector3.UP}, Vector3.DOWN, false, true, 13.0, 0.01)
		weapon._present_impacts(INF, 13.1)
		weapon.impact_sparks.present(13.1)
		check(cover_queries[0] == 1 and weapon.impact_sparks.multimesh.visible_instance_count > 0 and shown[0] == 3,
			"A fresh projectile hit starts drawing sparks after re-enabling")
		weapon._queue_impact({"position": point, "normal": Vector3.UP}, Vector3.DOWN, false, true, 14.0, 0.01)
		picker.select(off)
		picker.item_selected.emit(off)
		check(weapon.impact_sparks.multimesh.visible_instance_count == 0,
			"Off also clears an active ranged burst")
		var saved: Dictionary = lab._capture_tuning()
		picker.select(0)
		picker.item_selected.emit(0)
		weapon.refresh_impact_cover()
		weapon._present_impacts(INF, 14.1)
		weapon.impact_sparks.present(14.1)
		check(cover_queries[0] == 2 and weapon.impact_sparks.multimesh.visible_instance_count == 0 and shown[0] == 4,
			"Switching Off cancels only the sparks of impacts that were waiting")
		lab._apply_tuning(saved)
		check(picker.get_selected_id() == picker.get_item_id(off),
			"Saved tuning restores the Off spark budget")
		weapon.impact_presented.disconnect(presented)
		weapon.spark_cover = original_cover
	lab.free()
	await process_frame

func run() -> void:
	# Keep unattended synthetic input separate from the foreground window.
	# The player must still cancel a held attack on a real focus loss.
	if "--unfocused-window" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless":
		root.set_flag(Window.FLAG_NO_FOCUS, true)
		var deadline := Time.get_ticks_msec() + 15000
		while root.has_focus() and Time.get_ticks_msec() < deadline:
			await create_timer(0.1).timeout
		if root.has_focus():
			printerr("Hit feedback trial could not run in the background")
			quit(2)
			return
	if OS.get_cmdline_user_args().has("--projectile-contact-order"):
		await check_projectile_contact_order(true)
		await check_projectile_contact_order(false)
		print("LAB_PROJECTILE_CONTACT_ORDER failures=", failures)
		quit(0 if failures.is_empty() else 1)
		return
	if OS.get_cmdline_user_args().has("--health-bar-camera"):
		check_health_bar_camera_compaction()
		print("LAB_HEALTH_BAR_CAMERA failures=", failures)
		quit(0 if failures.is_empty() else 1)
		return
	if OS.get_cmdline_user_args().has("--gauntlet-contact-spark"):
		await check_gauntlet_contact_spark_origins()
		await check_gauntlet_contact_spark_origins(true, -0.32)
		print("LAB_GAUNTLET_CONTACT_SPARK failures=", failures)
		quit(0 if failures.is_empty() else 1)
		return
	if OS.get_cmdline_user_args().has("--blade-contact-spark"):
		await check_blade_contact_spark_origin()
		print("LAB_BLADE_CONTACT_SPARK failures=", failures)
		quit(0 if failures.is_empty() else 1)
		return
	if OS.get_cmdline_user_args().has("--split-spark-cover"):
		await check_split_spark_cover()
		await check_single_spark_cover_priority()
		print("LAB_SPLIT_SPARK_COVER failures=", failures)
		quit(0 if failures.is_empty() else 1)
		return
	if OS.get_cmdline_user_args().has("--spark-off"):
		await check_spark_off_budget()
		print("LAB_SPARK_OFF failures=", failures)
		quit(0 if failures.is_empty() else 1)
		return
	if OS.get_cmdline_user_args().has("--landing-slope"):
		await check_landing_spark_support(18.0, false)
		await check_landing_spark_support(-18.0, false)
		await check_landing_spark_support(18.0, true)
		await check_landing_spark_support(0.0, false)
		print("LAB_LANDING_SPARK_SUPPORT failures=", failures)
		quit(0 if failures.is_empty() else 1)
		return
	await check_hit(false)
	await check_hit(true)
	await check_melee_feedback_order()
	await check_projectile_contact_order(true)
	await check_projectile_contact_order(false)
	await check_crowd_sparks()
	await check_splash_surface_sparks()
	await check_spark_wall_reach()
	await check_remote_spark_clutter()
	await check_split_spark_cover()
	await check_single_spark_cover_priority()
	check_visible_blade_capsule_origin()
	await check_blade_contact_spark_origin()
	await check_gauntlet_contact_spark_origins()
	await check_gauntlet_contact_spark_origins(true, -0.32)
	await check_flash_during_render_hitch()
	await check_body_flash_release()
	await check_splash_flash_strength()
	await check_crowd_splash_visibility()
	await check_splash_flash_at_camera_edge()
	await check_landing_spark_focus()
	await check_landing_spark_support(18.0, false)
	await check_landing_spark_support(-18.0, false)
	await check_landing_spark_support(18.0, true)
	await check_damage_numbers_during_render_hitch()
	await check_overlapping_damage_number_positions()
	await check_direct_numbers_draw_over_splash()
	await check_direct_damage_number_pop_clearance()
	await check_sparse_direct_damage_number_pop_clearance()
	await check_direct_damage_number_viewport_edges()
	await check_splash_damage_number_viewport_edges()
	await check_damage_number_bar_clearance()
	await check_direct_damage_number_small_view()
	await check_focused_health_bars()
	await check_automatic_health_bars()
	await check_focused_bar_small_view()
	await check_crowd_bar_layers()
	check_health_bar_camera_compaction()
	if DisplayServer.get_name() != "headless":
		await check_health_bar_visibility()
		await check_spark_depth_clearance()
		await check_projectile_feedback_presentation()
		await check_melee_spark_wall_fragments()
		await check_melee_spark_wall_fragments(12.0)
		await check_melee_spark_wall_fragments(-12.0)
		await check_landing_spark_wall_fragments()
		await check_combat_puff_wall_fragments()
		await check_combat_puff_wall_fragments(12.0)
		await check_combat_puff_wall_fragments(0.0, true)
	print("MECHANIC_LAB_HIT_FLASH failures=", failures)
	quit(0 if failures.is_empty() else 1)

func check_melee_feedback_order() -> void:
	var lab = preload("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	lab.set_process(false)
	var group := lab.get_node("Zombies")
	var numbers = lab.get_node("CombatEffects/ZombieDamageNumbers")
	for cancel_pending: bool in [true, false]:
		lab.reset_player()
		await ticks(12)
		lab.get_node("HUD/SpawnZombie").pressed.emit()
		var target = group.get_child(0)
		target.set_physics_process(false)
		target.global_position = lab.player.global_position + lab.player.visual.global_basis.z * 1.3
		attack(true)
		await ticks(2)
		attack(false)
		for i in 35:
			await physics_frame
			if not lab._pending_melee_feedback.is_empty():
				break
		if lab._pending_melee_feedback.is_empty():
			check(false, "A real Sabre hit queues feedback for the displayed pose")
			lab.free()
			return
		var visual: Dictionary = lab._pending_melee_feedback.front()
		check(target.health == target.max_health - 12 and target._feedback._health_ratio == 1.0
			and numbers._numbers.is_empty(),
			"The simulation takes damage before the overhead cues are eligible")
		if cancel_pending:
			lab.reset_player()
			lab._process(0.0)
			check(is_equal_approx(target._feedback._health_ratio, float(target.health) / target.max_health)
				and numbers._numbers.is_empty() and lab._pending_melee_feedback.is_empty(),
				"Reset reconciles already committed HP without emitting an old damage number")
		else:
			var struck_origin: Vector3 = visual.origin
			target.global_position += Vector3.RIGHT * 0.8
			group.strike_bolt({"collider": target, "position": target.combat_center()}, Vector3.BACK, 1801)
			var remaining: int = target.health
			check(remaining == target.max_health - 20 and numbers._numbers.size() == 1,
				"A later projectile presents its confirmed damage immediately")
			lab.player.render_presenter.prepare(1.0)
			lab._process(0.0)
			check(is_equal_approx(target._feedback._health_ratio, float(remaining) / target.max_health),
				"A pending older melee cue cannot restore health removed by a later projectile")
			var melee_numbers: Array = numbers._numbers.filter(func(number): return number.ascii_digits.get_string_from_ascii() == "12")
			check(numbers._numbers.size() == 2 and melee_numbers.size() == 1
				and Vector3(melee_numbers[0].origin).distance_to(struck_origin) < 0.13,
				"Both numbers draw and the deferred one stays anchored where the melee hit landed")
		target.free()
	lab.free()

func check_focused_health_bars() -> void:
	var lab = preload("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	await ticks(8)
	var picker := lab.get_node_or_null("HUD/ImpactFxPanel/Rows/HealthBarMode") as OptionButton
	check(picker != null and picker.item_count >= 2, "Lab offers focused health bars alongside full bars")
	if picker == null:
		lab.free()
		return
	var group := lab.get_node("Zombies")
	var bars := lab.get_node("ZombieHealthBars") as HealthBars
	for baby in [false, true]:
		check(group.spawn(lab.player, Basis.IDENTITY, lab.get_node("CombatEffects"), false, baby),
			"Spawn both adult and baby fixtures")
	if group.get_child_count() < 2:
		lab.free()
		return
	var adult = group.get_child(0)
	var baby = group.get_child(1)
	adult.set_physics_process(false)
	baby.set_physics_process(false)
	var full: Dictionary = lab._capture_tuning()
	check(bars.multimesh.visible_instance_count == 2, "Default mode displays every living target")
	picker.select(1)
	picker.item_selected.emit(1)
	var focused: Dictionary = lab._capture_tuning()
	check(bars.multimesh.visible_instance_count == 0, "Focused mode hides lines over untouched targets")
	# Freeze automatic presentation so both batches see the same artificial hitch.
	lab.set_process(false)
	bars.set_process(false)
	adult.take_hit(6, Vector3.RIGHT, Vector2.ZERO, 0.0)
	lab._process(0.45)
	bars._process(0.45)
	check(bars.multimesh.visible_instance_count == 1
		and is_equal_approx(bars._recent_direct_left, HealthBars.FOCUS_DURATION),
		"The focused bar gets its full hold on the first frame after a display hitch")
	lab._process(1.20)
	check(bars.positions_for_damage_layout().size() == 1,
		"Number placement still sees the health bar 1.2 seconds after the first draw")
	bars._process(1.20)
	check(bars.multimesh.visible_instance_count == 1,
		"The focused bar remains drawn 1.2 seconds after the first draw")
	lab._process(0.305)
	check(bars.positions_for_damage_layout().is_empty(),
		"Number placement drops the focused bar on its expiration frame")
	bars._process(0.305)
	check(bars.multimesh.visible_instance_count == 0, "The focus expires after its displayed hold")
	adult.take_hit(4, Vector3.RIGHT, Vector2.ZERO, 0.0)
	lab._process(0.0)
	bars._process(0.0)
	lab._process(HealthBars.FOCUS_DURATION + 0.005)
	check(bars.positions_for_damage_layout().is_empty(),
		"The layout can reuse space on the frame an undelayed focus bar expires")
	bars._process(0.0)
	bars.set_process(true)
	lab.set_process(true)


	adult.take_hit(6, Vector3.RIGHT, Vector2.ZERO, 0.0)
	var splash: Dictionary = baby.take_hit(2, Vector3.RIGHT, Vector2.ZERO, 0.0, 0.0, 0, 0.0, 0.33, true)
	splash.splash = true
	baby.show_deferred_hit(splash)
	await process_frame
	await process_frame
	var visible_centres := bars.positions_for_damage_layout()
	check(bars.multimesh.visible_instance_count == 1 and visible_centres.size() == 1
		and visible_centres[0].is_equal_approx(adult._feedback.to_global(Vector3.UP * HealthBars.BAR_HEIGHT)),
		"A splash number does not take the place of the direct target's bar")
	baby.take_hit(4, Vector3.RIGHT, Vector2.ZERO, 0.0)
	await process_frame
	await process_frame
	visible_centres = bars.positions_for_damage_layout()
	check(bars.multimesh.visible_instance_count == 1 and visible_centres.size() == 1
		and visible_centres[0].is_equal_approx(baby._feedback.to_global(Vector3.UP * HealthBars.BAR_HEIGHT)),
		"A new primary hit transfers the bar to the baby-height anchor")
	await ticks(106)
	check(bars.multimesh.visible_instance_count == 0 and bars.positions_for_damage_layout().is_empty(),
		"An inactive focus bar expires from rendering and damage layout")
	lab._apply_tuning(full)
	check(bars.multimesh.visible_instance_count == 2 and bars.positions_for_damage_layout().size() == 2,
		"Restoring a full preset restores both tracked bars")
	lab._apply_tuning(focused)
	check(picker.selected == 1 and bars.multimesh.visible_instance_count == 0,
		"A preset round trip restores focused visibility")
	adult.take_hit(2, Vector3.RIGHT, Vector2.ZERO, 0.0)
	adult.take_hit(500, Vector3.RIGHT, Vector2.ZERO, 0.0)
	await process_frame
	await process_frame
	check(bars.multimesh.visible_instance_count == 0 and bars.positions_for_damage_layout().is_empty(),
		"A lethal hit removes the focused bar")
	check(group.spawn(lab.player, Basis.IDENTITY, lab.get_node("CombatEffects")),
		"A second live target is present when closing the Lab")
	baby.take_hit(1, Vector3.RIGHT, Vector2.ZERO, 0.0)
	await process_frame
	await process_frame
	check(bars.multimesh.visible_instance_count == 1, "There is a visible focused bar at teardown")
	# The batch can leave the scene before zombie feedback unregisters its bar.
	lab.remove_child(bars)
	check(bars._focused_slot() == -1, "A detached batch no longer exposes a focused target")
	lab.free()
	bars.free()



func check_automatic_health_bars() -> void:
	var lab := preload("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	await ticks(8)
	var picker := lab.get_node("HUD/ImpactFxPanel/Rows/HealthBarMode") as OptionButton
	var auto := picker.get_item_index(2)
	check(auto >= 0, "Lab offers automatic health bars alongside the manual modes")
	if auto < 0:
		lab.free()
		return
	var bars := lab.get_node("ZombieHealthBars") as HealthBars
	var owners: Array[HealthBarOwner] = []
	picker.select(auto)
	picker.item_selected.emit(auto)
	var saved: Dictionary = lab._capture_tuning()
	for index in 32:
		var owner := HealthBarOwner.new()
		lab.add_child(owner)
		owner.position.x = index * 0.1
		owner.bar_slot = bars.add_bar(owner)
		owners.append(owner)
		if index == 30:
			check(bars.multimesh.visible_instance_count == 31, "Auto shows the full small group")
	check(bars.multimesh.visible_instance_count == 0 and bars.positions_for_damage_layout().is_empty(),
		"Auto switches to the focused policy at 32 living targets")
	bars.mark_direct_hit(owners.front())
	bars.set_bar_health(0, 0.4, 0.7)
	bars._process(0.0)
	check(bars.multimesh.visible_instance_count == 1 and bars.positions_for_damage_layout().size() == 1,
		"Auto submits and lays out only the recently hit target in the crowd")
	for index in 8:
		var owner: HealthBarOwner = owners.pop_back()
		bars.remove_bar(owner.bar_slot)
		owner.free()
		if index == 0:
			check(bars.multimesh.visible_instance_count == 1, "Losing one zombie does not switch modes back")
	check(bars.multimesh.visible_instance_count == 24, "Auto returns to full bars at 24 living targets")
	check(bars._fills[0].is_equal_approx(Color(0.4, 0.7, 0.0, 1.0)) and bars.focused_layout_index() == 0,
		"Switching preserves the recent hit and both health values")
	lab._apply_tuning({"health_bar_mode": 1})
	check(bars.multimesh.visible_instance_count == 1, "Manual focus still applies below the auto threshold")
	lab._apply_tuning(saved)
	check(picker.get_selected_id() == 2 and bars.multimesh.visible_instance_count == 24,
		"The automatic setting survives a tuning preset round trip")
	for index in 8:
		var owner := HealthBarOwner.new()
		lab.add_child(owner)
		owner.bar_slot = bars.add_bar(owner)
		owners.append(owner)
	lab.remove_child(bars)
	for index in 8:
		var owner: HealthBarOwner = owners.pop_back()
		bars.remove_bar(owner.bar_slot)
		owner.free()
	check(bars.multimesh.visible_instance_count == 24 and bars.focused_layout_index() == -1,
		"A detached batch can unregister a shrinking crowd during teardown")
	lab.free()
	bars.free()

func check_focused_bar_small_view() -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(640, 360)
	root.add_child(viewport)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 30.0
	viewport.add_child(camera)
	camera.current = true
	var bars := HealthBars.new()
	viewport.add_child(bars)
	for index in HealthBars.CULL_MIN_BARS:
		var other := HealthBarOwner.new()
		viewport.add_child(other)
		other.position = Vector3(25.0, 0.0, -5.0)
		other.bar_slot = bars.add_bar(other)
	var target := HealthBarOwner.new()
	viewport.add_child(target)
	target.position.z = -5.0
	target.bar_slot = bars.add_bar(target)
	bars.set_bar_health(target.bar_slot, 0.5, 0.75)
	bars.mark_direct_hit(target)
	bars.advance_focus(0.0)
	bars._process(0.0)
	var wide_scale := bars.focused_height_scale
	check(wide_scale > 1.8 and bars._focused_draw_index == target.bar_slot
		and bars.focused_layout_index() == target.bar_slot,
		"The wide view thickens the intended bar and reserves the same layout slot")
	bars.set_focus_only(true)
	check(bars._focused_draw_index == 0 and bars.focused_layout_index() == 0
		and bars.positions_for_damage_layout().size() == 1,
		"Focused mode maps the thicker bar to the first draw slot")
	bars.set_focus_only(false)
	camera.size = 12.0
	bars.advance_focus(0.0)
	bars._process(0.0)
	check(bars._compact_bars and bars._focused_draw_index == 0 and bars.focused_layout_index() == target.bar_slot
		and bars.focused_height_scale == 1.0 and bars._fills[target.bar_slot].r == 0.5,
		"Zooming in remaps the focus in the compact draw batch without changing fill")
	camera.size = 30.0
	bars.advance_focus(HealthBars.FOCUS_DURATION - HealthBars.FOCUSED_RELEASE_TIME * 0.5)
	check(bars.focused_height_scale > 1.0 and bars.focused_height_scale < wide_scale,
		"The bar returns toward its regular height before focus expires")
	bars.advance_focus(HealthBars.FOCUSED_RELEASE_TIME)
	bars._process(0.0)
	check(bars._focused_draw_index == -1 and bars.focused_layout_index() == -1 and bars.focused_height_scale == 1.0,
		"Expired focus clears both the draw index and the expanded layout")
	viewport.free()


func check_crowd_bar_layers() -> void:
	var viewport := SubViewport.new()
	viewport.own_world_3d = true
	viewport.size = Vector2i(640, 360)
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 30.0
	camera.position = Vector3(0.0, HealthBars.BAR_HEIGHT, 10.0)
	viewport.add_child(camera)
	camera.make_current()
	var bars := HealthBars.new()
	viewport.add_child(bars)
	var anchor := Node3D.new()
	viewport.add_child(anchor)
	bars.crowd_anchor = anchor
	var owners: Array[HealthBarOwner] = []
	for index in 40:
		var owner := HealthBarOwner.new()
		viewport.add_child(owner)
		owner.position.x = 3.0 if index > 0 else 0.0
		owner.bar_slot = bars.add_bar(owner)
		owners.append(owner)
	bars._process(0.0)
	check(bars.material_override.shader == HealthBars.CROWD_SHADER and bars.multimesh.visible_instance_count == 40,
		"Wide zoom keeps every bar when the local crowd surrounds the player")
	var rendered := DisplayServer.get_name() != "headless"
	var full := Color.TRANSPARENT
	if rendered:
		full = (await read_viewport(viewport)).get_pixel(320, 180)
	bars.set_bar_health(0, 0.6, 0.8)
	if rendered:
		var wounded := (await read_viewport(viewport)).get_pixel(320, 180)
		check(full.a > 0.2 and wounded.a > full.a and wounded.a < 0.9,
			"Nearby wounded targets stay more legible than undamaged neighbours")
	owners[1].position = Vector3.FORWARD
	bars.set_bar_health(1, 0.05, 0.1)
	camera.size = 11.99
	bars._process(0.0)
	var near_fill := Color.TRANSPARENT
	if rendered:
		near_fill = (await read_viewport(viewport)).get_pixel(320, 180)
	camera.size = 12.01
	bars._process(0.0)
	check(bars._draw_slot(1) < bars._draw_slot(0), "Far translucent bars draw first regardless of spawn order")
	if rendered:
		var wide_fill := (await read_viewport(viewport)).get_pixel(320, 180)
		check(near_fill.r > 0.7 and absf(near_fill.r - wide_fill.r) < 0.02,
			"Zooming into the crowd pass keeps the nearest health fill in front")
	owners[1].position = Vector3.BACK
	bars._process(0.0)
	check(bars._draw_slot(0) < bars._draw_slot(1), "Passing targets exchange depth priority")
	var same_draw := bars._draw_slot(1)
	owners[1].position.x += 0.35
	bars._process(0.0)
	if rendered:
		check(bars._draw_slot(1) == same_draw
				and bars.multimesh.get_instance_transform(same_draw).origin.is_equal_approx(bars._bar_position(owners[1])),
			"A sideways step updates the bar even when its depth rank stays the same")
	camera.rotation.y = PI
	bars._process(0.0)
	check(bars._draw_slot(1) < bars._draw_slot(0), "Camera rotation reorders stationary owners")
	camera.rotation.y = 0.0
	camera.size = 30.0
	owners[1].position = Vector3.RIGHT * 3.0
	bars.mark_direct_hit(owners[0])
	bars.advance_focus(0.0)
	bars._process(0.0)
	check(bars.focused_layout_index() == 0 and bars._focused_draw_index == 39,
		"Draw order protects the target without moving the logical bar")
	if rendered:
		var focused := (await read_viewport(viewport)).get_pixel(320, 180)
		owners[1].position = Vector3.BACK
		var overlap := (await read_viewport(viewport)).get_pixel(320, 180)
		check(focused.a > 0.99 and focused.r > 0.5 and focused.is_equal_approx(overlap),
			"A closer bar cannot wash out the focused bar")
		bars.set_bar_health(0, 0.4, 0.6)
		bars.set_bar_health(39, 0.7, 0.9)
		check(is_equal_approx(bars.multimesh.get_instance_custom_data(39).r, 0.4)
				and is_equal_approx(bars.multimesh.get_instance_custom_data(bars._draw_slot(39)).r, 0.7)
				and is_equal_approx(bars.multimesh.get_instance_custom_data(bars._draw_slot(39)).g, 0.9),
			"Damage and delayed fills follow their owners after sorting")
	bars.remove_bar(owners[1].bar_slot)
	bars._process(0.0)
	check(owners[39].bar_slot == 1 and bars._focused_draw_index == 38, "Removal restores the displaced slot first")
	owners[5].position.x = 14.0
	camera.size = 6.5
	bars._process(0.0)
	check(bars.material_override.shader == HealthBars.BATCH_SHADER and bars._focused_draw_index == 0
			and bars.multimesh.visible_instance_count == 38,
		"Close zoom uses opaque bars and the compact focus index")
	bars.set_bar_health(5, 0.12, 0.75)
	camera.size = 30.0
	bars._process(0.0)
	if rendered:
		var revealed := bars._draw_slot(5)
		check(bars.multimesh.visible_instance_count == 39
				and bars.multimesh.get_instance_transform(revealed).origin.is_equal_approx(bars._bar_position(owners[5]))
				and bars.multimesh.get_instance_custom_data(revealed).is_equal_approx(Color(0.12, 0.75, 0.0, 1.0)),
			"Expanding a compact batch restores an offscreen owner's position and both fills")
	bars.remove_bar(owners[0].bar_slot)
	bars._process(0.0)
	check(bars._focused_draw_index == -1 and owners[38].bar_slot == 0, "Removing the target clears its draw priority")
	owners[5].position.x -= 0.25
	anchor.position.x = 20.0
	bars._process(0.0)
	check(bars.material_override.shader == HealthBars.BATCH_SHADER and bars.multimesh.visible_instance_count == 38,
		"A distant crowd cannot dim local bars")
	if rendered:
		check(bars.multimesh.get_instance_transform(5).origin.is_equal_approx(bars._bar_position(owners[5])),
			"Leaving the crowd pass flushes motion even for an unchanged draw slot")
	viewport.free()

func check_health_bar_camera_compaction() -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(640, 360)
	viewport.own_world_3d = true
	root.add_child(viewport)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 4.5
	viewport.add_child(camera)
	camera.make_current()
	var bars := HealthBars.new()
	viewport.add_child(bars)
	var owners: Array[HealthBarOwner] = []
	var edge := camera.get_camera_projection().get_viewport_half_extents().x
	for slot in 40:
		var owner := HealthBarOwner.new()
		viewport.add_child(owner)
		owner.position = Vector3(25.0, -HealthBars.BAR_HEIGHT, -10.0)
		if slot < 2:
			owner.position.x = 0.0 if slot == 0 else edge + 0.2
		owner.bar_slot = bars.add_bar(owner)
		owners.append(owner)
	bars._process(0.0)
	check(bars.multimesh.visible_instance_count == 2 and bars.positions_for_damage_layout().size() == 40,
		"Close zoom submits the visible bar and the partial bar without dropping logical health")
	var hidden := owners[2]
	bars.set_bar_health(hidden.bar_slot, 0.24, 0.55)
	hidden.position.x = -1.0
	bars.remove_bar(owners[0].bar_slot)
	bars._process(0.0)
	check(bars.multimesh.visible_instance_count == 2 and owners.back().bar_slot == 0,
		"Removing a bar preserves logical slot ownership while revealing another")
	if DisplayServer.get_name() != "headless":
		var reveal := bars.multimesh.get_instance_custom_data(1)
		check(is_equal_approx(reveal.r, 0.24) and is_equal_approx(reveal.g, 0.55),
			"A revealed bar uploads the saved health and delayed fill")
	camera.size = 30.0
	bars._process(0.0)
	check(bars.multimesh.visible_instance_count == 39, "Zooming out restores the full batch on the same frame")
	viewport.free()

func check_health_bar_visibility() -> void:
	var viewport := SubViewport.new()
	viewport.own_world_3d = true
	viewport.size = Vector2i(320, 320)
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 4.0
	viewport.add_child(camera)
	camera.make_current()
	var centre := Vector3.UP * HealthBars.BAR_HEIGHT
	camera.position = centre + Vector3.BACK * 6.0
	camera.look_at(centre)
	var near_owner := Node3D.new()
	var far_owner := Node3D.new()
	viewport.add_child(near_owner)
	viewport.add_child(far_owner)
	near_owner.position.z = 2.0
	var bars := HealthBars.new()
	viewport.add_child(bars)
	var foreground := bars.add_bar(near_owner)
	var near_colour: Color = (await read_viewport(viewport)).get_pixel(160, 160)
	var background := bars.add_bar(far_owner)
	bars.set_bar_health(background, 0.0, 0.0)
	var overlap: Color = (await read_viewport(viewport)).get_pixel(160, 160)
	check(near_colour.r > 0.5 and near_colour.is_equal_approx(overlap),
		"A full near health bar stays visible when the farther depleted bar is added after it")
	bars.remove_bar(background)
	bars.remove_bar(foreground)
	near_owner.position.z = 3.82
	bars.add_bar(near_owner)
	var focus := centre + Vector3.BACK * 6.0
	camera.position = focus + Vector3.RIGHT * 6.0
	camera.look_at(focus)
	var edge := await read_viewport(viewport)
	bars.extra_cull_margin = 1.0
	var reference := await read_viewport(viewport)
	# The centre is outside the frame, but part of the rotated quad projects inside.
	check(reference.get_pixel(311, 160).a > 0.5 and edge.get_data() == reference.get_data(),
		"A partly visible health bar is rendered when its centre is outside the viewport")
	viewport.free()

func read_viewport(viewport: Viewport) -> Image:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	return viewport.get_texture().get_image()

func check_spark_depth_clearance() -> void:
	var viewport := SubViewport.new()
	viewport.own_world_3d = true
	viewport.size = Vector2i(256, 256)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 6.0
	camera.position = Vector3.BACK * 6.0
	viewport.add_child(camera)
	var face := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(8.0, 8.0, 0.10)
	face.mesh = box
	face.position = Vector3.BACK * 0.75
	viewport.add_child(face)
	var sparks := ContactSparks.new()
	viewport.add_child(sparks)
	if not sparks.setup():
		check(false, "The contact spark depth fixture loads the Lab emitter")
		viewport.free()
		return
	sparks.queue_contact(Vector3.ZERO, Vector3.RIGHT, 0.0)
	sparks._process(0.0)
	sparks._process(0.045)
	sparks.set_process(false)
	# The face first represents the struck character, then an actual wall.
	# Only change the static collision data between these frozen renders.
	var open := (await read_viewport(viewport)).get_data()
	sparks.set_wall_boxes(PackedVector4Array([
		Vector4(1, 0, 0, -5), Vector4(0, 1, 0, 0), Vector4(0, 0, 1, 0)]))
	var distant := (await read_viewport(viewport)).get_data()
	sparks.set_wall_boxes(PackedVector4Array([
		Vector4(0.25, 0, 0, 0), Vector4(0, 0.25, 0, 0), Vector4(0, 0, 20, -15)]))
	var blocked := (await read_viewport(viewport)).get_data()
	sparks.hide()
	var empty := (await read_viewport(viewport)).get_data()
	check(open != empty and distant == open, "A remote post cannot bury the flash in the struck character")
	check(blocked == empty, "Depth lift stops before the actual wall across the camera ray")
	viewport.free()

func check_projectile_contact_order(older_first: bool) -> void:
	var lab = preload("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	lab._set_combat_audio(false)
	await ticks(35)
	lab._select_weapon(lab.Weapon.CROSS_POLLINATOR)
	var weapon: Crossbow = lab._crossbow
	lab.set_process(false)
	var group := lab.get_node("Zombies")
	var directions := [Vector3(-0.47, 0.0, 1.0).normalized(), Vector3(0.52, 0.0, 1.0).normalized()]
	var origin := Vector3(20.0, 1.25, 0.0)
	var step := Crossbow.BOLT_SPEED / Engine.physics_ticks_per_second
	var period := ceili(Crossbow.ATTACK_PERIOD * Engine.physics_ticks_per_second)
	var depths := [period + 4.25, 4.75] if older_first else [period + 4.75, 4.25]
	for i in 2:
		if not group.spawn(lab.player, Basis.IDENTITY, lab.get_node("CombatEffects"), false):
			failures.append("Could not spawn the two-shot fixture")
			lab.free()
			return
		var zombie = group.get_child(i)
		zombie.set_physics_process(false)
		zombie.health = 100
		zombie.max_health = 100
		var length: float = step * depths[i] + zombie.contact_capsule_dimensions().x + Crossbow.BOLT_RADIUS
		zombie.global_position = origin + directions[i] * length - Vector3.UP * origin.y
	await ticks(3)
	var contacts: Array = []
	var draws: Array[int] = []
	var last_point := []
	weapon.bolt_impact.connect(func(hit: Dictionary, _direction: Vector3, serial: int):
		contacts.append([serial, Engine.get_physics_frames(), hit.motion_fraction]))
	weapon.target_impact_presented.connect(func(hit: Dictionary, _direction: Vector3, serial: int):
		draws.append(serial)
		last_point.assign([hit.position]))
	weapon.fire(origin, directions[0], 900, origin, lab.player.effects.clock)
	await ticks(period)
	weapon.fire(origin, directions[1], 901, origin, lab.player.effects.clock)
	for tick in 20:
		await physics_frame
		if contacts.size() >= 2:
			break
	check(contacts.size() == 2 and contacts[0][1] == contacts[1][1],
		"Two timed bolts reach their targets within the same physics tick")
	var order := [900, 901] if older_first else [901, 900]
	check(contacts.size() == 2 and contacts[0][0] == order[0] and contacts[0][2] < contacts[1][2],
		"The first swept hit is dispatched before the second hit in the same tick")
	weapon.present_projectiles(INF)
	check(draws == order, "The impact frame presents two bolts in swept order")
	check(not last_point.is_empty() and lab._impact_light.global_position.is_equal_approx(last_point[0]),
		"The latest displayed hit owns the shared contact light")
	print("LAB_TWO_BOLT_IMPACTS physics=", contacts, " presented=", draws)
	lab.free()

func check_projectile_feedback_presentation() -> void:
	for is_bow: bool in [false, true]:
		var lab = preload("res://scenes/dev/MechanicLab.tscn").instantiate()
		root.add_child(lab)
		current_scene = lab
		lab._set_combat_audio(false)
		await ticks(35)
		lab._select_weapon(lab.Weapon.BOW if is_bow else lab.Weapon.CROSS_POLLINATOR)
		var weapon = lab._bow if is_bow else lab._crossbow
		var actor = lab.player
		var group = lab.get_node("Zombies")
		var spawned: bool = group.spawn(actor, Basis.IDENTITY, lab.get_node("CombatEffects"), false, is_bow)
		check(spawned, "The projectile feedback fixture spawns a verified target")
		if not spawned:
			lab.free()
			continue
		var zombie = group.get_child(0)
		zombie.set_physics_process(false)
		zombie.health = 8 if is_bow else 100
		zombie.max_health = zombie.health
		zombie.global_position = actor.global_position + Vector3.BACK * 4.0 + Vector3.UP * (0.35 if is_bow else 0.0)
		var arrows: Array[MeshInstance3D] = []
		var contacts: Array[float] = []
		weapon.bolt_launched.connect(func(arrow: MeshInstance3D, _charged: bool): arrows.append(arrow))
		weapon.bolt_impact.connect(func(hit: Dictionary, _direction: Vector3, _serial: int):
			if hit.collider == zombie:
				var step := 1.0 / Engine.physics_ticks_per_second
				contacts.append(actor.effects.clock - step + float(hit.motion_fraction) * step))
		await ticks(14)
		attack(true)
		if is_bow:
			await ticks(26)
			attack(false)
		var early := false
		var aligned := false
		for frame in 120:
			await RenderingServer.frame_post_draw
			if not arrows.is_empty():
				attack(false)
			if contacts.is_empty():
				continue
			var flash: Variant = zombie._mesh.get_instance_shader_parameter(&"hit_flash")
			var features: Array[bool] = [
				weapon.impact_sparks.multimesh.visible_instance_count > 0,
				flash != null and float(flash) > 0.0,
				zombie._feedback._health_hit_index > 0,
				lab._zombie_damage_numbers.multimesh.visible_instance_count > 0,
				lab._impact_light.visible,
				not is_instance_valid(arrows[0]) or not arrows[0].visible,
			]
			if actor.render_presenter.display_clock + 0.000001 < contacts[0]:
				early = early or features.has(true)
				continue
			aligned = not features.has(false)
			break
		attack(false)
		check(contacts.size() == 1 and aligned and not early and zombie.health == (0 if is_bow else 92),
			"%s presents projectile removal and all hit cues on the first contact frame" % weapon.name)
		print("LIVING_PROJECTILE_PRESENT weapon=", weapon.name, " hits=", contacts.size(),
			" hp=", zombie.health, " early=", early, " aligned=", aligned)
		lab.free()

func check_melee_spark_wall_fragments(tilt_degrees := 0.0) -> void:
	var lab = preload("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	lab.set_process(false)
	await ticks(18)
	lab._select_weapon(lab.Weapon.SWORD)
	var group = lab.get_node("Zombies")
	var spawned: bool = group.spawn(lab.player, Basis.IDENTITY, lab.get_node("CombatEffects"), false, false)
	check(spawned and lab._equipped_weapon == lab.Weapon.SWORD, "The thin wall fixture equips Sword and spawns its target")
	if not spawned:
		lab.free()
		return
	var zombie = group.get_child(0)
	zombie.set_physics_process(false)
	var forward: Vector3 = lab.player.visual.global_basis.z.normalized()
	# The first Sword contact is on this side when sampled at the displayed pose.
	var far_side := forward.cross(Vector3.UP).normalized()
	var target: Vector3 = lab.player.global_position + forward * 1.35
	zombie.global_position = target
	var wall := StaticBody3D.new()
	var size := Vector3(0.008, 3.5, 3.5)
	var box := BoxShape3D.new()
	box.size = size
	var collision := CollisionShape3D.new()
	collision.shape = box
	wall.add_child(collision)
	var mesh := BoxMesh.new()
	mesh.size = size
	var face := MeshInstance3D.new()
	face.mesh = mesh
	wall.add_child(face)
	lab.add_child(wall)
	var basis := Basis(forward, deg_to_rad(tilt_degrees)) * Basis(far_side, Vector3.UP, far_side.cross(Vector3.UP))
	wall.global_transform = Transform3D(basis,
		target + Vector3.UP * 1.75 + far_side * 0.46)
	var camera: Camera3D = lab.camera
	var focus := target + Vector3.UP * 1.1
	var position := target + Vector3.UP * 1.3 + forward * 0.65
	camera.size = 3.25
	camera.global_position = position + far_side * 3.5
	camera.look_at(focus)
	await ticks(2)
	attack(true)
	await ticks(1)
	attack(false)
	var sparks := lab.get_node("ContactSparks") as ContactSparks
	var crosses_wall := false
	for frame in 65:
		await RenderingServer.frame_post_draw
		for index in sparks._streaks.visible_instance_count:
			var quad := sparks.global_transform * sparks._streaks.get_instance_transform(index)
			var normal := basis.x
			var extent := (absf(quad.basis.x.dot(normal)) + absf(quad.basis.y.dot(normal))) * 0.5
			crosses_wall = crosses_wall or (quad.origin - wall.global_position).dot(normal) + extent > size.x * 0.5
		if crosses_wall:
			break
	check(crosses_wall and zombie.health == 34, "A real Sword contact sends streak geometry through the thin wall")
	if crosses_wall:
		paused = true
		var light_point: Vector3 = lab._impact_light.global_position
		var same_origin := sparks._particles.all(func(spark):
			return spark.age >= spark.lifetime or spark.contact_point.is_equal_approx(light_point))
		check(same_origin and (light_point - wall.global_position).dot(basis.x) < -size.x * 0.5,
			"The sparks and light begin together on the exposed side of the wall")
		var far_shown := (await read_viewport(root)).get_data()
		sparks.hide()
		check((await read_viewport(root)).get_data() == far_shown,
			"The thin wall at %.0f degrees hides all far-side melee spark pixels" % tilt_degrees)
		sparks.show()
		# Look in from the front so the target itself does not hide the near-side sparks.
		camera.global_position = target + Vector3.UP * 1.85 - far_side * 0.32 - forward * 3.5
		camera.look_at(focus)
		sparks._process(0.0)
		var near_shown := (await read_viewport(root)).get_data()
		sparks.hide()
		check((await read_viewport(root)).get_data() != near_shown, "The strike's sparks remain visible on the attack side")
		paused = false
	lab.free()

func check_landing_spark_wall_fragments() -> void:
	var lab = preload("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	lab.get_node("HUD").hide()
	lab._set_combat_audio(false)
	await ticks(12)
	lab.reset_player()
	await ticks(12)
	var forward: Vector3 = lab.player.visual.global_basis.z.slide(Vector3.UP).normalized()
	var wall := StaticBody3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.012, 2.0, 1.65)
	var collision := CollisionShape3D.new()
	collision.shape = box
	wall.add_child(collision)
	var face := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = box.size
	face.mesh = mesh
	wall.add_child(face)
	lab.add_child(wall)
	wall.global_transform = Transform3D(Basis(forward, Vector3.UP, forward.cross(Vector3.UP)),
		lab.player.global_position + Vector3.UP + forward * 1.545)
	await ticks(2)
	lab._drop_player(5.0)
	await ticks(3)
	attack(true)
	await ticks(2)
	attack(false)
	var effects = lab.player.effects
	var crosses_wall := false
	for frame in 105:
		await RenderingServer.frame_post_draw
		var shown: float = lab.player.render_presenter.display_clock
		var impact_time: float = lab._light_sample_time
		if impact_time < 0.0 or shown - impact_time < 0.08:
			continue
		for i in effects.particles.size():
			if is_equal_approx(float(effects.particles[i].born), impact_time):
				var spark: Dictionary = effects.particle_at(i, shown)
				var distance := (Vector3(spark.position) - wall.global_position).dot(forward)
				crosses_wall = crosses_wall or (spark.life > 0.0 and distance > box.size.x * 0.5)
		if crosses_wall:
			break
	check(crosses_wall, "A real Sabre dive sends landing spark geometry through the thin wall")
	if crosses_wall:
		paused = true
		var focus: Vector3 = lab._slam_burst_point + Vector3.UP * 0.12
		var camera: Camera3D = lab.camera
		camera.size = 2.8
		camera.global_position = focus + forward * 3.5 + Vector3.UP * 1.5
		camera.look_at(focus)
		var hidden_by_wall := (await read_viewport(root)).get_data()
		effects.sparks.hide()
		check((await read_viewport(root)).get_data() == hidden_by_wall,
			"The thin wall hides all far-side landing spark pixels")
		effects.sparks.show()
		camera.global_position = focus - forward * 2.6 + Vector3.RIGHT * 1.9 + Vector3.UP * 3.0
		camera.look_at(focus)
		var near_shown := (await read_viewport(root)).get_data()
		var opacity := lab.get_node("HUD/ImpactFxPanel/Rows/Opacity/Slider") as HSlider
		opacity.value = 0.0
		var muted := (await read_viewport(root)).get_data()
		effects.sparks.hide()
		check(near_shown != muted and muted == (await read_viewport(root)).get_data(),
			"Landing sparks remain visible on the impact side and respect the opacity slider")
		paused = false
	lab.free()

func check_combat_puff_wall_fragments(tilt_degrees := 0.0, cluttered := false) -> void:
	var lab = preload("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	await ticks(12)
	lab._select_weapon(lab.Weapon.GAUNTLETS)
	lab.reset_player()
	var forward: Vector3 = lab.player.visual.global_basis.z.slide(Vector3.UP).normalized()
	var side := Vector3.UP.cross(forward).normalized()
	var wall := StaticBody3D.new()
	var size := Vector3(0.008, 2.8, 0.94)
	var box := BoxShape3D.new()
	box.size = size
	var collision := CollisionShape3D.new()
	collision.shape = box
	wall.add_child(collision)
	var mesh := BoxMesh.new()
	mesh.size = size
	var face := MeshInstance3D.new()
	face.mesh = mesh
	wall.add_child(face)
	lab.add_child(wall)
	var basis := Basis(side, Vector3.UP, forward).rotated(forward, deg_to_rad(tilt_degrees))
	wall.global_transform = Transform3D(basis,
		forward * 1.02 + side * 0.065 + Vector3.UP * 0.16 + basis.y * 1.24)
	if cluttered:
		# These farther colliders can fill the initial query before it finds
		# the thin wall. Keep their meshes out of the viewport comparison.
		var prop_shape := BoxShape3D.new()
		prop_shape.size = Vector3(0.04, 0.07, 0.035)
		for row in 3:
			for column in 5:
				var prop := StaticBody3D.new()
				var prop_collision := CollisionShape3D.new()
				prop_collision.shape = prop_shape
				prop.add_child(prop_collision)
				lab.add_child(prop)
				prop.global_position = forward * (0.50 + 0.09 * row) \
					+ side * (-0.62 + 0.10 * column) + Vector3.UP * 0.38
	var dust := lab.get_node("MovementDust") as MovementDust
	lab._drop_player(5.0)
	await ticks(3)
	attack(true)
	await ticks(2)
	attack(false)
	var puff: MovementDust.Particle
	for tick in 90:
		await physics_frame
		for particle in dust._particles:
			if particle.sprite.visible and particle.sprite.frame == 10 \
					and particle.duration == 0.27 and not particle.draw_pending and particle.age >= 0.09:
				puff = particle
				break
		if puff != null:
			break
	check(puff != null, "A real Gauntlets dive emits the ground puff next to cover")
	if puff != null:
		paused = true
		lab.get_node("HUD").hide()
		for particle in dust._particles:
			particle.sprite.visible = particle == puff
		var focus := puff.origin + Vector3.UP * 0.1
		var camera: Camera3D = lab.camera
		camera.size = 2.6
		camera.global_position = focus + side * 2.6 - forward * 2.1 + Vector3.UP * 4.0
		camera.look_at(focus)
		# Let the camera change settle before comparing the same view with and without the puff.
		await read_viewport(root)
		var blocked := await read_viewport(root)
		puff.sprite.hide()
		var without_puff := await read_viewport(root)
		check(blocked.get_data() == without_puff.get_data(),
			"Dust from the impact does not show through the thin wall (clutter: %s)" % cluttered)
		puff.sprite.show()
		# The geometry check traces pixel centres. MSAA resolve can also change
		# pixels whose centres miss the wall, so capture this pass without it.
		var previous_msaa := root.msaa_3d
		root.msaa_3d = Viewport.MSAA_DISABLED
		camera.global_position = focus - side * 2.6 + forward * 2.2 + Vector3.UP * 2.35
		camera.look_at(focus)
		var impact_side := await read_viewport(root)
		var cover := puff.sprite.material_override as ShaderMaterial
		check(cover != null, "The grounded puff uses the wall mask")
		if cover != null:
			cover.set_shader_parameter(&"cover_count", 0)
		var unclipped := await read_viewport(root)
		puff.sprite.material_override = null
		var regular_sprite := await read_viewport(root)
		check(unclipped.get_data() == regular_sprite.get_data(),
			"The unclipped combat shader retains the regular sprite's color and shape")
		puff.sprite.hide()
		check(impact_side.get_data() != (await read_viewport(root)).get_data(), "The attack side still shows the dust")
		check_puff_clipped_pixels(camera, wall, box, puff, impact_side, unclipped)
		root.msaa_3d = previous_msaa
		paused = false
	lab.free()

func check_puff_clipped_pixels(camera: Camera3D, wall: StaticBody3D, box: BoxShape3D,
		puff: MovementDust.Particle, masked: Image, original: Image) -> void:
	# At an interpolated age the quad can wrap beyond the side of a finite
	# wall. Trace changed pixels to the actual billboard and collision shape.
	masked.convert(Image.FORMAT_RGB8)
	original.convert(Image.FORMAT_RGB8)
	var after := masked.get_data()
	var before := original.get_data()
	var width := masked.get_width()
	var height := masked.get_height()
	var image_to_viewport := root.get_visible_rect().size / Vector2(width, height)
	var plane := Plane(camera.global_basis.z, puff.sprite.global_position)
	var to_wall := wall.global_transform.affine_inverse()
	# Camera unprojection and the shader can round opposite ways on a box face.
	var bounds := AABB(-box.size * 0.5, box.size).grow(0.000001)
	var emitter := to_wall * puff.origin
	var changed := 0
	var outside_wall := 0
	for y in height:
		for x in width:
			var pixel := (y * width + x) * 3
			if before[pixel] == after[pixel] and before[pixel + 1] == after[pixel + 1] \
					and before[pixel + 2] == after[pixel + 2]:
				continue
			var screen := (Vector2(x, y) + Vector2(0.5, 0.5)) * image_to_viewport
			var point: Variant = plane.intersects_ray(camera.project_ray_origin(screen), camera.project_ray_normal(screen))
			changed += 1
			if point == null or bounds.intersects_segment(emitter, to_wall * Vector3(point)) == null:
				outside_wall += 1
	check(outside_wall == 0, "Dust pixels outside the wall's cover retain their original appearance")
	print("PUFF_CLIPPED_PIXELS age=", puff.age, " changed=", changed, " outside_wall=", outside_wall)

func check_damage_numbers_during_render_hitch() -> void:
	var lab = preload("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	await ticks(12)
	var numbers = lab.get_node("CombatEffects/ZombieDamageNumbers")
	var origin: Vector3 = lab.player.global_position + Vector3.UP * 2.4
	numbers.add_number(8, origin, Vector3.ZERO, true)
	numbers.present(0.0)
	numbers.present(0.50)
	for i in 100:
		numbers.add_number(100, origin + Vector3.RIGHT * i * 0.05, Vector3.ZERO, true, 0.58)
	numbers.present(0.22)
	check(numbers.multimesh.visible_instance_count == 300 and numbers._numbers.size() == 100,
		"A long frame expires the earlier number while displaying all 300 new digits")
	check(numbers._numbers.all(func(number): return number.age == 0.0 and number.centre == number.origin),
		"New numbers begin at the hit position before their pop and rise")
	check(numbers._numbers.filter(func(number): return not number.layout_offset.is_zero_approx()).size() <= 48,
		"A hundred-hit burst draws every digit and limits how many numbers are repositioned")
	if DisplayServer.get_name() != "headless":
		check(absf(numbers.multimesh.get_instance_custom_data(0).g - 0.58) < 0.005,
			"The first frame retains the splash opacity when the whole buffer is uploaded")
	var farthest = numbers._numbers.front()
	var nearest = numbers._numbers.back()
	lab.camera.rotation.y += PI
	numbers.present(0.0)
	check(numbers._numbers.front() == nearest and numbers._numbers.back() == farthest,
		"Damage numbers update their depth order when the camera reverses")
	numbers.present(1.0 / 30.0)
	check(numbers._numbers.all(func(number): return number.age > 0.0 and number.centre.y > number.origin.y),
		"New numbers rise on the next frame")
	numbers.present(0.70)
	check(numbers.multimesh.visible_instance_count == 0 and numbers._numbers.is_empty(),
		"The last numbers expire and stop updating")
	lab.camera.rotation = Vector3.ZERO
	for i in 64:
		numbers.add_number(i + 10, origin + Vector3.RIGHT * (i % 4) * 0.08, Vector3.ZERO, true, 0.58)
	var queued: Array = numbers._numbers.duplicate()
	numbers.present(0.0)
	check(numbers._numbers == queued,
		"Overlapping numbers at the same depth draw in hit order")
	var first_frame: Array = numbers._numbers.duplicate()
	numbers.present(0.0)
	check(numbers._numbers == first_frame and numbers.multimesh.visible_instance_count == 128,
		"An unchanged view keeps the same ordering of stacked damage glyphs")
	lab.camera.rotate_y(PI * 0.5)
	numbers.present(0.0)
	lab.camera.rotation = Vector3.ZERO
	numbers.present(0.0)
	check(numbers._numbers == queued, "Returning to equal depth restores the original hit order")
	var expired = numbers._numbers.front()
	var expired_hit_order: int = expired.hit_order
	expired.layout_offset = Vector2(0.5, 1.0)
	numbers.present(0.70)
	var next_origin := origin + Vector3.RIGHT * 2.0
	numbers.add_number(987, next_origin, Vector3.ZERO)
	var reused = numbers._numbers.front()
	check(reused == expired and reused.hit_order > expired_hit_order,
		"An expired number can be reused with a fresh hit order")
	check(reused.ascii_digits.get_string_from_ascii() == "987" and reused.layout_offset == Vector2.ZERO,
		"A reused number has the new amount and no offset from its previous hit")
	numbers.present(0.24)
	check(reused.age == 0.0 and reused.centre == next_origin and numbers.multimesh.visible_instance_count == 3,
		"A reused number starts at the new hit anchor on its first frame even after a hitch")
	check(is_equal_approx(reused.peak_opacity, 1.0), "A reused direct number restores full opacity")
	if DisplayServer.get_name() != "headless":
		check(is_equal_approx(numbers.multimesh.get_instance_custom_data(0).g, 1.0),
			"The sparse upload draws the reused number at full opacity")
	numbers.add_number(9, origin, Vector3.ZERO, true)
	numbers.present(0.0)
	numbers.present(0.8)
	var rise: float = reused.centre.y - next_origin.y
	check(numbers._numbers.size() == 1 and numbers._numbers.front() == reused and rise > 2.3,
		"A direct hit stays readable high in its arc while a splash number has cleared")
	numbers.present(0.27)
	check(float(reused.centre.y - next_origin.y) - rise < 0.17,
		"The direct number settles near the top before it fades")
	numbers.present(0.5)
	check(numbers.multimesh.visible_instance_count == 0 and numbers._numbers.is_empty(),
		"The direct number expires after the held portion")
	lab.free()

func check_direct_numbers_draw_over_splash() -> void:
	if DisplayServer.get_name() == "headless":
		# The dummy renderer does not retain MultiMesh instance custom data.
		return
	var lab = preload("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	await ticks(5)
	var numbers = lab._zombie_damage_numbers
	var overlap: Vector3 = lab.player.global_position + Vector3.UP * 2.0
	var camera: Camera3D = lab.camera
	# Add labels in front of and behind the primary hit in actual camera depth.
	# Use one buffer below and one above the bulk-upload threshold.
	for extra: int in [0, 46]:
		numbers._numbers.clear()
		numbers.add_number(42, overlap, Vector3.ZERO)
		numbers.add_number(6, overlap + camera.global_basis.z * 0.12, Vector3.ZERO, true)
		numbers.add_number(7, overlap - camera.global_basis.z * 0.12, Vector3.ZERO, true)
		for i in extra:
			numbers.add_number(8, overlap + camera.global_basis.x * (1.0 + i * 0.1), Vector3.ZERO, true)
		for number in numbers._numbers:
			number.layout_pending = false
		numbers.present(0.0)
		var glyphs: MultiMesh = numbers.multimesh
		var direct_start := glyphs.visible_instance_count - 2
		check(roundi(glyphs.get_instance_custom_data(direct_start).r) == 4
			and roundi(glyphs.get_instance_custom_data(direct_start + 1).r) == 2,
			"Direct damage draws over splash damage at both depths (glyph count: %d)" % glyphs.visible_instance_count)
	lab.free()

func check_overlapping_damage_number_positions() -> void:
	var lab = preload("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	await ticks(12)
	var numbers = lab.get_node("CombatEffects/ZombieDamageNumbers")
	var camera: Camera3D = lab.camera
	var origin: Vector3 = lab.player.global_position + Vector3.UP * 2.4
	var side := camera.global_basis.x
	for value in [10, 11, 12]:
		numbers.add_number(value, origin, Vector3.ZERO)
	numbers.add_number(13, origin + side * 3.0, Vector3.ZERO)
	numbers.present(0.0)
	var born := damage_number_rectangles(numbers, camera)
	check(numbers.multimesh.visible_instance_count == 8,
		"Every hit retains its two damage digits")
	var separated: Vector3 = origin + side * 3.0
	var projected := Vector2(separated.dot(side), separated.dot(camera.global_basis.y))
	check(born.any(func(frame): return frame.get_center().distance_to(projected) < 0.0001),
		"A separated number keeps its exact hit anchor")
	check(damage_number_overlaps(born) == 0, "Simultaneous overlapping hits get separate positions")
	numbers.present(0.0)
	check(damage_number_rectangles(numbers, camera) == born, "The same camera keeps the assigned positions")
	numbers.present(0.09)
	check(damage_number_overlaps(damage_number_rectangles(numbers, camera)) == 0,
		"The pop reaches its peak without the numbers crossing each other")
	var assigned := {}
	for number in numbers._numbers:
		assigned[number.hit_order] = number.layout_offset
	numbers.add_number(14, origin, Vector3.ZERO)
	numbers.present(0.0)
	for number in numbers._numbers:
		if assigned.has(number.hit_order):
			check(number.layout_offset == assigned[number.hit_order], "A later hit does not move earlier numbers")
	numbers._numbers.clear()
	numbers.add_number(9, origin, Vector3.ZERO)
	var incoming := Node3D.new()
	lab.add_child(incoming)
	var popup := Node3D.new()
	incoming.add_child(popup)
	var red := Sprite3D.new()
	popup.add_child(red)
	red.pixel_size = DamageNumbers.NUMBER_PIXEL_SIZE
	popup.global_position = origin
	numbers.present(0.0, incoming)
	var reserved: Array[Rect2] = numbers._player_popup_bounds(incoming, camera.global_basis.x, camera.global_basis.y)
	var lane: Vector2 = numbers._numbers[0].layout_offset
	var single := damage_number_rectangles(numbers, camera)[0]
	check(numbers.multimesh.visible_instance_count == 1 and is_equal_approx(single.size.x, single.size.y),
		"A single digit only occupies its own quad after a multi-digit burst")
	check(not single.intersects(reserved[0]),
		"A direct hit avoids a simultaneous incoming popup at the same position")
	incoming.free()
	numbers.present(0.09)
	check(numbers._numbers[0].layout_offset == lane, "Releasing the incoming popup does not snap the hit back")
	# A short secondary hit reserves space for the primary to rise. The
	# same secondary already in flight must not move a later isolated hit.
	var corridor := Rect2(projected + Vector2(-0.22, 1.10), Vector2(0.44, 0.46))
	for burst in [false, true]:
		numbers._numbers.clear()
		numbers.add_number(4, origin, Vector3.ZERO, true)
		if not burst:
			numbers.present(0.05)
		numbers.add_number(9, separated, Vector3.ZERO)
		for entry in numbers._numbers:
			entry.centre = entry.origin
		numbers._place_new_numbers(camera, side, camera.global_basis.y, [corridor] as Array[Rect2])
		var primary = numbers._numbers.back()
		check(primary.layout_offset.is_zero_approx() != burst,
			"Only a fresh multi-target burst reserves the rise corridor")
	# Five fresh labels plus three still in flight also qualify for the compact grid.
	for fresh_count: int in [5, 10, 30]:
		check_dense_damage_number_layout(numbers, camera, origin, fresh_count)
	check_damage_lane_priority(numbers, camera)
	lab.free()

func check_damage_lane_priority(numbers, camera: Camera3D) -> void:
	# The first splash straddles x = 0. Only the incoming popup in the
	# neighbouring cell blocks it. The other popup closes the left lane.
	var incoming: Array[Rect2] = [
		Rect2(0.06, 0.18, 1.34, 0.06), Rect2(-1.4, 0.18, 0.96, 0.06),
	]
	for old_height: float in [1.35, 0.85]:
		numbers._numbers.clear()
		numbers.add_number(12345678, Vector3(-0.03, old_height, 0), Vector3.ZERO, true)
		var old = numbers._numbers.back()
		old.layout_pending = false
		numbers.add_number(6, Vector3(-0.03, 0.4, 0), Vector3.ZERO, true)
		var fresh = numbers._numbers.back()
		for number in numbers._numbers:
			number.centre = number.origin
		numbers._place_new_numbers(camera, Vector3.RIGHT, Vector3.UP, incoming)
		var step := 0.52 if old_height > 1.0 else 2.05
		var expected := Vector2(0.0, step * 2.0 * fresh.layout_extent.y)
		check(fresh.layout_offset.is_equal_approx(expected),
			"A clear lane beats a blocked anchor and can still lose to a clearer lane")

func check_direct_damage_number_pop_clearance() -> void:
	var lab = preload("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	await ticks(12)
	var numbers = lab.get_node("CombatEffects/ZombieDamageNumbers")
	var camera: Camera3D = lab.camera
	camera.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 2.5, 7.0))
	for lane in range(-3, 4):
		numbers.add_number(10, Vector3(lane * 2.0, 2.27, 0.2), Vector3.ZERO, true)
	numbers.present(0.0)
	var splash = numbers._numbers[3]
	numbers.present(0.49)
	var splash_offset: Vector2 = splash.layout_offset
	numbers.add_number(30, Vector3(0.0, 2.33, -0.2), Vector3.ZERO)
	var direct = numbers._numbers.back()
	numbers.present(0.0)
	var direct_offset: Vector2 = direct.layout_offset
	numbers.present(0.10)
	# Both labels use two digits. Their actual glyph bounds overlap only if
	# their center separation is smaller than their summed half extents.
	var difference := Vector2(direct.centre.x - splash.centre.x, direct.centre.y - splash.centre.y)
	difference += direct.layout_offset - splash.layout_offset
	var direct_scale: float = Tween.interpolate_value(0.85, 0.28, 0.10, 0.11, Tween.TRANS_BACK, Tween.EASE_OUT)
	var extent := Vector2(56.5, 32.0) * 0.0144 * (direct_scale + 0.28) * 0.5
	check(absf(difference.x) >= extent.x or absf(difference.y) >= extent.y,
		"The direct popup avoids an older splash in its path through the pop")
	check(direct.layout_offset == direct_offset and splash.layout_offset == splash_offset,
		"Both damage numbers retain their birth placement through the pop")
	check(numbers.multimesh.visible_instance_count == 16,
		"The crowded pop still draws every digit")
	numbers.present(2.0)
	# More than 48 closer splash hits must not take all the placement slots
	# from the direct hit behind them at the same point on screen.
	numbers.add_number(30, Vector3(0.0, 2.4, -0.2), Vector3.ZERO)
	direct = numbers._numbers.back()
	for i in 60:
		numbers.add_number(10, Vector3(0.0, 2.4, 0.2 + i * 0.01), Vector3.ZERO, true)
	numbers.present(0.0)
	check(not direct.layout_offset.is_zero_approx() and numbers._numbers.front() == direct,
		"A direct number beyond the placement cap gets a lane at its original draw depth")
	check(numbers.multimesh.visible_instance_count == 122 and numbers._numbers.filter(
		func(number): return not number.layout_offset.is_zero_approx()).size() <= numbers.LAYOUT_LIMIT,
		"The packed crowd displays every digit within the same placement budget")
	numbers.present(2.0)
	var viewport := root.get_visible_rect()
	var edge := camera.project_position(Vector2(viewport.end.x - 8.0, viewport.get_center().y), 5.0)
	numbers.add_number(30, edge, Vector3.ZERO)
	direct = numbers._numbers.back()
	direct.centre = direct.origin
	var outer_lanes: Array = []
	numbers._append_visible_outer_lanes(outer_lanes, direct, camera.global_basis.x,
		camera.global_basis.y, Vector2(0.5, 0.3), Vector2(1.0, 0.6))
	check(outer_lanes.size() == 1 and outer_lanes[0].x < 0.0,
		"Only the inward outer lane is offered at the right viewport edge")
	lab.free()

func check_sparse_direct_damage_number_pop_clearance() -> void:
	var lab = preload("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	await ticks(12)
	var numbers = lab.get_node("CombatEffects/ZombieDamageNumbers")
	var camera: Camera3D = lab.camera
	camera.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 2.5, 7.0))
	numbers.add_number(15, Vector3(0.0, 1.0, 0.2), Vector3.ZERO)
	var earlier = numbers._numbers.back()
	numbers.present(0.0)
	numbers.present(0.72)
	var earlier_lane: Vector2 = earlier.layout_offset
	var origin := Vector3(0.0, earlier.centre.y - 0.82, -0.20)
	numbers.add_number(20, origin, Vector3.ZERO)
	numbers.present(0.0)
	var overlaps := 0
	for sample in 3:
		numbers.present(1.0 / 30.0)
		overlaps += damage_number_overlaps(damage_number_rectangles(numbers, camera))
	check(overlaps == 0, "Two successive direct hits stay apart through the new number's pop")
	check(earlier.layout_offset == earlier_lane and numbers.multimesh.visible_instance_count == 4,
		"The new pop keeps the earlier number in its original lane and draws both hits")
	lab.free()

func check_direct_damage_number_viewport_edges() -> void:
	var lab = preload("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	await ticks(12)
	var numbers = lab.get_node("CombatEffects/ZombieDamageNumbers")
	var camera: Camera3D = lab.camera
	camera.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 2.5, 7.0))
	camera.size = lab.MIN_CAMERA_SIZE
	var viewport := root.get_visible_rect()
	var centre := viewport.get_center()
	for screen: Vector2 in [Vector2(viewport.position.x + 6.0, centre.y),
			Vector2(viewport.end.x - 6.0, centre.y), Vector2(centre.x, viewport.position.y + 26.0)]:
		numbers.add_number(54, camera.project_position(screen, 5.0), Vector3.RIGHT)
		numbers.present(0.0)
		var number = numbers._numbers.front()
		var offset: Vector2 = number.layout_offset
		var readable := true
		for age in [0.0, 1.0 / 30.0, 1.0 / 30.0, 1.0 / 30.0]:
			numbers.present(age)
			var point: Vector3 = number.centre + camera.global_basis.x * offset.x + camera.global_basis.y * offset.y
			var half_size: Vector2 = Vector2(numbers.DIGIT_SIZE + numbers.DIGIT_ADVANCE, numbers.DIGIT_SIZE) \
				* (numbers.NUMBER_PIXEL_SIZE * numbers._number_scale(number.age) * 0.5)
			var upper_left := camera.unproject_position(point + Vector3(-half_size.x, half_size.y, 0.0))
			var lower_right := camera.unproject_position(point + Vector3(half_size.x, -half_size.y, 0.0))
			readable = readable and viewport.encloses(Rect2(upper_left, lower_right - upper_left))
		check(readable and number.layout_offset == offset and numbers.multimesh.visible_instance_count == 2,
			"A direct hit at the viewport edge can show both digits through its pop without snapping")
		numbers.present(2.0)
	numbers.add_number(54, camera.project_position(centre, 5.0), Vector3.ZERO)
	numbers.present(0.0)
	check(numbers._numbers.front().layout_offset == Vector2.ZERO,
		"A clear direct hit away from the edges keeps its original anchor")
	lab.free()

func check_splash_damage_number_viewport_edges() -> void:
	var lab = preload("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	await ticks(12)
	var numbers: DamageNumbers = lab.get_node("CombatEffects/ZombieDamageNumbers")
	var camera: Camera3D = lab.camera
	camera.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 2.5, 7.0))
	camera.size = lab.MIN_CAMERA_SIZE
	var viewport := root.get_visible_rect()
	var centre := viewport.get_center()
	for lane: Vector2 in [Vector2(centre.x, viewport.position.y - 6.0),
			Vector2(viewport.position.x + 6.0, centre.y),
			Vector2(viewport.end.x - 6.0, centre.y),
			Vector2(centre.x, viewport.end.y - 6.0)]:
		var hit := lane.clamp(viewport.position + Vector2(30.0, 30.0), viewport.end - Vector2(30.0, 30.0))
		numbers.add_number(34, camera.project_position(lane, 5.0), Vector3.RIGHT, true, 1.0,
			camera.project_position(hit, 5.0))
		numbers.present(0.0)
		var number = numbers._numbers.front()
		var offset: Vector2 = number.layout_offset
		var readable := true
		for delta: float in [0.0, 1.0 / 30.0, 1.0 / 30.0, 1.0 / 30.0]:
			numbers.present(delta)
			var position: Vector3 = number.centre + Vector3(offset.x, offset.y, 0.0)
			var half_size: Vector2 = number.glyph_size * (numbers.NUMBER_PIXEL_SIZE * numbers._number_scale(number.age) * 0.5)
			var first := camera.unproject_position(position + Vector3(-half_size.x, half_size.y, 0.0))
			var last := camera.unproject_position(position + Vector3(half_size.x, -half_size.y, 0.0))
			readable = readable and viewport.encloses(Rect2(first, last - first))
		check(readable and number.layout_offset == offset and numbers.multimesh.visible_instance_count == 2,
			"A splash on a visible target keeps two whole digits in one lane during the pop at %s" % lane)
		numbers.present(2.0)
	var inside := camera.project_position(centre, 5.0)
	var outside := camera.project_position(Vector2(centre.x, viewport.position.y - 100.0), 5.0)
	var near_edge := camera.project_position(Vector2(centre.x, viewport.position.y - 6.0), 5.0)
	for data: Array in [[inside, inside], [near_edge, outside], [outside, inside]]:
		numbers.add_number(34, data[0], Vector3.ZERO, true, 1.0, data[1])
		numbers.present(0.0)
		check(numbers._numbers.front().layout_offset == Vector2.ZERO,
			"Splash placement leaves clear anchors, invisible targets and distant numbers in place")
		numbers.present(2.0)
	var bar_centre := camera.project_position(Vector2(centre.x, viewport.position.y + 66.0), 5.0)
	var owner := HealthBarOwner.new()
	lab.add_child(owner)
	owner.global_position = bar_centre - Vector3.UP * HealthBars.BAR_HEIGHT
	owner.bar_slot = numbers.health_bars.add_bar(owner)
	numbers.add_number(4, near_edge, Vector3.ZERO, true, 1.0,
		camera.project_position(Vector2(centre.x, viewport.position.y + 175.0), 5.0))
	numbers.present(0.0)
	var number = numbers._numbers.front()
	var offset: Vector2 = number.layout_offset
	var bar := Rect2(Vector2(bar_centre.x, bar_centre.y) - HealthBars.BAR_SIZE * 0.5, HealthBars.BAR_SIZE)
	var clear := true
	for delta: float in [0.0, 1.0 / 30.0, 1.0 / 30.0, 1.0 / 30.0]:
		numbers.present(delta)
		var point: Vector2 = Vector2(number.centre.x, number.centre.y) + offset
		var size: Vector2 = number.glyph_size * numbers.NUMBER_PIXEL_SIZE * numbers._number_scale(number.age)
		clear = clear and not Rect2(point - size * 0.5, size).intersects(bar)
	check(clear and offset.y < 0.0 and absf(offset.x) > 0.2 and number.layout_offset == offset,
		"A recovered splash slides beside the health bar and stays in that lane during its pop")
	lab.free()

func check_dense_damage_number_layout(numbers, camera: Camera3D, origin: Vector3, fresh_count: int) -> void:
	var side := camera.global_basis.x
	var up := camera.global_basis.y
	var compact := PackedVector2Array()
	for use_sparse in [false, true]:
		numbers._numbers.clear()
		# Include already-displayed labels that overlap or sit outside the
		# compact area. Neither should move when the new numbers appear.
		for offset: float in [-1.1, 0.2, 9.0]:
			numbers.add_number(10, origin + side * offset, Vector3.ZERO)
			var previous = numbers._numbers.back()
			previous.layout_pending = false
			previous.layout_offset = Vector2(0.12, 0.17)
		for i in fresh_count:
			var hit := origin + side * (float(i % 6) * 0.18 - 0.42) + up * (floorf(i / 6.0) * 0.07)
			numbers.add_number(6000 if i % 3 == 0 else 8, hit, Vector3.ZERO)
		if use_sparse:
			# This isolated new label forces the wide layout path without
			# occupying any cells consulted by the compact group.
			numbers.add_number(100, origin + side * 60.0 + up * 60.0, Vector3.ZERO, true)
		for number in numbers._numbers:
			number.centre = number.origin
		var indices: PackedInt32Array = numbers._layout_indices()
		var view_ranges: Dictionary[int, Rect2] = {}
		for i in indices:
			var number = numbers._numbers[i]
			if not number.splash:
				view_ranges[i] = numbers._direct_pop_view_range(number, camera, side, number.layout_extent)
		var bounds: Rect2i = numbers._dense_layout_bounds(side, up, numbers.LAYOUT_STEPS, indices, view_ranges)
		check(bounds.has_area() != use_sparse, "The fixture exercises both the compact and wide damage layouts")
		numbers._place_new_numbers(camera, side, up)
		var positions := PackedVector2Array()
		for i in fresh_count + 3:
			positions.append(numbers._numbers[i].layout_offset)
		if use_sparse:
			check(positions == compact, "Compact and wide occupancy give identical offsets for all nearby numbers")
		else:
			compact = positions

func check_damage_number_bar_clearance() -> void:
	var lab = preload("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	var group = lab.get_node("Zombies")
	await ticks(13)
	check(group.spawn(lab.player, Basis.IDENTITY, lab.get_node("CombatEffects")),
		"The damage layout fixture spawns an adult zombie")
	if group.get_child_count() != 1:
		lab.free()
		return
	var zombie: CharacterBody3D = group.get_child(0)
	zombie.set_physics_process(false)
	zombie.global_position = lab.player.global_position + lab.player.visual.global_basis.z * 1.4
	attack(true)
	await ticks(2)
	attack(false)
	var numbers = lab.get_node("CombatEffects/ZombieDamageNumbers")
	for i in 60:
		await process_frame
		if not numbers._numbers.is_empty():
			break
	check(numbers._numbers.size() == 1 and zombie.health == 36 and zombie._feedback.bar_slot >= 0,
		"A real Sabre hit displays two damage digits and retains the target's bar")
	if numbers._numbers.size() == 1:
		var camera: Camera3D = lab.camera
		var bar_point: Vector3 = zombie._feedback.to_global(Vector3.UP * HealthBars.BAR_HEIGHT)
		var bar_centre := Vector2(bar_point.dot(camera.global_basis.x), bar_point.dot(camera.global_basis.y))
		var size := Vector2(0.86, 0.165)
		var bar_rect := Rect2(bar_centre - size * 0.5, size)
		var birth := damage_number_rectangles(numbers, camera)[0]
		var offset: Vector2 = numbers._numbers[0].layout_offset
		numbers.present(0.09)
		var pop := damage_number_rectangles(numbers, camera)[0]
		check(not birth.intersects(bar_rect) and not pop.intersects(bar_rect),
			"The born number and its pop keep the target's bar readable")
		check(numbers._numbers[0].layout_offset == offset and offset.length() <= 1.25,
			"The placement stays attached to that hit without jumping during the pop")
		print("DAMAGE_BAR_CLEARANCE birth=", birth.intersection(bar_rect).get_area(),
			" pop=", pop.intersection(bar_rect).get_area(), " offset=", offset)
	lab.free()

func check_direct_damage_number_small_view() -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(640, 360)
	root.add_child(viewport)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 30.0
	viewport.add_child(camera)
	camera.current = true
	var numbers := DamageNumbers.new()
	var glyph := ImageTexture.create_from_image(Image.create_empty(32, 32, false, Image.FORMAT_RGBA8))
	var digits: Array[Texture2D] = []
	digits.resize(10)
	digits.fill(glyph)
	numbers.setup(digits)
	viewport.add_child(numbers)
	await process_frame
	numbers.add_number(14, Vector3(0, 0, -4), Vector3.ZERO)
	numbers.add_number(11, Vector3(0, 0, -4), Vector3.ZERO, true)
	var direct := numbers._numbers[0]
	var splash := numbers._numbers[1]
	numbers.present(0.0)
	var birth_scale := direct.glyph_scale
	check(birth_scale > 1.8 and splash.glyph_scale == 1.0
		and direct.layout_extent.y > splash.layout_extent.y,
		"A small zoomed-out viewport grows direct numbers and reserves their larger footprint")
	var original_lane := direct.layout_offset
	camera.size = 4.5
	numbers.add_number(23, Vector3(0.7, 0, -4), Vector3.ZERO)
	var close_direct: DamageNumbers.DamageNumber = numbers._numbers.back()
	numbers.present(1.0 / 60.0)
	check(close_direct.glyph_scale == 1.0 and direct.glyph_scale == 1.0
		and direct.glyph_size == close_direct.glyph_size and direct.layout_extent == close_direct.layout_extent,
		"Returning to close range removes the far boost for old and new hits alike")
	var lane := close_direct.layout_offset
	var size := close_direct.glyph_size
	for zoom in [30.0, 24.0, 16.0, 11.0, 4.5, 30.0, 4.5, 30.0]:
		camera.size = zoom
		numbers.present(1.0 / 60.0)
		var expected := DamageNumbers.direct_glyph_scale(camera)
		check(close_direct.glyph_size.is_equal_approx(size * expected) and close_direct.layout_offset == lane
			and splash.glyph_scale == 1.0 and direct.glyph_scale == expected and direct.layout_offset == original_lane
			and direct.glyph_size == close_direct.glyph_size and direct.layout_extent == close_direct.layout_extent,
			"Repeated zoom preserves the lane and splash while adapting live direct damage")
	numbers._numbers.clear()
	for value in [10, 11, 12]:
		numbers.add_number(value, Vector3(0, 0, -4), Vector3.ZERO)
	numbers.add_number(13, Vector3(3, 0, -4), Vector3.ZERO)
	for sample in 8:
		numbers.present(0.0 if sample == 0 else 1.0 / 60.0)
		check(damage_number_overlaps(damage_number_rectangles(numbers, camera)) == 0,
			"Enlarged direct hits stay separate through the pop at far zoom (sample %d)" % sample)
	viewport.free()


func damage_number_rectangles(numbers, camera: Camera3D) -> Array[Rect2]:
	var rectangles: Array[Rect2] = []
	if DisplayServer.get_name() == "headless":
		# The dummy renderer doesn't retain per-instance transforms.
		for number in numbers._numbers:
			var centre := Vector2(number.centre.dot(camera.global_basis.x), number.centre.dot(camera.global_basis.y))
			centre += number.layout_offset
			var size: Vector2 = number.glyph_size * DamageNumbers.NUMBER_PIXEL_SIZE * DamageNumbers.LAYOUT_POP_SCALE
			rectangles.append(Rect2(centre - size * 0.5, size))
		return rectangles
	# The shared mesh draws splash digits first. A pooled slot beyond the
	# visible range can still hold a transform from the previous burst.
	var slot := 0
	for splash in [true, false]:
		for number in numbers._numbers:
			if number.splash != splash:
				continue
			var bounds := Rect2()
			for i in number.ascii_digits.size():
				var pose: Transform3D = numbers.multimesh.get_instance_transform(slot)
				var point: Vector3 = numbers.to_global(pose.origin)
				var centre := Vector2(point.dot(camera.global_basis.x), point.dot(camera.global_basis.y))
				var size: Vector2 = Vector2.ONE * numbers.DIGIT_SIZE * numbers.NUMBER_PIXEL_SIZE * pose.basis.x.length()
				var quad := Rect2(centre - size * 0.5, size)
				bounds = quad if i == 0 else bounds.merge(quad)
				slot += 1
			rectangles.append(bounds)
	check(slot == numbers.multimesh.visible_instance_count, "Each visible damage digit is measured exactly once")
	return rectangles

func damage_number_overlaps(rectangles: Array[Rect2]) -> int:
	var overlaps := 0
	for i in rectangles.size():
		for j in range(i):
			overlaps += int(rectangles[i].intersects(rectangles[j]))
	return overlaps

func check_crowd_sparks() -> void:
	var lab = preload("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	await ticks(12)
	var sparks := lab.get_node("ContactSparks") as ContactSparks
	var renderer := sparks.get_node("Streaks") as MultiMeshInstance3D
	var group := lab.get_node("Zombies")
	var origin: Vector3 = lab.player.global_position + Vector3.UP
	var nearest: Array[Vector3] = []
	for i in 5:
		nearest.append(origin + Vector3.RIGHT * (0.8 * (i + 1)))
	for reversed in [false, true]:
		lab.reset_player()
		for i in 100:
			var rank := 100 - i if reversed else i + 1
			group.sabre_contact.emit(origin + Vector3.RIGHT * (0.8 * rank),
				Vector3.RIGHT, "Attack3", 2, 1700, false)
		sparks._process(0.25)
		check(renderer.multimesh.visible_instance_count == 45,
			"A hitch before the first presentation still shows all selected contacts")
		sparks._process(1.0 / 30.0)
		var counts := [0, 0, 0, 0, 0]
		var ages_match := true
		for particle in sparks._particles:
			if particle.age >= particle.lifetime:
				continue
			ages_match = ages_match and is_equal_approx(particle.age, 1.0 / 30.0)
			for i in nearest.size():
				if particle.origin.distance_squared_to(nearest[i]) < 0.22 ** 2:
					counts[i] += 1
		check(ages_match and counts == [9, 9, 9, 9, 9] and renderer.multimesh.visible_instance_count == 45,
			"A 100-contact burst is still visible one frame after the hitch (far first: %s)" % reversed)
	lab.reset_player()
	group.sabre_contact.emit(origin, Vector3.RIGHT, "Attack3", 2, 1701, false)
	sparks._process(0.0)
	sparks._process(0.10)
	check(renderer.multimesh.visible_instance_count == 9, "Earlier streaks are visible before the hitch")
	group.sabre_contact.emit(origin + Vector3.RIGHT, Vector3.RIGHT, "Attack3", 2, 1702, false)
	sparks._process(0.25)
	check(renderer.multimesh.visible_instance_count == 9,
		"A hitch expires the previous burst while showing the new contact")
	lab.reset_player()
	sparks.queue_contact(origin, Vector3.RIGHT, 0.0, lab.player.render_presenter.display_clock + 1.0)
	sparks._process(0.0)
	check(renderer.multimesh.visible_instance_count == 0 and sparks.is_processing(),
		"A future contact stays queued while the renderer catches up")
	lab.reset_player()
	await process_frame
	await process_frame
	check(renderer.multimesh.visible_instance_count == 0 and not sparks.is_processing(),
		"Reset clears the crowd sparks and stops their frame callback")
	var quality := lab.get_node_or_null("HUD/ImpactFxPanel/Rows/ContactSparkQuality") as OptionButton
	check(quality != null, "The Lab exposes a control for the contact spark budget")
	if quality != null:
		check(quality.selected == 0, "The Lab starts with the approved contact spark budget")
		var low := quality.get_item_index(1)
		quality.select(low)
		quality.item_selected.emit(low)
		for rank in range(100, 0, -1):
			group.sabre_contact.emit(origin + Vector3.RIGHT * (0.8 * rank),
				Vector3.RIGHT, "Attack3", 2, 1703, false)
		sparks._process(0.0)
		var counts := [0, 0, 0]
		for particle in sparks._particles:
			if particle.age < particle.lifetime:
				for i in counts.size():
					if particle.origin.distance_squared_to(nearest[i]) < 0.22 ** 2:
						counts[i] += 1
		check(counts == [6, 6, 6] and renderer.multimesh.visible_instance_count == 18,
			"Reduced quality shows six sparks at each of the three nearest contacts")
		lab.reset_player()
		quality.select(0)
		quality.item_selected.emit(0)
		var future: float = lab.player.render_presenter.display_clock + 1.0
		for point in nearest:
			sparks.queue_contact(point, Vector3.RIGHT, point.distance_squared_to(origin), future)
		quality.select(low)
		quality.item_selected.emit(low)
		sparks._process(0.0)
		check(renderer.multimesh.visible_instance_count == 0 and sparks._pending.size() == 3,
			"Reducing quality keeps future sparks deferred at the three nearest contacts")
		var farthest: float = nearest[2].distance_squared_to(origin)
		check(sparks.contact_queue_index(farthest, false) == -1 and sparks.contact_queue_index(0.0, true) == -1
			and sparks.contact_queue_index(farthest * 0.5, false) >= 0,
			"The budget precheck preserves direct priority and keeps the existing contact on a tie")
		check_crowd_spark_retention(sparks, origin)
	lab.reset_player()
	var rows := lab.get_node("HUD/ImpactFxPanel/Rows")
	var opacity := rows.get_node("Opacity/Slider") as HSlider
	var duration := rows.get_node("Duration/Slider") as HSlider
	opacity.value = 0.0
	duration.value = 50.0
	group.sabre_contact.emit(origin, Vector3.RIGHT, "Attack3", 2, 1704, false)
	sparks._process(0.0)
	sparks._process(0.04)
	var active := sparks._particles.filter(func(particle): return particle.age < particle.lifetime)
	check(not sparks.visible and active.size() == 6 and active.all(func(particle): return is_equal_approx(particle.age, 0.08)),
		"Hidden melee streaks still age twice as fast at half duration")
	opacity.value = 55.0
	check(sparks.visible and is_equal_approx(renderer.multimesh.mesh.material.get_shader_parameter("opacity_scale"), 0.55),
		"Live opacity restores visibility without respawning streaks")
	lab.free()

func check_crowd_spark_retention(sparks: ContactSparks, origin: Vector3) -> void:
	for all_direct in [false, true]:
		sparks.clear()
		for i in 3:
			sparks.queue_contact(origin + Vector3.RIGHT * i, Vector3.RIGHT, float(i),
				-1.0, Vector3.RIGHT, false, not all_direct and i > 0)
		sparks._process(0.0)
		var later := origin + Vector3.RIGHT * 4.0
		sparks.queue_contact(later, Vector3.RIGHT, 4.0, -1.0, Vector3.RIGHT, false, true)
		sparks._process(0.04)
		var retained := sparks._particles.filter(func(spark):
			return spark.age < spark.lifetime and spark.contact_point.is_equal_approx(origin))
		var new_splash := sparks._particles.filter(func(spark):
			return spark.age < spark.lifetime and spark.contact_point.is_equal_approx(later))
		check(retained.size() == 6 and new_splash.size() == (0 if all_direct else 6)
			and sparks._streaks.visible_instance_count == 18,
			"A full pool retains the direct flash when a later splash arrives (all direct: %s)" % all_direct)
		sparks.queue_contact(later, Vector3.RIGHT, 4.0, -1.0, Vector3.RIGHT)
		sparks._process(0.01)
		var new_direct := sparks._particles.filter(func(spark):
			return spark.age < spark.lifetime and spark.contact_point.is_equal_approx(later) and is_equal_approx(spark.peak_opacity, 1.0))
		check(new_direct.size() == 6 and sparks._streaks.visible_instance_count == 18,
			"The next direct contact can still use six slots at full capacity")
	# Put the cursor near the end of a full ring whose old splash sparks tie.
	sparks.clear()
	for i in 3:
		sparks.queue_contact(origin + Vector3.RIGHT * i, Vector3.RIGHT, float(i),
			-1.0, Vector3.RIGHT, false, true)
	sparks._process(0.0)
	for slot in 18:
		sparks._particles[slot].lifetime = 0.2
		sparks._particles[slot].age = 0.06
	sparks._next = 16
	var contact := origin + Vector3.RIGHT * 4.0
	sparks.queue_contact(contact, Vector3.RIGHT, 4.0)
	sparks._process(0.02)
	var replaced := PackedInt32Array()
	for slot in 18:
		if sparks._particles[slot].contact_point == contact:
			replaced.append(slot)
	check(replaced == PackedInt32Array([0, 1, 2, 3, 16, 17]) and sparks._next == 4,
		"Equal-priority replacements keep the circular order across the end of the pool")

func check_splash_surface_sparks() -> void:
	var lab = preload("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	await ticks(18)
	var sparks := lab.get_node("ContactSparks") as ContactSparks
	var centre := Vector3(0.0, 1.3, 2.0)
	var capsule := Vector2(0.32, 0.55)
	var axis := Vector3.UP * capsule.y
	var blade := PackedVector3Array([
		centre + Vector3(-0.6, 0.0, 0.6), centre + Vector3(0.6, 0.0, 0.6),
	])
	for splash in [false, true]:
		sparks.clear()
		sparks._random.seed = 58136
		lab._show_contact_fx(centre, Vector3.FORWARD, "Attack1", 1800 + int(splash),
			-1.0, capsule, blade, Vector3.ZERO, splash)
		sparks._process(0.0)
		var active := sparks._particles.filter(func(particle): return particle.age < particle.lifetime)
		check(active.size() == 9, "A blade contact retains its nine sparks")
		var inward := active.filter(func(particle): return particle.velocity.dot(Vector3.BACK) < -0.0001)
		if splash:
			var inside := active.any(func(particle):
				var nearest := Geometry3D.get_closest_point_to_segment(particle.origin, centre - axis, centre + axis)
				return particle.origin.distance_squared_to(nearest) < (capsule.x - 0.0005) ** 2)
			check(inward.is_empty() and not inside, "Grounded splash sparks leave the struck capsule")
		else:
			check(not inward.is_empty(), "The direct burst retains its existing spread")
	lab.free()

func check_spark_wall_reach() -> void:
	var lab = preload("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	await ticks(18)
	lab._select_arena_layout(0)
	lab.player.set_physics_process(false)
	lab.player.global_position = Vector3.ZERO
	var wall := StaticBody3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(4.2, 3.0, 0.045)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	wall.add_child(collision)
	lab.add_child(wall)
	wall.position = Vector3(0.0, 1.5, 5.238)
	await ticks(3)
	var sparks: ContactSparks = lab._contact_sparks
	lab._show_contact_fx(Vector3(0.0, 0.8, 1.5), Vector3.BACK, "Attack1", 301)
	check(sparks._wall_box_count == 0, "The ordinary nearby contact uses its original search bounds")
	lab._show_contact_fx(Vector3(0.0, 0.8, 4.73), Vector3.BACK, "NativeCurvedAttack3", 302)
	check(sparks._wall_box_count == 1, "A distant contact can extend the same physics tick's wall search")
	lab.player.global_position.z = -0.8
	lab._spark_wall_frame = -1
	lab._sample_spark_walls()
	check(sparks._wall_box_count == 1, "Moving the player leaves walls in range of sparks awaiting presentation")
	sparks._process(0.0)
	lab._spark_wall_frame = -1
	lab._sample_spark_walls()
	check(sparks._streaks.visible_instance_count > 0 and sparks._wall_box_count == 1,
		"Moving the player leaves walls in range of visible sparks")
	var clutter := StaticBody3D.new()
	for i in 12:
		var foot := CollisionShape3D.new()
		var block := BoxShape3D.new()
		block.size = Vector3(0.26, 0.32, 0.26)
		foot.shape = block
		foot.position = Vector3(-1.6 + 0.45 * (i % 6), 0.16, -2.6 - 0.6 * floorf(i / 6.0))
		clutter.add_child(foot)
	lab.add_child(clutter)
	var lateral_wall := wall.duplicate() as StaticBody3D
	lateral_wall.position.x = 4.60
	lab.add_child(lateral_wall)
	sparks.set_process(false)
	await ticks(2)
	lab._spark_wall_frame = -1
	lab._sample_spark_walls()
	# Its centre is distant, but its near edge is only 2.55 m from the second hit.
	check(sparks._wall_box_count == 2 and not sparks._dense_cover
			and has_spark_cover_at(sparks, lateral_wall.global_position) and has_spark_cover_at(sparks, wall.global_position),
		"The long fan retains both reachable walls when the broad search fills")
	lateral_wall.position.x = 5.60
	await ticks(2)
	sparks.set_process(true)
	lab._spark_wall_frame = -1
	lab._sample_spark_walls()
	check(sparks._wall_box_count == 1, "A full broad query keeps the wall around live sparks and drops remote clutter")
	if sparks._wall_box_count == 1:
		var material := sparks._streaks.mesh.material as ShaderMaterial
		var axes: PackedVector4Array = material.get_shader_parameter("wall_box_axes")
		var centre := wall.global_position
		var centre_point := Vector4(centre.x, centre.y, centre.z, 1.0)
		check(absf(axes[2].dot(centre_point)) < 0.001, "The retained cover is the wall next to the impact")
	lab._sample_spark_walls(Vector3(lateral_wall.position.x, 0.8, 4.73))
	check(sparks._wall_box_count == 2, "A new contact outside the tight bounds keeps both nearby walls")
	lateral_wall.free()
	clutter.free()
	sparks._process(1.0)
	lab._spark_wall_frame = -1
	lab._sample_spark_walls()
	check(sparks._wall_box_count == 0, "Expired sparks release their search area")
	lab.free()

func check_remote_spark_clutter() -> void:
	var lab = preload("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	await ticks(18)
	var point: Vector3 = lab.player.global_position + Vector3.UP
	for index in 12:
		add_spark_test_box(lab, point + Vector3(4.5, 0, index * 0.2 - 1.1), Vector3.ONE * 0.12)
	await ticks(3)
	var sparks: ContactSparks = lab._contact_sparks
	lab._sample_spark_walls(point)
	check(sparks._wall_box_count == 0 and not sparks._dense_cover,
		"Clutter outside the full burst cannot force compact cover after the broad query fills")
	var nearby := add_spark_test_box(lab, point + Vector3.RIGHT, Vector3.ONE * 0.2)
	await ticks(3)
	lab._sample_spark_walls(point)
	check(sparks._wall_box_count == 1 and not sparks._dense_cover and has_spark_cover_at(sparks, nearby.global_position),
		"A complete tight query keeps the local blocker without shortening the whole burst")
	# A leader travels farther than the reduced reach used for incomplete lists.
	var tip := add_spark_test_box(lab, point + Vector3.LEFT * 2.1, Vector3.ONE * 0.2)
	await ticks(3)
	lab._sample_spark_walls(point)
	check(sparks._wall_box_count == 2 and not sparks._dense_cover and has_spark_cover_at(sparks, tip.global_position),
		"An outer blocker clips the long leader without suppressing the rest of the fan")
	for index in ContactSparks.MAX_WALL_BOXES - 2:
		add_spark_test_box(lab, point + Vector3(index * 0.3 - 0.8, 0.0, 2.0), Vector3.ONE * 0.12)
	await ticks(3)
	lab._sample_spark_walls(point)
	check(sparks._wall_box_count == ContactSparks.MAX_WALL_BOXES and not sparks._dense_cover
			and has_spark_cover_at(sparks, tip.global_position),
		"Exactly eight blockers fit the shader without a dense fallback")
	add_spark_test_box(lab, point + Vector3(0.0, 0.0, -2.0), Vector3.ONE * 0.12)
	await ticks(3)
	lab._sample_spark_walls(point)
	check(sparks._dense_cover and has_spark_cover_at(sparks, nearby.global_position),
		"Overflow still shortens the fan and keeps the nearest blocker")
	lab.free()

func check_split_spark_cover() -> void:
	var lab = preload("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	await ticks(18)
	lab._select_arena_layout(0)
	lab.player.set_physics_process(false)
	lab.player.global_position = Vector3.ZERO
	var clutter := StaticBody3D.new()
	for i in 14:
		var small := BoxShape3D.new()
		small.size = Vector3(0.14, 0.25, 0.13)
		var foot := CollisionShape3D.new()
		foot.shape = small
		foot.position = Vector3(-1.13, 0.7, -0.82 + 0.12 * i)
		clutter.add_child(foot)
	lab.add_child(clutter)
	var walls := PackedVector3Array([Vector3(-0.60, 1.5, -4.05),
		Vector3(0.60, 1.5, 4.05), Vector3(0.85, 1.5, 0.0)])
	for i in walls.size():
		var wall := StaticBody3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(0.9, 3.0, 0.05) if i < 2 else Vector3(0.05, 3.0, 0.8)
		var collider := CollisionShape3D.new()
		collider.shape = shape
		wall.add_child(collider)
		wall.position = walls[i]
		lab.add_child(wall)
	await ticks(3)
	var sparks: ContactSparks = lab._contact_sparks
	sparks.queue_contact(Vector3(-0.60, 0.8, -3.70), Vector3.FORWARD, 2.0)
	sparks._process(0.0)
	sparks.queue_contact(Vector3(0.60, 0.8, 3.70), Vector3.BACK, 3.0)
	lab._spark_wall_frame = -1
	lab._sample_spark_walls()
	check(sparks._wall_box_count == 2 and has_spark_cover_at(sparks, walls[0])
		and has_spark_cover_at(sparks, walls[1]),
		"Both groups keep their nearby walls when unreachable shapes fill the merged query")
	var middle := Vector3(0.60, 0.8, 0.0)
	check(lab._spark_wall_bounds.encloses(AABB(middle, Vector3.ZERO).grow(ContactSparks.WALL_SEARCH_MARGIN)),
		"The third impact is inside the merged query but outside the first two origins' reach")
	lab._sample_spark_walls(middle)
	check(sparks._wall_box_count == 3 and has_spark_cover_at(sparks, walls[2]),
		"A third impact inside the merged bounds restores cover in the gap in the same tick")
	lab.free()

func check_single_spark_cover_priority() -> void:
	var lab = preload("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	lab._set_combat_audio(false)
	await ticks(18)
	lab._select_weapon(lab.Weapon.CURVED_GREATSWORD)
	await ticks(12)
	var actor: CharacterBody3D = lab.player
	var group = lab.get_node("Zombies")
	if not group.spawn(actor, Basis.IDENTITY, lab.get_node("CombatEffects"), false, true):
		check(false, "The single-spark fixture can spawn a Baby Zombie")
		lab.free()
		return
	var zombie = group.get_child(0)
	zombie.set_physics_process(false)
	zombie.health = 100
	var forward: Vector3 = actor.visual.global_basis.z.slide(Vector3.UP).normalized()
	var lateral := Vector3.UP.cross(forward)
	var target := actor.global_position + forward * 4.5
	zombie.global_position = target
	zombie.reset_physics_interpolation()
	var wall := add_spark_test_box(lab, target + forward * 0.11 + Vector3.UP * 1.5, Vector3(4.2, 3.0, 0.045))
	for i in 12:
		var side := -1.0 if i < 6 else 1.0
		var point := target - forward * (0.60 + 0.24 * floorf(i / 6.0)) \
			+ lateral * (0.95 + 0.20 * (i % 2)) * side + Vector3.UP * (0.28 + 0.27 * (i % 3))
		add_spark_test_box(lab, point, Vector3(0.26, 0.32, 0.26))
	var camera: Camera3D = lab.camera
	lab.set_process(false)
	camera.global_position = target + Vector3.UP * 1.3 + forward * 3.0
	camera.look_at(target + Vector3.UP * 1.09)
	await ticks(3)
	attack(true)
	for tick in 180:
		await physics_frame
		if zombie.health < 100:
			break
	attack(false)
	var sparks: ContactSparks = lab._contact_sparks
	await ticks(9)
	lab._spark_wall_frame = -1
	lab._sample_spark_walls()
	print("SINGLE_SPARK_COVER walls=", sparks._wall_box_count,
		" nearest_first=", has_spark_cover_at(sparks, wall.position, 1), " hp=", zombie.health)
	check(zombie.health == 70 and sparks.wall_search_origins(Vector3.INF).size() == 1,
		"One Curved Greatsword finisher generates one spark group at the wall")
	check(sparks._wall_box_count == ContactSparks.MAX_WALL_BOXES and has_spark_cover_at(sparks, wall.position, 1),
		"The closest wall gets first priority when one spark group fills the tight query")
	lab.free()

func add_spark_test_box(lab: Node3D, point: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)
	body.position = point
	lab.add_child(body)
	return body

func has_spark_cover_at(sparks: ContactSparks, centre: Vector3, limit := ContactSparks.MAX_WALL_BOXES) -> bool:
	var axes: PackedVector4Array = sparks._streaks.mesh.material.get_shader_parameter("wall_box_axes")
	var point := Vector4(centre.x, centre.y, centre.z, 1.0)
	for index in mini(sparks._wall_box_count, limit):
		if (absf(axes[index * 3].dot(point)) < 0.001 and absf(axes[index * 3 + 1].dot(point)) < 0.001
				and absf(axes[index * 3 + 2].dot(point)) < 0.001):
			return true
	return false

func check_visible_blade_capsule_origin() -> void:
	var capsule := Vector2(0.4, 0.7)
	var blade := PackedVector3Array([Vector3(-1, 0, 0.17), Vector3(1, 0, 0.17)])
	var side := sqrt(capsule.x * capsule.x - 0.17 * 0.17)
	var front := ContactSparks.contact_surface_point(Vector3.ZERO, capsule, blade, Vector3.FORWARD, Vector3.RIGHT)
	check(front.distance_to(Vector3(side, 0, 0.17)) < 0.001,
		"A blade that crosses the body uses the exposed intersection, even on the tip side")

	var back := ContactSparks.contact_surface_point(Vector3.ZERO, capsule, blade, Vector3.FORWARD, Vector3.FORWARD)
	check(back.is_equal_approx(Vector3(0, 0, 0.4)),
		"When both intersections are behind the capsule, use the original surface sample")

	var cap_blade := PackedVector3Array([Vector3(-1, 0.87, 0), Vector3(1, 0.87, 0)])
	var cap := ContactSparks.contact_surface_point(Vector3.ZERO, capsule, cap_blade, Vector3.FORWARD, Vector3.LEFT)
	check(cap.distance_to(Vector3(-side, 0.87, 0)) < 0.001,
		"The visible intersection also lies on the rounded capsule cap")

func check_blade_contact_spark_origin() -> void:
	var lab = preload("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	var group = lab.get_node("Zombies")
	var sparks := lab.get_node("ContactSparks") as ContactSparks
	for baby in [false, true]:
		lab.reset_player()
		await ticks(12)
		lab._select_weapon(lab.Weapon.SWORD if baby else lab.Weapon.SABRE)
		if not group.spawn(lab.player, Basis.IDENTITY, lab.get_node("CombatEffects"), false, baby):
			check(false, "The blade-contact fixture spawns a source zombie")
			break
		var zombie = group.get_child(0)
		zombie.set_physics_process(false)
		var forward: Vector3 = lab.player.visual.global_basis.z
		zombie.global_position = lab.player.global_position + forward * 1.4
		var centres: Array[Vector3] = []
		var hit_frames: Array[int] = []
		var blade_poses: Array[PackedVector3Array] = []
		var contact_times: Array[float] = []
		var displayed_contacts: Array[Vector3] = []
		lab.player.grounded_sabre_impact.connect(func(_index, _clip, _serial, at: float): contact_times.append(at), CONNECT_ONE_SHOT)
		var sample_blade := func():
			if not hit_frames.is_empty() and Engine.get_physics_frames() > hit_frames[0]:
				return
			if blade_poses.size() == 2:
				blade_poses.pop_front()
			blade_poses.append(PackedVector3Array([
				lab.player.marker_base.global_position, lab.player.marker_tip.global_position]))
			if centres.is_empty() or contact_times.is_empty():
				return
			var presenter = lab.player.render_presenter
			var previous_alpha: float = presenter.render_alpha
			presenter.prepare(inverse_lerp(presenter.previous.clock, presenter.current.clock, contact_times[0]))
			var base: Vector3 = presenter.display_marker(lab.player.marker_base).origin
			var tip: Vector3 = presenter.display_marker(lab.player.marker_tip).origin
			presenter.prepare(previous_alpha)
			displayed_contacts.append(ContactSparks.contact_surface_point(centres[0], zombie.contact_capsule_dimensions(),
				PackedVector3Array([base, tip]), forward))
		lab.player.physics_pose_ready.connect(sample_blade)
		group.sabre_contact.connect(func(point, _direction, _clip, _index, _serial, _lethal):
			centres.append(point)
			hit_frames.append(Engine.get_physics_frames()), CONNECT_ONE_SHOT)
		attack(true)
		await ticks(2)
		attack(false)
		for i in 36:
			await physics_frame
			if not centres.is_empty() and sparks._streaks.visible_instance_count > 0:
				break
		check(centres.size() == 1 and sparks._streaks.visible_instance_count == 9,
			"A real grounded blade strike emits one nine-streak burst (baby: %s)" % baby)
		lab.player.physics_pose_ready.disconnect(sample_blade)
		if not centres.is_empty():
			var capsule: CapsuleShape3D = zombie._live_capsule
			var centre := centres[0]
			var axis := Vector3.UP * (capsule.height * 0.5 - capsule.radius)
			var spark_origin := Vector3.ZERO
			var mean_heading := Vector3.ZERO
			var count := 0
			var buried := 0
			var expected_damping := 0.42 if baby else 0.30
			var matching_damping := 0
			for spark in sparks._particles:
				if spark.age < spark.lifetime:
					spark_origin += spark.contact_point
					mean_heading += spark.velocity.normalized()
					count += 1
					var nearest := Geometry3D.get_closest_point_to_segment(spark.origin, centre - axis, centre + axis)
					buried += int(spark.origin.distance_to(nearest) < capsule.radius - 0.0005)
					if is_equal_approx(spark.travel_damping, expected_damping):
						matching_damping += 1
			check(count > 0 and matching_damping == count,
				"A direct grounded strike uses the travel curve of the selected weapon (baby: %s)" % baby)
			check(buried == 0, "A direct grounded strike starts every streak outside the struck capsule (baby: %s, buried: %d)"
				% [baby, buried])
			if count > 0:
				spark_origin /= count
				var axis_point := Geometry3D.get_closest_point_to_segment(spark_origin, centre - axis, centre + axis)
				var distance := spark_origin.distance_to(axis_point)
				check(absf(distance - capsule.radius) < 0.001,
					"The spark origin is on the victim capsule (baby: %s)" % baby)
				check(displayed_contacts.size() == 1 and displayed_contacts[0].distance_to(spark_origin) < 0.001,
					"The burst meets the blade shown at the contact time (baby: %s)" % baby)
				var light: OmniLight3D = lab.get_node("CombatImpactLight")
				var light_error := light.global_position.distance_to(spark_origin)
				check(light.visible and light_error < 0.001,
					"The grounded blade lights the same capsule point as its streaks (baby: %s)" % baby)
				check(blade_poses.size() == 2, "The strike has a sampled blade pose on each side of the physics interval")
				if blade_poses.size() == 2:
					var before := blade_poses[0]
					var hit := blade_poses[1]
					var span := hit[1] - hit[0]
					var fraction := clampf((spark_origin - hit[0]).dot(span) / span.length_squared(), 0.0, 1.0)
					var cut := hit[0].lerp(hit[1], fraction) - before[0].lerp(before[1], fraction)
					var alignment := (mean_heading / count).dot(cut.normalized())
					check(alignment > 0.38, "The burst follows the blade through its contact point (baby: %s)" % baby)
					print("BLADE_SPARK_AXIS baby=", baby, " swing=", cut.normalized(), " alignment=", alignment)
				print("BLADE_SPARK_ORIGIN baby=", baby, " radius=", capsule.radius, " distance=", distance,
					" light_error_m=", light_error)
		zombie.free()
	lab.free()

func check_gauntlet_contact_spark_origins(baby := false, lateral := 0.0) -> void:
	var lab = preload("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	var group := lab.get_node("Zombies")
	var sparks := lab.get_node("ContactSparks") as ContactSparks
	for basic: bool in [false, true]:
		lab.reset_player()
		await ticks(12)
		lab._select_weapon(lab.Weapon.BASIC_GAUNTLETS if basic else lab.Weapon.GAUNTLETS)
		if not group.spawn(lab.player, Basis.IDENTITY, lab.get_node("CombatEffects"), false, baby):
			check(false, "The Gauntlets fixture spawns its real target")
			break
		var target = group.get_child(0)
		target.set_physics_process(false)
		target.global_position = lab.player.global_position + lab.player.visual.global_basis.z * 1.34 + lab.player.visual.global_basis.x * lateral
		target.health = 100
		var centres: Array[Vector3] = []
		var frames: Array[int] = []
		var expected: Array[Vector3] = []
		var shown: Array[Vector3] = []
		var directions: Array[Vector3] = []
		var light_positions: Array[Vector3] = []
		var short_bursts: Array[bool] = []
		var close_streak_counts: Array[int] = []
		var contact_times: Array[float] = []
		var buried_births: Array[int] = []
		var buried_first_steps: Array[int] = []
		var record_time := func(index: int, _clip, _serial, at: float):
			if index == contact_times.size():
				contact_times.append(at)
		lab.player.grounded_sabre_impact.connect(record_time)
		var record_hit := func(point: Vector3, _direction, _clip, index: int, _serial, _lethal):
			if index == centres.size():
				centres.append(point)
				frames.append(Engine.get_physics_frames())
		group.sabre_contact.connect(record_hit)
		var measure_pose := func():
			if expected.size() == centres.size() or frames.back() != Engine.get_physics_frames():
				return
			var index := expected.size()
			var left := index == 2
			var glove: MeshInstance3D
			if basic:
				glove = lab._basic_gauntlet_mounts[0 if left else 1]
			else:
				glove = lab._left_gauntlet if left else lab._right_gauntlet
			var box := glove.get_aabb()
			var knuckle := box.get_center()
			knuckle.z = box.end.z
			var presenter = lab.player.render_presenter
			var previous_alpha: float = presenter.render_alpha
			presenter.prepare(inverse_lerp(presenter.previous.clock, presenter.current.clock, contact_times[index]))
			var fist := Transform3D(presenter.display_meshes[presenter.meshes.find(glove)]) * knuckle
			presenter.prepare(previous_alpha)
			var capsule: CapsuleShape3D = target._live_capsule
			var half_axis := capsule.height * 0.5 - capsule.radius
			var centre := centres[index]
			var axis_point := centre
			axis_point.y = clampf(fist.y, centre.y - half_axis, centre.y + half_axis)
			expected.append(axis_point + (fist - axis_point).normalized() * capsule.radius)
			if index == 1:
				check(absf(lab.player.animation_player.current_animation_position - 0.30) < 0.035
					and fist.y < 2.0, "The uppercut hits as the right glove rises through torso height")
		lab.player.physics_pose_ready.connect(measure_pose)
		var births: Array[int] = []
		var lost_focus: Array[int] = []
		var start_tick := Engine.get_physics_frames()
		var on_focus_exit := func():
			lost_focus.append(Engine.get_physics_frames() - start_tick)
		root.focus_exited.connect(on_focus_exit)
		var measure_birth := func():
			if shown.size() >= expected.size():
				return
			var origin := Vector3.ZERO
			var axis := Vector3.ZERO
			var compact := true
			var close_streaks := 0
			var count := 0
			var buried := 0
			var buried_after_step := 0
			var capsule: Vector2 = target.contact_capsule_dimensions()
			var center := centres[shown.size()]
			var axis_start := center - Vector3.UP * capsule.y
			var axis_end := center + Vector3.UP * capsule.y
			for spark in sparks._particles:
				if spark.age < spark.lifetime and is_zero_approx(spark.age):
					var direction: Vector3 = spark.velocity.normalized()
					origin += spark.contact_point
					var nearest := Geometry3D.get_closest_point_to_segment(spark.origin, axis_start, axis_end)
					buried += int(spark.origin.distance_to(nearest) < capsule.x - 0.0005)
					var step := 1.0 / 60.0
					var travel: float = step * (1.0 - spark.travel_damping * step / spark.lifetime)
					var next_point: Vector3 = spark.origin + spark.velocity * travel
					var next_axis_point := Geometry3D.get_closest_point_to_segment(next_point, axis_start, axis_end)
					buried_after_step += int(next_point.distance_to(next_axis_point) < capsule.x - 0.0005)
					var gap: float = (spark.origin - spark.contact_point).dot(direction) - spark.length * 0.5
					if gap <= 0.065:
						close_streaks += 1
					axis += direction
					compact = compact and spark.length < 0.15 and spark.lifetime < 0.165
					count += 1
			if count > 0:
				births.append(count)
			if count == 9:
				if DisplayServer.get_name() != "headless":
					var instances := sparks._streaks
					var bounds := instances.custom_aabb
					var contains_streaks := bounds.has_volume()
					for slot in instances.visible_instance_count:
						var pose := instances.get_instance_transform(slot)
						contains_streaks = contains_streaks and bounds.encloses(pose * instances.mesh.get_aabb())
					check(contains_streaks, "The Gauntlets renderer has bounds for every streak on its birth frame")
				shown.append(origin / count)
				buried_births.append(buried)
				buried_first_steps.append(buried_after_step)
				var facing: Basis = lab.player.visual.global_basis.orthonormalized()
				directions.append(facing.inverse() * axis.normalized())
				light_positions.append(lab.get_node("CombatImpactLight").global_position)
				short_bursts.append(compact)
				close_streak_counts.append(close_streaks)
		process_frame.connect(measure_birth)
		attack(true)
		var released_at := -1
		for i in 160:
			await physics_frame
			if not lab.player._e and released_at < 0:
				released_at = i + 1
			if shown.size() == 3:
				break
		attack(false)
		root.focus_exited.disconnect(on_focus_exit)
		var context := "basic=%s baby=%s" % [basic, baby]
		print("GAUNTLET_CHAIN ", JSON.stringify({"basic": basic, "baby": baby,
			"release_tick": released_at, "focus_exit_ticks": lost_focus,
			"impacts": contact_times.size(), "contacts": centres.size(), "poses": expected.size(),
			"fresh_streaks": births, "bursts": shown.size()}))
		check(released_at < 0, "Synthetic E interrupted at tick %d, %s" % [released_at, context])
		check(contact_times.size() == 3, "Three punch impact events required, " + context)
		check(centres.size() == 3, "Three target contacts required, " + context)
		check(expected.size() == centres.size(), "Every contact needs a matching fist pose, " + context)
		check(shown.size() == centres.size() and births.size() == shown.size(),
			"Each confirmed punch needs its own nine-streak burst, " + context)
		for i in mini(expected.size(), shown.size()):
			var error := shown[i].distance_to(expected[i])
			check(error < 0.001, "Gauntlets hit %s emits from the capsule surface nearest the punching hand" % (i + 1))
			check(close_streak_counts[i] == 3,
				"Gauntlets hit %d has three near-contact streaks and six outer streaks (%d near)"
				% [i + 1, close_streak_counts[i]])
			check(buried_births[i] == 0,
				"No gauntlet streak is born inside the struck capsule (basic=%s baby=%s hit=%d buried=%d)"
				% [basic, baby, i + 1, buried_births[i]])
			check(buried_first_steps[i] == 0,
				"Gauntlet streaks remain clear after the first step (basic=%s baby=%s hit=%d buried=%d)"
				% [basic, baby, i + 1, buried_first_steps[i]])
			check(short_bursts[i], "Gauntlets hit %d uses short, compact contact streaks" % (i + 1))
			check(light_positions[i].distance_to(expected[i]) < 0.001,
				"Gauntlets hit %d lights the same surface point as its streaks" % (i + 1))
			var direction := directions[i]
			match i:
				0:
					check(direction.z > 0.60 and direction.x > 0.17, "The jab streaks fan forward with the right fist")
				1:
					check(direction.y > 0.85, "The uppercut streaks fan upward with the right fist")
				2:
					check(direction.x < -0.50 and direction.z > 0.40, "The finisher streaks fan across the body with the left fist")
			print("GAUNTLET_SPARK_ORIGIN basic=", basic, " attack=", i + 1, " baby=", baby, " buried=", buried_births[i], " error_m=", error, " direction=", direction)
		process_frame.disconnect(measure_birth)
		lab.player.physics_pose_ready.disconnect(measure_pose)
		lab.player.grounded_sabre_impact.disconnect(record_time)
		group.sabre_contact.disconnect(record_hit)
		target.free()
	lab.free()

func check_splash_flash_strength() -> void:
	var lab = preload("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	await ticks(12)
	var group = lab.get_node("Zombies")
	for baby in [false, true]:
		if not group.spawn(lab.player, Basis.IDENTITY, lab.get_node("CombatEffects"), false, baby):
			check(false, "The hit flash fixture spawns a source zombie")
			break
		var zombie = group.get_child(group.get_child_count() - 1)
		var point: Vector3 = zombie.combat_center()
		var health: int = zombie.health
		var strike := {"damage": 3 if baby else 10, "range_m": 2.5, "angle": 20.0, "strength": 500.0, "stagger": 12.0}
		var splash_damage := 1 if baby else 3
		var mesh := zombie._mesh as MeshInstance3D
		group._apply_contact(zombie, point, "Attack1", 0, 1705, strike, Vector3.RIGHT, true, point)
		check(zombie.health == health - splash_damage and is_equal_approx(float(mesh.get_instance_shader_parameter("hit_flash")), 0.3),
			"Splash keeps the weaker body flash at the actual hit (baby: %s)" % baby)
		zombie._process(0.12)
		check(is_equal_approx(float(mesh.get_instance_shader_parameter("hit_flash")), 0.3),
			"A delayed first render keeps the splash peak (baby: %s)" % baby)
		zombie._process(0.02)
		check(is_equal_approx(float(mesh.get_instance_shader_parameter("hit_flash")), 0.3),
			"Splash keeps its weaker amplitude as the clock advances (baby: %s)" % baby)
		group._apply_contact(zombie, point, "Attack1", 0, 1706, strike, Vector3.RIGHT, false, point)
		group._apply_contact(zombie, point, "Attack1", 0, 1707, strike, Vector3.RIGHT, true, point)
		check(is_equal_approx(float(mesh.get_instance_shader_parameter("hit_flash")), 1.0),
			"Splash cannot lower a direct flash that hasn't been displayed (baby: %s)" % baby)
		zombie._process(0.0)
		zombie._process(0.12)
		group._apply_contact(zombie, point, "Attack1", 0, 1708,
			strike.merged({"damage": 200}, true), Vector3.RIGHT, true, point)
		check(zombie.health == 0 and is_equal_approx(float(mesh.get_instance_shader_parameter("hit_flash")), 0.3),
			"A lethal splash retains the weaker flash during the ragdoll handoff (baby: %s)" % baby)
		zombie.free()
	lab.free()


func check_crowd_splash_visibility() -> void:
	for size: int in [3, 4, 12]:
		var lab = preload("res://scenes/dev/MechanicLab.tscn").instantiate()
		root.add_child(lab)
		current_scene = lab
		await ticks(12)
		var group = lab.get_node("Zombies")
		var basis: Basis = lab.player.visual.global_basis
		var origin: Vector3 = lab.player.global_position
		var sparks := lab.get_node("ContactSparks") as ContactSparks
		var crowded := size == 12
		if crowded:
			var quality := lab.get_node("HUD/ImpactFxPanel/Rows/ContactSparkQuality") as OptionButton
			quality.select(quality.get_item_index(lab.SparkBudget.LOW))
			quality.item_selected.emit(quality.selected)
		var zombies: Array[CharacterBody3D] = []
		var positions := PackedVector3Array()
		for i in size:
			if not group.spawn(lab.player, Basis.IDENTITY, lab.get_node("CombatEffects"), false, i % 2 == 1):
				break
			var zombie: CharacterBody3D = group.get_child(i)
			zombie.set_physics_process(false)
			var offset := Vector3((i % 4 - 1.5) * 0.42, 0.0, 1.28 + (i / 4) * 0.38)
			if crowded and i == 0:
				offset = Vector3(0, 0, 2.36)
			positions.append(origin + basis * offset)
			# Let the melee lock acquire the direct target before the pack
			# moves between it and the player during windup.
			zombie.global_position = positions[i] + basis.z * (3.0 if crowded and i > 0 else 0.0)
			zombie.health = 100
			zombie.max_health = 100
			zombies.append(zombie)
		check(zombies.size() == size, "The real sweep fixture spawns %d mixed zombies" % size)
		if zombies.size() != size:
			lab.free()
			continue
		var peaks: Array[float] = []
		var streak_points := PackedVector3Array()
		var streak_opacities := PackedFloat32Array()
		var splash_lifetimes: Array[float] = []
		var headless := DisplayServer.get_name() == "headless"
		var capture := func():
			if not peaks.is_empty():
				return
			var shown: Array[float] = []
			for zombie in zombies:
				var weight: Variant = zombie._mesh.get_instance_shader_parameter(&"hit_flash")
				if weight != null and float(weight) > 0.0:
					shown.append(float(weight))
			if shown.size() == size:
				peaks.assign(shown)
				for spark in sparks._particles:
					if spark.age < spark.lifetime:
						var opacity: float = spark.peak_opacity if headless else sparks._streaks.get_instance_color(streak_points.size()).a
						streak_opacities.append(opacity)
						streak_points.append(spark.contact_point)
						if spark.peak_opacity < 1.0:
							splash_lifetimes.append(spark.lifetime)
		process_frame.connect(capture)
		attack(true)
		await ticks(2)
		attack(false)
		if crowded:
			check(group._aim_target == zombies[0], "The crowd fixture locks the main target during windup")
			for i in range(1, size):
				zombies[i].global_position = positions[i]
		await ticks(34)
		process_frame.disconnect(capture)
		var direct := zombies.filter(func(zombie): return zombie.health == 88)
		var splash := zombies.filter(func(zombie): return zombie.health == 96)
		check(direct.size() == 1 and splash.size() == size - 1, "The Sabre sweep keeps every damage amount")
		if crowded:
			check(direct == [zombies[0]], "The strike preserves its locked target through the crowd")
			var primary: CharacterBody3D = zombies[0]
			var centre: Vector3 = primary.combat_center()
			var capsule: Vector2 = primary.contact_capsule_dimensions()
			var axis := Vector3.UP * capsule.y
			var at_primary := 0
			var correct_opacity := true
			for i in streak_points.size():
				var point := streak_points[i]
				var axis_point := Geometry3D.get_closest_point_to_segment(point, centre - axis, centre + axis)
				var primary_spark := absf(point.distance_to(axis_point) - capsule.x) < 0.001
				at_primary += int(primary_spark)
				var expected_opacity := 1.0 if primary_spark else 0.68
				correct_opacity = correct_opacity and absf(streak_opacities[i] - expected_opacity) < 0.005
			check(streak_points.size() == 18 and at_primary == 6,
				"The light preset gives its locked target a full burst before nearer splash contacts")
			check(correct_opacity, "The direct streak keeps its peak while secondary streaks are softer")
			print("CROWD_PRIMARY_SPARKS streaks=", streak_points.size(), " direct=", at_primary)
		check(peaks.size() == size, "All %d zombies show first contact feedback" % size)
		if not splash_lifetimes.is_empty():
			var longest: float = splash_lifetimes.max()
			check(longest <= 0.24001 if crowded else longest > 0.24 and longest <= 0.30001,
				"The %d-target sweep retains the right spark tails" % size)
			print("SPLASH_TAIL_MAX actors=", size, " seconds=", longest)
		else:
			check(false, "The sweep provides secondary sparks for the lifetime check")
		if peaks.size() == size:
			check(absf(peaks.max() - 1.0) < 0.001, "The primary target keeps the full body flash")
			var expected := {3: 0.68, 4: 0.621, 12: 0.222}
			var secondary := peaks.filter(func(peak: float): return peak < 0.99)
			check(secondary.size() == size - 1 and secondary.all(func(peak: float):
				return absf(peak - expected[size]) < 0.008),
				"The %d-target sweep has a legible secondary flash" % size)
			print("CROWD_FLASH_PEAK actors=", size, " direct=", peaks.max(), " splash=", peaks.min())
		lab.free()


func check_splash_flash_at_camera_edge() -> void:
	var lab = preload("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	lab._set_combat_audio(false)
	await ticks(12)
	var camera: Camera3D = lab.camera
	camera.size = 4.5
	var group = lab.get_node("Zombies")
	var in_view: Array[CharacterBody3D] = []
	for i in 14:
		if not group.spawn(lab.player, Basis.IDENTITY, lab.get_node("CombatEffects"), true, i == 1):
			check(false, "The camera-edge flash fixture spawns its targets")
			lab.free()
			return
		var zombie: CharacterBody3D = group.get_child(i)
		zombie.set_physics_process(false)
		var x := 0.8 if i < 2 else camera.size * 2.2
		zombie.global_position = lab.player.global_position + camera.global_basis.x * x
		if i < 2:
			in_view.append(zombie)
		var visual: Dictionary = zombie.take_hit(1, Vector3.RIGHT, Vector2.ZERO, 0.0, 0.0,
			0, 0.0, 1.0 if i == 0 else 0.3, true)
		visual.merge({"zombie": zombie, "serial": 2300, "time": 0.0, "splash": i != 0})
		lab._pending_melee_feedback.append(visual)
	lab._present_melee_feedback(0.0)
	check(is_equal_approx(in_view[0]._flash_peak, 1.0), "The direct hit keeps its full pulse")
	check(is_equal_approx(in_view[1]._flash_peak, 0.68), "Offscreen splash hits leave the visible baby flash legible")
	lab.free()


func check_landing_spark_focus() -> void:
	var lab = preload("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	await ticks(18)
	lab._select_weapon(lab.Weapon.CURVED_GREATSWORD)
	var quality := lab.get_node("HUD/ImpactFxPanel/Rows/ContactSparkQuality") as OptionButton
	quality.select(quality.get_item_index(lab.SparkBudget.LOW))
	quality.item_selected.emit(quality.selected)
	await ticks(18)
	var player: CharacterBody3D = lab.player
	var group = lab.get_node("Zombies")
	var basis: Basis = player.visual.global_basis
	var origin := player.global_position
	var targets: Array[Vector3] = [Vector3(0, 0, 1.75), Vector3(-0.34, 0, 0.30), Vector3(0.38, 0, 0.27),
		Vector3(-0.73, 0, 0.48), Vector3(0.74, 0, 0.50), Vector3(0, 0, 0.55),
		Vector3(1.38, 0, 2.80), Vector3(-1.42, 0, 2.75)]
	var zombies: Array[CharacterBody3D] = []
	for i in targets.size():
		if not group.spawn(player, Basis.IDENTITY, lab.get_node("CombatEffects"), false, i % 2 == 1):
			break
		var zombie := group.get_child(i) as CharacterBody3D
		zombie.set_physics_process(false)
		zombie.collision_layer = 0
		zombie.collision_mask = 0
		zombie.global_position = origin + basis * targets[i]
		zombie.health = 100
		zombie.max_health = 100
		zombies.append(zombie)
	check(zombies.size() == targets.size() and player.drop_for_lab(5.0),
		"The landing fixture starts a Curved Greatsword drop into eight mixed zombies")
	await ticks(3)
	attack(true)
	await ticks(2)
	attack(false)
	var sparks := lab.get_node("ContactSparks") as ContactSparks
	for i in 90:
		await process_frame
		if sparks._streaks.visible_instance_count > 0:
			break
	var centre_target := origin + basis * targets[0]
	var centre_streaks := 0
	for spark in sparks._particles:
		var offset: Vector3 = spark.contact_point - centre_target
		if spark.age < spark.lifetime and Vector2(offset.x, offset.z).length_squared() < 0.25:
			centre_streaks += 1
	check(zombies.map(func(zombie): return zombie.health) == [60, 60, 60, 60, 60, 60, 88, 88],
		"The landing keeps all six full hits and both splash hits")
	check(centre_streaks == 6 and sparks._streaks.visible_instance_count == 18,
		"The light spark budget keeps a burst at the centre of the landing rather than the closest feet")
	lab.free()

func check_landing_spark_support(tilt_degrees: float, curved: bool) -> void:
	var lab = preload("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	await ticks(18)
	if curved:
		lab._select_weapon(lab.Weapon.CURVED_GREATSWORD)
		check(lab._equipped_weapon == lab.Weapon.CURVED_GREATSWORD, "The slope fixture equips Curved Greatsword")
	var player: CharacterBody3D = lab.player
	var visual := player.get_node("Visual") as Node3D
	var stage := lab.get_node("Ground") as StaticBody3D
	var slope := Basis(Vector3.UP.cross(visual.global_basis.z).normalized(), deg_to_rad(tilt_degrees))
	var normal := slope.y
	stage.global_transform = Transform3D(slope, -normal * 0.5)
	await ticks(6)
	var landings: Array[Vector3] = []
	player.heavy_jump_landed.connect(func(point: Vector3, facing: Vector3, _serial: int, _height: float):
		landings.assign([point, facing]), CONNECT_ONE_SHOT)
	check(player.drop_for_lab(5.0), "The slope fixture starts a heavy drop")
	await ticks(3)
	attack(true)
	await ticks(2)
	attack(false)
	var effects = player.effects
	var active: Array = []
	for i in 90:
		await physics_frame
		if landings.is_empty():
			continue
		var anchor: Vector3 = lab._slam_burst_point
		active = effects.particles.filter(func(spark: Dictionary):
			return spark.life > 0.0 and is_equal_approx(anchor.distance_to(spark.origin), 0.12))
		if not active.is_empty():
			break
	if landings.size() != 2:
		check(false, "The heavy attack lands on the sloped floor")
		lab.free()
		return
	var reach: float = lab.get_node("Zombies").air_centre_offset() if curved else lab.SABRE_LANDING_BURST_REACH
	var intended := landings[0] + landings[1].slide(Vector3.UP).normalized() * reach
	var expected := intended - Vector3.UP * (normal.dot(intended) / normal.y) + normal * 0.12
	var error := 0.0
	for spark in active:
		error = maxf(error, expected.distance_to(spark.origin))
	check(active.size() == 8 and error < 0.004, "Eight landing sparks originate over the supported strike point")
	if DisplayServer.get_name() != "headless":
		var batch: MultiMesh = effects.sparks.multimesh
		for frame in 6:
			await RenderingServer.frame_post_draw
			if batch.visible_instance_count > 0:
				break
		var bounds := batch.custom_aabb
		# The shader billboards at full quad size even while alpha fades.
		var half_diagonal := Vector3.ONE * batch.mesh.get_aabb().size.length() * 0.5
		var contains_billboards := batch.visible_instance_count > 0 and bounds.has_volume()
		for slot in batch.visible_instance_count:
			if batch.get_instance_color(slot).a <= 0.0:
				continue
			var centre := batch.get_instance_transform(slot).origin
			contains_billboards = contains_billboards and bounds.encloses(AABB(centre - half_diagonal, half_diagonal * 2.0))
		check(contains_billboards, "The first rendered ground spark batch has room for all live billboards")
	print("LAB_LANDING_SPARK_SLOPE tilt=", tilt_degrees, " curved=", curved,
		" sparks=", active.size(), " error_m=", error, " emitter=", lab._slam_burst_point)
	lab.free()

func check_body_flash_release() -> void:
	var lab = preload("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	var group := lab.get_node("Zombies")
	for baby: bool in [false, true]:
		for lethal: bool in [false, true]:
			check(group.spawn(lab.player, Basis.IDENTITY, lab.get_node("CombatEffects"), false, baby),
				"The direct flash release fixture spawns its target")
			var zombie = group.get_child(group.get_child_count() - 1)
			var mesh: MeshInstance3D = zombie._mesh
			zombie.take_hit(zombie.health if lethal else 1, Vector3.FORWARD)
			check(mesh.get_instance_shader_parameter(&"hit_flash") == 1.0,
				"A direct hit displays the full first flash")
			zombie._process(0.2)
			zombie._process(2.0 / 60.0)
			var middle := float(mesh.get_instance_shader_parameter(&"hit_flash"))
			if lethal:
				check(middle > 0.95, "A lethal flash keeps the bright hold during the launch")
			else:
				check(middle > 0.55 and middle < 0.78, "A surviving zombie starts revealing its skin during the hit")
			zombie._process(3.0 / 60.0)
			check(mesh.get_instance_shader_parameter(&"hit_flash") == 0.0 and not zombie.is_processing(),
				"Direct hit flash still finishes within the existing duration")
			print("BODY_FLASH_RELEASE baby=", baby, " lethal=", lethal, " middle=", middle)
			zombie.free()
	lab.free()

func check_flash_during_render_hitch() -> void:
	var lab = preload("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	await ticks(12)
	var group := lab.get_node("Zombies")
	lab.get_node("HUD/SpawnZombie").pressed.emit()
	var zombie = group.get_child(0)
	var mesh := zombie._mesh as MeshInstance3D
	var original_skin := mesh.material_override
	var mobile := RenderingServer.get_current_rendering_method() == &"mobile"
	var original_hdr := root.use_hdr_2d
	if mobile:
		root.use_hdr_2d = false
	zombie.take_hit(1, Vector3.RIGHT)
	check((mesh.material_override != original_skin and mesh.material_overlay == null) if mobile
		else mesh.material_override == original_skin and mesh.material_overlay != null,
		"Mobile flashes with a single skin surface; other renderers retain the overlay")
	if mobile:
		check(mesh.get_instance_shader_parameter(&"flash_red") == 2.0,
			"Mobile clamps the red of the old overlay before blending into a normalized target")
	zombie._process(0.10)
	zombie._process(1.0 / 60.0)
	check(float(mesh.get_instance_shader_parameter(&"hit_flash")) > 0.9,
		"A render hitch before the first displayed frame does not consume the zombie flash")
	zombie._process(0.10)
	check(mesh.material_override == original_skin and mesh.material_overlay == null and not zombie.is_processing(),
		"A render hitch after the first displayed frame restores the ordinary zombie skin")
	if mobile:
		root.use_hdr_2d = true
		zombie.take_hit(1, Vector3.RIGHT)
		check(mesh.get_instance_shader_parameter(&"flash_red") == 3.2,
			"An HDR target retains the full red of the old flash")
		root.use_hdr_2d = original_hdr
	lab.free()

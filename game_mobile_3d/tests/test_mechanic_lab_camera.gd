extends SceneTree

const ContactSparks := preload("res://scripts/mechanic_lab_contact_sparks.gd")

var failures: Array[String] = []

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		Engine.physics_ticks_per_second = int(args[0])
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)
		printerr("FAIL ", message)

func contact(lab, delta: Vector3, serial: int, clip: String = "NativeFinisher", index: int = 2) -> float:
	var body := lab.player.get_node("BodyCollision") as CollisionShape3D
	lab._on_sabre_contact(body.global_position + delta, Vector3.RIGHT, clip, index, serial, false)
	lab._process(1.0 / 60.0)
	return lab.camera.h_offset / lab.camera.size

func run() -> void:
	var lab = load("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	lab.set_process(false)
	await physics_frame
	if lab.get_node_or_null("CombatAudio") == null:
		check(false, "Private MD2 player is available in MechanicLab")
		lab.free()
		quit(1)
		return
	check(is_zero_approx(contact(lab, Vector3(2.4, 1.9, 0), 100)), "Raised contact outside the three-dimensional outer radius does not shake")
	check(lab._impact_light.visible, "An out-of-range shake does not suppress local contact light")
	lab.reset_player()
	var half := contact(lab, Vector3(1.8, 1.35, 0), 101)
	check(is_equal_approx(half, 0.004), "Offset along two axes measures a 2.25 m distance with half strength")
	lab.reset_player()
	check(is_equal_approx(contact(lab, Vector3(0.9, 1.2, 0), 102), 0.008), "Three-dimensional inner radius applies the full kick")
	lab.reset_player()
	lab.camera.size = 6.0
	check(is_equal_approx(contact(lab, Vector3(1.8, -1.35, 0), 103, "Attack3"), half), "Sword finisher is symmetric about the pawn and independent of zoom")
	var age: float = lab._shake_age
	contact(lab, Vector3(1.0, 0.0, 0.0), 103, "Attack3")
	check(lab._shake_age > age, "A second target in the same swing does not restart the camera pulse")
	lab.reset_player()
	check(is_zero_approx(contact(lab, Vector3(1, 0, 0), 104, "Attack2", 1)), "Sword ordinary strike has zero shake")
	check_shake_slider(lab)
	check_contact_render_hitch(lab)
	check_contact_light_handoff(lab)
	check_camera_shake_handoff(lab)
	check_aerial_shake_low_cadence(lab)
	await check_sword_finisher_pulse(lab)
	await check_contact_shadow_lifetime(lab)
	await check_round_contact_shadow(lab)
	await check_arena_contact_cover(lab)
	await check_arena_landing_spark_cover(lab)
	await check_blade_spark_cover(lab)
	check_aerial_spark_view_priority(lab)
	check_ground_spark_view_priority(lab)
	check_shockwave_render_hitch(lab)
	check_ground_spark_render_hitch(lab)
	await check_melee_combo_shakes(lab)
	await check_sabre_dive(lab)
	await check_aerial_impact_support(lab)
	await check_removed_landing_support(lab)
	if DisplayServer.get_name() != "headless":
		await check_sabre_dive_presentation(lab)
	await check_aerial_contact_pose(lab)
	await check_combat_framing_on_raised_floor(lab)
	await check_jump_framing(lab)
	await check_crowded_contact_shadow(lab)
	lab.free()
	print("PAWN_SHAKE_RANGE failures=", failures)
	quit(0 if failures.is_empty() else 1)

func check_aerial_spark_view_priority(lab) -> void:
	lab.reset_player()
	var sparks: ContactSparks = lab._contact_sparks
	var camera: Camera3D = lab.camera
	var view := camera.get_viewport().get_visible_rect()
	var middle := view.get_center()
	check(sparks != null, "The camera fixture has contact sparks")
	if sparks == null:
		return
	for aerial in [true, false]:
		camera.size = lab.MIN_CAMERA_SIZE
		var direct := camera.project_position(middle, 22.0)
		var inside := camera.project_position(middle + Vector2(40, 0), 22.0)
		var edge := camera.project_position(Vector2(view.end.x + 1.0, middle.y), 22.0)
		var outside := camera.project_position(Vector2(view.end.x + view.size.x * 0.15, middle.y), 22.0)
		var clip := "AirAttack" if aerial else "Attack1"
		sparks.clear()
		for index in sparks._contact_budget:
			lab._show_contact_fx(outside, Vector3.FORWARD, clip, 910, 0.5,
				Vector2.ZERO, PackedVector3Array(), Vector3.ZERO, false, float(index))
		lab._show_contact_fx(edge, Vector3.FORWARD, clip, 910, 0.5,
			Vector2.ZERO, PackedVector3Array(), Vector3.ZERO, true, 90.0, false, edge)
		lab._show_contact_fx(inside, Vector3.FORWARD, clip, 910, 0.5,
			Vector2.ZERO, PackedVector3Array(), Vector3.ZERO, true, 100.0, false, inside)
		lab._show_contact_fx(direct, Vector3.FORWARD, clip, 910, 0.5,
			Vector2.ZERO, PackedVector3Array(), Vector3.ZERO, false, 110.0)
		var contacts := sparks._pending.map(func(item: Dictionary): return item.point)
		if aerial:
			check(contacts.slice(0, 3) == [direct, inside, edge],
				"A tight dive gives available sparks to on-screen direct and splash hits, then the edge")
		else:
			check(contacts.all(func(point: Vector3): return point == outside),
				"Ground strikes retain their distance and direct-hit priorities")
		check(contacts.size() == sparks._contact_budget, "The framing check retains the spark budget")
	sparks.clear()
	lab.reset_player()

func check_ground_spark_view_priority(lab) -> void:
	var sparks: ContactSparks = lab._contact_sparks
	if sparks == null:
		return
	var camera: Camera3D = lab.camera
	var original_size := camera.size
	var view := camera.get_viewport().get_visible_rect()
	var axis := camera.global_basis.x
	for close in [true, false]:
		camera.size = lab.MIN_CAMERA_SIZE if close else lab.MAX_CAMERA_SIZE
		var inside := camera.project_position(view.get_center(), 22.0)
		var outside := camera.project_position(Vector2(view.end.x, view.get_center().y), 22.0) + axis
		for punch in [false, true]:
			sparks.clear()
			for i in sparks._contact_budget + 1:
				var centre := inside if i == sparks._contact_budget else outside
				var points := PackedVector3Array([centre + axis * 0.4])
				if not punch:
					points.append(centre + axis * 0.5)
				lab._show_contact_fx(centre, Vector3.FORWARD, "Attack1", 915, 0.5,
					Vector2(0.2, 0.35), points, axis if punch else Vector3.ZERO, false, float(i))
			check(sparks._pending.size() == sparks._contact_budget, "Keep ground spark budget")
			var first: Vector3 = sparks._pending.front().point
			check((first.distance_to(inside) < 0.3) == close,
				"Close melee should prioritize visible surfaces, wide view retains distance order (punch=%s, close=%s)" % [punch, close])
		if close:
			sparks.clear()
			var rim := outside - axis * 0.90
			check(not camera.is_position_in_frustum(rim), "Fixture centre is beyond the right edge")
			lab._show_contact_fx(rim, Vector3.FORWARD, "Attack1", 916, 0.5,
				Vector2(0.2, 0.35), PackedVector3Array([rim - axis * 0.4]), -axis)
			check(sparks._pending.front().view_rank == ContactSparks.ContactView.IN_FRAME,
				"A visible near-side impact must outrank the offscreen centre of its target")
	sparks.clear()
	camera.size = original_size
	lab.reset_player()

func check_combat_framing_on_raised_floor(lab) -> void:
	lab.reset_player()
	for i in 4:
		await physics_frame
	check(lab._select_arena_layout(2), "The raised camera fixture installs the arena caps")
	var actor: CharacterBody3D = lab.player
	var camera: Camera3D = lab.camera
	actor._reset_map_actor_at(Vector3(0.8, 2.53, -4.875), -PI * 0.5)
	var zoom := InputEventMouseButton.new()
	zoom.button_index = MOUSE_BUTTON_WHEEL_UP
	zoom.pressed = true
	zoom.position = root.get_visible_rect().get_center()
	for i in 20:
		root.push_input(zoom, true)
	check(is_equal_approx(camera.size, lab.MIN_CAMERA_SIZE), "Scrolling reaches the closest combat framing")
	for i in Engine.physics_ticks_per_second:
		await physics_frame
		lab._process(1.0 / Engine.physics_ticks_per_second)
	check(actor.is_on_floor(), "The player stands on the raised arena for the zoom check")
	var viewport := root.get_visible_rect()
	var head := camera.unproject_position(actor.global_position + Vector3.UP * 1.8)
	var feet := camera.unproject_position(actor.global_position)
	var strike_feedback := camera.unproject_position(actor.global_position + Vector3(-1.28, 2.15, 0.0))
	check(viewport.has_point(head) and viewport.has_point(feet) and viewport.has_point(strike_feedback),
		"Closest zoom keeps a raised fight and its feedback in frame")
	var support: float = lab._camera_support_height
	check(actor.drop_for_lab(5.0), "The camera fixture starts the Lab's free fall")
	for i in ceili(Engine.physics_ticks_per_second * 0.25):
		await physics_frame
		lab._process(1.0 / Engine.physics_ticks_per_second)
	check(not actor.is_on_floor() and is_equal_approx(lab._camera_support_height, support),
		"The raised floor remains the camera anchor during free fall")
	var falling_head := camera.unproject_position(lab.presentation.player_position() + Vector3.UP * 2.0)
	check(falling_head.y >= viewport.size.y * 0.17, "Free fall above a platform clears the HUD")
	lab.reset_player()
	lab._select_arena_layout(0)
	camera.size = 14.5
	await physics_frame
	lab._process(1.0 / Engine.physics_ticks_per_second)
	check(is_equal_approx(camera.position.y, lab.CAMERA_OFFSET.y),
		"Reset restores the ordinary framing on level ground at default zoom")

func check_jump_framing(lab) -> void:
	var actor = lab.player
	var camera: Camera3D = lab.camera
	var hz := Engine.physics_ticks_per_second
	var viewport_height := root.get_visible_rect().size.y
	actor.scripted_input = true
	for trial in [[4.5, 0], [6.5, 0], [9.0, 0], [14.5, 0], [4.5, 5], [4.5, 7], [14.5, 7]]:
		camera.size = trial[0]
		actor._reset_map_actor_at(Vector3(0, 0.01, 0))
		for i in ceili(hz * 0.32):
			await physics_frame
			lab._process(1.0 / hz)
		var rest := camera.position.y
		if trial[1] == 0:
			actor.requested_jump = true
		else:
			check(actor.drop_for_lab(float(trial[1])), "Start test drop from level ground")
		var top := 1.0
		var bottom := 0.0
		var peak := 0.0
		var travel := 0.0
		for i in hz:
			await physics_frame
			actor.requested_jump = false
			lab._process(1.0 / hz)
			var pos: Vector3 = lab.presentation.player_position()
			peak = maxf(peak, pos.y)
			top = minf(top, camera.unproject_position(pos + Vector3.UP * 2.0).y / viewport_height)
			bottom = maxf(bottom, camera.unproject_position(pos).y / viewport_height)
			travel = maxf(travel, absf(camera.position.y - rest))
		var label := " zoom=%s drop=%s" % trial
		check(peak > 2.3 and actor.has_ground_support(), "Full flight and landing" + label)
		check(top >= 0.17 and bottom <= 0.91, "Head below HUD and feet in frame" + label)
		check(camera.size == trial[0] and is_equal_approx(camera.position.y, rest),
			"Return to ground framing without changing zoom" + label)
		if trial == [14.5, 0]:
			check(is_zero_approx(travel), "Normal zoom holds the floor throughout a standard jump")
	var arena = lab.get_node("ArenaFixtures")
	check(lab._select_arena_layout(arena.JUMP_LAYOUT), "Install the two-block wall for a walk-off")
	camera.size = lab.MIN_CAMERA_SIZE
	actor._reset_map_actor_at(Vector3(0, 2.02, 3.5))
	for i in ceili(hz * 0.5):
		await physics_frame
		lab._process(1.0 / hz)
	check(actor.has_ground_support() and actor.position.y > 1.99, "Stand on the wall before leaving")
	actor.requested_direction = Vector2.DOWN
	actor.requested_run = true
	var lowest := 0.0
	for i in hz:
		await physics_frame
		lab._process(1.0 / hz)
		var feet := camera.unproject_position(lab.presentation.player_position())
		lowest = maxf(lowest, feet.y / viewport_height)
	actor.requested_direction = Vector2.ZERO
	actor.requested_run = false
	check(lowest <= 0.91 and actor.has_ground_support() and absf(actor.position.y) < 0.01,
		"Boots remain visible while dropping off the far side of the wall")
	camera.size = 14.5
	lab._select_arena_layout(0)
	actor.scripted_input = false
	lab.reset_player()

func check_contact_light_handoff(lab) -> void:
	lab.reset_player()
	var presenter = lab.player.render_presenter
	var light: OmniLight3D = lab._impact_light
	var first := Vector3(-1.5, 0.7, 1.0)
	var second := Vector3(1.5, 0.7, 1.0)
	var start: float = presenter.display_clock
	lab._start_contact_light(first, 190, 1.8, start)
	lab._process(0.0)
	lab._start_contact_light(second, 191, 2.3, start + 0.10)
	presenter.display_clock = start + 0.06
	lab._process(0.06)
	check(light.visible and light.global_position == first and light.light_energy < 1.8,
		"The active light fades at the previous hit while the newer hit waits")
	presenter.display_clock = start + 0.12
	lab._process(0.06)
	check(light.visible and light.global_position == second and is_equal_approx(light.light_energy, 2.3),
		"The newer hit uses the existing lamp at full strength on its first drawn frame")
	lab.reset_player()
	start = presenter.display_clock
	lab._start_contact_light(first, 192, 1.8, start + 0.04)
	lab._start_contact_light(second, 193, 2.3, start + 0.08)
	presenter.display_clock = start + 0.06
	lab._process(0.06)
	check(light.visible and light.global_position == first, "A ready hit can draw while a later cue remains queued")
	lab.reset_player()
	presenter.display_clock += 0.10
	lab._process(0.10)
	check(not light.visible, "Reset clears the pending light")
	start = presenter.display_clock
	lab._start_contact_light(first, 194, 1.8, start + 0.12)
	lab._start_contact_light(second, 195, 2.3)
	lab._process(0.0)
	check(light.visible and light.global_position == second, "An immediate hit can draw before a delayed hit")
	presenter.display_clock = start + 0.13
	lab._process(0.13)
	check(light.visible and light.global_position == first, "An immediate hit does not discard the delayed hit")
	lab.reset_player()


func check_camera_shake_handoff(lab) -> void:
	var presenter = lab.player.render_presenter
	var camera: Camera3D = lab.camera
	var start: float = presenter.display_clock
	var step := 1.0 / 15.0
	lab.reset_player()
	lab._start_camera_shake(0.008, start)
	lab._process(0.0)
	lab._start_camera_shake(0.006, start + 0.10)
	presenter.display_clock = start + step
	lab._process(step)
	check(absf(camera.h_offset / camera.size + 0.003556) < 0.00001,
		"The old camera pulse keeps its reversal while a future impact waits")
	presenter.display_clock = start + 2.0 * step
	lab._process(step)
	check(is_equal_approx(camera.h_offset / camera.size, 0.006),
		"The next visible impact starts at full strength")

	lab.reset_player()
	start = presenter.display_clock
	lab._start_camera_shake(0.008, start + 0.04, true)
	lab._start_camera_shake(0.006, start + 0.08)
	presenter.display_clock = start + 0.06
	lab._process(0.06)
	check(is_equal_approx(camera.h_offset / camera.size, 0.008) and lab._shake_small_mild,
		"The first eligible pulse survives a newer queued impact")
	presenter.display_clock = start + 0.10
	lab._process(0.04)
	check(is_equal_approx(camera.h_offset / camera.size, 0.006) and not lab._shake_small_mild,
		"The future impact replaces the displayed pulse at its own pose")

	lab.reset_player()
	start = presenter.display_clock
	lab._start_camera_shake(0.008, start + 0.11, true)
	lab._start_camera_shake(0.006)
	lab._process(0.0)
	check(is_equal_approx(camera.h_offset / camera.size, 0.006), "An immediate pulse is ready this frame")
	presenter.display_clock = start + 0.12
	lab._process(0.12)
	check(is_equal_approx(camera.h_offset / camera.size, 0.008) and lab._shake_small_mild,
		"An immediate hit keeps the sampled pulse queued for its later frame")

	lab.reset_player()
	start = presenter.display_clock
	lab._start_camera_shake(0.008, start + 0.011, true)
	lab._start_camera_shake(0.006, start + 0.028)
	presenter.display_clock = start + 0.20
	lab._process(0.20)
	check(is_equal_approx(camera.h_offset / camera.size, 0.006) and not lab._shake_small_mild,
		"Two newly eligible hits share the latest pulse after a slow frame")
	lab._start_camera_shake(0.009, presenter.display_clock + 0.02)
	lab.reset_player()
	presenter.display_clock += 0.06
	lab._process(0.06)
	check(is_zero_approx(camera.h_offset), "Reset discards a future camera pulse")

func check_aerial_shake_low_cadence(lab) -> void:
	lab.reset_player()
	var presenter = lab.player.render_presenter
	var step := 1.0 / 15.0
	var start: float = presenter.display_clock
	var cue := start + step
	lab._start_camera_shake(0.008, cue)
	lab._process(step)
	check(is_zero_approx(lab.camera.h_offset), "A late display still waits for the aerial shake cue")
	presenter.display_clock = cue
	lab._process(step)
	check(is_equal_approx(lab.camera.h_offset / lab.camera.size, 0.008), "The aerial shake starts at full strength at 15 FPS")
	presenter.display_clock = cue + step
	lab._process(step)
	check(lab.camera.h_offset < 0.0, "The aerial shake reverses on its second frame at 15 FPS")
	presenter.display_clock = cue + 2.0 * step
	lab._process(step)
	check(lab.camera.h_offset > 0.0, "The aerial shake returns with a weaker pulse at 15 FPS")
	presenter.display_clock = cue + 3.0 * step
	lab._process(step)
	check(is_zero_approx(lab.camera.h_offset), "The display cadence does not stretch the aerial shake envelope")
	lab.reset_player()

func check_sword_finisher_pulse(lab) -> void:
	lab.reset_player()
	for i in 8:
		await physics_frame
	lab._select_weapon(lab.Weapon.SWORD)
	check(lab._equipped_weapon == lab.Weapon.SWORD, "The camera fixture equips Sword")
	var kick := contact(lab, Vector3.RIGHT, 109, "Attack3")
	check(is_equal_approx(kick, 0.008), "Sword keeps its full first-frame kick")
	lab._process(1.0 / 15.0)
	var reversal: float = lab.camera.h_offset / lab.camera.size
	check(absf(reversal + 0.005962) < 0.0001, "Sword shows its first reversal at low display cadence")
	lab._process(1.0 / 15.0)
	check(lab.camera.h_offset > 0.0, "Sword reverses back during the same pulse")
	lab._process(0.13)
	check(lab.camera.h_offset > 0.0, "Sword holds the last small wave until the measured fade")
	lab._process(0.02)
	check(is_zero_approx(lab.camera.h_offset), "Sword settles by the end of the measured pulse")
	lab.reset_player()
	for i in 8:
		await physics_frame
	lab._select_weapon(lab.Weapon.SABRE)
	check(lab._equipped_weapon == lab.Weapon.SABRE, "The fixture restores Sabre")

func check_shake_slider(lab) -> void:
	lab.get_node("HUD/Settings").button_pressed = true
	lab.get_node("HUD/Tab1").pressed.emit()
	var slider := lab.get_node_or_null("HUD/CameraShake/Slider") as HSlider
	check(slider != null and slider.is_visible_in_tree(), "Camera shake has a visible live control")
	if slider == null:
		return
	check(slider.value == 100.0, "Camera shake starts at the reference strength")
	lab.reset_player()
	slider.value = 50.0
	check(is_equal_approx(contact(lab, Vector3.RIGHT, 106, "NativeCurvedAttack3"), 0.004),
		"The 50 percent setting halves the first displayed kick")
	slider.value = 0.0
	check(is_zero_approx(lab.camera.h_offset), "Turning shake off immediately clears an active kick")
	lab.reset_player()
	check(is_zero_approx(contact(lab, Vector3.RIGHT, 107, "NativeCurvedAttack3"))
		and lab._impact_light.visible and is_equal_approx(lab._impact_light.light_energy, 2.3),
		"The zero setting keeps the camera steady and still shows the contact light")
	slider.value = 100.0
	lab.reset_player()
	check(is_equal_approx(contact(lab, Vector3.RIGHT, 108, "NativeCurvedAttack3"), 0.008),
		"Returning to full strength restores the reference kick")
	lab.reset_player()

func check_contact_render_hitch(lab) -> void:
	var offsets: Array[float] = []
	var energies: Array[float] = []
	var body := lab.player.get_node("BodyCollision") as CollisionShape3D
	for first_delta in [1.0 / 60.0, 0.22]:
		lab.reset_player()
		lab._on_sabre_contact(body.global_position + Vector3.RIGHT, Vector3.RIGHT, "Attack3", 2, 105, false)
		lab._process(first_delta)
		check(is_equal_approx(lab._impact_light.light_energy, 2.3)
			and is_equal_approx(lab.camera.h_offset / lab.camera.size, 0.008),
			"The first frame shows the full contact light and shake")
		lab._process(1.0 / 30.0)
		offsets.append(lab.camera.h_offset / lab.camera.size)
		energies.append(lab._impact_light.light_energy)
		lab._process(0.28)
		check(not lab._impact_light.visible and is_zero_approx(lab.camera.h_offset),
			"A later hitch clears both contact effects")
	check(is_equal_approx(offsets[0], offsets[1]) and offsets[1] < 0.0
		and is_equal_approx(energies[0], energies[1]) and energies[1] > 0.0 and energies[1] < 2.3,
		"Light decay and camera reversal follow elapsed time after the first displayed frame")
	var presenter = lab.player.render_presenter
	var original_clock: float = presenter.display_clock
	for age in [0.0, 1.0 / 30.0, 0.22]:
		lab.reset_player()
		var contact_time: float = presenter.display_clock + 0.05
		lab._start_contact_light(body.global_position + Vector3.RIGHT, 106, 2.3, contact_time)
		lab._process(0.0)
		check(not lab._impact_light.visible, "The sampled light waits for the contact pose")
		presenter.display_clock = contact_time + age
		lab._process(age)
		var initial_energy: float = lab._impact_light.light_energy
		check(lab._impact_light.visible and is_equal_approx(initial_energy, 2.3),
			"The sampled light starts at full energy on the first frame after a %.3f s delay" % age)
		presenter.display_clock += 1.0 / 30.0
		lab._process(1.0 / 30.0)
		check(lab._impact_light.visible and is_equal_approx(lab._impact_light.light_energy, energies[0]),
			"The sampled flash decays from its visible onset")
		presenter.display_clock += 0.22
		lab._process(0.22)
		check(not lab._impact_light.visible, "An already displayed flash expires after a slow frame")
		print("SAMPLED_LIGHT_HITCH delay=", age, " first_energy=", initial_energy)
	lab.reset_player()
	presenter.display_clock = original_clock

func check_contact_shadow_lifetime(lab) -> void:
	lab.reset_player()
	var point: Vector3 = lab.player.global_position + Vector3.UP
	var wall := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.012, 2.4, 3.0)
	collision.shape = box
	collision.position = Vector3(0.07, 0, -0.11)
	wall.add_child(collision)
	lab.add_child(wall)
	wall.global_position = point + Vector3.RIGHT * 0.55
	wall.rotate_y(0.45)
	await physics_frame
	await physics_frame
	var light: OmniLight3D = lab._impact_light
	lab._start_contact_light(point, 901, 1.8)
	check(light.visible and light.shadow_enabled and lab._contact_shadow_casters.size() == 1,
		"A nearby wall adds only its box to the impact light's own shadow pass")
	if not lab._contact_shadow_casters.is_empty():
		var caster: MeshInstance3D = lab._contact_shadow_casters[0]
		var expected := collision.global_transform.scaled_local(box.size)
		check(caster.global_transform.is_equal_approx(expected) and caster.visible
			and light.shadow_caster_mask == caster.layers
			and caster.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY,
			"The occluder follows the offset and rotation of the actual wall shape")
		lab._process(0.0)
		lab._process(0.18)
		check(not light.visible and not light.shadow_enabled and not caster.visible,
			"The light and its shadow caster retire together")
		lab._start_contact_light(point + Vector3.LEFT * 6.0, 902, 1.8)
		check(light.visible and not light.shadow_enabled and not caster.visible,
			"An open-floor strike uses the unshadowed light")
		lab._start_contact_light(point, 903, 1.8)
		check(light.shadow_enabled and lab._contact_shadow_casters == [caster] and caster.visible,
			"A later wall strike reuses the same shadow caster")
		lab.reset_player()
		check(not light.shadow_enabled and not caster.visible, "Reset clears the pending contact shadow")
	lab.reset_player()
	wall.free()

func check_round_contact_shadow(lab) -> void:
	lab.reset_player()
	var point: Vector3 = lab.player.global_position + Vector3.UP
	var post := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = 0.23
	cylinder.height = 2.50
	collider.shape = cylinder
	collider.position = Vector3(0.10, 0.16, -0.08)
	collider.rotation.z = 0.23
	post.add_child(collider)
	lab.add_child(post)
	post.global_position = point + Vector3.RIGHT * 0.70
	post.rotation.y = 0.45
	await physics_frame
	await physics_frame
	var light: OmniLight3D = lab._impact_light
	lab._start_contact_light(point, 911, 2.30)
	var column: MeshInstance3D
	for caster: MeshInstance3D in lab._contact_shadow_casters:
		if caster.visible and caster.mesh is CylinderMesh:
			column = caster
			break
	check(light.visible and light.shadow_enabled and column != null,
		"A round obstacle casts a cylindrical shadow for the impact light")
	if column != null:
		var expected := collider.global_transform.scaled_local(Vector3(0.46, 2.50, 0.46))
		check(column.global_transform.is_equal_approx(expected)
			and column.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY,
			"The shadow proxy matches the tilted and offset cylinder collision")
		var mesh := column.mesh
		lab._present_contact_light(0.0)
		lab._present_contact_light(0.18)
		check(not light.visible and not column.visible, "The cylinder retires with the light")
		lab._start_contact_light(point, 912, 1.80)
		check(lab._contact_shadow_casters.has(column) and column.visible and column.mesh == mesh,
			"A later hit reuses the cylinder node and mesh")
	lab.reset_player()
	post.free()


func check_crowded_contact_shadow(lab) -> void:
	lab.reset_player()
	var point: Vector3 = lab.player.global_position + Vector3.UP * 0.65
	var scenery := Node3D.new()
	lab.add_child(scenery)
	scenery.global_position = point
	var candidates: Array[Dictionary] = []
	var wall_end := Vector3(0.72, 0.02, -1.22)
	var wall_size := Vector3(0.08, 1.34, 1.52)
	for i in 17:
		var blocker := StaticBody3D.new()
		var collision := CollisionShape3D.new()
		var box := BoxShape3D.new()
		var offset := wall_end if i == 0 else Vector3(-1.2 - 0.18 * (i % 4), -0.34, (i / 4.0 - 2.0) * 0.5)
		box.size = wall_size if i == 0 else Vector3(0.10, 0.16, 0.17)
		collision.shape = box
		blocker.position = offset
		blocker.add_child(collision)
		scenery.add_child(blocker)
		var nearest := offset.abs() - box.size * 0.5
		var distance := nearest.max(Vector3.ZERO).length_squared()
		candidates.append({"index": i, "distance": distance, "transform": collision.global_transform.scaled_local(box.size)})
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.distance < b.distance)
	await physics_frame
	await physics_frame
	lab._start_contact_light(point, 921, 2.3)
	var active: Array[MeshInstance3D] = lab._contact_shadow_casters.filter(
		func(caster: MeshInstance3D) -> bool: return caster.visible)
	check(active.size() == 8, "Crowded contact shadows fit the existing eight-caster budget")
	for candidate in candidates.slice(0, 8):
		check(active.any(func(caster: MeshInstance3D) -> bool:
			return caster.global_transform.is_equal_approx(candidate.transform)),
			"Crowded contact shadows retain close blocker %d, including the wall's near edge" % candidate.index)
	lab.reset_player()
	scenery.free()

func check_arena_contact_cover(lab) -> void:
	lab.reset_player()
	lab.player._reset_map_actor_at(Vector3(-2.9, 0.02, -2.65), PI)
	var arena := lab.get_node("HUD/ArenaLayout") as OptionButton
	arena.item_selected.emit(2)
	await physics_frame
	var presenter = lab.player.render_presenter
	var light: OmniLight3D = lab._impact_light
	var sparks = lab._contact_sparks
	var point := Vector3(-2.48, 1.16, -3.94)
	var cue_time: float = presenter.display_clock + 0.05
	lab._show_contact_fx(point, Vector3.FORWARD, "Attack1", 904, cue_time)
	check(lab._light_pending and not light.visible and sparks._pending.size() == 1
		and sparks._wall_box_count == 2 and light.shadow_enabled,
		"The queued strike samples both walls while waiting for its pose")

	arena.item_selected.emit(1)
	var casters: Array[MeshInstance3D] = lab._contact_shadow_casters.duplicate()
	check(not light.visible and lab._light_pending and sparks._pending.size() == 1
		and casters.filter(func(caster: MeshInstance3D): return caster.visible).size() == 1
		and sparks._wall_box_count == 1,
		"The pending strike keeps its presentation time and only the remaining wall")

	presenter.display_clock = cue_time
	lab._present_contact_light(0.0)
	sparks._process(0.0)
	var count: int = sparks._streaks.visible_instance_count
	check(count > 0 and light.visible and light.global_position == point,
		"The strike still draws once on its sampled pose")
	var energy := light.light_energy
	arena.item_selected.emit(0)
	check(light.visible and not light.shadow_enabled and light.light_energy == energy
		and sparks._wall_box_count == 0 and sparks._streaks.visible_instance_count == count,
		"Removing the last wall refreshes cover without restarting or clearing the hit")
	arena.item_selected.emit(2)
	check(light.visible and light.shadow_enabled and light.light_energy == energy
		and lab._contact_shadow_casters == casters and sparks._wall_box_count == 2
		and sparks._streaks.visible_instance_count == count,
		"Adding the two walls refreshes the active effect and reuses the shadow pool")

	arena.item_selected.emit(0)
	lab.reset_player()


func check_arena_landing_spark_cover(lab) -> void:
	lab.reset_player()
	check(lab._select_arena_layout(0), "The landing spark fixture starts without a wall")
	await physics_frame
	var effects = lab.player.effects
	var material: ShaderMaterial = lab._ground_spark_material
	var batch: MultiMesh = effects.sparks.multimesh
	var step := 1.0 / Engine.physics_ticks_per_second
	effects.sample(step, false, Vector3.ZERO, Vector3.ZERO, -1)
	var cue_time: float = effects.clock
	lab._show_landing_burst(Vector3(0.0, 0.0, -4.455), 906, cue_time)
	var bursts: int = effects.bursts
	check(batch.visible_instance_count == 0 and material.get_shader_parameter(&"cover_count") == 0,
		"Queued floor sparks start with a clear arena")
	check(lab._select_arena_layout(1) and material.get_shader_parameter(&"cover_count") == 1
		and batch.visible_instance_count == 0,
		"A wall added before presentation masks the queued floor sparks")
	effects.present(cue_time)
	var shown := batch.visible_instance_count
	var pose := batch.get_instance_transform(0)
	var tint := batch.get_instance_color(0)
	check(shown == 8, "The same pending burst presents its eight initial sparks")
	check(lab._select_arena_layout(0) and material.get_shader_parameter(&"cover_count") == 0,
		"Removing the wall immediately removes the live floor spark mask")
	check(lab._select_arena_layout(1) and material.get_shader_parameter(&"cover_count") == 1,
		"Reinstalling the wall immediately masks the already visible floor sparks")
	check(effects.bursts == bursts and batch.visible_instance_count == shown
		and batch.get_instance_transform(0) == pose and batch.get_instance_color(0) == tint,
		"Layout updates preserve particle slots, positions, and ages")
	lab.reset_player()
	check(batch.visible_instance_count == 0 and material.get_shader_parameter(&"cover_count") == 0,
		"Reset clears the floor spark batch and its previous cover")
	effects.sample(step, false, Vector3.ZERO, Vector3.ZERO, -1)
	lab._show_landing_burst(Vector3(0.0, 0.0, -4.455), 907, effects.clock)
	effects.present(effects.clock)
	check(material.get_shader_parameter(&"cover_count") == 1 and batch.visible_instance_count == 8,
		"A floor burst samples the existing wall at launch")
	check(lab._select_arena_layout(0) and material.get_shader_parameter(&"cover_count") == 0
		and batch.visible_instance_count == 8,
		"Removing a wall sampled at launch keeps the burst and clears its cover")
	lab.reset_player()


func check_blade_spark_cover(lab) -> void:
	lab.reset_player()
	lab._select_arena_layout(0)
	lab._set_combat_audio(false)
	var actor = lab.player
	actor._reset_map_actor_at(Vector3.ZERO, 0.0)
	for i in 10:
		await physics_frame
	lab._select_weapon(lab.Weapon.SABRE)
	var blade_wall := add_spark_cover_wall(lab, Vector3(-0.8, 0.95, 2.46), Vector3(0.93, 0.90, 0.008))
	var landing := Vector3(1.45, 0.0, 1.70)
	var floor_wall := add_spark_cover_wall(lab, landing + Vector3(-0.08, 0.5, 0.0), Vector3(0.008, 1.0, 0.90))
	for i in 6:
		await physics_frame
	var effects = actor.effects
	var previous_bursts: int = effects.bursts
	var press := InputEventKey.new()
	press.physical_keycode = KEY_E
	press.pressed = true
	root.push_input(press, true)
	for i in 2:
		await physics_frame
	var release := InputEventKey.new()
	release.physical_keycode = KEY_E
	root.push_input(release, true)
	for i in 40:
		await physics_frame
		if effects.bursts > previous_bursts:
			break
	var material: ShaderMaterial = lab._ground_spark_material
	check(effects.bursts == previous_bursts + 1 and material.get_shader_parameter(&"blade_cover_count") == 1,
		"A real Sabre swing samples cover beside its blade sparks before the batch draws")
	lab._show_landing_burst(landing, 908, effects.clock)
	effects.present(effects.clock)
	var batch: MultiMesh = effects.sparks.multimesh
	print("ARC_SPARK_COVER drawers=", batch.visible_instance_count,
		" blade=", material.get_shader_parameter(&"blade_cover_count"), " landing=", material.get_shader_parameter(&"cover_count"))
	var slots_match: bool = not effects.particles[0].get("landing", true) and effects.particles[8].get("landing", false)
	if DisplayServer.get_name() != "headless":
		slots_match = slots_match and is_equal_approx(batch.get_instance_custom_data(0).a, 1.0)
		slots_match = slots_match and is_zero_approx(batch.get_instance_custom_data(8).a)
	check(batch.visible_instance_count == 16 and slots_match
		and material.get_shader_parameter(&"cover_count") == 1 and material.get_shader_parameter(&"blade_cover_count") == 1,
		"Blade and landing sparks keep independent cover in the same particle batch")
	blade_wall.free()
	await physics_frame
	lab._select_arena_layout(1)
	check(material.get_shader_parameter(&"blade_cover_count") == 0
		and material.get_shader_parameter(&"cover_count") == 1,
		"Refreshing the layout can remove blade cover while keeping the floor wall")
	floor_wall.free()
	lab._select_arena_layout(0)
	lab.reset_player()
	check(batch.visible_instance_count == 0 and material.get_shader_parameter(&"blade_cover_count") == 0
		and material.get_shader_parameter(&"cover_count") == 0,
		"Reset clears both cover samples")

func add_spark_cover_wall(lab: Node3D, point: Vector3, size: Vector3) -> StaticBody3D:
	var wall := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	collision.shape = box
	wall.add_child(collision)
	wall.position = point
	lab.add_child(wall)
	return wall

func check_ground_spark_render_hitch(lab) -> void:
	lab.reset_player()
	var effects = lab.player.effects
	var batch: MultiMesh = effects.sparks.multimesh
	check(batch.instance_count == effects.PARTICLE_CAPACITY and batch.visible_instance_count == 0,
		"The blade spark pool retains capacity without submitting its empty slots")
	var presenter = lab.player.render_presenter
	var step := 1.0 / Engine.physics_ticks_per_second
	effects.sample(step, false, Vector3.ZERO, Vector3.ZERO, -1)
	var cue_time: float = effects.clock
	var contact := Vector3(0.0, 0.0, 1.5)
	lab._show_landing_burst(contact, 1, cue_time)
	lab._show_tool_slam_ring(contact, "grass", cue_time)
	var emitted: int = effects.bursts
	var before_cue := cue_time - step / 2.0
	presenter.display_clock = before_cue
	effects.present(before_cue)
	lab._process(0.0)
	check(not lab._tool_slam_ring.visible and not lab._impact_light.visible and batch.visible_instance_count == 0
		and range(8).all(func(i): return effects.particle_at(i, before_cue).life == 0.0),
		"The wave, sparks and light wait for the landing cue")
	for i in ceili(0.43 / step):
		effects.sample(step, false, Vector3.ZERO, Vector3.ZERO, -1)
	var first_frame: float = effects.clock
	presenter.display_clock = first_frame
	effects.present(first_frame)
	lab._process(first_frame - before_cue)
	check(batch.visible_instance_count == 8 and range(8).all(func(i):
		return effects.particle_at(i, first_frame).life >= effects.particles[i].duration - step - 0.000001),
		"The first late draw shows all eight floor sparks near their launch age")
	check(lab._tool_slam_ring.visible and lab._impact_light.visible
		and range(8).all(func(i): return is_equal_approx(effects.particles[i].born, lab._tool_slam_time)),
		"The first late draw starts the wave and sparks at the same age with the light")
	check(effects.bursts == emitted, "A late draw does not trigger another floor burst")
	for i in ceili(0.43 / step):
		effects.sample(step, false, Vector3.ZERO, Vector3.ZERO, -1)
	presenter.display_clock = effects.clock
	effects.present(effects.clock)
	lab._process(effects.clock - first_frame)
	check(not lab._tool_slam_ring.visible and not lab._impact_light.visible and batch.visible_instance_count == 0
		and range(8).all(func(i): return effects.particle_at(i, effects.clock).life == 0.0),
		"The displayed wave, sparks and light expire on a later slow frame")
	effects.contact(Vector3.UP, Vector3.RIGHT, true, effects.clock)
	effects.present(effects.clock)
	check(batch.visible_instance_count == 8, "A fresh blade burst wakes an expired spark batch")
	lab.reset_player()
	lab._show_landing_burst(Vector3(0, 0, 1.5), 2, effects.clock)
	lab.reset_player()
	effects.present(effects.clock)
	check(batch.visible_instance_count == 0
		and range(8).all(func(i): return effects.particle_at(i, effects.clock).life == 0.0),
		"Reset drops an unpublished floor burst")
	var duration := lab.get_node("HUD/ImpactFxPanel/Rows/Duration/Slider") as HSlider
	duration.value = 200
	lab._show_landing_burst(contact, 3, effects.clock)
	for i in ceili(0.43 / step):
		effects.sample(step, false, Vector3.ZERO, Vector3.ZERO, -1)
	effects.present(effects.clock)
	var life_on_first_frame: float = effects.particle_at(0, effects.clock).life
	check(batch.visible_instance_count == 8
		and is_equal_approx(life_on_first_frame, float(effects.particles[0].duration) - step * 0.5),
		"A late floor burst at 200% advances half a tick on its first draw")
	effects.sample(step, false, Vector3.ZERO, Vector3.ZERO, -1)
	var life_before_change: float = effects.particle_at(0, effects.clock).life
	check(is_equal_approx(life_on_first_frame - life_before_change, step * 0.5),
		"Floor streaks continue to age at half speed at 200%")
	duration.value = 50
	effects.present(effects.clock)
	check(is_equal_approx(effects.particle_at(0, effects.clock).life, life_before_change),
		"Changing the slider preserves the displayed age of the live spark")
	effects.sample(step, false, Vector3.ZERO, Vector3.ZERO, -1)
	check(is_equal_approx(life_before_change - float(effects.particle_at(0, effects.clock).life), step * 2.0),
		"The next tick uses the new 50% duration without respawning")
	duration.value = 100
	lab.reset_player()


func check_shockwave_render_hitch(lab) -> void:
	var presenter = lab.player.render_presenter
	var original_clock: float = presenter.display_clock
	var step: float = lab.get_physics_process_delta_time()
	var ring: MeshInstance3D = lab._tool_slam_ring
	var material := ring.material_override as ShaderMaterial
	var duration := lab.get_node("HUD/ImpactFxPanel/Rows/SlamDuration/Slider") as Slider
	for preset in [50.0, 100.0]:
		lab.reset_player()
		duration.value = preset
		var seconds: float = lab.GROUND_SLAM_DURATION * preset / 100.0
		for delay in [-ContactSparks.CONTACT_TIME_EPSILON * 0.5, step * 0.5, 0.25]:
			var cue: float = presenter.display_clock + step
			lab._show_tool_slam_ring(Vector3.ZERO, "grass", cue)
			lab._process(0.0)
			check(not ring.visible, "The shockwave waits for its montage pose")
			presenter.display_clock = cue + delay
			lab._process(delay)
			var stored_progress = material.get_shader_parameter(&"progress")
			var progress := float(stored_progress) if stored_progress != null else -1.0
			var visible_age := clampf(delay, 0.0, step)
			check(ring.visible and is_equal_approx(progress, visible_age / seconds),
				"The %d percent shockwave starts near its inner radius at a %.3f s delay" % [preset, delay])
			presenter.display_clock += step
			lab._process(step)
			check(ring.visible and is_equal_approx(float(material.get_shader_parameter(&"progress")),
				(visible_age + step) / seconds), "A displayed wave keeps expanding at its normal rate")
			presenter.display_clock += seconds + step
			lab._process(seconds + step)
			check(not ring.visible and lab._tool_slam_time < 0.0, "A displayed shockwave expires after a later skipped frame")
			print("SHOCKWAVE_HITCH preset=", preset, " delay=", delay, " first_progress=", progress)
		var cue: float = presenter.display_clock + step
		var opacity := lab.get_node("HUD/ImpactFxPanel/Rows/SlamOpacity/Slider") as Slider
		opacity.value = 0.0
		lab._show_tool_slam_ring(Vector3.ZERO, "grass", cue)
		presenter.display_clock = cue + 0.25
		lab._process(0.25)
		presenter.display_clock += seconds + step
		lab._process(seconds + step)
		opacity.value = 100.0
		lab._process(0.0)
		check(not ring.visible, "Restoring opacity cannot resurrect an expired wave")
	duration.value = 100.0
	lab.reset_player()
	presenter.display_clock = original_clock

func check_melee_combo_shakes(lab) -> void:
	var group := lab.get_node("Zombies") as Node3D
	var actor: CharacterBody3D = lab.player
	if not group.spawn(actor, Basis.IDENTITY, lab.get_node("CombatEffects")):
		check(false, "A stationary target is available for melee camera checks")
		return
	var target := group.get_child(0) as CharacterBody3D
	target.set_physics_process(false)
	var contacts: Array[int] = []
	var record_contact := func(_point, _direction, _clip, _index, serial: int, _lethal):
		contacts.append(serial)
	group.sabre_contact.connect(record_contact)
	var menu := lab.get_node("HUD/Weapon") as OptionButton
	var expected := {0: 0.008, 1: 0.008, 2: 0.008, 4: 0.004, 5: 0.008,
		7: 0.004, 8: 0.0, 9: 0.0, 10: 0.008}
	for weapon: int in expected:
		lab.reset_player()
		lab._select_weapon(weapon)
		for i in 8:
			await physics_frame
		check(lab._equipped_weapon == weapon, "The camera fixture equips %s" % menu.get_item_text(weapon))
		target.health = 100
		target.global_position = actor.global_position + actor.visual.global_basis.z * 1.3
		contacts.clear()
		var kicks: Array[float] = []
		var lights: Array[float] = []
		var key := InputEventKey.new()
		key.physical_keycode = KEY_E
		key.pressed = true
		root.push_input(key, true)
		for i in Engine.physics_ticks_per_second * 5:
			await physics_frame
			if contacts.size() <= kicks.size():
				continue
			actor.render_presenter.prepare(1.0)
			lab._process(0.0)
			kicks.append(lab.camera.h_offset / lab.camera.size if lab._shake_serial == contacts.back() else 0.0)
			lights.append(lab._impact_light.light_energy if lab._impact_light.visible else 0.0)
			if kicks.size() == 3:
				break
		key = InputEventKey.new()
		key.physical_keycode = KEY_E
		root.push_input(key, true)
		check(kicks.size() == 3, "Held E lands three real %s hits" % menu.get_item_text(weapon))
		if kicks.size() == 3:
			check(is_zero_approx(kicks[0]) and is_zero_approx(kicks[1]),
				"The %s combo has no camera pulse on the first two hits" % menu.get_item_text(weapon))
			# Shovel's separate cue can share the last hit's display frame
			# without sharing its source timestamp.
			if weapon != lab.Weapon.SHOVEL:
				check(is_equal_approx(kicks[2], expected[weapon]),
					"The %s combo uses the correct finisher camera response" % menu.get_item_text(weapon))
			if expected[weapon] > 0.0:
				var gauntlets: bool = weapon == lab.Weapon.GAUNTLETS or weapon == lab.Weapon.BASIC_GAUNTLETS
				var duration := 0.20 if gauntlets else 0.28
				check(is_equal_approx(lab._shake_duration, duration),
					"The %s combo uses its source class's calibrated pulse duration" % menu.get_item_text(weapon))
			check(lights.all(func(energy: float): return energy >= 1.79)
				and (expected[weapon] == 0.0 or is_equal_approx(lights[2], 2.3)),
				"The %s combo keeps bright contact feedback at the impact pose" % menu.get_item_text(weapon))
		print("MELEE_COMBO_SHAKE ", menu.get_item_text(weapon), " kicks=", kicks, " contact_lights=", lights)
	group.sabre_contact.disconnect(record_contact)
	target.free()
	lab.reset_player()
	for i in 8:
		await physics_frame
	lab._select_weapon(lab.Weapon.SABRE)
	check(lab._equipped_weapon == lab.Weapon.SABRE, "The combo matrix restores Sabre for the aerial checks")

func check_sabre_dive(lab) -> void:
	var landings: Array[int] = []
	var actor = lab.player
	var ground_layers: Array[Dictionary] = []
	var impact_at_sample := {}
	var record_ground_layer := func(_cue: Dictionary, _serial: int, sample: float):
		var source: float = actor.combo.time - (actor.effects.clock - sample) * actor.combo.playback_rate()
		ground_layers.append({"sample": sample, "source": source})
	actor.tool_ground_cue.connect(record_ground_layer)
	var record_impact_sample := func():
		if ground_layers.size() != 3 or not impact_at_sample.is_empty():
			return
		# Lab's earlier signal handler submitted the burst on this physics
		# update. A later presentation can rebase its displayed age.
		var cue: float = ground_layers.back().sample
		impact_at_sample.ring_time = lab._tool_slam_time
		impact_at_sample.light_time = lab._light_sample_time
		impact_at_sample.sparks = actor.effects.particles.filter(func(p):
			return p.life > 0.0 and p.get("landing", false) and is_equal_approx(float(p.born), cue)).size()
	actor.physics_pose_ready.connect(record_impact_sample)
	lab.player.heavy_jump_landed.connect(func(_point, _forward, _serial, _height):
		landings.append(Engine.get_physics_frames()))
	for attempt in 4:
		lab.reset_player()
		ground_layers.clear()
		impact_at_sample.clear()
		for i in 8:
			await physics_frame
		var target: CharacterBody3D
		var target_hits: Array[int] = []
		if attempt == 3:
			lab.get_node("HUD/SpawnZombie").pressed.emit()
			target = lab.get_node("Zombies").get_child(0)
			target.set_physics_process(false)
			target.collision_layer = 0
			target.global_position = lab.player.global_position + lab.player.visual.global_basis.z * 1.5
			lab.get_node("Zombies").sabre_contact.connect(func(_point, _direction, _clip, _index, _serial, _lethal):
				target_hits.append(Engine.get_physics_frames()))
		await start_sabre_dive(lab)
		for i in Engine.physics_ticks_per_second:
			await physics_frame
			if landings.size() > attempt:
				break
		check(landings.size() == attempt + 1, "A real Sabre dive lands on the empty floor")
		if landings.size() != attempt + 1:
			return
		check(lab._shake_duration == 0.0, "Touchdown leaves the camera stable until the montage cue")
		check(not lab._impact_light.visible and not lab.player.effects.particles.any(func(particle): return particle.life > 0.0),
			"Sabre touchdown waits for the montage before showing the impact burst")
		check(lab._tool_slam_time < 0.0 and lab._next_tool_slam.is_empty(),
			"Sabre touchdown does not request an early Neon shockwave")
		if attempt == 1:
			lab.reset_player()
		elif attempt == 2:
			lab._on_player_hit(100)
		var onset := -1
		var flash_frame := -1
		var burst_frame := -1
		var sampled_kick := 0.0
		for i in 16:
			await physics_frame
			var frame := Engine.get_physics_frames() - 1
			if lab._shake_duration > 0.0 and onset < 0:
				onset = frame
				lab.player.render_presenter.prepare(1.0)
				lab._process(0.0)
				sampled_kick = lab.camera.h_offset / lab.camera.size
			if lab._light_sample_time >= 0.0 and flash_frame < 0:
				flash_frame = frame
			if burst_frame < 0 and lab.player.effects.particles.any(func(particle): return particle.life > 0.0):
				burst_frame = frame
		if attempt in [1, 2]:
			check(onset < 0 and flash_frame < 0 and burst_frame < 0 and is_zero_approx(lab.camera.h_offset),
				"Reset and defeat discard the queued aerial shake, flash and burst")
			check(ground_layers.is_empty() and not lab._tool_slam_ring.visible,
				"Reset and defeat discard the matching dust and shockwave")
			continue
		var authored_keys := [0.281534761, 0.285736203, 0.290357769]
		check(ground_layers.size() == authored_keys.size(), "Sabre plays its three separately authored landing layers")
		if ground_layers.size() == authored_keys.size():
			for i in authored_keys.size():
				check(absf(float(ground_layers[i].source) - float(authored_keys[i])) < 0.00001,
					"Sabre landing layer %d retains its montage time" % i)
			var impact: float = ground_layers.back().sample
			var forward: Vector3 = actor.visual.global_basis.z.slide(Vector3.UP).normalized()
			var reach: float = (lab._tool_slam_ring.global_position - actor.global_position).dot(forward)
			check(absf(reach - 1.75) < 0.02, "The ring uses its 175 cm reach")
			check(is_equal_approx(float(impact_at_sample.get("ring_time", -1.0)), impact)
				and is_equal_approx(float(impact_at_sample.get("light_time", -1.0)), impact)
				and impact_at_sample.get("sparks", 0) == 8,
				"The ring, flash and all eight floor sparks share the montage time when sampled")
		var flash_delay := ceili(0.056890413 * Engine.physics_ticks_per_second)
		check(flash_frame == landings[attempt] + flash_delay and burst_frame == flash_frame,
			"The aerial light and sparks are sampled at the authored one-shot VFX key")
		var delay := ceili(0.052268848 * Engine.physics_ticks_per_second)
		check(onset == landings[attempt] + delay and is_equal_approx(sampled_kick, 0.008),
			"The Sabre camera pulse reaches its full kick at the sampled montage cue")
		if target != null:
			var damage_delay := ceili(0.054369554 * Engine.physics_ticks_per_second)
			check(target_hits == [landings[attempt] + damage_delay] and target.health == 8
				and is_equal_approx(lab._light_peak, 2.3),
				"Target damage keeps its own key and cannot replace the landing flash")
			target.free()
		print("SABRE_DIVE_SHAKE touchdown=", landings[attempt], " onset=", onset, " flash=", flash_frame, " burst=", burst_frame)
	actor.tool_ground_cue.disconnect(record_ground_layer)
	actor.physics_pose_ready.disconnect(record_impact_sample)

func check_aerial_impact_support(lab) -> void:
	for slot: int in [lab.Weapon.SABRE, lab.Weapon.SWORD, lab.Weapon.GAUNTLETS, lab.Weapon.BASIC_GAUNTLETS,
			lab.Weapon.CLEAVER, lab.Weapon.PICKAXE, lab.Weapon.SHOVEL, lab.Weapon.AXE]:
		await check_weapon_impact_support(lab, slot)
	lab._select_weapon(lab.Weapon.SABRE)

func check_weapon_impact_support(lab, slot: int) -> void:
	var group: Node = lab.get_node("Zombies")
	for fixture in ["flat", "ledge", "wall"]:
		lab.reset_player()
		for i in 2:
			await physics_frame
		lab._select_weapon(slot)
		check(lab._equipped_weapon == slot, "The floor contact test equips slot %d" % slot)
		var strike_reach: float = group.air_centre_offset()
		var burst_reach := 1.40 if slot == lab.Weapon.CLEAVER else strike_reach
		var forward: Vector3 = lab.player.visual.global_basis.z.slide(Vector3.UP).normalized()
		var floor_height := 0.4 if fixture == "ledge" else 0.0
		var blocker: StaticBody3D
		if fixture != "flat":
			blocker = StaticBody3D.new()
			var shape := BoxShape3D.new()
			var collision := CollisionShape3D.new()
			collision.shape = shape
			blocker.add_child(collision)
			if fixture == "ledge":
				shape.size = Vector3(1.0, floor_height, 1.0)
				blocker.position.y = floor_height * 0.5
				lab.player.position.y += floor_height
			else:
				shape.size = Vector3(2.0, 2.0, 0.2)
				blocker.basis = Basis.looking_at(forward, Vector3.UP, true)
				blocker.position = forward + Vector3.UP
			lab.add_child(blocker)
		for i in 8:
			await physics_frame
		var damage_centres: Array[Vector3] = []
		var remember_centre := func(point: Vector3, _serial: int): damage_centres.append(point)
		group.sabre_landing.connect(remember_centre)
		await start_sabre_dive(lab)
		for i in Engine.physics_ticks_per_second:
			await physics_frame
			if lab._light_sample_time >= 0.0:
				break
		group.sabre_landing.disconnect(remember_centre)
		var context := "slot %d on %s" % [slot, fixture]
		check(damage_centres.size() == 1 and lab._light_sample_time >= 0.0,
			"An aerial attack emits both combat and presentation cues for %s" % context)
		if slot == lab.Weapon.SABRE:
			check((lab._tool_slam_time >= 0.0) == (fixture != "ledge") and lab._next_tool_slam.is_empty(),
				"The Sabre shockwave uses the valid surface for %s" % context)
			if fixture == "wall" and lab._tool_slam_time >= 0.0:
				var ring: MeshInstance3D = lab._tool_slam_ring
				check(ring.global_position.distance_to(lab._slam_burst_point + Vector3.UP * lab.GROUND_SLAM_HEIGHT) < 0.002
					and is_equal_approx(lab._tool_slam_time, lab._light_sample_time),
					"The wall redirects the Sabre wave to the impact on its near side")
		if slot == lab.Weapon.SWORD:
			if fixture == "ledge":
				check(lab._tool_slam_time < 0.0, "An unclassified ledge emits no Sword wave below it")
			else:
				var ring: MeshInstance3D = lab._tool_slam_ring
				var flash: Vector3 = lab._impact_light.global_position - Vector3.UP * 0.60
				check(ring.global_position.distance_to(flash + Vector3.UP * lab.GROUND_SLAM_HEIGHT) < 0.002
					and is_equal_approx(lab._tool_slam_time, lab._light_sample_time)
					and lab._next_tool_slam.is_empty(),
					"The Sword ring shares the blade flash anchor and time for " + context)
		if not damage_centres.is_empty():
			var light: Vector3 = lab._impact_light.global_position
			var origin: Vector3 = lab.player.global_position
			var reach := (light - origin).dot(forward)
			check(absf((damage_centres[0] - origin).dot(forward) - strike_reach) < 0.02,
				"The damage centre keeps its weapon offset for %s" % context)
			check(absf(light.y - floor_height - 0.60) < 0.02, "The flash uses the touchdown height for %s" % context)
			var particle_origin := light - Vector3.UP * 0.48
			var floor_sparks: int = lab.player.effects.particles.filter(func(particle):
				return particle.life > 0.0 and not particle.history.is_empty() \
					and particle.history[0].position.is_equal_approx(particle_origin)).size()
			check(floor_sparks == 8, "The flash and the eight floor sparks share an origin for %s" % context)
			match fixture:
				"flat":
					check(absf(reach - burst_reach) < 0.02, "The flash uses the expected reach on flat ground for %s" % context)
				"ledge":
					check(absf(light.x) < 0.5 and absf(light.z) < 0.5, "The flash stays on the raised ledge for %s" % context)
				"wall":
					check(absf(reach - minf(burst_reach, 0.82)) < 0.02, "The flash stays in front of the wall for %s" % context)
			print("AERIAL_IMPACT_SUPPORT ", context, " reach=", reach, " light=", light, " damage=", damage_centres[0])
		if blocker != null:
			blocker.free()
	lab.reset_player()
	for i in 2:
		await physics_frame

func check_removed_landing_support(lab) -> void:
	var slot: int = lab.Weapon.CURVED_GREATSWORD
	for stage in ["touchdown", "queued", "adjacent"]:
		lab.reset_player()
		for i in 3:
			await physics_frame
		var keep_receiver: bool = stage == "adjacent"
		check(lab._select_arena_layout(2 if keep_receiver else 1),
			"The deferred landing fixture installs its stone walls (%s)" % stage)
		lab._select_weapon(slot)
		var actor: CharacterBody3D = lab.player
		actor._reset_map_actor_at(Vector3(-2.1, 2.51, -4.875), PI * 0.5)
		actor.reset_physics_interpolation()
		for i in 16:
			await physics_frame
		check(actor.is_on_floor(), "The deferred landing fixture starts on the stone cap")
		var touchdown: Array[Vector3] = []
		var record_touchdown := func(point, _facing, _serial, _height): touchdown.append(point)
		actor.heavy_jump_landed.connect(record_touchdown)
		await start_sabre_dive(lab)
		for i in Engine.physics_ticks_per_second:
			await physics_frame
			if not touchdown.is_empty():
				break
		check(touchdown.size() == 1 and touchdown[0].y > 2.45,
			"The real dive lands on the stone cap (%s)" % stage)
		if touchdown.is_empty():
			actor.heavy_jump_landed.disconnect(record_touchdown)
			continue
		if stage != "touchdown":
			for i in 6:
				if not lab._pending_landing_sparks.is_empty():
					break
				await physics_frame
			check(not lab._pending_landing_sparks.is_empty(),
				"The floor sparks are queued before the layout changes (%s)" % stage)
		check(not lab._landing_spark_origin.is_finite() and not lab._impact_light.visible,
			"The stone impact is still waiting when the layout changes (%s)" % stage)
		lab.get_node("HUD/ArenaLayout").item_selected.emit(1 if keep_receiver else 0)
		var sparks_on_cap := false
		var light_on_cap := false
		var wave_seen := false
		var wave_on_cap := false
		# Cover the entire fall to the lower floor even at high physics rates.
		for i in ceili(0.55 * Engine.physics_ticks_per_second):
			await physics_frame
			actor.render_presenter.prepare(1.0)
			lab._process(0.0)
			sparks_on_cap = sparks_on_cap or (lab._landing_spark_origin.is_finite() and lab._landing_spark_origin.y > 2.5)
			light_on_cap = light_on_cap or (lab._impact_light.visible and lab._impact_light.global_position.y > 2.5)
			if lab._tool_slam_ring.visible:
				wave_seen = true
				wave_on_cap = wave_on_cap or lab._tool_slam_ring.global_position.y > 2.5
		actor.heavy_jump_landed.disconnect(record_touchdown)
		check(touchdown.size() == 1 and actor.has_ground_support() and (actor.position.y > 2.45) == keep_receiver,
			"One dive cannot hit twice after losing its landing platform (%s)" % stage)
		check(wave_seen == keep_receiver and wave_on_cap == keep_receiver,
			"The wave follows the receiving cap without jumping to the floor (%s)" % stage)
		check(sparks_on_cap == keep_receiver and light_on_cap == keep_receiver,
			"The waiting sparks and flash follow the actual receiving cap (%s)" % stage)
		print("REMOVED_LANDING_CAP stage=", stage, " sparks=", sparks_on_cap, " flash=", light_on_cap)
	lab.reset_player()
	await physics_frame

func start_sabre_dive(lab) -> void:
	lab.get_node("HUD/DropMedium").pressed.emit()
	for i in 2:
		await physics_frame
	var event := InputEventKey.new()
	event.physical_keycode = KEY_E
	event.pressed = true
	root.push_input(event, true)
	for i in 2:
		await physics_frame
	event = InputEventKey.new()
	event.physical_keycode = KEY_E
	root.push_input(event, true)

func check_aerial_contact_pose(lab) -> void:
	lab.set_process(false)
	var group: Node = lab.get_node("Zombies")
	var sparks = lab.get_node("ContactSparks")
	sparks.process_mode = Node.PROCESS_MODE_DISABLED
	for sample: Array in [[lab.Weapon.SABRE, false, false], [lab.Weapon.SWORD, false, false],
			[lab.Weapon.CURVED_GREATSWORD, false, false], [lab.Weapon.AXE, false, false],
			[lab.Weapon.SWORD, false, true], [lab.Weapon.CURVED_GREATSWORD, true, false],
			[lab.Weapon.CURVED_GREATSWORD, true, true]]:
		var slot: int = sample[0]
		var splash: bool = sample[1]
		var baby: bool = sample[2]
		lab.reset_player()
		for i in 8:
			await physics_frame
		lab._select_weapon(slot)
		check(lab._equipped_weapon == slot, "The aerial contact test equips slot %d" % slot)
		if not group.spawn(lab.player, Basis.IDENTITY, lab.get_node("CombatEffects"), false, baby):
			check(false, "The aerial contact fixture spawns a zombie (baby: %s)" % baby)
			continue
		var forward: Vector3 = lab.player.visual.global_basis.z
		var target = group.get_child(0)
		target.set_physics_process(false)
		target.collision_layer = 0
		target.global_position = lab.player.global_position + forward * (3.55 if splash else 1.5)
		var contacts: Array[Vector3] = []
		var directions: Array[Vector3] = []
		group.sabre_contact.connect(func(point, direction, _clip, _index, _serial, _lethal):
			contacts.append(point)
			directions.append(direction), CONNECT_ONE_SHOT)
		var landings: Array[Vector3] = []
		group.sabre_landing.connect(func(point, _serial): landings.append(point), CONNECT_ONE_SHOT)
		await start_sabre_dive(lab)
		for i in Engine.physics_ticks_per_second:
			await physics_frame
			if not contacts.is_empty():
				break
		check(contacts.size() == 1, "The aerial attack hits one target in slot %d" % slot)
		if not contacts.is_empty():
			var clock: float = lab.player.effects.clock
			var surface_delay := 0.021 if slot == lab.Weapon.CURVED_GREATSWORD else 0.0
			var floor_time := clock + surface_delay
			lab.player.render_presenter.prepare(0.0)
			sparks._process(0.0)
			lab._process(0.0)
			var early_count: int = sparks._streaks.visible_instance_count
			check(early_count == 0, "Aerial body sparks wait for the contact pose in slot %d" % slot)
			var early_flash: Variant = target._mesh.get_instance_shader_parameter(&"hit_flash")
			check(early_flash in [null, 0.0] and target.health < target.max_health,
				"Aerial body flash waits for the contact pose after damage in slot %d" % slot)
			if slot != lab.Weapon.SABRE:
				check(not lab._impact_light.visible, "The landing light waits for the displayed impact in slot %d" % slot)
				check(is_equal_approx(lab._light_sample_time, floor_time),
					"The landing light uses the floor impact time in slot %d" % slot)
				check(landings.size() == 1, "The weapon reports one floor contact in slot %d" % slot)
				if landings.size() == 1 and surface_delay == 0.0:
					check_aerial_floor_sparks(lab, landings[0], floor_time, slot)
			lab.player.render_presenter.prepare(1.0)
			sparks._process(0.0)
			lab._process(0.0)
			check(sparks._streaks.visible_instance_count == 9, "One body burst starts on the contact pose in slot %d" % slot)
			var flash: Variant = target._mesh.get_instance_shader_parameter(&"hit_flash")
			var flash_peak: float = lab.SPLASH_FLASH_SMALL_GROUP_PEAK if splash else 1.0
			check(is_equal_approx(float(flash), flash_peak),
				"Aerial body flash starts with the body sparks in slot %d" % slot)
			var center: Vector3 = target.combat_center()
			var capsule: Vector2 = target.contact_capsule_dimensions()
			var axis := Vector3.UP * capsule.y
			var birth := Vector3.ZERO
			var points := 0
			var buried := 0
			var matching_anchor := true
			for spark in sparks._particles:
				if spark.age < spark.lifetime:
					if points == 0:
						birth = spark.contact_point
					matching_anchor = matching_anchor and spark.contact_point.distance_to(birth) < 0.001
					var nearest := Geometry3D.get_closest_point_to_segment(spark.origin, center - axis, center + axis)
					buried += int(spark.origin.distance_to(nearest) < capsule.x - 0.0005)
					points += 1
			check(points == 9 and matching_anchor, "The aerial streaks share the confirmed contact point in slot %d" % slot)
			if splash:
				check(points == 9 and birth.distance_to(contacts[0]) < 0.001,
					"Splash sparks keep their impact origin even outside the blade path")
				check(buried == 0, "Aerial splash streaks start outside the struck capsule (baby: %s, buried: %d)"
					% [baby, buried])
			elif points > 0:
				check(buried == 0, "Direct aerial streaks start outside the capsule (slot: %d, baby: %s, buried: %d)"
					% [slot, baby, buried])
				var body_point := Geometry3D.get_closest_point_to_segment(birth, center - axis, center + axis)
				check(absf(birth.distance_to(body_point) - capsule.x) < 0.001,
					"The direct aerial blade sparks start on the target capsule in slot %d" % slot)
				var presenter = lab.player.render_presenter
				var blade_base: Vector3 = presenter.display_marker(lab.player.marker_base).origin
				var blade_tip: Vector3 = presenter.display_marker(lab.player.marker_tip).origin
				# A visible blade crossing and the fallback projection can be far apart.
				# Check the placement against the weapon segment actually being presented.
				var expected := ContactSparks.contact_surface_point(center, capsule,
					PackedVector3Array([blade_base, blade_tip]), directions[0], lab.camera.global_basis.z)
				check(expected.distance_to(birth) < 0.001,
					"Aerial sparks use the displayed blade pose and camera-facing contact in slot %d" % slot)
				var lower_body: float = center.y - capsule.y - capsule.x
				if birth.y <= lower_body + 0.11:
					var rising: bool = sparks._particles.all(func(spark): return spark.age >= spark.lifetime or spark.velocity.y >= 0.0)
					check(rising, "A lower-body blade contact keeps its sparks above the floor in slot %d" % slot)
					var above_floor: bool = sparks._particles.all(func(spark):
						return spark.age >= spark.lifetime or spark.origin.y >= lower_body - 0.0005)
					check(above_floor, "A lower-body blade contact spawns each streak above the floor in slot %d" % slot)
				print("AIR_SPARK_SURFACE slot=", slot, " baby=", baby, " buried=", buried,
					" shift=", birth.distance_to(contacts[0]), " origin=", birth)
			if surface_delay > 0.0 and landings.size() == 1:
				var floor_sparks_live: bool = lab.player.effects.particles.any(func(particle: Dictionary):
					return particle.get("landing", false) and particle.life > 0.0)
				check(not lab._impact_light.visible and not floor_sparks_live,
					"Curved Greatsword body feedback can draw while the floor burst waits")
				lab.player.set_process(false)
				for i in ceili(surface_delay * Engine.physics_ticks_per_second) + 1:
					if lab.player.effects.clock >= floor_time:
						break
					await physics_frame
				check_aerial_floor_sparks(lab, landings[0], floor_time, slot)
				lab.player.render_presenter.prepare(1.0)
				lab._process(0.0)
				lab.player.set_process(true)
			if slot != lab.Weapon.SABRE:
				check(lab._impact_light.visible and is_equal_approx(lab._impact_light.light_energy, 2.3),
					"The floor flash keeps priority over the body flash at full intensity in slot %d" % slot)
			print("AERIAL_CONTACT_POSE slot=", slot, " splash=", splash, " early_streaks=", early_count,
				" on_pose_streaks=", sparks._streaks.visible_instance_count)
		target.free()
		if contacts.is_empty():
			break

func check_aerial_floor_sparks(lab, point: Vector3, floor_time: float, slot: int) -> void:
	var floor_origin := Vector3(point.x, 0.12, point.z)
	var floor_count := 0
	for i in lab.player.effects.particles.size():
		var particle: Dictionary = lab.player.effects.particles[i]
		if is_equal_approx(particle.born, floor_time) and floor_origin.is_equal_approx(particle.get("origin", Vector3.INF)):
			floor_count += 1
			check(lab.player.effects.particle_at(i, floor_time - 0.0001).life == 0.0
				and lab.player.effects.particle_at(i, floor_time).life > 0.0,
				"A floor particle appears first at the displayed floor impact")
	check(floor_count == 8, "One floor burst starts at the displayed floor impact in slot %d" % slot)

func check_sabre_dive_presentation(lab) -> void:
	check(lab._select_arena_layout(0), "The rendered Sabre dive starts in the empty arena")
	lab._select_weapon(lab.Weapon.SABRE)
	check(lab._equipped_weapon == lab.Weapon.SABRE, "The rendered dive equips Sabre")
	lab.reset_player()
	lab.set_process(true)
	var landing: Array[int] = []
	var first_draw := {}
	lab.player.heavy_jump_landed.connect(func(_point, _forward, _serial, _height):
		landing.append(Engine.get_physics_frames()), CONNECT_ONE_SHOT)
	var sample := func():
		if landing.is_empty():
			return
		var render_tick := Engine.get_physics_frames() + Engine.get_physics_interpolation_fraction() - 1.0
		var elapsed := render_tick - landing[0]
		if not first_draw.has("camera") and not is_zero_approx(lab.camera.h_offset):
			first_draw.camera = elapsed
			first_draw.kick = lab.camera.h_offset / lab.camera.size
		var light: OmniLight3D = lab._impact_light
		if not first_draw.has("light") and light.is_visible_in_tree() and light.light_energy > 0.0:
			first_draw.light = elapsed
		if not first_draw.has("ring") and lab._tool_slam_ring.visible:
			first_draw.ring = elapsed
		if first_draw.has("sparks"):
			return
		var sparks: MultiMesh = lab.player.effects.sparks.multimesh
		for i in sparks.instance_count:
			if sparks.get_instance_color(i).a > 0.001 and sparks.get_instance_transform(i).origin.y < 0.45:
				first_draw.sparks = elapsed
				break
	RenderingServer.frame_pre_draw.connect(sample)
	for i in 8:
		await physics_frame
	await start_sabre_dive(lab)
	for i in Engine.physics_ticks_per_second:
		await physics_frame
		if first_draw.size() == 5:
			break
	RenderingServer.frame_pre_draw.disconnect(sample)
	var cue := 0.056890413 * Engine.physics_ticks_per_second
	check(first_draw.get("light", -1.0) >= cue - 0.000001
		and is_equal_approx(first_draw.get("light", -1.0), first_draw.get("sparks", -2.0))
		and is_equal_approx(first_draw.get("light", -1.0), first_draw.get("ring", -2.0)),
		"The rendered floor flash, ring and sparks start together on or after the authored pose")
	var shake_cue := 0.052268848 * Engine.physics_ticks_per_second
	check(first_draw.get("camera", -1.0) >= shake_cue - 0.000001
		and is_equal_approx(first_draw.get("kick", 0.0), 0.008),
		"The displayed camera waits for its authored pose and begins at full strength")
	await create_timer(0.25).timeout
	check(is_zero_approx(lab.camera.h_offset), "The displayed pulse settles back to the original camera offset")
	print("SABRE_DIVE_FIRST_DRAW cue=", cue, " draw=", first_draw)

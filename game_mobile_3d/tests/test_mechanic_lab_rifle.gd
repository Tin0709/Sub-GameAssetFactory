extends SceneTree
## Local media required. Run with --headless --audio-driver Dummy --fixed-fps 60.
var failures := 0
var cues := {}
var voice_starts := {}
var seen_starts := {}

func check_gun_voices(label: String, count: int) -> void:
	var shots: int = voice_starts.get("rifle_" + label + "_shoot", 0)
	var hits: int = voice_starts.get("rifle_" + label + "_flesh_hit", 0)
	print("FIELD_VOICES ", label, " expected=", count, " shots=", shots, " hits=", hits)
	check(shots == count and hits == count, label + " one muzzle and hit voice per successful shot")

var audio_deadline_usec := 0
var lab
var menu: OptionButton

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ", label)

func ticks(n: int) -> void:
	for i in n:
		await physics_frame
		# Fixed FPS advances physics independently of the real mixer thread.
		# Pace only audible trials, including every shot of the sustained burst.
		if lab._combat_audio.enabled:
			var now := Time.get_ticks_usec()
			var interval := roundi(1000000.0 / Engine.physics_ticks_per_second)
			if audio_deadline_usec > now:
				OS.delay_usec(audio_deadline_usec - now)
			audio_deadline_usec = maxi(now, audio_deadline_usec) + interval
		else:
			audio_deadline_usec = 0
		var audio = lab._combat_audio
		for slot in audio._voice_groups.size():
			var key: StringName = audio._voice_groups[slot]
			if not key.begins_with("rifle_"):
				continue
			cues[key] = true
			var start: int = audio._started_frames[slot]
			if start >= 0 and seen_starts.get(slot, -1) != start and audio._voices[slot].playing:
				seen_starts[slot] = start
				voice_starts[key] = voice_starts.get(key, 0) + 1

func key(code: Key, pressed: bool, shift := false) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = pressed
	event.shift_pressed = shift
	root.push_input(event, true)

func mouse(button: MouseButton, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = pressed
	# push_input receives viewport coordinates. The headless window can be 64x64.
	event.position = root.get_visible_rect().size * 0.6
	root.push_input(event, true)

func equip(index: int) -> void:
	menu.select(index)
	menu.item_selected.emit(index)

func check_hybrid_fx() -> void:
	# Isolate display timing from gameplay and simulate overlapping frames at 30 FPS.
	var fx = lab.player.rifle.fx
	fx.clear()
	# No physics ticks in this light-only simulation. Casings run on physics time.
	var debris_mode: int = fx._debris_mode
	fx._debris_mode = 2
	var point: Vector3 = lab.player.global_position + lab.camera.global_basis.x * 18.0
	for i in 2:
		fx.burst(Transform3D.IDENTITY, Vector3.ZERO, 0.0, i, 1.0)
		fx.trail(point, false)
		fx._process(1.0 / 30.0)
		fx._process(1.0 / 30.0)
		check(fx._ribbons.visible and fx._ribbons.multimesh.visible_instance_count == i + 1, "overlapping ribbons stay visible")
		check(fx._ribbon_material.shader == fx.Polaris.TRAIL_SHADER, "shared Polaris shader")
		check(fx._ribbon_material.render_priority > 0, "draw compact trails after grass")
		check(fx.TRAIL_WIDTH < fx.Polaris.TRAIL_WIDTH and fx.TRAIL_LENGTH < fx.Polaris.BOLT_SPEED * fx.Polaris.TRAIL_FADE_END_AGE,
			"compact Polaris trail")
		check(fx._smoke.multimesh.visible_instance_count == 3 * (i + 1), "independent wisps")
	for i in 9:
		fx._process(1.0 / 30.0)
	check(not fx._pulse.visible and not fx._ribbons.visible and not fx._smoke.visible and not fx.is_processing(), "Hybrid fade")
	fx.clear()

	# Smoke begins at zero alpha. A hidden flash must not cancel a distant
	# impact, even when trails are disabled independently in the HUD.
	var original_scale: float = fx._scale
	var original_trails: bool = fx._show_ribbons
	fx._scale = 0.5
	for trails in [false, true]:
		fx._show_ribbons = trails
		fx.burst(Transform3D.IDENTITY, Vector3.ZERO, 0.0, 0, 1.0)
		fx._process(0.0)
		check(not fx._smoke.visible and fx._pulse.visible, "first frame draws flash without transparent smoke")
		fx.trail(fx._groups[fx._current].origin + lab.camera.global_basis.x * 30.0, true)
		fx._process(0.06)
		check(not fx._pulse.visible and fx._smoke.visible and fx._ribbons.visible == trails,
			"cull expired flash without disturbing wisps or ribbon settings")
		fx._process(0.08)
		check(fx._pulse.visible and fx._pulse.multimesh.visible_instance_count == 2,
			"restore distant contact after flash culling")
		fx.clear()
	fx._scale = original_scale
	fx._show_ribbons = original_trails

	# A long frame can span the entire 42 ms contact cue.
	for hz in [15, 20, 30, 60, 120]:
		for distance in [0.1, 4.0, 16.0, 30.0]:
			fx.burst(Transform3D.IDENTITY, Vector3.ZERO, 0.0, hz, 1.0)
			fx._process(0.0)
			var shot = fx._groups[fx._current]
			var target: Vector3 = shot.origin + lab.camera.global_basis.x * distance
			fx.trail(target, true)
			fx.trail(target, false)
			var arrival := 0.0 if distance < 0.15 else minf(0.15, 0.025 + distance * 0.0055) - 0.011
			while shot.age < arrival - 0.00001:
				check(fx._pulse.multimesh.visible_instance_count == 1, "no early contact")
				fx._process(1.0 / hz)
			if arrival == 0.0:
				fx._update_light()
			check(fx._pulse.multimesh.visible_instance_count == 2, "one contact %d Hz %.1f m" % [hz, distance])
			fx._process(0.05)
			check(fx._pulse.multimesh.visible_instance_count == 1, "no second glint")
			fx.clear()

	fx.burst(Transform3D.IDENTITY, Vector3.ZERO, 0.0, 0, 1.0)
	fx._process(0.0)
	fx.trail(fx._groups[fx._current].origin + Vector3.RIGHT, true, Vector3.UP)
	fx._process(0.18)
	check(fx._pulse.multimesh.visible_instance_count == 1, "discard stale contact after hitch")
	fx.clear()

	# Six misses must not dim the isolated pellet or affect the overlapping pair.
	fx.burst(Transform3D.IDENTITY, Vector3.ZERO, 0.0, 1, 1.0)
	fx.trail(point, true)
	fx.trail(point + lab.camera.global_basis.z * 0.1, true)
	var separate: Vector3 = point + lab.camera.global_basis.x
	fx.trail(separate, true)
	for j in 6:
		fx.trail(separate, false)
	var shell = fx._groups[fx._current]
	shell.origin = point + Vector3.BACK * 2.0
	shell.age = 0.045
	fx._update_light()
	check(is_equal_approx(shell.glint_gain[0], sqrt(0.5)) and is_equal_approx(shell.glint_gain[1], sqrt(0.5)), "overlapping glints share brightness")
	check(shell.glint_gain[2] == 1.0, "isolated pellet retains full brightness")
	fx.clear()

	# Two collinear impacts, separated in time. No ribbon can be drawn end-on.
	fx.burst(Transform3D.IDENTITY, Vector3.ZERO, 0.0, 2, 1.0)
	fx._process(0.0)
	var axial = fx._groups[fx._current]
	fx.trail(axial.origin + lab.camera.global_basis.z * 2.0, true)
	fx.trail(axial.origin + lab.camera.global_basis.z * 30.0, true)
	fx._process(0.03)
	check(axial.glint_gain[0] == 1.0, "separate arrival keeps near glint bright")
	fx._process(0.09)
	fx._process(0.03)
	check(axial.shown_contacts == 3 and axial.glint_gain[1] == 1.0, "end-on far glint survives flash expiry")
	fx.clear()

	# Stress the shared pulse batch with four simultaneous nine-pellet contacts.
	for i in fx.GROUPS:
		fx.burst(Transform3D.IDENTITY, Vector3.ZERO, 0.0, i, 1.0)
		for j in 9:
			fx.trail(point, true, Vector3.BACK)
		var group = fx._groups[fx._current]
		group.origin = point + Vector3.BACK * 2.0
		group.age = 0.045
		check(group.fans == 2, "two stone fans per shell")
	fx._update_light()
	check(fx._pulse.multimesh.visible_instance_count == 69, "full stone and glint batch")
	for group in fx._groups:
		check(is_equal_approx(group.glint_gain[0], 1.0 / 3.0), "nine coincident impacts")
		group.age = 0.125
	fx._update_light()
	check(fx._pulse.multimesh.visible_instance_count == 1, "stone rays expire")
	fx.clear()

	fx._debris_mode = debris_mode

func check_casing_interpolation() -> void:
	var fx = lab.player.rifle.fx
	fx.clear()
	var port := Vector3(0, 1.5, 0)
	fx.burst(Transform3D(Basis.IDENTITY, port), Vector3.ZERO, 0.0, 1, 1.0)
	var casing = fx._launch
	fx._physics_process(1.0 / 60.0)
	var step: Vector3 = casing.position - casing.previous_position
	var displayed := port + Vector3.RIGHT * 0.22
	fx._align_launch(displayed)
	var anchored: Vector3 = casing.position
	check(casing.previous_position.lerp(anchored, Engine.get_physics_interpolation_fraction()).is_equal_approx(displayed), "first casing pose follows displayed port")
	check((anchored - casing.previous_position).is_equal_approx(step), "launch preserves motion")
	fx._align_launch(displayed + Vector3.RIGHT * 0.1)
	check(casing.position == anchored, "ejected casing detached from gun")
	fx.clear()
	var first: int = fx._cursor
	for i in fx.LIMIT + 1:
		var origin := Vector3(i * 0.5, 1.2, 0.0)
		fx.burst(Transform3D(Basis.IDENTITY, origin), Vector3.ZERO, 0.0, i, 1.0)
		check(fx._pool[(first + i) % fx.LIMIT].previous_position == origin, "reset casing history on reuse")
	fx._physics_process(1.0 / 60.0)
	# Expire the first physical slot. Every remaining draw index moves.
	fx._pool[0].age = fx.LIFE
	fx._physics_process(1.0 / 60.0)
	var batch: MultiMesh = fx._debris.multimesh
	for fraction in [0.0, 0.5, 1.0]:
		fx._present_debris(fraction)
		check(batch.visible_instance_count == fx.LIMIT - 1, "compact casing batch")
		if DisplayServer.get_name() == "headless":
			continue
		for i in batch.visible_instance_count:
			var item = fx._pool[i + 1]
			var pose := batch.get_instance_transform(i)
			var expected: Vector3 = item.position - item.velocity * ((1.0 - fraction) / 60.0)
			var angle: float = item.rotation - item.spin * ((1.0 - fraction) / 60.0)
			check(pose.origin.is_equal_approx(expected), "draw slot follows its own ballistic sample")
			check(pose.basis.is_equal_approx(Basis(Vector3(0.55, 0, 0.835).normalized(), angle)), "casing spin")
	fx.clear()
	check(not fx._debris_active and not fx._debris.visible and batch.visible_instance_count == 0, "clear casing history")

func check_casing_surfaces() -> void:
	var fx = lab.player.rifle.fx
	fx.clear()
	lab.player.global_position = Vector3.ZERO
	check(lab._select_arena_layout(3), "step fixture for ejected casings")
	await physics_frame
	await physics_frame
	var initial_mode: int = fx._debris_mode
	for mode in [0, 1]:
		fx._debris_mode = mode
		for hz in [30, 60, 120]:
			var sample = fx._pool[0]
			sample.position = Vector3(5, 1.4, 5)
			sample.velocity = Vector3(2.5, 2.8, 0)
			sample.floor_y = 0.04
			sample.bounce = 0
			for tick in roundi(0.4 * hz):
				fx._advance(sample, 1.0 / hz)
			# y = 1.4 + 2.8 * 0.4 - 0.5 * 23 * 0.4²
			check(sample.position.distance_to(Vector3(6, 0.68, 5)) < 0.001 and sample.bounce == 0,
				"Free casing flight mode=%d hz=%d point=%s" % [mode, hz, sample.position])
			for tick in roundi(0.2 * hz):
				fx._advance(sample, 1.0 / hz)
			# At 0.6 s the shell is descending again. Light mode contacts
			# the 4 cm plane, full mode hits the mesh then offsets by 3.5 cm.
			var rebound := Vector3(6.290103, 0.139475, 5) if mode == 0 else Vector3(6.298866, 0.139324, 5)
			var vertical := -0.428007 if mode == 0 else -0.290741
			check(sample.bounce == 1 and sample.position.distance_to(rebound) < 0.001
				and absf(sample.velocity.y - vertical) < 0.001,
				"Casing rebound mode=%d hz=%d point=%s" % [mode, hz, sample.position])
			# Test the whole lifetime, including the expiry check before collision.
			for height in [1.4, 3.83, 5.83, 8.4, 100.0]:
				fx.clear()
				var shell = fx._pool[fx._cursor]
				var contacts := [0]
				var on_land := func(_p, _fixture, _hull, _gen): contacts[0] += 1
				fx.casing_landed.connect(on_land)
				fx.burst(Transform3D(Basis.IDENTITY, Vector3(5, height, 5)), Vector3.ZERO, 0.0, 1, 1.0, 456)
				for step in hz * 2:
					fx._physics_process(1.0 / hz)
					if shell.age >= fx.LIFE:
						break
					if shell.bounce == 0 and height < 10:
						check(shell.age <= fx.FADE_START + 0.00001, "Airborne casing stays visible")
				fx.casing_landed.disconnect(on_land)
				check(contacts[0] == int(height < 10) and shell.age >= fx.LIFE,
					"One landing or bounded miss mode=%d hz=%d height=%.2f" % [mode, hz, height])
				if height < 10:
					check(shell.bounce == 2 and shell.position.y < 0.06, "Casing settles before expiry")
				if height == 1.4:
					check(shell.flight_left == fx.EXTRA_FLIGHT, "Ground shots keep original timing")
			for above_step in [true, false]:
				var item = fx._pool[0]
				item.position = Vector3(-1.5 if above_step else -0.45, 1.6, -3.0)
				item.velocity = Vector3(0.0 if above_step else 2.0, 0, 0)
				item.floor_y = 0.04
				item.bounce = 0
				for k in hz:
					fx._advance(item, 1.0 / hz)
					if item.bounce >= 2:
						break
				var expected := 1.0 if above_step else 0.0
				check(item.bounce == 2 and absf(item.position.y - expected - 0.04) < 0.01,
					"casing support mode=%d hz=%d step=%s y=%.3f" % [mode, hz, above_step, item.position.y])
			# A side hit 40 mm away must deflect without consuming a floor bounce.
			var side = fx._pool[1]
			side.position = Vector3(-0.26, 0.75, -3.0)
			side.velocity = Vector3(-3.0, -1.0, 0.0)
			side.floor_y = 0.04
			side.bounce = 0
			for frame in roundi(0.1 * hz):
				fx._advance(side, 1.0 / hz)
			var expected_side := Vector3(-0.1974, 0.618801, -3.0)
			check(side.bounce == 0 and side.position.distance_to(expected_side) < 0.001,
				"Casing wall deflection mode=%d hz=%d point=%s" % [mode, hz, side.position])
			# Two perpendicular walls cannot support a casing in midair.
			var corner = fx._pool[1]
			corner.position = Vector3(-3.70, 1.8, -4.40)
			corner.velocity = Vector3(-4, 0, -4)
			corner.bounce = 0
			corner.floor_y = 0.04
			for k in hz:
				fx._advance(corner, 1.0 / hz)
				if corner.bounce >= 2:
					break
			check(corner.position.y < 0.06 and corner.position.x > -3.75 and corner.position.z > -4.5,
				"casing clears corner mode=%d hz=%d point=%s" % [mode, hz, corner.position])
	fx._debris_mode = 0
	fx.clear()
	equip(lab.Weapon.COPPER)
	lab.reset_player()
	lab.player.global_position = Vector3(-0.5, 1.01, -3)
	await ticks(6)
	check(lab.player.is_on_floor() and lab.player.global_position.y > 0.99, "Copper starts on step")
	var slot: int = fx._cursor
	var before: int = fx.emitted
	key(KEY_E, true)
	await ticks(1)
	key(KEY_E, false)
	await ticks(39)
	var casing = fx._pool[slot]
	check(fx.emitted == before + 1 and casing.position.x > -0.3 and casing.position.y < 0.25,
		"Copper casing falls past the platform edge " + str(casing.position))
	var resting = fx._pool[slot]
	resting.age = 0.2
	resting.bounce = 2
	resting.position = Vector3(-1.5, 1.035, -3)
	lab.player.global_position = Vector3.ZERO
	check(lab._select_arena_layout(0), "remove step during casing lifetime")
	await ticks(4)
	check(resting.bounce < 2 and resting.position.y < 1.035, "removed platform releases resting casing")
	fx._debris_mode = initial_mode
	fx.clear()

func check_field_set() -> void:
	var labels := ["Flint", "Copper", "Birch", "Moss", "Slate"]
	# Longest local mesh axis relative to the unposed MD2 body.
	var ratios := [0.662, 0.772, 0.838, 0.706, 0.618]
	var body := lab.player.model.find_child("SabrePrototypeBody", true, false) as MeshInstance3D
	var height := body.mesh.get_aabb().size.y
	var offsets := {}
	var capacities := [5, 30, 10, 30, 20]
	var spent := [1, 5, 1, 3, 10]
	var modes := ["semi", "auto", "semi", "burst", "auto"]
	var meshes := {}
	var ammo := {}
	var r = lab.player.rifle
	var hud: Label = lab.get_node("CombatHUD/CrossbowAmmo")
	check(menu.item_count == 11 + labels.size() + 1 and menu.get_item_text(11 + labels.size()) == "Rocket Jumper",
		"original slots, five Field Set models and the shoulder launcher")
	lab.reset_player()
	await ticks(5)
	for i in labels.size():
		var slot := i + 11
		var label: String = labels[i]
		check(menu.get_item_text(slot) == label and menu.get_item_icon(slot) != null, label + " card")
		equip(slot)
		await ticks(10)
		check(lab.player.rifle == r and r.mount.visible and r.ammo == capacities[i] and r.mode == modes[i], label + " shared rig")
		check(not r.held and r.reload_time < 0 and hud.text.begins_with(label), label + " state")
		var mesh: Mesh = r.mount.mesh
		var pivot := Vector3(0, -0.218, -0.032)
		var offset: Transform3D = r.mount.transform
		var span := (offset * mesh.get_aabb()).size
		check(absf(span[span.max_axis_index()] / height - ratios[i]) < 0.001, label + " MD2 relative size")
		check(span.is_equal_approx(mesh.get_aabb().size * r.mount.scale.x), label + " uniform proportions")
		offsets[slot] = offset
		check((offset * pivot).is_equal_approx(pivot), label + " hand anchor")
		var mat := mesh.surface_get_material(0) as BaseMaterial3D
		check(mat != null and mat.albedo_texture != null and mat.roughness_texture != null
			and mat.metallic_texture != null and mat.texture_filter == BaseMaterial3D.TEXTURE_FILTER_NEAREST,
			label + " packed pixel and surface maps")
		check(not meshes.values().has(mesh), label + " distinct geometry")
		meshes[slot] = mesh
		var previous: int = r.fx.emitted
		key(KEY_E, true)
		await ticks(30)
		key(KEY_E, false)
		check(r.fx.emitted - previous == spent[i], label + " one casing per visual pulse")
		check(r.fx._debris.visible and r.fx._debris.multimesh.visible_instance_count <= r.fx.LIMIT, label + " pooled debris")
		ammo[slot] = capacities[i] - spent[i]
		check(r.ammo == ammo[slot] and r.action == "fire", label + " action")
		key(KEY_R, true)
		key(KEY_R, false)
		await ticks(12)
		check(r.action == "reload", label + " reload")
		check(r.mount.transform.is_equal_approx(offset), label + " reload keeps scale")
	equip(lab.Weapon.SABRE)
	for slot: int in meshes:
		equip(slot)
		check(r.ammo == ammo[slot] and r.mount.mesh == meshes[slot], "restore slot %d" % slot)
		check(r.mount.transform.is_equal_approx(offsets[slot]), "stable scale on repeated swaps")
	lab.reset_player()
	for slot: int in meshes:
		equip(slot)
		check(r.ammo == capacities[slot - 11], "reset slot %d" % slot)

func check_profiles(target) -> void:
	var r = lab.player.rifle
	lab._set_combat_audio(true)
	var expected := {
		lab.Weapon.FLINT: [36, 1, 1.21, 4.98],
		lab.Weapon.COPPER: [9, 1, 2.0, 2.6],
		lab.Weapon.BIRCH: [11, 1, 2.19, 2.84],
		lab.Weapon.MOSS: [8, 3, 1.85, 2.65],
		lab.Weapon.SLATE: [7, 1, 2.53, 2.76],
	}
	var voices := {}
	var contacts := []
	lab.get_node("Zombies").sabre_contact.connect(func(_p, _v, clip, _n, serial, _dead):
		if clip == r.CLIP:
			contacts.append(serial))
	for index: int in expected:
		equip(index)
		lab.reset_player()
		await ticks(12)
		cues.clear()
		var name: String = lab.FIELD_SET[index]
		var row: Array = expected[index]
		var group: StringName = r.preview_sound()
		var source = lab._combat_audio._groups[group][0]
		check(not voices.has(source), name + " unique sample")
		voices[source] = true
		check(lab.get_node("CombatHUD/CrossbowAmmo").get_combined_minimum_size().x <= 190, name + " HUD")
		target.position = Vector3(0, 0, 1.75)
		target.health = 500
		contacts.clear()
		voice_starts.clear()
		key(KEY_E, true)
		key(KEY_E, false)
		await ticks(34)
		check(contacts.size() == row[1] and target.health == 500 - row[0] * row[1],
			name + " contacts=" + str(contacts.size()) + " hp=" + str(target.health))
		check_gun_voices(name, row[1])
		check(cues.has(group), name + " voice played")
		check(r.ammo == r.capacity - row[1], name + " tap")
		for kind in [2, 3]:
			if kind == 3:
				r.ammo = 0
			r.begin_reload()
			var shots_before: int = r.shots
			var elapsed := 0
			while r.reload_time >= 0.0 and elapsed < 350:
				if kind == 3 and elapsed in [10, 17, 25, 40]:
					key(KEY_E, true)
					key(KEY_E, false)
				await ticks(1)
				elapsed += 1
			check(elapsed == ceili(row[kind] * 60.0 - 0.00001) and r.ammo == r.capacity,
				name + " reload ticks=" + str(elapsed))
			check(r._cue == r._events.size(), name + " complete cue schedule")
			if kind == 3:
				check(r.shots == shots_before and voice_starts.get(r.Field.sound_group(name, "dry_fire"), 0) == 1,
					name + " repeated taps during empty reload give one click and no shot")
			for event: Array in r._events:
				check(cues.has(r.Field.sound_group(name, event[1])), name + " voice " + event[1])
		if index == lab.Weapon.FLINT:
			r.ammo = 0
			r.begin_reload()
			await ticks(80)
			check(r.ammo == 0, "Flint first feed not early")
			await ticks(2)
			check(r.ammo == 1, "Flint first feed")
			await ticks(62)
			check(r.ammo == 2, "Flint second feed")
			key(KEY_E, true)
			key(KEY_E, false)
			await ticks(2)
			check(r.ammo == 1 and r.reload_time < 0.0, "Flint interrupts and keeps partial fill")
			for clip_name in lab._combat_audio._voice_groups:
				check(not clip_name.begins_with("rifle_Flint_reload_"), "Flint stops interrupted shell loading audio")
		if index == lab.Weapon.SLATE:
			key(KEY_V, true)
			key(KEY_V, false)
			key(KEY_E, true)
			key(KEY_E, false)
			await ticks(15)
			check(r.mode == "burst" and r.ammo == 18, "Slate two-shot tap")
			key(KEY_V, true)
			key(KEY_V, false)
			await ticks(18)
			key(KEY_E, true)
			await ticks(20)
			key(KEY_E, false)
			check(r.mode == "semi" and r.ammo == 17, "Slate semi hold")
			equip(lab.Weapon.SABRE)
			equip(index)
			check(r.mode == "semi" and r.ammo == 17, "per-model mode memory")
	lab._set_combat_audio(false)

func check_focus_after_shot() -> void:
	lab._set_combat_audio(true)
	var actor = lab.player
	for slot in [lab.Weapon.FLINT, lab.Weapon.SLATE, lab.Weapon.COPPER]:
		equip(slot)
		lab.reset_player()
		await ticks(5)
		var r = actor.rifle
		var desired := "burst" if slot == lab.Weapon.SLATE else "auto"
		if slot != lab.Weapon.FLINT:
			for i in r.stats.modes.size():
				if r.mode == desired:
					break
				r.cycle_mode()
			check(r.mode == desired, "focus trial mode " + desired)
		cues.clear()
		key(KEY_E, true)
		await ticks(1)
		check(r.shots == 1 and r.held, "held shot before focus loss")
		if slot == lab.Weapon.SLATE:
			check(r._burst_left == 1, "second shot pending before focus loss")
		actor.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
		await ticks(1)
		check(r.action == "fire" and is_finite(r._shot_age), r._selected + " finish accepted recoil")
		await ticks(90)
		check(r.shots == 1 and r.ammo == r.capacity - 1 and not r.held and r._burst_left == 0,
			r._selected + " no delayed shot after focus loss")
		if slot == lab.Weapon.FLINT:
			check(r._cycle_cue == r.stats.sequences.bolt.size(), "Flint complete pump cues")
			for cue in r.stats.sequences.bolt:
				check(cues.has(r.Field.sound_group("Flint", cue[1])), "Flint voice after focus " + str(cue[1]))
		key(KEY_E, false)
		if slot == lab.Weapon.COPPER:
			r.begin_reload()
			await ticks(10)
			key(KEY_E, true)
			check(r.held and r.reload_time > 0.0, "held auto during reload")
			actor.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
			await ticks(180)
			check(r.ammo == r.capacity and r.shots == 1 and not r.held, "focus prevents auto restart")
			key(KEY_E, false)
	lab._set_combat_audio(false)

func check_long_hit(z) -> void:
	lab._select_arena_layout(0)
	lab._select_weapon(lab.Weapon.COPPER)
	await ticks(6)
	var actor = lab.player
	z.global_position = actor.global_position + Vector3.BACK * 21.0
	z.health = 100
	await physics_frame
	var rifle = actor.rifle
	var fx = rifle.fx
	fx.clear()
	actor.combat_requested = false
	rifle._target = z.global_position + Vector3.UP * 1.25
	rifle.shots = 0 # Center ray isolates timing from weapon spread.
	rifle._serial += 1
	rifle._fire(actor)
	check(z.health < 100, "instant damage at 21m")
	fx._process(0.0)
	var shot = fx._groups[fx._current]
	check(shot.ends.size() == 1 and shot.ends[0].distance_to(z.global_position) < 2.0, "21m shot reaches target")
	fx._process(1.0 / 30.0)
	check(shot.shown_contacts == 1, "far reaction and impact within one 30 FPS frame")
	check(fx._ribbons.multimesh.visible_instance_count == 1, "compact arrival trail at 30 FPS")
	fx._process(1.0 / 30.0)
	check(fx._ribbons.multimesh.visible_instance_count == 0, "no lingering beam after contact")
	print("RANGE21 ", actor.global_position, z.global_position, shot.ends, " hp=", z.health, " glint=", shot.shown_contacts)
	fx.clear()

func check_preparation() -> void:
	# Replay no lead time, a partial queue and a fully staged bank on fresh Labs.
	for slots in [0, 2, 3]:
		lab = preload("res://scenes/dev/MechanicLab.tscn").instantiate()
		root.add_child(lab)
		current_scene = lab
		lab._set_combat_audio(false)
		menu = lab.get_node("HUD/Weapon")
		lab.set_process(false)
		await ticks(10)
		lab._field_preparation.assign([lab._prepare_field_surface, lab._prepare_field_mist, lab._prepare_field_motion])
		for i in slots:
			var prepare: Callable = lab._field_preparation.pop_front()
			prepare.call()
		var bank = lab._field_motion
		var mist = lab._field_mist
		check((bank != null) == (slots == 3) and (mist != null) == (slots >= 2)
			and lab._rifle == null and lab.player.rifle == null, "staging leaves the live weapon untouched")
		var skins: OptionButton = lab.get_node("HUD/PlayerSkin")
		var changed := false
		for index in range(1, skins.item_count):
			if not skins.is_item_disabled(index):
				skins.select(index)
				skins.item_selected.emit(index)
				changed = lab._selected_skin == skins.get_item_id(index)
				break
		equip(lab.Weapon.COPPER)
		var gun = lab.player.rifle
		check(gun != null and lab._field_preparation.is_empty() and lab._field_surface == null
			and lab._field_motion == null and lab._field_mist == null, "equip consumes or cancels pending resources")
		if gun != null:
			check(gun.motion.rig == lab.player.skeleton and (bank == null or gun.motion == bank)
				and gun.motion.clips.has_all(["hold", "aim", "reload", "inspect"]), "motion bank belongs to the active rig")
			check(mist == null or gun.fx._smoke.multimesh.mesh.material == mist, "smoke reuses staged material")
			if bank == null:
				var reference = lab.Rifle.prepare_motion(lab.player.skeleton, lab.Rifle.manifest())
				check(reference != null and reference.clips == gun.motion.clips and reference.ids == gun.motion.ids,
					"On-demand worker matches every staged pose and bone index")
			if changed:
				skins.select(0)
				skins.item_selected.emit(0)
			if slots == 0:
				# Fail after all valid clips were read. No partial bank or mesh
				# should replace Copper, and the normal loop must be able to retry.
				var samples: Dictionary = gun.field.profiles.Slate.sounds
				samples["missing_test"] = ["missing_test.ogg", "0".repeat(64)]
				var prior_groups: int = lab._combat_audio._groups.size()
				lab._select_weapon(lab.Weapon.SLATE)
				check(lab._equipped_weapon == lab.Weapon.COPPER and gun._selected == "Copper"
					and gun.mount.mesh == gun._models["Copper"] and not gun._models.has("Slate")
					and lab._combat_audio._groups.size() == prior_groups
					and not lab._combat_audio._groups.has(&"rifle_Slate_shoot"), "Missing audio rejects the entire switch")
				samples.erase("missing_test")
			for weapon in lab.FIELD_SET:
				equip(weapon)
				check(lab.player.rifle == gun and gun._selected == lab.FIELD_SET[weapon]
					and gun.mount.mesh == gun._models[gun._selected], "switch preserves the correct model")
			equip(lab.Weapon.SABRE)
			check(lab.player.rifle == null and not gun.mount.visible, "switch back hides the rifle")
		print("FIELD_PREP slots=", slots, " skin_switch=", changed, " failures=", failures)
		lab.free()
		await process_frame

func run() -> void:
	if "--field-preparation" in OS.get_cmdline_user_args():
		await check_preparation()
		quit(int(failures != 0))
		return
	lab = preload("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	await ticks(20)
	menu = lab.get_node("HUD/Weapon")
	var p = lab.player
	var audio = lab._combat_audio
	lab._set_combat_audio(true)
	equip(lab.Weapon.COPPER)
	var r = p.rifle
	check(r != null and menu.get_item_text(menu.selected) == "Copper", "selector + local media")
	if r == null:
		quit(1)
		return
	await ticks(15)
	check(r.mount.visible and not lab._weapon_mesh.visible and r.mesh_index >= 0, "only rifle shown")
	check(r.motion.clips.has_all(["walk", "run", "aim", "fire", "reload", "hold", "inspect"])
		and r.motion._mode == "idle/", "full Field Set with upper-body idle and inspection")
	check(r.ammo == 30 and is_equal_approx(r.interval, 0.1), "profile")
	for sound in r.stats.sounds:
		var group := StringName("rifle_Copper_" + sound)
		check(audio._groups[group][0].get_length() > 0, "decoded " + sound)
	lab.get_node("HUD/SpawnZombie").pressed.emit()
	var target = lab.get_node("Zombies").get_child(0)
	target.set_physics_process(false)
	target.position = Vector3(0, 0, 2)
	# Keep the same live collision body through the sustained input trials.
	target.health = 5000
	voice_starts.clear()
	key(KEY_E, true)
	var history := []
	var emitted: int = r.fx.emitted
	for i in 180:
		var old: int = r.shots
		await ticks(1)
		if r.shots != old:
			history.append(i)
	key(KEY_E, false)
	check(r.shots == 30 and r.ammo == 0 and target.health == 4730, "full mag + hits")
	check_gun_voices("Copper", 30)
	check(r.fx.emitted - emitted == 30, "sustained visual event count")
	check(history == range(0, 180, 6), "shot ticks " + str(history))
	check(r._pulse_frame == 12, "cycle all seven pulses")
	await ticks(8)
	check(r.action == "reload" and r.reload_time > 0.0, "automatic reload")
	key(KEY_E, true)
	key(KEY_E, false)
	await ticks(149)
	check(r.shots == 30 and r.ammo == 30 and r._cue == 9, "empty reload timeline")
	check(not r.fx.is_physics_processing() and not r.fx.is_processing(), "pooled effects sleep after fade")
	mouse(MOUSE_BUTTON_RIGHT, true)
	await ticks(14)
	check(r.action == "aim", "manual aim")
	mouse(MOUSE_BUTTON_LEFT, true)
	mouse(MOUSE_BUTTON_LEFT, false)
	await ticks(3)
	check(r.ammo == 29 and r.action == "fire", "single tap")
	mouse(MOUSE_BUTTON_RIGHT, false)
	p.scripted_input = true
	p.requested_direction = Vector2.RIGHT
	p.requested_run = false
	await ticks(60)
	check(r.motion._mode == "walk/", "walk with rifle")
	var before: Vector3 = p.position
	key(KEY_R, true)
	key(KEY_R, false)
	await ticks(8)
	check(r.motion._mode == "walk/reload" and p.position.distance_to(before) < 1.0, "R while walking")
	p.requested_run = true
	await ticks(32)
	check(r.motion._mode == "run/reload", "running lower body")
	await ticks(108)
	check(r.motion._mode == "run/" and r.ammo == 30 and r._cue == 6, "partial reload + ACT run")
	mouse(MOUSE_BUTTON_RIGHT, true)
	await ticks(16)
	check(r.motion._mode == "run/aim", "aim while moving")
	mouse(MOUSE_BUTTON_RIGHT, false)
	p.requested_direction = Vector2.ZERO
	await ticks(18)
	key(KEY_V, true)
	key(KEY_V, false)
	await ticks(4)
	check(r.mode == "semi", "Copper mode cycle")
	key(KEY_V, true)
	key(KEY_V, false)
	equip(lab.Weapon.SABRE)
	await ticks(4)
	for sound in r.stats.sounds:
		check(cues.has(StringName("rifle_Copper_" + sound)), "audio voice " + sound)
	equip(lab.Weapon.COPPER)
	lab._set_combat_audio(false)
	key(KEY_E, true)
	await ticks(5)
	key(KEY_E, false)
	check(r.ammo == 29 and not audio._voice_groups.has(r.preview_sound()), "muted")
	r.begin_reload()
	await ticks(10)
	equip(lab.Weapon.SABRE)
	check(not r.mount.visible and p.rifle == null and r.reload_time < 0, "switch cancels reload")
	equip(lab.Weapon.COPPER)
	check(r.ammo == 29 and p.rifle == r, "persistent ammo")
	key(KEY_R, true, true)
	key(KEY_R, false, true)
	await ticks(3)
	check(r.ammo == 30 and p.position.length() < 0.5, "Shift + R")
	key(KEY_E, true)
	await ticks(2)
	lab._on_player_hit(100)
	await ticks(3)
	check(not r.held and not r.fx._pulse.visible and not r.fx._ribbons.visible and not r.fx._debris.visible and not r.fx._smoke.visible,
		"defeat clears visuals")
	key(KEY_R, true)
	key(KEY_R, false)
	await ticks(10)
	check(r.ammo == 30 and lab.player_health == 100 and r.shots == 0, "revive")
	key(KEY_E, true)
	await ticks(344)
	key(KEY_E, false)
	check(r.shots == 32 and r.ammo == 28, "held fire resumes after reload")
	await check_field_set()
	await check_profiles(target)
	check_hybrid_fx()
	check_casing_interpolation()
	await check_casing_surfaces()
	await check_focus_after_shot()
	await check_long_hit(target)
	# The Dummy mixer releases stopped playback objects on its own wall clock.
	var deadline := Time.get_ticks_msec() + 220
	while Time.get_ticks_msec() < deadline:
		await process_frame
	print("FIELD_SET_TEST failures=", failures, " profiles=", r.field.profiles.size())
	lab.free()
	quit(int(failures != 0))

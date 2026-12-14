extends SceneTree

const LAB := preload("res://scenes/dev/MechanicLab.tscn")
const ProjectileImpact := preload("res://scripts/mechanic_lab_polaris_impact.gd")
const Fan := preload("res://scripts/mechanic_lab_spark_fan.gd")

var failures: Array[String] = []

func _initialize() -> void:
	run.call_deferred()

func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)

func run() -> void:
	var lab := LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	lab._set_combat_audio(false)
	var menu := lab.get_node_or_null("HUD/ImpactFxPanel/Rows/CombatStyle") as OptionButton
	check(menu != null and menu.get_selected_id() == 1, "Neon is the default combat style")
	if menu != null:
		check_layers(lab, true)
		var origin := Vector3(0.0, 0.0, 2.0)
		lab._show_tool_slam_ring(origin, "grass", lab.player.effects.clock)
		var large_radius: float = lab._tool_slam_radius
		var settings: Dictionary = lab._capture_tuning()
		check(settings.get("combat_fx_style", -1) == 1, "Tuning preserves the selected combat style")
		menu.select(menu.get_item_index(0))
		menu.item_selected.emit(menu.selected)
		check_layers(lab, false)
		lab._show_tool_slam_ring(origin, "grass", lab.player.effects.clock)
		check(large_radius >= 2.0 * lab._tool_slam_radius, "The Neon shockwave uses a larger covered mesh")
		check(lab._apply_tuning(settings) and menu.get_selected_id() == 1, "The style restores from the saved tuning")
		check_shockwave_style_handoff(lab, menu)
	check_rounded_slash(lab)
	check_rounded_slash_join(lab)
	check_circular_slash(lab)
	await check_palette_dispatch(lab)
	check_spark_fan(lab)
	check_projectile_contact_glints(lab)
	if RenderingServer.get_current_rendering_method() == &"mobile":
		if DisplayServer.get_name() != "headless":
			check_streak_width_at_far_zoom(lab)
		if menu != null:
			check_body_flash_style(lab, menu)
	if menu != null:
		await check_aerial_shockwave_coverage(lab, menu)
	print("LAB_NEON_VFX failures=", failures)
	lab.free()
	quit(0 if failures.is_empty() else 1)

func check_shockwave_style_handoff(lab, menu: OptionButton) -> void:
	var presenter = lab.player.render_presenter
	var saved_clock: float = presenter.display_clock
	var step: float = lab.get_physics_process_delta_time()
	var ring: MeshInstance3D = lab._tool_slam_ring
	var point := Vector3(0.0, 0.0, 2.0)
	for starting_style: int in [0, 1]:
		lab.reset_player()
		menu.select(menu.get_item_index(starting_style))
		menu.item_selected.emit(menu.selected)
		lab._show_tool_slam_ring(point, "grass", saved_clock, Vector3.UP, null, false, true)
		presenter.display_clock = saved_clock + step
		lab._process(step)
		var displayed := ring.material_override as ShaderMaterial
		var displayed_mesh := ring.mesh
		var next_style := 1 - starting_style
		menu.select(menu.get_item_index(next_style))
		menu.item_selected.emit(menu.selected)
		check(ring.visible and displayed.get_shader_parameter("neon") == bool(starting_style)
			and ring.mesh == displayed_mesh, "A displayed aerial wave keeps its style and footprint")
		var next_time := saved_clock + step * 2.0
		lab._show_tool_slam_ring(point + Vector3.RIGHT, "grass", next_time, Vector3.UP, null, false, true)
		var waiting: Dictionary = lab._next_tool_slam
		check(not waiting.is_empty(), "The next aerial cue waits for its presentation time")
		if not waiting.is_empty():
			menu.select(menu.get_item_index(starting_style))
			menu.item_selected.emit(menu.selected)
			presenter.display_clock = next_time
			lab._process(step)
			var following := ring.material_override as ShaderMaterial
			var radius_ratio: float = (ring.mesh as PlaneMesh).size.x / (displayed_mesh as PlaneMesh).size.x
			check(ring.visible and following.get_shader_parameter("neon") == bool(next_style)
				and is_equal_approx(radius_ratio, lab.NEON_SLAM_SCALE if next_style else 1.0 / lab.NEON_SLAM_SCALE),
				"A queued aerial wave keeps the style and footprint captured at contact")
			print("AERIAL_STYLE_HANDOFF first=", starting_style, " next=", next_style,
				" rendered=", following.get_shader_parameter("neon"), " radius_ratio=", radius_ratio)
		presenter.display_clock = saved_clock
	lab.reset_player()
	menu.select(menu.get_item_index(1))
	menu.item_selected.emit(menu.selected)

func check_aerial_shockwave_coverage(lab, menu: OptionButton) -> void:
	var actor: CharacterBody3D = lab.player
	var ring: MeshInstance3D = lab._tool_slam_ring
	var grass: Node3D = lab._lab_grass
	var melee_weapons := [lab.Weapon.SWORD, lab.Weapon.GAUNTLETS, lab.Weapon.BASIC_GAUNTLETS,
		lab.Weapon.AXE, lab.Weapon.SABRE, lab.Weapon.CURVED_GREATSWORD, lab.Weapon.CLEAVER,
		lab.Weapon.PICKAXE, lab.Weapon.SHOVEL]
	for fixture: String in ["grass", "grass_overhang", "stone_edge", "stone_overhang"]:
		lab.reset_player()
		await physics_frame
		var raised := fixture.begins_with("stone")
		var overhang := fixture.ends_with("_overhang")
		if raised and not lab._select_arena_layout(1):
			check(false, "The aerial shockwave fixture installs its stone cap")
			return
		var receiver := lab.get_node("ArenaFixtures/RearWall" if raised else "Ground") as StaticBody3D
		var cap := receiver.get_node("Collision") as CollisionShape3D
		var half := (cap.shape as BoxShape3D).size * 0.5
		for neon: bool in [true, false]:
			menu.select(menu.get_item_index(int(neon)))
			menu.item_selected.emit(menu.selected)
			var measured: Dictionary[int, Vector2] = {}
			for slot: int in melee_weapons:
				lab.reset_player()
				lab._select_weapon(slot)
				if overhang:
					# The capsule still touches the cap with its centre beyond the edge.
					actor._reset_map_actor_at(cap.to_global(Vector3(half.x + 0.08, half.y + 0.03, 0.0)), PI * 0.5)
				elif raised:
					var edge := Vector3(0.0, half.y + 0.03, half.z - 0.22)
					actor.global_position = cap.to_global(edge)
					actor.reset_physics_interpolation()
				for tick in 12:
					await physics_frame
				var context := "weapon %d, neon %s, %s" % [slot, neon, fixture]
				check(lab._equipped_weapon == slot and actor.is_on_floor(), "Ready to jump for " + context)
				var landings: Array[Vector3] = []
				actor.heavy_jump_landed.connect(func(point, _facing, _serial, _height):
					landings.append(point), CONNECT_ONE_SHOT)
				Input.action_press("jump")
				for tick in 5:
					await physics_frame
				Input.action_release("jump")
				check(not actor.is_on_floor(), "Jump reached the air for " + context)
				var attack := InputEventKey.new()
				attack.physical_keycode = KEY_E
				attack.pressed = true
				root.push_input(attack, true)
				await physics_frame
				attack.pressed = false
				root.push_input(attack, true)
				var starts := 0
				var was_visible := false
				var grass_bent := false
				var end_frame := Engine.get_physics_frames() + ceili(Engine.physics_ticks_per_second * 1.5)
				while Engine.get_physics_frames() < end_frame:
					await process_frame
					if grass != null and grass._slam_rim.y > 0.0:
						grass_bent = grass_bent or ring.visible
					if ring.visible and not was_visible:
						starts += 1
						var plane := ring.mesh as PlaneMesh
						var radius := plane.size.x * 0.5
						measured[slot] = Vector2(radius, lab._tool_slam_duration)
						check(is_equal_approx(radius, lab._tool_slam_radius)
							and is_equal_approx(plane.size.y * 0.5, radius),
							"The circular wave mesh matches its physics cover radius for " + context)
						check(landings.size() == 1 and lab._tool_slam_material.get_shader_parameter("neon") == neon,
							"The aerial wave follows a landing and uses its selected style for " + context)
						check(lab._tool_slam_material.get_shader_parameter("stone_receiver") == raised,
							"The aerial rim uses the sampled surface for " + context)
						if raised or overhang:
							var wave_y := cap.to_local(ring.global_position).y
							check(absf(wave_y - half.y - lab.GROUND_SLAM_HEIGHT) < 0.002
								and ring.global_basis.y.is_equal_approx(cap.global_basis.y.normalized())
								and lab._tool_slam_material.get_shader_parameter("clip_count") > 0,
								"The aerial wave stays flat on the cap and is clipped at its edge for " + context)
						if raised:
							check(lab._tool_slam_receiver_id == receiver.get_instance_id(),
								"The stone cap still owns its aerial wave for " + context)
					was_visible = ring.visible
				check(landings.size() == 1 and starts == 1, "Exactly one aerial shockwave for " + context)
				if grass != null:
					check(grass_bent and grass._slam_rim == Vector2.ZERO,
						"The grass follows the visible aerial ring and recovers after it fades for " + context)
				if overhang and landings.size() == 1:
					check(cap.to_local(landings[0]).x > half.x, "The capsule lands over the edge for " + context)
				print("AERIAL_SHOCKWAVE ", context, " landings=", landings.size(), " waves=", starts,
					" radius_and_life=", measured.get(slot, Vector2.ZERO))
			if fixture == "grass" and measured.size() == melee_weapons.size():
				var basic: Vector2 = measured[lab.Weapon.BASIC_GAUNTLETS]
				var sword: Vector2 = measured[lab.Weapon.SWORD]
				var axe: Vector2 = measured[lab.Weapon.AXE]
				var curved: Vector2 = measured[lab.Weapon.CURVED_GREATSWORD]
				check(basic.y < sword.y and sword.y < axe.y and axe.y < curved.y,
					"Light and heavy aerial strikes have distinct lifetimes (Neon: %s)" % neon)
				check(axe.x > sword.x * 1.20 and curved.x > axe.x,
					"Heavy blades produce a broader ring than the Sword (Neon: %s)" % neon)
	lab.reset_player()
	lab._select_arena_layout(0)


func check_layers(lab, neon: bool) -> void:
	var ribbon := lab.player.effects.ribbon.material_override as ShaderMaterial
	check(lab.player.effects.neon_combat == neon and ribbon.get_shader_parameter("neon") == neon,
		"The blade glow and thrust follow the selected style")
	var sample := {"base": Vector3.ZERO, "tip": Vector3.FORWARD, "tip_u": 1.0}
	var wide_tip: Vector3 = lab.player.effects.displayed_ribbon_tip(sample)
	check(is_equal_approx(wide_tip.length(), 1.75 if neon else 1.0), "The Neon glow widens the rendered slash")
	sample.tip_u = 0.5
	check(lab.player.effects.displayed_ribbon_tip(sample) == sample.tip, "A clipped blade sample retains its covered edge")
	check(lab._ground_spark_material.get_shader_parameter("neon") == neon,
		"Air and blade spark billboards follow the selected style")
	if lab._contact_sparks != null:
		check(lab._contact_sparks.neon_combat == neon and lab._contact_sparks._streaks.instance_count == 45,
			"Melee keeps its existing spark budget when changing style")
	for weapon in [lab._crossbow, lab._bow]:
		if weapon == null:
			continue
		check(weapon.neon_combat == neon, "Bow and Crossbow trails follow the selected style")
		if weapon.impact_sparks != null:
			check(weapon.impact_sparks.neon_combat == neon, "Projectile impacts follow the selected style")

func check_palette_dispatch(lab) -> void:
	for tick in 12:
		await physics_frame
	var ribbon := lab.player.effects.ribbon.material_override as ShaderMaterial
	lab._select_weapon(lab.Weapon.SWORD)
	check(lab._equipped_weapon == lab.Weapon.SWORD, "Sword fixture equips")
	check(ribbon.get_shader_parameter(&"neon_palette") == 1, "Sword ribbon uses the warm blade palette")
	var sparks = lab._contact_sparks
	if sparks != null:
		sparks.clear()
		sparks.queue_contact(Vector3.UP, Vector3.FORWARD, 1.0)
	lab._select_weapon(lab.Weapon.SHOVEL)
	check(lab._equipped_weapon == lab.Weapon.SHOVEL, "Shovel fixture equips")
	check(ribbon.get_shader_parameter(&"neon_palette") == 3, "Shovel ribbon uses the tool palette")
	if sparks != null:
		sparks._process(0.0)
		check(sparks._streaks.visible_instance_count > 0
			and sparks._particles[0].burst_core and sparks._particles[0].neon_palette == 1,
			"A queued Sword hit keeps its own palette after switching to Shovel")
	lab._show_tool_slam_ring(Vector3(0, 0, 2), "grass", lab.player.effects.clock)
	var wave_material: ShaderMaterial = lab._next_tool_slam.get("material", lab._tool_slam_material)
	check(wave_material.get_shader_parameter(&"neon_palette") == 3,
		"The impact wave takes the current tool palette")
	lab._select_weapon(lab.Weapon.CROSS_POLLINATOR)
	lab._select_weapon(lab.Weapon.BOW)
	check(lab._bow != null and lab._crossbow != null, "Both ranged fixtures load")
	if lab._bow != null and lab._crossbow != null:
		var bow_trail := lab._bow._trail_renderer.material_override as ShaderMaterial
		var crossbow_trail := lab._crossbow._trail_renderer.material_override as ShaderMaterial
		check(bow_trail.get_shader_parameter(&"neon_palette") == 4
			and crossbow_trail.get_shader_parameter(&"neon_palette") == 0,
			"Bow and Cross Pollinator have distinct neon trails")

func check_body_flash_style(lab, menu: OptionButton) -> void:
	var group = lab.get_node("Zombies")
	var effects := lab.get_node("CombatEffects") as Node3D
	check(group.spawn(lab.player, Basis.IDENTITY, effects), "The Neon adult fixture spawns")
	if group.get_child_count() != 1:
		return
	var adult = group.get_child(0)
	adult.show_hit_flash(1.0)
	var skin: ShaderMaterial = adult._mesh.material_override
	check(skin.get_shader_parameter(&"neon_surface_flash") == true,
		"An active adult flash uses the texture-preserving Neon shading")

	menu.select(menu.get_item_index(0))
	menu.item_selected.emit(menu.selected)
	check(adult._mesh.material_override == skin and skin.get_shader_parameter(&"neon_surface_flash") == false,
		"Changing style updates the same active material")
	check(group.spawn(lab.player, Basis.IDENTITY, effects, false, true), "The Original baby fixture spawns")
	if group.get_child_count() != 2:
		return
	var baby = group.get_child(1)
	baby.show_hit_flash(0.68)
	var baby_skin: ShaderMaterial = baby._mesh.material_override
	check(baby_skin.get_shader_parameter(&"neon_surface_flash") == false,
		"The newly loaded baby skin inherits the current style")
	menu.select(menu.get_item_index(1))
	menu.item_selected.emit(menu.selected)
	check(skin.get_shader_parameter(&"neon_surface_flash") == true
		and baby_skin.get_shader_parameter(&"neon_surface_flash") == true,
		"Restoring Neon updates both prepared skins")
	check(adult._flash_peak == 1.0 and baby._flash_peak == 0.68,
		"Switching look preserves the direct and splash peaks")

func check_spark_fan(lab) -> void:
	var early := Fan.span(0.0, 0.21, Fan.MAX_REACH, 0.08)
	var peak := Fan.span(0.045, 0.21, Fan.MAX_REACH, 0.08)
	var late := Fan.span(0.115, 0.21, Fan.MAX_REACH, 0.08)
	check(is_zero_approx(early.x - early.y * 0.5) and peak.y > early.y * 2.0,
		"The leader starts on the contact and stretches during takeoff")
	check(late.y < peak.y * 0.5 and late.x - late.y * 0.5 > peak.x + peak.y * 0.5,
		"The ember separates from the opening flare before fading")
	var sparks = lab._contact_sparks
	if sparks == null:
		check(false, "Contact sparks are available")
		return
	var saved_state: int = sparks._random.state
	var saved_slot: int = sparks._next
	var saved_budget: float = float(sparks._contact_budget) / sparks.CONTACTS_PER_FRAME
	var axis: Vector3 = lab.camera.global_basis.x
	for budget in [0.6, 0.8, 1.0]:
		sparks.clear()
		sparks.set_budget_scale(budget)
		sparks.queue_contact(Vector3.UP, axis, 1.0)
		sparks._process(0.0)
		var forward := 0
		var back := 0
		for spark in sparks._particles:
			if spark.age < spark.lifetime:
				forward += int(spark.fan_ray.dot(axis) > 0.0)
				back += int(spark.fan_ray.dot(axis) < 0.0)
		check(forward > back and back > 0 and sparks._streaks.visible_instance_count == ceili(9 * budget),
			"A direct hit retains the asymmetric fan within each quality budget")
		sparks.clear()
		sparks.queue_contact(Vector3.UP, axis, 1.0, -1.0, Vector3.ZERO, false, true)
		sparks._process(0.0)
		check(sparks._particles.all(func(s): return s.age >= s.lifetime or s.fan_ray.is_zero_approx()),
			"Reused slots do not spread direct streaks to splash targets")
	sparks.clear()
	sparks._random.state = saved_state
	sparks.set_budget_scale(saved_budget)
	sparks._next = saved_slot

func check_projectile_contact_glints(lab) -> void:
	var point := Vector3(0, 1, 2)
	var capsule := ProjectileImpact.ContactCapsule.new(point + Vector3.BACK * 0.4, Vector2(0.4, 0.5))
	var has_renderer := DisplayServer.get_name() != "headless"
	for weapon in [lab._bow, lab._crossbow]:
		if weapon == null or weapon.impact_sparks == null:
			check(false, "The projectile fixture loads its impact batch")
			continue
		var sparks: ProjectileImpact = weapon.impact_sparks
		var material := sparks.multimesh.mesh.material as ShaderMaterial
		var palette: int = material.get_shader_parameter(&"neon_palette")
		var batch := sparks.multimesh
		sparks.clear()
		var seed := sparks._random.state
		var covered: bool = weapon == lab._crossbow
		var cover := {}
		if covered:
			cover.axes = PackedVector4Array([Vector4(1, 0, 0, 12), Vector4(0, 1, 0, 12), Vector4(0, 0, 1, 12)])
		sparks.burst(point, Vector3.BACK, Vector3.FORWARD, 0.0, false, false, cover, true, -1.0, {}, capsule)
		sparks.advance(0.0)
		var count := sparks._active_count
		var leaders := sparks._particles.filter(func(s):
			return s.age < s.lifetime and not s.fan_ray.is_zero_approx())
		check(leaders.size() >= 3 and leaders.size() < count and count <= 10,
			"Bow and crossbow each share their existing budget between the fan and free sparks")
		var contact_marks := sparks._particles.filter(func(spark):
			return spark.age < spark.lifetime and spark.glint_point.is_finite())
		check(contact_marks.size() == 1 and contact_marks[0].glint_point.is_equal_approx(point + Vector3.FORWARD * 0.003),
			"One existing ranged spark marks the living contact")
		if has_renderer:
			var contact_pose := batch.get_instance_transform(0)
			var contact := point + Vector3.FORWARD * 0.003
			var shown := sparks.to_global(contact_pose.origin)
			check(int(round(batch.get_instance_color(0).a * 255.0)) == (128 if covered else 254)
				and lab.camera.unproject_position(shown).distance_to(lab.camera.unproject_position(contact)) < 0.001
				and (not covered or shown.is_equal_approx(contact))
				and is_equal_approx(contact_pose.basis.x.length(), contact_pose.basis.y.length()),
				"The contact glint retains its cover slot and projected location")
		sparks.set_neon_style(false, palette)
		sparks.advance(0.0)
		check(sparks._active_count == count
			and (not has_renderer or is_equal_approx(batch.get_instance_color(0).a, 0.0 if covered else 1.0)),
			"Original impacts use the same number of regular sparks")
		var lengths: Array[float] = []
		for clearance in [0.6, 1.8, 2.9, 4.0]:
			sparks.clear()
			sparks._random.state = seed
			var post := {"nearest_distance_squared": clearance * clearance,
				"axes": PackedVector4Array([Vector4(1, 0, 0, -clearance - 1.0),
				Vector4(0, 1, 0, -1), Vector4(0, 0, 1, -2)])}
			sparks.burst(point, Vector3.BACK, Vector3.FORWARD, 0.0, false, false,
				post if clearance < 3.0 else {}, true, -1.0, {}, capsule)
			var longest := 0.0
			for spark in sparks._particles:
				if spark.age < spark.lifetime:
					longest = maxf(longest, spark.fan_ray.length())
			lengths.append(longest)
		check(lengths[0] < lengths[1] and lengths[1] < lengths[2] and is_equal_approx(lengths[2], lengths[3]),
			"Arrow sparks ease out of tight cover without a jump at the query boundary")
		sparks.clear()
		sparks._random.state = seed
		sparks.set_neon_style(true, palette)
		sparks.burst(point, Vector3.BACK, Vector3.FORWARD, 0.0, true, false, {}, true)
		sparks.advance(0.0)
		check(sparks._active_count == count and not sparks._particles[0].glint_point.is_finite()
			and (not has_renderer or is_equal_approx(batch.get_instance_color(0).a, 1.0)),
			"Terrain retains the regular directional burst")
		sparks.clear()

func check_streak_width_at_far_zoom(lab) -> void:
	var sparks = lab._contact_sparks
	if sparks == null:
		check(false, "Contact sparks are available for the zoom fixture")
		return
	var previous_size := root.size
	var previous_scale := root.scaling_3d_scale
	var previous_zoom: float = lab.camera.size
	root.size = Vector2i(640, 360)
	root.scaling_3d_scale = 0.75
	lab.camera.size = 30.0
	sparks.clear()
	sparks.queue_contact(Vector3.UP, Vector3.FORWARD, 1.0)
	sparks._process(0.0)
	var batch: MultiMesh = sparks._streaks
	check(batch.visible_instance_count > 1, "The zoom fixture emits a contact core and streaks")
	for spark in sparks._particles:
		if spark.age < spark.lifetime and not spark.burst_core:
			spark.age = spark.lifetime * 0.85
	sparks._process(0.0)
	var minimum_far := INF
	for slot in range(1, batch.visible_instance_count):
		minimum_far = minf(minimum_far, batch.get_instance_transform(slot).basis.x.length())
	check(minimum_far >= 0.115, "Small-window Neon streaks retain a readable width at far zoom")
	var core_at_far := batch.get_instance_transform(0)
	var far_custom := batch.get_instance_custom_data(0)
	check(core_at_far.basis.x.length() >= 0.83,
		"The first-frame impact core remains readable at far zoom")
	lab.camera.size = 4.5
	sparks._process(0.0)
	var core_at_near := batch.get_instance_transform(0)
	check(is_equal_approx(core_at_near.basis.x.length(), 0.86 * 0.62),
		"The close camera keeps the authored impact pulse")
	lab.camera.size = 30.0
	var far_screen: Vector2 = lab.camera.unproject_position(sparks.to_global(core_at_far.origin))
	var contact_screen: Vector2 = lab.camera.unproject_position(sparks.to_global(core_at_near.origin))
	check(far_screen.distance_to(contact_screen) < 0.001
		and is_equal_approx(core_at_far.origin.distance_to(core_at_near.origin), 0.24),
		"At far zoom the open contact can lift along the view axis without drifting on screen")
	check((core_at_far.origin - Vector3(far_custom.r, far_custom.g, far_custom.b)).is_equal_approx(core_at_near.origin),
		"The spark occlusion origin stays at the physical contact")
	sparks.set_wall_boxes(PackedVector4Array([Vector4(1, 0, 0, 12), Vector4(0, 1, 0, 12), Vector4(0, 0, 1, 12)]))
	sparks._process(0.0)
	check(batch.get_instance_transform(0).origin.is_equal_approx(core_at_near.origin),
		"With nearby cover the far core uses its physical contact depth")
	sparks.set_wall_boxes(PackedVector4Array())
	root.scaling_3d_scale = 0.25
	sparks._process(0.0)
	var capped := batch.get_instance_transform(0)
	check(is_equal_approx(capped.basis.x.length(), 1.10), "The far glow caps its world size at low resolution")
	check(batch.custom_aabb.has_point(capped * Vector3(0.5, 0.5, 0))
		and batch.custom_aabb.has_point(capped * Vector3(-0.5, -0.5, 0)),
		"The culling bounds include the boosted glow")
	sparks.clear()
	lab.camera.size = previous_zoom
	root.scaling_3d_scale = previous_scale
	root.size = previous_size

func check_rounded_slash(lab) -> void:
	var effects = lab.player.effects
	effects.clear_blade_trail()
	for direction in [Vector3.RIGHT, Vector3.BACK]:
		effects.samples.append({"base": Vector3.ZERO, "tip": direction, "tip_u": 1.0,
			"time": effects.clock - 0.01, "lifetime": 0.14, "section": 1, "opacity_scale": 1.0,
			"tint": Color(0.43, 0.5, 0.6), "edge_tint": Color(0.43, 0.6, 0.7),
			"cover_origin": Vector2.ZERO, "thrust_glint_started": INF})
	effects.present()
	var data: Array = effects.ribbon.mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var uvs: PackedVector2Array = data[Mesh.ARRAY_TEX_UV]
	var distances: PackedVector2Array = data[Mesh.ARRAY_TEX_UV2]
	var curved_tip := Vector3(1, 0, 1).normalized() * 1.75
	check(vertices.size() > 12,
		"A clear Neon slash has geometry between the two blade samples")
	var on_arc := false
	var start_cap := false
	var end_cap := false
	var first_angle := INF
	var first_cap_distance := 0.0
	var one_profile := true
	var outer_angles := PackedFloat32Array()
	for i in vertices.size():
		var point := vertices[i]
		var distance := distances[i]
		on_arc = on_arc or (point.distance_to(curved_tip) < 0.003 and minf(distance.x, distance.y) >= 1.0)
		start_cap = start_cap or (point.is_equal_approx(Vector3.RIGHT * 1.75) and distance.x == 0.0 and distance.y >= 1.0)
		end_cap = end_cap or (point.is_equal_approx(Vector3.BACK * 1.75) and distance.y == 0.0 and distance.x >= 1.0)
		if uvs[i].x == 1.0:
			var angle := atan2(point.z, point.x)
			outer_angles.append(angle)
			if angle > 0.0 and angle < first_angle:
				first_angle = angle
				first_cap_distance = distance.x
		one_profile = one_profile and uvs[i].y >= 2.0 and (uvs[i].x == 0.0 or uvs[i].x == 1.0)
	outer_angles.sort()
	var max_angle := 0.0
	for i in range(1, outer_angles.size()):
		max_angle = maxf(max_angle, outer_angles[i] - outer_angles[i - 1])
	check(not outer_angles.is_empty() and max_angle <= deg_to_rad(5.01),
		"A 90 degree sweep has no long straight facets on its outer edge")
	check(on_arc, "The midpoint follows the arc instead of cutting the inside chord")
	check(start_cap and end_cap and one_profile,
		"One Neon strip supplies independent distances for the shader to round both ends")
	var expected_distance := 0.64 * 2.0 * sin(first_angle * 0.5) / 0.20
	check(is_equal_approx(first_cap_distance, expected_distance), "The Neon cap radius is measured along the rendered arc")
	check(distances[0].y > 2.0, "The shader receives unclamped end distances for interpolation")

	effects.ribbon_has_cover = true
	effects.present()
	var covered: PackedVector3Array = effects.ribbon.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	effects.neon_combat = false
	effects.present()
	var original: PackedVector3Array = effects.ribbon.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	check(covered == original and original.size() == 12, "Cover keeps the exact original clipped geometry")
	effects.neon_combat = true
	lab.player.presented_blade_bounds = AABB(Vector3(-3, -1, -3), Vector3(6, 2, 6))
	lab.player.presented_blade_boxes.assign([{"transform": Transform3D(Basis.IDENTITY, Vector3(-1, 0, -1)),
		"size": Vector3(0.25, 1, 0.25)}])
	effects.present()
	var near_clear: PackedVector3Array = effects.ribbon.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	check(near_clear == vertices, "A box behind the swing preserves the full rounded glow")

	var rotated := Transform3D(Basis(Vector3.UP, PI * 0.25), Vector3(-0.25, 0, -0.25))
	lab.player.presented_blade_boxes[0] = {"transform": rotated, "size": Vector3(1.45, 1.0, 0.12)}
	effects.present()
	var rotated_clear: PackedVector3Array = effects.ribbon.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	check(rotated_clear == vertices, "The empty corner of a rotated post's world bounds preserves the rounded glow")

	lab.player.presented_blade_boxes[0].transform.origin = Vector3(0.75, 0, 0.75)
	effects.present()
	var near_blocked: PackedVector3Array = effects.ribbon.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	check(near_blocked == original, "A box in the interpolated swing keeps the original clipped geometry")

	lab.player.presented_blade_boxes[0].transform.origin = Vector3(-1, 0, -1)
	lab.player.presented_blade_bounds = AABB(Vector3(-1.01, -1, -1.01), Vector3(2.2, 2, 2.2))
	effects.present()
	var outside_probe: PackedVector3Array = effects.ribbon.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	check(outside_probe == original, "Without complete coverage for the glow, use the clipped path")
	lab.player.presented_blade_boxes.clear()
	effects.neon_combat = true
	effects.ribbon_has_cover = false
	effects.clear_blade_trail()

func check_circular_slash(lab) -> void:
	var effects = lab.player.effects
	var endpoints := [Vector3(-1.5, 0, 0), Vector3(1.5, 0, 0)]
	for base in [endpoints[0], Vector3(-0.65, 0, 0.50), Vector3(0.30, 0, 0.48),
			Vector3(0.95, 0, 0.35), endpoints[1]]:
		effects.samples.append({"base": base, "tip": base + Vector3.UP, "tip_u": 1.0,
			"time": effects.clock - 0.01, "lifetime": 0.14, "section": 1, "opacity_scale": 1.0,
			"tint": Color.WHITE, "edge_tint": Color.WHITE, "cover_origin": Vector2.ZERO,
			"thrust_glint_started": INF})
	var original: Array = effects.samples.duplicate(true)
	effects.present()
	var vertices: PackedVector3Array = effects.ribbon.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var apex := 0.0
	for point in vertices:
		apex = maxf(apex, point.z)
	check(apex > 0.79 and apex < 0.86, "The visible sweep forms a deeper circular arc across the blade samples")
	var center_z := (apex * apex - 1.50 * 1.50) / (2.0 * maxf(apex, 0.001))
	var radius := apex - center_z
	var circle_error := 0.0
	for point in vertices:
		circle_error = maxf(circle_error, absf(Vector2(point.x, point.z - center_z).length() - radius))
	check(circle_error < 0.025, "The unobstructed sweep follows one smooth circle across the entire stroke")
	check(vertices.has(endpoints[0]) and vertices.has(endpoints[1]) and effects.samples == original,
		"Shaping a visible sweep leaves the recorded blade poses and both ends intact")
	effects.ribbon_has_cover = true
	lab.player.presented_blade_bounds = AABB(Vector3(-4, -4, -4), Vector3(8, 8, 8))
	lab.player.presented_blade_boxes.assign([{"transform": Transform3D(Basis.IDENTITY, Vector3(0, 0.6, 0.83)),
		"size": Vector3(0.3, 4, 0.10)}])
	effects.present()
	var covered: PackedVector3Array = effects.ribbon.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var covered_apex := 0.0
	for point in covered:
		covered_apex = maxf(covered_apex, point.z)
	check(covered_apex <= 0.501, "Cover at the deeper arc's edge keeps the original clear blade path")
	lab.player.presented_blade_boxes.clear()
	effects.ribbon_has_cover = false
	effects.clear_blade_trail()

func check_rounded_slash_join(lab) -> void:
	var effects = lab.player.effects
	for base in [Vector3.LEFT, Vector3.BACK, Vector3.RIGHT]:
		effects.samples.append({"base": base, "tip": base + Vector3.UP, "tip_u": 1.0,
			"time": effects.clock - 0.01, "lifetime": 0.14, "section": 1, "opacity_scale": 1.0,
			"tint": Color.WHITE, "edge_tint": Color.WHITE, "cover_origin": Vector2.ZERO,
			"thrust_glint_started": INF})
	effects.present()
	var vertices: PackedVector3Array = effects.ribbon.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var apex := 0.0
	for point in vertices:
		apex = maxf(apex, point.z)
	check(is_equal_approx(apex, 0.75), "Two angular spans meet in a rounded join")
	check(vertices.has(Vector3.LEFT + Vector3.UP * 1.75)
		and vertices.has(Vector3.RIGHT + Vector3.UP * 1.75),
		"Rounding the join keeps both endpoints attached to the blade poses")
	effects.ribbon_has_cover = true
	lab.player.presented_blade_bounds = AABB(Vector3(-4, -4, -4), Vector3(8, 8, 8))
	lab.player.presented_blade_boxes.assign([{"transform": Transform3D(Basis.IDENTITY, Vector3(0, 0, -2)),
		"size": Vector3(0.3, 4, 0.3)}])
	effects.present()
	var clear_with_box: PackedVector3Array = effects.ribbon.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	check(clear_with_box == vertices, "A nearby box outside the complete slash keeps the rounded join")
	lab.player.presented_blade_boxes[0].transform.origin = Vector3(0, 0.6, 0.8)
	effects.present()
	var blocked: PackedVector2Array = effects.ribbon.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]
	check(blocked.size() > 0 and blocked[0].y < 2.0,
		"A box across the join routes those spans through the fragment occlusion")
	lab.player.presented_blade_boxes.clear()
	effects.ribbon_has_cover = false
	effects.clear_blade_trail()

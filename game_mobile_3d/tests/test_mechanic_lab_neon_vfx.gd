extends SceneTree

const LAB := preload("res://scenes/dev/MechanicLab.tscn")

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
	await check_palette_dispatch(lab)
	print("LAB_NEON_VFX failures=", failures)
	lab.free()
	quit(0 if failures.is_empty() else 1)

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
	check(lab._tool_slam_material.get_shader_parameter("neon") == neon, "The shockwave uses the selected style")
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

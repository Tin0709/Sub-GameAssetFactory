extends SceneTree

const Lab := preload("res://scenes/dev/MechanicLab.tscn")
const VALUES := [
	"RagdollTuning/Launch/Slider", "RagdollTuning/Gravity/Slider",
	"RagdollLifetime/Slider", "CameraShake/Slider", "Hitstop/Slider",
	"RagdollPhysicsPanel/Rows/Mass/Slider", "RagdollPhysicsPanel/Rows/Damping/Slider",
	"RagdollPhysicsPanel/Rows/JointSpan/Slider",
]

var failures: Array[String] = []
var folder := "user://mechanic_lab_preset_test_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)

func make_lab() -> Node3D:
	var lab := Lab.instantiate()
	lab.set("tuning_preset_directory", folder)
	root.add_child(lab)
	return lab

func select_action(lab: Node3D, index: int) -> void:
	var menu := (lab.get_node("HUD/TuningPresets") as MenuButton).get_popup()
	var event := InputEventKey.new()
	event.keycode = KEY_F8
	event.pressed = true
	menu.set_item_accelerator(index, KEY_F8)
	check(menu.activate_item_by_event(event), "Preset menu action %d can be activated" % index)
	menu.set_item_accelerator(index, KEY_NONE)

func set_values(lab: Node3D, values: Array, crowd: int, base_health: bool, animation_style: int, render_scale: int) -> void:
	for i in VALUES.size():
		(lab.get_node("HUD/" + VALUES[i]) as HSlider).value = values[i]
	var picker := lab.get_node("HUD/CrowdSpawnCount") as OptionButton
	picker.select(picker.get_item_index(crowd))
	var animation := lab.get_node("HUD/ZombieGait") as OptionButton
	animation.select(animation_style)
	animation.item_selected.emit(animation_style)
	var render := lab.get_node("HUD/RenderScale") as OptionButton
	if render.item_count > 0:
		var index := render.get_item_index(render_scale)
		render.select(index)
		render.item_selected.emit(index)
	lab.get_node("HUD/BaseZombieToggle").button_pressed = base_health

func values_match(lab: Node3D, values: Array, crowd: int, base_health: bool) -> bool:
	var group = lab.get_node("Zombies")
	for i in VALUES.size():
		if not is_equal_approx((lab.get_node("HUD/" + VALUES[i]) as HSlider).value, float(values[i])):
			return false
	return (is_equal_approx(group.ragdoll_launch_multiplier, values[0] / 100.0)
		and is_equal_approx(group.ragdoll_gravity_multiplier, values[1] / 100.0)
		and is_equal_approx(group.corpse_lifetime, values[2])
		and is_equal_approx(lab.get("_shake_intensity"), values[3] / 100.0)
		and is_equal_approx(lab.get("player").hitstop_seconds, values[4] / 1000.0)
		and is_equal_approx(group.ragdoll_mass_multiplier, values[5] / 100.0)
		and is_equal_approx(group.ragdoll_damping_multiplier, values[6] / 100.0)
		and is_equal_approx(group.ragdoll_joint_span_multiplier, values[7] / 100.0)
		and lab.get_node("HUD/SpawnCrowd").text == "Spawn %d zombie" % crowd
		and lab.get_node("HUD/BaseZombieToggle").button_pressed == base_health)

func select_frame_rate(lab: Node3D, fps: int) -> void:
	var picker := lab.get_node("HUD/FrameRate") as OptionButton
	var index := picker.get_item_index(fps)
	var popup := picker.get_popup()
	popup.set_item_accelerator(index, KEY_F7)
	var event := InputEventKey.new()
	event.keycode = KEY_F7
	event.pressed = true
	check(popup.activate_item_by_event(event), "The FPS mode can be selected through the menu")
	popup.set_item_accelerator(index, KEY_NONE)

func select_floor(lab: Node3D, index: int) -> void:
	var picker := lab.get_node("HUD/FloorSurface") as OptionButton
	picker.select(index)
	picker.item_selected.emit(index)

func run() -> void:
	check_live_simulation_pace()
	check_physics_catchup_lifecycle()
	var starting_cap := Engine.max_fps
	var physics_hz := Engine.physics_ticks_per_second
	Engine.max_fps = 75
	var lab := make_lab()
	var impact_opacity := lab.get_node_or_null("HUD/ImpactFxPanel/Rows/Opacity/Slider") as HSlider
	var impact_duration := lab.get_node_or_null("HUD/ImpactFxPanel/Rows/Duration/Slider") as HSlider
	var impact_rows := lab.get_node("HUD/ImpactFxPanel/Rows")
	var ribbon_opacity := impact_rows.get_node_or_null("RibbonOpacity/Slider") as HSlider
	var slam_opacity := impact_rows.get_node_or_null("SlamOpacity/Slider") as HSlider
	var slam_duration := impact_rows.get_node_or_null("SlamDuration/Slider") as HSlider
	if impact_opacity == null or impact_duration == null or ribbon_opacity == null or slam_opacity == null or slam_duration == null:
		printerr("FAIL The Lab has no independent controls for weapon trails and shockwaves")
		lab.free()
		Engine.max_fps = starting_cap
		quit(1)
		return
	var impact_button := lab.get_node("HUD/ImpactFxButton") as Button
	var audio_button := lab.get_node("HUD/AudioMixButton") as Button
	impact_button.button_pressed = true
	check(lab.get_node("HUD/ImpactFxPanel").visible, "The new button opens the impact controls")
	audio_button.button_pressed = true
	check(not lab.get_node("HUD/ImpactFxPanel").visible and lab.get_node("HUD/AudioMixPanel").visible,
		"Opening the audio controls closes the overlapping impact panel")
	audio_button.button_pressed = false
	var frame_rate := lab.get_node_or_null("HUD/FrameRate") as OptionButton
	if frame_rate == null:
		printerr("FAIL The Lab has no FPS mode selector")
		Engine.max_fps = starting_cap
		quit(1)
		return
	check(frame_rate.get_selected_id() == 0 and Engine.max_fps == 75,
		"Entering the Lab inherits the app's render cap")
	var menu := lab.get_node_or_null("HUD/TuningPresets") as MenuButton
	if menu == null:
		printerr("The Lab has no preset menu")
		quit(1)
		return
	var a := [450.0, 275.0, 2.4, 30.0, 45.0, 200.0, 25.0, 150.0]
	var b := [85.0, 1000.0, 4.5, 0.0, 20.0, 50.0, 200.0, 75.0]
	var default_animation: int = lab.get_node("HUD/ZombieGait").selected
	var a_animation := 0
	var b_animation := default_animation
	set_values(lab, a, 150, true, a_animation, 75)
	select_frame_rate(lab, 30)
	check(Engine.max_fps == 30 and Engine.physics_ticks_per_second == physics_hz,
		"30 FPS caps rendering without changing the physics tick rate")
	var mix_weapon := lab.get_node("HUD/AudioMixPanel/Rows/Weapon/Slider") as HSlider
	mix_weapon.value = 35.0
	var quality := lab.get_node("HUD/ImpactFxPanel/Rows/ContactSparkQuality") as OptionButton
	impact_opacity.value = 35.0
	impact_duration.value = 150.0
	ribbon_opacity.value = 25.0
	slam_opacity.value = 0.0
	slam_duration.value = 150.0
	var low_index := quality.get_item_index(1)
	check(low_index >= 0, "The previously saved reduced budget ID is still available")
	quality.select(low_index)
	quality.item_selected.emit(low_index)
	select_floor(lab, 1)
	lab.get_node("HUD/CrowdComposition").select(1)
	var cover := lab.get_node("HUD/ImpactFxPanel/Rows/PlayerCover") as OptionButton
	check(cover.get_selected_id() == 1 and lab.get_node("Zombies").player_cover_enabled, "Cover starts enabled")
	cover.select(cover.get_item_index(0))
	cover.item_selected.emit(cover.selected)
	check(not lab.get_node("Zombies").player_cover_enabled, "Cover switches off live")
	var wall_slider := "HUD/AudioMixPanel/Rows/WallReturn/Slider"
	lab.get_node(wall_slider).value = 35
	select_action(lab, 0)
	set_values(lab, b, 25, false, b_animation, 85)
	select_frame_rate(lab, 60)
	check(Engine.max_fps == 60 and Engine.physics_ticks_per_second == physics_hz,
		"60 FPS caps rendering without changing the physics tick rate")
	mix_weapon.value = 100.0
	impact_opacity.value = 85.0
	impact_duration.value = 65.0
	ribbon_opacity.value = 80.0
	slam_opacity.value = 40.0
	slam_duration.value = 75.0
	var balanced_index := quality.get_item_index(2)
	check(balanced_index >= 0, "The balanced spark budget has its own saved ID")
	if balanced_index >= 0:
		quality.select(balanced_index)
		quality.item_selected.emit(balanced_index)
	select_floor(lab, 2)
	lab.get_node("HUD/CrowdComposition").select(0)
	select_action(lab, 2)
	lab.free()
	check(Engine.max_fps == 75, "Leaving the Lab restores the app cap")
	lab = make_lab()
	var baseline := [100.0, 100.0, 1.2, 100.0, 0.0, 100.0, 100.0, 100.0]
	check(values_match(lab, baseline, 100, false), "The Lab starts with its normal settings")
	select_action(lab, 1)
	check(lab.get_node(wall_slider).value == 35 and is_equal_approx(lab.get("_combat_audio").reflections._level, 0.35),
		"Restoring A updates the wall reflection slider and gain")
	check(not lab.get_node("Zombies").player_cover_enabled, "Slot A restores disabled cover after reopening")
	check(Engine.max_fps == 30, "Loading A restores 30 FPS")
	check(values_match(lab, a, 150, true), "Slot A restores sliders, crowd count and live values after reopening")
	check(lab.get_node("HUD/CrowdComposition").get_selected_id() == 1, "Loading A restores the mixed crowd")
	check(lab.get_node("HUD/AudioMixPanel/Rows/Weapon/Slider").value == 35.0, "Loading A restores the weapon mix")
	check(lab.get_node("HUD/ImpactFxPanel/Rows/ContactSparkQuality").get_selected_id() == 1,
		"Loading A restores reduced contact sparks by the existing preset ID")
	check_impact_values(lab, 35.0, 150.0)
	check_weapon_vfx_values(lab, 25.0, 0.0, 150.0)
	check(lab.get_node("HUD/FloorSurface").selected == 1 and lab.get("_floor_surface") == "dirt",
		"Loading A restores the dirt stage and its contact material")
	check(lab.get_node("HUD/ZombieGait").selected == a_animation,
		"Loading A restores the selected zombie animation")
	if lab.get_node("HUD/RenderScale").item_count > 0:
		check(is_equal_approx(root.scaling_3d_scale, 0.75), "Loading A applies its 3D render scale")
	select_action(lab, 3)
	check(Engine.max_fps == 60, "Loading B restores 60 FPS")
	check(values_match(lab, b, 25, false), "Slot B restores a distinct configuration")
	check(lab.get_node("HUD/CrowdComposition").get_selected_id() == 0, "Loading B restores adults only")
	check(lab.get_node("HUD/AudioMixPanel/Rows/Weapon/Slider").value == 100.0, "Loading B restores full weapon level")
	check(lab.get_node("HUD/ImpactFxPanel/Rows/ContactSparkQuality").get_selected_id() == 2, "Loading B restores the balanced spark budget")
	check_impact_values(lab, 85.0, 65.0)
	check_weapon_vfx_values(lab, 80.0, 40.0, 75.0)
	check(lab.get_node("HUD/FloorSurface").selected == 2 and lab.get("_floor_surface") == "stone",
		"Loading B restores the stone stage and its contact material")
	check(lab.get_node("HUD/ZombieGait").selected == b_animation,
		"Loading B restores its zombie animation")
	if lab.get_node("HUD/RenderScale").item_count > 0:
		check(is_equal_approx(root.scaling_3d_scale, 0.85), "Loading B applies its 3D render scale")
	select_action(lab, 4)
	check(lab.get_node(wall_slider).value == 100 and lab.get("_combat_audio").reflections._level == 1.0,
		"Defaults restore authored wall gain")
	check(lab.get_node("Zombies").player_cover_enabled, "Defaults restore cover")
	check(Engine.max_fps == 75, "Restoring defaults inherits the app's cap")
	check(values_match(lab, baseline, 100, false), "Restoring defaults updates the HUD and runtime together")
	check(lab.get_node("HUD/CrowdComposition").get_selected_id() == 0, "Defaults restore adults only")
	check_weapon_vfx_values(lab, 100.0, 100.0, 100.0)
	check(lab.get_node("HUD/ImpactFxPanel/Rows/ContactSparkQuality").get_selected_id() == 0,
		"Defaults restore the full spark budget")
	select_action(lab, 1)
	check(values_match(lab, a, 150, true), "Restoring defaults preserves a saved slot")
	set_values(lab, b, 25, false, b_animation, 85)
	select_action(lab, 0)
	select_action(lab, 4)
	select_action(lab, 1)
	check(values_match(lab, b, 25, false), "Saving over slot A replaces the old settings")
	var invalid := ConfigFile.new()
	invalid.set_value("preset", "settings", "invalid")
	invalid.save(folder.path_join("b.cfg"))
	select_action(lab, 3)
	check(values_match(lab, b, 25, false), "Invalid stored settings leave the live configuration intact")
	var floor_picker := lab.get_node("HUD/FloorSurface") as OptionButton
	select_floor(lab, 2)
	floor_picker.set_item_disabled(1, true)
	invalid.set_value("preset", "settings", {"launch": 900.0, "floor_surface": 1})
	invalid.save(folder.path_join("b.cfg"))
	select_action(lab, 3)
	check(values_match(lab, b, 25, false) and floor_picker.selected == 2,
		"An unavailable saved surface prevents a partial load into the live Lab")
	floor_picker.set_item_disabled(1, false)
	check(not lab.get_node("HUD/CombatAudioToggle").button_pressed, "Preset actions keep the session silent")
	var old_preset := ConfigFile.new()
	old_preset.set_value("preset", "settings", {"launch": 100.0, "render_scale": -1})
	old_preset.save(folder.path_join("b.cfg"))
	select_frame_rate(lab, 60)
	var render_picker := lab.get_node("HUD/RenderScale") as OptionButton
	if render_picker.item_count > 0:
		var render_index := render_picker.get_item_index(75)
		render_picker.select(render_index)
		render_picker.item_selected.emit(render_index)
	check(lab._select_arena_layout(3) and lab.player.auto_step_enabled, "The live Lab starts on the step arena")
	select_action(lab, 3)
	check(Engine.max_fps == 75, "Loading a preset saved before the FPS control inherits the app cap")
	check(render_picker.item_count == 0 or render_picker.get_selected_id() == 0,
		"Presets saved without render scaling restore the local renderer's default")
	check(lab.get_node("ArenaFixtures").get_child_count() == 0 and not lab.player.auto_step_enabled,
		"Loading a preset without an arena restores the default open floor")
	check(values_match(lab, baseline, 100, false), "Older presets use reference physics values for the added controls")
	check(lab.get_node("HUD/CrowdComposition").get_selected_id() == 0, "Older presets use the default adult crowd")
	check_impact_values(lab, 100.0, 100.0)
	check_weapon_vfx_values(lab, 100.0, 100.0, 100.0)
	check(lab.get_node("HUD/FloorSurface").selected == 0 and lab.get("_floor_surface") == "grass",
		"Older presets use the default grass stage")
	select_frame_rate(lab, 30)
	Engine.max_fps = 45
	lab.free()
	check(Engine.max_fps == 45, "Leaving a Lab preserves a newer external cap change")
	await check_bad_retry_fixture()
	await check_preset_trials()
	Engine.max_fps = starting_cap
	for file in ["a.cfg", "b.cfg"]:
		DirAccess.remove_absolute(folder.path_join(file))
	DirAccess.remove_absolute(folder)
	print("MECHANIC_LAB_PRESETS ", JSON.stringify({"failures": failures}))
	quit(int(not failures.is_empty()))


func check_live_simulation_pace() -> void:
	var pace := preload("res://scripts/mechanic_lab.gd").SimulationPace.new()
	check(pace.sample(0, 0, 60).is_empty(), "Start without a slowdown reading")
	for i in range(1, 5):
		check(pace.sample(i * 250000, i * 15, 60).is_empty(), "Full-rate simulation needs only FPS")
	check(pace.sample(2000000, 105, 60).is_empty(), "A single hitch is not sustained slowdown")
	check(pace.sample(3000000, 165, 60).is_empty(), "A normal second clears the pending warning")
	check(pace.sample(4000000, 210, 60).is_empty(), "Wait for a second slow sample")
	check(pace.sample(5000000, 255, 60) == " · Mô phỏng 75%", "Show real simulation speed during overload")
	check(pace.sample(6000000, 312, 60) == " · Mô phỏng 95%", "Avoid flicker during recovery")
	check(pace.sample(7000000, 372, 60).is_empty(), "Hide the warning on recovery")
	check(pace.sample(8000000, 402, 30).is_empty(), "Changing physics rate resets the window")
	check(pace.sample(9000000, 423, 30).is_empty() and pace.sample(10000000, 444, 30) == " · Mô phỏng 70%",
		"Use the configured physics rate")
	check(pace.sample(13000000, 445, 30).is_empty(), "Resuming after a pause clears stale warnings")

func check_physics_catchup_lifecycle() -> void:
	var starting_steps := Engine.max_physics_steps_per_frame
	var physics_rate := Engine.physics_ticks_per_second
	var limit_at_30 := ceili(float(physics_rate) / 30.0) + 1
	var app_steps := limit_at_30 + 3
	Engine.max_physics_steps_per_frame = app_steps
	var lab := make_lab()
	check(Engine.max_physics_steps_per_frame == app_steps,
		"The Lab inherits the physics step limit in the app mode")
	select_frame_rate(lab, 30)
	check(Engine.max_physics_steps_per_frame == limit_at_30 and Engine.physics_ticks_per_second == physics_rate,
		"The 30 FPS mode allows one catch-up step without changing the physics rate")
	select_frame_rate(lab, 60)
	check(Engine.max_physics_steps_per_frame == app_steps,
		"Switching from 30 to 60 FPS restores the app's physics step limit")
	var group := lab.get_node("Zombies")
	for i in lab.LabZombie.CROWD_RETRY_MIN_ZOMBIES - 1:
		group.add_child(Node.new())
	check(Engine.max_physics_steps_per_frame == app_steps, "Small groups retain normal catch-up at 60 FPS")
	group.add_child(Node.new())
	check(Engine.max_physics_steps_per_frame == limit_at_30 and Engine.physics_ticks_per_second == physics_rate,
		"Large waves at 60 FPS bound catch-up without changing the physics clock")
	group.get_child(-1).free()
	check(Engine.max_physics_steps_per_frame == app_steps, "An emptying wave restores the original budget")
	select_frame_rate(lab, 0)
	group.add_child(Node.new())
	check(Engine.max_physics_steps_per_frame == app_steps, "The app mode owns its own catch-up limit")
	select_frame_rate(lab, 60)
	check(Engine.max_physics_steps_per_frame == limit_at_30, "Selecting 60 FPS detects an existing crowd")
	Engine.max_physics_steps_per_frame = app_steps + 1
	group.add_child(Node.new())
	group.get_child(-1).free()
	group.get_child(-1).free()
	check(Engine.max_physics_steps_per_frame == app_steps + 1, "Crowd changes respect external overrides")
	Engine.max_physics_steps_per_frame = app_steps
	select_frame_rate(lab, 30)
	select_frame_rate(lab, 0)
	check(Engine.max_physics_steps_per_frame == app_steps,
		"Switching back to app FPS restores the app's physics step limit")
	select_frame_rate(lab, 30)
	lab.free()
	check(Engine.max_physics_steps_per_frame == app_steps,
		"Leaving the Lab restores the physics step limit from before the override")
	Engine.max_physics_steps_per_frame = limit_at_30 - 1
	lab = make_lab()
	select_frame_rate(lab, 30)
	check(Engine.max_physics_steps_per_frame == limit_at_30 - 1,
		"The 30 FPS mode keeps a lower step limit set by the app")
	for i in lab.LabZombie.CROWD_RETRY_MIN_ZOMBIES:
		lab.get_node("Zombies").add_child(Node.new())
	select_frame_rate(lab, 60)
	check(Engine.max_physics_steps_per_frame == limit_at_30 - 1,
		"An existing crowd at 60 FPS also respects a lower application limit")
	Engine.max_physics_steps_per_frame = app_steps
	select_frame_rate(lab, 30)
	select_frame_rate(lab, 60)
	lab.free()
	check(Engine.max_physics_steps_per_frame == app_steps, "Leaving a crowded 60 FPS Lab restores the prior limit")
	lab = make_lab()
	select_frame_rate(lab, 30)
	Engine.max_physics_steps_per_frame = app_steps + 1
	lab.free()
	check(Engine.max_physics_steps_per_frame == app_steps + 1,
		"Leaving a Lab preserves a newer external physics step limit")
	Engine.max_physics_steps_per_frame = starting_steps


func check_bad_retry_fixture() -> void:
	var lab := make_lab()
	current_scene = lab
	lab._spawn_zombie()
	var skins := lab.get_node("HUD/PlayerSkin") as OptionButton
	for retired in [1, 2, 3]:
		check(lab._preset_skin_index({"skin": retired}) == skins.get_item_index(lab.PlayerSkin.MD2),
			"Retired skins fall back to MD2 without selecting a new character")
	check(lab._preset_skin_index({"skin": 4}) == skins.get_item_index(lab.PlayerSkin.JADE),
		"Jade's saved ID survives the menu reorder")
	for id in [lab.PlayerSkin.IVY, lab.PlayerSkin.REID]:
		var index := skins.get_item_index(id)
		check(index >= 0 and lab._preset_skin_index({"skin": id}) == index, "Skin preset ID %d" % id)
	var finn: int = lab.PlayerSkin.FINN
	skins.set_item_disabled(skins.get_item_index(finn), true)
	for fixture in [{"weapon": -1}, {"skin": -1}, {"skin": finn}, {"skin": "5"}, {"skin": 999}, "invalid", {"duffel": "false"},
			{"weapon": lab.Weapon.SLATE, "fire_mode": 1}, {"weapon": lab.Weapon.COPPER, "fire_mode": "burst"},
			{"weapon": lab.Weapon.SWORD, "fire_mode": "auto"}]:
		var config := ConfigFile.new()
		config.set_value("preset", "settings", {"crowd_count": 10})
		config.set_value("preset", "trial", fixture)
		config.save(folder.path_join("b.cfg"))
		select_action(lab, 6)
		await process_frame
		var retained := is_instance_valid(lab) and current_scene == lab
		check(retained and lab.get_node("Zombies").get_child_count() == 1,
			"Retrying a malformed fixture keeps the current Lab and crowd (%s)" % fixture)
		if not retained:
			await process_frame
			break
	if is_instance_valid(current_scene):
		current_scene.free()

func check_preset_trials() -> void:
	var lab := make_lab()
	current_scene = lab
	var popup := (lab.get_node("HUD/TuningPresets") as MenuButton).get_popup()
	if popup.item_count < 7:
		check(false, "The preset menu needs clean retry actions for both slots")
		lab.free()
		return
	for tick in 20:
		if lab.player.is_on_floor():
			break
		await physics_frame
	var weapon := lab.get_node("HUD/Weapon") as OptionButton
	var sword: int = lab.Weapon.SWORD
	weapon.select(sword)
	weapon.item_selected.emit(sword)
	check(lab._equipped_weapon == sword, "The test can choose a verified Sword")
	var skin := lab.get_node("HUD/PlayerSkin") as OptionButton
	var rowan: int = lab.PlayerSkin.ROWAN
	var rowan_index := skin.get_item_index(rowan)
	check(not skin.is_item_disabled(rowan_index), "The test can choose the local Rowan skin")
	skin.select(rowan_index)
	skin.item_selected.emit(rowan_index)
	set_values(lab, [450.0, 275.0, 1.2, 30.0, 0.0, 100.0, 100.0, 100.0], 10, true, 0, 75)
	lab.get_node("HUD/CrowdComposition").select(1)
	lab.showcase.set_hour(16.5)
	lab.camera.size = 12.0
	var bag := lab.get_node("HUD/PinkDuffel") as Button
	bag.button_pressed = true
	check(bag.button_pressed, "The trial equips the local duffel")
	select_action(lab, 0)
	bag.button_pressed = false
	select_action(lab, 1)
	check(not bag.button_pressed, "Loading tuning alone leaves the outfit alone")
	lab._spawn_zombie()
	check(lab.get_node("Zombies").get_child_count() == 1, "The old Lab has a zombie before retry")
	var bad_slot := ConfigFile.new()
	bad_slot.set_value("preset", "settings", "invalid")
	bad_slot.save(folder.path_join("b.cfg"))
	select_action(lab, 6)
	await process_frame
	check(current_scene == lab and lab.get_node("Zombies").get_child_count() == 1,
		"Retrying a corrupt slot leaves the existing round active")
	# Simulate moving the preset to a machine without the private mesh.
	var env_key := "MECHANIC_LAB_PLAYER_ASSET"
	var had_folder := OS.has_environment(env_key)
	var previous := OS.get_environment(env_key)
	OS.set_environment(env_key, ProjectSettings.globalize_path(folder))
	select_action(lab, 5)
	if had_folder:
		OS.set_environment(env_key, previous)
	else:
		OS.unset_environment(env_key)
	check(lab._preset_trial.is_empty() and lab.get_node("Zombies").get_child_count() == 1,
		"Missing bag prevents a restart before the old round is discarded")
	var first := await retry_trial(lab, 5)
	lab = current_scene
	check(not first.is_empty() and first.weapon == sword and first.actors.size() == 10 and first.babies == 2,
		"Retry A restores the saved weapon and starts a fresh mixed crowd")
	if not first.is_empty():
		check(first.hour == 16.5 and first.zoom == 12.0 and first.player_hp == 100 and first.living_enabled
			and not first.audio, "Retry A restores the view and releases a healthy player and active zombies in silence")
		var seen := {}
		for actor in first.actors:
			if not actor[2]:
				seen[actor[3]] = true
		check(seen.size() == 8 and not seen.has(""), "Eight distinct adult skins in the first mixed wave")
		var crowd := lab.get_node("Zombies")
		check(crowd._trial_skin_rng == null, "Manual spawns use the normal shuffle after retry")
		for i in 2:
			lab._spawn_zombie()
			var extra := crowd.get_child(-1)
			seen[extra._lab_skin.resource_name] = true
		check(seen.size() == 10, "Manual spawns finish the existing skin bag")
		check(first.worn and first.bag_active, "Retry A restores the worn duffel and its movement")
		check(first.skin == rowan and first.rowan_visible, "Retry A restores the saved Rowan appearance")
	var second := await retry_trial(lab, 5, true)
	check(not first.is_empty() and first == second, "Two retries of A start with identical transforms, HP and skins")
	lab = current_scene
	select_action(lab, 2)
	var matched := await retry_trial(lab, 6)
	check(not matched.is_empty() and matched.actors == first.actors, "Matching A/B settings replay the same lineup")
	lab = current_scene
	var previous_hour: float = lab.showcase.hour
	var previous_zoom: float = lab.camera.size
	send_view_input()
	check(lab.showcase.hour != previous_hour and lab.camera.size != previous_zoom,
		"Time and zoom controls work again as soon as the saved crowd is ready")
	var sabre: int = lab.Weapon.SABRE
	var md2: int = lab.PlayerSkin.MD2
	var old_slot := ConfigFile.new()
	old_slot.set_value("preset", "settings", {"launch": 200.0, "crowd_count": 1})
	old_slot.save(folder.path_join("b.cfg"))
	var old := await retry_trial(lab, 6)
	check(not old.is_empty() and old.actors.size() == 1 and old.weapon == sabre and old.launch == 2.0,
		"Retry B reads an older preset and uses the default weapon")
	if not old.is_empty():
		check(not old.worn and not old.bag_active, "Legacy preset starts without a duffel")
		check(old.skin == md2 and not old.rowan_visible, "Older presets use the default MD2 skin")
	lab = current_scene
	var slate: int = lab.Weapon.SLATE
	var picker := lab.get_node("HUD/Weapon") as OptionButton
	picker.select(slate)
	picker.item_selected.emit(slate)
	if lab.player.rifle != null:
		var gun = lab.player.rifle
		for i in gun.stats.modes.size():
			if gun.mode == "burst":
				break
			gun.cycle_mode()
		var saved_mode: String = gun.mode
		var saved_interval: float = gun.interval
		var composition := lab.get_node("HUD/CrowdComposition") as OptionButton
		composition.select(composition.get_item_index(lab.CrowdComposition.MOSSY))
		var count := lab.get_node("HUD/CrowdSpawnCount") as OptionButton
		count.select(count.get_item_index(10))
		lab.get_node("HUD/BaseZombieToggle").button_pressed = true
		gun.ammo = 2
		select_action(lab, 2)
		gun.cycle_mode()
		select_action(lab, 3)
		check(gun.mode != saved_mode and gun.ammo == 2, "Loading settings alone preserves active gun")
		picker.select(sabre)
		picker.item_selected.emit(sabre)
		var replay := await retry_trial(lab, 6)
		var wave := current_scene.get_node("Zombies")
		check(wave.get_child_count() == 10, "Retry B spawns ten Mossy")
		var variants := {}
		for zombie in wave.get_children():
			check(zombie.is_mossy and not zombie.is_baby and zombie.health == 12, "Mossy wave stats")
			var variant: String = zombie._mesh.material_override.resource_name
			variants[variant] = variants.get(variant, 0) + 1
		check(variants.size() == 5 and variants.values().all(func(n): return n == 2), "Two complete Mossy bags")
		var again := await retry_trial(current_scene, 6)
		check(not again.is_empty() and again.actors == replay.actors, "Mossy retry preserves skin order")
		var restored = current_scene.player.rifle
		check(not replay.is_empty() and replay.weapon == slate and restored != null and restored.mode == saved_mode
			and restored.interval == saved_interval and restored.ammo == restored.capacity,
			"Retry B restores Slate mode and cadence with a fresh magazine")
		if restored != null:
			restored.attack(true)
			restored.attack(false)
			for tick in 15:
				await physics_frame
			check(restored.shots == 2 and restored.ammo == restored.capacity - 2,
				"One Slate tap fires the saved two-shot burst after retry")
		lab = current_scene
		composition = lab.get_node("HUD/CrowdComposition")
		composition.select(composition.get_item_index(lab.CrowdComposition.ALL_TYPES))
		select_action(lab, 0)
		var combined := await retry_trial(lab, 5)
		check(not combined.is_empty() and combined.actors.size() == 10, "All-types preset creates ten actors")
		var i := 0
		for actor in current_scene.get_node("Zombies").get_children():
			i += 1
			check(actor.is_mossy == (i % 5 == 3) and actor.is_baby == (i % 5 == 0),
				"Wave position %d keeps its type across spawn frames" % i)
		var repeated := await retry_trial(current_scene, 5)
		check(not repeated.is_empty() and repeated.actors == combined.actors, "All-types retry reproduces the lineup")
	else:
		check(false, "Missing Slate for fire mode trial")
	if is_instance_valid(current_scene):
		current_scene.free()

func retry_trial(lab: Node3D, index: int, perturb_controls := false) -> Dictionary:
	var start: Dictionary = {}
	var lab_id := lab.get_instance_id()
	select_action(lab, index)
	var replacement: Node3D
	var attempted := false
	for frame in 900:
		await process_frame
		if not start.is_empty():
			break
		if is_instance_valid(current_scene) and current_scene.get_instance_id() != lab_id and replacement == null:
			replacement = current_scene
			replacement.connect("preset_trial_ready", func(_slot: String):
				var group := replacement.get_node("Zombies")
				var rowan := replacement.player.get_node_or_null("RowanAppearance") as Node3D
				var actors: Array = []
				var babies := 0
				var enabled: bool = replacement.player.is_physics_processing()
				for actor in group.get_children():
					var skin_name: String = actor._lab_skin.resource_name if actor._lab_skin != null else ""
					actors.append([actor.global_transform, actor.health, actor.is_baby, skin_name])
					babies += int(actor.is_baby)
					enabled = enabled and actor.is_physics_processing()
				var duffel := replacement.player.get_node_or_null("BerryDuffel") as MeshInstance3D
				start.merge({
					"worn": replacement.get_node("HUD/PinkDuffel").button_pressed,
					"bag_active": duffel != null and duffel.is_visible_in_tree() and duffel.is_processing(),
					"actors": actors, "babies": babies, "weapon": replacement._equipped_weapon,
					"skin": replacement.get_node("HUD/PlayerSkin").get_selected_id(),
					"rowan_visible": rowan != null and rowan.is_visible_in_tree(),
					"hour": replacement.showcase.hour, "zoom": replacement.camera.size,
					"player_hp": replacement.player_health, "living_enabled": enabled,
					"launch": group.ragdoll_launch_multiplier, "player": replacement.player.global_transform,
					"audio": replacement.get_node("HUD/CombatAudioToggle").button_pressed,
				}), CONNECT_ONE_SHOT)
		if perturb_controls and not attempted and is_instance_valid(replacement) and replacement._crowd_spawns_left > 0:
			attempted = true
			var prior_hour: float = replacement.showcase.hour
			var prior_zoom: float = replacement.camera.size
			send_view_input()
			check(replacement.showcase.hour == prior_hour and replacement.camera.size == prior_zoom,
				"User input cannot change time or zoom while the saved crowd is being created")
	check(not is_instance_valid(lab), "Retry replaced the old Lab scene")
	check(not perturb_controls or attempted, "The retry test exercised actual input during preparation")
	if start.is_empty() and is_instance_valid(replacement):
		failures.append("Retry failed to become ready: " + replacement.get_node("HUD/SpawnStatus").text)
	return start

func send_view_input() -> void:
	var time_key := InputEventKey.new()
	time_key.physical_keycode = KEY_T
	time_key.pressed = true
	root.push_input(time_key)
	var zoom_event := InputEventMouseButton.new()
	zoom_event.button_index = MOUSE_BUTTON_WHEEL_UP
	zoom_event.pressed = true
	root.push_input(zoom_event)

func check_impact_values(lab: Node3D, opacity: float, duration: float) -> void:
	var rows := lab.get_node("HUD/ImpactFxPanel/Rows")
	var sparks := lab.get_node("ContactSparks/Streaks") as MultiMeshInstance3D
	var material := sparks.multimesh.mesh.material as ShaderMaterial
	check(rows.get_node("Opacity/Slider").value == opacity and rows.get_node("Duration/Slider").value == duration
		and is_equal_approx(material.get_shader_parameter("opacity_scale"), opacity * 0.01)
		and is_equal_approx(sparks.get_parent().duration_scale, duration * 0.01),
		"Preset restores %d%% opacity and %d%% lifetime in the HUD and renderer" % [opacity, duration])

func check_weapon_vfx_values(lab: Node3D, ribbon: float, slam: float, duration: float) -> void:
	var rows := lab.get_node("HUD/ImpactFxPanel/Rows")
	var ribbon_material := lab.player.effects.ribbon.material_override as ShaderMaterial
	var slam_ring := lab.get_node("CombatEffects/ToolGroundSlam") as MeshInstance3D
	var slam_material := slam_ring.material_override as ShaderMaterial
	check(rows.get_node("RibbonOpacity/Slider").value == ribbon
		and is_equal_approx(ribbon_material.get_shader_parameter("opacity_scale"), ribbon * 0.01),
		"The preset applies independent weapon trail opacity")
	check(rows.get_node("SlamOpacity/Slider").value == slam
		and is_equal_approx(slam_material.get_shader_parameter("opacity_scale"), slam * 0.01)
		and rows.get_node("SlamDuration/Slider").value == duration,
		"The preset applies the shockwave controls")

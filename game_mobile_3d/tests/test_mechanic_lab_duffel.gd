extends SceneTree
## Run from the local Lab checkout with --headless --audio-driver Dummy --fixed-fps 60.
var failures: Array[String] = []
var lab

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	if not ok:
		failures.append(label)
		printerr("FAIL ", label)

func ticks(count: int) -> void:
	for i in count:
		await physics_frame

func click(path: String) -> void:
	var button: Button = lab.get_node("HUD/" + path)
	check(button.is_visible_in_tree(), path + " visible")
	var point := button.get_global_rect().get_center()
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = point
		event.global_position = point
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		root.push_input(event, true)
	await ticks(2)

func run() -> void:
	lab = preload("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	root.size = Vector2i(1280, 720)
	await ticks(24)
	var hud = lab.get_node("HUD")
	var player = lab.player
	lab._set_combat_audio(false)
	check(not hud.get_node("SettingsCard").visible and hud._bag == null, "compact, unloaded start")
	await click("Settings")
	check(hud.get_node("SpawnCrowd").visible, "world controls")
	await click("Tab1")
	await click("ImpactFxButton")
	var panel: PanelContainer = hud.get_node("ImpactFxPanel")
	check(panel.visible and not panel.get_global_rect().has_point(Vector2(640,360)), "clear camera center")
	await click("Tab2")
	check(not panel.visible and hud.get_node("FrameRate").visible, "hide inactive page")
	await click("Settings")
	check(not hud.get_node("FrameRate").visible, "collapse")
	await click("PinkDuffel")
	var bag = hud._bag
	check(bag != null and bag.visible and bag.is_processing(), "wear local pink bag")
	if bag != null:
		check(not player.combo.active(), "toolbar does not attack")
		check(bag.mesh.get_surface_count() == 1, "one surface")
		var poses: Texture2D = bag.material_override.get_shader_parameter("poses")
		var atlas: Texture2D = bag.material_override.get_shader_parameter("atlas")
		check(poses != null and poses.get_size() == Vector2(990, 80 + 30 + 54), "Survivor animation rows")
		check(atlas != null and atlas.get_size() == Vector2(64, 64), "Berry Indigo atlas")
		var lookup: PackedVector2Array = bag.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
		var brass := 0
		for corner in lookup:
			check(corner.x >= 0 and corner.x < 990, "animated point in range")
			brass += int(corner.y > 0.5)
		check(brass > 0 and brass < lookup.size(), "canvas and brass share one draw")
		player.scripted_input = true
		var skins := lab.get_node("HUD/PlayerSkin") as OptionButton
		for index in range(1, skins.item_count) + [0]:
			skins.select(index)
			skins.item_selected.emit(index)
			await ticks(5)
			check(lab._selected_skin == skins.get_item_id(index) and hud._bag == bag and bag.visible, "skin " + str(index))
			var spine: Transform3D = player.render_presenter.display_world[bag._spine]
			check((bag.global_transform * player.skeleton.get_bone_global_rest(bag._spine)).is_equal_approx(spine),
				"matches displayed spine")
		player.requested_direction = Vector2.RIGHT
		player.requested_run = false
		await ticks(35)
		check(bag._gait > 0 and bag._gait < 1, "reduced walk swing")
		player.requested_run = true
		await ticks(44)
		var phase: float = bag._phase
		await ticks(7)
		check(bag._gait == 1.0 and phase != bag._phase, "running cycle")
		player.requested_jump = true
		await ticks(3)
		player.requested_jump = false
		await ticks(10)
		check(bag._air > 0.9 and bag._jump < 33.0, "airborne")
		await ticks(24)
		check(player._grounded and bag._jump >= 33.0 and bag._jump < 45.0, "authored landing")
		player.requested_direction = Vector2.ZERO
		await ticks(60)
		check(bag._air == 0.0 and bag._gait == 0.0, "settled")
		await click("PinkDuffel")
		check(not bag.visible and not bag.is_processing(), "unequipped has no process or draw")
		await click("PinkDuffel")
		lab.reset_player()
		await ticks(5)
		check(bag == hud._bag and bag.visible, "reuse on toggle and reset")
	print("LAB_DUFFEL failures=", failures)
	lab.free()
	quit(int(not failures.is_empty()))

extends SceneTree
## Three successive jumps exercise the actual novelty slot in MechanicLab.
## Requires private MD2 and Field Set clips. Use --audio-driver Dummy.
var failures := 0
var tested := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ", label)

func run() -> void:
	var lab = preload("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	for i in 22:
		await physics_frame
	lab._set_combat_audio(false)
	var player = lab.player
	if player.novelty_jump == null:
		printerr("Missing private JumpFlip clip")
		quit(1)
		return
	var rig: Skeleton3D = player.skeleton
	var hip := rig.find_bone("J_Hip")
	var left := rig.find_bone("J_L_Foot")
	var right := rig.find_bone("J_R_Foot")
	var slots: Array = lab.FIELD_SET.keys()
	slots.append(lab.Weapon.SABRE)
	for slot in slots:
		lab._select_weapon(slot)
		var control: bool = slot == lab.Weapon.SABRE
		for scenario in (["control"] if control else ["reload", "fire", "air_reload", "air_fire", "tap", "carry"]):
			lab.reset_player()
			player.scripted_input = true
			player.requested_run = scenario != "reload"
			player.requested_direction = Vector2.RIGHT if player.requested_run else Vector2.ZERO
			for i in 18:
				await physics_frame
			var rifle = player.rifle
			var label := str(slot) + "/" + str(scenario)
			if not control and rifle == null:
				printerr("Missing Field Set profile ", label)
				quit(1)
				return
			var action_seen: bool = control or scenario == "carry"
			var flipped := false
			var low := INF
			var ordinary_ticks := 0
			for n in 3:
				if n == 2 and scenario in ["reload", "air_reload"]:
					rifle.ammo -= 1
					if scenario == "reload":
						rifle.begin_reload()
				if n == 2 and scenario in ["fire", "tap"]:
					player.attack(true)
					if scenario == "tap":
						player.attack(false)
				player.requested_jump = true
				var air_ticks := 0
				for k in 55:
					if n == 2 and k == 12:
						if scenario == "air_reload":
							rifle.begin_reload()
						elif scenario == "air_fire":
							player.attack(true)
					await physics_frame
					player.requested_jump = false
					if player._grounded:
						if air_ticks > 0:
							break
						continue
					air_ticks += 1
					if n != 2:
						continue
					flipped = flipped or player.active_clip == "JumpFlip"
					if not control:
						var expected := "reload" if scenario in ["reload", "air_reload"] else "fire"
						action_seen = action_seen or rifle.action == expected
					var feet := (rig.get_bone_global_pose(left).origin + rig.get_bone_global_pose(right).origin) * 0.5
					low = minf(low, rig.get_bone_global_pose(hip).origin.y - feet.y)
				if n == 0:
					ordinary_ticks = air_ticks
				check(air_ticks > 0 and player._grounded, label + " took off and landed")
				# Compare the novelty slot with the first ordinary jump. The
				# intervening running jump can use one extra floor snap tick.
				if n == 2:
					check(air_ticks == ordinary_ticks, label + " jump duration")
				for i in 3:
					await physics_frame
			player.attack(false)
			check(player.novelty_jump.variant == int(player.novelty_jump.config.flip_variant), label + " reached flip slot")
			check(action_seen, label + " upper-body action")
			check(flipped == control and (low < 0.0 if control else low > 0.0), label + " leg pose " + str(low))
			tested += 1
	print("FIELD_JUMP cases=", tested, " failures=", failures)
	lab.free()
	quit(int(failures != 0 or tested != 31))

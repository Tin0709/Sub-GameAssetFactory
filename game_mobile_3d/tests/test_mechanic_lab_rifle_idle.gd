extends SceneTree
## Check both poses on the actual MD2 rig in MechanicLab.
var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	if not ok:
		failures.append(label)
		printerr("FAIL ", label)

func ticks(n: int) -> void:
	for i in n:
		await physics_frame

func inspect_key() -> void:
	for pressed in [true, false]:
		var key := InputEventKey.new()
		key.physical_keycode = KEY_I
		key.pressed = pressed
		root.push_input(key, true)

func check_landing(p, label: String, run: bool, stop: bool) -> void:
	var rig: Skeleton3D = p.skeleton
	var arms := [rig.find_bone("J_L_Arm"), rig.find_bone("J_R_Arm")]
	p.requested_direction = Vector2.RIGHT if run else Vector2.ZERO
	p.requested_run = run
	await ticks(18)
	p.requested_jump = true
	var airborne := false
	var landed := false
	var peak := 0.0
	var previous := [rig.get_bone_pose_rotation(arms[0]), rig.get_bone_pose_rotation(arms[1])]
	for tick in 65:
		await physics_frame
		p.requested_jump = false
		if stop and tick == 16:
			p.requested_direction = Vector2.ZERO
		airborne = airborne or not p._grounded
		landed = landed or (airborne and p._grounded)
		for i in arms.size():
			var rotation := rig.get_bone_pose_rotation(arms[i])
			if landed:
				peak = maxf(peak, rad_to_deg(rotation.angle_to(previous[i])))
			previous[i] = rotation
	var expected := "Run" if run and not stop else "Idle"
	print("LAND ", label, " -> ", expected, " peak arm degrees/tick ", peak)
	check(landed and p.active_clip == expected, label + " resumes " + expected)
	check(peak < 8.0, label + " continuous arms after landing")
	p.requested_direction = Vector2.ZERO

func run() -> void:
	var lab = preload("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	await ticks(25)
	lab._set_combat_audio(false)
	var p = lab.player
	p.scripted_input = true
	check(p.clips.Idle.source_name == "Player_Master_Idle", "MD2 base animation")
	for slot: int in lab.FIELD_SET:
		var label: String = lab.FIELD_SET[slot]
		lab._select_weapon(slot)
		lab.reset_player()
		p.scripted_input = true
		await ticks(24)
		var r = p.rifle
		if r == null or not r.motion.clips.has_all(["hold", "inspect"]):
			check(false, label + " missing local poses")
			continue
		var m = r.motion
		var ammo: int = r.ammo
		var start: Array = m._last
		await ticks(79)
		check(p.active_clip == "Idle" and m._mode == "idle/", label + " MD2 idle")
		for bone in ["J_Spine", "J_Head", "J_L_Arm", "J_R_Arm"]:
			var i: int = m.ids.find(p.skeleton.find_bone(bone))
			check(not start[i].is_equal_approx(m._last[i]), label + " animated " + bone)
		var idle: Array[Transform3D] = m._last
		inspect_key()
		await ticks(48)
		check(m.inspect_time > 0.7 and p.active_clip == "Idle", label + " inspection over idle")
		# Applying the inspection at this frame must leave the incoming MD2 pose intact.
		var probe: Array[Transform3D] = idle.duplicate()
		m._idle_upper(p, 0.0, probe)
		for bone in ["J_Root", "J_Hip", "J_L_Leg", "J_L_Foot", "J_R_Leg", "J_R_Foot"]:
			var index: int = m.ids.find(p.skeleton.find_bone(bone))
			check(probe[index] == idle[index], label + " preserves " + bone)
		var head: int = m.ids.find(p.skeleton.find_bone("J_Head"))
		var tilt: float = idle[head].basis.get_rotation_quaternion().angle_to(m._last[head].basis.get_rotation_quaternion())
		check(tilt > 0.1, label + " head follows gesture")
		inspect_key()
		await ticks(8)
		check(m.inspect_time > 0.85, label + " no retrigger")
		check(r.ammo == ammo and r.shots == 0, label + " visual only")
		p.requested_direction = Vector2.RIGHT
		p.requested_run = true
		await ticks(8)
		check(m.inspect_time < 0 and m._mode == "run/", label + " run interrupts")
		inspect_key()
		check(m.inspect_time < 0, label + " no inspect while moving")
		p.requested_direction = Vector2.ZERO
		await check_landing(p, label, false, false)
		if slot == lab.Weapon.COPPER:
			await check_landing(p, label, true, true)
			await check_landing(p, label, true, false)
		print("IDLE ", label, " head angle ", rad_to_deg(tilt))
	if p.rifle != null and p.rifle.motion.clips.has("inspect"):
		lab.reset_player()
		p.scripted_input = true
		var m = p.rifle.motion
		await ticks(345)
		check(m.inspect_time < 0, "wait for idle delay")
		await ticks(40)
		check(m.inspect_time >= 0, "automatic inspect")
		await ticks(244)
		check(m.inspect_time < 0 and m._mode == "idle/" and m._idle_seconds < 0, "return and cooldown")
		inspect_key()
		await ticks(15)
		check(m.inspect_time >= 0, "manual during cooldown")
		p._q = true
		p._c = true
		await ticks(5)
		check(m.inspect_time < 0 and m._mode == "idle/aim", "aim interrupts")
		p._q = false
		p._c = false
		await ticks(18)
		inspect_key()
		await ticks(8)
		lab._select_weapon(lab.Weapon.SABRE)
		check(p.rifle == null and m.inspect_time < 0, "unequip clears gesture")
	lab.free()
	print("FIELD_IDLE failures=", failures)
	quit(0 if failures.is_empty() else 1)

extends SceneTree
## Greyford V2, local Mira rig. Run with --headless --fixed-fps 60.
var lab
var p
var m
var failed := false
var steps: Array[int] = []
var landings: Array[int] = []

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failed = true

func key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	lab._unhandled_input(event)

func contact(point: Vector3, landed: bool) -> void:
	if landed:
		landings.append(Engine.get_physics_frames())
		return
	steps.append(Engine.get_physics_frames())
	check(not m.airborne and not p.jump_active, "Footstep during flight")
	var distance := INF
	for id in m.soles:
		var boot: Transform3D = m.rig.global_transform * m.rig.get_bone_global_pose(id)
		for v: Vector3 in m.soles[id]:
			distance = minf(distance, point.distance_to(boot * v))
	check(distance < 0.001 and absf(point.y) < 0.025, "Step did not originate on a grounded sole")

func reset_lane() -> void:
	p.requested_direction = Vector2.ZERO
	p.requested_jump = false
	p._reset_map_actor_at(Vector3(29,0.03,195.35), -PI/2)
	for i in 24: await physics_frame
	steps.clear()
	landings.clear()

func gait(running: bool) -> void:
	await reset_lane()
	p.requested_direction = Vector2.LEFT
	p.requested_run = running
	var ys: Array[float] = []
	for i in 153:
		await physics_frame
		if i >= 33: ys.append(m.rig.get_bone_global_pose(m.joints.Head).origin.y)
	var amplitude: float = ys.max() - ys.min()
	var expected := 60.0 / (3.6 if running else 3.0)
	print("STRIDE run=", running, " head_cm=%.1f" % (100.0*amplitude), " steps=", steps.size())
	check(absf(p.current_speed - (5.25 if running else 2.0)) < 0.01, "Travel speed changed")
	check(absf(amplitude - (0.21 if running else 0.131)) < 0.025, "Unexpected head excursion")
	check(steps.size() == (9 if running else 8) and landings.is_empty(), "Missing or extra step")
	for i in range(1, steps.size()):
		check(absf(steps[i]-steps[i-1]-expected) < 2.0, "Uneven cadence")

func leap(delay: int) -> void:
	await reset_lane()
	p.requested_direction = Vector2.LEFT
	p.requested_run = true
	for i in delay: await physics_frame
	steps.clear()
	var apex := 0.0
	var folded := 0.0
	var extended := 0.0
	var low := INF
	var high := -INF
	for frame in 54:
		p.requested_jump = frame == 0
		await physics_frame
		apex = maxf(apex, m.global_position.y)
		if m.airborne:
			var left: Vector3 = m.rig.get_bone_global_pose(m.leg_chains[0][2]).origin
			var right: Vector3 = m.rig.get_bone_global_pose(m.leg_chains[1][2]).origin
			var split := (left.z - right.z) * (1.0 if m.strike_phase == 0.0 else -1.0)
			if frame == 9: folded = split
			if frame in range(15,22): extended = maxf(extended,split)
		elif not landings.is_empty():
			var hip: float = m.rig.get_bone_global_pose(m.joints.Hips).origin.y
			if frame <= 35: low = minf(low,hip)
			if frame >= 36 and frame <= 44: high = maxf(high,hip)
	print("STRIDE jump ", delay, " split %.2f -> %.2f, catch %.2f -> %.2f" % [folded,extended,low,high])
	check(apex > 1.68 and apex < 1.76, "Unexpected jump height")
	check(extended > 0.76 and extended-folded > 0.13, "Frozen running split")
	check(low > 0.54 and high-low > 0.20, "Landing load or rebound missing")
	check(landings.size() == 1, "Repeated or missing landing")
	var after := steps.filter(func(t): return not landings.is_empty() and t > landings[0])
	check(after.size() == 1 and abs(after[0]-landings[0]-17) <= 2, "Stride lost on landing")

func run() -> void:
	lab = load("res://scenes/dev/greyford_v2/GreyfordV2.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	for i in 24: await physics_frame
	lab.encounter.enabled = false
	lab.toggle_mira()
	p = lab.player
	p.scripted_input = true
	m = lab.mira
	check(m != null and m.stride_name() == "Bounce+" and p.mira_contacts, "Default stride unavailable")
	if not failed:
		p.surface_contact.connect(contact)
		await gait(false)
		await gait(true)
		for delay in [47,55,64,72]:
			await leap(delay)
			key(KEY_X)
		await reset_lane()
		for label in ["Bounce","V4","Bounce+"]:
			key(KEY_N)
			for i in 16: await physics_frame
			check(m.stride_name() == label, "N toggle failed")
		check(steps.is_empty() and landings.is_empty(), "Idle footstep")
		p.surface_contact.disconnect(contact)
		lab.toggle_mira()
		check(not p.mira_contacts, "Original contact source was not restored")
	lab.encounter.stop_audio()
	print("MIRA_STRIDE ", "FAIL" if failed else "PASS")
	quit(int(failed))

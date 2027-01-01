extends SceneTree
## Exercise real blast contacts after a short pursuit, at feet and chest height.
## Default 60 Hz physics. Repeat with --fixed-fps 30, 60 and 120.
const Rocket := preload("res://scripts/mechanic_lab_rocket.gd")
const Lab := preload("res://scenes/dev/MechanicLab.tscn")
var failures := []

func _initialize():
	run.call_deferred()

func run():
	for height in [0.448, 0.896, 4.48]:
		await check_height(height)
		if height < 1.0:
			# The stronger foot blast clears the near lip on both large
			# rigs. Move it under the descent to keep testing real impacts.
			await check_height(height, true)
	# Same six wall directions, with the short rig at three problem distances.
	for gap in [0.96, 1.23, 1.35]:
		await check_height(0.896, false, gap)
	await check_height(0.448, false, 0.93)
	await check_height(0.896, false, 1.10)
	await check_height(0.896, false, 1.26)
	await check_height(0.448, false, 1.18)
	await check_height(0.448, false, 1.14)
	print("ROCKET_STEPS ", failures)
	quit(int(not failures.is_empty()))

func check_height(height: float, landing := false, baby_gap := 0.0):
	var baby_wave := baby_gap > 0.0
	seed(1234)
	var lab = Lab.instantiate()
	root.add_child(lab)
	current_scene = lab
	lab._set_combat_audio(false)
	var group = lab.get_node("Zombies")
	var rocket := Rocket.new()
	lab.add_child(rocket)
	rocket.setup(group, lab.get_node("CombatAudio"), lab.camera)
	lab.player.set_physics_process(false)
	group.corpse_lifetime = 7.0
	group._load_baby_assets()
	if not group.prepare_mossy_wave():
		failures.append("mossy data")
		lab.free()
		return
	var base: Vector3 = lab.player.global_position
	var obstacles: Array[Node] = []
	var rows := []
	for i in 6:
		var dir := Vector3.RIGHT.rotated(Vector3.UP, TAU*i/6.0)
		var wall := StaticBody3D.new()
		var col := CollisionShape3D.new()
		col.shape = BoxShape3D.new()
		col.shape.size = Vector3(0.896, height, 5.0)
		wall.add_child(col)
		wall.position = base + dir*10.448 + Vector3.UP*height*0.5
		wall.rotation.y = TAU*i/6.0
		lab.add_child(wall)
		obstacles.append(wall)
		var high_arc := not baby_wave and height < 1.0 and i in [0, 2]
		var gap := baby_gap if baby_wave else (2.2 if high_arc and landing else 1.23)
		rows.append({"wall":wall, "dir":dir, "touch":false, "park":-1, "penetration":0.0,
			"gap":gap, "flyover":high_arc and not landing,
			"crossed":false, "clearance":INF})
	for i in 6:
		var row = rows[i]
		group._spawn_at(base+row.dir*9.0, base, lab.player, lab.get_node("CombatEffects"),
			true, baby_wave or i%3==1, not baby_wave and i%3==2)
		var actor = group.get_child(-1)
		row.actor = actor
		actor._play_loop(actor.IDLE)
		actor.investigate_shot(base, Engine.get_physics_frames())
	for i in 15: await physics_frame
	# Place the same lip behind each actor, accounting for different pursuit speeds.
	for row in rows:
		row.wall.global_position = row.actor.global_position + row.dir*row.gap + Vector3.UP*height*0.5
	var bounds: Array[AABB] = []
	group.set_lab_spawn_obstacles(bounds, obstacles)
	await physics_frame
	for i in 6:
		var row = rows[i]
		var a = row.actor
		var y: float = [0.16,0.045,0.28,0.45,0.58,0.78][i] if baby_wave else (0.045 if i<3 else 0.78)
		var point = a.global_position - row.dir*0.55 + Vector3.UP*y
		if a.velocity.dot(row.dir) >= -0.1:
			failures.append("no pursuit " + a.name)
		rocket.start = base
		rocket.serial = 100000000 + i
		rocket.burst(point, [a,a], row.dir, {a:a.global_position})
	if height < 0.5 and (is_equal_approx(baby_gap, 1.18) or is_equal_approx(baby_gap, 1.14)):
		await check_baby_edge(rows[0 if is_equal_approx(baby_gap, 1.18) else 3].actor)
		lab.free()
		return
	if is_equal_approx(baby_gap, 1.26):
		await check_baby_turn(rows[4].actor)
		lab.free()
		return
	if is_equal_approx(baby_gap, 1.10):
		await check_baby_sole(rows[1].actor, rows[1].wall)
		lab.free()
		return
	if baby_wave and height < 0.5:
		await check_baby_hip(rows[2].actor, rows[2].wall)
		lab.free()
		return
	if baby_wave:
		await check_baby_rest(rows, baby_gap, base.y)
		lab.free()
		return
	for tick in 360:
		await physics_frame
		for row in rows:
			var a = row.actor
			if a._corpse_parked:
				if row.park < 0: row.park = tick
				continue
			if not a.ragdoll.running: continue
			for bone in a.ragdoll.bodies.values():
				var state := PhysicsServer3D.body_get_direct_state(bone.get_rid())
				if state and not row.touch:
					for k in state.get_contact_count():
						if state.get_contact_collider(k) == row.wall.get_rid(): row.touch = true
				var col: CollisionShape3D = bone.get_child(0)
				var pos: Vector3 = row.wall.to_local(col.global_position)
				if row.flyover:
					if bone == a.ragdoll.bodies.Chest and pos.x > 0.448:
						row.crossed = true
					var size: Vector3 = col.shape.size
					var local: Transform3D = row.wall.global_transform.affine_inverse() * col.global_transform
					var part_bounds := local * AABB(-size * 0.5, size)
					if part_bounds.position.x <= 0.448 and part_bounds.end.x >= -0.448:
						row.clearance = minf(row.clearance, part_bounds.position.y - height * 0.5)
				if absf(pos.z)<2.5:
					var depth := minf(0.448-absf(pos.x), height*0.5-absf(pos.y))
					row.penetration = maxf(row.penetration, depth)
	for row in rows:
		var a = row.actor
		print("STEP ", height, " ", a.name, " gap=", row.gap, " park=", row.park, " depth=", row.penetration,
			" touch=", row.touch, " clearance=", row.clearance)
		var valid_path: bool = row.touch
		if row.flyover:
			valid_path = not row.touch and row.crossed and is_finite(row.clearance) and row.clearance > 0.0
		if a._hit_index!=1 or a.health!=0 or not valid_path or row.park<0 or row.penetration>0.01:
			failures.append([height, a.name, row.gap])
	lab.free()

func check_baby_edge(a):
	var peak := 0.0
	for tick in 36:
		await physics_frame
		if not a.ragdoll.running or a._corpse_parked:
			break
		for key in ["Leg.L", "Leg.R"]:
			var leg: PhysicalBone3D = a.ragdoll.bodies[key]
			var state := PhysicsServer3D.body_get_direct_state(leg.get_rid())
			var points = a.ragdoll._terrain_contact_points(leg, state, Vector3.ZERO)
			peak = maxf(peak, a.ragdoll._deepest_contact(points))
	print("BABY_EDGE peak=", peak)
	if peak <= 0.0 or peak > 0.08 or a.health != 0 or a._hit_index != 1:
		failures.append(["baby edge penetration", peak])

func check_baby_turn(a):
	# Check the actual rotations. A cone correction can rotate the leg
	# before the solver applies the angular velocity cap.
	var previous := Quaternion.IDENTITY
	var peak := 0.0
	var samples := 0
	for tick in 44:
		await physics_frame
		if not a.ragdoll.running or a._corpse_parked:
			break
		var leg: PhysicalBone3D = a.ragdoll.bodies["Leg.R"]
		var pose := leg.global_basis.get_rotation_quaternion()
		if samples > 0:
			peak = maxf(peak, rad_to_deg(previous.angle_to(pose)))
		previous = pose
		samples += 1
	print("BABY_TURN ", samples, " peak_deg=", peak)
	if samples < 36 or peak >= 90.0 or a.health != 0 or a._hit_index != 1:
		failures.append(["baby hip rotation", samples, peak])

func check_baby_sole(a, step: StaticBody3D):
	# A rotating foot can enter stone while its centre stays above the top.
	# Measure the lowest corner only while the whole footprint is over it.
	var half: Vector3 = step.get_child(0).shape.size * 0.5
	var local := step.global_transform.affine_inverse()
	var peak_depth := 0.0
	var peak_gap := 0.0
	var touched := false
	for tick in 36:
		await physics_frame
		if not a.ragdoll.running or a._corpse_parked:
			break
		peak_gap = maxf(peak_gap, a.ragdoll.max_anchor_error())
		for key in ["Leg.L", "Leg.R"]:
			var leg: PhysicalBone3D = a.ragdoll.bodies[key]
			var col: CollisionShape3D = leg.get_child(0)
			var size: Vector3 = col.shape.size
			var bounds := (local * col.global_transform) * AABB(-0.5 * size, size)
			if bounds.position.x < -half.x or bounds.end.x > half.x or bounds.position.z < -half.z or bounds.end.z > half.z:
				continue
			touched = touched or bounds.position.y <= half.y + 0.005
			peak_depth = maxf(peak_depth, half.y - bounds.position.y)
	if not touched or peak_depth > 0.08 or peak_gap > 0.13 or a.health != 0 or a._hit_index != 1:
		failures.append(["baby sole", touched, peak_depth, peak_gap])

func check_baby_hip(a, step: StaticBody3D):
	# The chest strikes a half block before the free leg. Catch a one-tick
	# hip snap even when the next physics step closes the gap again.
	var touch := false
	var peak_gap := 0.0
	var peak_step := 0.0
	var prior := Vector3.INF
	for tick in 36:
		await physics_frame
		if not a.ragdoll.running or a._corpse_parked:
			break
		var leg: PhysicalBone3D = a.ragdoll.bodies["Leg.R"]
		var chest: PhysicalBone3D = a.ragdoll.bodies.Chest
		var state := PhysicsServer3D.body_get_direct_state(chest.get_rid())
		for i in state.get_contact_count():
			touch = touch or state.get_contact_collider(i) == step.get_rid()
		peak_gap = maxf(peak_gap, a.ragdoll.max_anchor_error())
		if prior.is_finite():
			peak_step = maxf(peak_step, prior.distance_to(leg.global_position))
		prior = leg.global_position
	if not touch or peak_gap > 0.13 or peak_step > 0.22 or a._hit_index != 1 or a.health != 0:
		failures.append(["baby hip", touch, peak_gap, peak_step])

func check_baby_rest(rows: Array, gap: float, floor_y: float):
	var headstand := is_equal_approx(gap, 0.96)
	var ledge := is_equal_approx(gap, 1.23)
	var a = rows[1 if headstand else (3 if ledge else 5)].actor
	var saw_contact := false
	var settled_pose := false
	var inverted_ticks := 0
	var pinned_turn := 0.0
	var previous := Quaternion.IDENTITY
	var samples := 0
	for tick in 240:
		await physics_frame
		# The higher shot rolls onto the crown. Check the visible interval
		# separately from the extended lifetime used to verify final rest.
		if headstand and tick < 72:
			# Another blast pins the left foot against the riser while the torso rolls away.
			var pinned = rows[5].actor
			if pinned.ragdoll.running and not pinned._corpse_parked:
				var leg: PhysicalBone3D = pinned.ragdoll.bodies["Leg.L"]
				var current := leg.global_basis.get_rotation_quaternion()
				if samples > 0:
					pinned_turn = maxf(pinned_turn, rad_to_deg(previous.angle_to(current)))
				previous = current
				samples += 1
			var higher = rows[0].actor
			if higher.ragdoll.running and not higher._corpse_parked:
				var support: Dictionary = higher.ragdoll.contact_motion()
				if support.supports == 1 and support.core_supports == 1 and higher._corpse_axis().normalized().y < -0.7:
					inverted_ticks += 1
		if a._corpse_parked:
			break
		if not a.ragdoll.running:
			continue
		var m: Dictionary = a.ragdoll.contact_motion()
		var axis: float = a._corpse_axis().normalized().y
		var chest: float = a.ragdoll.bodies.Chest.global_position.y - floor_y
		if headstand:
			saw_contact = saw_contact or (m.supports == 1 and m.core_supports == 1 and axis < -0.7)
			settled_pose = axis > -0.7 and chest < 0.35
		elif ledge:
			settled_pose = chest > 0.896 and m.core_supports == 2 and not m.leg_supported
			saw_contact = saw_contact or settled_pose
		else:
			saw_contact = saw_contact or (m.leg_supported and axis > 0.7 and chest > 0.4)
			settled_pose = chest < 0.35 and m.core_supports > 0
	if headstand:
		print("BABY_PINNED samples=", samples, " turn_deg=", pinned_turn)
		if samples < 30 or pinned_turn > 35.0:
			failures.append(["baby pinned leg snap", samples, pinned_turn])
	if headstand and (inverted_ticks == 0 or inverted_ticks > 33):
		failures.append(["baby head support exceeds 0.55 s or missing", inverted_ticks])
	if not saw_contact or not settled_pose or not a._corpse_parked or a._hit_index != 1 or a.health != 0:
		failures.append(["baby rest", gap, saw_contact, settled_pose, a._corpse_parked])

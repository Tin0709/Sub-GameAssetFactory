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
	print("ROCKET_STEPS ", failures)
	quit(int(not failures.is_empty()))

func check_height(height: float, landing := false):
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
		var high_arc := height < 1.0 and i in [0, 2]
		rows.append({"wall":wall, "dir":dir, "touch":false, "park":-1, "penetration":0.0,
			"gap":2.2 if high_arc and landing else 1.23, "flyover":high_arc and not landing,
			"crossed":false, "clearance":INF})
	for i in 6:
		var row = rows[i]
		group._spawn_at(base+row.dir*9.0, base, lab.player, lab.get_node("CombatEffects"), true, i%3==1, i%3==2)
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
		var point = a.global_position - row.dir*0.55 + Vector3.UP*(0.045 if i<3 else 0.78)
		if a.velocity.dot(row.dir) >= -0.1:
			failures.append("no pursuit " + a.name)
		rocket.start = base
		rocket.serial = 100000000 + i
		rocket.burst(point, [a,a], row.dir, {a:a.global_position})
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

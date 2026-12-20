extends SceneTree

const Zombie := preload("res://scripts/mechanic_lab_zombie.gd")

var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, label: String) -> void:
	if not condition:
		failures.append(label)
		printerr("FAIL ", label)

func ticks(count: int) -> void:
	for i in count:
		await physics_frame

func check_sabre_sliding_down_one_wall() -> void:
	var lab = preload("res://scenes/dev/MechanicLab.tscn").instantiate()
	lab.get_node("Zombies").corpse_lifetime = Zombie.CORPSE_LIFETIME
	root.add_child(lab)
	current_scene = lab
	lab.player.set_physics_process(false)
	lab.player.position = Vector3(-8, 0, -8)
	var wall := StaticBody3D.new()
	for dimensions in [[Vector3(4.5, 1.5, 0.0), Vector3(0.30, 3.0, 20.0)],
			[Vector3(-2.0, 1.5, 4.5), Vector3(12.7, 3.0, 0.30)]]:
		var shape := BoxShape3D.new()
		shape.size = dimensions[1]
		var collider := CollisionShape3D.new()
		collider.shape = shape
		collider.position = dimensions[0]
		wall.add_child(collider)
	lab.add_child(wall)
	await ticks(2)
	var group := lab.get_node("Zombies")
	group._spawn_serial = 3711
	lab.get_node("HUD/SpawnZombie").pressed.emit()
	if group.get_child_count() != 1:
		check(false, "The wall-slide fixture loads a source zombie")
		lab.free()
		return
	var zombie = group.get_child(0)
	zombie.set_physics_process(false)
	var rng := RandomNumberGenerator.new()
	rng.seed = 402921
	var gap := rng.randf_range(0.85, 2.20)
	zombie.position = Vector3(4.35 - gap, 0.0, 4.35 - gap + rng.randf_range(-0.45, 0.45) * 0.12)
	zombie.rotation.y = rng.randf_range(-PI, PI)
	zombie.reset_physics_interpolation()
	var direction := Vector3(1, 0, 1).normalized().rotated(Vector3.UP, rng.randf_range(-0.20, 0.20))
	var phase := rng.randf_range(0.0, 1.0)
	await ticks(2)
	var clip: StringName = Zombie.WALK_CLIPS[2]
	zombie.animation.stop()
	zombie.ragdoll.skeleton.reset_bone_poses()
	zombie.animation.play(clip, 0.0)
	zombie.animation.advance(0.0)
	zombie.animation.seek(phase * zombie.animation.get_animation(clip).length, true)
	zombie.ragdoll.sample(1.0 / 60.0)
	zombie.ragdoll.sample(1.0 / 60.0)
	zombie.take_hit(100, direction, Vector2.ZERO, 0.0, 800.0, Zombie.DeathStrike.SABRE_FINISHER)
	zombie.set_physics_process(true)
	var landing := -1.0
	var maximum_gap := 0.0
	var floor_overlap := 0.0
	for tick in 224:
		await physics_frame
		if zombie._corpse_parked:
			break
		if not zombie.ragdoll.running:
			continue
		if landing < 0.0 and zombie._corpse_landed:
			landing = zombie._corpse_age
		maximum_gap = maxf(maximum_gap, zombie.ragdoll.max_anchor_error())
		floor_overlap = maxf(floor_overlap, -zombie.ragdoll.minimum_corner_y())
	check(is_equal_approx(landing, 68.0 / 60.0), "The slow wall slide keeps its original landing time")
	check(maximum_gap < 0.10 and floor_overlap < 0.013, "The wall slide keeps the joints and floor contact within tolerance")
	check(zombie._corpse_parked, "An unstable Sabre corpse rolls off the wall within 3.74 seconds")
	print("LAB_SABRE_SINGLE_WALL_SLIDE landing=", landing, " gap=", maximum_gap,
		" overlap=", floor_overlap, " parked=", zombie._corpse_parked, " seconds=", zombie._corpse_age)
	lab.free()


func check_sabre_braced_finisher(clip: StringName, point: Vector3, direction: Vector3,
		yaw: float, phase: float, death_seed: int) -> void:
	var lab = preload("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	lab._set_combat_audio(false)
	lab.player.scripted_input = true
	await ticks(12)
	check(lab._select_arena_layout(2), "The Sabre brace fixture needs the stone corner")
	var group = lab.get_node("Zombies")
	group._spawn_at(point, lab.player.global_position, lab.player, lab.get_node("CombatEffects"), false)
	var zombie = group.get_child(0)
	zombie.set_physics_process(false)
	zombie.rotation.y = yaw
	zombie.reset_physics_interpolation()
	zombie.animation.stop()
	zombie.ragdoll.skeleton.reset_bone_poses()
	zombie.animation.play(clip, 0.0)
	zombie.animation.advance(0.0)
	zombie.animation.seek(phase * zombie.animation.get_animation(clip).length, true)
	zombie.ragdoll.sample(1.0 / 60.0)
	zombie.ragdoll.sample(1.0 / 60.0)
	zombie._death_rng.seed = death_seed
	await physics_frame
	zombie.take_hit(100, direction, Vector2.ZERO, 0.0, 800.0, Zombie.DeathStrike.SABRE_FINISHER)
	zombie.set_physics_process(true)
	var height := INF
	var gap := 0.0
	var overlap := 0.0
	var grip: float = zombie.ragdoll.bodies["Leg.L"].friction
	var released := -1
	var landed := false
	var previous := Vector2.ZERO
	var drift := 0.0
	for tick in 71:
		await physics_frame
		if not zombie.ragdoll.running:
			continue
		var leg: PhysicalBone3D = zombie.ragdoll.bodies["Leg.L"]
		if tick == 1:
			grip = leg.friction
		if tick > 1 and released == -1 and leg.friction < grip:
			released = tick
		if tick >= 22:
			gap = maxf(gap, zombie.ragdoll.max_anchor_error())
			overlap = maxf(overlap, -zombie.ragdoll.minimum_corner_y())
		var chest: Vector3 = zombie.ragdoll.bodies.Chest.global_position
		height = chest.y
		var horizontal := Vector2(chest.x, chest.z)
		if tick >= 64:
			drift += previous.distance_to(horizontal)
		previous = horizontal
		landed = zombie._corpse_landed
	print("SABRE_BRACE clip=", clip, " height=", height, " released=", released,
		" gap=", gap, " overlap=", overlap, " landed=", landed, " drift=", drift)
	check(drift < 0.13, "The low torso slows down before the short fade")
	check(released >= 22 and released <= 42, "Release only after sustained support and before the fade")
	check(landed and height < 0.50, "The torso tips off the wall before despawn")
	check(gap < 0.08 and overlap < 0.013, "The fall preserves the anchors and floor clearance")
	check(is_equal_approx(zombie.ragdoll.bodies["Leg.L"].friction, grip), "The legs regain their original grip")
	lab.free()


func run() -> void:
	await check_sabre_sliding_down_one_wall()
	# Recorded walking and pursuit poses from the 60 Hz corner sweep.
	await check_sabre_braced_finisher(Zombie.WALK_CLIPS[2],
		Vector3(-2.852384567261, 0.01, -3.384919166565), Vector3(-0.253508865833, 0, -0.967333078384),
		1.204375028610, 0.960278630257, 445)
	await check_sabre_braced_finisher(Zombie.ActionsStuff.PURSUIT,
		Vector3(-2.684775829315, 0.01, -3.718498706818), Vector3(-0.241906940937, 0, -0.970299482346),
		-1.351168394089, 0.004431301728, 507)
	quit(0 if failures.is_empty() else 1)

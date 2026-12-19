extends SceneTree

enum CornerFixture { NONE, SUPPORT_BEVEL, PINCHED_ARM, PINCHED_ARM_FROZEN_WALLS, FROZEN_WALLS }
enum BladeFinisherPose {
	ATTACK, MOVE, STAGGER_HANDOFF, GLANCING_STAGGER_HANDOFF, ADULT_STAGGER_HANDOFF,
	BABY_CORNER_ROLL, BABY_CORNER_FLOOR_LIFT, BABY_CORNER_REPORTED_WALL, BABY_CORNER_FOLDED_HIPS,
	BABY_CORNER_BRACED_FOOT, BABY_CORNER_FOOT_WITHOUT_CONTACT, ADULT_SHOULDER_FLIGHT,
	ADULT_STAGGER_SIDE_WALL, ADULT_STAGGER_NEAR_WALL, ADULT_STAGGER_TWO_WALLS,
	ADULT_STAGGER_REAR_WALL_ROLL, ADULT_STAGGER_CORNER_ROLL, ADULT_STAGGER_WALL_ENTRY,
	ADULT_STAGGER_CLEAR_ANCHOR_PATH, ADULT_STAGGER_GRAZING_CORNER, ADULT_STAGGER_SHIFTED_CORNER, ADULT_STAGGER_LATE_FIRST_STEP,
	ADULT_STAGGER_PINCHED_CORNER, ADULT_STAGGER_UNADJUSTED_PINCH, ADULT_STAGGER_WALL_FLOOR_LIFT,
	ADULT_PURSUIT_FLOOR_ROLL, ADULT_SABRE_FLOOR_ROLL
}

const Zombie := preload("res://scripts/mechanic_lab_zombie.gd")
const MeleeTools := preload("res://scripts/mechanic_lab_melee_tools.gd")
const BLADE_FINISHER_POSES := {
	BladeFinisherPose.ATTACK: {
		"serial": 1951, "target": Vector3(-3.043469667, 0.02, -3.656720400),
		"direction": Vector3(-0.710954547, 0.0, -0.703237891), "yaw": -2.628902912,
		"clip": Zombie.ActionsStuff.ATTACK, "phase": 0.125853717, "gap_limit": 0.15,
	},
	BladeFinisherPose.MOVE: {
		"serial": 1929, "target": Vector3(-3.001122475, 0.02, -3.470363379),
		"direction": Vector3(-0.910524845, 0.0, -0.413454264), "yaw": -0.498921156,
		"clip": Zombie.ActionsStuff.MOVE, "phase": 0.352127641, "gap_limit": 0.10,
	},
	BladeFinisherPose.STAGGER_HANDOFF: {
		"serial": 1897, "target": Vector3(-2.710701466, 0.02, -3.902592421),
		"direction": Vector3(-0.787149191, 0.0, -0.616762638), "yaw": 1.972476721,
		"clip": Zombie.ActionsStuff.ATTACK, "phase": 0.449530751, "gap_limit": 0.12,
	},
	BladeFinisherPose.GLANCING_STAGGER_HANDOFF: {
		"serial": 1837, "target": Vector3(-2.912203312, 0.02, -3.904372215),
		"direction": Vector3(-0.927008748, 0.0, -0.375039577), "yaw": 0.441172361,
		"clip": Zombie.ActionsStuff.ATTACK, "phase": 0.448759466, "gap_limit": 0.12,
		"landing_tick_limit": 45,
	},
	BladeFinisherPose.ADULT_STAGGER_HANDOFF: {
		"serial": 2112, "target": Vector3(-3.00314235687256, 0.02, -3.94477343559265),
		"direction": Vector3(-0.138373851776123, 0.0, -0.990380048751831), "yaw": -1.54760313034058,
		"clip": Zombie.ActionsStuff.ATTACK, "phase": 0.372446596622467, "gap_limit": 0.16,
		"landing_tick_limit": 36,
	},
	BladeFinisherPose.ADULT_SHOULDER_FLIGHT: {
		"serial": 2082, "target": Vector3(-2.81709051132202, 0.02, -3.30408430099487),
		"direction": Vector3(-0.866235613822937, 0.0, -0.49963566660881), "yaw": 2.48422265052795,
		"clip": Zombie.ActionsStuff.ATTACK, "phase": 0.469062626361847, "gap_limit": 0.135,
		"landing_tick_limit": 56,
	},
	BladeFinisherPose.ADULT_STAGGER_SIDE_WALL: {
		"serial": 2112, "target": Vector3(-2.980086005699136, 0.0199999995529652, -3.916746459035202),
		"direction": Vector3(-0.1603010052163368, 0, -0.9870681595247979), "yaw": -1.513778547627982,
		"clip": Zombie.ActionsStuff.ATTACK, "phase": 0.3871002277006774, "gap_limit": 0.19,
		"landing_tick_limit": 40, "rebound_limit": 0.075,
	},
	BladeFinisherPose.ADULT_STAGGER_NEAR_WALL: {
		"serial": 2112, "target": Vector3(-2.967934215121952, 0.0199999995529652, -3.914083693320338),
		"direction": Vector3(-0.1066864073933302, 0, -0.9942927005155695), "yaw": -1.493804004197014,
		"clip": Zombie.ActionsStuff.ATTACK, "phase": 0.3816980717516005, "gap_limit": 0.19,
		"landing_tick_limit": 40, "rebound_limit": 0.075,
	},
	BladeFinisherPose.ADULT_STAGGER_TWO_WALLS: {
		"serial": 2112, "target": Vector3(-3.008730480210047, 0.0199999995529652, -3.928166967901768),
		"direction": Vector3(-0.1476067373880573, 0, -0.9890461136361098), "yaw": -1.485541092502543,
		"clip": Zombie.ActionsStuff.ATTACK, "phase": 0.3777073786960368, "gap_limit": 0.19,
		"landing_tick_limit": 40, "rebound_limit": 0.075,
	},
	BladeFinisherPose.ADULT_STAGGER_REAR_WALL_ROLL: {
		"serial": 2112, "target": Vector3(-2.97517642195288, 0.0199999995529652, -3.903827339633775),
		"direction": Vector3(-0.1086264888966506, 0, -0.9940826171556495), "yaw": -1.502827921527998,
		"clip": Zombie.ActionsStuff.ATTACK, "phase": 0.3852731823215644, "gap_limit": 0.205,
		"landing_tick_limit": 40, "rebound_limit": 0.08,
	},
	BladeFinisherPose.ADULT_STAGGER_CORNER_ROLL: {
		"serial": 2112, "target": Vector3(-2.996922036968685, 0.0199999995529652, -3.916301712656077),
		"direction": Vector3(-0.1765530518893479, 0, -0.9842911071881107), "yaw": -1.478745380568378,
		"clip": Zombie.ActionsStuff.ATTACK, "phase": 0.3801819055820326, "gap_limit": 0.205,
		"landing_tick_limit": 40, "rebound_limit": 0.08,
	},
	BladeFinisherPose.ADULT_STAGGER_WALL_ENTRY: {
		"serial": 2112, "target": Vector3(-2.977825148207063, 0.0199999995529652, -3.909628021852835),
		"direction": Vector3(-0.08801722121959828, 0.0, -0.9961189349619954), "yaw": -1.459661336817337,
		"clip": Zombie.ActionsStuff.ATTACK, "phase": 0.3758334616659643, "gap_limit": 0.205,
		"landing_tick_limit": 40, "rebound_limit": 0.085,
	},
	BladeFinisherPose.ADULT_STAGGER_CLEAR_ANCHOR_PATH: {
		"serial": 2112, "target": Vector3(-2.952725560337, 0.019999999553, -3.893971879538),
		"direction": Vector3(-0.177884420298, 0.000000000000, -0.984051369003), "yaw": -1.443358655825,
		"clip": Zombie.ActionsStuff.ATTACK, "phase": 0.3774693669183, "gap_limit": 0.20,
		"landing_tick_limit": 38, "rebound_limit": 0.075,
	},
	BladeFinisherPose.ADULT_STAGGER_GRAZING_CORNER: {
		"serial": 2112, "target": Vector3(-2.977010750686, 0.019999999553, -3.899799550462),
		"direction": Vector3(-0.141829473904, 0.000000000000, -0.989891087016), "yaw": -1.498874261004,
		"clip": Zombie.ActionsStuff.ATTACK, "phase": 0.3830485002620, "gap_limit": 0.19,
		"landing_tick_limit": 38, "rebound_limit": 0.075,
	},
	BladeFinisherPose.ADULT_STAGGER_SHIFTED_CORNER: {
		"serial": 2112, "target": Vector3(-2.965689734734, 0.019999999553, -3.897941681131),
		"direction": Vector3(-0.185633823388, 0.000000000000, -0.982618973680), "yaw": -1.432775359973,
		"clip": Zombie.ActionsStuff.ATTACK, "phase": 0.3889997590620, "gap_limit": 0.19,
		"landing_tick_limit": 38, "rebound_limit": 0.075,
	},
	BladeFinisherPose.ADULT_STAGGER_LATE_FIRST_STEP: {
		"serial": 2112, "target": Vector3(-2.943718992275, 0.019999999553, -3.881003478481),
		"direction": Vector3(-0.224788637113, 0.000000000000, -0.974407528935), "yaw": -1.455717257923,
		"clip": Zombie.ActionsStuff.ATTACK, "phase": 0.3779092842193, "gap_limit": 0.20,
		"landing_tick_limit": 38, "rebound_limit": 0.06,
	},
	BladeFinisherPose.ADULT_STAGGER_PINCHED_CORNER: {
		"serial": 2112, "target": Vector3(-2.976147833287, 0.019999999553, -3.859375657654),
		"direction": Vector3(-0.082676782542, 0.000000000000, -0.996576396193), "yaw": -1.550662831923,
		"clip": Zombie.ActionsStuff.ATTACK, "phase": 0.3715412065075, "gap_limit": 0.22,
		"landing_tick_limit": 45, "rebound_limit": 0.12,
	},
	BladeFinisherPose.ADULT_STAGGER_UNADJUSTED_PINCH: {
		"serial": 2112, "target": Vector3(-2.917184922794, 0.019999999553, -3.858497921021),
		"direction": Vector3(-0.238070829404, 0.000000000000, -0.971247776835), "yaw": -1.568102536575,
		"clip": Zombie.ActionsStuff.ATTACK, "phase": 0.3663759177141, "gap_limit": 0.22,
		"landing_tick_limit": 45, "rebound_limit": 0.12,
	},
	BladeFinisherPose.ADULT_STAGGER_WALL_FLOOR_LIFT: {
		"serial": 2112, "target": Vector3(-2.932840725092, 0.019999999553, -3.871462628915),
		"direction": Vector3(-0.337682850171, 0.000000000000, -0.941259930371), "yaw": -1.505260290977,
		"clip": Zombie.ActionsStuff.ATTACK, "phase": 0.3638986094233, "gap_limit": 0.18,
		"landing_tick_limit": 42, "rebound_limit": 0.08,
	},
	BladeFinisherPose.ADULT_PURSUIT_FLOOR_ROLL: {
		"serial": 2006, "target": Vector3(-2.596941232681, 0.019999999553, -3.314095735550),
		"direction": Vector3(-0.166007906199, 0.000000000000, -0.986124396324), "yaw": 2.436682462692,
		"clip": Zombie.ActionsStuff.PURSUIT, "phase": 0.3051419854164, "gap_limit": 0.11,
		"landing_tick_limit": 35, "rebound_limit": 0.08,
	},
	BladeFinisherPose.ADULT_SABRE_FLOOR_ROLL: {
		"serial": 1998, "target": Vector3(-2.914373874664, 0.02, -3.531010389328),
		"direction": Vector3(-0.783549606800, 0.0, -0.621329247952), "yaw": 2.638421297073,
		"clip": Zombie.ActionsStuff.ATTACK, "phase": 0.196229442954, "gap_limit": 0.10,
		"landing_tick_limit": 38, "rebound_limit": 0.10,
	},
	BladeFinisherPose.BABY_CORNER_ROLL: {
		"serial": 2085, "target": Vector3(-2.281550619759237, 0.02, -3.522723855711843),
		"direction": Vector3(-0.9791815393401351, 0.0, -0.20298657590745695), "yaw": -0.446351836729859,
		"clip": Zombie.ActionsStuff.MOVE, "phase": 0.027399020468364732, "gap_limit": 0.13,
		"landing_tick_limit": 50,
	},
	BladeFinisherPose.BABY_CORNER_FLOOR_LIFT: {
		"serial": 2085, "target": Vector3(-2.2963936953, 0.02, -3.5094034491),
		"direction": Vector3(-0.9788899076, 0.0, -0.2043884812), "yaw": -0.4283225590,
		"clip": Zombie.ActionsStuff.MOVE, "phase": 0.0179391078, "gap_limit": 0.15,
		"landing_tick_limit": 56, "rise_limit": 0.14,
	},
	BladeFinisherPose.BABY_CORNER_REPORTED_WALL: {
		"serial": 2085, "target": Vector3(-2.3319894925, 0.02, -3.5213199057),
		"direction": Vector3(-0.9640589863, 0.0, -0.2656884893), "yaw": -0.4024162401,
		"clip": Zombie.ActionsStuff.MOVE, "phase": 0.0324091002, "gap_limit": 0.15,
		"landing_tick_limit": 48, "rise_limit": 0.23,
	},
	BladeFinisherPose.BABY_CORNER_FOLDED_HIPS: {
		"serial": 2085, "target": Vector3(-2.2419775343121047, 0.02, -3.51909923942441),
		"direction": Vector3(-0.9871454713372376, 0.0, -0.15982457431467698), "yaw": -0.5073027831992132,
		"clip": Zombie.ActionsStuff.MOVE, "phase": 0.0503073751335155, "gap_limit": 0.15,
		"landing_tick_limit": 48, "rise_limit": 0.19,
	},
	BladeFinisherPose.BABY_CORNER_BRACED_FOOT: {
		"serial": 2085, "target": Vector3(-2.2985904066960425, 0.02, -3.510517049924053),
		"direction": Vector3(-0.9824954961724293, 0.0, -0.18628655116795653), "yaw": -0.42987721219772046,
		"clip": Zombie.ActionsStuff.MOVE, "phase": 0.02156056865386107, "gap_limit": 0.12,
		"landing_tick_limit": 45, "rise_limit": 0.21,
	},
	BladeFinisherPose.BABY_CORNER_FOOT_WITHOUT_CONTACT: {
		"serial": 2085, "target": Vector3(-2.2740073603788162, 0.0199999995529652, -3.523096616223497),
		"direction": Vector3(-0.9765143825329813, 0.0, -0.21545240041065952), "yaw": -0.5062207315522546,
		"clip": Zombie.ActionsStuff.MOVE, "phase": 0.03706066838717362, "gap_limit": 0.11,
		"landing_tick_limit": 47, "rise_limit": 0.16,
	},
}

var failures: Array[String] = []

func reference_lab(use_actions_stuff := false) -> Node3D:
	var lab := preload("res://scenes/dev/MechanicLab.tscn").instantiate() as Node3D
	var group := lab.get_node("Zombies")
	group.corpse_lifetime = Zombie.CORPSE_LIFETIME
	# Pose-specific fixtures need the same animation mode from spawn to handoff,
	# regardless of what the HUD selects by default for a normal session.
	lab.ready.connect(group.set_actions_stuff_animation.bind(use_actions_stuff), CONNECT_ONE_SHOT)
	return lab

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, label: String) -> void:
	if not condition:
		failures.append(label)
		printerr("FAIL ", label)

func ticks(count: int) -> void:
	for i in count:
		await physics_frame

func terrain(lab: Node3D, at: Vector3, size: Vector3, angle: float, frozen := false) -> PhysicsBody3D:
	var body: PhysicsBody3D
	if frozen:
		var blocker := RigidBody3D.new()
		blocker.freeze = true
		body = blocker
	else:
		body = StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	collision.shape = box
	body.add_child(collision)
	lab.add_child(body)
	body.position = at
	body.rotation.z = angle
	return body

func run_case(wall_case: bool) -> void:
	var lab = reference_lab()
	root.add_child(lab)
	current_scene = lab
	var collider: StaticBody3D
	if wall_case:
		collider = terrain(lab, Vector3(2.45, 3.0, 0.0), Vector3(0.4, 6.0, 8.0), 0.0)
	else:
		collider = terrain(lab, Vector3(4.0, 1.6, 0.0), Vector3(8.0, 0.4, 8.0), deg_to_rad(22.0))
	await ticks(12)
	lab.get_node("HUD/SpawnZombie").pressed.emit()
	var group := lab.get_node("Zombies")
	check(group.get_child_count() == 1, "A source zombie is available")
	if group.get_child_count() != 1:
		lab.free()
		return
	var zombie = group.get_child(0)
	await ticks(14)
	zombie.position = Vector3(0.0, 2.7, 0.0)
	zombie.velocity = Vector3.ZERO
	zombie.reset_physics_interpolation()
	for i in 2:
		zombie.ragdoll.sample(1.0 / 60.0)
	zombie.take_hit(100, Vector3.RIGHT)
	var first_side := -1
	var first_support := -1
	var first_landing := -1
	var side_gravity := -50.0
	for i in 100:
		await physics_frame
		if not zombie.ragdoll.running:
			continue
		if first_landing < 0 and zombie._corpse_landed:
			first_landing = i
		for name in ["Chest", "Head"]:
			var part: PhysicalBone3D = zombie.ragdoll.bodies[name]
			var state := PhysicsServer3D.body_get_direct_state(part.get_rid())
			for contact in state.get_contact_count():
				var normal := state.get_contact_local_normal(contact)
				var on_fixture := state.get_contact_collider_object(contact) == collider
				if wall_case and on_fixture and absf(normal.y) < 0.05 and first_side < 0:
					first_side = i
				if normal.y > 0.8 and (wall_case or on_fixture) and first_support < 0:
					first_support = i
			if first_side >= 0 and first_support < 0:
				side_gravity = maxf(side_gravity, state.total_gravity.y)
	if wall_case:
		check(first_side >= 0 and first_support > first_side + 2, "The corpse contacts a real wall before reaching the floor")
		check(is_equal_approx(side_gravity, -50.0), "Side-only contact retains the source flight gravity")
	check(first_support >= 0 and first_landing == first_support + 1,
		"The landing transition follows head or chest support on the %s" % ("floor" if wall_case else "bank"))
	print("RAGDOLL_TERRAIN wall=", wall_case, " side=", first_side, " support=", first_support,
		" landing=", first_landing, " side_gravity=", side_gravity)
	lab.free()


func check_sloped_arena_landing(baby: bool) -> void:
	var lab := preload("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	lab._set_combat_audio(false)
	await ticks(10)
	lab.player.set_physics_process(false)
	lab.player.position = Vector3(-8.0, 0.0, -8.0)
	var group := lab.get_node("Zombies")
	var stage := lab.get_node("Ground") as StaticBody3D
	var slope := Basis(Vector3.RIGHT, deg_to_rad(12.0 if baby else -12.0))
	stage.transform = Transform3D(slope, -slope.y * 0.5)
	if baby:
		terrain(lab, slope * Vector3(0.0, 0.0, 3.1) + Vector3.UP, Vector3(7.0, 3.0, 0.16), 0.0)
	await ticks(4)
	var seed := 3 if baby else 1
	group._spawn_serial = 6800 + seed
	var spawned: bool = group.spawn(lab.player, Basis.IDENTITY, lab.get_node("CombatEffects"), false, baby)
	check(spawned, "The sloped arena spawns its source zombie")
	if not spawned:
		lab.free()
		return
	var zombie := group.get_child(0) as Zombie
	zombie.set_physics_process(false)
	var rng := RandomNumberGenerator.new()
	rng.seed = 31048 + seed * 67
	zombie.global_position = slope * Vector3(rng.randf_range(-0.3, 0.3), 0.01, rng.randf_range(-0.55, 0.05))
	zombie.rotation.y = rng.randf_range(-PI, PI)
	zombie.reset_physics_interpolation()
	await ticks(2)
	var move_clip: StringName = Zombie.ActionsStuff.MOVE if zombie.animation.has_animation(Zombie.ActionsStuff.MOVE) else zombie._walk_clip
	zombie.animation.stop()
	zombie.ragdoll.skeleton.reset_bone_poses()
	zombie.animation.play(move_clip, 0.0)
	zombie.animation.advance(0.0)
	zombie.animation.seek(rng.randf() * zombie.animation.get_animation(move_clip).length, true)
	zombie.ragdoll.sample(1.0 / 60.0)
	zombie.ragdoll.sample(1.0 / 60.0)
	var direction := Vector3.BACK.rotated(Vector3.UP, rng.randf_range(-0.22, 0.22))
	zombie.take_hit(100, direction, Vector2.ZERO, 0.0, 800.0, Zombie.DeathStrike.SABRE_FINISHER)
	zombie.set_physics_process(true)
	var depth := 0.0
	var landed := false
	# Keep both the sampled impacts and the fixture's teardown on physics ticks.
	for tick in 80:
		await physics_frame
		if not is_instance_valid(zombie):
			break
		if not zombie.ragdoll.running or zombie._corpse_age <= 0.05:
			continue
		landed = landed or zombie._corpse_landed
		for part in zombie.ragdoll.bodies.values():
			var collider := part.get_child(0) as CollisionShape3D
			var box := collider.shape as BoxShape3D
			var lowest := collider.global_position.dot(slope.y) \
				- (collider.global_basis.transposed() * slope.y).abs().dot(box.size * 0.5)
			depth = maxf(depth, -lowest)
	check(landed and depth <= 0.12, "Sabre avoids deep penetration into the sloped arena (baby: %s)" % baby)
	print("LAB_SLOPED_ARENA baby=", baby, " landed=", landed, " overlap_m=", depth)
	lab.free()
	await ticks(2)


func check_sloped_edge_landing(baby: bool) -> void:
	var lab := preload("res://scenes/dev/MechanicLab.tscn").instantiate() as Node3D
	root.add_child(lab)
	current_scene = lab
	lab._set_combat_audio(false)
	await ticks(14)
	lab.player.set_physics_process(false)
	lab.player.global_position = Vector3(17.0, 0.0, -10.0)
	var stage := lab.get_node("Ground") as StaticBody3D
	var slope := Basis(Vector3.RIGHT, deg_to_rad(12.0 if baby else 23.0))
	stage.global_transform = Transform3D(slope, -slope.y * 0.5)
	var group := lab.get_node("Zombies")
	group.set_actions_stuff_animation(true)
	var seed := 14 if baby else 8
	group._spawn_serial = seed
	await ticks(4)
	var spawned: bool = group.spawn(lab.player, Basis.IDENTITY, lab.get_node("CombatEffects"), false, baby)
	check(spawned, "The slope-edge fixture spawns a source zombie")
	if not spawned:
		lab.free()
		return
	var zombie := group.get_child(0) as Zombie
	zombie.set_physics_process(false)
	var edge_distance := 3.0 if baby else 4.1
	zombie.global_position = slope * Vector3(50.0 - edge_distance, 0.015, -3.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 200310 + seed
	zombie.rotation.y = rng.randf_range(-PI, PI)
	zombie.reset_physics_interpolation()
	zombie.health = 8
	zombie.animation.play(zombie._living_clip(Zombie.ATTACK), 0.0)
	zombie.animation.advance(0.0)
	zombie.animation.seek(zombie.animation.current_animation_length * rng.randf_range(0.29, 0.75), true)
	zombie.animation.pause()
	await ticks(2)
	var rig := zombie.ragdoll
	rig.sample(1.0 / 60.0)
	rig.sample(1.0 / 60.0)
	var direction := (slope * Vector3(1.0, 0.0, 0.32)).slide(Vector3.UP).normalized()
	zombie.take_hit(100, direction, Vector2.ZERO, 0.0, 800.0, Zombie.DeathStrike.SABRE_FINISHER)
	zombie.set_physics_process(true)
	var inverse := stage.global_transform.affine_inverse()
	var half := Vector3(50.0, 0.5, 50.0)
	var peak_depth := 0.0
	var peak_gap := 0.0
	var cleared_lip := false
	var release := [0.0]
	zombie.tree_exiting.connect(func(): release[0] = zombie._corpse_age, CONNECT_ONE_SHOT)
	for frame in 90:
		await physics_frame
		if not is_instance_valid(zombie):
			break
		if not rig.running:
			continue
		peak_gap = maxf(peak_gap, rig.max_anchor_error())
		var over_floor := false
		for part in rig._physical_parts:
			var pose: Transform3D = inverse * part.body.global_transform
			var bounds: AABB = pose * AABB(-part.half_size, part.half_size * 2.0)
			if bounds.position.x >= half.x:
				continue
			over_floor = true
			if bounds.end.x > half.x and pose.origin.y >= half.y:
				var lowest: float = rig._floor_edge_minimum_y(pose, part.half_size, bounds, half)
				peak_depth = maxf(peak_depth, half.y - lowest)
		cleared_lip = cleared_lip or not over_floor
	check(peak_depth > 0.0 and peak_depth < (0.085 if baby else 0.12),
		"The sloped lip limits penetration of a partly supported ragdoll (baby: %s)" % baby)
	check(peak_gap < (0.075 if baby else 0.10), "The sloped lip keeps the source joints close (baby: %s)" % baby)
	check(cleared_lip and is_equal_approx(float(release[0]), 1.2), "The ragdoll clears the lip and expires at 1.2 s")
	print("LAB_SLOPE_EDGE baby=", baby, " depth_m=", peak_depth, " gap_m=", peak_gap, " release=", release[0])
	lab.free()
	await ticks(3)


func check_wall_handoff(repositioned: bool = false, overlaps_floor: bool = false) -> void:
	var lab = reference_lab()
	root.add_child(lab)
	current_scene = lab
	var wall := terrain(lab, Vector3(0, 1.0, -0.655), Vector3(6.0, 3.0, 0.4), 0.0)
	var group := lab.get_node("Zombies")
	var spawned: bool = group.spawn(lab.player, Basis.IDENTITY, lab.get_node("CombatEffects"))
	check(spawned, "A source zombie is available for the wall handoff")
	if not spawned:
		lab.free()
		return
	var zombie = group.get_child(0)
	zombie.set_physics_process(false)
	zombie.global_position = Vector3(0.0, -0.04 if overlaps_floor else 0.02, 0.0)
	zombie.rotation.y = 5.0 * PI / 4.0
	zombie.animation.play(zombie.IDLE, 0.0)
	zombie.animation.advance(0.40)
	if repositioned:
		zombie.global_position.x += 24.0
	await ticks(2)
	for i in 2:
		zombie.ragdoll.sample(1.0 / 60.0)
	if repositioned:
		zombie.global_position.x -= 24.0
		zombie.reset_physics_interpolation()
	var arm: PhysicalBone3D = zombie.ragdoll.bodies["Arm.R"]
	var rig: Skeleton3D = zombie.ragdoll.skeleton
	var pose := rig.global_transform * rig.get_bone_global_pose(arm.get_bone_id()) * arm.body_offset
	if overlaps_floor:
		var leg: PhysicalBone3D = zombie.ragdoll.bodies["Leg.L"]
		var leg_shape := (leg.get_child(0) as CollisionShape3D).shape as BoxShape3D
		var leg_pose := rig.global_transform * rig.get_bone_global_pose(leg.get_bone_id()) * leg.body_offset
		check((leg_pose * AABB(-leg_shape.size * 0.5, leg_shape.size)).position.y < 0.0,
			"The wall-handoff fixture also overlaps the top of the floor")
	zombie.take_hit(100, Vector3.RIGHT)
	zombie._update_death(1.0 / 60.0)
	var shift := arm.global_position - pose.origin
	check(absf(shift.y) < 0.001 and shift.z > 0.06 and shift.length() <= 0.12,
		"The arm near the wall retains the bounded horizontal handoff correction")
	check(zombie.ragdoll.handoff_error < 0.005, "Wall clearance translates the whole pose without a handoff snap")
	if repositioned:
		var inherited: Dictionary = zombie.ragdoll.inherited["Arm.R"]
		check(Vector3(inherited.linear).is_zero_approx() and Vector3(inherited.angular).is_zero_approx(),
			"Repositioning does not supply motion to the ragdoll")
	print("LAB_WALL_HANDOFF repositioned=", repositioned, " floor_overlap=", overlaps_floor, " shift=", shift,
		" error=", zombie.ragdoll.handoff_error)
	wall.free()
	lab.free()

func check_straddled_wall_handoff(clip: StringName, facing: float, source_frame: int, part: String) -> void:
	var lab = reference_lab()
	root.add_child(lab)
	current_scene = lab
	var wall := terrain(lab, Vector3(0.60, 1.5, 0), Vector3(0.30, 3.0, 20.0), 0.0)
	var group := lab.get_node("Zombies")
	lab.get_node("HUD/SpawnZombie").pressed.emit()
	check(group.get_child_count() == 1, "A source zombie is available for the straddled wall handoff")
	if group.get_child_count() != 1:
		lab.free()
		return
	var zombie = group.get_child(0)
	zombie.set_physics_process(false)
	zombie.global_position = Vector3(0, 0.02, 0)
	zombie.rotation.y = TAU * facing / 16.0
	await ticks(2)
	zombie.animation.stop()
	var rig: Skeleton3D = zombie.ragdoll.skeleton
	rig.reset_bone_poses()
	zombie.animation.play(zombie.IDLE, 0.0)
	zombie.animation.advance(0.0)
	var tracked := [rig.find_bone("J_Head"), rig.find_bone("J_R_Arm"), rig.find_bone("J_L_Arm"),
		rig.find_bone("J_R_Leg"), rig.find_bone("J_L_Leg")]
	var idle_rotations: Array[Quaternion] = []
	for bone: int in tracked:
		idle_rotations.append(rig.get_bone_pose_rotation(bone))
	zombie.animation.stop()
	rig.reset_bone_poses()
	zombie.animation.play(clip, 0.0)
	zombie.animation.advance(0.0)
	zombie.animation.seek(float(source_frame) / 30.0, true)
	var ragdoll = zombie.ragdoll
	ragdoll.sample(1.0 / 60.0)
	ragdoll.sample(1.0 / 60.0)
	var torso: Transform3D = ragdoll.current.Chest
	var source_rotations: Array[Quaternion] = []
	for bone: int in tracked:
		source_rotations.append(rig.get_bone_pose_rotation(bone))
	var limb: Transform3D = ragdoll.current[part]
	check(torso.origin.x < 0.45 and limb.origin.x > 0.55,
		"The source pose leaves a limb centre inside or across the wall")
	zombie.take_hit(100, Vector3.RIGHT, Vector2.ZERO, 0.0, 1150.0, zombie.DeathStrike.SABRE_FINISHER)
	zombie._update_death(1.0 / 60.0)
	var farthest := -INF
	for body: PhysicalBone3D in ragdoll.bodies.values():
		farthest = maxf(farthest, body.global_position.x)
	check(ragdoll.running and farthest < 0.45 and ragdoll.max_anchor_error() < 0.05,
		"The handoff places all linked bodies on the actor's side of the wall")
	check(absf(ragdoll.skeleton.global_position.x) <= 0.12 + 0.0001,
		"The handoff keeps the existing whole-pose translation limit")
	var idle_distance := 0.0
	var handoff_distance := 0.0
	for i in tracked.size():
		idle_distance += idle_rotations[i].angle_to(source_rotations[i])
		handoff_distance += rig.get_bone_pose_rotation(tracked[i]).angle_to(source_rotations[i])
	check(handoff_distance < idle_distance * 0.90,
		"The handoff retains more of the evaluated source pose than a full Idle reset")
	var handoff_gap: float = ragdoll.max_anchor_error()
	zombie.set_physics_process(true)
	var escaped := false
	for i in 90:
		await physics_frame
		if not ragdoll.running:
			break
		for body: PhysicalBone3D in ragdoll.bodies.values():
			farthest = maxf(farthest, body.global_position.x)
		escaped = escaped or farthest > 0.75
	check(not escaped, "The launch keeps all six body centres on the near side through contact")
	print("LAB_STRADDLED_WALL clip=", clip, " farthest=", farthest, " handoff_gap=", handoff_gap, " branch_change=", handoff_distance, " idle_change=", idle_distance)
	wall.free()
	lab.free()

func check_wall_pinned_joint(floor_contact := false) -> void:
	var lab = reference_lab()
	root.add_child(lab)
	current_scene = lab
	await ticks(12)
	var group := lab.get_node("Zombies")
	group._spawn_serial = 6 if floor_contact else 29
	lab.get_node("HUD/SpawnZombie").pressed.emit()
	if group.get_child_count() != 1:
		check(false, "The wall-pinned joint fixture loads a source zombie")
		lab.free()
		return
	var wall := terrain(lab, Vector3(4.5, 1.5, 0), Vector3(0.30, 3.0, 18.0), 0.0)
	var zombie = group.get_child(0)
	if not floor_contact:
		zombie.set_physics_process(false)
	await ticks(2)
	zombie.set_physics_process(false)
	zombie.global_position = Vector3(1.35, 0.02, -4.05) if floor_contact else Vector3(4.05, 0.02, -2.25)
	zombie.rotation.y = -2.8697657585144 if floor_contact else 2.913067
	zombie.animation.stop()
	zombie.ragdoll.skeleton.reset_bone_poses()
	zombie.animation.play(&"Zombie_Walk" if floor_contact else &"Zombie_Walk_Variant2")
	zombie.animation.advance(0.0)
	zombie.animation.seek(0.69999988079071 if floor_contact else 0.30, true)
	var ragdoll = zombie.ragdoll
	for i in 2:
		ragdoll.sample(1.0 / 60.0)
	zombie.take_hit(100, Vector3.RIGHT, Vector2.ZERO, 0.0, 1150.0, zombie.DeathStrike.SABRE_FINISHER)
	zombie.set_physics_process(true)
	var peak := 0.0
	var farthest := -INF
	var lowest_corner := INF
	for i in 90:
		await physics_frame
		if not ragdoll.running:
			continue
		peak = maxf(peak, ragdoll.max_anchor_error())
		if floor_contact and not zombie._corpse_landed:
			lowest_corner = minf(lowest_corner, ragdoll.minimum_corner_y())
		for body: PhysicalBone3D in ragdoll.bodies.values():
			farthest = maxf(farthest, body.global_position.x)
	var limit := 0.125 if floor_contact else 0.118
	check(peak > 0.0 and peak < limit, "The %s stays within the Lab recovery limit" %
		("hip at first floor contact" if floor_contact else "wall-pinned shoulder"))
	check(farthest < 4.65, "The wall-pinned ragdoll stays on the near side")
	if floor_contact:
		check(lowest_corner >= -0.013, "The hip correction keeps the first contact inside the floor tolerance")
	print("LAB_WALL_PINNED_JOINT floor_contact=", floor_contact, " peak=", peak,
		" farthest=", farthest, " lowest_corner=", lowest_corner)
	wall.free()
	lab.free()

func check_edge_landing_gravity() -> void:
	var lab = reference_lab()
	root.add_child(lab)
	current_scene = lab
	lab.get_node("HUD/SpawnZombie").pressed.emit()
	var group := lab.get_node("Zombies")
	check(group.get_child_count() == 1, "A source zombie is available for the floor-edge replay")
	if group.get_child_count() != 1:
		lab.free()
		return
	var zombie = group.get_child(0)
	zombie.set_physics_process(false)
	zombie.global_position = Vector3(45.0, 0.02, 0.0)
	zombie.animation.play(zombie.IDLE, 0.0)
	zombie.animation.advance(0.0)
	await ticks(2)
	zombie.take_hit(100, Vector3.RIGHT)
	zombie._update_death(1.0 / 60.0)
	# Hold a captured pose close enough to the floor for the no-contact
	# fallback, then translate every rigid part past the platform edge.
	var y_offset: float = 0.008 - zombie.ragdoll.minimum_corner_y()
	for body: PhysicalBone3D in zombie.ragdoll.bodies.values():
		body.global_position.y += y_offset
	var head: PhysicalBone3D = zombie.ragdoll.bodies.Head
	var motion: Dictionary = zombie.ragdoll.contact_motion()
	motion.supports = 0
	zombie._landing_age = 0.0
	zombie._update_landing_forces(0.2, false, false, motion)
	check(is_equal_approx(head.gravity_scale, 1.0), "A near-floor pose above the platform retains landing gravity")
	var overhang := head.get_child(0) as CollisionShape3D
	var head_half := (overhang.shape as BoxShape3D).size * 0.5
	var bounds := head.global_transform * AABB(-head_half, 2.0 * head_half)
	var floor_shape := lab.get_node("Ground/Collision") as CollisionShape3D
	var edge := floor_shape.global_position.x + (floor_shape.shape as BoxShape3D).size.x * 0.5
	head.global_position += Vector3(edge - bounds.get_center().x, -0.08 - bounds.position.y, 0.0)
	zombie._update_landing_forces(1.0 / 60.0, false, false, motion)
	check(is_equal_approx(head.gravity_scale, 1.0),
		"An overhanging head does not mask a near-floor foot during a brief gap in contacts")
	for body: PhysicalBone3D in zombie.ragdoll.bodies.values():
		body.global_position.x += 8.0
	zombie._update_landing_forces(1.0 / 60.0, false, false, motion)
	check(is_equal_approx(head.gravity_scale, zombie._gravity_scale(zombie.ZOMBIE_GRAVITY)),
		"A corpse entirely beyond the floor edge returns to flight gravity")
	# On a 45-degree roll, the lowest corner overhangs the edge by 6 cm.
	# The first part of the head above the platform is therefore 6 cm higher.
	var tilt := Basis(Vector3.BACK, PI / 4.0)
	var low_corner := tilt * Vector3(-head_half.x, -head_half.y, 0.0)
	var floor_top := floor_shape.global_position.y + (floor_shape.shape as BoxShape3D).size.y * 0.5
	head.global_transform = Transform3D(tilt, Vector3(edge + 0.06, floor_top - 0.05, 0.0) - low_corner)
	zombie._update_landing_forces(0.2, true, false, motion)
	check(is_equal_approx(head.gravity_scale, 1.0),
		"A rolling head 1 cm above the platform retains landing gravity even when its lowest corner overhangs")
	head.global_position.y += 0.05
	zombie._update_landing_forces(1.0 / 60.0, true, false, motion)
	check(is_equal_approx(head.gravity_scale, zombie._gravity_scale(zombie.ZOMBIE_GRAVITY)),
		"A head 6 cm clear of the platform returns to flight gravity even when its overhanging corner is level with it")
	print("LAB_EDGE_GRAVITY scale=", head.gravity_scale)
	lab.free()

func check_wall_rebound(serial: int, origin: Vector3, facing: float, clip: StringName, phase: float,
		part := "Head", peak_limit := 0.115, first_contact := false, overlap_limit := INF,
		during_landing := false) -> void:
	var lab = reference_lab()
	root.add_child(lab)
	current_scene = lab
	await ticks(12)
	var group := lab.get_node("Zombies")
	group._spawn_serial = serial
	lab.get_node("HUD/SpawnZombie").pressed.emit()
	if group.get_child_count() != 1:
		check(false, "The wall rebound fixture loads a source zombie")
		lab.free()
		return
	var wall := terrain(lab, Vector3(4.5, 1.5, 0), Vector3(0.30, 3.0, 18.0), 0.0)
	await ticks(2)
	var zombie = group.get_child(0)
	zombie.set_physics_process(false)
	zombie.global_position = origin
	zombie.rotation.y = facing
	zombie.animation.stop()
	var ragdoll = zombie.ragdoll
	ragdoll.skeleton.reset_bone_poses()
	zombie.animation.play(clip)
	zombie.animation.advance(0.0)
	zombie.animation.seek(phase, true)
	for i in 2:
		ragdoll.sample(1.0 / 60.0)
	zombie.take_hit(100, Vector3.RIGHT, Vector2.ZERO, 0.0, 1150.0, zombie.DeathStrike.SABRE_FINISHER)
	zombie.set_physics_process(true)
	var peak := 0.0
	var farthest := -INF
	var overlap := 0.0
	var rebounded := false
	var reached_wall := false
	for i in 90:
		await physics_frame
		if not ragdoll.running:
			continue
		peak = maxf(peak, ragdoll.max_anchor_error())
		for body: PhysicalBone3D in ragdoll.bodies.values():
			farthest = maxf(farthest, body.global_position.x)
		var body: PhysicalBone3D = ragdoll.bodies[part]
		var state := PhysicsServer3D.body_get_direct_state(body.get_rid())
		if overlap_limit < INF:
			var collider := body.get_child(0) as CollisionShape3D
			var box := collider.shape as BoxShape3D
			var extent := (state.transform * collider.transform) * AABB(-box.size * 0.5, box.size)
			overlap = maxf(overlap, extent.end.x - 4.35)
		var flight_gravity := is_equal_approx(state.total_gravity.y, -50.0)
		if first_contact and reached_wall and state.linear_velocity.x < -1.0 and flight_gravity:
			rebounded = true
		for contact in state.get_contact_count():
			if state.get_contact_collider_object(contact) != wall:
				continue
			if during_landing and zombie._corpse_landed and state.linear_velocity.x < -0.1 and state.linear_velocity.y < -0.5:
				rebounded = true
			if state.linear_velocity.x > 1.0:
				reached_wall = reached_wall or flight_gravity
			if not during_landing and state.linear_velocity.x < -1.0:
				rebounded = rebounded or flight_gravity
	if first_contact:
		check(reached_wall, "%s reaches the side wall while moving inward under flight gravity" % part)
	if during_landing:
		check(rebounded, "The head moves outward and downward at the wall during the landing roll")
	else:
		check(rebounded, "%s rebounds from the side wall under flight gravity" % part)
	check(peak > 0.0 and peak < peak_limit, "The %s joint stays attached through the side impact (%s)" % [part, serial])
	check(farthest < 4.65, "The ragdoll stays on the near side of the rebound fixture wall")
	if overlap_limit < INF:
		check(overlap < overlap_limit, "The leading box limits its overlap with the side wall")
	print("LAB_WALL_REBOUND serial=", serial, " part=", part, " peak=", peak,
		" farthest=", farthest, " rebound=", rebounded, " overlap=", overlap)
	lab.free()

func check_corner_ragdoll(seed: int, settle_seconds: float, should_settle := true, landing_gravity := -1.0,
		max_anchor_gap := INF, strike: Zombie.DeathStrike = Zombie.DeathStrike.SABRE_FINISHER,
		strength := 1150.0, shared_wall := false, fixture := CornerFixture.NONE, tuning := Vector2.ONE,
		wall_yaw := 0.0, pose := &"") -> void:
	var lab := reference_lab(String(pose).begins_with("Zombie_AS_"))
	root.add_child(lab)
	current_scene = lab
	var frozen := fixture in [CornerFixture.PINCHED_ARM_FROZEN_WALLS, CornerFixture.FROZEN_WALLS]
	var layout: Node3D = lab
	if wall_yaw != 0.0:
		layout = Node3D.new()
		layout.rotation.y = wall_yaw
		lab.add_child(layout)
	var first_wall := terrain(layout, Vector3(4.5, 1.5, -1.85), Vector3(0.30, 3.0, 12.4), 0.0, frozen)
	var second_wall := terrain(layout, Vector3(-1.70, 1.5, 4.5), Vector3(12.7, 3.0, 0.30), 0.0, frozen)
	if shared_wall:
		second_wall.get_child(0).reparent(first_wall)
		second_wall.free()
		second_wall = first_wall
	if fixture in [CornerFixture.SUPPORT_BEVEL, CornerFixture.PINCHED_ARM, CornerFixture.PINCHED_ARM_FROZEN_WALLS]:
		var bevel_face := terrain(lab, Vector3(4.35, 0.73, 4.35), Vector3(0.10, 1.46, 0.26), 0.0)
		bevel_face.rotation.y = -PI / 4.0
	var group := lab.get_node("Zombies")
	group._spawn_serial = 1800 + seed
	lab.get_node("HUD/SpawnZombie").pressed.emit()
	if group.get_child_count() != 1:
		check(false, "The closed corner fixture loads a source zombie")
		lab.free()
		return
	var zombie = group.get_child(0)
	zombie.set_physics_process(false)
	var rng := RandomNumberGenerator.new()
	rng.seed = 472031 + seed
	var gap := rng.randf_range(0.47, 0.70) if seed % 128 < 64 else rng.randf_range(0.9, 3.0)
	zombie.global_position = Vector3(4.35 - gap, 0.02, 4.35 - gap + rng.randf_range(-0.035, 0.035))
	zombie.rotation.y = rng.randf_range(-PI, PI) + wall_yaw
	if layout != lab:
		zombie.global_position = layout.to_global(zombie.global_position)
	zombie.animation.stop()
	zombie.ragdoll.skeleton.reset_bone_poses()
	var clip: StringName = pose if pose != &"" else (zombie.ATTACK if seed % 2 == 0 else zombie.WALK_CLIPS[seed % 3])
	if not zombie.animation.has_animation(clip):
		check(false, "The corner fixture needs its source pose")
		lab.free()
		return
	zombie.animation.play(clip)
	zombie.animation.advance(0.0)
	zombie.animation.seek(rng.randf_range(0.05, 0.40), true)
	await ticks(2)
	for i in 2:
		zombie.ragdoll.sample(1.0 / 60.0)
	var direction := Vector3(1, 0, 1).normalized().rotated(Vector3.UP, rng.randf_range(-0.18, 0.18))
	zombie.ragdoll_launch_multiplier = tuning.x
	zombie.ragdoll_gravity_multiplier = tuning.y
	zombie.take_hit(100, layout.global_basis * direction if layout != lab else direction, Vector2.ZERO, 0.0, strength, strike)
	zombie.set_physics_process(true)
	var last_simulated: Array[Transform3D] = []
	var skeleton: Skeleton3D = zombie.ragdoll.skeleton
	skeleton.skeleton_updated.connect(func() -> void:
		if zombie.ragdoll.running:
			last_simulated.clear()
			for bone in skeleton.get_bone_count():
				last_simulated.append(skeleton.get_bone_global_pose(bone)))
	var peak_gap := 0.0
	var farthest := 0.0
	var walls_hit := {}
	var corner_samples := 0
	var missed_corner_samples := 0
	var used_handoff := false
	for i in roundi(settle_seconds * 60.0):
		await physics_frame
		if zombie._corpse_parked:
			break
		if not zombie.ragdoll.running:
			continue
		used_handoff = used_handoff or zombie.ragdoll._wall_handoff_frame >= 0
		peak_gap = maxf(peak_gap, zombie.ragdoll.max_anchor_error())
		var upper_wall_faces := 0
		for part: PhysicalBone3D in zombie.ragdoll.bodies.values():
			var position := layout.to_local(part.global_position) if layout != lab else part.global_position
			farthest = maxf(farthest, maxf(position.x, position.z))
			var state := PhysicsServer3D.body_get_direct_state(part.get_rid())
			for index in state.get_contact_count():
				var collider := state.get_contact_collider_object(index)
				if collider == first_wall:
					var face := state.get_contact_collider_shape(index) if shared_wall else 0
					walls_hit[face] = true
					if fixture == CornerFixture.SUPPORT_BEVEL and part in [zombie.ragdoll.bodies.Head, zombie.ragdoll.bodies.Chest]:
						var normal := state.get_contact_local_normal(index)
						if (face == 0 and absf(normal.x) > 0.99) or (face == 1 and absf(normal.z) > 0.99):
							upper_wall_faces |= 1 << face
				elif collider == second_wall:
					walls_hit[1] = true
		if fixture == CornerFixture.SUPPORT_BEVEL and upper_wall_faces == 3 and zombie.ragdoll.contact_motion().leg_supported:
			corner_samples += 1
			missed_corner_samples += int(not zombie.ragdoll.has_flat_corner_brace())
	check(walls_hit.size() == 2 and farthest < 4.65,
		"The corner ragdoll %d meets both faces and stays on the near side" % seed)
	check(zombie._corpse_parked == should_settle and (not should_settle or zombie.ragdoll.bodies.is_empty()),
		"The corner ragdoll %d has the expected rest state" % seed)
	if fixture == CornerFixture.SUPPORT_BEVEL:
		check(corner_samples > 0 and missed_corner_samples == 0,
			"The bevel leaves both supporting wall faces visible to the corner check")
		print("LAB_BEVELED_CORNER samples=", corner_samples, " missed=", missed_corner_samples)
	elif fixture in [CornerFixture.PINCHED_ARM, CornerFixture.PINCHED_ARM_FROZEN_WALLS]:
		check(used_handoff, "The pinched right arm is corrected before the first ragdoll step")
	if should_settle and zombie._corpse_parked:
		var pose_matches := last_simulated.size() == skeleton.get_bone_count()
		for bone in last_simulated.size():
			pose_matches = pose_matches and last_simulated[bone].is_equal_approx(skeleton.get_bone_global_pose(bone))
		check(pose_matches, "The corner ragdoll %d retains its final simulated pose" % seed)
	if max_anchor_gap < INF:
		check(peak_gap > 0.0 and peak_gap < max_anchor_gap,
			"Limb joints stay connected during the corner collision (%d, strike %d, %.3f m)" % [seed, strike, peak_gap])
	if landing_gravity >= 0.0 and not zombie._corpse_parked:
		var head: PhysicalBone3D = zombie.ragdoll.bodies.Head
		check(is_equal_approx(head.gravity_scale, landing_gravity), "The corner ragdoll %d uses the expected gravity" % seed)
	print("LAB_CORNER seed=", seed, " shared_wall=", shared_wall, " frozen=", frozen,
		" gap=", peak_gap, " farthest=", farthest, " walls=", walls_hit.size(),
		" parked=", zombie._corpse_parked, " seconds=", zombie._corpse_age)
	lab.free()

func check_wall_brace_impact(seed: int, wall_angle: float, strike_angle: float, attack: String,
		sword: bool, clip: StringName, launch_percent := 1000.0, combo_index := 0) -> void:
	var lab := reference_lab(String(clip).begins_with("Zombie_AS_"))
	root.add_child(lab)
	current_scene = lab
	lab.player.set_physics_process(false)
	for frame in 10:
		await process_frame
	lab.get_node("HUD/RagdollTuning/Launch/Slider").value = launch_percent
	var corner := Node3D.new()
	lab.add_child(corner)
	corner.rotation.y = deg_to_rad(wall_angle)
	terrain(corner, Vector3(6.0, 4.0, 0.0), Vector3(0.25, 8.0, 30.0), 0.0)
	terrain(corner, Vector3(0.0, 4.0, 0.20), Vector3(30.0, 8.0, 0.25), 0.0)
	var group := lab.get_node("Zombies")
	group._spawn_serial = seed
	lab.get_node("HUD/SpawnZombie").pressed.emit()
	check(group.get_child_count() == 1, "The wall brace fixture loads an adult zombie")
	if group.get_child_count() != 1:
		lab.free()
		return
	var zombie := group.get_child(0) as Zombie
	zombie.set_physics_process(false)
	zombie.global_position = corner.to_global(Vector3(3.0, 0.02, 2.0))
	zombie.rotation.y = seed * 0.47 + corner.rotation.y
	zombie.animation.play(clip)
	zombie.animation.advance(0.0)
	zombie.animation.seek(zombie.animation.get_animation(clip).length * (float(seed % 10) * 0.1), true)
	await physics_frame
	for sample in 2:
		zombie.ragdoll.sample(1.0 / 60.0)
	var angle := deg_to_rad(strike_angle)
	var direction := Vector3(cos(angle), 0.0, sin(angle))
	group.sword_equipped = sword
	var strike: Dictionary = group.AIR_STRIKE if attack == "AirAttack" else group.SABRE_STRIKES[combo_index]
	if sword:
		strike = group.SWORD_STRIKES[0]
	zombie.health = 1
	group._apply_contact(zombie, zombie.combat_center(), attack, combo_index, seed, strike, direction, false,
		zombie.global_position - direction)
	zombie.set_physics_process(true)

	var landed := -1
	var parked := -1
	var crossed := false
	for frame in 284:
		await physics_frame
		if zombie._corpse_landed and landed < 0:
			landed = frame
		if zombie._corpse_parked:
			parked = frame
			break
		if not zombie.ragdoll.running:
			continue
		for body: PhysicalBone3D in zombie.ragdoll.bodies.values():
			var local := corner.to_local(body.global_position)
			crossed = crossed or (local.y > 0.0 and local.y < 7.9 and (local.x > 6.13 or local.z < 0.07))
	check(landed > 20 and parked > landed + 30 and zombie.ragdoll.bodies.is_empty() and not crossed,
		"An adult zombie braced against a wall settles after the initial bounce (case %d)" % seed)
	print("LAB_WALL_BRACE_IMPACT launch=", launch_percent, " seed=", seed, " landed=", landed, " parked=", parked, " crossed=", crossed)
	lab.free()


func stacked_wall_lab(seam: float) -> Node3D:
	var lab = reference_lab()
	root.add_child(lab)
	current_scene = lab
	lab.player.set_physics_process(false)
	lab.player.position = Vector3(-8.0, 0.0, -8.0)
	var wall := StaticBody3D.new()
	# Two stacked boxes make one continuous face, with a seam at arm height.
	for dimensions in [[Vector3(4.5, 1.5, 0.0), Vector3(0.30, 3.0, 20.0)],
			[Vector3(-2.0, seam * 0.5, 4.5), Vector3(12.7, seam, 0.30)],
			[Vector3(-2.0, (3.0 + seam) * 0.5, 4.5), Vector3(12.7, 3.0 - seam, 0.30)]]:
		var box := BoxShape3D.new()
		box.size = dimensions[1]
		var collider := CollisionShape3D.new()
		collider.shape = box
		collider.position = dimensions[0]
		wall.add_child(collider)
	lab.add_child(wall)
	await ticks(2)
	return lab


func launch_at_stacked_wall(lab: Node3D, seed: int, strength: float, clip: StringName) -> Zombie:
	var group := lab.get_node("Zombies")
	group._spawn_serial = 3700 + seed
	lab.get_node("HUD/SpawnZombie").pressed.emit()
	if group.get_child_count() != 1:
		check(false, "The stacked-wall fixture loads a source zombie")
		return null
	var zombie := group.get_child(0) as Zombie
	zombie.set_physics_process(false)
	var rng := RandomNumberGenerator.new()
	rng.seed = 402910 + seed
	var gap := rng.randf_range(0.48, 0.75) if seed % 2 == 0 else rng.randf_range(0.85, 2.20)
	zombie.position = Vector3(4.35 - gap, 0.0, 4.35 - gap + rng.randf_range(-0.45, 0.45) * 0.12)
	zombie.rotation.y = rng.randf_range(-PI, PI)
	var direction := Vector3(1, 0, 1).normalized().rotated(Vector3.UP, rng.randf_range(-0.20, 0.20))
	var phase := rng.randf_range(0.0, 1.0)
	zombie.reset_physics_interpolation()
	await ticks(2)
	zombie.animation.stop()
	zombie.ragdoll.skeleton.reset_bone_poses()
	zombie.animation.play(clip, 0.0)
	zombie.animation.advance(0.0)
	zombie.animation.seek(phase * zombie.animation.get_animation(clip).length, true)
	zombie.ragdoll.sample(1.0 / 60.0)
	zombie.ragdoll.sample(1.0 / 60.0)
	zombie.take_hit(100, direction, Vector2.ZERO, 0.0, strength, Zombie.DeathStrike.SABRE_FINISHER)
	zombie.set_physics_process(true)
	return zombie


func check_stacked_wall_handoff(seam: float, seed: int, strength: float, clips: Array[StringName]) -> void:
	var lab := await stacked_wall_lab(seam)
	for clip in clips:
		var zombie := await launch_at_stacked_wall(lab, seed, strength, clip)
		if zombie == null:
			break
		var peak_gap := 0.0
		var farthest := 0.0
		for tick in 120:
			await physics_frame
			if zombie._corpse_parked:
				break
			peak_gap = maxf(peak_gap, zombie.ragdoll.max_anchor_error())
			for body: PhysicalBone3D in zombie.ragdoll.bodies.values():
				farthest = maxf(farthest, maxf(body.global_position.x, body.global_position.z))
		check(zombie.ragdoll._wall_handoff_frame >= 0 and zombie._corpse_parked,
			"The stacked-wall ragdoll corrects its launch pose and comes to rest (%s)" % clip)
		check(peak_gap < 0.14 and farthest < 4.65,
			"The shoulder clears the wall seam without stretching or crossing the wall (%s, %.3f m)" % [clip, peak_gap])
		print("LAB_STACKED_WALL clip=", clip, " seam=", seam, " gap=", peak_gap, " farthest=", farthest,
			" settled=", zombie._corpse_parked)
		zombie.free()
	lab.free()


func check_one_foot_stacked_wall_landing() -> void:
	var lab := await stacked_wall_lab(1.35)
	# Reuse the same corner for both launches to cover a second combat contact.
	var first := await launch_at_stacked_wall(lab, 62, 800.0, &"Zombie_ExpressiveWalk")
	if first == null:
		lab.free()
		return
	await ticks(294)
	check(first._corpse_landed, "The first launch lands after sliding down the stacked wall")
	first.free()
	var zombie := await launch_at_stacked_wall(lab, 95, 800.0, &"Zombie_ExpressiveWalk")
	if zombie == null:
		lab.free()
		return
	var result := await measure_braced_landing(zombie)
	check(result.landing >= 1.5 and result.landing <= 2.15, "A supported one-foot wall brace enters the normal landing blend")
	check(result.samples >= 30 and result.peak_step < 0.004,
		"The late one-foot brace stays simulated with less than 4 mm of torso movement per step")
	print("LAB_STACKED_WALL_LANDING landing=", result.landing, " late_step=", result.peak_step, " samples=", result.samples)
	lab.free()


func check_sustained_wall_landing() -> void:
	var lab := await stacked_wall_lab(1.08)
	var zombie := await launch_at_stacked_wall(lab, 105, 1150.0, &"Zombie_ExpressiveRun")
	if zombie != null:
		var result := await measure_braced_landing(zombie)
		check(result.landing >= 2.0 and result.landing <= 3.2,
			"The long one-foot wall brace enters landing after the initial tumble")
		check(result.samples >= 30 and result.peak_step < 0.0015,
			"The planted zombie simulates with less than 1.5 mm of late torso movement per step")
		print("LAB_SUSTAINED_WALL_LANDING ", result)
	lab.free()


func measure_braced_landing(zombie: Zombie) -> Dictionary:
	var landing := INF
	var previous_chest := Vector3.INF
	var peak_late_step := 0.0
	var measured_steps := 0
	for tick in 294:
		await physics_frame
		if zombie._corpse_parked:
			break
		if zombie._corpse_landed and not is_finite(landing):
			landing = zombie._corpse_age
		if zombie._corpse_age < 3.5 or not zombie.ragdoll.running:
			continue
		var chest: Vector3 = zombie.ragdoll.bodies.Chest.global_position
		if previous_chest.is_finite():
			peak_late_step = maxf(peak_late_step, previous_chest.distance_to(chest))
			measured_steps += 1
		previous_chest = chest
	return {"landing": landing, "peak_step": peak_late_step, "samples": measured_steps}


func check_wall_shoulder_rebound(seam: float, seed: int, clip: StringName, gap_limit: float,
		landing_time := INF) -> void:
	var lab := await stacked_wall_lab(seam)
	var zombie := await launch_at_stacked_wall(lab, seed, 1150.0, clip)
	if zombie == null:
		lab.free()
		return
	var peak_gap := 0.0
	var landing := INF
	var farthest := 0.0
	for tick in 48:
		await physics_frame
		if not zombie.ragdoll.running:
			continue
		peak_gap = maxf(peak_gap, zombie.ragdoll.max_anchor_error())
		for body: PhysicalBone3D in zombie.ragdoll.bodies.values():
			farthest = maxf(farthest, maxf(body.global_position.x, body.global_position.z))
		if zombie._corpse_landed and not is_finite(landing):
			landing = zombie._corpse_age
	check(zombie.ragdoll._wall_handoff_frame < 0, "The shoulder hits the wall after a clean launch")
	if is_finite(landing_time):
		check(is_equal_approx(landing, landing_time), "The shoulder rebound keeps its first landing time")
	check(peak_gap < gap_limit and farthest < 4.35,
		"The shoulder stays connected during a corner rebound (%s at seam %.2f m, gap %.3f m)" % [clip, seam, peak_gap])
	print("LAB_WALL_SHOULDER_REBOUND clip=", clip, " seam=", seam, " gap=", peak_gap, " farthest=", farthest,
		" landing=", landing)
	lab.free()


func check_wall_entry_rays() -> void:
	var rig := preload("res://scripts/mechanic_lab_ragdoll.gd").new()
	var fixture := Node3D.new()
	root.add_child(fixture)
	fixture.add_child(rig)
	var wall := AABB(Vector3(0.0, 0.0, -1.0), Vector3(0.3, 2.0, 2.0))
	terrain(fixture, wall.get_center(), wall.size, 0.0)
	await ticks(2)
	# Recreate the single-wall neighborhood established during a handoff.
	rig._handoff_ray_region = wall.grow(1.0)
	rig._handoff_region_wall = wall
	rig._handoff_region_floor = AABB(Vector3(-2, -1, -2), Vector3(4, 1, 4))
	rig._handoff_ray.collision_mask = 1
	var space := fixture.get_world_3d().direct_space_state
	var outside := Vector3(-0.02, 1.0, 0.0)
	var inside := Vector3(0.02, 1.0, 0.0)
	check(not rig._wall_ray_crosses(space, outside, inside, Vector3.ZERO, 0.0, {}),
		"Wall handoff ignores ray travel below the existing anchor tolerance")
	check(not rig._wall_ray_crosses(space, inside, Vector3(-0.12, 1.0, 0.0), Vector3.ZERO, 0.0, {}),
		"A wall ray starting inside the box keeps the native ray semantics")
	check(rig._wall_ray_crosses(space, Vector3(-0.12, 1.0, 0.0), inside, Vector3.ZERO, 0.0, {}),
		"An exterior ray reaching the same wall interior rejects the pose")
	fixture.free()

func check_free_arm_at_compound_wall() -> void:
	var lab: Node3D = reference_lab()
	root.add_child(lab)
	current_scene = lab
	var wall := terrain(lab, Vector3(0, 1.5, 4.50), Vector3(12, 3, 0.30), 0.0)
	var other := terrain(lab, Vector3(4.50, 1.5, 0), Vector3(0.30, 3, 12), 0.0)
	other.get_child(0).reparent(wall)
	other.free()
	var group := lab.get_node("Zombies")
	lab.get_node("HUD/SpawnZombie").pressed.emit()
	if group.get_child_count() != 1:
		check(false, "The compound shoulder fixture loads an adult")
		lab.free()
		return
	var zombie := group.get_child(0) as Zombie
	var ragdoll := zombie.ragdoll
	zombie.set_physics_process(false)
	zombie.global_position = Vector3(0, 3.0, 0)
	await ticks(1)
	for sample in 2:
		ragdoll.sample(1.0 / 60.0)
	zombie.take_hit(100, Vector3.FORWARD, Vector2.ZERO, 0.0, 1150.0, Zombie.DeathStrike.SABRE_FINISHER)
	zombie.set_physics_process(true)
	await ticks(1)
	zombie.set_physics_process(false)
	check(ragdoll.running and ragdoll._wall_handoff_frame < 0, "The compound shoulder starts from a clean launch")
	if not ragdoll.running:
		lab.free()
		return
	var limb: PhysicalBone3D = ragdoll.bodies["Arm.L"]
	var chest: PhysicalBone3D = ragdoll.bodies.Chest
	var arm := PhysicsServer3D.body_get_direct_state(limb.get_rid())
	var core := PhysicsServer3D.body_get_direct_state(chest.get_rid())
	# Restore the third-step compound-wall sample independently of solver ordering.
	var start := Transform3D(Basis(Quaternion(-0.19653854, 0.93974185, 0.12168454, -0.25189444)),
		Vector3(3.00102735, 1.58355558, 3.96992183))
	core.transform = Transform3D(Basis(Quaternion(-0.00200266, -0.59945297, 0.79507399, 0.09224670)),
		Vector3(3.90424490, 1.29187953, 3.90114474))
	var joint: Dictionary = ragdoll.source_joints["Arm.L"]
	var parent_frame: Transform3D = joint.parent_frame
	var child_frame: Transform3D = joint.child_frame
	arm.transform = start
	arm.linear_velocity = Vector3(-22.0, -8.5, -0.9)
	var linear := arm.linear_velocity
	var angular := arm.angular_velocity
	var orientation := arm.transform.basis
	var overlap := ragdoll._deepest_contact(ragdoll._terrain_contact_points(limb, arm, Vector3.ZERO))
	check(arm.get_contact_count() == 0 and overlap > 0.02 and overlap < 0.035,
		"The released arm still starts inside a shallow wall overlap")
	ragdoll._slide_wall_shoulder_anchors()
	var gap := (core.transform * parent_frame).origin.distance_to((arm.transform * child_frame).origin)
	check(gap < 0.06 and ragdoll._terrain_contact_points(limb, arm, Vector3.ZERO).is_empty(),
		"The free shoulder can return to its source anchor through a clear path")
	check(arm.transform.basis.is_equal_approx(orientation) and arm.linear_velocity == linear and arm.angular_velocity == angular,
		"The shoulder correction preserves rotation and rebound velocities")
	print("LAB_COMPOUND_FREE_ARM gap=", gap, " start_overlap=", overlap)
	lab.free()


func choose_arena(picker: OptionButton, index: int) -> void:
	picker.select(index)
	picker.item_selected.emit(index)

func arena_ray(lab: Node3D, from: Vector3, to: Vector3) -> Dictionary:
	return lab.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1))

func check_arena_layout(lab: Node3D, selector: OptionButton) -> void:
	check(not selector.disabled and selector.item_count == 5 and selector.selected == 0, "Empty arena is default")
	var fixtures := lab.get_node("ArenaFixtures") as Node3D
	var group := lab.get_node("Zombies")
	var floor := lab.get_node("Ground/Collision") as CollisionShape3D
	var player := lab.get_node("Actors/Player") as CharacterBody3D
	await ticks(2)
	check(fixtures.get_child_count() == 0 and group.has_only_lab_floor(floor), "Default arena has just the ground")
	var rear := Vector3(0, 1.15, -4.875)
	player.global_position = Vector3(rear.x, .03, rear.z)
	await ticks(2)
	choose_arena(selector, 1)
	check(selector.selected == 0 and fixtures.get_child_count() == 0, "Wall cannot be placed through player")
	player._reset_map_actor_at(Vector3(0, 0.03, -3.12), PI)
	await ticks(2)
	lab.get_node("HUD/SpawnBabyZombie").pressed.emit()
	check(group.get_child_count() == 1, "Baby zombie can spawn on the open runway")
	if group.get_child_count() == 1:
		var baby := group.get_child(0) as Zombie
		check(baby.position.z < -4.5, "The open spawn point is in the proposed wall")
		choose_arena(selector, 1)
		check(selector.selected == 0, "Wall cannot be placed through a baby zombie")
		baby.free()
	choose_arena(selector, 1)
	await ticks(2)
	var hit := arena_ray(lab, Vector3(0, 1, -2), Vector3(0, 1, -6))
	check(fixtures.get_child_count() == 1 and hit.get("collider") == fixtures.get_node_or_null("RearWall"), "Rear wall blocks level rays")
	check(not group.has_only_lab_floor(floor), "Fixture disables the open-floor shortcut")
	var cursor := lab.get_node("HUD/CrowdSpawnCount") as OptionButton
	cursor.select(cursor.get_item_index(25))
	lab.get_node("HUD/SpawnCrowd").pressed.emit()
	for frame in 120:
		await process_frame
		if not lab.get_node("HUD/SpawnCrowd").disabled:
			break
	check(group.get_child_count() == 25, "The public crowd button still spawns a full batch beside the wall")
	var wall := fixtures.get_node("RearWall") as StaticBody3D
	var shape := wall.get_node("Collision") as CollisionShape3D
	var size: Vector3 = (shape.shape as BoxShape3D).size
	var bounds := AABB(wall.position - size * .5, size)
	for zombie: Node3D in group.get_children():
		check(not bounds.grow(0.43).has_point(Vector3(zombie.position.x, 0.01, zombie.position.z)),
			"Spawn clearance keeps every adult capsule out of the wall")
		zombie.free()
	choose_arena(selector, 2)
	await ticks(2)
	check(fixtures.get_child_count() == 2 and fixtures.get_child(0) == wall, "Corner adds one wall without rebuilding rear")
	var corner_hit := arena_ray(lab, Vector3(-2, 1, -2), Vector3(-6, 1, -2))
	check(corner_hit.get("collider") == fixtures.get_node_or_null("SideWall"), "Second wall blocks the perpendicular ray")
	var preset: Dictionary = lab._capture_tuning()
	choose_arena(selector, 0)
	await ticks(2)
	check(fixtures.get_child_count() == 0 and group.has_only_lab_floor(floor), "Restoring empty recertifies the open floor")
	check(arena_ray(lab, Vector3(0, 1, -2), Vector3(0, 1, -6)).is_empty(), "Removing layout releases its collision")
	lab._apply_tuning(preset)
	check(selector.selected == 2 and fixtures.get_child_count() == 2, "Preset restores the selected terrain fixture")
	var legacy := preset.duplicate()
	legacy.erase("arena_layout")
	check(lab._apply_tuning(legacy) and selector.selected == 0 and fixtures.get_child_count() == 0,
		"Presets without arena data restore the default open floor")
	choose_arena(selector, 0)
	player.global_position = Vector3(rear.x, 0.03, rear.z)
	await ticks(2)
	var launch := lab.get_node("HUD/RagdollTuning/Launch/Slider") as HSlider
	var previous_launch := launch.value
	preset.launch = 200.0
	check(not lab._apply_tuning(preset) and selector.selected == 0 and launch.value == previous_launch,
		"An occupied layout leaves the current preset intact")
	player.global_position = Vector3(0, 0.03, -2.0)
	await ticks(2)
	choose_arena(selector, 0)
	var unrelated := StaticBody3D.new()
	lab.add_child(unrelated)
	choose_arena(selector, 1)
	choose_arena(selector, 0)
	check(not group.has_only_lab_floor(floor), "Returning to open never re-enables the shortcut with an unrelated collider")

func check_sabre_shoulder_slide(attack_phase := 0.19, gap_limit := 0.17,
		stretched_limit := 2, rest_limit := 1.2) -> void:
	var lab := reference_lab(true)
	root.add_child(lab)
	current_scene = lab
	lab.player.set_physics_process(false)
	lab.get_node("HUD/ArenaLayout").item_selected.emit(2)
	lab.get_node("HUD/RagdollLifetime/Slider").value = 5.0
	await ticks(4)
	var group := lab.get_node("Zombies")
	group._spawn_serial = 8
	lab.get_node("HUD/SpawnZombie").pressed.emit()
	check(group.get_child_count() == 1, "The corner fixture spawns an adult zombie")
	if group.get_child_count() != 1:
		lab.free()
		return
	var zombie := group.get_child(0) as Zombie
	zombie.set_physics_process(false)
	zombie.position = Vector3(-3.16, 0.02, -3.94)
	zombie.rotation.y = 0.33
	zombie.reset_physics_interpolation()
	await ticks(2)
	zombie.animation.stop()
	zombie.ragdoll.skeleton.reset_bone_poses()
	zombie.animation.play(Zombie.ActionsStuff.ATTACK, 0.0)
	zombie.animation.advance(0.0)
	zombie.animation.seek(attack_phase, true)
	zombie.ragdoll.sample(1.0 / 60.0)
	zombie.ragdoll.sample(1.0 / 60.0)
	zombie.take_hit(100, Vector3(-0.8, 0.0, -1.1).normalized(), Vector2.ZERO, 0.0,
		800.0, Zombie.DeathStrike.SABRE_FINISHER)
	zombie.set_physics_process(true)
	var stretched_ticks := 0
	var earliest_landing := -1.0
	var peak_gap := 0.0
	for frame in ceili(rest_limit * Engine.physics_ticks_per_second) + 2:
		await physics_frame
		if zombie._corpse_parked:
			break
		if not zombie.ragdoll.running:
			continue
		if zombie._corpse_landed and earliest_landing < 0.0:
			earliest_landing = zombie._corpse_age
		var gap: float = zombie.ragdoll.max_anchor_error()
		if zombie._corpse_age <= 0.12:
			stretched_ticks += int(gap > 0.06)
			peak_gap = maxf(peak_gap, gap)
	check(stretched_ticks <= stretched_limit and peak_gap > 0.0 and peak_gap <= gap_limit,
		"The Sabre shoulder limits separation near both walls at pose %.2f (%.3f m)" % [attack_phase, peak_gap])
	check(earliest_landing > 0.0 and zombie._corpse_parked and zombie._corpse_age <= rest_limit,
		"The Sabre rig reaches the floor and settles near the default lifetime at pose %.2f" % attack_phase)
	print("LAB_SABRE_SHOULDER_SLIDE pose=", attack_phase, " peak_gap=", peak_gap, " stretched_ticks=", stretched_ticks,
		" landing_s=", earliest_landing, " parked=", zombie._corpse_parked, " age=", zombie._corpse_age)
	lab.free()


func check_baby_sabre_first_hit(corner: bool) -> void:
	var lab := reference_lab(true)
	root.add_child(lab)
	current_scene = lab
	lab._set_combat_audio(false)
	lab._select_arena_layout(2 if corner else 0)
	var player = lab.player
	player.global_position = Vector3(8.0, 0.02, 8.0)
	var group := lab.get_node("Zombies")
	group.corpse_lifetime = 1.2
	await ticks(12)
	group._spawn_serial = 1845 if corner else 1881
	lab.get_node("HUD/SpawnBabyZombie").pressed.emit()
	var zombie := group.get_child(0) as Zombie
	zombie.set_physics_process(false)
	var target := Vector3(-2.587220192, 0.02, -3.589538574) if corner else Vector3(-2.793167114, 0.02, -3.147044659)
	var forward := Vector3(-0.889508247, 0.0, -0.456918925) if corner else Vector3(-0.410388857, 0.0, -0.911910653)
	zombie.position = target
	zombie.rotation.y = -1.799657226 if corner else 0.483996391
	zombie.reset_physics_interpolation()
	await ticks(2)
	zombie.animation.stop()
	zombie.ragdoll.skeleton.reset_bone_poses()
	zombie.animation.play(Zombie.ActionsStuff.MOVE, 0.0)
	zombie.animation.advance(0.0)
	zombie.animation.seek(0.211674422 if corner else 0.255645245, true)
	zombie.ragdoll.sample(1.0 / 60.0)
	zombie.ragdoll.sample(1.0 / 60.0)
	player._reset_map_actor_at(target - forward * 1.55, atan2(forward.x, forward.z))
	player.reset_physics_interpolation()
	await ticks(18)
	var lethal: Array[int] = []
	group.sabre_contact.connect(func(_point: Vector3, _direction: Vector3, _clip: String,
			index: int, _serial: int, dead: bool) -> void:
		if dead:
			lethal.append(index)
			zombie.set_physics_process(true))
	zombie.health = 12
	var attack := InputEventKey.new()
	attack.physical_keycode = KEY_E
	attack.pressed = true
	root.push_input(attack, true)
	for frame in 72:
		await physics_frame
		if not lethal.is_empty():
			break
	attack.pressed = false
	root.push_input(attack, true)
	check(lethal == [0] and zombie.health == 0 and zombie._death_strike == Zombie.DeathStrike.SABRE_GROUND,
		"The first live Sabre strike kills the baby zombie in the landing fixture")
	var peak_gap := 0.0
	var landed := false
	for frame in 90:
		await physics_frame
		if not is_instance_valid(zombie):
			break
		landed = landed or zombie._corpse_landed
		if zombie.ragdoll.running:
			peak_gap = maxf(peak_gap, zombie.ragdoll.max_anchor_error())
	check(landed and not is_instance_valid(zombie), "The baby lands and expires after the first Sabre strike")
	check(peak_gap > 0.0 and peak_gap < (0.12 if corner else 0.085),
		"The first Sabre strike keeps the baby rig connected (corner=%s, gap %.3f m)" % [corner, peak_gap])
	print("LAB_BABY_SABRE_FIRST corner=", corner, " gap_m=", peak_gap, " landed=", landed)
	lab.free()


func check_blade_ragdoll(curved: bool, pose_id := BladeFinisherPose.ATTACK, arena_layout := 2,
		pose_overrides := {}) -> void:
	var pose: Dictionary = BLADE_FINISHER_POSES[pose_id].merged(pose_overrides, true)
	var unshifted_stagger := pose_id in [BladeFinisherPose.ADULT_STAGGER_SIDE_WALL,
		BladeFinisherPose.ADULT_STAGGER_NEAR_WALL, BladeFinisherPose.ADULT_STAGGER_TWO_WALLS,
		BladeFinisherPose.ADULT_STAGGER_REAR_WALL_ROLL, BladeFinisherPose.ADULT_STAGGER_CORNER_ROLL,
		BladeFinisherPose.ADULT_STAGGER_WALL_ENTRY, BladeFinisherPose.ADULT_STAGGER_CLEAR_ANCHOR_PATH,
		BladeFinisherPose.ADULT_STAGGER_GRAZING_CORNER, BladeFinisherPose.ADULT_STAGGER_SHIFTED_CORNER,
		BladeFinisherPose.ADULT_STAGGER_LATE_FIRST_STEP,
		BladeFinisherPose.ADULT_STAGGER_PINCHED_CORNER, BladeFinisherPose.ADULT_STAGGER_UNADJUSTED_PINCH,
		BladeFinisherPose.ADULT_STAGGER_WALL_FLOOR_LIFT]
	var sabre_roll := pose_id == BladeFinisherPose.ADULT_SABRE_FLOOR_ROLL
	var adult_roll := sabre_roll or pose_id == BladeFinisherPose.ADULT_PURSUIT_FLOOR_ROLL
	var baby := not adult_roll and not unshifted_stagger \
		and pose_id not in [BladeFinisherPose.ADULT_STAGGER_HANDOFF, BladeFinisherPose.ADULT_SHOULDER_FLIGHT]
	var lab := reference_lab(true)
	root.add_child(lab)
	current_scene = lab
	lab._set_combat_audio(false)
	lab._select_arena_layout(arena_layout)
	var player = lab.player
	player.global_position = Vector3(8.0, 0.02, 8.0)
	var group := lab.get_node("Zombies")
	group.corpse_lifetime = 1.2
	await ticks(12)
	group._spawn_serial = pose.serial
	var button := "HUD/SpawnBabyZombie" if baby else "HUD/SpawnZombie"
	lab.get_node(button).pressed.emit()
	if group.get_child_count() != 1:
		check(false, "A zombie is available for the blade finisher fixture")
		lab.free()
		return
	var zombie := group.get_child(0) as Zombie
	zombie.set_physics_process(false)
	var target: Vector3 = pose.target
	var forward: Vector3 = pose.direction
	zombie.position = target
	zombie.rotation.y = pose.yaw
	zombie.reset_physics_interpolation()
	await ticks(2)
	zombie.animation.stop()
	zombie.ragdoll.skeleton.reset_bone_poses()
	zombie.animation.play(pose.clip, 0.0)
	zombie.animation.advance(0.0)
	zombie.animation.seek(pose.phase, true)
	zombie.ragdoll.sample(1.0 / 60.0)
	zombie.ragdoll.sample(1.0 / 60.0)
	if sabre_roll:
		lab._select_weapon(lab.Weapon.SABRE)
	else:
		lab._select_weapon(lab.Weapon.CURVED_GREATSWORD if curved else lab.Weapon.SWORD)
	player._reset_map_actor_at(target - forward * 1.55, atan2(forward.x, forward.z))
	player.reset_physics_interpolation()
	await ticks(18)
	var lethal: Array[int] = []
	var lethal_clip: Array[StringName] = []
	group.sabre_contact.connect(func(_point: Vector3, _direction: Vector3, _clip: String,
			index: int, _serial: int, dead: bool):
		if dead:
			lethal.append(index)
			lethal_clip.append(zombie.animation.assigned_animation)
			zombie.set_physics_process(true))
	zombie.health = 0
	for strike: Dictionary in (group.CURVED_STRIKES if curved else group.SWORD_STRIKES):
		zombie.health += int(strike.damage)
	if not baby or pose_id in [BladeFinisherPose.BABY_CORNER_ROLL, BladeFinisherPose.BABY_CORNER_FLOOR_LIFT,
			BladeFinisherPose.BABY_CORNER_REPORTED_WALL, BladeFinisherPose.BABY_CORNER_FOLDED_HIPS,
			BladeFinisherPose.BABY_CORNER_BRACED_FOOT, BladeFinisherPose.BABY_CORNER_FOOT_WITHOUT_CONTACT]:
		zombie.health = int(group.CURVED_STRIKES[0].damage) + int(group.CURVED_STRIKES[1].damage) + 1
	var second_hit := adult_roll and not curved
	if second_hit:
		var strikes: Array = group.SABRE_STRIKES if sabre_roll else group.SWORD_STRIKES
		zombie.health = int(strikes[0].damage) + 1 if sabre_roll else int(strikes[2].damage)
	zombie.max_health = zombie.health
	var attack := InputEventKey.new()
	attack.physical_keycode = KEY_E
	attack.pressed = true
	root.push_input(attack, true)
	for frame in 135:
		await physics_frame
		if not lethal.is_empty():
			break
	attack.pressed = false
	root.push_input(attack, true)
	var expected_strike := 1 if second_hit else 2
	var expected_strength := 500.0 if second_hit else 800.0
	check(lethal == [expected_strike] and zombie.health == 0 and is_equal_approx(zombie._death_strength, expected_strength),
		"The expected blade strike launches the zombie through live input")
	if sabre_roll:
		check(zombie._death_strike == Zombie.DeathStrike.SABRE_GROUND,
			"The normal Sabre swing uses its ground death profile")
	if unshifted_stagger or pose_id in [BladeFinisherPose.STAGGER_HANDOFF, BladeFinisherPose.GLANCING_STAGGER_HANDOFF,
			BladeFinisherPose.ADULT_STAGGER_HANDOFF]:
		check(lethal_clip == [Zombie.ActionsStuff.STAGGER],
			"The fatal hit interrupts stagger while the sampled shoulders are still raised")
	var peak_gap := 0.0
	var floor_overlap := 0.0
	var landing_tick := -1
	var previous_chest_height := INF
	var peak_chest_rise := 0.0
	var peak_late_rise := 0.0
	var landed_low := INF
	var rebound := 0.0
	var brace_y := INF
	var brace_rise := 0.0
	var first_shoulder_overlap := -1.0
	for frame in 90:
		await physics_frame
		if not is_instance_valid(zombie):
			break
		if zombie._corpse_landed and landing_tick < 0:
			landing_tick = frame
		if zombie.ragdoll.running:
			if pose.has("late_rise_limit") and frame == landing_tick + 2 and landing_tick >= 0:
				for arm in ["Arm.L", "Arm.R"]:
					check(zombie.ragdoll.bodies[arm].friction > 0.0, "Hand grip returns after the slide")
			peak_gap = maxf(peak_gap, zombie.ragdoll.max_anchor_error())
			floor_overlap = maxf(floor_overlap, -zombie.ragdoll.minimum_corner_y())
			if first_shoulder_overlap < 0.0 and pose.has("first_shoulder_overlap_limit"):
				var shoulder := zombie.ragdoll.bodies["Arm.R"] as PhysicalBone3D
				var state := PhysicsServer3D.body_get_direct_state(shoulder.get_rid())
				if state != null:
					first_shoulder_overlap = zombie.ragdoll._shoulder_wall_penetration(shoulder, state)
			var height: float = zombie.ragdoll.bodies.Chest.global_position.y
			if pose.has("brace_rise_limit") and frame >= 24:
				if not is_finite(brace_y):
					brace_y = height
				brace_rise = maxf(brace_rise, height - brace_y)
			if is_finite(previous_chest_height):
				peak_chest_rise = maxf(peak_chest_rise, height - previous_chest_height)
				if frame > 30:
					peak_late_rise = maxf(peak_late_rise, height - previous_chest_height)
			previous_chest_height = height
			if zombie._corpse_landed:
				landed_low = minf(landed_low, height)
				rebound = maxf(rebound, height - landed_low)
	check(landing_tick >= 0 and not is_instance_valid(zombie) and floor_overlap < 0.014,
		"The blade finisher corpse lands without excessive floor overlap and expires")
	var pose_name: String = BladeFinisherPose.keys()[pose_id]
	if pose.has("landing_tick_limit"):
		check(landing_tick >= 0 and landing_tick <= pose.landing_tick_limit,
			"The wall finisher leaves time for a floor roll (landed at tick %d)" % landing_tick)
	if pose.has("end_height_limit"):
		check(previous_chest_height < pose.end_height_limit,
			"The corpse descends into a low roll before expiry (chest height %.3f m)" % previous_chest_height)
	if pose.has("rebound_limit"):
		check(rebound < pose.rebound_limit, "The corpse rolls without a large rebound (%.3f m)" % rebound)
	if pose.has("brace_rise_limit"):
		check(is_finite(brace_y) and brace_rise < pose.brace_rise_limit,
			"The torso must not climb the wall during a foot transfer (rise %.3f m)" % brace_rise)
	if pose.has("late_rise_limit"):
		check(peak_late_rise < pose.late_rise_limit,
			"A sliding hand must not lift the torso abruptly after descent (%.3f m)" % peak_late_rise)
	if pose.has("rise_limit"):
		check(peak_chest_rise < pose.rise_limit,
			"A cornered leg cannot lift the whole rig in one tick (%.3f m)" % peak_chest_rise)
	if pose.has("first_shoulder_overlap_limit"):
		check(first_shoulder_overlap >= 0.0 and first_shoulder_overlap < pose.first_shoulder_overlap_limit,
			"The first shoulder step limits entry into the corner (%.3f m)" % first_shoulder_overlap)
	check(peak_gap > 0.0 and peak_gap < pose.gap_limit,
		"The zombie joints stay connected through a blade finisher (curved=%s, pose=%s, gap %.3f m)"
		% [curved, pose_name, peak_gap])
	print("BLADE_FINISHER baby=", baby, " curved=", curved, " pose=", pose_name, " gap=", peak_gap,
		" landing_tick=", landing_tick, " peak_rise_m=", peak_chest_rise, " rebound_m=", rebound)
	lab.free()

func check_baby_sabre_wall_roll(attack_handoff := false) -> void:
	var lab := reference_lab(true)
	root.add_child(lab)
	current_scene = lab
	lab._set_combat_audio(false)
	lab.player.set_physics_process(false)
	lab.get_node("HUD/ArenaLayout").item_selected.emit(2)
	lab.get_node("HUD/RagdollLifetime/Slider").value = Zombie.CORPSE_LIFETIME
	await ticks(4)
	var group := lab.get_node("Zombies")
	group._spawn_serial = 1813 if attack_handoff else 8
	lab.get_node("HUD/SpawnBabyZombie").pressed.emit()
	check(group.get_child_count() == 1, "The corner fixture spawns a baby zombie")
	if group.get_child_count() != 1:
		lab.free()
		return
	var zombie := group.get_child(0) as Zombie
	zombie.set_physics_process(false)
	zombie.position = Vector3(-2.61738896, 0.02, -3.86655164) if attack_handoff else Vector3(-2.4, 0.02, -3.45)
	zombie.rotation.y = 1.75617385 if attack_handoff else 0.11
	zombie.reset_physics_interpolation()
	await ticks(2)
	zombie.animation.stop()
	zombie.ragdoll.skeleton.reset_bone_poses()
	zombie.animation.play(Zombie.ActionsStuff.ATTACK, 0.0)
	zombie.animation.advance(0.0)
	zombie.animation.seek(0.523482084 if attack_handoff else 0.28, true)
	zombie.ragdoll.sample(1.0 / 60.0)
	zombie.ragdoll.sample(1.0 / 60.0)
	var strike := Vector3(-0.202248216, 0.0, -0.979334235) if attack_handoff else Vector3(-1.0, 0.0, -1.0)
	zombie.take_hit(100, strike, Vector2.ZERO, 0.0,
		800.0, Zombie.DeathStrike.SABRE_FINISHER)
	zombie.set_physics_process(true)
	var chest := zombie.ragdoll.bodies["Chest"] as PhysicalBone3D
	var heights := PackedFloat32Array()
	var rebound := 0.0
	var peak_gap := 0.0
	for frame in ceili(1.2 * Engine.physics_ticks_per_second):
		await physics_frame
		if not is_instance_valid(zombie) or not zombie.ragdoll.running:
			break
		peak_gap = maxf(peak_gap, zombie.ragdoll.max_anchor_error())
		if zombie._corpse_age < 0.60 or zombie._corpse_age > 1.15:
			continue
		for previous in heights:
			rebound = maxf(rebound, chest.global_position.y - previous)
		heights.append(chest.global_position.y)
		if heights.size() > ceili(0.15 * Engine.physics_ticks_per_second):
			heights.remove_at(0)
	check(heights.size() > 1 and rebound < 0.12,
		"The baby Sabre wall roll avoids repeated upward rebound (%.3f m)" % rebound)
	check(peak_gap > 0.0 and peak_gap < 0.09,
		"The baby Sabre wall roll keeps the joints attached (%.3f m)" % peak_gap)
	print("LAB_BABY_SABRE_WALL_ROLL attack_handoff=", attack_handoff, " rebound_m=", rebound, " peak_gap_m=", peak_gap)
	lab.free()


func check_sabre_corner_anchor(part: StringName, fixture := &"",
		death_strike := Zombie.DeathStrike.SABRE_FINISHER, strike_strength := 800.0) -> void:
	var serial := 1951
	var origin := Vector3(-3.04346967, 0.02, -3.65672040)
	var yaw := -2.62890291
	var phase := 0.125853717
	var strike := Vector3(-0.710954547, 0.0, -0.703237891)
	var clip := Zombie.ActionsStuff.ATTACK
	var allowed_gap := 0.08
	var allowed_rig_gap := INF if part == &"Leg.R" else 0.12
	var allowed_rebound := INF
	var spawn_baby := true
	match part:
		&"Head":
			serial = 2047
			origin = Vector3(-2.70781493, 0.02, -3.65369678)
			yaw = -1.30807185
			phase = 0.227693871
			strike = Vector3(-0.949459553, 0.0, -0.313889354)
		&"Leg.L":
			serial = 2181
			origin = Vector3(-2.87220812, 0.02, -3.27419353)
			yaw = 3.00890136
			phase = 0.268265665
			strike = Vector3(-0.850193083, 0.0, -0.526470959)
			clip = Zombie.ActionsStuff.MOVE
	match fixture:
		&"idle_hip_after_wall":
			serial = 2225
			origin = Vector3(-2.60199928283691, 0.02, -3.92413210868835)
			yaw = -2.81970310211182
			phase = 0.151533409953117
			strike = Vector3(-0.18166196346283, 0.0, -0.983361005783081)
			clip = Zombie.ActionsStuff.IDLE
			allowed_gap = 0.09
			allowed_rig_gap = 0.09
		&"move_hip_after_wall":
			serial = 2391
			origin = Vector3(-2.33552074432373, 0.02, -3.83309054374695)
			yaw = 2.51005911827087
			phase = 0.378754645586014
			strike = Vector3(-0.924769997596741, 0.0, -0.380526691675186)
			clip = Zombie.ActionsStuff.MOVE
			allowed_gap = 0.09
			allowed_rig_gap = 0.09
		&"attack_hip_after_corner":
			serial = 2035
			origin = Vector3(-2.53596687316895, 0.02, -3.21402406692505)
			yaw = -2.54297566413879
			phase = 0.175958126783371
			strike = Vector3(-0.608133554458618, 0.0, -0.793834686279297)
			allowed_gap = 0.12
			allowed_rig_gap = 0.12
			allowed_rebound = 0.03
		&"hip_above_braced_foot":
			serial = 2603
			origin = Vector3(-3.19193935394287, 0.02, -2.89175367355347)
			yaw = 0.339725494384766
			phase = 0.474316328763962
			strike = Vector3(-0.715809762477875, 0.0, -0.698295295238495)
			clip = Zombie.ActionsStuff.IDLE
			allowed_gap = 0.11
			allowed_rig_gap = 0.11
			allowed_rebound = 0.025
		&"release":
			# The lead leg catches both the floor and the side wall.
			serial = 2603
			origin = Vector3(-3.19193935, 0.02, -2.89175367)
			yaw = 0.339725494
			phase = 0.474316329
			strike = Vector3(-0.715809762, 0.0, -0.698295296)
			clip = Zombie.ActionsStuff.IDLE
			allowed_gap = 0.17
		&"floor_idle":
			serial = 1967
			origin = Vector3(-2.43583107, 0.02, -3.70976734)
			yaw = 2.58747077
			phase = 0.207796305
			strike = Vector3(-0.559783101, 0.0, -0.828639150)
			clip = Zombie.ActionsStuff.IDLE
			allowed_rig_gap = 0.09
		&"floor_swing":
			# A nearby idle phase catches the floor and drives the hip past perpendicular.
			serial = 1967
			origin = Vector3(-2.47300386428833, 0.02, -3.75261187553406)
			yaw = 2.48738241195679
			phase = 0.220552675007992
			strike = Vector3(-0.611173510551453, 0.0, -0.791496574878693)
			clip = Zombie.ActionsStuff.IDLE
			allowed_gap = 0.20
			allowed_rig_gap = 0.20
		&"shoulder_launch":
			# Both arms point behind their authored cone axes in the captured attack pose.
			serial = 2515
			origin = Vector3(-3.251458168, 0.02, -3.909700394)
			yaw = -2.736801624
			phase = 0.180361331
			strike = Vector3(-0.853543937, 0.0, -0.521020830)
			allowed_gap = 0.15
			allowed_rig_gap = 0.15
		&"shoulder_about_to_hit_wall":
			serial = 2233
			origin = Vector3(-2.53595018386841, 0.02, -4.00243854522705)
			yaw = -2.9569935798645
			phase = 0.0837578251957893
			strike = Vector3(-0.311683744192123, 0.0, -0.950185894966125)
			allowed_gap = 0.09
			allowed_rig_gap = 0.09
			allowed_rebound = 0.05
		&"rear_wall_shoulder":
			spawn_baby = false
			serial = 2670
			origin = Vector3(-3.26926970481873, 0.02, -3.77533626556396)
			yaw = -1.9616779088974
			phase = 0.299923449754715
			strike = Vector3(-0.727393627166748, 0.0, -0.686220407485962)
			allowed_gap = 0.15
			allowed_rig_gap = 0.15
		&"side_wall_shoulder":
			spawn_baby = false
			serial = 2598
			origin = Vector3(-3.18868398666382, 0.02, -3.52584457397461)
			yaw = 0.184791803359985
			phase = 0.302581012248993
			strike = Vector3(-0.882832229137421, 0.0, -0.469688475131989)
			allowed_gap = 0.16
			allowed_rig_gap = 0.16
		&"pinched_shoulder":
			# The shoulder can clear the face and follow the wall, but its exact anchor lies inside it.
			spawn_baby = false
			serial = 2598
			origin = Vector3(-3.14089608192444, 0.02, -3.58842277526855)
			yaw = 0.358175992965698
			phase = 0.296967889864599
			strike = Vector3(-0.887660980224609, 0.0, -0.460497617721558)
			allowed_gap = 0.15
			allowed_rig_gap = 0.15
		&"opposite_wall_swing":
			# One shoulder reaches the side wall while the other turns almost perpendicular.
			spawn_baby = false
			serial = 2118
			origin = Vector3(-3.07856869697571, 0.02, -3.18011713027954)
			yaw = -1.89311349391937
			phase = 0.222296074032784
			strike = Vector3(-0.646150648593903, 0.0, -0.763209879398346)
			allowed_gap = 0.14
			allowed_rig_gap = 0.14
		&"opposite_wall_inverted":
			spawn_baby = false
			serial = 2430
			origin = Vector3(-2.9944372177124, 0.02, -3.93030118942261)
			yaw = -1.93356835842133
			phase = 0.317102432250977
			strike = Vector3(-0.490953892469406, 0.0, -0.871185541152954)
			allowed_gap = 0.14
			allowed_rig_gap = 0.14
		&"wall_before_contact":
			# The shoulder swings into the corner one step after both arms were clear.
			spawn_baby = false
			serial = 2118
			origin = Vector3(-3.04405927658081, 0.02, -3.12500309944153)
			yaw = -1.75562191009521
			phase = 0.215060904589294
			strike = Vector3(-0.686463952064514, 0.0, -0.727163910865784)
			allowed_gap = 0.14
			allowed_rig_gap = 0.14
		&"wall_corner_contacts":
			spawn_baby = false
			serial = 2430
			origin = Vector3(-3.02685832977295, 0.02, -3.8669810295105)
			yaw = -1.83507430553436
			phase = 0.355315290140469
			strike = Vector3(-0.393774926662445, 0.0, -0.919206857681274)
			allowed_gap = 0.16
			allowed_rig_gap = 0.16
		&"wall_contact_brace":
			# The right arm enters the wall on the first solve and loads the left shoulder.
			spawn_baby = false
			serial = 2430
			origin = Vector3(-2.93595600128174, 0.02, -3.9262843132019)
			yaw = -1.79785084724426
			phase = 0.350233137356598
			strike = Vector3(-0.435928285121918, 0.0, -0.899981379508972)
			allowed_gap = 0.13
			allowed_rig_gap = 0.13
		&"wall_contact_brace_neighbor":
			spawn_baby = false
			serial = 2430
			origin = Vector3(-2.92636942863464, 0.02, -3.94485950469971)
			yaw = -1.79250991344452
			phase = 0.34305236463483
			strike = Vector3(-0.499003052711487, 0.0, -0.866600215435028)
			allowed_gap = 0.16
			allowed_rig_gap = 0.16
		&"two_face_shoulder_handoff":
			# Sliding along one face reseats this shoulder inside the other wall.
			spawn_baby = false
			serial = 2520
			origin = Vector3(-3.28809142112732, 0.02, -3.82086992263794)
			yaw = 2.78573822975159
			phase = 0.0589542463421822
			strike = Vector3(-0.653115630149841, 0.0, -0.757258176803589)
			allowed_gap = 0.13
			allowed_rig_gap = 0.13
		&"seated_shoulder_wall_overlap":
			# Even with aligned anchors, a shoulder can still start inside the side wall.
			spawn_baby = false
			serial = 1884
			origin = Vector3(-3.20046734809875, 0.02, -2.80432605743408)
			yaw = -1.43722581863403
			phase = 0.393238544464111
			strike = Vector3(-0.439353704452515, 0.0, -0.898314118385315)
			allowed_gap = 0.11
			allowed_rig_gap = 0.11
		&"late_unreported_wall_entry":
			spawn_baby = false
			serial = 1812
			origin = Vector3(-2.33717823028564, 0.02, -3.47754812240601)
			yaw = 0.923156976699829
			phase = 0.135591343045235
			strike = Vector3(-0.387591361999512, 0.0, -0.921831250190735)
			allowed_gap = 0.15
			allowed_rig_gap = 0.15
			if death_strike == Zombie.DeathStrike.GROUND:
				# The shoulder is still moving into the rear wall on the first
				# reported contact, after an earlier correction in open flight.
				allowed_gap = 0.135
				allowed_rig_gap = 0.135
				allowed_rebound = 0.04
		&"idle_shoulder_wall_entry":
			# The arm reaches the rear wall several ticks after a clean launch.
			spawn_baby = false
			serial = 1930
			origin = Vector3(-3.01230645179749, 0.02, -3.21391272544861)
			yaw = 0.82915472984314
			phase = 0.0827713310718536
			strike = Vector3(-0.310457974672318, 0.0, -0.950587153434753)
			clip = Zombie.ActionsStuff.IDLE
			allowed_gap = 0.14
			allowed_rig_gap = 0.14
			allowed_rebound = 0.05
		&"repeated_floor_recovery":
			# The first floor impacts slow the torso while alternating feet dig in.
			spawn_baby = false
			serial = 1888
			origin = Vector3(-2.59509325027466, 0.02, -2.97644519805908)
			yaw = 3.10698962211609
			phase = 0.149753078818321
			strike = Vector3(-0.940503120422363, 0.0, -0.339785009622574)
			clip = Zombie.ActionsStuff.IDLE
			allowed_gap = 0.08
			allowed_rig_gap = 0.08
			allowed_rebound = 0.05
		&"baby_torso_reaching_wall":
			# One leg has floor contact as the already-open hip and torso
			# approach another wall during the Curved Greatsword fall.
			serial = 2085
			origin = Vector3(-2.30729866027832, 0.02, -3.48633098602295)
			yaw = -0.379712343215942
			phase = 0.0294831804931164
			strike = Vector3(-0.978745460510254, 0.0, -0.205078989267349)
			clip = Zombie.ActionsStuff.MOVE
			allowed_gap = 0.08
			allowed_rig_gap = 0.09
			allowed_rebound = 0.08
		&"baby_hip_turn_against_wall", &"baby_hip_turn_before_wall":
			# The hip is already past perpendicular and turns farther during
			# the corner roll, with or without a reported wall contact that tick.
			serial = 2085
			clip = Zombie.ActionsStuff.MOVE
			allowed_gap = 0.15
			allowed_rig_gap = 0.16
			allowed_rebound = 0.12
			if fixture == &"baby_hip_turn_against_wall":
				origin = Vector3(-2.29705333709717, 0.02, -3.45220947265625)
				yaw = -0.310920834541321
				phase = 0.0203642398118973
				strike = Vector3(-0.959187686443329, 0.0, -0.282770305871964)
			else:
				origin = Vector3(-2.28112101554871, 0.02, -3.43857192993164)
				yaw = -0.451901853084564
				phase = 0.030649702064693
				strike = Vector3(-0.9855015873909, 0.0, -0.169666349887848)
		&"baby_hip_turn_with_braced_arm", &"baby_hip_turn_with_braced_head":
			# A wall braces the upper body as the hip turns rapidly toward
			# perpendicular and the leg falls toward the floor.
			serial = 2085
			clip = Zombie.ActionsStuff.MOVE
			allowed_gap = 0.12
			allowed_rig_gap = 0.13
			allowed_rebound = 0.08
			if fixture == &"baby_hip_turn_with_braced_arm":
				origin = Vector3(-2.27134227752686, 0.02, -3.48572278022766)
				yaw = -0.418523341417313
				phase = 0.0198789779096842
				strike = Vector3(-0.992729246616364, 0.0, -0.120369143784046)
			else:
				origin = Vector3(-2.35689735412598, 0.02, -3.44044828414917)
				yaw = -0.331562340259552
				phase = 0.0376897295936942
				strike = Vector3(-0.960738599300385, 0.0, -0.27745532989502)
		&"baby_hip_braced_as_opposite_foot_touches_down", &"baby_hip_braced_as_free_leg_touches_down":
			# One leg and the upper body are against the walls. The other
			# foot is already at floor height before contact is reported.
			serial = 2085
			clip = Zombie.ActionsStuff.MOVE
			allowed_gap = 0.11
			allowed_rig_gap = 0.12
			allowed_rebound = 0.10
			if fixture == &"baby_hip_braced_as_opposite_foot_touches_down":
				origin = Vector3(-2.28409862518311, 0.02, -3.48266744613647)
				yaw = -0.477049112319946
				phase = 0.0408151233568788
				strike = Vector3(-0.985431730747223, 0.0, -0.170071691274643)
			else:
				origin = Vector3(-2.32332897186279, 0.02, -3.54222750663757)
				yaw = -0.449516206979752
				phase = 0.0318615799769759
				strike = Vector3(-0.990601539611816, 0.0, -0.136779636144638)
		&"first_unreported_wall_entry":
			spawn_baby = false
			serial = 2274
			origin = Vector3(-2.68615102767944, 0.02, -4.00332164764404)
			yaw = 1.51074576377869
			phase = 0.319956004619598
			strike = Vector3(-0.76680463552475, 0.0, -0.641880452632904)
			allowed_gap = 0.15
			allowed_rig_gap = 0.15
		&"early_single_wall_contact":
			spawn_baby = false
			serial = 2388
			origin = Vector3(-3.15772295, 0.02, -3.47384238)
			yaw = 2.71977210
			phase = 0.36150518
			strike = Vector3(-0.977608144, 0.0, -0.210433543)
			allowed_gap = 0.14
			allowed_rig_gap = 0.14
		&"first_wall_subthreshold":
			# The arm has already crossed the face but the solver has yet to report it.
			spawn_baby = false
			serial = 2388
			origin = Vector3(-3.182462215, 0.02, -3.511330366)
			yaw = 2.686800241
			phase = 0.335066746
			strike = Vector3(-0.971590698, 0.0, -0.236667275)
			allowed_gap = 0.22
			allowed_rig_gap = 0.22
		&"loaded_rear_shoulder":
			spawn_baby = false
			serial = 2340
			origin = Vector3(-2.662869215, 0.02, -3.757318974)
			yaw = -2.435380459
			phase = 0.340159267
			strike = Vector3(-0.175291032, 0.0, -0.984516621)
			allowed_gap = 0.145
			allowed_rig_gap = 0.145
			allowed_rebound = 0.014
		&"shoulder_and_head_enter_corner":
			# The shoulder and head enter perpendicular faces before contacts are reported.
			spawn_baby = false
			serial = 2262
			origin = Vector3(-3.196700335, 0.02, -3.811148167)
			yaw = 1.215708971
			phase = 0.158501446
			strike = Vector3(-0.407167912, 0.0, -0.913353324)
			allowed_gap = 0.15
			allowed_rig_gap = 0.15
			allowed_rebound = 0.02
		&"pursuit_between_walls":
			# A loose shoulder enters the rear face before the opposite arm can follow.
			spawn_baby = false
			serial = 1844
			origin = Vector3(-2.9932222366333, 0.02, -3.59242343902588)
			yaw = 3.05830454826355
			phase = 0.243495091795921
			strike = Vector3(-0.628688216209412, 0.0, -0.777657389640808)
			clip = Zombie.ActionsStuff.PURSUIT
			allowed_gap = 0.11
			allowed_rig_gap = 0.11
		&"pursuit_rear_wall":
			spawn_baby = false
			serial = 2300
			origin = Vector3(-2.20653247833252, 0.02, -3.44481086730957)
			yaw = 2.24648928642273
			phase = 0.296572089195251
			strike = Vector3(-0.232186049222946, 0.0, -0.972671389579773)
			clip = Zombie.ActionsStuff.PURSUIT
			allowed_gap = 0.11
			allowed_rig_gap = 0.11
		&"pursuit_deep_corner":
			# One shoulder starts embedded in both faces beyond the body shift limit.
			spawn_baby = false
			serial = 2726
			origin = Vector3(-3.24510169029236, 0.02, -4.04928016662598)
			yaw = -3.01056170463562
			phase = 0.267576724290848
			strike = Vector3(-0.879085421562195, 0.0, -0.476664334535599)
			clip = Zombie.ActionsStuff.PURSUIT
			allowed_gap = 0.10
			allowed_rig_gap = 0.10
		&"pursuit_shoulder_leaving_wall":
			spawn_baby = false
			serial = 2786
			origin = Vector3(-2.84226751327515, 0.02, -3.96646475791931)
			yaw = -1.3270982503891
			phase = 0.476910442113876
			strike = Vector3(-0.223427921533585, 0.0, -0.974720478057861)
			clip = Zombie.ActionsStuff.PURSUIT
			allowed_gap = 0.11
			allowed_rig_gap = 0.11
			allowed_rebound = 0.025
		&"pursuit_embedded_shoulder":
			spawn_baby = false
			serial = 2192
			origin = Vector3(-3.288177490, 0.02, -3.818859100)
			yaw = 2.738273859
			phase = 0.505502224
			strike = Vector3(-0.507827759, 0.0, -0.861458540)
			clip = Zombie.ActionsStuff.PURSUIT
			allowed_gap = 0.11
			allowed_rig_gap = 0.11
			allowed_rebound = 0.025
		&"pursuit_rear_then_side":
			# The right arm touches the rear wall first and turns the free left arm into the side wall.
			spawn_baby = false
			serial = 2234
			origin = Vector3(-2.66732358932, 0.02, -3.35593199730)
			yaw = -2.32515001297
			phase = 0.05341964215
			strike = Vector3(-0.37068837881, 0.0, -0.92875725031)
			clip = Zombie.ActionsStuff.PURSUIT
			allowed_gap = 0.125
			allowed_rig_gap = 0.125
			allowed_rebound = 0.035
		&"pursuit_shoulder_after_contact":
			spawn_baby = false
			serial = 2426
			origin = Vector3(-2.66257381439209, 0.02, -3.17188405990601)
			yaw = 1.83736729621887
			phase = 0.263465523719788
			strike = Vector3(-0.274630218744278, 0.0, -0.961549878120422)
			clip = Zombie.ActionsStuff.PURSUIT
			allowed_gap = 0.11
			allowed_rig_gap = 0.11
			allowed_rebound = 0.035
	var lab := reference_lab(true)
	root.add_child(lab)
	current_scene = lab
	lab._set_combat_audio(false)
	lab.player.set_physics_process(false)
	lab.player.global_position = Vector3(8.0, 0.02, 8.0)
	lab.get_node("HUD/ArenaLayout").item_selected.emit(2)
	lab.get_node("HUD/RagdollLifetime/Slider").value = 1.2
	await ticks(12)
	var group := lab.get_node("Zombies")
	group._spawn_serial = serial
	var spawn_button := "HUD/SpawnBabyZombie" if spawn_baby else "HUD/SpawnZombie"
	lab.get_node(spawn_button).pressed.emit()
	check(group.get_child_count() == 1, "The corner anchor fixture spawns a zombie")
	if group.get_child_count() != 1:
		lab.free()
		return
	var zombie := group.get_child(0) as Zombie
	zombie.set_physics_process(false)
	zombie.position = origin
	zombie.rotation.y = yaw
	zombie.reset_physics_interpolation()
	await ticks(2)
	zombie.animation.stop()
	zombie.ragdoll.skeleton.reset_bone_poses()
	zombie.animation.play(clip, 0.0)
	zombie.animation.advance(0.0)
	zombie.animation.seek(phase, true)
	zombie.ragdoll.sample(1.0 / 60.0)
	zombie.ragdoll.sample(1.0 / 60.0)
	zombie.take_hit(100, strike, Vector2.ZERO, 0.0, strike_strength, death_strike)
	zombie.set_physics_process(true)
	var gap_peak := 0.0
	var rig_gap_peak := 0.0
	var floor_overlap := 0.0
	var wall_ticks := 0
	var landed := false
	var landing_tick := -1
	var lowest_landed_chest := INF
	var landed_rebound := 0.0
	var previous_height := INF
	var max_airborne_rise := 0.0
	for i in 75:
		await physics_frame
		if not is_instance_valid(zombie) or zombie._corpse_parked:
			break
		var rag := zombie.ragdoll
		if not rag.running:
			continue
		var chest: PhysicalBone3D = rag.bodies.Chest
		var limb: PhysicalBone3D = rag.bodies[part]
		var spec: Dictionary = rag.source_joints[part]
		var parent_anchor: Transform3D = chest.global_transform * spec.parent_frame
		var child_anchor: Transform3D = limb.global_transform * spec.child_frame
		gap_peak = maxf(gap_peak, parent_anchor.origin.distance_to(child_anchor.origin))
		rig_gap_peak = maxf(rig_gap_peak, rag.max_anchor_error())
		floor_overlap = maxf(floor_overlap, -rag.minimum_corner_y())
		if not landed and zombie._corpse_landed:
			landed = true
			landing_tick = i
		if not landed and is_finite(previous_height):
			max_airborne_rise = maxf(max_airborne_rise, chest.global_position.y - previous_height)
		previous_height = chest.global_position.y
		if landed:
			lowest_landed_chest = minf(lowest_landed_chest, chest.global_position.y)
			landed_rebound = maxf(landed_rebound, chest.global_position.y - lowest_landed_chest)
		var limb_only := part == &"Leg.R" and fixture in [&"", &"release"]
		var observed: Array = [limb] if limb_only else rag.bodies.values()
		for body: PhysicalBone3D in observed:
			if rag._has_fixed_wall_contact(PhysicsServer3D.body_get_direct_state(body.get_rid())):
				wall_ticks += 1
				break
	check(wall_ticks > 0 and landed and floor_overlap < 0.014,
		"The ragdoll still meets the wall and completes the fall on the floor")
	check(gap_peak > 0.0 and gap_peak < allowed_gap and rig_gap_peak < allowed_rig_gap,
		"The fall keeps %s near its chest anchor (%.3f m, whole rig %.3f m)" % [part, gap_peak, rig_gap_peak])
	if is_finite(allowed_rebound):
		check(landed_rebound < allowed_rebound,
			"The zombie's chest settles after the wall fall (%s, %.3f m)" % [fixture, landed_rebound])
	if fixture == &"baby_torso_reaching_wall":
		check(max_airborne_rise < 0.16,
			"The baby torso avoids a sudden lift at the wall (%.3f m per tick)" % max_airborne_rise)
	elif fixture == &"baby_hip_turn_against_wall":
		check(landing_tick >= 0 and landing_tick <= 45,
			"The deeply turned baby hip still reaches the floor promptly (tick %d)" % landing_tick)
	print("LAB_SABRE_CORNER_ANCHOR baby=", spawn_baby, " part=", part, " fixture=", fixture, " gap_m=", gap_peak, " rig_gap_m=", rig_gap_peak,
		" wall_ticks=", wall_ticks, " floor_overlap_m=", floor_overlap, " landed_rebound_m=", landed_rebound,
		" strike=", death_strike, " strength=", strike_strength)
	lab.free()


func check_sabre_stone_cap_release(baby := false, pose_time := 0.285) -> void:
	var lab := reference_lab(true)
	root.add_child(lab)
	current_scene = lab
	lab.get_node("HUD").hide()
	lab._set_combat_audio(false)
	lab.get_node("HUD/ArenaLayout").item_selected.emit(3 if baby else 2)
	lab.get_node("HUD/RagdollLifetime/Slider").value = 1.2
	var player = lab.player
	var target := Vector3(-2.96, 1.003, -3.0) if baby else Vector3(0.25, 2.52, -4.875)
	player._reset_map_actor_at(target - Vector3.RIGHT * (0.24 if baby else 1.90), PI * 0.5)
	player.reset_physics_interpolation()
	await ticks(18)
	var attack := InputEventKey.new()
	attack.physical_keycode = KEY_E
	attack.pressed = true
	root.push_input(attack, true)
	for frame in 165:
		await physics_frame
		if player.combo.index == 2 and player.combo.phase == &"attack":
			break
	check(player.combo.index == 2 and player.combo.time < 0.1 and player.is_on_floor(),
		"Holding E reaches the grounded Sabre finisher")
	var group := lab.get_node("Zombies")
	group._spawn_serial = 8
	var spawn_path := "HUD/SpawnBabyZombie" if baby else "HUD/SpawnZombie"
	lab.get_node(spawn_path).pressed.emit()
	var zombie := group.get_child(0) as Zombie
	zombie.set_physics_process(false)
	zombie.position = target
	zombie.rotation.y = 0.09
	zombie.health = 9 if baby else 22
	zombie.reset_physics_interpolation()
	zombie.animation.play(Zombie.ActionsStuff.ATTACK, 0.0)
	zombie.animation.advance(0.0)
	zombie.animation.seek(pose_time, true)
	zombie.ragdoll.sample(1.0 / 60.0)
	if baby:
		await ticks(2)
	zombie.ragdoll.sample(1.0 / 60.0)
	group.sabre_contact.connect(func(_point: Vector3, _direction: Vector3, _clip: String,
			_index: int, _serial: int, dead: bool) -> void:
		if dead:
			zombie.set_physics_process(true))
	for frame in 72:
		await physics_frame
		if zombie.health == 0:
			break
	attack.pressed = false
	root.push_input(attack, true)
	check(zombie.health == 0 and zombie._death_strike == Zombie.DeathStrike.SABRE_FINISHER,
		"The live Sabre finisher launches the zombie from the stone cap")
	var max_gap := 0.0
	var first_roll_low := INF
	var first_roll_bounce := 0.0
	var grass_contact := false
	var floor := lab.get_node("Ground") as StaticBody3D
	var lip_gravity := 0.0
	var release_gravity := 0.0
	var release_speed := 0.0
	for frame in 76:
		await physics_frame
		if not is_instance_valid(zombie):
			break
		if not zombie.ragdoll.running:
			continue
		var chest: PhysicalBone3D = zombie.ragdoll.bodies.Chest
		if baby:
			max_gap = maxf(max_gap, zombie.ragdoll.max_anchor_error())
			if zombie._corpse_age >= 0.28 and zombie._corpse_age <= 0.36:
				first_roll_low = minf(first_roll_low, chest.global_position.y)
				first_roll_bounce = maxf(first_roll_bounce, chest.global_position.y - first_roll_low)
			grass_contact = grass_contact or Zombie.Ragdoll._body_supported_by(chest, floor) \
				or Zombie.Ragdoll._body_supported_by(zombie.ragdoll.bodies.Head, floor)
			continue
		if zombie._corpse_age >= 0.525 and zombie._corpse_age <= 0.551:
			lip_gravity = maxf(lip_gravity, chest.gravity_scale)
		if zombie._corpse_age >= 0.555 and zombie._corpse_age <= 0.65:
			release_gravity = maxf(release_gravity, chest.gravity_scale)
			release_speed = maxf(release_speed, -chest.linear_velocity.y)
	if baby:
		check(max_gap > 0.0 and max_gap < 0.15 and first_roll_bounce < 0.035,
			"The baby Sabre finisher keeps the hip together without a sharp rebound on the step")
		check(grass_contact and not is_instance_valid(zombie), "The baby reaches the lower grass and the corpse expires")
		print("LAB_BABY_SABRE_STEP_FINISHER pose=", pose_time, " gap_m=", max_gap, " rise_m=", first_roll_bounce,
			" grass_contact=", grass_contact)
	else:
		check(lip_gravity > 0.0 and lip_gravity <= 1.2,
			"The Sabre roll retains landing gravity when the stone lip is still underneath it")
		check(release_gravity >= 4.9 and release_speed > 2.0,
			"The Sabre roll resumes full falling gravity after leaving the stone lip")
		check(not is_instance_valid(zombie), "The Sabre corpse expires after the stone-cap fall")
		print("LAB_SABRE_STONE_CAP lip_gravity=", lip_gravity, " release_gravity=", release_gravity,
			" release_speed=", release_speed)
	lab.free()


func check_baby_sabre_step_release(head_first := false) -> void:
	var lab := reference_lab(true)
	root.add_child(lab)
	current_scene = lab
	lab._set_combat_audio(false)
	await ticks(2)
	var player = lab.player
	var group := lab.get_node("Zombies")
	if not lab._select_arena_layout(3):
		check(false, "The one-block course is available")
		lab.free()
		return
	group.corpse_lifetime = 1.2
	var target := Vector3(-1.3 if head_first else -2.2, 1.003, -3.0)
	var yaw := PI * 0.5 + (0.0 if head_first else deg_to_rad(25.0))
	player._reset_map_actor_at(target - Vector3.BACK.rotated(Vector3.UP, yaw) * 0.86, yaw)
	await ticks(10)
	group._spawn_serial = 8
	if not group.spawn(player, Basis.IDENTITY, lab.get_node("CombatEffects"), true, true):
		check(false, "Baby Zombie assets are available")
		lab.free()
		return
	var zombie := group.get_child(0) as Zombie
	zombie.set_physics_process(false)
	zombie.position = target
	zombie.rotation.y = 0.09
	zombie.reset_physics_interpolation()
	zombie.animation.play(Zombie.ActionsStuff.ATTACK, 0.0)
	zombie.animation.advance(0.0)
	zombie.animation.seek(0.48 if head_first else 0.285, true)
	zombie.ragdoll.sample(1.0 / 60.0)
	await ticks(2)
	zombie.ragdoll.sample(1.0 / 60.0)
	group.sabre_contact.connect(func(_point: Vector3, _direction: Vector3, _clip: String,
			_index: int, _serial: int, dead: bool) -> void:
		if dead:
			zombie.set_physics_process(true))
	var attack := InputEventKey.new()
	attack.physical_keycode = KEY_E
	attack.pressed = true
	root.push_input(attack, true)
	for frame in 40:
		await physics_frame
		if zombie.health == 0:
			break
	attack.pressed = false
	root.push_input(attack, true)
	check(player.is_on_floor() and zombie.health == 0 and zombie._death_strike == Zombie.DeathStrike.SABRE_GROUND,
		"The first live Sabre strike launches a Baby Zombie from the one-block step")
	var stone := lab.get_node("ArenaFixtures/StepPlatform/Collision") as CollisionShape3D
	var floor := lab.get_node("Ground") as StaticBody3D
	var lip_gravity := 0.0
	var flight_gravity := 0.0
	var drop_speed := 0.0
	var impact_gap := 0.0
	var first_impact_low := INF
	var first_impact_rise := 0.0
	var grass_contact := false
	for frame in 80:
		await physics_frame
		if not is_instance_valid(zombie):
			break
		if not zombie.ragdoll.running:
			continue
		var chest: PhysicalBone3D = zombie.ragdoll.bodies.Chest
		if head_first:
			impact_gap = maxf(impact_gap, zombie.ragdoll.max_anchor_error())
			if zombie._corpse_age >= 0.33 and zombie._corpse_age <= 0.51:
				first_impact_low = minf(first_impact_low, chest.global_position.y)
				first_impact_rise = maxf(first_impact_rise, chest.global_position.y - first_impact_low)
			grass_contact = grass_contact or Zombie.Ragdoll._body_supported_by(zombie.ragdoll.bodies.Head, floor)
			continue
		var near_stone := zombie.ragdoll._is_near_support_box(stone, Zombie.DEATH_FLOOR_CONTACT_MARGIN)
		if zombie._corpse_age >= 0.622 and zombie._corpse_age <= 0.654 and near_stone:
			lip_gravity = maxf(lip_gravity, chest.gravity_scale)
		if zombie._corpse_age >= 0.666 and zombie._corpse_age <= 0.74 and not near_stone:
			flight_gravity = maxf(flight_gravity, chest.gravity_scale)
			drop_speed = maxf(drop_speed, -chest.linear_velocity.y)
		if zombie._corpse_age >= 0.72:
			for body: PhysicalBone3D in zombie.ragdoll.bodies.values():
				grass_contact = grass_contact or Zombie.Ragdoll._body_supported_by(body, floor)
	if head_first:
		check(grass_contact and impact_gap > 0.0 and impact_gap < 0.10 and first_impact_rise < 0.12,
			"The head-first Sabre step fall reaches the grass without a sharp neck rebound")
		print("LAB_BABY_SABRE_TURF_NECK gap_m=", impact_gap, " rise_m=", first_impact_rise,
			" grass_contact=", grass_contact)
	else:
		check(lip_gravity > 0.0 and lip_gravity <= 1.2,
			"The normal Sabre strike retains landing gravity while the baby still grazes the stone lip")
		check(flight_gravity >= 4.9 and drop_speed > 3.0 and grass_contact,
			"The baby resumes flight gravity after the lip and reaches the lower grass")
		check(not is_instance_valid(zombie), "The baby corpse expires after the step fall")
		print("LAB_BABY_SABRE_STEP lip_gravity=", lip_gravity, " flight_gravity=", flight_gravity,
			" descent_mps=", drop_speed, " grass_contact=", grass_contact)
	lab.free()


func check_ranged_attack_handoff() -> void:
	var lab := reference_lab(true)
	root.add_child(lab)
	current_scene = lab
	lab._set_combat_audio(false)
	await ticks(16)
	lab._select_weapon(lab.Weapon.BOW)
	await ticks(6)
	check(lab._bow != null and lab._select_arena_layout(1), "The ranged handoff fixture loads Bow and the rear wall")
	if lab._bow == null or lab.get_node("ArenaFixtures").get_child_count() != 1:
		lab.free()
		return
	var player: CharacterBody3D = lab.player
	player.set_physics_process(false)
	# Keep the zombie within attack range, with a fixed wall behind it.
	var start := Vector3(2.0, 0.02, -3.91)
	player.global_position = start + Vector3.BACK * 1.18
	player.reset_physics_interpolation()
	var group := lab.get_node("Zombies")
	group.corpse_lifetime = 1.2
	group._spawn_serial = 12
	if not group.spawn(player, Basis.IDENTITY, lab.get_node("CombatEffects"), false):
		check(false, "The ranged handoff fixture spawns an adult zombie")
		lab.free()
		return
	var zombie := group.get_child(0) as Zombie
	zombie.global_position = start
	zombie.rotation.y = 0.0
	zombie.reset_physics_interpolation()
	zombie.health = 54
	zombie.max_health = 54
	for i in 180:
		await physics_frame
		if zombie._living_state(zombie.animation.current_animation) == Zombie.ATTACK \
				and zombie.animation.current_animation_position >= 0.49:
			break
	check(zombie.animation.current_animation == Zombie.ActionsStuff.ATTACK,
		"The target winds up a live Actions & Stuff attack")
	var target := zombie.combat_center()
	var origin := Vector3(player.global_position.x, target.y, player.global_position.z)
	var sample_time: float = player.render_presenter.display_clock
	check(lab._bow.fire_arrow(origin, (target - origin).normalized(), 809, origin, true, sample_time),
		"The ranged fixture fires a charged arrow at the attacking zombie")
	var landing := -1.0
	var inherited_spin := 0.0
	var fade_speed := 0.0
	for i in 85:
		await physics_frame
		if not is_instance_valid(zombie):
			break
		if not zombie.ragdoll.running:
			continue
		for part: Dictionary in zombie.ragdoll.inherited.values():
			inherited_spin = maxf(inherited_spin, Vector3(part.angular).length())
		if landing < 0.0 and zombie._corpse_landed:
			landing = zombie._corpse_age
		if zombie._corpse_age >= 1.02:
			var chest: PhysicalBone3D = zombie.ragdoll.bodies.Chest
			fade_speed = maxf(fade_speed, chest.linear_velocity.length())
	check(inherited_spin > 1.0, "A lethal arrow carries angular motion from the live attack pose into the ragdoll")
	check(landing > 0.0 and landing < 0.86 and fade_speed < 1.0,
		"The ranged corpse reaches the floor before the fade with limited late motion")
	check(not is_instance_valid(zombie), "The ranged corpse expires at the ordinary Lab deadline")
	print("LAB_RANGED_WALL_HANDOFF spin=", inherited_spin, " landing=", landing, " fade_speed=", fade_speed)
	lab.free()


func check_unshifted_stagger_handoff() -> void:
	await check_blade_ragdoll(true, BladeFinisherPose.ADULT_STAGGER_SIDE_WALL)
	await check_blade_ragdoll(true, BladeFinisherPose.ADULT_STAGGER_NEAR_WALL)
	await check_blade_ragdoll(true, BladeFinisherPose.ADULT_STAGGER_TWO_WALLS)


func check_stagger_wall_entry() -> void:
	await check_blade_ragdoll(true, BladeFinisherPose.ADULT_STAGGER_WALL_ENTRY)
	await check_blade_ragdoll(true, BladeFinisherPose.ADULT_STAGGER_CLEAR_ANCHOR_PATH)
	await check_blade_ragdoll(true, BladeFinisherPose.ADULT_STAGGER_GRAZING_CORNER)
	await check_blade_ragdoll(true, BladeFinisherPose.ADULT_STAGGER_SHIFTED_CORNER)
	await check_blade_ragdoll(true, BladeFinisherPose.ADULT_STAGGER_LATE_FIRST_STEP)
	await check_blade_ragdoll(true, BladeFinisherPose.ADULT_STAGGER_PINCHED_CORNER)
	await check_blade_ragdoll(true, BladeFinisherPose.ADULT_STAGGER_UNADJUSTED_PINCH)
	var corner_target := Vector3(-2.96780443191528, 0.0199999995529652, -3.83805418014526)
	var corner_direction := Vector3(-0.303933650255203, 0.0, -0.952693164348602)
	await check_blade_ragdoll(true, BladeFinisherPose.ADULT_STAGGER_WALL_FLOOR_LIFT, 2, {
		"target": corner_target,
		"direction": corner_direction,
		"yaw": -1.40643036365509,
		"phase": 0.372073662607005,
		"gap_limit": 0.19,
		"landing_tick_limit": 34,
		"rebound_limit": 0.05,
		"first_shoulder_overlap_limit": 0.14,
	})
	await check_blade_ragdoll(true, BladeFinisherPose.ADULT_STAGGER_WALL_FLOOR_LIFT, 2, {
		"target": corner_target + Vector3(-0.012, 0.0, 0.012),
		"direction": corner_direction.rotated(Vector3.UP, 0.035),
		"yaw": -1.40643036365509,
		"phase": 0.376073662607005,
		"gap_limit": 0.19,
		"landing_tick_limit": 34,
		"rebound_limit": 0.06,
	})


func check_shifted_corner_shoulder() -> void:
	# The body shift clears the side wall while the arm still touches both faces.
	await check_blade_ragdoll(true, BladeFinisherPose.ADULT_STAGGER_WALL_FLOOR_LIFT, 2, {
		"target": Vector3(-3.00688242912292, 0.02, -3.98095011711121),
		"direction": Vector3(-0.147512659430504, 0.0, -0.989060163497925),
		"yaw": -1.48423647880554,
		"phase": 0.386023550297396,
		"clip": Zombie.ActionsStuff.ATTACK,
		"gap_limit": 0.16,
		"first_shoulder_overlap_limit": 0.10,
		"landing_tick_limit": 32,
		"end_height_limit": 0.35,
		"rebound_limit": 0.05,
	})


func check_stagger_wall_landing() -> void:
	await check_blade_ragdoll(true, BladeFinisherPose.ADULT_STAGGER_REAR_WALL_ROLL)
	await check_blade_ragdoll(true, BladeFinisherPose.ADULT_STAGGER_CORNER_ROLL)
	await check_blade_ragdoll(true, BladeFinisherPose.ADULT_STAGGER_WALL_FLOOR_LIFT)
	await check_blade_ragdoll(true, BladeFinisherPose.ADULT_STAGGER_WALL_FLOOR_LIFT, 2, {
		"target": Vector3(-2.91028499603271, 0.0199999995529652, -3.86563444137573),
		"direction": Vector3(-0.35411724448204, 0.0, -0.935200989246368),
		"yaw": -1.55433857440948,
		"phase": 0.360912808589066,
		"gap_limit": 0.18,
		"landing_tick_limit": 34,
		"rebound_limit": 0.05,
	})
	# A second floor correction tends to lift the whole torso in this roll.
	await check_blade_ragdoll(true, BladeFinisherPose.ADULT_STAGGER_WALL_FLOOR_LIFT, 2, {
		"target": Vector3(-2.92228499603271, 0.0199999995529652, -3.8726344413757303),
		"direction": Vector3(-0.38200972513543513, 0.0, -0.9241582564847255),
		"yaw": -1.55433857440948,
		"phase": 0.363912808589066,
		"gap_limit": 0.20,
		"landing_tick_limit": 34,
		"rebound_limit": 0.055,
	})
	# A planted foot and a head against the wall can delay the falling torso.
	await check_blade_ragdoll(true, BladeFinisherPose.ADULT_STAGGER_WALL_FLOOR_LIFT, 2, {
		"target": Vector3(-2.893338834594986, 0.0199999995529652, -3.8563286529488456),
		"direction": Vector3(-0.3432377019523269, 0, -0.93924857197575),
		"yaw": -1.5693071923152995,
		"phase": 0.36231919957291925,
		"gap_limit": 0.19,
		"landing_tick_limit": 70,
		"end_height_limit": 0.50,
		"rebound_limit": 0.06,
	})
	# A side wall can catch the torso while the feet still carry its weight.
	await check_blade_ragdoll(true, BladeFinisherPose.ADULT_STAGGER_WALL_FLOOR_LIFT, 2, {
		"target": Vector3(-2.48373126983643, 0.0199999995529652, -3.5334644317627),
		"direction": Vector3(-0.291275262832642, 0.0, -0.956639289855957),
		"yaw": 0.586850166320801,
		"phase": 0.566409885883331,
		"gap_limit": 0.15,
		"landing_tick_limit": 64,
		"end_height_limit": 0.70,
		"rebound_limit": 0.06,
	})
	# The arm brushes the rear face for a tick before the body reaches the side wall.
	await check_blade_ragdoll(true, BladeFinisherPose.ADULT_STAGGER_WALL_FLOOR_LIFT, 2, {
		"target": Vector3(-2.25951528549194, 0.0199999995529652, -3.09917664527893),
		"direction": Vector3(-0.947445392608643, 0.0, -0.319917470216751),
		"yaw": -2.36203908920288,
		"phase": 0.282305866479874,
		"clip": Zombie.ActionsStuff.PURSUIT,
		"gap_limit": 0.25,
		"landing_tick_limit": 42,
		"rebound_limit": 0.06,
	})
	# A direct rear-wall strike keeps its existing roll.
	await check_blade_ragdoll(true, BladeFinisherPose.ADULT_STAGGER_WALL_FLOOR_LIFT, 2, {
		"target": Vector3(-3.2059805393219, 0.0199999995529652, -3.5292980670929),
		"direction": Vector3(-0.451004534959793, 0.0, -0.892521679401398),
		"yaw": 0.18644842505455,
		"phase": 0.358268594791301,
		"gap_limit": 0.25,
		"landing_tick_limit": 50,
		"end_height_limit": 0.90,
		"rebound_limit": 0.06,
	})
	# A projected direct impact must not disturb a roll supported by the legs.
	await check_blade_ragdoll(true, BladeFinisherPose.ADULT_STAGGER_WALL_FLOOR_LIFT, 2, {
		"target": Vector3(-2.24450302124023, 0.0199999995529652, -2.86344623565674),
		"direction": Vector3(-0.17617329955101, 0.0, -0.98435914516449),
		"yaw": 2.85025000572205,
		"phase": 0.577813923358917,
		"gap_limit": 0.25,
		"landing_tick_limit": 60,
		"rebound_limit": 0.05,
	})
	# The arm approaches the same face one step after the supported head releases.
	await check_blade_ragdoll(true, BladeFinisherPose.ADULT_STAGGER_WALL_FLOOR_LIFT, 2, {
		"target": Vector3(-2.48373126983643, 0.0199999995529652, -3.5404644317627003),
		"direction": Vector3(-0.291275262832642, 0.0, -0.956639289855957),
		"yaw": 0.564850166320801,
		"phase": 0.563909885883331,
		"gap_limit": 0.12,
		"landing_tick_limit": 56,
		"end_height_limit": 0.34,
		"rebound_limit": 0.05,
	})
	# The upper body keeps two wall faces loaded after the feet reach the floor.
	await check_blade_ragdoll(true, BladeFinisherPose.ADULT_STAGGER_WALL_FLOOR_LIFT, 2, {
		"target": Vector3(-2.4927312698364297, 0.0199999995529652, -3.5334644317627),
		"direction": Vector3(-0.291275262832642, 0.0, -0.956639289855957),
		"yaw": 0.564850166320801,
		"phase": 0.566409885883331,
		"clip": &"Zombie_AS_Attack",
		"gap_limit": 0.13,
		"landing_tick_limit": 57,
		"end_height_limit": 0.52,
		"rebound_limit": 0.055,
	})
	# A planted rear foot can keep the torso hanging against a single wall.
	await check_blade_ragdoll(true, BladeFinisherPose.ADULT_STAGGER_WALL_FLOOR_LIFT, 2, {
		"target": Vector3(-2.91028499603271, 0.0199999995529652, -3.86563444137573),
		"direction": Vector3(-0.325906082210808, 0.0, -0.9454021042418619),
		"yaw": -1.55433857440948,
		"phase": 0.363912808589066,
		"clip": &"Zombie_AS_Attack",
		"gap_limit": 0.21,
		"landing_tick_limit": 71,
		"end_height_limit": 0.36,
		"rebound_limit": 0.065,
	})
	# A trailing foot can still meet the floor after normal grip returns.
	await check_blade_ragdoll(true, BladeFinisherPose.ADULT_STAGGER_WALL_FLOOR_LIFT, 2, {
		"target": Vector3(-2.9077907502394287, 0.0199999995529652, -3.8705675512551876),
		"direction": Vector3(-0.376556042843048, 0, -0.9263938398966093),
		"yaw": -1.5502774479569301,
		"phase": 0.36361387626912406,
		"clip": &"Zombie_AS_Attack",
		"gap_limit": 0.21,
		"landing_tick_limit": 61,
		"end_height_limit": 0.33,
		"rebound_limit": 0.028,
	})
	# The hip projection must keep the first foot contact clear before the torso rolls off the wall.
	await check_blade_ragdoll(true, BladeFinisherPose.ADULT_STAGGER_WALL_FLOOR_LIFT, 2, {
		"target": Vector3(-2.47473126983643, 0.0199999995529652, -3.5334644317627),
		"direction": Vector3(-0.291275262832642, 0.0, -0.956639289855957),
		"yaw": 0.586850166320801,
		"phase": 0.5689098858833309,
		"clip": &"Zombie_AS_Attack",
		"gap_limit": 0.13,
		"landing_tick_limit": 55,
		"end_height_limit": 0.34,
		"rebound_limit": 0.04,
	})
	for pose_id in [BladeFinisherPose.ADULT_STAGGER_WALL_FLOOR_LIFT, BladeFinisherPose.ADULT_STAGGER_UNADJUSTED_PINCH]:
		var pose: Dictionary = BLADE_FINISHER_POSES[pose_id]
		var offset := Vector3(0.0 if pose_id == BladeFinisherPose.ADULT_STAGGER_WALL_FLOOR_LIFT else -0.016, 0.0, -0.012)
		await check_blade_ragdoll(true, pose_id, 2, {
			"target": pose.target + offset,
			"direction": (pose.direction as Vector3).rotated(Vector3.UP, -0.035),
			"gap_limit": 0.18,
		})
	var pinch: Dictionary = BLADE_FINISHER_POSES[BladeFinisherPose.ADULT_STAGGER_UNADJUSTED_PINCH]
	for rear_offset in [-0.012, 0.0]:
		await check_blade_ragdoll(true, BladeFinisherPose.ADULT_STAGGER_UNADJUSTED_PINCH, 2, {
			"target": pinch.target + Vector3(0.0, 0.0, rear_offset),
			"direction": (pinch.direction as Vector3).rotated(Vector3.UP, -0.035),
			"gap_limit": 0.18,
			"landing_tick_limit": 42,
			"rebound_limit": 0.08,
		})
	for yaw_offset in [-0.035, 0.035]:
		await check_blade_ragdoll(true, BladeFinisherPose.ADULT_STAGGER_UNADJUSTED_PINCH, 2, {
			"target": pinch.target + Vector3(-0.016, 0.0, 0.012),
			"direction": (pinch.direction as Vector3).rotated(Vector3.UP, yaw_offset),
			"gap_limit": 0.18,
			"landing_tick_limit": 40,
			"rebound_limit": 0.08,
		})
	await check_blade_ragdoll(false, BladeFinisherPose.ADULT_PURSUIT_FLOOR_ROLL)
	await check_blade_ragdoll(true, BladeFinisherPose.ADULT_PURSUIT_FLOOR_ROLL, 0)
	await check_blade_ragdoll(false, BladeFinisherPose.ADULT_SABRE_FLOOR_ROLL)
	# The far foot can still load the floor after the torso begins its first roll.
	await check_blade_ragdoll(true, BladeFinisherPose.ADULT_STAGGER_WALL_FLOOR_LIFT, 2, {
		"target": Vector3(-2.27720141410828, 0.0199999995529652, -2.93312287330627),
		"direction": Vector3(-0.990449190139771, 0.0, -0.13787853717804),
		"yaw": 2.09097027778625,
		"phase": 0.496509939432144,
		"clip": &"Zombie_AS_Pursuit",
		"gap_limit": 0.14,
		"landing_tick_limit": 68,
		"end_height_limit": 0.28,
		"rebound_limit": 0.020,
	})


func check_braced_foot_turn() -> void:
	# When the arm is braced, freeing the foot should let the torso roll without a second bounce.
	await check_blade_ragdoll(true, BladeFinisherPose.ADULT_STAGGER_WALL_FLOOR_LIFT, 2, {
		"target": Vector3(-2.48373126983643, 0.0199999995529652, -3.5334644317627),
		"direction": Vector3(-0.291275262832642, 0.0, -0.956639289855957),
		"yaw": 0.564850166320801,
		"phase": 0.5689098858833309,
		"clip": &"Zombie_AS_Attack",
		"gap_limit": 0.13,
		"landing_tick_limit": 60,
		"end_height_limit": 0.50,
		"rebound_limit": 0.020,
	})
	# A small shift lets the raised arm and head catch on different faces of the corner.
	await check_blade_ragdoll(true, BladeFinisherPose.ADULT_STAGGER_WALL_FLOOR_LIFT, 2, {
		"target": Vector3(-2.48373126983643, 0.0199999995529652, -3.5404644317627),
		"direction": Vector3(-0.291275262832642, 0.0, -0.956639289855957),
		"yaw": 0.564850166320801,
		"phase": 0.5689098858833309,
		"clip": &"Zombie_AS_Attack",
		"gap_limit": 0.13,
		"landing_tick_limit": 62,
		"end_height_limit": 0.55,
		"rebound_limit": 0.04,
	})
	# At this angle the arm stays against a single wall while the feet hold the torso up.
	await check_blade_ragdoll(true, BladeFinisherPose.ADULT_STAGGER_WALL_FLOOR_LIFT, 2, {
		"target": Vector3(-2.48373126983643, 0.0199999995529652, -3.5404644317627),
		"direction": Vector3(-0.291275262832642, 0.0, -0.956639289855957),
		"yaw": 0.608850166320801,
		"phase": 0.5689098858833309,
		"clip": &"Zombie_AS_Attack",
		"gap_limit": 0.13,
		"landing_tick_limit": 58,
		"end_height_limit": 0.75,
		"rebound_limit": 0.030,
	})
	# The arm can hold the chest up even when the weight is offset along the wall.
	await check_blade_ragdoll(true, BladeFinisherPose.ADULT_STAGGER_WALL_FLOOR_LIFT, 2, {
		"target": Vector3(-2.49273126983643, 0.0199999995529652, -3.5264644317627),
		"direction": Vector3(-0.291275262832642, 0.0, -0.956639289855957),
		"yaw": 0.564850166320801,
		"phase": 0.566409885883331,
		"clip": &"Zombie_AS_Attack",
		"gap_limit": 0.13,
		"landing_tick_limit": 49,
		"end_height_limit": 0.75,
		"rebound_limit": 0.035,
	})
	# When the head shares the wall contact, the normal landing cue still fires.
	await check_blade_ragdoll(true, BladeFinisherPose.ADULT_STAGGER_WALL_FLOOR_LIFT, 2, {
		"target": Vector3(-2.47473126983643, 0.0199999995529652, -3.5334644317627),
		"direction": Vector3(-0.291275262832642, 0.0, -0.956639289855957),
		"yaw": 0.564850166320801,
		"phase": 0.5689098858833309,
		"clip": &"Zombie_AS_Attack",
		"gap_limit": 0.14,
		"landing_tick_limit": 63,
	})
	# Keep the torso descending when the planted legs take over from the wall.
	await check_blade_ragdoll(true, BladeFinisherPose.ADULT_STAGGER_WALL_FLOOR_LIFT, 2, {
		"target": Vector3(-2.96350622177124, 0.0199999995529652, -3.81806206703186),
		"direction": Vector3(-0.445359230041504, 0.0, -0.895352005958557),
		"yaw": -0.226285457611084,
		"phase": 0.00481494329869747,
		"clip": &"Zombie_AS_Pursuit",
		"gap_limit": 0.09,
		"landing_tick_limit": 28,
		"end_height_limit": 0.82,
		"rebound_limit": 0.02,
	})
	await check_blade_ragdoll(true, BladeFinisherPose.ADULT_STAGGER_WALL_FLOOR_LIFT, 2, {
		"target": Vector3(-3.20496439933777, 0.0199999995529652, -3.55324244499207),
		"direction": Vector3(-0.444839388132095, 0.0, -0.895610392093658),
		"yaw": 0.17023977637291,
		"phase": 0.355585988137641,
		"clip": &"Zombie_AS_Attack",
		"gap_limit": 0.12,
		"landing_tick_limit": 45,
		"end_height_limit": 0.92,
		"rebound_limit": 0.03,
	})
	# The two planted feet are diagonal. Their bounding rectangle hides
	# the lateral weight shift while an arm braces against the wall.
	await check_blade_ragdoll(true, BladeFinisherPose.ADULT_STAGGER_WALL_FLOOR_LIFT, 2, {
		"target": Vector3(-3.21296439933777, 0.02, -3.54524244499207),
		"direction": Vector3(-0.444839388132095, 0.0, -0.895610392093658),
		"yaw": 0.17023977637291,
		"phase": 0.351585988137641,
		"clip": &"Zombie_AS_Attack",
		"gap_limit": 0.12,
		"landing_tick_limit": 28,
		"end_height_limit": 0.74,
		"rebound_limit": 0.03,
	})
	# The head can also stay on a single wall as the body leans along it.
	await check_blade_ragdoll(true, BladeFinisherPose.ADULT_STAGGER_WALL_FLOOR_LIFT, 2, {
		"target": Vector3(-2.97150622177124, 0.02, -3.81006206703186),
		"direction": Vector3(-0.445359230041504, 0.0, -0.895352005958557),
		"yaw": -0.226285457611084,
		"phase": 0.00881494329869747,
		"clip": &"Zombie_AS_Pursuit",
		"gap_limit": 0.09,
		"landing_tick_limit": 30,
		"end_height_limit": 0.88,
		"rebound_limit": 0.02,
	})
	# A falling right foot has no wall brace when the hip pulls it into the floor.
	await check_blade_ragdoll(true, BladeFinisherPose.ADULT_STAGGER_WALL_FLOOR_LIFT, 2, {
		"target": Vector3(-2.4927312698364297, 0.02, -3.5334644317627),
		"direction": Vector3(-0.291275262832642, 0.0, -0.956639289855957),
		"yaw": 0.608850166320801,
		"phase": 0.5689098858833309,
		"clip": &"Zombie_AS_Attack",
		"gap_limit": 0.11,
		"landing_tick_limit": 54,
		"end_height_limit": 0.45,
		"rebound_limit": 0.04,
	})
	# The opposite foot can be pulled below the floor one tick before landing.
	await check_blade_ragdoll(true, BladeFinisherPose.ADULT_STAGGER_WALL_FLOOR_LIFT, 2, {
		"target": Vector3(-3.19696439933777, 0.02, -3.56124244499207),
		"direction": Vector3(-0.444839388132095, 0.0, -0.895610392093658),
		"yaw": 0.17023977637291,
		"phase": 0.35158598813764097,
		"clip": &"Zombie_AS_Attack",
		"gap_limit": 0.11,
		"landing_tick_limit": 45,
		"end_height_limit": 0.48,
		"rebound_limit": 0.04,
	})
	# When the right arm braces, floor support can alternate between
	# the two feet. A tiny spawn shift used to keep the torso climbing
	# until the roll ran out of time. Exercise both contact sequences.
	for target in [
		Vector3(-2.4927312698364297, 0.02, -3.5264644317627),
		Vector3(-2.49272926983643, 0.02, -3.5264624317627002),
	]:
		await check_blade_ragdoll(true, BladeFinisherPose.ADULT_STAGGER_WALL_FLOOR_LIFT, 2, {
			"target": target,
			"direction": Vector3(-0.291275262832642, 0.0, -0.956639289855957),
			"yaw": 0.564850166320801,
			"phase": 0.563909885883331,
			"clip": &"Zombie_AS_Attack",
			"gap_limit": 0.11,
			# At step 24 the second foot has just taken the load.
			"brace_rise_limit": 0.03,
			"landing_tick_limit": 52,
			"end_height_limit": 0.55,
			"rebound_limit": 0.04,
		})


func check_stagger_support_transfer() -> void:
	# Adjacent float positions can switch which foot gets a contact
	# on the same tick. Exercise both paths through the real combo.
	for target in [
		Vector3(-2.4927315711975098, 0.02, -3.5264644622802734),
		Vector3(-2.4927315711975098, 0.02, -3.5264647006988525),
	]:
		await check_blade_ragdoll(true, BladeFinisherPose.ADULT_STAGGER_WALL_FLOOR_LIFT, 2, {
			"target": target,
			"direction": Vector3(-0.291275262832642, 0.0, -0.956639289855957),
			"yaw": 0.564850166320801,
			"phase": 0.566409885883331,
			"clip": Zombie.ActionsStuff.ATTACK,
			"gap_limit": 0.13,
			"landing_tick_limit": 49,
			"end_height_limit": 0.75,
			"rebound_limit": 0.035,
		})


# The first target can bury a foot or slide an arm down the wall,
# depending on contact order. The adjacent target also exercises the
# sliding arm in the focused run. Both must roll before the fade.
func check_slipping_foot_clearance() -> void:
	for target in [
		Vector3(-2.4927315711975098, 0.02, -3.533464193344116),
		Vector3(-2.4927315711975098, 0.02, -3.5334644317626953),
	]:
		await check_blade_ragdoll(true, BladeFinisherPose.ADULT_STAGGER_WALL_FLOOR_LIFT, 2, {
			"target": target,
			"direction": Vector3(-0.291275262832642, 0.0, -0.956639289855957),
			"yaw": 0.608850166320801,
			"phase": 0.5689098858833309,
			"clip": Zombie.ActionsStuff.ATTACK,
			"gap_limit": 0.11,
			"landing_tick_limit": 54,
			"end_height_limit": 0.50,
			"rebound_limit": 0.04,
			"rise_limit": 0.085,
		})
	# The hand and the opposite foot reach the floor one step apart.
	# Measure the rebound during descent independently of the launch.
	for sample in [
		[Vector3(-2.4918146054961885, 0.02, -3.533997568061433), 0.6091739988791793, 0.5691985211047295],
		[Vector3(-2.4917296121405172, 0.02, -3.5352127653309524), 0.6073566587155048, 0.5690271045319601],
		[Vector3(-2.491511091370507, 0.02, -3.5342938301003692), 0.6074504675129552, 0.5691862037343105],
	]:
		await check_blade_ragdoll(true, BladeFinisherPose.ADULT_STAGGER_WALL_FLOOR_LIFT, 2, {
			"target": sample[0],
			"direction": Vector3(-0.291275262832642, 0.0, -0.956639289855957),
			"yaw": sample[1],
			"phase": sample[2],
			"clip": Zombie.ActionsStuff.ATTACK,
			"gap_limit": 0.11,
			"landing_tick_limit": 54,
			# The hand should slide out rather than prop the torso on three points.
			"end_height_limit": 0.50,
			"late_rise_limit": 0.04,
			"rebound_limit": 0.06,
		})


func check_stagger_split_wall_support() -> void:
	# Head and arm on different faces, both feet planted well outside
	# the torso's load. Landing alone should not leave the chest upright.
	await check_blade_ragdoll(true, BladeFinisherPose.ADULT_STAGGER_WALL_FLOOR_LIFT, 2, {
		"target": Vector3(-2.506285925390774, 0.02, -3.5111735353185605),
		"direction": Vector3(-0.291275262832642, 0.0, -0.956639289855957),
		"yaw": 0.6327451982635303,
		"phase": 0.5632564814469204,
		"clip": &"Zombie_AS_Attack",
		"gap_limit": 0.11,
		"landing_tick_limit": 38,
		"end_height_limit": 0.50,
		"rebound_limit": 0.025,
	})
	# A slightly later pose plants a hand between the wall and both feet.
	# The feet should recover grip before the body fades away.
	await check_blade_ragdoll(true, BladeFinisherPose.ADULT_STAGGER_WALL_FLOOR_LIFT, 2, {
		"target": Vector3(-2.506285925390774, 0.02, -3.5111735353185605),
		"direction": Vector3(-0.291275262832642, 0.0, -0.956639289855957),
		"yaw": 0.6327451982635303,
		"phase": 0.5642564814469204,
		"clip": &"Zombie_AS_Attack",
		"gap_limit": 0.11,
		"landing_tick_limit": 68,
		"end_height_limit": 0.63,
		"rebound_limit": 0.025,
	})
	# Both feet can still be skidding when the hand meets the floor.
	# Sharing the hand correction with the torso used to bounce it upwards.
	await check_blade_ragdoll(true, BladeFinisherPose.ADULT_STAGGER_WALL_FLOOR_LIFT, 2, {
		"target": Vector3(-2.506285925390774, 0.02, -3.5111735353185605),
		"direction": Vector3(-0.291275262832642, 0.0, -0.956639289855957),
		"yaw": 0.6317451982635303,
		"phase": 0.5642564814469204,
		"clip": &"Zombie_AS_Attack",
		"gap_limit": 0.11,
		"landing_tick_limit": 68,
		"end_height_limit": 0.64,
		"late_rise_limit": 0.04,
		"rebound_limit": 0.035,
	})

func run() -> void:
	if "--adult-stagger-wall-entry" in OS.get_cmdline_user_args():
		await check_stagger_wall_entry()
		await check_shifted_corner_shoulder()
		print("LAB_STAGGER_WALL_ENTRY failures=", failures)
		quit(0 if failures.is_empty() else 1)
		return
	if "--adult-stagger-wall-landing" in OS.get_cmdline_user_args():
		await check_stagger_wall_landing()
		await check_braced_foot_turn()
		await check_stagger_support_transfer()
		await check_slipping_foot_clearance()
		await check_stagger_split_wall_support()
		print("LAB_STAGGER_WALL_LANDING failures=", failures)
		quit(0 if failures.is_empty() else 1)
		return
	if "--adult-stagger-unshifted-wall" in OS.get_cmdline_user_args():
		await check_unshifted_stagger_handoff()
		print("LAB_STAGGER_UNSHIFTED_WALL failures=", failures)
		quit(0 if failures.is_empty() else 1)
		return
	if "--adult-shoulder-flight" in OS.get_cmdline_user_args():
		await check_blade_ragdoll(true, BladeFinisherPose.ADULT_SHOULDER_FLIGHT)
		print("LAB_ADULT_SHOULDER_FLIGHT failures=", failures)
		quit(0 if failures.is_empty() else 1)
		return
	if "--adult-blade-finisher-stagger" in OS.get_cmdline_user_args():
		await check_blade_ragdoll(true, BladeFinisherPose.ADULT_STAGGER_HANDOFF)
		print("LAB_ADULT_BLADE_FINISHER failures=", failures)
		quit(0 if failures.is_empty() else 1)
		return
	if "--ordinary-shoulder-wall-entry" in OS.get_cmdline_user_args():
		await check_sabre_corner_anchor(&"Arm.L", &"idle_shoulder_wall_entry", Zombie.DeathStrike.GROUND)
		await check_sabre_corner_anchor(&"Arm.L", &"late_unreported_wall_entry", Zombie.DeathStrike.GROUND)
		await check_sabre_corner_anchor(&"Arm.L", &"repeated_floor_recovery", Zombie.DeathStrike.GROUND)
		print("LAB_ORDINARY_SHOULDER_WALL failures=", failures)
		quit(0 if failures.is_empty() else 1)
		return
	if "--seated-shoulder-wall-overlap" in OS.get_cmdline_user_args():
		await check_sabre_corner_anchor(&"Arm.L", &"seated_shoulder_wall_overlap", Zombie.DeathStrike.GROUND, 500.0)
		await check_sabre_corner_anchor(&"Arm.L", &"seated_shoulder_wall_overlap", Zombie.DeathStrike.GROUND)
		await check_sabre_corner_anchor(&"Arm.L", &"seated_shoulder_wall_overlap")
		print("LAB_SEATED_SHOULDER_WALL failures=", failures)
		quit(0 if failures.is_empty() else 1)
		return
	if "--baby-blade-finisher-hip" in OS.get_cmdline_user_args():
		await check_sabre_corner_anchor(&"Leg.L", &"baby_torso_reaching_wall", Zombie.DeathStrike.GROUND)
		await check_sabre_corner_anchor(&"Leg.R", &"baby_hip_turn_against_wall", Zombie.DeathStrike.GROUND)
		await check_sabre_corner_anchor(&"Leg.L", &"baby_hip_turn_before_wall", Zombie.DeathStrike.GROUND)
		await check_sabre_corner_anchor(&"Leg.L", &"baby_hip_turn_with_braced_arm", Zombie.DeathStrike.GROUND)
		await check_sabre_corner_anchor(&"Leg.R", &"baby_hip_turn_with_braced_head", Zombie.DeathStrike.GROUND)
		await check_sabre_corner_anchor(&"Leg.R", &"baby_hip_braced_as_opposite_foot_touches_down", Zombie.DeathStrike.GROUND)
		await check_sabre_corner_anchor(&"Leg.L", &"baby_hip_braced_as_free_leg_touches_down", Zombie.DeathStrike.GROUND)
		await check_blade_ragdoll(false)
		await check_blade_ragdoll(true)
		await check_blade_ragdoll(true, BladeFinisherPose.MOVE)
		await check_blade_ragdoll(false, BladeFinisherPose.STAGGER_HANDOFF)
		await check_blade_ragdoll(true, BladeFinisherPose.STAGGER_HANDOFF)
		await check_blade_ragdoll(true, BladeFinisherPose.GLANCING_STAGGER_HANDOFF)
		await check_blade_ragdoll(true, BladeFinisherPose.BABY_CORNER_ROLL)
		await check_blade_ragdoll(true, BladeFinisherPose.BABY_CORNER_FLOOR_LIFT)
		await check_blade_ragdoll(true, BladeFinisherPose.BABY_CORNER_REPORTED_WALL)
		await check_blade_ragdoll(true, BladeFinisherPose.BABY_CORNER_FOLDED_HIPS)
		await check_blade_ragdoll(true, BladeFinisherPose.BABY_CORNER_BRACED_FOOT)
		await check_blade_ragdoll(true, BladeFinisherPose.BABY_CORNER_FOOT_WITHOUT_CONTACT)
		print("LAB_BABY_BLADE_FINISHER failures=", failures)
		quit(0 if failures.is_empty() else 1)
		return
	if "--baby-sabre-first-contact" in OS.get_cmdline_user_args():
		await check_baby_sabre_first_hit(true)
		await check_baby_sabre_first_hit(false)
		quit(0 if failures.is_empty() else 1)
		return
	if OS.get_cmdline_user_args().has("--sabre-pursuit-handoff"):
		await check_sabre_corner_anchor(&"Arm.L", &"pursuit_between_walls")
		await check_sabre_corner_anchor(&"Arm.L", &"pursuit_rear_wall")
		await check_sabre_corner_anchor(&"Arm.L", &"pursuit_deep_corner")
		await check_sabre_corner_anchor(&"Arm.R", &"pursuit_shoulder_leaving_wall")
		await check_sabre_corner_anchor(&"Arm.L", &"pursuit_embedded_shoulder")
		await check_sabre_corner_anchor(&"Arm.L", &"pursuit_rear_then_side")
		await check_sabre_corner_anchor(&"Arm.L", &"pursuit_shoulder_after_contact")
		quit(0 if failures.is_empty() else 1)
		return
	if OS.get_cmdline_user_args().has("--adult-sabre-wall-entry"):
		await check_sabre_corner_anchor(&"Arm.L", &"late_unreported_wall_entry")
		await check_sabre_corner_anchor(&"Arm.L", &"first_unreported_wall_entry")
		await check_sabre_corner_anchor(&"Arm.L", &"early_single_wall_contact")
		await check_sabre_corner_anchor(&"Arm.L", &"first_wall_subthreshold")
		await check_sabre_corner_anchor(&"Arm.R", &"loaded_rear_shoulder")
		await check_sabre_corner_anchor(&"Arm.L", &"shoulder_and_head_enter_corner")
		await check_sabre_corner_anchor(&"Arm.L", &"seated_shoulder_wall_overlap")
		print("LAB_SABRE_WALL_ENTRY failures=", failures)
		quit(0 if failures.is_empty() else 1)
		return
	if OS.get_cmdline_user_args().has("--adult-sabre-shoulder-handoff"):
		await check_sabre_corner_anchor(&"Arm.R", &"rear_wall_shoulder")
		await check_sabre_corner_anchor(&"Arm.R", &"side_wall_shoulder")
		await check_sabre_corner_anchor(&"Arm.R", &"pinched_shoulder")
		quit(0 if failures.is_empty() else 1)
		return
	if OS.get_cmdline_user_args().has("--adult-sabre-wall-swing"):
		await check_sabre_corner_anchor(&"Arm.R", &"opposite_wall_swing")
		await check_sabre_corner_anchor(&"Arm.L", &"opposite_wall_inverted")
		quit(0 if failures.is_empty() else 1)
		return
	if OS.get_cmdline_user_args().has("--adult-sabre-near-wall-swing"):
		await check_sabre_corner_anchor(&"Arm.R", &"wall_before_contact")
		await check_sabre_corner_anchor(&"Arm.L", &"wall_corner_contacts")
		quit(0 if failures.is_empty() else 1)
		return
	if OS.get_cmdline_user_args().has("--adult-sabre-wall-handoff-rebound"):
		await check_sabre_corner_anchor(&"Arm.L", &"wall_contact_brace")
		await check_sabre_corner_anchor(&"Arm.L", &"wall_contact_brace_neighbor")
		await check_sabre_corner_anchor(&"Arm.L", &"two_face_shoulder_handoff")
		quit(0 if failures.is_empty() else 1)
		return
	if OS.get_cmdline_user_args().has("--baby-sabre-corner-leg"):
		await check_sabre_corner_anchor(&"Leg.R")
		quit(0 if failures.is_empty() else 1)
		return
	if OS.get_cmdline_user_args().has("--baby-sabre-corner-neck"):
		await check_sabre_corner_anchor(&"Head")
		quit(0 if failures.is_empty() else 1)
		return
	if OS.get_cmdline_user_args().has("--baby-sabre-corner-move"):
		await check_sabre_corner_anchor(&"Leg.L")
		quit(0 if failures.is_empty() else 1)
		return
	if OS.get_cmdline_user_args().has("--baby-sabre-wall-hip"):
		await check_sabre_corner_anchor(&"Leg.L", &"idle_hip_after_wall")
		await check_sabre_corner_anchor(&"Leg.L", &"move_hip_after_wall")
		await check_sabre_corner_anchor(&"Leg.R", &"attack_hip_after_corner")
		await check_sabre_corner_anchor(&"Leg.R", &"hip_above_braced_foot")
		quit(0 if failures.is_empty() else 1)
		return
	if OS.get_cmdline_user_args().has("--baby-sabre-corner-release"):
		await check_sabre_corner_anchor(&"Leg.R", &"release")
		quit(0 if failures.is_empty() else 1)
		return
	if OS.get_cmdline_user_args().has("--baby-sabre-corner-floor-idle"):
		await check_sabre_corner_anchor(&"Leg.R", &"floor_idle")
		quit(0 if failures.is_empty() else 1)
		return
	if OS.get_cmdline_user_args().has("--baby-sabre-corner-floor-swing"):
		await check_sabre_corner_anchor(&"Leg.R", &"floor_swing")
		quit(0 if failures.is_empty() else 1)
		return
	if OS.get_cmdline_user_args().has("--baby-sabre-corner-shoulder-launch"):
		await check_sabre_corner_anchor(&"Arm.L", &"shoulder_launch")
		await check_sabre_corner_anchor(&"Arm.R", &"shoulder_about_to_hit_wall")
		quit(0 if failures.is_empty() else 1)
		return
	if OS.get_cmdline_user_args().has("--baby-sabre-wall-roll"):
		await check_baby_sabre_wall_roll()
		await check_baby_sabre_wall_roll(true)
		quit(0 if failures.is_empty() else 1)
		return
	if OS.get_cmdline_user_args().has("--sloped-edge"):
		await check_sloped_edge_landing(false)
		await check_sloped_edge_landing(true)
		print("LAB_SLOPE_EDGE failures=", failures)
		quit(0 if failures.is_empty() else 1)
		return
	if OS.get_cmdline_user_args().has("--arena-stone-cap"):
		await check_sabre_stone_cap_release()
		await check_sabre_stone_cap_release(true)
		await check_sabre_stone_cap_release(true, 0.48)
		await check_baby_sabre_step_release()
		await check_baby_sabre_step_release(true)
		quit(0 if failures.is_empty() else 1)
		return
	if OS.get_cmdline_user_args().has("--arena-layout"):
		var lab := reference_lab()
		root.add_child(lab)
		current_scene = lab
		var picker := lab.get_node_or_null("HUD/ArenaLayout") as OptionButton
		check(picker != null, "Player can choose the terrain fixture in the existing HUD")
		if picker != null:
			await check_arena_layout(lab, picker)
		lab.free()
		await check_sabre_shoulder_slide()
		await check_sabre_shoulder_slide(0.12, 0.12, 2, 1.25)
		await check_sabre_shoulder_slide(0.28, 0.21, 5, 1.25)
		await check_ranged_attack_handoff()
		print("LAB_ARENA_LAYOUT failures=", failures)
		quit(0 if failures.is_empty() else 1)
		return
	if OS.get_cmdline_user_args().has("--compound-contact-arm"):
		await check_corner_ragdoll(20, 2.0, true, -1.0, 0.29, Zombie.DeathStrike.SABRE_FINISHER,
			1150.0, true, CornerFixture.NONE, Vector2.ONE, deg_to_rad(27.0), Zombie.ActionsStuff.ATTACK)
		await check_corner_ragdoll(2, 2.0, true, -1.0, 0.23, Zombie.DeathStrike.SABRE_FINISHER,
			1150.0, true, CornerFixture.NONE, Vector2.ONE, deg_to_rad(27.0), Zombie.ActionsStuff.ATTACK)
		print("LAB_COMPOUND_CONTACT_ARM failures=", failures)
		quit(0 if failures.is_empty() else 1)
		return
	if OS.get_cmdline_user_args().has("--compound-free-arm"):
		await check_free_arm_at_compound_wall()
		print("LAB_COMPOUND_ARM failures=", failures)
		quit(0 if failures.is_empty() else 1)
		return
	if OS.get_cmdline_user_args().has("--rotated-wall-arm"):
		await check_corner_ragdoll(24, 4.90, true, -1.0, 0.18, Zombie.DeathStrike.SABRE_FINISHER,
			1150.0, false, CornerFixture.NONE, Vector2.ONE, deg_to_rad(27.0), Zombie.ActionsStuff.ATTACK)
		print("LAB_ROTATED_WALL_ARM failures=", failures)
		quit(0 if failures.is_empty() else 1)
		return
	await check_wall_entry_rays()
	await run_case(true)
	await run_case(false)
	await check_sloped_arena_landing(false)
	await check_sloped_arena_landing(true)
	await check_sloped_edge_landing(false)
	await check_sloped_edge_landing(true)
	await check_wall_handoff()
	await check_wall_handoff(true)
	await check_wall_handoff(false, true)
	await check_straddled_wall_handoff(&"Zombie_BasicAttack", 3, 17, "Arm.L")
	await check_straddled_wall_handoff(&"Zombie_Walk", 2, 11, "Arm.L")
	await check_straddled_wall_handoff(&"Zombie_Staggered", 11, 7, "Head")
	await check_wall_pinned_joint()
	await check_wall_pinned_joint(true)
	await check_edge_landing_gravity()
	await check_corner_ragdoll(16, 2.0, true, -1.0, 0.18)
	await check_corner_ragdoll(16, 2.0, true, -1.0, 0.22, Zombie.DeathStrike.GROUND,
		MeleeTools.strikes(MeleeTools.Tool.SHOVEL).back().strength)
	await check_corner_ragdoll(16, 2.0, true, -1.0, 0.24, Zombie.DeathStrike.AIR,
		MeleeTools.air_strike(MeleeTools.Tool.PICKAXE).strength)
	await check_corner_ragdoll(77, 2.0, true, -1.0, 0.25, Zombie.DeathStrike.AIR,
		MeleeTools.air_strike(MeleeTools.Tool.PICKAXE).strength)
	await check_corner_ragdoll(170, 2.0, true, -1.0, 0.23)
	await check_corner_ragdoll(287, 2.0, true, -1.0, 0.17)
	await check_corner_ragdoll(396, 2.0, true, -1.0, 0.19)
	await check_corner_ragdoll(433, 2.0, true, -1.0, 0.20)
	await check_corner_ragdoll(65, 4.25)
	await check_corner_ragdoll(29, 4.25, false, 50.0 / float(ProjectSettings.get_setting("physics/3d/default_gravity")))
	await check_corner_ragdoll(101, 4.05)
	await check_corner_ragdoll(113, 4.95)
	await check_corner_ragdoll(238, 4.90, false, 1.0)
	await check_corner_ragdoll(113, 4.60, true, -1.0, 0.12, Zombie.DeathStrike.SABRE_FINISHER, 1150.0, true)
	await check_corner_ragdoll(108, 4.90, false, 1.0, 0.09, Zombie.DeathStrike.SABRE_FINISHER, 1150.0, true)
	await check_corner_ragdoll(238, 4.80, true, -1.0, 0.12, Zombie.DeathStrike.SABRE_FINISHER, 1150.0, true)
	await check_corner_ragdoll(87, 4.90, true, -1.0, 0.09, Zombie.DeathStrike.SABRE_FINISHER,
		1150.0, true, CornerFixture.SUPPORT_BEVEL)
	await check_corner_ragdoll(141, 2.0, true, -1.0, 0.18, Zombie.DeathStrike.SABRE_FINISHER,
		1150.0, true, CornerFixture.PINCHED_ARM)
	await check_corner_ragdoll(141, 2.0, true, -1.0, 0.18, Zombie.DeathStrike.SABRE_FINISHER,
		1150.0, false, CornerFixture.PINCHED_ARM_FROZEN_WALLS)
	for seed: int in [5, 13, 36, 43]:
		await check_corner_ragdoll(seed, 0.40, false, -1.0, INF, Zombie.DeathStrike.SABRE_FINISHER,
			1150.0, true, CornerFixture.NONE, Vector2(10.0, 10.0))
	# The feet and torso stay supported while the head rests against both faces.
	await check_corner_ragdoll(90, 4.90, true, -1.0, INF, Zombie.DeathStrike.SABRE_FINISHER,
		1150.0, true, CornerFixture.NONE, Vector2(10.0, 10.0))
	await check_wall_rebound(77, Vector3(2.25, 0.02, 2.25), -0.57424086332321,
		&"Zombie_Walk_Variant2", 0.13333353201548)
	await check_wall_rebound(96, Vector3(1.35, 0.02, 4.05), 2.56416249275208,
		&"Zombie_Walk", 0.39999988079071)
	await check_wall_rebound(19, Vector3(4.05, 0.02, -3.15), 0.02946007624269,
		&"Zombie_BasicAttack", 1.45, "Arm.L", 0.12, true)
	await check_wall_rebound(69, Vector3(4.05, 0.02, 1.35), 3.10392570495605,
		&"Zombie_Walk", 0.51666654745737, "Arm.R", 0.145)
	await check_wall_rebound(69, Vector3(4.05, 0.02, 1.35), 3.10486793518066,
		&"Zombie_Walk", 0.36666654745737, "Arm.R", 0.13)
	await check_wall_rebound(99, Vector3(4.05, 0.02, 4.05), -0.14667794108391,
		&"Zombie_Walk", 0.41666654745737, "Arm.L", 0.125)
	await check_wall_rebound(29, Vector3(4.05, 0.02, -2.25), -3.00971364974976,
		&"Zombie_Walk_Variant2", 0.31666686534881, "Arm.R", 0.128, true)
	await check_wall_rebound(95, Vector3(0.45, 0.02, 4.05), -2.78497982025146,
		&"Zombie_Walk_Variant2", 0.11666686534881, "Head", 0.145, true)
	await check_wall_rebound(39, Vector3(4.05, 0.02, -1.35), -1.56346619129181,
		&"Zombie_Walk", 0.39999988079071, "Head", 0.14)
	await check_wall_rebound(99, Vector3(4.05, 0.02, 4.05), -0.6086288690567,
		&"Zombie_Walk", 0.39999988079071, "Head", 0.14)
	await check_wall_rebound(46, Vector3(1.35, 0.02, -0.45), -1.91272187232971,
		&"Zombie_Walk_Variant1", 0.11666686534881, "Head", 0.13, false, 0.28)
	await check_wall_rebound(46, Vector3(1.35, 0.02, -0.45), -1.80590081214905,
		&"Zombie_Walk_Variant1", 0.13333353201548, "Head", 0.13, false, 0.28)
	await check_wall_rebound(17, Vector3(2.25, 0.02, -3.15), -0.67080754041672,
		&"Zombie_Walk_Variant2", 0.13333353201548, "Arm.L", 0.145)
	await check_wall_rebound(94, Vector3(-0.45, 0.02, 4.05), -2.41648817062378,
		&"Zombie_Walk_Variant1", 0.10000019868214, "Head", 0.13, false, INF, true)
	await check_corner_ragdoll(101, 4.95, true, -1.0, INF, Zombie.DeathStrike.SABRE_FINISHER,
		1150.0, false, CornerFixture.FROZEN_WALLS)
	await check_wall_brace_impact(20, 27.0, -58.0, "Attack", true, Zombie.ATTACK)
	await check_wall_brace_impact(69, 45.0, -85.0, "AirAttack", false, Zombie.IDLE)
	await check_wall_brace_impact(74, 45.0, -85.0, "Attack", false, Zombie.ATTACK)
	await check_wall_brace_impact(29, 27.0, -58.0, "Attack", false, Zombie.ATTACK, 100.0, 2)
	await check_stacked_wall_handoff(1.08, 24, 1150.0, [&"Zombie_ExpressiveWalk", &"Zombie_ExpressiveRun"])
	await check_stacked_wall_handoff(1.35, 24, 1150.0, [&"Zombie_Walk"])
	await check_stacked_wall_handoff(1.35, 130, 800.0, [&"Zombie_Walk_Variant1"])
	await check_one_foot_stacked_wall_landing()
	await check_sustained_wall_landing()
	await check_wall_shoulder_rebound(1.08, 77, &"Zombie_ExpressiveRun", 0.145, 17.0 / 60.0)
	await check_wall_shoulder_rebound(1.08, 73, &"Zombie_ExpressiveWalk", 0.145)
	await check_wall_shoulder_rebound(1.35, 73, &"Zombie_ExpressiveWalk", 0.145)
	await check_wall_shoulder_rebound(1.08, 73, &"Zombie_Walk_Variant1", 0.26)
	await check_corner_ragdoll(101, 2.0, true, -1.0, 0.12, Zombie.DeathStrike.SABRE_FINISHER,
		1150.0, false, CornerFixture.NONE, Vector2.ONE, 0.0, Zombie.ActionsStuff.MOVE)
	await check_corner_ragdoll(238, 2.0, true, -1.0, 0.12, Zombie.DeathStrike.SABRE_FINISHER,
		1150.0, false, CornerFixture.NONE, Vector2.ONE, 0.0, Zombie.ActionsStuff.ATTACK)
	await check_wall_brace_impact(20, 27.0, -58.0, "Attack", true, Zombie.ActionsStuff.ATTACK)
	await check_wall_brace_impact(29, 27.0, -58.0, "Attack", false, Zombie.ActionsStuff.ATTACK, 100.0, 2)
	await check_sabre_shoulder_slide()
	await check_sabre_shoulder_slide(0.12, 0.12, 2, 1.25)
	await check_sabre_shoulder_slide(0.28, 0.21, 5, 1.25)
	await check_baby_sabre_wall_roll()
	await check_baby_sabre_wall_roll(true)
	await check_baby_sabre_first_hit(true)
	await check_baby_sabre_first_hit(false)
	await check_sabre_corner_anchor(&"Leg.R")
	await check_sabre_corner_anchor(&"Head")
	await check_sabre_corner_anchor(&"Leg.L")
	await check_sabre_corner_anchor(&"Leg.L", &"idle_hip_after_wall")
	await check_sabre_corner_anchor(&"Leg.L", &"move_hip_after_wall")
	await check_sabre_corner_anchor(&"Leg.R", &"attack_hip_after_corner")
	await check_sabre_corner_anchor(&"Leg.R", &"hip_above_braced_foot")
	await check_sabre_corner_anchor(&"Leg.R", &"release")
	await check_sabre_corner_anchor(&"Leg.R", &"floor_idle")
	await check_sabre_corner_anchor(&"Leg.R", &"floor_swing")
	await check_sabre_corner_anchor(&"Arm.L", &"shoulder_launch")
	await check_sabre_corner_anchor(&"Arm.R", &"shoulder_about_to_hit_wall")
	await check_sabre_corner_anchor(&"Arm.R", &"rear_wall_shoulder")
	await check_sabre_corner_anchor(&"Arm.R", &"side_wall_shoulder")
	await check_sabre_corner_anchor(&"Arm.R", &"pinched_shoulder")
	await check_sabre_corner_anchor(&"Arm.R", &"opposite_wall_swing")
	await check_sabre_corner_anchor(&"Arm.L", &"opposite_wall_inverted")
	await check_sabre_corner_anchor(&"Arm.R", &"wall_before_contact")
	await check_sabre_corner_anchor(&"Arm.L", &"wall_corner_contacts")
	await check_sabre_corner_anchor(&"Arm.L", &"wall_contact_brace")
	await check_sabre_corner_anchor(&"Arm.L", &"wall_contact_brace_neighbor")
	await check_sabre_corner_anchor(&"Arm.L", &"two_face_shoulder_handoff")
	await check_sabre_corner_anchor(&"Arm.L", &"late_unreported_wall_entry")
	await check_sabre_corner_anchor(&"Arm.L", &"first_unreported_wall_entry")
	await check_sabre_corner_anchor(&"Arm.L", &"early_single_wall_contact")
	await check_sabre_corner_anchor(&"Arm.L", &"first_wall_subthreshold")
	await check_sabre_corner_anchor(&"Arm.R", &"loaded_rear_shoulder")
	await check_sabre_corner_anchor(&"Arm.L", &"shoulder_and_head_enter_corner")
	await check_sabre_corner_anchor(&"Arm.L", &"seated_shoulder_wall_overlap")
	await check_sabre_corner_anchor(&"Arm.L", &"seated_shoulder_wall_overlap", Zombie.DeathStrike.GROUND, 500.0)
	await check_sabre_corner_anchor(&"Arm.L", &"seated_shoulder_wall_overlap", Zombie.DeathStrike.GROUND)
	await check_sabre_corner_anchor(&"Arm.L", &"idle_shoulder_wall_entry", Zombie.DeathStrike.GROUND)
	await check_sabre_corner_anchor(&"Arm.L", &"late_unreported_wall_entry", Zombie.DeathStrike.GROUND)
	await check_sabre_corner_anchor(&"Arm.L", &"repeated_floor_recovery", Zombie.DeathStrike.GROUND)
	await check_sabre_corner_anchor(&"Leg.L", &"baby_torso_reaching_wall", Zombie.DeathStrike.GROUND)
	await check_sabre_corner_anchor(&"Leg.R", &"baby_hip_turn_against_wall", Zombie.DeathStrike.GROUND)
	await check_sabre_corner_anchor(&"Leg.L", &"baby_hip_turn_before_wall", Zombie.DeathStrike.GROUND)
	await check_sabre_corner_anchor(&"Leg.L", &"baby_hip_turn_with_braced_arm", Zombie.DeathStrike.GROUND)
	await check_sabre_corner_anchor(&"Leg.R", &"baby_hip_turn_with_braced_head", Zombie.DeathStrike.GROUND)
	await check_sabre_corner_anchor(&"Leg.R", &"baby_hip_braced_as_opposite_foot_touches_down", Zombie.DeathStrike.GROUND)
	await check_sabre_corner_anchor(&"Leg.L", &"baby_hip_braced_as_free_leg_touches_down", Zombie.DeathStrike.GROUND)
	await check_sabre_corner_anchor(&"Arm.L", &"pursuit_between_walls")
	await check_sabre_corner_anchor(&"Arm.L", &"pursuit_rear_wall")
	await check_sabre_corner_anchor(&"Arm.L", &"pursuit_deep_corner")
	await check_sabre_corner_anchor(&"Arm.R", &"pursuit_shoulder_leaving_wall")
	await check_sabre_corner_anchor(&"Arm.L", &"pursuit_embedded_shoulder")
	await check_sabre_corner_anchor(&"Arm.L", &"pursuit_rear_then_side")
	await check_sabre_corner_anchor(&"Arm.L", &"pursuit_shoulder_after_contact")
	await check_ranged_attack_handoff()
	await check_sabre_stone_cap_release()
	await check_sabre_stone_cap_release(true)
	await check_sabre_stone_cap_release(true, 0.48)
	await check_baby_sabre_step_release()
	await check_baby_sabre_step_release(true)
	await check_blade_ragdoll(false)
	await check_blade_ragdoll(true)
	await check_blade_ragdoll(true, BladeFinisherPose.MOVE)
	await check_blade_ragdoll(false, BladeFinisherPose.STAGGER_HANDOFF)
	await check_blade_ragdoll(true, BladeFinisherPose.STAGGER_HANDOFF)
	await check_blade_ragdoll(true, BladeFinisherPose.GLANCING_STAGGER_HANDOFF)
	await check_blade_ragdoll(true, BladeFinisherPose.BABY_CORNER_ROLL)
	await check_blade_ragdoll(true, BladeFinisherPose.BABY_CORNER_FLOOR_LIFT)
	await check_blade_ragdoll(true, BladeFinisherPose.BABY_CORNER_REPORTED_WALL)
	await check_blade_ragdoll(true, BladeFinisherPose.BABY_CORNER_FOLDED_HIPS)
	await check_blade_ragdoll(true, BladeFinisherPose.BABY_CORNER_BRACED_FOOT)
	await check_blade_ragdoll(true, BladeFinisherPose.BABY_CORNER_FOOT_WITHOUT_CONTACT)
	await check_blade_ragdoll(true, BladeFinisherPose.ADULT_STAGGER_HANDOFF)
	await check_blade_ragdoll(true, BladeFinisherPose.ADULT_SHOULDER_FLIGHT)
	await check_unshifted_stagger_handoff()
	await check_stagger_wall_landing()
	await check_stagger_wall_entry()
	await check_braced_foot_turn()
	await check_shifted_corner_shoulder()
	await check_stagger_support_transfer()
	await check_slipping_foot_clearance()
	await check_stagger_split_wall_support()
	print("MECHANIC_LAB_TERRAIN_RAGDOLL failures=", failures)
	quit(0 if failures.is_empty() else 1)

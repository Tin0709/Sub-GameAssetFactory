extends SceneTree

const Lab := preload("res://scenes/dev/MechanicLab.tscn")
const Zombie := preload("res://scripts/mechanic_lab_zombie.gd")
var failures: Array[String] = []

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failures.append(label)
		push_error(label)

func run() -> void:
	var lab := Lab.instantiate()
	root.add_child(lab)
	current_scene = lab
	lab.player.set_physics_process(false)
	var group := lab.get_node("Zombies")
	var floor_shape := lab.get_node("Ground/Collision") as CollisionShape3D
	# Keep a crowd after two removals and two pairs of simultaneous deaths.
	for i in Zombie.CROWD_RETRY_MIN_ZOMBIES + 6:
		if not group.spawn(lab.player, Basis.IDENTITY, lab.get_node("CombatEffects"), true, i == 1):
			quit(2)
			return
		var member := group.get_child(i) as Zombie
		member.set_physics_process(false)
		member.position = Vector3(10 + i % 8 * 2, 0.01, 10 + int(i / 8) * 2)
	await physics_frame
	group.get_child(-1).free()
	group.get_child(-1).free()
	check(not group.closing_crowd_gap(floor_shape, Vector3(14, 0, 18)), "Cleanup must not open a lane")
	var actor := group.get_child(0) as Zombie
	var peer := group.get_child(1) as Zombie
	var a := group.get_child(-1) as Zombie
	var b := group.get_child(-2) as Zombie
	var point := Vector3(16, 0, 18)
	a.position = point
	b.position = point + Vector3.LEFT * 24.0
	a.health = 0
	b.health = 0
	check(not group.closing_crowd_gap(floor_shape, point) and not group.closing_crowd_gap(floor_shape, b.position),
		"Two isolated losses should not open a lane")
	a.health = 1
	b.health = 1
	await physics_frame
	var original_hz := Engine.physics_ticks_per_second
	for hz in [30, 60, 120]:
		Engine.physics_ticks_per_second = hz
		await check_lane(actor, peer, hz, group, floor_shape)
		await check_lane(peer, actor, hz, group, floor_shape)
		await check_pinched_step(actor, peer, group.get_child(2), hz)
		await check_pinched_step(peer, actor, group.get_child(2), hz)
	await check_rolling_losses(group, floor_shape)
	await check_separate_lanes(group, floor_shape)
	Engine.physics_ticks_per_second = original_hz
	print("LAB_CROWD_GAP failures=", failures)
	lab.free()
	quit(0 if failures.is_empty() else 1)

func check_pinched_step(actor: Zombie, left: Zombie, right: Zombie, hz: int) -> void:
	# A narrow V between two capsules can end the slide early with only
	# side normals. Reproduce that contact using the real physics layers.
	var base := Vector3(-12, 0.00115, -15)
	var request := Vector3.RIGHT * 2.0
	var radius := actor.contact_capsule_dimensions().x
	var mask := actor.collision_mask
	var parked := right.position
	actor.position = base
	left.position = base + Vector3.RIGHT * 2.0
	right.position = base + Vector3.LEFT * 2.0
	await physics_frame
	actor.velocity = Vector3.DOWN * 3.0
	actor.move_and_slide()
	check(actor.is_on_floor(), "The pinched walker starts grounded")
	# Recreate a tiny lift from the previous side collision, just beyond
	# the controller margin, without disabling any floor or peer layers.
	actor.position = base
	var left_offset := Vector3.RIGHT.rotated(Vector3.UP, deg_to_rad(87)) * (radius + left.contact_capsule_dimensions().x)
	var right_offset := Vector3.RIGHT.rotated(Vector3.UP, deg_to_rad(-87)) * (radius + right.contact_capsule_dimensions().x)
	left.position = base + left_offset
	right.position = base + right_offset
	await physics_frame
	actor.velocity = request
	actor._resolve_live_step(actor.global_position, request, 1.0 / hz, true, true, true, true, base + request)
	var label := "pinched baby=%s hz=%d" % [actor.is_baby, hz]
	check(actor.is_on_wall() and actor.get_slide_collision_count() < actor.max_slides, "Short side slide " + label)
	check(actor.is_on_floor() and actor.velocity.y == 0.0 and actor.collision_mask == mask,
		"Keep terrain contact and restore collision mask " + label)
	right.position = parked
	left.position = base + Vector3.BACK * 3.0
	await physics_frame
	var start := actor.global_position
	actor.velocity = request
	actor._resolve_live_step(start, request, 1.0 / hz, true, true, true, true, base + request)
	check(actor.is_on_floor() and actor.get_real_velocity().x > 1.9 and not actor._blocked_walk,
		"Walk out as soon as the gap opens " + label)
	# The same side contacts in the air must not grant ground support.
	actor.position = base + Vector3.UP * 0.2
	actor.velocity = Vector3.DOWN * 0.1
	actor.move_and_slide()
	check(not actor.is_on_floor(), "Airborne setup " + label)
	actor.position = base
	left.position = base + left_offset
	right.position = base + right_offset
	await physics_frame
	actor.velocity = request
	actor._resolve_live_step(base, request, 1.0 / hz, false, true, true, false, base + request)
	check(actor.is_on_wall() and not actor.is_on_floor() and actor.collision_mask == mask,
		"An airborne actor must wait for a real landing " + label)
	right.position = parked
	left.position = base + Vector3.BACK * 3.0
	await physics_frame

func check_rolling_losses(group: Node, floor_shape: CollisionShape3D) -> void:
	# Each pair opens an independent gap before the previous one closes.
	# Keep the crowd above threshold so the global cooldown never resets.
	var first := group.get_child(-1) as Zombie
	var second := group.get_child(-2) as Zombie
	var lifetime := ceili(0.5 * Zombie.ActionsStuff.STRIDE_SECONDS * Engine.physics_ticks_per_second)
	var initial_cells := 0
	for wave in 8:
		var point := Vector3(-35 + wave * 10, 0, 30)
		first.position = point
		second.position = point
		first.health = 0
		second.health = 0
		check(group.closing_crowd_gap(floor_shape, point), "The current gap opens immediately")
		if wave == 0:
			initial_cells = group._gap_cells.size()
		else:
			check(group.closing_crowd_gap(floor_shape, point + Vector3.LEFT * 10),
				"The preceding gap survives until its own deadline")
		if wave > 1:
			check(not group.closing_crowd_gap(floor_shape, point + Vector3.LEFT * 20),
				"Older gaps expire under continuous losses")
		first.health = 1
		second.health = 1
		for tick in ceili(lifetime * 0.75):
			await physics_frame
	check(group._gap_cells.size() <= initial_cells * 4, "Expired regions must be reclaimed during combat")
	for tick in lifetime:
		await physics_frame

func check_separate_lanes(group: Node, floor_shape: CollisionShape3D) -> void:
	# Straddle the origin to check cell selection across negative coordinates.
	var origin := Vector3.ZERO
	var remote := Vector3(19, 0, -21)
	var first := group.get_child(-1) as Zombie
	var second := group.get_child(-2) as Zombie
	first.position = Vector3.LEFT
	second.position = Vector3.RIGHT
	first.health = 0
	second.health = 0
	check(group.closing_crowd_gap(floor_shape, origin), "Local losses across cells must cooperate")
	await physics_frame
	var other := group.get_child(-3) as Zombie
	var last := group.get_child(-4) as Zombie
	other.position = remote + Vector3.FORWARD
	last.position = remote + Vector3.BACK
	other.health = 0
	last.health = 0
	check(group.closing_crowd_gap(floor_shape, remote), "Another lane can open independently")
	for tick in ceili(0.5 * Zombie.ActionsStuff.STRIDE_SECONDS * Engine.physics_ticks_per_second) - 1:
		await physics_frame
	check(not group.closing_crowd_gap(floor_shape, origin) and group.closing_crowd_gap(floor_shape, remote),
		"A later opening must not prolong the earlier one")
	group.get_child(-5).health = 0
	check(not group.closing_crowd_gap(floor_shape, remote), "Below the crowd threshold all lanes must close")
	check(group._gap_cells.is_empty(), "Disbanding the crowd releases its gap index")

func check_lane(actor: Zombie, peer: Zombie, hz: int, group: Node, floor_shape: CollisionShape3D) -> void:
	var delta := 1.0 / hz
	var radius := actor.contact_capsule_dimensions().x + peer.contact_capsule_dimensions().x
	var base := Vector3(-12.0, 0.01, -15.0)
	actor.position = base
	peer.position = base + Vector3.RIGHT * (radius + 0.003)
	await physics_frame
	# Establish a real sliding contact while both actors are walking forward.
	for body: Zombie in [actor, peer]:
		body.velocity = Vector3.DOWN * 3.0
		body.move_and_slide()
	await physics_frame
	var request := Vector3(1.3, 0.0, 2.0)
	peer.velocity = Vector3(0.0, 0.0, 2.0)
	peer.move_and_slide()
	actor.velocity = request
	actor.move_and_slide()
	check(actor.is_on_floor() and actor.is_on_wall() and peer.is_on_floor(), "Fixture has a side contact")
	var point := actor.global_position
	var first := group.get_child(-1) as Zombie
	var second := group.get_child(-2) as Zombie
	first.position = point + Vector3.FORWARD * 1.5
	second.position = point + Vector3.FORWARD * 1.5 + Vector3.RIGHT
	first.health = 0
	check(not group.closing_crowd_gap(floor_shape, point), "A single loss keeps ordinary movement")
	second.health = 0
	check(group.closing_crowd_gap(floor_shape, point), "Two losses in one step open the lane")
	check(not group.closing_crowd_gap(floor_shape, point + Vector3.RIGHT * 20.0),
		"A distant crowd should keep its normal step")
	actor.velocity = Vector3(3.0, 0, 0.5)
	actor._follow_moving_peer(point, delta)
	check(actor.velocity == Vector3(3.0, 0, 0.5), "Head-on movement retains blocker handling")
	actor.velocity = request
	actor._follow_moving_peer(point, delta)
	var adjusted := actor.velocity
	var normal := (point - Zombie._walk_contact_position(peer)).slide(Vector3.UP).normalized()
	check(adjusted.x < 0.4 and adjusted.slide(normal).is_equal_approx(request.slide(normal)),
		"Only the inward step should shorten")
	actor.velocity = Vector3(1.3, 0.0, -2.0)
	actor._follow_moving_peer(point, delta)
	check(actor.velocity == Vector3(1.3, 0.0, -2.0), "Opposing walkers remain on the regular solver")
	var layer := peer.collision_layer
	peer.collision_layer = 0
	actor.velocity = request
	actor._follow_moving_peer(point, delta)
	check(actor.velocity == request, "A retired peer must not slow the follower")
	peer.collision_layer = layer
	actor.velocity = request
	actor._resolve_live_step(point, request, delta, true, true, true, true, point + request)
	print("LANE ", hz, " baby=", actor.is_baby, " adjusted=", adjusted, " actual=", actor.get_real_velocity())
	check(actor.is_on_floor() and not actor.is_on_wall() and actor.get_real_velocity().z > 1.8,
		"Tangent motion keeps ground support and clears the side contact")
	first.health = 1
	second.health = 1
	for tick in ceili(0.5 * Zombie.ActionsStuff.STRIDE_SECONDS * hz):
		await physics_frame
	check(not group.closing_crowd_gap(floor_shape, point), "Flow expires after one footfall")

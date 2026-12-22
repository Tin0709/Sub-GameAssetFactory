extends SceneTree

const LAB := preload("res://scenes/dev/MechanicLab.tscn")
const ZOMBIE := preload("res://scripts/mechanic_lab_zombie.gd")

var failures: Array[String] = []

func _initialize() -> void:
	run.call_deferred()

func add_wall(lab: Node3D, point: Vector3, size: Vector3, yaw: float,
		frozen := false, collision_layer := ZOMBIE.LEVEL_COLLISION_MASK) -> PhysicsBody3D:
	var wall: PhysicsBody3D
	if frozen:
		var body := RigidBody3D.new()
		body.freeze = true
		wall = body
	else:
		wall = StaticBody3D.new()
	wall.collision_layer = collision_layer
	var collider := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	collider.shape = box
	wall.add_child(collider)
	wall.position = point
	wall.rotation.y = yaw
	lab.add_child(wall)
	return wall

func spawn_detour_group(lab: Node3D, member_count: int, baby_chaser := false) -> Node3D:
	var zombies := lab.get_node("Zombies")
	var effects := lab.get_node("CombatEffects") as Node3D
	for i in member_count:
		if not zombies.spawn(lab.player, Basis.IDENTITY, effects, true, baby_chaser and i == 0):
			failures.append("Could not spawn the detour fixture")
			return null
	for i in member_count:
		var member := zombies.get_child(i) as ZOMBIE
		member.position = Vector3(16.0 + i % 10 * 2.0, 0.02, 12.0 + floorf(i / 10.0) * 2.0)
		member.set_physics_process(i == 0)
	return zombies

func check_brief_occlusion(lab: Node3D, chaser: ZOMBIE, heading: Basis) -> void:
	var start := chaser.global_position
	var known := chaser._last_seen_position
	var waypoint := chaser._chase_detour
	var toward_waypoint := (waypoint - start).normalized()
	# Cover the player beyond the low barrier, leaving the selected side lane open.
	var screen := add_wall(lab, heading * Vector3(0.0, 1.5, -0.95), Vector3(9.0, 3.0, 0.2), heading.get_euler().y)
	for i in 8:
		await physics_frame
		if not chaser._target_visible:
			break
	var stayed_hidden := not chaser._target_visible
	for i in 18:
		lab.player.global_position += heading.x * 0.03
		await physics_frame
		stayed_hidden = stayed_hidden and not chaser._target_visible
	var advance := (chaser.global_position - start).dot(toward_waypoint)
	if not stayed_hidden or not chaser._target_aggressive or chaser._last_seen_position != known:
		failures.append("A brief occlusion must preserve aggression and the last observed position")
	if chaser._chase_detour != waypoint or advance < 0.6:
		failures.append("A brief loss of sight must not discard the open route around the barrier")
	print("LAB_DETOUR_OCCLUSION visible=", not stayed_hidden, " same_waypoint=", chaser._chase_detour == waypoint,
		" advance_m=", advance, " cached=", chaser._last_seen_position)
	screen.free()

func check_sight_after_crowd_dies() -> void:
	var lab := LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	lab.player.set_physics_process(false)
	var group := spawn_detour_group(lab, ZOMBIE.CROWD_RETRY_MIN_ZOMBIES)
	if group == null:
		lab.free()
		return
	var chaser := group.get_child(0) as ZOMBIE
	chaser.set_physics_process(false)
	chaser.position = Vector3(0.0, 0.02, -4.0)
	chaser.animation.play(ZOMBIE.IDLE, 0.0)
	chaser.animation.advance(0.0)
	await physics_frame
	var stride := roundi(Engine.physics_ticks_per_second / ZOMBIE.LAB_CROWD_SIGHT_HZ)
	while Engine.get_physics_frames() % stride == chaser._crowd_slot % stride:
		await physics_frame

	var known: Vector3 = lab.player.global_position
	chaser._target_aggressive = true
	chaser._target_visible = true
	chaser._last_seen_position = known
	lab.player.global_position += Vector3.RIGHT * 0.4
	chaser._physics_process(1.0 / Engine.physics_ticks_per_second)
	if chaser._last_seen_position != known:
		failures.append("A living crowd still uses its staggered sight schedule")

	for i in range(1, group.get_child_count()):
		var member := group.get_child(i) as ZOMBIE
		member.take_hit(member.health, Vector3.RIGHT)
	chaser._physics_process(1.0 / Engine.physics_ticks_per_second)
	if chaser._last_seen_position != lab.player.global_position:
		failures.append("Retained corpses do not delay the last living zombie's sight check")
	print("LAB_CROWD_AFTER_DEATH children=", group.get_child_count(),
		" immediate=", chaser._last_seen_position == lab.player.global_position)
	lab.free()

func check_sight_with_new_wall() -> void:
	var lab := LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	lab.player.set_physics_process(false)
	lab.player.position = Vector3(0.0, 0.02, 0.0)
	var group := spawn_detour_group(lab, ZOMBIE.CROWD_RETRY_MIN_ZOMBIES)
	if group == null:
		lab.free()
		return
	var chaser := group.get_child(0) as ZOMBIE
	chaser.set_physics_process(false)
	chaser.position = Vector3(0.0, 0.02, -4.0)
	var target: Vector3 = lab.player.global_position
	await physics_frame
	var open := group.clear_sight_above_open_floor(0.5) as bool
	var floor := lab.get_node("Ground/Collision") as CollisionShape3D
	if not group.has_only_lab_floor(floor):
		failures.append("The floor-only ragdoll check should accept the empty arena")
	if not group.has_living_crowd or not open or group.clear_sight_above_open_floor(-0.1) \
			or not chaser._clear_sight_to(target):
		failures.append("Only rays above the open arena floor qualify for the shortcut")

	# Compare the live crowd sight path to the current physics geometry. These
	# mutations deliberately leave the scene node and its resource unchanged.
	chaser.position.y = 0.6
	var body := floor.get_parent() as StaticBody3D
	var rid := body.get_rid()
	var floor_shape := PhysicsServer3D.body_get_shape(rid, 0)
	var floor_pose: Transform3D = PhysicsServer3D.body_get_state(rid, PhysicsServer3D.BODY_STATE_TRANSFORM)
	var local_pose := PhysicsServer3D.body_get_shape_transform(rid, 0)
	var half_size: Vector3 = PhysicsServer3D.shape_get_data(floor_shape)
	var blocker := BoxShape3D.new()
	blocker.size = Vector3(3.0, 0.5, 3.0)
	var ray := PhysicsRayQueryParameters3D.create(chaser.combat_center(),
		target + Vector3.UP * (ZOMBIE.HEIGHT * 0.5), ZOMBIE.LEVEL_COLLISION_MASK)
	ray.hit_from_inside = true
	var space: PhysicsDirectSpaceState3D = lab.get_world_3d().direct_space_state
	for edit: String in ["body pose", "shape pose", "shape size", "extra shape"]:
		match edit:
			"body pose":
				PhysicsServer3D.body_set_state(rid, PhysicsServer3D.BODY_STATE_TRANSFORM,
					floor_pose.translated(Vector3.UP * 1.3))
			"shape pose":
				PhysicsServer3D.body_set_shape_transform(rid, 0, local_pose.translated(Vector3.UP * 1.3))
			"shape size":
				PhysicsServer3D.shape_set_data(floor_shape, Vector3(half_size.x, 1.8, half_size.z))
			"extra shape":
				PhysicsServer3D.body_add_shape(rid, blocker.get_rid(), Transform3D(Basis.IDENTITY, Vector3(0, 1.52, -0.6)))
				# A newly attached shape enters the native broad phase on sync.
				await physics_frame
		var hit := space.intersect_ray(ray)
		var saw_target := chaser._clear_sight_to(target)
		if hit.get("rid") != rid or saw_target:
			failures.append("Crowd sight must respect the active floor collider: " + edit)
		print("LAB_OPEN_FLOOR_SIGHT edit=", edit, " native_blocked=", hit.get("rid") == rid,
			" lab_blocked=", not saw_target)
		match edit:
			"body pose":
				PhysicsServer3D.body_set_state(rid, PhysicsServer3D.BODY_STATE_TRANSFORM, floor_pose)
			"shape pose":
				PhysicsServer3D.body_set_shape_transform(rid, 0, local_pose)
			"shape size":
				PhysicsServer3D.shape_set_data(floor_shape, half_size)
			"extra shape":
				PhysicsServer3D.body_remove_shape(rid, 1)
				await physics_frame
		if not space.intersect_ray(ray).is_empty() or not chaser._clear_sight_to(target):
			failures.append("Restoring the floor should immediately reopen sight: " + edit)
	chaser.position.y = 0.02

	var wall := add_wall(lab, Vector3(0.0, 0.9, -2.0), Vector3(2.0, 2.0, 0.3), 0.0, false, 0)
	if group.clear_sight_above_open_floor(0.5):
		failures.append("A new body must disable the shortcut even before it joins the level layer")
	if group.has_only_lab_floor(floor):
		failures.append("A new body must also disable floor-only ragdoll handoff before it joins the level layer")
	wall.collision_layer = ZOMBIE.LEVEL_COLLISION_MASK
	await physics_frame
	await physics_frame
	var blocked := not chaser._clear_sight_to(target)
	wall.position.x = 4.0
	await physics_frame
	await physics_frame
	var reopened := chaser._clear_sight_to(target)
	if not blocked or not reopened:
		failures.append("Sight should follow the active wall after it blocks and then clears the path")
	print("LAB_OPEN_SIGHT clear=", open, " blocked=", blocked, " reopened=", reopened)
	lab.free()
	await physics_frame

func check_sight_with_arena_fixtures() -> void:
	var lab := LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	lab.player.set_physics_process(false)
	var group := lab.get_node("Zombies")
	var fixtures := lab.get_node("ArenaFixtures")
	if not lab._select_arena_layout(2):
		failures.append("Could not set up the corner sight fixture")
		lab.free()
		return
	if not group.has_method("can_skip_lab_sight_ray"):
		failures.append("The corner arena cannot skip clear rays")
		lab.free()
		return
	await physics_frame
	var start := Vector3(0.0, 1.0, -3.0)
	var finish := Vector3(0.0, 1.0, -1.0)
	var floor := lab.get_node("Ground/Collision") as CollisionShape3D
	var across_rear := Vector3(0.0, 1.0, -6.0)
	var across_side := Vector3(-6.0, 1.0, -1.0)
	if not group.can_skip_lab_sight_ray(start, finish) or group.has_only_lab_floor(floor) \
			or group.can_skip_lab_sight_ray(start, across_rear) \
			or group.can_skip_lab_sight_ray(finish, across_side):
		failures.append("Only sight lines missing both walls should skip the corner raycast")

	var rear := fixtures.get_node("RearWall") as StaticBody3D
	var original := rear.global_transform
	var moved := original
	moved.origin.z = -2.0
	# The server can have a newer pose than the scene node during this tick.
	PhysicsServer3D.body_set_state(rear.get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, moved)
	var query := PhysicsRayQueryParameters3D.create(start, finish, ZOMBIE.LEVEL_COLLISION_MASK)
	var blocked: bool = not lab.get_world_3d().direct_space_state.intersect_ray(query).is_empty()
	if not blocked or group.can_skip_lab_sight_ray(start, finish):
		failures.append("The corner shortcut must use the active physics transform")
	PhysicsServer3D.body_set_state(rear.get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, original)

	var box := (rear.get_node("Collision") as CollisionShape3D).shape as BoxShape3D
	var wall_size := box.size
	box.size.z *= 8.0
	if group.can_skip_lab_sight_ray(start, finish):
		failures.append("Resizing a wall must change its sight bounds")
	box.size = wall_size
	var extra := add_wall(lab, Vector3(0.0, 0.9, -2.0), Vector3(2.0, 2.0, 0.3), 0.0, false, 0)
	if group.can_skip_lab_sight_ray(start, finish):
		failures.append("An unregistered body must disable the corner shortcut")
	extra.free()
	if not lab._select_arena_layout(1) or not group.can_skip_lab_sight_ray(finish, across_side) \
			or group.can_skip_lab_sight_ray(start, across_rear):
		failures.append("Changing to one wall must use only the remaining rear wall")
	if not lab._select_arena_layout(0) or not group.has_only_lab_floor(floor) \
			or not group.can_skip_lab_sight_ray(start, finish):
		failures.append("Removing the corner must restore the open floor shortcut")
	# A shape on a non-blocking Area does not change sight. A second shape
	# on Ground must invalidate the shortcut even before the shape is enabled.
	var sensor := Area3D.new()
	lab.add_child(sensor)
	var shape := CollisionShape3D.new()
	shape.disabled = true
	shape.shape = BoxShape3D.new()
	sensor.add_child(shape)
	if not group.has_only_lab_floor(floor):
		failures.append("Sensor shapes do not invalidate a verified floor")
	shape.reparent(floor.get_parent())
	if group.has_only_lab_floor(floor) or group.can_skip_lab_sight_ray(start, finish):
		failures.append("A new shape on the ground body invalidates the open-floor shortcut")
	lab.free()
	await physics_frame

func check_detour(member_count: int, yaw: float, block_right: bool,
		block_with_zombie := false, brief_occlusion := false, frozen_wall := false) -> void:
	var lab := LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	lab.player.set_physics_process(false)
	var zombies := spawn_detour_group(lab, member_count)
	if zombies == null:
		lab.free()
		return
	var heading := Basis(Vector3.UP, yaw)
	add_wall(lab, heading * Vector3(0.0, 0.35, -2.25), Vector3(2.5, 0.7, 0.3), yaw, frozen_wall)
	if block_with_zombie:
		var blocker := zombies.get_child(1) as ZOMBIE
		blocker.position = heading * Vector3(0.95, 0.02, -2.84)
	elif block_right:
		add_wall(lab, heading * Vector3(0.95, 0.4, -3.3), Vector3(0.3, 0.8, 2.2), yaw)
	var chaser := zombies.get_child(0) as ZOMBIE
	chaser.position = heading * Vector3(0.0, 0.02, -4.2)
	chaser.animation.play(ZOMBIE.IDLE)
	chaser.animation.advance(0.0)
	var crossing_x := INF
	var hits: Array[int] = []
	var visible_ticks := 0
	var covered := false
	chaser.melee_hit.connect(func(damage): hits.append(damage))
	for i in 240:
		await physics_frame
		if brief_occlusion and not covered and chaser._target_visible and chaser._chase_detour.is_finite():
			covered = true
			await check_brief_occlusion(lab, chaser, heading)
		var local := heading.inverse() * chaser.global_position
		visible_ticks += int(chaser._target_visible)
		if not is_finite(crossing_x) and local.z > -2.25:
			crossing_x = local.x
	if brief_occlusion and not covered:
		failures.append("The brief-occlusion replay must exercise a chosen route")
	if visible_ticks < 220 or absf(crossing_x) < 1.55 or not is_finite(crossing_x) or hits.is_empty():
		failures.append("Visible chaser should walk around the wall and reach melee with %d members, yaw %s, frozen %s"
			% [member_count, rad_to_deg(yaw), frozen_wall])
	if block_right and crossing_x >= 0.0:
		failures.append("A blocked right side should send the chaser around the left edge")
	if not hits.all(func(damage): return damage == ZOMBIE.MELEE_DAMAGE):
		failures.append("Detouring should preserve the normal melee hit")
	print("LAB_VISIBLE_DETOUR members=", member_count, " yaw=", rad_to_deg(yaw),
		" zombie_blocker=", block_with_zombie, " frozen_wall=", frozen_wall, " cross_x=", crossing_x,
		" hits=", hits.size(), " visible=", visible_ticks)
	lab.free()
	await physics_frame

func check_connected_side(member_count: int, yaw: float, side: float) -> void:
	var lab := LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	lab.player.set_physics_process(false)
	var zombies := spawn_detour_group(lab, member_count)
	if zombies == null:
		lab.free()
		return
	var heading := Basis(Vector3.UP, yaw)
	add_wall(lab, heading * Vector3(-2.75 * side, 0.35, -2.25), Vector3(8.0, 0.7, 0.3), yaw)
	add_wall(lab, heading * Vector3(3.28 * side, 0.4, -3.65), Vector3(0.20, 0.8, 2.3), yaw)
	var chaser := zombies.get_child(0) as ZOMBIE
	chaser.position = heading * Vector3(0.0, 0.02, -4.2)
	chaser.animation.play(ZOMBIE.IDLE)
	chaser.animation.advance(0.0)
	var chosen := INF
	var crossed := INF
	var hits: Array[int] = []
	chaser.melee_hit.connect(func(damage): hits.append(damage))
	for i in 190:
		await physics_frame
		if not is_finite(chosen) and chaser._chase_detour.is_finite():
			chosen = (heading.inverse() * chaser._chase_detour).x
		var local := heading.inverse() * chaser.global_position
		if not is_finite(crossed) and local.z > -2.25:
			crossed = local.x
		if not hits.is_empty():
			break
	if not is_finite(chosen) or chosen * side <= 1.55 or not is_finite(crossed) or crossed * side <= 1.55 \
			or hits != [ZOMBIE.MELEE_DAMAGE]:
		failures.append("The short side route should clear the wall and lead to one normal melee hit")
	print("LAB_CONNECTED_SIDE members=", member_count, " yaw=", rad_to_deg(yaw), " side=", side,
		" chosen_x=", chosen, " cross_x=", crossed, " hits=", hits)
	lab.free()
	await physics_frame

func check_short_static_detour(member_count: int, yaw: float, wall_width: float,
		target_offset: Vector3, latest_hit_tick: int, peers: Array[Vector3] = [], side := -1.0) -> void:
	var lab := LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	lab.player.set_physics_process(false)
	var heading := Basis(Vector3.UP, yaw)
	lab.player.position = heading * target_offset
	var zombies := spawn_detour_group(lab, member_count)
	if zombies == null:
		lab.free()
		return
	add_wall(lab, heading * Vector3(0.0, 0.35, -2.25), Vector3(wall_width, 0.7, 0.3), yaw)
	for index in peers.size():
		var peer := zombies.get_child(index + 1) as ZOMBIE
		peer.position = heading * peers[index]
		peer.animation.play(ZOMBIE.IDLE, 0.0)
		peer.animation.advance(0.0)
	var chaser := zombies.get_child(0) as ZOMBIE
	chaser.position = heading * Vector3(0.0, 0.02, -4.2)
	chaser.animation.play(ZOMBIE.IDLE)
	chaser.animation.advance(0.0)
	var chosen_x := INF
	var crossing_x := INF
	var hit_tick := -1
	var hits: Array[int] = []
	chaser.melee_hit.connect(func(damage): hits.append(damage))
	for tick in 300:
		await physics_frame
		if not is_finite(chosen_x) and chaser._chase_detour.is_finite():
			chosen_x = (heading.inverse() * chaser._chase_detour).x
		var local := heading.inverse() * chaser.global_position
		if not is_finite(crossing_x) and local.z > -2.25:
			crossing_x = local.x
		if not hits.is_empty():
			hit_tick = tick
			break
	if not is_finite(chosen_x) or chosen_x * side <= 0.0 or not is_finite(crossing_x) \
			or crossing_x * side <= wall_width * 0.5 or hits != [ZOMBIE.MELEE_DAMAGE] or hit_tick > latest_hit_tick:
		failures.append("The %s m wall with %d peers should use side %s and hit by tick %d" %
			[wall_width, peers.size(), side, latest_hit_tick])
	print("LAB_SHORT_STATIC_DETOUR members=", member_count, " width=", wall_width,
		" chosen_x=", chosen_x, " cross_x=", crossing_x, " hit_tick=", hit_tick, " hits=", hits)
	lab.free()
	await physics_frame

func check_wall_exit_clearance() -> void:
	var left := Vector3(-2.1, 0.02, -1.95)
	var target := Vector3(-0.55, 0.02, 0.60)
	await check_short_static_detour(3, 0.0, 2.2, target, 210, [left], 1.0)
	await check_short_static_detour(100, -0.48, 2.2, target, 215, [left], 1.0)
	# Keep the short side when an earlier turn still clears the peer, or when both exits are occupied.
	await check_short_static_detour(3, 0.0, 2.0, Vector3(-0.4, 0.02, 0.60), 178, [Vector3(-2.35, 0.02, -1.76)])
	await check_short_static_detour(3, 0.0, 2.2, target, 235, [left, Vector3(2.1, 0.02, -1.95)])

func check_route_to_last_sighting(member_count: int, yaw: float, baby_chaser: bool,
		wall_width := 1.4, target_distance := 0.0) -> void:
	var lab := LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	lab.player.set_physics_process(false)
	var zombies := spawn_detour_group(lab, member_count, baby_chaser)
	if zombies == null:
		lab.free()
		return
	var heading := Basis(Vector3.UP, yaw)
	lab.player.position += heading.z * target_distance
	var chaser := zombies.get_child(0) as ZOMBIE
	chaser.position = heading * Vector3(0.0, 0.02, -3.3)
	chaser.animation.play(ZOMBIE.IDLE)
	chaser.animation.advance(0.0)
	for tick in 64:
		await physics_frame
		if chaser._target_aggressive:
			break
	var last_seen := chaser._last_seen_position
	add_wall(lab, heading * Vector3(0.0, 1.25, -1.8), Vector3(wall_width, 2.5, 0.30), yaw)
	for tick in 6:
		await physics_frame
		if not chaser._target_visible:
			break
	var lost_sight := chaser._target_aggressive and not chaser._target_visible
	lab.player.position += heading.z * 0.4
	var routed_while_hidden := false
	var used_last_sighting := true
	var hidden_hits := 0
	var hits: Array[int] = []
	chaser.melee_hit.connect(func(damage): hits.append(damage))
	for tick in 300:
		await physics_frame
		if not chaser._target_visible:
			routed_while_hidden = routed_while_hidden or chaser._chase_detour.is_finite()
			used_last_sighting = used_last_sighting and chaser._last_seen_position == last_seen
			hidden_hits = hits.size()
		if not hits.is_empty():
			break
	var expected := ZOMBIE.BABY_MELEE_DAMAGE if baby_chaser else ZOMBIE.MELEE_DAMAGE
	if not lost_sight or not routed_while_hidden or not used_last_sighting or hidden_hits > 0 or hits != [expected]:
		failures.append("A recent sighting should permit a detour and a hit only after the zombie sees the player again")
	print("LAB_LAST_SIGHT_ROUTE members=", member_count, " baby=", baby_chaser, " wall_width=", wall_width, " lost=", lost_sight,
		" routed=", routed_while_hidden, " remembered=", used_last_sighting, " hidden_hits=", hidden_hits,
		" hits=", hits)
	lab.free()
	await physics_frame

func check_floor_edge_pursuit(member_count: int, yaw: float, corner: bool) -> void:
	var lab := LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	lab.player.set_physics_process(false)
	var zombies := spawn_detour_group(lab, member_count)
	if zombies == null:
		lab.free()
		return
	var chaser := zombies.get_child(0) as ZOMBIE
	var floor_body := lab.get_node("Ground") as StaticBody3D
	floor_body.rotation.y = yaw
	var heading := Basis(Vector3.UP, yaw)
	chaser.position = heading * Vector3(47.0, 0.02, 47.0 if corner else 0.0)
	chaser.animation.play(ZOMBIE.IDLE)
	chaser.animation.advance(0.0)
	lab.player.position = heading * Vector3(53.2, 0.02, 53.2 if corner else 0.0)
	var hits: Array[int] = []
	chaser.melee_hit.connect(func(damage): hits.append(damage))
	var farthest := -INF
	var lost_floor := false
	for i in 150:
		await physics_frame
		if not is_instance_valid(chaser):
			failures.append("A chaser pursued the target off the Lab platform")
			lab.free()
			return
		var position := heading.inverse() * chaser.global_position
		farthest = maxf(farthest, maxf(position.x, position.z))
		lost_floor = lost_floor or (i > 2 and not chaser.is_on_floor())
	var waiting := chaser._living_state(chaser.animation.current_animation) == ZOMBIE.IDLE
	if lost_floor or farthest < 49.46 or farthest > 49.61 or not waiting \
			or not chaser._target_aggressive or not hits.is_empty():
		failures.append("A partial pursuit should stop at supported ground and preserve real melee range")
	lab.player.position = heading * Vector3(46.5, 0.02, 46.5 if corner else 0.0)
	for i in 190:
		await physics_frame
		if not hits.is_empty():
			break
	if hits != [ZOMBIE.MELEE_DAMAGE]:
		failures.append("The chaser should resume pursuit when the player returns to the platform")
	print("LAB_EDGE_PURSUIT members=", member_count, " farthest=", farthest,
		" lost_floor=", lost_floor, " idle=", waiting, " returned_hits=", hits)
	lab.free()
	await physics_frame

func check_active_crowd_at_floor_edge() -> void:
	var lab := LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	lab.player.set_physics_process(false)
	lab.player_health = 10000
	var zombies := lab.get_node("Zombies")
	lab.get_node("HUD/SpawnCrowd").pressed.emit()
	for i in 120:
		await process_frame
		if zombies.get_child_count() == 100:
			break
	if zombies.get_child_count() != 100:
		failures.append("The edge fixture must have 100 living zombies")
		lab.free()
		return
	for i in 100:
		var member := zombies.get_child(i) as ZOMBIE
		member.position = Vector3(48.0 - floorf(i / 10.0) * 1.15, 0.02, (i % 10 - 4.5) * 1.05)
		member._roam_origin = member.position
		member._reset_roam()
		member.animation.play(ZOMBIE.IDLE)
		member.animation.advance(0.0)
	lab.player.position = Vector3(53.2, 0.02, 0.0)
	var approach_health: int = lab.player_health
	for i in 240:
		await physics_frame
	var supported := zombies.get_child_count() == 100 and zombies.get_children().all(
		func(member: ZOMBIE) -> bool: return member.is_on_floor() and member.position.x < 50.0)
	if not supported or lab.player_health != approach_health:
		failures.append("The active crowd should stay supported at the edge without hitting a distant target")
	var return_health: int = lab.player_health
	lab.player.position = Vector3(45.9, 0.02, 0.0)
	for i in 240:
		await physics_frame
	var damage: int = return_health - lab.player_health
	if zombies.get_child_count() != 100 or damage <= 0 or damage % ZOMBIE.MELEE_DAMAGE != 0:
		failures.append("All 100 zombies should remain and resume normal attacks after the player returns")
	print("LAB_EDGE_CROWD supported=", supported, " alive=", zombies.get_child_count(), " damage=", damage)
	lab.free()
	await physics_frame

func check_direct_approach_after_cover_opens(member_count: int, yaw: float) -> void:
	var lab := LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	lab.player.set_physics_process(false)
	var zombies := spawn_detour_group(lab, member_count)
	if zombies == null:
		lab.free()
		return
	var heading := Basis(Vector3.UP, yaw)
	lab.player.global_position = Vector3(0.0, 0.02, 0.0)
	# The 36 cm gap fits the player's 30 cm radius but not the zombie's 43 cm radius.
	add_wall(lab, heading * Vector3(0.0, 1.5, 0.45), Vector3(5.0, 3.0, 0.18), yaw)
	var cover := add_wall(lab, heading * Vector3(0.0, 0.35, -2.25), Vector3(2.5, 0.7, 0.30), yaw)
	var chaser := zombies.get_child(0) as ZOMBIE
	chaser.position = heading * Vector3(0.0, 0.02, -4.2)
	chaser.animation.play(ZOMBIE.IDLE, 0.0)
	chaser.animation.advance(0.0)
	var damage: Array[int] = []
	chaser.melee_hit.connect(func(amount: int): damage.append(amount))
	for tick in 150:
		await physics_frame
		if chaser._chase_detour.is_finite():
			break
	if not chaser._chase_detour.is_finite():
		failures.append("The fixture must start a detour around the front cover")
		lab.free()
		return
	cover.free()
	await physics_frame
	chaser._prepare_lab_path_sweep()
	var space := chaser.get_world_3d().direct_space_state
	var ray: Vector3 = (lab.player.global_position - chaser.global_position).slide(Vector3.UP)
	var approach := ray.move_toward(Vector3.ZERO, chaser._melee_approach)
	var blocked_center := not chaser._lab_path_end_clear(space, ray)
	var clear_approach := chaser._lab_path_end_clear(space, approach) and chaser._lab_path_fraction(space, approach) >= 1.0
	for tick in 5:
		await physics_frame
	var resumed := not chaser._chase_detour.is_finite() and chaser._target_visible
	if not blocked_center or not clear_approach:
		failures.append("The central point must be obstructed while the melee approach clears the wall")
	if not resumed:
		failures.append("The zombie should drop its detour when the route to melee reach opens")
	for tick in 180:
		await physics_frame
		if not damage.is_empty():
			break
	if damage != [ZOMBIE.MELEE_DAMAGE]:
		failures.append("The restored direct route must still produce the normal melee hit")
	print("LAB_DIRECT_APPROACH members=", member_count, " yaw=", rad_to_deg(yaw),
		" blocked_center=", blocked_center, " clear_approach=", clear_approach, " resumed=", resumed, " hits=", damage)
	lab.free()
	await physics_frame

func check_direct_approach_blocked_by_peer(baby: bool, yaw: float) -> void:
	var lab := LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	lab.player.set_physics_process(false)
	var zombies := spawn_detour_group(lab, 100, baby)
	if zombies == null:
		lab.free()
		return
	var heading := Basis(Vector3.UP, yaw)
	lab.player.position = Vector3(0.0, 0.02, 0.0)
	var cover := add_wall(lab, heading * Vector3(0.0, 0.2, -2.25), Vector3(2.5, 0.4, 0.30), yaw)
	var chaser := zombies.get_child(0) as ZOMBIE
	var peer := zombies.get_child(1) as ZOMBIE
	chaser.position = heading * Vector3(0.0, 0.02, -4.2)
	chaser.animation.play(ZOMBIE.IDLE, 0.0)
	chaser.animation.advance(0.0)
	var damage: Array[int] = []
	chaser.melee_hit.connect(func(amount: int): damage.append(amount))
	for tick in 150:
		await physics_frame
		if chaser._chase_detour.is_finite():
			break
	var waypoint := chaser._chase_detour
	if not waypoint.is_finite():
		failures.append("The chaser must start a detour around the terrain")
		lab.free()
		return
	peer.global_position = heading * Vector3(0.0, 0.02, -1.85)
	await physics_frame
	cover.free()
	var space := chaser.get_world_3d().direct_space_state
	var travel: Vector3 = (lab.player.global_position - chaser.global_position).slide(Vector3.UP)
	var approach := travel.move_toward(Vector3.ZERO, chaser._melee_approach)
	chaser._prepare_lab_path_sweep()
	var terrain_clear := chaser._lab_path_end_clear(space, approach) and chaser._lab_path_fraction(space, approach) >= 1.0
	chaser._prepare_lab_path_sweep(true)
	var peer_blocks := not chaser._lab_path_end_clear(space, approach) or chaser._lab_path_fraction(space, approach) < 1.0
	var origin := chaser.global_position
	var kept_waypoint := true
	var blocked_ticks := 0
	for tick in 8:
		await physics_frame
		travel = (lab.player.global_position - chaser.global_position).slide(Vector3.UP)
		approach = travel.move_toward(Vector3.ZERO, chaser._melee_approach)
		chaser._prepare_lab_path_sweep(true)
		if not chaser._lab_path_end_clear(space, approach) or chaser._lab_path_fraction(space, approach) < 1.0:
			blocked_ticks += 1
			kept_waypoint = kept_waypoint and chaser._chase_detour == waypoint
	var progress := (chaser.global_position - origin).dot((waypoint - origin).normalized())
	if not terrain_clear or not peer_blocks or blocked_ticks < 4 or not kept_waypoint \
			or progress <= 0.2 or not damage.is_empty():
		failures.append("An opened route blocked by a live peer should keep the usable wall detour")
	peer.global_position += heading.x * 6.0
	PhysicsServer3D.body_set_state(peer.get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, peer.global_transform)
	var resumed := false
	for tick in 8:
		await physics_frame
		resumed = resumed or not chaser._chase_detour.is_finite()
	for tick in 150:
		await physics_frame
		if not damage.is_empty():
			break
	var expected := ZOMBIE.BABY_MELEE_DAMAGE if baby else ZOMBIE.MELEE_DAMAGE
	if not resumed or damage != [expected]:
		failures.append("The opened approach should resume after the peer moves and produce one normal hit")
	print("LAB_PEER_REJOIN baby=", baby, " terrain_clear=", terrain_clear, " peer_blocks=", peer_blocks,
		" blocked_ticks=", blocked_ticks, " retained=", kept_waypoint, " progress=", progress,
		" resumed=", resumed, " hits=", damage)
	lab.free()
	await physics_frame

func check_shortcut_after_wall_shift(baby: bool, members: int, yaw: float, opens_path: bool) -> void:
	var lab := LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	lab.player.set_physics_process(false)
	var group := spawn_detour_group(lab, members, baby)
	if group == null:
		lab.free()
		return
	var heading := Basis(Vector3.UP, yaw)
	var chaser := group.get_child(0) as ZOMBIE
	lab.player.position = heading * Vector3(0.38, 0.02, 0.0)
	chaser.position = heading * Vector3(0.0, 0.02, -4.25)
	chaser.animation.play(ZOMBIE.IDLE, 0.0)
	chaser.animation.advance(0.0)
	var cover := add_wall(lab, heading * Vector3(0.0, 0.2, -2.25), Vector3(2.5, 0.4, 0.30), yaw)
	var hits: Array[int] = []
	chaser.melee_hit.connect(func(amount: int): hits.append(amount))
	for tick in 150:
		await physics_frame
		if chaser._chase_detour.is_finite():
			break
	var stride := maxi(1, roundi(Engine.physics_ticks_per_second / ZOMBIE.LAB_CROWD_SIGHT_HZ))
	while members >= ZOMBIE.CROWD_RETRY_MIN_ZOMBIES \
			and Engine.get_physics_frames() % stride != chaser._crowd_slot % stride:
		await physics_frame
	var waypoint := chaser._chase_detour
	if not waypoint.is_finite() or not chaser._target_visible:
		failures.append("The shifted wall fixture requires an active visible detour")
		lab.free()
		return

	# Shift the low wall just far enough to overlap the live capsule before
	# the next movement check. Its far face is still short of melee approach.
	var contact_side := -1.0 if opens_path else 1.0
	var along_wall := (heading.inverse() * cover.global_position).x
	var chaser_local := heading.inverse() * chaser.global_position
	var radius := chaser.contact_capsule_dimensions().x
	cover.global_position = heading * Vector3(along_wall, 0.2,
		chaser_local.z + contact_side * (radius + 0.15 - 0.02))
	PhysicsServer3D.body_set_state(cover.get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, cover.global_transform)

	chaser._prepare_lab_path_sweep(true)
	var space: PhysicsDirectSpaceState3D = lab.get_world_3d().direct_space_state
	var offset := (Vector3(lab.player.global_position) - chaser.global_position).slide(Vector3.UP)
	var approach := offset.move_toward(Vector3.ZERO, chaser._melee_approach)
	var contact := space.get_rest_info(chaser._lab_path_sweep)
	var overlaps_wall: bool = contact.get("rid") == cover.get_rid()
	var toward_wall := overlaps_wall and Vector3(contact.normal).dot(approach) < 0.0
	var cast_clear := chaser._lab_path_end_clear(space, approach) and chaser._lab_path_fraction(space, approach) >= 1.0
	var pairs := space.collide_shape(chaser._lab_path_sweep, 8)
	await physics_frame
	var kept_detour := chaser._chase_detour.is_finite()
	if not overlaps_wall or toward_wall == opens_path or not cast_clear:
		failures.append("The shortcut fixture must reproduce a clear cast starting in wall contact")
	if kept_detour == opens_path:
		failures.append("A shortcut starting in wall contact must keep a detour only when heading into the wall")
	var hits_in_overlap := hits.size()
	cover.free()
	var reopened := -1
	var first_hit := -1
	for tick in 150:
		await physics_frame
		if reopened < 0 and not chaser._chase_detour.is_finite():
			reopened = tick + 1
		if not hits.is_empty():
			first_hit = tick + 1
			break
	var expected := ZOMBIE.BABY_MELEE_DAMAGE if baby else ZOMBIE.MELEE_DAMAGE
	if reopened < 0 or reopened > stride + 1 or hits != [expected] or hits_in_overlap != 0:
		failures.append("Removing the shifted wall must restore direct pursuit and the normal melee hit")
	print("LAB_SHIFTED_WALL_SHORTCUT baby=", baby, " members=", members, " opens=", opens_path,
		" overlaps=", overlaps_wall, " toward=", toward_wall, " cast_clear=", cast_clear,
		" kept=", kept_detour, " reopened=", reopened, " first_hit=", first_hit, " hits=", hits,
		" normal=", contact.get("normal"), " pairs=", pairs)
	lab.free()
	await physics_frame

func check_shifted_wall_shortcuts() -> void:
	await check_shortcut_after_wall_shift(false, 1, 0.0, false)
	await check_shortcut_after_wall_shift(true, 100, deg_to_rad(27.0), false)
	await check_shortcut_after_wall_shift(false, 100, deg_to_rad(-27.0), true)


func check_v_corner_escape(member_count: int) -> void:
	var lab := LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	lab.player.set_physics_process(false)
	var zombies := spawn_detour_group(lab, member_count)
	if zombies == null:
		lab.free()
		return
	var yaw := 0.15118330717087
	var heading := Basis(Vector3.UP, yaw)
	var chaser := zombies.get_child(0) as ZOMBIE
	lab.player.position = heading * Vector3(-0.892124, 0.02, 0.645718)
	chaser.position = heading * Vector3(-0.622533, 0.02, -4.5)
	chaser.animation.play(ZOMBIE.IDLE, 0.0)
	chaser.animation.advance(0.0)
	var corner := Vector3(-0.093521, 0.0, -2.12)
	for end: Vector3 in [Vector3(-2.585104, 0.0, -3.993645), Vector3(2.028336, 0.0, -3.993645)]:
		var side := end - corner
		var center := heading * ((corner + end) * 0.5)
		center.y = 0.215
		add_wall(lab, center, Vector3(side.length(), 0.43, 0.22), yaw + atan2(-side.z, side.x))
	var damage: Array[int] = []
	chaser.melee_hit.connect(func(amount: int): damage.append(amount))
	var took_detour := false
	var hit_tick := -1
	for tick in 570:
		await physics_frame
		took_detour = took_detour or chaser._chase_detour.is_finite()
		if not damage.is_empty():
			hit_tick = tick
			break
	if not took_detour or damage != [ZOMBIE.MELEE_DAMAGE]:
		failures.append("A zombie that returns to the same V corner should take a longer detour and reach melee")
	print("LAB_V_CORNER_ESCAPE members=", member_count, " hit_tick=", hit_tick, " damage=", damage)
	lab.free()
	await physics_frame



func add_open_back_recess(lab: Node3D, heading: Basis, yaw: float) -> PhysicsBody3D:
	var front := add_wall(lab, heading * Vector3(0.0, 0.2, -2.10), Vector3(1.9, 0.4, 0.22), yaw)
	for side: float in [-1.0, 1.0]:
		add_wall(lab, heading * Vector3(side * 0.86, 0.2, -3.36), Vector3(0.22, 0.4, 2.61), yaw)
	return front

func check_open_back_recess(member_count: int, yaw: float, baby_chaser := false) -> void:
	var lab := LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	lab.player.set_physics_process(false)
	var zombies := spawn_detour_group(lab, member_count, baby_chaser)
	if zombies == null:
		lab.free()
		return
	var heading := Basis(Vector3.UP, yaw)
	var chaser := zombies.get_child(0) as ZOMBIE
	lab.player.position = Vector3(0.0, 0.02, 0.0)
	chaser.position = heading * Vector3(0.0, 0.02, -3.9)
	chaser.animation.play(ZOMBIE.IDLE, 0.0)
	chaser.animation.advance(0.0)
	add_open_back_recess(lab, heading, yaw)
	var damage: Array[int] = []
	chaser.melee_hit.connect(func(amount: int): damage.append(amount))
	var backed_out := false
	var crossing := INF
	var hit_tick := -1
	var chosen_routes := 0
	var was_detouring := false
	for tick in 540:
		await physics_frame
		var point := heading.inverse() * chaser.global_position
		backed_out = backed_out or point.z < -4.9
		if not is_finite(crossing) and point.z > -2.10:
			crossing = point.x
		var detouring := chaser._chase_detour.is_finite()
		chosen_routes += int(detouring and not was_detouring)
		was_detouring = detouring
		if not damage.is_empty():
			hit_tick = tick
			break
	var expected_damage := ZOMBIE.BABY_MELEE_DAMAGE if baby_chaser else ZOMBIE.MELEE_DAMAGE
	if not backed_out or not is_finite(crossing) or absf(crossing) < 1.12 or damage != [expected_damage]:
		failures.append("A zombie with a visible target should escape a dead end through its open side and reach melee")
	print("LAB_OPEN_BACK members=", member_count, " yaw=", rad_to_deg(yaw), " baby=", baby_chaser,
		" backed_out=", backed_out, " crossing=", crossing, " hit=", hit_tick,
		" routes=", chosen_routes, " final=", heading.inverse() * chaser.global_position)
	lab.free()
	await physics_frame


func check_recess_after_occlusion(member_count: int, yaw: float, baby: bool, closed := false) -> void:
	var lab := LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	lab.player.set_physics_process(false)
	var zombies := spawn_detour_group(lab, member_count, baby)
	if zombies == null:
		lab.free()
		return
	var heading := Basis(Vector3.UP, yaw)
	lab.player.position = heading * Vector3(0.0 if baby else 0.90, 0.02, 0.0)
	var chaser := zombies.get_child(0) as ZOMBIE
	chaser.position = heading * Vector3(0.0, 0.02, -3.9)
	chaser.animation.play(ZOMBIE.IDLE, 0.0)
	chaser.animation.advance(0.0)
	var front := add_open_back_recess(lab, heading, yaw)
	if closed:
		add_wall(lab, heading * Vector3(0.0, 1.5, -4.70), Vector3(1.9, 3.0, 0.24), yaw)
	var damage: Array[int] = []
	chaser.melee_hit.connect(func(amount: int): damage.append(amount))
	var approached := false
	for tick in 100:
		await physics_frame
		if chaser._target_visible and chaser._target_aggressive and chaser.is_on_wall():
			approached = true
			break
	var known := chaser._last_seen_position
	front.free()
	add_wall(lab, heading * Vector3(0.0, 1.5, -2.10), Vector3(1.9, 3.0, 0.22), yaw)
	lab.player.position += heading.z * 0.45
	var queued_retreat := false
	var backed_out := false
	var reacquired := false
	var remembered := true
	var hidden_hits := 0
	var hit_tick := -1
	for tick in 236:
		await physics_frame
		if chaser._target_aggressive and not chaser._target_visible:
			remembered = remembered and chaser._last_seen_position == known
			queued_retreat = queued_retreat or chaser._chase_detour_next.is_finite()
			backed_out = backed_out or chaser.global_position.dot(heading.z) < -4.9
			hidden_hits = damage.size()
		elif queued_retreat and chaser._target_visible:
			reacquired = true
		if not damage.is_empty():
			hit_tick = tick
			break
		if not chaser._target_aggressive:
			break
	var expected := ZOMBIE.BABY_MELEE_DAMAGE if baby else ZOMBIE.MELEE_DAMAGE
	if not approached or not remembered or hidden_hits > 0:
		failures.append("The occluded recess tracks only the confirmed sighting and cannot hit the hidden target")
	if closed:
		if queued_retreat or not damage.is_empty() or chaser._target_aggressive:
			failures.append("A sealed recess should wait for the sighting to expire")
	elif not queued_retreat or not backed_out or not reacquired or damage != [expected]:
		failures.append("An open recess should allow a retreat while hidden and melee only after reacquiring sight")
	print("LAB_REMEMBERED_RECESS members=", member_count, " yaw=", rad_to_deg(yaw), " baby=", baby,
		" closed=", closed, " route=", queued_retreat, " backed_out=", backed_out, " remembered=", remembered,
		" reacquired=", reacquired, " hit_tick=", hit_tick, " hits=", damage, " hidden_hits=", hidden_hits)
	lab.free()
	await physics_frame

func check_last_sighting_at_two_faces(member_count: int) -> void:
	var lab := LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	lab.player.set_physics_process(false)
	lab.get_node("Zombies")._spawn_serial = 6039
	var zombies := spawn_detour_group(lab, member_count, true)
	if zombies == null:
		lab.free()
		return
	var chaser := zombies.get_child(0) as ZOMBIE
	var rng := RandomNumberGenerator.new()
	rng.seed = 683874
	var yaw := rng.randf_range(-PI * 0.6, PI * 0.6)
	var heading := Basis(Vector3.UP, yaw)
	var tip := rng.randf_range(-0.7, 0.7)
	var apex := Vector3(tip, 0.0, -1.7)
	var left := Vector3(tip - rng.randf_range(0.72, 2.87), 0.0, rng.randf_range(-4.7, -3.25))
	var right := Vector3(tip + rng.randf_range(0.72, 2.87), 0.0, rng.randf_range(-4.7, -3.25))
	var rear := Vector3(tip + rng.randf_range(-2.15, 2.15), 0.0, rng.randf_range(-5.3, -3.5))
	var rear_end := rear + Vector3(rng.randf_range(0.5, 1.5), 0.0, rng.randf_range(-0.9, 0.9))
	for edge: Array in [[left, apex, 0.42], [apex, right, 0.42], [rear, rear_end, 0.40]]:
		var offset: Vector3 = edge[1] - edge[0]
		var center: Vector3 = heading * ((edge[0] + edge[1]) * 0.5)
		center.y = edge[2] * 0.5
		add_wall(lab, center, Vector3(offset.length(), edge[2], 0.19), yaw + atan2(-offset.z, offset.x))
	chaser.position = heading * Vector3(rng.randf_range(-0.7, 0.7), 0.02, -4.98)
	lab.player.position = heading * Vector3(rng.randf_range(-0.65, 0.65), 0.02, 0.0)
	chaser.rotation.y = yaw
	chaser.animation.play(ZOMBIE.IDLE)
	chaser.animation.advance(0.0)
	var damage: Array[int] = []
	chaser.melee_hit.connect(func(amount: int): damage.append(amount))
	var known := Vector3.INF
	var hidden_tick := -1
	var reacquired_tick := -1
	var routed_hidden := false
	var remembered := true
	var saw_two_faces := false
	for tick in 230:
		await physics_frame
		if not known.is_finite() and chaser.is_on_wall() and chaser._target_aggressive and chaser._target_visible:
			known = chaser._last_seen_position
			add_wall(lab, heading * Vector3(0.0, 1.3, -0.8), Vector3(1.3, 2.6, 0.19), yaw)
			lab.player.position += heading.z * 0.18
		if known.is_finite() and not chaser._target_visible and reacquired_tick < 0:
			if hidden_tick < 0:
				hidden_tick = tick
			if not chaser._target_aggressive:
				break
			remembered = remembered and chaser._last_seen_position == known and damage.is_empty()
			saw_two_faces = saw_two_faces or chaser.get_slide_collision_count() >= 2
			routed_hidden = routed_hidden or chaser._chase_detour_next.is_finite()
		elif hidden_tick >= 0 and reacquired_tick < 0 and chaser._target_visible:
			reacquired_tick = tick
		if not damage.is_empty():
			break
	if hidden_tick < 0 or not saw_two_faces or not remembered or not routed_hidden \
			or reacquired_tick <= hidden_tick or damage != [ZOMBIE.BABY_MELEE_DAMAGE]:
		failures.append("A Baby Zombie blocked on two faces should reach its remembered route and only hit after reacquiring sight")
	print("LAB_TWO_FACE_SIGHTING members=", member_count, " hidden_tick=", hidden_tick,
		" two_faces=", saw_two_faces, " routed_hidden=", routed_hidden, " remembered=", remembered,
		" reacquired_tick=", reacquired_tick, " hits=", damage)
	lab.free()
	await physics_frame


func check_sighting_beyond_wall_edge(baby: bool, speed: float, start_x: float) -> void:
	var lab := LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	lab.player.set_physics_process(false)
	lab.player_health = 10000
	var layout := lab.get_node("HUD/ArenaLayout") as OptionButton
	layout.select(2)
	layout.item_selected.emit(2)
	var gait := lab.get_node("HUD/ZombieGait") as OptionButton
	gait.select(1)
	gait.item_selected.emit(1)
	lab.player.global_position = Vector3(5.32, 0.03, -3.30)
	var group := spawn_detour_group(lab, 1, baby)
	if group == null:
		lab.free()
		return
	var chaser := group.get_child(0) as ZOMBIE
	chaser.position = Vector3(start_x, 0.02, -3.01)
	chaser.animation.play(ZOMBIE.IDLE, 0.0)
	chaser.animation.advance(0.0)
	for tick in 65:
		await physics_frame
		if chaser._target_aggressive:
			break
	var route := PackedVector3Array([Vector3(5.32, 0.03, -6.08), Vector3(0.20, 0.03, -6.08)])
	var route_index := 0
	var lost := -1
	var regained := -1
	var forgot := false
	var remembered := Vector3.INF
	var used_only_observed_position := true
	var hit_in_cover := false
	var hits: Array[int] = []
	chaser.melee_hit.connect(func(damage: int): hits.append(damage))
	for tick in 300:
		if route_index < route.size():
			lab.player.global_position = lab.player.global_position.move_toward(route[route_index], speed / 60.0)
			if lab.player.global_position == route[route_index]:
				route_index += 1
		await physics_frame
		if not chaser._target_visible:
			if lost < 0:
				lost = tick
				remembered = chaser._last_seen_position
			if regained < 0:
				forgot = forgot or not chaser._target_aggressive
				used_only_observed_position = used_only_observed_position and chaser._last_seen_position == remembered
		elif lost >= 0 and regained < 0:
			regained = tick
		if not hits.is_empty():
			hit_in_cover = not chaser._clear_sight_to(lab.player.global_position)
			break
	var expected := ZOMBIE.BABY_MELEE_DAMAGE if baby else ZOMBIE.MELEE_DAMAGE
	if lost < 0 or regained < 0 or forgot or not used_only_observed_position or hit_in_cover or hits != [expected]:
		failures.append("A zombie follows the last known direction around the wall within the sight-loss window")
	print("LAB_LAST_SIGHT_EDGE baby=", baby, " lost=", lost, " regained=", regained,
		" forgot=", forgot, " remembered=", used_only_observed_position, " hidden_hit=", hit_in_cover, " hits=", hits)
	lab.free()
	await physics_frame

func check_visible_wall_retarget(baby: bool, member_count: int, yaw: float, side: float,
		expect_switch := true) -> void:
	var lab := LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	var player: CharacterBody3D = lab.player
	player.set_physics_process(false)
	lab.get_node("Zombies").set_actions_stuff_animation(true)
	var heading := Basis(Vector3.UP, yaw)
	var height := 0.4 if baby else 0.7
	add_wall(lab, Vector3.UP * height * 0.5, Vector3(2.8, height, 0.3), yaw)
	var group := spawn_detour_group(lab, member_count, baby)
	if group == null:
		lab.free()
		return
	var chaser := group.get_child(0) as ZOMBIE
	chaser.position = heading * Vector3(0.0, 0.02, -2.2)
	var target := Vector3(0.35 if baby and expect_switch else 0.8, 0.02,
		1.15 if baby and expect_switch else 1.65)
	target.x *= side
	player.position = heading * target
	var first_route_tick := -1
	var switch_tick := -1
	var hit_tick := -1
	var lost_sight := false
	var health: int = lab.player_health
	for tick in 300:
		await physics_frame
		var waypoint := heading.inverse() * chaser._chase_detour
		if first_route_tick < 0 and waypoint.is_finite() and waypoint.x * side > 0.3:
			first_route_tick = tick
		if first_route_tick < 0:
			continue
		lost_sight = lost_sight or not chaser._target_visible
		if switch_tick < 0 and waypoint.is_finite() and waypoint.x * side < -0.3:
			switch_tick = tick - first_route_tick
		target.x = move_toward(target.x, -1.8 * side, 7.8 / Engine.physics_ticks_per_second)
		player.position = heading * target
		if lab.player_health < health:
			hit_tick = tick - first_route_tick
			break
	print("LAB_VISIBLE_WALL_RETARGET baby=", baby, " members=", member_count, " side=", side,
		" switch=", switch_tick, " attack=", hit_tick, " lost_sight=", lost_sight)
	if first_route_tick < 0 or hit_tick < 0 or lost_sight:
		failures.append("The low-wall crossing fixture must keep sight and reach melee")
	elif expect_switch and (switch_tick < 0 or switch_tick > 19 or hit_tick > (82 if baby else 136)):
		failures.append("A visible target crossing a low wall should trigger a connected opposite flank")
	elif not expect_switch and switch_tick >= 0:
		failures.append("Keep the existing low-wall flank when the crossing offers no timely departure")
	lab.free()
	await physics_frame

func check_visible_wall_retargets() -> void:
	await check_visible_wall_retarget(false, 1, 0.0, 1.0)
	await check_visible_wall_retarget(false, 100, deg_to_rad(-26.0), -1.0)
	await check_visible_wall_retarget(true, 1, 0.0, 1.0)
	await check_visible_wall_retarget(true, 100, deg_to_rad(26.0), -1.0)
	await check_visible_wall_retarget(true, 1, 0.0, 1.0, false)

func check_reopened_wall_flank(baby: bool, keep_blocked := false) -> void:
	var lab := LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	var player: CharacterBody3D = lab.player
	player.set_physics_process(false)
	var height := 0.4 if baby else 0.7
	add_wall(lab, Vector3.UP * height * 0.5, Vector3(2.8, height, 0.3), 0.0)
	var group := spawn_detour_group(lab, 100, baby)
	if group == null:
		lab.free()
		return
	group.set_actions_stuff_animation(true)
	var chaser := group.get_child(0) as ZOMBIE
	chaser.position = Vector3(0.0, 0.02, -2.2)
	player.position = Vector3(0.35 if baby else 0.8, 0.02, 1.15 if baby else 1.65)
	var blockers: Array[Node3D] = []
	for i in 3:
		var blocker := group.get_child(i + 1) as Node3D
		blocker.position = Vector3(-0.75 - i * 0.65, 0.02, -0.52)
		blockers.append(blocker)
	var hits: Array[int] = []
	chaser.melee_hit.connect(func(damage): hits.append(damage))
	var picked_first := -1
	var opened := -1
	var switched := -1
	var hit_tick := -1
	var lost_sight := false
	for tick in 260:
		await physics_frame
		var waypoint := chaser._chase_detour
		if picked_first < 0:
			if not waypoint.is_finite() or waypoint.x <= 0.3:
				continue
			picked_first = tick
			player.position.x = -1.8
		if tick - picked_first == 12 and not keep_blocked:
			for blocker in blockers:
				blocker.global_position.z -= 3.0
			opened = tick
		if switched < 0 and waypoint.is_finite() and waypoint.x < -0.3:
			switched = tick
		lost_sight = lost_sight or not chaser._target_visible
		if not hits.is_empty():
			hit_tick = tick
			break
	var expected_damage := ZOMBIE.BABY_MELEE_DAMAGE if baby else ZOMBIE.MELEE_DAMAGE
	if picked_first < 0 or hit_tick < 0 or hits != [expected_damage] or lost_sight:
		failures.append("The reopened flank fixture should keep sight and reach melee with normal damage")
	if keep_blocked and switched >= 0:
		failures.append("The zombie should retain its first route while the other flank stays closed")
	elif not keep_blocked and (opened < 0 or switched <= opened or switched - opened > 8):
		failures.append("The zombie should take the reopened flank without another change in target position")
	print("LAB_REOPENED_FLANK baby=", baby, " keep_blocked=", keep_blocked,
		" first=", picked_first, " open=", opened, " switch=", switched, " hit=", hit_tick, " damage=", hits)
	lab.free()
	await physics_frame

func check_windup_turn(baby: bool, crowd: int, move_after_focus: bool) -> void:
	var lab := LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	lab.player.set_physics_process(false)
	var group := spawn_detour_group(lab, crowd, baby)
	if group == null:
		lab.free()
		return
	group.set_actions_stuff_animation(true)
	var zombie := group.get_child(0) as ZOMBIE
	var start: Vector3 = lab.player.global_position
	zombie.global_position = start - Vector3(0.0, 0.0, 0.92 if baby else 1.23)
	zombie.rotation.y = 0.0
	zombie.animation.play(zombie._living_clip(ZOMBIE.IDLE), 0.0)
	zombie.animation.advance(0.0)
	var hits := [0]
	zombie.melee_hit.connect(func(_amount: int): hits[0] += 1)
	for i in 90:
		await physics_frame
		if zombie.telegraph_serial == 1:
			break
	if zombie.telegraph_serial != 1:
		failures.append("The replay must reach the first real zombie windup")
		lab.free()
		return
	var focus_end := zombie._attack_focus_end
	if move_after_focus:
		for i in 40:
			if zombie.animation.current_animation_position >= focus_end:
				break
			await physics_frame
	lab.player.global_position = start + Vector3.RIGHT * 0.9
	var turned := false
	if not move_after_focus:
		for i in 40:
			await physics_frame
			if zombie.animation.current_animation_position >= focus_end * 0.57:
				break
		turned = absf(zombie.rotation.y) > deg_to_rad(16.0)
		lab.player.global_position = start
	for i in 54:
		await physics_frame
		if zombie.animation.current_animation_position > zombie._attack_contact or zombie.telegraph_serial > 1:
			break
	var angle := rad_to_deg(absf(zombie.rotation.y))
	if move_after_focus:
		if hits[0] != 0 or angle > 4.0:
			failures.append("A sidestep after the focus marker still dodges the committed attack")
	elif not turned or angle >= 15.0 or hits[0] != 1:
		failures.append("Returning during windup must bring the zombie back into the melee cone")
	print("LAB_WINDUP_TURN ", JSON.stringify({"baby": baby, "crowd": crowd,
		"move_after_focus": move_after_focus, "turned_away": turned, "angle": angle, "hits": hits[0]}))
	lab.free()


func check_windup_tracking() -> void:
	await check_windup_turn(false, 1, false)
	await check_windup_turn(false, 32, false)
	await check_windup_turn(true, 32, false)
	await check_windup_turn(false, 32, true)


func check_elevated_melee(style: bool, block_contact: bool) -> void:
	var lab := LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	lab._set_combat_audio(false)
	await physics_frame
	await physics_frame
	var group := lab.get_node("Zombies") as Node3D
	group.set_actions_stuff_animation(style)
	if not lab._select_arena_layout(3) or not group.spawn(lab.player, Basis.IDENTITY,
			lab.get_node("CombatEffects"), true):
		failures.append("The elevated melee replay requires the public stone step and an adult zombie")
		lab.free()
		return
	lab.player.set_physics_process(false)
	lab.player.position = Vector3(-1.8, 1.001, -3.14)
	var zombie := group.get_child(0) as ZOMBIE
	zombie.position = Vector3(-1.8, 0.02, 2.3)
	var hits: Array[int] = []
	zombie.melee_hit.connect(func(amount: int): hits.append(amount))
	var wound_up := false
	for i in 180:
		await physics_frame
		if not wound_up and zombie.telegraph_serial > 0:
			wound_up = true
			if block_contact:
				add_wall(lab, Vector3(-1.8, 1.75, -2.4), Vector3(1.5, 1.5, 0.15), 0.0)
		if wound_up and (not hits.is_empty() or (block_contact and not zombie.can_play_telegraph(1))):
			break
	var expected := [] if block_contact else [ZOMBIE.MELEE_DAMAGE]
	if not wound_up or hits != expected or absf(zombie.position.x + 1.8) > 0.04 \
			or zombie.position.y > 0.005:
		failures.append("An adult should attack a visible player on the step from the lower ground, with sight at contact")
	print("LAB_ELEVATED_MELEE actions=", style, " occluded=", block_contact, " windup=", wound_up,
		" hits=", hits, " position=", zombie.position)
	lab.free()

func check_elevated_baby_sight() -> void:
	var lab := LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	lab._set_combat_audio(false)
	await physics_frame
	await physics_frame
	var player = lab.player
	var group := lab.get_node("Zombies") as Node3D
	group.set_actions_stuff_animation(true)
	if not lab._select_arena_layout(3) or not group.spawn(player, Basis.IDENTITY,
			lab.get_node("CombatEffects"), true, true):
		failures.append("The elevated sight fixture needs the stone step and a Baby Zombie")
		lab.free()
		return
	player._reset_map_actor_at(Vector3(-1.8, 1.002, -3.10))
	player.scripted_input = true
	var baby := group.get_child(0) as ZOMBIE
	baby.position = Vector3(-1.6, 0.02, -0.4)
	var hits: Array[int] = []
	baby.melee_hit.connect(func(amount: int): hits.append(amount))
	for i in 210:
		await physics_frame
	if not baby._target_visible or not baby._target_aggressive:
		failures.append("A Baby Zombie should keep sight of the player above the edge of the step")
	if baby._clear_sight_to(player.global_position) or baby.telegraph_serial != 0 or not hits.is_empty():
		failures.append("Seeing above the step must not authorize a melee windup through it")
	var screen := add_wall(lab, Vector3(-1.8, 1.9, -2.15), Vector3(3.0, 1.9, 0.12), 0.0)
	for i in 8:
		await physics_frame
	if baby._target_visible or baby.telegraph_serial != 0:
		failures.append("A wall covering the upper body should still hide the player")
	screen.free()
	for i in 8:
		await physics_frame
	if not baby._target_visible or baby.telegraph_serial != 0:
		failures.append("Removing upper cover restores sight without a through-step melee attack")
	player.requested_run = true
	player.requested_direction = Vector2.RIGHT
	for i in 26:
		await physics_frame
	player.requested_direction = Vector2.DOWN
	for i in 30:
		await physics_frame
	player.requested_direction = Vector2.ZERO
	for i in 125:
		await physics_frame
		if not hits.is_empty():
			break
	if not player.is_on_floor() or player.position.y > 0.01 or hits != [ZOMBIE.BABY_MELEE_DAMAGE]:
		failures.append("The Baby Zombie should resume legal melee after the player returns to the lower floor")
	print("LAB_ELEVATED_BABY_SIGHT visible=", baby._target_visible, " hits=", hits,
		" player_y=", player.position.y)
	lab.free()

func check_offset_doors(baby: bool, members: int, gap: float, shift: float, yaw: float) -> void:
	var lab := LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	lab._set_combat_audio(false)
	lab.player.set_physics_process(false)
	var group := spawn_detour_group(lab, members, baby)
	if group == null:
		lab.free()
		return
	var chaser := group.get_child(0) as ZOMBIE
	var heading := Basis(Vector3.UP, yaw)
	chaser.global_position = heading * Vector3(2.1, 0.02, -2.5)
	chaser.reset_physics_interpolation()
	lab.player.global_position = heading * Vector3(shift + 0.9, 0.02, 4.35)
	chaser.animation.play(chaser._living_clip(ZOMBIE.IDLE), 0.0)
	chaser.animation.advance(0.0)
	var width := 20.0 if gap < 0.86 else 6.4
	var height := 0.42 if baby else 0.70
	for row: int in 2:
		for side: float in [-1.0, 1.0]:
			var wall := Vector3(row * shift + side * (gap + width) * 0.5, height * 0.5, row * 2.0)
			add_wall(lab, heading * wall, Vector3(width, height, 0.38), yaw)
	var hits: Array[int] = []
	chaser.melee_hit.connect(func(damage: int): hits.append(damage))
	var crossed_first := -1
	var crossed_second := -1
	var hit_tick := -1
	var sight_ticks := 0
	var inverse := heading.inverse()
	var previous := inverse * chaser.global_position
	var passed_first_wall := false
	for tick in 420:
		await physics_frame
		var point := inverse * chaser.global_position
		sight_ticks += int(chaser._target_visible)
		if previous.z <= 0.0 and point.z > 0.0:
			passed_first_wall = true
			if crossed_first < 0 and crosses_offset_opening(previous, point, 0.0, 0.0, gap):
				crossed_first = tick
		if crossed_first >= 0 and crossed_second < 0 and crosses_offset_opening(previous, point, 2.0, shift, gap):
			crossed_second = tick
		previous = point
		if not hits.is_empty():
			hit_tick = tick
			break
	var context := "baby=%s crowd=%d gap=%.2f shift=%.2f" % [baby, members, gap, shift]
	var can_fit := gap > 2.0 * chaser._live_capsule.radius
	if can_fit:
		var damage := ZOMBIE.BABY_MELEE_DAMAGE if baby else ZOMBIE.MELEE_DAMAGE
		if crossed_first < 0 or crossed_second <= crossed_first or hits != [damage]:
			failures.append("Reach the target through both offset openings, with normal melee damage (%s)" % context)
	elif passed_first_wall or not hits.is_empty():
		failures.append("Do not pass an opening narrower than the live capsule (%s)" % context)
	if sight_ticks < 30:
		failures.append("The offset openings fixture keeps the target in sight (%s)" % context)
	print("LAB_OFFSET_DOORS ", context, " first=", crossed_first, " second=", crossed_second,
		" hit=", hit_tick, " damage=", hits, " visible_ticks=", sight_ticks)
	lab.free()
	await physics_frame


func crosses_offset_opening(previous: Vector3, current: Vector3, plane: float, center: float, gap: float) -> bool:
	if previous.z > plane or current.z <= plane:
		return false
	var x := lerpf(previous.x, current.x, (plane - previous.z) / (current.z - previous.z))
	return absf(x - center) <= gap * 0.5


func check_offset_door_routes() -> void:
	await check_offset_doors(false, 1, 1.12, 1.75, 0.0)
	await check_offset_doors(true, 100, 1.12, 1.75, deg_to_rad(25.0))
	await check_offset_doors(false, 100, 1.12, -1.75, deg_to_rad(-25.0))
	await check_offset_doors(false, 1, 0.8, 1.75, 0.0)


func run() -> void:
	if "--short-legs" in OS.get_cmdline_user_args():
		await check_short_leg_probes()
		print("LAB_SHORT_LEG_PROBES failures=", failures)
		quit(0 if failures.is_empty() else 1)
		return
	if "--packed-crossing" in OS.get_cmdline_user_args():
		await check_packed_crossing()
		print("LAB_PACKED_CROSSING failures=", failures)
		quit(0 if failures.is_empty() else 1)
		return
	if "--passing-roamers" in OS.get_cmdline_user_args():
		await check_passing_roamers()
		print("LAB_PASSING_ROAMERS failures=", failures)
		quit(0 if failures.is_empty() else 1)
		return
	if "--offset-doors" in OS.get_cmdline_user_args():
		await check_offset_door_routes()
		print("LAB_OFFSET_DOORS failures=", failures)
		quit(0 if failures.is_empty() else 1)
		return
	if "--wall-exit-clearance" in OS.get_cmdline_user_args():
		await check_wall_exit_clearance()
		print("LAB_WALL_EXIT_CLEARANCE failures=", failures)
		quit(0 if failures.is_empty() else 1)
		return
	if "--paired-retreat" in OS.get_cmdline_user_args():
		await check_paired_retreat_pockets()
		print("LAB_PAIRED_RETREAT failures=", failures)
		quit(0 if failures.is_empty() else 1)
		return
	if "--peer-pocket" in OS.get_cmdline_user_args():
		await check_peer_pockets()
		print("LAB_PEER_POCKET failures=", failures)
		quit(0 if failures.is_empty() else 1)
		return
	if OS.get_cmdline_user_args().has("--elevated-baby-sight"):
		await check_elevated_baby_sight()
		print("LAB_ELEVATED_BABY_SIGHT_DONE failures=", failures)
		quit(0 if failures.is_empty() else 1)
		return
	if OS.get_cmdline_user_args().has("--elevated-melee"):
		await check_elevated_melee(false, false)
		await check_elevated_melee(true, false)
		await check_elevated_melee(true, true)
		print("LAB_ELEVATED_MELEE_DONE failures=", failures)
		quit(0 if failures.is_empty() else 1)
		return
	if OS.get_cmdline_user_args().has("--windup-return"):
		await check_windup_tracking()
		print("LAB_WINDUP_TRACKING failures=", failures)
		quit(0 if failures.is_empty() else 1)
		return
	if OS.get_cmdline_user_args().has("--shifted-wall-shortcut"):
		await check_shifted_wall_shortcuts()
		print("LAB_SHIFTED_WALL_SHORTCUT_DONE failures=", failures)
		quit(0 if failures.is_empty() else 1)
		return
	if OS.get_cmdline_user_args().has("--visible-wall-retarget"):
		await check_visible_wall_retargets()
		await check_reopened_wall_flank(false)
		await check_reopened_wall_flank(true)
		await check_reopened_wall_flank(false, true)
		print("LAB_VISIBLE_WALL_RETARGET_DONE failures=", failures)
		quit(0 if failures.is_empty() else 1)
		return
	if OS.get_cmdline_user_args().has("--arena-sight"):
		await check_sight_with_arena_fixtures()
		await check_sight_with_new_wall()
		print("LAB_ARENA_SIGHT failures=", failures)
		quit(0 if failures.is_empty() else 1)
		return
	if OS.get_cmdline_user_args().has("--last-sighting-edge"):
		await check_sighting_edges()
		print("LAB_LAST_SIGHT_EDGE failures=", failures)
		quit(0 if failures.is_empty() else 1)
		return
	if OS.get_cmdline_user_args().has("--live-route-replan"):
		await check_live_route_replan()
		print("LAB_LIVE_ROUTE_REPLAN failures=", failures)
		quit(0 if failures.is_empty() else 1)
		return
	if OS.get_cmdline_user_args().has("--two-live-blockers"):
		await check_detour_between_live_blockers(3)
		await check_detour_between_live_blockers(100)
		print("LAB_TWO_LIVE_BLOCKERS failures=", failures)
		quit(0 if failures.is_empty() else 1)
		return
	if OS.get_cmdline_user_args().has("--compound-blocker-release"):
		await check_paired_blocker_release(true)
		await check_lethal_blocker_release(false)
		await check_lethal_blocker_release(true)
		await check_compound_blocker_release(false)
		await check_compound_blocker_release(true)
		await check_packed_blocker_release(false)
		await check_packed_blocker_release(true)
		print("LAB_COMPOUND_BLOCKER_RELEASE failures=", failures)
		quit(0 if failures.is_empty() else 1)
		return
	if OS.get_cmdline_user_args().has("--mixed-blocker-escape"):
		await check_mixed_blocker_escape(false)
		await check_mixed_blocker_escape(true)
		await check_mixed_blocker_escape(false, true)
		await check_mixed_blocker_escape(true, true)
		print("LAB_MIXED_BLOCKER_ESCAPE_DONE failures=", failures)
		quit(0 if failures.is_empty() else 1)
		return
	if OS.get_cmdline_user_args().has("--compound-detour"):
		await check_compound_detour()
		print("LAB_COMPOUND_DETOUR failures=", failures)
		quit(0 if failures.is_empty() else 1)
		return
	if OS.get_cmdline_user_args().has("--last-sighting-two-faces"):
		await check_two_face_sightings()
		print("LAB_LAST_SIGHTING_TWO_FACES failures=", failures)
		quit(0 if failures.is_empty() else 1)
		return
	await check_short_leg_probes()
	await check_offset_door_routes()
	await check_open_back_recess(1, 0.0)
	await check_open_back_recess(100, deg_to_rad(31.0), true)
	await check_elevated_melee(false, false)
	await check_elevated_melee(true, true)
	await check_elevated_baby_sight()
	await check_recess_after_occlusion(1, 0.0, false)
	await check_recess_after_occlusion(100, deg_to_rad(31.0), true)
	await check_recess_after_occlusion(100, deg_to_rad(-17.0), true)
	await check_recess_after_occlusion(100, deg_to_rad(31.0), true, true)
	await check_v_corner_escape(1)
	await check_v_corner_escape(100)
	await check_short_static_detour(1, 0.0, 2.5, Vector3(-1.25, 0.02, 3.5), 232)
	await check_short_static_detour(1, 0.0, 4.1, Vector3(-0.8, 0.02, 0.0), 225)
	await check_wall_exit_clearance()
	await check_direct_approach_after_cover_opens(1, 0.0)
	await check_direct_approach_after_cover_opens(100, deg_to_rad(27.0))
	await check_direct_approach_blocked_by_peer(false, 0.0)
	await check_direct_approach_blocked_by_peer(true, deg_to_rad(27.0))
	await check_shifted_wall_shortcuts()
	await check_visible_wall_retargets()
	await check_reopened_wall_flank(false)
	await check_reopened_wall_flank(true)
	await check_reopened_wall_flank(false, true)
	await check_windup_tracking()
	await check_detour(1, 0.0, false)
	await check_detour(100, deg_to_rad(27.0), true)
	await check_detour(100, deg_to_rad(27.0), true, false, false, true)
	await check_detour(100, 0.0, true, true)
	await check_detour(100, deg_to_rad(27.0), true, false, true)
	await check_connected_side(1, 0.0, 1.0)
	await check_connected_side(100, deg_to_rad(27.0), -1.0)
	await check_connected_side(1, deg_to_rad(52.0), 1.0)
	await check_route_to_last_sighting(1, 0.0, false)
	await check_route_to_last_sighting(100, deg_to_rad(27.0), true)
	await check_route_to_last_sighting(1, deg_to_rad(27.0), false, 5.2, 1.7)
	await check_route_to_last_sighting(100, deg_to_rad(27.0), true, 7.6, 1.7)
	await check_living_blocker(2, 0.0)
	await check_living_blocker(100, deg_to_rad(38.0))
	await check_living_blocker(100, deg_to_rad(-27.0), true)
	await check_detour_between_live_blockers(3)
	await check_detour_between_live_blockers(100)
	await check_peer_pockets()
	await check_paired_retreat_pockets()
	await check_live_route_replan()
	await check_floor_edge_pursuit(1, 0.0, false)
	await check_floor_edge_pursuit(100, deg_to_rad(27.0), true)
	await check_active_crowd_at_floor_edge()
	await check_paired_blocker_release()
	await check_paired_blocker_release(true)
	await check_compound_blocker_release(false)
	await check_compound_blocker_release(true)
	await check_packed_blocker_release(false)
	await check_packed_blocker_release(true)
	await check_lethal_blocker_release(false)
	await check_lethal_blocker_release(true)
	await check_passing_roamers()
	await check_packed_crossing()
	await check_compound_detour()
	await check_mixed_blocker_escape(false)
	await check_mixed_blocker_escape(true)
	await check_mixed_blocker_escape(false, true)
	await check_mixed_blocker_escape(true, true)
	await check_sight_after_crowd_dies()
	await check_sight_with_new_wall()
	await check_sight_with_arena_fixtures()
	await check_sighting_edges()
	await check_two_face_sightings()
	print("LAB_ZOMBIE_DETOUR failures=", failures)
	quit(0 if failures.is_empty() else 1)

func check_sighting_edges() -> void:
	await check_sighting_beyond_wall_edge(false, 5.8, 0.0)
	await check_sighting_beyond_wall_edge(true, 7.5, -2.8)

func check_two_face_sightings() -> void:
	await check_last_sighting_at_two_faces(1)
	await check_last_sighting_at_two_faces(100)

func check_short_leg_probes() -> void:
	var lab := LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	lab._set_combat_audio(false)
	lab.player.set_physics_process(false)
	var group := spawn_detour_group(lab, ZOMBIE.CROWD_RETRY_MIN_ZOMBIES, true)
	if group == null:
		lab.free()
		return
	var baby := group.get_child(0) as ZOMBIE
	var adult := group.get_child(1) as ZOMBIE
	baby.set_physics_process(false)
	baby.position = Vector3(-4, 0.02, 0)
	adult.position = Vector3(4, 0.02, 0)
	await physics_frame
	await physics_frame
	var comparisons := 0
	for chaser: ZOMBIE in [baby, adult]:
		var peer := adult if chaser == baby else baby
		var space := chaser.get_world_3d().direct_space_state
		chaser._blocked_walk = true
		chaser._prepare_lab_path_sweep(true)
		var radius := chaser._live_capsule.radius + peer._live_capsule.radius
		for i in 8:
			var direction := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 8.0)
			var travel := direction * ZOMBIE.LAB_DETOUR_LENGTH
			# The point probe can reject a deep overlap near the end of
			# the 60 cm leg. A grazing hit still needs the native sweep.
			for gap: float in [-0.08, 0.0005, 0.008, 0.20, 0.355, 0.48, 0.54, 0.55, 0.60, 0.8]:
				var center := peer.global_position + Vector3.UP * (chaser._body_height * 0.5)
				var start := Transform3D(Basis.IDENTITY, center - direction * (radius + gap))
				chaser._lab_path_sweep.transform = start
				var blocked := chaser._peer_closes_short_leg(space, travel)
				if blocked != (gap >= 0.008 and gap <= 0.54):
					failures.append("Wrong short-leg decision at gap %s, direction %s" % [gap, direction])
				if chaser._lab_path_sweep.transform != start:
					failures.append("Short-leg probe moved the next sweep origin")
				var reachable := travel * chaser._lab_path_fraction(space, travel)
				if blocked and reachable.length() > ZOMBIE.LAB_DETOUR_MIN_LENGTH:
					failures.append("Short-leg probe rejected a usable route")
				comparisons += 1
			# A peer offset sideways can be close to the probe but leave
			# the capsule path open. Compare both sides of the tangent.
			var tangent := direction.cross(Vector3.UP)
			for separation: float in [radius - 0.05, radius + 0.05]:
				var origin := peer.global_position + Vector3.UP * (chaser._body_height * 0.5)
				origin += tangent * separation - direction * 0.54
				chaser._lab_path_sweep.transform = Transform3D(Basis.IDENTITY, origin)
				var blocked := chaser._peer_closes_short_leg(space, travel)
				var distance := (travel * chaser._lab_path_fraction(space, travel)).length()
				if blocked != (separation < radius) or blocked != (distance <= ZOMBIE.LAB_DETOUR_MIN_LENGTH):
					failures.append("Oblique peer contact disagrees with the full sweep")
				comparisons += 1
	# A blocker dying during pursuit must release its side immediately.
	adult._prepare_lab_path_sweep(true)
	var origin := baby.global_position + Vector3.UP * (adult._body_height * 0.5)
	origin -= Vector3.RIGHT * (adult._live_capsule.radius + baby._live_capsule.radius + 0.39)
	adult._lab_path_sweep.transform = Transform3D(Basis.IDENTITY, origin)
	var space := adult.get_world_3d().direct_space_state
	if not adult._peer_closes_short_leg(space, Vector3.RIGHT):
		failures.append("Expected the live peer to block the side")
	if not adult._short_leg_peers.has(baby.get_instance_id()) \
			or not adult._peer_closes_short_leg(space, Vector3.RIGHT):
		failures.append("A repeated search must recheck its last live blocker")
	# Stay in the same direction bucket but turn away from the obstruction.
	var diagonal := Vector3(1, 0, 0.97).normalized()
	if adult._peer_closes_short_leg(space, diagonal) \
			or adult._lab_path_fraction(space, diagonal) <= ZOMBIE.LAB_DETOUR_MIN_LENGTH:
		failures.append("Remembering a peer must not close a different path on the same side")
	# Check the entire direct approach during a detour, including its endpoint.
	# A changed collider must stop closing that shortcut on the same tick.
	var approach := baby.global_position + Vector3.UP * (adult._body_height * 0.5) - origin
	if adult._direct_approach_clear(space, approach):
		failures.append("A shortcut through a live capsule must stay closed")
	baby._live_collision.disabled = true
	if not adult._direct_approach_clear(space, approach):
		failures.append("A disabled capsule must release the approach immediately")
	baby._live_collision.disabled = false
	await physics_frame
	if adult._direct_approach_clear(space, approach):
		failures.append("The live capsule must block the approach again")
	var shape_pose := baby._live_collision.transform
	baby._live_collision.position += Vector3.BACK * 2.0
	await physics_frame
	if not adult._direct_approach_clear(space, approach):
		failures.append("An offset capsule must release the old shortcut")
	baby._live_collision.transform = shape_pose
	await physics_frame
	if adult._direct_approach_clear(space, approach):
		failures.append("Restoring the live capsule must close the shortcut")
	adult._lab_path_sweep.collision_mask = ZOMBIE.LEVEL_COLLISION_MASK
	if not adult._direct_approach_clear(space, approach):
		failures.append("A peer cannot block a terrain-only query")
	adult._lab_path_sweep.collision_mask |= ZOMBIE.LIVING_ZOMBIE_LAYER
	if adult._direct_approach_clear(space, approach):
		failures.append("Restoring the crowd mask must find the blocker again")
	if not adult._peer_closes_short_leg(space, Vector3.RIGHT):
		failures.append("The live capsule must still close the short leg")
	var rid := baby.get_rid()
	var live_shape := PhysicsServer3D.body_get_shape_transform(rid, 0)
	PhysicsServer3D.body_set_shape_transform(rid, 0, live_shape.translated(Vector3.BACK * 2.0))
	if not adult._direct_approach_clear(space, approach) \
			or adult._peer_closes_short_leg(space, Vector3.RIGHT):
		failures.append("Both routes must use the physics shape's current offset")
	PhysicsServer3D.body_set_shape_transform(rid, 0, live_shape)
	var original := baby.global_transform
	var moved := original.translated(Vector3.BACK * 2.0)
	if not adult._peer_closes_short_leg(space, Vector3.RIGHT):
		failures.append("Turning back must find the original blocker")
	baby.global_transform = moved
	await physics_frame
	if adult._peer_closes_short_leg(space, Vector3.RIGHT):
		failures.append("A peer moving away must release the flank on the next physics step")
	baby.global_transform = original
	await physics_frame
	if not adult._peer_closes_short_leg(space, Vector3.RIGHT):
		failures.append("Returning a peer to the route blocks it again")
	baby._live_collision.disabled = true
	if adult._peer_closes_short_leg(space, Vector3.RIGHT):
		failures.append("A disabled peer capsule cannot close the route")
	baby._live_collision.disabled = false
	await physics_frame
	if not adult._peer_closes_short_leg(space, Vector3.RIGHT):
		failures.append("Re-enabling the live capsule restores its obstruction")
	# A packed queue can still eliminate a short leg, but only on evidence
	# from a live capsule. Test a fresh probe, the cache and its release.
	adult._other_walk_blockers[baby.get_instance_id()] = baby.position
	adult._short_leg_peers.clear()
	if not adult._peer_closes_short_leg(space, Vector3.RIGHT) \
			or adult._lab_path_fraction(space, Vector3.RIGHT) > ZOMBIE.LAB_DETOUR_MIN_LENGTH:
		failures.append("A verified deep contact must close the packed flank")
	if adult._peer_closes_short_leg(space, diagonal) or adult._lab_path_fraction(space, diagonal) < 1.0:
		failures.append("A packed flank must allow a change of heading around a blocker")
	# A clear endpoint beyond a peer still needs a sweep through the middle.
	var through := Vector3.RIGHT * 3.0
	var start := adult._lab_path_sweep.transform
	var mask := adult._lab_path_sweep.collision_mask
	if not adult._lab_path_end_clear(space, through) \
			or adult._detour_reaches_approach(space, Vector3.ZERO, through, 0.0, true):
		failures.append("A clear endpoint cannot by itself allow a route through a peer")
	if adult._detour_reaches_approach(space, Vector3.ZERO, approach, 0.0, true) \
			or adult._lab_path_sweep.transform != start or adult._lab_path_sweep.collision_mask != mask:
		failures.append("A blocked approach must restore the original sweep")
	if not adult._peer_closes_short_leg(space, Vector3.RIGHT):
		failures.append("Expected the packed flank to remain blocked before release")
	baby._live_collision.disabled = true
	if adult._peer_closes_short_leg(space, Vector3.RIGHT) \
			or not adult._detour_reaches_approach(space, Vector3.ZERO, through, 0.0, true):
		failures.append("A packed queue must notice the released approach")
	baby._live_collision.disabled = false
	await physics_frame
	adult._other_walk_blockers.clear()
	baby.collision_layer = 0
	if adult._peer_closes_short_leg(space, Vector3.RIGHT):
		failures.append("A removed peer kept the flank closed")
	print("LAB_SHORT_LEGS comparisons=", comparisons)
	lab.free()

func check_peer_pockets() -> void:
	await check_peer_pocket(100, false)
	await check_peer_pocket(200, true)
	await check_peer_pocket(100, false, true)

func check_paired_retreat_pockets() -> void:
	await check_paired_retreat_pocket(false, false)
	await check_paired_retreat_pocket(true, false)
	await check_paired_retreat_pocket(false, true)
	await check_paired_retreat_pocket(false, false, true)


func check_paired_retreat_pocket(baby: bool, rear_blocked: bool, moving_blocker := false) -> void:
	var lab := LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	lab._set_combat_audio(false)
	lab.player.set_physics_process(false)
	var target := Vector3(2.901604414, 0.02, -1.123481750) if baby else Vector3(-2.872777462, 0.02, 0.635471582)
	lab.player.global_position = target
	var group := spawn_detour_group(lab, 100 if baby else 200, baby)
	if group == null:
		lab.free()
		return
	group.get_child(0).free()
	if not group.spawn(lab.player, Basis.IDENTITY, lab.get_node("CombatEffects"), true, baby):
		failures.append("Could not spawn the two-contact chaser")
		lab.free()
		return
	var chaser := group.get_children().back() as ZOMBIE
	chaser.set_physics_process(false)
	var origin := Vector3(0.0, 0.02, 0.0)
	var towards := (target - origin).normalized()
	chaser.global_position = origin
	chaser.rotation.y = atan2(towards.x, towards.z)
	chaser.reset_physics_interpolation()
	var points := [
		Vector3(0.631555736, 0.02, 0.314937234),
		Vector3(0.325372875, 0.02, -0.622984886),
		Vector3(-0.182626337, 0.02, 0.839701593),
		Vector3(-0.542689145, 0.02, -0.824233234),
	] if baby else [
		Vector3(-0.705749273, 0.02, -0.522698879),
		Vector3(-0.657756805, 0.02, 0.677336752),
		Vector3(0.058245938, 0.02, -1.087762237),
		Vector3(0.519829690, 0.02, 0.949020922),
	]
	if rear_blocked:
		points.append(origin - towards * 0.89)
	for i in points.size():
		var peer := group.get_child(i) as ZOMBIE
		peer.global_position = points[i]
		peer.reset_physics_interpolation()
	for i in 4:
		await physics_frame
	chaser._target_aggressive = true
	chaser._target_visible = true
	chaser._last_seen_position = target
	chaser.animation.play(chaser._living_clip(ZOMBIE.IDLE), 0.0)
	chaser.animation.advance(0.0)
	chaser.set_physics_process(true)
	var damage: Array[int] = []
	chaser.melee_hit.connect(func(amount: int): damage.append(amount))
	var retreat := 0.0
	var hit_tick := -1
	var turn_clearance := -1.0
	var blocker_moved := false
	var intercepting_peer := group.get_child(points.size()) as ZOMBIE
	var turn_query := PhysicsShapeQueryParameters3D.new()
	turn_query.shape = chaser._live_capsule
	turn_query.collision_mask = ZOMBIE.LEVEL_COLLISION_MASK | ZOMBIE.LIVING_ZOMBIE_LAYER
	turn_query.exclude = [chaser.get_rid(), chaser._corpse_floor.get_parent().get_rid()]
	for tick in 300:
		var follow_on := chaser._chase_detour_next
		var start_center := chaser.combat_center()
		if moving_blocker and not blocker_moved and follow_on.is_finite() \
				and chaser.global_position.distance_squared_to(chaser._chase_detour) < 0.16 ** 2:
			# Occupy a leg the chaser has already planned just before it reaches the turn.
			var intercept := chaser._chase_detour.lerp(follow_on, 0.32)
			intercepting_peer.global_position = Vector3(intercept.x, 0.02, intercept.z)
			PhysicsServer3D.body_set_state(intercepting_peer.get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM,
				intercepting_peer.global_transform)
			blocker_moved = true
		await physics_frame
		if turn_clearance < 0.0 and follow_on.is_finite() and chaser._chase_detour == follow_on:
			turn_query.transform = Transform3D(Basis.IDENTITY, start_center)
			turn_query.motion = (follow_on - start_center).slide(Vector3.UP)
			var fractions := chaser.get_world_3d().direct_space_state.cast_motion(turn_query)
			turn_clearance = fractions[0] if not fractions.is_empty() else 0.0
		retreat = maxf(retreat, (origin - chaser.global_position).dot(towards))
		if not damage.is_empty():
			hit_tick = tick + 1
			break
	if rear_blocked:
		if retreat > 0.12 or not damage.is_empty():
			failures.append("A rear blocker must close the two-contact retreat")
	elif retreat < 0.35 or damage != [ZOMBIE.BABY_MELEE_DAMAGE if baby else ZOMBIE.MELEE_DAMAGE]:
		failures.append("The chaser should find the shared retreat and reach melee (baby: %s)" % baby)
	elif not baby and not moving_blocker and hit_tick >= 200:
		failures.append("The adult should turn toward melee before reaching the far end of the flank")
	if moving_blocker and (not blocker_moved or hit_tick < 0 or hit_tick >= 260):
		failures.append("The adult should find a clear way around a peer that entered its second leg")
	if not rear_blocked and turn_clearance < 0.99:
		failures.append("The second leg must be clear at the actual turn (baby: %s)" % baby)
	print("LAB_PAIRED_RETREAT_CASE baby=", baby, " rear_blocked=", rear_blocked,
		" moving_blocker=", moving_blocker, " retreat_m=", retreat, " hit_tick=", hit_tick,
		" damage=", damage, " turn_clearance=", turn_clearance)
	lab.free()
	await physics_frame


func check_peer_pocket(member_count: int, baby: bool, closed := false) -> void:
	var lab := LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	lab._set_combat_audio(false)
	lab.player.set_physics_process(false)
	lab.player.position = Vector3(0.0, 0.02, 0.7)
	var group := spawn_detour_group(lab, member_count, baby)
	if group == null:
		lab.free()
		return
	var chaser := group.get_child(0) as ZOMBIE
	chaser.set_physics_process(false)
	var origin := Vector3(0.0, 0.02, -2.0)
	chaser.position = origin
	var directions := [Vector3.BACK, Vector3.LEFT, Vector3.RIGHT]
	if closed:
		directions.append(Vector3.FORWARD)
	for i in directions.size():
		var blocker := group.get_child(i + 1) as ZOMBIE
		var clearance := chaser._live_capsule.radius + blocker._live_capsule.radius + 0.008
		blocker.position = origin + Vector3(directions[i]) * clearance
	for i in 10:
		await physics_frame
	chaser._target_aggressive = true
	chaser._target_visible = true
	chaser._last_seen_position = lab.player.position
	chaser.animation.play(chaser._living_clip(ZOMBIE.IDLE), 0.0)
	chaser.animation.advance(0.0)
	chaser.set_physics_process(true)
	var damage: Array[int] = []
	chaser.melee_hit.connect(func(amount: int): damage.append(amount))
	var max_retreat := 0.0
	var queued_flank := false
	var hit_tick := -1
	for tick in 300:
		await physics_frame
		max_retreat = maxf(max_retreat, origin.z - chaser.position.z)
		queued_flank = queued_flank or chaser._chase_detour_next.is_finite()
		if not damage.is_empty():
			hit_tick = tick + 1
			break
	if closed:
		if queued_flank or max_retreat > 0.06 or not damage.is_empty():
			failures.append("A closed pocket must keep the zombie blocked by its peers")
	elif not queued_flank or max_retreat < 0.35 or damage != [ZOMBIE.BABY_MELEE_DAMAGE if baby else ZOMBIE.MELEE_DAMAGE]:
		failures.append("A chaser must back out of an open peer pocket and reach melee through the flank")
	print("LAB_PEER_POCKET_CASE count=", member_count, " baby=", baby, " closed=", closed,
		" queued=", queued_flank, " retreat_m=", max_retreat, " tick=", hit_tick, " damage=", damage)
	lab.free()
	await physics_frame

func check_living_blocker(member_count: int, yaw: float, opens := false) -> void:
	var lab := LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	lab.player.set_physics_process(false)
	var zombies := spawn_detour_group(lab, member_count)
	if zombies == null:
		lab.free()
		return
	var heading := Basis(Vector3.UP, yaw)
	var blocker := zombies.get_child(1) as ZOMBIE
	blocker.position = heading * Vector3(0.0, 0.02, -2.5)
	var chaser := zombies.get_child(0) as ZOMBIE
	chaser.position = heading * Vector3(0.0, 0.02, -4.2)
	chaser.animation.play(ZOMBIE.IDLE)
	chaser.animation.advance(0.0)
	var first_waypoint := INF
	var crossing_x := INF
	var moved_tick := -1
	var rejoin_ticks := -1
	var hits: Array[int] = []
	chaser.melee_hit.connect(func(damage): hits.append(damage))
	for tick in 210:
		await physics_frame
		if not is_finite(first_waypoint) and chaser._chase_detour.is_finite():
			first_waypoint = (heading.inverse() * chaser._chase_detour).x
			if opens:
				blocker.global_position += heading.x * 3.0
				moved_tick = tick
		if moved_tick >= 0 and rejoin_ticks < 0 and not chaser._chase_detour.is_finite():
			rejoin_ticks = tick - moved_tick
		var local := heading.inverse() * chaser.global_position
		if not is_finite(crossing_x) and local.z > -2.5:
			crossing_x = local.x
		if not hits.is_empty():
			break
	if not is_finite(first_waypoint) or not is_finite(crossing_x) or hits != [ZOMBIE.MELEE_DAMAGE]:
		failures.append("A chaser should reach melee after finding an open route past a living blocker")
	if opens and (rejoin_ticks < 1 or rejoin_ticks > 8 or absf(crossing_x) > 0.45):
		failures.append("A chaser should return promptly to the direct path when the blocker moves")
	if not opens and absf(crossing_x) < 0.7:
		failures.append("A chaser must go around a stationary capsule with clearance")
	print("LAB_LIVING_DETOUR members=", member_count, " yaw=", rad_to_deg(yaw), " waypoint_x=", first_waypoint,
		" crossing_x=", crossing_x, " rejoin_ticks=", rejoin_ticks, " hits=", hits,
		" final=", heading.inverse() * chaser.global_position)
	lab.free()
	await physics_frame

func check_detour_between_live_blockers(member_count: int) -> void:
	var lab := LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	lab.player.set_physics_process(false)
	lab.player.position = Vector3(0.0, 0.02, 0.0)
	var group := spawn_detour_group(lab, member_count)
	if group == null:
		lab.free()
		return
	add_wall(lab, Vector3(0.85, 0.35, -2.95), Vector3(0.18, 0.7, 1.4), 0.0)
	add_wall(lab, Vector3(-0.8, 0.35, -3.6), Vector3(1.1, 0.7, 0.18), 0.0)
	var left := group.get_child(1) as ZOMBIE
	var right := group.get_child(2) as ZOMBIE
	left.position = Vector3(-0.44, 0.02, -2.0)
	right.position = Vector3(0.44, 0.02, -2.12)
	var chaser := group.get_child(0) as ZOMBIE
	chaser.set_physics_process(false)
	chaser.position = Vector3(0.0, 0.02, -4.25)
	chaser.rotation.y = 0.0
	chaser.animation.play(ZOMBIE.IDLE, 0.0)
	chaser.animation.advance(0.0)
	var damage: Array[int] = []
	chaser.melee_hit.connect(func(amount: int): damage.append(amount))
	await physics_frame
	await physics_frame
	# Start from a confirmed sighting so the two cases exercise route selection
	# from the same approach, including the staggered crowd schedule.
	var target: Vector3 = lab.player.global_position
	if not chaser._clear_sight_to(target):
		failures.append("The flank fixture must start with the player in sight")
	chaser._last_seen_position = target
	chaser._target_aggressive = true
	chaser._target_visible = true
	while Engine.get_physics_frames() % 8 != 0:
		await physics_frame
	chaser.set_physics_process(true)
	var pair_seen := false
	var detour_seen := false
	var hit_tick := -1
	for tick in 300:
		await physics_frame
		if not pair_seen:
			var touched_left := false
			var touched_right := false
			for index in chaser.get_slide_collision_count():
				var other := chaser.get_slide_collision(index).get_collider()
				touched_left = touched_left or other == left
				touched_right = touched_right or other == right
			pair_seen = touched_left and touched_right
		detour_seen = detour_seen or (pair_seen and chaser._chase_detour.is_finite())
		if not damage.is_empty():
			hit_tick = tick
			break
	if not pair_seen or not detour_seen or damage != [ZOMBIE.MELEE_DAMAGE]:
		failures.append("A chaser should find another flank when two living zombies block the first one")
	print("LAB_TWO_PEER_DETOUR members=", member_count,
		" pair=", pair_seen, " detour=", detour_seen, " hit_tick=", hit_tick, " damage=", damage)
	lab.free()
	await physics_frame

func check_live_route_replan() -> void:
	var lab := LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	var player: CharacterBody3D = lab.player
	player.set_physics_process(false)
	lab.player_health = 50000
	var group := lab.get_node("Zombies")
	group.set_actions_stuff_animation(true)
	var effects := lab.get_node("CombatEffects") as Node3D
	add_wall(lab, Vector3(0.0, 0.35, -2.65), Vector3(4.0, 0.7, 0.22), 0.10)
	add_wall(lab, Vector3(1.8, 0.35, -4.6), Vector3(3.8, 0.7, 0.22), -0.27)
	add_wall(lab, Vector3(-4.6, 0.35, -3.0), Vector3(0.22, 0.7, 2.2), 0.31)
	for i in 100:
		if not group.spawn(player, Basis.IDENTITY, effects, true, i % 5 == 4):
			failures.append("Could not populate the live route fixture")
			lab.free()
			return
		var zombie := group.get_child(i) as ZOMBIE
		zombie.global_position = Vector3((float(i % 10) - 4.5) * 1.25, 0.02, -4.9 - floorf(i / 10.0) * 0.94)
		zombie.reset_physics_interpolation()
	var actors := group.get_children()
	var stalled_routes: Dictionary[ZOMBIE, Vector3] = {}
	var replacements := 0
	var observed := 0
	var delta := 1.0 / Engine.physics_ticks_per_second
	for tick in 840:
		await physics_frame
		for zombie in stalled_routes:
			if zombie._chase_detour.is_finite() and zombie._chase_detour != stalled_routes[zombie]:
				replacements += 1
		stalled_routes.clear()
		var time := tick * delta
		player.position = Vector3(2.7 * sin(TAU * time / 8.0), 0.02, 1.15 + 0.48 * sin(TAU * time / 5.0))
		for zombie: ZOMBIE in actors:
			if not zombie._chase_detour.is_finite() or not zombie._target_visible or not zombie.is_on_wall() \
					or not zombie.is_on_floor() or zombie._chase_detour_time <= delta:
				continue
			var travel := (zombie._chase_detour - zombie.global_position).slide(Vector3.UP)
			var target := (player.global_position - zombie.global_position).slide(Vector3.UP)
			var motion := zombie.get_real_velocity()
			if travel.length() > ZOMBIE.LAB_WAYPOINT_ARRIVAL + ZOMBIE.LAB_WAYPOINT_ROUNDING \
					and zombie._chase_stalled_seconds + delta >= ZOMBIE.LAB_WALL_STALL_TIME \
					and motion.dot(travel) < ZOMBIE.MIN_WALL_PROGRESS_SPEED * travel.length() \
					and motion.dot(target) < ZOMBIE.MIN_WALL_PROGRESS_SPEED * target.length():
				stalled_routes[zombie] = zombie._chase_detour
				observed += 1
	if observed == 0 or replacements == 0 or group.get_child_count() != 100:
		failures.append("A stalled detour in the live crowd should allow a replacement on the same search tick")
	print("LAB_LIVE_ROUTE_JAMS observed=", observed, " immediate=", replacements, " actors=", group.get_child_count())
	lab.free()
	await physics_frame

func check_paired_blocker_release(disable_shape := false) -> void:
	var lab := LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	lab.player.set_physics_process(false)
	var zombies := spawn_detour_group(lab, 100)
	if zombies == null:
		lab.free()
		return
	for x in [-1.06, 1.06]:
		add_wall(lab, Vector3(x, 0.35, -2.8), Vector3(0.2, 0.7, 5.2), 0.0)
	var follower := zombies.get_child(0) as ZOMBIE
	var left := zombies.get_child(1) as ZOMBIE
	var right := zombies.get_child(2) as ZOMBIE
	left.position = Vector3(-0.34, 0.02, -2.0)
	right.position = Vector3(0.34, 0.02, -2.0)
	follower.position = Vector3(0.0, 0.02, -3.8)
	follower.animation.play(ZOMBIE.IDLE, 0.0)
	follower.animation.advance(0.0)
	var hits: Array[int] = []
	follower.melee_hit.connect(func(damage): hits.append(damage))
	for tick in 90:
		await physics_frame
	var skipped := 0
	var samples := follower.ragdoll.sample_count
	for tick in 48:
		await physics_frame
		skipped += int(follower._skipped_blocked_step)
	var pose_steps := follower.ragdoll.sample_count - samples
	if skipped != 42 or pose_steps != 48:
		failures.append("A persistent two-zombie jam should make six retries and keep all 48 pose samples")
	var stride := maxi(1, roundi(Engine.physics_ticks_per_second / ZOMBIE.PACKED_WALK_RETRY_HZ))
	if Engine.get_physics_frames() % stride == follower._crowd_slot % stride:
		await physics_frame
	var release := left if follower._blocking_zombie_id == right.get_instance_id() else right
	var origin := follower.global_position
	if disable_shape:
		# Keep the body, its transform and layer alive through the next step.
		release._live_collision.disabled = true
	else:
		release.global_position.x += signf(release.global_position.x) * 3.0
		PhysicsServer3D.body_set_state(release.get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, release.global_transform)
	await physics_frame
	var woke := not follower._skipped_blocked_step
	if not woke:
		failures.append("Releasing the second contact must wake the follower off schedule (disabled: %s)" % disable_shape)
	for tick in 125:
		await physics_frame
		if not hits.is_empty():
			break
	var progress := follower.global_position.z - origin.z
	if progress <= 0.4 or hits != [ZOMBIE.MELEE_DAMAGE]:
		failures.append("After release the chaser should advance and land a normal hit")
	print("LAB_PAIRED_BLOCKER skipped=", skipped, " pose_steps=", pose_steps, " woke=", woke,
		" progress_m=", progress, " hits=", hits, " disabled=", disable_shape)
	lab.free()
	await physics_frame

func check_packed_crossing() -> void:
	# Five neighbors from the open arena replay. The two stationary adults
	# represent the front row. Two babies close in behind the moving adult.
	var offsets: Array[Vector3] = [
		Vector3(1.152094, 0.00094, 1.08038), Vector3(2.344148, 0.00094, 0.70283),
		Vector3(2.623272, 0.00094, -0.11160), Vector3(1.827984, 0.00094, 1.147728),
		Vector3(2.250049, 0.00094, 1.410476),
	]
	var lab := LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	lab._set_combat_audio(false)
	lab.player.set_physics_process(false)
	var group := lab.get_node("Zombies")
	var actors: Array[ZOMBIE] = []
	for i in offsets.size():
		if not group.spawn(lab.player, Basis.IDENTITY, lab.get_node("CombatEffects"), true, i >= 3):
			failures.append("Could not spawn the mixed crossing")
			lab.free()
			return
		var actor := group.get_child(i) as ZOMBIE
		actor.position = Vector3(20 + 2 * i, 0.01, 20)
		actor._roam_wait = 100.0
		actors.append(actor)
	for i in 76:
		await physics_frame
	var walker := actors[1]
	for actions in [false, true]:
		group.set_actions_stuff_animation(actions)
		var worst_backtrack := 0.0
		var least_progress := INF
		var peak_overlap := 0.0
		for trial in 12:
			var orientation := Basis(Vector3.UP, TAU * trial / 12.0)
			for i in actors.size():
				var actor := actors[i]
				actor.set_physics_process(false)
				actor.position = orientation * offsets[i]
				actor._clear_chase_detour()
				actor._standing_while_blocked = false
				actor._blocked_walk = false
				actor._target_aggressive = true
				actor._target_visible = true
				actor.animation.play(actor._living_clip(ZOMBIE.IDLE), 0)
				actor.animation.advance(0)
			lab.player.position = orientation * Vector3(0.673, 0, -3.732)
			await physics_frame
			for actor in actors:
				actor.velocity = Vector3.DOWN
				actor.move_and_slide()
			await physics_frame
			for i in [1, 3, 4]:
				actors[i].set_physics_process(true)
			var start := walker.position
			var previous := start
			var distance := 0.0
			for i in 14:
				lab.player.position += orientation * Vector3(0.016, 0, -0.115)
				await physics_frame
				distance += (walker.position - previous).slide(Vector3.UP).length()
				previous = walker.position
				var radii := walker._live_capsule.radius + actors[3]._live_capsule.radius
				peak_overlap = maxf(peak_overlap, radii - walker.position.distance_to(actors[3].position))
			var net := (walker.position - start).slide(Vector3.UP).length()
			worst_backtrack = maxf(worst_backtrack, distance - net)
			for i in [0, 2, 3, 4]:
				actors[i].set_physics_process(false)
				actors[i].position = Vector3(20 + 2 * i, 0.001, 20)
			for i in 13:
				await physics_frame
			least_progress = minf(least_progress, walker.position.distance_to(previous))
		if worst_backtrack > 0.06 or least_progress < 0.55 or peak_overlap > 0.02:
			failures.append("Mixed contact must settle and release promptly (A&S=%s)" % actions)
		print("LAB_MIXED_CROSS actions=", actions, " backtrack=", worst_backtrack,
			" release=", least_progress, " overlap=", peak_overlap)
	lab.free()
	await physics_frame

func check_passing_roamers() -> void:
	for actions in [false, true]:
		var lab := LAB.instantiate()
		root.add_child(lab)
		current_scene = lab
		lab._set_combat_audio(false)
		lab.player.set_physics_process(false)
		lab.get_node("Zombies").set_actions_stuff_animation(actions)
		var group := spawn_detour_group(lab, 2)
		if group == null:
			lab.free()
			return
		var a := group.get_child(0) as ZOMBIE
		var b := group.get_child(1) as ZOMBIE
		b.set_physics_process(true)
		a._roam_wait = 10.0
		b._roam_wait = 10.0
		for i in 72:
			await physics_frame
		# Oblique crossing from two adults in the 200-actor corner replay.
		var center := Vector3(16.0, 0.00094, 12.0)
		var contact := a._live_capsule.radius + b._live_capsule.radius
		var side := Vector3(0.883, 0.0, -0.47).normalized() * (contact + 0.041) * 0.5
		a.position = center - side
		b.position = center + side
		await physics_frame
		await physics_frame
		var start := a.position
		a._roam_destination = a.position + Vector3(3.38, 0.0, -4.96)
		b._roam_destination = b.position + Vector3(-5.94, 0.0, 0.868)
		var prior_distance := a.position.distance_to(b.position)
		var prior_change := 0.0
		var reversals := 0
		var touched := false
		for i in 42:
			await physics_frame
			var distance := a.position.distance_to(b.position)
			var change := distance - prior_distance
			if change * prior_change < 0.0 and minf(absf(change), absf(prior_change)) > 0.02:
				reversals += 1
			touched = touched or distance <= contact + a.safe_margin
			prior_distance = distance
			prior_change = change
		var progress := a.position.distance_to(start)
		if not touched or reversals > 4 or progress < 1.0 or a._target_aggressive or b._target_aggressive:
			failures.append("Passing patrols must separate without repeated capsule rebounds (A&S=%s)" % actions)
		print("LAB_ROAM_CROSS actions=", actions, " reversals=", reversals, " progress_m=", progress)
		lab.free()
		await physics_frame

func check_queue_collider(follower: ZOMBIE, peer: ZOMBIE, destination: Vector3) -> void:
	var shape := peer._live_collision
	var origin := shape.position
	var mask := follower.collision_mask
	if not follower._wait_for_walk_retry(destination):
		failures.append("Fixture must be between retries with the original capsule in place")
	shape.disabled = true
	if follower._wait_for_walk_retry(destination):
		failures.append("Disabling a live capsule must immediately release the queue")
	shape.disabled = false
	shape.position = origin + Vector3.RIGHT
	if follower._wait_for_walk_retry(destination):
		failures.append("Moving only the capsule must release the queue")
	shape.position = origin
	var original := shape.shape
	shape.shape = null
	if follower._wait_for_walk_retry(destination):
		failures.append("An empty collision shape cannot hold the queue")
	shape.shape = original
	follower.collision_mask &= ~ZOMBIE.LIVING_ZOMBIE_LAYER
	if follower._wait_for_walk_retry(destination):
		failures.append("A walker ignoring peers must stop waiting for them")
	follower.collision_mask = mask
	if not follower._wait_for_walk_retry(destination):
		failures.append("Restoring the same blocker must preserve the staggered schedule")

func check_lethal_blocker_release(baby: bool) -> void:
	var lab := LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	lab._set_combat_audio(false)
	lab.player.set_physics_process(false)
	var group := spawn_detour_group(lab, 2, baby)
	if group == null:
		lab.free()
		return
	var blocker := group.get_child(0) as ZOMBIE
	var follower := group.get_child(1) as ZOMBIE
	blocker.set_physics_process(false)
	follower.position = Vector3(0.0, 0.00094, -3.0)
	var spacing := follower._live_capsule.radius + blocker._live_capsule.radius + 0.005
	blocker.position = follower.position + Vector3.BACK * spacing
	await physics_frame
	await physics_frame
	blocker.take_hit(1, Vector3.RIGHT, Vector2.ZERO, 0.0)
	follower.velocity = Vector3(0.0, -1.0, 3.0)
	follower.move_and_slide()
	follower._blocked_walk = follower.is_on_wall()
	var destination: Vector3 = lab.player.global_position
	follower._update_walk_blocker(destination)
	follower._crowd_slot = Engine.get_physics_frames() + 1
	if follower._blocking_zombie_id != blocker.get_instance_id() or not follower._wait_for_walk_retry(destination):
		failures.append("A nonlethal hit must leave the living obstacle in the queue")
	check_queue_collider(follower, blocker, destination)
	# A confirmed hit can precede subsequent physics callbacks in the same tick.
	# Do not await a frame until the follower has actually tried to move.
	blocker.take_hit(blocker.health, Vector3.RIGHT)
	var woke := not follower._wait_for_walk_retry(destination)
	var start := follower.global_position
	follower.velocity = Vector3(0.0, -1.0, 3.0)
	follower.move_and_slide()
	var progress := follower.global_position.z - start.z
	if not woke or progress < 2.9 / Engine.physics_ticks_per_second:
		failures.append("A defeated zombie must release the next slide immediately (baby=%s)" % baby)
	print("LAB_LETHAL_BLOCKER baby=", baby, " woke=", woke, " progress_m=", progress)
	lab.free()
	await physics_frame

func check_compound_blocker_release(baby: bool) -> void:
	var lab := LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	lab.player.set_physics_process(false)
	var zombies := spawn_detour_group(lab, 3, baby)
	if zombies == null:
		lab.free()
		return
	var follower := zombies.get_child(0) as ZOMBIE
	var left := zombies.get_child(1) as ZOMBIE
	var right := zombies.get_child(2) as ZOMBIE
	follower.set_physics_process(false)
	var width := 0.4
	var touching_distance := follower._live_capsule.radius + left._live_capsule.radius
	var depth := -3.0 + sqrt(touching_distance * touching_distance - width * width) + 0.006
	# Hold both blockers in place with two side contacts in the same slide result.
	follower.position = Vector3(0.0, 0.00094, -3.0)
	left.position = Vector3(-width, 0.00094, depth)
	right.position = Vector3(width, 0.00094, depth)
	await physics_frame
	await physics_frame
	follower.velocity = Vector3(0.0, -3.0, 3.0)
	follower.move_and_slide()
	var native_peers: Array[ZOMBIE] = []
	var first_contacts: Array[ZOMBIE] = []
	for i in follower.get_slide_collision_count():
		var slide := follower.get_slide_collision(i)
		for contact in slide.get_collision_count():
			var peer := slide.get_collider(contact) as ZOMBIE
			if peer == null:
				continue
			if not native_peers.has(peer):
				native_peers.append(peer)
			if contact == 0 and not first_contacts.has(peer):
				first_contacts.append(peer)
	if not follower.is_on_floor() or not follower.is_on_wall() \
			or native_peers.size() != 2 or first_contacts.size() > 1:
		failures.append("The compound fixture must expose a peer outside contact zero (baby: %s)" % baby)
		print("LAB_COMPOUND_BLOCKER fixture=false baby=", baby, " peers=", native_peers.size(), " first=", first_contacts.size())
		lab.free()
		await physics_frame
		return

	var release := right if first_contacts.has(left) else left
	var destination: Vector3 = lab.player.global_position
	follower._blocked_walk = true
	follower._update_walk_blocker(destination)
	var tracked_ids := [follower._blocking_zombie_id, follower._blocking_peer_id]
	var tracked := tracked_ids.has(left.get_instance_id()) and tracked_ids.has(right.get_instance_id())
	var peer_stride := maxi(1, roundi(Engine.physics_ticks_per_second / ZOMBIE.PACKED_WALK_RETRY_HZ))
	var wall_stride := maxi(1, roundi(Engine.physics_ticks_per_second / ZOMBIE.BLOCKED_CHASE_RETRY_HZ))
	if Engine.get_physics_frames() % peer_stride == follower._crowd_slot % peer_stride \
			or Engine.get_physics_frames() % wall_stride == follower._crowd_slot % wall_stride:
		await physics_frame
	var waited := follower._wait_for_walk_retry(destination)
	var release_start := release.global_position
	for peer in [left, right]:
		check_queue_collider(follower, peer, destination)
		# A body may keep an unrelated layer after it leaves the living layer.
		var original_layer: int = peer.collision_layer
		peer.collision_layer = ZOMBIE.CORPSE_COLLISION_LAYER
		if follower._wait_for_walk_retry(destination):
			failures.append("Either peer leaving the living layer should release the pair immediately")
		peer.collision_layer = original_layer
	release.global_position.x += signf(release.global_position.x) * 3.0
	var woke := not follower._wait_for_walk_retry(destination)
	if not tracked or not waited or not woke:
		failures.append("Moving the secondary peer in a compound contact must wake an off-schedule retry (baby: %s)" % baby)
	# The slide still owns the old object IDs if a peer disappears before
	# the contact list is read again. Keep the survivor, in either order.
	var survivor := left if release == right else right
	# A detached body is still a valid instance until it is freed. Check
	# before reading the slide again, with its old contact position restored.
	release.global_position = release_start
	if not follower._wait_for_walk_retry(destination):
		failures.append("Restored pair should still be waiting before detachment")
	# Editing a shared shape in place keeps the resource identity and root pose.
	var capsule: CapsuleShape3D = release._live_capsule
	var radius := capsule.radius
	var height := capsule.height
	capsule.radius = radius * 0.75
	if follower._wait_for_walk_retry(destination):
		failures.append("A narrower blocker must release the cached contact")
	capsule.radius = radius
	capsule.height = height + 0.1
	if follower._wait_for_walk_retry(destination):
		failures.append("A resized blocker must release the cached contact")
	capsule.height = height
	if not follower._wait_for_walk_retry(destination):
		failures.append("Restored dimensions should permit deferral")
	zombies.remove_child(release)
	if follower._wait_for_walk_retry(destination):
		failures.append("A detached blocker must wake the follower before being freed")
	release.free()
	follower._update_walk_blocker(destination)
	if follower._blocking_zombie_id != survivor.get_instance_id() or follower._blocking_peer_id != 0 \
			or not follower._other_walk_blockers.is_empty() or follower._repeated_blocking_pair:
		failures.append("A stale contact ID must leave just the surviving blocker (baby: %s)" % baby)
	print("LAB_COMPOUND_BLOCKER baby=", baby, " tracked=", tracked, " waited=", waited, " woke=", woke)
	lab.free()
	await physics_frame

func check_packed_blocker_release(baby: bool) -> void:
	var lab := LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	lab.player.set_physics_process(false)
	var group := lab.get_node("Zombies")
	var actors: Array[ZOMBIE] = []
	# Three distinct side contacts at the same radius. The peers do not
	# overlap one another and their order in the native result is immaterial.
	var origin := Vector3(0.0, 0.00094, -3.0)
	for i in 4:
		if not group.spawn(lab.player, Basis.IDENTITY, lab.get_node("CombatEffects"), true, baby):
			failures.append("Could not spawn the packed contact fixture")
			lab.free()
			return
		var actor := group.get_child(i) as ZOMBIE
		actor.set_physics_process(false)
		actor.position = origin + Vector3.RIGHT * (2.0 * i)
		actors.append(actor)
	await physics_frame
	await physics_frame
	var follower := actors.pop_front() as ZOMBIE
	follower.velocity = Vector3.DOWN
	follower.move_and_slide()
	var contacts := {}
	# Apply a short forward pressure until all three peers are part of the
	# same native slide. A solver may report only the first pair initially.
	for step in 6:
		follower.position = origin
		for i in actors.size():
			var direction := Vector3.BACK.rotated(Vector3.UP, deg_to_rad(65.0 * (i - 1)))
			actors[i].position = origin + direction * (2.0 * follower._live_capsule.radius) + Vector3.FORWARD * (0.001 * step)
		await physics_frame
		await physics_frame
		follower.velocity = Vector3(0.0, -3.0, 3.0)
		follower.move_and_slide()
		contacts.clear()
		for i in follower.get_slide_collision_count():
			var slide := follower.get_slide_collision(i)
			for j in slide.get_collision_count():
				var other := slide.get_collider(j) as ZOMBIE
				if other != null:
					contacts[other] = true
		if contacts.size() == 3 and follower.is_on_floor() and follower.is_on_wall():
			break
	if not follower.is_on_floor() or not follower.is_on_wall() or contacts.size() != 3:
		failures.append("Expected three distinct peers in a grounded slide (baby %s)" % baby)
		lab.free()
		return
	var destination: Vector3 = lab.player.global_position
	follower._blocked_walk = true
	follower._update_walk_blocker(destination)
	# Simulate a preceding single contact with the same primary blocker.
	follower._other_walk_blockers.clear()
	follower._update_walk_blocker(destination)
	if follower._packed_repeats != 0:
		failures.append("Expanding a single contact into a pack must start a fresh retry history")
	follower._update_walk_blocker(destination)
	# Pick a tick between scheduled retries and move each peer in isolation.
	follower._crowd_slot = Engine.get_physics_frames() + 1
	var waited := follower._wait_for_walk_retry(destination)
	var releases := 0
	var disabled := 0
	for peer in actors:
		var start := peer.global_position
		check_queue_collider(follower, peer, destination)
		peer.global_position += Vector3.RIGHT * 0.005
		waited = waited and follower._wait_for_walk_retry(destination)
		peer.global_position = start + Vector3.RIGHT
		if not follower._wait_for_walk_retry(destination):
			releases += 1
		peer.global_position = start
		var original_layer := peer.collision_layer
		peer.collision_layer = 0
		if not follower._wait_for_walk_retry(destination):
			disabled += 1
		peer.collision_layer = ZOMBIE.CORPSE_COLLISION_LAYER
		if follower._wait_for_walk_retry(destination):
			failures.append("A packed contact on the corpse layer must release the follower")
		peer.collision_layer = original_layer
	var stride := maxi(1, roundi(Engine.physics_ticks_per_second / ZOMBIE.PACKED_WALK_RETRY_HZ))
	follower._crowd_slot = Engine.get_physics_frames() + stride
	var scheduled := not follower._wait_for_walk_retry(destination)
	if not waited or not scheduled or releases != actors.size() or disabled != actors.size():
		failures.append("A packed group must wake for each moving peer and keep its normal retry interval")
	follower._update_walk_blocker(destination)
	if not follower._wait_for_walk_retry(destination) or follower._wait_for_walk_retry(destination + Vector3.RIGHT):
		failures.append("A stable pack must defer one retry but immediately follow a changed destination")
	for peer in actors:
		var original := peer.global_position
		peer.global_position += Vector3.RIGHT
		if follower._wait_for_walk_retry(destination):
			failures.append("A moving peer must release the stable pack immediately")
		peer.global_position = original
		var layer := peer.collision_layer
		peer.collision_layer = 0
		if follower._wait_for_walk_retry(destination):
			failures.append("A defeated peer must release the stable pack immediately")
		peer.collision_layer = layer
	follower._crowd_slot = Engine.get_physics_frames() + 2 * stride
	if follower._wait_for_walk_retry(destination):
		failures.append("A stable pack must still retry on its next staggered slot")
	# Re-read the same compound result as peers die in the same physics
	# tick. A repeated contact must not occupy both slots of the pair.
	var first := instance_from_id(follower._blocking_zombie_id) as ZOMBIE
	if first == null:
		failures.append("The pack must still have a primary contact")
	else:
		first.collision_layer = 0
		follower._update_walk_blocker(destination)
		var remaining := [follower._blocking_zombie_id, follower._blocking_peer_id]
		for peer in actors:
			if remaining.has(peer.get_instance_id()) != (peer != first):
				failures.append("The pair must contain each remaining peer exactly once")
		if not follower._other_walk_blockers.is_empty() or follower._packed_repeats != 0:
			failures.append("Shrinking a pack into a pair must clear the previous pack's retry history")
		first.collision_layer = ZOMBIE.LIVING_ZOMBIE_LAYER
		follower._update_walk_blocker(destination)
		follower._crowd_slot = Engine.get_physics_frames() + 1
		if follower._other_walk_blockers.is_empty() or not follower._wait_for_walk_retry(destination):
			failures.append("The restored pack must be holding before a secondary peer is freed")
		else:
			var extra := instance_from_id(follower._other_walk_blockers.keys()[0]) as ZOMBIE
			extra.free()
			if follower._wait_for_walk_retry(destination):
				failures.append("A freed secondary peer must wake the packed follower immediately")
	print("PACKED_BLOCKER baby=", baby, " waited=", waited, " releases=", releases, " disabled=", disabled, " scheduled=", scheduled)
	lab.free()
	await physics_frame

func check_compound_detour() -> void:
	var lab := LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	lab.player.set_physics_process(false)
	lab.player.position = Vector3(0.0, 0.02, 0.30)
	var group := spawn_detour_group(lab, 100)
	if group == null:
		lab.free()
		return
	var follower := group.get_child(0) as ZOMBIE
	var left := group.get_child(1) as ZOMBIE
	var right := group.get_child(2) as ZOMBIE
	var wall := add_wall(lab, Vector3(0.0, 0.35, 9.0), Vector3(0.18, 0.7, 0.82), 0.0)
	follower.set_physics_process(false)
	var gap := 0.44
	var touching := follower._live_capsule.radius + right._live_capsule.radius
	var depth := -3.0 + sqrt(touching * touching - gap * gap) + 0.006
	left.position = Vector3(-gap, 0.00094, depth)
	right.position = Vector3(gap, 0.00094, depth)
	# Break the equal-distance tie by a fraction of the contact margin.
	# Otherwise the solver can return the right peer twice and omit the left.
	follower.position = Vector3(0.0002, 0.00094, -3.0)
	wall.position = Vector3(0.84, 0.35, -3.4)
	for body: CollisionObject3D in [wall, left, right, follower]:
		PhysicsServer3D.body_set_state(body.get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, body.global_transform)
	follower._target_aggressive = true
	follower._target_visible = true
	follower._last_seen_position = lab.player.global_position
	follower.animation.play(ZOMBIE.IDLE, 0.0)
	follower.animation.advance(0.0)
	await physics_frame
	await physics_frame
	while Engine.get_physics_frames() % 8 != 0:
		await physics_frame
	follower.velocity = Vector3(0.0, -10.0, follower._chase_speed)
	follower.move_and_slide()
	await physics_frame
	follower.velocity = Vector3(0.0, -10.0, follower._chase_speed)
	follower.move_and_slide()
	var primary_peer := false
	var secondary_peer := false
	for i in follower.get_slide_collision_count():
		var slide := follower.get_slide_collision(i)
		primary_peer = primary_peer or slide.get_collider(0) == left
		for contact in range(1, slide.get_collision_count()):
			secondary_peer = secondary_peer or slide.get_collider(contact) == left
	if primary_peer or not secondary_peer:
		failures.append("The left blocker must be present exclusively in secondary contacts")
	var offset: Vector3 = (lab.player.global_position - follower.global_position).slide(Vector3.UP)
	follower._chase_stalled_seconds = ZOMBIE.LAB_WALL_STALL_TIME
	var escape := follower._chase_detour_velocity(offset, offset.length(), follower._melee_approach,
		1.0 / Engine.physics_ticks_per_second, true)
	if escape.x >= -0.6:
		failures.append("The secondary peer must provide the clear left route in this slide result")
	follower._clear_chase_detour()
	follower._partial_detour_origin = Vector3.INF
	var hits: Array[int] = []
	follower.melee_hit.connect(func(amount: int): hits.append(amount))
	follower.set_physics_process(true)
	var first_usable_detour := -1
	var hit_tick := -1
	for tick in 250:
		await physics_frame
		if first_usable_detour < 0 and follower._chase_detour.is_finite() and follower._chase_detour.x < -0.6:
			first_usable_detour = tick
		if not hits.is_empty():
			hit_tick = tick
			break
	if first_usable_detour < 0 or first_usable_detour > 30 or hits != [ZOMBIE.MELEE_DAMAGE]:
		failures.append("The chaser must use the compound contact to escape and hit the player")
	print("LAB_COMPOUND_ESCAPE secondary=", secondary_peer, " escape=", escape,
		" detour=", first_usable_detour, " hit=", hit_tick, " damage=", hits)
	lab.free()
	await physics_frame

func check_mixed_blocker_escape(baby: bool, occluded := false) -> void:
	var lab := LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	lab.set_process(false)
	lab._set_combat_audio(false)
	lab.player.set_physics_process(false)
	var last_sighting := Vector3(0.0, 0.02, 0.30)
	lab.player.position = last_sighting
	if occluded:
		lab.player.position.z = 3.0
		add_wall(lab, Vector3(0.0, 1.25, 1.55), Vector3(4.0, 2.5, 0.25), 0.0)
	var group := spawn_detour_group(lab, 100, baby)
	if group == null:
		lab.free()
		return

	var chaser := group.get_child(0) as ZOMBIE
	var peer := group.get_child(1) as ZOMBIE
	chaser.set_physics_process(false)
	var start := Vector3(0.0, 0.00094, -3.0)
	var wall := add_wall(lab, Vector3(0.0, 0.20, 9.0), Vector3(1.0, 0.40, 0.20), 0.0)
	var wings := [
		add_wall(lab, Vector3(-1.0, 0.20, -3.15), Vector3(0.18, 0.40, 0.75), 0.0),
		add_wall(lab, Vector3(1.0, 0.20, -3.15), Vector3(0.18, 0.40, 0.75), 0.0),
	]
	var wall_shape := wall.get_child(0).shape as BoxShape3D
	var wall_yaw := deg_to_rad(30.0 if baby else 18.0)
	var into_wall := Vector3(sin(wall_yaw), 0.0, cos(wall_yaw))
	var wall_tangent := into_wall.cross(Vector3.UP)
	var wing_gap := 0.65 if baby else 0.92
	var contacts: Array[int] = []
	chaser.melee_hit.connect(func(amount: int): contacts.append(amount))
	# Make the narrow change after the actor has already cleared the control layout.
	for trial in range(1 if occluded else 0, 2):
		for i in wings.size():
			var wing: PhysicsBody3D = wings[i]
			wing.position.x = -wing_gap if i == 0 else wing_gap
			PhysicsServer3D.body_set_state(wing.get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, wing.global_transform)
		wall_shape.size.x = 0.80
		var wall_gap := 0.02 if baby and trial == 1 else 0.01
		wall.position = start + into_wall * (chaser._live_capsule.radius + 0.1 + wall_gap) - wall_tangent * 0.30
		wall.position.y = 0.20
		wall.rotation.y = wall_yaw
		var peer_angle := deg_to_rad(38.0 if not baby and trial == 1 else 28.0)
		var into_peer := Vector3(-sin(peer_angle), 0.0, cos(peer_angle))
		peer.position = start + into_peer * (chaser._live_capsule.radius + peer._live_capsule.radius + 0.006)
		chaser.position = start
		for body: PhysicsBody3D in [wall, peer, chaser]:
			PhysicsServer3D.body_set_state(body.get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, body.global_transform)
		chaser._clear_chase_detour()
		chaser._partial_detour_origin = Vector3.INF
		chaser._target_aggressive = true
		chaser._target_visible = not occluded
		chaser._last_seen_position = last_sighting
		chaser._sight_state_seconds = 0.0
		chaser._attack_cooldown = 0.0
		chaser._blocked_walk = false
		chaser._blocking_zombie_id = 0
		chaser._blocking_peer_id = 0
		chaser._repeated_blocking_pair = false
		chaser._skipped_blocked_step = false
		chaser.rotation.y = 0.0
		chaser.animation.play(chaser._living_clip(ZOMBIE.IDLE), 0.0)
		chaser.animation.advance(0.0)
		await physics_frame
		await physics_frame
		while Engine.get_physics_frames() % 8 != 0:
			await physics_frame

		chaser.velocity = Vector3(0.0, -3.0, chaser._chase_speed)
		chaser.move_and_slide()
		var touches_peer := false
		var touches_wall := false
		for index in chaser.get_slide_collision_count():
			var collision := chaser.get_slide_collision(index)
			for contact in collision.get_collision_count():
				touches_peer = touches_peer or collision.get_collider(contact) == peer
				touches_wall = touches_wall or collision.get_collider(contact) == wall
		if not touches_peer or not touches_wall or chaser._clear_sight_to(lab.player.global_position) == occluded:
			failures.append("The mixed-blocker fixture must touch both blockers and establish the requested sight")

		contacts.clear()
		lab.player_health = 10000
		chaser.set_physics_process(true)
		if occluded:
			await check_occluded_mixed_route(chaser, last_sighting, contacts)
			break
		var retreated := false
		var hit_tick := -1
		for tick in 300:
			await physics_frame
			retreated = retreated or chaser.global_position.z < start.z - 0.35
			if not contacts.is_empty():
				hit_tick = tick
				break
		chaser.set_physics_process(false)
		var damage := ZOMBIE.BABY_MELEE_DAMAGE if baby else ZOMBIE.MELEE_DAMAGE
		if not retreated or contacts != [damage]:
			failures.append("A chaser must use the wall flank when a peer blocks its first route")
		print("LAB_MIXED_BLOCKER_ESCAPE baby=", baby, " trial=", trial, " both=", touches_peer and touches_wall,
			" retreat=", retreated, " hit=", hit_tick, " damage=", contacts)
	lab.free()
	await physics_frame

func check_occluded_mixed_route(chaser: ZOMBIE, last_sighting: Vector3, contacts: Array[int]) -> void:
	var first_leg := INF
	var nearest := INF
	var remembered := true
	var duration := roundi(2.0 * Engine.physics_ticks_per_second)
	for tick in duration:
		await physics_frame
		if is_inf(first_leg) and chaser._chase_detour.is_finite():
			first_leg = chaser.global_position.distance_to(chaser._chase_detour)
		if chaser._target_aggressive:
			nearest = minf(nearest, chaser.global_position.distance_to(last_sighting))
			remembered = remembered and not chaser._target_visible and chaser._last_seen_position == last_sighting
	for tick in 3:
		await physics_frame
	if not remembered or not contacts.is_empty() or chaser._target_aggressive:
		failures.append("A wall flank must follow the last sighting and retain the sight-loss deadline")
	if not is_finite(first_leg) or (chaser.is_baby and nearest > 0.24):
		failures.append("The wall must offer a second flank and let the baby reach the last sighting")
	print("LAB_MIXED_BLOCKER_OCCLUDED baby=", chaser.is_baby, " first_leg_m=", first_leg,
		" nearest_m=", nearest, " remembered=", remembered, " aggressive=", chaser._target_aggressive, " damage=", contacts)

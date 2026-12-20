extends "res://tests/test_mechanic_lab_zombie_detour.gd"

func run() -> void:
	if "--pursuit-rates" in OS.get_cmdline_user_args():
		var original_hz := Engine.physics_ticks_per_second
		for hz in [30, 60, 120]:
			Engine.physics_ticks_per_second = hz
			await physics_frame
			await check_offscreen_pursuit(false)
		Engine.physics_ticks_per_second = original_hz
		print("LAB_MD2_PURSUIT_RATES failures=", failures)
		quit(int(not failures.is_empty()))
		return
	if "--settled-alert" in OS.get_cmdline_user_args():
		await check_settled_alert(false)
		await check_settled_alert(true)
		print("LAB_SETTLED_END failures=", failures)
		quit(int(not failures.is_empty()))
		return
	if "--patrol-waypoint-arrival" in OS.get_cmdline_user_args():
		await check_patrol_waypoint_arrival()
		print("LAB_PATROL_WAYPOINT_ARRIVAL failures=", failures)
		quit(0 if failures.is_empty() else 1)
		return
	if "--post-defeat-patrol" in OS.get_cmdline_user_args():
		await check_post_defeat_patrol(false)
		await check_post_defeat_patrol(true)
		print("LAB_POST_DEFEAT_PATROL failures=", failures)
		quit(int(not failures.is_empty()))
		return
	if "--open-ground-turn" in OS.get_cmdline_user_args():
		await check_open_ground_turn(false)
		await check_open_ground_turn(true)
		print("LAB_OPEN_GROUND_TURN failures=", failures)
		quit(int(not failures.is_empty()))
		return
	await check_blocked_pose(ZOMBIE.CROWD_RETRY_MIN_ZOMBIES)
	await check_blocked_pose(3)
	await check_settled_alert(false)
	await check_settled_alert(true)
	await check_camera_and_patrol()
	await check_patrol_waypoint_arrival()
	await check_offscreen_pursuit(false)
	await check_offscreen_pursuit(true)
	await check_post_defeat_patrol(false)
	await check_post_defeat_patrol(true)
	await check_open_ground_turn(false)
	await check_open_ground_turn(true)
	await check_retreating_target(false)
	await check_retreating_target(true)
	await check_peer_pressure_pose(false)
	await check_peer_pressure_pose(true)
	await check_idle_floor_deferral_near_fixtures()
	await check_idle_contact_on_open_floor()
	await check_visible_crowd_rest()
	await check_resting_capsules()
	print("LAB_ZOMBIE_PRESENCE failures=", failures)
	quit(0 if failures.is_empty() else 1)

func check_resting_capsules() -> void:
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
	for actor: ZOMBIE in [baby, adult]:
		actor._sight_radius_squared = 0.0
		actor._roam_wait = 20.0
		actor.animation.play(actor._living_clip(ZOMBIE.IDLE), 0.0)
		actor.animation.advance(0.0)
		actor.set_physics_process(true)
	for i in 70:
		await physics_frame
	baby.set_physics_process(false)
	adult.set_physics_process(false)
	for actor: ZOMBIE in [baby, adult]:
		if actor._background_pose_tick():
			await physics_frame
		var point := actor.global_position
		var shape := actor._live_collision
		var mask := actor.collision_mask
		var ground := actor._corpse_floor.get_parent() as StaticBody3D
		var layer := ground.collision_layer
		if not actor._defer_idle_floor_check(point, Vector3.ZERO, true):
			failures.append("An isolated resting actor should reuse its floor")
		shape.disabled = true
		if actor._defer_idle_floor_check(point, Vector3.ZERO, true):
			failures.append("A disabled capsule cannot reuse its floor")
		shape.disabled = false
		actor.collision_mask = mask & ~ZOMBIE.LEVEL_COLLISION_MASK
		if actor._defer_idle_floor_check(point, Vector3.ZERO, true):
			failures.append("The actor mask must include ground")
		actor.collision_mask = mask
		ground.collision_layer = 0
		if actor._defer_idle_floor_check(point, Vector3.ZERO, true):
			failures.append("Ground removed from the collision layer is no longer support")
		ground.collision_layer = layer
		# The root is stationary, but the capsule moves into the other actor.
		var peer := baby if actor == adult else adult
		var local := shape.transform
		shape.global_position = peer.global_position + Vector3.LEFT * 0.40 + Vector3.UP * actor._body_height * 0.5
		await physics_frame
		await physics_frame
		if actor._background_pose_tick():
			await physics_frame
		if actor._defer_idle_floor_check(point, Vector3.ZERO, true):
			failures.append("A shifted collider must not be checked at the old root")
		actor._physics_process(actor.get_physics_process_delta_time())
		var moved := point.x - actor.global_position.x
		print("LAB_REST_CONTACT baby=", actor.is_baby, " resolved_m=", moved)
		if moved < 0.02:
			failures.append("Resolve a shifted collider in the current step")
		shape.transform = local
		actor.global_position = point
		await physics_frame
		await physics_frame
	lab.free()
	await physics_frame

func check_post_defeat_patrol(actions_stuff: bool) -> void:
	var lab := LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	lab._set_combat_audio(false)
	lab.player.set_physics_process(false)
	lab.camera.size = 4.5
	var group := lab.get_node("Zombies")
	group.set_actions_stuff_animation(actions_stuff)
	var actors: Array[ZOMBIE] = []
	for i in 8:
		if not group.spawn(lab.player, Basis.IDENTITY, lab.get_node("CombatEffects"), true, i % 2 == 1):
			failures.append("Could not spawn the post-defeat patrol fixture")
			lab.free()
			return
		var actor := group.get_child(i) as ZOMBIE
		var angle := TAU * i / 8.0
		actor.position = Vector3(cos(angle) * 7.5, 0.02, sin(angle) * 7.5)
		actor._roam_origin = actor.position
		actor.reset_physics_interpolation()
		actors.append(actor)
	for i in 105:
		await physics_frame
		if actors.all(func(actor): return actor._target_aggressive and actor.is_on_floor() \
				and actor.animation.current_animation in ZOMBIE.WALK_STEP_NOTIFIES):
			break
	if not actors.all(func(actor): return actor._target_aggressive and actor.animation.current_animation in ZOMBIE.WALK_STEP_NOTIFIES):
		failures.append("The whole patrol fixture should be chasing before defeat")
	lab._on_player_hit(lab.player_health)
	await physics_frame
	if not lab.player.is_dead or actors.any(func(actor): return actor._target_aggressive or actor._target_visible):
		failures.append("The chasing zombies should drop their target when the player is defeated")
	var scheduled: Array[int] = []
	for actor in actors:
		var ticks := roundi(actor._roam_wait * Engine.physics_ticks_per_second)
		if not scheduled.has(ticks):
			scheduled.append(ticks)
	var starts: Dictionary[ZOMBIE, int] = {}
	for tick in 135:
		if tick == 12:
			lab.camera.size = 30.0
		await physics_frame
		for actor in actors:
			if actor._roam_destination.is_finite() and not starts.has(actor):
				starts[actor] = tick
	var adult_starts: Dictionary[int, bool] = {}
	var baby_starts: Dictionary[int, bool] = {}
	for actor in starts:
		var by_age := baby_starts if actor.is_baby else adult_starts
		by_age[starts[actor]] = true
	scheduled.sort()
	if scheduled.size() < 5 or adult_starts.size() < 3 or baby_starts.size() < 3 or starts.size() != actors.size():
		failures.append("Both zombie sizes should resume patrol at varied times after defeat")
	print("LAB_POST_DEFEAT_PATROL actions_stuff=", actions_stuff,
		" pauses=", scheduled, " adult_starts=", adult_starts.keys(), " baby_starts=", baby_starts.keys(),
		" roaming=", starts.size())
	lab.free()
	await physics_frame


func check_patrol_waypoint_arrival() -> void:
	var lab := LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	lab._set_combat_audio(false)
	lab.player.set_physics_process(false)
	lab.player.position = Vector3(32, 0.02, 0)
	var group := lab.get_node("Zombies")
	var actors: Array[ZOMBIE] = []
	for i in 2:
		if not group.spawn(lab.player, Basis.IDENTITY, lab.get_node("CombatEffects"), true, i == 1):
			failures.append("Could not spawn the patrol arrival fixture")
			lab.free()
			return
		var actor := group.get_child(i) as ZOMBIE
		actor.position = Vector3(8, 0.02, -4.0 if i == 0 else 4.0)
		actor._roam_origin = actor.position
		actor._roam_wait = 30.0
		actor.reset_physics_interpolation()
		actors.append(actor)
	for tick in 90:
		await physics_frame
	var goals: Array[Vector3] = []
	for actor in actors:
		var offset := ZOMBIE.LAB_WAYPOINT_ARRIVAL + ZOMBIE.LAB_WAYPOINT_ROUNDING * 0.01
		var goal := actor.global_position + Vector3.RIGHT * offset
		var distance := goal.distance_to(actor.global_position)
		if not actor.is_on_floor() or actor._target_aggressive or distance <= ZOMBIE.LAB_WAYPOINT_ARRIVAL \
				or distance > ZOMBIE.LAB_WAYPOINT_ARRIVAL + ZOMBIE.LAB_WAYPOINT_ROUNDING:
			failures.append("The grounded patrol must start just beyond the exact arrival radius")
		actor._roam_destination = goal
		goals.append(goal)
	await physics_frame
	await physics_frame
	var pauses: Array[float] = []
	for actor in actors:
		if actor._roam_destination.is_finite() or actor._roam_wait < 0.75:
			failures.append("A patrol should complete its rounded waypoint and schedule its next pause")
		pauses.append(actor._roam_wait)
	var resumed: Array[bool] = [false, false]
	for tick in 145:
		await physics_frame
		for i in actors.size():
			var actor := actors[i]
			if actor._roam_destination.is_finite() and actor._roam_destination != goals[i] \
					and actor.animation.current_animation in ZOMBIE.WALK_STEP_NOTIFIES:
				resumed[i] = true
	if resumed != [true, true]:
		failures.append("Both zombie sizes should take a new patrol leg after the pause")
	print("LAB_PATROL_ROUNDING pauses=", pauses, " resumed=", resumed)
	lab.free()
	await physics_frame


func check_open_ground_turn(baby: bool) -> void:
	var lab := LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	var player: CharacterBody3D = lab.player
	player.set_physics_process(false)
	player.position = Vector3(0, 0.02, 4.0)
	lab.camera.size = 14.0
	var group := spawn_detour_group(lab, 1, baby)
	if group == null:
		lab.free()
		return
	group.set_actions_stuff_animation(true)
	var actor := group.get_child(0) as ZOMBIE
	actor.set_physics_process(false)
	actor.position = Vector3(0, 0.02, 0.0)
	actor.rotation.y = 0.0
	actor.animation.play(actor._living_clip(ZOMBIE.IDLE), 0.0)
	actor.animation.advance(0.0)
	for i in 10:
		await physics_frame
	actor._target_visible = true
	actor._target_aggressive = true
	actor._last_seen_position = player.position
	actor.set_physics_process(true)
	for i in 15:
		await physics_frame
	player.global_position = actor.global_position + Vector3(0.10, 0.0, -4.5)
	PhysicsServer3D.body_set_state(player.get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, player.global_transform)
	var phase := actor.animation.current_animation_position
	var pose := pursuit_bone_poses(actor)
	var turning := 0
	var held := 0
	for i in 10:
		await physics_frame
		var current_phase := actor.animation.current_animation_position
		var current_pose := pursuit_bone_poses(actor)
		var motion := actor.get_real_velocity().slide(Vector3.UP)
		if actor.is_on_floor() and not actor.is_on_wall() and motion.length_squared() > 1.0 \
				and motion.dot(actor.global_basis.z) < 0.0 and actor.animation.current_animation in ZOMBIE.WALK_STEP_NOTIFIES \
				and lab.camera.is_position_in_frustum(actor.combat_center()):
			turning += 1
			held += int(is_equal_approx(phase, current_phase) or current_pose == pose)
		phase = current_phase
		pose = current_pose
	if turning < 2 or held > 0:
		failures.append("The visible A&S stride should advance on an open ground reversal (baby=%s)" % baby)
	print("LAB_OPEN_GROUND_STRIDE baby=", baby, " turning_ticks=", turning, " held_ticks=", held)
	lab.free()
	await physics_frame

func check_retreating_target(baby: bool) -> void:
	var lab := LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	lab._set_combat_audio(false)
	var player: CharacterBody3D = lab.player
	player.set_physics_process(false)
	var group := spawn_detour_group(lab, ZOMBIE.CROWD_RETRY_MIN_ZOMBIES, baby)
	if group == null:
		lab.free()
		return
	group.set_actions_stuff_animation(true)
	var actor := group.get_child(0) as ZOMBIE
	# Let the physics server move the other spawn capsules out of the lane.
	actor.set_physics_process(false)
	await physics_frame
	await physics_frame
	actor.position = Vector3(0.0, 0.001, -actor._melee_approach)
	actor.rotation.y = 0.0
	actor._target_aggressive = true
	actor.animation.play(actor._living_clip(ZOMBIE.IDLE), 0.0)
	actor.animation.advance(0.0)
	actor._attack_cooldown = 1.0
	actor.set_physics_process(true)
	for tick in 6:
		await physics_frame
	var hz := Engine.physics_ticks_per_second
	var stride := maxi(1, roundi(hz / ZOMBIE.LAB_CROWD_SIGHT_HZ))
	actor._crowd_slot = Engine.get_physics_frames() % stride
	actor._attack_cooldown = 0.0
	# Stay outside the windup tolerance every tick, including at 120 Hz.
	var speed := maxf(7.0 if baby else 2.0, hz * (ZOMBIE.MELEE_RANGE_TOLERANCE + 0.0005))
	var step := speed / hz
	var stalls := 0
	for tick in 24:
		var before := actor.global_position.z
		player.global_position.z += step
		await physics_frame
		if absf(actor.global_position.z - before - step) > 0.001 \
				or actor.animation.current_animation not in ZOMBIE.WALK_STEP_NOTIFIES:
			stalls += 1
	if stalls or actor.telegraph_serial != 0:
		failures.append("Crowd pursuit must follow a retreating player continuously (baby=%s, uneven=%d)" % [baby, stalls])
	for tick in stride + 1:
		await physics_frame
	if actor.telegraph_serial != 1:
		failures.append("Stopping in range must still allow one windup (baby=%s)" % baby)
	print("LAB_CLOSE_RETREAT baby=", baby, " uneven=", stalls, " windups=", actor.telegraph_serial)
	lab.free()
	await physics_frame

func check_peer_pressure_pose(baby: bool) -> void:
	var lab := LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	lab.player.set_physics_process(false)
	lab.player.position = Vector3(0.0, 0.02, 1.2)
	lab.camera.size = 13.0
	var group := spawn_detour_group(lab, 3, baby)
	if group == null:
		lab.free()
		return
	group.set_actions_stuff_animation(true)
	var actor := group.get_child(0) as ZOMBIE
	var peer := group.get_child(1) as ZOMBIE
	actor.set_physics_process(false)
	actor.global_position = Vector3(0.0, 0.02, -3.6)
	actor.global_rotation = Vector3.ZERO
	var spacing := actor.contact_capsule_dimensions().x + peer.contact_capsule_dimensions().x + 0.014
	peer.global_position = actor.global_position + Vector3.BACK * spacing
	for side in [-1.0, 1.0]:
		add_wall(lab, Vector3(side * 0.67, 0.23, -2.9), Vector3(0.18, 0.46, 5.2), 0.0)
	actor.animation.play(actor._living_clip(ZOMBIE.IDLE), 0.0)
	actor.animation.advance(0.0)
	for i in 6:
		await physics_frame
	actor._target_visible = true
	actor._target_aggressive = true
	actor._last_seen_position = lab.player.global_position
	actor.set_physics_process(true)
	for i in 65:
		await physics_frame
		if actor._standing_while_blocked:
			break
	var initial_alert := actor._standing_while_blocked
	# A slow retreat exceeding the stride threshold can end in a stopped tick.
	var position := actor.global_position
	actor._stalled_gait_anchor = Vector2(position.x, position.z + 0.04)
	actor._skipped_blocked_step = false
	actor._update_stalled_gait(1.0 / Engine.physics_ticks_per_second, true, Vector3.BACK * 3.0)
	if not actor._standing_while_blocked:
		failures.append("Slow net retreat must not restart pursuit (baby=%s)" % baby)
	var start := actor.global_position
	var pushed_ticks := 0
	var alert_ticks := 0
	var phase := actor.animation.current_animation_position
	for i in 9:
		peer.global_position.z -= 0.058
		PhysicsServer3D.body_set_state(peer.get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, peer.global_transform)
		await physics_frame
		var next_phase := actor.animation.current_animation_position
		if actor.is_on_floor() and actor.is_on_wall() and actor.get_real_velocity().z < -0.5:
			pushed_ticks += 1
			alert_ticks += int(actor._standing_while_blocked and actor._living_state(actor.animation.current_animation) == ZOMBIE.IDLE
				and not is_equal_approx(phase, next_phase) and lab.camera.is_position_in_frustum(actor.combat_center()))
		phase = next_phase
	var retreat := start.z - actor.global_position.z
	if not initial_alert or pushed_ticks < 6 or retreat < 0.3 or alert_ticks != pushed_ticks:
		failures.append("Peer pressure must not restart the visible gait while the actor is pushed back (baby=%s)" % baby)
	var stayed_alert := true
	for i in 6:
		await physics_frame
		stayed_alert = stayed_alert and actor._standing_while_blocked
	if not stayed_alert:
		failures.append("A peer that stops moving but still blocks the route should not restart the gait (baby=%s)" % baby)
	peer.global_position.x += 7.0
	PhysicsServer3D.body_set_state(peer.get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, peer.global_transform)
	var resumed := false
	for i in 4:
		await physics_frame
		resumed = resumed or actor.get_real_velocity().z > 0.5 and actor.animation.current_animation in ZOMBIE.WALK_STEP_NOTIFIES
	if not resumed:
		failures.append("A real step must immediately resume the gait when the peer leaves (baby=%s)" % baby)
	print("LAB_PEER_PRESSURE baby=", baby, " pushed_ticks=", pushed_ticks, " alert_ticks=", alert_ticks,
		" retreat_m=", retreat, " resumed=", resumed)
	lab.free()
	await physics_frame

func check_settled_alert(baby: bool) -> void:
	var lab := LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	lab._set_combat_audio(false)
	var group := spawn_detour_group(lab, 1, baby)
	if group == null or not group.spawn(lab.player, Basis.IDENTITY, lab.get_node("CombatEffects"), true, baby):
		failures.append("Missing alert comparison actors")
		lab.free()
		return
	group.set_actions_stuff_animation(true)
	var actor := group.get_child(0) as ZOMBIE
	var reference := group.get_child(1) as ZOMBIE
	# Establish real ground support for the ticks that retry movement.
	actor.set_physics_process(false)
	reference.set_physics_process(false)
	await physics_frame
	actor.velocity = Vector3.DOWN * 3.0
	actor.move_and_slide()
	actor.velocity = Vector3.ZERO
	actor.move_and_slide()
	if not actor.is_on_floor():
		failures.append("The waiting actor must be planted before comparison")
		lab.free()
		return
	var full := actor.animation.get_animation(ZOMBIE.ActionsStuff.ALERT)
	var settled := actor.animation.get_animation(ZOMBIE.ActionsStuff.ALERT_SETTLED)
	if full == null or settled == null or settled.get_track_count() >= full.get_track_count():
		failures.append("No constant bones omitted in the settled alert")
		lab.free()
		return
	# Tiny errors in key times can change a death impulse and then the
	# contact order of the entire crowd. Compare native keys exactly.
	for track in full.get_track_count():
		var path := full.track_get_path(track)
		var count := full.track_get_key_count(track)
		var other := settled.find_track(path, full.track_get_type(track))
		if other < 0 and count == 1:
			continue
		if other < 0 or settled.track_get_key_count(other) != count:
			failures.append("Lost animated keys on %s" % path)
			continue
		for key in count:
			if full.track_get_key_time(track, key) != settled.track_get_key_time(other, key) \
					or full.track_get_key_value(track, key) != settled.track_get_key_value(other, key):
				failures.append("Settled alert changed key %d on %s" % [key, path])
				break
	# Start from a native pose with unrelated face and scale keys. Compare
	# every local pose through the blend, loop boundary and interruptions.
	var peak_error := 0.0
	var peak_phase_error := 0.0
	for next in [ZOMBIE.ActionsStuff.MOVE, ZOMBIE.IDLE, ZOMBIE.ActionsStuff.ATTACK, ZOMBIE.ActionsStuff.STAGGER, &""]:
		for member: ZOMBIE in [actor, reference]:
			member.animation.stop()
			member.animation.play(ZOMBIE.STAGGER, 0.0)
			member.animation.seek(0.1, true)
			member._target_aggressive = true
			member._standing_while_blocked = true
			member._skipped_blocked_step = true
			member._play_loop(ZOMBIE.IDLE)
			member.animation.seek(full.length - 0.65)
		var fatal: bool = next == &""
		var crowd: bool = next != ZOMBIE.ActionsStuff.STAGGER
		var samples := actor.ragdoll.sample_count
		actor._gait_requested = true
		for frame in (70 if fatal else 85):
			if frame < 70:
				# Compare continuous, alternating and fully deferred retries.
				actor._skipped_blocked_step = crowd and (fatal or (next != ZOMBIE.IDLE and frame % 2 != 0))
				actor._advance_live_pose(1.0 / 60.0, Vector3.FORWARD, true, crowd, true, false)
				if frame == 17 and actor.animation.current_animation != ZOMBIE.ActionsStuff.ALERT_SETTLED:
					failures.append("A retry without movement must count toward the settled alert")
				if frame == 69 and actor.ragdoll.sample_count != samples + 70:
					failures.append("Keep one ragdoll sample per planted tick")
				if frame == 69 and actor.animation.current_animation != ZOMBIE.ActionsStuff.ALERT_SETTLED:
					failures.append("A long wait must reach the settled alert")
			else:
				if frame == 70:
					actor._play_transition(next, 0.13)
					reference.animation.play(next, 0.13)
				actor.animation.advance(1.0 / 60.0)
			reference.animation.advance(1.0 / 60.0)
			if fatal and frame >= 68:
				reference.ragdoll.sample(1.0 / 60.0)
			peak_phase_error = maxf(peak_phase_error, absf(actor.animation.current_animation_position
				- reference.animation.current_animation_position))
			var rig := actor.ragdoll.skeleton
			for bone in rig.get_bone_count():
				var a := rig.get_bone_pose(bone)
				var b := reference.ragdoll.skeleton.get_bone_pose(bone)
				peak_error = maxf(peak_error, a.origin.distance_to(b.origin))
				for axis in 3:
					peak_error = maxf(peak_error, a.basis[axis].distance_to(b.basis[axis]))
		if fatal:
			actor.take_hit(actor.health, Vector3.FORWARD)
			actor.ragdoll.prepare_handoff_samples(1.0 / 60.0, true)
			# Compare the two samples which seed the six bodies' velocities,
			# correcting for the different spawn locations of the two actors.
			var relative := actor.global_transform * reference.global_transform.affine_inverse()
			for part in actor.ragdoll.bodies:
				var before: Transform3D = relative * reference.ragdoll.previous[part]
				var after: Transform3D = relative * reference.ragdoll.current[part]
				if not before.is_equal_approx(actor.ragdoll.previous[part]) \
						or not after.is_equal_approx(actor.ragdoll.current[part]):
					failures.append("Settled alert changed the handoff for %s" % part)
	if peak_error != 0.0 or peak_phase_error != 0.0:
		failures.append("The settled alert changed a bone or the playback clock")
	print("LAB_SETTLED_ALERT baby=", baby, " tracks=", full.get_track_count(), "/", settled.get_track_count(),
		" peak_error=", peak_error, " phase_error=", peak_phase_error)
	lab.free()
	await physics_frame

func check_blocked_pose(member_count: int) -> void:
	var lab := LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	lab.player.set_physics_process(false)
	var zombies := spawn_detour_group(lab, member_count)
	if zombies == null:
		lab.free()
		return
	zombies.set_actions_stuff_animation(true)
	for x in [-1.06, 1.06]:
		add_wall(lab, Vector3(x, 0.35, -2.8), Vector3(0.2, 0.7, 5.2), 0.0)
	var follower := zombies.get_child(0) as ZOMBIE
	var left := zombies.get_child(1) as ZOMBIE
	var right := zombies.get_child(2) as ZOMBIE
	left.position = Vector3(-0.34, 0.02, -2.0)
	right.position = Vector3(0.34, 0.02, -2.0)
	follower.position = Vector3(0.0, 0.02, -3.8)
	follower.animation.play(follower._living_clip(ZOMBIE.IDLE))
	follower.animation.advance(0.0)
	lab.camera.size = 30.0
	var held_gait := 0
	var peak_held_gait := 0
	var saw_retry_wait := false
	var crowd := member_count >= ZOMBIE.CROWD_RETRY_MIN_ZOMBIES
	var last_clip := follower.animation.current_animation
	var last_phase := follower.animation.current_animation_position
	for tick in 112:
		await physics_frame
		var clip_now := follower.animation.current_animation
		var phase_now := follower.animation.current_animation_position
		var held := (follower._blocked_walk if crowd else follower.is_on_wall()) \
			and clip_now in ZOMBIE.WALK_STEP_NOTIFIES \
			and clip_now == last_clip and phase_now == last_phase
		saw_retry_wait = saw_retry_wait or (held and follower._skipped_blocked_step)
		held_gait = held_gait + 1 if held else 0
		peak_held_gait = maxi(peak_held_gait, held_gait)
		last_clip = clip_now
		last_phase = phase_now
	if (crowd and not saw_retry_wait) or peak_held_gait > (5 if crowd else 7):
		failures.append("A visibly blocked zombie should blend out of its stride with %d zombies" % member_count)
	var phase_before := follower.animation.current_animation_position
	var visible: bool = lab.camera.is_position_in_frustum(follower.combat_center())
	var before := follower.animation.current_animation
	var origin := follower.global_position
	for tick in 10:
		await physics_frame
	var phase_after := follower.animation.current_animation_position
	var pose_progress := absf(phase_after - phase_before)
	var stalled := follower.global_position.distance_to(origin) < 0.01
	if not visible or not stalled:
		failures.append("The blocked fixture must show a stationary zombie inside the wide camera")
	if follower._living_state(before) != ZOMBIE.IDLE or pose_progress < 0.05:
		failures.append("A visible zombie blocked by the crowd should keep playing a standing animation")
	if before != ZOMBIE.ActionsStuff.ALERT_SETTLED:
		failures.append("The planted alert must settle even below the crowd threshold")
	var release := left if follower._blocking_zombie_id == right.get_instance_id() else right
	release.global_position.x += signf(release.global_position.x) * 3.0
	PhysicsServer3D.body_set_state(release.get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, release.global_transform)
	var resumed_gait := false
	for tick in 12:
		await physics_frame
		resumed_gait = resumed_gait or follower.animation.current_animation in ZOMBIE.WALK_STEP_NOTIFIES
	var progress := follower.global_position.distance_to(origin)
	if not resumed_gait or progress < 0.10:
		failures.append("Opening a route should resume movement and locomotion quickly")
	print("LAB_BLOCKED_VISIBLE ", JSON.stringify({"population": member_count, "visible": visible, "stalled": stalled,
		"clip": before, "pose_progress": pose_progress, "resumed": resumed_gait, "movement_m": progress,
		"peak_held_gait_ticks": peak_held_gait}))
	lab.free()
	await physics_frame

func check_camera_and_patrol() -> void:
	var lab := LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	lab.player.set_physics_process(false)
	var zombies := spawn_detour_group(lab, 3, true)
	if zombies == null:
		lab.free()
		return
	zombies.set_actions_stuff_animation(true)
	var far_baby := zombies.get_child(0) as ZOMBIE
	var far_adult := zombies.get_child(1) as ZOMBIE
	var near_adult := zombies.get_child(2) as ZOMBIE
	var camera: Camera3D = lab.camera
	var across := camera.global_basis.x.slide(Vector3.UP).normalized()
	far_baby.position = across * 21.0 + Vector3.UP * 0.02
	far_adult.position = across * -22.0 + Vector3.UP * 0.02
	near_adult.position = across * 8.0 + Vector3.UP * 0.02
	for zombie in [far_baby, far_adult, near_adult]:
		zombie._roam_wait = 30.0
		zombie.animation.play(zombie._living_clip(ZOMBIE.IDLE))
		zombie.animation.advance(0.0)
		zombie.set_physics_process(true)
	camera.size = 4.5
	# Let their authored landing finish before measuring steady idle cadence.
	for tick in 75:
		await physics_frame
	var counts := [0, 0, 0]
	var tracked := [far_baby, far_adult, near_adult]
	for tick in 40:
		var before: Array = tracked.map(func(z: ZOMBIE): return z.animation.current_animation_position)
		await physics_frame
		for index in tracked.size():
			counts[index] += int(not is_equal_approx(tracked[index].animation.current_animation_position, before[index]))
	var hidden := not camera.is_position_in_frustum(far_adult.combat_center())
	if not hidden or counts[0] < 7 or counts[0] > 13 or counts[1] < 7 or counts[1] > 13 or counts[2] != 40:
		failures.append("Only distant actors outside the close camera should batch idle pose updates")
	for tick in 4:
		if far_adult._background_pose_seconds > 0.0:
			break
		await physics_frame
	var buffered := far_adult._background_pose_seconds
	var old_phase := far_adult.animation.current_animation_position
	var old_transform := far_adult.global_transform
	var old_health := far_adult.health
	var old_clip := far_adult.animation.current_animation
	camera.size = 30.0
	zombies.present_lab_zombie_poses()
	var visible := camera.is_position_in_frustum(far_adult.combat_center())
	var expected := fposmod(old_phase + buffered, far_adult.animation.current_animation_length)
	if not visible or buffered <= 0.0 or far_adult._background_pose_seconds != 0.0 \
			or not is_equal_approx(expected, far_adult.animation.current_animation_position) \
			or far_adult.global_transform != old_transform or far_adult.health != old_health \
			or far_adult.animation.current_animation != old_clip:
		failures.append("Zooming out should present the current pose without changing gameplay state")
	var wide_steps := 0
	for tick in 30:
		old_phase = far_adult.animation.current_animation_position
		await physics_frame
		wide_steps += int(not is_equal_approx(old_phase, far_adult.animation.current_animation_position))
	if wide_steps != 30:
		failures.append("A distant zombie in the wide camera must update its pose every physics tick")
	far_baby._reset_roam()
	far_adult._reset_roam()
	var varied_pause := not is_equal_approx(far_baby._roam_wait, far_adult._roam_wait)
	var traveled := [false, false]
	var origins := [far_baby.global_position, far_adult.global_position]
	for tick in 240:
		await physics_frame
		traveled[0] = traveled[0] or far_baby.global_position.distance_squared_to(origins[0]) > 0.09
		traveled[1] = traveled[1] or far_adult.global_position.distance_squared_to(origins[1]) > 0.09
	if not varied_pause or traveled.has(false):
		failures.append("Distant zombies should patrol after staggered standing pauses")
	# A projectile can hit a distant actor before the next background pose sample.
	camera.size = 4.5
	far_adult.position = across * -22.0 + Vector3.UP * 0.02
	far_adult._reset_roam()
	far_adult._roam_wait = 30.0
	for tick in 100:
		if far_adult._background_pose_seconds > 0.0:
			break
		await physics_frame
	var hit_buffer := far_adult._background_pose_seconds
	var health_before_hit := far_adult.health
	far_adult.take_hit(1, Vector3.FORWARD)
	var hit_applied := far_adult.health == health_before_hit - 1 \
		and far_adult._background_pose_seconds == 0.0 \
		and far_adult._living_state(far_adult.animation.current_animation) == ZOMBIE.STAGGER
	if hit_buffer <= 0.0 or not hit_applied:
		failures.append("An offscreen hit should advance the pending pose and react immediately")
	far_baby.position = across * 22.0 + Vector3.UP * 0.02
	PhysicsServer3D.body_set_state(far_baby.get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, far_baby.global_transform)
	far_baby._target_aggressive = false
	far_baby._target_visible = false
	far_baby._reset_roam()
	far_baby._roam_wait = 30.0
	far_baby.animation.play(far_baby._living_clip(ZOMBIE.IDLE), 0.0)
	far_baby.animation.advance(0.0)
	for tick in 100:
		if far_baby._background_sample_seconds > far_baby.get_physics_process_delta_time() * 1.5:
			break
		await physics_frame
	var baby_buffer := far_baby._background_pose_seconds
	var sample_age := far_baby._background_sample_seconds
	camera.size = 30.0
	zombies.present_lab_zombie_poses()
	var pose_presented := camera.is_position_in_frustum(far_baby.combat_center()) \
		and far_baby._background_pose_seconds == 0.0
	var baby_samples := far_baby.ragdoll.sample_count
	far_baby.take_hit(far_baby.health, Vector3.FORWARD)
	var up_to_date_handoff := baby_buffer > 0.0 and pose_presented \
		and far_baby.ragdoll.sample_count > baby_samples and far_baby.health == 0 \
		and sample_age > far_baby.get_physics_process_delta_time() * 1.5 \
		and is_equal_approx(far_baby.ragdoll.sample_delta, far_baby.get_physics_process_delta_time())
	if not up_to_date_handoff:
		failures.append("A lethal hit just after revealing the pose must capture the newly displayed skeleton")
	print("LAB_BACKGROUND_CAMERA ", JSON.stringify({"close_pose_steps": counts, "wide_pose_steps": wide_steps,
		"visible": visible, "flushed_seconds": buffered, "varied_pause": varied_pause, "patrolled": traveled,
		"hit_applied_offscreen": hit_applied, "fresh_death_handoff": up_to_date_handoff,
		"handoff_sample_seconds": far_baby.ragdoll.sample_delta}))
	lab.free()
	await physics_frame

func check_offscreen_pursuit(actions: bool) -> void:
	for baby in [false, true]:
		var wide := await replay_pursuit_pose(baby, actions, false)
		var narrow := await replay_pursuit_pose(baby, actions, true)
		if wide.is_empty() or narrow.is_empty():
			continue
		# At 30 Hz, baby footfalls and loop boundaries can fall between every
		# other 15 Hz pose tick. All of these must still be evaluated.
		var max_ratio := 0.85 if baby and Engine.physics_ticks_per_second == 30 else 0.75
		if not narrow.hidden or wide.steps != wide.ticks or narrow.steps >= narrow.ticks * max_ratio:
			failures.append("Only offscreen pursuit should defer source locomotion poses")
		if narrow.contacts != wide.contacts or narrow.contacts.is_empty() or narrow.points != wide.points:
			failures.append("Deferred pursuit should preserve footstep ticks and positions")
		var reference: Array[Transform3D] = wide.poses[narrow.reveal_tick]
		var matching_bones := true
		for bone in reference.size():
			matching_bones = matching_bones and reference[bone].is_equal_approx(narrow.revealed_pose[bone])
		if narrow.positions != wide.positions or not narrow.presented or not matching_bones:
			failures.append("Zooming out should reveal the current chase pose without changing the physics trajectory")
		if not narrow.hit_used_current_pose:
			failures.append("A lethal hit during deferred pursuit should sample the current pose immediately")
		print("LAB_PURSUIT_CAMERA ", JSON.stringify({"actions": actions, "baby": baby, "hz": Engine.physics_ticks_per_second,
			"narrow": narrow.steps, "wide": wide.steps,
			"contacts": narrow.contacts, "presented": narrow.presented, "hidden": narrow.hidden,
			"physics_matches": narrow.positions == wide.positions, "pose_matches": matching_bones,
			"hit_used_current_pose": narrow.hit_used_current_pose}))

func replay_pursuit_pose(baby: bool, actions: bool, narrow: bool) -> Dictionary:
	var lab := LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	lab._set_combat_audio(false)
	lab.player.set_physics_process(false)
	var group := spawn_detour_group(lab, 1, baby)
	if group == null:
		lab.free()
		return {}
	group.set_actions_stuff_animation(actions)
	var actor := group.get_child(0) as ZOMBIE
	var camera: Camera3D = lab.camera
	var heading := camera.global_basis.x.slide(Vector3.UP).normalized()
	camera.size = 4.5 if narrow else 30.0
	actor.global_position = lab.player.global_position - heading * (13.5 if baby else 8.75) + Vector3.UP * 0.02
	actor.rotation.y = atan2(heading.x, heading.z)
	var hz := Engine.physics_ticks_per_second
	var travel := heading * actor._chase_speed / float(hz)
	# Ground both fixtures before the adult can acquire its own target.
	for tick in roundi(0.1 * hz):
		await physics_frame
	# Keep the fixture camera on the input path independently of camera damping.
	lab.set_process(false)
	actor._target_aggressive = true
	actor._target_visible = true
	actor._last_seen_position = lab.player.global_position
	actor._play_gait()
	var phase_tick := Engine.get_physics_frames()
	var contacts: Array[int] = []
	var points := PackedVector3Array()
	# Include a complete adult MD2 loop. Ignore the later reveal and hit probes.
	var ticks := roundi(1.9 * hz)
	actor.step_audio.connect(func(point: Vector3):
		var tick := Engine.get_physics_frames() - phase_tick
		if tick <= ticks:
			contacts.append(tick)
			points.append(point)
	)
	var evaluations := 0
	var hidden := true
	var positions := PackedVector3Array()
	for tick in ticks:
		lab.player.global_position += travel
		camera.global_position += travel
		var before := actor.animation.current_animation_position
		await physics_frame
		evaluations += int(not is_equal_approx(before, actor.animation.current_animation_position))
		positions.append(actor.global_position)
		hidden = hidden and not camera.is_position_in_frustum(actor.combat_center())
	var presented := false
	var hit_used_current_pose := false
	var reveal_tick := 0
	var revealed_pose: Array[Transform3D] = []
	var poses: Array[Array] = []
	if narrow:
		for tick in 4:
			if actor._background_pose_seconds > 0.0:
				break
			lab.player.global_position += travel
			camera.global_position += travel
			await physics_frame
			reveal_tick += 1
		var pending := actor._background_pose_seconds
		var clip := actor.animation.current_animation
		var phase := actor.animation.current_animation_position
		var expected := fposmod(phase + pending, actor.animation.current_animation_length)
		var pose := actor.global_transform
		camera.size = 30.0
		group.present_lab_zombie_poses()
		revealed_pose = pursuit_bone_poses(actor)
		presented = pending > 0.0 and actor._background_pose_seconds == 0.0 \
			and camera.is_position_in_frustum(actor.combat_center()) and actor.global_transform == pose \
			and actor.animation.current_animation == clip \
			and is_equal_approx(actor.animation.current_animation_position, expected)
		camera.size = 4.5
		for tick in 6:
			lab.player.global_position += travel
			camera.global_position += travel
			await physics_frame
			if actor._background_pose_seconds > 0.0:
				break
		var sample_age := actor._background_sample_seconds
		var samples := actor.ragdoll.sample_count
		actor.take_hit(actor.health, Vector3.FORWARD)
		hit_used_current_pose = sample_age > 0.0 and actor._background_pose_seconds == 0.0 \
			and actor.ragdoll.sample_count > samples and actor.health == 0 \
			and is_equal_approx(actor.ragdoll.sample_delta, actor.get_physics_process_delta_time())
	else:
		poses.append(pursuit_bone_poses(actor))
		for tick in 4:
			lab.player.global_position += travel
			camera.global_position += travel
			await physics_frame
			poses.append(pursuit_bone_poses(actor))
	lab.free()
	await physics_frame
	return {"steps": evaluations, "ticks": ticks, "hidden": hidden, "positions": positions,
		"contacts": contacts, "points": points, "presented": presented, "hit_used_current_pose": hit_used_current_pose,
		"poses": poses, "revealed_pose": revealed_pose, "reveal_tick": reveal_tick}

func pursuit_bone_poses(actor: ZOMBIE) -> Array[Transform3D]:
	var skeleton := actor.ragdoll.skeleton
	var poses: Array[Transform3D] = []
	for bone in skeleton.get_bone_count():
		poses.append(skeleton.get_bone_pose(bone))
	return poses

func check_idle_floor_deferral_near_fixtures() -> void:
	var lab := LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	lab.player.set_physics_process(false)
	lab.camera.size = 4.5
	if not lab._select_arena_layout(2):
		failures.append("Could not place the corner walls for the idle collision test")
		lab.free()
		return
	var group := spawn_detour_group(lab, 2, true)
	if group == null:
		lab.free()
		return
	var baby := group.get_child(0) as ZOMBIE
	var adult := group.get_child(1) as ZOMBIE
	for zombie in [baby, adult]:
		zombie._roam_wait = 30.0
		zombie.animation.play(zombie._living_clip(ZOMBIE.IDLE), 0.0)
		zombie.animation.advance(0.0)
		zombie.set_physics_process(true)
	for tick in 80:
		await physics_frame
	var deferred := [0, 0]
	for tick in 12:
		for i in deferred.size():
			var zombie := group.get_child(i) as ZOMBIE
			if zombie._defer_idle_floor_check(zombie.global_position, Vector3.ZERO):
				deferred[i] += 1
		await physics_frame
	if deferred != [9, 9] or not baby._background_outside_view or not adult._background_outside_view:
		failures.append("Isolated adult and baby zombies should defer idle collision checks far from the corner walls")

	baby.set_physics_process(false)
	adult.set_physics_process(false)
	var start := baby.global_position
	var adult_pose := adult.global_transform
	adult.global_position = start + Vector3.RIGHT * 0.40
	await physics_frame
	await physics_frame
	while baby._background_pose_tick():
		await physics_frame
	var defers_near_peer := baby._defer_idle_floor_check(start, Vector3.ZERO)
	adult.global_transform = adult_pose
	await physics_frame
	await physics_frame
	while baby._background_pose_tick():
		await physics_frame

	var wall := lab.get_node("ArenaFixtures").get_child(0) as StaticBody3D
	var wall_pose := wall.global_transform
	var moved_wall := wall_pose
	moved_wall.origin = start + Vector3.UP * 0.7
	PhysicsServer3D.body_set_state(wall.get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, moved_wall)
	var defers_near_moved_wall := baby._defer_idle_floor_check(start, Vector3.ZERO)
	PhysicsServer3D.body_set_state(wall.get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, wall_pose)
	var defers_after_restore := baby._defer_idle_floor_check(start, Vector3.ZERO)
	add_wall(lab, Vector3(28.0, 0.5, 20.0), Vector3.ONE, 0.4)
	var defers_with_unknown_geometry := baby._defer_idle_floor_check(start, Vector3.ZERO)
	if defers_near_peer or defers_near_moved_wall or not defers_after_restore or defers_with_unknown_geometry:
		failures.append("A nearby peer, a moved wall, or unknown terrain should retain the native collision step")
	print("LAB_BACKGROUND_FLOOR ",
		JSON.stringify({"deferred": deferred, "peer": defers_near_peer, "wall": defers_near_moved_wall,
			"restored": defers_after_restore, "unknown": defers_with_unknown_geometry}))
	lab.free()
	await physics_frame

func check_visible_crowd_rest() -> void:
	var lab := LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	lab.player.set_physics_process(false)
	lab.camera.size = 30.0
	var group := spawn_detour_group(lab, ZOMBIE.CROWD_RETRY_MIN_ZOMBIES, true)
	if group == null:
		lab.free()
		return
	var baby := group.get_child(0) as ZOMBIE
	var adult := group.get_child(1) as ZOMBIE
	for actor: ZOMBIE in [baby, adult]:
		actor.position = Vector3(-2.0 if actor == baby else 2.0, 0.02, 2.0)
		actor._sight_radius_squared = 0.0
		actor._roam_wait = 20.0
		actor.animation.play(actor._living_clip(ZOMBIE.IDLE), 0.0)
		actor.animation.advance(0.0)
		actor.set_physics_process(true)
	for i in 80:
		await physics_frame
	for actor: ZOMBIE in [baby, adult]:
		if actor._background_outside_view or actor._idle_floor_query == null:
			failures.append("Visible resting crowds should use the guarded floor check")
		var initial := actor.global_position
		for i in 8:
			var previous := actor.animation.current_animation_position
			await physics_frame
			if not actor.is_on_floor() or not actor.global_position.is_equal_approx(initial) \
					or actor.animation.current_animation_position == previous:
				failures.append("Resting on level ground must keep the visible idle animation ticking")
				break
	# An overlap on an unscheduled tick must still trigger native depenetration.
	baby.set_physics_process(false)
	adult.set_physics_process(false)
	var before := baby.global_position
	adult.global_position = before + Vector3.RIGHT * 0.4
	await physics_frame
	await physics_frame
	while baby._background_pose_tick():
		await physics_frame
	baby._physics_process(baby.get_physics_process_delta_time())
	if before.x - baby.global_position.x < 0.02:
		failures.append("A visible resting zombie must resolve a new overlap immediately")
	adult.global_position = Vector3(2.0, 0.01, 2.0)
	adult._roam_destination = adult.global_position + Vector3.RIGHT
	adult.set_physics_process(true)
	var start := adult.global_position
	for i in 3:
		await physics_frame
	if adult.global_position.x <= start.x:
		failures.append("A new patrol must move a resting zombie without waiting for a floor retry")
	lab.free()
	await physics_frame

func check_idle_contact_on_open_floor() -> void:
	var lab := LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	lab.player.set_physics_process(false)
	lab.camera.size = 4.5
	var group := spawn_detour_group(lab, 2, true)
	if group == null:
		lab.free()
		return
	var baby := group.get_child(0) as ZOMBIE
	var adult := group.get_child(1) as ZOMBIE
	for zombie in [baby, adult]:
		zombie._roam_wait = 30.0
		zombie.animation.play(zombie._living_clip(ZOMBIE.IDLE), 0.0)
		zombie.animation.advance(0.0)
		zombie.set_physics_process(true)
	for tick in 80:
		await physics_frame
	baby.set_physics_process(false)
	adult.set_physics_process(false)
	var before := baby.global_position
	adult.global_position = before + Vector3.RIGHT * 0.40
	await physics_frame
	await physics_frame
	while baby._background_pose_tick():
		await physics_frame
	var deferred := baby._defer_idle_floor_check(before, Vector3.ZERO)
	baby._physics_process(baby.get_physics_process_delta_time())
	var recovered := before.x - baby.global_position.x
	if not baby._background_outside_view or not group.has_only_lab_floor(lab.get_node("Ground/Collision")):
		failures.append("The idle contact fixture requires an offscreen actor on the open floor")
	if deferred or recovered < 0.02:
		failures.append("An offscreen zombie must recover a peer overlap even in the open arena")
	print("LAB_OPEN_IDLE_CONTACT deferred=", deferred, " recovered_m=", recovered)
	lab.free()
	await physics_frame

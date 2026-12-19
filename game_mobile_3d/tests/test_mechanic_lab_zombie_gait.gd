extends SceneTree

const Lab := preload("res://scenes/dev/MechanicLab.tscn")
const Zombie := preload("res://scripts/mechanic_lab_zombie.gd")
const STYLED_IDLE := &"Zombie_AS_Idle"
const STYLED_WALK := &"Zombie_AS_Move"
const STYLED_RUN := &"Zombie_AS_Pursuit"
const STYLED_JUMP := &"Zombie_AS_Jump"
const STYLED_FALL := &"Zombie_AS_Fall"
const STYLED_ALERT := &"Zombie_AS_Alert"
const STYLED_ALERT_ENTER := &"Zombie_AS_AlertEnter"
const STYLED_ALERT_EXIT := &"Zombie_AS_AlertExit"
const STYLED_ATTACK := &"Zombie_AS_Attack"
const STYLED_SPAWN := &"Zombie_AS_Spawn"
const STYLED_STAGGER := &"Zombie_AS_Stagger"

var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL ", message)

func await_clip(actor: Zombie, clips: Array, timeout := 300) -> bool:
	for tick in timeout:
		await physics_frame
		if actor.animation.current_animation in clips:
			return true
	return false

func select(mode: OptionButton, index: int) -> void:
	var menu := mode.get_popup()
	var key := KEY_F7 + index
	menu.set_item_accelerator(index, key)
	var input := InputEventKey.new()
	input.keycode = key
	input.pressed = true
	check(menu.activate_item_by_event(input) and mode.selected == index,
		"The zombie style can be activated through the menu")

func idle_audio_ticks(mode: OptionButton, actors: Array[Zombie], style: int,
		switch_mid_idle := false) -> Array[Array]:
	var ticks: Array[Array] = [[], []]
	select(mode, style)
	for actor in actors:
		actor.set_physics_process(false)
		actor._play_gait()
		actor._advance_animation(1.0 / 60.0, Vector3.ZERO)
		actor._play_loop(Zombie.IDLE)
	for tick in 450:
		if switch_mid_idle and tick in [23, 260]:
			select(mode, 1 - mode.selected)
			for actor in actors:
				actor._play_loop(Zombie.IDLE)
		for i in actors.size():
			var actor := actors[i]
			var before := actor._idle_audio_index
			actor._advance_animation(1.0 / 60.0, Vector3.ZERO)
			if actor._idle_audio_index != before:
				ticks[i].append(tick + 1)
	return ticks

func check_stationary_run(actor: Zombie) -> void:
	const STEP := 1.0 / 60.0
	var samples: Array[int] = [0]
	var count_sample := func(): samples[0] += 1
	var ragdoll := actor.ragdoll
	actor._skipped_blocked_step = true
	actor._play_gait()
	actor.animation.seek(0.16)
	actor.animation.mixer_applied.connect(count_sample)
	var held := actor._advance_animation(STEP, Vector3.ZERO)
	check(not held, "The first stationary tick evaluates a fresh pose")
	ragdoll.sample(STEP, held)
	var first_pose := ragdoll.current.duplicate()
	var first_sample := ragdoll.sample_count
	var after_first := samples[0]
	for tick in 4:
		held = actor._advance_animation(STEP, Vector3.ZERO)
		check(held, "A stationary stride can reuse the pose for ragdoll sampling")
		ragdoll.sample(STEP, held)
	check(actor.animation.current_animation in [STYLED_WALK, STYLED_RUN]
		and after_first > 0 and samples[0] == after_first,
		"A blocked A&S stride publishes its pose once and reuses it while the phase holds")
	check(ragdoll.sample_count == first_sample + 4 and ragdoll.current == first_pose
		and ragdoll.previous == first_pose and ragdoll.sample_delta == STEP,
		"Held samples advance the death clock without inheriting velocity from a stale stance")
	var before_move := actor.global_position
	var offset := Vector3(0.125, 0.0, 0.0)
	actor.global_position += offset
	ragdoll.sample(STEP, held)
	for name in first_pose:
		var moved: Transform3D = ragdoll.current[name]
		var original: Transform3D = first_pose[name]
		check(moved.is_equal_approx(original.translated(offset)) and ragdoll.previous[name] == original,
			"Root displacement updates the current body pose and leaves a distinct previous sample")
	actor.global_position = before_move
	var before_seek := samples[0]
	actor.animation.seek(0.24)
	held = actor._advance_animation(STEP, Vector3.ZERO)
	ragdoll.sample(STEP, held)
	check(not held and samples[0] == before_seek + 1, "Seeking the held clip publishes the newly requested pose")
	actor.animation.stop(true)
	actor._play_gait()
	actor.animation.seek(0.24)
	var after_restart := samples[0]
	actor._advance_animation(1.0 / 60.0, Vector3.ZERO)
	check(samples[0] > after_restart, "Replaying the held clip refreshes its pose even at the same phase")
	actor.animation.mixer_applied.disconnect(count_sample)

func check_crowd_pose_history(actor: Zombie, rate: int) -> void:
	var rig := actor.ragdoll
	var step := 1.0 / rate
	var start := actor.global_transform
	actor.animation.play(STYLED_WALK, 0.0)
	actor.animation.seek(0.0, true)
	rig.sample(step)
	var count := rig.sample_count
	var before := rig.current.duplicate()
	# Enter and leave crowd mode, hold a stride, then move the root
	# without advancing the animation. Compare against the live skeleton.
	for tick in 15:
		var held := tick in [2, 3, 4, 7, 10, 11, 13, 14]
		if not held:
			actor.animation.advance(step)
		if not held or tick in [4, 10, 11, 13]:
			actor.rotate_y(0.08)
			actor.global_position.x += 0.04
		var expected := {}
		for name in rig.bodies:
			var body: PhysicalBone3D = rig.bodies[name]
			expected[name] = rig.skeleton.global_transform * rig.skeleton.get_bone_global_pose(
				body.get_bone_id()) * body.body_offset
		if tick in [1, 8]:
			rig.sample(step, held)
		else:
			rig.record_crowd_pose(step, held)
		if tick in [1, 3, 5, 8, 11, 14]:
			rig.prepare_handoff_samples(step, true)
			check(rig.current == expected and rig.previous == before and rig.sample_delta == step
				and rig.sample_count == count + tick + 1,
				"Crowd handoff retains both world poses at %d Hz (baby=%s, tick=%d)" % [rate, actor.is_baby, tick])
		before = expected
	actor.global_transform = start

func check_blocked_turn_stride(lab: Node3D, actors: Array[Zombie]) -> void:
	const WALL_ONLY_LAYER := 1 << 19
	var wall := StaticBody3D.new()
	wall.collision_layer |= WALL_ONLY_LAYER
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.2, 2.5, 12.0)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	wall.add_child(collider)
	wall.position = Vector3(-22.0, 1.25, 13.0)
	lab.add_child(wall)
	for i in actors.size():
		var actor := actors[i]
		actor.set_physics_process(false)
		actor.global_rotation = Vector3.ZERO
		actor.global_position = Vector3(wall.position.x - 0.1 - actor.contact_capsule_dimensions().x - 0.008,
			0.015, wall.position.z + i * 2.0)
		actor._target_aggressive = true
		actor._standing_while_blocked = false
		actor._skipped_blocked_step = false
		actor._play_gait()
		actor.animation.seek(0.13, true)
	await physics_frame
	await physics_frame
	var delta := 1.0 / Engine.physics_ticks_per_second
	var travel := Vector3(3.0, 0.0, -2.0)
	for actor in actors:
		actor.velocity = travel + Vector3.DOWN * 3.0
		actor.move_and_slide()
		var motion := actor.get_real_velocity().slide(Vector3.UP)
		check(actor.is_on_floor() and actor.is_on_wall() and motion.z < -0.9
			and motion.dot(travel) > 0.9, "The blocked-turn fixture moves along the wall")
		var previous := actor.animation.current_animation_position
		actor._advance_animation(delta, travel)
		var advanced := actor.animation.current_animation_position - previous
		check(advanced > 0.0001 and advanced < delta,
			"The A&S stride advances gently during a grounded turn (baby=%s)" % actor.is_baby)
		print("LAB_BLOCKED_TURN baby=", actor.is_baby, " motion=", motion, " pose_advance=", advanced)

		var mask := actor.collision_mask
		actor.collision_mask = WALL_ONLY_LAYER
		actor._last_seen_position = actor.global_position + Vector3.RIGHT * 4.0
		lab.player.global_position = actor._last_seen_position
		actor._stalled_gait_seconds = 0.12
		# On this tick the solver reports the side contact and omits the floor.
		actor._physics_process(delta)
		check(not actor.is_on_floor() and actor.is_on_wall() and is_zero_approx(actor.get_real_velocity().y),
			"The compressed turn fixture loses its floor flag without falling")
		check(is_equal_approx(actor._stalled_gait_seconds, 0.12),
			"A neutral floor-flag gap preserves the pause timer (baby=%s)" % actor.is_baby)
		# Exercise the same side hit while recovering from just below the cap.
		actor.global_position.y = -0.006
		actor.velocity = Vector3(3.0, 0.4, 0.0)
		actor.move_and_slide()
		actor.collision_mask = mask
		check(not actor.is_on_floor() and actor.is_on_wall()
			and actor.get_position_delta().y > actor.safe_margin and absf(actor.global_position.y) <= actor.safe_margin,
			"The compound contact rises back to the level floor margin")
		actor._gait_requested = true
		actor._stalled_gait_seconds = 0.12
		actor._update_stalled_gait(delta, true, Vector3.RIGHT * 3.0)
		check(is_equal_approx(actor._stalled_gait_seconds, 0.12),
			"An upward correction ending within the floor margin preserves the pause timer")

		actor.global_position.x -= 2.0
		actor.global_rotation = Vector3.ZERO
		actor._play_gait()
		var clear_travel := Vector3.FORWARD * 2.0
		actor.velocity = clear_travel + Vector3.DOWN * 3.0
		actor.move_and_slide()
		check(actor.is_on_floor() and not actor.is_on_wall() and actor.get_real_velocity().z < -0.9,
			"The released turn fixture moves on clear ground")
		actor._update_stalled_gait(delta, false)
		previous = actor.animation.current_animation_position
		actor._advance_animation(delta, clear_travel)
		check(actor.animation.current_animation_position - previous > 0.0001,
			"The A&S stride resumes when the wall clears before the body turns (baby=%s)" % actor.is_baby)

		# The capsule makes useful progress along the wall while the request
		# points mostly into it and the body has not finished turning.
		actor.global_position = Vector3(wall.position.x - 0.1 - actor.contact_capsule_dimensions().x - 0.008,
			0.015, wall.position.z + 2.0 * actors.find(actor))
		actor.global_rotation.y = PI * 0.5
		await physics_frame
		await physics_frame
		var shallow_slide := Vector3(3.0, 0.0, -0.86)
		actor.velocity = shallow_slide + Vector3.DOWN * 3.0
		actor.move_and_slide()
		motion = actor.get_real_velocity().slide(Vector3.UP)
		check(actor.is_on_floor() and actor.is_on_wall() and motion.z < -0.6
			and motion.dot(shallow_slide.normalized()) < Zombie.MIN_WALL_PROGRESS_SPEED
			and motion.dot(actor.global_basis.z) < 0.05, "Useful wall-tangent motion has little forward projection")
		actor._release_stride_left = 0.0
		actor.animation.seek(0.13, true)
		actor._advance_animation(delta, shallow_slide, true)
		var tangent_advance := actor.animation.current_animation_position - 0.13
		check(tangent_advance > 0.0007 and tangent_advance < delta * 0.25,
			"Confirmed wall-tangent motion advances a light stride (baby=%s)" % actor.is_baby)
		actor._advance_animation(delta, Vector3.RIGHT, true)
		check(is_equal_approx(actor.animation.current_animation_position - 0.13, tangent_advance),
			"Unrequested sideways deflection does not advance the stride (baby=%s)" % actor.is_baby)
		var cues: Array[Vector3] = []
		var record := func(point: Vector3): cues.append(point)
		actor.step_audio.connect(record)
		var contacts: Array = Zombie.ActionsStuff.BABY_CONTACTS if actor._has_source_baby_stride() else Zombie.WALK_STEP_NOTIFIES[STYLED_RUN]
		actor.animation.seek(contacts[0].x - tangent_advance * 0.5, true)
		actor._advance_animation(delta, Vector3.RIGHT, true)
		check(cues.is_empty(), "Unrequested side motion stays silent")
		actor._advance_animation(delta, shallow_slide, true)
		actor._advance_animation(delta, shallow_slide, true)
		actor.step_audio.disconnect(record)
		check(cues.size() == 1, "One wall step cue per tangent touchdown (baby=%s)" % actor.is_baby)
		# A blocked queue can defer the next gait choice past the end of an attack.
		actor.animation.play(STYLED_ATTACK)
		actor.animation.advance(actor.animation.current_animation_length + delta)
		check(actor.animation.current_animation == &"", "The attack one-shot has ended")
		actor._standing_while_blocked = true
		actor._play_gait()
		actor._advance_animation(delta, Vector3.ZERO, true)
		check(actor.animation.current_animation == STYLED_ALERT,
			"An ended attack breathes while queued (baby=%s)" % actor.is_baby)
		actor._standing_while_blocked = false
		print("LAB_TANGENT_STRIDE baby=", actor.is_baby, " motion=", motion, " phase_step=", tangent_advance)
	wall.free()

func check_stall_alert(actors: Array[Zombie], wall: StaticBody3D = null, expected_tick := 8,
		alternate_support := false) -> void:
	var delta := 1.0 / Engine.physics_ticks_per_second
	for index in actors.size():
		var actor := actors[index]
		var peer := actors[1 - index]
		var blocker: Node3D = peer if wall == null else wall
		var half_depth := peer.contact_capsule_dimensions().x if wall == null else 0.2
		var spacing := actor.contact_capsule_dimensions().x + half_depth + 0.01
		actor.set_physics_process(false)
		peer.set_physics_process(false)
		if wall != null:
			peer.global_position = Vector3(-21, 0.02, 14)
		actor.global_position = Vector3(21.0, 0.02, 14.0)
		actor.global_rotation = Vector3.ZERO
		blocker.global_position = actor.global_position + Vector3.BACK * spacing
		await physics_frame
		await physics_frame
		var destination := actor.global_position + Vector3.BACK * 4.0
		actor._target_aggressive = true
		actor._standing_while_blocked = false
		actor._stalled_gait_seconds = 0.0
		actor._stalled_gait_anchor = Vector2(actor.global_position.x, actor.global_position.z)
		actor._play_gait()
		var moving_clip := actor.animation.current_animation
		check(moving_clip in [STYLED_WALK, STYLED_RUN], "The obstruction fixture starts in the active A&S gait")
		var alert_tick := -1
		var missed := 0
		for tick in range(1, 17):
			# Replay packed side slides that miss the floor every other tick.
			# Restrict only the native slide, then restore the real mask.
			var skip_floor := alternate_support and tick % 2 == 0
			var was_grounded := actor.is_on_floor()
			var mask := actor.collision_mask
			if skip_floor:
				actor.collision_mask = Zombie.LIVING_ZOMBIE_LAYER
			actor.velocity = Vector3(0.0, 0.0 if skip_floor else -1.0, 3.0)
			actor.move_and_slide()
			if skip_floor:
				actor.collision_mask = mask
				missed += int(was_grounded and not actor.is_on_floor() and actor.is_on_wall())
			actor._blocked_walk = actor.is_on_floor() and actor.is_on_wall()
			actor._update_walk_blocker(destination)
			var travel := Vector3.BACK * 3.0
			actor._update_stalled_gait(delta, was_grounded, travel)
			actor._advance_animation(delta, travel, true)
			if actor.animation.current_animation == STYLED_ALERT:
				alert_tick = tick
				break
			await physics_frame
		var expected_peer := blocker.get_instance_id() if wall == null else 0
		var kind := "peer" if wall == null else "wall"
		if alternate_support:
			kind = "peer with intermittent support"
			check(missed >= 2 and actor.is_on_floor(), "The planted transition waits for confirmed support")
		check(actor._blocked_walk and actor._blocking_zombie_id == expected_peer and alert_tick == expected_tick,
			"A grounded zombie settles promptly when blocked by a %s (baby=%s, tick=%d)" % [kind, actor.is_baby, alert_tick])

		blocker.global_position.x += 4.0
		await physics_frame
		await physics_frame
		actor.velocity = Vector3(0.0, -1.0, 3.0)
		actor.move_and_slide()
		actor._update_stalled_gait(delta, true)
		check(actor.is_on_floor() and not actor.is_on_wall() and not actor._standing_while_blocked
			and actor.animation.current_animation == moving_clip,
			"A zombie resumes pursuit on the first unobstructed stride (baby=%s)" % actor.is_baby)
		print("LAB_STALL_ALERT blocker=", kind, " baby=", actor.is_baby, " alert_tick=", alert_tick,
			" clear_speed=", actor.get_real_velocity().z)

func check_pinned_pursuit(actors: Array[Zombie], styled: bool) -> void:
	var delta := 1.0 / Engine.physics_ticks_per_second
	for index in actors.size():
		var actor := actors[index]
		actor.actions_stuff_animation = styled
		var resting_clip := STYLED_ALERT if styled else Zombie.IDLE
		actors[1 - index].global_position = Vector3(-21, 0.02, 14)
		actor.global_position = Vector3(21, 0.02, 14)
		await physics_frame
		actor.velocity = Vector3.DOWN * 3.0
		actor.move_and_slide()
		actor.velocity = Vector3.DOWN
		actor.move_and_slide()
		check(actor.is_on_floor() and not actor.is_on_wall() and actor.get_real_velocity().slide(Vector3.UP).length() < 0.01,
			"The pinned pursuit fixture has stationary feet and no wall report")
		actor._blocked_walk = false
		actor._skipped_blocked_step = false
		actor._target_aggressive = true
		var previous_breath := 0.0
		var previous_stop := 0
		for scenario in ["cancel", "long_wait", "short_wait"]:
			var speed := 0.1 if scenario == "cancel" else 3.0
			actor.velocity = Vector3.DOWN
			actor.move_and_slide()
			actor._standing_while_blocked = false
			actor._stalled_gait_seconds = 0.0
			actor._stalled_gait_anchor = Vector2.INF
			actor._play_gait()
			var moving_clip := actor.animation.current_animation
			var stride_length := actor.animation.current_animation_length
			var planted_phase := stride_length * 0.63
			if not styled:
				check(moving_clip in Zombie.WALK_CLIPS, "MD2 pursuit uses the native walk")
				var contacts: Array = Zombie.BABY_STEP_CONTACTS if actor.is_baby else Zombie.WALK_STEP_NOTIFIES[moving_clip]
				planted_phase = contacts[1].x - delta * 0.5
			actor.animation.seek(planted_phase, true)
			var alert_tick := -1
			# Replay a planted capsule separately from the requested pursuit speed.
			for tick in range(1, 17):
				actor._update_stalled_gait(delta, true, Vector3.BACK * speed)
				if actor.animation.current_animation == resting_clip:
					alert_tick = tick
					break
			check(alert_tick == (8 if speed == 3.0 else 14),
				"Pinned pursuit settles early only for a full stride (baby=%s, speed=%s, tick=%d)" % [actor.is_baby, speed, alert_tick])
			if scenario != "cancel":
				if styled:
					var now := Engine.get_physics_frames()
					var breath := actor.animation.current_animation_position
					if scenario == "short_wait":
						var elapsed := (now - previous_stop) * delta
						var expected_breath := fposmod(previous_breath + elapsed, actor.animation.current_animation_length)
						check(is_equal_approx(breath, expected_breath),
							"Breathing continues across separate queues (baby=%s)" % actor.is_baby)
					previous_breath = breath
					previous_stop = now
				var expiry := stride_length if styled else 0.40
				var wait_ticks := ceili(expiry / delta) if scenario == "long_wait" else 2
				for tick in wait_ticks:
					await physics_frame
					actor.animation.advance(delta)
				actor.velocity = Vector3(0.0, -1.0, 3.0)
				actor.move_and_slide()
				actor._update_stalled_gait(delta, true, Vector3.BACK * speed)
				check(not actor._standing_while_blocked and actor.animation.current_animation == moving_clip,
					"The first free step restores the pinned pursuit gait")
				var expected := planted_phase if scenario == "short_wait" else 0.0
				check(is_equal_approx(actor.animation.current_animation_position, expected),
					"Only a brief block preserves the leading foot (%s, baby=%s, %s)" % [scenario, actor.is_baby, moving_clip])
				if not styled and scenario == "short_wait":
					var cues: Array[Vector3] = []
					var record := func(point: Vector3): cues.append(point)
					actor.step_audio.connect(record)
					for tick in 2:
						actor._advance_animation(delta, Vector3.BACK * speed, true)
					actor.step_audio.disconnect(record)
					check(cues.size() == 1, "MD2 resumes across its second contact exactly once")
			else:
				actor._gait_requested = false
				actor._update_stalled_gait(delta, true)
				actor._play_gait()
				check(is_zero_approx(actor.animation.current_animation_position),
					"Ending pursuit clears any saved step (baby=%s)" % actor.is_baby)


func check_stride_contacts(actor: Zombie, rate: int) -> void:
	var rig := actor.ragdoll.skeleton
	var steps: Array[Vector3] = []
	var record := func(point: Vector3): steps.append(point)
	actor.step_audio.connect(record)
	var clip := STYLED_WALK if actor.is_baby else STYLED_RUN
	actor.animation.stop()
	actor.animation.play(clip, 0.0)
	actor.rotation.y = 1.2
	actor.animation.advance(0.0)
	var delta := 1.0 / rate
	for tick in ceili(2.0 * actor.animation.current_animation_length * rate):
		var previous := actor.animation.current_animation_position
		var count := steps.size()
		actor.animation.advance(delta)
		actor._emit_walk_step(clip, previous)
		if steps.size() == count:
			continue
		var i := count % 2
		# Only the adult has foot sockets. Both baby legs extend down local +Z.
		var bone := rig.find_bone([&"J_L_Leg", &"J_R_Leg"][i] if actor.is_baby
			else [&"J_L_Foot", &"J_R_Foot"][i])
		var pose := rig.global_transform * rig.get_bone_global_pose(bone)
		var sole := pose * Vector3(0, 0, 0.375) if actor.is_baby else pose.origin
		if actor.is_baby:
			# The sole is a 12.5 cm square in the local XY plane. At least one
			# corner of the announced foot must have reached the floor.
			var low := sole.y - 0.0625 * (absf(pose.basis.x.y) + absf(pose.basis.y.y))
			check(low <= actor.global_position.y + 0.005,
				"Baby step is grounded (rate=%d, side=%d, gap=%.4f)" % [rate, i, low - actor.global_position.y])
		sole.y = actor.global_position.y
		check(steps[count].distance_to(sole) < 0.002,
			"Step follows the posed sole in world space (baby=%s, side=%d)" % [actor.is_baby, i])
	check(steps.size() == 4, "Two source strides produce four steps at %d Hz" % rate)
	actor.step_audio.disconnect(record)


func check_wall_stall_alert(lab: Node3D, actors: Array[Zombie]) -> void:
	var wall := StaticBody3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(3.0, 2.0, 0.4)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = 0.8
	wall.add_child(collider)
	lab.add_child(wall)
	await check_stall_alert(actors, wall)
	await check_blocked_patrol_start(actors, wall)
	wall.free()


func check_blocked_patrol_start(actors: Array[Zombie], wall: StaticBody3D) -> void:
	var delta := 1.0 / Engine.physics_ticks_per_second
	for index in actors.size():
		var actor := actors[index]
		var peer := actors[1 - index]
		peer.global_position = Vector3(-21, 0.02, 14)
		actor.global_position = Vector3(21, 0.02, 14)
		actor.global_rotation = Vector3.ZERO
		wall.global_position = actor.global_position + Vector3.BACK * (actor.contact_capsule_dimensions().x + 0.21)
		await physics_frame
		await physics_frame
		for tick in 4:
			actor.velocity = Vector3(0, -1, 3)
			actor.move_and_slide()
			await physics_frame
		check(actor.is_on_floor() and actor.is_on_wall(), "The patrol fixture regained floor beside a wall")
		actor._target_aggressive = false
		actor._standing_while_blocked = false
		actor._stalled_gait_seconds = 0.0
		actor._stalled_gait_anchor = Vector2.INF
		actor._roam_blocked_seconds = 0.0
		actor._roam_destination = actor.global_position + Vector3.BACK * 4.0
		var resting_clip := STYLED_ALERT if actor.is_baby else STYLED_IDLE
		actor.animation.play(resting_clip)
		var travel := actor._roam_velocity(delta, false)
		check(travel.z > 0.0 and actor.animation.current_animation == resting_clip,
			"A new patrol attempt stays in its resting clip while the wall still pins it (baby=%s)" % actor.is_baby)

		wall.global_position.x += 4.0
		await physics_frame
		await physics_frame
		actor.velocity = travel - Vector3.UP
		actor.move_and_slide()
		actor._update_stalled_gait(delta, true, travel)
		check(actor.is_on_floor() and actor.get_real_velocity().z > 0.5
			and actor.animation.current_animation == STYLED_WALK,
			"The patrol returns to the walk on its first clear stride (baby=%s)" % actor.is_baby)


func check_stagger_stance(actor: Zombie, resting_clip: StringName) -> void:
	var skeleton := actor.ragdoll.skeleton
	var arm := skeleton.find_bone(&"J_R_Arm")
	var spawn_pose := skeleton.get_bone_pose(arm)
	var playback := actor.animation
	playback.play(STYLED_IDLE, 0.0)
	playback.advance(0.0)
	check(spawn_pose.is_equal_approx(skeleton.get_bone_pose(arm)),
		"Spawn starts in the 1.13 breathing pose for both ages")
	playback.play(resting_clip, 0.0)
	playback.advance(0.0)
	var resting_pose := skeleton.get_bone_pose(arm)
	if actor.is_baby:
		var rest_rotation := resting_pose.basis.get_rotation_quaternion()
		playback.play(STYLED_SPAWN, 0.0)
		playback.advance(0.0)
		playback.advance(playback.current_animation_length + 0.001)
		check(skeleton.get_bone_pose_rotation(arm).angle_to(rest_rotation) > 0.9,
			"Baby spawn retains the source anticipation during its brief spawn window")
		actor._play_loop(Zombie.IDLE)
		check(playback.current_animation == STYLED_ALERT_ENTER, "Baby continues the A&S arm raise from spawn")
		for frame in 88:
			actor._play_loop(Zombie.IDLE)
			actor._advance_animation(1.0 / 60.0, Vector3.ZERO)
		check(playback.current_animation == STYLED_ALERT
			and skeleton.get_bone_pose_rotation(arm).angle_to(rest_rotation) < 0.3,
			"Baby settles in its A&S resting stance at the source cadence")
	playback.play(STYLED_STAGGER, 0.0)
	playback.advance(0.0)
	check(resting_pose.is_equal_approx(skeleton.get_bone_pose(arm)),
		"A&S stagger preserves this age's resting stance (baby=%s)" % actor.is_baby)
	playback.play(STYLED_SPAWN, 0.0)
	playback.advance(0.0)

func check_held_keys() -> void:
	var channel := Zombie.ActionsStuff.RetargetBone.new()
	var clip := Animation.new()
	channel.position = clip.add_track(Animation.TYPE_POSITION_3D)
	channel.rotation = clip.add_track(Animation.TYPE_ROTATION_3D)
	var rest := Vector3(0.2, 0.3, 0.1)
	var turn := Quaternion(Vector3.UP, 0.4)
	channel.write_sample(clip, 0.0, 0.0, rest, turn)
	channel.write_sample(clip, 0.04, 0.0, rest, turn)
	channel.write_sample(clip, 0.11, 0.04, rest, turn)
	check(clip.track_get_key_count(channel.position) == 1 and clip.track_get_key_count(channel.rotation) == 1,
		"A constant pose keeps one reset per channel")
	channel.write_sample(clip, 0.18, 0.11, rest + Vector3.UP, turn)
	channel.write_sample(clip, 0.23, 0.18, rest, Quaternion.IDENTITY)
	check(clip.position_track_interpolate(channel.position, 0.10).is_equal_approx(rest)
		and clip.position_track_interpolate(channel.position, 0.145).is_equal_approx(rest + Vector3.UP * 0.5),
		"Delayed motion starts at the last hold even with nonuniform attack timing")
	check(clip.rotation_track_interpolate(channel.rotation, 0.17).is_equal_approx(turn)
		and clip.rotation_track_interpolate(channel.rotation, 0.205).is_equal_approx(turn.slerp(Quaternion.IDENTITY, 0.5)),
		"Rotation can start after position without blending early")

func check_style_resets(actor: Zombie) -> void:
	var playback := actor.animation
	var skeleton := actor.ragdoll.skeleton
	var root_path := NodePath("%s:J_Root" % playback.get_parent().get_path_to(skeleton))
	var walk := playback.get_animation(STYLED_WALK)
	var spine := NodePath("%s:J_Spine" % playback.get_parent().get_path_to(skeleton))
	for kind in [Animation.TYPE_POSITION_3D, Animation.TYPE_ROTATION_3D]:
		var track := walk.find_track(spine, kind)
		check(track >= 0 and walk.track_get_key_count(track) == 1,
			"Walk retains one constant spine key for channel %d (baby=%s)" % [kind, actor.is_baby])
	check(walk.find_track(root_path, Animation.TYPE_SCALE_3D) < 0
		and walk.find_track(root_path, Animation.TYPE_POSITION_3D) < 0,
		"Unchanging root channels cost no A&S playback tracks")
	playback.play(STYLED_WALK, 0.0)
	playback.seek(0.2, true)
	var reference: Array[Transform3D] = []
	for bone in skeleton.get_bone_count():
		reference.append(skeleton.get_bone_pose(bone))
	for native in [Zombie.SPAWN, Zombie.STAGGER]:
		playback.play(native, 0.0)
		playback.seek(playback.current_animation_length * 0.35, true)
		playback.play(STYLED_WALK, 0.0)
		playback.seek(0.2, true)
		for bone in skeleton.get_bone_count():
			check(reference[bone].is_equal_approx(skeleton.get_bone_pose(bone)),
				"A&S clears %s on %s (baby=%s)" % [native, skeleton.get_bone_name(bone), actor.is_baby])
	playback.play(STYLED_SPAWN, 0.0)
	playback.advance(0.0)

func check_adult_alert(actor: Zombie) -> void:
	var playback := actor.animation
	var skeleton := actor.ragdoll.skeleton
	var arm := skeleton.find_bone(&"J_R_Arm")
	playback.play(STYLED_IDLE, 0.0)
	playback.advance(0.0)
	var resting := skeleton.get_bone_pose_rotation(arm)
	actor._target_aggressive = true
	actor._play_loop(Zombie.IDLE)
	check(playback.current_animation == STYLED_ALERT_ENTER, "Stationary aggro uses the authored A&S raise")
	for frame in 66:
		actor._play_loop(Zombie.IDLE)
		actor._advance_animation(1.0 / 60.0, Vector3.ZERO)
	var raised := skeleton.get_bone_pose_rotation(arm)
	check(raised.angle_to(resting) > 0.9, "The arms lift during the A&S alert transition")
	for frame in 28:
		actor._play_loop(Zombie.IDLE)
		actor._advance_animation(1.0 / 60.0, Vector3.ZERO)
	check(playback.current_animation == STYLED_ALERT, "The sourced raise rolls into its A&S breathing loop")
	actor._target_aggressive = false
	actor._play_loop(Zombie.IDLE)
	check(playback.current_animation == STYLED_ALERT_EXIT, "Losing aggro uses the authored A&S arm lower")
	for frame in 94:
		actor._play_loop(Zombie.IDLE)
		actor._advance_animation(1.0 / 60.0, Vector3.ZERO)
	check(playback.current_animation == STYLED_IDLE
		and skeleton.get_bone_pose_rotation(arm).angle_to(resting) < 0.25,
		"The sourced arm lower finishes in the unalerted A&S stance")
	playback.play(STYLED_SPAWN, 0.0)
	playback.advance(0.0)

func check_fall_root(actor: Zombie) -> void:
	var skeleton := actor.ragdoll.skeleton
	var hips := skeleton.find_bone(&"J_Hip")
	var fall := actor.animation.get_animation(STYLED_FALL)
	var path := NodePath("%s:J_Hip" % actor.animation.get_parent().get_path_to(skeleton))
	var track := fall.find_track(path, Animation.TYPE_POSITION_3D)
	var local_offset := fall.position_track_interpolate(track, 0.5) - skeleton.get_bone_rest(hips).origin
	var parent := skeleton.get_bone_global_rest(skeleton.get_bone_parent(hips))
	var offset_in_leg_lengths := (parent.basis * local_offset).y / skeleton.get_bone_global_rest(hips).origin.y
	# At 0.5 s the source fall lowers the whole pose by 3 pixels on a 12-pixel leg.
	# The adult and baby idle breath contribute different additional offsets.
	var breathing_pixels := -0.9211832 if actor.is_baby else -1.0897114
	check(is_equal_approx(offset_in_leg_lengths, (breathing_pixels - 3.0) / 12.0),
		"The A&S fall retains its source whole-body drop (baby=%s, offset=%f)" % [actor.is_baby, offset_in_leg_lengths])

func lowest_sole(skeleton: Skeleton3D) -> float:
	var length := skeleton.get_bone_global_rest(skeleton.find_bone(&"J_Hip")).origin.y
	var lowest := INF
	for name: StringName in [&"J_L_Leg", &"J_R_Leg"]:
		var leg := skeleton.find_bone(name)
		var rest := skeleton.get_bone_global_rest(leg)
		var pose := skeleton.global_transform * skeleton.get_bone_global_pose(leg)
		for x: int in [-1, 1]:
			for z: int in [-1, 1]:
				var corner := rest.origin + Vector3(x * length / 6.0, -length, z * length / 6.0)
				lowest = minf(lowest, (pose * (rest.affine_inverse() * corner)).y)
	return lowest

func check_airborne(lab: Node, group: Node) -> void:
	for baby: bool in [false, true]:
		var count := group.get_child_count()
		group._spawn_at(Vector3(33.0, 3.0, 25.0), Vector3(33.0, 3.0, 29.0),
			lab.player, lab.get_node("CombatEffects"), true, baby)
		var actor := group.get_child(count) as Zombie
		check_fall_root(actor)
		actor.animation.play(STYLED_IDLE)
		actor.velocity.y = 3.0
		check(await await_clip(actor, [STYLED_JUMP], 12), "Each age uses source jump during upward travel")
		check(await await_clip(actor, [STYLED_FALL], 45), "Each age uses source fall during downward travel")
		var onset := actor.animation.current_animation_position
		for tick in 5:
			await physics_frame
		check(actor.animation.current_animation == STYLED_FALL
			and actor.animation.current_animation_position > onset, "The fall plays continuously while airborne")
		check(await await_clip(actor, [STYLED_IDLE, STYLED_ALERT, STYLED_WALK], 90),
			"The zombie recovers its A&S ground animation after landing")
		var lowest := INF
		for tick in 8:
			lowest = minf(lowest, lowest_sole(actor.ragdoll.skeleton))
			await physics_frame
		check(lowest >= -0.012, "The A&S landing blend keeps both soles above ground (baby=%s, lowest=%f)" % [actor.is_baby, lowest])
		for tick in 15:
			await physics_frame
		var skeleton := actor.ragdoll.skeleton
		var spine := skeleton.find_bone(&"J_Spine")
		var leg := skeleton.find_bone(&"J_L_Leg")
		var compressed := skeleton.get_bone_pose_position(spine)
		var planted := skeleton.get_bone_global_pose(leg)
		actor.animation.advance(0.0)
		check(compressed.distance_to(skeleton.get_bone_pose_position(spine)) > 0.02,
			"Each age carries the source landing compression over its ground animation")
		check(planted.is_equal_approx(skeleton.get_bone_global_pose(leg)),
			"Landing compression leaves the ground gait's leg pose intact")
		for tick in 50:
			await physics_frame
		var settled := skeleton.get_bone_pose_position(spine)
		actor.animation.advance(0.0)
		check(settled.is_equal_approx(skeleton.get_bone_pose_position(spine)),
			"The landing pose settles without residual compression")
		actor.free()

func run() -> void:
	check_held_keys()
	var lab := Lab.instantiate()
	root.add_child(lab)
	current_scene = lab
	var mode := lab.get_node_or_null("HUD/ZombieGait") as OptionButton
	check(mode != null and mode.item_count == 2 and not mode.disabled
		and not mode.is_item_disabled(1),
		"The Lab offers MD2 and Actions & Stuff for both zombie types")
	if failures > 0:
		quit(1)
		return
	var group := lab.get_node("Zombies")
	lab.player.set_physics_process(false)
	lab.get_node("HUD/SpawnZombie").pressed.emit()
	lab.get_node("HUD/SpawnBabyZombie").pressed.emit()
	check(group.get_child_count() == 2, "Adult and baby spawn through their normal buttons")
	if failures > 0:
		quit(1)
		return
	var adult := group.get_child(0) as Zombie
	var baby := group.get_child(1) as Zombie
	var full: bool = group.full_actions_stuff_available
	if "--require-baby-source" in OS.get_cmdline_user_args():
		check(full, "The verified source pack is available for both ages")
	if full:
		check(mode.selected == 1, "Full A&S is selected when the verified pack is available")
		check(adult.animation.current_animation == STYLED_SPAWN
			and baby.animation.current_animation == STYLED_SPAWN, "Both ages spawn in the selected A&S style")
		for actor: Zombie in [adult, baby]:
			check(actor.animation.has_animation(STYLED_ALERT) and actor.animation.has_animation(STYLED_FALL),
				"Each age has source alert and airborne poses")
		check(adult.animation.has_animation(STYLED_RUN), "The adult has a distinct sourced pursuit gait")
		check(is_equal_approx(adult.animation.get_animation(STYLED_WALK).length, Zombie.ActionsStuff.STRIDE_SECONDS),
			"Full A&S uses the adult 1.13 patrol cycle")
		check_stagger_stance(adult, STYLED_IDLE)
		check_stagger_stance(baby, STYLED_ALERT)
		check_style_resets(adult)
		check_style_resets(baby)
		check_adult_alert(adult)
	select(mode, 0)
	adult.position = Vector3.ZERO
	baby.position = Vector3(-32.0, 0.0, 0.0)
	lab.player.position = Vector3(26.0, 0.0, 0.0)
	check(await await_clip(adult, Zombie.WALK_CLIPS), "The default adult patrol uses its previous clip")
	var before := adult.position
	select(mode, 1)
	check(await await_clip(adult, [STYLED_WALK], 5), "An adult already on patrol switches to the source move clip")
	check(adult.position.distance_to(before) < 0.3 and group.get_child(0) == adult and adult.health == adult.max_health,
		"Changing style keeps the same living actor, position and health")
	check(absf(adult.get_real_velocity().slide(Vector3.UP).length() - Zombie.LAB_ROAM_SPEED) < 0.05,
		"The expressive walk keeps the patrol speed")
	check(await await_clip(baby, [STYLED_WALK], 90), "The Baby Zombie also switches to the source move clip")
	check(baby.animation.get_animation(STYLED_WALK) != adult.animation.get_animation(STYLED_WALK),
		"Both rigs use their own retargeted poses")
	if full:
		check(is_equal_approx(baby.animation.get_animation(STYLED_WALK).length, Zombie.ActionsStuff.BABY_STRIDE_SECONDS),
			"The source Baby Zombie uses its own 0.4375-second stride")
	lab.player.position = adult.position + Vector3(7.0, 0.0, 0.0)
	var steps: Array[Vector3] = []
	var pursuit := STYLED_RUN if full else STYLED_WALK
	adult.step_audio.connect(func(point: Vector3):
		if adult.animation.current_animation == pursuit:
			steps.append(adult.to_local(point)))
	for tick in 40:
		await physics_frame
	check(adult.animation.current_animation == pursuit, "An adult uses the source pursuit animation")
	check(absf(adult.get_real_velocity().slide(Vector3.UP).length() - Zombie.CHASE_SPEED) < 0.05,
		"The expressive run keeps the pursuit speed")
	for tick in 43:
		await physics_frame
	check(steps.size() >= 2, "Expressive pursuit emits foot contacts")
	for i in range(1, steps.size()):
		check(steps[i - 1].x * steps[i].x < 0.0, "Run contacts alternate between left and right feet")
	select(mode, 0)
	check(await await_clip(adult, Zombie.WALK_CLIPS, 5), "An adult in pursuit switches back to the previous clip")

	check(await await_clip(adult, [Zombie.ATTACK]), "The adult can still enter its original attack clip")
	var attack_position := adult.animation.current_animation_position
	select(mode, 1)
	for tick in 3:
		await physics_frame
	check(adult.animation.current_animation == Zombie.ATTACK
		and adult.animation.current_animation_position > attack_position,
		"Changing the gait during a swing does not interrupt or restart the attack")
	if full:
		check(await await_clip(adult, [STYLED_ATTACK]),
			"The next adult swing uses the A&S attack after a live style switch")

	lab.get_node("HUD/SpawnZombie").pressed.emit()
	check(group.get_child_count() == 3, "A second adult spawns with the new style selected")
	if group.get_child_count() == 3:
		var next_adult := group.get_child(2) as Zombie
		next_adult.position = Vector3(32.0, 0.0, 0.0)
		check(await await_clip(next_adult, [STYLED_WALK]), "New adults inherit the selection")
		next_adult.take_hit(next_adult.health, Vector3.BACK)
		for tick in 3:
			await physics_frame
		check(next_adult.health == 0 and next_adult.ragdoll.running,
			"The A&S walking pose hands off to the same MD2 death rig")
		select(mode, 0)
		for tick in 3:
			await physics_frame
		check(next_adult.health == 0 and next_adult.ragdoll.running,
			"Changing the review style leaves an existing ragdoll in simulation")
	select(mode, 1)
	lab.get_node("HUD/SpawnBabyZombie").pressed.emit()
	check(group.get_child_count() == 4, "A new Baby Zombie spawns with A&S selected")
	if group.get_child_count() == 4:
		var next_baby := group.get_child(3) as Zombie
		check(next_baby.animation.current_animation == STYLED_SPAWN, "Baby spawn uses the A&S idle pose")
		var hits := [0]
		next_baby.melee_hit.connect(func(_damage: int): hits[0] += 1)
		next_baby.position = Vector3(34.0, 0.0, 0.0)
		lab.player.position = Vector3(34.0, 0.0, 5.5)
		check(await await_clip(next_baby, [STYLED_ATTACK]), "The Baby Zombie can attack with the A&S clip")
		for tick in 100:
			await physics_frame
			if next_baby.animation.current_animation != STYLED_ATTACK:
				break
		check(hits[0] == 1, "One A&S Baby Zombie swing applies damage exactly once")
		# End the encounter so the next swing cannot preempt the idle pose.
		lab.player.position = Vector3(5.0, 0.0, 5.5)
		check(await await_clip(next_baby, [STYLED_ALERT if full else STYLED_IDLE]),
			"The attack returns to the Baby Zombie's sourced resting pose")
		next_baby.take_hit(1, Vector3.BACK, Zombie.DEFAULT_DEATH_IMPULSE, Zombie.BABY_MAX_POISE)
		check(next_baby.animation.current_animation == STYLED_STAGGER, "The A&S mode does not play a native living stagger montage")
		next_baby.take_hit(next_baby.health, Vector3.BACK)
		for tick in 3:
			await physics_frame
		check(next_baby.ragdoll.running, "The Baby Zombie still uses its MD2 death ragdoll")
	var actors: Array[Zombie] = [adult, baby]
	var md2_cues := idle_audio_ticks(mode, actors, 0)
	var styled_cues := idle_audio_ticks(mode, actors, 1)
	var switched_cues := idle_audio_ticks(mode, actors, 1, true)
	check(md2_cues == [[5, 205, 405], [5, 49, 93, 137, 181, 225, 269, 313, 357, 401, 445]],
		"The authored-length MD2 idle clips provide the existing audio cadence for both ages")
	check(styled_cues == md2_cues and switched_cues == md2_cues,
		"A&S idle and live style changes retain the MD2 audio cadence for both ages")
	print("MECHANIC_LAB_IDLE_CLOCK md2=", md2_cues, " as=", styled_cues, " switched=", switched_cues)
	check_stationary_run(adult)
	check_stationary_run(baby)
	if full:
		lab.player.position = Vector3(-25.0, 0.0, -25.0)
		await check_airborne(lab, group)
		await check_blocked_turn_stride(lab, actors)
		await check_stall_alert(actors)
		await check_wall_stall_alert(lab, actors)
		group.has_living_crowd = true
		await check_stall_alert(actors, null, 5)
		# Same queue within six metres. Retry every tick so that the
		# deferred-step shortcut cannot hide a frozen pursuit pose.
		var previous_position: Vector3 = lab.player.position
		lab.player.position = Vector3(21.0, 0.0, 18.0)
		await check_stall_alert(actors, null, 5)
		await check_stall_alert(actors, null, 5, true)
		lab.player.position = previous_position
		await check_pinned_pursuit(actors, false)
		await check_pinned_pursuit(actors, true)
		group.has_living_crowd = false
		for actor in actors:
			for rate in [30, 60, 120]:
				check_stride_contacts(actor, rate)
				check_crowd_pose_history(actor, rate)
	print("MECHANIC_LAB_ZOMBIE_GAIT failures=", failures, " footsteps=", steps.size())
	quit(0 if failures == 0 else 1)

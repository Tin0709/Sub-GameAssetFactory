extends SceneTree

const LAB = preload("res://scenes/dev/MechanicLab.tscn")
const ZOMBIE = preload("res://scripts/mechanic_lab_zombie.gd")
const COUNT := 100
const MIXED_BABIES := 20
const FIXTURE_HP := 10000
# Clip, heading in sixteenths of a turn, and source frame at 30 FPS.
const WALL_HANDOFF_POSES := [[ZOMBIE.ATTACK, 3, 17],
	[ZOMBIE.WALK_CLIPS[0], 2, 11], [ZOMBIE.STAGGER, 11, 7]]
# These A&S samples straddle the wall with the same legal capsule clearance.
# The last value is the position in sixteenths of the retargeted clip.
const AS_ADULT_WALL_POSES := [[ZOMBIE.ActionsStuff.IDLE, 6, 11],
	[ZOMBIE.ActionsStuff.MOVE, 0, 7], [ZOMBIE.ActionsStuff.ATTACK, 2, 6]]
# In 1.13, the unalerted adult's arms stay clear of this wall. Use the
# raised-arm poses that actually overlap it at the same capsule clearance.
const AS_ADULT_113_WALL_POSES := [[ZOMBIE.ActionsStuff.ALERT, 0, 6],
	[ZOMBIE.ActionsStuff.PURSUIT, 3, 5], [ZOMBIE.ActionsStuff.ATTACK, 2, 6]]
const AS_BABY_WALL_POSE := [ZOMBIE.ActionsStuff.ATTACK, 6, 9]
const AS_BABY_113_WALL_POSE := [ZOMBIE.ActionsStuff.ATTACK, 2, 10]
const ACTIONS_STUFF_CLIPS := [ZOMBIE.ActionsStuff.SPAWN, ZOMBIE.ActionsStuff.IDLE,
	ZOMBIE.ActionsStuff.MOVE, ZOMBIE.ActionsStuff.PURSUIT, ZOMBIE.ActionsStuff.ALERT,
	ZOMBIE.ActionsStuff.ALERT_ENTER, ZOMBIE.ActionsStuff.ALERT_EXIT, ZOMBIE.ActionsStuff.ALERT_SETTLED,
	ZOMBIE.ActionsStuff.JUMP, ZOMBIE.ActionsStuff.FALL, ZOMBIE.ActionsStuff.ATTACK, ZOMBIE.ActionsStuff.STAGGER]
var lab: Node3D
var mixed_crowd := false
var first_tick_started := 0
var ticks_in_frame := 0
var max_ticks_in_frame := 0
var frame_started := 0
var physics_window_ms: Array[float] = []
var frame_with_physics_ms: Array[float] = []
var frame_ms: Array[float] = []
var render_gpu_ms: Array[float] = []
var draws: Array[float] = []
var active_peak := 0
var first_tick_ragdolls := 0
var peak_damage_glyphs := 0
var late_active_ragdolls := 0
var chase_dust_peak := 0
var checked_corpse_fade := false
var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	mixed_crowd = OS.get_cmdline_user_args().has("--mixed-crowd")
	var actions_stuff := OS.get_cmdline_user_args().has("--actions-stuff")
	var synchronous := OS.get_cmdline_user_args().has("--sync-spawn")
	var mobile_lifetime := OS.get_cmdline_user_args().has("--mobile-lifetime")
	lab = LAB.instantiate()
	if not mobile_lifetime:
		# Exercise late settling before the reference lifetime expires.
		lab.get_node("Zombies").corpse_lifetime = ZOMBIE.CORPSE_LIFETIME
	root.add_child(lab)
	current_scene = lab
	if OS.get_cmdline_user_args().has("--corpse-expiry-budget"):
		await check_corpse_expiry_budget(lab.get_node("Zombies"))
		print("CROWD_CORPSE_EXPIRY failures=", failures)
		lab.free()
		quit(0 if failures.is_empty() else 1)
		return
	if OS.get_cmdline_user_args().has("--mixed-wave"):
		await check_mixed_wave(lab.get_node("Zombies"))
		print("CROWD_MIXED_WAVE failures=", failures)
		lab.free()
		quit(0 if failures.is_empty() else 1)
		return
	if OS.get_cmdline_user_args().has("--crowd-counts"):
		await check_crowd_counts(lab.get_node("Zombies"))
		print("CROWD_COUNT_PRESETS failures=", failures)
		lab.free()
		quit(0 if failures.is_empty() else 1)
		return
	var mode := lab.get_node("HUD/ZombieGait") as OptionButton
	if actions_stuff and mode.is_item_disabled(1):
		printerr("The crowd needs the verified Actions & Stuff animation library")
		lab.free()
		quit(1)
		return
	mode.select(int(actions_stuff))
	mode.item_selected.emit(mode.selected)
	root.size = Vector2i(960, 540)
	var rid := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	physics_frame.connect(func():
		if ticks_in_frame == 0:
			first_tick_started = Time.get_ticks_usec()
		ticks_in_frame += 1)
	process_frame.connect(func():
		var now := Time.get_ticks_usec()
		if frame_started > 0:
			var elapsed := (now - frame_started) / 1000.0
			frame_ms.append(elapsed)
			if ticks_in_frame > 0:
				physics_window_ms.append((now - first_tick_started) / 1000.0)
				frame_with_physics_ms.append(elapsed)
				max_ticks_in_frame = maxi(max_ticks_in_frame, ticks_in_frame)
		ticks_in_frame = 0
		frame_started = now
		render_gpu_ms.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
		draws.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
	print("CROWD_RENDER_SETUP viewport=", root.size, " msaa_3d=", root.msaa_3d,
		" renderer=", RenderingServer.get_current_rendering_method())
	await measure("empty", 90)
	# Spawning is paced by rendered frames. On slow renderers the earliest
	# zombies can finish their spawn and attack before the last batch appears.
	lab.player_health = FIXTURE_HP
	var group := lab.get_node("Zombies")
	if synchronous and not mixed_crowd:
		spawn_synchronously(group)
		# Positions cannot change inside the synchronous burst. Check spacing
		# after the measurement so the pairwise assertions stay off its clock.
		for zombie in group.get_children():
			check_spawn_spacing(group, zombie)
	else:
		var verify_spawn := func(zombie: Node): check_spawn_spacing(group, zombie)
		group.child_entered_tree.connect(verify_spawn)
		if mixed_crowd:
			await spawn_mixed_crowd(group, synchronous)
		else:
			await spawn_crowd(group)
		group.child_entered_tree.disconnect(verify_spawn)
	if group.get_child_count() != COUNT:
		printerr("Could not spawn all ", COUNT, " zombies: ", failures)
		quit(1)
		return
	await measure("spawn_animation", 70)
	await check_health_bars(group)
	Input.action_press("move_backward")
	await measure("chase", 120)
	Input.action_release("move_backward")
	await check_zombie_dust()
	await check_crowd_melee(group)
	if actions_stuff:
		var styled := 0
		for zombie: ZOMBIE in group.get_children():
			styled += int(zombie.animation.assigned_animation in ACTIONS_STUFF_CLIPS)
		if styled != COUNT:
			failures.append("All living crowd members must use the selected Actions & Stuff animations")
		print("CROWD_ACTIONS_STUFF actors=", styled)
	await check_blocked_chase(group)
	await check_crowd_windup_occlusion(group)
	await check_crowd_windup_range(group)
	await check_crowd_windup_focus(group)
	var wall_handoff := OS.get_cmdline_user_args().has("--wall-handoff-ragdolls")
	var packed := wall_handoff or OS.get_cmdline_user_args().has("--packed-ragdolls")
	await launch_ragdolls(group, packed, wall_handoff, actions_stuff)
	var bars := group.get_node_or_null("../ZombieHealthBars") as MultiMeshInstance3D
	if bars != null and bars.multimesh.visible_instance_count != 0:
		failures.append("A lethal hit immediately removes the zombie's overhead bar")
	await measure("simultaneous_ragdolls", 120, group)
	if active_peak != COUNT or first_tick_ragdolls != COUNT:
		failures.append("Expected all 100 ragdolls to run together")
	if mobile_lifetime and group.get_child_count() > 0:
		failures.append("The mobile lifetime must clear the crowd during the death phase")
	if not checked_corpse_fade:
		failures.append("The crowd never reached the corpse fade sample")
	var numbers := lab.get_node_or_null("CombatEffects/ZombieDamageNumbers") as MultiMeshInstance3D
	if numbers == null or peak_damage_glyphs != COUNT * 3:
		failures.append("The batched numbers render all 300 glyphs of the simultaneous hits")
	elif numbers.multimesh.visible_instance_count != 0:
		failures.append("The batched damage numbers expire")
	await measure("corpse_cleanup", 200, group)
	if packed:
		print("CROWD_PACKED_LATE_ACTIVE ", late_active_ragdolls)
		if late_active_ragdolls > 0:
			failures.append("Packed ragdolls beside the wall settle before they despawn")
	if bars != null and bars.multimesh.visible_instance_count != 0:
		failures.append("The batch drops the bars of despawned zombies")
	var clean := group.get_child_count() == 0
	if not clean:
		failures.append("Corpses remain after the cleanup window")
	if not synchronous:
		await check_reset_during_spawn(group)
		if OS.get_cmdline_user_args().has("--roam"):
			await check_crowd_roam(group)
		check_spawn_batch_order(group)
	print("CROWD_END failures=", failures, " renderer=", RenderingServer.get_current_rendering_method(),
		" adapter=", RenderingServer.get_video_adapter_name())
	lab.free()
	quit(0 if failures.is_empty() else 1)

func check_crowd_roam(group: Node) -> void:
	for child in group.get_children():
		child.free()
	lab.reset_player()
	lab.player.set_physics_process(false)
	# A slow renderer may simulate several seconds between the first and last
	# spawn. Start the patrol fixture with the whole crowd in the same state.
	var hold_until_ready := func(zombie: Node):
		zombie.ready.connect(func(): zombie.set_physics_process(false), CONNECT_ONE_SHOT)
	group.child_entered_tree.connect(hold_until_ready)
	lab.get_node("HUD/SpawnCrowd").pressed.emit()
	for frame in 180:
		await process_frame
		if group.get_child_count() == COUNT:
			break
	group.child_entered_tree.disconnect(hold_until_ready)
	lab.player.global_position = Vector3(34.0, 0.02, 34.0)
	var starts: PackedVector3Array = []
	for zombie: ZOMBIE in group.get_children():
		starts.append(zombie.global_position)
		zombie.set_physics_process(true)
	await measure("crowd_roam", 300)
	var moved := 0
	var peak_radius := 0.0
	var outside := 0
	var pending_floor: Array[ZOMBIE] = []
	for i in group.get_child_count():
		var zombie := group.get_child(i) as ZOMBIE
		moved += int(zombie.global_position.distance_to(starts[i]) > 0.5)
		peak_radius = maxf(peak_radius, zombie.global_position.distance_to(zombie._roam_origin))
		if zombie._target_aggressive:
			outside += 1
		elif not zombie.is_on_floor():
			pending_floor.append(zombie)
	# A packed capsule can temporarily report only a side collision on the
	# grass. Require floor contact to return while it stays within the margin.
	for tick in 4:
		for i in range(pending_floor.size() - 1, -1, -1):
			var zombie := pending_floor[i]
			if zombie._target_aggressive or absf(zombie.global_position.y) > zombie.safe_margin:
				outside += 1
				pending_floor.remove_at(i)
			elif zombie.is_on_floor():
				pending_floor.remove_at(i)
		if pending_floor.is_empty() or tick == 3:
			break
		await physics_frame
	outside += pending_floor.size()
	if group.get_child_count() != COUNT or moved < 90 or peak_radius > 10.05 or outside != 0:
		failures.append("The 100-zombie patrol stays on the floor and moves within its spawn radius")
	print("CROWD_ROAM moved=", moved, " max_radius=", peak_radius, " chasing_or_off_floor=", outside)
	await check_packed_patrol(group)
	await check_crowd_sight_deadline(group)

func check_packed_patrol(group: Node) -> void:
	for zombie: ZOMBIE in group.get_children():
		zombie.set_physics_process(false)
	var follower := group.get_child(0) as ZOMBIE
	var blocker := group.get_child(1) as ZOMBIE
	var start := Vector3(-25.0, 0.02, -25.0)
	var destination := start + Vector3.BACK * 6.0
	for keep_blocked in [false, true]:
		follower.global_position = start
		blocker.global_position = start + Vector3.BACK * 1.20
		follower.velocity = Vector3.ZERO
		follower._roam_destination = destination
		follower._roam_blocked_seconds = 0.0
		follower.set_physics_process(true)
		for i in 35:
			await physics_frame
			if follower.is_on_wall() and follower.get_real_velocity().length_squared() < 0.01:
				break
		var skipped := 0
		var samples := follower.ragdoll.sample_count
		for i in 8:
			await physics_frame
			skipped += int(follower._skipped_blocked_step)
		if skipped != 6 or follower.ragdoll.sample_count - samples != 8 or not follower._roam_destination.is_finite():
			failures.append("A packed patrol retries at 15 Hz while retaining its route and every pose sample")
		var blocked_position := follower.global_position
		if keep_blocked:
			for i in 16:
				await physics_frame
				if not follower._roam_destination.is_finite():
					break
			if follower._roam_destination.is_finite() or follower._living_state(follower.animation.current_animation) != ZOMBIE.IDLE:
				failures.append("A sustained blockage ends the patrol leg even when collision retries are staggered")
		else:
			blocker.global_position += Vector3.RIGHT * 2.0
			await physics_frame
			if follower._skipped_blocked_step:
				failures.append("A moving blocker wakes the patrol collision check on the first tick")
			for i in 4:
				await physics_frame
			if follower.global_position.z - blocked_position.z < 0.12 or follower._roam_destination != destination:
				failures.append("The patrol resumes its original leg when the blocking zombie moves away")
		print("CROWD_PACKED_PATROL persistent=", keep_blocked, " skipped=", skipped,
			" active=", follower._roam_destination.is_finite())
		follower.set_physics_process(false)

func check_crowd_sight_deadline(group: Node) -> void:
	var player: CharacterBody3D = lab.player
	var zombie := group.get_child(0) as ZOMBIE
	var start := Vector3(25.0, 0.02, -25.0)
	var open := start + Vector3.BACK * 1.5
	var hidden := start + Vector3.BACK * 3.0
	var remembered := open + Vector3.RIGHT * 0.5
	var wall := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(4.0, 3.0, 0.20)
	collider.shape = box
	wall.add_child(collider)
	wall.position = start + Vector3(0.0, 1.5, 2.0)
	lab.add_child(wall)
	await physics_frame
	await physics_frame
	var stride := roundi(Engine.physics_ticks_per_second / ZOMBIE.LAB_CROWD_SIGHT_HZ)
	var observed: Array[bool] = []
	for scenario in [[false, false], [true, true], [false, true], [true, false]]:
		var was_aggressive: bool = scenario[0]
		var visible: bool = scenario[1]
		var delay := ZOMBIE.LAB_SIGHT_LOSS_DELAY if was_aggressive else ZOMBIE.LAB_SIGHT_DELAY
		zombie.global_position = start
		zombie.velocity = Vector3.ZERO
		player.global_position = open if visible else hidden
		zombie._target_aggressive = was_aggressive
		zombie._target_visible = not was_aggressive
		zombie._last_seen_position = remembered
		zombie._sight_state_seconds = delay - 1.0 / Engine.physics_ticks_per_second
		zombie._attack_cooldown = 10.0
		# The deadline lands on this tick. The next routine sight ray is a tick later.
		zombie._crowd_slot = (Engine.get_physics_frames() + 1) % stride
		zombie.set_physics_process(true)
		await physics_frame
		zombie.set_physics_process(false)
		observed.append(zombie._target_aggressive)
		var expected_point := open if visible else remembered
		if (zombie._target_aggressive != visible or zombie._target_visible != visible
				or zombie._last_seen_position != expected_point or zombie._sight_state_seconds != 0.0):
			failures.append("Crowd sight deadline must validate current cover (was aggressive %s, now visible %s)"
				% [was_aggressive, visible])
	print("CROWD_SIGHT_DEADLINE states=", observed)
	if stride > 1:
		await check_crowd_sight_interruption(zombie, player, start, open, hidden, stride)
	wall.free()

func check_crowd_sight_interruption(zombie: ZOMBIE, player: CharacterBody3D, start: Vector3,
		open: Vector3, hidden: Vector3, stride: int) -> void:
	var state_seconds: Array[float] = []
	for was_aggressive in [false, true]:
		zombie.global_position = start
		zombie.velocity = Vector3.ZERO
		zombie._target_aggressive = was_aggressive
		zombie._target_visible = was_aggressive
		zombie._last_seen_position = open
		zombie._sight_state_seconds = 0.0
		zombie._attack_cooldown = 10.0
		player.global_position = hidden if was_aggressive else open
		# Let a scheduled scan start the timer. Interrupt it on the next tick,
		# before the next regular scan.
		zombie._crowd_slot = Engine.get_physics_frames() % stride
		zombie.set_physics_process(true)
		await physics_frame
		if zombie._sight_state_seconds <= 0.0 or zombie._target_visible == was_aggressive:
			failures.append("The scheduled crowd scan must start a pending sight transition")
		player.global_position = open if was_aggressive else hidden
		await physics_frame
		state_seconds.append(zombie._sight_state_seconds)
		if zombie._target_aggressive != was_aggressive or zombie._target_visible != was_aggressive \
				or zombie._sight_state_seconds > 0.0:
			failures.append("Brief cover changes must reset a pending crowd sight timer (was aggressive %s)" % was_aggressive)
		zombie.set_physics_process(false)
	print("CROWD_SIGHT_INTERRUPTION pending_seconds=", state_seconds)

func check_zombie_dust() -> void:
	var dust := lab.get_node_or_null("ZombieStepDust") as MultiMeshInstance3D
	if dust == null:
		failures.append("The Lab has one batched zombie step-dust renderer")
		return
	if chase_dust_peak == 0:
		failures.append("Actual chasing zombies emit dust on the grass")
	print("CROWD_ZOMBIE_DUST chase_peak=", chase_dust_peak)
	dust.clear()
	lab._on_zombie_step(Vector3(0.0, 2.0, 0.0))
	lab._on_zombie_step(Vector3(51.0, 0.0, 0.0))
	for i in COUNT:
		lab._on_zombie_step(Vector3(i % 10 - 4.5, 0.0, floori(i / 10.0) - 4.5))
	dust._process(0.0)
	if dust.multimesh.visible_instance_count != COUNT or dust.multimesh.mesh.get_surface_count() != 1:
		failures.append("One batch draws 100 grounded steps and rejects unsupported steps")
	dust.clear()
	if dust.multimesh.visible_instance_count != 0 or dust.is_processing():
		failures.append("Clearing the crowd dust removes all instances and stops processing")

func launch_ragdolls(group: Node, packed: bool, wall_handoff: bool, actions_stuff: bool) -> void:
	var wall_members := COUNT
	if wall_handoff:
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("--wall-handoff-members="):
				wall_members = clampi(int(arg.trim_prefix("--wall-handoff-members=")), 0, COUNT)
	if packed:
		var wall := StaticBody3D.new()
		var collider := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(0.30, 3.0, 96.0 if wall_handoff else 18.0)
		collider.shape = box
		wall.add_child(collider)
		wall.position = Vector3(4.5, 1.5, 0)
		lab.add_child(wall)
		await physics_frame
		await physics_frame
	var spacing := 0.9 if packed else 4.0
	var start := spacing * 4.5
	var styled := 0
	for i in COUNT:
		var zombie := group.get_child(i) as ZOMBIE
		var clip := ZOMBIE.ActionsStuff.IDLE if actions_stuff else ZOMBIE.IDLE
		var start_time := 0.0
		if wall_handoff and i < wall_members:
			var pose: Array
			if actions_stuff:
				if zombie.is_baby:
					pose = AS_BABY_113_WALL_POSE if group.full_actions_stuff_available else AS_BABY_WALL_POSE
				else:
					var poses := AS_ADULT_113_WALL_POSES if group.full_actions_stuff_available else AS_ADULT_WALL_POSES
					pose = poses[i % poses.size()]
				start_time = zombie.animation.get_animation(pose[0]).length * float(pose[2]) / 16.0
			else:
				pose = WALL_HANDOFF_POSES[2 if zombie.is_baby else i % WALL_HANDOFF_POSES.size()]
				start_time = float(pose[2]) / 30.0
			var wall_x := 4.35 - zombie._live_capsule.radius - 0.02
			zombie.global_position = Vector3(wall_x, 0.02, (i - 49.5) * spacing)
			zombie.rotation.y = TAU * float(pose[1]) / 16.0
			clip = pose[0]
		else:
			# Leave the rest of the same 100-zombie burst in open space.
			var grid_offset := start * 2.0 if wall_handoff else start
			zombie.global_position = Vector3(i % 10 * spacing - grid_offset, 0.02, int(i / 10) * spacing - start)
			if packed:
				zombie.rotation.y = atan2(-zombie.position.x, -zombie.position.z)
		zombie.velocity = Vector3.ZERO
		zombie.reset_physics_interpolation()
		if packed:
			# Start from a known pose and remove teleport velocity.
			zombie.animation.stop()
			zombie.ragdoll.skeleton.reset_bone_poses()
			zombie.animation.play(clip, 0.0)
			zombie.animation.advance(0.0)
			if wall_handoff and i < wall_members:
				zombie.animation.seek(start_time, true)
			zombie.ragdoll.sample(1.0 / 60.0)
			zombie.ragdoll.sample(1.0 / 60.0)
		styled += int(zombie.animation.current_animation in ACTIONS_STUFF_CLIPS)
	if actions_stuff and packed:
		print("CROWD_AS_DEATH_POSES ", styled)
		if styled != COUNT:
			failures.append("Every prepared actor must carry an A&S pose into death")
	# This code runs inside the physics signal. The next signal observes the
	# completed lethal tick even when multiple physics steps share one render.
	var death_tick := Engine.get_physics_frames()
	physics_frame.connect(func():
		var adults := 0
		var babies := 0
		for zombie: ZOMBIE in group.get_children():
			if zombie.ragdoll.running:
				adults += int(not zombie.is_baby)
				babies += int(zombie.is_baby)
		first_tick_ragdolls = adults + babies
		var steps := Engine.get_physics_frames() - death_tick
		print("CROWD_FIRST_DEATH_TICK adults=", adults, " babies=", babies, " steps=", steps)
		if steps != 1:
			failures.append("The first ragdoll sample must follow the lethal tick")
	, CONNECT_ONE_SHOT)
	var hit_start := Time.get_ticks_usec()
	for zombie: ZOMBIE in group.get_children():
		zombie.take_hit(100, Vector3.RIGHT, Vector2.ZERO, 0.0, 1150.0, ZOMBIE.DeathStrike.SABRE_FINISHER)
	if wall_handoff:
		# Register during the physics signal, before the actor handoffs run.
		var started := Time.get_ticks_usec()
		var hit_ms := (started - hit_start) / 1000.0
		process_frame.connect(func():
			var elapsed := (Time.get_ticks_usec() - started) / 1000.0
			var blended := 0
			for zombie: ZOMBIE in group.get_children():
				blended += int(zombie.ragdoll._wall_handoff_frame >= 0)
			print("CROWD_WALL_HANDOFF ", JSON.stringify({"blended": blended, "wall_members": wall_members,
				"hit_ms": hit_ms, "after_hits_to_process_ms": elapsed, "lethal_burst_ms": hit_ms + elapsed}))
			if blended != wall_members:
				failures.append("The wall fixture must correct each configured wall member")
		, CONNECT_ONE_SHOT)

func spawn_mixed_crowd(group: Node, synchronous: bool) -> void:
	var adult := lab.get_node("HUD/SpawnZombie") as Button
	var baby := lab.get_node("HUD/SpawnBabyZombie") as Button
	if adult.disabled or baby.disabled:
		failures.append("The mixed crowd needs both of the verified zombie rigs")
		return
	lab.get_node("HUD/BaseZombieToggle").button_pressed = true
	for i in COUNT:
		# One baby per group of five keeps both rigs distributed across the crowd.
		var button := baby if (i + 1) % (COUNT / MIXED_BABIES) == 0 else adult
		button.pressed.emit()
		if not synchronous and button == baby:
			await process_frame
	lab.get_node("HUD/BaseZombieToggle").button_pressed = false
	var babies := group.get_children().filter(func(zombie): return zombie.is_baby).size()
	var adults := group.get_child_count() - babies
	print("CROWD_AGE_MIX adults=", adults, " babies=", babies)
	if babies != MIXED_BABIES or adults != COUNT - MIXED_BABIES:
		failures.append("The mixed crowd should contain 80 adults and 20 babies")

func spawn_synchronously(group: Node) -> void:
	var spawn := lab.get_node("HUD/SpawnZombie") as Button
	var started := Time.get_ticks_usec()
	for i in COUNT:
		spawn.pressed.emit()
	print("CROWD_SPAWN_SYNC ", JSON.stringify({"count": group.get_child_count(),
		"burst_ms": (Time.get_ticks_usec() - started) / 1000.0}))

func check_spawn_batch_order(group: Node) -> void:
	var expected: Array[Vector3] = []
	for batched in [false, true]:
		for child in group.get_children():
			child.free()
		var positions: Array[Vector3] = []
		for frame in 6:
			# Repeat the same corner spawn, including a new player heading
			# and an existing zombie that moved between batches.
			lab.player.global_position = Vector3(48.9 - 0.02 * frame, 0.0, 48.9 - 0.05 * frame)
			lab.player.visual.rotation.y = 0.37 + 0.01 * frame
			if frame > 0:
				group.get_child(0).position.z -= 0.025
			if batched:
				var facing := Basis(Vector3.UP, lab.player.visual.rotation.y)
				var result: Dictionary = group.spawn_batch(lab.player, facing, lab.get_node("CombatEffects"),
					false, 5, Time.get_ticks_usec() + 1000000)
				if result.blocked or result.count != 5:
					failures.append("A corner batch with free slots creates all five zombies")
					return
			else:
				for i in 5:
					if not lab._spawn_one_zombie(false):
						failures.append("The reference single-spawn path finds a free slot")
						return
		for zombie in group.get_children():
			positions.append(zombie.position)
		if batched and positions != expected:
			failures.append("Batch search preserves individual spawn positions and order at the corner")
		expected = positions
	print("CROWD_CORNER_PARITY samples=", expected.size())
	# Moving one live zombie can free an earlier candidate even within the
	# same physics tick and with the same player position and heading.
	for zombie in group.get_children():
		zombie.free()
	lab.player.global_position = Vector3.ZERO
	if not lab._spawn_one_zombie(false):
		failures.append("The spawn-search fixture places its first zombie")
		return
	var first := group.get_child(0) as ZOMBIE
	var vacant := first.position
	first.position += Vector3.RIGHT * 5.0
	if not lab._spawn_one_zombie(false) or group.get_child(1).position != vacant:
		failures.append("Single spawn reuses an earlier spot vacated within the same tick")
		return
	# Both actors fit in opposite corners of one grid cell. Only the older
	# actor blocks the preferred slot, even across the diagonal cell boundary.
	var second := group.get_child(1) as ZOMBIE
	for shift in [Vector3.ZERO, Vector3(-1.25, 0, -1.25)]:
		first.position = Vector3(1.10, 0, 1.10) + shift
		second.position = Vector3(0.04, 0, 0.04) + shift
		var preferred := first.position + Vector3(0.2, 0, 0.2)
		var origin := preferred - Vector3(0.42, 0, 1.78)
		var search = group._spawn_search_for(origin, Basis.IDENTITY)
		var blocked: Vector3 = group._find_spawn_point(origin, Basis.IDENTITY, search)
		if blocked.distance_to(first.position) < 1.25:
			failures.append("An older occupant in a shared diagonal cell still blocks spawning")
		first.position += Vector3.RIGHT * 5.0
		search = group._spawn_search_for(origin, Basis.IDENTITY)
		var reopened: Vector3 = group._find_spawn_point(origin, Basis.IDENTITY, search)
		if not reopened.is_equal_approx(preferred):
			failures.append("The far corner of a shared cell leaves the preferred slot available")

func spawn_crowd(group: Node) -> void:
	lab.get_node("HUD/Settings").button_pressed = true
	lab.get_node("HUD/Tab0").pressed.emit()
	var button := lab.get_node_or_null("HUD/SpawnCrowd") as Button
	if button == null or not button.is_visible_in_tree() or button.disabled:
		failures.append("The Lab provides an enabled crowd spawn control")
		return
	var base_health := lab.get_node("HUD/BaseZombieToggle") as CheckButton
	base_health.button_pressed = true
	frame_ms.clear()
	lab.get_node("HUD/Settings").button_pressed = false
	var started := Time.get_ticks_usec()
	button.pressed.emit()
	var immediate_count := group.get_child_count()
	base_health.button_pressed = false
	var previous_count := immediate_count
	var largest_batch := 0
	var frames := 0
	while group.get_child_count() < COUNT and frames < 120:
		await process_frame
		var count := group.get_child_count()
		largest_batch = maxi(largest_batch, count - previous_count)
		previous_count = count
		frames += 1
		if frames == 1:
			button.pressed.emit()
	if immediate_count != 0 or largest_batch < 1 or largest_batch > 5:
		failures.append("Crowd spawn should pace allocation over process frames")
	if button.disabled or group.get_child_count() != COUNT:
		failures.append("One crowd request should finish and reenable its button")
	if not group.get_children().all(func(zombie): return zombie.max_health == ZOMBIE.BASE_HEALTH):
		failures.append("The crowd uses the HP mode selected when the request began")
	for i in 3:
		await process_frame
	if group.get_child_count() != COUNT:
		failures.append("A repeated click during an active crowd should not queue another crowd")
	print("CROWD_SPAWN_PACED ", JSON.stringify({"count": group.get_child_count(),
		"frames": frames, "largest_batch": largest_batch, "wall_ms": (Time.get_ticks_usec() - started) / 1000.0,
		"frame_ms": stats(frame_ms)}))

func check_health_bars(group: Node) -> void:
	var batch := group.get_node_or_null("../ZombieHealthBars") as MultiMeshInstance3D
	if batch == null:
		failures.append("MechanicLab batches its overhead health bars")
		return
	if batch.multimesh.visible_instance_count != COUNT:
		failures.append("All 100 living zombies have an overhead health bar")
	var first = group.get_child(0)
	var second = group.get_child(1)
	var first_slot: int = first._feedback.bar_slot
	var second_slot: int = second._feedback.bar_slot
	first.take_hit(1, Vector3.RIGHT, Vector2.ZERO, 0.0)
	# The dummy renderer does not store the instance transforms or custom data.
	# Read the hit state before a slow render frame can advance the delayed fill.
	var headless := DisplayServer.get_name() == "headless"
	var first_bar: Color = batch._fills[first_slot] if headless else batch.multimesh.get_instance_custom_data(first_slot)
	var second_bar: Color = batch._fills[second_slot] if headless else batch.multimesh.get_instance_custom_data(second_slot)
	var expected := float(first.health) / float(first.max_health)
	if not is_equal_approx(first_bar.r, expected) or not is_equal_approx(first_bar.g, 1.0) \
			or not is_equal_approx(second_bar.r, 1.0):
		failures.append("Expected independent hit and delayed fills: got %s and %s" % [first_bar, second_bar])
	await process_frame
	await process_frame
	var position: Vector3 = batch._positions[first_slot] if headless else batch.multimesh.get_instance_transform(first_slot).origin
	var centre := batch.to_global(position)
	if centre.distance_to(first.global_position + Vector3.UP * 2.16) > 0.15:
		failures.append("Expected the bar to follow the zombie: got %s above %s" % [centre, first.global_position])
	# The delayed fill runs on elapsed time, so a high render rate must
	# get the same time to settle as a 60 Hz run.
	await create_timer(0.30).timeout
	first_bar = batch._fills[first_slot] if headless else batch.multimesh.get_instance_custom_data(first_slot)
	if not is_equal_approx(first_bar.g, expected):
		failures.append("The delayed fill catches up to the target's current health")
	first.take_hit(2, Vector3.RIGHT, Vector2.ZERO, 0.0)
	var feedback = first._feedback
	var next_health := float(first.health) / float(first.max_health)
	feedback._process(0.22)
	var first_display: Color = batch._fills[first_slot]
	if not is_equal_approx(first_display.r, next_health) or not is_equal_approx(first_display.g, expected):
		failures.append("A hitch at contact preserves the delayed fill on its first displayed frame")
	feedback._process(0.10)
	feedback._process(0.05)
	var after_delay: Color = batch._fills[first_slot]
	if not is_equal_approx(after_delay.g, maxf(next_health, expected - 0.03 * 1.9)):
		failures.append("The delayed fill drains only for the elapsed portion after the hold")
	feedback._process(0.22)
	var settled: Color = batch._fills[first_slot]
	if not is_equal_approx(settled.g, next_health) or feedback.is_processing():
		failures.append("The delayed fill settles after a later hitch and stops updating")
	if not headless and not batch.multimesh.get_instance_custom_data(first_slot).is_equal_approx(settled):
		failures.append("The renderer receives the settled fill of the hit zombie")

func check_crowd_melee(group: Node) -> void:
	var starting_health: int = lab.player_health
	var attacks: Array[int] = []
	var record_hit := func(amount: int): attacks.append(amount)
	group.player_hit.connect(record_hit)
	await measure("crowd_melee", 300)
	group.player_hit.disconnect(record_hit)
	var adult_hits := attacks.count(6)
	var baby_hits := attacks.count(ZOMBIE.BABY_MELEE_DAMAGE)
	var damage := adult_hits * 6 + baby_hits * ZOMBIE.BABY_MELEE_DAMAGE
	if group.get_child_count() != COUNT or attacks.size() < 20 or adult_hits + baby_hits != attacks.size() \
			or lab.player_health != starting_health - damage or (not mixed_crowd and baby_hits != 0):
		failures.append("The packed crowd keeps attacking at its verified damage per hit")
	if mixed_crowd and (adult_hits == 0 or baby_hits == 0):
		failures.append("Both ages attack the player in the mixed crowd")
	print("CROWD_MELEE_HITS ", attacks.size(), " adults=", adult_hits, " babies=", baby_hits)
	lab.reset_player()

func check_blocked_chase(group: Node) -> void:
	lab.reset_player()
	var wall := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(8.0, 3.0, 0.2)
	collider.shape = shape
	wall.add_child(collider)
	lab.add_child(wall)
	wall.position = Vector3(0, 1, -2.0)
	var zombie = group.get_child(0)
	for i in group.get_child_count():
		var member = group.get_child(i)
		member.global_position = Vector3(12.0 + i % 10 * 2.0, 0.02, -15.0 + int(i / 10) * 2.0)
		member.velocity = Vector3.ZERO
		member.set_physics_process(i == 0)
	zombie.global_position = Vector3(0, 0.02, -3.5)
	zombie.animation.play(ZOMBIE.IDLE, 0.0)
	zombie.animation.advance(0.0)
	for i in 45:
		await physics_frame
	var samples: int = zombie.ragdoll.sample_count
	var last_position: Vector3 = zombie.global_position
	var skipped_ticks := 0
	for i in 30:
		await physics_frame
		if zombie.get("_skipped_blocked_step") == true:
			skipped_ticks += 1
	var pose_steps: int = zombie.ragdoll.sample_count - samples
	if skipped_ticks < 14 or skipped_ticks > 16 or pose_steps != 30 \
			or zombie.global_position.distance_to(last_position) > 0.02:
		failures.append("A blocked crowd zombie should alternate collision checks and retain every pose sample")
	wall.free()
	for i in 16:
		await physics_frame
	if zombie.global_position.z <= last_position.z + 0.4:
		failures.append("A blocked zombie did not resume when the wall was removed")
	# Keep the packed retry and hidden-target checks in a lane with no side route.
	# Residual player motion from the melee fixture changes the approach
	# angle and can wake a retry. Hold a centered target until the hidden walk.
	var player: CharacterBody3D = lab.player
	var player_origin := player.global_position
	player.set_physics_process(false)
	player.global_position = Vector3(0.0, 0.0, 0.4)
	var lane := Node3D.new()
	lab.add_child(lane)
	var side_shape := BoxShape3D.new()
	side_shape.size = Vector3(0.20, 0.7, 4.0)
	for side in [-1.0, 1.0]:
		var panel := StaticBody3D.new()
		var side_collider := CollisionShape3D.new()
		side_collider.shape = side_shape
		panel.add_child(side_collider)
		lane.add_child(panel)
		panel.position = Vector3(0.59 * side, 0.35, -2.4)
	var blocker := group.get_child(1) as ZOMBIE
	blocker.global_position = Vector3(0, 0.02, -2.0)
	zombie.global_position = Vector3(0, 0.02, -3.5)
	zombie.velocity = Vector3.ZERO
	for i in 45:
		await physics_frame
	samples = zombie.ragdoll.sample_count
	last_position = zombie.global_position
	var packed_skips := 0
	var alert_retries := 0
	var settled_retries := 0
	var held_retries := 0
	for i in 40:
		var alert_before := ZOMBIE.is_alert_loop(zombie.animation.current_animation)
		var phase_before: float = zombie.animation.current_animation_position
		await physics_frame
		packed_skips += int(zombie.get("_skipped_blocked_step") == true)
		if alert_before and zombie._skipped_blocked_step and ZOMBIE.is_alert_loop(zombie.animation.current_animation):
			alert_retries += 1
			settled_retries += int(zombie.animation.current_animation == ZOMBIE.ActionsStuff.ALERT_SETTLED)
			if phase_before == zombie.animation.current_animation_position:
				held_retries += 1
	if zombie.actions_stuff_animation and zombie._actions_has_alert:
		print("CROWD_ALERT retries=", alert_retries, " held=", held_retries, " settled=", settled_retries)
		if alert_retries < 20 or held_retries > 0 or settled_retries == 0:
			failures.append("The packed A&S alert must keep animating between collision retries")
	# This lane has two fixed sides and a stationary single blocker. At 60 Hz
	# the settled queue retries every eighth tick. Open patrols still use 15 Hz.
	if not zombie._stationary_single or packed_skips != 35 or zombie.ragdoll.sample_count - samples != 40:
		failures.append("The settled single-file queue retries five times in 40 ticks and samples every pose")
	# Put a screen behind the blocker. Movement behind it should never
	# change the chaser's destination or wake its packed collision retries.
	var screen := StaticBody3D.new()
	var screen_shape := CollisionShape3D.new()
	screen_shape.shape = shape
	screen.add_child(screen_shape)
	screen.position = Vector3(0, 1, -1.0)
	lab.add_child(screen)
	for i in 8:
		await physics_frame
	var last_seen: Vector3 = zombie._last_seen_position
	var hidden_pose_start: int = zombie.ragdoll.sample_count
	var hidden_skips := 0
	for i in 32:
		player.global_position.x += -0.15 if i < 16 else 0.15
		await physics_frame
		hidden_skips += int(zombie._skipped_blocked_step)
	var hidden_poses: int = zombie.ragdoll.sample_count - hidden_pose_start
	if zombie._target_visible or not zombie._target_aggressive \
			or zombie._last_seen_position != last_seen or not zombie._stationary_single or hidden_skips != 28 or hidden_poses != 32:
		failures.append("Hidden player movement keeps the last-seen destination, four single-file retries in 32 ticks and every pose sample")
	print("CROWD_BLOCKED_HIDDEN skips=", hidden_skips, " samples=", hidden_poses, " last_seen=", zombie._last_seen_position)
	screen.free()
	player.global_position = player_origin
	player.set_physics_process(true)
	for i in 8:
		await physics_frame
	blocker.global_position.x += 3.0
	await physics_frame
	await physics_frame
	if zombie.get("_skipped_blocked_step") == true:
		failures.append("Moving the blocking zombie causes an immediate collision retry")
	await physics_frame
	if zombie.global_position.z <= last_position.z + 0.01:
		failures.append("The chaser resumes as soon as the physics space clears the blocker")
	lane.free()
	for member in group.get_children():
		member.set_physics_process(true)
	print("CROWD_BLOCKED wall_skips=", skipped_ticks, " samples=", pose_steps, " packed_skips=", packed_skips)

func check_crowd_windup_occlusion(group: Node) -> void:
	var player: CharacterBody3D = lab.player
	player.set_physics_process(false)
	for member in group.get_children():
		member.set_physics_process(false)
	var zombie := group.get_child(0) as ZOMBIE
	zombie.global_position = player.global_position + Vector3.FORWARD * 1.34
	zombie.velocity = Vector3.ZERO
	zombie.rotation.y = 0.0
	zombie.animation.play(ZOMBIE.IDLE, 0.0)
	zombie.animation.advance(0.0)
	zombie._attack_cooldown = 1.0
	zombie.set_physics_process(true)
	for i in 5:
		await physics_frame
	if not zombie._target_visible or not zombie._target_aggressive:
		failures.append("The crowd windup fixture starts with a visible aggressive target")
	zombie.set_physics_process(false)
	var wall := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(3.0, 3.0, 0.15)
	collider.shape = box
	wall.add_child(collider)
	wall.position = Vector3(player.global_position.x, 1.5, player.global_position.z - 0.67)
	lab.add_child(wall)
	for i in 3:
		await physics_frame
	var windups: Array[Vector3] = []
	var listen := func(point: Vector3, contact: bool):
		if not contact:
			windups.append(point)
	zombie.melee_audio.connect(listen)
	# Give the zombie one physics tick before its next scheduled sight ray.
	var stride := roundi(Engine.physics_ticks_per_second / ZOMBIE.LAB_CROWD_SIGHT_HZ)
	zombie._crowd_slot = (Engine.get_physics_frames() + 2) % stride
	zombie._attack_cooldown = 0.0
	zombie.set_physics_process(true)
	await physics_frame
	var hidden_windups := windups.size()
	if hidden_windups != 0 or zombie._living_state(zombie.animation.current_animation) == ZOMBIE.ATTACK or zombie._attack_cooldown > 0.0:
		failures.append("A wall inserted between crowd sight checks prevents the windup and its sound")
	wall.free()
	for i in 12:
		await physics_frame
		if windups.size() > hidden_windups:
			break
	if windups.size() - hidden_windups != 1 or zombie._living_state(zombie.animation.current_animation) != ZOMBIE.ATTACK:
		failures.append("The zombie starts one windup when the player's path is clear again")
	print("CROWD_OCCLUDED_WINDUP hidden=", hidden_windups, " visible=", windups.size() - hidden_windups)
	zombie.melee_audio.disconnect(listen)
	player.set_physics_process(true)
	for member in group.get_children():
		member.set_physics_process(true)

func check_crowd_windup_range(group: Node) -> void:
	var player: CharacterBody3D = lab.player
	var player_origin := player.global_position
	player.set_physics_process(false)
	for member in group.get_children():
		member.set_physics_process(false)
	var zombie := group.get_child(0) as ZOMBIE
	var windups: Array[Vector3] = []
	var listen := func(point: Vector3, contact: bool):
		if not contact:
			windups.append(point)
	zombie.melee_audio.connect(listen)
	var stride := roundi(Engine.physics_ticks_per_second / ZOMBIE.LAB_CROWD_SIGHT_HZ)
	# The sidestep stays within horizontal reach but leaves the swing cone.
	for escape in [Vector3.BACK * 1.0, Vector3.UP * 2.05, Vector3(0.65, 0.0, -0.22)]:
		player.global_position = player_origin
		zombie.global_position = player_origin + Vector3.FORWARD * 1.34
		zombie.velocity = Vector3.ZERO
		zombie.rotation.y = 0.0
		zombie.animation.play(ZOMBIE.IDLE, 0.0)
		zombie.animation.advance(0.0)
		zombie._attack_cooldown = 1.0
		zombie.set_physics_process(true)
		for i in 5:
			await physics_frame
		var remembered := zombie._last_seen_position
		if not zombie._target_aggressive or not zombie._target_visible or not remembered.is_equal_approx(player_origin):
			failures.append("The zombie sees the player in reach before the crowd range fixture moves them")
		windups.clear()
		player.global_position += escape
		zombie._crowd_slot = (Engine.get_physics_frames() + 2) % stride
		zombie._attack_cooldown = 0.0
		await physics_frame
		var escaped_windups := windups.size()
		if escaped_windups != 0 or zombie._attack_cooldown > 0.0:
			failures.append("A target escaping reach or facing between sight samples prevents a windup: %s" % escape)
		player.global_position = player_origin
		for i in 8:
			await physics_frame
			if windups.size() > escaped_windups:
				break
		if windups.size() - escaped_windups != 1 or zombie._living_state(zombie.animation.current_animation) != ZOMBIE.ATTACK:
			failures.append("The zombie starts one windup when the target is back in reach: %s" % escape)
		print("CROWD_WINDUP_RANGE escape=", escape, " invalid=", escaped_windups,
			" valid=", windups.size() - escaped_windups)
	zombie.melee_audio.disconnect(listen)
	player.set_physics_process(true)
	for member in group.get_children():
		member.set_physics_process(true)

func check_crowd_windup_focus(group: Node) -> void:
	var player: CharacterBody3D = lab.player
	var player_origin := player.global_position
	player.set_physics_process(false)
	for member in group.get_children():
		member.set_physics_process(false)
	var zombie := group.get_child(0) as ZOMBIE
	var stride := roundi(Engine.physics_ticks_per_second / ZOMBIE.LAB_CROWD_SIGHT_HZ)
	var delta := 1.0 / Engine.physics_ticks_per_second
	var wall := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.52, 3.0, 0.15)
	collider.shape = box
	wall.add_child(collider)
	wall.position = player_origin + Vector3(-0.38, 1.5, -0.67)
	lab.add_child(wall)
	for covered: bool in [false, true]:
		player.global_position = player_origin
		zombie.global_position = player_origin + Vector3.FORWARD * 1.34
		zombie.velocity = Vector3.ZERO
		zombie.rotation.y = 0.0
		zombie.animation.play(ZOMBIE.IDLE, 0.0)
		zombie.animation.advance(0.0)
		zombie._attack_cooldown = 1.0
		zombie.set_physics_process(true)
		for i in stride + 1:
			await physics_frame
		zombie._attack_cooldown = 0.0
		await physics_frame
		if zombie._living_state(zombie.animation.current_animation) != ZOMBIE.ATTACK:
			failures.append("The crowd focus fixture starts a real windup")
			continue
		if covered:
			# The cached target was at a clear point to the right before stepping behind cover.
			player.global_position += Vector3.RIGHT * 0.32
			zombie._crowd_slot = Engine.get_physics_frames() % stride
			await physics_frame
			if not zombie._last_seen_position.is_equal_approx(player.global_position):
				failures.append("The crowd focus fixture samples the clear target before cover")
		var remembered := zombie._last_seen_position
		var yaw := zombie.rotation.y
		var before_release := ZOMBIE.LAB_ATTACK_HIT_SECTION - delta * 0.5
		zombie.animation.seek(before_release, true)
		player.global_position = player_origin + Vector3.RIGHT * (-0.70 if covered else 0.70)
		zombie._crowd_slot = (Engine.get_physics_frames() + 2) % stride
		await physics_frame
		var turned := angle_difference(yaw, zombie.rotation.y)
		if zombie.animation.current_animation_position < ZOMBIE.LAB_ATTACK_HIT_SECTION:
			failures.append("The focus test advances across the authored release marker")
		if covered:
			if zombie._target_visible or not zombie._last_seen_position.is_equal_approx(remembered) or absf(turned) > 0.001:
				failures.append("A last-tick sidestep behind cover stops the windup turn")
		else:
			if not zombie._last_seen_position.is_equal_approx(player.global_position) or turned <= 0.005:
				failures.append("A visible sidestep turns the zombie on the last tick before focus release")
			yaw = zombie.rotation.y
			player.global_position = player_origin + Vector3.LEFT * 0.70
			await physics_frame
			if absf(angle_difference(yaw, zombie.rotation.y)) > 0.001:
				failures.append("Crowd windup focus stops at the authored marker")
		print("CROWD_WINDUP_FOCUS covered=", covered, " turn_rad=", turned)
	wall.free()
	player.global_position = player_origin
	player.set_physics_process(true)
	for member in group.get_children():
		member.set_physics_process(true)

func check_mixed_wave(group: Node) -> void:
	var picker := lab.get_node_or_null("HUD/CrowdComposition") as OptionButton
	if picker == null or picker.disabled or picker.get_selected_id() != 0 or picker.get_item_index(1) < 0:
		failures.append("The Lab offers a mixed wave and defaults to adults")
		return
	var button := lab.get_node("HUD/SpawnCrowd") as Button
	var count := lab.get_node("HUD/CrowdSpawnCount") as OptionButton
	var status := lab.get_node("HUD/SpawnStatus") as Label
	var gait := lab.get_node("HUD/ZombieGait") as OptionButton
	var use_actions := not gait.is_item_disabled(1)
	if use_actions:
		gait.select(1)
		gait.item_selected.emit(1)
	if not lab._select_arena_layout(2):
		failures.append("The mixed wave needs the corner fixture")
		return
	lab.player_health = FIXTURE_HP
	picker.select(picker.get_item_index(1))
	button.pressed.emit()
	if not picker.disabled or not count.disabled or group.get_child_count() != 0:
		failures.append("The cold mixed request locks its options before spawning")
	lab.reset_player()
	if button.disabled or picker.disabled or group.get_child_count() != 0:
		failures.append("Reset cancels a queued mixed request before the first batch")
	lab.player_health = FIXTURE_HP
	var entering_bones := [0]
	var incorrect_entries := [0]
	var verify_bone_entry := func(node: Node) -> void:
		if node is PhysicalBone3D and group.is_ancestor_of(node):
			var rid: RID = node.get_rid()
			entering_bones[0] += 1
			if PhysicsServer3D.body_get_collision_layer(rid) != 2 or PhysicsServer3D.body_get_collision_mask(rid) != 0:
				incorrect_entries[0] += 1
	node_added.connect(verify_bone_entry)
	button.pressed.emit()
	if not picker.disabled or not status.text.contains("Baby Zombie"):
		failures.append("The second cold request reports that baby assets are being prepared")
	# A preset may change the picker, but the in-flight request owns its mix.
	picker.select(picker.get_item_index(0))
	var largest_batch := 0
	var previous := 0
	for i in 280:
		await process_frame
		var spawned := group.get_child_count()
		largest_batch = maxi(largest_batch, spawned - previous)
		previous = spawned
		if not button.disabled:
			break
	node_added.disconnect(verify_bone_entry)
	var babies := 0
	var expected_bones := 0
	for i in group.get_child_count():
		var zombie := group.get_child(i) as ZOMBIE
		babies += int(zombie.is_baby)
		expected_bones += zombie.ragdoll.bodies.size()
		if zombie.is_baby != ((i + 1) % 5 == 0) or (zombie.is_baby and zombie.max_health != ZOMBIE.BASE_HEALTH) \
				or zombie.actions_stuff_animation != use_actions:
			failures.append("Mixed wave age, health or animation differs at spawn %d" % (i + 1))
			break
	if previous != COUNT or babies != MIXED_BABIES or largest_batch > 5 or picker.disabled or button.disabled:
		failures.append("The paced wave must finish with 80 adults and 20 babies")
	if expected_bones == 0 or entering_bones[0] != expected_bones or incorrect_entries[0] > 0:
		failures.append("Packed zombie bones must enter on layer 2 with no collision mask (%d mismatches)" % incorrect_entries[0])
	if physics_interpolation:
		check_wave_skin_bindings(group)
	print("CROWD_MIXED_WAVE_POPULATION adults=", previous - babies, " babies=", babies,
		" largest_batch=", largest_batch, " actions_stuff=", use_actions, " status=", status.text)
	for zombie in group.get_children():
		zombie.free()
	# Simulate a completed preparation without a usable model.
	group._baby_visual = null
	picker.select(picker.get_item_index(1))
	button.pressed.emit()
	await process_frame
	await process_frame
	if group.get_child_count() != 0 or button.disabled or picker.disabled \
			or not status.text.begins_with("Thiếu dữ liệu Baby Zombie"):
		failures.append("A missing baby model must stop the wave before spawning adults")

func check_wave_skin_bindings(group: Node) -> void:
	# Different skeletons use different bone indices. A shared binding may
	# contain immutable rig data, never another actor's physical bodies.
	var first_by_age := {}
	for zombie: ZOMBIE in group.get_children():
		var skin := zombie.ragdoll._skin_interpolation
		if skin == null or skin.bodies.size() != zombie.ragdoll.bodies.size() \
				or skin.bone_ids.size() != skin.bodies.size() or skin.body_to_bone.size() != skin.bodies.size():
			failures.append("A mixed-wave zombie has an incomplete interpolation binding")
			return
		if not skin.bone_ids.is_read_only() or not skin.body_to_bone.is_read_only():
			failures.append("A shared zombie bind pose must be immutable")
			return
		var first = first_by_age.get(zombie.is_baby, skin)
		first_by_age[zombie.is_baby] = first
		if not is_same(skin.bone_ids, first.bone_ids) or not is_same(skin.body_to_bone, first.body_to_bone):
			failures.append("Actors with the same packed rig reuse its bind pose")
			return
		for i in skin.bodies.size():
			var body := skin.bodies[i]
			if not zombie.is_ancestor_of(body) or skin.bone_ids[i] != body.get_bone_id() \
					or (i > 0 and skin.bone_ids[i - 1] >= skin.bone_ids[i]) \
					or not skin.body_to_bone[i].is_equal_approx(body.body_offset.affine_inverse()):
				failures.append("The modifier must drive only its own skeleton in ascending bone order")
				return

func check_corpse_expiry_budget(group: Node) -> void:
	lab._set_combat_audio(false)
	lab.player.set_physics_process(false)
	var budget: int = group.CORPSE_RELEASES_PER_FRAME
	var count := COUNT
	var removed_by_frame: Dictionary[int, int] = {}
	for i in count:
		if not group.spawn(lab.player, Basis.IDENTITY, lab.get_node("CombatEffects"), false, i % 5 == 0, i % 5 == 1):
			failures.append("The expiry fixture needs a complete mixed crowd")
			return
	for i in 75:
		await physics_frame
	for zombie: ZOMBIE in group.get_children():
		zombie.tree_exiting.connect(func():
			var frame := Engine.get_process_frames()
			removed_by_frame[frame] = removed_by_frame.get(frame, 0) + 1)
		zombie.take_hit(zombie.health, Vector3.BACK)
	for i in 2:
		await physics_frame
	var queued := 0
	var inactive := 0
	for zombie: ZOMBIE in group.get_children():
		if not zombie.ragdoll.running:
			failures.append("Every corpse must be simulating immediately before the expiry test")
			return
		# Place the synchronized cohort on its normal expiry tick while all rigs are active.
		zombie._update_death(zombie.corpse_lifetime - zombie._corpse_age)
		if zombie.is_queued_for_deletion():
			queued += 1
		else:
			var stopped := not zombie.ragdoll.running and not zombie.ragdoll.simulator.is_simulating_physics()
			var collision_disabled := zombie.ragdoll.bodies.values().all(func(body: PhysicalBone3D):
				return PhysicsServer3D.body_get_collision_layer(body.get_rid()) == 0)
			inactive += int(not zombie.visible and stopped and collision_disabled
				and not zombie.is_processing() and not zombie.is_physics_processing())
	if queued != budget or inactive != count - budget:
		failures.append("Expiry must free at most %d actors now and hide and deactivate the rest (%d queued, %d inactive)"
			% [budget, queued, inactive])
	# At 30 FPS multiple physics steps can share one destruction budget.
	var expected_batches := ceili(float(count) / budget)
	for i in expected_batches * 3 + 2:
		await process_frame
		if group.get_child_count() == 0:
			break
	if group.get_child_count() != 0 or not group._expired_corpses.is_empty() \
			or removed_by_frame.size() != expected_batches or int(removed_by_frame.values().max()) > budget:
		failures.append("The budget must cover every destruction frame and the queue must drain")
	print("CROWD_EXPIRY queued=", queued, " inactive=", inactive, " removed_by_frame=", removed_by_frame)

func check_crowd_counts(group: Node) -> void:
	var picker := lab.get_node_or_null("HUD/CrowdSpawnCount") as OptionButton
	if picker == null or picker.disabled or picker.get_selected_id() != COUNT:
		failures.append("Crowd count is selectable and defaults to 100")
		return
	var button := lab.get_node("HUD/SpawnCrowd") as Button
	var status := lab.get_node("HUD/SpawnStatus") as Label
	var floor := lab.get_node("HUD/FloorSurface") as OptionButton
	var effects := lab.get_node("HUD/ImpactFxButton") as Button
	status.text = "Không tải được dữ liệu Prime Enchanter's Gauntlets đã xác minh trong MD2 Research."
	await process_frame
	if status.get_global_rect().intersects(floor.get_global_rect()) \
			or status.get_global_rect().intersects(effects.get_global_rect()) \
			or status.get_visible_line_count() != status.get_line_count():
		failures.append("Long Lab notices stay readable between the floor and impact controls")
	var counts := [1, 10, 25, 50, 100, 150, 200]
	for count: int in counts:
		var index := picker.get_item_index(count)
		if index < 0:
			failures.append("The HUD offers a %d-zombie batch" % count)
			continue
		lab.reset_player()
		lab.player_health = FIXTURE_HP
		picker.select(index)
		picker.item_selected.emit(index)
		if button.text != "Spawn %d zombie" % count:
			failures.append("The spawn button names the selected batch size")
		var request_started := Time.get_ticks_usec()
		button.pressed.emit()
		if not status.text.begins_with("Đang tạo zombie") \
				or status.get_global_rect().intersects(floor.get_global_rect()):
			failures.append("The spawn progress stays visible beside the floor selector")
		if group.get_child_count() != 0 or not picker.disabled or not button.disabled:
			failures.append("The requested batch locks the controls and spawns on later frames")
		var largest_batch := 0
		var previous := 0
		var frames := 0
		while button.disabled and frames < 240:
			await process_frame
			var spawned := group.get_child_count()
			largest_batch = maxi(largest_batch, spawned - previous)
			previous = spawned
			frames += 1
		if previous != count or picker.disabled or largest_batch > 5 \
				or status.text != "Đã tạo %d zombie." % count:
			failures.append("The paced request creates exactly %d zombies and unlocks the controls" % count)
		var request_ms := (Time.get_ticks_usec() - request_started) / 1000.0
		for zombie: ZOMBIE in group.get_children():
			zombie.free()
		print("CROWD_COUNT ", JSON.stringify({"count": count, "spawned": previous,
			"frames": frames, "largest_batch": largest_batch, "request_ms": request_ms}))
	# A spent budget must still make progress without skipping a candidate.
	var expected := PackedVector3Array()
	for budget in [1000000, 0]:
		for batch in (1 if budget else 5):
			var result: Dictionary = group.spawn_batch(lab.player, Basis.IDENTITY,
				lab.get_node("CombatEffects"), false, 5, Time.get_ticks_usec() + budget)
			if result.blocked or result.count != (5 if budget else 1):
				failures.append("Spawn batch does not respect the remaining budget")
				break
		var positions := PackedVector3Array()
		for zombie in group.get_children():
			positions.append(zombie.position)
			zombie.free()
		if budget:
			expected = positions
		elif positions != expected:
			failures.append("Yielded batches must resume at the same spawn position")
	lab.reset_player()
	await check_reset_during_spawn(group)

func check_reset_during_spawn(group: Node) -> void:
	var button := lab.get_node("HUD/SpawnCrowd") as Button
	var picker := lab.get_node_or_null("HUD/CrowdSpawnCount") as OptionButton
	button.pressed.emit()
	for i in 3:
		await process_frame
	var partial := group.get_child_count()
	lab.reset_player()
	for i in 5:
		await process_frame
	if partial <= 0 or partial >= COUNT or group.get_child_count() != partial or button.disabled \
			or (picker != null and picker.disabled):
		failures.append("Reset cancels pending spawns and preserves zombies already created")
	button.pressed.emit()
	for i in 3:
		await process_frame
	partial = group.get_child_count()
	lab._on_player_hit(100)
	for i in 5:
		await process_frame
	if group.get_child_count() != partial or not button.disabled or (picker != null and not picker.disabled):
		failures.append("Defeat stops the crowd and disables spawning another crowd")
	lab.reset_player()
	if button.disabled or (picker != null and picker.disabled):
		failures.append("Retry re-enables crowd spawning")
	var single := lab.get_node("HUD/SpawnZombie") as Button
	single.pressed.emit()
	if group.get_child_count() != partial + 1:
		failures.append("The single-spawn button still creates exactly one zombie immediately")

func check_spawn_spacing(group: Node, zombie: Node3D) -> void:
	var point := zombie.position
	if absf(point.x) > 49.0 or absf(point.z) > 49.0:
		failures.append("Zombie spawned outside the lab bounds")
		return
	for other in group.get_children():
		if other == zombie or other.health <= 0:
			continue
		if point.distance_squared_to(other.position) < 1.25 * 1.25:
			failures.append("Zombie spawned too close to another living zombie")
			return

func measure(label: String, ticks: int, group: Node = null) -> void:
	frame_ms.clear()
	physics_window_ms.clear()
	frame_with_physics_ms.clear()
	max_ticks_in_frame = 0
	render_gpu_ms.clear()
	draws.clear()
	active_peak = 0
	var active_ragdoll_ticks := 0
	var numbers := lab.get_node_or_null("CombatEffects/ZombieDamageNumbers") as MultiMeshInstance3D
	var dust := lab.get_node_or_null("ZombieStepDust") as MultiMeshInstance3D
	for i in ticks:
		await physics_frame
		if label == "chase" and dust != null:
			chase_dust_peak = maxi(chase_dust_peak, dust.multimesh.visible_instance_count)
		if group != null:
			var active := 0
			for zombie in group.get_children():
				if zombie.ragdoll.running:
					active += 1
			if label == "simultaneous_ragdolls" and i == 30:
				check_crowd_corpse_fade(group)
			if label == "corpse_cleanup" and i == 149:
				late_active_ragdolls = active
			active_peak = maxi(active_peak, active)
			active_ragdoll_ticks += active
			if label == "simultaneous_ragdolls" and numbers != null:
				peak_damage_glyphs = maxi(peak_damage_glyphs, numbers.multimesh.visible_instance_count)
	print("CROWD_PHASE ", JSON.stringify({"phase": label, "frame_ms": stats(frame_ms),
		"physics_window_ms": stats(physics_window_ms), "frame_with_physics_ms": stats(frame_with_physics_ms),
		"frames_with_physics": frame_with_physics_ms.size(), "max_ticks_in_frame": max_ticks_in_frame,
		"gpu_ms": stats(render_gpu_ms),
		"draws": stats(draws), "samples": frame_ms.size(), "active_ragdolls_peak": active_peak,
		"active_ragdoll_ticks": active_ragdoll_ticks}))

func check_crowd_corpse_fade(group: Node) -> void:
	checked_corpse_fade = true
	var shared: Dictionary[Texture2D, ShaderMaterial] = {}
	var fading := 0
	for zombie: ZOMBIE in group.get_children():
		var mesh: MeshInstance3D = zombie._mesh
		var material := mesh.material_override as ShaderMaterial
		if material == null:
			continue
		var texture := material.get_shader_parameter(&"corpse_skin") as Texture2D
		if texture == null:
			continue
		if not shared.has(texture):
			shared[texture] = material
		var fade: Variant = mesh.get_instance_shader_parameter("desaturation")
		if material == shared[texture] and fade is float and fade > 0.0:
			fading += 1
	if fading != COUNT:
		failures.append("All 100 corpses fade with a material shared per skin before their first second")
	print("CROWD_CORPSE_FADE shared_material_instances=", fading, " skin_textures=", shared.size())

func stats(samples: Array[float]) -> Dictionary:
	if samples.is_empty():
		return {}
	var sorted := samples.duplicate()
	sorted.sort()
	return {"p50": sorted[sorted.size() / 2], "p95": sorted[mini(int(sorted.size() * 0.95), sorted.size() - 1)],
		"max": sorted.back()}

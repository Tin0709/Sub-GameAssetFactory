extends SceneTree

const ZOMBIE = preload("res://scripts/mechanic_lab_zombie.gd")

var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, description: String) -> void:
	if not condition:
		failures.append(description)
		printerr("FAIL ", description)

func ticks(count: int) -> void:
	for i in count:
		await physics_frame

func run() -> void:
	var lab = preload("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	await ticks(12)
	if OS.get_cmdline_user_args().has("--mixed-popups"):
		check_overlapping_damage_feedback(lab)
		lab.free()
		print("MECHANIC_LAB_MIXED_POPUPS failures=", failures)
		quit(0 if failures.is_empty() else 1)
		return
	var body := lab.player.model.find_child("SabrePrototypeBody", true, false) as MeshInstance3D
	var face := lab.player.face as MeshInstance3D
	var weapon := lab.player.model.find_child("SabrePrototypeSabre", true, false) as MeshInstance3D
	var original_overlay := body.material_overlay
	var weapon_overlay := weapon.material_overlay
	lab.get_node("HUD/SpawnZombie").pressed.emit()
	for i in 180:
		await physics_frame
		if lab.player_health < 100:
			break
	var numbers := lab.get_node_or_null("CombatEffects/PlayerDamageNumbers")
	check(lab.player_health == 94, "A real zombie attack takes six HP")
	check(body.material_overlay != original_overlay and face.material_overlay == body.material_overlay
		and weapon.material_overlay == weapon_overlay, "The body and face flash while the weapon retains its material")
	await wait_for_damage_display()
	check(numbers != null and numbers.get_child_count() == 1, "One number appears on the real hit")
	if numbers != null and numbers.get_child_count() == 1:
		var number := numbers.get_child(0) as Node3D
		var digit := number.get_child(0) as Sprite3D
		check(number.get_meta("amount") == 6 and digit.modulate.r > digit.modulate.g * 2.0,
			"The number shows actual HP lost in red")
		var start := number.global_position
		await ticks(10)
		check(number.global_position.y > start.y and body.material_overlay == original_overlay,
			"The number floats upward while the short flash clears")
	await ticks(45)
	check(numbers != null and numbers.get_child_count() == 0, "The floating number expires")
	var remaining: int = lab.player_health
	lab._on_player_hit(999)
	check(lab.player_health == 0 and lab.player.is_dead and body.material_overlay != original_overlay,
		"A lethal hit still flashes and enters defeat")
	await wait_for_damage_display()
	if numbers != null:
		check(numbers.get_child_count() == 1 and numbers.get_child(0).get_meta("amount") == remaining,
			"Overkill displays only the HP actually lost")
		lab._on_player_hit(1)
		check(numbers.get_child_count() == 1, "Damage after defeat adds no number")
	lab.reset_player()
	await ticks(3)
	check(lab.player_health == 100 and body.material_overlay == original_overlay
		and numbers != null and numbers.get_child_count() == 0, "Retry clears player hit effects")
	for zombie in lab.get_node("Zombies").get_children():
		zombie.free()
	await check_turned_zombie(lab)
	await check_melee_montage_clock(lab)
	await check_melee_recovery_during_knockback(lab)
	await check_melee_focus(lab)
	await check_melee_height(lab)
	await check_zombie_perception(lab)
	await check_zombie_roam(lab)
	await check_zombie_roam_clearance(lab)
	await check_zombie_roam_stalled_slide(lab)
	await check_simultaneous_damage(lab, numbers)
	check_overlapping_damage_feedback(lab)
	lab._on_player_hit(6)
	lab._process(0.12)
	lab._process(1.0 / 60.0)
	check(body.material_overlay != original_overlay and float(body.get_instance_shader_parameter(&"player_hit_flash")) > 0.9,
		"A render hitch before the first displayed frame does not consume the player flash")
	lab._process(0.12)
	check(body.material_overlay == original_overlay, "A later render hitch expires the player flash")
	lab.free()
	await check_player_damage_small_view()
	print("MECHANIC_LAB_PLAYER_HIT failures=", failures)
	quit(0 if failures.is_empty() else 1)

func check_turned_zombie(lab) -> void:
	lab.get_node("HUD/SpawnZombie").pressed.emit()
	var zombie = lab.get_node("Zombies").get_child(0)
	zombie.global_position = Vector3(0.0, 0.0, -1.34)
	zombie.rotation.y = deg_to_rad(170.0)
	zombie.animation.play(ZOMBIE.IDLE, 0.0)
	zombie.animation.advance(0.0)
	var openings: Array[float] = []
	zombie.melee_audio.connect(func(_point, contact):
		if not contact:
			var offset: Vector3 = lab.player.global_position - zombie.global_position
			offset.y = 0.0
			openings.append(zombie.global_basis.z.dot(offset.normalized())))
	for i in 90:
		await physics_frame
		if lab.player_health < 100:
			break
	check(openings.size() == 1 and openings[0] >= ZOMBIE.MELEE_HALF_ANGLE_COS and lab.player_health == 94,
		"An initially turned zombie faces the stationary player before its first windup and lands once")
	print("MECHANIC_LAB_ZOMBIE_FACING first_dot=", openings.front() if not openings.is_empty() else "none",
		" attacks=", openings.size(), " hp=", lab.player_health)
	zombie.free()

func check_melee_montage_clock(lab) -> void:
	lab.reset_player()
	await ticks(3)
	lab.get_node("HUD/SpawnZombie").pressed.emit()
	var zombie := lab.get_node("Zombies").get_child(0) as ZOMBIE
	zombie.global_position = Vector3(0.0, 0.02, -1.34)
	zombie.rotation.y = 0.0
	zombie.animation.play(ZOMBIE.IDLE, 0.0)
	zombie.animation.advance(0.0)
	var attack_ticks: Array[int] = []
	var source_positions: Array[float] = []
	zombie.melee_audio.connect(func(_point, contact: bool):
		attack_ticks.append(Engine.get_physics_frames())
		if contact:
			source_positions.append(zombie.animation.current_animation_position))
	await ticks(56)
	check(attack_ticks.size() == 2 and attack_ticks[1] - attack_ticks[0] == 23 and lab.player_health == 94,
		"The native zombie montage reaches its first melee contact on the expected 60 Hz tick")
	check(source_positions.size() == 1 and absf(source_positions[0] - 0.584444) < 0.001,
		"The zombie leaves the accelerated telegraph at frame 13 and advances at the montage rate")
	print("MECHANIC_LAB_ZOMBIE_MONTAGE ticks=", attack_ticks, " contact_source=", source_positions)
	zombie.free()
	lab.reset_player()

func check_melee_recovery_during_knockback(lab) -> void:
	var group := lab.get_node("Zombies") as Node
	var original_style: bool = group.get("_actions_stuff_animation")
	group.set_actions_stuff_animation(true)
	for baby: bool in [false, true]:
		lab.reset_player()
		await ticks(5)
		check(group.spawn(lab.player, Basis.IDENTITY, lab.get_node("CombatEffects"), true, baby),
			"The recovery fixture spawns a living zombie")
		var zombie := group.get_child(0) as ZOMBIE
		zombie.global_position = Vector3(0.0, 0.02, -1.33)
		zombie.rotation.y = 0.0
		var animator := zombie.animation
		animator.play(zombie._living_clip(ZOMBIE.IDLE), 0.0)
		animator.advance(0.0)
		var contacts: Array[int] = []
		zombie.melee_hit.connect(func(amount: int): contacts.append(amount))
		var attack := zombie._living_clip(ZOMBIE.ATTACK)
		for frame in 220:
			await physics_frame
			if animator.current_animation == attack \
					and animator.current_animation_length - animator.current_animation_position <= 0.11:
				break
		check(animator.current_animation == attack and contacts.size() == 1,
			"The swing made contact before receiving the light hit")
		zombie.take_hit(1, Vector3.LEFT, Vector2(50.0, 0.0), 1.0)
		check(animator.current_animation == attack and zombie._knockback_control_left > 0.3,
			"The light hit locks movement while the swing continues")
		var recovery := zombie._living_clip(ZOMBIE.IDLE)
		var after_swing: Array[float] = []
		var stopped_ticks := 0
		for frame in 17:
			await physics_frame
			stopped_ticks += int(not animator.is_playing())
			if animator.current_animation == recovery:
				after_swing.append(animator.current_animation_position)
		check(stopped_ticks == 0 and after_swing.size() >= 4 and after_swing[-1] > after_swing[0],
			"The grounded zombie returns to an advancing standing pose after the swing (baby: %s)" % baby)
		check(zombie._knockback_control_left > 0.0 and contacts == [5 if baby else 6],
			"The standing pose resumes during the movement lock without repeating the hit")
		zombie.free()
	group.set_actions_stuff_animation(original_style)
	lab.reset_player()

func check_melee_focus(lab) -> void:
	var player: CharacterBody3D = lab.player
	player.set_physics_process(false)
	for fixture in ["early sidestep", "late sidestep", "retreat"]:
		lab.reset_player()
		await ticks(3)
		lab.get_node("HUD/SpawnZombie").pressed.emit()
		var zombie := lab.get_node("Zombies").get_child(0) as ZOMBIE
		zombie.global_position = Vector3(0.0, 0.02, -1.34)
		zombie.rotation.y = 0.0
		zombie.animation.play(ZOMBIE.IDLE, 0.0)
		zombie.animation.advance(0.0)
		for frame in 30:
			await physics_frame
			if zombie._living_state(zombie.animation.current_animation) == ZOMBIE.ATTACK:
				break
		check(zombie._living_state(zombie.animation.current_animation) == ZOMBIE.ATTACK, "The focus fixture begins a real windup")
		await ticks(4)
		if fixture == "late sidestep":
			await ticks(14)
			check(zombie.animation.current_animation_position > 13.0 / 30.0,
				"The late sidestep starts after the montage releases focus")
		var initial_yaw := zombie.rotation.y
		player.global_position += Vector3(0.0, 0.0, 0.95) if fixture == "retreat" else Vector3(0.78, 0.0, 0.0)
		await ticks(22)
		var turned := absf(angle_difference(initial_yaw, zombie.rotation.y))
		if fixture == "early sidestep":
			check(turned > 0.30 and lab.player_health == 94, "The telegraph tracks an early sidestep and hits once")
		elif fixture == "late sidestep":
			check(turned < 0.001 and lab.player_health == 100, "The hit section keeps its heading and misses a late sidestep")
		else:
			check(lab.player_health == 100, "A retreat outside the reach avoids the strike")
		print("MECHANIC_LAB_ZOMBIE_FOCUS ", fixture, " yaw_change=", turned, " hp=", lab.player_health)
		zombie.free()
	player.set_physics_process(true)
	lab.reset_player()

func check_melee_height(lab) -> void:
	var group: Node = lab.get_node("Zombies")
	lab.player.set_physics_process(false)
	for fixture: Vector2 in [Vector2(1.65, 0.0), Vector2(2.05, 0.0), Vector2(1.65, 1.0)]:
		var height := fixture.x
		var blocked := fixture.y > 0.0
		lab.reset_player()
		lab.player.global_position = Vector3.UP * height
		lab.get_node("HUD/SpawnZombie").pressed.emit()
		var zombie := group.get_child(0) as ZOMBIE
		zombie.global_position = Vector3(0.0, 0.02, -1.34)
		zombie.rotation.y = 0.0
		zombie.animation.play(ZOMBIE.IDLE, 0.0)
		zombie.animation.advance(0.0)
		var wall: StaticBody3D
		if blocked:
			for frame in 36:
				await physics_frame
				if zombie._living_state(zombie.animation.current_animation) == ZOMBIE.ATTACK:
					break
			check(zombie._living_state(zombie.animation.current_animation) == ZOMBIE.ATTACK, "The wall fixture starts with a real windup")
			wall = StaticBody3D.new()
			var collider := CollisionShape3D.new()
			var box := BoxShape3D.new()
			box.size = Vector3(3.0, 3.0, 0.15)
			collider.shape = box
			wall.add_child(collider)
			wall.position = Vector3(0.0, 1.5, -0.67)
			lab.add_child(wall)
		await ticks(60)
		var expected_health := 94 if height < 2.0 and not blocked else 100
		check(lab.player_health == expected_health, "Zombie attack at height %.2f m with wall=%s" % [height, blocked])
		if height > 2.0:
			check(zombie._living_state(zombie.animation.current_animation) != ZOMBIE.ATTACK, "Targets beyond the height limit do not start a windup")
		if wall != null:
			wall.free()
		zombie.free()
	lab.player.set_physics_process(true)
	lab.reset_player()
	await ticks(2)

func check_zombie_perception(lab) -> void:
	var group: Node = lab.get_node("Zombies")
	var player: CharacterBody3D = lab.player
	player.set_physics_process(false)
	lab.get_node("HUD/SpawnZombie").pressed.emit()
	var zombie := group.get_child(0) as ZOMBIE
	player.global_position = Vector3(0.0, 0.02, 10.25)
	await ticks(2)
	zombie.global_position = Vector3(0.0, 0.02, 0.0)
	zombie.rotation.y = PI
	zombie.animation.play(ZOMBIE.IDLE, 0.0)
	zombie.animation.advance(0.0)
	await ticks(29)
	check(absf(zombie.position.z) < 0.02, "An unseen target outside the 10 m radius does not cause pursuit")
	var wall := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(16.0, 4.0, 0.25)
	collider.shape = box
	wall.add_child(collider)
	wall.position = Vector3(0.0, 2.0, 5.0)
	lab.add_child(wall)
	player.global_position.z = 9.5
	await ticks(7)
	check(absf(zombie.position.z) < 0.02, "A wall prevents first detection inside the radius")
	lab.remove_child(wall)
	await ticks(23)
	check(absf(zombie.position.z) < 0.02, "A new sighting needs 0.4 seconds before pursuit")
	await ticks(9)
	check(zombie.position.z > 0.2, "The zombie detects the player from behind inside 10 m")
	lab.add_child(wall)
	await ticks(12)
	var before_shift := zombie.position
	player.global_position.x = 4.0
	await ticks(36)
	check(zombie.position.z > before_shift.z + 1.0 and absf(zombie.position.x) < 0.10,
		"During the sight-loss grace period the zombie pursues the last seen location")
	lab.remove_child(wall)
	var before_reveal := zombie.position
	await ticks(8)
	check(zombie.position.x > before_reveal.x + 0.08,
		"A target revealed during the grace period is pursued immediately")
	lab.add_child(wall)
	for frame in 4:
		await physics_frame
		if not zombie._target_visible:
			break
	check(not zombie._target_visible and zombie._target_aggressive, "Losing sight starts the grace period")
	await ticks(117)
	check(zombie._target_aggressive, "The zombie keeps its target through the two-second grace period")
	await ticks(4)
	check(not zombie._target_aggressive, "The zombie drops its target after the grace period")
	var lost_position := zombie.position
	lab.remove_child(wall)
	await ticks(17)
	check(zombie.position.distance_to(lost_position) < 0.02,
		"After two seconds out of sight the zombie needs a fresh detection")
	await ticks(16)
	check(zombie.position.distance_to(lost_position) > 0.15, "Reacquiring the target resumes pursuit")
	print("MECHANIC_LAB_ZOMBIE_PERCEPTION last_seen=", before_shift, " dropped=", lost_position, " reacquired=", zombie.position)
	wall.free()
	zombie.free()
	player.set_physics_process(true)
	lab.reset_player()
	await ticks(2)

func check_zombie_roam(lab) -> void:
	var player: CharacterBody3D = lab.player
	var group: Node = lab.get_node("Zombies")
	player.set_physics_process(false)
	player.global_position = Vector3(47.0, 0.02, 47.0)
	await ticks(2)
	lab.get_node("HUD/SpawnZombie").pressed.emit()
	var zombie := group.get_child(0) as ZOMBIE
	var origin := zombie.position
	player.global_position = Vector3(-22.0, 0.02, -22.0)
	var reached_idle := false
	for frame in 30:
		await physics_frame
		if zombie._living_state(zombie.animation.current_animation) == ZOMBIE.IDLE:
			reached_idle = true
			break
	check(reached_idle, "A patrol starts from the ordinary spawned idle")
	await ticks(57)
	check(zombie.position.distance_to(origin) < 0.025, "An idle zombie first waits for one second")
	await ticks(27)
	check(zombie.position.distance_to(origin) > 0.5 and zombie.animation.current_animation in ZOMBIE.WALK_STEP_NOTIFIES,
		"An unalerted zombie roams on its native walking clip")
	var peak_distance := 0.0
	var peak_speed := 0.0
	var saw_pause := false
	var saw_second_walk := false
	for frame in 350:
		await physics_frame
		peak_distance = maxf(peak_distance, zombie.position.distance_to(origin))
		peak_speed = maxf(peak_speed, zombie.get_real_velocity().slide(Vector3.UP).length())
		if zombie._living_state(zombie.animation.current_animation) == ZOMBIE.IDLE:
			saw_pause = true
		elif saw_pause and zombie.animation.current_animation in ZOMBIE.WALK_STEP_NOTIFIES:
			saw_second_walk = true
	check(saw_pause and saw_second_walk and peak_distance <= 10.025,
		"Patrol pauses before a new leg and stays within ten metres of the spawn")
	check(peak_speed > 2.95 and peak_speed <= 3.03 and zombie.is_on_floor(),
		"Edge patrol uses the 3 m/s movement attribute and stays on the platform")
	var target_position := zombie.position - Vector3(3.0, 0.0, 3.0)
	player.global_position = target_position
	await ticks(27)
	var start_chase := zombie.position.distance_to(target_position)
	await ticks(26)
	check(zombie._target_aggressive and zombie.position.distance_to(target_position) < start_chase - 1.0,
		"Seeing the player interrupts the patrol and starts pursuit")
	print("MECHANIC_LAB_ZOMBIE_ROAM peak_range=", peak_distance, " peak_speed=", peak_speed, " second_walk=", saw_second_walk)
	zombie.free()
	player.set_physics_process(true)
	lab.reset_player()
	await ticks(2)

func check_zombie_roam_clearance(lab) -> void:
	var group: Node = lab.get_node("Zombies")
	lab.get_node("HUD/SpawnZombie").pressed.emit()
	var zombie := group.get_child(0) as ZOMBIE
	zombie.set_physics_process(false)
	var start := zombie.global_position
	var seed: int = zombie._roam_rng.seed
	await ticks(2)
	var open_destination := zombie._pick_roam_destination()
	check(open_destination.is_finite(), "The open patrol fixture has a valid destination")
	if not open_destination.is_finite():
		zombie.free()
		return
	var obstacle := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.5, 0.6, 0.5)
	collision.shape = box
	obstacle.add_child(collision)
	lab.add_child(obstacle)
	var midpoint := start.lerp(open_destination, 0.5)
	obstacle.global_position = Vector3(midpoint.x, 0.3, midpoint.z)
	await ticks(2)
	check(zombie._clear_sight_to(open_destination), "The obstacle is below the zombie's sight ray")
	zombie._roam_rng.seed = seed
	var destination := zombie._pick_roam_destination()
	check(destination.is_finite() and not destination.is_equal_approx(open_destination),
		"Idle patrol chooses another route when its full capsule would hit a low obstacle")
	if destination.is_finite():
		zombie._roam_destination = destination
		zombie.animation.play(ZOMBIE.IDLE, 0.0)
		zombie.animation.advance(0.0)
		var player: CharacterBody3D = lab.player
		player.set_physics_process(false)
		player.global_position = Vector3(-30.0, 0.02, -30.0)
		zombie.set_physics_process(true)
		for tick in 235:
			await physics_frame
			if not zombie._roam_destination.is_finite():
				break
		check(zombie.global_position.distance_to(destination) < 0.15 and zombie.is_on_floor(),
			"The zombie walks the replacement route to its patrol destination")
		player.set_physics_process(true)
	print("MECHANIC_LAB_ROAM_CLEARANCE open=", open_destination, " selected=", destination,
		" reached=", zombie.global_position)
	obstacle.free()
	zombie.free()
	lab.reset_player()
	await ticks(2)

func check_zombie_roam_stalled_slide(lab) -> void:
	var player: CharacterBody3D = lab.player
	var group: Node = lab.get_node("Zombies")
	player.set_physics_process(false)
	player.global_position = Vector3(-30.0, 0.02, -30.0)
	await ticks(2)
	lab.get_node("HUD/SpawnZombie").pressed.emit()
	var zombie := group.get_child(0) as ZOMBIE
	zombie.global_position = Vector3.ZERO
	zombie._roam_origin = Vector3.ZERO
	zombie.animation.play(ZOMBIE.IDLE, 0.0)
	zombie.animation.advance(0.0)
	await ticks(12)
	var destination := Vector3.BACK * 6.0
	zombie._roam_destination = destination
	await ticks(8)
	check(zombie.global_position.z > 0.25, "The zombie is walking before the patrol route is obstructed")
	var wall := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(8.0, 3.0, 0.2)
	collision.shape = box
	wall.add_child(collision)
	wall.position = Vector3(0.0, 1.5, 1.7)
	wall.rotation.y = 0.31
	lab.add_child(wall)
	var dust = lab.get_node("ZombieStepDust")
	var step_events: Array[Vector3] = []
	zombie.step_audio.connect(func(point: Vector3): step_events.append(point))
	var slide_speed := 0.0
	var slide_position := Vector3.ZERO
	var slide_ticks := 0
	for i in 65:
		await physics_frame
		if not zombie._roam_destination.is_finite():
			break
		if zombie.is_on_wall():
			if slide_ticks == 0:
				slide_position = zombie.global_position
			else:
				slide_speed = maxf(slide_speed, zombie.get_real_velocity().slide(Vector3.UP).length())
			slide_ticks += 1
			if slide_ticks == 3:
				step_events.clear()
				dust.clear()
				var clip := zombie.animation.current_animation
				zombie.animation.seek(ZOMBIE.WALK_STEP_NOTIFIES[clip][0].x - 0.005, true)
	var remaining := (zombie.global_position - destination).slide(Vector3.UP).length()
	var first_remaining := (slide_position - destination).slide(Vector3.UP).length()
	check(slide_ticks > 0 and slide_speed > 0.15 and first_remaining - remaining < 0.18,
		"The inserted wall causes a sideways slide with almost no progress toward the destination")
	check(slide_ticks <= 18 and not zombie._roam_destination.is_finite() and zombie._living_state(zombie.animation.current_animation) == ZOMBIE.IDLE,
		"A sideways scrape does not keep the obstructed patrol leg active")
	check(step_events.is_empty() and dust._puffs.is_empty(),
		"The authored foot contact emits neither a step nor a grass puff while only sliding along a wall")
	print("MECHANIC_LAB_ROAM_STALLED_SLIDE speed=", slide_speed, " wall_ticks=", slide_ticks,
		" active=", zombie._roam_destination.is_finite(), " steps=", step_events.size(), " puffs=", dust._puffs.size())
	wall.free()
	var retry_origin := zombie.global_position
	var physics_rate := Engine.physics_ticks_per_second
	var pause_ticks := ceili(zombie._roam_wait * physics_rate)
	check(pause_ticks > 1, "A blocked patrol leg schedules an idle pause")
	await ticks(maxi(0, pause_ticks - 1))
	check(not zombie._roam_destination.is_finite() and zombie.global_position.distance_to(retry_origin) < 0.02,
		"A blocked patrol leg stays idle until the scheduled pause expires")
	await ticks(ceili(0.4 * physics_rate) + 1)
	check(zombie._roam_destination.is_finite() and zombie.global_position.distance_to(retry_origin) > 0.5,
		"The zombie picks a new patrol leg and walks again after the wait")
	step_events.clear()
	dust.clear()
	var clip := zombie.animation.current_animation
	if clip in ZOMBIE.WALK_STEP_NOTIFIES:
		zombie.animation.seek(ZOMBIE.WALK_STEP_NOTIFIES[clip][0].x - 0.005, true)
	await ticks(2)
	check(step_events.size() == 1 and dust._puffs.size() == 1,
		"A normal grass step again produces one cue and one puff when patrol resumes")
	zombie.free()
	player.set_physics_process(true)
	lab.reset_player()
	await ticks(2)

func check_overlapping_damage_feedback(lab) -> void:
	lab.set_process(false)
	lab._on_player_hit(15)
	lab._process(0.0)
	var red := lab.get_node("CombatEffects/PlayerDamageNumbers").get_child(0) as Node3D
	var red_glyph := red.get_child(0) as Sprite3D
	var outgoing = lab.get_node("CombatEffects/ZombieDamageNumbers")
	var side: Vector3 = lab.camera.global_basis.x
	outgoing.add_number(8, red.global_position, Vector3.ZERO, true)
	outgoing.add_number(2, red.global_position + side * 1.6, Vector3.ZERO, true)
	for number in outgoing._numbers:
		number.layout_pending = false
	lab._process(0.0)
	check(red_glyph.render_priority > outgoing.material_override.render_priority,
		"Player damage draws above outgoing glyphs where both are visible")
	if DisplayServer.get_name() != "headless":
		var batch: MultiMesh = outgoing.multimesh
		check(batch.visible_instance_count == 2 and batch.get_instance_custom_data(0).g < 0.25,
			"An outgoing glyph intersecting the red total yields in the same frame")
		check(is_equal_approx(batch.get_instance_custom_data(1).g, 1.0),
			"An outgoing glyph beside the red total keeps full opacity")
		red.queue_free()
		lab._process(0.0)
		check(is_equal_approx(batch.get_instance_custom_data(0).g, 1.0)
			and batch.visible_instance_count == 2, "The outgoing glyph regains opacity as soon as the red total is removed")
	outgoing.present(1.0)
	lab.reset_player()
	lab.set_process(true)


func check_simultaneous_damage(lab, numbers: Node) -> void:
	lab.reset_player()
	await ticks(3)
	var group: Node = lab.get_node("Zombies")
	for i in 4:
		group.player_hit.emit(ZOMBIE.MELEE_DAMAGE)
	check(lab.player_health == 76, "Four same-tick hits each apply damage immediately")
	await wait_for_damage_display()
	check(numbers.get_child_count() == 1 and numbers.get_child(0).get_meta("amount") == 24,
		"Same-tick hits display one readable red total")
	if numbers.get_child_count() == 1:
		var total := numbers.get_child(0)
		check(total.get_child_count() == 2 and (total.get_child(0) as Sprite3D).modulate.g < 0.25,
			"The total renders both glyphs in the player damage tint")
	await physics_frame
	group.player_hit.emit(ZOMBIE.MELEE_DAMAGE)
	await wait_for_damage_display()
	check(numbers.get_child_count() == 2 and numbers.get_child(1).get_meta("amount") == 6,
		"A separate physics tick produces its own floating number")
	if numbers.get_child_count() == 2:
		var older := numbers.get_child(0) as Node3D
		var newer := numbers.get_child(1) as Node3D
		var overlap_frames := 0
		for frame in 4:
			var older_bounds := player_damage_billboard_bounds(older, lab.camera)
			var newer_bounds := player_damage_billboard_bounds(newer, lab.camera)
			overlap_frames += int(older_bounds.intersects(newer_bounds))
			await process_frame
		check(overlap_frames == 0, "A new total leaves room for the previous frame's floating total")
		print("PLAYER_POPUP_STAGGERED_OVERLAP frames=", overlap_frames)
	lab.reset_player()
	await ticks(3)
	lab.set_process(false)
	group.player_hit.emit(12)
	var first_origin: Vector3 = lab._player_damage_origin
	await physics_frame
	group.player_hit.emit(3)
	var second_origin: Vector3 = lab._player_damage_origin
	await process_frame
	check(numbers.get_child_count() == 0, "Catch-up ticks wait for the hit presentation before spawning numbers")
	lab.set_process(true)
	await process_frame
	check(numbers.get_child_count() == 2 and numbers.get_child(0).get_meta("amount") == 12
		and numbers.get_child(1).get_meta("amount") == 3, "Two catch-up ticks keep separate totals")
	if numbers.get_child_count() == 2:
		var first := numbers.get_child(0) as Node3D
		var second := numbers.get_child(1) as Node3D
		check(is_equal_approx(first.global_position.y, first_origin.y)
			and is_equal_approx(second.global_position.y, second_origin.y)
			and first.scale.is_equal_approx(Vector3.ONE * 0.85)
			and second.scale.is_equal_approx(Vector3.ONE * 0.85),
			"Both red numbers start at the hit height and initial scale on the first displayed frame")
		var first_bounds := player_damage_billboard_bounds(first, lab.camera)
		var second_bounds := player_damage_billboard_bounds(second, lab.camera)
		print("PLAYER_POPUP_CATCHUP_OVERLAP ", first_bounds.intersection(second_bounds).get_area())
		check(not first_bounds.intersects(second_bounds),
			"The one- and two-digit catch-up numbers have separate space at their maximum pop size")
		print("PLAYER_POPUP_FIRST_DRAW heights=", [first.global_position.y - first_origin.y,
			second.global_position.y - second_origin.y], " scales=", [first.scale.y, second.scale.y])
	lab.reset_player()
	await ticks(3)
	lab.set_process(false)
	var applied: Array[int] = [12, 5, 18, 6]
	for amount in applied:
		group.player_hit.emit(amount)
		lab.player.global_position += lab.camera.global_basis.x * 0.07
		await physics_frame
	lab.set_process(true)
	await wait_for_damage_display()
	var totals: Array[int] = []
	var footprints: Array[Rect2] = []
	var separated := true
	for number: Node3D in numbers.get_children():
		totals.append(number.get_meta("amount"))
		var footprint := player_damage_billboard_bounds(number, lab.camera)
		for earlier in footprints:
			separated = separated and not footprint.intersects(earlier)
		footprints.append(footprint)
	check(totals == applied and separated and lab.player_health == 59,
		"Four catch-up ticks create readable numbers in order while the player moves")
	lab.reset_player()
	await ticks(3)
	lab.player_health = 9
	group.player_hit.emit(6)
	group.player_hit.emit(6)
	group.player_hit.emit(6)
	await wait_for_damage_display()
	check(lab.player.is_dead and lab.player_health == 0 and numbers.get_child_count() == 1
		and numbers.get_child(0).get_meta("amount") == 9, "The lethal total includes only the HP actually lost")
	lab.reset_player()
	lab.set_process(false)
	group.player_hit.emit(6)
	await physics_frame
	group.player_hit.emit(6)
	lab.reset_player()
	lab.set_process(true)
	await wait_for_damage_display()
	check(lab.player_health == 100 and numbers.get_child_count() == 0, "Reset discards totals queued across physics ticks")

func check_player_damage_small_view() -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(640, 360)
	root.add_child(viewport)
	var lab := preload("res://scenes/dev/MechanicLab.tscn").instantiate()
	viewport.add_child(lab)
	lab.camera.size = 30.0
	lab.set_process(false)
	await ticks(2)
	lab._on_player_hit(12)
	lab._present_player_damage()
	var numbers := lab.get_node("CombatEffects/PlayerDamageNumbers")
	var first := numbers.get_child(0) as Node3D
	var first_glyph := first.get_child(0) as Sprite3D
	var pixel_size: float = lab.DamageNumbers.NUMBER_PIXEL_SIZE
	check(first_glyph.pixel_size > pixel_size * 1.8, "Player damage stays readable in a small zoomed-out viewport")
	lab.camera.size = 4.5
	lab._on_player_hit(6)
	lab._present_player_damage()
	var second := numbers.get_child(1) as Node3D
	var second_glyph := second.get_child(0) as Sprite3D
	check(is_equal_approx(second_glyph.pixel_size, pixel_size) and first_glyph.pixel_size > pixel_size * 1.8,
		"Changing zoom only changes the size of new player damage numbers")
	check(not player_damage_billboard_bounds(first, lab.camera).intersects(player_damage_billboard_bounds(second, lab.camera)),
		"A new red popup leaves room for the larger number already in flight")
	viewport.free()


func player_damage_billboard_bounds(number: Node3D, camera: Camera3D) -> Rect2:
	var center := camera.unproject_position(number.global_position)
	var bounds := Rect2(center, Vector2.ZERO)
	for digit: Sprite3D in number.get_children():
		var half_size := Vector2(digit.texture.get_size()) * 0.5
		for corner in [digit.offset - half_size, digit.offset + half_size]:
			var point: Vector3 = number.global_position + camera.global_basis * Vector3(corner.x, corner.y, 0.0) \
				* digit.pixel_size * 1.16
			bounds = bounds.expand(camera.unproject_position(point))
	return bounds

func wait_for_damage_display() -> void:
	await process_frame
	await process_frame

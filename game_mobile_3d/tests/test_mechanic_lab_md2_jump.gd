
extends SceneTree

const LAB = preload("res://scenes/dev/MechanicLab.tscn")
const SOURCE_ACTOR = preload("res://scenes/dev/actions_stuff_research/md2_sabre_prototype_v001/actor.gd")
var failures: Array[String] = []
var checks := 0
var moving_resume_seconds := {}

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)
		push_error(message)

func tick() -> void:
	await physics_frame

func wait_clip(actor, clip: String, ticks: int) -> bool:
	for i in ticks:
		await tick()
		if actor.active_clip == clip:
			return true
	return false

func pose_error(actor, oracle) -> float:
	var worst := 0.0
	for bone in actor.skeleton.get_bone_count():
		var live: Transform3D = actor.skeleton.get_bone_pose(bone)
		var source: Transform3D = oracle.skeleton.get_bone_pose(bone)
		worst = maxf(worst, live.origin.distance_to(source.origin))
		for axis in 3:
			worst = maxf(worst, live.basis[axis].distance_to(source.basis[axis]))
	return worst

func compare_source(actor, oracle, key: String, label: String) -> void:
	check(actor.active_clip == key, label + " selects " + key)
	if actor.active_clip != key:
		return
	oracle.review(key)
	oracle.animation_player.seek(actor.animation_player.current_animation_position, true)
	check(not actor.hybrid_motion.owns_pose and pose_error(actor, oracle) < 0.00005,
		label + " preserves the full source pose outside the handoff")

func run() -> void:
	var lab := LAB.instantiate()
	root.add_child(lab)
	var actor = lab.player
	var oracle = SOURCE_ACTOR.new()
	root.add_child(oracle)
	oracle.set_physics_process(false)
	if not actor.primary_ready or not oracle.using_original_source:
		check(false, "Private source player is available")
		quit(1)
		return
	actor.scripted_input = true
	for hz in [30, 60, 120]:
		Engine.physics_ticks_per_second = hz
		lab.reset_player()
		var label := " at %d Hz" % hz
		for i in 8:
			await tick()
			if actor.is_on_floor():
				break
		check(actor.is_on_floor() and actor.active_clip == "Idle", "Reset settles on the floor" + label)
		actor.requested_jump = true
		check(await wait_clip(actor, "JumpTakeoff", hz), "Space starts takeoff" + label)
		actor.requested_jump = false
		for i in ceili(0.07 * hz):
			await tick()
		compare_source(actor, oracle, "JumpTakeoff", "Takeoff" + label)
		check(await wait_clip(actor, "JumpAirborne", hz), "Apex starts airborne loop" + label)
		check(actor.velocity.y <= 0.0, "Airborne transition follows the physical apex" + label)
		for i in ceili(0.07 * hz):
			await tick()
		compare_source(actor, oracle, "JumpAirborne", "Jump descent" + label)
		check(await wait_clip(actor, "JumpLanding", hz) and actor.is_on_floor(), "Contact starts landing" + label)
		check(actor.act_landing and actor.hybrid_motion.last_kind == "LabLanding", "Vertical ACT landing" + label)
		var head := int(actor.skeleton.find_bone("J_Head"))
		var start_y: float = actor.skeleton.get_bone_global_pose(head).origin.y
		for i in ceili(0.2 * hz):
			await tick()
		check(actor.skeleton.get_bone_global_pose(head).origin.y < start_y - 0.04, "Impact compresses" + label)
		check(await wait_clip(actor, "Idle", hz), "Landing returns to Idle" + label)

		check(actor.drop_for_lab(7.0), "Free-fall button starts a drop" + label)
		check(await wait_clip(actor, "JumpAirborne", 4), "Drop enters airborne loop directly" + label)
		for i in ceili(0.10 * hz):
			await tick()
		compare_source(actor, oracle, "JumpAirborne", "Free fall" + label)
		check(await wait_clip(actor, "JumpLanding", 2 * hz) and actor.is_on_floor(),
			"Free-fall landing starts at actual contact" + label)
		check(actor.act_landing, "High fall uses ACT" + label)
		check(await wait_clip(actor, "Idle", hz), "Drop landing returns to Idle" + label)

		check(actor.drop_for_lab(5.0), "Medium drop starts on the floor" + label)
		check(await wait_clip(actor, "JumpAirborne", 4), "Medium drop enters the same source loop" + label)
		check(await wait_clip(actor, "JumpLanding", 2 * hz), "Medium drop plays source landing" + label)
		check(await wait_clip(actor, "Idle", hz), "Medium drop returns to Idle" + label)

		actor.requested_direction = Vector2(0.0, -1.0)
		actor.requested_run = true
		check(await wait_clip(actor, "Run", hz), "Moving trial starts in Run" + label)
		actor.requested_jump = true
		check(await wait_clip(actor, "JumpTakeoff", hz), "Running jump starts source takeoff" + label)
		actor.requested_jump = false
		check(await wait_clip(actor, "JumpLanding", hz) and actor.is_on_floor(),
			"Running jump enters source landing on contact" + label)
		check(not actor.act_landing, "Running jump keeps MD2" + label)
		var contact_clock: float = actor.simulation_clock
		check(actor.current_speed > 1.0, "Landing animation allows horizontal movement" + label)
		check(await wait_clip(actor, "Run", hz), "Landing resumes Run" + label)
		var resume_seconds: float = actor.simulation_clock - contact_clock
		moving_resume_seconds[hz] = resume_seconds
		check(actor.hybrid_motion.owns_pose, "Live gait owns the pose on Run entry" + label)
		check(resume_seconds <= 0.05 + 1.0 / hz + 0.00001,
			"Running landing hands back promptly%s (%.3f s)" % [label, resume_seconds])
		actor.requested_direction = Vector2.ZERO
		lab.reset_player()
		for i in 8:
			await tick()
		check(actor.drop_for_lab(1.0), "Small step down" + label)
		check(await wait_clip(actor, "JumpLanding", hz) and not actor.act_landing, "Small drop keeps MD2" + label)
		for i in ceili(0.07 * hz):
			await tick()
		compare_source(actor, oracle, "JumpLanding", "Low drop" + label)
		lab.reset_player()
		actor.requested_run = false
		actor.requested_direction = Vector2.RIGHT
		check(await wait_clip(actor, "Walk", hz), "Walk before jumping" + label)
		actor.requested_jump = true
		check(await wait_clip(actor, "JumpTakeoff", hz), "Walking takeoff" + label)
		actor.requested_jump = false
		actor.requested_direction = Vector2.ZERO
		check(await wait_clip(actor, "JumpLanding", hz) and not actor.act_landing, "Releasing walk midair keeps MD2" + label)
		check(actor.drop_for_lab(5.0), "Moving drop starts" + label)
		actor.requested_direction = Vector2.RIGHT
		check(await wait_clip(actor, "JumpAirborne", 4), "Moving drop airborne" + label)
		check(await wait_clip(actor, "JumpLanding", 2 * hz) and actor.act_landing, "High drop with lateral input" + label)
		actor.requested_run = true
		await check_sabre_landing_movement(lab, hz)
		await check_jump_attack_input(lab, hz)
	check(oracle.get("native_jump_pose_enabled") != true, "Shared actor defaults to the existing hybrid jump")
	print("MECHANIC_LAB_MD2_JUMP ", JSON.stringify({"checks": checks, "failures": failures, "moving_resume_seconds": moving_resume_seconds}))
	lab.free()
	oracle.free()
	quit(0 if failures.is_empty() else 1)

func check_sabre_landing_movement(lab, hz: int) -> void:
	var actor = lab.player
	actor.requested_direction = Vector2.ZERO
	lab.reset_player()
	for i in 8:
		await physics_frame
	check(actor.drop_for_lab(5.0), "Sabre movement fixture starts a drop at %d Hz" % hz)
	for i in 2:
		await physics_frame
	var event := InputEventKey.new()
	event.physical_keycode = KEY_E
	event.pressed = true
	root.push_input(event, true)
	await physics_frame
	event = InputEventKey.new()
	event.physical_keycode = KEY_E
	root.push_input(event, true)
	for i in hz:
		await physics_frame
		if actor.is_on_floor():
			break
	check(actor.is_on_floor() and actor.active_clip == "AirAttack", "Sabre enters the landing animation at %d Hz" % hz)
	if not actor.is_on_floor():
		return
	var origin: Vector3 = actor.global_position
	var touchdown_tick := Engine.get_physics_frames()
	actor.requested_direction = Vector2(0.0, -1.0)
	actor.requested_run = true
	var first_step := -1
	for i in hz:
		await physics_frame
		if absf(actor.global_position.z - origin.z) > 0.00001:
			first_step = Engine.get_physics_frames() - touchdown_tick
			break
	var delay := 0.410354003
	check(first_step == ceili(delay * hz) and actor.active_clip == "AirAttack",
		"Sabre moves on the first physics step containing AN_ResumeMovement at %d Hz" % hz)
	var expected_travel: float = actor.run_speed * (float(first_step) / hz - delay)
	check(absf(absf(actor.global_position.z - origin.z) - expected_travel) < 0.001,
		"Sabre only moves during the open fraction of that step at %d Hz" % hz)
	print("SABRE_LANDING_MOVEMENT hz=", hz, " first_step=", first_step, " clip=", actor.active_clip,
		" travel=", absf(actor.global_position.z - origin.z), " expected=", expected_travel)
	actor.requested_direction = Vector2.ZERO
	for i in hz:
		await physics_frame
		if actor.combo.phase != &"air_attack" or actor.combo.remaining() <= 0.11:
			break
	var remaining: float = actor.combo.remaining()
	check(actor.combo.phase == &"air_attack" and remaining > 0.04 and remaining <= 0.11,
		"Sabre accepts a late tap while the aerial recovery is still active at %d Hz" % hz)
	var serial: int = actor.combo.serial
	var tap := InputEventKey.new()
	tap.physical_keycode = KEY_E
	tap.pressed = true
	root.push_input(tap, true)
	await physics_frame
	tap = InputEventKey.new()
	tap.physical_keycode = KEY_E
	root.push_input(tap, true)
	check(actor.combo.serial == serial and actor.combo.phase == &"air_attack",
		"The fresh tap does not cut off the aerial recovery at %d Hz" % hz)
	for i in ceili(0.2 * hz):
		await physics_frame
		if actor.combo.serial != serial:
			break
	check(actor.combo.serial == serial + 1 and actor.combo.index == 0 and actor.combo.phase == &"attack"
		and not actor.combo.held,
		"The released tap starts exactly the first ground attack after the dive at %d Hz" % hz)


func send_attack(pressed: bool, mouse: bool) -> void:
	var event: InputEvent
	if mouse:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.position = root.get_visible_rect().get_center()
		event = click
	else:
		var key := InputEventKey.new()
		key.physical_keycode = KEY_E
		event = key
	event.pressed = pressed
	root.push_input(event, true)


func check_jump_attack_input(lab, hz: int) -> void:
	var actor = lab.player
	actor.scripted_input = false
	for tap_before_jump: bool in [true, false]:
		lab.reset_player()
		for i in 8:
			await physics_frame
		var group := lab.get_node("Zombies") as Node3D
		lab.get_node("HUD/SpawnZombie").pressed.emit()
		var zombie: CharacterBody3D = group.get_children().back()
		zombie.set_physics_process(false)
		zombie.global_position = actor.global_position + Vector3.BACK * 1.5
		zombie.set("health", 100)
		var clips: Array[String] = []
		var record := func(_index, clip, _serial): clips.append(clip)
		actor.attack_accepted.connect(record)
		if tap_before_jump:
			send_attack(true, false)
			send_attack(false, false)
		Input.action_press(&"jump")
		if not tap_before_jump:
			send_attack(true, true)
		await physics_frame
		Input.action_release(&"jump")
		if not tap_before_jump:
			send_attack(false, true)
		for i in 2:
			await physics_frame
		var airborne_attack: bool = not actor.is_on_floor() and actor.combo.phase == &"air_attack"
		check(airborne_attack and clips == ["AirAttack"] and not actor.combo.held and zombie.get("health") == 100,
			"One fresh attack survives the takeoff tick at %d Hz (E tap first: %s)" % [hz, tap_before_jump])
		for i in hz:
			await physics_frame
		var final_health: int = zombie.get("health")
		check(final_health == 80 and clips == ["AirAttack"], "The Sabre dive deals 20 damage exactly once at %d Hz" % hz)
		print("TAKEOFF_ATTACK hz=", hz, " tap_first=", tap_before_jump,
			" clips=", clips, " airborne_attack=", airborne_attack, " final_health=", final_health)
		actor.attack_accepted.disconnect(record)
		zombie.free()

	lab.reset_player()
	for i in 8:
		await physics_frame
	send_attack(true, false)
	await physics_frame
	check(actor.combo.phase == &"attack", "The prior strike starts on the ground at %d Hz" % hz)
	Input.action_press(&"jump")
	await physics_frame
	Input.action_release(&"jump")
	for i in 3:
		await physics_frame
	check(not actor.is_on_floor() and not actor.combo.active(),
		"A held trigger from a previous tick does not start a new dive at %d Hz" % hz)
	send_attack(false, false)
	actor.scripted_input = true



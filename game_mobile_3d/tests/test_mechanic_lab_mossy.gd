extends SceneTree
## Requires local Mossy export, MD2 Research, and the Dummy audio driver.
var failures: Array[String] = []

func _initialize() -> void:
	run.call_deferred()

func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
		printerr("FAIL ", message)

func ticks(count: int) -> void:
	for i in count:
		await physics_frame

func run() -> void:
	var lab = preload("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	await ticks(26)
	var group = lab.get_node("Zombies")
	var gait = lab.get_node("HUD/ZombieGait")
	var button = lab.get_node("HUD/SpawnMossy")
	var base = lab.get_node("HUD/BaseZombieToggle")
	var audio = lab._combat_audio
	lab._set_combat_audio(true)
	base.button_pressed = true
	gait.select(0)
	gait.item_selected.emit(0)
	button.pressed.emit()
	if group.get_child_count() != 1:
		printerr("FAIL Mossy spawn: ", lab.get_node("HUD/SpawnStatus").text)
		lab.free()
		quit(1)
		return
	var z = group.get_child(0)
	# Leave a full stride before contact so both live toggles and footsteps occur.
	z.global_position = lab.player.global_position + Vector3(0, 0.002, 6.4)
	var original = z._mesh.mesh
	check(z.is_mossy and not z.is_baby and z.health == 12 and z.max_health == 12, "base HP")
	var names := [z._mesh.material_override.resource_name]
	var bank := {"idle":3, "aggro":3, "step":5, "attack":7, "hurt":4, "death":3}
	for event in bank:
		var samples: Array = audio._groups.get(StringName("mossy_" + event), [])
		check(samples.size() == bank[event], event + " samples")
		for clip in samples:
			check(clip.get_length() > 0.2 and not clip.stereo, "mono PCM " + event)
	var observed := {}
	for i in 220:
		await physics_frame
		if i == 30 or i == 44 or i == 65:
			var mode := 0 if i == 44 else 1
			gait.select(mode)
			gait.item_selected.emit(mode)
			check(z.actions_stuff_animation == (mode == 1), "live animation toggle")
		observed[z.animation.current_animation] = true
		if lab.player_health < 100:
			break
	print("live clips ", observed, " HP ", lab.player_health)
	check(observed.keys().any(func(k): return str(k).begins_with("Zombie_Walk")), "MD2 chase")
	check(observed.has(z.ActionsStuff.PURSUIT), "ACT chase")
	check(z._mesh.mesh == original and z.health == 12, "state preserved")
	check(lab.player_health == 92.5 and lab.get_node("CombatHUD/PlayerHealth").text.begins_with("92.5 "), "fractional hit")
	await ticks(3)
	var numbers := lab.get_node("CombatEffects/PlayerDamageNumbers")
	check(numbers.get_child_count() == 1 and numbers.get_child(0).get_child_count() == 3, "7.5 popup")
	for event in ["aggro","step","attack"]:
		check(audio._next_choice.has(StringName("mossy_" + event)), "live cue " + event)
	z.idle_audio.emit(z.combat_center())
	audio.flush_zombie_idle()
	check(audio._next_choice.has(&"mossy_idle"), "idle routing")
	for damage in [3, 12]:
		group.strike_bolt({"collider":z, "position":z.combat_center()}, Vector3.RIGHT, damage,
			{"damage":damage, "strength":180.0, "angle":20.0, "stagger":2.0})
		await ticks(4)
		check(z.health == (9 if damage == 3 else 0), "reaction HP")
		check(z._mesh.mesh == original, "same skinned model on hit and death")
	check(audio._next_choice.has(&"mossy_death") and audio._next_choice.has(&"mossy_hurt"), "reaction routing")
	# Direct feedback can arrive before this tick's presentation pose.
	var pose_frame: int = lab._combat_pose_frame
	lab._combat_pose_frame = -1
	for lethal in [false, true]:
		lab._on_melee_contact_visual(z, z.combat_center(), 501, {"remaining": 0 if lethal else 2})
		var batch = audio._reaction_deaths if lethal else audio._reaction_hurts
		check(not batch.groups.is_empty() and batch.groups.back() == (&"mossy_death" if lethal else &"mossy_hurt"),
			"Mossy keeps its voice before pose presentation")
		batch.clear()
	lab._combat_pose_frame = pose_frame
	await ticks(18)
	check(z.ragdoll != null and z.health == 0, "ragdoll handoff")
	lab.reset_player()
	await ticks(4)
	base.button_pressed = false
	for i in 4:
		button.pressed.emit()
		var other = group.get_child(-1)
		check(other.is_mossy and other.health == 72 and other.actions_stuff_animation, "training HP and gait")
		check(not names.has(other._mesh.material_override.resource_name), "bag repeats")
		names.append(other._mesh.material_override.resource_name)
	lab.get_node("HUD/SpawnZombie").pressed.emit()
	var normal = group.get_child(-1)
	check(not normal.is_mossy and normal.health == 48 and normal._melee_damage == 6, "unmodified adult")
	for prior_batch in [false, true]:
		audio.reset()
		var ear: Vector3 = audio._zombie_listener_position()
		for i in 6:
			audio.mossy_alert(ear + Vector3.RIGHT * (0.5 + 0.1 * i))
		if prior_batch:
			audio.flush_zombie_combat_cues()
		audio.zombie_telegraph(ear + Vector3.FORWARD * 1.3, true, func(): return true)
		audio.zombie_telegraph(ear + Vector3.LEFT * 1.4, false, func(): return true, true)
		audio.zombie_attack(ear + Vector3.BACK, true)
		audio.flush_zombie_combat_cues()
		var first: int = audio.ATTACK_POOL * audio.VOICES_PER_POOL
		var active = audio._voice_groups.slice(first, first + audio.VOICES_PER_POOL)
		print("MOSSY_PRIORITY ", prior_batch, " ", active)
		check(active.has(&"zombie_hit") and active.has(&"baby_windup") and active.has(&"mossy_attack"),
			"Contact and pending attacks outrank alerts from nearby Mossy zombies")
	lab._set_combat_audio(false)
	lab.reset_player()
	await ticks(6)
	var deadline := Time.get_ticks_msec() + 240
	while Time.get_ticks_msec() < deadline:
		await process_frame
	print("MOSSY ", names, " failures=", failures)
	lab.free()
	quit(0 if failures.is_empty() else 1)

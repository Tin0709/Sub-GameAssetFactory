extends SceneTree

const CrossPollinator := preload("res://scripts/mechanic_lab_cross_pollinator.gd")
const WALK_SOURCES := [
	"Player_Master_Walk", "Player_Master_Walk", "Player_2H_Medium_Walk",
	"Player_Crossbow_Walk", "Player_Master_Walk",
]
const NEW_WEAPON_NAMES := ["Meat Cleaver", "Bow", "Gauntlets", "Pickaxe", "Shovel", "Axe"]

class ClipImportProbe extends "res://scripts/mechanic_lab_player.gd":
	var source_loads := 0

	func _import_private_clip_scene(path: String) -> Node3D:
		source_loads += 1
		return super._import_private_clip_scene(path)

var failures := 0
var contacts: Array[String] = []

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL ", message)

func ticks(count: int) -> void:
	for i in count:
		await physics_frame

func attack(pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = KEY_E
	event.pressed = pressed
	root.push_input(event, true)

func tap_attack() -> void:
	attack(true)
	await ticks(2)
	attack(false)

func equip(menu: OptionButton, index: int) -> void:
	menu.select(index)
	menu.item_selected.emit(index)

func check_melee_combo_resume(lab: Node3D) -> void:
	var menu := lab.get_node("HUD/Weapon") as OptionButton
	var rate := Engine.physics_ticks_per_second
	await ticks(12)
	for weapon: int in [lab.Weapon.SABRE, lab.Weapon.SWORD, lab.Weapon.CURVED_GREATSWORD,
			lab.Weapon.GAUNTLETS, lab.Weapon.BASIC_GAUNTLETS, lab.Weapon.CLEAVER,
			lab.Weapon.PICKAXE, lab.Weapon.AXE]:
		var label := menu.get_item_text(weapon)
		equip(menu, weapon)
		check(lab._equipped_weapon == weapon, "The combo-resume fixture equips " + label)
		var variants: Array[int] = []
		var accepted_at: Array[float] = []
		var record_attack := func(index: int, _clip: String, _serial: int, at: float):
			variants.append(index + 1)
			accepted_at.append(at)
		lab.player.attack_accepted_timed.connect(record_attack)
		await tap_attack()
		await ticks(roundi(1.20 * rate) - 2)
		var outside_ready: bool = not lab.player.combo.active()
		await tap_attack()
		await ticks(roundi(1.10 * rate) - 2)
		var inside_ready: bool = not lab.player.combo.active()
		await tap_attack()
		if weapon == lab.Weapon.CURVED_GREATSWORD:
			await ticks(roundi(1.20 * rate) - 2)
			check(lab.player.combo.phase == &"recovery",
				"The second Greatsword hit is still in its authored recovery after 1.20 s")
			await tap_attack()
		await ticks(2 * rate)
		var intervals: Array[float] = []
		for index in range(1, accepted_at.size()):
			intervals.append(snappedf(accepted_at[index] - accepted_at[index - 1], 0.001))
		var expected_intervals := [1.20, 1.10, 1.20] if weapon == lab.Weapon.CURVED_GREATSWORD else [1.20, 1.10]
		var expected_variants := [1, 1, 2, 3] if weapon == lab.Weapon.CURVED_GREATSWORD else [1, 1, 2]
		check(inside_ready and outside_ready and intervals == expected_intervals,
			"%s receives both taps from idle on opposite sides of the deadline" % label)
		check(variants == expected_variants,
			"%s follows the idle combo deadline and any remaining active recovery" % label)
		print("LAB_MELEE_COMBO_RESUME weapon=", label, " variants=", variants,
			" ready=", [inside_ready, outside_ready], " intervals_s=", intervals)
		lab.player.attack_accepted_timed.disconnect(record_attack)
	equip(menu, lab.Weapon.SABRE)

func check_shovel_combo_resume(lab: Node3D) -> void:
	var menu := lab.get_node("HUD/Weapon") as OptionButton
	await ticks(12)
	equip(menu, lab.Weapon.SHOVEL)
	check(lab._equipped_weapon == lab.Weapon.SHOVEL, "The combo-resume fixture equips Shovel")
	if lab._equipped_weapon != lab.Weapon.SHOVEL:
		return
	var group := lab.get_node("Zombies")
	lab.get_node("HUD/SpawnZombie").pressed.emit()
	if group.get_child_count() != 1:
		check(false, "The combo-resume fixture has a living target")
		return
	var target := group.get_child(0) as CharacterBody3D
	target.set_physics_process(false)
	target.global_position = lab.player.global_position + Vector3.BACK * 1.55
	target.health = 200
	target.max_health = 200
	await ticks(2)
	var accepted: Array[String] = []
	var accepted_at: Array[float] = []
	var damage: Array[int] = []
	var record_attack := func(_index: int, clip: String, _serial: int, at: float):
		accepted.append(clip)
		accepted_at.append(at)
	var record_hit := func(_point, _direction, _clip, _index, _serial, _lethal):
		damage.append(target.health)
	lab.player.attack_accepted_timed.connect(record_attack)
	group.sabre_contact.connect(record_hit)
	await tap_attack()
	await ticks(2 * Engine.physics_ticks_per_second - 2)
	check(not lab.player.combo.active(), "The first Shovel recovery finishes before the second tap")
	await tap_attack()
	await ticks(roundi(2.90 * Engine.physics_ticks_per_second) - 2)
	check(not lab.player.combo.active(), "The second Shovel recovery finishes before the last tap")
	await tap_attack()
	await ticks(roundi(3.10 * Engine.physics_ticks_per_second) - 2)
	await tap_attack()
	await ticks(Engine.physics_ticks_per_second)
	check(accepted == ["NativeShovelAttack1", "NativeShovelAttack2", "NativeShovelAttack3", "NativeShovelAttack1"],
		"Shovel taps inside three seconds resume the combo, and taps after three seconds restart it")
	check(damage == [185, 170, 110, 95], "The resumed Shovel finisher deals its normal damage")
	var intervals: Array[float] = []
	for index in range(1, accepted_at.size()):
		intervals.append(snappedf(accepted_at[index] - accepted_at[index - 1], 0.001))
	check(intervals == [2.0, 2.90, 3.10], "The accepted taps cross the configured combo deadline")
	equip(menu, lab.Weapon.AXE)
	check(lab._equipped_weapon == lab.Weapon.AXE, "The weapon-switch fixture equips Axe between Shovel swings")
	equip(menu, lab.Weapon.SHOVEL)
	await tap_attack()
	await ticks(Engine.physics_ticks_per_second)
	check(accepted.back() == "NativeShovelAttack1", "Switching out and back clears the saved Shovel combo")
	lab.reset_player()
	await ticks(3)
	await tap_attack()
	await ticks(Engine.physics_ticks_per_second)
	check(accepted.back() == "NativeShovelAttack1", "Resetting the Lab clears the saved Shovel combo")
	lab.player.attack_accepted_timed.disconnect(record_attack)
	group.sabre_contact.disconnect(record_hit)
	target.free()
	lab.reset_player()
	await ticks(3)
	equip(menu, lab.Weapon.SABRE)
	print("LAB_SHOVEL_COMBO_RESUME clips=", accepted, " hp=", damage, " intervals_s=", intervals)

func check_new_weapons(lab: Node3D, menu: OptionButton, target: Node3D) -> void:
	var weapon_mesh := lab._weapon_mesh as MeshInstance3D
	for sample: Array in [[5, 13, "NativeCleaverAttack1", 20, 0.0], [7, 9, "NativeGauntletAttack1", 22, 1.25],
			[8, 16, "NativePickaxeAttack1", 28, 1.5], [9, 15, "NativeShovelAttack1", 30, 0.25],
			[10, 14, "NativeAxeAttack1", 21, 1.6]]:
		var index: int = sample[0]
		equip(menu, index)
		await ticks(10)
		var label := menu.get_item_text(index)
		var visible: bool = weapon_mesh.visible if index != 7 else lab._basic_gauntlet_mounts.size() == 2
		check(menu.selected == index and visible, "%s equips its MD2 mesh" % label)
		if menu.selected != index:
			continue
		if index != 7:
			check(weapon_mesh.get_active_material(0) == weapon_mesh.mesh.surface_get_material(0),
				"%s renders its own texture on the shared socket" % label)
		if index == 7:
			check(lab._basic_gauntlet_mounts.all(func(mount): return mount.visible and mount.mesh.get_surface_count() == 1),
				"Both fists wear the regular Gauntlets model")
		if index == 9:
			check(lab.player.clips.Walk.source_name == "Player_Shovel_Walk", "Shovel uses the native walking clip")
		target.health = 100
		target.global_position = lab.player.global_position + Vector3(0.0, 0.0, 1.6)
		await tap_attack()
		await ticks(100)
		check(target.health == 100 - sample[1] and contacts.has(sample[2]),
			"%s makes one grounded contact with its own source damage" % label)
		lab.reset_player()
		await ticks(12)
		var player = lab.player
		target.health = 100
		target.global_position = player.global_position + Vector3(0.0, 0.0, float(sample[4]) + 0.8)
		check(player.drop_for_lab(3.0), "%s can enter the air attack fixture" % label)
		await ticks(5)
		await tap_attack()
		check(target.health == 100, "%s waits for the landing before applying damage" % label)
		await ticks(115)
		check(target.health == 100 - sample[3], "%s applies its source jump-attack damage on landing (%d HP)" % [label, target.health])
	equip(menu, 6)
	await ticks(10)
	check(menu.selected == 6 and is_instance_valid(lab._bow) and lab._bow_mount.visible, "Bow equips its MD2 model")
	if menu.selected == 6:
		var bow = lab._bow
		var mounted := lab._bow_mount as MeshInstance3D
		var arrow_offset: Vector3 = bow.ARROW_OFFSET
		var relaxed := mounted.mesh
		var charge_cue := bow.get_node_or_null("BowChargeCue") as MeshInstance3D
		check(charge_cue != null and not charge_cue.visible, "Idle Bow hides the full-draw cue")
		target.global_position = lab.player.global_position + Vector3(0.0, 0.0, 4.0)
		target.health = 100
		attack(true)
		await ticks(12)
		check(charge_cue != null and not charge_cue.visible, "Partial draw does not show the full-draw cue")
		await ticks(30)
		check(charge_cue != null and charge_cue.visible, "Full draw shows a cue before ammunition is spent")
		if charge_cue != null:
			var presenter = lab.player.render_presenter
			var pose: Transform3D = presenter.display_meshes[presenter.meshes.find(mounted)]
			var nose := pose * arrow_offset
			check(charge_cue.global_position.distance_to(nose) < 0.002,
				"The ready cue follows the interpolated Bow muzzle")
		check(bow.ammo == 15 and target.health == 100 and mounted.mesh != relaxed,
			"Holding Bow draws its mesh and spends no ammo")
		var launch_errors: Array[float] = []
		var launch_visibility: Array[bool] = []
		var record_launch := func(projectile: Node3D, _charged: bool) -> void:
			var muzzle := mounted.to_global(arrow_offset)
			launch_errors.append(projectile.global_position.distance_to(muzzle))
			launch_visibility.append(projectile.visible and projectile.layers != 0)
		bow.bolt_launched.connect(record_launch)
		var draw_display_time: float = lab.player.render_presenter.display_clock
		attack(false)
		check(lab.player.bow_charge_cue_age(draw_display_time) >= 0.0,
			"Letting go of E keeps the cue on the last displayed draw pose")
		await ticks(5)
		bow.bolt_launched.disconnect(record_launch)
		check(charge_cue != null and not charge_cue.visible, "Releasing Bow removes the full-draw cue")
		check(launch_errors.size() == 1 and launch_errors[0] < 0.002,
			"Bow launches from the same bow-local spot as the ready cue")
		check(launch_visibility == [false] and bow._trails.size() == 1 and not bow._trails[0].launch_pending,
			"Bow reveals the arrow after the displayed draw reaches release")
		check(bow._trails.size() == 1 and bow._trails[0].get("charged", false),
			"Release through normal input marks a fully drawn Bow trail as charged")
		await ticks(17)
		check(bow.ammo == 14 and target.health == 46 and mounted.mesh == relaxed,
			"Releasing a fully drawn Bow fires one charged arrow for 54 damage")
		await ticks(12)
		await tap_attack()
		await ticks(7)
		check(bow._trails.size() == 1 and not bow._trails[0].get("charged", true),
			"A short tap keeps the normal visual trail")
		await ticks(21)
		check(bow.ammo == 13 and target.health == 28, "A short Bow tap fires one regular arrow for 18 damage")
		await ticks(12)
		attack(true)
		await ticks(34)
		check(charge_cue != null and charge_cue.visible, "A second full draw renews the ready cue")
		if charge_cue != null:
			await check_bow_ready_cover(lab, charge_cue)
		lab.reset_player()
		attack(false)
		await ticks(25)
		check(charge_cue != null and not charge_cue.visible, "Retry clears the full-draw cue")
		check(bow.ammo == 15 and target.health == 28, "Reset cancels a draw before it fires")
		await check_bow_wall_impact_frame(lab, bow)
	target.health = 100
	target.position = Vector3(0.0, 0.0, 5.0)

func check_projectile_shader_preparation(lab: Node3D) -> void:
	lab.set_process(false)
	await ticks(4)
	var actor: CharacterBody3D = lab.get("player")
	var initial_shaders := initial_projectile_shader_count()
	check(lab.get("_next_projectile_shader") == initial_shaders,
		"The Mobile renderer submits its projectile shaders before gameplay starts")
	actor.set("combat_requested", true)
	lab._process(0.0)
	check(lab.get("_next_projectile_shader") == initial_shaders, "Preparation yields to combat input")
	actor.set("combat_requested", false)
	lab.set("_last_combat_preparation_frame_us", Time.get_ticks_usec() - 1000000)
	lab._process(0.0)
	check(lab.get("_next_projectile_shader") == initial_shaders, "Preparation yields after a slow frame")

	var shaders: Array[int] = []
	var clips: Array[int] = []
	for i in range(initial_shaders, 11):
		lab.set("_last_combat_preparation_frame_us", Time.get_ticks_usec())
		lab._process(0.0)
		shaders.append(lab.get("_next_projectile_shader"))
		var staged: Variant = actor.get("_prepared_crossbow_clips")
		clips.append(staged.size() if staged is Dictionary else -1)
	check(shaders == [1, 2, 3, 4, 4, 4, 4, 4, 4, 4, 4].slice(initial_shaders),
		"Only shaders pending at startup need an idle update")
	check(clips == [0, 0, 0, 0, 1, 2, 3, 4, 5, 6, 6].slice(initial_shaders),
		"After the shaders, the Lab stages one verified Crossbow gait scene per idle update")
	check(not actor.get("animation_player").has_animation_library(CrossPollinator.LOCOMOTION_LIBRARY)
		and lab.get("_bow") == null and lab.get("_crossbow") == null and lab.get("_equipped_weapon") == 0,
		"Preparation leaves the live rig and equipped weapon untouched")
	lab.set_process(true)

func initial_projectile_shader_count() -> int:
	return 4 if DisplayServer.get_name() != "headless" and RenderingServer.get_current_rendering_method() == &"mobile" else 0

func check_shader_slots_during_crowd_spawn(lab: Node3D) -> void:
	lab.set_process(false)
	await ticks(4)
	var group := lab.get_node("Zombies")
	var actor: CharacterBody3D = lab.get("player")
	var picker := lab.get_node("HUD/CrowdSpawnCount") as OptionButton
	var initial_shaders := initial_projectile_shader_count()
	var feedback_samples := [0]
	var prepare_feedback := func() -> Node3D:
		feedback_samples[0] += 1
		return null
	lab._pending_crowd_feedback_samples.assign([prepare_feedback, prepare_feedback])
	var pending_melee_samples: int = lab._pending_melee_pipeline_samples.size()
	picker.select(picker.get_item_index(50))
	lab.get_node("HUD/SpawnCrowd").pressed.emit()
	lab.set("_last_combat_preparation_frame_us", Time.get_ticks_usec())
	lab._process(0.0)
	check(group.get_child_count() > 0 and lab.get("_next_projectile_shader") == initial_shaders and feedback_samples[0] == 0,
		"The first slot creates zombies immediately")

	actor.set("combat_requested", true)
	lab.set("_last_combat_preparation_frame_us", Time.get_ticks_usec())
	lab._process(0.0)
	actor.set("combat_requested", false)
	check(lab.get("_next_projectile_shader") == initial_shaders and feedback_samples[0] == 0,
		"A queued crowd still yields renderer work to combat input")

	var shader_slots := 0
	var feedback_slots := 0
	for frame in 40:
		if lab.get("_crowd_spawns_left") == 0:
			break
		var previous_shader: int = lab.get("_next_projectile_shader")
		var previous_count := group.get_child_count()
		var previous_feedback: int = feedback_samples[0]
		lab.set("_last_combat_preparation_frame_us", Time.get_ticks_usec())
		lab._process(0.0)
		if lab.get("_next_projectile_shader") != previous_shader:
			shader_slots += 1
			check(lab.get("_next_projectile_shader") == previous_shader + 1
				and feedback_samples[0] == previous_feedback and group.get_child_count() == previous_count,
				"A shader slot compiles one shader and skips the spawn batch")
		if feedback_samples[0] != previous_feedback:
			feedback_slots += 1
			check(feedback_samples[0] == previous_feedback + 1
				and previous_shader == 4 and group.get_child_count() == previous_count,
				"A feedback slot draws one sample after the ranged shaders and skips the spawn batch")
		await process_frame

	check(shader_slots == 4 - initial_shaders and group.get_child_count() == 50,
		"A warm Mobile scene spends no crowd spawn slots on projectile shaders")
	check(feedback_slots == 2, "Both crowd feedback samples prepare between spawn batches")
	var clips: Dictionary = actor.get("_prepared_crossbow_clips")
	check(clips.is_empty() and lab._pending_melee_pipeline_samples.size() == pending_melee_samples,
		"Early crowd slots keep the generic melee samples and Crossbow clips queued")
	for frame in 6:
		lab.set("_last_combat_preparation_frame_us", Time.get_ticks_usec())
		lab._process(0.0)
	check(clips.size() == 6, "Crossbow clips still prepare after the crowd finishes")

func check_crossbow_preparation_during_ragdoll(lab: Node3D) -> void:
	lab.set_process(false)
	lab._set_combat_audio(false)
	await ticks(12)
	var group := lab.get_node("Zombies")
	var actor: CharacterBody3D = lab.player
	lab._next_projectile_shader = lab.PROJECTILE_SHADERS.size()
	lab._pending_crowd_feedback_samples.clear()
	lab._pending_melee_pipeline_samples.clear()
	var clips: Array[Dictionary] = lab._pending_crossbow_clips.duplicate()
	var meshes: Dictionary[StringName, Callable] = lab._pending_crossbow_mesh_loads.duplicate()
	var action: Dictionary = lab._pending_crossbow_action.duplicate()
	if clips.size() != 6 or meshes.size() != 3 or action.is_empty():
		check(false, "The recovery fixture starts with verified Crossbow imports queued")
		return
	var spawned: bool = group.spawn(actor, Basis.IDENTITY, lab.get_node("CombatEffects"))
	if not spawned:
		check(false, "The recovery fixture has a verified zombie")
		return
	var corpse := group.get_child(0) as CharacterBody3D
	corpse.take_hit(corpse.health, Vector3.RIGHT, Vector2.ZERO, 0.0)
	await ticks(3)
	check(corpse.ragdoll.running and actor.is_on_floor() and group.get_child_count() == 1,
		"Grounded idle player still has a ragdoll in the arena")
	lab._last_combat_preparation_frame_us = Time.get_ticks_usec()
	lab._process(0.0)
	check(lab._pending_crossbow_clips.size() == clips.size() and actor._prepared_crossbow_clips.is_empty(),
		"The normal update leaves gait imports queued while a corpse is present")

	# Probe the mesh and shot branches independently of their earlier dependencies.
	lab._pending_crossbow_clips.clear()
	lab._last_combat_preparation_frame_us = Time.get_ticks_usec()
	check(not lab._prepare_combat_resource() and lab._pending_crossbow_mesh_loads.size() == meshes.size(),
		"Recovery leaves optional Crossbow mesh imports queued")
	lab._pending_crossbow_mesh_loads.clear()
	lab._last_combat_preparation_frame_us = Time.get_ticks_usec()
	check(not lab._prepare_combat_resource() and lab._pending_crossbow_action == action,
		"Recovery leaves the optional shot and recoil scene queued")
	lab._pending_crossbow_clips.assign(clips)
	lab._pending_crossbow_mesh_loads.assign(meshes)
	lab._pending_crossbow_action = action
	actor.clear_prepared_crossbow_clips()
	lab._prepared_crossbow_meshes.clear()

	var feedback_draws := [0]
	lab._pending_melee_pipeline_samples.append(func() -> Node3D:
		feedback_draws[0] += 1
		return null)
	lab._last_combat_preparation_frame_us = Time.get_ticks_usec()
	check(lab._prepare_combat_resource() and feedback_draws[0] == 1,
		"Renderer preparation can still use a fast recovery frame")
	await ticks(120)
	check(group.get_child_count() == 0, "The corpse is removed through the normal recovery lifecycle")
	lab._last_combat_preparation_frame_us = Time.get_ticks_usec()
	check(lab._prepare_combat_resource() and lab._pending_crossbow_clips.size() == clips.size() - 1,
		"Crossbow preloading resumes on the first eligible update after recovery")

	if not group.spawn(actor, Basis.IDENTITY, lab.get_node("CombatEffects")):
		check(false, "A second zombie loads for the equip check")
		return
	var second := group.get_child(0) as CharacterBody3D
	second.take_hit(second.health, Vector3.RIGHT, Vector2.ZERO, 0.0)
	await ticks(3)
	equip(lab.get_node("HUD/Weapon"), lab.Weapon.CROSS_POLLINATOR)
	check(second.ragdoll.running and lab._equipped_weapon == lab.Weapon.CROSS_POLLINATOR
		and is_instance_valid(lab._crossbow) and lab._crossbow_mount.visible,
		"An explicit Crossbow equip still loads and mounts the weapon during recovery")
	if is_instance_valid(lab._crossbow):
		var shots := [0]
		lab._crossbow.shot_fired.connect(func(_origin): shots[0] += 1)
		await tap_attack()
		await ticks(45)
		check(shots[0] == 1, "The explicitly equipped Crossbow accepts the first shot during recovery")

func check_crossbow_shared_action_source(lab: Node3D) -> void:
	var probe := ClipImportProbe.new()
	probe.skeleton = lab.player.skeleton
	probe.animation_player = lab.player.animation_player
	probe.clips = lab.player.clips.duplicate(true)
	var profile := CrossPollinator.combat_profile(lab._crossbow_mesh_source)
	var entries: Array = profile.additional_clips
	var stale := entries.duplicate(true)
	stale[1].sha256 = "0".repeat(64)
	check(not probe._load_private_clip_library(stale, CrossPollinator.LIBRARY, profile)
		and not probe.animation_player.has_animation_library(CrossPollinator.LIBRARY)
		and not probe.clips.has(CrossPollinator.SHOT), "A mismatched recovery digest rejects the whole staged library")
	var wrong_duration := entries.duplicate(true)
	wrong_duration[1].duration += 0.1
	check(not probe._load_private_clip_library(wrong_duration, CrossPollinator.LIBRARY, profile)
		and not probe.animation_player.has_animation_library(CrossPollinator.LIBRARY)
		and not probe.clips.has(CrossPollinator.SHOT), "A mismatched recovery duration rejects the whole staged library")
	probe.source_loads = 0
	var loaded := probe._load_private_clip_library(entries, CrossPollinator.LIBRARY, profile)
	check(loaded and probe.source_loads == 1, "Crossbow shot and recovery reuse one verified, retargeted source")
	if loaded:
		var library := probe.animation_player.get_animation_library(CrossPollinator.LIBRARY)
		var shot := library.get_animation(CrossPollinator.SHOT)
		var recovery := library.get_animation(CrossPollinator.RECOVERY)
		check(shot != null and recovery != null and shot != recovery
			and shot.get_track_count() == recovery.get_track_count(), "Shot and recovery remain independent animations")
	probe.free()

func check_crossbow_idle_preparation(lab: Node3D) -> void:
	lab.set_process(false)
	lab._set_combat_audio(false)
	await ticks(12)
	var player: CharacterBody3D = lab.player
	var menu := lab.get_node("HUD/Weapon") as OptionButton
	var look_key := "NativeLabCrossbowLook"
	equip(menu, lab.Weapon.CROSS_POLLINATOR)
	if not is_instance_valid(lab._crossbow):
		check(false, "Crossbow equips with verified weapon data")
		return
	check(not player.clips.has(look_key), "Crossbow equip leaves the look-around clip unloaded")
	var shots := [0]
	lab._crossbow.shot_fired.connect(func(_origin): shots[0] += 1)
	await tap_attack()
	await ticks(55)
	check(shots[0] == 1 and not player.clips.has(look_key), "Cold Crossbow fires before the idle gesture is prepared")

	equip(menu, lab.Weapon.SABRE)
	player._idle_wait = 0.75
	lab._last_combat_preparation_frame_us = Time.get_ticks_usec()
	lab._prepare_combat_resource()
	check(not player.clips.has(look_key) and player.clips.InspectWeapon.source_name == "Player_Idle_Novelty_ExamineWeapon",
		"Switching away cancels the queued Crossbow look")
	equip(menu, lab.Weapon.CROSS_POLLINATOR)
	lab._next_projectile_shader = lab.PROJECTILE_SHADERS.size()
	lab._pending_crowd_feedback_samples.clear()
	lab._pending_melee_pipeline_samples.clear()
	player._idle_wait = 0.75
	player.scripted_input = true
	player.requested_direction = Vector2.RIGHT
	lab._last_combat_preparation_frame_us = Time.get_ticks_usec()
	lab._prepare_combat_resource()
	check(not player.clips.has(look_key), "Look-around preparation yields to movement input")
	player.requested_direction = Vector2.ZERO
	player.scripted_input = false

	var actors := lab.get_node("Zombies")
	if actors.spawn(player, Basis.IDENTITY, lab.get_node("CombatEffects")):
		var corpse := actors.get_child(0) as CharacterBody3D
		corpse.take_hit(corpse.health, Vector3.RIGHT, Vector2.ZERO, 0.0)
		await ticks(3)
		lab._last_combat_preparation_frame_us = Time.get_ticks_usec()
		lab._prepare_combat_resource()
		check(corpse.ragdoll.running and not player.clips.has(look_key),
			"Look-around preparation yields to ragdoll recovery")
		await ticks(120)
	else:
		check(false, "Recovery fixture loads a verified zombie")

	player._idle_wait = 1.0
	lab._slow_renderer_idle_us = 0
	for frame in 2:
		lab._last_combat_preparation_frame_us = Time.get_ticks_usec() - 1000000
		lab._prepare_combat_resource()
	check(not player.clips.has(look_key), "Two slow frames cannot spend the idle preparation budget")
	lab._last_combat_preparation_frame_us = Time.get_ticks_usec() - 1000000
	lab._prepare_combat_resource()
	check(player.clips.has(look_key)
		and player.clips.get("InspectWeapon", {}).get("source_name") == "Player_Idle_Novelty_LookAround_Crossbow",
		"The verified Crossbow look loads on an eligible quiet frame")
	check(is_equal_approx(player._idle_wait, 1.0), "Preparing the look does not restart the idle timer")
	player._idle_wait = 5.8
	await ticks(8)
	check(player.active_clip == "Idle", "Ordinary idle still precedes the six-second inspection window")
	await ticks(8)
	check(player.active_clip == "InspectWeapon" and player.source_transition.duration >= 0.16,
		"Crossbow still begins and blends into its verified inspection after six idle seconds")

func check_crossbow_mesh_preparation(lab: Node3D) -> void:
	lab.set_process(false)
	await ticks(12)
	var actor: CharacterBody3D = lab.get("player")
	var earlier_steps: int = 4 - initial_projectile_shader_count() + lab._pending_crossbow_clips.size() \
		+ lab._pending_crowd_feedback_samples.size() + lab._pending_melee_pipeline_samples.size()
	for step in earlier_steps:
		lab._last_combat_preparation_frame_us = Time.get_ticks_usec()
		lab._prepare_combat_resource()
	check(lab._prepared_crossbow_meshes.is_empty() and lab._pending_crossbow_mesh_loads.size() == 3,
		"Crossbow meshes wait for the existing preparation steps")
	actor.set("combat_requested", true)
	lab._last_combat_preparation_frame_us = Time.get_ticks_usec()
	check(not lab._prepare_combat_resource() and lab._prepared_crossbow_meshes.is_empty(),
		"Mesh preparation yields to live combat input")
	actor.set("combat_requested", false)
	for step in 3:
		lab._last_combat_preparation_frame_us = Time.get_ticks_usec()
		lab._prepare_combat_resource()
		check(lab._prepared_crossbow_meshes.size() == step + 1, "Each idle update imports one Crossbow mesh")
	var prepared: Dictionary = lab._prepared_crossbow_meshes.duplicate()
	check(prepared.size() == 3 and not prepared.values().has(null) and lab._crossbow == null,
		"Preparing the three meshes keeps the equipped weapon and live effects untouched")
	var profile: Dictionary = CrossPollinator.combat_profile(lab._crossbow_mesh_source)
	var shot_path: String = profile.additional_clips[0].path
	var clips: Dictionary = actor.get("_prepared_crossbow_clips")
	check(not clips.has(shot_path), "The shot import waits until the Crossbow meshes are ready")
	lab._last_combat_preparation_frame_us = Time.get_ticks_usec()
	check(lab._prepare_combat_resource(), "The next eligible idle update prepares the shared Crossbow action")
	var action_scene: Node3D = clips.get(shot_path)
	check(is_instance_valid(action_scene) and not action_scene.is_inside_tree(),
		"Both shot entries share one prepared source scene before equip")
	var source_mixers: Array[Node] = action_scene.find_children("*", "AnimationPlayer", true, false) if is_instance_valid(action_scene) else []
	check(source_mixers.size() == 1, "The prepared Crossbow source scene has one animation player")
	if source_mixers.size() == 1:
		var source_mixer := source_mixers[0] as AnimationPlayer
		for name in source_mixer.get_animation_list():
			if name == "RESET":
				continue
			var source_shot := source_mixer.get_animation(name)
			var source_frame_count := roundi(source_shot.length * 30.0) + 1
			var most_keys := 0
			for track in source_shot.get_track_count():
				most_keys = maxi(most_keys, source_shot.track_get_key_count(track))
			check(most_keys == source_frame_count, "The prepared Crossbow shot uses the authored 30 Hz key count")
	equip(lab.get_node("HUD/Weapon"), lab.Weapon.CROSS_POLLINATOR)
	check(lab._crossbow != null and lab._crossbow.bolt_mesh == prepared.get(&"bolt")
		and lab._crossbow_mount.mesh == prepared.get(&"carry")
		and actor.get("_crossbow_recoil_mesh") == prepared.get(&"recoil"),
		"Equipping the Crossbow uses all three prepared meshes")
	check(lab._prepared_crossbow_meshes.is_empty() and lab._pending_crossbow_mesh_loads.is_empty(),
		"Equipping consumes the prepared meshes and pending imports")
	check(not is_instance_valid(action_scene) and clips.is_empty(),
		"Equipping releases the shared source scene and gait cache")
	var animation_player := actor.get("animation_player") as AnimationPlayer
	if animation_player.has_animation_library(CrossPollinator.LIBRARY):
		var library := animation_player.get_animation_library(CrossPollinator.LIBRARY)
		var shot := library.get_animation(CrossPollinator.SHOT)
		var recovery := library.get_animation(CrossPollinator.RECOVERY)
		check(shot != null and recovery != null and shot != recovery and is_equal_approx(shot.length, recovery.length),
			"Shot and recovery have their distinct retargeted animations after one shared import")
	else:
		check(false, "Equipping registers the shared Crossbow action")

func check_crossbow_empty_magazine(lab: Node3D) -> void:
	var weapon := lab.get("_crossbow") as CrossPollinator
	var actor: CharacterBody3D = lab.get("player")
	var accepted: Array[int] = []
	var released: Array[int] = []
	var record_attack := func(_index: int, clip: String, serial: int):
		if clip == CrossPollinator.SHOT:
			accepted.append(serial)
	var record_shot := func(_origin: Vector3):
		released.append(Engine.get_physics_frames())
	actor.attack_accepted.connect(record_attack)
	weapon.shot_fired.connect(record_shot)
	var rate := Engine.physics_ticks_per_second
	attack(true)
	await ticks(ceili(4.17 * rate))
	check(weapon.ammo == 0 and released.size() == CrossPollinator.AMMO_MAX,
		"Holding E spends the full magazine at the normal fire rate")
	check(accepted.size() == released.size() and not actor.combo.active(),
		"The last shot recovers and the empty Crossbow stops accepting shot animations")
	var recharge := CrossPollinator.RECHARGE_DELAY + CrossPollinator.RECHARGE_PERIOD
	for step in ceili(recharge * rate):
		if released.size() > CrossPollinator.AMMO_MAX:
			break
		await physics_frame
	check(released.size() == CrossPollinator.AMMO_MAX + 1 and accepted.size() == released.size()
		and weapon.ammo == 0, "A held trigger shoots exactly once when the first bolt returns")
	if released.size() > CrossPollinator.AMMO_MAX:
		var elapsed := float(released[-1] - released[-2]) / rate
		check(elapsed >= recharge - 1.0 / rate and elapsed <= recharge + 3.0 / rate,
			"Continuing to hold the trigger honors the original ammunition delay")
	attack(false)
	await ticks(ceili(0.75 * rate))
	await tap_attack()
	await ticks(ceili(recharge * rate))
	check(released.size() == CrossPollinator.AMMO_MAX + 1 and accepted.size() == released.size()
		and weapon.ammo > 0, "Releasing an empty trigger leaves no shot queued for the next bolt")
	for use_mouse: bool in [false, true]:
		released.clear()
		accepted.clear()
		weapon.ammo = 0
		weapon._recharge_remaining = 0.15
		weapon.set_physics_process(true)
		var trigger: InputEvent
		if use_mouse:
			var mouse := InputEventMouseButton.new()
			mouse.button_index = MOUSE_BUTTON_LEFT
			mouse.position = root.get_visible_rect().get_center()
			trigger = mouse
		else:
			var key := InputEventKey.new()
			key.physical_keycode = KEY_E
			trigger = key
		trigger.pressed = true
		root.push_input(trigger, true)
		await ticks(2)
		check((actor._left if use_mouse else actor._e) and not actor.combo.active(),
			"The empty crossbow receives the trigger before explicit input cancellation")
		actor.release_inputs()
		await ticks(ceili(0.50 * rate))
		check(released.is_empty() and accepted.is_empty() and weapon.ammo == 1,
			"Explicit cancellation drops the held %s trigger before the next bolt returns" % ("LMB" if use_mouse else "E"))
		trigger.pressed = false
		root.push_input(trigger, true)
		await ticks(ceili(0.30 * rate))
	actor.attack_accepted.disconnect(record_attack)
	weapon.shot_fired.disconnect(record_shot)

func run() -> void:
	var lab = preload("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	if "--bow-recovery-taps" in OS.get_cmdline_user_args():
		await ticks(14)
		lab._select_weapon(lab.Weapon.BOW)
		check(lab._equipped_weapon == lab.Weapon.BOW, "The recovery fixture equips Bow")
		await check_bow_recovery_taps(lab)
		print("BOW_RECOVERY_TAPS failures=", failures)
		lab.free()
		quit(int(failures > 0))
		return
	if OS.get_cmdline_user_args().has("--melee-combo-resume"):
		await check_melee_combo_resume(lab)
		print("MECHANIC_LAB_MELEE_COMBO_RESUME failures=", failures)
		lab.free()
		quit(0 if failures == 0 else 1)
		return
	if OS.get_cmdline_user_args().has("--shovel-combo-resume"):
		await check_shovel_combo_resume(lab)
		lab.free()
		quit(0 if failures == 0 else 1)
		return
	if OS.get_cmdline_user_args().has("--crossbow-idle-prepare"):
		await check_crossbow_idle_preparation(lab)
		print("MECHANIC_LAB_CROSSBOW_IDLE_PREPARATION failures=", failures)
		lab.free()
		quit(0 if failures == 0 else 1)
		return
	if OS.get_cmdline_user_args().has("--crossbow-shared-action-source"):
		check_crossbow_shared_action_source(lab)
		print("MECHANIC_LAB_CROSSBOW_SHARED_SOURCE failures=", failures)
		lab.free()
		quit(0 if failures == 0 else 1)
		return
	if OS.get_cmdline_user_args().has("--crossbow-recovery-prewarm"):
		await check_crossbow_preparation_during_ragdoll(lab)
		print("MECHANIC_LAB_CROSSBOW_RECOVERY_PREWARM failures=", failures)
		lab.free()
		quit(0 if failures == 0 else 1)
		return
	if OS.get_cmdline_user_args().has("--crossbow-empty-magazine"):
		await ticks(12)
		equip(lab.get_node("HUD/Weapon"), lab.Weapon.CROSS_POLLINATOR)
		if lab._crossbow == null:
			check(false, "The verified Crossbow equips")
		else:
			await ticks(12)
			await check_crossbow_empty_magazine(lab)
		print("MECHANIC_LAB_CROSSBOW_EMPTY_MAGAZINE failures=", failures)
		lab.free()
		quit(0 if failures == 0 else 1)
		return
	if OS.get_cmdline_user_args().has("--crossbow-mesh-prewarm"):
		await check_crossbow_mesh_preparation(lab)
		print("MECHANIC_LAB_CROSSBOW_MESH_PREWARM failures=", failures)
		quit(0 if failures == 0 else 1)
		return
	if OS.get_cmdline_user_args().has("--crowd-projectile-prewarm"):
		await check_shader_slots_during_crowd_spawn(lab)
		print("MECHANIC_LAB_CROWD_PROJECTILE_PREWARM failures=", failures)
		quit(0 if failures == 0 else 1)
		return
	await check_projectile_shader_preparation(lab)
	await ticks(12)
	var menu := lab.get_node("HUD/Weapon") as OptionButton
	var original_air: Dictionary = lab.player.clips.AirAttack
	check(not menu.disabled and menu.item_count == lab.Weapon.size(), "All weapons appear in the live selector")
	if menu.item_count != lab.Weapon.size():
		quit(1)
		return
	check(menu.get_item_text(3) == "The Cross Pollinator", "The Cross Pollinator is named correctly")
	check(menu.get_item_text(4) == "Prime Enchanter's Gauntlets", "Prime Enchanter's Gauntlets are named correctly")
	for i in NEW_WEAPON_NAMES.size():
		check(menu.get_item_text(5 + i) == NEW_WEAPON_NAMES[i] and menu.get_item_icon(5 + i) != null,
			"%s has its own selector entry and MD2 icon" % NEW_WEAPON_NAMES[i])
	var staged: Variant = lab.player.get("_prepared_crossbow_clips")
	var detached: Array = staged.values() if staged is Dictionary else []
	var profile: Dictionary = CrossPollinator.combat_profile(lab._crossbow_mesh_source)
	var action_path: String = profile.additional_clips[0].path
	var prepared_gait_count := detached.size() - (1 if staged is Dictionary and staged.has(action_path) else 0)
	await check_weapon_movement(lab, menu)
	check(prepared_gait_count == 6 and detached.all(func(scene): return not is_instance_valid(scene))
		and lab.player.get("_prepared_crossbow_clips") is Dictionary
		and lab.player.get("_prepared_crossbow_clips").is_empty(),
		"Equipping Crossbow consumes and frees every prepared source scene")
	await check_weapon_idle(lab, menu)
	await check_shovel_run(lab, menu)
	await check_shovel_combo_resume(lab)
	await check_melee_combo_resume(lab)
	await check_basic_gauntlets_run(lab, menu)
	await check_bow_movement(lab, menu)
	await check_crossbow_settle(lab, menu)
	check_crossbow_equip_audio(lab, menu)
	await check_melee_equip_audio(lab, menu)
	var group := lab.get_node("Zombies")
	group.sabre_contact.connect(func(_p, _d, clip, _i, _s, _k): contacts.append(clip))
	lab.get_node("HUD/SpawnZombie").pressed.emit()
	if group.get_child_count() != 1:
		check(false, "Verified zombie loads")
		quit(1)
		return
	var target = group.get_child(0)
	target.set_physics_process(false)
	target.health = 100
	target.position = Vector3(0.0, 0.0, 5.0)
	await check_new_weapons(lab, menu, target)
	contacts.clear()

	equip(menu, 3)
	var ammo := lab.get_node("CombatHUD/CrossbowAmmo") as Label
	var view_button := lab.get_node("CombatHUD/ViewMode") as Button
	view_button.pressed.emit()
	check(not menu.is_visible_in_tree() and ammo.is_visible_in_tree() and ammo.text.contains("25 / 25"),
		"Combat view retains the equipped crossbow's ammo count")
	view_button.pressed.emit()
	var sound := lab.get_node("HUD/CombatAudioToggle") as CheckButton
	sound.button_pressed = true
	var combat_audio = lab.get_node("CombatAudio")
	var fire_samples: Array = combat_audio._groups.get(&"crossbow_fire", [])
	var embedded := lab._crossbow.get_node_or_null("EmbeddedArrows") as MultiMeshInstance3D
	var sparks := lab._crossbow.get_node_or_null("ArrowImpactSparks") as MultiMeshInstance3D
	check(sparks != null, "Polaris loads its two source impact emitters")
	var impacts: Array[int] = []
	var target_burst_sizes: Array[int] = []
	lab._crossbow.bolt_impact.connect(func(_hit: Dictionary, _direction: Vector3, _serial: int) -> void:
		impacts.append(_serial))
	lab._crossbow.target_impact_presented.connect(func(_hit: Dictionary, _direction: Vector3, _serial: int) -> void:
		target_burst_sizes.append(sparks._active_count if sparks != null else 0))
	var muzzle_errors: Array[float] = []
	var visible_at_launch: Array[bool] = []
	lab._crossbow.bolt_launched.connect(func(projectile: Node3D, _charged: bool) -> void:
		visible_at_launch.append(projectile.visible and projectile.layers != 0)
		muzzle_errors.append(projectile.global_position.distance_to(lab._crossbow_mount.to_global(CrossPollinator.MUZZLE))))
	check(fire_samples.size() == 3, "Enabling audio prepares every verified crossbow firing sample")
	check(menu.selected == 3 and ammo.visible and ammo.text.contains("25 / 25"), "Crossbow equips with full ammo")
	attack(true)
	await ticks(2)
	attack(false)
	await ticks(3)
	var flight_samples: Array = combat_audio._groups.get(&"crossbow_flight", [])
	check(flight_samples.size() == 4, "Launching the bolt prepares all verified flight samples")
	var flight_voices: Array = combat_audio._voices.filter(func(voice): return voice.stream in flight_samples)
	var active_bolts: Array = lab._crossbow._bolts
	var bolt := active_bolts[0].node as MeshInstance3D if not active_bolts.is_empty() else null
	check(flight_voices.size() == 1 and bolt != null and
		flight_voices[0].global_position.distance_to(bolt.global_position) < 0.01,
		"One spatial flight voice follows the moving bolt")
	check(bolt != null and bolt.scale.is_equal_approx(Vector3.ONE * 0.7),
		"The displayed arrow uses the scale of the live Polaris mesh")
	check(visible_at_launch == [false] and bolt != null and bolt.visible and bolt.layers != 0,
		"The fired bolt starts hidden until the displayed animation reaches its release pose")
	await ticks(21)
	check(muzzle_errors.size() == 1 and muzzle_errors[0] < 0.0001, "A bolt launches from the fitted muzzle")
	check(not flight_voices.any(func(voice): return voice.playing), "Flight audio stops after the bolt hits")
	check(target.health == 92 and contacts.size() == 1, "A tap shoots one 8-damage bolt at a ranged target")
	check(impacts.size() == 1 and target_burst_sizes.size() == 1 and target_burst_sizes[0] in [8, 9, 10],
		"A living hit spawns a single pair of Polaris spark bursts")
	check(lab._contact_sparks == null or lab._contact_sparks._streaks.visible_instance_count == 0,
		"Polaris does not double up with the generic melee sparks")
	check(embedded != null and embedded.multimesh.visible_instance_count == 0,
		"A living hit does not leave a terrain prop")
	check(combat_audio._groups.get(&"crossbow_hit", []).size() == 3,
		"The first contact prepares all verified crossbow impact samples")
	check(combat_audio._next_choice.get(&"crossbow_hit", 0) == 1, "A living hit plays exactly one arrow impact")
	check(ammo.text.contains("24 / 25"), "One projectile consumes one arrow")
	await ticks(115)
	check(ammo.text.contains("25 / 25"), "Ammo refills")
	# The fixture checks the next surface sample with a free voice. Fixed
	# simulation ticks can finish the reload before Dummy drains shot one.
	combat_audio.reset()

	var barrier := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(4.0, 2.6, 0.15)
	collider.shape = box
	barrier.add_child(collider)
	barrier.position = Vector3(0.0, 1.3, 2.5)
	lab.add_child(barrier)
	await ticks(2)
	attack(true)
	await ticks(2)
	attack(false)
	await ticks(10)
	check(embedded != null and embedded.multimesh.visible_instance_count == 1,
		"A travelling arrow leaves one embedded prop when it hits a wall")
	check(impacts.size() == 2 and sparks != null and sparks.multimesh.visible_instance_count in [8, 9, 10],
		"A wall hit presents the same two source emitters")
	if embedded != null and DisplayServer.get_name() != "headless":
		var first_pose := embedded.multimesh.get_instance_transform(0)
		await ticks(5)
		var second_pose := embedded.multimesh.get_instance_transform(0)
		check(first_pose.basis.get_scale().is_equal_approx(Vector3.ONE * 0.6)
			and absf(first_pose.origin.z - 2.365) < 0.06,
			"The wall prop uses the source mesh scale and impact offset")
		var shaft_pivot := Vector3.RIGHT * CrossPollinator.EMBEDDED_OFFSET / CrossPollinator.EMBEDDED_SCALE
		check(first_pose.basis != second_pose.basis
			and (first_pose * shaft_pivot).is_equal_approx(second_pose * shaft_pivot),
			"The embedded arrow rotates around a fixed contact")
	# Count the one-second prop display from its first visible sample, which
	# may be later than the collision tick when one draw contains many ticks.
	if not lab._crossbow._embedded_arrows.is_empty():
		var age: float = lab._crossbow._embedded_arrows[0].age
		var remaining := CrossPollinator.EMBEDDED_WOBBLE_SECONDS - age
		await ticks(ceili(remaining * Engine.physics_ticks_per_second) + 1)
	check(embedded != null and embedded.multimesh.visible_instance_count == 0,
		"The embedded arrow expires at the end of the short Lab display window")
	check(sparks != null and sparks.multimesh.visible_instance_count == 0,
		"Both impact emitters finish within the source lifetime")
	check(target.health == 92 and contacts.size() == 1, "A wall blocks the bolt from hitting the zombie")
	check(combat_audio._next_choice.get(&"crossbow_hit", 0) == 2, "A wall hit plays the next arrow impact")
	check(combat_audio._next_choice.get(&"crossbow_fire", 0) == 2, "Two shots use two different firing samples")
	barrier.position.z = 0.50
	await ticks(2)
	var firing_choices_at_impact: Array[int] = []
	var firing_choices_at_presentation: Array[int] = []
	var flight_counts_at_impact: Array[int] = []
	var flight_counts_at_presentation: Array[int] = []
	var record_impact := func(_hit: Dictionary, _direction: Vector3, _serial: int) -> void:
		firing_choices_at_impact.append(combat_audio._next_choice.get(&"crossbow_fire", 0))
		flight_counts_at_impact.append(combat_audio._flight_targets.size())
	var record_presentation := func(_hit: Dictionary) -> void:
		firing_choices_at_presentation.append(combat_audio._next_choice.get(&"crossbow_fire", 0))
		flight_counts_at_presentation.append(combat_audio._flight_targets.size())
	lab._crossbow.bolt_impact.connect(record_impact)
	lab._crossbow.impact_presented.connect(record_presentation)
	attack(true)
	await ticks(2)
	attack(false)
	await ticks(36)
	check(target.health == 92 and muzzle_errors.size() == 2 and ammo.text.contains("23 / 25"),
		"A wall inside muzzle reach stops the bolt and still spends the shot")
	check(firing_choices_at_impact == [2] and firing_choices_at_presentation == [0] and flight_counts_at_impact == [0],
		"A muzzle obstruction plays the third firing cue at presentation before impact and starts no flight cue")
	check(embedded != null and embedded.multimesh.visible_instance_count == 1,
		"A muzzle clearance block shows one embedded arrow without a flight cue")
	barrier.position.z = 2.5
	await ticks(2)
	attack(true)
	await ticks(2)
	attack(false)
	await ticks(36)
	check(firing_choices_at_presentation == [0, 1] and flight_counts_at_presentation == [0, 0],
		"A travelling bolt ends its flight cue by the displayed impact")
	lab._crossbow.bolt_impact.disconnect(record_impact)
	lab._crossbow.impact_presented.disconnect(record_presentation)
	sound.button_pressed = false
	barrier.queue_free()
	check(embedded != null and embedded.multimesh.visible_instance_count == 1,
		"A second wall hit leaves a prop for the reset check")
	lab.reset_player()
	check(embedded != null and embedded.multimesh.visible_instance_count == 0,
		"Reset clears an embedded arrow immediately")
	await check_crossbow_collision_radius(lab)
	await check_crossbow_trail(lab)
	await check_crossbow_impact_burst(lab, sparks)
	await check_projectile_birth_frame(lab)
	await check_projectile_surface_bounds(lab)
	if DisplayServer.get_name() != "headless":
		await check_projectile_spark_wall_fragments(lab)
		await check_projectile_sparks_at_adjacent_cover(lab)
	await check_projectile_contact_anchor(lab)
	await check_living_projectile_anchor(lab)
	await check_embedded_surface_batch(lab)
	await check_bow_impact_charge_tint(lab)
	await ticks(12)
	target.position = Vector3(2.5, 0.0, 3.0)
	lab.player._q = true
	attack(true)
	await ticks(2)
	attack(false)
	lab.player._q = false
	await ticks(66)
	check(target.health == 92, "Manual facing does not redirect the bolt to an off-axis zombie")

	lab.reset_player()
	await ticks(12)
	target.position = Vector3(0.0, 0.0, 4.0)
	lab.get_node("HUD/DropMedium").pressed.emit()
	await ticks(5)
	attack(true)
	await ticks(2)
	attack(false)
	await ticks(4)
	check(ammo.text.contains("24 / 25"), "Crossbow can fire during a fall")
	await ticks(90)
	check(target.health == 84, "A bolt fired above the melee height limit can hit a zombie on the ground")

	lab.reset_player()
	await ticks(12)
	attack(true)
	await ticks(3)
	Input.action_press("jump")
	await ticks(10)
	Input.action_release("jump")
	attack(false)
	check(not lab.player.is_on_floor() and lab._crossbow.ammo < 24,
		"Holding fire continues after an accepted jump")

	lab.reset_player()
	await ticks(12)
	target.position = Vector3(12.0, 0.0, 5.0)
	await check_crossbow_empty_magazine(lab)

	equip(menu, 4)
	check(menu.selected == 4 and not ammo.visible, "Gauntlets equip and hide the ranged ammo")
	var punch_hits: Array = combat_audio._groups.get(&"gauntlet_hit", [])
	check(punch_hits.size() == 3 and punch_hits[0] != punch_hits[1] and punch_hits[1] != punch_hits[2],
		"All three distinct MD2 gauntlet hitmarker variants load")
	for i in 3:
		var group_name := StringName("gauntlet_swing_%d" % i)
		var samples: Array = combat_audio._groups.get(group_name, [])
		check(samples.size() == [3, 4, 3][i], "Each gauntlet strike loads its own MD2 sample variants")
		check(combat_audio._next_stream(group_name) != combat_audio._next_stream(group_name),
			"Repeated strikes rotate through different samples")
	check(combat_audio._groups.get(&"gauntlet_jump", []).size() == 3, "The gauntlet dive starts with the source jump variants")
	target.position = Vector3(0.0, 0.0, 1.65)
	target.health = 100
	contacts.clear()
	sound.button_pressed = true
	var hit_choices: Array[int] = []
	var last_hit_choice: int = combat_audio._next_choice.get(&"gauntlet_hit", -1)
	for held in [true, false]:
		attack(held)
		for i in (68 if held else 100):
			await physics_frame
			var choice: int = combat_audio._next_choice.get(&"gauntlet_hit", -1)
			if choice != last_hit_choice:
				hit_choices.append(choice)
				last_hit_choice = choice
	check(contacts.size() >= 3 and contacts.slice(0, 3) == [
		"NativeGauntletAttack1", "NativeGauntletAttack2", "NativeGauntletAttack3",
	], "Held input plays all three gauntlet strikes in order")
	check(target.health <= 65, "Gauntlet combo applies its own 10/11/14 damage")
	check(hit_choices.slice(0, 3) == [1, 2, 0], "Three consecutive punches cycle through the source hit cues")
	var punch_choice_before_slam: int = combat_audio._next_choice.get(&"gauntlet_hit", -1)
	lab.reset_player()
	await ticks(12)
	sound.button_pressed = true
	var mauler_samples: Array = combat_audio._groups.get(&"mauler_dive", [])
	check(mauler_samples.size() == 3, "All three verified MD2 Mauler Dive samples load")
	check(combat_audio._groups.get(&"gauntlet_slam", []).size() == 4, "The four source gauntlet slam samples load")
	lab.get_node("HUD/DropMedium").pressed.emit()
	await ticks(65)
	check(not combat_audio._next_choice.has(&"mauler_dive"), "An ordinary landing does not play Mauler Dive")
	lab.reset_player()
	await ticks(12)
	target.position = Vector3(0.0, 0.0, 1.6)
	target.health = 100
	lab.get_node("HUD/DropMedium").pressed.emit()
	await ticks(5)
	attack(true)
	await ticks(2)
	attack(false)
	check(not combat_audio._next_choice.has(&"mauler_dive"), "Mauler Dive audio waits for contact")
	check(not combat_audio._next_choice.has(&"gauntlet_slam"), "The gauntlet impact cue waits for contact")
	await ticks(95)
	check(target.health < 100 and contacts.has("AirAttack"), "Gauntlets can hit with their jump slam")
	check(combat_audio._next_choice.get(&"mauler_dive", 0) == 1, "The first slam plays one Mauler Dive cue")
	check(combat_audio._next_choice.get(&"gauntlet_slam", 0) == 1 and
		combat_audio._next_choice.get(&"gauntlet_hit", -1) == punch_choice_before_slam,
		"A jump hit uses the slam cue without doubling it with a punch hit")
	check(lab.player.clips.AirAttack.source_name == "Player_Jump_Gauntlet-Attack_Heavy", "The slam uses the source gauntlet pose")
	target.position = Vector3(12.0, 0.0, 0.0)
	lab.get_node("HUD/DropMedium").pressed.emit()
	await ticks(5)
	attack(true)
	await ticks(2)
	attack(false)
	await ticks(95)
	check(combat_audio._next_choice.get(&"mauler_dive", 0) == 2, "A missed slam advances to the next sample")
	check(combat_audio._next_choice.get(&"gauntlet_slam", 0) == 2, "An empty landing still plays the slam impact")
	sound.button_pressed = false
	lab.get_node("HUD/DropMedium").pressed.emit()
	await ticks(5)
	attack(true)
	await ticks(2)
	attack(false)
	await ticks(95)
	check(combat_audio._next_choice.get(&"mauler_dive", 0) == 2, "The combat mute suppresses Mauler Dive")
	check(combat_audio._next_choice.get(&"gauntlet_slam", 0) == 2, "The combat mute suppresses the slam impact")
	equip(menu, 0)
	check(menu.selected == 0 and lab.player.clips.AirAttack == original_air,
		"Switching back restores the original Sabre")
	await check_crossbow_flight_on_switch(lab, menu)
	await check_bow_flight(lab, menu)
	await check_bow_target_tracking(lab, menu, target)
	await check_flying_projectile_cover(lab)
	check_flying_projectile_arena_cover(lab)
	check_presented_projectile_expiry(lab)
	check_live_and_queued_projectile_cover(lab)
	if DisplayServer.get_name() != "headless":
		await check_presented_terrain_impacts(lab, menu)
		await check_presented_flight_trails(lab, menu)
	equip(menu, 10)
	var tool_mount := lab._weapon_mesh as MeshInstance3D
	check(menu.selected == 10 and tool_mount.material_override != null,
		"The teardown fixture has an equipped Axe material")
	lab.tree_exiting.connect(func():
		check(is_instance_valid(tool_mount) and tool_mount.material_override == null,
			"Leaving the Lab detaches the equipped tool material before the mount is freed"))
	lab.queue_free()
	# Let the audio server release stopped voices before a fixed-FPS test exits.
	var audio_end := Time.get_ticks_msec() + 100
	while Time.get_ticks_msec() < audio_end:
		await process_frame
	print("MECHANIC_LAB_REQUESTED_WEAPONS failures=", failures)
	quit(1 if failures else 0)

func check_bow_target_tracking(lab: Node3D, menu: OptionButton, adult: CharacterBody3D) -> void:
	lab.reset_player()
	equip(menu, 6)
	await ticks(12)
	var group := lab.get_node("Zombies")
	var previous_position := adult.global_position
	var previous_health: int = adult.health
	if not group.spawn(lab.player, Basis.IDENTITY, lab.get_node("CombatEffects"), false, true):
		check(false, "Bow tracking fixture spawns a baby zombie")
		return
	var baby: Node3D = group.get_child(group.get_child_count() - 1)
	baby.set_physics_process(false)
	baby.health = 100
	adult.health = 100
	var origin: Vector3 = lab.player.global_position
	adult.global_position = origin + Vector3(-2.0, 0.0, 4.8)
	baby.global_position = origin + Vector3(2.8, 0.0, 8.4)
	await ticks(9)
	attack(true)
	await ticks(16)
	adult.global_position = origin + Vector3(-2.9, 0.0, 6.2)
	baby.global_position = origin + Vector3(1.7, 0.0, 3.3)
	await ticks(30)
	var current_target: Vector3 = (adult.global_position - origin).normalized()
	check(lab.player.visual.global_basis.z.dot(current_target) >= 0.995,
		"Bow follows the initial moving target while a second eligible zombie moves closer")
	attack(false)
	await ticks(32)
	check(adult.health == 46 and baby.health == 100, "Releasing a charged shot hits the tracked zombie")
	await ticks(15)
	await tap_attack()
	await ticks(20)
	check(adult.health == 46 and baby.health == 82, "The next Bow draw can select the closer zombie")
	baby.free()
	adult.global_position = previous_position
	adult.health = previous_health
	lab.reset_player()
	equip(menu, 0)

func check_flying_projectile_cover(lab: Node3D) -> void:
	var wall := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.012, 2.2, 1.4)
	collision.shape = box
	wall.add_child(collision)
	var face := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = box.size
	face.mesh = mesh
	wall.add_child(face)
	lab.add_child(wall)
	var origin := Vector3(15.0, 1.1, 5.0)
	var step := 1.0 / Engine.physics_ticks_per_second
	for weapon in [lab._crossbow, lab._bow]:
		weapon.reset()
		var bow: bool = weapon == lab._bow
		var speed: float = 90.0 if bow else CrossPollinator.BOLT_SPEED
		var hit_point := origin + Vector3.RIGHT * (speed * step * 3.0 + 0.15)
		wall.position = hit_point + Vector3.RIGHT * box.size.x * 0.5
		await ticks(2)
		if bow:
			weapon.fire_arrow(origin, Vector3.RIGHT, 808, origin, true)
		else:
			weapon.fire(origin, Vector3.RIGHT, 807, origin)
		await ticks(3)
		check(weapon._bolts.size() == 1 and weapon._embedded_arrows.is_empty(),
			"A projectile close enough for nose clipping is still in flight")
		if weapon._bolts.size() != 1:
			continue
		var bolt: MeshInstance3D = weapon._bolts[0].node
		var plane: Variant = bolt.get_instance_shader_parameter(&"flight_receiver_plane")
		check(bolt.material_override != null and plane is Vector4
			and Vector3(plane.x, plane.y, plane.z).is_equal_approx(Vector3.LEFT)
			and absf(plane.w + hit_point.x) < 0.005,
			"The flying nose is clipped on the same terrain face the bolt approaches")
		if DisplayServer.get_name() != "headless":
			paused = true
			var camera: Camera3D = lab.camera
			var original_pose := camera.global_transform
			var original_size := camera.size
			camera.size = 1.15
			camera.global_position = hit_point + Vector3(1.35, 0.90, 2.50)
			camera.look_at(hit_point)
			var tip := bolt.to_global(Vector3.RIGHT * bolt.mesh.get_aabb().end.x)
			var screen_tip := Vector2i(camera.unproject_position(tip))
			var area := Rect2i(screen_tip - Vector2i(16, 16), Vector2i(32, 32))
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var clipped := root.get_texture().get_image().get_region(area).get_data()
			bolt.hide()
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var hidden := root.get_texture().get_image().get_region(area).get_data()
			check(clipped == hidden, "No piece of the arrow tip is visible through the back of the wall")
			bolt.show()
			camera.global_transform = original_pose
			camera.size = original_size
			paused = false
		await ticks(2)
		check(weapon._bolts.is_empty() and weapon._embedded_arrows.size() == 1,
			"The next physics step still makes one real terrain impact")
		weapon.reset()
	wall.free()

func check_flying_projectile_arena_cover(lab: Node3D) -> void:
	lab.reset_player()
	var arena := lab.get_node("HUD/ArenaLayout") as OptionButton
	arena.item_selected.emit(0)
	for weapon: CrossPollinator in [lab._crossbow, lab._bow]:
		var origin := Vector3(2.0, 1.1, -4.5 + weapon._flight_nose_reach * 0.5)
		var release: float = lab.player.render_presenter.display_clock + lab.get_physics_process_delta_time()
		var fired: bool = weapon.fire_arrow(origin, Vector3.FORWARD, 809, origin, true, release) if weapon == lab._bow \
			else weapon.fire(origin, Vector3.FORWARD, 809, origin, release)
		check(fired and weapon._bolts.size() == 1, "The arena test starts with a flying %s shot" % weapon.name)
		if not fired or weapon._bolts.size() != 1:
			continue
		var bolt: MeshInstance3D = weapon._bolts[0].node
		check(bolt.material_override == null, "%s has a complete nose in the open arena" % weapon.name)
		arena.item_selected.emit(1)
		var plane: Variant = bolt.get_instance_shader_parameter(&"flight_receiver_plane")
		check(bolt.material_override == weapon._flight_cover_material and plane is Vector4
			and Vector3(plane.x, plane.y, plane.z).is_equal_approx(Vector3.BACK)
			and absf(plane.w + 4.5) < 0.005,
			"%s masks the nose immediately when a wall is added during flight" % weapon.name)
		check(bolt.layers == 0, "Adding cover does not reveal the projectile before its release pose")
		weapon.present_projectiles(release)
		check(bolt.layers == 1, "The masked projectile still appears at its original release pose")
		# Seed the already-clipped state independently of the preceding assertion.
		weapon._clip_flying_nose(bolt, Vector3.FORWARD, lab.get_world_3d().direct_space_state)
		check(bolt.material_override != null, "%s is clipped before the removal check" % weapon.name)
		arena.item_selected.emit(0)
		check(bolt.material_override == null, "%s restores the nose immediately when the wall is removed" % weapon.name)
		check(weapon._bolts.size() == 1 and weapon._pending_impacts.is_empty()
			and weapon._embedded_arrows.is_empty() and bolt.global_position == origin,
			"Changing cover keeps the same flying projectile without generating an impact")
		weapon.reset()


func check_crossbow_impact_burst(lab: Node3D, sparks: MultiMeshInstance3D) -> void:
	if sparks == null:
		return
	var crossbow = lab._crossbow
	var wall := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(8.0, 2.0, 0.1)
	collider.shape = box
	wall.add_child(collider)
	lab.add_child(wall)
	wall.position = Vector3(18.0, 1.25, 3.0)
	await ticks(2)
	for index in 25:
		var origin := Vector3(15.0 + index * 0.25, 1.25, 0.0)
		crossbow.fire(origin, Vector3.BACK, -300 - index, origin)
	var elapsed := 0.0
	var delta := 1.0 / Engine.physics_ticks_per_second
	for i in 8:
		await physics_frame
		elapsed += delta
		if crossbow._bolts.is_empty():
			break
	check(crossbow._bolts.is_empty() and sparks.multimesh.visible_instance_count in range(200, 251),
		"One batch can draw both emitters for all 25 simultaneous arrow impacts")
	check(crossbow._embedded.visible_instance_count == crossbow.EMBEDDED_CAPACITY,
		"The first frame after mass impact draws all 24 retained wall props")
	var contact_distance := wall.position.z - box.size.z * 0.5 - CrossPollinator.BOLT_RADIUS
	var expected_age := elapsed - contact_distance / CrossPollinator.BOLT_SPEED
	var particles: Array = sparks._particles.filter(func(spark): return spark.age < spark.lifetime)
	check(not particles.is_empty() and expected_age > 0.0 and expected_age < delta * 0.5
		and particles.all(func(spark): return absf(spark.age - expected_age) < 0.0003)
		and crossbow._trails.size() == 25
		and crossbow._trails.all(func(trail): return trail.stopped and absf(trail.tail_age - expected_age) < 0.0003),
		"A late wall collision gives Polaris sparks and trails the same partial tick")
	if not particles.is_empty():
		var spark = particles[0]
		var before_age: float = spark.age
		var next_velocity: Vector3 = (spark.velocity + spark.acceleration * delta) / (1.0 + spark.drag * delta)
		var next_point: Vector3 = spark.point + next_velocity * delta
		for i in 8:
			await physics_frame
			if spark.age > before_age:
				break
		check(is_equal_approx(spark.age - before_age, delta) and spark.point.is_equal_approx(next_point),
			"Existing Polaris sparks use a full source integration step after their first render")
		print("MECHANIC_LAB_POLARIS_WALL_AGE expected=", expected_age, " actual=", before_age)
	crossbow.reset()
	check(sparks.multimesh.visible_instance_count == 0,
		"Reset clears the whole batch immediately")
	crossbow.fire(Vector3(18.0, 1.25, 3.4), Vector3.BACK, -399, Vector3(18.0, 1.25, 2.6))
	await ticks(1)
	var muzzle_particles: Array = sparks._particles.filter(func(spark): return spark.age < spark.lifetime)
	check(crossbow._bolts.is_empty() and not muzzle_particles.is_empty()
		and muzzle_particles.all(func(spark): return is_zero_approx(spark.age)),
		"An obstructed muzzle presents a new spark burst at birth age")
	crossbow.reset()
	var impact_rows := lab.get_node("HUD/ImpactFxPanel/Rows")
	var quality := impact_rows.get_node("ContactSparkQuality") as OptionButton
	var opacity := impact_rows.get_node("Opacity/Slider") as HSlider
	var duration := impact_rows.get_node("Duration/Slider") as HSlider
	for budget_id in [1, 2]:
		# IDs are the saved preset values, independent of menu order.
		var item := quality.get_item_index(budget_id)
		check(item >= 0, "Projectile impacts offer source budget %d" % budget_id)
		if item < 0:
			continue
		crossbow.reset()
		quality.select(item)
		quality.item_selected.emit(item)
		opacity.value = 0.0
		duration.value = 200.0
		for index in 25:
			var origin := Vector3(15.0 + index * 0.25, 1.25, 0.0)
			crossbow.fire(origin, Vector3.BACK, -500 - index, origin)
		for i in 8:
			await physics_frame
			if crossbow._bolts.is_empty():
				break
		var remaining: Array = sparks._particles.filter(func(spark): return spark.age < spark.lifetime)
		var forward_count := remaining.filter(func(spark): return spark.drag == 9.0).size()
		var sphere_count := remaining.size() - forward_count
		var minimum := 50 if budget_id == 1 else 75
		check(forward_count > minimum and forward_count < minimum + 25
			and sphere_count > minimum and sphere_count < minimum + 25,
			"Each emitter varies its 25 counts within the source-scaled range")
		check(sparks.multimesh.visible_instance_count == remaining.size() and not sparks.visible,
			"Zero opacity hides all retained sparks without changing the budget")
		check(remaining.all(func(spark): return absf(spark.age - expected_age * 0.5) < 0.0003),
			"Double duration scales even the first partial step of an impact")
		print("PROJECTILE_SPARK_BUDGET id=", budget_id, " forward=", forward_count, " sphere=", sphere_count)
	opacity.value = 100.0
	check(sparks.visible and lab._bow.impact_sparks.visible
		and is_equal_approx(lab._bow.impact_sparks.spawn_count_scale, 0.8)
		and lab._bow.impact_sparks.duration_scale == 2.0,
		"Revealing sparks immediately updates the flying weapon batches together")
	duration.value = 100.0
	quality.select(0)
	quality.item_selected.emit(0)
	crossbow.reset()
	wall.queue_free()

func check_bow_ready_cover(lab: Node3D, cue: MeshInstance3D) -> void:
	var muzzle := cue.global_position
	var actor_position: Vector3 = lab.player.global_position
	var reach := muzzle - actor_position
	reach.y = 0.0
	var toward_muzzle := reach.normalized()
	var wall := StaticBody3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.0, 2.0, 0.08)
	var collision := CollisionShape3D.new()
	collision.shape = box
	wall.add_child(collision)
	wall.transform = Transform3D(Basis.looking_at(toward_muzzle, Vector3.UP, true), muzzle - toward_muzzle * 0.16)
	lab.add_child(wall)
	await ticks(8)
	check(not cue.visible, "The held Bow cue disappears when the muzzle reaches through a wall")
	wall.position += toward_muzzle * 0.24
	await ticks(8)
	check(cue.visible, "The held Bow cue returns with the muzzle in front of the wall")
	var material := cue.mesh.surface_get_material(0) as ShaderMaterial
	check(material.get_shader_parameter(&"cover_count") == 1
		and material.get_shader_parameter(&"cover_cylinder_mask") in [null, 0],
		"The exposed glint still clips its billboard against the nearby wall")
	var post := CylinderShape3D.new()
	post.radius = 0.04
	post.height = 2.0
	collision.shape = post
	await ticks(8)
	check(cue.visible and material.get_shader_parameter(&"cover_count") == 1
		and material.get_shader_parameter(&"cover_cylinder_mask") == 1,
		"The exposed glint switches to cylindrical cover when the cover shape changes")
	wall.position += toward_muzzle * 0.32
	await ticks(8)
	check(cue.visible and material.get_shader_parameter(&"cover_count") == 0
		and material.get_shader_parameter(&"cover_cylinder_mask") == 0,
		"The held glint clears its cover data when the wall leaves its footprint")
	wall.queue_free()


func check_bow_wall_impact_frame(lab: Node3D, bow: Node3D) -> void:
	var wall := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.0, 2.0, 0.1)
	collision.shape = box
	wall.add_child(collision)
	wall.position = Vector3(18.0, 1.25, 3.0)
	lab.add_child(wall)
	await ticks(2)
	var hits: Array[Dictionary] = []
	var record := func(hit: Dictionary, _direction: Vector3, _serial: int, _strike: Dictionary):
		hits.append(hit)
	bow.arrow_impact.connect(record)
	var origin := Vector3(18.0, 1.25, 0.0)
	var fired: bool = bow.fire_arrow(origin, Vector3.BACK, -400, origin, true)
	var elapsed := 0.0
	var delta := 1.0 / Engine.physics_ticks_per_second
	for i in 10:
		await physics_frame
		elapsed += delta
		if not hits.is_empty():
			break
	check(fired and hits.size() == 1 and hits[0].collider == wall, "A charged Bow arrow hits the wall once")
	var props_on_contact: int = bow._embedded.visible_instance_count
	check(props_on_contact == 1 and bow._embedded_arrows.size() == 1
		and is_zero_approx(bow._embedded_arrows[0].age),
		"The Bow wall prop appears on impact at the start of its wobble")
	check_arrow_ribbon_sections(bow, 1, "charged Bow at a close wall", true)
	var contact_distance := wall.position.z - box.size.z * 0.5 - CrossPollinator.BOLT_RADIUS
	var expected_age := elapsed - contact_distance / 90.0
	if bow.impact_sparks != null:
		var particles: Array = bow.impact_sparks._particles.filter(func(spark): return spark.age < spark.lifetime)
		check(not particles.is_empty() and expected_age > 0.0 and expected_age < delta * 0.5
			and particles.all(func(spark): return absf(spark.age - expected_age) < 0.0003),
			"A charged Bow wall collision uses its own collision time for the sparks")
		if not particles.is_empty():
			print("MECHANIC_LAB_BOW_WALL_AGE expected=", expected_age, " actual=", particles[0].age)
	for i in 8:
		await physics_frame
		if not bow._embedded_arrows.is_empty() and bow._embedded_arrows[0].age > 0.0:
			break
	if not bow._embedded_arrows.is_empty():
		check(is_equal_approx(bow._embedded_arrows[0].age, delta),
			"The Bow wall prop advances by one physics step after its first render")
	print("MECHANIC_LAB_BOW_WALL_CONTACT hits=", hits.size(), " props_on_contact=", props_on_contact)
	bow.arrow_impact.disconnect(record)
	bow.reset()
	wall.queue_free()


func check_projectile_surface_bounds(lab: Node3D) -> void:
	var wall := StaticBody3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(3.0, 3.0, 0.14)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	wall.add_child(collider)
	wall.position = Vector3(16.0, 1.5, 3.0)
	wall.rotation.y = deg_to_rad(24.0)
	lab.add_child(wall)
	var arena := lab.get_node("Ground") as StaticBody3D
	await ticks(2)
	for weapon: Node3D in [lab._crossbow, lab._bow]:
		if weapon.impact_sparks == null:
			check(false, "The surface bounds fixture has the verified projectile emitters")
			continue
		for surface_slot: int in [-1, 0, 1, 2]:
			var on_wall := surface_slot == -1
			if not on_wall:
				lab._select_floor_surface(surface_slot)
			weapon.reset()
			var hits: Array[Dictionary] = []
			weapon.bolt_impact.connect(func(hit: Dictionary, _direction: Vector3, _serial: int):
				hits.append(hit), CONNECT_ONE_SHOT)
			var origin := Vector3(16.0, 1.25, 0.0) if on_wall else Vector3(20.0, 1.7, 0.0)
			var direction := Vector3.BACK if on_wall else Vector3(0.45, -0.7, 0.4).normalized()
			if weapon == lab._crossbow:
				weapon.fire(origin, direction, 1970, origin)
			else:
				weapon.fire_arrow(origin, direction, 1971, origin, true)
			var minimum := INF
			var appeared := false
			for i in 40:
				await physics_frame
				if hits.is_empty():
					continue
				var hit := hits[0]
				for spark in weapon.impact_sparks._particles:
					if spark.age >= spark.lifetime:
						continue
					appeared = true
					var signed_distance: float = (spark.point - hit.position).dot(hit.normal)
					minimum = minf(minimum, signed_distance)
			check(hits.size() == 1 and hits[0].collider == (wall if on_wall else arena) and appeared,
				"The projectile fixture records one solid contact and visible sparks")
			check(minimum >= -0.0001, "All projectile sparks stay outside the impact plane")
			print("PROJECTILE_SURFACE_BOUNDS bow=", weapon == lab._bow, " surface=", surface_slot, " minimum=", minimum)
		weapon.reset()
	lab._select_floor_surface(0)
	wall.queue_free()


func add_spark_fixture_wall(lab: Node3D, position: Vector3, size: Vector3) -> StaticBody3D:
	var wall := StaticBody3D.new()
	var box := BoxShape3D.new()
	box.size = size
	var collider := CollisionShape3D.new()
	collider.shape = box
	wall.add_child(collider)
	var mesh := BoxMesh.new()
	mesh.size = size
	var face := MeshInstance3D.new()
	face.mesh = mesh
	wall.add_child(face)
	lab.add_child(wall)
	wall.global_position = position
	return wall

func check_projectile_spark_wall_fragments(lab: Node3D) -> void:
	var camera: Camera3D = lab.camera
	var saved_transform := camera.global_transform
	var saved_size := camera.size
	var processing := lab.is_processing()
	lab.set_process(false)
	# Keep the receiver thin while covering the whole burst from the oblique
	# camera. Shot-side sparks can legitimately be visible around a short wall.
	var size := Vector3(8.0, 2.8, 0.006)
	var wall := add_spark_fixture_wall(lab, Vector3(20.0, 1.4, 2.5), size)
	var target := Vector3(20.0, 1.3, 2.5)
	camera.size = 1.95
	camera.global_position = target + Vector3(1.7, 0.35, 0.8)
	camera.look_at(target)
	await ticks(2)
	for weapon: Node3D in [lab._crossbow, lab._bow]:
		weapon.reset()
		var sparks: MultiMeshInstance3D = weapon.impact_sparks
		var saved_seed: int = sparks._random.seed
		var saved_state: int = sparks._random.state
		sparks._random.seed = 84713
		var hits: Array[Dictionary] = []
		var record := func(hit: Dictionary, _direction: Vector3, _serial: int):
			hits.append(hit)
		weapon.bolt_impact.connect(record)
		var origin := Vector3(20.0, 1.3, 1.7)
		if weapon == lab._crossbow:
			weapon.fire(origin, Vector3.BACK, 1974, origin)
		else:
			weapon.fire_arrow(origin, Vector3.BACK, 1974, origin, true)
		var crossing := false
		for i in 35:
			await RenderingServer.frame_post_draw
			if hits.size() != 1:
				continue
			var point: Vector3 = hits[0].position
			var normal: Vector3 = hits[0].normal
			for index in sparks.multimesh.visible_instance_count:
				var quad := sparks.global_transform * sparks.multimesh.get_instance_transform(index)
				var extent := (absf(quad.basis.x.dot(normal)) + absf(quad.basis.y.dot(normal))) * 0.5
				var clearance := (quad.origin - point).dot(normal)
				crossing = crossing or (clearance > 0.0 and clearance - extent < -size.z)
			if crossing:
				break
		check(crossing and hits[0].collider == wall, "A projectile quad crosses the thin wall before fragment clipping")
		if crossing:
			paused = true
			var far := await read_spark_fixture_pixels()
			sparks.hide()
			check((await read_spark_fixture_pixels()) == far,
				"The receiver covers every spark pixel from the far side for %s" % weapon.name)
			wall.hide()
			var unobstructed := await read_spark_fixture_pixels()
			sparks.show()
			check((await read_spark_fixture_pixels()) != unobstructed,
				"The frozen %s burst draws when the receiver mesh is hidden" % weapon.name)
			wall.show()
			paused = false
		weapon.bolt_impact.disconnect(record)
		weapon.reset()
		sparks._random.seed = saved_seed
		sparks._random.state = saved_state
	wall.free()
	camera.global_transform = saved_transform
	camera.size = saved_size
	lab.set_process(processing)

func check_projectile_sparks_at_adjacent_cover(lab: Node3D) -> void:
	var camera: Camera3D = lab.camera
	var saved_transform := camera.global_transform
	var saved_size := camera.size
	var processing := lab.is_processing()
	lab.set_process(false)
	var cover_position := Vector3(20.46, 1.4, 2.65)
	var cover := add_spark_fixture_wall(lab, cover_position, Vector3(0.008, 2.8, 4.2))
	var group = lab.get_node("Zombies")
	for weapon: Node3D in [lab._crossbow, lab._bow]:
		weapon.reset()
		var receiver: Node3D
		if weapon == lab._bow:
			var count: int = group.get_child_count()
			if not group.spawn(lab.player, Basis.IDENTITY, lab.get_node("CombatEffects"), false, false):
				check(false, "The adjacent-cover fixture spawns the Bow target")
				break
			receiver = group.get_child(count)
			receiver.set_physics_process(false)
			receiver.global_position = Vector3(20.0, 0.0, 3.0)
			receiver.health = 100
		else:
			receiver = add_spark_fixture_wall(lab, Vector3(20.0, 1.4, 3.05), Vector3(4.0, 2.8, 0.10))
		var sparks: MultiMeshInstance3D = weapon.impact_sparks
		var saved_seed: int = sparks._random.seed
		var saved_state: int = sparks._random.state
		sparks._random.seed = 73240
		var hits: Array[Dictionary] = []
		var record := func(hit: Dictionary, _direction: Vector3, _serial: int): hits.append(hit)
		weapon.bolt_impact.connect(record)
		var focus := Vector3(20.42, 1.35, 2.7)
		camera.size = 2.4
		camera.global_position = focus + Vector3(3.0, 0.2, -0.30)
		camera.look_at(focus)
		await ticks(3)
		var origin := Vector3(20.0, 1.2, 1.70)
		if weapon == lab._bow:
			weapon.fire_arrow(origin, Vector3.BACK, 9101, origin, true)
		else:
			weapon.fire(origin, Vector3.BACK, 9101, origin)
		var crossing := false
		for frame in 40:
			await RenderingServer.frame_post_draw
			for index in sparks.multimesh.visible_instance_count:
				var quad := sparks.global_transform * sparks.multimesh.get_instance_transform(index)
				var extent := (absf(quad.basis.x.x) + absf(quad.basis.y.x)) * 0.5
				crossing = crossing or quad.origin.x + extent > cover_position.x + 0.004
			if crossing:
				break
		check(crossing and hits.size() == 1 and hits[0].collider == receiver,
			"%s hits its receiver and emits quads that can reach the adjacent wall" % weapon.name)
		if crossing:
			paused = true
			var far := await read_spark_fixture_pixels()
			sparks.hide()
			check((await read_spark_fixture_pixels()) == far, "Adjacent cover hides the far-side %s spark pixels" % weapon.name)
			camera.global_position = focus + Vector3(-3.0, 0.55, -0.80)
			camera.look_at(focus)
			sparks.show()
			sparks.advance(0.0)
			var near := await read_spark_fixture_pixels()
			sparks.hide()
			check((await read_spark_fixture_pixels()) != near, "The %s hit still shows sparks on the shot side" % weapon.name)
			sparks.show()
			paused = false
		weapon.bolt_impact.disconnect(record)
		weapon.reset()
		sparks._random.seed = saved_seed
		sparks._random.state = saved_state
		receiver.free()
	cover.free()
	camera.global_transform = saved_transform
	camera.size = saved_size
	lab.set_process(processing)

func read_spark_fixture_pixels() -> PackedByteArray:
	for frame in 4:
		await RenderingServer.frame_post_draw
	return root.get_texture().get_image().get_data()


func check_projectile_contact_anchor(lab: Node3D) -> void:
	var wall := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(10.0, 3.0, 0.18)
	collider.shape = box
	wall.add_child(collider)
	wall.position = Vector3(19.0, 1.5, 3.3)
	lab.add_child(wall)
	await ticks(2)
	for weapon: Node3D in [lab._crossbow, lab._bow]:
		for onto_floor: bool in [false, true]:
			weapon.reset()
			var hits: Array[Dictionary] = []
			weapon.bolt_impact.connect(func(hit: Dictionary, _direction: Vector3, _serial: int):
				hits.append(hit), CONNECT_ONE_SHOT)
			var origin := Vector3(16.0, 1.22, 2.74)
			var direction := Vector3(0.94, -0.03, 0.10).normalized()
			var expected: StaticBody3D = wall
			if onto_floor:
				origin = Vector3(27.0, 0.7, 0.0)
				direction = Vector3(0.86, -0.24, 0.4).normalized()
				expected = lab.get_node("Ground") as StaticBody3D
			if weapon == lab._crossbow:
				weapon.fire(origin, direction, 1973, origin)
			else:
				weapon.fire_arrow(origin, direction, 1974, origin, true)
			for i in 60:
				await physics_frame
				if not hits.is_empty():
					break
			check(hits.size() == 1 and hits[0].collider == expected,
				"The glancing fixture resolves a real terrain hit")
			var trail := weapon.get_node("ArrowTrail") as MeshInstance3D
			if hits.is_empty() or trail.mesh.get_surface_count() == 0:
				check(false, "The glancing hit has a stopped ribbon at contact")
				continue
			var hit: Dictionary = hits[0]
			var vertices: PackedVector3Array = trail.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			var ribbon_head := trail.to_global((vertices[0] + vertices[1]) * 0.5)
			var head_gap: float = ribbon_head.distance_to(hit.position)
			check(head_gap < 0.005, "The ribbon reaches the actual off-axis contact")
			var minimum_distance := INF
			for vertex in vertices:
				minimum_distance = minf(minimum_distance, (trail.to_global(vertex) - Vector3(hit.position)).dot(hit.normal))
			check(minimum_distance >= -0.0001, "A terrain impact keeps the ribbon on the near side")
			check(weapon._embedded_arrows.size() == 1, "One projectile prop is retained at the contact")
			if weapon._embedded_arrows.is_empty():
				continue
			var pose: Transform3D = weapon._embedded_arrows[0].pose
			var storage_gap: float = weapon.to_global(pose.origin).distance_to(hit.position)
			check(storage_gap < 0.0001, "The stored pivot is the swept terrain contact")
			print("PROJECTILE_ANCHOR bow=", weapon == lab._bow, " floor=", onto_floor,
				" head_gap=", head_gap, " pivot_gap=", storage_gap, " minimum=", minimum_distance)
			if DisplayServer.get_name() != "headless":
				var turning := false
				var worst_gap := 0.0
				var minimum_entry := INF
				var first: Transform3D = weapon._embedded.get_instance_transform(0)
				for i in 24:
					var visible_pose: Transform3D = weapon._embedded.get_instance_transform(0)
					var pivot: Vector3 = visible_pose * (Vector3.RIGHT * weapon.EMBEDDED_OFFSET / weapon.EMBEDDED_SCALE)
					worst_gap = maxf(worst_gap, weapon.to_global(pivot).distance_to(hit.position))
					minimum_entry = minf(minimum_entry, -visible_pose.basis.x.normalized().dot(hit.normal))
					turning = turning or not visible_pose.basis.is_equal_approx(first.basis)
					await physics_frame
				check(turning and worst_gap < 0.0001 and minimum_entry >= -0.0001,
					"The prop wobbles without its pivot sliding or the shaft turning into the terrain")
				print("PROJECTILE_PROP_PIVOT worst_gap=", worst_gap, " minimum_entry=", minimum_entry)
		weapon.reset()
	wall.free()

func check_living_projectile_anchor(lab: Node3D) -> void:
	var group = lab.get_node("Zombies")
	for weapon: Node3D in [lab._crossbow, lab._bow]:
		weapon.reset()
		var baby: bool = weapon == lab._bow
		var count: int = group.get_child_count()
		if not group.spawn(lab.player, Basis.IDENTITY, lab.get_node("CombatEffects"), false, baby):
			check(false, "The glancing projectile fixture spawns its target")
			continue
		var target = group.get_child(count)
		target.set_physics_process(false)
		target.global_position = Vector3(18.0, 0.0, 3.6)
		target.health = 100
		target.max_health = 100
		await ticks(2)
		var capsule: Vector2 = target.contact_capsule_dimensions()
		var centre: Vector3 = target.combat_center()
		var origin := centre + Vector3(capsule.x + 0.05, 0.0, -3.0)
		var sparks = weapon.impact_sparks
		sparks._random.seed = 84713
		var hits: Array[Dictionary] = []
		var record := func(hit: Dictionary, _direction: Vector3, _serial: int): hits.append(hit)
		weapon.bolt_impact.connect(record)
		if baby:
			weapon.fire_arrow(origin, Vector3.BACK, 1977, origin, true)
		else:
			weapon.fire(origin, Vector3.BACK, 1976, origin)
		for i in 22:
			await physics_frame
			if not hits.is_empty():
				break
		weapon.bolt_impact.disconnect(record)
		var trail := weapon.get_node("ArrowTrail") as MeshInstance3D
		check(hits.size() == 1 and hits[0].collider == target and trail.mesh.get_surface_count() == 1,
			"A real glancing hit has one detached ribbon on its living target (baby: %s)" % baby)
		if hits.size() == 1 and trail.mesh.get_surface_count() == 1:
			var points: PackedVector3Array = trail.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			var head := trail.to_global((points[0] + points[1]) * 0.5)
			var gap := head.distance_to(hits[0].position)
			var expected_health := 46 if baby else 92
			check(gap < 0.005, "The ribbon reaches the living impact and its sparks (baby: %s)" % baby)
			check(target.health == expected_health and weapon._embedded_arrows.is_empty(),
				"The living impact keeps damage and leaves no terrain prop")
			print("PROJECTILE_LIVING_ANCHOR baby=", baby, " gap_m=", gap, " health=", target.health)
			var span := Vector3.UP * capsule.y
			var minimum_gap := INF
			var scatter_count := 0
			for spark in sparks._particles:
				if spark.age >= spark.lifetime or spark.drag != 4.0:
					continue
				var nearest := Geometry3D.get_closest_point_to_segment(spark.point, centre - span, centre + span)
				minimum_gap = minf(minimum_gap, spark.point.distance_to(nearest) - capsule.x)
				scatter_count += 1
			check(scatter_count >= 4 and minimum_gap >= -0.0005,
				"Projectile scatter starts outside the struck capsule (baby: %s)" % baby)
			print("PROJECTILE_LIVING_SCATTER baby=", baby, " count=", scatter_count, " gap_m=", minimum_gap)
		weapon.reset()
		target.free()


func check_embedded_surface_batch(lab: Node3D) -> void:
	for projectile: Node3D in [lab._crossbow, lab._bow]:
		var wall := add_spark_fixture_wall(lab, Vector3(18.0, 1.5, 2.5), Vector3(2.0, 2.0, 0.04))
		await ticks(2)
		projectile.reset()
		var normals: Array[Vector3] = []
		var on_impact := func(hit: Dictionary, _direction: Vector3, _serial: int):
			normals.append(hit.normal)
		projectile.bolt_impact.connect(on_impact)
		for shot: Array in [[Vector3(18.0, 1.4, 0.25), Vector3.BACK], [Vector3(25.0, 1.3, 0.0), Vector3.DOWN]]:
			if projectile == lab._crossbow:
				projectile.fire(shot[0], shot[1], 1982, shot[0])
			else:
				projectile.fire_arrow(shot[0], shot[1], 1983, shot[0], true)
		for i in 35:
			await physics_frame
			if normals.size() == 2:
				break
		var renderer := projectile.get_node("EmbeddedArrows") as MultiMeshInstance3D
		var batch := renderer.multimesh
		check(normals.size() == 2 and normals.any(func(n): return n.dot(Vector3.UP) > 0.99)
			and normals.any(func(n): return n.dot(Vector3.FORWARD) > 0.99)
			and batch.visible_instance_count == 2 and batch.use_custom_data and renderer.material_override is ShaderMaterial,
			"One embedded batch retains independently masked wall and floor props")
		if normals.size() == 2 and batch.use_custom_data and DisplayServer.get_name() != "headless":
			for i in normals.size():
				var clipping := batch.get_instance_custom_data(i)
				var normal := Vector3(clipping.r, clipping.g, clipping.b)
				check(normal.is_equal_approx(normals[i]), "Each embedded instance carries its own actual contact normal")
		projectile.bolt_impact.disconnect(on_impact)
		wall.free()
		await ticks(2)
		check(batch.visible_instance_count == 1 and projectile._embedded_arrows.size() == 1,
			"Removing the wall retires its arrows from the shared batch")
		if projectile._embedded_arrows.size() == 1:
			check(Vector3(projectile._embedded_arrows[0].surface_normal).is_equal_approx(Vector3.UP),
				"The arrow embedded in the floor survives removal of the wall")
		projectile.reset()

func check_bow_impact_charge_tint(lab: Node3D) -> void:
	var bow = lab._bow
	var sparks = bow.impact_sparks
	if sparks == null:
		check(false, "The charge tint fixture has its impact emitters")
		return
	var wall := StaticBody3D.new()
	wall.position = Vector3(17.0, 1.5, 3.0)
	var box := BoxShape3D.new()
	box.size = Vector3(7.0, 3.0, 0.14)
	var collider := CollisionShape3D.new()
	collider.shape = box
	wall.add_child(collider)
	lab.add_child(wall)
	await ticks(2)
	for obstructed in [false, true]:
		bow.reset()
		var contact_serials: Array[int] = []
		var record := func(hit: Dictionary, _direction: Vector3, serial: int):
			if hit.collider == wall:
				contact_serials.append(serial)
		bow.bolt_impact.connect(record)
		for charged in [false, true]:
			var origin := Vector3(18.5, 1.15, -0.32) if charged else Vector3(15.5, 1.15, 1.25)
			var clearance := origin
			if obstructed:
				clearance.z = 2.0
				origin.z = 3.3
			check(bow.fire_arrow(origin, Vector3.BACK, 2000 + int(charged), clearance, charged),
				"The mixed impact fixture accepts both shots")
		for i in 10:
			await physics_frame
			if contact_serials.size() == 2 and sparks.multimesh.visible_instance_count > 0:
				break
		var core_counts := [0, 0]
		var sphere_count := 0
		var colors_match := true
		for spark in sparks._particles:
			if spark.age >= spark.lifetime:
				continue
			var colors: PackedFloat32Array = spark.colors
			if spark.drag == 9.0:
				var charged: bool = spark.point.x > 17.0
				core_counts[int(charged)] += 1
				colors_match = colors_match and ((colors[2] > colors[0]) if charged else (colors[0] > colors[2]))
				colors_match = colors_match and colors[128] > colors[130] and colors[3] == 1.0
			else:
				sphere_count += 1
				colors_match = colors_match and colors[0] > colors[2]
		check(2000 in contact_serials and 2001 in contact_serials and core_counts.min() >= 4 and sphere_count >= 8,
			"The normal and charged impact retain both emitters in the same pool")
		check(colors_match, "Only the charged forward sparks begin blue, including an obstructed muzzle")
		print("BOW_IMPACT_CHARGE obstructed=", obstructed, " forward=", core_counts, " scatter=", sphere_count)
		bow.bolt_impact.disconnect(record)
	bow.reset()
	wall.queue_free()

func check_projectile_birth_frame(lab: Node3D) -> void:
	var wall := StaticBody3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.0, 2.0, 0.1)
	var collision := CollisionShape3D.new()
	collision.shape = box
	wall.add_child(collision)
	wall.position = Vector3(18.0, 1.25, 0.54)
	lab.add_child(wall)
	await ticks(2)
	for weapon: Node3D in [lab._crossbow, lab._bow]:
		var sparks = weapon.impact_sparks
		if sparks == null:
			check(false, "The first-render fixture needs the verified projectile emitters")
			continue
		weapon.reset()
		var impacts: Array[Dictionary] = []
		var record := func(hit: Dictionary, _direction: Vector3, _serial: int):
			impacts.append(hit)
		weapon.bolt_impact.connect(record)
		# Launch just after the preceding physics batch. The whole 15 or
		# 30 FPS physics batch can run before the first displayed impact.
		await process_frame
		var origin := Vector3(18.0, 1.25, 0.0)
		var fired: bool = (weapon.fire(origin, Vector3.BACK, 1900, origin) if weapon == lab._crossbow
			else weapon.fire_arrow(origin, Vector3.BACK, 1901, origin, true))
		for i in 6:
			await process_frame
			if not impacts.is_empty():
				break
		weapon.bolt_impact.disconnect(record)
		check(fired and impacts.size() == 1 and impacts[0].collider == wall,
			"%s reaches the wall once on its first flight step" % weapon.name)
		if impacts.size() == 1:
			var birth_age := (1.0 - float(impacts[0].motion_fraction)) / Engine.physics_ticks_per_second
			var live: Array = sparks._particles.filter(func(spark): return spark.age < spark.lifetime)
			check(not live.is_empty() and live.all(func(spark): return absf(spark.age - birth_age) < 0.0001)
				and weapon._trails.size() == 1 and is_equal_approx(weapon._trails[0].tail_age, birth_age)
				and weapon._embedded_arrows.size() == 1 and is_zero_approx(weapon._embedded_arrows[0].age),
				"%s presents sparks, the trail and prop at their birth sample on the first render" % weapon.name)
			if not live.is_empty():
				print("PROJECTILE_BIRTH_FRAME weapon=", weapon.name, " expected=", birth_age, " spark=", live[0].age,
					" ribbon=", weapon._trails[0].tail_age, " prop=", weapon._embedded_arrows[0].age)
		weapon.reset()
	wall.queue_free()

func check_presented_terrain_impacts(lab: Node3D, menu: OptionButton) -> void:
	var wall := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(4.0, 2.4, 0.08)
	collision.shape = shape
	wall.add_child(collision)
	lab.add_child(wall)
	for slot: int in [lab.Weapon.CROSS_POLLINATOR, lab.Weapon.BOW]:
		for distance: float in [0.55, 2.5]:
			lab.reset_player()
			await ticks(12)
			equip(menu, slot)
			var is_bow: bool = slot == lab.Weapon.BOW
			var weapon: CrossPollinator = lab._bow if is_bow else lab._crossbow
			var actor = lab.player
			wall.global_position = actor.global_position + Vector3(0.0, 1.2, distance)
			var releases: Array[float] = []
			var hits: Array[float] = []
			var obstructed := distance < 1.0
			var record_shot := func(_origin: Vector3):
				releases.append(actor.bow_release_pose_time if is_bow else actor.crossbow_release_pose_time)
			var record_hit := func(hit: Dictionary, _direction: Vector3, _serial: int):
				if obstructed:
					hits.append(releases[0])
				else:
					var step := 1.0 / Engine.physics_ticks_per_second
					hits.append(actor.effects.clock - step + float(hit.motion_fraction) * step)
			weapon.shot_fired.connect(record_shot)
			weapon.bolt_impact.connect(record_hit)
			await ticks(12)
			attack(true)
			if is_bow:
				await ticks(26)
				attack(false)
			var shown_early := false
			var missed_frame := false
			var first_image := INF
			for frame in 120:
				await RenderingServer.frame_post_draw
				if not releases.is_empty():
					attack(false)
				if hits.is_empty():
					continue
				var shown: float = actor.render_presenter.display_clock
				var spark_count: int = weapon.impact_sparks.multimesh.visible_instance_count
				var prop_count: int = weapon._embedded.visible_instance_count
				if shown + 0.000001 < hits[0]:
					shown_early = shown_early or spark_count > 0 or prop_count > 0
					continue
				first_image = shown
				missed_frame = spark_count == 0 or prop_count != 1
				break
			attack(false)
			weapon.shot_fired.disconnect(record_shot)
			weapon.bolt_impact.disconnect(record_hit)
			check(hits.size() == 1 and is_finite(first_image) and not shown_early and not missed_frame,
				"%s presents terrain impact at the first eligible draw (obstructed: %s)" % [weapon.name, obstructed])
			print("PROJECTILE_TERRAIN_PRESENT weapon=", weapon.name, " obstruction=", obstructed,
				" hits=", hits, " display=", first_image, " early=", shown_early, " missed=", missed_frame)
			if is_finite(first_image) and not missed_frame:
				if obstructed:
					await check_presented_spark_draw(weapon)
				else:
					await check_presented_impact_ages(weapon)
	wall.free()
	lab.reset_player()
	await ticks(12)

func check_presented_impact_ages(weapon: CrossPollinator) -> void:
	check(weapon._trails.size() == 1 and weapon._trails[0].stopped,
		"%s presents its stopped trail with the embedded prop" % weapon.name)
	if weapon._trails.size() != 1:
		return
	var first_tick := float(Engine.get_physics_frames()) + Engine.get_physics_interpolation_fraction()
	var first_tail_age: float = weapon._trails[0].tail_age
	var max_prop_error: float = absf(weapon._embedded_arrows[0].age)
	var max_tail_error := 0.0
	var sparks: MultiMesh = weapon.impact_sparks.multimesh
	var previous_physics_frame := Engine.get_physics_frames()
	var previous_spark := sparks.get_instance_transform(0).origin
	var spark_held := false
	for i in 6:
		await RenderingServer.frame_post_draw
		if weapon._embedded_arrows.size() != 1:
			check(false, "%s keeps one visible prop through the first six draws" % weapon.name)
			return
		var shown_tick := float(Engine.get_physics_frames()) + Engine.get_physics_interpolation_fraction()
		var elapsed := (shown_tick - first_tick) / Engine.physics_ticks_per_second
		max_prop_error = maxf(max_prop_error, absf(weapon._embedded_arrows[0].age - elapsed))
		var expected_tail_age := first_tail_age + elapsed
		if expected_tail_age < weapon.TRAIL_LIFETIME - 0.000001:
			if weapon._trails.size() != 1:
				max_tail_error = INF
			else:
				max_tail_error = maxf(max_tail_error, absf(weapon._trails[0].tail_age - expected_tail_age))
		elif expected_tail_age > weapon.TRAIL_LIFETIME + 0.000001 and not weapon._trails.is_empty():
			max_tail_error = INF
		if sparks.visible_instance_count > 0:
			var physics_frame := Engine.get_physics_frames()
			var spark := sparks.get_instance_transform(0).origin
			spark_held = spark_held or (physics_frame == previous_physics_frame and spark.is_equal_approx(previous_spark))
			previous_physics_frame = physics_frame
			previous_spark = spark
	check(max_prop_error < 0.000001, "%s advances the embedded prop from its first draw with fractional ticks" % weapon.name)
	check(max_tail_error < 0.000001, "%s fades and removes its stopped trail on the fractional draw clock" % weapon.name)
	check(not spark_held, "%s presents spark motion on draws between physics ticks" % weapon.name)

func check_presented_spark_draw(weapon: CrossPollinator) -> void:
	var batch: MultiMesh = weapon.impact_sparks.multimesh
	var last_frame := -1
	var last_point := Vector3.ZERO
	var stable := true
	var advanced := false
	for i in 12:
		await physics_frame
		if batch.visible_instance_count == 0:
			break
		var frame := Engine.get_process_frames()
		var point := batch.get_instance_transform(0).origin
		if frame == last_frame:
			stable = stable and point.is_equal_approx(last_point)
		elif last_frame >= 0:
			advanced = advanced or not point.is_equal_approx(last_point)
		last_frame = frame
		last_point = point
	check(stable and advanced, "%s advances timed spark geometry only on rendered frames" % weapon.name)

func check_presented_projectile_expiry(lab: Node3D) -> void:
	var origin := Vector3(-12.0, 3.0, 0.0)
	var direction := Vector3.BACK
	var step := 1.0 / Engine.physics_ticks_per_second
	for mode in 3:
		var weapon: CrossPollinator = lab._crossbow if mode == 0 else lab._bow
		weapon.reset()
		var events := [0, 0]
		var count_end := func(_node: Node3D) -> void: events[0] += 1
		var count_hit := func(_hit: Dictionary) -> void: events[1] += 1
		weapon.bolt_ended.connect(count_end)
		weapon.impact_presented.connect(count_hit)
		var fired: bool
		if mode == 0:
			fired = weapon.fire(origin, direction, -430, origin, 0.0)
		else:
			fired = weapon.fire_arrow(origin, direction, -430, origin, mode == 2, 0.0)
		check(fired and weapon._bolts.size() == 1, "The expiry fixture spawns a timed projectile")
		if not fired or weapon._bolts.is_empty():
			weapon.bolt_ended.disconnect(count_end)
			weapon.impact_presented.disconnect(count_hit)
			continue
		var projectile: Dictionary = weapon._bolts[0]
		projectile.life = step * 0.6
		var node: MeshInstance3D = projectile.node
		var speed: float = projectile.speed
		var trail: Dictionary = projectile.trail
		weapon.present_projectiles(INF)
		var start_tick := float(Engine.get_physics_frames()) - 1.0
		weapon._physics_process(step)
		weapon._present_impacts(INF, start_tick + 0.3)
		check(weapon._bolts.is_empty() and node.visible and not trail.stopped and events == [0, 0]
			and node.global_position.distance_to(origin + direction * speed * step * 0.3) < 0.001,
			"%s retains the final flight sample before its expiry tick" % weapon.name)
		weapon._present_impacts(INF, start_tick + 0.9)
		check(not node.visible and trail.stopped and events == [1, 0]
			and absf(trail.distance - speed * step * 0.6) < 0.001
			and absf(trail.tail_age - step * 0.3) < 0.000001,
			"%s ends once at the cutoff and fades without fabricating a contact" % weapon.name)
		weapon._update_trails(start_tick + 2.4)
		check(absf(trail.tail_age - step * 1.8) < 0.000001
			and weapon._embedded_arrows.is_empty() and weapon.impact_sparks.multimesh.visible_instance_count == 0,
			"%s keeps the continuous tail clock and creates no prop or sparks" % weapon.name)
		weapon.bolt_ended.disconnect(count_end)
		weapon.impact_presented.disconnect(count_hit)
		weapon.reset()


func check_live_and_queued_projectile_cover(lab: Node3D) -> void:
	lab.reset_player()
	var arena := lab.get_node("HUD/ArenaLayout") as OptionButton
	arena.item_selected.emit(2)
	var rear := lab.get_node_or_null("ArenaFixtures/RearWall") as StaticBody3D
	check(rear != null, "The ranged cover fixture uses the arena's rear receiver")
	if rear == null:
		return
	var tick := float(Engine.get_physics_frames())
	for weapon: CrossPollinator in [lab._crossbow, lab._bow]:
		weapon.reset()
		var near_hit := {"position": Vector3(-3.3, 1.1, -4.5), "normal": Vector3.BACK,
			"rid": rear.get_rid(), "shape": 0}
		var far_hit := near_hit.duplicate()
		far_hit.position.x = 3.2
		weapon._queue_impact(near_hit, Vector3.FORWARD, false, true, tick, 0.01)
		weapon._queue_impact(far_hit, Vector3.FORWARD, false, true, tick, 0.01)
		var pending := weapon._queue_impact(near_hit.duplicate(), Vector3.FORWARD, true, true, tick + 2.0, 0.01)
		weapon._present_impacts(INF, tick)
		weapon.impact_sparks.present(tick)
		var sparks = weapon.impact_sparks
		var near_cover: Dictionary = sparks._draw_sparks[0].cover
		var far_cover: Dictionary = sparks._draw_sparks[sparks._draw_count - 1].cover
		var count: int = sparks.multimesh.visible_instance_count
		check(near_cover.get("axes", PackedVector4Array()).size() == 3 and pending.cover.get("axes", PackedVector4Array()).size() == 3,
			"%s samples the adjacent wall for both current and pending near impacts" % weapon.name)
		var shade := sparks.multimesh.mesh.material as ShaderMaterial
		var updated_axes: PackedVector4Array = near_cover.axes.duplicate()
		updated_axes[0] = updated_axes[0] + Vector4(0.0, 0.0, 0.0, 0.25)
		sparks.refresh_cover(func(query: Dictionary) -> Dictionary:
			return {"axes": updated_axes, "cylinder_mask": 1} if query.position.x < 0.0 else {})
		sparks.present(tick)
		var submitted_axes: PackedVector4Array = shade.get_shader_parameter(&"cover_axes")
		var emitters: PackedVector4Array = shade.get_shader_parameter(&"cover_emitters")
		check(submitted_axes.size() >= 3 and submitted_axes.slice(0, 3) == updated_axes
			and not emitters.is_empty() and int(emitters[0].w) == (1 | (1 << 2)),
			"%s submits changed axes and shape flags even when the impact keeps the same cover slot" % weapon.name)
		arena.item_selected.emit(1)
		check(near_cover.get("axes", PackedVector4Array()).is_empty() and pending.cover.is_empty()
			and sparks.multimesh.visible_instance_count == count,
			"%s removes stale cover without discarding either active group" % weapon.name)
		arena.item_selected.emit(2)
		check(near_cover.get("axes", PackedVector4Array()).size() == 3 and pending.cover.get("axes", PackedVector4Array()).size() == 3
			and far_cover.get("axes", PackedVector4Array()).is_empty(),
			"%s restores cover only to the impacts next to the added wall" % weapon.name)
		weapon.reset()
	arena.item_selected.emit(0)
	lab.reset_player()


func check_presented_flight_trails(lab: Node3D, menu: OptionButton) -> void:
	for fixture: int in [0, 1, 2]:
		lab.reset_player()
		await ticks(12)
		var bow := fixture != 0
		equip(menu, lab.Weapon.BOW if bow else lab.Weapon.CROSS_POLLINATOR)
		var weapon: CrossPollinator = lab._bow if bow else lab._crossbow
		var ribbon := weapon.get_node("ArrowTrail") as MeshInstance3D
		var samples := 0
		var greatest_mesh_error := 0.0
		var greatest_head_error := 0.0
		await ticks(14)
		attack(true)
		if bow:
			await ticks(26 if fixture == 2 else 10)
			attack(false)
		for frame in 150:
			await RenderingServer.frame_post_draw
			if weapon._bolts.is_empty():
				continue
			attack(false)
			var flight: Dictionary = weapon._bolts[0]
			var mesh: MeshInstance3D = flight.node
			var step_distance: float = flight.speed / Engine.physics_ticks_per_second
			if (not mesh.visible or mesh.layers == 0 or flight.trail.distance <= step_distance
					or ribbon.mesh.get_surface_count() == 0):
				continue
			var alpha := Engine.get_physics_interpolation_fraction()
			var expected := mesh.global_position - Vector3(flight.direction) * step_distance * (1.0 - alpha)
			var shown := mesh.get_global_transform_interpolated().origin
			var vertices: PackedVector3Array = ribbon.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			var head := ribbon.to_global((vertices[0] + vertices[1]) * 0.5)
			greatest_mesh_error = maxf(greatest_mesh_error, shown.distance_to(expected))
			greatest_head_error = maxf(greatest_head_error, head.distance_to(shown))
			samples += 1
			if samples >= 8:
				break
		attack(false)
		check(samples == 8 and greatest_mesh_error < 0.001 and greatest_head_error < 0.001,
			"%s shot %d interpolates the arrow and anchors the ribbon to its displayed position" % [weapon.name, fixture])
		print("PROJECTILE_PRESENTED_FLIGHT weapon=", weapon.name, " charge=", fixture == 2,
			" samples=", samples, " pose_error_m=", greatest_mesh_error, " head_error_m=", greatest_head_error)
	lab.reset_player()
	await ticks(12)

func check_crossbow_trail(lab: Node3D) -> void:
	var crossbow = lab._crossbow
	var ribbon := crossbow.get_node_or_null("ArrowTrail") as MeshInstance3D
	check(ribbon != null, "Polaris has a shared ribbon renderer")
	if ribbon == null:
		return
	check(is_equal_approx(CrossPollinator._trail_opacity(0.2), 0.2099290788)
		and is_equal_approx(CrossPollinator._trail_opacity(0.5), 0.05)
		and is_zero_approx(CrossPollinator._trail_opacity(0.6)),
		"Polaris opacity follows the cooked LUT between the two transition samples")
	var wall := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.0, 2.0, 0.1)
	collider.shape = box
	wall.add_child(collider)
	lab.add_child(wall)
	wall.position = Vector3(18.0, 1.25, 4.0)
	await ticks(2)
	var origin := Vector3(18.0, 1.25, 0.0)
	crossbow.fire(origin, Vector3.BACK, -201, origin)
	await ticks(4)
	check(ribbon.visible and crossbow._trails.size() == 1 and crossbow._bolts.size() == 1,
		"A travelling bolt draws a ribbon in the shared renderer")
	check_arrow_ribbon_sections(crossbow, 3, "travelling Polaris")
	await ticks(8)
	check(ribbon.visible and ribbon.mesh.get_surface_count() == 1
		and crossbow._bolts.is_empty() and crossbow._trails.size() == 1,
		"The already-laid ribbon decays after impact")
	if crossbow._trails.size() == 1:
		check(absf(float(crossbow._trails[0].distance) - 3.95) < 0.03,
			"The ribbon stops at the wall surface")
		var final_transition := CrossPollinator.TRAIL_ALPHA_BLEND_END * CrossPollinator.TRAIL_LIFETIME
		for i in 8:
			if crossbow._trails.size() != 1 or crossbow._trails[0].tail_age >= final_transition:
				break
			await physics_frame
	check_arrow_ribbon_sections(crossbow, 1, "Polaris tail after the opacity transition")
	await ticks(18)
	check(not ribbon.visible and crossbow._trails.is_empty(), "The last ribbon sample expires after 0.30 seconds")
	crossbow.fire(origin, Vector3.BACK, -202, origin)
	crossbow.fire(origin + Vector3.RIGHT * 0.3, Vector3.BACK, -203, origin + Vector3.RIGHT * 0.3)
	await ticks(3)
	check(crossbow._trails.size() == 2 and ribbon.mesh.get_surface_count() == 1,
		"Two arrows share one ribbon draw surface")
	crossbow.reset()
	check(not ribbon.visible and crossbow._trails.is_empty(), "Reset clears the flying ribbon immediately")
	wall.queue_free()

func check_arrow_ribbon_sections(projectile: Node3D, spans: int, fixture: String, charged := false) -> void:
	var ribbon := projectile.get_node("ArrowTrail") as MeshInstance3D
	if projectile._trails.size() != 1 or ribbon.mesh.get_surface_count() != 1:
		check(false, "%s provides one ribbon for source-curve inspection" % fixture)
		return
	var arrays := ribbon.mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var trail: Dictionary = projectile._trails[0]
	var direction: Vector3 = trail.direction
	var age: float = trail.tail_age
	var speed: float = trail.speed
	var head := Vector3(trail.origin) + direction * float(trail.distance)
	var ages := [age, minf(age + float(trail.distance) / speed, 0.18)]
	if spans == 3:
		ages.insert(1, 0.18 * 15.0 / 47.0)
		ages.insert(2, 0.18 * 16.0 / 47.0)
	var section_counts := PackedInt32Array()
	section_counts.resize(ages.size())
	var geometry_matches := vertices.size() == spans * 6 and vertices.size() == colors.size()
	var width_scale := 2.6 if projectile.neon_combat else 1.0
	for i in mini(vertices.size(), colors.size()):
		var offset := ribbon.to_global(vertices[i]) - head
		var sample_age := age - offset.dot(direction) / speed
		for section in ages.size():
			var expected_age: float = ages[section]
			if absf(sample_age - expected_age) > 0.00001:
				continue
			section_counts[section] += 1
			var t := expected_age / 0.3
			var expected_alpha := maxf(0.0, 1.0 - 4.0 * t if t <= 0.2 else 0.3 - 0.5 * t)
			var half_width := (0.08 if charged else 0.04) * (1.0 - 0.5 * t) * width_scale
			geometry_matches = geometry_matches and colors[i].g == (0.0 if charged else 1.0)
			geometry_matches = geometry_matches and absf(colors[i].a - expected_alpha) < 0.004
			geometry_matches = geometry_matches and absf(offset.slide(direction).length() - half_width) < 0.00005
			break
	var expected_counts := PackedInt32Array([3, 6, 6, 3]) if spans == 3 else PackedInt32Array([3, 3])
	check(geometry_matches and section_counts == expected_counts,
		"%s keeps the source fade and taper at the selected combat style's width" % fixture)

func check_crossbow_collision_radius(lab: Node3D) -> void:
	var crossbow = lab._crossbow
	var target := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.04, 0.8, 0.02)
	collider.shape = box
	target.add_child(collider)
	lab.add_child(target)
	var origin := Vector3(15.0, 2.0, 0.0)
	target.position = origin + Vector3(0.09, 0.0, 2.2)
	var hits: Array[Dictionary] = []
	var record_hit := func(hit: Dictionary, _direction: Vector3, _serial: int) -> void:
		hits.append(hit)
	crossbow.bolt_impact.connect(record_hit)
	await ticks(2)
	crossbow.fire(origin, Vector3.BACK, -101, origin - Vector3.BACK * 0.3)
	await ticks(8)
	check(hits.size() == 1 and hits[0].collider == target and absf(hits[0].position.z - 2.19) < 0.03,
		"The source-size arrow hits a thin obstacle 7 cm from its centre line")
	target.position.x += 0.05
	await ticks(2)
	crossbow.fire(origin, Vector3.BACK, -102, origin - Vector3.BACK * 0.3)
	await ticks(8)
	check(hits.size() == 1, "The arrow misses a thin obstacle 12 cm from its centre line")
	target.position = origin + Vector3(0.09, 0.0, -0.30)
	await ticks(2)
	var active_bolts: int = crossbow._bolts.size()
	crossbow.fire(origin, Vector3.BACK, -103, origin - Vector3.BACK * 0.3)
	check(hits.size() == 2 and hits[1].collider == target and crossbow._bolts.size() == active_bolts,
		"An obstacle already overlapping the clearance sphere blocks the shot before launch")
	crossbow.reset()
	hits.clear()
	box.size = Vector3(0.32, 1.0, 0.012)
	target.position = Vector3(11.0, 2.0, 12.0)
	var glancing_origin := Vector3(11.2597, 2.0, 11.92)
	await ticks(2)
	crossbow.fire(glancing_origin, Vector3.BACK, -104, glancing_origin)
	await ticks(5)
	check(hits.size() == 1 and hits[0].collider == target and crossbow._embedded_arrows.size() == 1
		and absf(float(hits[0].position.x) - 11.16) < 0.001,
		"A glancing shot embeds once at the thin wall's edge")
	crossbow.reset()
	hits.clear()
	var near_miss := glancing_origin + Vector3.RIGHT * 0.001
	crossbow.fire(near_miss, Vector3.BACK, -105, near_miss)
	await ticks(5)
	check(hits.is_empty() and crossbow._bolts.size() == 1,
		"A glancing shot outside the collision radius continues through the gap")
	crossbow.reset()
	var rear_position := glancing_origin + Vector3.BACK * CrossPollinator.BOLT_SPEED / 60.0 * 0.85
	var rear := add_spark_fixture_wall(lab, rear_position, Vector3(1.0, 1.0, 0.20))
	await ticks(2)
	crossbow.fire(glancing_origin, Vector3.BACK, -106, glancing_origin)
	await ticks(5)
	check(hits.size() == 1 and hits[0].collider == target and crossbow._embedded_arrows.size() == 1
		and crossbow.to_global(crossbow._embedded_arrows[0].pose.origin).is_equal_approx(hits[0].position)
		and crossbow._trails.size() == 1 and crossbow._trails[0].contact.is_equal_approx(hits[0].position),
		"The ribbon and embedded arrow stop at the thin edge before a second wall in the same step")
	crossbow.reset()
	hits.clear()
	crossbow.fire(near_miss, Vector3.BACK, -107, near_miss)
	await ticks(5)
	check(hits.size() == 1 and hits[0].collider == rear and crossbow._embedded_arrows.size() == 1,
		"A shot outside the thin edge still lands on the wall behind it")
	crossbow.bolt_impact.disconnect(record_hit)
	crossbow.reset()
	rear.queue_free()
	target.queue_free()

func check_weapon_movement(lab: Node3D, menu: OptionButton) -> void:
	var player = lab.player
	player.scripted_input = true
	for index in WALK_SOURCES.size():
		equip(menu, index)
		await ticks(4)
		check(lab._equipped_weapon == index, "Equips weapon %d for movement" % index)
		player.requested_direction = Vector2(0.0, 1.0)
		await ticks(25)
		check(player.active_clip == "Walk" and player.clips.Walk.source_name == WALK_SOURCES[index]
			and not player._use_composed_gait(player.active_clip) and not player.hybrid_motion.owns_pose,
			"Shift walk uses the MD2 source for weapon %d" % index)
		if index == 3:
			check(not player.clips.has("NativeLabCrossbowLook") and not player.clips.has("NativeLabBowLook")
				and not player.clips.has("NativeLabFistsInspect"),
				"Walking with a newly equipped Crossbow leaves the inspection gestures unloaded")
			player.requested_run = true
			await ticks(25)
			check(player.active_clip == "Run" and player.hybrid_motion.last_kind == "CrossbowRun"
				and player.hybrid_motion.owns_pose, "Crossbow run uses Actions & Stuff")
			var grip := lab._crossbow_mount as MeshInstance3D
			var support_hand: int = player.skeleton.find_bone("J_R_Hand")
			var initial_palm := grip.to_local(player.skeleton.to_global(player.skeleton.get_bone_global_pose(support_hand).origin))
			var support_drift := 0.0
			var lowest_pitch := INF
			var highest_pitch := -INF
			var highest_muzzle := -INF
			var lowest_muzzle := INF
			for frame in 36:
				await physics_frame
				var rail: Vector3 = player.visual.global_basis.inverse() * grip.global_basis.z.normalized()
				var pitch := asin(clampf(rail.y, -1.0, 1.0))
				lowest_pitch = minf(lowest_pitch, pitch)
				highest_pitch = maxf(highest_pitch, pitch)
				var muzzle_height: float = player.visual.to_local(grip.to_global(CrossPollinator.MUZZLE)).y
				highest_muzzle = maxf(highest_muzzle, muzzle_height)
				lowest_muzzle = minf(lowest_muzzle, muzzle_height)
				var palm: Vector3 = player.skeleton.to_global(player.skeleton.get_bone_global_pose(support_hand).origin)
				support_drift = maxf(support_drift, grip.to_local(palm).distance_to(initial_palm))
			check(highest_pitch - lowest_pitch > deg_to_rad(3.0) and highest_pitch - lowest_pitch < deg_to_rad(12.0)
				and highest_muzzle - lowest_muzzle > 0.20,
				"ACT crossbow bobs with the stride without inheriting the free-arm swing")
			check(lowest_muzzle > 0.28 and highest_muzzle < 0.90,
				"The running grip stays in a low carry while swaying (%.3f–%.3f m)" % [lowest_muzzle, highest_muzzle])
			check(support_drift < 0.015 and initial_palm.y < -0.05 and initial_palm.z > 0.08
				and initial_palm.length() < 0.25,
				"The supporting palm stays below the rail and ahead of the grip throughout the stride")
			var motion = player.hybrid_motion
			var future := {"review_clip": "", "weapon_source_locomotion": true, "crossbow_equipped": false,
				"clips": {"Run": {"source_name": "Player_Crossbow_Run"}}}
			check(motion.uses_crossbow_run(future, "Run") and not motion.uses_crossbow_run(future, "Walk"),
				"A future weapon using the common crossbow source inherits only the ACT run")
			var carry_pose: Array[Transform3D] = motion.crossbow_run_pose(0.66)
			var source_run: Array[Transform3D] = motion.run_pose(0.66)
			for name: String in ["J_Hip", "J_Spine", "J_Head", "J_L_Leg", "J_R_Leg"]:
				var run_bone: int = player.skeleton.find_bone(name)
				check(carry_pose[run_bone].is_equal_approx(source_run[run_bone]),
					"Crossbow run uses the full Actions & Stuff %s motion" % name)
			var chest: int = player.skeleton.find_bone("J_Shoulders")
			var neck: int = player.skeleton.find_bone("J_Neck")
			var yaw := rad_to_deg(atan2(carry_pose[chest].basis.x.y, carry_pose[chest].basis.x.x))
			check(yaw > -17.0 and yaw < -7.0 and (carry_pose[chest] * carry_pose[neck]).basis.is_equal_approx(
				(source_run[chest] * source_run[neck]).basis), "ACT carry turns the torso without turning the gaze")
			var opposite: Array[Transform3D] = motion.crossbow_run_pose(0.16)
			var seam: Array[Transform3D] = motion.crossbow_run_pose(1.66)
			for arm: int in [motion._left_arm, motion._right_arm]:
				check(carry_pose[arm].is_equal_approx(opposite[arm]) and carry_pose[arm].is_equal_approx(seam[arm]),
					"The paired grip repeats on each footfall and across the loop")
			var presenter = player.render_presenter
			presenter.prepare(0.5)
			var mesh_index: int = presenter.meshes.find(grip)
			var bone: int = player.skeleton.find_bone("J_L_Hand")
			var socket := grip.get_parent() as BoneAttachment3D
			check(socket.bone_idx == bone and mesh_index >= 0 and
				Vector3(presenter.display_meshes[mesh_index].origin).distance_to(
					Vector3(presenter.display_world[bone].origin)) < 0.20,
				"Crossbow follows the left-hand socket between physics ticks")
			player.requested_run = false
			await ticks(12)
			check(player.active_clip == "Walk" and not player.hybrid_motion.owns_pose,
				"Crossbow returns to MD2 Walk when slowing down")
		player.requested_direction = Vector2.ZERO
		await ticks(26)
	check(lab._left_gauntlet.get_parent().bone_name == "J_L_Arm"
		and lab._right_gauntlet.get_parent().bone_name == "J_R_Arm", "Gauntlets follow both rendered fists")
	equip(menu, 0)
	player.scripted_input = false
	lab.reset_player()
	await ticks(12)

func check_shovel_run(lab: Node3D, menu: OptionButton) -> void:
	equip(menu, 9)
	lab.reset_player()
	await ticks(10)
	var player = lab.player
	var rig: Skeleton3D = player.skeleton
	var hip := rig.find_bone("J_Hip")
	var pose_bones := ["J_Hip", "J_Shoulders", "J_Head", "J_L_Arm", "J_R_Arm"]
	var low := INF
	var high := -INF
	var minimum_sole := INF
	var reference_grip_sample: Transform3D = lab._weapon_mesh.transform
	var max_source_angle_error := 0.0
	var contacts: Array[Vector3] = []
	var dust := lab.get_node("MovementDust")
	var run_dust_matches: Array[bool] = []
	var walk_puff_counts: Array[int] = []
	var trace := func(point: Vector3, landed: bool):
		if landed:
			return
		var support: Dictionary = lab._player_foot_contact_at(point)
		if support.is_empty():
			return
		var tick := Engine.get_physics_frames()
		var puffs: Array = dust._particles.filter(func(p): return p.sprite.visible and p.contact_tick == tick)
		if player.active_clip == "Run":
			contacts.append(point)
			run_dust_matches.append(puffs.size() == 1 and puffs[0].run_drag > 0.0
				and puffs[0].origin.is_equal_approx(Vector3(support.position) + Vector3.UP * 0.20)
				and is_equal_approx(puffs[0].sprite.pixel_size * 16.0, 1.0))
		elif player.active_clip == "Walk" and player.current_speed <= player.walk_speed + 0.01:
			walk_puff_counts.append(puffs.size())
	player.surface_contact.connect(trace)
	player.scripted_input = true
	player.requested_direction = Vector2.DOWN
	await ticks(70)
	check(player.active_clip == "Walk" and player.clips.Walk.source_name == "Player_Shovel_Walk"
		and player.hybrid_motion.last_kind == "MD2Walk", "Shovel's walk remains its MD2 source")
	player.requested_run = true
	await ticks(32)
	var start: Vector3 = player.global_position
	player.foot_placement.reset_metrics()
	for i in 82:
		await physics_frame
		var y := rig.get_bone_global_pose(hip).origin.y
		low = minf(low, y)
		high = maxf(high, y)
		var phase: float = player._gait_resume_phase
		var pose: Array[Transform3D] = player.hybrid_motion.source_run_pose(phase)
		for name: String in pose_bones:
			var bone := rig.find_bone(name)
			var expected := pose[bone].basis.get_rotation_quaternion()
			max_source_angle_error = maxf(max_source_angle_error, rig.get_bone_pose_rotation(bone).angle_to(expected))
		for sole: Dictionary in player.direction_adapter.observe_soles(player.global_position.y, true):
			minimum_sole = minf(minimum_sole, sole.height)
	var movement: Dictionary = player.foot_placement.snapshot()
	check(player.active_clip == "Run" and player.hybrid_motion.last_kind == "ShovelActionsStuffRun"
		and is_equal_approx(player.current_speed, player.run_speed) and player.global_position.distance_to(start) > 9.0,
		"Shovel uses the full Actions & Stuff run at the original controller speed")
	check(high - low > 0.18 and max_source_angle_error < 0.015,
		"Shovel uses the source compression and the source upper-body angles, including both arms")
	check(lab._weapon_mesh.get_parent() is BoneAttachment3D
		and lab._weapon_mesh.transform.is_equal_approx(reference_grip_sample),
		"Shovel stays at its existing hand attachment during the full-body run")
	check(contacts.size() >= 4 and minimum_sole > -0.035,
		"Shovel's Actions & Stuff run still produces repeated grass contacts")
	check(run_dust_matches.size() >= 4 and not run_dust_matches.has(false),
		"Each supported Shovel run contact uses one MD2 Master Run puff")
	check(walk_puff_counts.size() >= 2 and walk_puff_counts.all(func(count: int): return count == 2),
		"Shovel's native walking clip keeps its existing dust profile")
	player.requested_run = false
	await ticks(23)
	check(player.active_clip == "Walk" and player.source_transition.incoming_weight >= 0.99,
		"Shovel blends from the run into its original walk")
	player.requested_direction = Vector2.ZERO
	await ticks(45)
	check(player.active_clip == "Idle" and player.source_transition.incoming_weight >= 0.99,
		"Shovel returns to its original idle after stopping")
	print("MECHANIC_LAB_SHOVEL_RUN hip=[", low, ",", high, "] source_angle_error_rad=", max_source_angle_error,
		" contacts=", contacts.size(), " minimum_sole=", minimum_sole,
		" near_ground_rms_m_s=", movement.near_ground_travel_rms_m_s)
	player.surface_contact.disconnect(trace)
	player.scripted_input = false
	lab.reset_player()
	equip(menu, 0)
	await ticks(3)

func check_basic_gauntlets_run(lab: Node3D, menu: OptionButton) -> void:
	var player = lab.player
	var rig: Skeleton3D = player.skeleton
	var left := rig.find_bone("J_L_Arm")
	var right := rig.find_bone("J_R_Arm")
	var reflection := Basis(Vector3.LEFT, Vector3.UP, Vector3.BACK)
	for weapon: int in [7, 4]:
		equip(menu, weapon)
		lab.reset_player()
		await ticks(10)
		var basic := weapon == 7
		check(player.basic_gauntlets_equipped == basic, "The balanced run is scoped to regular Gauntlets")
		if basic:
			for side in 2:
				var mount: MeshInstance3D = lab._basic_gauntlet_mounts[side]
				var arm_bounds_center := 0.06634 if side == 0 else -0.06634
				var fitted := mount.transform * mount.mesh.get_aabb()
				check(absf(fitted.get_center().x - arm_bounds_center) < 0.004
					and fitted.end.z > 0.69 and fitted.end.z < 0.83,
					"The regular cuff sits over the outboard fist and covers its tip")
		player.scripted_input = true
		player.requested_direction = Vector2.DOWN
		player.requested_run = true
		await ticks(42)
		var maximum_error := 0.0
		for i in 60:
			await physics_frame
			var phase: float = player._gait_resume_phase
			var reference: Array[Transform3D] = player.hybrid_motion.source_run_pose(phase + (0.5 if basic else 0.0))
			var target := reflection * reference[left].basis.orthonormalized() * reflection if basic else reference[right].basis
			maximum_error = maxf(maximum_error,
				rig.get_bone_pose_rotation(right).angle_to(target.get_rotation_quaternion()))
		check(maximum_error < 0.02, "Regular Gauntlets mirror the left arm and Prime retains its source run")
		print("MECHANIC_LAB_GAUNTLETS_RUN basic=", basic, " right_angle_error_rad=", maximum_error)
	player.scripted_input = false
	lab.reset_player()
	equip(menu, 0)
	await ticks(3)

func check_bow_movement(lab: Node3D, menu: OptionButton) -> void:
	equip(menu, 6)
	await ticks(12)
	if menu.selected != 6:
		check(false, "Bow equips for moving draw")
		return
	var player = lab.player
	var bow = lab._bow
	var rig: Skeleton3D = player.skeleton
	var left_leg := rig.find_bone("J_L_Leg")
	var left_arm := rig.find_bone("J_L_Arm")
	player.scripted_input = true
	player.requested_run = true
	player.requested_direction = Vector2(0, 1)
	await ticks(24)
	var draw_start: Vector3 = player.global_position
	attack(true)
	await ticks(25)
	check(player.global_position.distance_to(draw_start) < 0.02,
		"Starting a Bow draw stops the running player at once")
	for running in [false, true]:
		player.requested_run = running
		player.requested_direction = Vector2(0, 1)
		await ticks(18)
		var start_leg := rig.get_bone_pose_rotation(left_leg)
		var start_arm := rig.get_bone_pose_rotation(left_arm)
		var start_position: Vector3 = player.global_position
		var leg_swing := 0.0
		var arm_drift := 0.0
		for i in 32:
			await physics_frame
			leg_swing = maxf(leg_swing, start_leg.angle_to(rig.get_bone_pose_rotation(left_leg)))
			arm_drift = maxf(arm_drift, start_arm.angle_to(rig.get_bone_pose_rotation(left_arm)))
		check(player.global_position.distance_to(start_position) < 0.02 and leg_swing < 0.01,
			"Holding a charged Bow stays planted with %s input" % ["run" if running else "walk"])
		check(arm_drift < 0.03 and bow.ammo == 15,
			"The full draw holds the arms and ammo despite movement input")
	player.requested_direction = Vector2.ZERO
	await ticks(20)
	var stopped_leg := rig.get_bone_pose_rotation(left_leg)
	await ticks(12)
	check(stopped_leg.angle_to(rig.get_bone_pose_rotation(left_leg)) < 0.01,
		"Stopping while drawing returns to a stationary Bow pose")
	player.requested_direction = Vector2(0, 1)
	await ticks(18)
	var release_leg := rig.get_bone_pose_rotation(left_leg)
	var release_position: Vector3 = player.global_position
	attack(false)
	var release_swing := 0.0
	for i in 20:
		await physics_frame
		release_swing = maxf(release_swing, release_leg.angle_to(rig.get_bone_pose_rotation(left_leg)))
	check(release_swing > 0.25 and bow.ammo == 14 and player.global_position.distance_to(release_position) > 0.5,
		"Releasing while running advances the stride and fires one arrow")
	await ticks(15)
	bow.ammo = 0
	var empty_position: Vector3 = player.global_position
	attack(true)
	await ticks(10)
	check(player.global_position.distance_to(empty_position) > 0.3,
		"A failed draw with no arrows leaves movement available")
	attack(false)
	lab.reset_player()
	player.scripted_input = false
	await ticks(12)
	Input.action_press("move_backward")
	await ticks(20)
	var live_position: Vector3 = player.global_position
	attack(true)
	await ticks(28)
	check(player.global_position.distance_to(live_position) < 0.02,
		"Live movement input cannot move a grounded Bow draw")
	attack(false)
	await ticks(12)
	Input.action_release("move_backward")
	check(player.global_position.distance_to(live_position) > 0.3 and bow.ammo == 14,
		"Still-held live movement resumes after the shot")
	await check_bow_redraw_after_recovery(lab)
	await check_bow_recovery_taps(lab)
	lab.reset_player()
	await ticks(12)
	equip(menu, 0)
	await ticks(3)


func check_bow_redraw_after_recovery(lab: Node3D) -> void:
	lab.reset_player()
	await ticks(12)
	var player = lab.player
	var ammo: int = lab._bow.ammo
	await tap_attack()
	for frame in 48:
		await physics_frame
		if player._bow_recovery > 0.0 and player._bow_recovery <= 0.15:
			break
	check(player._bow_recovery > 0.10 and lab._bow.ammo == ammo - 1,
		"The first bow shot is still in recovery when the next press arrives")
	attack(true)
	await ticks(4)
	check(not player._bow_drawing and lab._bow.ammo == ammo - 1,
		"Holding the next bow press keeps the release cooldown")
	for frame in 12:
		await physics_frame
		if player._bow_drawing:
			break
	check(player._bow_drawing and player._bow_recovery == 0.0
		and player._bow_held_seconds <= 1.0 / Engine.physics_ticks_per_second + 0.00001,
		"The still-held press starts a fresh draw after recovery")
	attack(false)
	await ticks(12)
	check(lab._bow.ammo == ammo - 2, "Releasing the new draw consumes exactly one more arrow")
	lab.reset_player()
	await ticks(12)
	attack(true)
	attack(false)
	attack(true)
	await ticks(10)
	check(lab._bow.ammo == ammo - 1 and player._bow_recovery > 0.0 and not player._bow_drawing,
		"A new press before the minimum draw finishes cannot undo a released arrow")
	attack(false)
	await ticks(30)
	check(lab._bow.ammo == ammo - 1, "A press released before recovery does not start a second draw")


func check_bow_recovery_taps(lab: Node3D) -> void:
	var player = lab.player
	for fixture in ["late", "early", "focus", "tap_then_hold"]:
		lab.reset_player()
		await ticks(12)
		var ammo: int = lab._bow.ammo
		var arrows: Array[Dictionary] = []
		var record := func(_serial: int, charged: bool, _target: Variant) -> void:
			arrows.append({"time": player.effects.clock, "charged": charged})
		player.bow_released.connect(record)
		await tap_attack()
		var edge := 0.27 if fixture == "early" else 0.125
		for frame in Engine.physics_ticks_per_second:
			await physics_frame
			if player._bow_recovery > 0.0 and player._bow_recovery <= edge:
				break
		var earliest_release: float = player.effects.clock + player._bow_recovery + player.BOW_MIN_DRAW_SECONDS
		check(player._bow_recovery > 0.07 and lab._bow.ammo == ammo - 1,
			"The recovery tap arrives after the first arrow")
		await tap_attack()
		if fixture == "focus":
			player.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
		if fixture == "tap_then_hold":
			attack(true)
			for frame in Engine.physics_ticks_per_second:
				await physics_frame
				if player._bow_drawing and player._bow_held_seconds >= 0.37:
					break
			attack(false)
		await ticks(Engine.physics_ticks_per_second)
		player.bow_released.disconnect(record)
		var expected := 3 if fixture == "tap_then_hold" else 2 if fixture == "late" else 1
		check(arrows.size() == expected and lab._bow.ammo == ammo - expected,
			"Bow consumes each eligible recovery tap once (%s)" % fixture)
		if expected >= 2 and arrows.size() >= 2:
			check(not arrows[1].charged and arrows[1].time >= earliest_release - 0.00001,
				"The recovery tap fires a regular arrow after a full draw")
		if fixture == "tap_then_hold" and arrows.size() == 3:
			check(arrows[2].charged, "Holding the next press charges after the queued tap has fired")


func check_weapon_idle(lab: Node3D, menu: OptionButton) -> void:
	var idle_sources := [
		"Player_Master_Idle", "Player_Master_Idle", "Player_2H_Medium_Idle",
		"Player_Crossbow_Idle", "Player_Master_Idle", "Player_Master_Idle",
		"Player_Master_Idle", "Player_Master_Idle", "Player_Master_Idle", "Player_Shovel_Idle",
	]
	var expected := [
		"Player_Idle_Novelty_ExamineWeapon", "Player_Idle_Novelty_ExamineWeapon",
		"Player_Idle_Novelty_ExamineWeapon_2HMedium", "Player_Idle_Novelty_LookAround_Crossbow",
		"Player_Idle_Novelty_ExamineWeapon_Fists", "Player_Idle_Novelty_ExamineWeapon",
		"Player_Idle_Novelty_LookAround", "Player_Idle_Novelty_ExamineWeapon_Fists",
		"Player_Idle_Novelty_ExamineWeapon", "Player_Idle_Novelty_ExamineWeapon_Shovel",
	]
	for index in expected.size():
		equip(menu, index)
		await ticks(3)
		var player = lab.player
		check(player.active_clip == "Idle" and player.clips.Idle.source_name == idle_sources[index]
			and player.animation_player.get_animation(player.clips.Idle.action).loop_mode == Animation.LOOP_LINEAR,
			"%s starts in its looping source idle" % menu.get_item_text(index))
		for i in 373:
			await physics_frame
			if player.active_clip == "InspectWeapon":
				break
		check(player.clips.get("InspectWeapon", {}).get("source_name") == expected[index],
			"%s uses the right source idle variant" % menu.get_item_text(index))
		check(player.active_clip == "InspectWeapon" and player.source_transition.incoming_weight < 0.05
			and player.source_transition.duration >= 0.16,
			"%s eases into the idle gesture" % menu.get_item_text(index))
		await ticks(12)
		check(player.active_clip == "InspectWeapon" and player.animation_player.current_animation_position > 0.05
			and is_equal_approx(player.source_transition.incoming_weight, 1.0),
			"%s actually plays its idle variant" % menu.get_item_text(index))
		if index == 6:
			await check_bow_idle_recovery(lab)
			await ticks(373)
			check(player.active_clip == "InspectWeapon", "Bow can play the idle gesture again after shooting")
		for i in 170:
			await physics_frame
			if player.active_clip == "Idle":
				break
		check(player.active_clip == "Idle" and player.source_transition.incoming_weight < 0.05
			and player.source_transition.duration >= 0.16,
			"%s eases back to the idle loop after the gesture" % menu.get_item_text(index))
		await ticks(24)
		check(player.active_clip == "Idle" and player._idle_wait < 0.0,
			"The idle gesture resumes the loop with a cooldown")
		player._idle_wait = 6.1
		await ticks(2)
		check(player.active_clip == "InspectWeapon", "The weapon is mid-gesture before movement")
		player.scripted_input = true
		player.requested_direction = Vector2(0, 1)
		await ticks(8)
		check(player.active_clip in ["Walk", "Run"], "Movement interrupts the idle variant")
		player.scripted_input = false
		lab.reset_player()
		await ticks(12)
	equip(menu, 0)
	await ticks(3)

func check_bow_idle_recovery(lab: Node3D) -> void:
	var player = lab.player
	var handoffs: Dictionary = player.combat_handoffs
	player.combat_handoffs = {}
	var mount := lab._bow_mount as MeshInstance3D
	var idle_grip := mount.transform
	var ammo: int = lab._bow.ammo
	attack(true)
	await ticks(2)
	check(player.active_clip == "NativeBowAction" and not player._inspecting,
		"Drawing interrupts Bow's idle gesture")
	check(mount.position.distance_to(idle_grip.origin) < 0.025 and player.source_transition.duration >= 0.12,
		"The Bow grip blends from idle even without the optional combat handoff profile")
	await ticks(49)
	attack(false)
	var last_grip := mount.transform
	var max_drop := 0.0
	var recovered := false
	for i in 55:
		await physics_frame
		max_drop = maxf(max_drop, mount.position.distance_to(last_grip.origin))
		last_grip = mount.transform
		recovered = recovered or player.active_clip == "Idle"
	check(recovered and player.active_clip == "Idle" and player._idle_wait < 1.0 and lab._bow.ammo == ammo - 1,
		"Shooting from an idle gesture returns to ordinary idle and restarts the wait")
	check(max_drop < 0.025 and mount.transform.is_equal_approx(idle_grip),
		"The Bow grip returns smoothly to its relaxed position (%.3f m)" % max_drop)
	player.combat_handoffs = handoffs

func check_crossbow_settle(lab: Node3D, menu: OptionButton) -> void:
	equip(menu, 3)
	await ticks(14)
	var player = lab.player
	var mount := lab._crossbow_mount as MeshInstance3D
	var rail: Vector3 = player.visual.global_basis.inverse() * mount.global_basis.z.normalized()
	check(rail.y < -0.40, "MD2's source wrist carries the idle crossbow diagonally down")
	attack(true)
	await ticks(2)
	attack(false)
	var idle_mesh := mount.mesh
	var seen_recoil_mesh := false
	var previous := mount.to_global(CrossPollinator.MUZZLE)
	var largest_step := 0.0
	var idle_frames := 0
	var idle_start := -1
	var max_recovery_step := 0.0
	var previous_mesh := mount.mesh
	for frame in 90:
		await physics_frame
		var grip := mount.to_global(CrossPollinator.MUZZLE)
		var scale := mount.global_basis.get_scale()
		check(scale.distance_to(Vector3.ONE) < 0.01, "Crossbow stays full size during recoil and blend-out")
		seen_recoil_mesh = seen_recoil_mesh or mount.mesh != idle_mesh
		if player.active_clip == CrossPollinator.RECOVERY and mount.mesh == previous_mesh:
			max_recovery_step = maxf(max_recovery_step, previous.distance_to(grip))
		if player.active_clip == "Idle":
			if idle_start < 0:
				idle_start = frame
				check(player.source_transition.duration >= 0.25
					and player.source_transition.incoming_weight < 0.05,
					"Crossbow eases into the lowering pose")
			largest_step = maxf(largest_step, previous.distance_to(grip))
			idle_frames += 1
			if idle_frames == 20:
				break
		previous = grip
		previous_mesh = mount.mesh
	check(max_recovery_step < 0.080, "The source recoil lowers smoothly between its authored frames")
	check(idle_start >= 0 and idle_start < 40 and idle_frames == 20
		and largest_step < 0.09 and player.source_transition.incoming_weight == 1.0,
		"The crossbow settles back to idle without snapping the muzzle (%.3f m)" % largest_step)
	check(seen_recoil_mesh and mount.mesh == idle_mesh, "The source recoil mesh swaps back to the carry mesh")
	var weapon_bone: int = player.skeleton.find_bone("J_L_Weapon")
	var weapon_pose: Transform3D = player.skeleton.global_transform * player.skeleton.get_bone_global_pose(weapon_bone)
	check(mount.global_position.distance_to(weapon_pose * Vector3(0, 0.16, 0)) < 0.001
		and mount.global_basis.z.normalized().dot(weapon_pose.basis.z.normalized()) > 0.9999,
		"Idle uses the MD2 weapon socket and its 16 cm offset")
	player.scripted_input = true
	player.attack(true)
	await ticks(3)
	player.attack(false)
	player.requested_direction = Vector2(0, 1)
	player.requested_run = true
	for frame in 45:
		await physics_frame
		if player.active_clip == "Run":
			break
	check(player.active_clip == "Run" and player.source_transition.duration >= 0.16
		and player.source_transition.incoming_weight < 0.05,
		"Releasing a shot while moving blends into the running pose")
	var last_muzzle: Vector3 = player.visual.to_local(mount.to_global(CrossPollinator.MUZZLE))
	var peak_moving_step := 0.0
	for frame in 15:
		await physics_frame
		var muzzle: Vector3 = player.visual.to_local(mount.to_global(CrossPollinator.MUZZLE))
		peak_moving_step = maxf(peak_moving_step, last_muzzle.distance_to(muzzle))
		last_muzzle = muzzle
	check(peak_moving_step < 0.19,
		"The crossbow lowers into the run without a muzzle jump (%.3f m)" % peak_moving_step)
	check(player.hybrid_motion.last_kind == "CrossbowRun" and mount.mesh == idle_mesh,
		"Running after a shot restores the Actions & Stuff carry")
	player.scripted_input = false
	player.requested_direction = Vector2.ZERO
	player.requested_run = false
	equip(menu, 0)
	lab.reset_player()
	await ticks(12)

func check_crossbow_equip_audio(lab: Node3D, menu: OptionButton) -> void:
	var audio = lab.get_node("CombatAudio")
	var sound := lab.get_node("HUD/CombatAudioToggle") as CheckButton
	sound.button_pressed = true
	equip(menu, 3)
	var equip_samples: Array = audio._groups.get(&"crossbow_equip", [])
	check(equip_samples.size() == 1 and audio._voices.any(func(voice): return voice.playing and voice.stream in equip_samples),
		"Equipping the crossbow loads and plays its source cue")
	equip(menu, 0)
	var unequip_samples: Array = audio._groups.get(&"crossbow_unequip", [])
	check(unequip_samples.size() == 1 and audio._voices.any(func(voice): return voice.playing and voice.stream in unequip_samples),
		"Switching away from the crossbow plays its source cue")
	sound.button_pressed = false
	equip(menu, 3)
	equip(menu, 0)
	check(not audio._voices.any(func(voice): return voice.playing), "Combat mute suppresses weapon switch cues")

func check_crossbow_flight_on_switch(lab: Node3D, menu: OptionButton) -> void:
	var audio = lab.get_node("CombatAudio")
	var sound := lab.get_node("HUD/CombatAudioToggle") as CheckButton
	lab.reset_player()
	await ticks(12)
	sound.button_pressed = true
	equip(menu, 3)
	check(menu.selected == 3, "The flight fixture equips the Cross Pollinator")
	var crossbow = lab._crossbow
	var wall := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(4.0, 2.0, 0.2)
	collider.shape = box
	wall.add_child(collider)
	lab.add_child(wall)
	var origin := Vector3(24.0, 1.0, 0.0)
	wall.position = origin + Vector3.BACK * 8.0
	await ticks(2)
	check(crossbow.fire(origin, Vector3.BACK, -401, origin), "The switch fixture launches a real Cross Pollinator bolt")
	var voices: Dictionary = audio._flight_targets
	var voice := voices.keys().front() as AudioStreamPlayer3D if voices.size() == 1 else null
	check(voice != null and voice.playing, "The bolt already owns an active flight voice")
	if voice != null:
		var stream := voice.stream
		var bolt := voices[voice] as Node3D
		await ticks(2)
		equip(menu, 0)
		check(menu.selected == 0 and is_instance_valid(bolt), "The accepted switch leaves the projectile in flight")
		check(voice.playing and voice.stream == stream and voices.get(voice) == bolt,
			"Equipping another weapon keeps the existing projectile's flight voice")
		await ticks(2)
		check(voice.playing and is_instance_valid(bolt) and voice.global_position.distance_to(bolt.global_position) < 0.01,
			"The retained voice still tracks the projectile after the switch")
		var impact_choice: int = audio._next_choice.get(&"crossbow_hit", 0)
		await ticks(16)
		check(voices.is_empty() and not voice.playing and crossbow._bolts.is_empty()
			and audio._next_choice.get(&"crossbow_hit", 0) != impact_choice,
			"The crossbow impact plays and stops the surviving flight voice at the wall")
	wall.queue_free()
	sound.button_pressed = false
	lab.reset_player()
	await ticks(12)

func check_bow_flight(lab: Node3D, menu: OptionButton) -> void:
	var audio = lab.get_node("CombatAudio")
	var sound := lab.get_node("HUD/CombatAudioToggle") as CheckButton
	var group := &"bow_charged_flight"
	var normal_group := &"bow_flight"
	lab.reset_player()
	await ticks(12)
	equip(menu, 6)
	sound.button_pressed = true
	var bow = lab._bow
	var origin := Vector3(18.0, 1.0, 0.0)
	var wall := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(4.0, 2.0, 0.2)
	collider.shape = box
	wall.add_child(collider)
	lab.add_child(wall)
	wall.position = origin + Vector3.BACK * 8.0
	await ticks(2)
	var impacts: Array[Object] = []
	var observe := func(hit: Dictionary, _direction: Vector3, serial: int, _strike: Dictionary):
		if serial == -412:
			impacts.append(hit.collider)
	bow.arrow_impact.connect(observe)

	var before: int = audio._next_choice.get(group, 0)
	var normal_before: int = audio._next_choice.get(normal_group, 0)
	var voices: Dictionary = audio._flight_targets
	check(bow.fire_arrow(origin, Vector3.BACK, -411, origin, false)
		and bow._bolts.size() == 1 and voices.size() == 1,
		"A normal Bow shot gets its own spatial whoosh at launch")
	var normal_bolt := bow._bolts[0].node as Node3D
	var normal_voice := voices.find_key(normal_bolt) as AudioStreamPlayer3D
	var normal_samples: Array = audio._groups.get(normal_group, [])
	check(normal_samples.size() == 2 and normal_voice != null and normal_voice.stream in normal_samples
		and audio._next_choice.get(normal_group, 0) == (normal_before + 1) % 2
		and audio._next_choice.get(group, 0) == before,
		"The regular shot selects its own variation and leaves the charged bank untouched")
	check(bow.fire_arrow(origin + Vector3.RIGHT, Vector3.BACK, -412, origin, true),
		"The flight fixture also launches a charged Bow arrow")
	var samples: Array = audio._groups.get(group, [])
	var voice := voices.find_key(bow._bolts.back().node) as AudioStreamPlayer3D
	check(samples.size() == 4 and voice != null and voice.playing and voice.stream in samples
		and voice != normal_voice and voices.size() == 2 and audio._next_choice.get(group, 0) == (before + 1) % 4,
		"The charged arrow starts its own verified spatial whoosh in the shared flight pool")
	if voice != null:
		var stream := voice.stream
		var bolt := voices[voice] as Node3D
		check(bolt == bow._bolts.back().node and voice.global_position.distance_to(bolt.global_position) < 0.01,
			"The audio source starts on the actual charged arrow")
		await ticks(2)
		equip(menu, 0)
		await ticks(2)
		check(menu.selected == 0 and voice.playing and voice.stream == stream
			and is_instance_valid(bolt) and voices.get(voice) == bolt
			and voice.global_position.distance_to(bolt.global_position) < 0.01,
			"A weapon switch leaves the charged whoosh following its arrow")
		check(normal_voice != null and normal_voice.playing and voices.get(normal_voice) == normal_bolt
			and normal_voice.global_position.distance_to(normal_bolt.global_position) < 0.01,
			"The same switch leaves the regular whoosh following its own arrow")
		for i in 10:
			if not impacts.is_empty():
				break
			await ticks(1)
		check(impacts == [wall] and not voice.playing and not voices.has(voice) and bow._bolts.size() == 1
			and normal_voice != null and normal_voice.playing and voices.get(normal_voice) == normal_bolt,
			"The charged whoosh stops at its wall contact while the regular whoosh remains")
	await ticks(16)
	check(voices.is_empty() and bow._bolts.is_empty(),
		"The regular whoosh ends when its own arrow reaches the wall")

	for charged in [false, true]:
		var flight_group := group if charged else normal_group
		before = audio._next_choice.get(flight_group, 0)
		check(bow.fire_arrow(origin + Vector3.BACK * 8.5, Vector3.BACK, -413, origin, charged)
			and bow._bolts.is_empty() and voices.is_empty() and audio._next_choice.get(flight_group, 0) == before,
			"A shot blocked inside muzzle clearance starts no flight voice")

	for i in 3:
		check(bow.fire_arrow(origin + Vector3.RIGHT * i * 0.2, Vector3.BACK, -420 - i, origin, false),
			"The regular flight saturation fixture launches a bolt")
	check(voices.size() == audio.VOICES_PER_POOL, "Regular shots can use the three shared flight voices")
	var voice_count: int = audio._voices.size()
	check(bow.fire_arrow(origin, Vector3.BACK, -414, origin, true)
		and voices.size() == 3 and audio._voices.size() == voice_count and bow._bolts.size() == 4
		and voices.find_key(bow._bolts.back().node) != null,
		"A charged shot can replace a regular whoosh at the existing voice cap without losing an arrow")
	var charged_bolt := bow._bolts.back().node as Node3D
	check(bow.fire_arrow(origin, Vector3.BACK, -424, origin, false)
		and voices.size() == 3 and voices.find_key(charged_bolt) != null
		and voices.find_key(bow._bolts.back().node) == null,
		"Another regular shot can fly through a full pool without cutting off the charge")
	lab.reset_player()
	check(voices.is_empty() and not audio.is_physics_processing() and bow._bolts.is_empty(),
		"Reset releases both groups of arrows and voices")
	check(bow.fire_arrow(origin, Vector3.BACK, -415, origin, true) and voices.size() == 1,
		"The mute fixture starts one charged flight voice")
	sound.button_pressed = false
	check(voices.is_empty() and not audio.is_physics_processing(),
		"Combat mute stops tracking the charged voice immediately")
	before = audio._next_choice.get(group, 0)
	check(bow.fire_arrow(origin, Vector3.BACK, -416, origin, true)
		and voices.is_empty() and audio._next_choice.get(group, 0) == before,
		"A charge fired while muted does not consume a whoosh sample")
	normal_before = audio._next_choice.get(normal_group, 0)
	check(bow.fire_arrow(origin, Vector3.BACK, -417, origin, false)
		and voices.is_empty() and audio._next_choice.get(normal_group, 0) == normal_before,
		"A regular shot fired while muted does not consume a whoosh sample")
	bow.arrow_impact.disconnect(observe)
	lab.reset_player()
	wall.queue_free()
	await ticks(12)

func switch_cue_is_playing(audio: Node, group: StringName, count: int) -> bool:
	var samples: Array = audio._groups.get(group, [])
	return samples.size() == count and (count == 0 or audio._voices.any(
		func(voice): return voice.playing and voice.stream in samples))

func check_melee_equip_audio(lab: Node3D, menu: OptionButton) -> void:
	var audio := lab.get_node("CombatAudio")
	var sound := lab.get_node("HUD/CombatAudioToggle") as CheckButton
	lab.reset_player()
	await ticks(12)
	equip(menu, 8)
	check(menu.selected == 8 and not audio._groups.has(&"pickaxe_equip")
		and not audio._voices.any(func(voice): return voice.playing),
		"Changing melee tools while muted does not decode or play switch audio")
	for preview: Array in [[8, &"tool_pickaxe_5", 3], [10, &"tool_axe_0", 1]]:
		equip(menu, preview[0])
		check(not audio._groups.has(preview[1]), "%s leaves its combat bank unloaded while muted" % menu.get_item_text(preview[0]))
		var sabre_choice: int = audio._next_choice.get(&"hit", -1)
		sound.button_pressed = true
		check(menu.selected == preview[0] and switch_cue_is_playing(audio, preview[1], preview[2])
			and audio._next_choice.get(&"hit", -1) == sabre_choice,
			"%s previews its own verified sample when combat audio is enabled" % menu.get_item_text(preview[0]))
		var samples: Array = audio._groups.get(preview[1], []).duplicate()
		sound.button_pressed = false
		sound.button_pressed = true
		check(audio._groups.get(preview[1], []) == samples,
			"%s reuses the verified bank on the next audio toggle" % menu.get_item_text(preview[0]))
		sound.button_pressed = false
	equip(menu, 0)
	sound.button_pressed = true
	var fixtures := [[1, &"sword", 1, 1], [2, &"curved_greatsword", 1, 1],
		[4, &"prime_gauntlet", 3, 4], [5, &"cleaver", 1, 1],
		[7, &"gauntlet", 0, 1], [8, &"pickaxe", 3, 3], [9, &"shovel", 1, 1], [10, &"axe", 1, 1]]
	for spec: Array in fixtures:
		var tool: StringName = spec[1]
		equip(menu, spec[0])
		var first_swing := StringName("tool_%s_0" % tool)
		if spec[0] in [5, 7, 8, 9, 10]:
			check(audio._groups.has(first_swing),
				"%s has its verified swing ready on the first audible equip" % tool)
		check(menu.selected == spec[0] and switch_cue_is_playing(audio, &"sabre_unequip", 1)
			and switch_cue_is_playing(audio, StringName(tool + "_equip"), spec[2]),
			"%s commits its verified equip family beside the outgoing Sabre cue" % tool)
		equip(menu, 0)
		check(menu.selected == 0 and switch_cue_is_playing(audio, StringName(tool + "_unequip"), spec[3])
			and switch_cue_is_playing(audio, &"sabre_equip", 1),
			"%s commits its verified unequip family beside the incoming Sabre cue" % tool)
	check(lab.player.drop_for_lab(3.0), "Can enter the rejected weapon switch fixture")
	await ticks(5)
	var choice: Dictionary = audio._next_choice.duplicate()
	equip(menu, 8)
	check(menu.selected == 0 and audio._next_choice == choice,
		"Rejecting a weapon switch while airborne never consumes a sample")
	sound.button_pressed = false
	lab.reset_player()
	await ticks(12)

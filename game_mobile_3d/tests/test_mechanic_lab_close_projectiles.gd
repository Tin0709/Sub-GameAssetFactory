extends SceneTree

const LAB := preload("res://scenes/dev/MechanicLab.tscn")

var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var lab = LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	lab._set_combat_audio(false)
	var picker := lab.get_node("HUD/Weapon") as OptionButton
	var group := lab.get_node("Zombies")
	for slot: int in [lab.Weapon.CROSS_POLLINATOR, lab.Weapon.BOW]:
		lab.reset_player()
		await ticks(12)
		picker.select(slot)
		picker.item_selected.emit(slot)
		var is_bow: bool = slot == lab.Weapon.BOW
		var weapon = lab._bow if is_bow else lab._crossbow
		if not check(weapon != null and lab._equipped_weapon == slot, "The ranged weapon equips"):
			continue

		var count := group.get_child_count()
		if not check(group.spawn(lab.player, Basis.IDENTITY, lab.get_node("CombatEffects")), "The target spawns"):
			continue
		var target = group.get_child(count)
		target.set_physics_process(false)
		target.collision_mask = 0
		target.health = 100
		target.max_health = 100
		var actor = lab.player
		var forward: Vector3 = actor.visual.global_basis.z.slide(Vector3.UP).normalized()
		target.global_position = actor.global_position + forward * 0.45 + Vector3.RIGHT * 0.33
		await ticks(2)

		var hits: Array[Dictionary] = []
		var target_presentations: Array[float] = []
		var launches: Array[Node] = []
		var release_times: Array[float] = []
		var record_hit := func(hit: Dictionary, _direction: Vector3, _serial: int): hits.append(hit)
		var record_presentation := func(_hit: Dictionary, _direction: Vector3, _serial: int):
			target_presentations.append(actor.render_presenter.display_clock)
		var record_launch := func(bolt: Node, _charged: bool): launches.append(bolt)
		var record_release := func(_position: Vector3):
			release_times.append(actor.bow_release_pose_time if is_bow else actor.crossbow_release_pose_time)
		weapon.bolt_impact.connect(record_hit)
		weapon.target_impact_presented.connect(record_presentation)
		weapon.bolt_launched.connect(record_launch)
		weapon.shot_fired.connect(record_release)
		var ammo_before: int = weapon.ammo
		# Hold manual facing without rotating; aim assist would turn a close
		# shot back toward its target after the muzzle has passed it.
		actor._q = true
		actor._c = true
		attack(true)
		await ticks(26 if is_bow else 1)
		attack(false)
		await ticks(36 if is_bow else 50)
		actor._q = false
		actor._c = false
		var name := picker.get_item_text(slot)
		var hit_target: bool = hits.size() == 1 and hits[0].collider == target
		check(hit_target and target.health == (46 if is_bow else 92), "%s hits the close zombie once" % name)
		check(weapon.ammo == ammo_before - 1 and launches.is_empty() and weapon._embedded_arrows.is_empty(),
			"%s spends one shot at the muzzle contact without leaving a flying or embedded arrow" % name)
		var single_sample := release_times.size() == 1 and target_presentations.size() == 1
		var presented: bool = single_sample and target_presentations[0] + 0.000001 >= release_times[0]
		check(hit_target and hits[0].get("defer_feedback", false) and presented,
			"%s presents the muzzle hit on the release clock" % name)
		weapon.shot_fired.disconnect(record_release)

		# A closer wall still owns the first swept contact in the same span.
		lab.reset_player()
		target.health = 100
		target.global_position = Vector3(18.0, 0.0, 1.23)
		var wall := StaticBody3D.new()
		var collision := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(2.0, 2.0, 0.04)
		collision.shape = shape
		wall.add_child(collision)
		wall.position = Vector3(18.0, 1.05, 0.43)
		lab.add_child(wall)
		await ticks(2)
		hits.clear()
		target_presentations.clear()
		launches.clear()
		var origin := Vector3(18.0, 1.05, 1.65)
		var clearance := Vector3(18.0, 1.05, 0.0)
		var release: float = actor.effects.clock
		if is_bow:
			weapon.fire_arrow(origin, Vector3.BACK, 500, clearance, true, release)
		else:
			weapon.fire(origin, Vector3.BACK, 500, clearance, release)
		check(weapon._embedded_arrows.is_empty(), "%s waits for the release pose before embedding" % name)
		await ticks(8)
		check(hits.size() == 1 and hits[0].collider == wall and target.health == 100,
			"%s stops at the wall in front of the zombie" % name)
		check(launches.is_empty() and target_presentations.is_empty() and weapon._trails.is_empty(),
			"%s presents the muzzle obstruction without an in-flight arrow or zombie hit" % name)
		if check(weapon._embedded_arrows.size() == 1, "%s embeds one prop at the muzzle obstruction" % name):
			var arrow: Dictionary = weapon._embedded_arrows[0]
			check(arrow.support_id == wall.get_instance_id()
				and weapon.to_global(arrow.pose.origin).is_equal_approx(hits[0].position),
				"%s anchors the prop at the first swept contact" % name)
			check(arrow.shaft_scale > 0.0 and arrow.shaft_scale < 1.0
				and absf(arrow.shaft_scale * weapon._embedded_shaft_length
					- (Vector3(hits[0].position) - clearance).dot(Vector3.BACK)
					+ weapon.EMBEDDED_MUZZLE_BODY_CLEARANCE) < 0.001,
				"%s keeps the visible shaft in the clearance before the wall" % name)
		if DisplayServer.get_name() != "headless":
			check_draw_bounds(weapon.impact_sparks.multimesh, "%s muzzle sparks" % name)
			check_draw_bounds(weapon._embedded, "%s embedded arrow" % name)
		weapon.bolt_impact.disconnect(record_hit)
		weapon.target_impact_presented.disconnect(record_presentation)
		weapon.bolt_launched.disconnect(record_launch)
		wall.free()
		target.free()

	lab.free()
	print("CLOSE_PROJECTILES failures=", failures)
	quit(0 if failures.is_empty() else 1)

func check_draw_bounds(batch: MultiMesh, label: String) -> void:
	if not check(batch.visible_instance_count > 0, "%s submits geometry" % label):
		return
	var mesh_bounds := batch.mesh.get_aabb()
	for index in batch.visible_instance_count:
		var instance_bounds := batch.get_instance_transform(index) * mesh_bounds
		check(batch.custom_aabb.encloses(instance_bounds), "%s bounds enclose instance %d" % [label, index])


func check(condition: bool, message: String) -> bool:
	if not condition:
		failures.append(message)
		push_error(message)
	return condition

func ticks(count: int) -> void:
	for frame in count:
		await physics_frame

func attack(pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = KEY_E
	event.pressed = pressed
	root.push_input(event, true)

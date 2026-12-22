extends SceneTree
## Requires the private Field Set. Run with --fixed-fps 60 --audio-driver Dummy.
var failures: Array[String] = []
var lab

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	if not ok:
		failures.append(label)
		printerr("FAIL ", label)

func ticks(count: int) -> void:
	for i in count:
		await physics_frame

func exercise(slot: int, running: bool, airborne := false) -> void:
	lab._select_weapon(slot)
	lab.reset_player()
	var player = lab.player
	player.scripted_input = true
	player.requested_direction = Vector2.RIGHT if running else Vector2.ZERO
	player.requested_run = running
	await ticks(15)
	var r = player.rifle
	var label: String = lab.FIELD_SET[slot]
	var v = r.reload_visual
	var source: Mesh = r.mount.mesh
	var split: bool = slot != lab.Weapon.FLINT
	check((v._parts != null) == split, label + " visual selection")
	if v._parts != null:
		var parts = v._parts
		check(parts.body.surface_get_array_index_len(0) + parts.insert.surface_get_array_index_len(0)
			== source.surface_get_array_index_len(0), label + " all original faces")
		check(parts.insert.surface_get_material(0) == source.surface_get_material(0), label + " material")
	r.ammo = 0 if running else r.capacity - 1
	r.begin_reload()
	check(r.reload_time >= 0.0, label + " reload accepted")
	var removed := false
	var replacement := false
	var gap := 0.0
	var jumped := false
	var released := false
	for tick in 360:
		player.requested_jump = airborne and not jumped and v._phase > v.START
		jumped = jumped or player.requested_jump
		await physics_frame
		if airborne and v._drop_age >= 0 and not released:
			released = true
			var grip: Vector3 = player.render_presenter.display_world[v._hand].origin
			var center: Vector3 = v._old.global_transform * v._parts.pivot
			check(player.global_position.y > 1.0, label + " releases in midair")
			check(center.distance_to(grip) < 0.10 + 4.0 * v._drop_age,
				label + " release stays near the displayed grip for elapsed fall time")
		if slot == lab.Weapon.SLATE and tick == 10:
			var age: float = r.reload_time
			r.attack(true)
			player.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
			check(not r.held and not r._pressed and r._burst_left == 0, "focus clears trigger")
			check(age > 0.0 and r.reload_time == age, "focus preserves reload progress")
			player.requested_direction = Vector2.RIGHT if running else Vector2.ZERO
			player.requested_run = running
		if v._old.visible and r.mount.mesh != source:
			removed = true
		if v._new.visible:
			replacement = true
			var hand: Transform3D = player.render_presenter.display_world[v._hand]
			var point: Vector3 = v._new.global_transform * v._parts.pivot
			gap = maxf(gap, point.distance_to(hand.origin))
		if r.reload_time < 0:
			break
	if removed != split or replacement != split or r.ammo != r.capacity:
		print("Reload diagnostic ", label, " running=", running, " age=", r.reload_time,
			" ammo=", r.ammo, " capacity=", r.capacity, " position=", player.global_position,
			" removed=", removed, " replacement=", replacement, " active=", r._selected)
	check(not airborne or released, label + " airborne release observed")
	check(removed == split and replacement == split, label + " old and replacement pieces")
	check(gap < 0.25, label + " follows displayed hand")
	check(r.ammo == r.capacity and r.mount.mesh == source, label + " restore original mesh")
	check(not v._old.visible and not v._new.visible and not v.is_processing(), label + " no leftover props")
	print("RELOAD ", label, " running=", running, " max gap=", gap)
	player.requested_direction = Vector2.ZERO

func check_drop_path() -> void:
	lab._select_weapon(lab.Weapon.COPPER)
	lab.reset_player()
	await ticks(6)
	check(lab._select_arena_layout(3), "step for loose magazine")
	var v = lab.player.rifle.reload_visual
	var source: Transform3D = v._presenter.display_meshes[v._index]
	for hz in [30, 60, 120]:
		# Carry parallel to the floor, first in free space and then into
		# the right face of the step. Tangential ejection must survive.
		for at_wall in [false, true]:
			v.clear()
			check(v._carry_velocity == Vector3.ZERO, "clear releases magazine momentum")
			v._drop_center = Vector3(0.0, 0.8, -3.0 if at_wall else 0.0)
			v._drop_age = 0.0
			v._fall_speed = 1.45
			v._drop_axis = Vector3.BACK
			v._carry_velocity = Vector3.LEFT * 7.0
			for frame in roundi(hz * 0.1):
				v._advance_drop(1.0 / hz)
			var expected_x := -0.21 if at_wall else -7.0 * (1.0 - exp(-0.9)) / 9.0
			var expected_z := -2.855 if at_wall else 0.145
			check(v._drop_center.distance_to(Vector3(expected_x, 0.555, expected_z)) < 0.002,
				"magazine carry at %d Hz wall=%s" % [hz, at_wall])
			if at_wall:
				check(v._carry_velocity.x == 0.0, "wall absorbs inward momentum")
		# The path can enter one face and leave the adjacent one within a
		# single render frame. A slightly later arrival must miss the corner.
		for crosses in [true, false]:
			v.clear()
			# Before leaving Z, drag permits about 9.08 cm of lateral travel.
			v._drop_center = Vector3(-0.126 if crosses else -0.06, 0.8, -1.93)
			v._drop_age = 0.0
			v._fall_speed = 1.45
			v._drop_axis = Vector3.BACK
			v._carry_velocity = Vector3.LEFT * 7.0
			for frame in roundi(hz * 0.1):
				v._advance_drop(1.0 / hz)
			var final_x := -0.21 if crosses else -0.06 - 7.0 * (1.0 - exp(-0.9)) / 9.0
			check(v._drop_center.distance_to(Vector3(final_x, 0.555, -1.785)) < 0.002,
				"corner sweep at %d Hz crosses=%s reached %s" % [hz, crosses, v._drop_center])
		for sample in [
			[Vector3(-2, 1.7, -3), Vector3.RIGHT, Vector3(-1.565, 1.09, -3)],
			# Leave the top after 0.225 s. Only the last 75 ms are free fall.
			[Vector3(-0.53625, 1.7, -3), Vector3.RIGHT, Vector3(-0.10125, 1.03375, -3)],
			[Vector3(-0.53625, 1.09, -3), Vector3.RIGHT, Vector3(-0.10125, 1.03375, -3)],
			[Vector3(-2, 1.7, -2.23625), Vector3.BACK, Vector3(-2, 1.03375, -1.80125)],
			[Vector3(-2, 1.7, -3.76375), Vector3.FORWARD, Vector3(-2, 1.03375, -4.19875)],
			[Vector3(-0.42, 1.7, -3), Vector3.RIGHT, Vector3(0.015, 0.365, -3)],
			[Vector3(-3.5, 1.7, -4.2), Vector3.LEFT, Vector3(-3.66, 0.365, -4.2)],
			[Vector3(-3.71, 1.7, -4.2), Vector3.LEFT, Vector3(-3.66, 0.365, -4.2)],
			[Vector3(-2, 1.06, -3), Vector3.RIGHT, Vector3(-1.565, 1.09, -3)],
			[Vector3(0.075, 1.7, -3), Vector3.LEFT, Vector3(-0.21, 0.365, -3)],
			[Vector3(0.035, 1.7, -3), Vector3.LEFT, Vector3(-0.4, 1.09, -3)],
			[Vector3(0, 1.7, 0), Vector3.RIGHT, Vector3(0.435, 0.365, 0)],
		]:
			v.clear()
			var start: Vector3 = sample[0]
			var heading: Vector3 = sample[1]
			var axes := Basis(Vector3.UP, atan2(-heading.z, heading.x))
			v._old.global_transform = Transform3D(axes, start - axes * v._parts.pivot)
			v._old.show()
			v._previous = 0.48
			v._phase = 0.48
			for i in roundi(hz * 0.3):
				# Turn the mounted gun away immediately after detachment.
				v._presenter.display_meshes[v._index] = Transform3D(axes if i == 0 else axes.rotated(Vector3.UP, PI), Vector3.ZERO)
				v._process(1.0 / hz)
			var point: Vector3 = v._old.global_transform * v._parts.pivot
			check(point.distance_to(sample[2]) < 0.002, "drop at %d Hz from %s reached %s" % [hz, start, point])
	v.clear()
	v._presenter.display_meshes[v._index] = source
	lab._select_arena_layout(0)

func run() -> void:
	lab = preload("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	await ticks(25)
	lab._set_combat_audio(false)
	for slot: int in lab.FIELD_SET:
		await exercise(slot, false)
		await exercise(slot, true)
		if slot != lab.Weapon.FLINT:
			await exercise(slot, true, true)
	await check_drop_path()
	for interrupt in ["reset", "switch", "defeat"]:
		lab._select_weapon(lab.Weapon.COPPER)
		lab.reset_player()
		await ticks(15)
		var r = lab.player.rifle
		var v = r.reload_visual
		var source: Mesh = r.mount.mesh
		r.ammo -= 1
		r.begin_reload()
		await ticks(59)
		check(v._new.visible and v._old.visible, "interrupt during exchange")
		var progress: float = r.reload_time
		lab.player.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
		check(v._new.visible and v._old.visible and r.reload_time == progress, "focus during exchange")
		if interrupt == "defeat":
			lab._on_player_hit(100)
		elif interrupt == "reset":
			lab.reset_player()
		else:
			lab._select_weapon(lab.Weapon.SABRE)
		await ticks(3)
		check(not v.is_processing() and not v._new.visible and not v._old.visible
			and r.mount.mesh == source and r.reload_time < 0.0, interrupt + " restores visuals")
	lab.free()
	print("RELOAD_VISUAL failures=", failures)
	quit(0 if failures.is_empty() else 1)

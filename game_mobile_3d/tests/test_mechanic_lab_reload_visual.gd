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

func exercise(slot: int, running: bool) -> void:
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
	var removed := false
	var replacement := false
	var gap := 0.0
	for tick in 360:
		await physics_frame
		if v._old.visible and r.mount.mesh != source:
			removed = true
		if v._new.visible:
			replacement = true
			var hand: Transform3D = player.render_presenter.display_world[v._hand]
			var point: Vector3 = v._new.global_transform * v._parts.pivot
			gap = maxf(gap, point.distance_to(hand.origin))
		if r.reload_time < 0:
			break
	check(removed == split and replacement == split, label + " old and replacement pieces")
	check(gap < 0.25, label + " follows displayed hand")
	check(r.ammo == r.capacity and r.mount.mesh == source, label + " restore original mesh")
	check(not v._old.visible and not v._new.visible and not v.is_processing(), label + " no leftover props")
	print("RELOAD ", label, " running=", running, " max gap=", gap)
	player.requested_direction = Vector2.ZERO

func run() -> void:
	lab = preload("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	await ticks(25)
	lab._set_combat_audio(false)
	for slot: int in lab.FIELD_SET:
		await exercise(slot, false)
		await exercise(slot, true)
	for reset in [true, false]:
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
		if reset:
			lab.reset_player()
		else:
			lab._select_weapon(lab.Weapon.SABRE)
		await ticks(3)
		check(not v.is_processing() and not v._new.visible and not v._old.visible
			and r.mount.mesh == source, "interruption restores visuals")
	lab.free()
	print("RELOAD_VISUAL failures=", failures)
	quit(0 if failures.is_empty() else 1)

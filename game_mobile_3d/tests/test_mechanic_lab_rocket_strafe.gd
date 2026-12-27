extends SceneTree

## Keep the launcher pointed ahead while feet follow lateral movement.
## Run with --headless --audio-driver Dummy --fixed-fps 60.
var failures: Array[String] = []

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var lab = load("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	lab._set_combat_audio(false)
	var p = lab.player
	p.scripted_input = true
	for i in 15:
		await physics_frame
	var menu := lab.get_node("HUD/Weapon") as OptionButton
	menu.select(lab.Weapon.ROCKET_JUMPER)
	menu.item_selected.emit(lab.Weapon.ROCKET_JUMPER)
	var r = lab._rifle
	for j in 4:
		var release := j >= 2
		var running := j % 2 == 0
		var low := INF
		var high := -INF
		var across := 0.0
		var peak := 0.0
		var previous := Vector3.ZERO
		var contacts := [false, false]
		var samples := 0
		var fired := false
		var furthest := 0.0
		var turned := false
		lab.reset_player()
		p.scripted_input = true
		p.visual.rotation.y = 0.0
		p.hybrid_motion.facing.reset(0.0)
		p._q = true
		p._c = true
		p.requested_run = running
		p.requested_direction = Vector2.RIGHT
		for tick in 202:
			if tick in [38, 42]:
				p.attack(tick == 38)
			if release and tick in [93, 135]:
				p._q = tick == 135
				p._c = p._q
			if tick == 114:
				p.requested_direction = Vector2.LEFT
			await physics_frame
			var feet: Array = p.direction_adapter.observe_soles(p.position.y, true)
			var span: Vector3 = feet[0].center - feet[1].center
			if r.action == "fire":
				fired = true
			if r.action != "reload":
				continue
			if samples > 0:
				peak = maxf(peak, previous.distance_to(span))
			previous = span
			samples += 1
			low = minf(low, span.x)
			high = maxf(high, span.x)
			across = maxf(across, absf(span.z))
			furthest = maxf(furthest, p.global_position.x)
			turned = turned or absf(p.visual.rotation.y) > 1.0
			for side in 2:
				if p.foot_placement.last.contacts[side]:
					contacts[side] = true
		var label := "run=%s release=%s" % [running, release]
		print("ROCKET_STRAFE ", label, " samples=", samples, " span=", high-low,
			" across=", across, " peak=", peak, " contacts=", contacts)
		if not fired or samples < 90 or r.ammo != 1 or furthest - p.global_position.x < 1.0:
			failures.append("Incomplete moving shot and reload " + label)
		if not contacts[0] or not contacts[1] or high-low < (1.8 if running else 1.35):
			failures.append("Incomplete lateral stride " + label)
		if turned != release or across > 0.36 or peak > 0.46:
			failures.append("Heading or reversal discontinuity " + label)
		p.requested_direction = Vector2.ZERO
		p._q = false
		p._c = false
		for i in 25:
			await physics_frame
	print("ROCKET_STRAFE failures=", failures)
	lab.free()
	quit(int(not failures.is_empty()))

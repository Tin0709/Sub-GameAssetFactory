extends SceneTree
## Run with --headless --audio-driver Dummy --fixed-fps 60
## A single isolated riser on the real arena floor. The same capsule, movement,
## weapon and animation graph run on both sides of the lip.
const B := preload("res://scenes/dev/map_and_gameplay/basin.gd").B
var player
var ledge := StaticBody3D.new()
var failures := 0
var cases := 0

func _initialize() -> void:
	run.call_deferred()

func ticks(count: int) -> void:
	for i in count:
		await physics_frame

func place(height: float, up: bool, fast: bool) -> void:
	ledge.position.y = height - 0.5
	player._reset_map_actor_at(Vector3(-1.5 if up else 1.0, 0.003 if up else height + 0.003, 0), 0.0)
	player.scripted_input = true
	player.requested_run = fast
	player.requested_direction = Vector2.ZERO
	await ticks(8)
	player.requested_direction = Vector2.RIGHT if up else Vector2.LEFT

func cross_step(height: float, up: bool, fast: bool, hz: int) -> void:
	await place(height, up, fast)
	var air := 0
	var unsupported := 0
	var peak_speed_y := 0.0
	var previous: Vector3 = player.position
	var min_run := INF
	var bad_gravity := false
	var previous_vy := 0.0
	for i in ceili((0.65 if fast else 1.4) * hz):
		await physics_frame
		if player.active_clip.begins_with("Jump") or not player._grounded:
			air += 1
		if not up and player.smooth_step_active and not player.is_on_floor():
			if unsupported > 0 and absf(player.velocity.y - previous_vy + 60.0 / hz) > 0.01:
				bad_gravity = true
			previous_vy = player.velocity.y
			unsupported += 1
		if player.smooth_step_active:
			min_run = minf(min_run, player.current_speed)
		peak_speed_y = maxf(peak_speed_y, absf(player.position.y - previous.y) * hz)
		previous = player.position
	var reached: bool = player.is_on_floor() and absf(previous.y - (height if up else 0.0)) < 0.015
	var ok := reached and air == 0 and (previous.x > 0.4 if up else previous.x < -0.4)
	if height > 1.002:
		ok = previous.x < 0.0 and absf(previous.y) < 0.015 and (air == 0 if up else air > 0)
	elif up:
		ok = ok and peak_speed_y < 8.5
		if fast and is_equal_approx(height, B):
			ok = ok and min_run > 2.5 and is_finite(min_run)
	elif height >= B:
		ok = ok and not bad_gravity and absf(unsupported / float(hz) - sqrt(2.0 * height / 60.0)) < 2.0 / hz + 0.015
	cases += 1
	if not ok:
		failures += 1
		push_error("FAIL %dHz h=%.3f up=%s fast=%s end=%s air=%d descent=%d vertical=%.2f min=%.2f gravity_error=%s" %
			[hz, height, up, fast, previous, air, unsupported, peak_speed_y, min_run, bad_gravity])

func interrupt_rise(reverse: bool, hz: int) -> void:
	await place(B, true, true)
	for i in hz:
		await physics_frame
		if player.position.y > 0.28:
			break
	var ok: bool = player.smooth_step_active
	player.requested_direction = Vector2.LEFT if reverse else Vector2.ZERO
	for i in ceili(hz * 0.45):
		await physics_frame
		ok = ok and player._grounded and not player.active_clip.begins_with("Jump")
	cases += 1
	if not ok or not player.is_on_floor() or player.position.y > 0.01:
		failures += 1
		push_error("FAIL interrupted climb %dHz reverse=%s end=%s" % [hz, reverse, player.position])

func corner_pass(origin: Vector2, heading: Vector2, fast: bool, hz: int, height: float) -> void:
	player._reset_map_actor_at(Vector3(origin.x, 0.003, origin.y), 0.0)
	player.scripted_input = true
	player.requested_run = fast
	await ticks(6)
	player.requested_direction = heading
	var ok := true
	var previous: Vector3 = player.position
	var frozen := 0
	for i in ceili(hz * (0.64 if fast else 1.65)):
		await physics_frame
		frozen = frozen + 1 if player.position.distance_to(previous) < 0.001 else 0
		ok = ok and frozen < 3 and not player.active_clip.begins_with("Jump")
		previous = player.position
	cases += 1
	var travel := Vector2(previous.x, previous.z) - origin
	if not ok or travel.dot(heading) < 2.1 or absf(previous.y - height) > 0.025:
		failures += 1
		push_error("FAIL corner %dHz from=%s dir=%s fast=%s end=%s" % [hz, origin, heading, fast, previous])

func run() -> void:
	var lab = load("res://scenes/dev/map_and_gameplay/MapAndGameplay.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	lab._set_combat_audio(false)
	player = lab.player
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(6, 1, 6)
	collision.shape = box
	ledge.add_child(collision)
	ledge.position = Vector3(3, -0.5, 0)
	lab.add_child(ledge)
	await ticks(20)
	var original_hz := Engine.physics_ticks_per_second
	for hz in [30, 60, 120]:
		Engine.physics_ticks_per_second = hz
		for height in [B * 0.25, B * 0.5, B * 0.75, B, 1.0, 1.2]:
			for fast in [true, false]:
				for up in [true, false]:
					await cross_step(height, up, fast, hz)
		await interrupt_rise(true, hz)
		await interrupt_rise(false, hz)
		# Put the convex corner at the origin and approach the very tip,
		# just inside the face, and diagonally through the shared vertex.
		for height in [B * 0.5, B]:
			ledge.position = Vector3(3, height - 0.5, 3)
			for fast in [true, false]:
				for offset in [0.0, 0.12]:
					await corner_pass(Vector2(-1.7, offset), Vector2.RIGHT, fast, hz, height)
				var diagonal := Vector2.ONE.normalized()
				await corner_pass(-diagonal * 1.7, diagonal, fast, hz, height)
		ledge.position.z = 0
	Engine.physics_ticks_per_second = original_hz
	lab.queue_free()
	await ticks(5)
	print("PINE_STEPS cases=", cases, " failures=", failures)
	quit(1 if failures else 0)

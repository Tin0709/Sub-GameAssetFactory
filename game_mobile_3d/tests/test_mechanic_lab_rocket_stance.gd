extends SceneTree
## Run with --headless --audio-driver Dummy --fixed-fps 60.
## Measure the actual sole vertices after ground placement, not the ankle pivots.
var failures: Array[String] = []

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var lab = load("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	lab._set_combat_audio(false)
	var player = lab.player
	player.scripted_input = true
	for i in 15:
		await physics_frame
	var menu := lab.get_node("HUD/Weapon") as OptionButton
	menu.select(lab.Weapon.ROCKET_JUMPER)
	menu.item_selected.emit(lab.Weapon.ROCKET_JUMPER)
	var rifle = lab._rifle
	var last: Array[Vector3] = []
	var drift := Vector2.ZERO
	var max_height := 0.0
	var modes := {}
	var planted := [false, false]
	var start := Vector3.ZERO
	for tick in 420:
		match tick:
			40:
				player.requested_run = false
				player.requested_direction = Vector2.DOWN
			105:
				player.requested_run = true
			193:
				player.requested_direction = Vector2.ZERO
			213, 392:
				player._q = tick == 213
				player._c = player._q
			254, 258:
				player.attack(tick == 254)
		await physics_frame
		var feet: Array = player.direction_adapter.observe_soles(player.position.y, true)
		modes[rifle.motion._mode] = true
		if tick >= 115 and tick < 193:
			for side in 2:
				if player.foot_placement.last.contacts[side]:
					planted[side] = true
		# Allow the last swing to land before measuring the stationary cycle.
		if tick < 205:
			continue
		if tick == 205:
			start = player.global_position
			for foot in feet:
				last.append(foot.center)
		for side in 2:
			var center: Vector3 = feet[side].center
			drift[side] += (center - last[side]).slide(Vector3.UP).length()
			max_height = maxf(max_height, absf(feet[side].height))
			last[side] = center
	for mode in ["walk/", "run/", "idle/", "idle/aim", "idle/fire", "idle/reload"]:
		if not modes.has(mode):
			failures.append("Missing " + mode)
	if not planted[0] or not planted[1] or start.z < 5.0:
		failures.append("Both feet must support the run before stopping")
	if player.global_position.distance_to(start) > 0.002 or rifle.shots != 1 or rifle.ammo != 1:
		failures.append("Expected a complete stationary shot and reload")
	if max_height > 0.005 or drift.x > 0.01 or drift.y > 0.01:
		failures.append("Foot drift while braced")
	print("ROCKET_STANCE drift_m=", drift, " ground_error_m=", max_height, " failures=", failures)
	lab.free()
	quit(0 if failures.is_empty() else 1)

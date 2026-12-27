extends SceneTree
## --headless --audio-driver Dummy --fixed-fps 60 --script res://tests/benchmark_mechanic_lab_rocket_crowd.gd -- 0.98
## Compare 0.82, 0.89, 0.98 and 1.07 m in separate runs. Measure every
## physics tick, including both ticks of a 30 FPS frame. Append --pursuit to
## compare melee timing through tick 280 with a high-HP target.

const COUNT := 100
const WINDOW := 75
var actors := []
var positions := {}
var steps := {}
var last_reverse := {}
var reverse_runs := {}
var longest_run := 0
var samples := 0
var pauses := 0
var turns := 0
var reversals := 0
var consecutive := 0
var worst := 0.0
var advance := 0.0
var variation := 0.0

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var args := OS.get_cmdline_user_args()
	var spacing := args[0].to_float() if args.size() else 0.98
	if spacing not in [0.82, 0.89, 0.98, 1.07] or Engine.physics_ticks_per_second != 60:
		push_error("Use spacing 0.82, 0.89, 0.98 or 1.07 with 60 Hz physics")
		quit(2)
		return
	seed(1234)
	var lab = load("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	lab._set_combat_audio(false)
	var player = lab.player
	player.scripted_input = true
	for i in 15:
		await physics_frame
	var slot = lab.Weapon.ROCKET_JUMPER
	var menu := lab.get_node("HUD/Weapon") as OptionButton
	menu.select(slot)
	menu.item_selected.emit(slot)
	var view := Camera3D.new()
	view.projection = Camera3D.PROJECTION_ORTHOGONAL
	view.size = 16.0
	lab.add_child(view)
	view.current = true
	lab.showcase.set_hour(12.0)
	player._q = true
	player._c = true
	for i in 24:
		await physics_frame
	var group = lab.get_node("Zombies")
	group._load_baby_assets()
	group.prepare_mossy_wave()
	group.corpse_lifetime = 5.0
	var base: Vector3 = player.global_position
	var center := base + Vector3(0, 0.7, 6.3)
	view.look_at_from_position(center + Vector3(-4, 13, -9), center, Vector3.UP)
	for i in COUNT:
		var pos := base + Vector3((i % 11 - 5) * spacing, 0, 8.0 + floori(i / 11.0) * 0.98)
		group._spawn_at(pos, base, player, lab.get_node("CombatEffects"), true,
			i % 9 == 0, i % 5 == 2 and i % 9 != 0)
		var actor = group.get_child(-1)
		actors.append(actor)
		actor._play_loop(actor.IDLE)
		actor.investigate_shot(base, Engine.get_physics_frames())
	var pursuit := args.has("--pursuit")
	var attacks: Array[int] = []
	var epoch := Engine.get_physics_frames()
	if pursuit:
		lab.player_health = 10000
		group.player_hit.connect(func(_amount: float):
			attacks.append(Engine.get_physics_frames() - epoch))
	var impact := -1
	var in_view := 0
	var peak := 0
	var hits := 0
	var dead := 0
	var duplicates := 0
	var tick := 0
	while tick < 180:
		if tick == 55:
			player.attack(true)
		if tick == 58:
			player.attack(false)
		await physics_frame
		if impact < 0 and lab._rifle.rocket.detonated:
			impact = tick
			for actor in actors:
				if actor.is_visible_in_tree() and view.is_position_in_frustum(actor.combat_center()):
					in_view += 1
		if impact >= 0:
			peak = maxi(peak, sample_motion(tick, base))
			if tick == impact + WINDOW:
				break
		tick += 1
	for actor in actors:
		hits += int(actor._hit_index > 0)
		duplicates += int(actor._hit_index > 1)
		dead += int(actor.health <= 0)
	var passed := impact >= 55 and tick == impact + WINDOW and in_view == COUNT \
		and hits > dead and dead > 0 and peak == dead and duplicates == 0 \
		and samples == (COUNT - hits) * WINDOW and advance > 0.0
	if pursuit:
		# Freeze the impact metrics above. Keep the very same live actors
		# moving so the front line's actual hits can be compared separately.
		while tick < 280:
			await physics_frame
			tick += 1
		var close := 0
		for actor in actors:
			if actor.health > 0 and actor.global_position.distance_to(player.global_position) < 3.0:
				close += 1
		print("PURSUIT ", JSON.stringify({"attack_ticks": attacks, "within_3m": close,
			"damage": 10000 - lab.player_health}))
		passed = passed and not attacks.is_empty() and close > 0 and lab.player_health < 10000
	print("ROCKET_CROWD ", JSON.stringify({"spacing": spacing, "impact": impact,
		"in_view": in_view, "hits": hits, "dead": dead, "peak_ragdolls": peak,
		"duplicates": duplicates, "samples": samples, "slow_steps": pauses,
		"turns": turns, "reversals": reversals, "consecutive": consecutive,
		"longest_run": longest_run, "max_retrace_m": worst, "approach_m": advance, "step_variation_m": variation,
		"passed": passed}))
	lab.free()
	quit(0 if passed else 1)

func sample_motion(tick: int, base: Vector3) -> int:
	var active := 0
	for actor in actors:
		active += int(actor.ragdoll.running)
		# Exclude intentional knockback, including survivors.
		if actor._hit_index > 0 or actor.health <= 0:
			continue
		var point: Vector3 = (actor.global_position - base).slide(Vector3.UP)
		if positions.has(actor):
			var prev: Vector3 = positions[actor]
			var step := point - prev
			samples += 1
			advance += prev.length() - point.length()
			pauses += int(step.length() < 0.1 / 60.0)
			if steps.has(actor):
				var prior: Vector3 = steps[actor]
				var dot := prior.dot(step)
				var product := prior.length() * step.length()
				variation += (step - prior).length()
				# Ignore tiny adjustments. Separate oblique turns from near reversals.
				if dot < -0.005 * 0.005:
					turns += 1
					if dot < -0.7 * product:
						reversals += 1
						var repeated: bool = last_reverse.get(actor, -1) == tick - 1
						consecutive += int(repeated)
						var run_size: int = reverse_runs[actor] + 1 if repeated else 1
						reverse_runs[actor] = run_size
						longest_run = maxi(longest_run, run_size)
						last_reverse[actor] = tick
						worst = maxf(worst, minf(step.length(), prior.length()))
			steps[actor] = step
		positions[actor] = point
	return active

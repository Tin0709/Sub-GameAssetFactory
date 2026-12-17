extends "res://tests/test_mechanic_lab_zombie_detour.gd"
## Headless CPU probe. --fixed-fps 60 --audio-driver Dummy -s <this file> -- --population=100
## Counts AI work during four seconds under pressure, excluding setup and overlap audits.
## Descent and detour are subsets of steering. No GPU or phone FPS inference.
## --registered uses the Lab fixture whitelist. By default extra walls force native queries.
## --wide packs up to 100 inside normal sight range and audits simultaneous visible pursuit.
## actor_us sums the timed zombie physics callbacks, including AI and instrumentation.
## It excludes group work, engine steps outside those callbacks, camera audits and rendering.

class Probe extends "res://tests/mechanic_lab_profiled_zombie.gd":
	static var actor_us := 0
	static var actor_ticks := 0
	static var deferred_walks := 0
	static var descent_us := 0
	static var searches := 0
	static var routes := 0
	static var sight_rays := 0
	static var tracking := 0
	static var sampling_sight := false

	func _physics_process(delta: float) -> void:
		var start := Time.get_ticks_usec()
		super._physics_process(delta)
		actor_us += Time.get_ticks_usec() - start
		actor_ticks += 1
		deferred_walks += int(_skipped_blocked_step)

	func _update_target_sight(delta: float, sample_ai: bool, position_now: Vector3, current_clip: StringName) -> void:
		sampling_sight = true
		super._update_target_sight(delta, sample_ai, position_now, current_clip)
		sampling_sight = false
		tracking += int(_target_aggressive)

	func _sight_ray_clear(origin: Vector3, end: Vector3) -> bool:
		sight_rays += int(sampling_sight)
		return super._sight_ray_clear(origin, end)

	func _find_step_down(point: Vector3, retry: bool) -> Vector3:
		var start := Time.get_ticks_usec()
		var result := super._find_step_down(point, retry)
		descent_us += Time.get_ticks_usec() - start
		searches += 1
		routes += int(result.is_finite())
		return result

func run() -> void:
	var population := 100
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--population="):
			population = int(arg.trim_prefix("--population="))
	if population < 1 or population > 200 or ("--wide" in OS.get_cmdline_user_args() and population > 100):
		quit(2)
		return
	Engine.physics_ticks_per_second = 60
	for gate in [false, true]:
		await measure(population, gate)
	print("LEDGE_BENCH failures=", failures)
	quit(int(not failures.is_empty()))

func stats(samples: Array) -> Array:
	samples.sort()
	return [samples.reduce(func(a, b): return a + b, 0) / float(samples.size()),
		samples[ceili(samples.size() * 0.95) - 1], samples.back()]

func measure(count: int, gate: bool) -> void:
	var lab := LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	lab._set_combat_audio(false)
	lab.player_health = 10000
	var player = lab.player
	player.scripted_input = true
	var wide := "--wide" in OS.get_cmdline_user_args()
	var columns := 15 if wide else 10
	var depth := maxf(14.0, 5.0 + floori((count - 1) / float(columns)) * 0.92)
	var walls: Array[Node] = [add_wall(lab, Vector3(0, 1, -depth * 0.5), Vector3(columns + 2, 2, depth), 0.0)]
	if wide:
		lab.camera.size = 30.0
	if gate:
		walls.append(add_wall(lab, Vector3(0.78, 0.7, 0.6), Vector3(0.4, 1.4, 1.2), 0.0))
	player._reset_map_actor_at(Vector3(0, 2.01, -1.8))
	var group := lab.get_node("Zombies")
	var registered := "--registered" in OS.get_cmdline_user_args()
	if registered:
		var bounds: Array[AABB] = []
		for wall in walls:
			var size: Vector3 = wall.get_child(0).shape.size
			bounds.append(AABB(wall.global_position - size * 0.5, size))
		group.set_lab_spawn_obstacles(bounds, walls)
	group.actor_script = Probe
	group.set_actions_stuff_animation(true)
	group._skin_rng.seed = 32
	for i in count:
		if not group.spawn(player, Basis.IDENTITY, lab.get_node("CombatEffects"), true, i % 3 == 0, i % 3 == 2):
			failures.append("Spawn failed at %d" % i)
			lab.free()
			return
		var actor := group.get_child(i) as Probe
		var row := floori(i / float(columns))
		var width := mini(count - row * columns, columns) if wide else mini(count, columns)
		var column := i % columns - (width - 1) * 0.5
		actor.position = Vector3(column * 0.92, 2.01, (-3.2 if wide else -4.3) - row * 0.92)
	for frame in 180:
		await physics_frame
		if (wide and frame >= 30) or (not wide and group.get_child(0)._target_aggressive):
			break
	Probe.reset_phase()
	Probe.actor_ticks = 0
	Probe.deferred_walks = 0
	Probe.searches = 0
	Probe.routes = 0
	Probe.sight_rays = 0
	var peak_tracking := 0
	var full_ticks := 0
	var peak_in_view := 0
	var full_ai := []
	var full_actor := []
	var streak := 0
	var longest := 0
	var initial_attacks := PackedInt32Array()
	var actors := group.get_children()
	for actor in actors:
		initial_attacks.append(actor.telegraph_serial)
	var initial_health: float = lab.player_health
	var data := {"ai": [], "sight": [], "steering": [], "detour": [], "descent": []}
	data.actor = []
	data.outside_ai = []
	var dropped := false
	player.requested_direction = Vector2.DOWN
	player.requested_run = true
	for frame in 240:
		Probe.reset_tick()
		Probe.actor_us = 0
		Probe.tracking = 0
		Probe.descent_us = 0
		await physics_frame
		peak_tracking = maxi(peak_tracking, Probe.tracking)
		var full := false
		if wide and Probe.tracking == count:
			var in_view := 0
			for actor in actors:
				if actor.is_visible_in_tree() and lab.camera.is_position_in_frustum(actor.combat_center()):
					in_view += 1
			peak_in_view = maxi(peak_in_view, in_view)
			full = in_view == count
		if full:
			full_ticks += 1
			streak += 1
			longest = maxi(longest, streak)
			full_ai.append(Probe.sight_us + Probe.steering_us)
			full_actor.append(Probe.actor_us)
		else:
			streak = 0
		data.ai.append(Probe.sight_us + Probe.steering_us)
		data.actor.append(Probe.actor_us)
		data.outside_ai.append(Probe.actor_us - Probe.sight_us - Probe.steering_us)
		data.sight.append(Probe.sight_us)
		data.steering.append(Probe.steering_us)
		data.detour.append(Probe.detour_us)
		data.descent.append(Probe.descent_us)
		dropped = dropped or player.position.y < 0.01
		if dropped:
			player.requested_direction = Vector2.UP
		elif player.position.z > 0.36:
			player.requested_direction = Vector2.ZERO
	if not dropped or peak_tracking == 0 or Probe.sight_samples != count * 240 or group.get_child_count() != count:
		failures.append("Incomplete workload")
	if Probe.actor_ticks != count * 240 or data.outside_ai.min() < 0:
		failures.append("Actor and AI measurements must cover the same physics callbacks")
	var attackers := 0
	var swings := 0
	for i in actors.size():
		var started: int = actors[i].telegraph_serial - initial_attacks[i]
		attackers += int(started > 0)
		swings += started
	if wide and count == 100 and (longest < 60 or attackers == 0 or lab.player_health >= initial_health):
		failures.append("Expected sustained full pursuit and combat in the 100-zombie case")
	if wide:
		print("WIDE gate=", gate, " peak_in_view_tracking=", peak_in_view, " full_ticks=", full_ticks,
			" longest_ticks=", longest, " full_ai_mean_p95_max_us=", stats(full_ai) if full_ticks else [],
			" full_actor_mean_p95_max_us=", stats(full_actor) if full_ticks else [])
	for key in data:
		data[key] = stats(data[key])
	print("LEDGE_CPU n=", count, " gate=", gate, " searches=", Probe.searches,
		" actor_ticks=", Probe.actor_ticks, " deferred_walks=", Probe.deferred_walks,
		" registered=", registered, " sight_rays=", Probe.sight_rays, " peak_tracking=", peak_tracking,
		" routes=", Probe.routes, " attackers=", attackers, " swings=", swings, " damage=", initial_health - lab.player_health,
		" mean_p95_max_us=", JSON.stringify(data))
	lab.free()

extends SceneTree
## --headless --audio-driver Dummy --fixed-fps 60 --script res://tests/benchmark_mechanic_lab_rocket_crowd.gd -- 0.98
## Compare 0.82, 0.89, 0.98 and 1.07 m in separate runs. Measure every
## physics tick, including both ticks of a 30 FPS frame. Append --pursuit to
## compare melee timing through tick 280 with a high-HP target.
## --picker opens the real weapon menu for 24 ticks before selecting. Use Mobile, fixed 60 FPS.
## --render-cost adds viewport measurements. Use Mobile, fixed 60 FPS, vsync off.
## --timing reports elapsed microseconds. Use fixed 60 FPS to avoid batching.

## --zoom-out starts at 16 and widens during the pop. Implies --labels.
## --zoom-in starts at maximum distance and closes to minimum at 640x360.
## --labels uses the gameplay camera. Run at 960x540, fixed 60 FPS, spacing 0.98.
## --mossy uses a fixed shuffle of all five Mossy skins. --fragile starts
## every target at 1 HP to stress simultaneous kills without altering blast range.
## --md2 selects the native gait. --stride checks phase while feet are pinned.
const COUNT := 100
## --fixtures puts the player against the jump wall with all obstacles enabled.
## --peer-shift compares physics and displayed endpoints on the same ticks.
## --batch-audit requires Mobile, fixed 30 FPS, -- 0.98 --fixtures --md2.
## --contact-audit checks the whole pursuit at 960x540 Mobile, fixed 60 FPS, -- 0.98 --zoom-out.
## --mixed-audit checks alternating one/two-tick draws with the same setup at fixed 40 FPS.
## --screen-motion tracks visible roots, including survivors, through pursuit.
## Mobile, spacing 0.98, --zoom-in or --zoom-out, fixed 30/40/60 FPS.
var screen_motion := false
var screen_history := {}
var screen_samples := [0, 0]
var screen_peak := [0.0, 0.0]
var screen_pairs := [0, 0]
var screen_reversals := [0, 0]
var screen_actors := [{}, {}]
var batch_draws := 0
var last_draw_tick := -1
var single_draws := 0
var double_draws := 0
var redundant_offsets := 0
var audit_shift := false
var rendered_offsets := 0
var draw_history := [{}, {}]
var draw_reversals := [0, 0]
var draw_pairs := [0, 0]
var draw_retrace := [0.0, 0.0]
var draw_variation := [0.0, 0.0]
var draw_started := false
var mistimed_offsets := 0
var displayed_positions := {}
var displayed_steps := {}
var displayed_last := {}
var displayed_turns := 0
var displayed_pairs := 0
var max_shift := 0.0
var audit_stride := false
var phases := {}
var pinned := 0
var drifting := 0
var max_hold := 0
var deferred := 0
var free_steps := 0
var stalled_free := 0
var clips := {}
const WINDOW := 75
# Real elapsed time between physics callbacks. Excludes this script's
# motion audit. Includes any intervening render frames and engine waits.
var timings := PackedInt64Array()

# Timestamps can arrive several frames late. Summarize a window around
# detonation rather than attributing a GPU reading to one physics tick.
var render_rows: Array[Array] = []
var render_hit := -1
var last_draw_us := 0

func record_draw(rocket, viewport: RID) -> void:
	var now := Time.get_ticks_usec()
	if render_hit < 0 and rocket.detonated:
		render_hit = render_rows.size()
	render_rows.append([now - last_draw_us,
		RenderingServer.viewport_get_measured_render_time_cpu(viewport),
		RenderingServer.viewport_get_measured_render_time_gpu(viewport),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW)),
		int(Performance.get_monitor(Performance.MEMORY_STATIC)),
		int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)),
		rocket.mm.visible_instance_count, rocket.stream.visible_instance_count])
	last_draw_us = now

func render_window(first: int, end: int) -> Dictionary:
	var report := {"frames": end - first}
	var keys := ["draw_interval_us", "viewport_cpu_ms", "viewport_gpu_ms", "draws",
		"pipelines", "static_bytes", "video_bytes", "blast_instances", "trail_instances"]
	for i in keys.size():
		var values := PackedFloat64Array()
		for j in range(first, end):
			values.append(render_rows[j][i])
		if keys[i] == "pipelines":
			report["new_draw_pipelines"] = values[-1] - render_rows[first - 1][i]
			continue
		values.sort()
		report[keys[i]] = [values[values.size() / 2], values[ceili(values.size() * 0.95) - 1], values[-1]]
	return report

func time_window(first: int, end: int) -> Dictionary:
	var times := timings.slice(first, end)
	times.sort()
	return {"ticks": times.size(), "median_us": times[times.size() / 2],
		"p95_us": times[ceili(times.size() * 0.95) - 1], "max_us": times[-1]}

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
	var zoom_out := args.has("--zoom-out")
	var zoom_in := args.has("--zoom-in")
	var labels := args.has("--labels") or zoom_out or zoom_in
	if labels and DisplayServer.get_name() == "headless":
		root.size = Vector2i(640, 360) if zoom_in else Vector2i(960, 540)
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
	var picker := args.has("--picker")
	var intervals := PackedInt64Array()
	if picker:
		if DisplayServer.get_name() == "headless" or RenderingServer.get_current_rendering_method() != &"mobile":
			push_error("--picker requires the Mobile renderer")
			lab.free()
			quit(2)
			return
		var start := Time.get_ticks_usec()
		menu.show_popup()
		for i in 24:
			await physics_frame
			var now := Time.get_ticks_usec()
			intervals.append(now - start)
			start = now
		var opened := menu.get_popup().visible
		menu.get_popup().hide()
		if not opened or lab._rifle != null:
			push_error("Picker did not remain open or equipped a gun before selection")
			lab.free()
			quit(1)
			return
		intervals.sort()
		print("ROCKET_PICKER ", JSON.stringify({"max_us": intervals[-1], "median_us": intervals[12],
			"pending_shaders": lab._pending_field_shaders.size(), "poses_ready": lab._field_motion != null}))
	var selection_start := Time.get_ticks_usec()
	menu.select(slot)
	menu.item_selected.emit(slot)
	if picker or args.has("--timing"):
		print("ROCKET_EQUIP_US ", Time.get_ticks_usec() - selection_start)
	var view: Camera3D = lab.camera
	if not labels:
		view = Camera3D.new()
		view.projection = Camera3D.PROJECTION_ORTHOGONAL
		# The tight formation can put a runner just outside the diagnostic
		# camera at impact. Keep the 100-visible check and gameplay zoom.
		view.size = 17.0 if spacing == 0.82 and args.has("--fixtures") else 16.0
		lab.add_child(view)
		view.current = true
	lab.showcase.set_hour(12.0)
	player._q = true
	player._c = true
	for i in 24:
		await physics_frame
	var group = lab.get_node("Zombies")
	group._load_baby_assets()
	if args.has("--md2"):
		group.set_actions_stuff_animation(false)
	audit_stride = args.has("--stride")
	var contact_audit := args.has("--contact-audit")
	var mixed_audit := args.has("--mixed-audit")
	audit_shift = contact_audit or mixed_audit or args.has("--peer-shift") or args.has("--batch-audit")
	var all_mossy := args.has("--mossy")
	var fragile := args.has("--fragile")
	if not group.prepare_mossy_wave():
		push_error("Mossy assets unavailable")
		lab.free()
		quit(2)
		return
	if all_mossy:
		group._trial_skin_rng = RandomNumberGenerator.new()
		group._trial_skin_rng.seed = 1337
	group.corpse_lifetime = 5.0
	if args.has("--fixtures"):
		if not lab._select_arena_layout(4):
			push_error("Lab fixtures unavailable")
			lab.free()
			quit(2)
			return
		player.global_position = Vector3(0, 0.002, 4.65)
		player.reset_physics_interpolation()
	var base: Vector3 = player.global_position
	var center := base + Vector3(0, 0.7, 6.3)
	if labels:
		view.size = 16.0 if zoom_out else lab.MAX_CAMERA_SIZE
		lab._lab_grass.set_grass_visible(true)
	else:
		view.look_at_from_position(center + Vector3(-4, 13, -9), center, Vector3.UP)
	for i in COUNT:
		var pos := base + Vector3((i % 11 - 5) * spacing, 0, 8.0 + floori(i / 11.0) * 0.98)
		group._spawn_at(pos, base, player, lab.get_node("CombatEffects"), true,
			not all_mossy and i % 9 == 0, all_mossy or (i % 5 == 2 and i % 9 != 0))
		var actor = group.get_child(-1)
		if fragile:
			actor.health = 1
		actors.append(actor)
		actor._play_loop(actor.IDLE)
		actor.investigate_shot(base, Engine.get_physics_frames())
	screen_motion = args.has("--screen-motion")
	var pursuit := screen_motion or contact_audit or mixed_audit or args.has("--pursuit")
	var timed := args.has("--timing")
	var measure := args.has("--render-cost")
	var viewport := root.get_viewport_rid()
	var recorder := record_draw.bind(lab._rifle.rocket, viewport)
	if measure:
		if DisplayServer.get_name() == "headless":
			push_error("--render-cost requires an active renderer")
			lab.free()
			quit(2)
			return
		RenderingServer.viewport_set_measure_render_time(viewport, true)
		RenderingServer.frame_post_draw.connect(recorder)
	var attacks: Array[int] = []
	var epoch := Engine.get_physics_frames()
	if pursuit:
		lab.player_health = 10000
		group.player_hit.connect(func(_amount: float):
			attacks.append(Engine.get_physics_frames() - epoch))
	var impact := -1
	var in_view := 0
	var peak := 0
	var peak_tick := -1
	var hits := 0
	var dead := 0
	var duplicates := 0
	var worst_overlap := 0.0
	var label_samples := 0
	var lanes := {}
	var shifted := false
	var min_labels := COUNT
	var saw_far_boost := false
	var oversized := false
	var check_draw := (screen_motion or audit_shift) and DisplayServer.get_name() != "headless"
	if check_draw:
		RenderingServer.frame_post_draw.connect(check_peer_draw)
	var tick := 0
	while tick < 180:
		if tick == 55:
			player.attack(true)
		if tick == 58:
			player.attack(false)
		if zoom_out and impact >= 0 and tick - impact in [2, 5, 8, 11, 14]:
			view.size = minf(view.size * lab.ZOOM_STEP, lab.MAX_CAMERA_SIZE)
		if zoom_in and impact >= 0 and tick - impact >= 2 and tick - impact <= 15:
			view.size = maxf(view.size / lab.ZOOM_STEP, lab.MIN_CAMERA_SIZE)
		var before := Time.get_ticks_usec() if timed else 0
		await physics_frame
		if timed:
			timings.append(Time.get_ticks_usec() - before)
		if impact < 0 and lab._rifle.rocket.detonated:
			impact = tick
			draw_started = true
			for actor in actors:
				if actor.is_visible_in_tree() and view.is_position_in_frustum(actor.combat_center()):
					in_view += 1
		if impact >= 0:
			if labels and tick > impact and tick <= impact + 25:
				var numbers = lab._zombie_damage_numbers
				for number in numbers._numbers:
					if zoom_in and not number.splash:
						if tick - impact <= 2:
							saw_far_boost = saw_far_boost or number.glyph_scale > 1.0
						if tick - impact >= 18 and number.glyph_scale != 1.0:
							oversized = true
					if not lanes.has(number):
						lanes[number] = number.layout_offset
					elif lanes[number] != number.layout_offset:
						shifted = true
				min_labels = mini(min_labels, numbers._numbers.size())
				worst_overlap = maxf(worst_overlap, label_overlap(numbers, view))
				label_samples += 1
			var active := sample_motion(tick, base)
			if active > peak:
				peak = active
				peak_tick = tick
			if tick == impact + WINDOW:
				break
		tick += 1
	for actor in actors:
		hits += int(actor._hit_index > 0)
		duplicates += int(actor._hit_index > 1)
		dead += int(actor.health <= 0)
	var mossy_count := 0
	var variants := {}
	for actor in actors:
		if actor.is_mossy:
			mossy_count += 1
			variants[actor._mesh.mesh.get_instance_id()] = true
	var passed := impact >= 55 and tick == impact + WINDOW and in_view == COUNT \
		and (hits == dead if fragile else hits > dead) and dead > 0 and peak == dead and duplicates == 0 \
		and samples == (COUNT - hits) * WINDOW and advance > 0.0 \
		and (not all_mossy or (mossy_count == COUNT and variants.size() == 5))
	if labels:
		print("ROCKET_LABELS ", [root.size, label_samples, min_labels, worst_overlap, shifted, view.size])
		passed = passed and label_samples == 25 and min_labels == hits and hits >= 8 and worst_overlap < 0.08
		var target_size: float = lab.MIN_CAMERA_SIZE if zoom_in else lab.MAX_CAMERA_SIZE
		passed = passed and not shifted and lanes.size() == hits and is_equal_approx(view.size, target_size)
		if zoom_in:
			print("ROCKET_CLOSE ", [saw_far_boost, oversized])
			passed = passed and saw_far_boost and not oversized
	if measure:
		RenderingServer.frame_post_draw.disconnect(recorder)
		RenderingServer.viewport_set_measure_render_time(viewport, false)
		var enough := render_hit >= 32 and render_rows.size() >= render_hit + 56
		passed = passed and enough
		if enough:
			var burst := render_window(render_hit, render_hit + 20)
			passed = passed and burst.viewport_gpu_ms[0] > 0 and burst.viewport_cpu_ms[0] > 0 and burst.blast_instances[2] > 0
			print("ROCKET_RENDER ", JSON.stringify({"hit_frame": render_hit,
				"columns": ["median", "p95", "max"], "approach": render_window(render_hit - 30, render_hit - 12),
				"flight": render_window(render_hit - 12, render_hit), "burst": burst,
				"recovery": render_window(render_hit + 20, render_hit + 56)}))
		else:
			push_error("Insufficient render samples. Use fixed 60 FPS.")
	if timed and passed and impact > 55:
		print("ROCKET_TIMING ", JSON.stringify({
			"approach": time_window(20, 55),
			"flight": time_window(55, impact),
			"impact_us": timings[impact],
			"peak_ragdoll_tick": peak_tick, "peak_ragdoll_tick_us": timings[peak_tick],
			"next_five_us": timings.slice(impact + 1, impact + 6),
			"aftermath": time_window(impact + 6, impact + WINDOW + 1)}))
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
	if audit_stride:
		print("STRIDE ", JSON.stringify({"clips": clips, "pinned": pinned, "advancing_pinned": drifting,
			"deferred": deferred, "free": free_steps, "held_free": stalled_free, "max_hold": max_hold}))
		if args.has("--md2"):
			passed = passed and pinned > 0 and free_steps > 0 and drifting == 0 and stalled_free == 0 \
				and max_hold <= ceili(actors[0].STALLED_GAIT_IDLE_DELAY * Engine.physics_ticks_per_second)
	if check_draw:
		RenderingServer.frame_post_draw.disconnect(check_peer_draw)
		passed = passed and mistimed_offsets == 0
		print("PEER_DRAW ", [rendered_offsets, mistimed_offsets])
		print("DRAW_MOTION ", JSON.stringify({"reversals": draw_reversals, "pairs": draw_pairs,
			"retrace_m": draw_retrace, "variation_m": draw_variation}))
		passed = passed and draw_retrace[1] <= draw_retrace[0] + 0.0001
	if screen_motion:
		# Single turns include legitimate detours. Repeated, pixel-sized
		# reversals on consecutive draws are the jitter regression signal.
		print("SCREEN_MOTION ", JSON.stringify({"viewport": [root.size.x, root.size.y],
			"groups": ["unhit", "survivors"], "actors": [screen_actors[0].size(), screen_actors[1].size()],
			"samples": screen_samples, "peak_px": screen_peak, "reversals_px1": screen_reversals,
			"pairs_px1": screen_pairs}))
		passed = passed and check_draw and (zoom_in or zoom_out) and not fragile and hits > dead \
			and screen_actors[1].size() == hits - dead and screen_samples.min() > 0 \
			and screen_pairs.max() == 0 and screen_peak[1] < 1.0
	if args.has("--batch-audit"):
		print("BATCH_AUDIT ", [batch_draws, rendered_offsets, redundant_offsets])
		passed = passed and check_draw and batch_draws >= 35 and double_draws >= 34 \
			and rendered_offsets > 0 and redundant_offsets == 0 \
			and draw_reversals[1] < draw_reversals[0] and draw_retrace[1] < draw_retrace[0]
	if mixed_audit:
		print("MIXED_AUDIT ", [single_draws, double_draws, batch_draws])
		passed = passed and check_draw and zoom_out and mini(single_draws, double_draws) >= 50 \
			and batch_draws == 0 and draw_reversals[0] >= 20 and draw_reversals[1] < draw_reversals[0] \
			and draw_retrace[1] < 0.5 * draw_retrace[0] and draw_pairs[1] < draw_pairs[0] \
			and draw_variation[1] < draw_variation[0]
	if contact_audit:
		# Compare with the very same capsule paths. Fewer reversals should
		# also mean less backtracking and less abrupt changes of direction.
		passed = passed and check_draw and zoom_out and double_draws == 0 and draw_reversals[0] >= 20 \
			and draw_reversals[1] * 3 <= draw_reversals[0] and draw_retrace[1] <= 0.2 * draw_retrace[0] \
			and draw_variation[1] < draw_variation[0] and draw_pairs[1] < draw_pairs[0]
	if audit_shift:
		print("PEER_SHIFT ", JSON.stringify({"reversals": displayed_turns, "pairs": displayed_pairs, "max_m": max_shift}))
		passed = passed and max_shift > 0.0 and max_shift <= 0.012001 \
			and displayed_pairs <= consecutive and displayed_turns <= reversals
	print("ROCKET_CROWD ", JSON.stringify({"spacing": spacing, "impact": impact,
		"mossy": mossy_count, "skins": variants.size(), "fragile": fragile,
		"in_view": in_view, "hits": hits, "dead": dead, "peak_ragdolls": peak,
		"duplicates": duplicates, "samples": samples, "slow_steps": pauses,
		"turns": turns, "reversals": reversals, "consecutive": consecutive,
		"longest_run": longest_run, "max_retrace_m": worst, "approach_m": advance, "step_variation_m": variation,
		"passed": passed}))
	lab.free()
	quit(0 if passed else 1)

# Diagnostic readback, excluded from normal render-cost runs.
# Use the current camera for all three points so zoom and camera shake
# do not count as crowd motion. Measure the root, not skeletal animation.
func sample_screen_motion(actor, view: Camera3D) -> void:
	if not actor._mesh.is_visible_in_tree() or not view.is_position_in_frustum(actor.combat_center()):
		screen_history.erase(actor)
		return
	var point: Vector3 = actor.get_global_transform_interpolated().origin if actor._mesh.is_physics_interpolated_and_enabled() else actor.global_position
	var shift = actor._mesh.get_instance_shader_parameter(&"ledge_shift")
	if shift is Vector2:
		point += Vector3(shift.x, 0.0, shift.y)
	var group := int(actor._hit_index > 0)
	var history: Array = screen_history.get(actor, [])
	if history.is_empty() or history[0] != group:
		screen_history[actor] = [group, point, point, false, false]
		return
	var large := false
	if history[4]:
		var middle := view.unproject_position(history[1])
		var prior := middle - view.unproject_position(history[2])
		var step := view.unproject_position(point) - middle
		screen_samples[group] += 1
		screen_actors[group][actor] = true
		if step.dot(prior) < -0.7 * step.length() * prior.length():
			var retrace := minf(step.length(), prior.length())
			screen_peak[group] = maxf(screen_peak[group], retrace)
			large = retrace >= 1.0
			screen_reversals[group] += int(large)
			screen_pairs[group] += int(large and history[3])
	screen_history[actor] = [group, point, history[1], large, true]

func check_peer_draw() -> void:
	if draw_started:
		# Count real draw intervals independently of the chosen filter.
		var draw_tick := Engine.get_physics_frames()
		single_draws += int(draw_tick - last_draw_tick == 1)
		double_draws += int(draw_tick - last_draw_tick == 2)
		last_draw_tick = draw_tick
		batch_draws += int(actors[0].get_parent().batched_crowd_step)
	var view := root.get_camera_3d() if screen_motion and draw_started else null
	for actor in actors:
		if view != null and actor.health > 0:
			sample_screen_motion(actor, view)
		if actor.health <= 0 or actor._hit_index > 0:
			continue
		var shift = actor._mesh.get_instance_shader_parameter(&"ledge_shift")
		var actual: Vector2 = shift if shift is Vector2 else Vector2.ZERO
		var expected: Vector2 = actor._peer_shift
		if actor.get_parent().batched_crowd_step and not actor._mesh.is_physics_interpolated_and_enabled():
			expected = actor._batch_shift
		elif actor._mesh.is_physics_interpolated_and_enabled():
			expected = actor._previous_peer_shift.lerp(expected, Engine.get_physics_interpolation_fraction())
		rendered_offsets += int(not actual.is_zero_approx())
		mistimed_offsets += int(not actual.is_equal_approx(expected) or actual.length() > 0.012001)
		if not draw_started:
			continue
		var point: Vector3 = actor.get_global_transform_interpolated().origin
		var flat := Vector2(point.x, point.z)
		# At 120 FPS a non-interpolated mesh can repeat the same physics
		# sample. Keep genuine stationary ticks, skip only duplicate draws.
		var tick := Engine.get_physics_frames()
		if not actor._mesh.is_physics_interpolated_and_enabled() and draw_history[0].has(actor) \
				and draw_history[0][actor][3] == tick:
			continue
		for i in 2:
			var shown := flat if i == 0 else flat + actual
			var prev: Array = draw_history[i].get(actor, [shown, Vector2.ZERO, false, -1])
			var step: Vector2 = shown - prev[0]
			var prior: Vector2 = prev[1]
			var reverse := step.dot(prior) < -maxf(0.005 * 0.005, 0.7 * step.length() * prior.length())
			draw_variation[i] += (step - prior).length()
			if reverse:
				draw_reversals[i] += 1
				draw_pairs[i] += int(prev[2])
				draw_retrace[i] += minf(step.length(), prior.length())
			draw_history[i][actor] = [shown, step, reverse, tick]

func sample_display(actor, point: Vector3, tick: int) -> void:
	var shift: Vector2 = actor._peer_shift
	if shift != Vector2.ZERO and actor.get_parent().use_batch_motion and not actor._mesh.is_physics_interpolated_and_enabled():
		redundant_offsets += 1
	# Net offsets are applied only on draws and checked in check_peer_draw.
	max_shift = maxf(max_shift, maxf(shift.length(), actor._batch_shift.length()))
	var shown := point + Vector3(shift.x, 0, shift.y)
	if displayed_positions.has(actor):
		var step: Vector3 = shown - displayed_positions[actor]
		if displayed_steps.has(actor):
			var prior: Vector3 = displayed_steps[actor]
			var dot := prior.dot(step)
			if dot < -0.005 * 0.005 and dot < -0.7 * prior.length() * step.length():
				displayed_turns += 1
				displayed_pairs += int(displayed_last.get(actor, -1) == tick - 1)
				displayed_last[actor] = tick
		displayed_steps[actor] = step
	displayed_positions[actor] = shown

func sample_motion(tick: int, base: Vector3) -> int:
	var active := 0
	for actor in actors:
		active += int(actor.ragdoll.running)
		# Exclude intentional knockback, including survivors.
		if actor._hit_index > 0 or actor.health <= 0:
			continue
		var point: Vector3 = (actor.global_position - base).slide(Vector3.UP)
		if audit_shift:
			sample_display(actor, point, tick)
		if audit_stride:
			var clip: StringName = actor.animation.current_animation
			var phase: float = actor.animation.current_animation_position
			if actor._gait_requested and clip in actor.WALK_STEP_NOTIFIES and actor.is_on_floor() and not actor._background_outside_view:
				clips[clip] = clips.get(clip, 0) + 1
				var hold := 0
				if phases.has(actor) and phases[actor][0] == clip:
					var speed: float = point.distance_to(positions[actor]) * Engine.physics_ticks_per_second
					var changed := not is_equal_approx(phase, phases[actor][1])
					if speed < 0.01 and actor.is_on_wall():
						if not changed:
							hold = phases[actor][2] + 1
							max_hold = maxi(max_hold, hold)
						pinned += 1
						drifting += int(changed)
						deferred += int(actor._skipped_blocked_step)
					elif speed > 0.5 and not actor.is_on_wall():
						free_steps += 1
						stalled_free += int(not changed)
				phases[actor] = [clip, phase, hold]
			else:
				phases.erase(actor)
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

# Pairwise rectangle intersection divided by total glyph-box area.
# This is a conservative overlap proxy, not a count of opaque pixels.
func label_overlap(numbers, view: Camera3D) -> float:
	var boxes: Array[Rect2] = []
	var total := 0.0
	var overlap := 0.0
	for number in numbers._numbers:
		var point := Vector2(number.centre.dot(view.global_basis.x), number.centre.dot(view.global_basis.y))
		var size: Vector2 = number.glyph_size * numbers.NUMBER_PIXEL_SIZE * numbers._number_scale(number.age)
		var box := Rect2(point + number.layout_offset - size * 0.5, size)
		for peer in boxes:
			overlap += box.intersection(peer).get_area()
		total += box.get_area()
		boxes.append(box)
	return overlap / maxf(total, 0.0001)

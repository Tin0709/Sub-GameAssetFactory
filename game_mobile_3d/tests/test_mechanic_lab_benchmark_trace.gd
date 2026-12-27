extends "res://tests/benchmark_mechanic_lab_population.gd"

func run() -> void:
	var stride := VisiblePlayback.new()
	for i in 14:
		if stride.asymmetric_stride(true, true, false) or stride.asymmetric_stride(true, false, false):
			failures.append("Short asymmetric steps and planted holds are allowed")
	if not stride.asymmetric_stride(true, true, false) or stride.asymmetric_stride(false, true, false) \
			or stride.one_sided != 0:
		failures.append("Detect a held right leg and reset at a visibility gap")
	for i in 15:
		if stride.asymmetric_stride(true, false, true) != (i == 14):
			failures.append("Detect a held left leg at the same threshold")
	var coverage := GaitCoverage.new()
	coverage.record(1, true, false)
	coverage.record(2, false, true)
	if not coverage.moving.is_empty():
		failures.append("Separate actors must not combine into one complete stride")
	coverage.record(1, false, true)
	if coverage.moving.size() != 1:
		failures.append("Count a two-leg stride on the same actor")
	# Center outside the right edge. Rotating the long axis into view must
	# register, while a smaller version of the same limb stays outside.
	var planes: Array[Plane] = [Plane(Vector3.RIGHT, 1.0), Plane(Vector3.UP, 1.0)]
	var extent := Vector3(0.125, 0.5, 0.125)
	var limb := Transform3D(Basis.IDENTITY, Vector3(1.375, 0.0, 0.0))
	if part_in_view(limb, extent, planes):
		failures.append("Narrow limb beyond the edge was counted")
	limb.basis = Basis(Vector3.FORWARD, PI * 0.5)
	if not part_in_view(limb, extent, planes) or part_in_view(limb.scaled_local(Vector3.ONE * 0.5), extent, planes):
		failures.append("Projected limb extent must include rotation and rig scale")
	limb.origin.y = 1.5
	if part_in_view(limb, extent, planes):
		failures.append("A limb beyond the top edge cannot enter through the right edge")
	if not replay_batches_match(1, PackedInt32Array([0, 1])) or not replay_batches_match(10, PackedInt32Array([0, 5, 5])) \
			or replay_batches_match(10, PackedInt32Array([0, 0, 5, 5])) or replay_batches_match(10, PackedInt32Array([0, 5, 3, 2])) \
			or replay_batches_match(10, PackedInt32Array([0, 5])):
		failures.append("Reject late, split and incomplete fixed HUD waves")
	frame_trace_path = "user://mechanic-lab-trace-test.json"
	last_frame_us = Time.get_ticks_usec()
	viewport = root.get_viewport_rid()
	audio = CombatAudio.new()

	# Two steps finish before the new phase, which then starts partway through
	# the third step. That step and the one after it belong to the new window.
	ai_profile = true
	start_phase("preparation")
	sample_step()
	sample_step()
	sample_physics_start()
	start_phase("held_combo")
	last_frame_us = phase_started_us - 5000
	ProfiledZombie.living_us = 220
	ProfiledZombie.collision_us = 55
	ProfiledZombie.movement_steps = 1
	ProfiledZombie.movement_us = 55
	ProfiledZombie.slide_limit_steps = 1
	ProfiledZombie.slide_limit_us = 55
	ProfiledZombie.blocker_us = 8
	ProfiledZombie.rebound_us = 3
	ProfiledZombie.floor_recovery_us = 6
	ProfiledZombie.record_retry(2, 29, Vector3.ZERO, Vector3.BACK, true)
	ProfiledZombie.record_retry(1, 12, Vector3.ZERO, Vector3.BACK, false)
	sample_physics_tail()
	ProfiledZombie.living_us = 185
	ProfiledZombie.collision_us = 20
	ProfiledZombie.movement_steps += 1
	ProfiledZombie.movement_us += 20
	ProfiledZombie.record_retry(2, 14, Vector3.BACK * 0.002, Vector3.BACK, true)
	sample_step()
	sample_frame()
	var living := FRAME_TRACE_COLUMNS.find("living_us")
	var movement := FRAME_TRACE_COLUMNS.find("collision_us")
	if frame_trace_values[living] != 405 or frame_trace_values[movement] != 75:
		failures.append("Sum profile counters from both ticks once")
	var steps := ProfiledZombie.movement_counts()
	if steps.steps != 2 or steps.total_us != 75 or steps.remaining_us != 58 \
			or steps.at_slide_limit != 1 or steps.at_slide_limit_us != 55:
		failures.append("Keep slide-limit steps as a subset of the phase movement total")
	var retries := FRAME_TRACE_COLUMNS.find("retry_attempts")
	var retry_cost := FRAME_TRACE_COLUMNS.find("retry_motion_us")
	var pinned := FRAME_TRACE_COLUMNS.find("retry_pinned_us")
	if frame_trace_values[retries] != 3 or frame_trace_values[retry_cost] != 55 or frame_trace_values[pinned] != 29:
		failures.append("Count only unresolved retries moving under 1 mm as pinned")
	var probe := ProfiledZombie.new()
	probe._start_pack_sample()
	for i in 9:
		probe._record_pack_wait()
	probe._start_pack_sample()
	probe._record_pack_wait()
	probe._start_pack_sample()
	probe.free()
	var counts := ProfiledZombie.retry_counts()
	if counts.multiple.sets_by_deferrals_0_to_7plus != [1, 1, 0, 0, 0, 0, 0, 1]:
		failures.append("Count each pack once, saturating after seven deferrals")
	if counts.pair.motion_us != 43 or counts.pair.still_blocked_under_1mm_us != 29 \
			or counts.pair.forward_1mm != 1 or counts.single.no_longer_blocked != 1:
		failures.append("Attribute retry cost and progress to the initial contact set")
	var steps_column := FRAME_TRACE_COLUMNS.find("physics_ticks")
	var physics_column := FRAME_TRACE_COLUMNS.find("physics_us")
	if frame_trace_values[steps_column] != 2 or max_physics_ticks_per_frame != 2 or physics_window_ms.size() != 1:
		failures.append("Only the two callbacks inside the new phase should count")
	if physics_step_report().samples != 1:
		failures.append("The partial step at phase entry cannot be timed as a complete step")
	var interval_column := FRAME_TRACE_COLUMNS.find("process_interval_us")
	var frame_column := FRAME_TRACE_COLUMNS.find("frame_us")
	if interval_column < 0 or frame_trace_values[interval_column] - frame_trace_values[frame_column] != 5000:
		failures.append("The full process interval must retain time before the current phase began")

	# A phase that begins after all physics steps has no physics time in that frame.
	sample_step()
	sample_step()
	start_phase("cleanup")
	sample_frame()
	var next_row := FRAME_TRACE_COLUMNS.size()
	if frame_trace_values[next_row + steps_column] != 0 or frame_trace_values[next_row + physics_column] != 0 \
			or max_physics_ticks_per_frame != 0 or not physics_window_ms.is_empty():
		failures.append("A phase starting after physics must not inherit any steps or time")
	if frame_trace_values[next_row + living] != 0:
		failures.append("No actor cost can carry across a phase change")
	if physics_step_report().samples != 0:
		failures.append("No pending step can cross a phase boundary")
	if frame_trace_values[next_row + pinned] != 0 or ProfiledZombie.retry_counts().pair.motion_us != 0:
		failures.append("Clear retry times between phases")
	if ProfiledZombie.retry_counts().multiple.sets_by_deferrals_0_to_7plus != [0, 0, 0, 0, 0, 0, 0, 0] \
			or counts.multiple.sets_by_deferrals_0_to_7plus[7] != 1:
		failures.append("Phase resets must preserve the previous histogram snapshot")
	for value in ProfiledZombie.movement_counts().values():
		if value != 0:
			failures.append("Clear movement totals and slide-limit counters between phases")
			break
	ai_profile = false
	sample_frame()
	if frame_trace_values[2 * next_row + living] != -1 or frame_trace_values[2 * next_row + pinned] != -1:
		failures.append("Distinguish unprofiled from zero cost")
	check_lead_frames()
	check_slow_frames()
	check_viewport_timestamps()
	check_step_timing()
	audio.free()
	print("LAB_POPULATION_TRACE failures=", failures)
	quit(0 if failures.is_empty() else 1)

func sample_step() -> void:
	sample_physics_start()
	sample_physics_tail()

func check_step_timing() -> void:
	start_phase("step_timing")
	sample_step()
	sample_step()
	sample_step()
	sample_frame()
	sample_frame()
	if physics_step_report().samples != 3:
		failures.append("Count all three catch-up steps once, independent of draws")
	start_phase("step_budget")
	var budget := floori(1000000.0 / Engine.physics_ticks_per_second)
	# One step fits, the next crosses the threshold only after callbacks,
	# and the last is already late at the end of the callbacks.
	for i in 3:
		step_begin_us = 100
		step_tail_us = step_begin_us + budget + int(i == 2)
		close_physics_step(100 + budget + i)
	var report := physics_step_report()
	if report.samples != 3 or report.over_budget != 2 or report.callbacks_over_budget != 1 \
			or report.window_ms.max != (budget + 2) / 1000.0 or report.callbacks_ms.max != (budget + 1) / 1000.0:
		failures.append("Separate callback overload from engine work using the physics rate")

func check_viewport_timestamps() -> void:
	frame_trace_values.clear()
	frame_trace_path = "user://mechanic-lab-trace-test.json"
	var stride := FRAME_TRACE_COLUMNS.size()
	var start := FRAME_TRACE_COLUMNS.find("draw_start_us")
	if start != DRAW_START_COLUMN or FRAME_TRACE_COLUMNS.find("viewport_gpu_us") != start + 4:
		failures.append("Viewport timing columns must stay aligned")
		return
	# Same physics tick, distinct draws. A phase starts inside the middle one.
	for t in [1000, 5000, 9000]:
		pre_draw_us = t
		post_draw_us = t + 2000
		record_frame_trace(t + 2500, t + 1 if t == 5000 else t - 5)
	var gpu := 1797714166000000000
	_match_viewport_trace(5050, 6800, gpu, gpu + 900000)
	_match_viewport_trace(1200, 2800, gpu, gpu + 321600)
	_match_viewport_trace(1300, 2700, gpu, gpu + 500000)
	_match_viewport_trace(9500, 11001, gpu, gpu + 1000)
	if matched_viewports != 1 or frame_trace_values[stride + start] != -1 \
			or frame_trace_values[2 * stride + start + 1] != -1:
		failures.append("Reject partial, duplicate and out-of-window viewport timestamps")
	if frame_trace_values.slice(start, start + 5) != PackedInt64Array([1000, 200, 1600, 200, 322]):
		failures.append("Match the earlier draw and subtract GPU timestamps before rounding")
	_match_viewport_trace(9000, 11000, gpu, gpu - 1)
	if matched_viewports != 2 or frame_trace_values[2 * stride + start + 1] != 0 \
			or frame_trace_values[2 * stride + start + 4] != -1:
		failures.append("Distinguish zero CPU overhead from an unavailable GPU duration")

func check_lead_frames() -> void:
	phase_trace_begin = frame_trace_values.size()
	var stride := FRAME_TRACE_COLUMNS.size()
	ai_profile = true
	append_frame(1000, 100, 700, 1)
	frame_trace_values[phase_trace_begin + FRAME_TRACE_COLUMNS.find("process_interval_us")] = 19000
	append_frame(15000, 2000, 8000, 1)
	append_frame(18000, 3000, 12000, 1)
	frame_trace_values[frame_trace_values.size() - stride + FRAME_TRACE_COLUMNS.find("collision_us")] = 3100
	append_frame(31000, 2000, 26000, 2)
	append_frame(33000, 3000, 27000, 2)
	append_frame(55000, 4000, 39000, 3)
	append_frame(12000, 1000, 9000, 1)
	append_frame(14000, 1500, 10000, 1)
	append_frame(5000, 3000, 0, 0)
	var full := trace_lead_frames(60, 60)
	if full.before_regular_mean.frames != 2 or full.before_regular_mean.frame_us != 13500 \
			or full.before_extra_steps_mean.frames != 1 or full.before_extra_steps_mean.collision_us != 3100:
		failures.append("Only compare full one-step intervals preceding regular and catch-up frames")
	ai_profile = false
	var half := trace_lead_frames(30, 60)
	if half.regular_steps != 2 or half.before_regular_mean.frame_us != 31000 \
			or half.before_extra_steps_mean.frame_us != 33000 or half.before_extra_steps_mean.has("ai_us"):
		failures.append("At 30 FPS use two-step intervals and omit unmeasured actor costs")
	if not trace_lead_frames(45, 60).is_empty():
		failures.append("A fractional step cadence has no fixed reference step count")

func check_slow_frames() -> void:
	# A frame with three steps may already be late before the first step.
	append_frame(90000, 60000, 26000, 3)
	phase_trace_begin = frame_trace_values.size()
	append_frame(24999, 1800, 20500, 2)
	append_frame(32000, 1700, 27000, 2)
	append_frame(88000, 67000, 19000, 3)
	append_frame(60000, 29000, 27000, 3)
	append_frame(25000, 14000, 8500, 1)
	append_frame(52000, -1, 51000, 3)
	append_frame(30000, 26000, 0, 0)
	var fixed := trace_pacing()
	if fixed.frames != 6 or fixed.measured_draws != 5 or fixed.multiple_ticks != 4:
		failures.append("Keep the phase boundary, exact threshold and missing draw samples")
	if fixed.draw_over_budget != 3 or fixed.physics_over_budget != 3 or fixed.both_over_budget != 1:
		failures.append("Count long draws and physics windows independently, including overlap")
	if fixed.late_before_first_step != 2 or fixed.multi_step_after_late_start != 2:
		failures.append("Exclude no-step frames from late starts")
	var capped := trace_pacing(50000)
	if capped.frames != 3 or capped.draw_over_budget != 1 or capped.physics_over_budget != 1 \
			or capped.both_over_budget != 0 or capped.late_before_first_step != 1:
		failures.append("A 30 FPS trial uses 50 ms for the cap-relative slow-frame threshold")
	frame_trace_path = ""
	if not trace_pacing().is_empty():
		failures.append("Missing frame traces must stay unreported")

func append_frame(elapsed: int, draw: int, physics: int, steps: int) -> void:
	var start := frame_trace_values.size()
	frame_trace_values.resize(start + FRAME_TRACE_COLUMNS.size())
	frame_trace_values[start + FRAME_TRACE_COLUMNS.find("frame_us")] = elapsed
	frame_trace_values[start + FRAME_TRACE_COLUMNS.find("process_interval_us")] = elapsed
	frame_trace_values[start + FRAME_TRACE_COLUMNS.find("draw_us")] = draw
	frame_trace_values[start + FRAME_TRACE_COLUMNS.find("between_frames_us")] = 0 if draw >= 0 else -1
	frame_trace_values[start + FRAME_TRACE_COLUMNS.find("physics_us")] = physics
	frame_trace_values[start + FRAME_TRACE_COLUMNS.find("physics_ticks")] = steps

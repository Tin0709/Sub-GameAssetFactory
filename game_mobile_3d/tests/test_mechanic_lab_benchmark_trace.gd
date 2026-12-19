extends "res://tests/benchmark_mechanic_lab_population.gd"

func run() -> void:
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
	sample_physics_tail()
	ProfiledZombie.living_us = 185
	ProfiledZombie.collision_us = 20
	sample_step()
	sample_frame()
	var living := FRAME_TRACE_COLUMNS.find("living_us")
	var movement := FRAME_TRACE_COLUMNS.find("collision_us")
	if frame_trace_values[living] != 405 or frame_trace_values[movement] != 75:
		failures.append("Sum profile counters from both ticks once")
	var steps_column := FRAME_TRACE_COLUMNS.find("physics_ticks")
	var physics_column := FRAME_TRACE_COLUMNS.find("physics_us")
	if frame_trace_values[steps_column] != 2 or max_physics_ticks_per_frame != 2 or physics_window_ms.size() != 1:
		failures.append("Only the two callbacks inside the new phase should count")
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
	ai_profile = false
	sample_frame()
	if frame_trace_values[2 * next_row + living] != -1:
		failures.append("Distinguish unprofiled from zero cost")
	audio.free()
	print("LAB_POPULATION_TRACE failures=", failures)
	quit(0 if failures.is_empty() else 1)

func sample_step() -> void:
	sample_physics_start()
	sample_physics_tail()

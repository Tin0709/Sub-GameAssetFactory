extends SceneTree
## Repeatable population benchmark for the existing MechanicLab scene.
## Run with --audio-driver Dummy and user args --population=100 --cycles=1 --combat-audio.
## Add --arena=wall or --arena=corner to run the same workload against the Lab walls.
## Add --arena=step to climb the stone platform and fight from the upper floor.
## Add --combo=prime-gauntlets, --combo=curved-greatsword or --combo=copper for a held-E workload.
## Add --combo-seconds=180 to keep fighting the replenished crowd for three simulated minutes.
## Add --no-refill with --combo to measure a finite wave without replacement spawns.
## Add --crowd-release to measure the crowd's response to a jump and run to the left.
## Use --crowd-release=right for the same input toward the other side.
## Add --crowd-rejump for a second escape at 10 s while tracking the original queue.
## Add --death-burst=25 with --population=100 to defeat 25 in one tick while the other 75 stay active.
## Use --death-burst=0 to measure the same window with the whole crowd still active.
## --voice-audit checks real-time Copper voice starts. Use with --combat-audio, without --fixed-fps.
## Add --render-fps=30 or --render-fps=60 to select the corresponding Lab mode.
## --zoom-sweep exercises both wheel limits during --combo with --view-audit.
## Add --camera-size=30 to set the initial orthographic zoom.
## Add --unfocused-window for unattended desktop trials with synthetic input only.
## --gait-audit adds local leg pose checks to --view-audit. Exclude these runs from timing comparisons.
## Add --view-audit to count living centers, active ragdoll centers and pending living poses.
## Add --peer-chain-audit to sample pursuit motion and trace chains of live blockers.
## Add --ai-profile to measure AI CPU time, blocked walk retries and movement cost by phase.
## These timings include probe overhead. Use a separate normal run for frame budgets.
## Use --hud-all for three adults, one Mossy and one baby per five actors.
## Add --md2-zombies to use the MD2 gait instead of the default A&S set.
## Use --hud-mossy to spawn and replenish only Mossy through the Lab crowd option.
## Add --hud-spawn to measure the real paced Spawn button before the combat workload.
## Add --spark-budget=full, balanced or low to compare the live VFX presets.
## Add --hide-contact-sparks to measure the same simulated bursts without drawing them.
## Add --frame-trace=user://population-frames.json to save per-frame timing after the run.
## POPULATION_PHASE.physics_step times complete physics windows separately,
## even when the engine runs several steps before drawing one frame.
## Add --viewport-trace on a rendered run to match delayed main-viewport timestamps to draws.
## On rendered runs, the frame trace also times the first draw after the burst callbacks.
## With --fixed-fps, add --fixed-hud-batches to a HUD trial to compare identical
## schedules. It completes pending wave assets before timing and disables the HUD
## time budget. Do not use for spawn pacing or first-use performance.
## Add --hash-state in a separate diagnostic run to compare simulation state at each physics tick.
## Use --hash-gameplay instead for camera comparisons. Exclude deferred poses and corpse presentation.
## --late-draw-trial inserts five artificial waits during a rendered combo with --frame-trace.
## Use only to compare physics recovery, never to measure normal rendering or GPU performance.

# Match JSON.stringify(all_events).sha256_text() without retaining every
# attack/contact array throughout a long memory test.
class ComboDigest:
	var count := 0
	var digest := HashingContext.new()

	func _init() -> void:
		digest.start(HashingContext.HASH_SHA256)
		digest.update("[".to_utf8_buffer())

	func append(event: Array) -> void:
		var prefix := "," if count > 0 else ""
		digest.update((prefix + JSON.stringify(event)).to_utf8_buffer())
		count += 1

	func finish() -> String:
		digest.update("]".to_utf8_buffer())
		return digest.finish().hex_encode()

class PhysicsCallbackTail extends Node:
	var sample: Callable
	var process_tail: Callable

	func _process(_delta: float) -> void:
		process_tail.call()

	func _physics_process(_delta: float) -> void:
		sample.call()

class GaitCoverage:
	var samples := 0
	var edge_draws := 0
	var actors := {}
	var moving := {}

	func record(id: int, left_changed: bool, right_changed: bool) -> void:
		samples += 1
		var mask: int = actors.get(id, 0)
		mask |= int(left_changed) | (int(right_changed) << 1)
		actors[id] = mask
		if mask == 3:
			moving[id] = true

	func report() -> Dictionary:
		return {"samples": samples, "edge_draws": edge_draws, "actors": actors.size(),
			"both_legs_moved": moving.size()}

class VisiblePlayback:
	var clip: StringName
	var position := 0.0
	var left_id := -1
	var right_id := -1
	var left_pose := Transform3D.IDENTITY
	var right_pose := Transform3D.IDENTITY
	var leg_anchor := Vector2.ZERO
	var leg_tick := -1
	var one_sided := 0

	var unchanged_since_tick := 0
	var anchor := Vector2.ZERO
	var reported := false

	# Ignore planted holds. Count only updates where one leg changes
	# repeatedly while the other never does, within a continuous clip.
	func asymmetric_stride(continuous: bool, left: bool, right: bool) -> bool:
		if not continuous or (left and right):
			one_sided = 0
		elif left:
			one_sided = maxi(one_sided, 0) + 1
		elif right:
			one_sided = mini(one_sided, 0) - 1
		return absi(one_sided) == 15 and (left or right)

	var last_draw := -2
const LAB := preload("res://scenes/dev/MechanicLab.tscn")
const MechanicLab := preload("res://scripts/mechanic_lab.gd")
const ArenaFixtures := preload("res://scripts/mechanic_lab_arena_fixtures.gd")
const Zombies := preload("res://scripts/mechanic_lab_zombies.gd")
const Zombie := preload("res://scripts/mechanic_lab_zombie.gd")
const ProfiledZombie := preload("res://tests/mechanic_lab_profiled_zombie.gd")
const CombatAudio := preload("res://scripts/mechanic_lab_combat_audio.gd")
const POPULATIONS := [1, 10, 25, 50, 100, 150, 200]
class ReplayGroup extends Zombies:
	func prepare_replay_wave(count: int, only_mossy: bool, with_mossy: bool, bank: CombatAudio) -> void:
		# Finishing five actors per batch does not fix the first spawn tick.
		# The baby rig bakes to a wall-clock budget and the Mossy bank loads
		# on a worker. Finish both before pressing the replay HUD button.
		if not only_mossy and count >= MIXED_CROWD_BABY_INTERVAL and not has_baby_spawn_assets():
			_load_baby_assets()
		if only_mossy or with_mossy:
			bank.prepare_mossy()

	func spawn_batch(player: CharacterBody3D, facing: Basis, effects: Node3D,
			base_zombie: bool, limit: int, _deadline: int, mixed_offset := -1, mossy := false) -> Dictionary:
		return super.spawn_batch(player, facing, effects, base_zombie, limit,
			FIXED_TICK_SPAWN_DEADLINE, mixed_offset, mossy)

const RENDER_SIZE := Vector2i(960, 540)
const FIXTURE_HP := 10000
const COMBO_SECONDS := 15.0
const LATE_DRAW_TICKS := [90, 215, 360, 510, 705]
const LATE_DRAW_MS := [40, 65, 90, 125, 150]
const FRAME_TRACE_COLUMNS := [
	"cycle", "population", "phase", "tick", "frame_us", "process_to_draw_us",
	"draw_us", "between_frames_us", "physics_us", "physics_ticks",
	"refill_us", "refills", "contacts", "deaths", "physics_callbacks_us", "physics_remaining_us",
	"process_interval_us", "camera_size_mm", "phase_draw_compiles", "phase_surface_compiles",
	"reported_gpu_us", "reported_cpu_us",
	"living_us", "corpse_us", "ai_us", "collision_us", "pose_us", "detour_us",
	"retry_attempts", "retry_motion_us", "retry_pinned_us",
	"draw_start_us", "before_viewport_us", "viewport_cpu_us", "after_viewport_us", "viewport_gpu_us",
	"movement_steps", "slide_limit_steps", "slide_limit_us",
]
const DRAW_START_COLUMN := 31
const MOVEMENT_COLUMN := DRAW_START_COLUMN + 5
const SOAK_SAMPLE_INTERVAL_SECONDS := 5
const FIXED_TICK_SPAWN_DEADLINE := 0x7FFFFFFFFFFFFFFF
const FRAME_RATES := {"app": 0, "30": 30, "60": 60}
const ARENA_LAYOUTS := {"open": 0, "wall": 1, "corner": 2, "step": ArenaFixtures.STEP_LAYOUT}
const SPARK_BUDGETS := {
	"full": MechanicLab.SparkBudget.FULL,
	"balanced": MechanicLab.SparkBudget.BALANCED,
	"low": MechanicLab.SparkBudget.LOW,
	"off": MechanicLab.SparkBudget.OFF,
}
const COMBO_WEAPONS := {
	"copper": MechanicLab.Weapon.COPPER,
	"prime-gauntlets": MechanicLab.Weapon.GAUNTLETS,
	"curved-greatsword": MechanicLab.Weapon.CURVED_GREATSWORD,
}

var lab: Node3D
var group: Zombies
var audio: CombatAudio
var dust: MultiMeshInstance3D
var sparks: MultiMeshInstance3D
var numbers: MultiMeshInstance3D
var viewport: RID
var cycle := 0
var population := 0
var phase := ""
var last_frame_us := 0
var first_physics_us := 0
var physics_tick_started_us := 0
var step_begin_us := -1
var step_tail_us := -1
var step_window_ms: Array[float] = []
var step_callbacks_ms: Array[float] = []
var step_over_budget := 0
var callbacks_over_budget := 0
var physics_callbacks_in_frame_us := 0
var ticks_in_frame := 0
var max_physics_ticks_per_frame := 0
var phase_started_us := 0
var phase_draw_compiles := 0
var phase_surface_compiles := 0
var phase_started_tick := 0
var phase_trace_begin := 0
var frame_ms: Array[float] = []
var physics_window_ms: Array[float] = []
var physics_callbacks_ms: Array[float] = []
var physics_remaining_ms: Array[float] = []
var death_burst_callbacks_end_us := 0
var death_process_start_us := 0
var death_process_end_us := 0
var death_living_us := 0
var death_corpse_us := 0
var hash_start_us := 0
var death_first_draw_start_us := 0
var death_first_draw_end_us := 0
var previous_draw_end_us := 0
var death_draw_intervals: Array[float] = []
var retirement_batches: Array[Dictionary] = []
var retirement_first_us := 0
var render_cpu_ms: Array[float] = []
var render_gpu_ms: Array[float] = []
var draw_peak := 0
var memory_peak := 0
var gpu_memory_peak := 0
var dust_peak := 0
var sparks_peak := 0
var damage_glyph_peak := 0
var voices_peak := 0
var player_hits := 0
var combo_weapon := ""
var combo_seconds := COMBO_SECONDS
var refill_enabled := true
var death_burst_size := -1
var crowd_release_direction := ""
var crowd_rejump := false
var use_hud_spawn := false
var mossy_wave := false
var all_types := false
var failures: Array[String] = []
var frame_trace_path := ""
var frame_trace_values := PackedInt64Array()
var frame_trace_phases: Array[String] = []
var frame_trace_phase_index := -1
var trace_device: RenderingDevice
var viewport_begin_marker := ""
var viewport_end_marker := ""
var last_timestamp_frame := -1
var matched_viewports := 0
var traced_draws := 0
var trace_camera_mm := -1
var pre_draw_us := -1
var post_draw_us := -1
var refill_us := 0
var refills := 0
var contacts_this_frame := 0
var deaths_this_frame := 0
var state_hasher: HashingContext
var hash_gameplay := false
var state_samples := 0
var step_arena := false
var peer_chain_audit := false
var ai_profile := false
var sight_ms: Array[float] = []
var steering_ms: Array[float] = []
var detour_ms: Array[float] = []
var living_ms: Array[float] = []
var corpse_ms: Array[float] = []
var collision_ms: Array[float] = []
var pose_ms: Array[float] = []
var retry_ms: Array[float] = []
var retry_trace: Array[Vector3i] = []
var movement_trace: Array[Vector3i] = []
var previous_movement := Vector3i.ZERO
var ai_ms: Array[float] = []
var peer_chain_interval_ticks := 0
var peer_chain_sample_ticks := 0
var peer_chain_samples := 0
var peer_chain_counts: Dictionary[String, int] = {}
var pursuit_motion_counts: Dictionary[String, int] = {}
var zoom_sweep := false
var late_draw_trial := false
var next_late_draw := 0
var view_returns := 0
var closest_view := INF
var widest_view := 0.0
var voice_audit := false
var view_audit := false
var gait_audit := false
var edge_samples := 0
var edge_pending := 0
var edge_hidden := 0
var leg_samples := 0
var measured_gait := false
var gait_groups := {}
var verified_gaits := {}

var leg_drift := 0.0
var leg_drift_clip: StringName
var leg_drift_slot := -1
var view_samples := 0
var peak_zombies_in_frustum := 0
var full_population_frames := 0
var all_living_in_view_frames := 0
var peak_ragdolls_in_frustum := 0
var peak_living_and_ragdolls_in_frustum := 0
var visible_pending_poses := 0
var offscreen_pursuit_samples := 0
var pending_pursuit_samples := 0
var hidden_centers := 0
var stopped_clips := {}
var stopped_max_ticks := {}
var visible_playback: Dictionary[int, VisiblePlayback] = {}
var longest_visible_hold_ticks := 0
var hold_events := 0
var contact_holds := 0
var planted_holds := 0
var max_hold_displacement := 0.0
var longest_visible_hold_clip: StringName
var longest_visible_hold_zombie := -1

# Godot can continue processing after a script error. Keep a bounded
# diagnostic even when the same callback fails on every frame.
class RuntimeErrors extends Logger:
	var guard := Mutex.new()
	var count := 0
	var first := ""

	func _log_error(function: String, file: String, line: int, code: String, rationale: String,
			_editor_notify: bool, error_type: int, _traces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_WARNING:
			return
		guard.lock()
		count += 1
		if count == 1:
			first = "%s:%d %s %s" % [file, line, function, rationale if not rationale.is_empty() else code]
		guard.unlock()

var runtime_errors := RuntimeErrors.new()

func _initialize() -> void:
	OS.add_logger(runtime_errors)
	run.call_deferred()

func run() -> void:
	var args := OS.get_cmdline_user_args()
	# Keep the benchmark window from regaining and then losing focus mid-combo.
	# Leave the real player's focus-loss handler and interruption checks intact.
	var unfocused := "--unfocused-window" in args and DisplayServer.get_name() != "headless"
	if unfocused:
		root.set_flag(Window.FLAG_NO_FOCUS, true)
		root.focus_exited.connect(func():
			print("POPULATION_FOCUS_EXIT ", phase, " ", Engine.get_physics_frames() - phase_started_tick)
		)
		# The OS can already have focused the window before _initialize.
		# Do not mix foreground and background pacing in an unattended run.
		var previous_cap := Engine.max_fps
		Engine.max_fps = 30
		var deadline := Time.get_ticks_msec() + 45000
		while root.has_focus() and Time.get_ticks_msec() < deadline:
			await create_timer(0.1).timeout
		Engine.max_fps = previous_cap
		if root.has_focus():
			printerr("Unfocused trial could not establish background focus state")
			quit(2)
			return
	peer_chain_audit = "--peer-chain-audit" in args
	ai_profile = "--ai-profile" in args
	if peer_chain_audit:
		peer_chain_interval_ticks = maxi(1, roundi(Engine.physics_ticks_per_second / 4.0))
	var counts := POPULATIONS.duplicate()
	var cycles := 1
	var frame_rate := "app"
	var spark_budget := "full"
	var arena_layout := "open"
	var camera_size := 0.0
	for arg in args:
		if arg.begins_with("--population="):
			counts = [arg.trim_prefix("--population=").to_int()]
		elif arg.begins_with("--cycles="):
			cycles = arg.trim_prefix("--cycles=").to_int()
		elif arg.begins_with("--combo="):
			combo_weapon = arg.trim_prefix("--combo=")
		elif arg.begins_with("--combo-seconds="):
			var seconds := arg.trim_prefix("--combo-seconds=")
			if not seconds.is_valid_int() or seconds.to_int() < 1:
				printerr("--combo-seconds expects a positive integer")
				quit(2)
				return
			combo_seconds = float(seconds.to_int())
		elif arg.begins_with("--death-burst="):
			var count := arg.trim_prefix("--death-burst=")
			if not count.is_valid_int() or count.to_int() < 0:
				printerr("--death-burst expects a nonnegative integer")
				quit(2)
				return
			death_burst_size = count.to_int()
		elif arg == "--crowd-release":
			crowd_release_direction = "left"
		elif arg.begins_with("--crowd-release="):
			crowd_release_direction = arg.trim_prefix("--crowd-release=")
			if crowd_release_direction not in ["left", "right"]:
				printerr("Choose --crowd-release=left or right")
				quit(2)
				return
		elif arg.begins_with("--render-fps="):
			frame_rate = arg.trim_prefix("--render-fps=")
		elif arg.begins_with("--camera-size="):
			var size := arg.trim_prefix("--camera-size=")
			camera_size = size.to_float()
			if not size.is_valid_float() or camera_size < MechanicLab.MIN_CAMERA_SIZE or camera_size > MechanicLab.MAX_CAMERA_SIZE:
				printerr("--camera-size must be in the MechanicLab zoom range, 4.5 to 30 meters")
				quit(2)
				return
		elif arg.begins_with("--spark-budget="):
			spark_budget = arg.trim_prefix("--spark-budget=")
		elif arg.begins_with("--arena="):
			arena_layout = arg.trim_prefix("--arena=")
		elif arg.begins_with("--frame-trace="):
			frame_trace_path = arg.trim_prefix("--frame-trace=")
	crowd_rejump = "--crowd-rejump" in args
	if "--viewport-trace" in args:
		trace_device = RenderingServer.get_rendering_device()
		if trace_device == null or frame_trace_path.is_empty():
			printerr("--viewport-trace requires a RenderingDevice and --frame-trace=path")
			quit(2)
			return
	if crowd_rejump and crowd_release_direction.is_empty():
		crowd_release_direction = "left"
	if counts[0] not in POPULATIONS or cycles < 1:
		printerr("Use a supported population ", POPULATIONS, " and at least one cycle")
		quit(2)
		return
	refill_enabled = not args.has("--no-refill")
	if not refill_enabled and combo_weapon.is_empty():
		printerr("--no-refill requires --combo")
		quit(2)
		return
	if not combo_weapon.is_empty() and not COMBO_WEAPONS.has(combo_weapon):
		printerr("Choose a combo workload from ", COMBO_WEAPONS.keys())
		quit(2)
		return
	if death_burst_size >= 0 and (death_burst_size > counts.min() or not combo_weapon.is_empty()):
		printerr("--death-burst must fit every selected population and uses the simultaneous defeat workload")
		quit(2)
		return
	if not FRAME_RATES.has(frame_rate):
		printerr("Choose --render-fps=app, 30 or 60")
		quit(2)
		return
	if not SPARK_BUDGETS.has(spark_budget):
		printerr("Choose --spark-budget=full, balanced, low or off")
		quit(2)
		return
	if not ARENA_LAYOUTS.has(arena_layout):
		printerr("Choose --arena=open, wall, corner or step")
		quit(2)
		return
	var audio_enabled := "--combat-audio" in args
	voice_audit = "--voice-audit" in args
	if voice_audit and (not audio_enabled or combo_weapon != "copper"):
		printerr("--voice-audit requires --combat-audio and --combo=copper")
		quit(2)
		return
	var hide_contact_sparks := "--hide-contact-sparks" in args
	mossy_wave = "--hud-mossy" in args
	all_types = "--hud-all" in args
	if all_types and counts.min() < Zombies.MIXED_CROWD_BABY_INTERVAL:
		printerr("Use a full group of at least five for --hud-all")
		quit(2)
		return
	if all_types and mossy_wave:
		printerr("Choose either --hud-mossy or --hud-all")
		quit(2)
		return
	use_hud_spawn = all_types or mossy_wave or "--hud-spawn" in args
	var fixed_batches := "--fixed-hud-batches" in args
	if fixed_batches and not use_hud_spawn:
		printerr("--fixed-hud-batches needs a HUD spawn mode")
		quit(2)
		return
	gait_audit = "--gait-audit" in args
	view_audit = gait_audit or "--view-audit" in args
	zoom_sweep = "--zoom-sweep" in args
	late_draw_trial = "--late-draw-trial" in args
	if late_draw_trial and (DisplayServer.get_name() == "headless" or "--fixed-fps" in OS.get_cmdline_args()
			or combo_weapon.is_empty() or combo_seconds < COMBO_SECONDS or frame_trace_path.is_empty()
			or Engine.physics_ticks_per_second != 60):
		printerr("--late-draw-trial requires real-time rendering, 60 Hz physics, a 15s+ combo and --frame-trace")
		quit(2)
		return
	if zoom_sweep and (not view_audit or combo_weapon.is_empty() or combo_seconds < 4.0):
		printerr("--zoom-sweep requires --view-audit and --combo for at least four seconds")
		quit(2)
		return
	if view_audit and DisplayServer.get_name() == "headless":
		printerr("--view-audit requires a rendered viewport")
		quit(2)
		return
	if audio_enabled and AudioServer.get_driver_name() != "Dummy":
		printerr("The audio workload requires --audio-driver Dummy")
		quit(2)
		return
	record_soak_boundary("before_lab")
	lab = LAB.instantiate()
	if fixed_batches:
		# Install before _ready connects the Lab to the crowd.
		var original := lab.get_node("Zombies") as Zombies
		var replay := ReplayGroup.new()
		replay.corpse_lifetime = original.corpse_lifetime
		original.replace_by(replay)
		replay.name = "Zombies"
		original.free()
	root.add_child(lab)
	current_scene = lab
	root.size = RENDER_SIZE
	if camera_size > 0.0:
		lab.camera.size = camera_size
	var fps_picker := lab.get_node("HUD/FrameRate") as OptionButton
	var fps_index := fps_picker.get_item_index(FRAME_RATES[frame_rate])
	fps_picker.select(fps_index)
	fps_picker.item_selected.emit(fps_index)
	group = lab.get_node("Zombies")
	var gait := lab.get_node("HUD/ZombieGait") as OptionButton
	if "--md2-zombies" in args:
		gait.select(0)
		gait.item_selected.emit(0)
	if ai_profile:
		group.actor_script = ProfiledZombie
	if not group.full_actions_stuff_available or (lab.get_node("HUD/SpawnZombie") as Button).disabled:
		printerr("The population benchmark requires the verified private Lab assets and A&S 1.13")
		quit(2)
		return
	audio = lab.get_node("CombatAudio")
	var layout_id: int = ARENA_LAYOUTS[arena_layout]
	step_arena = layout_id == ArenaFixtures.STEP_LAYOUT
	var arena := lab.get_node("HUD/ArenaLayout") as OptionButton
	arena.item_selected.emit(layout_id)
	if lab.get_node("ArenaFixtures").get_child_count() != layout_id:
		printerr("Could not apply requested benchmark arena ", arena_layout)
		await release_lab(false)
		quit(2)
		return
	numbers = lab.get_node_or_null("CombatEffects/ZombieDamageNumbers")
	dust = lab.get_node_or_null("ZombieStepDust")
	sparks = lab.get_node_or_null("ContactSparks/Streaks")
	var spark_settings := lab.get_node("HUD/ImpactFxPanel/Rows")
	var spark_picker := spark_settings.get_node("ContactSparkQuality") as OptionButton
	var spark_index := spark_picker.get_item_index(SPARK_BUDGETS[spark_budget])
	if spark_index >= 0:
		spark_picker.select(spark_index)
		spark_picker.item_selected.emit(spark_index)
		if hide_contact_sparks:
			spark_settings.get_node("Opacity/Slider").value = 0.0
	elif spark_budget != "full" or hide_contact_sparks:
		printerr("The benchmark could not select the Lab spark budget")
		await release_lab(audio_enabled)
		quit(2)
		return
	(lab.get_node("HUD/CombatAudioToggle") as CheckButton).button_pressed = audio_enabled
	group.player_hit.connect(func(_damage: int): player_hits += 1)
	viewport = root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(viewport, true)
	viewport_begin_marker = "vp_begin_" + str(viewport.get_id())
	viewport_end_marker = "vp_end_" + str(viewport.get_id())
	hash_gameplay = "--hash-gameplay" in args
	if hash_gameplay or "--hash-state" in args:
		state_hasher = HashingContext.new()
		physics_frame.connect(sample_state_hash)
	physics_frame.connect(sample_physics_start)
	process_frame.connect(sample_frame)
	var physics_tail := PhysicsCallbackTail.new()
	physics_tail.process_physics_priority = 2147483647
	physics_tail.sample = sample_physics_tail
	physics_tail.process_priority = 2147483647
	physics_tail.process_tail = sample_process_tail
	lab.add_child(physics_tail)
	if view_audit:
		RenderingServer.frame_pre_draw.connect(sample_view)
	if not frame_trace_path.is_empty() or (DisplayServer.get_name() != "headless" and combo_weapon.is_empty()):
		RenderingServer.frame_pre_draw.connect(mark_pre_draw)
		RenderingServer.frame_post_draw.connect(mark_post_draw)
	var label := "headless" if DisplayServer.get_name() == "headless" else "rendered"
	await wait_ticks(90)
	if not combo_weapon.is_empty():
		var picker := lab.get_node("HUD/Weapon") as OptionButton
		var weapon: int = COMBO_WEAPONS[combo_weapon]
		if not frame_trace_path.is_empty():
			start_phase("equip")
		var equip_started := Time.get_ticks_usec()
		picker.select(weapon)
		picker.item_selected.emit(weapon)
		var equip_us := Time.get_ticks_usec() - equip_started
		if picker.selected != weapon:
			printerr("Could not equip the verified weapon for ", combo_weapon)
			await release_lab(audio_enabled)
			quit(2)
			return
		await wait_ticks(90)
		if not frame_trace_path.is_empty():
			finish_phase()
			print("POPULATION_EQUIP ", JSON.stringify({"weapon": combo_weapon, "dispatch_us": equip_us}))
	print("POPULATION_SETUP ", JSON.stringify({
		"populations": counts, "cycles": cycles, "output": label,
		"unfocused_window": unfocused and root.get_flag(Window.FLAG_NO_FOCUS),
		"viewport": [root.size.x, root.size.y], "physics_hz": Engine.physics_ticks_per_second,
		"fps_cap": Engine.max_fps,
		"fps_mode": frame_rate,
		"renderer": RenderingServer.get_current_rendering_method(),
		"adapter": RenderingServer.get_video_adapter_name(), "audio_driver": AudioServer.get_driver_name(),
		"combat_audio": audio_enabled, "corpse_seconds": group.corpse_lifetime,
		"combo_weapon": combo_weapon, "arena": arena_layout,
		"zombie_animation": gait.get_item_text(gait.selected),
		"spawn_mode": "hud" if use_hud_spawn else "direct", "fixed_hud_batches": fixed_batches,
		"spark_budget": spark_budget, "contact_sparks_visible": sparks != null and not hide_contact_sparks and spark_budget != "off",
	}))
	for pass_index in cycles:
		cycle = pass_index + 1
		for count: int in counts:
			population = count
			verified_gaits.clear()
			measured_gait = false
			await run_population()
			if gait_audit and all_types:
				for kind in ["adult", "baby", "mossy"]:
					if not verified_gaits.has(kind):
						failures.append("No continuous visible stride moving both legs for " + kind)
			if gait_audit and not measured_gait:
				failures.append("No visible grounded stride sampled during gait audit")
			record_soak_boundary("after_population")
			if not failures.is_empty():
				break
		if not failures.is_empty():
			break
	if trace_device != null:
		# Finish the last in-flight draws outside the timed phases. Missing
		# timestamps must not hang a run or trigger a blocking device sync.
		if phase.is_empty() and failures.is_empty():
			for i in mini(8, trace_device.get_frame_delay() + 1):
				if matched_viewports >= traced_draws:
					break
				await RenderingServer.frame_post_draw
				_read_viewport_trace()
		print("POPULATION_VIEWPORT ", JSON.stringify({"draws": traced_draws, "matched": matched_viewports}))
		if matched_viewports == 0:
			failures.append("No root viewport timestamps matched the recorded draws")
	if not frame_trace_path.is_empty() and not save_frame_trace():
		failures.append("Could not save frame trace to " + frame_trace_path)
	await release_lab(audio_enabled)
	record_soak_boundary("after_release")
	OS.remove_logger(runtime_errors)
	if runtime_errors.count:
		failures.append("%d runtime errors, first at %s" % [runtime_errors.count, runtime_errors.first])
	print("POPULATION_END ", JSON.stringify({"failures": failures}))
	quit(0 if failures.is_empty() else 1)

func release_lab(audio_enabled: bool) -> void:
	if RenderingServer.frame_pre_draw.is_connected(sample_view):
		RenderingServer.frame_pre_draw.disconnect(sample_view)
	lab.free()
	if not audio_enabled:
		return
	# Godot fades stopped playbacks on the mixer thread and releases their
	# references on a subsequent main-loop update. Fixed-FPS sim time can
	# finish the benchmark before the real-time mixer gets another turn.
	var started := Time.get_ticks_usec()
	var deadline := started + 250000
	var last_mix := started
	var mixes := 0
	while mixes < 2 and Time.get_ticks_usec() < deadline:
		OS.delay_msec(1)
		await process_frame
		var mixed_at := Time.get_ticks_usec() - roundi(AudioServer.get_time_since_last_mix() * 1000000.0)
		if mixed_at > last_mix + 1000:
			last_mix = mixed_at
			mixes += 1
	await process_frame
	if mixes < 2:
		failures.append("The real-time audio mixer did not advance after the Lab was freed")
	print("POPULATION_AUDIO_DRAIN ", JSON.stringify({"mixes": mixes,
		"elapsed_ms": (Time.get_ticks_usec() - started) / 1000.0}))

func run_population() -> void:
	lab.reset_player()
	lab.player_health = FIXTURE_HP
	group._spawn_serial = 0
	await measure("empty", 60)
	if step_arena and not await climb_stone_step():
		failures.append("%d: The player did not step onto the stone platform" % population)
		return
	if use_hud_spawn:
		if not await spawn_from_hud():
			return
		await measure("spawn_settle", 70)
	else:
		var baby_count := 0
		start_phase("spawn")
		var spawn_started := Time.get_ticks_usec()
		for i in population:
			var baby := (i + 1) % Zombies.MIXED_CROWD_BABY_INTERVAL == 0
			if not group.spawn(lab.player, Basis.IDENTITY, lab.get_node("CombatEffects"), combo_weapon.is_empty(), baby):
				failures.append("%d: Could only spawn %d zombies" % [population, i])
				return
			baby_count += int(baby)
		print("POPULATION_SPAWN ", JSON.stringify({
			"population": population, "cycle": cycle,
			"adults": population - baby_count, "babies": baby_count,
			"spawn_dispatch_ms": (Time.get_ticks_usec() - spawn_started) / 1000.0,
		}))
		await wait_ticks(70)
		finish_phase()
	if not step_arena:
		Input.action_press("move_backward")
	await measure("chase", 120)
	Input.action_release("move_backward")
	player_hits = 0
	await measure("melee", 300)
	if group.get_child_count() != population or player_hits == 0:
		failures.append("%d: Expected a complete live crowd and at least one melee hit" % population)
		return
	if not crowd_release_direction.is_empty():
		await run_crowd_release()
	if not combo_weapon.is_empty():
		await run_held_combo()
		start_phase("cleanup")
		var remaining := group.get_children()
		var release_started := Time.get_ticks_usec()
		for zombie in remaining:
			zombie.free()
		print("POPULATION_RELEASE ", JSON.stringify({
			"population": population, "cycle": cycle, "released": remaining.size(),
			"dispatch_ms": (Time.get_ticks_usec() - release_started) / 1000.0,
		}))
		await wait_ticks(120)
		finish_phase()
		return

	# Inject a simultaneous burst at the Lab's confirmed-contact entry point.
	# This exercises damage, death, sound and VFX on the real living poses.
	# The fixture deliberately bypasses melee targeting and range checks.
	var burst_size := death_burst_size if death_burst_size >= 0 else population
	var targets := group.get_children()
	var prior_melee_hits := player_hits
	start_phase("death")
	death_burst_callbacks_end_us = 0
	death_process_start_us = 0
	death_process_end_us = 0
	death_first_draw_start_us = 0
	death_first_draw_end_us = 0
	death_draw_intervals.clear()
	var hit_started := Time.get_ticks_usec()
	for i in burst_size:
		var zombie := targets[i] as Zombie
		group._apply_contact(zombie, zombie.combat_center(), "Attack3", 2,
			group._spawn_serial, Zombies.SABRE_STRIKES[2], Vector3.RIGHT, false, lab.player.global_position)
	var hit_dispatched := Time.get_ticks_usec()
	await physics_frame
	# The state digest walks every bone synchronously before this await resumes.
	# Stop at signal entry, reporting the optional verification pass separately.
	var next_tick := hash_start_us if state_hasher != null else physics_tick_started_us
	var digest_us := physics_tick_started_us - next_tick
	var callbacks_split := death_burst_callbacks_end_us >= hit_dispatched and death_burst_callbacks_end_us <= next_tick
	var activation_callbacks_ms: Variant = null
	var after_callbacks_ms: Variant = null
	if callbacks_split:
		activation_callbacks_ms = (death_burst_callbacks_end_us - hit_dispatched) / 1000.0
		after_callbacks_ms = (next_tick - death_burst_callbacks_end_us) / 1000.0
	# Several physics ticks can precede a draw. Never attribute a later
	# process callback to an interval in which it did not occur.
	var split := callbacks_split and death_process_start_us >= death_burst_callbacks_end_us \
			and death_process_end_us >= death_process_start_us and death_process_end_us <= next_tick
	var first_tick_ragdolls := count_active_ragdolls()
	if first_tick_ragdolls != burst_size:
		failures.append("%d: Expected %d ragdolls on the first tick, got %d" % [population, burst_size, first_tick_ragdolls])
	retirement_batches.clear()
	group.child_exiting_tree.connect(record_retirement)
	var active_ragdoll_ticks := first_tick_ragdolls
	for i in 119:
		await physics_frame
		active_ragdoll_ticks += count_active_ragdolls()
	group.child_exiting_tree.disconnect(record_retirement)
	finish_phase()
	var retired := 0
	for batch in retirement_batches:
		retired += batch.count
		if batch.count > Zombies.CORPSE_RELEASES_PER_FRAME:
			failures.append("%d: Corpse release budget exceeded at tick %d" % [population, batch.tick])
	if retired != burst_size or not group._expired_corpses.is_empty():
		failures.append("%d: Released %d/%d corpses with %d pending" % [
			population, retired, burst_size, group._expired_corpses.size()])
	var remaining := group.get_children()
	var living := 0
	for zombie: Zombie in remaining:
		living += int(zombie.health > 0)
	var result := {
		"population": population, "cycle": cycle, "prior_melee_hits": prior_melee_hits,
		"hit_dispatch_ms": (hit_dispatched - hit_started) / 1000.0,
		"after_dispatch_to_callbacks_end_ms": activation_callbacks_ms,
		"callbacks_end_to_next_physics_signal_ms": after_callbacks_ms,
		"callbacks_to_process_ms": (death_process_start_us - death_burst_callbacks_end_us) / 1000.0 if split else null,
		"process_callbacks_ms": (death_process_end_us - death_process_start_us) / 1000.0 if split else null,
		"process_tail_to_next_tick_ms": (next_tick - death_process_end_us) / 1000.0 if split else null,
		"next_tick_digest_ms": digest_us / 1000.0,
		"first_tick_living_ms": death_living_us / 1000.0 if ai_profile and callbacks_split else null,
		"first_tick_corpse_ms": death_corpse_us / 1000.0 if ai_profile and callbacks_split else null,
		"until_next_physics_signal_ms": (next_tick - hit_started) / 1000.0,
		"first_tick_ragdolls": first_tick_ragdolls, "active_ragdoll_ticks": active_ragdoll_ticks,
		"retirement_batches": retirement_batches,
		"survivors": living,
	}
	if death_burst_size >= 0:
		result["burst_size"] = burst_size
		result["survivor_melee_hits"] = player_hits - prior_melee_hits
	if DisplayServer.get_name() != "headless":
		if death_draw_intervals.is_empty() or death_first_draw_start_us < hit_started or death_first_draw_end_us < death_first_draw_start_us:
			failures.append("%d: The first draw after the burst was not measured" % population)
		else:
			# The first full interval also includes work before hit dispatch.
			# frame_post_draw signals CPU submission, not monitor presentation.
			result["first_draw_interval_ms"] = death_draw_intervals[0]
			result["slowest_draw_index"] = death_draw_intervals.find(death_draw_intervals.max())
			result["draw_count"] = death_draw_intervals.size()
			result["draw_intervals_ms"] = stats(death_draw_intervals)
			result["hit_to_first_draw_end_ms"] = (death_first_draw_end_us - hit_started) / 1000.0
			result["first_draw_window_ms"] = (death_first_draw_end_us - death_first_draw_start_us) / 1000.0
	print("POPULATION_DEATH ", JSON.stringify(result))
	var expected_survivors := population - burst_size
	if living != expected_survivors or remaining.size() != expected_survivors:
		failures.append("%d: Expected %d living survivors and no corpses, got %d living of %d actors"
			% [population, expected_survivors, living, remaining.size()])
	for zombie in remaining:
		zombie.queue_free()
	await measure("cleanup", 120)
	if group.get_child_count() != 0:
		failures.append("%d: Actors remain after the cleanup phase" % population)

func record_retirement(child: Node) -> void:
	if not child is Zombie or child.health > 0:
		return
	var frame := Engine.get_process_frames()
	var now := Time.get_ticks_usec()
	if retirement_batches.is_empty() or retirement_batches[-1].frame != frame:
		retirement_first_us = now
		retirement_batches.append({
			"frame": frame, "tick": Engine.get_physics_frames() - phase_started_tick,
			"count": 0, "exit_span_us": 0, "pending": group._expired_corpses.size(),
		})
	# First to last tree exit in this process frame. A single exit has
	# zero span. This excludes part of teardown and deferred GPU work.
	var batch := retirement_batches[-1]
	batch.count += 1
	batch.exit_span_us = now - retirement_first_us

func run_crowd_release() -> void:
	var start: Vector3 = lab.player.global_position
	var health_before: int = lab.player_health
	var actors := group.get_children()
	var waiting: Dictionary[Zombie, Vector3] = {}
	for zombie: Zombie in actors:
		if zombie._target_aggressive and zombie.global_position.distance_squared_to(start) > 2.0 ** 2 \
				and zombie.get_real_velocity().slide(Vector3.UP).length_squared() <= 0.10 ** 2:
			waiting[zombie] = zombie.global_position
	var starting_positions := waiting.duplicate()
	var resume_ticks: Array[float] = []
	var visible_chase_ticks := 0
	var blocked_walk_ticks := 0
	var player_left_floor := false
	var player_floor_recovered_tick := -1
	var player_capsule_support_ticks := 0
	var input_ticks := Engine.physics_ticks_per_second
	var side_action := &"move_right" if crowd_release_direction == "right" else &"move_left"
	var window_ticks := (12 if crowd_rejump else 2) * input_ticks
	var jump_start := start
	var jump_peak := 0.0
	var first_peak := 0.0
	var first_above_two_ticks := 0
	var landed_at := -1
	var second_jump_tick := 10 * input_ticks
	var waiting_at_rejump := 0
	start_phase("crowd_release")
	for tick in range(1, window_ticks + 1):
		var jump_tick := tick - second_jump_tick if tick > second_jump_tick else tick
		if jump_tick == 1:
			Input.action_press(side_action)
			Input.action_press("move_forward")
			Input.action_press("jump")
		await physics_frame
		var rise: float = lab.player.global_position.y - jump_start.y
		if landed_at < 0:
			jump_peak = maxf(jump_peak, rise)
			if tick <= second_jump_tick:
				first_peak = jump_peak
				first_above_two_ticks += int(rise > 2.0)
		var player_on_level: bool = lab.player.has_ground_support()
		if not player_on_level:
			player_left_floor = true
			player_capsule_support_ticks += int(lab.player.is_on_floor())
		elif player_left_floor and landed_at < 0:
			landed_at = jump_tick
			if tick <= second_jump_tick:
				player_floor_recovered_tick = tick
		if jump_tick == 3:
			Input.action_release("jump")
		if jump_tick == input_ticks + 1:
			Input.action_release(side_action)
			Input.action_release("move_forward")
		for zombie: Zombie in actors:
			if zombie._target_aggressive and zombie._target_visible:
				visible_chase_ticks += 1
				blocked_walk_ticks += int(zombie._blocked_walk)
			if waiting.has(zombie):
				var displacement := (zombie.global_position - waiting[zombie]).slide(Vector3.UP)
				if displacement.length_squared() > 0.15 ** 2:
					resume_ticks.append(tick)
					waiting.erase(zombie)
		if jump_tick == 2 * input_ticks and landed_at < 0:
			failures.append("%d: No takeoff and ground recovery by tick %d" % [population, tick])
		if crowd_rejump and (tick == 2 * input_ticks or tick == 3 * input_ticks \
				or tick == second_jump_tick or tick == window_ticks):
			var tracking := 0
			var peer_blocked := 0
			for zombie: Zombie in waiting:
				tracking += int(zombie._target_aggressive and zombie._target_visible)
				peer_blocked += int(zombie._blocking_zombie_id != 0)
			print("POPULATION_REJUMP ", JSON.stringify({
				"population": population, "cycle": cycle, "tick": tick,
				"waiting": waiting.size(), "tracking": tracking, "peer_blocked": peer_blocked,
				"jump": 1 if tick <= second_jump_tick else 2, "peak_m": jump_peak,
				"landing_tick_after_jump": landed_at,
				"travel_m": (lab.player.global_position - jump_start).slide(Vector3.UP).length(),
			}))
			if tick == second_jump_tick:
				# Keep the initial displacement origins so returning actors cannot
				# re-enter the queue and be mistaken for a prolonged wait.
				waiting_at_rejump = waiting.size()
				jump_start = lab.player.global_position
				jump_peak = 0.0
				player_left_floor = false
				landed_at = -1
	finish_phase()
	var finish: Vector3 = lab.player.global_position
	var closer := 0
	for zombie: Zombie in starting_positions:
		var before: Vector3 = (starting_positions[zombie] - finish).slide(Vector3.UP)
		var after := (zombie.global_position - finish).slide(Vector3.UP)
		closer += int(before.length() - after.length() > 0.15)
	var capped_resume_total := float(waiting.size() * window_ticks)
	for resumed_at: float in resume_ticks:
		capped_resume_total += resumed_at
	var capped_resume_mean := capped_resume_total / maxi(1, starting_positions.size())
	print("POPULATION_CROWD_RELEASE ", JSON.stringify({
		"population": population, "cycle": cycle, "direction": crowd_release_direction,
		"initial_waiting": starting_positions.size(), "window_ticks": window_ticks,
		"resumed": resume_ticks.size(), "resume_ticks": stats(resume_ticks),
		"resume_ticks_mean_capped": capped_resume_mean, "closer_to_player_at_end": closer,
		"visible_chase_actor_ticks": visible_chase_ticks, "blocked_walk_actor_ticks": blocked_walk_ticks,
		"player_floor_recovered_tick": player_floor_recovered_tick,
		"first_jump_peak_m": first_peak, "first_jump_above_2m_ticks": first_above_two_ticks,
		"player_capsule_support_ticks": player_capsule_support_ticks,
		"player_travel_m": (finish - start).slide(Vector3.UP).length(),
		"player_damage": health_before - lab.player_health,
		"resumed_after_rejump": waiting_at_rejump - waiting.size() if crowd_rejump else 0,
	}))

func climb_stone_step() -> bool:
	var bounds := ArenaFixtures.BOUNDS[ArenaFixtures.STEP_LAYOUT - 1]
	var center := bounds.get_center()
	var player = lab.player
	var start: Vector3 = player.position
	start.x = center.x
	player._reset_map_actor_at(start)
	player.scripted_input = true
	await wait_ticks(8)
	player.requested_run = false
	player.requested_direction = Vector2.UP
	var used_step_assist := false
	start_phase("climb_step")
	for i in 3 * Engine.physics_ticks_per_second:
		await physics_frame
		used_step_assist = used_step_assist or player.smooth_step_active
		if player.position.z <= center.z - 0.08 and player.is_on_floor() and not player.smooth_step_active:
			break
	player.requested_direction = Vector2.ZERO
	await wait_ticks(16)
	player.scripted_input = false
	finish_phase()
	var grounded: bool = player.is_on_floor()
	var on_platform: bool = absf(player.position.y - bounds.end.y) < 0.01 \
		and player.position.z < bounds.end.z and player.position.z > bounds.position.z
	print("POPULATION_STEP ", JSON.stringify({
		"population": population, "cycle": cycle, "height_m": player.position.y,
		"z_m": player.position.z, "grounded": grounded, "auto_step_used": used_step_assist,
	}))
	return grounded and on_platform and used_step_assist

static func replay_batches_match(count: int, batches: PackedInt32Array) -> bool:
	# We request the wave on physics_frame. The first process_frame
	# samples it before the Lab's first _process call.
	if batches.is_empty() or batches[0] != 0:
		return false
	for i in range(1, batches.size()):
		var expected := mini(count, MechanicLab.CROWD_SPAWN_LIMIT_PER_FRAME)
		if expected <= 0 or batches[i] != expected:
			return false
		count -= expected
	return count == 0

func spawn_from_hud() -> bool:
	if group is ReplayGroup:
		group.prepare_replay_wave(population, mossy_wave, all_types, audio)
	var size_picker := lab.get_node("HUD/CrowdSpawnCount") as OptionButton
	size_picker.select(size_picker.get_item_index(population))
	size_picker.item_selected.emit(size_picker.selected)
	var composition := lab.get_node("HUD/CrowdComposition") as OptionButton
	var kind := MechanicLab.CrowdComposition.MOSSY if mossy_wave else MechanicLab.CrowdComposition.MIXED
	composition.select(composition.get_item_index(MechanicLab.CrowdComposition.ALL_TYPES if all_types else kind))
	lab.get_node("HUD/BaseZombieToggle").button_pressed = combo_weapon.is_empty()
	var button := lab.get_node("HUD/SpawnCrowd") as Button
	var waited := 0
	var first_spawn := -1
	var batches := PackedInt32Array()
	var spawn_ticks := PackedInt32Array()
	var largest_batch := 0
	var count := 0
	start_phase("spawn")
	button.pressed.emit()
	while button.disabled and waited < 360:
		await process_frame
		waited += 1
		var current := group.get_child_count()
		batches.append(current - count)
		spawn_ticks.append(Engine.get_physics_frames() - phase_started_tick)
		largest_batch = maxi(largest_batch, current - count)
		count = current
		if first_spawn < 0 and count > 0:
			first_spawn = waited
	var mossy_count := group.get_children().filter(func(zombie: Zombie): return zombie.is_mossy).size()
	var baby_count := group.get_children().filter(func(zombie: Zombie): return zombie.is_baby).size()
	print("POPULATION_SPAWN ", JSON.stringify({
		"population": population, "cycle": cycle, "via_hud": true,
		"mossy": mossy_count, "adults": count - baby_count - mossy_count, "babies": baby_count,
		"batch_counts": batches, "batch_ticks": spawn_ticks, "first_spawn_frame": first_spawn, "spawn_frames": waited, "largest_batch": largest_batch,
		"spawn_wall_ms": (Time.get_ticks_usec() - phase_started_us) / 1000.0,
	}))
	finish_phase()
	if group is ReplayGroup and DisplayServer.get_name() == "headless" and not replay_batches_match(population, batches):
		failures.append("%d: Fixed headless HUD replay drifted from its batch schedule" % population)
		return false
	var expected_babies := 0 if mossy_wave else floori(float(population) / Zombies.MIXED_CROWD_BABY_INTERVAL)
	if (button.disabled or count != population or group._living_count != population
			or mossy_count != (expected_babies if all_types else (population if mossy_wave else 0)) or baby_count != expected_babies or largest_batch > MechanicLab.CROWD_SPAWN_LIMIT_PER_FRAME):
		failures.append("%d: HUD spawn produced %d zombies including %d babies" % [population, count, baby_count])
		return false
	return true

func run_held_combo() -> void:
	var attacks: Dictionary[int, String] = {}
	var contacts: Dictionary[int, int] = {}
	var kills := [0]
	var spawned := [0]
	var trace := ComboDigest.new()
	var gun = lab.player.rifle if combo_weapon == "copper" else null
	var serial_origin: int = gun._serial if gun != null else lab.player.combo.serial
	var last_serial := serial_origin
	# A short onset can finish inside one Dummy mixer buffer before the
	# next physics tick. Count accepted starts, not active slots or PCM peaks.
	var starts := [0, 0]
	# Count scheduling collisions separately. The silent driver can batch
	# several distinct render frames into a single audio buffer.
	var cadence := {"same_render": 0, "same_mix_estimate": 0, "min_gap_us": -1}
	var previous := [0, 0, 0]
	var audio = lab._combat_audio
	var count_voice := func(group_name: StringName):
		match group_name:
			&"rifle_Copper_shoot":
				var now := Time.get_ticks_usec()
				var render_frame := Engine.get_process_frames()
				var mix_time := now - roundi(AudioServer.get_time_since_last_mix() * 1000000.0)
				if starts[0] > 0:
					cadence.same_render += int(render_frame == previous[1])
					cadence.same_mix_estimate += int(absi(mix_time - previous[2]) < 1000)
					var gap: int = now - previous[0]
					if cadence.min_gap_us < 0 or gap < cadence.min_gap_us:
						cadence.min_gap_us = gap
				previous[0] = now
				previous[1] = render_frame
				previous[2] = mix_time
				starts[0] += 1
			&"rifle_Copper_flesh_hit": starts[1] += 1
	if voice_audit:
		audio.weapon_voice_started.connect(count_voice)
	var reload_ticks := 0
	var record_attack := func(_index, clip, serial):
		attacks[serial] = clip
		trace.append([Engine.get_physics_frames() - phase_started_tick, serial - serial_origin, clip])
	var record_contact := func(_point, _direction, _clip, _index, serial, lethal):
		contacts[serial] = contacts.get(serial, 0) + 1
		kills[0] += int(lethal)
		contacts_this_frame += 1
		deaths_this_frame += int(lethal)
		trace.append([Engine.get_physics_frames() - phase_started_tick, serial - serial_origin, lethal])
	var refill := func(): spawned[0] += refill_crowd(population + spawned[0])
	lab.player.attack_accepted.connect(record_attack)
	group.sabre_contact.connect(record_contact)
	if refill_enabled:
		physics_frame.connect(refill)
	player_hits = 0
	var fewest_living := population
	var peak_ragdolls := 0
	var soak := combo_seconds > COMBO_SECONDS
	var combo_ticks := roundi(combo_seconds * Engine.physics_ticks_per_second)
	var sample_ticks := SOAK_SAMPLE_INTERVAL_SECONDS * Engine.physics_ticks_per_second
	var initial_size: float = lab.camera.size
	var wheel := InputEventMouseButton.new()
	wheel.pressed = true
	var wheel_interval := maxi(1, roundi(Engine.physics_ticks_per_second / 12.0))
	start_phase("held_combo")
	press_attack(true)
	if soak:
		record_soak_sample(0, trace.count, count_active_ragdolls())
	for tick in range(1, combo_ticks + 1):
		if zoom_sweep and (tick - 1) % wheel_interval == 0:
			# Fourteen notches span the full zoom range. Pause briefly at each end.
			wheel.button_index = MOUSE_BUTTON_WHEEL_UP if (tick - 1) % (32 * wheel_interval) < 16 * wheel_interval else MOUSE_BUTTON_WHEEL_DOWN
			lab._unhandled_input(wheel)
		await physics_frame
		if gun != null:
			reload_ticks += int(gun.reload_time >= 0.0)
			if gun._serial != last_serial:
				record_attack.call(0, gun.CLIP, gun._serial)
				last_serial = gun._serial
		fewest_living = mini(fewest_living, group._living_count)
		var active_ragdolls := count_active_ragdolls() if group.get_child_count() > group._living_count else 0
		peak_ragdolls = maxi(peak_ragdolls, active_ragdolls)
		var defeated: bool = lab.player_health <= 0
		if soak and (tick % sample_ticks == 0 or tick == combo_ticks or defeated):
			record_soak_sample(tick, trace.count, active_ragdolls)
		if defeated:
			failures.append("%d: Player defeated after %d of %d combo ticks" % [population, tick, combo_ticks])
			break
		# Losing focus clears the synthetic E press. A partial workload can
		# already have enough kills to pass the damage checks below.
		var held: bool = gun.held if gun != null else lab.player.combo.held
		if not lab.player._e or not held:
			failures.append("%d: Held %s interrupted at tick %d/%d (E=%s, combo=%s)" % [
				population, combo_weapon, tick, combo_ticks, lab.player._e, held])
			break
	var elapsed_seconds := float(Engine.get_physics_frames() - phase_started_tick) / Engine.physics_ticks_per_second
	press_attack(false)
	finish_phase()
	if zoom_sweep:
		lab.camera.size = initial_size
		if closest_view > MechanicLab.MIN_CAMERA_SIZE or widest_view < MechanicLab.MAX_CAMERA_SIZE or view_returns == 0:
			failures.append("Zoom sweep did not cover both limits and a visible re-entry")
	if refill_enabled:
		physics_frame.disconnect(refill)
	lab.player.attack_accepted.disconnect(record_attack)
	group.sabre_contact.disconnect(record_contact)
	var damage_contacts := 0
	var splash_strikes := 0
	var peak_contacts := 0
	for count: int in contacts.values():
		damage_contacts += count
		splash_strikes += int(count > 1)
		peak_contacts = maxi(peak_contacts, count)
	if voice_audit:
		audio.weapon_voice_started.disconnect(count_voice)
		var muzzle_starts: int = starts[0]
		var hit_starts: int = starts[1]
		print("POPULATION_VOICES ", JSON.stringify({"cadence": cadence, "shots": attacks.size(), "muzzle_starts": muzzle_starts,
			"hits": contacts.size(), "hit_starts": hit_starts, "population": population, "cycle": cycle}))
		if muzzle_starts != attacks.size() or hit_starts != contacts.size():
			failures.append("Missing or duplicate Copper muzzle or contact voice during crowd combat")
	print("POPULATION_COMBO ", JSON.stringify({
		"population": population, "cycle": cycle, "weapon": combo_weapon, "seconds": elapsed_seconds,
		"reload_ticks": reload_ticks, "accepted_attacks": attacks.size(), "damaging_attacks": contacts.size(), "damage_contacts": damage_contacts,
		"multi_target_attacks": splash_strikes, "max_targets_per_attack": peak_contacts,
		"kills": kills[0], "reinforcements": spawned[0], "fewest_living": fewest_living,
		"refill_enabled": refill_enabled,
		"peak_ragdolls": peak_ragdolls, "incoming_hits": player_hits,
		"attack_contact_sha256": trace.finish(),
	}))
	if gun != null and (attacks.size() != gun._serial - serial_origin or (elapsed_seconds >= 6.0 and (reload_ticks == 0 or attacks.size() <= gun.capacity))):
		failures.append("Copper must fire through a full magazine, reload and resume")
	if attacks.size() < 5 or damage_contacts == 0 or kills[0] == 0:
		failures.append("%d: Held %s should produce repeated real attacks, hits and deaths" % [population, combo_weapon])
	if combo_weapon == "curved-greatsword" and population >= 50 and splash_strikes == 0:
		failures.append("The Curved Greatsword crowd should receive splash damage")
	# Let the remaining strike finish and allow the last corpses their natural deadline.
	await measure("combo_recovery", 120)
	if group.get_child_count() != group._living_count:
		failures.append("%d: Corpses remain after combo recovery" % population)

func soak_counters() -> Dictionary:
	return {
		"objects": int(Performance.get_monitor(Performance.OBJECT_COUNT)),
		"orphan_nodes": int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
		"resources": int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)),
		"static_bytes": int(Performance.get_monitor(Performance.MEMORY_STATIC)),
		"video_bytes": int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)),
	}

func record_soak_boundary(stage: String) -> void:
	if combo_seconds <= COMBO_SECONDS or combo_weapon.is_empty():
		return
	var sample := soak_counters()
	sample.merge({"stage": stage, "nodes": get_node_count(), "cycle": cycle, "population": population})
	print("POPULATION_BOUNDARY ", JSON.stringify(sample))

func record_soak_sample(tick: int, fixture_combat_events: int, ragdolls: int) -> void:
	var sample := {
		"cycle": cycle, "population": population, "tick": tick,
		"living": group._living_count, "ragdolls": ragdolls, "pending_corpse_releases": group._expired_corpses.size(),
		"player_hp": lab.player_health, "nodes": get_node_count(),
		"fixture_combat_events": fixture_combat_events,
		"fixture_frame_trace_rows": frame_trace_values.size() / FRAME_TRACE_COLUMNS.size(),
		"fixture_frame_trace_payload_bytes": frame_trace_values.size() * 8,
	}
	sample.merge(soak_counters())
	print("POPULATION_SOAK ", JSON.stringify(sample))

func refill_crowd(spawned_total: int) -> int:
	var missing := mini(population - group._living_count, MechanicLab.CROWD_SPAWN_LIMIT_PER_FRAME)
	if missing <= 0:
		return 0
	var started := Time.get_ticks_usec() if not frame_trace_path.is_empty() else 0
	# Refill by simulation tick so render cadence and wall-clock performance
	# cannot alter the encounter sequence. Normal Lab spawning keeps its budget.
	var facing := Basis(Vector3.UP, lab.player.visual.rotation.y)
	var effects := lab.get_node("CombatEffects") as Node3D
	var created := 0
	if all_types or mossy_wave or (missing > 1 and group.has_baby_spawn_assets()):
		var batch := group.spawn_batch(lab.player, facing, effects, false, missing,
			FIXED_TICK_SPAWN_DEADLINE, -1 if mossy_wave else spawned_total, mossy_wave or all_types)
		created = batch.count
	else:
		# Small populations can encounter their first baby during the replay.
		for i in missing:
			var baby := (spawned_total + i + 1) % Zombies.MIXED_CROWD_BABY_INTERVAL == 0
			if not group.spawn(lab.player, facing, effects, false, baby):
				break
			created += 1
	if started > 0:
		refill_us += Time.get_ticks_usec() - started
		refills += created
	return created

func press_attack(pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = KEY_E
	event.pressed = pressed
	root.push_input(event, true)

func wait_ticks(count: int) -> void:
	for i in count:
		await physics_frame

func count_active_ragdolls() -> int:
	var active := 0
	for zombie: Zombie in group.get_children():
		active += int(zombie.ragdoll.running)
	return active

func measure(name: String, ticks: int) -> void:
	start_phase(name)
	await wait_ticks(ticks)
	finish_phase()

func start_phase(name: String) -> void:
	next_late_draw = 0
	phase_trace_begin = frame_trace_values.size()
	if ai_profile:
		ProfiledZombie.reset_phase()
		sight_ms.clear()
		steering_ms.clear()
		detour_ms.clear()
		living_ms.clear()
		corpse_ms.clear()
		collision_ms.clear()
		pose_ms.clear()
		retry_ms.clear()
		retry_trace.clear()
		movement_trace.clear()
		previous_movement = Vector3i.ZERO
		ai_ms.clear()
	frame_ms.clear()
	physics_window_ms.clear()
	physics_callbacks_ms.clear()
	physics_remaining_ms.clear()
	step_begin_us = -1
	step_tail_us = -1
	step_window_ms.clear()
	step_callbacks_ms.clear()
	step_over_budget = 0
	callbacks_over_budget = 0
	physics_callbacks_in_frame_us = 0
	ticks_in_frame = 0
	render_cpu_ms.clear()
	render_gpu_ms.clear()
	draw_peak = 0
	memory_peak = 0
	gpu_memory_peak = 0
	dust_peak = 0
	sparks_peak = 0
	damage_glyph_peak = 0
	voices_peak = 0
	max_physics_ticks_per_frame = 0
	phase_draw_compiles = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW)
	phase_surface_compiles = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE)
	phase_started_us = Time.get_ticks_usec()
	phase_started_tick = Engine.get_physics_frames()
	phase = name
	peer_chain_counts.clear()
	pursuit_motion_counts.clear()
	peer_chain_sample_ticks = 0
	peer_chain_samples = 0
	view_samples = 0
	peak_zombies_in_frustum = 0
	full_population_frames = 0
	all_living_in_view_frames = 0
	peak_ragdolls_in_frustum = 0
	peak_living_and_ragdolls_in_frustum = 0
	visible_pending_poses = 0
	offscreen_pursuit_samples = 0
	pending_pursuit_samples = 0
	hidden_centers = 0
	stopped_clips.clear()
	stopped_max_ticks.clear()
	view_returns = 0
	closest_view = INF
	widest_view = 0.0
	visible_playback.clear()
	gait_groups.clear()
	edge_samples = 0
	edge_pending = 0
	edge_hidden = 0
	leg_samples = 0
	leg_drift = 0.0
	leg_drift_clip = &""
	leg_drift_slot = -1
	longest_visible_hold_ticks = 0
	hold_events = 0
	contact_holds = 0
	planted_holds = 0
	max_hold_displacement = 0.0
	longest_visible_hold_clip = &""
	longest_visible_hold_zombie = -1
	if state_hasher != null:
		state_hasher.start(HashingContext.HASH_SHA256)
		state_samples = 0
	if not frame_trace_path.is_empty():
		frame_trace_phase_index = frame_trace_phases.find(name)
		if frame_trace_phase_index < 0:
			frame_trace_phase_index = frame_trace_phases.size()
			frame_trace_phases.append(name)

func sample_physics_start() -> void:
	physics_tick_started_us = Time.get_ticks_usec()
	# A catch-up step closes the preceding one before the next state digest.
	close_physics_step(hash_start_us if state_hasher != null else physics_tick_started_us)
	if not phase.is_empty():
		step_begin_us = physics_tick_started_us
	if first_physics_us == 0:
		first_physics_us = physics_tick_started_us

func close_physics_step(end_us: int) -> void:
	# Only pair a start and a tail observed inside this phase. The window
	# includes engine work after callbacks, not just collision solver time.
	if step_begin_us >= 0 and step_tail_us >= step_begin_us and end_us >= step_tail_us:
		var total := end_us - step_begin_us
		var callbacks := step_tail_us - step_begin_us
		step_window_ms.append(total / 1000.0)
		step_callbacks_ms.append(callbacks / 1000.0)
		var hz := Engine.physics_ticks_per_second
		step_over_budget += int(total * hz > 1000000)
		callbacks_over_budget += int(callbacks * hz > 1000000)
	step_begin_us = -1
	step_tail_us = -1

func physics_step_report() -> Dictionary:
	return {"samples": step_window_ms.size(), "hz": Engine.physics_ticks_per_second,
		"window_ms": stats(step_window_ms), "callbacks_ms": stats(step_callbacks_ms),
		"over_budget": step_over_budget, "callbacks_over_budget": callbacks_over_budget}

func sample_state_hash() -> void:
	hash_start_us = Time.get_ticks_usec()
	if phase.is_empty():
		return
	if hash_gameplay:
		sample_gameplay_hash()
		return
	var sample: Array = [lab.player.global_transform, lab.player.velocity, lab.player_health, group.get_child_count()]
	for zombie: Zombie in group.get_children():
		var rig = zombie.ragdoll
		sample.append_array([zombie.global_transform, zombie.velocity, zombie.get_real_velocity(),
			zombie.is_on_floor(), zombie.is_on_wall(), zombie.health, zombie.animation.assigned_animation,
			zombie.animation.current_animation_position, zombie._last_seen_position, zombie._chase_detour,
			zombie._target_aggressive, zombie._target_visible, zombie._corpse_age, rig.running])
		for bone in rig.skeleton.get_bone_count():
			sample.append(rig.skeleton.get_bone_pose(bone))
		if rig.running:
			for body: PhysicalBone3D in rig.bodies.values():
				sample.append_array([body.global_transform, body.linear_velocity, body.angular_velocity])
	state_hasher.update(var_to_bytes(sample))
	state_samples += 1

func sample_gameplay_hash() -> void:
	# Camera LOD may legitimately change animation timestamps and disposal order.
	# Hash live actors in spawn order, including their physics and combat clocks.
	var sample: Array = [lab.player.global_transform, lab.player.velocity, lab.player_health, group._living_count]
	for zombie: Zombie in group.get_children():
		if zombie.health <= 0:
			continue
		sample.append_array([zombie._crowd_slot, zombie.is_baby, zombie.is_mossy,
			zombie.global_transform, zombie.velocity, zombie.get_real_velocity(),
			zombie.is_on_floor(), zombie.is_on_wall(), zombie.health, zombie._poise,
			zombie._knockback, zombie._knockback_control_left, zombie._attack_cooldown,
			zombie._last_seen_position, zombie._chase_detour, zombie._target_aggressive, zombie._target_visible])
	state_hasher.update(var_to_bytes(sample))
	state_samples += 1

func sample_physics_tail() -> void:
	if not phase.is_empty():
		# The phase can start between the physics signal and this callback.
		# Count only steps that contributed time to the active phase.
		ticks_in_frame += 1
		var now := Time.get_ticks_usec()
		step_tail_us = now
		physics_callbacks_in_frame_us += now - maxi(physics_tick_started_us, phase_started_us)
		if phase == "death" and Engine.get_physics_frames() == phase_started_tick:
			death_burst_callbacks_end_us = now
			death_living_us = ProfiledZombie.living_us
			death_corpse_us = ProfiledZombie.corpse_us
		if ai_profile:
			# Detours are nested inside steering. Report exclusive costs.
			sight_ms.append(ProfiledZombie.sight_us / 1000.0)
			steering_ms.append((ProfiledZombie.steering_us - ProfiledZombie.detour_us) / 1000.0)
			detour_ms.append(ProfiledZombie.detour_us / 1000.0)
			living_ms.append(ProfiledZombie.living_us / 1000.0)
			corpse_ms.append(ProfiledZombie.corpse_us / 1000.0)
			collision_ms.append(ProfiledZombie.collision_us / 1000.0)
			pose_ms.append(ProfiledZombie.pose_us / 1000.0)
			retry_ms.append(ProfiledZombie.retry_us / 1000.0)
			if not frame_trace_path.is_empty():
				retry_trace.append(ProfiledZombie.tick_retries)
				# The profiler maintains cumulative phase totals. Snapshot their
				# deltas on the same physics boundary as collision_ms.
				var totals := Vector3i(ProfiledZombie.movement_steps,
					ProfiledZombie.slide_limit_steps, ProfiledZombie.slide_limit_us)
				movement_trace.append(totals - previous_movement)
				previous_movement = totals
			ai_ms.append((ProfiledZombie.sight_us + ProfiledZombie.steering_us + ProfiledZombie.retry_us) / 1000.0)
			ProfiledZombie.reset_tick()
		if peer_chain_audit and phase in ["chase", "melee", "crowd_release", "held_combo"]:
			var elapsed_ticks := Engine.get_physics_frames() - phase_started_tick + 1
			if elapsed_ticks % peer_chain_interval_ticks == 0:
				sample_peer_chains()

func sample_peer_chains() -> void:
	peer_chain_sample_ticks += 1
	var visited: Dictionary[int, bool] = {}
	var target_position: Vector3 = lab.player.global_position
	for origin: Zombie in group.get_children():
		if origin.health <= 0 or not origin._target_aggressive or not origin._target_visible:
			continue
		var moving := origin.get_real_velocity().slide(Vector3.UP).length_squared() >= 0.10 ** 2
		var peer_blocked := origin._blocked_walk and origin._blocking_zombie_id != 0
		var offset_to_sighting := (origin._last_seen_position - origin.global_position).slide(Vector3.UP)
		var approach := origin._melee_approach + origin.MELEE_RANGE_TOLERANCE
		var state := origin._living_state(origin.animation.current_animation)
		if offset_to_sighting.length_squared() > approach * approach \
				and state != Zombie.ATTACK and state != Zombie.STAGGER and state != Zombie.SPAWN:
			# Count stationary pursuers even when they have stopped requesting motion.
			var motion := "moving" if moving else ("still_with_peer_blocker" if peer_blocked else "still_other")
			pursuit_motion_counts[motion] = pursuit_motion_counts.get(motion, 0) + 1
		if moving or not peer_blocked:
			continue
		var actor := origin
		var depth := 0
		var endpoint := "cycle"
		visited.clear()
		# Follow the recorded primary capsule contact. Chains are snapshots
		# and can terminate differently on the next sample.
		while not visited.has(actor.get_instance_id()):
			visited[actor.get_instance_id()] = true
			if not actor._blocked_walk or actor._blocking_zombie_id == 0:
				var offset := target_position - actor.global_position
				var radius := actor._melee_approach + actor.MELEE_RANGE_TOLERANCE
				var clip := actor._living_state(actor.animation.current_animation)
				if clip == Zombie.ATTACK:
					endpoint = "attack_recovery" if actor.animation.current_animation_position >= actor._attack_contact else "attack_windup"
				elif offset.slide(Vector3.UP).length_squared() <= radius * radius \
						and absf(offset.y) <= actor._melee_reach:
					endpoint = "at_approach_radius"
				elif actor.get_real_velocity().slide(Vector3.UP).length_squared() > 0.10 ** 2:
					endpoint = "moving_peer"
				elif not actor._target_visible:
					endpoint = "lost_sight"
				elif actor.is_on_wall() and has_fixed_wall_contact(actor):
					endpoint = "at_wall"
				else:
					endpoint = "stationary_peer"
				break
			depth += 1
			actor = instance_from_id(actor._blocking_zombie_id) as Zombie
			if actor == null or actor.health <= 0 or actor.is_queued_for_deletion():
				endpoint = "gone"
				break
		var key := "%s:%d" % [endpoint, depth]
		peer_chain_counts[key] = peer_chain_counts.get(key, 0) + 1
		peer_chain_samples += 1


func has_fixed_wall_contact(actor: Zombie) -> bool:
	# Godot's wall flag includes side contacts with other characters.
	var wall_limit := cos(actor.floor_max_angle)
	for index in actor.get_slide_collision_count():
		var slide := actor.get_slide_collision(index)
		for contact in slide.get_collision_count():
			var collider := slide.get_collider(contact)
			if not (collider is StaticBody3D or (collider is RigidBody3D and collider.freeze)):
				continue
			if absf(slide.get_normal(contact).dot(actor.up_direction)) < wall_limit:
				return true
	return false


func sample_process_tail() -> void:
	if phase == "death" and death_process_start_us > 0 and death_process_end_us == 0:
		death_process_end_us = Time.get_ticks_usec()

func sample_frame() -> void:
	var us := Time.get_ticks_usec()
	close_physics_step(us)
	if phase == "death" and death_burst_callbacks_end_us > 0 and death_process_start_us == 0:
		death_process_start_us = us
	# A phase can start partway through a frame. Exclude work done before that
	# boundary, including synchronous fixture setup or writing a previous trace.
	var frame_start_us := maxi(last_frame_us, phase_started_us)
	if not phase.is_empty() and last_frame_us > 0:
		frame_ms.append((us - frame_start_us) / 1000.0)
		if ticks_in_frame > 0:
			var physics_us := us - maxi(first_physics_us, frame_start_us)
			physics_window_ms.append(physics_us / 1000.0)
			physics_callbacks_ms.append(physics_callbacks_in_frame_us / 1000.0)
			# Solver, deferred work, and engine overhead can all contribute here.
			physics_remaining_ms.append((physics_us - physics_callbacks_in_frame_us) / 1000.0)
			max_physics_ticks_per_frame = maxi(max_physics_ticks_per_frame, ticks_in_frame)
	if not frame_trace_path.is_empty():
		record_frame_trace(us, frame_start_us)
	last_frame_us = us
	first_physics_us = 0
	ticks_in_frame = 0
	physics_callbacks_in_frame_us = 0
	if phase.is_empty():
		return
	render_cpu_ms.append(RenderingServer.viewport_get_measured_render_time_cpu(viewport))
	render_gpu_ms.append(RenderingServer.viewport_get_measured_render_time_gpu(viewport))
	draw_peak = maxi(draw_peak, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
	memory_peak = maxi(memory_peak, int(Performance.get_monitor(Performance.MEMORY_STATIC)))
	gpu_memory_peak = maxi(gpu_memory_peak, int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)))
	if dust != null:
		dust_peak = maxi(dust_peak, dust.multimesh.visible_instance_count)
	if sparks != null:
		sparks_peak = maxi(sparks_peak, sparks.multimesh.visible_instance_count)
	if numbers != null:
		damage_glyph_peak = maxi(damage_glyph_peak, numbers.multimesh.visible_instance_count)
	var playing := 0
	for voice in audio._voices:
		playing += int(voice.playing)
	voices_peak = maxi(voices_peak, playing)

func mark_pre_draw() -> void:
	if not frame_trace_path.is_empty() and is_instance_valid(lab):
		trace_camera_mm = roundi(lab.camera.size * 1000.0)
	pre_draw_us = Time.get_ticks_usec()
	if late_draw_trial and phase == "held_combo" and next_late_draw < LATE_DRAW_TICKS.size():
		var tick := Engine.get_physics_frames() - phase_started_tick
		if tick >= LATE_DRAW_TICKS[next_late_draw]:
			print("POPULATION_WAIT ", JSON.stringify({"tick": tick, "delay_ms": LATE_DRAW_MS[next_late_draw]}))
			OS.delay_msec(LATE_DRAW_MS[next_late_draw])
			next_late_draw += 1
	if phase == "death" and death_burst_callbacks_end_us > 0 and death_first_draw_start_us == 0:
		death_first_draw_start_us = pre_draw_us

# Conservative oriented-box test against the draw camera. Use the current
# animation, not dormant physical bones or the runtime visibility margin.
static func part_in_view(pose: Transform3D, half: Vector3, planes: Array[Plane]) -> bool:
	for plane in planes:
		var extent := (pose.basis.transposed() * plane.normal).abs().dot(half)
		if plane.distance_to(pose.origin) > extent:
			return false
	return true

func edge_in_view(zombie: Zombie, planes: Array[Plane]) -> bool:
	var rig := zombie.ragdoll
	var world := rig.skeleton.get_global_transform_interpolated()
	for part in rig._physical_parts:
		var bone := rig.skeleton.get_bone_global_pose(part.body.get_bone_id())
		if part_in_view(world * bone * part.body.body_offset, part.half_size, planes):
			return true
	return false

func sample_view() -> void:
	if phase.is_empty():
		return
	var camera: Camera3D = lab.camera
	var tick := Engine.get_physics_frames()
	var living := 0
	var planes: Array[Plane] = camera.get_frustum() if gait_audit else []
	var living_in_frustum := 0
	var ragdolls_in_frustum := 0
	for zombie: Zombie in group.get_children():
		if zombie.health <= 0:
			if zombie.ragdoll.running and zombie.is_visible_in_tree():
				# The living capsule stays at the hit location while the corpse moves.
				var chest: PhysicalBone3D = zombie.ragdoll.bodies.Chest
				ragdolls_in_frustum += int(camera.is_position_in_frustum(chest.get_global_transform_interpolated().origin))
			continue
		living += 1
		if not camera.is_position_in_frustum(zombie.combat_center()):
			if gait_audit and edge_in_view(zombie, planes):
				edge_samples += 1
				gait_group(zombie).edge_draws += 1
				edge_pending += int(zombie._background_pose_seconds > 0.0)
				if not zombie._mesh.is_visible_in_tree():
					edge_hidden += 1
				else:
					sample_visible_playback(zombie, tick)
				continue
			if zombie._target_aggressive and zombie.animation.current_animation in Zombie.WALK_STEP_NOTIFIES:
				offscreen_pursuit_samples += 1
				pending_pursuit_samples += int(zombie._background_pose_seconds > 0.0)
			continue
		if not zombie.is_visible_in_tree():
			hidden_centers += 1
			continue
		living_in_frustum += 1
		visible_pending_poses += int(zombie._background_pose_seconds > 0.0)
		sample_visible_playback(zombie, tick)
	closest_view = minf(closest_view, camera.size)
	widest_view = maxf(widest_view, camera.size)
	view_samples += 1
	peak_zombies_in_frustum = maxi(peak_zombies_in_frustum, living_in_frustum)
	full_population_frames += int(living_in_frustum == population)
	all_living_in_view_frames += int(living > 0 and living_in_frustum == living)
	peak_ragdolls_in_frustum = maxi(peak_ragdolls_in_frustum, ragdolls_in_frustum)
	peak_living_and_ragdolls_in_frustum = maxi(peak_living_and_ragdolls_in_frustum, living_in_frustum + ragdolls_in_frustum)

func gait_group(zombie: Zombie) -> GaitCoverage:
	var kind := "baby" if zombie.is_baby else ("mossy" if zombie.is_mossy else "adult")
	if not gait_groups.has(kind):
		gait_groups[kind] = GaitCoverage.new()
	return gait_groups[kind]

func gait_report() -> Dictionary:
	var result := {}
	for kind in gait_groups:
		var coverage: GaitCoverage = gait_groups[kind]
		result[kind] = coverage.report()
	return result

func sample_visible_legs(zombie: Zombie, playback: VisiblePlayback, clip: StringName, tick: int) -> void:
	if clip not in Zombie.WALK_STEP_NOTIFIES or not zombie.is_on_floor():
		playback.leg_tick = -1
		return
	var skeleton := zombie.ragdoll.skeleton
	if playback.left_id == -1:
		playback.left_id = skeleton.find_bone("J_L_Leg")
		playback.right_id = skeleton.find_bone("J_R_Leg")
		if playback.left_id < 0 or playback.right_id < 0:
			failures.append("Missing leg bones on slot %d" % zombie._crowd_slot)
			playback.left_id = -2
	if playback.left_id < 0:
		return
	measured_gait = true
	leg_samples += 1
	# Ignore root movement and torso bob. A running clock alone cannot prove
	# that a clip is bound to the right skeleton or moving either leg.
	var left := skeleton.get_bone_pose(playback.left_id)
	var right := skeleton.get_bone_pose(playback.right_id)
	var point := Vector2(zombie.global_position.x, zombie.global_position.z)
	var continuous := playback.leg_tick >= 0 and playback.last_draw == view_samples - 1 and playback.clip == clip
	var changed_left := continuous and not left.is_equal_approx(playback.left_pose)
	var changed_right := continuous and not right.is_equal_approx(playback.right_pose)
	if playback.asymmetric_stride(continuous, changed_left, changed_right):
		failures.append("%d %s: one leg held for 15 opposite-leg changes (%s, slot %d)"
			% [population, phase, clip, zombie._crowd_slot])
	gait_group(zombie).record(zombie.get_instance_id(), changed_left, changed_right)
	if not continuous or changed_left or changed_right:
		playback.leg_tick = tick
		playback.leg_anchor = point
		playback.left_pose = left
		playback.right_pose = right
	elif tick - playback.leg_tick >= 3:
		var drift := point.distance_to(playback.leg_anchor)
		if drift > leg_drift:
			leg_drift = drift
			leg_drift_clip = clip
			leg_drift_slot = zombie._crowd_slot

func sample_visible_playback(zombie: Zombie, tick: int) -> void:
	var id := zombie.get_instance_id()
	var playback := visible_playback.get(id) as VisiblePlayback
	if playback == null:
		playback = VisiblePlayback.new()
		visible_playback[id] = playback
	var clip := StringName(zombie.animation.current_animation)
	if clip == &"":
		var assigned := zombie.animation.assigned_animation
		stopped_clips[assigned] = stopped_clips.get(assigned, 0) + 1
	var position := zombie.animation.current_animation_position if clip != &"" else 0.0
	var stopped := clip == &""
	if stopped:
		clip = StringName("stopped:" + zombie.animation.assigned_animation)
	# Consecutive draws can share a physics tick. Reset on a visibility gap
	# so time spent outside the camera never counts as an on-screen hold.
	if gait_audit:
		sample_visible_legs(zombie, playback, clip, tick)
	if playback.last_draw != view_samples - 1 or playback.clip != clip or playback.position != position:
		playback.unchanged_since_tick = tick
		playback.reported = false
		playback.anchor = Vector2(zombie.global_position.x, zombie.global_position.z)
	if playback.last_draw >= 0 and playback.last_draw < view_samples - 1:
		view_returns += 1
	playback.last_draw = view_samples
	playback.clip = clip
	playback.position = position
	var held_ticks := tick - playback.unchanged_since_tick
	if stopped:
		stopped_max_ticks[clip] = maxi(stopped_max_ticks.get(clip, 0), held_ticks + 1)
	# Count each hold once, even if several draws share a tick. Track
	# horizontal drift separately from the duration of planted contacts.
	if held_ticks >= 3:
		if not playback.reported:
			playback.reported = true
			hold_events += 1
			contact_holds += int(zombie.is_on_wall() or zombie._blocked_walk)
			planted_holds += int(zombie._stationary_gait_phase >= 0.0)
		var point := Vector2(zombie.global_position.x, zombie.global_position.z)
		max_hold_displacement = maxf(max_hold_displacement, playback.anchor.distance_to(point))
	if held_ticks > longest_visible_hold_ticks:
		longest_visible_hold_ticks = held_ticks
		longest_visible_hold_clip = clip
		longest_visible_hold_zombie = zombie._crowd_slot

func mark_post_draw() -> void:
	post_draw_us = Time.get_ticks_usec()
	if phase == "death" and death_first_draw_start_us > 0:
		if death_first_draw_end_us == 0:
			death_first_draw_end_us = post_draw_us
		if previous_draw_end_us > 0:
			death_draw_intervals.append((post_draw_us - previous_draw_end_us) / 1000.0)
	previous_draw_end_us = post_draw_us

func record_frame_trace(now_us: int, frame_start_us: int) -> void:
	if not phase.is_empty() and last_frame_us > 0:
		# This interval includes the previous draw, then the current physics steps.
		# The rendering server measurements elsewhere can describe an earlier frame.
		var physics_start := maxi(first_physics_us, frame_start_us) if ticks_in_frame > 0 else now_us
		var draw_measured := frame_start_us <= pre_draw_us and pre_draw_us <= post_draw_us and post_draw_us <= physics_start
		# Store numeric samples without keeping a Variant array for each frame.
		# The exported phase name is resolved from its index after the run.
		var offset := frame_trace_values.size()
		frame_trace_values.resize(offset + FRAME_TRACE_COLUMNS.size())
		frame_trace_values[offset] = cycle
		frame_trace_values[offset + 1] = population
		frame_trace_values[offset + 2] = frame_trace_phase_index
		frame_trace_values[offset + 3] = Engine.get_physics_frames() - phase_started_tick
		frame_trace_values[offset + 4] = now_us - frame_start_us
		frame_trace_values[offset + 5] = pre_draw_us - frame_start_us if draw_measured else -1
		frame_trace_values[offset + 6] = post_draw_us - pre_draw_us if draw_measured else -1
		frame_trace_values[offset + 7] = physics_start - post_draw_us if draw_measured else -1
		frame_trace_values[offset + 8] = now_us - physics_start
		frame_trace_values[offset + 9] = ticks_in_frame
		frame_trace_values[offset + 10] = refill_us
		frame_trace_values[offset + 11] = refills
		frame_trace_values[offset + 12] = contacts_this_frame
		frame_trace_values[offset + 13] = deaths_this_frame
		frame_trace_values[offset + 14] = physics_callbacks_in_frame_us
		frame_trace_values[offset + 15] = now_us - physics_start - physics_callbacks_in_frame_us
		# The phase-relative frame can omit work before a burst started.
		frame_trace_values[offset + 16] = now_us - last_frame_us
		# The viewport counters can lag the submitted frame. Preserve the raw
		# readings alongside cumulative phase counts for cross-frame analysis.
		frame_trace_values[offset + 17] = trace_camera_mm if draw_measured else -1
		frame_trace_values[offset + 18] = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW) - phase_draw_compiles
		frame_trace_values[offset + 19] = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE) - phase_surface_compiles
		frame_trace_values[offset + 20] = roundi(RenderingServer.viewport_get_measured_render_time_gpu(viewport) * 1000.0)
		frame_trace_values[offset + 21] = roundi(RenderingServer.viewport_get_measured_render_time_cpu(viewport) * 1000.0)
		# Sum just the ticks in this frame. AI includes detours, and living
		# actor time includes AI, movement and pose evaluation.
		if ai_profile:
			for step in range(living_ms.size() - ticks_in_frame, living_ms.size()):
				frame_trace_values[offset + 22] += roundi(living_ms[step] * 1000.0)
				frame_trace_values[offset + 23] += roundi(corpse_ms[step] * 1000.0)
				frame_trace_values[offset + 24] += roundi(ai_ms[step] * 1000.0)
				frame_trace_values[offset + 25] += roundi(collision_ms[step] * 1000.0)
				frame_trace_values[offset + 26] += roundi(pose_ms[step] * 1000.0)
				frame_trace_values[offset + 27] += roundi(detour_ms[step] * 1000.0)
				# These costs nest inside collision_us, not the AI decision timer.
				frame_trace_values[offset + 28] += retry_trace[step].x
				frame_trace_values[offset + 29] += retry_trace[step].y
				frame_trace_values[offset + 30] += retry_trace[step].z
				frame_trace_values[offset + MOVEMENT_COLUMN] += movement_trace[step].x
				frame_trace_values[offset + MOVEMENT_COLUMN + 1] += movement_trace[step].y
				frame_trace_values[offset + MOVEMENT_COLUMN + 2] += movement_trace[step].z
		else:
			for column in range(MOVEMENT_COLUMN, FRAME_TRACE_COLUMNS.size()):
				frame_trace_values[offset + column] = -1
			for column in range(22, DRAW_START_COLUMN):
				frame_trace_values[offset + column] = -1
		frame_trace_values[offset + DRAW_START_COLUMN] = pre_draw_us if draw_measured else -1
		traced_draws += int(draw_measured)
		for column in range(DRAW_START_COLUMN + 1, MOVEMENT_COLUMN):
			frame_trace_values[offset + column] = -1
	if trace_device != null:
		_read_viewport_trace()
	trace_camera_mm = -1
	pre_draw_us = -1
	post_draw_us = -1
	refill_us = 0
	refills = 0
	contacts_this_frame = 0
	deaths_this_frame = 0

# RenderingDevice returns the timestamps from an earlier submission. The
# clocks used by the GPU and the CPU have different origins and units.
# Reuse Godot's viewport markers without forcing a device sync or readback.
func _read_viewport_trace() -> void:
	var frame := trace_device.get_captured_timestamps_frame()
	if frame == last_timestamp_frame:
		return
	last_timestamp_frame = frame
	var first := -1
	for i in trace_device.get_captured_timestamps_count():
		var marker := trace_device.get_captured_timestamp_name(i)
		if marker == viewport_begin_marker:
			first = i
		elif marker == viewport_end_marker and first >= 0:
			_match_viewport_trace(trace_device.get_captured_timestamp_cpu_time(first),
				trace_device.get_captured_timestamp_cpu_time(i),
				trace_device.get_captured_timestamp_gpu_time(first),
				trace_device.get_captured_timestamp_gpu_time(i))
			return

func _match_viewport_trace(begin_us: int, end_us: int, gpu_begin_ns: int, gpu_end_ns: int) -> void:
	if end_us < begin_us or begin_us < 0:
		return
	var stride := FRAME_TRACE_COLUMNS.size()
	# Skip incomplete phase boundaries. Never attach a missed or repeated
	# sample to the next row, even when the physics tick number is the same.
	var last := frame_trace_values.size() - stride
	for offset in range(last, maxi(-1, last - 8 * stride), -stride):
		var base := offset + DRAW_START_COLUMN
		var start := frame_trace_values[base]
		if start < 0 or start > begin_us:
			continue
		var finish := start + frame_trace_values[offset + 6]
		if end_us > finish or frame_trace_values[base + 1] >= 0:
			return
		frame_trace_values[base + 1] = begin_us - start
		frame_trace_values[base + 2] = end_us - begin_us
		frame_trace_values[base + 3] = finish - end_us
		if gpu_begin_ns > 0 and gpu_end_ns >= gpu_begin_ns:
			frame_trace_values[base + 4] = roundi((gpu_end_ns - gpu_begin_ns) / 1000.0)
		matched_viewports += 1
		return

func save_frame_trace() -> bool:
	var file := FileAccess.open(frame_trace_path, FileAccess.WRITE)
	if file == null:
		return false
	var header := JSON.stringify({
		"columns": FRAME_TRACE_COLUMNS, "fps_cap": Engine.max_fps, "ai_profile": ai_profile,
		"refill_enabled": refill_enabled,
		"viewport_trace": trace_device != null, "matched_viewports": matched_viewports, "traced_draws": traced_draws,
		"physics_hz": Engine.physics_ticks_per_second, "late_draw_trial": late_draw_trial,
	})
	if not file.store_string(header.trim_suffix("}") + ",\"rows\":["):
		return false
	var row: Array = []
	row.resize(FRAME_TRACE_COLUMNS.size())
	for offset in range(0, frame_trace_values.size(), row.size()):
		for index in row.size():
			row[index] = frame_trace_values[offset + index]
		row[2] = frame_trace_phases[frame_trace_values[offset + 2]]
		var separator := "" if offset == 0 else ","
		if not file.store_string(separator + JSON.stringify(row)):
			return false
	if not file.store_string("]}"):
		return false
	file.flush()
	return file.get_error() == OK

# Evaluate in sample order before stats() sorts the samples.
# A 1.5-period gap avoids counting normal frame limiter jitter as a hitch.
func frame_pacing(samples: Array[float], fps: int) -> Dictionary:
	if fps <= 0 or samples.is_empty():
		return {}
	var threshold := 1500.0 / fps
	var count := 0
	var consecutive := 0
	var longest := 0
	for ms in samples:
		if ms >= threshold:
			count += 1
			consecutive += 1
			longest = maxi(longest, consecutive)
		else:
			consecutive = 0
	return {"cap": fps, "threshold_ms": threshold, "slow_frames": count, "longest_run": longest}

# Trace intervals span the previous draw and this frame's physics. The gap
# can include frame limiting, presentation waits and scheduling delays.
func trace_pacing(threshold_us := 25000) -> Dictionary:
	if frame_trace_path.is_empty():
		return {}
	var stride := FRAME_TRACE_COLUMNS.size()
	var slow := 0
	var measured := 0
	var gap_dominant := 0
	var multiple_ticks := 0
	var long_draws := 0
	var long_physics := 0
	var both := 0
	var late_starts := 0
	var late_start_catchups := 0
	var with_contact := 0
	var with_refill := 0
	for offset in range(phase_trace_begin, frame_trace_values.size(), stride):
		var elapsed := frame_trace_values[offset + 4]
		if elapsed < threshold_us:
			continue
		slow += 1
		var gap := frame_trace_values[offset + 7]
		measured += int(gap >= 0)
		gap_dominant += int(gap * 2 >= elapsed)
		var steps := frame_trace_values[offset + 9]
		var physics_us := frame_trace_values[offset + 8]
		# These are wall-clock windows. A long draw can include a wait,
		# and a subsequent multi-step solve can amplify the same hitch.
		var draw_late := frame_trace_values[offset + 6] >= threshold_us
		var physics_late := physics_us >= threshold_us
		long_draws += int(draw_late)
		long_physics += int(physics_late)
		both += int(draw_late and physics_late)
		multiple_ticks += int(steps > 1)
		if steps > 0 and elapsed - physics_us >= threshold_us:
			late_starts += 1
			late_start_catchups += int(steps > 1)
		with_contact += int(frame_trace_values[offset + 12] > 0)
		with_refill += int(frame_trace_values[offset + 11] > 0)
	return {"threshold_us": threshold_us, "frames": slow, "measured_draws": measured,
		"draw_over_budget": long_draws, "physics_over_budget": long_physics, "both_over_budget": both,
		"late_before_first_step": late_starts, "multi_step_after_late_start": late_start_catchups,
		"gap_at_least_half": gap_dominant, "multiple_ticks": multiple_ticks,
		"with_contact": with_contact, "with_refill": with_refill}

# Compare like-sized physics workloads immediately before a burst of extra
# ticks. At 30 FPS with 60 Hz physics, two steps are ordinary, not catch-up.
# Inspect only completed intervals in this phase, after timing has stopped.
func trace_lead_frames(fps: int, physics_hz: int) -> Dictionary:
	if frame_trace_path.is_empty() or fps <= 0 or physics_hz < fps or physics_hz % fps != 0:
		return {}
	var regular := roundi(float(physics_hz) / fps)
	var stride := FRAME_TRACE_COLUMNS.size()
	var fields := ["frame_us", "physics_us", "physics_callbacks_us"]
	if ai_profile:
		fields.append_array(["ai_us", "collision_us", "pose_us", "corpse_us",
			"retry_attempts", "retry_motion_us", "retry_pinned_us"])
	var columns: Array[int] = []
	for field in fields:
		columns.append(FRAME_TRACE_COLUMNS.find(field))
	var groups := [{"frames": 0}, {"frames": 0}]
	var steps := FRAME_TRACE_COLUMNS.find("physics_ticks")
	var interval := FRAME_TRACE_COLUMNS.find("process_interval_us")
	for offset in range(phase_trace_begin, frame_trace_values.size() - stride, stride):
		if frame_trace_values[offset + steps] != regular \
				or frame_trace_values[offset + interval] != frame_trace_values[offset + columns[0]]:
			continue
		var following := frame_trace_values[offset + stride + steps]
		if following < regular:
			continue
		var result: Dictionary = groups[int(following > regular)]
		result.frames += 1
		for i in columns.size():
			result[fields[i]] = result.get(fields[i], 0) + frame_trace_values[offset + columns[i]]
	for result in groups:
		if result.frames > 0:
			for field in fields:
				result[field] = float(result[field]) / result.frames
	return {"regular_steps": regular, "before_regular_mean": groups[0], "before_extra_steps_mean": groups[1]}

func finish_phase() -> void:
	var seconds := (Time.get_ticks_usec() - phase_started_us) / 1000000.0
	var ticks := Engine.get_physics_frames() - phase_started_tick
	if late_draw_trial and phase == "held_combo" and next_late_draw != LATE_DRAW_MS.size():
		failures.append("Incomplete late-draw trial")
	var pacing := frame_pacing(frame_ms, Engine.max_fps)
	var trace_25ms := trace_pacing()
	var trace_at_cap := {}
	if not pacing.is_empty():
		var threshold_us := ceili(1500000.0 / Engine.max_fps)
		trace_at_cap = trace_25ms if threshold_us == 25000 else trace_pacing(threshold_us)
	print("POPULATION_PHASE ", JSON.stringify({
		"frame_pacing": pacing, "trace_25ms": trace_25ms, "trace_at_cap": trace_at_cap,
		"trace_lead": trace_lead_frames(Engine.max_fps, Engine.physics_ticks_per_second),
		"cycle": cycle, "population": population, "phase": phase,
		"samples": frame_ms.size(), "wall_seconds": seconds, "physics_ticks": ticks,
		"artificial_waits": next_late_draw, "step_limit_at_end": Engine.max_physics_steps_per_frame,
		"simulation_to_wall": ticks / (Engine.physics_ticks_per_second * maxf(seconds, 0.000001)),
		"physics_step": physics_step_report(),
		"render_fps": frame_ms.size() / maxf(seconds, 0.000001),
		"frame_ms": stats(frame_ms), "physics_window_ms": stats(physics_window_ms),
		"physics_callbacks_ms": stats(physics_callbacks_ms), "physics_remaining_ms": stats(physics_remaining_ms),
		"max_physics_ticks_per_frame": max_physics_ticks_per_frame,
		"render_cpu_ms": stats(render_cpu_ms), "render_gpu_ms": stats(render_gpu_ms),
		"draw_pipeline_compiles": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW) - phase_draw_compiles,
		"surface_pipeline_compiles": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE) - phase_surface_compiles,
		"peak_draws": draw_peak, "peak_static_bytes": memory_peak, "peak_video_bytes": gpu_memory_peak,
		"peak_zombie_dust": dust_peak, "peak_contact_sparks": sparks_peak, "peak_damage_glyphs": damage_glyph_peak,
		"peak_shared_combat_voices": voices_peak, "nodes": get_node_count(),
	}))
	if view_audit:
		# A foot can stay planted briefly against another capsule. Flag long
		# holds even without drift, and sliding even before that timeout.
		var hold_seconds := float(longest_visible_hold_ticks) / Engine.physics_ticks_per_second
		if hold_seconds >= 0.25 or max_hold_displacement >= 0.10:
			failures.append("%d %s: visible pose hold %.3f s (%s, slot %d), peak drift across holds %.3f m"
				% [population, phase, hold_seconds, longest_visible_hold_clip, longest_visible_hold_zombie, max_hold_displacement])
		for kind in gait_groups:
			if not gait_groups[kind].moving.is_empty():
				verified_gaits[kind] = true
		if edge_pending or edge_hidden:
			failures.append("%d %s: %d pending and %d hidden edge poses" % [population, phase, edge_pending, edge_hidden])
		if gait_audit and leg_drift >= 0.10:
			failures.append("%d %s: frozen legs moving %.3f m (%s, slot %d)"
				% [population, phase, leg_drift, leg_drift_clip, leg_drift_slot])
		if hidden_centers > 0 or visible_pending_poses > 0:
			failures.append("%d %s: %d hidden centers, %d deferred visible poses"
				% [population, phase, hidden_centers, visible_pending_poses])
		print("POPULATION_VIEW ", JSON.stringify({
			"cycle": cycle, "population": population, "phase": phase, "draw_samples": view_samples,
			"gait_groups": gait_report(),
			"edge_samples": edge_samples, "edge_pending": edge_pending, "edge_hidden": edge_hidden,
			"leg_samples": leg_samples, "held_leg_drift_m": leg_drift, "leg_clip": leg_drift_clip,
			"view_returns": view_returns, "zoom_range": [closest_view, widest_view] if view_samples else [],
			"camera_size": lab.camera.size, "peak_centers_in_frustum": peak_zombies_in_frustum,
			"hidden_center_samples": hidden_centers, "stopped_clip_samples": stopped_clips,
			"longest_stopped_ticks": stopped_max_ticks,
			"full_population_frames": full_population_frames, "visible_pending_pose_samples": visible_pending_poses,
			"offscreen_pursuit_samples": offscreen_pursuit_samples, "pending_pursuit_samples": pending_pursuit_samples,
			"all_living_in_view_frames": all_living_in_view_frames,
			"peak_ragdoll_centers_in_frustum": peak_ragdolls_in_frustum,
			"peak_living_and_ragdoll_centers_in_frustum": peak_living_and_ragdolls_in_frustum,
			"longest_visible_hold_ticks": longest_visible_hold_ticks,
			"holds_3_ticks": hold_events, "contact_holds": contact_holds,
			"planted_holds": planted_holds, "max_hold_drift_m": max_hold_displacement,
			"longest_visible_hold_clip": longest_visible_hold_clip,
			"longest_visible_hold_zombie": longest_visible_hold_zombie,
		}))
	if ai_profile:
		print("POPULATION_AI ", JSON.stringify({
			"cycle": cycle, "population": population, "phase": phase, "ticks": ai_ms.size(),
			"living_actor_ms": stats(living_ms), "corpse_actor_ms": stats(corpse_ms),
			"ai_ms": stats(ai_ms), "sight_ms": stats(sight_ms), "steering_ms": stats(steering_ms),
			"collision_ms": stats(collision_ms),
			"movement": ProfiledZombie.movement_counts(),
			"pose_ms": stats(pose_ms),
			"detour_ms": stats(detour_ms), "retry_decision_ms": stats(retry_ms),
			"sight_updates": ProfiledZombie.sight_samples, "detour_calls": ProfiledZombie.path_samples,
			"packed_retries_saved": ProfiledZombie.packed_saved,
			"deferred_steps": ProfiledZombie.held, "retries": ProfiledZombie.retry_counts(),
		}))
	if peer_chain_sample_ticks > 0:
		print("POPULATION_PEER_CHAINS ", JSON.stringify({
			"cycle": cycle, "population": population, "phase": phase, "sample_ticks": peer_chain_sample_ticks,
			"samples": peer_chain_samples, "endpoints_by_depth": peer_chain_counts,
			"pursuit_motion": pursuit_motion_counts,
		}))
	if state_hasher != null:
		print("POPULATION_GAMEPLAY " if hash_gameplay else "POPULATION_STATE ", JSON.stringify({
			"cycle": cycle, "population": population, "phase": phase, "samples": state_samples,
			"sha256": state_hasher.finish().hex_encode(),
		}))
	phase = ""

func stats(samples: Array[float]) -> Dictionary:
	if samples.is_empty():
		return {}
	samples.sort()
	var end := samples.size() - 1
	return {"p50": samples[floori(0.5 * end)], "p95": samples[floori(0.95 * end)], "max": samples[end]}

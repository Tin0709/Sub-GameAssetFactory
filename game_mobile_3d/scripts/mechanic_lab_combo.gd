extends "res://scenes/dev/actions_stuff_research/md2_sabre_prototype_v001/combo_state.gd"
## Lab-only pause of a confirmed ground strike. The input clock keeps running.

const MAX_IMPACT_PAUSE := 0.060

var impact_pause_left := 0.0
var _paused_serial := -1
var _ground_contact_serial := -1
var _variant_reset_seconds := 0.0
var _variant_reset_at := -INF

func configure_native(config: Variant) -> bool:
	_ground_contact_serial = -1
	_variant_reset_seconds = 0.0
	_variant_reset_at = -INF
	if not super.configure_native(config):
		return false
	var seconds: Variant = config.get("variant_reset_seconds", 0.0)
	if (seconds is float or seconds is int) and is_finite(float(seconds)):
		_variant_reset_seconds = maxf(0.0, float(seconds))
	return true

func _start_attack(which: int, airborne := false) -> void:
	super._start_attack(which, airborne)
	# Count from the accepted ground strike on the same clock as input.
	_variant_reset_at = clock + _variant_reset_seconds if not airborne and _variant_reset_seconds > 0.0 else -INF

func confirm_ground_contact(attack_serial: int) -> void:
	if phase == &"attack" and serial == attack_serial:
		_ground_contact_serial = attack_serial


func pause_after_contact(attack_serial: int, seconds: float) -> void:
	if seconds > 0.0 and phase == &"attack" and serial == attack_serial and _paused_serial != serial:
		_paused_serial = serial
		impact_pause_left = minf(seconds, MAX_IMPACT_PAUSE)

func boundary_seconds() -> float:
	return impact_pause_left if impact_pause_left > 0.0 else super.boundary_seconds()

func movement_allowed() -> bool:
	return impact_pause_left <= 0.0 and super.movement_allowed()

func facing_seconds(delta: float) -> float:
	return maxf(0.0, delta - impact_pause_left)

func movement_plan(delta: float) -> Array[Dictionary]:
	var paused := minf(maxf(delta, 0.0), impact_pause_left)
	if paused <= 0.0:
		return super.movement_plan(delta)
	var plan: Array[Dictionary] = [{"duration": paused, "move": false, "phase": phase,
		"index": index, "time": time, "serial": serial}]
	plan.append_array(super.movement_plan(delta - paused))
	return plan

func request_attack(airborne := false) -> void:
	if not airborne and phase == &"ready" and clock < _variant_reset_at:
		_start_attack((index + 1) % native_windows.size())
		return
	if phase == &"air_attack" and native_enabled and native_tap_buffer_seconds > 0.0:
		# A fresh ground press may queue during recovery. The press that
		# started the dive and any taps while airborne are already spent.
		if not airborne:
			buffer_until = clock + native_tap_buffer_seconds
		return
	if impact_pause_left <= 0.0 or airborne:
		if airborne:
			impact_pause_left = 0.0
		super.request_attack(airborne)
	elif native_input_policy != "live_hold" or native_tap_buffer_seconds > 0.0:
		var window := native_tap_buffer_seconds if native_input_policy == "live_hold" else buffer_seconds
		buffer_until = clock + window
	if not airborne and native_enabled and native_input_policy == "live_hold" \
			and phase == &"attack" and serial == _ground_contact_serial and buffer_until >= clock:
		# A fresh tap after contact can wait for this weapon's chain gate.
		# The original tap window still applies before impact and on a miss.
		var until_chain := minf(remaining(), maxf(0.0, chain_source_gate() - time)) / playback_rate()
		buffer_until = maxf(buffer_until, clock + until_chain)


func _finish() -> void:
	if phase == &"air_attack" and native_enabled and native_tap_buffer_seconds > 0.0 \
			and buffer_until >= clock - 0.0000001:
		_start_attack(0)
	else:
		super._finish()


func advance(delta: float, hold_air_pose := false) -> void:
	if impact_pause_left <= 0.0:
		super.advance(delta, hold_air_pose)
		return
	var paused := minf(delta, impact_pause_left)
	if buffer_until >= clock - 0.0000001:
		buffer_until += paused
	clock += paused
	impact_pause_left -= paused
	if delta > paused:
		super.advance(delta - paused, hold_air_pose)

func cancel() -> void:
	_ground_contact_serial = -1
	impact_pause_left = 0.0
	_variant_reset_at = -INF
	super.cancel()

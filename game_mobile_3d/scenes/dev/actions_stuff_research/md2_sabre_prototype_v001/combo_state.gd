extends RefCounted
## Optional private source-event policy, with authored fallback. The220ms
## input buffer remains an adapter; native timing is validated against clips.
# AM_Player_Sabre_JumpAttack, single FullBody segment at 1x.
const SABRE_AIR_LOOP := 0.127934694
const SABRE_AIR_LANDING := 0.233467355
const SABRE_AIR_DAMAGE := 0.287836909
const SABRE_AIR_SLASH := 0.289097339
const SABRE_AIR_RESUME := 0.643821359
const SABRE_AIR_END := 0.826677978

var clips:Dictionary={}
var phase:StringName=&"ready"
var index:=0
var time:=0.
var clock:=0.
var held:=false
var buffer_until:=-1.
var buffer_seconds:=.22
var attack_play_rates:Array=[1.,1.,1.] # Source profile sets verified table rates.
var air_attack_play_rate:=1. # Optional physics-cadence adapter; not native data.
var use_sabre_air_sections := false
var air_landing_started := false
var movement_breaks_enabled:=false
var movement_requested:=false
var step_serial:=0
var step_next_index:=0
var step_buffered:=false
var serial:=0
var _impact_sent:=false
var _events:Array[Dictionary]=[]
var native_enabled:=false
var native_windows:Array=[]
var native_input_policy:="legacy_buffer"
var native_tap_buffer_seconds := 0.0
var native_event_hz:=0.
var native_air_interrupt:=false
var movement_evaluation_hz:=0.
var movement_consumer_ticks:=0.

func configure_native(config:Variant)->bool:
	native_enabled=false;native_windows=[];native_input_policy="legacy_buffer";native_event_hz=0.;native_air_interrupt=false
	movement_evaluation_hz=0.;movement_consumer_ticks=0.
	if not config is Dictionary or config.get("schema")!="md2-private-sabre-combat/1" or not config.get("windows") is Array or config.windows.size()!=3:return false
	for i in 3:
		var w:Variant=config.windows[i]
		if not w is Dictionary:return false
		for key in ["rate","resume","chain","attack_duration","recovery_duration","melee"]:
			var value:Variant=w.get(key)
			if not (value is float or value is int) or not is_finite(float(value)) or float(value)<=0.:return false
		if w.resume>=w.chain or w.chain>w.attack_duration or w.melee>w.attack_duration:return false
		for key:String in ["attack_key","recovery_key"]:
			if w.has(key) and (not w[key] is String or String(w[key]).is_empty()):return false
		var attack_key:String=w.get("attack_key","Attack%d"%(i+1));var recovery_key:String=w.get("recovery_key","Recovery%d"%(i+1))
		if not clips.has(attack_key) or not clips.has(recovery_key):return false
		if clips[attack_key].get("source_name")!=w.get("attack_source") or clips[recovery_key].get("source_name")!=w.get("recovery_source"):return false
	var input:Variant=config.get("input")
	if input!=null:
		if not input is Dictionary or input.get("ground_policy")!="live_hold":return false
		if input.has("airborne_press_interrupts_ground") and not input.airborne_press_interrupts_ground is bool:return false
		var hz:Variant=input.get("event_evaluation_hz")
		if not (hz is float or hz is int) or not is_finite(float(hz)) or float(hz)<=0. or float(hz)>1000.:return false
		native_input_policy="live_hold"
		native_event_hz=float(hz)
		native_air_interrupt=bool(input.get("airborne_press_interrupts_ground",false))
	if config.has("movement_delivery"):
		var delivery:Variant=config.movement_delivery
		if not delivery is Dictionary or delivery.get("schema")!="private-queued-movement/1":return false
		var hz:Variant=delivery.get("evaluation_hz");var ticks:Variant=delivery.get("consumer_ticks")
		if not (hz is float or hz is int) or not is_finite(float(hz)) or float(hz)<=0. or float(hz)>1000.:return false
		if not (ticks is float or ticks is int) or not is_finite(float(ticks)) or float(ticks)<0. or float(ticks)>4. or float(ticks)!=floorf(float(ticks)):return false
		for w:Dictionary in config.windows:
			var gate:float=(ceilf(float(w.resume)/float(w.rate)*float(hz)-.0000001)+float(ticks))/float(hz)*float(w.rate)
			if gate>=float(w.chain) or gate>=float(w.attack_duration):return false
		movement_evaluation_hz=float(hz);movement_consumer_ticks=float(ticks)
	native_windows=config.windows.duplicate(true);native_enabled=true;return true

func movement_source_gate()->float:
	var w:Dictionary=native_windows[index]
	if movement_evaluation_hz<=0.:return float(w.resume)
	# Keep stored keys intact. Only the independently configured movement
	# consumer observes the queued evaluation boundary; pose clocks stay raw.
	return (ceilf(float(w.resume)/float(w.rate)*movement_evaluation_hz-.0000001)+movement_consumer_ticks)/movement_evaluation_hz*float(w.rate)

func has_air_sections() -> bool:
	return use_sabre_air_sections or clips.get("AirAttack", {}).has("air_sections")

func _air_section(key: String, sabre_default: float) -> float:
	if use_sabre_air_sections:
		return sabre_default
	return float(clips.AirAttack.air_sections[key])

func movement_allowed()->bool:
	if phase == &"air_attack" and has_air_sections():
		return air_landing_started and time >= _air_section("resume", SABRE_AIR_RESUME) - 0.00000001
	return not active() or (native_enabled and (phase==&"recovery" or (phase==&"attack" and time>=movement_source_gate()-.00000001)))

func chain_source_gate()->float:
	var source:float=native_windows[index].chain
	if native_event_hz<=0.:return source
	# Notify delivery is discrete; retain the original pose/source clock.
	var rate:float=native_windows[index].rate
	return ceilf(source/rate*native_event_hz-.0000001)/native_event_hz*rate

func boundary_seconds()->float:
	if not active():return INF
	var boundary:=remaining()
	if phase == &"air_attack" and has_air_sections() and air_landing_started and not movement_allowed():
		boundary = minf(boundary, _air_section("resume", SABRE_AIR_RESUME) - time)
	if native_enabled and phase==&"attack":
		var resume:=movement_source_gate()
		if time<resume-.00000001:boundary=minf(boundary,resume-time)
		var chain:=chain_source_gate()
		if _queued() and time<chain-.00000001:boundary=minf(boundary,chain-time)
	return boundary/playback_rate()

func _queued()->bool:return held or ((native_input_policy!="live_hold" or native_tap_buffer_seconds>0.0) and buffer_until>=clock-.0000001)

func _resolve_native()->void:
	if native_enabled and phase in [&"attack",&"recovery"] and _queued():
		if phase==&"recovery" or time>=chain_source_gate()-.00000001:_start_attack((index+1)%3)

func facing_seconds(delta: float) -> float:
	return delta

func movement_plan(delta:float)->Array[Dictionary]:
	# Forecast with the SAME state machine. No real clock/input/event mutation.
	var copy=get_script().new();copy.clips=clips;copy.native_windows=native_windows;copy.native_enabled=native_enabled;copy.native_input_policy=native_input_policy;copy.native_event_hz=native_event_hz;copy.native_air_interrupt=native_air_interrupt
	copy.movement_evaluation_hz=movement_evaluation_hz;copy.movement_consumer_ticks=movement_consumer_ticks
	copy.native_tap_buffer_seconds = native_tap_buffer_seconds
	for key in ["phase","index","time","clock","held","buffer_until","buffer_seconds","attack_play_rates","air_attack_play_rate","use_sabre_air_sections","air_landing_started","movement_breaks_enabled","movement_requested","step_serial","step_next_index","step_buffered","serial","_impact_sent"]:copy.set(key,get(key))
	var result:Array[Dictionary]=[];var left:=maxf(0.,delta)
	while left>0.:
		copy._resolve_native()
		var dt:=minf(left,maxf(.00000001,copy.boundary_seconds()))
		result.append({"duration":dt,"move":copy.movement_allowed(),"phase":copy.phase,"index":copy.index,"time":copy.time,"serial":copy.serial})
		copy.advance(dt);left-=dt
	return result

func setup(entries:Dictionary)->void:clips=entries
func clip()->String:
	if native_enabled and phase in [&"attack",&"recovery"]:return native_windows[index].get("attack_key" if phase==&"attack" else "recovery_key",("Attack%d" if phase==&"attack" else "Recovery%d")%(index+1))
	if phase==&"attack":return "Attack%d"%(index+1)
	if phase==&"recovery":return "Recovery%d"%(index+1)
	if phase==&"air_attack":return "AirAttack"
	return "CombatReady"
func active()->bool:return phase not in [&"ready",&"step"]
func ground_windup_active() -> bool:
	return phase == &"attack" and not _impact_sent

func windup_seconds_left() -> float:
	return maxf(0.0, (_impact_source_time() - time) / playback_rate())

func _impact_source_time() -> float:
	if phase == &"air_attack" and has_air_sections():
		return _air_section("contact", SABRE_AIR_DAMAGE)
	if native_enabled and phase == &"attack":
		return float(native_windows[index].melee)
	return float(clips[clip()].vfx_window[0])

func playback_rate()->float:
	if phase==&"air_attack":return 1.0 if has_air_sections() else maxf(.001,air_attack_play_rate)
	if native_enabled and phase in [&"attack",&"recovery"]:return float(native_windows[index].rate)
	return maxf(.001,float(attack_play_rates[index])) if phase==&"attack" else 1.
func remaining()->float:
	if phase == &"air_attack" and has_air_sections():
		return maxf(0.0, _air_section("end", SABRE_AIR_END) - time)
	if native_enabled and phase in [&"attack",&"recovery"]:return maxf(0.,float(native_windows[index]["attack_duration" if phase==&"attack" else "recovery_duration"])-time)
	return maxf(0.,float(clips[clip()].duration)-time) if active() else INF
func attack(value:bool,airborne:bool=false)->void:
	var edge:=value and not held
	held=value
	if edge:request_attack(airborne)
func request_attack(airborne:bool=false)->void:
	# An evidenced fresh aerial press is a different action, not a pending
	# ground combo link. Do not reject it behind the ground RecoveryStart gate.
	if native_enabled and native_air_interrupt and airborne and phase in [&"attack",&"recovery"]:
		_start_attack(0,true);return
	if native_enabled and native_input_policy=="live_hold" and phase in [&"attack",&"recovery"]:
		# Captured behavior remains the default. The lab can opt into storing one early tap.
		if phase==&"recovery" or time>=chain_source_gate()-.00000001:_start_attack((index+1)%3)
		elif native_tap_buffer_seconds > 0.0:buffer_until=clock+native_tap_buffer_seconds
		return
	if phase==&"step" and airborne:_start_attack(0,true)
	elif phase==&"step":step_buffered=true
	elif not active():_start_attack(0,airborne)
	else:buffer_until=clock+buffer_seconds
func _start_attack(which:int,airborne:bool=false)->void:
	phase=&"air_attack" if airborne else &"attack";index=which;time=0.;serial+=1
	air_landing_started = false
	buffer_until=-1.;step_buffered=false;_impact_sent=false
	_events.append({"kind":"accepted","index":index,"serial":serial,"clip":clip(),"at":clock})
func _finish()->void:
	var queued:=_queued() if native_enabled else held or buffer_until>=clock-.0000001
	if phase==&"air_attack":phase=&"ready";time=0.;buffer_until=-1.;return
	if native_enabled:
		if queued:_start_attack((index+1)%3)
		elif phase==&"attack":phase=&"recovery";time=0.
		else:phase=&"ready";time=0.;buffer_until=-1.
		return
	if phase==&"attack":
		if movement_breaks_enabled and movement_requested and queued:
			phase=&"step";time=0.;step_serial+=1;step_next_index=(index+1)%3
			step_buffered=buffer_until>=clock-.0000001;buffer_until=-1.
		elif index<2 and queued:_start_attack(index+1)
		else:phase=&"recovery";time=0.
	elif phase==&"recovery":
		if queued:_start_attack(index+1 if index<2 else 0)
		else:phase=&"ready";time=0.;buffer_until=-1.
func finish_step()->void:
	if phase!=&"step":return
	if held or step_buffered:_start_attack(step_next_index)
	else:phase=&"ready";time=0.;buffer_until=-1.
func land_air_attack() -> void:
	air_landing_started = true
	time = _air_section("landing", SABRE_AIR_LANDING)

func air_pose_after(delta: float) -> float:
	var next := time + delta
	if not air_landing_started:
		var loop_end := _air_section("loop_end", SABRE_AIR_LANDING)
		if next >= loop_end:
			var loop_start := _air_section("loop", SABRE_AIR_LOOP)
			return loop_start + fposmod(next - loop_end, loop_end - loop_start)
	return minf(next, _air_section("end", SABRE_AIR_END))

func advance(delta:float, hold_air_pose := false)->void:
	if hold_air_pose:
		clock += delta
		return
	_resolve_native()
	if active() and remaining()<=.00000001:_finish();_resolve_native()
	var left:=maxf(delta,0.)
	while left>0.:
		if not active():clock+=left;return
		var rate:=playback_rate()
		var segment:=minf(left,boundary_seconds())
		if segment<=0.:_finish();_resolve_native();continue
		var previous:=time
		time = air_pose_after(segment) if phase == &"air_attack" and has_air_sections() else time + segment * rate
		clock+=segment;left-=segment
		if phase in [&"attack",&"air_attack"] and not _impact_sent:
			var gate := _impact_source_time()
			if previous<=gate and time>=gate:
				_impact_sent=true;_events.append({"kind":"impact","index":index,"serial":serial,"clip":clip(),"at":clock-(time-gate)/rate})
		if remaining()<=.00000001:_finish()
		_resolve_native()
func drain_events()->Array[Dictionary]:
	var result:=_events;_events=[];return result
func release_inputs()->void:
	held=false;buffer_until=-1.
	if phase==&"step":cancel()
func cancel()->void:
	phase=&"ready";index=0;time=0.;held=false;buffer_until=-1.;step_buffered=false;_impact_sent=false;_events.clear()

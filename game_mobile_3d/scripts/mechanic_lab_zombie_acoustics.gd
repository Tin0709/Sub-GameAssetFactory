extends RefCounted
## Direct sound for incidental mob voices in the Lab's axis-aligned fixtures.
## Never apply to attack warnings, player feedback or borrowed contact voices.
const LOSS_DB := 9.0
const CUTOFF_HZ := 2500.0
const EDGE_DEPTH := 0.22
const EAR_STEP := 0.04
const FADE_SECONDS := 0.07
# Most of the five step samples' energy lands in the first 55–106 ms.
# Group close onsets by playback time, independent of the rendering rate.
const STEP_FULL := 0.040
const STEP_TAIL := 0.115
# Half the energy of the local hurt/death takes arrives by 150–300 ms.
const REACTION_FULL := 0.075
const REACTION_TAIL := 0.250
const REACTION_HEADROOM_DB := 1.5

var walls: Array[AABB] = []
var _dry: Dictionary[AudioStreamPlayer3D, float] = {}
var _solo_steps: Dictionary[AudioStreamPlayer3D, float] = {}
var _step_start_us: Dictionary[AudioStreamPlayer3D, int] = {}
var _solo_reactions: Dictionary[AudioStreamPlayer3D, float] = {}
var _reaction_start_us: Dictionary[AudioStreamPlayer3D, int] = {}
var _ear := Vector3.INF
var _fading := false

func set_walls(bounds: Array[AABB]) -> void:
	# Keep the shared fixture list immutable. At a flush joint, a ray
	# can graze both individual boxes while passing through solid stone.
	# Add only the common cross-section, never the empty part of an L.
	walls = bounds.duplicate()
	for i in bounds.size():
		var a := bounds[i]
		for j in i:
			var b := bounds[j]
			for axis in [Vector3.AXIS_X, Vector3.AXIS_Z]:
				if a.end[axis] != b.position[axis] and b.end[axis] != a.position[axis]:
					continue
				var low := a.position.max(b.position)
				var high := a.end.min(b.end)
				low[axis] = minf(a.position[axis], b.position[axis])
				high[axis] = maxf(a.end[axis], b.end[axis])
				var size := high - low
				if size.x > 0.0 and size.y > 0.0 and size.z > 0.0:
					walls.append(AABB(low, size))
	_ear = Vector3.INF

func transmission(point: Vector3, ear: Vector3) -> float:
	return db_to_linear(-LOSS_DB * cover(point, ear))

func remember_step(voice: AudioStreamPlayer3D, reduction: float) -> void:
	_solo_steps[voice] = _dry[voice] + reduction
	_step_start_us[voice] = Time.get_ticks_usec()

func can_yield_step(voice: AudioStreamPlayer3D, group: StringName, now: int) -> bool:
	# A contact can borrow this channel. Only voices started as steps qualify.
	if not _step_start_us.has(voice):
		return false
	# The grass bank has an accent at 390 ms. Mossy has a much later
	# second rustle. Keep unknown recordings intact.
	var guard: float
	match group:
		&"zombie_step": guard = voice.stream.get_meta(&"step_release_seconds", 0.41)
		&"zombie_step_stone", &"zombie_step_dirt": guard = 0.25
		&"mossy_step": guard = maxf(0.36, voice.stream.get_length() * 0.93)
		_: return false
	return (now - _step_start_us[voice]) * 0.000001 >= guard and voice.get_playback_position() >= guard

# Keep the full shared budget inside the near field. Outside it, factor
# in inverse distance and the linear range fade relative to the near edge.
static func _step_weight(point: Vector3, ear: Vector3, unit: float, radius: float) -> float:
	var squared := point.distance_squared_to(ear)
	if squared <= unit * unit:
		return 1.0
	var distance := sqrt(squared)
	return unit / distance * clampf((radius - distance) / (radius - unit), 0.0, 1.0)

func share_steps(points: PackedVector3Array, selected: Array[int], ear: Vector3,
		unit: float, radius: float) -> float:
	var power := 0.0
	var peak_power := 0.0
	for i in selected:
		var amplitude := _step_weight(points[i], ear, unit, radius)
		if not walls.is_empty():
			amplitude *= transmission(points[i], ear)
		power += amplitude * amplitude
		peak_power = maxf(peak_power, amplitude * amplitude)
	# Include earlier steps only while their transients overlap. A quiet
	# step behind stone contributes less than a clear step of the same age.
	var recent: Array[AudioStreamPlayer3D] = []
	var now := Time.get_ticks_usec()
	for voice in _solo_steps:
		if not voice.playing:
			continue
		# A mixer can submit a whole buffer ahead of audible time.
		var age := minf(voice.get_playback_position(), (now - _step_start_us[voice]) * 0.000001)
		if age >= STEP_TAIL:
			continue
		var overlap := 1.0 - smoothstep(STEP_FULL, STEP_TAIL, age)
		var amplitude := db_to_linear(voice.volume_db - _dry[voice])
		amplitude *= _step_weight(voice.global_position, ear, unit, radius)
		var contribution := overlap * amplitude * amplitude
		power += contribution
		peak_power = maxf(peak_power, contribution)
		recent.append(voice)
	if peak_power <= 0.0:
		return 0.0
	var reduction := linear_to_db(sqrt(power / peak_power))
	for voice in recent:
		# Keep current occlusion and never raise a fading tail or restart it.
		var gain := _solo_steps[voice] - reduction
		if gain < _dry[voice]:
			voice.volume_db += gain - _dry[voice]
			voice.max_db = voice.volume_db
			_dry[voice] = gain
	return reduction

func remember_reaction(voice: AudioStreamPlayer3D, gain: float) -> void:
	_solo_reactions[voice] = gain
	_reaction_start_us[voice] = Time.get_ticks_usec()

func share_reactions(ear: Vector3, unit: float, radius: float) -> void:
	if _solo_reactions.size() < 2:
		return
	# Only the three *admitted* voices matter, regardless of crowd size.
	# Estimate their original levels after distance and current wall loss.
	var now := Time.get_ticks_usec()
	var strongest := 0.0
	var power := 0.0
	var recent: Dictionary[AudioStreamPlayer3D, float] = {}
	for voice in _solo_reactions:
		if not voice.playing:
			continue
		var age := minf(voice.get_playback_position() / voice.pitch_scale, (now - _reaction_start_us[voice]) * 0.000001)
		if age >= REACTION_TAIL:
			continue
		var loss := _dry[voice] - voice.volume_db
		var level := db_to_linear(_solo_reactions[voice] - loss) * _step_weight(voice.global_position, ear, unit, radius)
		strongest = maxf(strongest, level)
		level *= sqrt(1.0 - smoothstep(REACTION_FULL, REACTION_TAIL, age))
		power += level * level
		# Three baby hurts cycle through just two takes at identical pitch.
		# A repeated waveform starting together adds amplitude, not power.
		for other in recent:
			if voice.stream == other.stream and is_equal_approx(voice.pitch_scale, other.pitch_scale) \
					and absi(_reaction_start_us[voice] - _reaction_start_us[other]) < 2000:
				power += 2.0 * recent[other] * level
		recent[voice] = level
	if strongest <= 0.0 or recent.size() < 2:
		return
	var trim := linear_to_db(sqrt(power) / strongest) - REACTION_HEADROOM_DB
	if trim <= 0.0:
		return
	for voice in recent:
		# Keep the wall filter and fade intact. Never lift an existing tail.
		var gain := _solo_reactions[voice] - trim
		if gain < _dry[voice]:
			voice.volume_db += gain - _dry[voice]
			voice.max_db = voice.volume_db
			_dry[voice] = gain

func cover(point: Vector3, ear: Vector3) -> float:
	# Lift the ray off the sole. A footstep on a stone cap must not occlude itself.
	var origin := point + Vector3.UP * 0.04
	var amount := 0.0
	for wall in walls:
		var entry = wall.intersects_segment(origin, ear)
		if entry == null:
			continue
		var leave = wall.intersects_segment(ear, origin)
		if leave == null:
			continue
		# A grazing chord fades in as its midpoint moves in from the edge.
		var middle: Vector3 = (entry + leave) * 0.5
		var depth := (middle - wall.position).min(wall.end - middle)
		amount = maxf(amount, smoothstep(0.0, EDGE_DEPTH, depth[depth.min_axis_index()]))
		if amount >= 1.0:
			break
	return amount

func track(voice: AudioStreamPlayer3D, gain: float, point: Vector3, ear: Vector3) -> void:
	_dry[voice] = gain
	if not walls.is_empty() and ear.is_finite():
		_apply(voice, gain, cover(point, ear))

func release(voice: AudioStreamPlayer3D) -> void:
	_solo_reactions.erase(voice)
	_reaction_start_us.erase(voice)
	_solo_steps.erase(voice)
	_step_start_us.erase(voice)
	if _dry.erase(voice):
		voice.attenuation_filter_db = 0.0
		voice.attenuation_filter_cutoff_hz = 20500.0

func reset() -> void:
	for voice in _dry:
		_apply(voice, _dry[voice], 0.0)
	_dry.clear()
	_solo_reactions.clear()
	_reaction_start_us.clear()
	_solo_steps.clear()
	_step_start_us.clear()
	_fading = false
	_ear = Vector3.INF

func update(ear: Vector3, delta: float) -> void:
	if _dry.is_empty() or not ear.is_finite():
		return
	if not _fading and _ear.is_finite() and (walls.is_empty() or _ear.distance_squared_to(ear) < EAR_STEP * EAR_STEP):
		return
	_ear = ear
	_fading = false
	for voice in _dry:
		if not voice.playing:
			continue
		var gain := _dry[voice]
		var target := cover(voice.global_position, ear)
		var current := (gain - voice.volume_db) / LOSS_DB
		if is_equal_approx(current, target):
			continue
		var amount := move_toward(current, target, delta / FADE_SECONDS)
		_apply(voice, gain, amount)
		_fading = _fading or not is_equal_approx(amount, target)

func _apply(voice: AudioStreamPlayer3D, gain: float, amount: float) -> void:
	voice.volume_db = gain - amount * LOSS_DB
	voice.max_db = voice.volume_db
	voice.attenuation_filter_cutoff_hz = CUTOFF_HZ if amount > 0.0 else 20500.0
	voice.attenuation_filter_db = -8.0 * amount

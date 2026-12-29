extends RefCounted
## First-order returns for the Lab's solid, axis-aligned stone fixtures.
## An onset with silence in front can seek into that silence on the same
## physics tick as the dry cue. No frame timers or new PCM buffers per shot.
const PAD := 0.040
const PULSE := 0.048
const SPEED := 343.0
const MAX_PATH := 13.0
const MAX_RETURNS := 2
# About 0.5 dB of selection hysteresis, never applied to playback gain.
const FACE_HOLD_RATIO := 1.06
const BURST_GAP := 0.2

var _walls: Array[AABB] = []
var _voices: Array[AudioStreamPlayer3D] = []
var _banks := 0
var _recent_slots := 0
var _last_tick := -1
var _faces := PackedInt32Array([-1, -1])
# Reuse two candidates per shot. Keep the original enumeration order
# when both fit so existing corner returns retain their bank assignments.
var _selected := PackedInt32Array([-1, -1])
var _scores := Vector2.ZERO
var _mixes := Vector2.ZERO
var _paths := Vector2.ZERO
var _points := PackedVector3Array([Vector3.ZERO, Vector3.ZERO])
var _level := 1.0
var _trim_db := 0.0

func set_level(percent: float) -> void:
	var level := clampf(percent * 0.01, 0.0, 1.0)
	if level == _level:
		return
	_level = level
	if level == 0.0:
		clear()
		return
	var trim := linear_to_db(level)
	for voice in _voices:
		if voice.playing:
			voice.volume_db += trim - _trim_db
			voice.max_db = voice.volume_db
	_trim_db = trim

static func prepare(onset: AudioStreamWAV) -> void:
	if onset.format != AudioStreamWAV.FORMAT_16_BITS or not onset.stereo or onset.mix_rate != 48000:
		return
	var raw := onset.data
	var frames := mini(raw.size() / 4, roundi(PULSE * onset.mix_rate))
	var samples := PackedFloat32Array()
	samples.resize(frames)
	for i in frames:
		samples[i] = 0.5 * (raw.decode_s16(i * 4) + raw.decode_s16(i * 4 + 2))
	_bake(onset, samples)

static func prepare_combined(onset: AudioStreamOggVorbis) -> void:
	# Decode only the attack once, at the filter's design rate. Keep the
	# original file intact for direct playback and its recorded decay.
	var playback := onset.instantiate_playback()
	playback.start()
	var stereo := playback.mix_audio(AudioServer.get_mix_rate() / 48000.0, roundi(PULSE * 48000))
	playback.stop()
	if stereo.is_empty():
		return
	var samples := PackedFloat32Array()
	samples.resize(stereo.size())
	for i in stereo.size():
		samples[i] = (stereo[i].x + stereo[i].y) * 16384.0
	_bake(onset, samples)

static func _bake(onset: AudioStream, samples: PackedFloat32Array) -> void:
	var frames := samples.size()
	var pad := roundi(PAD * 48000)
	var pcm := PackedByteArray()
	pcm.resize(2 * (pad + frames))
	pcm.fill(0)
	# Diffuse the metallic attack and remove the low rumble. These coefficients
	# are for 48 kHz onsets. The late field stays untouched.
	var low := 0.0
	var body := 0.0
	var soft := 0.0
	var scatter := roundi(0.0115 * 48000)
	for i in frames:
		var mid := samples[i]
		low += 0.023 * (mid - low)
		body += 0.34 * (mid - low - body)
		soft += 0.34 * (body - soft)
		# A quiet, short scatter inside the same pulse softens comb coloration.
		var diffuse := soft + 0.38 * pcm.decode_s16(2 * (pad + i - scatter))
		var window := smoothstep(0.0, 64.0, i) * smoothstep(0.0, 530.0, frames - i)
		pcm.encode_s16(2 * (pad + i), clampi(roundi(diffuse * window), -32768, 32767))
	var pulse := AudioStreamWAV.new()
	pulse.mix_rate = 48000
	pulse.format = AudioStreamWAV.FORMAT_16_BITS
	pulse.data = pcm
	onset.set_meta(&"lab_wall_pulse", pulse)

func set_walls(bounds: Array[AABB]) -> void:
	clear()
	_walls = bounds

func clear() -> void:
	_banks = 0
	_recent_slots = 0
	_last_tick = -1
	_faces.fill(-1)
	for voice in _voices:
		voice.stop()
		voice.stream = null

func play(host: Node3D, onset: AudioStream, source: Vector3, ear: Vector3, gain: float, bus: StringName, seek := 0.0) -> void:
	if _level == 0.0 or _walls.is_empty() or not ear.is_finite() or not onset.has_meta(&"lab_wall_pulse"):
		return
	var pulse: AudioStreamWAV = onset.get_meta(&"lab_wall_pulse")
	var tick := Engine.get_physics_frames()
	var continuing := tick - _last_tick <= roundi(BURST_GAP * Engine.physics_ticks_per_second)
	_last_tick = tick
	var used := 0
	for index in _walls.size():
		var box := _walls[index]
		# Mirror the source across each facing vertical plane. The path is
		# valid only when the specular point lies on a visible finite face.
		for axis in [Vector3.AXIS_X, Vector3.AXIS_Z]:
			var plane := clampf(source[axis], box.position[axis], box.end[axis])
			var a: float = source[axis] - plane
			var b: float = ear[axis] - plane
			if a * b <= 0.0 or absf(a + b) >= MAX_PATH:
				continue
			var at := source.lerp(ear, a / (a + b))
			at[axis] = plane
			var across: int = Vector3.AXIS_Z if axis == Vector3.AXIS_X else Vector3.AXIS_X
			var edge := minf(minf(at.y - box.position.y, box.end.y - at.y),
					minf(at[across] - box.position[across], box.end[across] - at[across]))
			if edge <= 0.0:
				continue
			var path := source.distance_to(at) + ear.distance_to(at)
			if path >= MAX_PATH or _blocked(box, source, ear, at):
				continue
			var mix := smoothstep(0.0, 0.42, edge) * (1.0 - smoothstep(6.0, MAX_PATH, path))
			if mix < 0.01:
				continue
			# Approximate the spatial player's unit distance and range.
			var distance := ear.distance_to(at)
			var score := mix * minf(1.0, 2.0 / maxf(distance, 0.001)) * maxf(0.0, 1.0 - distance / 10.0)
			var face: int = index * 6 + axis * 2 + int(a > 0.0)
			if continuing:
				var previous := _faces.find(face)
				if previous >= 0 and (_recent_slots & (1 << previous)) != 0:
					score *= FACE_HOLD_RATIO
			var candidate := used
			if used == MAX_RETURNS:
				candidate = 0 if _scores.x < _scores.y else 1
				if score <= _scores[candidate]:
					continue
			else:
				used += 1
			_scores[candidate] = score
			_selected[candidate] = face
			_points[candidate] = at
			_mixes[candidate] = mix
			_paths[candidate] = path
	_recent_slots = 0
	if used == 0:
		return
	var direct := source.distance_to(ear)
	# Reserve the continuing face before assigning a newcomer.
	var first := _faces.find(_selected[0])
	if first < 0:
		var second := _faces.find(_selected[1]) if used == 2 else -1
		first = 1 - second if second >= 0 else maxi(0, _faces.find(-1))
	for i in used:
		var slot := first if i == 0 else 1 - first
		_faces[slot] = _selected[i]
		_recent_slots |= 1 << slot
		var delay := maxf(0.0, _paths[i] - direct) / SPEED
		_emit(slot, host, pulse, _points[i], gain - 9.5 + linear_to_db(_mixes[i]) + _trim_db, bus, PAD + seek - delay)

func _blocked(face: AABB, source: Vector3, ear: Vector3, at: Vector3) -> bool:
	for other in _walls:
		if other != face and (other.intersects_segment(source, at) != null or other.intersects_segment(ear, at) != null):
			return true
	return false

func _emit(slot: int, host: Node3D, pulse: AudioStreamWAV, at: Vector3, gain: float, bus: StringName, start_seconds: float) -> void:
	# Stopping and immediately replaying the same spatial player can drop
	# a return at a mix boundary. Alternate players, keeping one live per face.
	var first := slot * 2
	while _voices.size() < first + 2:
		var player := AudioStreamPlayer3D.new()
		player.unit_size = 2.0
		player.max_distance = 10.0
		player.attenuation_filter_db = 0.0
		host.add_child(player)
		_voices.append(player)
	# Rotate only the slot actually used. Crossing an edge can skip a
	# return for one shot without interrupting the other wall's cadence.
	var previous := (_banks >> slot) & 1
	_banks ^= 1 << slot
	_voices[first + previous].stop()
	var voice := _voices[first + 1 - previous]
	voice.global_position = at
	voice.stream = pulse
	voice.bus = bus
	voice.volume_db = gain
	voice.max_db = gain
	voice.play(start_seconds)

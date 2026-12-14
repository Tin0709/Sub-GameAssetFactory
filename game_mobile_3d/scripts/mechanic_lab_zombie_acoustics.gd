extends RefCounted
## Direct sound for incidental mob voices in the Lab's axis-aligned fixtures.
## Never apply to attack warnings, player feedback or borrowed contact voices.
const LOSS_DB := 9.0
const CUTOFF_HZ := 2500.0
const EDGE_DEPTH := 0.22
const EAR_STEP := 0.04
const FADE_SECONDS := 0.07

var walls: Array[AABB] = []
var _dry: Dictionary[AudioStreamPlayer3D, float] = {}
var _ear := Vector3.INF
var _fading := false

func set_walls(bounds: Array[AABB]) -> void:
	walls = bounds
	_ear = Vector3.INF

func transmission(point: Vector3, ear: Vector3) -> float:
	return db_to_linear(-LOSS_DB * cover(point, ear))

func step_power(points: PackedVector3Array, selected: Array[int], ear: Vector3) -> float:
	# A quiet step behind stone should not duck a clear one by a full 3 dB.
	# Keep the original shared budget for equally obstructed steps.
	if walls.is_empty():
		return float(selected.size())
	var power := 0.0
	var strongest := 0.0
	for i in selected:
		var amplitude := transmission(points[i], ear)
		power += amplitude * amplitude
		strongest = maxf(strongest, amplitude)
	return power / (strongest * strongest)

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
	if _dry.erase(voice):
		voice.attenuation_filter_db = 0.0
		voice.attenuation_filter_cutoff_hz = 20500.0

func reset() -> void:
	for voice in _dry:
		_apply(voice, _dry[voice], 0.0)
	_dry.clear()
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
